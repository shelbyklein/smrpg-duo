// SMRPGDuo core: runs the player's own Super Mario RPG (USA) SNES ROM on Snes9x (SA-1)
// and reads live WRAM + ROM tables for the iPhone Duo companion screen.
// No game content is bundled: names, stats, items, specials, monsters, and fonts
// are read at runtime from the user's own ROM.
#pragma once
#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

namespace smrpg {

// SNES pad bit order (identical to ChronoDuo / EarthboundDuo).
enum Button { kB, kY, kSelect, kStart, kUp, kDown, kLeft, kRight, kA, kX, kL, kR, kButtonCount };

enum class RomCheck { Ok, WrongSize, WrongGame };

enum class Scene { Boot, Title, Field, WorldMap, Battle, Menu, Other };

struct SpellInfo {
  int id = 0;            // 0..26 player special ID
  std::string name;
  int fpCost = 0;
  int magicPower = 0;
  int element = 4;       // 0=Ice, 1=Thunder, 2=Fire, 3=Jump, 4=None
  bool usableOverworld = false;
};

struct Member {
  int id = -1;           // 0 Mario, 1 Toadstool, 2 Bowser, 3 Geno, 4 Mallow
  std::string name;
  int hp = 0, maxHp = 0;
  int level = 0, exp = 0, expNext = 0;
  int speed = 0, baseAttack = 0, baseDefense = 0, baseMgAttack = 0, baseMgDefense = 0;
  int totalSpeed = 0, totalAttack = 0, totalDefense = 0, totalMgAttack = 0, totalMgDefense = 0;
  int weapon = 0xFF, armor = 0xFF, accessory = 0xFF;  // item IDs (0xFF = none)
  uint32_t magicMask = 0;  // bit s = knows spell s
  bool recruited = false;
};

struct ItemEntry {
  int id = 0;
  int count = 0;         // grouped count for consumables, or 1 per slot
  int kind = 3;          // 0=Weapon, 1=Armor, 2=Accessory, 3=Item, 4=Special
};

struct Enemy {
  int slot = 0;
  int speciesId = -1;
  int hp = 0, maxHp = 0;
  std::string name;
  bool weakIce = false;
  bool weakThunder = false;
  bool weakFire = false;
  bool weakJump = false;
};

struct Snapshot {
  bool inGame = false;
  bool fieldIdle = false;
  Scene scene = Scene::Boot;
  int party[3] = {-1, -1, -1};
  int reserve[2] = {-1, -1};
  Member chars[5];
  int fp = 0, maxFp = 0;
  int coins = 0;
  int frogCoins = 0;
  int starPieces = 0;        // 0..7
  int hiddenChests = 0;      // 0..39
  int superJumpStreak = 0;   // live Super Jump combo count in battle
  int playSeconds = 0;
  int location = -1;
  std::string locationName;
  std::vector<ItemEntry> items;        // consumables
  std::vector<ItemEntry> equipment;    // unequipped gear bag
  std::vector<ItemEntry> specialItems; // key / special items
  std::vector<Enemy> enemies;
  uint64_t frame = 0;
};

class Engine {
 public:
  Engine();
  ~Engine();
  Engine(const Engine&) = delete;
  Engine& operator=(const Engine&) = delete;

  // Accepts the unmodified Super Mario RPG (USA) ROM, with or without a 512-byte copier header.
  static RomCheck checkRom(const uint8_t* data, size_t size);
  // saveDir: where battery save (smrpg.srm), resume state, and quick-save slots live.
  bool loadRom(const uint8_t* data, size_t size, const std::string& saveDir);
  bool loaded() const { return loaded_; }

  void setButton(int button, bool pressed);
  void releaseAll();

  // Inverse APU clock scale (1.0 normally; 1.0 / framesPerTick during fast-forward)
  // so Yoko Shimomura's soundtrack stays at authentic 1.0x pitch and tempo.
  void setApuClockScale(double scale);

  void runFrame(bool shown = true);
  void audio(int16_t* interleavedStereo, int frames);
  // Drains up to maxFrames of currently available 48 kHz stereo frames with zero padding.
  int drainAudio(int16_t* interleavedStereo, int maxFrames);
  // Adjusts Snes9x dynamic resampler rate using free space in the host audio ring (0..bufferFrames).
  void updateDynamicAudioRate(int emptyFrames, int bufferFrames);
  void clearAudio();

  const uint32_t* topPixels() const { return top_.data(); }  // 0x00RRGGBB
  int topW() const { return topW_; }
  int topH() const { return topH_; }

  // Game state, refreshed after every runFrame.
  const Snapshot& snapshot() const { return snap_; }
  bool fieldIdleNow() const { return snap_.fieldIdle; }
  bool canAutoRunNow() const;
  void playerPos(int& worldX, int& worldY, int& screenX, int& screenY) const;

  // ROM lookups (read live from the user's ROM).
  std::string charName(int id) const;
  std::string itemName(int id) const;
  int itemIcon(int id) const;
  int itemKind(int id) const;      // 0=Weapon, 1=Armor, 2=Accessory, 3=Item
  int itemPrice(int id) const;
  SpellInfo spellInfo(int id) const;
  std::string monsterName(int id) const;
  // SMRPG's 8x8 description font: 128 glyphs x 16 bytes (2bpp) + 128 width bytes appended.
  std::vector<uint8_t> descFont() const;
  // SMRPG's 8x12 menu font: 128 glyphs x 24 bytes (2bpp) + 128 width bytes appended.
  std::vector<uint8_t> menuFont() const;
  static const char* areaName(int id);

  // Fast-forward state.
  bool fastForward() const { return ffHold_ || ffToggle_; }
  bool fastForwardToggled() const { return ffToggle_; }
  void setFastForwardHold(bool on) { ffHold_ = on; }
  void setFastForwardToggle(bool on) { ffToggle_ = on; }
  bool toggleFastForward() { ffToggle_ = !ffToggle_; return ffToggle_; }
  int fastForwardSpeed() const { return ffSpeed_; }
  void setFastForwardSpeed(int s) { ffSpeed_ = s < 2 ? 2 : s > 6 ? 6 : s; }

  // Saves.
  void flush(bool forcePlayTime = true);
  void suspend();
  bool resumeAvailable() const;
  bool resume();
  bool saveState(int slot);
  bool loadState(int slot);
  bool hasState(int slot) const;
  // 0 ok, 1 wrong size/invalid, 2 write failed.
  int importSave(const uint8_t* data, size_t size);
  void reset();

  // Direct WRAM & BW-RAM inspection (for headless debugging & verification).
  const uint8_t* wram() const;
  const uint8_t* sram() const;
  size_t sramSize() const;
  uint8_t ram8(uint32_t adr) const;      // $7E0000-$7FFFFF or $00000-$1FFFF offset
  uint16_t ram16(uint32_t adr) const;

 private:
  void readState();
  std::string decodeSmrpgText(const uint8_t* p, int len, bool skipLeadingIcon = false) const;
  std::string statePath(int slot) const;
  void loadPlayTime();
  void savePlayTime() const;

  bool loaded_ = false;
  std::vector<uint8_t> rom_;
  std::vector<uint32_t> top_;
  int topW_ = 256;
  int topH_ = 224;
  bool ffHold_ = false, ffToggle_ = false;
  int ffSpeed_ = 3;
  bool held_[kButtonCount] = {};
  Snapshot snap_;
  uint64_t frame_ = 0;
  uint64_t inGameFrames_ = 0;
  std::string saveDir_, srmPath_, metaPath_;
  std::vector<uint8_t> lastSram_;
  int flushTimer_ = 0;
};

}  // namespace smrpg
