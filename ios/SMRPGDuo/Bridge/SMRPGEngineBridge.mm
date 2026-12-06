#import "SMRPGEngineBridge.h"
#import <UIKit/UIKit.h>

#include <algorithm>
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstring>
#include <fstream>
#include <memory>
#include <mutex>
#include <pthread.h>
#include <string>
#include <thread>
#include <vector>

#include "smrpg_engine.h"

namespace {

constexpr int kSampleRate = 48000;
constexpr int kFramesPerTick = kSampleRate / 60;  // 800 stereo frames per 60 Hz tick
constexpr size_t kAudioRingCapacity = 16384;      // 341 ms lock-free ring
constexpr size_t kAudioRingMask = kAudioRingCapacity - 1;
constexpr int kAudioControlWindow = 6400;         // 133 ms window -> 3200 frames (67 ms) equilibrium
constexpr size_t kAudioPrimeFrames = 1600;        // 33 ms initial startup cushion
constexpr int kAudioDrainChunk = 4096;

struct AudioRing {
    int16_t buf[kAudioRingCapacity * 2] = {};
    std::atomic<uint64_t> writePos{0};
    std::atomic<uint64_t> readPos{0};
    std::atomic<bool> primed{false};
    std::atomic<uint32_t> resetReq{0};
    std::atomic<uint32_t> resetAck{0};
    float lastL = 0.0f;
    float lastR = 0.0f;

    void clear() {
        primed.store(false, std::memory_order_release);
        resetReq.fetch_add(1, std::memory_order_release);
    }

    int64_t availableFrames() const {
        if (resetReq.load(std::memory_order_acquire) != resetAck.load(std::memory_order_acquire)) return 0;
        uint64_t w = writePos.load(std::memory_order_acquire);
        uint64_t r = readPos.load(std::memory_order_acquire);
        return (w >= r) ? static_cast<int64_t>(w - r) : 0;
    }

    void push(const int16_t *interleaved, size_t frames) {
        if (frames == 0) return;
        uint64_t w = writePos.load(std::memory_order_relaxed);
        uint64_t r = readPos.load(std::memory_order_acquire);
        size_t used = (w >= r) ? static_cast<size_t>(w - r) : 0;
        if (used >= kAudioRingCapacity) return;
        size_t freeSpace = kAudioRingCapacity - used;
        size_t take = std::min(frames, freeSpace);
        if (take == 0) return;

        size_t idx = static_cast<size_t>(w & kAudioRingMask);
        size_t first = std::min(take, kAudioRingCapacity - idx);
        std::memcpy(&buf[idx * 2], interleaved, first * 2 * sizeof(int16_t));
        if (take > first) {
            std::memcpy(&buf[0], interleaved + first * 2, (take - first) * 2 * sizeof(int16_t));
        }
        writePos.store(w + take, std::memory_order_release);
    }

    size_t pull(float *left, float *right, size_t frames) {
        uint64_t w = writePos.load(std::memory_order_acquire);
        uint64_t r = readPos.load(std::memory_order_relaxed);

        uint32_t req = resetReq.load(std::memory_order_acquire);
        if (req != resetAck.load(std::memory_order_relaxed)) {
            // Consumer owns readPos: fast-forward to current writePos cleanly without racing producer.
            r = w;
            readPos.store(r, std::memory_order_release);
            resetAck.store(req, std::memory_order_release);
        }

        size_t avail = (w >= r) ? static_cast<size_t>(w - r) : 0;
        if (!primed.load(std::memory_order_acquire)) {
            if (avail < kAudioPrimeFrames) {
                decayToSilence(left, right, frames);
                return 0;
            }
            primed.store(true, std::memory_order_release);
        }

        size_t take = std::min(frames, avail);
        constexpr float kScale = 1.0f / 32768.0f;
        for (size_t i = 0; i < take; i++) {
            size_t idx = static_cast<size_t>((r + i) & kAudioRingMask) * 2;
            left[i] = static_cast<float>(buf[idx]) * kScale;
            right[i] = static_cast<float>(buf[idx + 1]) * kScale;
        }
        if (take > 0) {
            lastL = left[take - 1];
            lastR = right[take - 1];
            readPos.store(r + take, std::memory_order_release);
        }
        if (take < frames) {
            // Smooth exponential decay over the missing tail — never re-clear `primed`,
            // so a 1 ms shortfall never snowballs into a 33 ms silence dropout.
            decayToSilence(left + take, right + take, frames - take);
        }
        return take;
    }

