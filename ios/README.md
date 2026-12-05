# Mario RPG Duo — iOS Architecture Notes

- **`core/smrpg_engine.{h,cpp}` & `core/smrpg_ram.h`** — C++17 engine wrapping Snes9x (SA-1):
  - Verified Super Mario RPG (USA) ROM validation (`4 MB`, header `"SUPER MARIO RPG"`, SA-1 type `0x35`, CRC32 `0x1B8A0625`).
  - Live WRAM reader (`$7F:F800` 5×20-byte character records, `$7F:F864` equipment bag, `$7F:F882` consumables, `$7F:F8A0` special items, `$7F:F8AF` coins, `$7F:F8B1/B2` shared FP/max FP, `$7F:F8B3` frog coins) + ROM table decoders (`0x3A134D` names, `0x3A46EF`/`0x3A014D` items, `0x3A137F`/`0x3A20F1` specials, `0x3992D1`/`0x390026` monsters, `0x3A1AFF` level-up EXP, `0x37D800` 8×8 font, `0x249400` 8×12 font).
  - Inverse-clock fast-forward music via `S9xAPUSetClockScale` in `third_party/snes9x/apu/apu.cpp` with 4096-cycle `$2140–$217F` handshake lock.
- **`ios/SMRPGDuo/Bridge/SMRPGEngineBridge.{h,mm}`** — Objective-C++ bridge with dedicated 60 Hz emulation thread, lock-free 48 kHz stereo audio ring, smart Auto-Run (`Y`), OLED orbit shift, CoreHaptics triggers, and Snes9x SA-1 savestates.
- **`ios/SMRPGDuo/Views/CompanionView.swift`** — 6-tab royal-indigo pixel canvas rendered with SMRPG's ROM bitmap font.
- **`ios/SMRPGDuo/Render/ScreenMetalView.swift`** — Metal fragment shader with `Off`, `PVM`, `Trinitron`, and `Curved TV` CRT presets and live feature toggles.
