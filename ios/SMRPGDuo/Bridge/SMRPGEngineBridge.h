#import <Foundation/Foundation.h>
#import <stdint.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SMRPGButton) {
    SMRPGButtonB = 0,
    SMRPGButtonY = 1,
    SMRPGButtonSelect = 2,
    SMRPGButtonStart = 3,
    SMRPGButtonUp = 4,
    SMRPGButtonDown = 5,
    SMRPGButtonLeft = 6,
    SMRPGButtonRight = 7,
    SMRPGButtonA = 8,
    SMRPGButtonX = 9,
    SMRPGButtonL = 10,
    SMRPGButtonR = 11
};

typedef NS_ENUM(NSInteger, SMRPGHaptic) {
    SMRPGHapticNone = 0,
    SMRPGHapticTick = 1,
    SMRPGHapticClick = 2,
    SMRPGHapticWin = 3,
    SMRPGHapticHit = 4,
    SMRPGHapticEncounter = 5,
    SMRPGHapticTimedHit = 6,
    SMRPGHapticLevelUp = 7
};

typedef NS_ENUM(NSInteger, SMRPGScene) {
    SMRPGSceneBoot = 0,
    SMRPGSceneTitle = 1,
    SMRPGSceneField = 2,
    SMRPGSceneWorldMap = 3,
    SMRPGSceneBattle = 4,
    SMRPGSceneMenu = 5,
    SMRPGSceneOther = 6
};

typedef NS_ENUM(NSInteger, SMRPGRomStatus) {
    SMRPGRomStatusOk = 0,
    SMRPGRomStatusWrongSize = 1,
    SMRPGRomStatusWrongGame = 2,
    SMRPGRomStatusUnreadable = 3
};

@interface SMRPGSpellInfo : NSObject
@property (nonatomic, readonly) NSInteger spellId;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly) NSInteger fpCost;
@property (nonatomic, readonly) NSInteger magicPower;
@property (nonatomic, readonly) NSInteger element;          // 0=Ice, 1=Thunder, 2=Fire, 3=Jump, 4=None
@property (nonatomic, readonly) BOOL usableOverworld;
@end

@interface SMRPGMemberInfo : NSObject
@property (nonatomic, readonly) NSInteger characterId;      // 0 Mario, 1 Toadstool, 2 Bowser, 3 Geno, 4 Mallow
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly) NSInteger hp, maxHp;
@property (nonatomic, readonly) NSInteger level, exp, expNext;
@property (nonatomic, readonly) NSInteger speed, attack, defense, magicAttack, magicDefense;
@property (nonatomic, readonly) NSInteger baseSpeed, baseAttack, baseDefense, baseMagicAttack, baseMagicDefense;
@property (nonatomic, readonly, copy) NSString *weapon, *armor, *accessory;
@property (nonatomic, readonly) NSInteger weaponId, armorId, accessoryId;
@property (nonatomic, readonly) BOOL recruited;
@property (nonatomic, readonly) NSArray<SMRPGSpellInfo *> *spells;
@end

@interface SMRPGItemInfo : NSObject
@property (nonatomic, readonly) NSInteger itemId;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly) NSInteger count;
@property (nonatomic, readonly) NSInteger kind;             // 0=Wpn, 1=Arm, 2=Acc, 3=Item, 4=Special
@property (nonatomic, readonly) NSInteger price;
@property (nonatomic, readonly) NSInteger icon;
@end

@interface SMRPGEnemyInfo : NSObject
@property (nonatomic, readonly) NSInteger slot;
@property (nonatomic, readonly) NSInteger speciesId;
@property (nonatomic, readonly) NSInteger hp, maxHp;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly) BOOL weakIce;
@property (nonatomic, readonly) BOOL weakThunder;
@property (nonatomic, readonly) BOOL weakFire;
@property (nonatomic, readonly) BOOL weakJump;
@end