    void decayToSilence(float *left, float *right, size_t count) {
        float l = lastL;
        float r = lastR;
        for (size_t i = 0; i < count; i++) {
            l *= 0.94f;
            r *= 0.94f;
            if (l > -1e-6f && l < 1e-6f) l = 0.0f;
            if (r > -1e-6f && r < 1e-6f) r = 0.0f;
            left[i] = l;
            right[i] = r;
        }
        lastL = l;
        lastR = r;
    }
};

struct CachedItemMeta {
    std::string name;
    int price = 0;
    int icon = 0;
};

struct TopSnapshot {
    std::vector<uint32_t> px;
    int width = 256;
    int height = 224;
    int orbitX = 0;
    int orbitY = 0;
    uint64_t generation = 0;
};

int64_t nowMs() {
    return std::chrono::duration_cast<std::chrono::milliseconds>(
        std::chrono::steady_clock::now().time_since_epoch()).count();
}

void screenShift(int &dx, int &dy) {
    static const int kOrbit[8][2] = {{0, 0}, {1, 0}, {2, 1}, {2, 2}, {1, 2}, {0, 1}, {1, 1}, {2, 0}};
    int k = static_cast<int>((nowMs() / (3 * 60 * 1000)) % 8);
    dx = kOrbit[k][0];
    dy = kOrbit[k][1];
}

NSString *ns(const std::string &s) {
    return [NSString stringWithUTF8String:s.c_str()] ?: @"";
}

}  // namespace

// MARK: - Snapshot Value Objects

@interface SMRPGSpellInfo ()
@property (nonatomic, readwrite) NSInteger spellId;
@property (nonatomic, readwrite, copy) NSString *name;
@property (nonatomic, readwrite) NSInteger fpCost;
@property (nonatomic, readwrite) NSInteger magicPower;
@property (nonatomic, readwrite) NSInteger element;
@property (nonatomic, readwrite) BOOL usableOverworld;
@end
@implementation SMRPGSpellInfo
@end

@interface SMRPGMemberInfo ()
@property (nonatomic, readwrite) NSInteger characterId;
@property (nonatomic, readwrite, copy) NSString *name;
@property (nonatomic, readwrite) NSInteger hp, maxHp;
@property (nonatomic, readwrite) NSInteger level, exp, expNext;
@property (nonatomic, readwrite) NSInteger speed, attack, defense, magicAttack, magicDefense;
@property (nonatomic, readwrite) NSInteger baseSpeed, baseAttack, baseDefense, baseMagicAttack, baseMagicDefense;
@property (nonatomic, readwrite, copy) NSString *weapon, *armor, *accessory;
@property (nonatomic, readwrite) NSInteger weaponId, armorId, accessoryId;
@property (nonatomic, readwrite) BOOL recruited;
@property (nonatomic, readwrite) NSArray<SMRPGSpellInfo *> *spells;
@end
@implementation SMRPGMemberInfo
@end

@interface SMRPGItemInfo ()
@property (nonatomic, readwrite) NSInteger itemId;
@property (nonatomic, readwrite, copy) NSString *name;
@property (nonatomic, readwrite) NSInteger count;
@property (nonatomic, readwrite) NSInteger kind;
@property (nonatomic, readwrite) NSInteger price;
@property (nonatomic, readwrite) NSInteger icon;
@end
@implementation SMRPGItemInfo
@end

@interface SMRPGEnemyInfo ()
@property (nonatomic, readwrite) NSInteger slot;
@property (nonatomic, readwrite) NSInteger speciesId;
@property (nonatomic, readwrite) NSInteger hp, maxHp;
@property (nonatomic, readwrite, copy) NSString *name;
@property (nonatomic, readwrite) BOOL weakIce;
@property (nonatomic, readwrite) BOOL weakThunder;
@property (nonatomic, readwrite) BOOL weakFire;
@property (nonatomic, readwrite) BOOL weakJump;
@end
@implementation SMRPGEnemyInfo
@end

