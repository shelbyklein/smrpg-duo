// Headless verification CLI for SMRPGDuo: boots a user-supplied Super Mario RPG (USA) ROM,
// steps scripted inputs, dumps live WRAM / ROM tables, and writes PNG screenshots.
#include "smrpg_engine.h"

#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb_image_write.h"

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <string>
#include <vector>

static void savePng(const std::string& path, const uint32_t* rgb32, int w, int h) {
  std::vector<uint8_t> rgb(static_cast<size_t>(w * h * 3));
  for (int i = 0; i < w * h; i++) {
    uint32_t c = rgb32[i];
    rgb[i * 3 + 0] = static_cast<uint8_t>((c >> 16) & 0xFF);
    rgb[i * 3 + 1] = static_cast<uint8_t>((c >> 8) & 0xFF);
    rgb[i * 3 + 2] = static_cast<uint8_t>(c & 0xFF);
  }
  stbi_write_png(path.c_str(), w, h, 3, rgb.data(), w * 3);
}

int main(int argc, char** argv) {
  if (argc < 2) {
    std::fprintf(stderr, "Usage: %s <smrpg.sfc> [frames=300] [out.png]\n", argv[0]);
    return 1;
  }
  std::string romPath = argv[1];
  int frames = (argc >= 3) ? std::atoi(argv[2]) : 300;
  std::string outPng = (argc >= 4) ? argv[3] : "tools/headless/out/frame.png";

  std::ifstream f(romPath, std::ios::binary | std::ios::ate);
  if (!f) {
    std::fprintf(stderr, "Cannot open ROM: %s\n", romPath.c_str());
    return 2;
  }
  auto sz = f.tellg();
  std::vector<uint8_t> rom(static_cast<size_t>(sz));
  f.seekg(0);
  f.read(reinterpret_cast<char*>(rom.data()), sz);

  auto check = smrpg::Engine::checkRom(rom.data(), rom.size());
  if (check != smrpg::RomCheck::Ok) {
    std::fprintf(stderr, "ROM check failed (code %d)\n", static_cast<int>(check));
    return 3;
  }

  smrpg::Engine eng;
  if (!eng.loadRom(rom.data(), rom.size(), "tools/headless/out")) {
    std::fprintf(stderr, "Engine::loadRom failed\n");
    return 4;
  }

  std::printf("Loaded Super Mario RPG (USA)!\n");
  std::printf("ROM Char names: ");
  for (int i = 0; i < 5; i++) std::printf("[%d]=%s ", i, eng.charName(i).c_str());
  std::printf("\nROM Sample items: [5]=%s [96]=%s [97]=%s\n",
              eng.itemName(5).c_str(), eng.itemName(96).c_str(), eng.itemName(97).c_str());
  std::printf("ROM Sample spells: [0]=%s (%dFP) [1]=%s (%dFP) [6]=%s (%dFP)\n",
              eng.spellInfo(0).name.c_str(), eng.spellInfo(0).fpCost,
              eng.spellInfo(1).name.c_str(), eng.spellInfo(1).fpCost,
              eng.spellInfo(6).name.c_str(), eng.spellInfo(6).fpCost);
  std::printf("ROM Sample monsters: [0]=%s [1]=%s [2]=%s\n",
              eng.monsterName(0).c_str(), eng.monsterName(1).c_str(), eng.monsterName(2).c_str());

  std::vector<int16_t> audioBuf(800 * 2);
  for (int i = 0; i < frames; i++) {
    eng.runFrame(i == frames - 1);
    eng.audio(audioBuf.data(), 800);
  }

  savePng(outPng, eng.topPixels(), eng.topW(), eng.topH());
  const auto& s = eng.snapshot();
  std::printf("Ran %d frames -> %s (%dx%d), inGame=%d, FP=%d/%d, Coins=%d, FrogCoins=%d\n",
              frames, outPng.c_str(), eng.topW(), eng.topH(),
              s.inGame ? 1 : 0, s.fp, s.maxFp, s.coins, s.frogCoins);
  return 0;
}
