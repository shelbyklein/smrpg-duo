# Mario RPG Duo (iOS / iPhone Duo)

A dual-screen way to play **Super Mario RPG: Legend of the Seven Stars (USA)** for the SNES on **iPhone Duo** (and any iPhone or iPad): authentic SA-1 gameplay with hardware Metal CRT shaders on one screen, and a live 6-tab Super Mario RPG companion rendered in the game's own ROM bitmap font on the other.

> **No game ROMs or Nintendo / Square Enix assets are included.** Bring your own legally dumped, unmodified **Super Mario RPG: Legend of the Seven Stars (USA)** SNES ROM (4 MB `.sfc` / `.smc`, CRC32 `1b8a0625` headerless; a 512-byte copier header is also accepted).

## Highlights

### Full SA-1 Coprocessor Emulation (Snes9x Core)
- Runs Super Mario RPG's custom **SA-1** enhancement chip (10.74 MHz second 65c816, 32 KB BW-RAM, 2 KB I-RAM, CC1/CC2 DMA, Variable-Length Bit Processing, hardware multiply/divide) accurately at full 60 fps—and up to **6× fast-forward** on iPhone arm64.
- **Steady-Pitch Fast-Forward Music:** Inversely scales Snes9x's SPC700/APU clock (`1 / speed`) while locking `$2140–$217F` port handshakes to stock `1.0×` timing, so Yoko Shimomura's soundtrack keeps playing at authentic **1.0× pitch and tempo** even at `2×–6×` speed.

### 6-Tab Native Super Mario RPG Companion
Rendered on an integer pixel grid using the game's own ROM bitmap font (`0x37D800` / `0x249400`), beveled royal-indigo & Star Piece gold windows, and live WRAM + ROM tables:
- **Header HUD:** Current Area name, **7 Star Pieces** progress row, **Shared Flower Points (FP)** bar, **Coins**, and **Frog Coins**.
- **Party:** Active 3-character lineup + Reserve 2, live HP bars, total ATK/DEF/MATK/MDEF/SPD (base + equipped ROM bonuses), Weapon/Armor/Accessory, EXP/NEXT, and automatic **Battle Enemy Roster** with elemental weaknesses (`FIRE`, `ICE`, `THDR`, `JUMP`), optional Enemy HP, and Super Jump streak counter.
- **Items:** Grouped consumables (`29`-slot bag) and Special/Key items (`15`-slot bag) with real ROM names.
- **Special:** Per-character learned Special moves with real ROM names, FP costs, element tags, and concise **Timed Hit** action-command tips.
- **Equip:** Filterable unequipped gear bag (`ALL` / `WPN` / `ARM` / `ACC`) + one-tap **`MENU (X)`** shortcut.
- **Config:** Live pixel toggles for Controls (`Hybrid` / `Touch` / `Pad`), Fast-Forward (`2X` / `3X` / `4X` / `6X`), CRT (`OFF` / `PVM` / `CRT` / `TV`), Auto-Run, Enemy HP, and Screen Swap.
- **Save:** 3 one-tap **Quick Save / Load** slots + Adventure summary (Star Pieces, Hidden Chests, Coins, Frog Coins, Play Time).

### Hardware Metal CRT Shaders & iPhone Duo Layouts
- Live CRT presets (`Off`, `PVM`, `Trinitron`, `Curved TV`) plus individual toggles for **Scanlines**, **Phosphor Mask**, **Glow / Bloom**, and **Tube Curvature**, plus 2 px OLED orbit shift and idle dimming.
- Full support for **Unfolded Duo Portrait / Clamshell** (framed 50/50 hinge seam with `UIHingeInteraction`), **Unfolded Duo Landscape** (book mode), **Closed Cover Portrait**, and **Closed Cover Landscape** (zero-overlap game + slim bottom rail).

### SMRPG-First Touch & Gamepad Controls
- **Hybrid bottom deck:** Containerless floating-origin **8-way isometric-friendly analog thumbstick**, zero-latency **`Jump / B`** and Star Gold **`OK / A`** pads for crisp **Timed Hits**, plus compact **`Y (Spcl)`** and **`X (Item)`** chips for effortless 4-button battle diamond input.
- **Smart Auto-Run:** Automatically holds `Y` while moving on the field and releases cleanly in menus and battles.
- **Controllers:** Full MFi, DualSense, Xbox, Switch Pro, and PlayCase support (`L2` cycles companion tabs, `R2` holds fast-forward, right stick scrolls companion lists).

## Build from Source

Requires macOS, Xcode 16+, and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```bash
# Build an unsigned arm64 Release IPA (outputs ios/build/SMRPGDuo-v1.0.ipa)
ios/tools/build-ipa.sh

# Build and run in the iOS Simulator (optionally auto-loading a local ROM)
ios/tools/sim.sh preview -SMRPGDuoPreview 1 -SMRPGRom /path/to/smrpg.sfc

# Build Release, install, and launch on a connected iOS device
DUO_DEVICE_ID=<udid> ios/tools/device.sh

# Headless C++ runner for SA-1, RAM, and ROM table verification
tools/headless/build.sh
```

## License & Credits

- App and companion engine released under the [MIT License](LICENSE). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for third-party notices (including [Snes9x](third_party/snes9x/LICENSE)).
- **Super Mario RPG: Legend of the Seven Stars** is the property of Nintendo and Square Enix. No ROMs, game code, fonts, or copyrighted assets are distributed with this project.