@interface SMRPGGameSnapshot ()
@property (nonatomic, readwrite) BOOL inGame;
@property (nonatomic, readwrite) BOOL fieldIdle;
@property (nonatomic, readwrite) SMRPGScene scene;
@property (nonatomic, readwrite) NSArray<SMRPGMemberInfo *> *party;
@property (nonatomic, readwrite) NSArray<SMRPGMemberInfo *> *reserve;
@property (nonatomic, readwrite) NSArray<SMRPGMemberInfo *> *allMembers;
@property (nonatomic, readwrite) NSArray<SMRPGItemInfo *> *items;
@property (nonatomic, readwrite) NSArray<SMRPGItemInfo *> *equipment;
@property (nonatomic, readwrite) NSArray<SMRPGItemInfo *> *specialItems;
@property (nonatomic, readwrite) NSArray<SMRPGEnemyInfo *> *enemies;
@property (nonatomic, readwrite) NSInteger fp, maxFp;
@property (nonatomic, readwrite) NSInteger coins;
@property (nonatomic, readwrite) NSInteger frogCoins;
@property (nonatomic, readwrite) NSInteger starPieces;
@property (nonatomic, readwrite) NSInteger hiddenChests;
@property (nonatomic, readwrite) NSInteger superJumpStreak;
@property (nonatomic, readwrite) NSInteger playSeconds;
@property (nonatomic, readwrite) NSInteger location;
@property (nonatomic, readwrite, copy) NSString *locationName;
@property (nonatomic, readwrite) uint64_t frame;
@end
@implementation SMRPGGameSnapshot
@end

// MARK: - Bridge

@implementation SMRPGEngineBridge {
    std::mutex _engineLock;
    std::unique_ptr<smrpg::Engine> _engine;
    std::thread _emuThread;
    std::mutex _vsyncMutex;
    std::condition_variable _vsyncCV;
    std::atomic<bool> _stopThread;
    std::atomic<bool> _running;
    std::atomic<bool> _paused;
    std::atomic<bool> _autoRun;
    std::atomic<bool> _ffToggle;
    std::atomic<bool> _ffHold;
    std::atomic<int> _ffSpeed;
    std::atomic<uint16_t> _userButtonMask;

    int64_t _pendingVsyncNs;
    bool _hasPendingVsync;

    std::mutex _topMutex;
    TopSnapshot _topSnap;
    std::mutex _snapMutex;
    smrpg::Snapshot _gameSnap;
    std::vector<CachedItemMeta> _itemCache;
    std::vector<smrpg::SpellInfo> _spellCache;
    std::vector<uint8_t> _descFontCache;
    std::vector<uint8_t> _menuFontCache;
    std::atomic<uint64_t> _topGen;
    std::atomic<uint64_t> _snapGen;
    std::atomic<int> _topW;
    std::atomic<int> _topH;
    std::atomic<int> _scene;
    std::atomic<bool> _fieldIdle;
    std::atomic<int> _stillSeconds;
    std::atomic<int> _pendingHaptic;

    AudioRing _audioRing;
    int64_t _lastInputMs;
    int _prevHpSum;
    int _prevLvSum;
    int _prevStars;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _stopThread.store(false);
        _running.store(false);
        _paused.store(false);
        _autoRun.store(false);
        _ffToggle.store(false);
        _ffHold.store(false);
        _ffSpeed.store(3);
        _userButtonMask.store(0);
        _topGen.store(0);
        _snapGen.store(0);
        _topW.store(256);
        _topH.store(224);
        _scene.store(0);
        _fieldIdle.store(false);
        _stillSeconds.store(0);
        _pendingHaptic.store(0);
        _pendingVsyncNs = 0;
        _hasPendingVsync = false;
        _lastInputMs = nowMs();
        _prevHpSum = -1;
        _prevLvSum = -1;
        _prevStars = -1;
    }
    return self;
}

- (void)dealloc {
    [self stop];
}

+ (SMRPGRomStatus)checkROMAtPath:(NSString *)path {
    NSData *data = [NSData dataWithContentsOfFile:path];
    if (!data || data.length == 0) return SMRPGRomStatusUnreadable;
    auto r = smrpg::Engine::checkRom(static_cast<const uint8_t *>(data.bytes), data.length);
    switch (r) {
        case smrpg::RomCheck::Ok: return SMRPGRomStatusOk;
        case smrpg::RomCheck::WrongSize: return SMRPGRomStatusWrongSize;
        case smrpg::RomCheck::WrongGame: return SMRPGRomStatusWrongGame;
    }
}

- (BOOL)isRunning { return _running.load(std::memory_order_acquire); }
- (NSInteger)topWidth { return _topW.load(std::memory_order_acquire); }
- (NSInteger)topHeight { return _topH.load(std::memory_order_acquire); }
- (BOOL)isFastForward { return _ffToggle.load(std::memory_order_acquire) || _ffHold.load(std::memory_order_acquire); }
- (SMRPGScene)scene { return static_cast<SMRPGScene>(_scene.load(std::memory_order_acquire)); }
- (BOOL)isFieldIdle { return _fieldIdle.load(std::memory_order_acquire); }
- (NSInteger)stillSeconds { return _stillSeconds.load(std::memory_order_acquire); }
- (uint64_t)topGeneration { return _topGen.load(std::memory_order_acquire); }
- (uint64_t)snapshotGeneration { return _snapGen.load(std::memory_order_acquire); }

