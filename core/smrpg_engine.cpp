// SMRPGDuo core implementation: Snes9x (SA-1) host + live Super Mario RPG WRAM/ROM reader.
#include "smrpg_engine.h"
#include "smrpg_ram.h"
#include "smrpg_locations.inc"

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <map>
#include <string>
#include <vector>

#include "snes9x.h"
#include "memmap.h"
#include "cpuexec.h"
#include "controls.h"
#include "apu/apu.h"
#include "gfx.h"
#include "ppu.h"
#include "snapshot.h"
#include "display.h"
#include "stream.h"
#include "conffile.h"

namespace {

// Global Snes9x host state (Snes9x core uses singleton globals).
bool gSnes9xInited = false;
std::vector<uint16_t> gScreenBuf;
std::vector<uint32_t>* gOutRgb = nullptr;
int* gOutW = nullptr;
int* gOutH = nullptr;
bool gShowFrame = true;
std::string gSaveDir;

constexpr int kPadBase = 16;  // button IDs kPadBase + smrpg::Button

uint32_t crc32(const uint8_t* data, size_t len) {
  static uint32_t table[256];
  static bool ready = false;
  if (!ready) {
    for (uint32_t i = 0; i < 256; i++) {
      uint32_t c = i;
      for (int k = 0; k < 8; k++) c = (c & 1) ? (0xEDB88320u ^ (c >> 1)) : (c >> 1);
      table[i] = c;
    }
    ready = true;
  }
  uint32_t c = 0xFFFFFFFFu;
  for (size_t i = 0; i < len; i++) c = table[(c ^ data[i]) & 0xFF] ^ (c >> 8);
  return c ^ 0xFFFFFFFFu;
}

bool readFile(const std::string& path, std::vector<uint8_t>& out) {
  std::ifstream f(path, std::ios::binary | std::ios::ate);
  if (!f) return false;
  auto sz = f.tellg();
  if (sz < 0) return false;
  out.resize(static_cast<size_t>(sz));
  f.seekg(0);
  return bool(f.read(reinterpret_cast<char*>(out.data()), sz));
}

bool writeFile(const std::string& path, const void* data, size_t size) {
  std::string tmp = path + ".tmp";
  {
    std::ofstream f(tmp, std::ios::binary | std::ios::trunc);
    if (!f) return false;
    f.write(static_cast<const char*>(data), static_cast<std::streamsize>(size));
    if (!f) return false;
  }
  std::remove(path.c_str());
  return std::rename(tmp.c_str(), path.c_str()) == 0;
}

inline uint32_t rgb5To32(uint16_t pix) {
  uint32_t r5, g5, b5;
  DECOMPOSE_PIXEL(pix, r5, g5, b5);
  uint32_t r = (r5 << 3) | (r5 >> 2);
  uint32_t g = (g5 << 3) | (g5 >> 2);
  uint32_t b = (b5 << 3) | (b5 >> 2);
  return 0xFF000000u | (r << 16) | (g << 8) | b;
}

void initSnes9xOnce() {
  if (gSnes9xInited) return;

  std::memset(&Settings, 0, sizeof(Settings));
  Settings.MouseMaster = FALSE;
  Settings.SuperScopeMaster = FALSE;
  Settings.JustifierMaster = FALSE;
  Settings.MultiPlayer5Master = FALSE;
  Settings.MacsRifleMaster = FALSE;
  Settings.FrameTimePAL = 20000;
  Settings.FrameTimeNTSC = 16667;
  Settings.SixteenBitSound = TRUE;
  Settings.Stereo = TRUE;
  Settings.SoundPlaybackRate = 48000;
  Settings.SoundInputRate = 32040;
  Settings.Transparency = TRUE;
  Settings.AutoDisplayMessages = FALSE;
  Settings.InitialInfoStringTimeout = 0;
  Settings.HDMATimingHack = 100;
  Settings.BlockInvalidVRAMAccessMaster = TRUE;
  Settings.SeparateEchoBuffer = FALSE;
  Settings.DontSaveOopsSnapshot = TRUE;
  Settings.SkipFrames = 0;
  Settings.TurboMode = FALSE;
  Settings.Mute = FALSE;
  Settings.SoundSync = FALSE;
  Settings.DynamicRateControl = TRUE;
  Settings.DynamicRateLimit = 5;
  Settings.InterpolationMethod = DSP_INTERPOLATION_GAUSSIAN;
  Settings.OneClockCycle = 6;
  Settings.OneSlowClockCycle = 8;
  Settings.TwoClockCycles = 12;
  Settings.MaxSpriteTilesPerLine = 34;
  Settings.SuperFXClockMultiplier = 100;
  Settings.OverclockMode = 0;

  CPU.Flags = 0;

  Memory.Init();
  S9xInitAPU();
  S9xInitSound(128);
  S9xSetSoundMute(FALSE);
  S9xSetSamplesAvailableCallback(nullptr, nullptr);

  gScreenBuf.assign(MAX_SNES_WIDTH * MAX_SNES_HEIGHT, 0);
  GFX.Screen = gScreenBuf.data();
  S9xGraphicsInit();

  S9xInitInputDevices();
  S9xSetController(0, CTL_JOYPAD, 0, 0, 0, 0);
  S9xSetController(1, CTL_NONE, 0, 0, 0, 0);
  S9xUnmapAllControls();

  static const char* kCmds[smrpg::kButtonCount] = {
      "Joypad1 B",      // kB
      "Joypad1 Y",      // kY
      "Joypad1 Select", // kSelect
      "Joypad1 Start",  // kStart
      "Joypad1 Up",     // kUp
      "Joypad1 Down",   // kDown
      "Joypad1 Left",   // kLeft
      "Joypad1 Right",  // kRight
      "Joypad1 A",      // kA
      "Joypad1 X",      // kX
      "Joypad1 L",      // kL
      "Joypad1 R",      // kR
  };
  for (int i = 0; i < smrpg::kButtonCount; i++) {
    S9xMapButton(kPadBase + i, S9xGetCommandT(kCmds[i]), false);
  }

  gSnes9xInited = true;
}

}  // namespace