@interface SMRPGGameSnapshot : NSObject
@property (nonatomic, readonly) BOOL inGame;
@property (nonatomic, readonly) BOOL fieldIdle;
@property (nonatomic, readonly) SMRPGScene scene;
@property (nonatomic, readonly) NSArray<SMRPGMemberInfo *> *party;
@property (nonatomic, readonly) NSArray<SMRPGMemberInfo *> *reserve;
@property (nonatomic, readonly) NSArray<SMRPGMemberInfo *> *allMembers;
@property (nonatomic, readonly) NSArray<SMRPGItemInfo *> *items;
@property (nonatomic, readonly) NSArray<SMRPGItemInfo *> *equipment;
@property (nonatomic, readonly) NSArray<SMRPGItemInfo *> *specialItems;
@property (nonatomic, readonly) NSArray<SMRPGEnemyInfo *> *enemies;
@property (nonatomic, readonly) NSInteger fp, maxFp;
@property (nonatomic, readonly) NSInteger coins;
@property (nonatomic, readonly) NSInteger frogCoins;
@property (nonatomic, readonly) NSInteger starPieces;
@property (nonatomic, readonly) NSInteger hiddenChests;
@property (nonatomic, readonly) NSInteger superJumpStreak;
@property (nonatomic, readonly) NSInteger playSeconds;
@property (nonatomic, readonly) NSInteger location;
@property (nonatomic, readonly, copy) NSString *locationName;
@property (nonatomic, readonly) uint64_t frame;
@end

typedef void (^SMRPGTopFrameBlock)(const uint32_t *pixels,
                                   const uint8_t * _Nullable fixedMask,
                                   NSInteger width,
                                   NSInteger height,
                                   NSInteger shiftX4,
                                   NSInteger shiftY4,
                                   NSInteger orbitX,
                                   NSInteger orbitY,
                                   uint64_t generation);

@interface SMRPGEngineBridge : NSObject

@property (nonatomic, readonly) BOOL isRunning;
@property (nonatomic, readonly) NSInteger topWidth;
@property (nonatomic, readonly) NSInteger topHeight;
@property (nonatomic, readonly) BOOL isFastForward;
@property (nonatomic, readonly) SMRPGScene scene;
@property (nonatomic, readonly) BOOL isFieldIdle;
@property (nonatomic, readonly) NSInteger stillSeconds;
@property (nonatomic, readonly) uint64_t topGeneration;
@property (nonatomic, readonly) uint64_t snapshotGeneration;

+ (SMRPGRomStatus)checkROMAtPath:(NSString *)path;

- (BOOL)startWithROMPath:(NSString *)romPath saveDirectory:(NSString *)saveDir;
- (void)stop;
- (void)setPaused:(BOOL)paused;
- (void)suspend;

/// Called from CADisplayLink on every display refresh (timestamp in nanoseconds).
- (void)vsyncWithTimestampNanos:(int64_t)timestampNanos;

- (void)setButton:(SMRPGButton)button pressed:(BOOL)pressed;
- (void)releaseAllButtons;
- (void)toggleFastForward;
- (void)setFastForwardToggle:(BOOL)enabled;
- (void)setFastForwardHold:(BOOL)held;
- (void)setFastForwardSpeed:(NSInteger)speed;
- (void)setAutoRun:(BOOL)enabled;

/// Lock-free real-time audio pull (called on AVAudioSourceNode render thread).
- (NSInteger)pullAudioFrames:(NSInteger)frameCount
                    intoLeft:(float *)left
                       right:(float *)right;

- (void)withTopFrame:(SMRPGTopFrameBlock)block;

/// SMRPG's 8x8 description font (128x16 bytes + 128 width bytes) from the ROM.
- (nullable NSData *)copyDescFontData;
/// SMRPG's 8x12 menu font (128x24 bytes + 128 width bytes) from the ROM.
- (nullable NSData *)copyMenuFontData;

/// Latest live game state snapshot.
- (nullable SMRPGGameSnapshot *)copySnapshot;

- (SMRPGHaptic)takeHaptic;

/// Save states: slot 1..3 (slot 0 is auto-resume).
- (BOOL)saveStateSlot:(NSInteger)slot;
- (BOOL)loadStateSlot:(NSInteger)slot;
- (BOOL)hasStateSlot:(NSInteger)slot;
- (BOOL)resumeAvailable;
- (BOOL)resumeSuspended;
- (void)resetGame;

/// Battery save import (.srm): 0 = ok, 1 = invalid size, 2 = write failed, 3 = read failed.
- (NSInteger)importSaveData:(NSData * _Nullable)data;

@end

NS_ASSUME_NONNULL_END