- (BOOL)startWithROMPath:(NSString *)romPath saveDirectory:(NSString *)saveDir {
    [self stop];

    NSData *data = [NSData dataWithContentsOfFile:romPath];
    if (!data || data.length == 0) return NO;

    auto eng = std::make_unique<smrpg::Engine>();
    if (!eng->loadRom(static_cast<const uint8_t *>(data.bytes), data.length, std::string(saveDir.UTF8String))) {
        return NO;
    }

    {
        std::lock_guard<std::mutex> lock(_engineLock);
        _engine = std::move(eng);
        _engine->setFastForwardSpeed(_ffSpeed.load());
        _engine->setFastForwardToggle(_ffToggle.load());
        _engine->setFastForwardHold(_ffHold.load());

        // Cache immutable ROM tables once so copySnapshot / font reads never contend for _engineLock.
        std::vector<CachedItemMeta> items(256);
        for (int i = 0; i < 256; i++) {
            items[i].name = _engine->itemName(i);
            items[i].price = _engine->itemPrice(i);
            items[i].icon = _engine->itemIcon(i);
        }
        std::vector<smrpg::SpellInfo> spells(27);
        for (int s = 0; s < 27; s++) {
            spells[s] = _engine->spellInfo(s);
        }
        auto descFont = _engine->descFont();
        auto menuFont = _engine->menuFont();
        auto initialSnap = _engine->snapshot();

        std::lock_guard<std::mutex> slock(_snapMutex);
        _itemCache = std::move(items);
        _spellCache = std::move(spells);
        _descFontCache = std::move(descFont);
        _menuFontCache = std::move(menuFont);
        _gameSnap = std::move(initialSnap);
    }

    _audioRing.clear();
    _stopThread.store(false, std::memory_order_release);
    _paused.store(false, std::memory_order_release);
    _running.store(true, std::memory_order_release);
    _lastInputMs = nowMs();
    _prevHpSum = -1;
    _prevLvSum = -1;
    _prevStars = -1;

    _emuThread = std::thread([self]() {
        pthread_setname_np("SMRPGDuo.Emu");
        pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0);
        [self emulationLoop];
    });
    return YES;
}

- (void)stop {
    _stopThread.store(true, std::memory_order_release);
    {
        std::lock_guard<std::mutex> lock(_vsyncMutex);
        _hasPendingVsync = true;
    }
    _vsyncCV.notify_all();
    if (_emuThread.joinable()) {
        _emuThread.join();
    }
    _running.store(false, std::memory_order_release);
    {
        std::lock_guard<std::mutex> lock(_engineLock);
        if (_engine) {
            _engine->flush();
            _engine.reset();
        }
    }
    _audioRing.clear();
}

- (void)setPaused:(BOOL)paused {
    _paused.store(paused, std::memory_order_release);
    if (paused) {
        _audioRing.clear();
        std::lock_guard<std::mutex> lock(_engineLock);
        if (_engine) _engine->clearAudio();
    }
}

- (void)suspend {
    std::lock_guard<std::mutex> lock(_engineLock);
    if (_engine) _engine->suspend();
}

- (void)vsyncWithTimestampNanos:(int64_t)timestampNanos {
    if (!_running.load(std::memory_order_relaxed)) return;
    {
        std::lock_guard<std::mutex> lock(_vsyncMutex);
        _pendingVsyncNs = timestampNanos;
        _hasPendingVsync = true;
    }
    _vsyncCV.notify_one();
}

- (void)setButton:(SMRPGButton)button pressed:(BOOL)pressed {
    int idx = static_cast<int>(button);
    if (idx < 0 || idx >= smrpg::kButtonCount) return;
    uint16_t bit = static_cast<uint16_t>(1u << idx);
    if (pressed) _userButtonMask.fetch_or(bit, std::memory_order_acq_rel);
    else _userButtonMask.fetch_and(static_cast<uint16_t>(~bit), std::memory_order_acq_rel);
    _lastInputMs = nowMs();
}

- (void)releaseAllButtons {
    _userButtonMask.store(0, std::memory_order_release);
}

- (void)toggleFastForward {
    bool next = !_ffToggle.load(std::memory_order_acquire);
    _ffToggle.store(next, std::memory_order_release);
    std::lock_guard<std::mutex> lock(_engineLock);
    if (_engine) _engine->setFastForwardToggle(next);
}

- (void)setFastForwardToggle:(BOOL)enabled {
    _ffToggle.store(enabled, std::memory_order_release);
    std::lock_guard<std::mutex> lock(_engineLock);
    if (_engine) _engine->setFastForwardToggle(enabled);
}