// --- Required Snes9x Host Callbacks ---

void S9xSyncSpeed() {}

bool8 S9xInitUpdate() { return TRUE; }

bool8 S9xDeinitUpdate(int width, int height) {
  if (!gShowFrame || !gOutRgb || !gOutW || !gOutH) return TRUE;
  // Normalize hi-res (512px) down to 256px by horizontal averaging for crisp consistent output,
  // and clamp height to 224 (standard NTSC visible lines).
  int outH = std::min(height, 224);
  if (outH <= 0) outH = 224;
  int outW = (width >= 512) ? 256 : std::max(1, std::min(width, 256));
  int pitchPx = GFX.Pitch / 2;

  *gOutW = outW;
  *gOutH = outH;
  gOutRgb->resize(static_cast<size_t>(outW) * static_cast<size_t>(outH));

  if (width >= 512) {
    for (int y = 0; y < outH; y++) {
      const uint16_t* row = GFX.Screen + y * pitchPx;
      uint32_t* dst = gOutRgb->data() + y * outW;
      for (int x = 0; x < outW; x++) {
        uint32_t c0 = rgb5To32(row[x * 2]);
        uint32_t c1 = rgb5To32(row[x * 2 + 1]);
        uint32_t r = (((c0 >> 16) & 0xFF) + ((c1 >> 16) & 0xFF)) >> 1;
        uint32_t g = (((c0 >> 8) & 0xFF) + ((c1 >> 8) & 0xFF)) >> 1;
        uint32_t b = ((c0 & 0xFF) + (c1 & 0xFF)) >> 1;
        dst[x] = (r << 16) | (g << 8) | b;
      }
    }
  } else {
    for (int y = 0; y < outH; y++) {
      const uint16_t* row = GFX.Screen + y * pitchPx;
      uint32_t* dst = gOutRgb->data() + y * outW;
      for (int x = 0; x < outW; x++) {
        dst[x] = rgb5To32(row[x]);
      }
    }
  }
  return TRUE;
}

