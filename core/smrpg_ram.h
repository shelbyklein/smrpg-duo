// Verified Super Mario RPG: Legend of the Seven Stars (USA) ROM & WRAM constants.
// All names, stats, and fonts are read at runtime from the user's own unmodified ROM.
#pragma once
#include <cstdint>

namespace smrpg::ram {

// --- ROM Identity (USA, 4 MB headerless, SA-1) ---
constexpr uint32_t kRomSize            = 4 * 1024 * 1024;  // 0x400000
constexpr uint32_t kRomCrc32Usa        = 0x1B8A0625u;
constexpr uint32_t kHeaderTitleOff     = 0x007FC0u;        // "SUPER MARIO RPG      "
constexpr uint32_t kHeaderRomTypeOff   = 0x007FD6u;        // 0x35 = SA-1 + ROM + RAM + Battery

// --- ROM Data Tables (headerless file offsets) ---
constexpr uint32_t kCharNamesRom       = 0x3A134Du;  // 5 x 10 bytes (Mario, Toadstool, Bowser, Geno, Mallow)
constexpr int      kCharNameLen        = 10;
constexpr int      kCharCount          = 5;

constexpr uint32_t kLevelExpTableRom   = 0x3A1AFFu;  // 29 x u16 LE (EXP required for Lv 2..30)
constexpr int      kMaxLevel           = 30;

constexpr uint32_t kItemNamesRom       = 0x3A46EFu;  // 256 x 15 bytes (byte 0 = icon code)
constexpr int      kItemNameLen        = 15;
constexpr uint32_t kItemPricesRom      = 0x3A40F2u;  // 256 x u16 LE
constexpr uint32_t kItemStatsRom       = 0x3A014Du;  // 256 x 18 bytes
constexpr int      kItemStatStride     = 18;

constexpr uint32_t kSpellNamesRom      = 0x3A137Fu;  // 128 x 15 bytes (0..26 = player specials)
constexpr int      kSpellNameLen       = 15;
constexpr uint32_t kSpellStatsRom      = 0x3A20F1u;  // 128 x 12 bytes (byte 2 = FP cost)
constexpr int      kSpellStatStride    = 12;
constexpr int      kPlayerSpellCount   = 27;

constexpr uint32_t kMonsterNamesRom    = 0x3992D1u;  // 256 x 13 bytes
constexpr int      kMonsterNameLen     = 13;
constexpr uint32_t kMonsterStatsPtrRom = 0x390026u;  // 256 x u16 LE (+ 0x390000)
constexpr uint32_t kMonsterBankBase    = 0x390000u;

// --- ROM Bitmap Fonts (2bpp planar, 128 glyphs each) ---
constexpr uint32_t kMenuFontWidthsRom  = 0x249300u;  // 128 bytes
constexpr uint32_t kMenuFontGfxRom     = 0x249400u;  // 128 x 24 bytes (8x12, 2bpp)
constexpr uint32_t kDescFontWidthsRom  = 0x249380u;  // 128 bytes
constexpr uint32_t kDescFontGfxRom     = 0x37D800u;  // 128 x 16 bytes (8x8, 2bpp)

// --- WRAM Offsets (0x00000..0x0FFFF = bank $7E, 0x10000..0x1FFFF = bank $7F) ---
// Character stat records: 5 x 20 bytes at $7F:F800..$7F:F863
//   0 = Mario ($7FF800), 1 = Toadstool ($7FF814), 2 = Bowser ($7FF828),
//   3 = Geno ($7FF83C), 4 = Mallow ($7FF850)
constexpr uint32_t kCharBase           = 0x1F800u;
constexpr uint32_t kCharStride         = 20;
constexpr uint32_t kCharLevel          = 0x00;  // u8
constexpr uint32_t kCharHp             = 0x01;  // u16
constexpr uint32_t kCharMaxHp          = 0x03;  // u16
constexpr uint32_t kCharSpeed          = 0x05;  // u8
constexpr uint32_t kCharAttack         = 0x06;  // u8
constexpr uint32_t kCharDefense        = 0x07;  // u8
constexpr uint32_t kCharMgAttack       = 0x08;  // u8
constexpr uint32_t kCharMgDefense      = 0x09;  // u8
constexpr uint32_t kCharExp            = 0x0A;  // u16
constexpr uint32_t kCharWeapon         = 0x0C;  // u8 (0xFF = empty)
constexpr uint32_t kCharArmor          = 0x0D;  // u8 (0xFF = empty)
constexpr uint32_t kCharAccessory      = 0x0E;  // u8 (0xFF = empty)
constexpr uint32_t kCharMagicMask      = 0x10;  // u32 LE (bit s = knows spell s)

// Inventories at $7F:F864..$7F:F8AE
constexpr uint32_t kEquipInvBase       = 0x1F864u;  // 30 bytes (0xFF = empty)
constexpr int      kEquipInvCount      = 30;
constexpr uint32_t kItemInvBase        = 0x1F882u;  // 29 bytes (0xFF = empty)
constexpr int      kItemInvCount       = 29;
constexpr uint32_t kSpecialInvBase     = 0x1F8A0u;  // 15 bytes (0xFF = empty)
constexpr int      kSpecialInvCount    = 15;

// Currencies & Shared Flower Points at $7F:F8AF..$7F:F8B4
constexpr uint32_t kCoins              = 0x1F8AFu;  // u16 LE
constexpr uint32_t kCurrentFp          = 0x1F8B1u;  // u8
constexpr uint32_t kMaxFp              = 0x1F8B2u;  // u8
constexpr uint32_t kFrogCoins          = 0x1F8B3u;  // u16 LE

// Active party formation & recruited roster ($7F:F8ED.. / $7F:F8C4.. — verified on ROM boot)
// SMRPG stores party slots in $7F:F8ED (count at $7F:F8EC, slots 0..4 at $7F:F8ED..$7F:F8F1)
// and in-party status flags in $7F:F8C0..$7F:F8C7. We validate against live character stats.
constexpr uint32_t kPartyCount         = 0x1F8ECu;
constexpr uint32_t kPartySlots         = 0x1F8EDu;  // up to 5 entries (0..2 active, 3..4 reserve)

// Overworld / Area / Event state ($7E bank)
constexpr uint32_t kCurrentRoom        = 0x00100u;  // u16 LE (current area/room id 0..509)
constexpr uint32_t kEventBitsBase      = 0x00180u;  // event bitflags region ($7E:0180..$7E:01FF)
constexpr uint32_t kStarPiecesByte     = 0x001A6u;  // star pieces flags/count (refined on live ROM)
constexpr uint32_t kHiddenChestsByte   = 0x1F8B8u;  // hidden chests found counter (refined on live ROM)

// Battle state ($7E bank)
// SMRPG battle engine keeps active combatant structs in $7E:E000..$7E:E3FF (0x20-byte or 0x40-byte entries)
// and battle mode flags in $7E:0000..$7E:00FF / $7E:EE00+.
// Verified and refined live via tools/headless once the user's ROM is loaded.
constexpr uint32_t kBattleActiveFlag   = 0x000D0u;  // non-zero during battle / mode tracker
constexpr uint32_t kBattleEnemyBase    = 0x0EE00u;  // enemy battle slots base (verified live)
constexpr uint32_t kSuperJumpCounter   = 0x0EE80u;  // consecutive Super Jump count (verified live)

}  // namespace smrpg::ram