- (void)setFastForwardHold:(BOOL)held {
    _ffHold.store(held, std::memory_order_release);
    std::lock_guard<std::mutex> lock(_engineLock);
    if (_engine) _engine->setFastForwardHold(held);
}

- (void)setFastForwardSpeed:(NSInteger)speed {
    int s = std::max(2, std::min(6, static_cast<int>(speed)));
    _ffSpeed.store(s, std::memory_order_release);
    std::lock_guard<std::mutex> lock(_engineLock);
    if (_engine) _engine->setFastForwardSpeed(s);
}

- (void)setAutoRun:(BOOL)enabled {
    _autoRun.store(enabled, std::memory_order_release);
}

- (NSInteger)pullAudioFrames:(NSInteger)frameCount intoLeft:(float *)left right:(float *)right {
    if (frameCount <= 0 || !left || !right) return 0;
    size_t got = _audioRing.pull(left, right, static_cast<size_t>(frameCount));
    return static_cast<NSInteger>(got);
}

- (void)withTopFrame:(SMRPGTopFrameBlock)block {
    if (!block) return;
    std::lock_guard<std::mutex> lock(_topMutex);
    if (_topSnap.px.empty()) return;
    block(_topSnap.px.data(), nullptr, _topSnap.width, _topSnap.height, 0, 0,
          _topSnap.orbitX, _topSnap.orbitY, _topSnap.generation);
}

- (nullable NSData *)copyDescFontData {
    std::lock_guard<std::mutex> lock(_snapMutex);
    if (_descFontCache.empty()) return nil;
    return [NSData dataWithBytes:_descFontCache.data() length:_descFontCache.size()];
}

- (nullable NSData *)copyMenuFontData {
    std::lock_guard<std::mutex> lock(_snapMutex);
    if (_menuFontCache.empty()) return nil;
    return [NSData dataWithBytes:_menuFontCache.data() length:_menuFontCache.size()];
}