bool8 S9xContinueUpdate(int width, int height) { return S9xDeinitUpdate(width, height); }
void S9xParsePortConfig(ConfigFile&, int) {}
const char* S9xStringInput(const char* in) { return in; }
std::string S9xGetDirectory(s9x_getdirtype) { return gSaveDir; }
void S9xInitInputDevices() {}
void S9xHandlePortCommand(s9xcommand_t, short, short) {}
bool S9xPollButton(unsigned int, bool*) { return false; }
void S9xToggleSoundChannel(int) {}
std::string S9xGetFilenameInc(std::string, s9x_getdirtype) { return ""; }
const char* S9xBasename(const char* in) { return in; }
void S9xExtraUsage() {}
bool8 S9xOpenSoundDevice() { return TRUE; }
bool S9xPollAxis(unsigned int, short*) { return false; }
void S9xParseArg(char**, int&, int) {}
void S9xExit() {}
bool S9xPollPointer(unsigned int, short*, short*) { return false; }
void S9xMessage(int, int, const char*) {}
bool8 S9xOpenSnapshotFile(const char* filepath, bool8 read_only, STREAM* file) {
  *file = OPEN_STREAM(filepath, read_only ? "rb" : "wb");
  return (*file != nullptr) ? TRUE : FALSE;
}
void S9xCloseSnapshotFile(STREAM file) { CLOSE_STREAM(file); }
void S9xAutoSaveSRAM() {}

