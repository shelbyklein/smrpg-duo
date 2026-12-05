// SMRPG area index -> concise display name.
static const char* const kAreaNames[] = {
  "Debug Room", // 0x000
  "", // 0x001
  "Bowser's Keep, outside", // 0x002
  "Bowser's Keep 1st time, Area 01", // 0x003
  "Bowser's Keep 1st time, Area 02", // 0x004
  "Marrymore, outside", // 0x005
  "Marrymore Inn, 2F", // 0x006
  "Marrymore Inn, 1F", // 0x007
  "Bowser's Keep, Area 09", // 0x008
  "Marrymore Inn, regular room", // 0x009
  "Bowser's Keep 1st time, Area 04", // 0x00A
  "Marrymore Inn, 3F", // 0x00B
  "Marrymore Inn, Suite room", // 0x00C
  "Barrel Volcano, falling into Volca", // 0x00D
  "Booster Hill", // 0x00E
  "Vista Hill", // 0x00F
  "Mario's Pad", // 0x010
  "Mushroom Kingdom Castle, Main Hall", // 0x011
  "Mushroom Kingdom Castle, Throne Ro", // 0x012
  "Mushroom Kingdom Castle, Stair Roo", // 0x013
  "Mushroom Kingdom Castle, Toadstool", // 0x014
  "Mushroom Kingdom Castle, branch ro", // 0x015
  "Mushroom Kingdom Castle, Guest roo", // 0x016
  "Mushroom Kingdom, before Croco, Ou", // 0x017
  "Sunken Ship, post-KC Area 15", // 0x018
  "Sunken Ship, post-KC Area 16", // 0x019
  "Sunken Ship, post-KC Area 12", // 0x01A
  "Sunken Ship, post-KC Area 13", // 0x01B
  "Sunken Ship, post-KC Area 17", // 0x01C
  "Mushroom Kingdom Castle, Throne Ro", // 0x01D
  "Mushroom Kingdom Castle, Toadstool", // 0x01E
  "Mushroom Kingdom Castle, Vault", // 0x01F
  "Mushroom Kingdom Castle, Entrance", // 0x020
  "Yo'ster Isle, entrance from Pipe V", // 0x021
  "Yo'ster Isle", // 0x022
  "Booster Tower, 7F", // 0x023
  "Booster Tower, 6F Area 04", // 0x024
  "Booster Tower, 4F", // 0x025
  "Booster Tower, 9F", // 0x026
  "Booster Tower, 5F", // 0x027
  "Booster Tower, 5F", // 0x028
  "Booster Tower, 8F Area 01", // 0x029
  "Booster Tower, 3F Area 02", // 0x02A
  "Booster Tower, 1F Area 01", // 0x02B
  "Mushroom Kingdom, before Croco, ju", // 0x02C
  "Mushroom Kingdom, before Croco, ju", // 0x02D
  "Mushroom Kingdom, before Croco, Ra", // 0x02E
  "Mushroom Kingdom, before Croco, It", // 0x02F
  "Booster Tower, 8F Area 02", // 0x030
  "Mushroom Kingdom, before Croco, In", // 0x031
  "", // 0x032
  "Mushroom Kingdom, before Croco, ru", // 0x033
  "Mushroom Kingdom, Inn", // 0x034
  "Mushroom Kingdom, before Croco, It", // 0x035
  "", // 0x036
  "Pipe Vault Entrance", // 0x037
  "Kero Sewers, Area 02", // 0x038
  "Kero Sewers, Area 03", // 0x039
  "Kero Sewers, Area 06", // 0x03A
  "Kero Sewers, Area 05", // 0x03B
  "Kero Sewers, Area 04", // 0x03C
  "Nimbus Land, outside", // 0x03D
  "Kero Sewers, Area 01", // 0x03E
  "Marrymore Scene", // 0x03F
  "Marrymore, outside", // 0x040
  "Marrymore Chapel, sanctuary", // 0x041
  "Rose Way, exit Area where Bowser's", // 0x042
  "Midas River, business transaction", // 0x043
  "Midas River, barrel jumping river", // 0x044
  "Midas River, waterfall", // 0x045
  "Midas River, 1st tunnel", // 0x046
  "Midas River, 2nd tunnel", // 0x047
  "Midas River, 3rd tunnel", // 0x048
  "Midas River, 4th tunnel", // 0x049
  "Tadpole Pond, Area 02", // 0x04A
  "Tadpole Pond, Area 01", // 0x04B
  "Bandit's Way, Area 01", // 0x04C
  "Bandit's Way, Area 03", // 0x04D
  "Bandit's Way, Area 04", // 0x04E
  "Rose Way, main Area", // 0x04F
  "Rose Way, two fast-floating platfo", // 0x050
  "Rose Way, treasure chests w/coins", // 0x051
  "Rose Way, winding path w/Crooks", // 0x052
  "Rose Town, during Bowyer outside", // 0x053
  "Rose Town, outside", // 0x054
  "Rose Town, during Bowyer Inn", // 0x055
  "Rose Town, Inn", // 0x056
  "Rose Town, Item Shop", // 0x057
  "Smithy's Final Form Defeat: Geno's", // 0x058
  "Rose Town, during Bowyer three gra", // 0x059
  "Rose Town, three grandkids' house", // 0x05A
  "Rose Town, couple's house", // 0x05B
  "Grate Guy's Casino, inside casino", // 0x05C
  "Rose Town, during Bowyer treasure", // 0x05D
  "Rose Town, treasure house", // 0x05E
  "Rose Town, during Bowyer Inn", // 0x05F
  "Rose Town, Inn", // 0x060
  "Rose Town, during Bowyer treasure", // 0x061
  "Rose Town, treasure house", // 0x062
  "Rose Town, Geno Awakens in Inn", // 0x063
  "Booster Pass, Area 01", // 0x064
  "Booster Pass, Area 02", // 0x065
  "Moleville, Outside", // 0x066
  "Smithy Factory, Area 17", // 0x067
  "Grate Guy's Casino, front door", // 0x068
  "", // 0x069
  "Grate Guy's Casino, outside", // 0x06A
  "Nimbus Castle, Area 09", // 0x06B
  "Moleville, Outside", // 0x06C
  "Nimbus Castle, Area 01", // 0x06D
  "Nimbus Castle, Area 18", // 0x06E
  "Nimbus Castle, Area 04", // 0x06F
  "Nimbus Castle, Area 17", // 0x070
  "Nimbus Castle, Area 16", // 0x071
  "Nimbus Castle, Area 10", // 0x072
  "Nimbus Castle, Area 03", // 0x073
  "Nimbus Castle, Area 02", // 0x074
  "Nimbus Castle, Area 15", // 0x075
  "Nimbus Castle, Area 05", // 0x076
  "Nimbus Castle, Area 06", // 0x077
  "Nimbus Castle, Area 13", // 0x078
  "Nimbus Castle, path after Throne R", // 0x079
  "Nimbus Castle, Area 12", // 0x07A
  "Pipe Vault, Area 01", // 0x07B
  "Pipe Vault, Area 03", // 0x07C
  "Pipe Vault, Area 04", // 0x07D
  "Pipe Vault, Area 06", // 0x07E
  "Pipe Vault, Area 02", // 0x07F
  "Pipe Vault, Area 07", // 0x080
  "Pipe Vault, Area 05", // 0x081
  "Sea, Area 02", // 0x082
  "Sea, Area 04", // 0x083
  "Sea, Area 05", // 0x084
  "Sea, Area 06", // 0x085
  "Sea, Area 03", // 0x086
  "Sea, Area 01", // 0x087
  "Sea, Area 07", // 0x088
  "Land's End, Area 01", // 0x089
  "Land's End, Area 02", // 0x08A
  "Land's End, Area 03", // 0x08B
  "Land's End, Area 01,2", // 0x08C
  "Land's End, Area 04", // 0x08D
  "Land's End, Area 05", // 0x08E
  "Pipe Vault, Goomba-thumping room", // 0x08F
  "Bowser's Keep 6-door, treasure aft", // 0x090
  "Star Hill, Area 01", // 0x091
  "Pipe Vault, Area 02 ___dummy", // 0x092
  "GAME INTRO: Midas River, water tun", // 0x093
  "GAME INTRO: Bandit's Way, Area 04", // 0x094
  "GAME INTRO: Midas River, Barrel Ju", // 0x095
  "GAME INTRO: Moleville, outside dur", // 0x096
  "GAME INTRO: Booster Hill", // 0x097
  "Marrymore Chapel, main hall", // 0x098
  "Marrymore Chapel, entrance to sanc", // 0x099
  "Marrymore Chapel, sanctuary", // 0x09A
  "Marrymore Chapel, kitchen", // 0x09B
  "Marrymore Chapel, kitchen", // 0x09C
  "Star Hill, Area 03", // 0x09D
  "Star Hill, Area 02", // 0x09E
  "Star Hill, Area 04", // 0x09F
  "Sunken Ship, Area 01", // 0x0A0
  "Sunken Ship, Area 03", // 0x0A1
  "Sunken Ship, Area 04", // 0x0A2
  "Sunken Ship, puzzle room 2", // 0x0A3
  "Sunken Ship, Area 02", // 0x0A4
  "Sunken Ship, Area 06", // 0x0A5
  "Sunken Ship, puzzle room 1", // 0x0A6
  "Sunken Ship, Area 05", // 0x0A7
  "Sunken Ship, puzzle room 3", // 0x0A8
  "Sunken Ship, Area 07", // 0x0A9
  "", // 0x0AA
  "Sunken Ship, puzzle room 4", // 0x0AB
  "Sunken Ship, puzzle room 5", // 0x0AC
  "Sunken Ship, post-KC Area 01", // 0x0AD
  "Sea, Area 08", // 0x0AE
  "Sunken Ship, post-KC Area 05", // 0x0AF
  "Sunken Ship, Area 08", // 0x0B0
  "Sunken Ship, Area 09", // 0x0B1
  "Sunken Ship, post-KC Area 04", // 0x0B2
  "Sunken Ship, post-KC Area 06", // 0x0B3
  "Sunken Ship, post-KC Area 02", // 0x0B4
  "Sunken Ship, post-KC Area 03", // 0x0B5
  "Sunken Ship, post-KC Area 07", // 0x0B6
  "Sunken Ship, post-KC Area 08", // 0x0B7
  "Sunken Ship, post-KC Area 09", // 0x0B8
  "Sunken Ship, post-KC Area 14", // 0x0B9
  "Sunken Ship, post-KC Area 18", // 0x0BA
  "Sunken Ship, post-KC Area 10", // 0x0BB
  "Sunken Ship, post-KC Area 11", // 0x0BC
  "Mario's Pipehouse", // 0x0BD
  "Mushroom Kingdom, during Mack, Out", // 0x0BE
  "Mushroom Kingdom, Outside", // 0x0BF
  "Booster Tower, 9F Area 02", // 0x0C0
  "Booster Tower, 2F Area 03", // 0x0C1
  "Booster Tower, 2F Area 02", // 0x0C2
  "Booster Tower, 6F Area 02", // 0x0C3
  "Booster Tower, 2F Area 01", // 0x0C4
  "Booster Tower, 1F Area 02", // 0x0C5
  "Booster Tower, 8F Area 03", // 0x0C6
  "Booster Tower, 9F Area 01", // 0x0C7
  "Booster Tower, 6F Area 03", // 0x0C8
  "Booster Tower, 6F Area 01", // 0x0C9
  "Booster Tower Entrance", // 0x0CA
  "Mushroom Way, Area 01", // 0x0CB
  "Mushroom Way, Area 02", // 0x0CC
  "Mushroom Way, Area 03", // 0x0CD
  "Bandit's Way, Area 05", // 0x0CE
  "Bandit's Way, Area 02", // 0x0CF
  "Seaside Town, during Yaridovich Ou", // 0x0D0
  "Seaside Town, during Yaridovich In", // 0x0D1
  "Seaside Town, during Yaridovich In", // 0x0D2
  "Seaside Town, during Yaridovich El", // 0x0D3
  "Seaside Town, during Yaridovich El", // 0x0D4
  "Seaside Town, during Yaridovich Be", // 0x0D5
  "Seaside Town, during Yaridovich We", // 0x0D6
  "Seaside Town, during Yaridovich He", // 0x0D7
  "Seaside Town, during Yaridovich Mu", // 0x0D8
  "Seaside Town, during Yaridovich Ac", // 0x0D9
  "Seaside Town, during Yaridovich Sh", // 0x0DA
  "GAME INTRO: Sea, shore with Sunken", // 0x0DB
  "Smithy Factory, Area 02", // 0x0DC
  "Smithy Factory, Area 04", // 0x0DD
  "Smithy Factory, Area 03", // 0x0DE
  "Smithy Factory, Area 07", // 0x0DF
  "Forest Maze, Area 01", // 0x0E0
  "Forest Maze, Area 05", // 0x0E1
  "Forest Maze, Area 02", // 0x0E2
  "Forest Maze, Area 09", // 0x0E3
  "Forest Maze, Area 04", // 0x0E4
  "Forest Maze, Area 06", // 0x0E5
  "Forest Maze, 4-way path from Area", // 0x0E6
  "Forest Maze, Secret entrance", // 0x0E7
  "Forest Maze, Bowyer's practice pad", // 0x0E8
  "Forest Maze, Area 03", // 0x0E9
  "Forest Maze, Secret", // 0x0EA
  "Forest Maze, Area 08", // 0x0EB
  "Forest Maze, Area 07", // 0x0EC
  "Smithy Factory, Area 05", // 0x0ED
  "Smithy Factory, fall from lugnut r", // 0x0EE
  "Smithy Factory, Area 06", // 0x0EF
  "", // 0x0F0
  "", // 0x0F1
  "Forest Maze, all tree trunk underg", // 0x0F2
  "GAME INTRO: Mushroom Kingdom Castl", // 0x0F3
  "GAME INTRO: Yo'ster Isle, talk to", // 0x0F4
  "GAME INTRO: Pipe Vault, Area 02", // 0x0F5
  "GAME INTRO: Kero Sewers, Entrance", // 0x0F6
  "GAME INTRO: Tadpole Pond, Mario su", // 0x0F7
  "GAME INTRO: Mushroom Way, Area 01", // 0x0F8
  "GAME INTRO: Vista Hill", // 0x0F9
  "GAME INTRO: Booster Tower, balcony", // 0x0FA
  "Bean Valley, piranha pipe Area", // 0x0FB
  "Bean Valley, main Area", // 0x0FC
  "Bean Valley, magic brick to Beanst", // 0x0FD
  "Bean Valley, Smilax Area", // 0x0FE
  "Monstro Town, Jinx's Dojo", // 0x0FF
  "Forest Maze, Small area w/tree tru", // 0x100
  "GAME INTRO: Forest Maze, fighting", // 0x101
  "Booster Tower, Balcony at top floo", // 0x102
  "Booster Tower, 3F Area 01", // 0x103
  "GAME INTRO: Forest Maze, jumping o", // 0x104
  "Bowser's Keep 1st time, Area 03", // 0x105
  "Land's End Underground, Area 04", // 0x106
  "Land's End Underground, Area 01", // 0x107
  "Land's End Underground, Area 02", // 0x108
  "Land's End Underground, Area 03", // 0x109
  "Bowser's Keep, Area 10", // 0x10A
  "Monstro Town, entrance", // 0x10B
  "Belome Temple, Area 08", // 0x10C
  "ENDING CREDITS: Nimbus Land, Princ", // 0x10D
  "Land's End secret underground, Are", // 0x10E
  "Moleville Mines, Area 17", // 0x10F
  "Moleville Mines, Area 11", // 0x110
  "Moleville Mines, Area 04", // 0x111
  "Moleville Mines, Area 02", // 0x112
  "Moleville Mines, Area 06", // 0x113
  "Moleville Mines, Area 01", // 0x114
  "Moleville Mines, Area 05", // 0x115
  "Moleville Mines, Area 03", // 0x116
  "Moleville Mines, Area 08", // 0x117
  "Moleville Mines, Area 15", // 0x118
  "Moleville Mines, Area 07", // 0x119
  "Moleville Mines, Area 10", // 0x11A
  "Moleville Mines, Area 09", // 0x11B
  "Moleville Mines, Area 18", // 0x11C
  "Moleville Mines, Area 13", // 0x11D
  "Moleville Mines, Area 12", // 0x11E
  "Moleville Mines, Area 14", // 0x11F
  "Moleville Mines, Area 16", // 0x120
  "Moleville Mines, Area 17", // 0x121
  "Moleville Mines, Area 19", // 0x122
  "GAME INTRO: Booster Tower, 7F", // 0x123
  "", // 0x124
  "", // 0x125
  "", // 0x126
  "", // 0x127
  "", // 0x128
  "", // 0x129
  "", // 0x12A
  "", // 0x12B
  "", // 0x12C
  "Kero Sewers, Area 07", // 0x12D
  "Kero Sewers, Area 08", // 0x12E
  "Kero Sewers, Area 08", // 0x12F
  "Seaside Town, Outside", // 0x130
  "Seaside Town, Inn", // 0x131
  "Seaside Town, Inn", // 0x132
  "Seaside Town, Elder's house", // 0x133
  "Seaside Town, Elder's house", // 0x134
  "Seaside Town, Beetles Are Us", // 0x135
  "Seaside Town, Weapon and Armor sho", // 0x136
  "Seaside Town, Health Food Store", // 0x137
  "Seaside Town, Mushroom Boy's Shop", // 0x138
  "Seaside Town, Accessory Shop", // 0x139
  "Seaside Town, Shed", // 0x13A
  "Seaside Town, during Yaridovich Be", // 0x13B
  "Seaside Town, Beach", // 0x13C
  "Land's End Desert, Area 01", // 0x13D
  "Land's End Desert, Area 02", // 0x13E
  "Land's End Desert, Area 06", // 0x13F
  "Mushroom Kingdom Castle, Entrance", // 0x140
  "Bowser's Keep 6-door, Action Room", // 0x141
  "Bowser's Keep 6-door, Action Room", // 0x142
  "Mushroom Kingdom Castle, during Ma", // 0x143
  "Monstro Town, outside", // 0x144
  "Mushroom Kingdom Castle, during Ma", // 0x145
  "Mushroom Kingdom Castle, during Ma", // 0x146
  "Mushroom Kingdom Castle, during Ma", // 0x147
  "Mushroom Kingdom Castle, during Ma", // 0x148
  "Mushroom Kingdom Castle, during Ma", // 0x149
  "Mushroom Kingdom Castle, during Ma", // 0x14A
  "Mushroom Kingdom Castle, during Ma", // 0x14B
  "Mushroom Kingdom Castle, during Ma", // 0x14C
  "Kero Sewers Entrance", // 0x14D
  "Bean Valley pipe room, left-most p", // 0x14E
  "Bean Valley pipe room, right-most", // 0x14F
  "Moleville, Item Shop", // 0x150
  "Moleville, Inn", // 0x151
  "Moleville, Dyna and Mite's house", // 0x152
  "Moleville, Fireworks shop", // 0x153
  "Moleville, Special item-trading sh", // 0x154
  "Nimbus Land, Garro's House", // 0x155
  "Nimbus Land, lower house", // 0x156
  "Nimbus Land, Inn", // 0x157
  "Nimbus Land, Item Shop", // 0x158
  "Nimbus Land, top-right house", // 0x159
  "Nimbus Land, Inn", // 0x15A
  "Bean Valley pipe room, top pipe", // 0x15B
  "Bean Valley pipe room, bottom left", // 0x15C
  "Bean Valley pipe room, bottom righ", // 0x15D
  "Smithy Factory, Area 01", // 0x15E
  "Culex's Room", // 0x15F
  "Volcano, Area 21", // 0x160
  "Volcano, Area 18", // 0x161
  "Volcano, Area 01", // 0x162
  "Volcano, Area 03", // 0x163
  "Volcano, Area 08", // 0x164
  "Volcano, Post-CD Area 01", // 0x165
  "Volcano, Area 11", // 0x166
  "Volcano, Area 02", // 0x167
  "Volcano, Area 04", // 0x168
  "Volcano, Area 09", // 0x169
  "Volcano, Area 07", // 0x16A
  "Volcano, Area 15", // 0x16B
  "Volcano, Area 14", // 0x16C
  "Volcano, Post-CD Area 03", // 0x16D
  "Volcano, Area 13", // 0x16E
  "Volcano, Area 17", // 0x16F
  "Nimbus Land, Royal Bus station", // 0x170
  "Nimbus Land, entrance", // 0x171
  "Nimbus Land, entrance to hot sprin", // 0x172
  "Nimbus Land, fall from platform", // 0x173
  "Nimbus Land, fall from platform", // 0x174
  "Nimbus Land, fall from platform", // 0x175
  "Nimbus Land, fall from platform", // 0x176
  "ENDING CREDITS: Star Pieces shoot", // 0x177
  "Bowser's Keep 6-door, Battle Room", // 0x178
  "Bowser's Keep 6-door, Battle Room", // 0x179
  "Bean Valley Beanstalks, Area 01", // 0x17A
  "Bean Valley Beanstalks, Area 02", // 0x17B
  "Bean Valley Beanstalks, Area 03", // 0x17C
  "Bean Valley Beanstalks, Area 04", // 0x17D
  "Nimbus Land, entrance", // 0x17E
  "Volcano, Area 10", // 0x17F
  "Volcano, Area 05", // 0x180
  "Volcano, Area 06", // 0x181
  "Volcano, Area 12", // 0x182
  "Volcano, Area 19", // 0x183
  "Volcano, Post-CD Area 02", // 0x184
  "Volcano, Area 20", // 0x185
  "Volcano, Area 16", // 0x186
  "Volcano, Post-CD Area 04", // 0x187
  "Volcano, Post-CD Area 06", // 0x188
  "Volcano, Post-CD Area 07", // 0x189
  "Volcano, Post-CD Area 05", // 0x18A
  "Monstro Town, Monstermama's house", // 0x18B
  "Monstro Town, Monstermama's house", // 0x18C
  "Monstro Town, super-jumping room", // 0x18D
  "Monstro Town, Weapon and Armor Sho", // 0x18E
  "Monstro Town, 3 Musty Fears Inn", // 0x18F
  "Bowser's Keep, Area 13", // 0x190
  "Land's End secret underground, Are", // 0x191
  "Land's End Desert, Area 03", // 0x192
  "Land's End Desert, Area 05", // 0x193
  "Land's End Desert, Area 04", // 0x194
  "Booster Pass, Secret", // 0x195
  "Factory Grounds, Area 01", // 0x196
  "Land's End Cliff", // 0x197
  "Nimbus Castle, Area 14", // 0x198
  "Nimbus Castle, Area 09", // 0x199
  "Nimbus Castle, Area 07", // 0x19A
  "Nimbus Castle, path after Throne r", // 0x19B
  "Nimbus Castle, Area 11", // 0x19C
  "Nimbus Castle, King's locked cella", // 0x19D
  "Nimbus Castle, Area 08", // 0x19E
  "Nimbus Land, small platform after", // 0x19F
  "Nimbus Land, outside", // 0x1A0
  "Gardener's House, outside", // 0x1A1
  "Gardener's House", // 0x1A2
  "Lazy Shell cloud", // 0x1A3
  "Belome Temple, Area 02", // 0x1A4
  "Belome Temple, Area 04", // 0x1A5
  "Belome Temple, Area 09", // 0x1A6
  "Belome Temple, Area 06", // 0x1A7
  "Belome Temple, Area 03", // 0x1A8
  "Belome Temple, Area 05", // 0x1A9
  "Belome Temple, Area 07", // 0x1AA
  "Belome Temple, Area 10", // 0x1AB
  "Belome Temple, Area 01", // 0x1AC
  "GAME INTRO: Nimbus Land, outside w", // 0x1AD
  "Nimbus Land, outside", // 0x1AE
  "Bowser's Keep 6-door, Puzzle Rooms", // 0x1AF
  "ENDING CREDITS: Johnny looking out", // 0x1B0
  "", // 0x1B1
  "Smithy Factory, Area 09", // 0x1B2
  "ENDING CREDITS: Bowser's Keep, Bow", // 0x1B3
  "", // 0x1B4
  "Nimbus Castle, path after Throne r", // 0x1B5
  "Nimbus Land, outside", // 0x1B6
  "Bowser's Keep, outside", // 0x1B7
  "Nimbus Castle, Area 13", // 0x1B8
  "ENDING CREDITS: Toadofsky conducts", // 0x1B9
  "Smithy Factory, Area 11", // 0x1BA
  "Smithy Factory, Area 16", // 0x1BB
  "", // 0x1BC
  "Smithy Factory, Area 10", // 0x1BD
  "Bowser's Keep 6-door, exit room af", // 0x1BE
  "Nimbus Land, hot springs", // 0x1BF
  "Bowser's Keep, Area 09", // 0x1C0
  "Bowser's Keep, Area 11", // 0x1C1
  "Bowser's Keep, Area 12", // 0x1C2
  "Bowser's Keep, Area 07", // 0x1C3
  "Bowser's Keep, Area 06", // 0x1C4
  "Bowser's Keep, Area 05", // 0x1C5
  "Bowser's Keep, Area 08", // 0x1C6
  "Bowser's Keep 6-door, Action Room", // 0x1C7
  "Bowser's Keep 6-door, Action Room", // 0x1C8
  "Bowser's Keep 6-door, Action Room", // 0x1C9
  "Bowser's Keep 6-door, Action Room", // 0x1CA
  "Bowser's Keep 6-door, Battle Room", // 0x1CB
  "Bowser's Keep 6-door, Battle Room", // 0x1CC
  "Bowser's Keep 6-door, Battle Room", // 0x1CD
  "Bowser's Keep 6-door, Battle Room", // 0x1CE
  "Bowser's Keep 6-door, Puzzle Room", // 0x1CF
  "Bowser's Keep 6-door, Puzzle Room", // 0x1D0
  "Bowser's Keep 6-door, Puzzle Room", // 0x1D1
  "Bowser's Keep 6-door, Puzzle Room", // 0x1D2
  "Bowser's Keep 6-door, Puzzle Room", // 0x1D3
  "Bowser's Keep 6-door, Puzzle Room", // 0x1D4
  "Factory Grounds, Area 01", // 0x1D5
  "Factory Grounds, Area 04", // 0x1D6
  "Factory Grounds, Area 02", // 0x1D7
  "Factory Grounds, Area 03", // 0x1D8
  "Smithy Factory, Area 13", // 0x1D9
  "Smithy Factory, Area 15", // 0x1DA
  "Smithy Factory, Area 12", // 0x1DB
  "Bowser's Keep 2nd Time, Area 01", // 0x1DC
  "Bowser's Keep 2nd Time, Area 02", // 0x1DD
  "Bowser's Keep 2nd Time, Area 03", // 0x1DE
  "Bowser's Keep 2nd Time, Area 04", // 0x1DF
  "Mushroom Kingdom, during Mack, jum", // 0x1E0
  "Mushroom Kingdom, during Mack, jum", // 0x1E1
  "Mushroom Kingdom, during Mack, Raz", // 0x1E2
  "Mushroom Kingdom, during Mack, Ite", // 0x1E3
  "Mushroom Kingdom, during Mack, Ite", // 0x1E4
  "Mushroom Kingdom, during Mack, Inn", // 0x1E5
  "ENDING CREDITS: Star Pieces, last", // 0x1E6
  "Mushroom Kingdom, during Mack, run", // 0x1E7
  "Mushroom Kingdom, jumping kid's ho", // 0x1E8
  "Mushroom Kingdom, jumping kid's ho", // 0x1E9
  "Mushroom Kingdom, Raz and Raini's", // 0x1EA
  "Mushroom Kingdom, Item Shop", // 0x1EB
  "Mushroom Kingdom, Item Shop", // 0x1EC
  "Mushroom Kingdom, Inn", // 0x1ED
  "Mushroom Kingdom, Inn", // 0x1EE
  "Mushroom Kingdom, running kid's ho", // 0x1EF
  "Factory Grounds, fight with Smithy", // 0x1F0
  "", // 0x1F1
  "", // 0x1F2
  "Nimbus Castle, Area 05", // 0x1F3
  "", // 0x1F4
  "Nimbus Castle, Area 03", // 0x1F5
  "Nimbus Land, Dream Cushion Dream:", // 0x1F6
  "Nimbus Land, Dream Cushion Dream:", // 0x1F7
  "Nimbus Land, Dream Cushion Dream:", // 0x1F8
  "ENDING CREDITS: Yo'ster Isle, Croc", // 0x1F9
  "ENDING CREDITS: Marrymore Chapel", // 0x1FA
  "Smithy Factory, Area 08", // 0x1FB
  "Smithy Factory, Area 14", // 0x1FC
  "Factory Grounds, Smithy's Pad", // 0x1FD
};
static constexpr int kAreaNameCount = 510;