- (nullable SMRPGGameSnapshot *)copySnapshot {
    // Reads only from _snapMutex (never _engineLock), so main-thread UI refreshes never stall audio/emulation.
    std::lock_guard<std::mutex> lock(_snapMutex);
    if (_itemCache.empty()) return nil;
    const auto &s = _gameSnap;

    auto itemNameFor = [&](int id) -> NSString * {
        if (id < 0 || id >= static_cast<int>(_itemCache.size())) return @"---";
        return ns(_itemCache[id].name);
    };

    auto buildMember = [&](const smrpg::Member &m) -> SMRPGMemberInfo * {
        SMRPGMemberInfo *info = [SMRPGMemberInfo new];
        info.characterId = m.id;
        info.name = ns(m.name);
        info.hp = m.hp;
        info.maxHp = m.maxHp;
        info.level = m.level;
        info.exp = m.exp;
        info.expNext = m.expNext;
        info.speed = m.totalSpeed;
        info.attack = m.totalAttack;
        info.defense = m.totalDefense;
        info.magicAttack = m.totalMgAttack;
        info.magicDefense = m.totalMgDefense;
        info.baseSpeed = m.speed;
        info.baseAttack = m.baseAttack;
        info.baseDefense = m.baseDefense;
        info.baseMagicAttack = m.baseMgAttack;
        info.baseMagicDefense = m.baseMgDefense;
        info.weaponId = m.weapon;
        info.armorId = m.armor;
        info.accessoryId = m.accessory;
        info.weapon = (m.weapon != 0xFF) ? itemNameFor(m.weapon) : @"---";
        info.armor = (m.armor != 0xFF) ? itemNameFor(m.armor) : @"---";
        info.accessory = (m.accessory != 0xFF) ? itemNameFor(m.accessory) : @"---";
        info.recruited = m.recruited;

        NSMutableArray<SMRPGSpellInfo *> *spells = [NSMutableArray array];
        for (int sid = 0; sid < static_cast<int>(_spellCache.size()); sid++) {
            if ((m.magicMask & (1u << sid)) != 0) {
                const auto &sp = _spellCache[sid];
                if (!sp.name.empty()) {
                    SMRPGSpellInfo *si = [SMRPGSpellInfo new];
                    si.spellId = sp.id;
                    si.name = ns(sp.name);
                    si.fpCost = sp.fpCost;
                    si.magicPower = sp.magicPower;
                    si.element = sp.element;
                    si.usableOverworld = sp.usableOverworld;
                    [spells addObject:si];
                }
            }
        }
        info.spells = spells;
        return info;
    };

    SMRPGGameSnapshot *out = [SMRPGGameSnapshot new];
    out.inGame = s.inGame;
    out.fieldIdle = s.fieldIdle;
    out.scene = static_cast<SMRPGScene>(s.scene);
    out.fp = s.fp;
    out.maxFp = s.maxFp;
    out.coins = s.coins;
    out.frogCoins = s.frogCoins;
    out.starPieces = s.starPieces;
    out.hiddenChests = s.hiddenChests;
    out.superJumpStreak = s.superJumpStreak;
    out.playSeconds = s.playSeconds;
    out.location = s.location;
    out.locationName = ns(s.locationName);
    out.frame = s.frame;

    NSMutableArray<SMRPGMemberInfo *> *allM = [NSMutableArray arrayWithCapacity:5];
    for (int i = 0; i < 5; i++) [allM addObject:buildMember(s.chars[i])];
    out.allMembers = allM;

    NSMutableArray<SMRPGMemberInfo *> *party = [NSMutableArray array];
    for (int i = 0; i < 3; i++) {
        int id = s.party[i];
        if (id >= 0 && id < 5) [party addObject:allM[id]];
    }
    out.party = party;

    NSMutableArray<SMRPGMemberInfo *> *reserve = [NSMutableArray array];
    for (int i = 0; i < 2; i++) {
        int id = s.reserve[i];
        if (id >= 0 && id < 5) [reserve addObject:allM[id]];
    }
    out.reserve = reserve;

    auto convertItems = [&](const std::vector<smrpg::ItemEntry> &src) -> NSArray<SMRPGItemInfo *> * {
        NSMutableArray<SMRPGItemInfo *> *arr = [NSMutableArray arrayWithCapacity:src.size()];
        for (const auto &it : src) {
            if (it.id < 0 || it.id >= static_cast<int>(_itemCache.size())) continue;
            const auto &meta = _itemCache[it.id];
            if (meta.name.empty()) continue;
            SMRPGItemInfo *ii = [SMRPGItemInfo new];
            ii.itemId = it.id;
            ii.name = ns(meta.name);
            ii.count = it.count;
            ii.kind = it.kind;
            ii.price = meta.price;
            ii.icon = meta.icon;
            [arr addObject:ii];
        }
        return arr;
    };
    out.items = convertItems(s.items);
    out.equipment = convertItems(s.equipment);
    out.specialItems = convertItems(s.specialItems);

    NSMutableArray<SMRPGEnemyInfo *> *enemies = [NSMutableArray arrayWithCapacity:s.enemies.size()];
    for (const auto &e : s.enemies) {
        SMRPGEnemyInfo *ei = [SMRPGEnemyInfo new];
        ei.slot = e.slot;
        ei.speciesId = e.speciesId;
        ei.hp = e.hp;
        ei.maxHp = e.maxHp;
        ei.name = ns(e.name);
        ei.weakIce = e.weakIce;
        ei.weakThunder = e.weakThunder;
        ei.weakFire = e.weakFire;
        ei.weakJump = e.weakJump;
        [enemies addObject:ei];
    }
    out.enemies = enemies;

    return out;
}

- (SMRPGHaptic)takeHaptic {
    return static_cast<SMRPGHaptic>(_pendingHaptic.exchange(0, std::memory_order_acq_rel));
}

- (BOOL)saveStateSlot:(NSInteger)slot {
    std::lock_guard<std::mutex> lock(_engineLock);
    return (_engine && _engine->saveState(static_cast<int>(slot))) ? YES : NO;
}

- (BOOL)loadStateSlot:(NSInteger)slot {
    std::lock_guard<std::mutex> lock(_engineLock);
    if (!_engine) return NO;
    bool ok = _engine->loadState(static_cast<int>(slot));
    if (ok) {
        _audioRing.clear();
        {
            std::lock_guard<std::mutex> slock(_snapMutex);
            _gameSnap = _engine->snapshot();
        }
        _snapGen.fetch_add(1, std::memory_order_release);
    }
    return ok ? YES : NO;
}

- (BOOL)hasStateSlot:(NSInteger)slot {
    std::lock_guard<std::mutex> lock(_engineLock);
    return (_engine && _engine->hasState(static_cast<int>(slot))) ? YES : NO;
}

- (BOOL)resumeAvailable {
    std::lock_guard<std::mutex> lock(_engineLock);
    return (_engine && _engine->resumeAvailable()) ? YES : NO;
}

- (BOOL)resumeSuspended {
    std::lock_guard<std::mutex> lock(_engineLock);
    if (!_engine) return NO;
    bool ok = _engine->resume();
    if (ok) {
        _audioRing.clear();
        {
            std::lock_guard<std::mutex> slock(_snapMutex);
            _gameSnap = _engine->snapshot();
        }
        _snapGen.fetch_add(1, std::memory_order_release);
    }
    return ok ? YES : NO;
}