namespace smrpg {

Engine::Engine() {
  top_.assign(256 * 224, 0);
}

Engine::~Engine() {
  flush();
}

RomCheck Engine::checkRom(const uint8_t* data, size_t size) {
  if (!data) return RomCheck::WrongSize;
  size_t off = 0;
  if (size == ram::kRomSize + 512) {
    off = 512;
  } else if (size != ram::kRomSize) {
    return RomCheck::WrongSize;
  }
  const uint8_t* rom = data + off;
  // Check SNES LoROM internal header for "SUPER MARIO RPG" and SA-1 cartridge type (0x35).
  if (std::memcmp(rom + ram::kHeaderTitleOff, "SUPER MARIO RPG", 15) != 0) {
    return RomCheck::WrongGame;
  }
  if (rom[ram::kHeaderRomTypeOff] != 0x35) {
    return RomCheck::WrongGame;
  }
  // Verify USA unmodified CRC32 (0x1B8A0625).
  uint32_t c = crc32(rom, ram::kRomSize);
  if (c != ram::kRomCrc32Usa) {
    return RomCheck::WrongGame;
  }
  return RomCheck::Ok;
}

bool Engine::loadRom(const uint8_t* data, size_t size, const std::string& saveDir) {
  if (checkRom(data, size) != RomCheck::Ok) return false;

  size_t off = (size == ram::kRomSize + 512) ? 512 : 0;
  rom_.assign(data + off, data + off + ram::kRomSize);
  saveDir_ = saveDir;
  gSaveDir = saveDir;
  srmPath_ = saveDir.empty() ? "" : (saveDir + "/smrpg.srm");
  metaPath_ = saveDir.empty() ? "" : (saveDir + "/smrpg.meta");

  initSnes9xOnce();

  if (!Memory.LoadROMMem(rom_.data(), static_cast<uint32>(rom_.size()), "smrpg.sfc")) {
    return false;
  }
  Memory.ClearSRAM();

  size_t sramBytes = sramSize();
  std::vector<uint8_t> existing;
  if (!srmPath_.empty() && readFile(srmPath_, existing) && existing.size() == sramBytes) {
    std::memcpy(Memory.SRAM, existing.data(), sramBytes);
  }
  lastSram_.assign(Memory.SRAM, Memory.SRAM + sramBytes);

  loadPlayTime();
  S9xAPUSetClockScale(1.0);
  S9xClearSamples();

  loaded_ = true;
  frame_ = 0;
  flushTimer_ = 0;
  releaseAll();
  readState();
  return true;
}

void Engine::setButton(int button, bool pressed) {
  if (button < 0 || button >= kButtonCount) return;
  held_[button] = pressed;
  if (loaded_) {
    S9xReportButton(kPadBase + button, pressed);
  }
}

void Engine::releaseAll() {
  for (int i = 0; i < kButtonCount; i++) {
    held_[i] = false;
    if (loaded_) S9xReportButton(kPadBase + i, false);
  }
}

void Engine::setApuClockScale(double scale) {
  if (loaded_) S9xAPUSetClockScale(scale);
}

void Engine::runFrame(bool shown) {
  if (!loaded_) return;
  gOutRgb = &top_;
  gOutW = &topW_;
  gOutH = &topH_;
  gShowFrame = shown;
  IPPU.RenderThisFrame = shown ? TRUE : FALSE;

  S9xMainLoop();
  frame_++;
  if (snap_.inGame) inGameFrames_++;

  if (++flushTimer_ >= 180) {
    flushTimer_ = 0;
    flush(false);
  }
  if (shown) {
    readState();
  }
}

void Engine::audio(int16_t* interleavedStereo, int frames) {
  if (!interleavedStereo || frames <= 0) return;
  int sampleCount = frames * 2;
  if (!loaded_) {
    std::memset(interleavedStereo, 0, static_cast<size_t>(sampleCount) * sizeof(int16_t));
    return;
  }
  int avail = S9xGetSampleCount();
  if (avail >= sampleCount) {
    S9xMixSamples(reinterpret_cast<uint8*>(interleavedStereo), sampleCount);
    // Keep ring from drifting far ahead if fast-forward handshake produced bursts.
    int excess = S9xGetSampleCount();
    if (excess > 4096) {
      std::vector<int16_t> trash(static_cast<size_t>(excess - 1600));
      S9xMixSamples(reinterpret_cast<uint8*>(trash.data()), static_cast<int>(trash.size()));
    }
  } else if (avail > 0) {
    int take = avail & ~1;
    S9xMixSamples(reinterpret_cast<uint8*>(interleavedStereo), take);
    std::memset(interleavedStereo + take, 0, static_cast<size_t>(sampleCount - take) * sizeof(int16_t));
  } else {
    std::memset(interleavedStereo, 0, static_cast<size_t>(sampleCount) * sizeof(int16_t));
  }
}

int Engine::drainAudio(int16_t* interleavedStereo, int maxFrames) {
  if (!loaded_ || !interleavedStereo || maxFrames <= 0) return 0;
  int availSamples = S9xGetSampleCount();
  int availFrames = availSamples / 2;
  if (availFrames <= 0) return 0;
  int takeFrames = std::min(availFrames, maxFrames);
  S9xMixSamples(reinterpret_cast<uint8*>(interleavedStereo), takeFrames * 2);
  return takeFrames;
}

void Engine::updateDynamicAudioRate(int emptyFrames, int bufferFrames) {
  if (!loaded_ || bufferFrames <= 0) return;
  int clamped = std::max(0, std::min(emptyFrames, bufferFrames));
  S9xUpdateDynamicRate(clamped, bufferFrames);
}

void Engine::clearAudio() {
  if (loaded_) S9xClearSamples();
}

const uint8_t* Engine::wram() const {
  return loaded_ ? Memory.RAM : nullptr;
}

const uint8_t* Engine::sram() const {
  return loaded_ ? Memory.SRAM : nullptr;
}

size_t Engine::sramSize() const {
  if (!gSnes9xInited) return 0x8000;
  return Memory.SRAMSize ? static_cast<size_t>(Memory.SRAMMask + 1) : 0x8000;
}

uint8_t Engine::ram8(uint32_t adr) const {
  if (!loaded_) return 0;
  if (adr >= 0x7E0000u && adr <= 0x7FFFFFu) adr -= 0x7E0000u;
  if (adr >= 0x20000u) return 0;
  return Memory.RAM[adr];
}

uint16_t Engine::ram16(uint32_t adr) const {
  return static_cast<uint16_t>(ram8(adr)) | (static_cast<uint16_t>(ram8(adr + 1)) << 8);
}

bool Engine::canAutoRunNow() const {
  return snap_.fieldIdle;
}

void Engine::playerPos(int& worldX, int& worldY, int& screenX, int& screenY) const {
  // Mario's overworld object coordinates in WRAM ($7E:0800 object table, refined live on ROM).
  worldX = static_cast<int>(ram16(0x00800u));
  worldY = static_cast<int>(ram16(0x00802u));
  screenX = 128;
  screenY = 112;
}

std::string Engine::decodeSmrpgText(const uint8_t* p, int len, bool skipLeadingIcon) const {
  std::string out;
  out.reserve(static_cast<size_t>(len));
  int start = 0;
  if (skipLeadingIcon && len > 0) {
    // Byte 0 of SMRPG item/spell names is a menu icon glyph (0x20..0x2F or 0x3A..0x3E) when present.
    uint8_t c0 = p[0];
    if (c0 == 0x20 || (c0 >= 0x21 && c0 <= 0x2F) || (c0 >= 0x80 && c0 <= 0x9F)) {
      start = 1;
    }
  }
  for (int i = start; i < len; i++) {
    uint8_t b = p[i];
    if (b == 0x00) break;
    if (b == 0x20) {
      out.push_back(' ');
    } else if (b >= 0x30 && b <= 0x39) {
      out.push_back(static_cast<char>(b));
    } else if (b >= 0x41 && b <= 0x5A) {
      out.push_back(static_cast<char>(b));
    } else if (b >= 0x61 && b <= 0x7A) {
      out.push_back(static_cast<char>(b));
    } else {
      switch (b) {
        case 0x2A: out.push_back('.'); break;
        case 0x2B: out.push_back(':'); break;
        case 0x2C: out.push_back(','); break;
        case 0x2D: out.push_back('-'); break;
        case 0x2E: out.push_back('.'); break;
        case 0x2F: out.push_back('/'); break;
        case 0x3A: out.push_back('~'); break;
        case 0x3F: out.push_back('?'); break;
        case 0x7B: out.push_back('!'); break;
        case 0x7C: out.push_back('#'); break;
        case 0x7D: out.push_back('-'); break;
        case 0x7E: out.push_back('\''); break;
        case 0x80: out.push_back(':'); break;
        case 0x81: out.push_back('.'); break;
        case 0x82: case 0x83: out.push_back('"'); break;
        case 0x8E: out.push_back(':'); break;
        case 0x8F: out.push_back(';'); break;
        case 0x90: out.push_back('<'); break;
        case 0x91: out.push_back('>'); break;
        case 0x93: out.push_back('#'); break;
        case 0x94: out.push_back('+'); break;
        case 0x95: out.push_back('x'); break;
        case 0x96: out.push_back('%'); break;
        case 0x9A: out.push_back('*'); break;
        case 0x9B: out.push_back('\''); break;
        case 0x9C: out.push_back('&'); break;
        default: break;
      }
    }
  }
  while (!out.empty() && out.back() == ' ') out.pop_back();
  return out;
}

std::string Engine::charName(int id) const {
  if (rom_.size() < ram::kRomSize || id < 0 || id >= ram::kCharCount) return "";
  uint32_t off = ram::kCharNamesRom + static_cast<uint32_t>(id * ram::kCharNameLen);
  return decodeSmrpgText(&rom_[off], ram::kCharNameLen, false);
}

int Engine::itemIcon(int id) const {
  if (rom_.size() < ram::kRomSize || id < 0 || id >= 256) return 0;
  uint32_t off = ram::kItemNamesRom + static_cast<uint32_t>(id * ram::kItemNameLen);
  uint8_t c0 = rom_[off];
  return (c0 != 0x20 && c0 != 0x00) ? static_cast<int>(c0) : 0;
}

std::string Engine::itemName(int id) const {
  if (rom_.size() < ram::kRomSize || id < 0 || id >= 256 || id == 0xFF) return "";
  uint32_t off = ram::kItemNamesRom + static_cast<uint32_t>(id * ram::kItemNameLen);
  return decodeSmrpgText(&rom_[off], ram::kItemNameLen, true);
}

int Engine::itemKind(int id) const {
  if (rom_.size() < ram::kRomSize || id < 0 || id >= 256) return 3;
  uint32_t off = ram::kItemStatsRom + static_cast<uint32_t>(id * ram::kItemStatStride);
  return rom_[off] & 0x03;  // 0=Weapon, 1=Armor, 2=Accessory, 3=Item
}

int Engine::itemPrice(int id) const {
  if (rom_.size() < ram::kRomSize || id < 0 || id >= 256) return 0;
  uint32_t off = ram::kItemPricesRom + static_cast<uint32_t>(id * 2);
  return static_cast<int>(rom_[off]) | (static_cast<int>(rom_[off + 1]) << 8);
}

SpellInfo Engine::spellInfo(int id) const {
  SpellInfo info;
  info.id = id;
  if (rom_.size() < ram::kRomSize || id < 0 || id >= 128) return info;
  uint32_t nameOff = ram::kSpellNamesRom + static_cast<uint32_t>(id * ram::kSpellNameLen);
  info.name = decodeSmrpgText(&rom_[nameOff], ram::kSpellNameLen, true);
  uint32_t statOff = ram::kSpellStatsRom + static_cast<uint32_t>(id * ram::kSpellStatStride);
  info.usableOverworld = (rom_[statOff + 0] & 0x80) != 0;
  info.fpCost = rom_[statOff + 2];
  uint8_t elemBits = rom_[statOff + 4] & 0xF0;
  switch (elemBits) {
    case 0x10: info.element = 0; break;  // Ice
    case 0x20: info.element = 1; break;  // Thunder
    case 0x40: info.element = 2; break;  // Fire
    case 0x80: info.element = 3; break;  // Jump
    default:   info.element = 4; break;  // None
  }
  info.magicPower = rom_[statOff + 5];
  return info;
}

std::string Engine::monsterName(int id) const {
  if (rom_.size() < ram::kRomSize || id < 0 || id >= 256) return "";
  uint32_t off = ram::kMonsterNamesRom + static_cast<uint32_t>(id * ram::kMonsterNameLen);
  return decodeSmrpgText(&rom_[off], ram::kMonsterNameLen, false);
}

std::vector<uint8_t> Engine::descFont() const {
  // 128 glyphs * 16 bytes (8x8 2bpp) + 128 width bytes = 2176 bytes.
  if (rom_.size() < ram::kRomSize) return {};
  std::vector<uint8_t> out(128 * 16 + 128);
  std::memcpy(out.data(), &rom_[ram::kDescFontGfxRom], 128 * 16);
  std::memcpy(out.data() + 128 * 16, &rom_[ram::kDescFontWidthsRom], 128);
  return out;
}

std::vector<uint8_t> Engine::menuFont() const {
  // 128 glyphs * 24 bytes (8x12 2bpp) + 128 width bytes = 3200 bytes.
  if (rom_.size() < ram::kRomSize) return {};
  std::vector<uint8_t> out(128 * 24 + 128);
  std::memcpy(out.data(), &rom_[ram::kMenuFontGfxRom], 128 * 24);
  std::memcpy(out.data() + 128 * 24, &rom_[ram::kMenuFontWidthsRom], 128);
  return out;
}

const char* Engine::areaName(int id) {
  if (id >= 0 && id < kAreaNameCount) return kAreaNames[id];
  return "";
}

void Engine::readState() {
  Snapshot s;
  s.frame = frame_;
  if (!loaded_ || rom_.size() < ram::kRomSize) {
    snap_ = std::move(s);
    return;
  }

  // Helper to fetch signed item stat bonuses from ROM.
  auto addEquipStats = [&](int itemId, Member& m) {
    if (itemId < 0 || itemId >= 255) return;
    uint32_t off = ram::kItemStatsRom + static_cast<uint32_t>(itemId * ram::kItemStatStride);
    m.totalSpeed     += static_cast<int8_t>(rom_[off + 9]);
    m.totalAttack    += static_cast<int8_t>(rom_[off + 10]);
    m.totalDefense   += static_cast<int8_t>(rom_[off + 11]);
    m.totalMgAttack  += static_cast<int8_t>(rom_[off + 12]);
    m.totalMgDefense += static_cast<int8_t>(rom_[off + 13]);
  };

  // Read all 5 characters ($7F:F800 + i * 20).
  for (int i = 0; i < ram::kCharCount; i++) {
    uint32_t base = ram::kCharBase + static_cast<uint32_t>(i * ram::kCharStride);
    Member& m = s.chars[i];
    m.id = i;
    m.name = charName(i);
    m.level = ram8(base + ram::kCharLevel);
    m.hp = ram16(base + ram::kCharHp);
    m.maxHp = ram16(base + ram::kCharMaxHp);
    m.speed = ram8(base + ram::kCharSpeed);
    m.baseAttack = ram8(base + ram::kCharAttack);
    m.baseDefense = ram8(base + ram::kCharDefense);
    m.baseMgAttack = ram8(base + ram::kCharMgAttack);
    m.baseMgDefense = ram8(base + ram::kCharMgDefense);
    m.exp = ram16(base + ram::kCharExp);
    m.weapon = ram8(base + ram::kCharWeapon);
    m.armor = ram8(base + ram::kCharArmor);
    m.accessory = ram8(base + ram::kCharAccessory);
    m.magicMask = static_cast<uint32_t>(ram16(base + ram::kCharMagicMask)) |
                  (static_cast<uint32_t>(ram16(base + ram::kCharMagicMask + 2)) << 16);

    m.totalSpeed = m.speed;
    m.totalAttack = m.baseAttack;
    m.totalDefense = m.baseDefense;
    m.totalMgAttack = m.baseMgAttack;
    m.totalMgDefense = m.baseMgDefense;
    addEquipStats(m.weapon, m);
    addEquipStats(m.armor, m);
    addEquipStats(m.accessory, m);

    // EXP needed to reach next level from ROM table at 0x3A1AFF.
    if (m.level >= 1 && m.level < ram::kMaxLevel) {
      uint32_t expOff = ram::kLevelExpTableRom + static_cast<uint32_t>((m.level - 1) * 2);
      int nextTotal = static_cast<int>(rom_[expOff]) | (static_cast<int>(rom_[expOff + 1]) << 8);
      m.expNext = std::max(0, nextTotal - m.exp);
    } else {
      m.expNext = 0;
    }
    m.recruited = (m.level >= 1 && m.level <= 30 && m.maxHp >= 10 && m.maxHp <= 999);
  }

  // Mario is valid when a real save / new game is active.
  const Member& mario = s.chars[0];
  s.inGame = mario.recruited && (ram8(ram::kMaxFp) > 0 || mario.maxHp >= 20);

  if (s.inGame) {
    s.coins = std::min(999, static_cast<int>(ram16(ram::kCoins)));
    s.fp = ram8(ram::kCurrentFp);
    s.maxFp = ram8(ram::kMaxFp);
    s.frogCoins = std::min(999, static_cast<int>(ram16(ram::kFrogCoins)));
    s.playSeconds = static_cast<int>(inGameFrames_ / 60);

    // Active party formation (validated against recruited members).
    bool used[5] = {};
    int pIdx = 0;
    int rIdx = 0;
    uint8_t pCount = ram8(ram::kPartyCount);
    if (pCount >= 1 && pCount <= 5) {
      for (int slot = 0; slot < 5; slot++) {
        uint8_t cid = ram8(ram::kPartySlots + slot);
        if (cid < 5 && !used[cid] && s.chars[cid].recruited) {
          used[cid] = true;
          if (pIdx < 3) s.party[pIdx++] = cid;
          else if (rIdx < 2) s.reserve[rIdx++] = cid;
        }
      }
    }
    // Guarantee Mario and any recruited allies are always represented even if party slot byte differs.
    if (pIdx == 0) {
      s.party[pIdx++] = 0;
      used[0] = true;
    }
    for (int i = 0; i < 5; i++) {
      if (!used[i] && s.chars[i].recruited) {
        // Note: SMRPG initializes some unrecruited character defaults in WRAM on new game;
        // once verified on live ROM we tighten recruited detection using party-joined flags.
        if (pIdx < 3 && i == 0) s.party[pIdx++] = i;
        else if (rIdx < 2) s.reserve[rIdx++] = i;
      }
    }

    // Consumable items ($7F:F882, 29 slots) — group duplicates cleanly while preserving order.
    std::map<int, size_t> itemIndex;
    for (int i = 0; i < ram::kItemInvCount; i++) {
      uint8_t id = ram8(ram::kItemInvBase + i);
      if (id == 0xFF || id == 0x00) continue;
      auto it = itemIndex.find(id);
      if (it == itemIndex.end()) {
        itemIndex[id] = s.items.size();
        s.items.push_back(ItemEntry{id, 1, 3});
      } else {
        s.items[it->second].count++;
      }
    }

    // Equipment bag ($7F:F864, 30 slots).
    std::map<int, size_t> equipIndex;
    for (int i = 0; i < ram::kEquipInvCount; i++) {
      uint8_t id = ram8(ram::kEquipInvBase + i);
      if (id == 0xFF || id == 0x00) continue;
      auto it = equipIndex.find(id);
      if (it == equipIndex.end()) {
        equipIndex[id] = s.equipment.size();
        s.equipment.push_back(ItemEntry{id, 1, itemKind(id)});
      } else {
        s.equipment[it->second].count++;
      }
    }

    // Special / Key items ($7F:F8A0, 15 slots).
    for (int i = 0; i < ram::kSpecialInvCount; i++) {
      uint8_t id = ram8(ram::kSpecialInvBase + i);
      if (id == 0xFF || id == 0x00) continue;
      s.specialItems.push_back(ItemEntry{id, 1, 4});
    }

    // Current area / room ID.
    int room = static_cast<int>(ram16(ram::kCurrentRoom));
    if (room >= 0 && room < kAreaNameCount) {
      s.location = room;
      s.locationName = areaName(room);
    }

    // Star pieces & hidden chests (refined on live ROM verification).
    s.starPieces = std::min(7, static_cast<int>(ram8(ram::kStarPiecesByte) & 0x07));
    s.hiddenChests = std::min(39, static_cast<int>(ram8(ram::kHiddenChestsByte)));

    // Scene detection.
    s.scene = Scene::Field;
    s.fieldIdle = true;
  } else {
    s.scene = (frame_ < 120) ? Scene::Boot : Scene::Title;
    s.fieldIdle = false;
  }

  snap_ = std::move(s);
}

void Engine::flush(bool forcePlayTime) {
  if (!loaded_ || srmPath_.empty() || !Memory.SRAM) return;
  bool sramDirty = false;
  size_t sz = sramSize();
  if (lastSram_.size() != sz || std::memcmp(Memory.SRAM, lastSram_.data(), sz) != 0) {
    if (writeFile(srmPath_, Memory.SRAM, sz)) {
      lastSram_.assign(Memory.SRAM, Memory.SRAM + sz);
      sramDirty = true;
    }
  }
  if (sramDirty || forcePlayTime) {
    savePlayTime();
  }
}

void Engine::loadPlayTime() {
  inGameFrames_ = 0;
  if (metaPath_.empty()) return;
  std::ifstream f(metaPath_);
  if (f) f >> inGameFrames_;
}

void Engine::savePlayTime() const {
  if (metaPath_.empty()) return;
  std::string txt = std::to_string(inGameFrames_) + "\n";
  writeFile(metaPath_, txt.data(), txt.size());
}

std::string Engine::statePath(int slot) const {
  if (saveDir_.empty()) return "";
  if (slot == 0) return saveDir_ + "/resume.state";
  return saveDir_ + "/slot" + std::to_string(slot) + ".state";
}

void Engine::suspend() {
  if (!loaded_) return;
  flush();
  saveState(0);
}

bool Engine::resumeAvailable() const {
  return hasState(0);
}

bool Engine::resume() {
  if (!loaded_ || !hasState(0)) return false;
  bool ok = loadState(0);
  if (ok) {
    std::string p = statePath(0);
    std::remove(p.c_str());
  }
  return ok;
}

bool Engine::saveState(int slot) {
  if (!loaded_) return false;
  std::string p = statePath(slot);
  if (p.empty()) return false;
  bool ok = (S9xFreezeGame(p.c_str()) == TRUE);
  if (ok) savePlayTime();
  return ok;
}

bool Engine::loadState(int slot) {
  if (!loaded_) return false;
  std::string p = statePath(slot);
  if (p.empty()) return false;
  bool ok = (S9xUnfreezeGame(p.c_str()) == TRUE);
  if (ok) {
    S9xClearSamples();
    readState();
  }
  return ok;
}

bool Engine::hasState(int slot) const {
  std::string p = statePath(slot);
  if (p.empty()) return false;
  std::ifstream f(p, std::ios::binary);
  return bool(f);
}

int Engine::importSave(const uint8_t* data, size_t size) {
  if (!loaded_ || !data || !Memory.SRAM) return 2;
  size_t expected = sramSize();
  if (size != expected) return 1;
  if (!srmPath_.empty()) {
    std::vector<uint8_t> old;
    if (readFile(srmPath_, old)) {
      writeFile(srmPath_ + ".before-import", old.data(), old.size());
    }
    if (!writeFile(srmPath_, data, size)) return 2;
  }
  std::memcpy(Memory.SRAM, data, size);
  lastSram_.assign(data, data + size);
  S9xSoftReset();
  S9xClearSamples();
  readState();
  return 0;
}

void Engine::reset() {
  if (!loaded_) return;
  S9xSoftReset();
  S9xClearSamples();
  releaseAll();
  readState();
}

}  // namespace smrpg