- (void)resetGame {
    std::lock_guard<std::mutex> lock(_engineLock);
    if (_engine) {
        _engine->reset();
        _audioRing.clear();
        {
            std::lock_guard<std::mutex> slock(_snapMutex);
            _gameSnap = _engine->snapshot();
        }
        _snapGen.fetch_add(1, std::memory_order_release);
    }
}

- (NSInteger)importSaveData:(NSData * _Nullable)data {
    if (!data || data.length == 0) return 3;
    std::lock_guard<std::mutex> lock(_engineLock);
    if (!_engine) return 2;
    int r = _engine->importSave(static_cast<const uint8_t *>(data.bytes), data.length);
    if (r == 0) {
        _audioRing.clear();
        {
            std::lock_guard<std::mutex> slock(_snapMutex);
            _gameSnap = _engine->snapshot();
        }
        _snapGen.fetch_add(1, std::memory_order_release);
    }
    return r;
}

// MARK: - 60 Hz Emulation Thread

- (void)emulationLoop {
    using clock = std::chrono::steady_clock;
    constexpr auto kFramePeriod = std::chrono::nanoseconds(1000000000LL / 60);
    constexpr auto kMinVsyncGap = std::chrono::milliseconds(11);
    constexpr auto kVsyncGrace = std::chrono::microseconds(2800);  // 16.67 + 2.8 = 19.5 ms fallback window
    std::vector<int16_t> audioBuf(static_cast<size_t>(kAudioDrainChunk * 2));

    auto lastFrameAt = clock::now() - kFramePeriod;
    auto fallbackDeadline = clock::now();
    double frameMs = 3.0;
    double hiddenMs = 1.5;

    while (!_stopThread.load(std::memory_order_acquire)) {
        if (_paused.load(std::memory_order_acquire)) {
            std::this_thread::sleep_for(std::chrono::milliseconds(20));
            auto now = clock::now();
            lastFrameAt = now - kFramePeriod;
            fallbackDeadline = now;
            continue;
        }

        // Phase-lock 1:1 to hardware CADisplayLink VSync so every VBlank displays
        // exactly one new SNES frame (eliminating 2-1-2-0 cadence judder), with an
        // automatic 60 Hz fallback deadline so main-thread hitches never starve audio.
        bool fromVsync = false;
        {
            std::unique_lock<std::mutex> vlock(_vsyncMutex);
            _vsyncCV.wait_until(vlock, fallbackDeadline, [self]() {
                return _hasPendingVsync || _stopThread.load(std::memory_order_acquire);
            });
            if (_stopThread.load(std::memory_order_acquire)) break;
            fromVsync = _hasPendingVsync;
            _hasPendingVsync = false;
        }

        auto t0 = clock::now();
        if (fromVsync) {
            // Ignore duplicate wakes (ProMotion 120 Hz blip or late VSync right after a fallback tick).
            if (t0 - lastFrameAt < kMinVsyncGap) {
                continue;
            }
            lastFrameAt = t0;
            fallbackDeadline = t0 + kFramePeriod + kVsyncGrace;
        } else {
            // Fallback tick during a main-thread stall: keep steady 60 Hz cadence for smooth audio.
            lastFrameAt = t0;
            fallbackDeadline += kFramePeriod;
            if (t0 - fallbackDeadline > kFramePeriod * 3) {
                fallbackDeadline = t0 + kFramePeriod;
            }
        }
        auto elapsedMs = [&](clock::time_point a) {
            return std::chrono::duration<double, std::milli>(clock::now() - a).count();
        };

        bool ff = _ffToggle.load(std::memory_order_acquire) || _ffHold.load(std::memory_order_acquire);
        int speed = ff ? std::max(2, _ffSpeed.load(std::memory_order_acquire)) : 1;

        {
            std::lock_guard<std::mutex> lock(_engineLock);
            if (!_engine) continue;

            // Apply live button mask + smart Auto-Run (holds Y when moving on field).
            auto applyButtons = [&]() {
                uint16_t mask = _userButtonMask.load(std::memory_order_acquire);
                bool moving = (mask & ((1u << smrpg::kUp) | (1u << smrpg::kDown) |
                                       (1u << smrpg::kLeft) | (1u << smrpg::kRight))) != 0;
                bool autoY = _autoRun.load(std::memory_order_acquire) && moving && _engine->canAutoRunNow();
                if (autoY) mask |= static_cast<uint16_t>(1u << smrpg::kY);

                for (int b = 0; b < smrpg::kButtonCount; b++) {
                    _engine->setButton(b, (mask & (1u << b)) != 0);
                }
            };

            // Dynamic rate control locks Snes9x's resampler to the live CoreAudio DAC clock,
            // centering the ring smoothly at 3200 frames (~67 ms) with zero dropouts.
            int64_t queued = _audioRing.availableFrames();
            int clampedQueued = static_cast<int>(std::max<int64_t>(0, std::min<int64_t>(queued, kAudioControlWindow)));
            _engine->updateDynamicAudioRate(kAudioControlWindow - clampedQueued, kAudioControlWindow);

            if (ff) {
                // Time-budgeted fast-forward so audio never starves during heavy SA-1 scenes.
                constexpr double kBudgetMs = 11.5;
                const double availHidden = (queued < kFramesPerTick * 2) ? 0.0 : std::max(0.0, kBudgetMs - frameMs);
                const int budgetExtra = static_cast<int>(availHidden / std::max(0.5, hiddenMs));
                const int plannedExtra = std::max(0, std::min(speed - 1, budgetExtra));
                _engine->setApuClockScale(1.0 / static_cast<double>(1 + plannedExtra));

                for (int extra = 0; extra < plannedExtra && elapsedMs(t0) + hiddenMs + frameMs < kBudgetMs; extra++) {
                    auto h0 = clock::now();
                    applyButtons();
                    _engine->runFrame(false);
                    hiddenMs = hiddenMs * 0.8 + elapsedMs(h0) * 0.2;
                }
            } else {
                _engine->setApuClockScale(1.0);
            }

            auto f0 = clock::now();
            applyButtons();
            _engine->runFrame(true);
            frameMs = frameMs * 0.8 + elapsedMs(f0) * 0.2;

            if (ff) {
                _engine->setApuClockScale(1.0);
            }

            // Drain all available 48 kHz stereo frames without any zero-padding or chunk skipping.
            while (true) {
                int got = _engine->drainAudio(audioBuf.data(), kAudioDrainChunk);
                if (got <= 0) break;
                _audioRing.push(audioBuf.data(), static_cast<size_t>(got));
                if (got < kAudioDrainChunk) break;
            }

            // Publish video frame for Metal.
            int w = _engine->topW();
            int h = _engine->topH();
            int ox = 0, oy = 0;
            screenShift(ox, oy);
            {
                std::lock_guard<std::mutex> tlock(_topMutex);
                _topSnap.width = w;
                _topSnap.height = h;
                _topSnap.orbitX = ox;
                _topSnap.orbitY = oy;
                _topSnap.px.assign(_engine->topPixels(), _engine->topPixels() + static_cast<size_t>(w * h));
                _topSnap.generation++;
                _topGen.store(_topSnap.generation, std::memory_order_release);
            }
            _topW.store(w, std::memory_order_release);
            _topH.store(h, std::memory_order_release);

            // Detect tactile game events for CoreHaptics.
            const auto &snap = _engine->snapshot();
            _scene.store(static_cast<int>(snap.scene), std::memory_order_release);
            _fieldIdle.store(snap.fieldIdle, std::memory_order_release);

            if (snap.inGame) {
                int hpSum = 0, lvSum = 0;
                for (int i = 0; i < 3; i++) {
                    int cid = snap.party[i];
                    if (cid >= 0 && cid < 5) {
                        hpSum += snap.chars[cid].hp;
                        lvSum += snap.chars[cid].level;
                    }
                }
                if (_prevLvSum >= 0 && lvSum > _prevLvSum) {
                    _pendingHaptic.store(SMRPGHapticLevelUp, std::memory_order_release);
                } else if (_prevStars >= 0 && snap.starPieces > _prevStars) {
                    _pendingHaptic.store(SMRPGHapticWin, std::memory_order_release);
                } else if (_prevHpSum >= 0 && hpSum < _prevHpSum) {
                    _pendingHaptic.store(SMRPGHapticHit, std::memory_order_release);
                }
                _prevHpSum = hpSum;
                _prevLvSum = lvSum;
                _prevStars = snap.starPieces;
            }

            // Copy plain snapshot struct ~15 Hz under _snapMutex so UI never blocks _engineLock.
            if ((snap.frame & 3u) == 0) {
                std::lock_guard<std::mutex> slock(_snapMutex);
                _gameSnap = snap;
                _snapGen.fetch_add(1, std::memory_order_release);
            }
        }

        int still = static_cast<int>((nowMs() - _lastInputMs) / 1000);
        _stillSeconds.store(still, std::memory_order_release);
    }
}

@end
