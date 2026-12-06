import Foundation
import MetalKit
import Observation
import QuartzCore
import SwiftUI
import UIKit

enum ControlMode: String, CaseIterable, Identifiable {
    case hybrid         // touch on game screen + bottom deck with floating stick & Jump/Action
    case touchScreen    // touch on game screen + bottom deck with large Jump/Action pads
    case touchPad       // classic flanking SNES D-pad + A/B/X/Y
    case controllerOnly // physical gamepad only

    var id: String { rawValue }
    var label: String {
        switch self {
        case .hybrid: return "Hybrid"
        case .touchScreen: return "Touch"
        case .touchPad: return "Pad"
        case .controllerOnly: return "Controller"
        }
    }
}

enum CRTFilter: String, CaseIterable, Identifiable {
    case off       = "off"
    case pvm       = "pvm"
    case trinitron = "trinitron"
    case tv        = "tv"

    var id: String { rawValue }
    var shortLabel: String {
        switch self {
        case .off: return "OFF"
        case .pvm: return "PVM"
        case .trinitron: return "CRT"
        case .tv: return "TV"
        }
    }
    var label: String {
        switch self {
        case .off: return "Off"
        case .pvm: return "PVM"
        case .trinitron: return "Trinitron"
        case .tv: return "Curved TV"
        }
    }
    var shaderMode: Int32 {
        switch self {
        case .off: return 0
        case .pvm: return 1
        case .trinitron: return 2
        case .tv: return 3
        }
    }
}

enum CompanionTab: String, CaseIterable, Identifiable {
    case party, items, special, equip, config, save
    var id: String { rawValue }
    var title: String {
        switch self {
        case .party: return "Party"
        case .items: return "Items"
        case .special: return "Special"
        case .equip: return "Equip"
        case .config: return "Config"
        case .save: return "Save"
        }
    }
    var shortTitle: String {
        switch self {
        case .party: return "PRTY"
        case .items: return "ITEM"
        case .special: return "SPCL"
        case .equip: return "EQUP"
        case .config: return "CFG"
        case .save: return "SAVE"
        }
    }
}

enum CompanionAction {
    case nextTab, prevTab, scrollUp, scrollDown
}

/// Runs the Super Mario RPG Duo engine: 60 Hz display link pacing, 48 kHz audio,
/// controls, CRT shader preferences, ROM/saves, and live companion snapshots.
@Observable
final class EmulatorSession {
    let bridge = SMRPGEngineBridge()
    let hinge = HingeObserver()
    let haptics = HapticEngine()
    let audio: AudioPlayer
    let gamepad: GamepadManager

    var isRunning = false
    var isPaused = false
    var romError: String? = nil
    var topWidth: Int = 256
    var topHeight: Int = 224
    var isFastForward = false
    var scene: SMRPGScene = .boot
    var isFieldIdle = false
    var game: SMRPGGameSnapshot? = nil
    var companionTab: CompanionTab = .party
    var companionScrollRequest = 0

    var crtFilter: CRTFilter {
        didSet {
            UserDefaults.standard.set(crtFilter.rawValue, forKey: "SMRPGCRTFilter")
            if !suppressCRTPresetSync { applyCRTPresetDefaults(crtFilter) }
        }
    }
    var crtScanlines: Bool {
        didSet { UserDefaults.standard.set(crtScanlines, forKey: "SMRPGCRTScanlines"); syncCRTFilterFromToggles() }
    }
    var crtMask: Bool {
        didSet { UserDefaults.standard.set(crtMask, forKey: "SMRPGCRTMask"); syncCRTFilterFromToggles() }
    }
    var crtGlow: Bool {
        didSet { UserDefaults.standard.set(crtGlow, forKey: "SMRPGCRTGlow"); syncCRTFilterFromToggles() }
    }
    var crtCurvature: Bool {
        didSet { UserDefaults.standard.set(crtCurvature, forKey: "SMRPGCRTCurvature"); syncCRTFilterFromToggles() }
    }

    var crtFlags: Int32 {
        var f: Int32 = 0
        if crtScanlines { f |= 1 }
        if crtMask      { f |= 2 }
        if crtGlow      { f |= 4 }
        if crtCurvature { f |= 8 }
        return f
    }

    var controlMode: ControlMode {
        didSet { UserDefaults.standard.set(controlMode.rawValue, forKey: "SMRPGControlMode") }
    }
    var autoRun: Bool {
        didSet {
            UserDefaults.standard.set(autoRun, forKey: "SMRPGAutoRun")
            bridge.setAutoRun(autoRun)
        }
    }
    var fastForwardSpeed: Int {
        didSet {
            UserDefaults.standard.set(fastForwardSpeed, forKey: "SMRPGFFSpeed")
            bridge.setFastForwardSpeed(fastForwardSpeed)
        }
    }
    var swapScreens: Bool {
        didSet { UserDefaults.standard.set(swapScreens, forKey: "SMRPGSwapScreens") }
    }
    var revealEnemyHP: Bool {
        didSet { UserDefaults.standard.set(revealEnemyHP, forKey: "SMRPGRevealEnemyHP") }
    }

    var presentRomPicker = false
    var presentSaveImporter = false
    var presentQuickMenu = false
    var presentResumePrompt = false
    var resumeTimestampText: String? = nil
    var statusBanner: String? = nil
    var stateSlotsUsed: [Bool] = [false, false, false]
    var isDimmed = false

    var directTouchEnabled: Bool { controlMode == .hybrid || controlMode == .touchScreen }
    var showTouchPad: Bool { controlMode == .touchPad && !gamepad.hasPhysicalController }
    var topAspectRatio: CGFloat {
        // Authentic SNES 4:3 CRT aspect ratio (8:7 pixel aspect -> 4:3 display).
        return 4.0 / 3.0
    }

    private var displayLink: CADisplayLink?
    private weak var activeMetalView: MTKView?
    private var lastSnapGen: UInt64 = 0
    private var vsyncTick: Int = 0
    private var bannerTask: Task<Void, Never>?
    private var suppressCRTPresetSync = false
    private var lastActivityTime = CACurrentMediaTime()

    private let fm = FileManager.default
    var docsURL: URL { fm.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    var savesURL: URL { docsURL.appendingPathComponent("Saves", isDirectory: true) }
    var storedRomURL: URL { docsURL.appendingPathComponent("smrpg.sfc") }

    init() {
        let ud = UserDefaults.standard
        let savedFilter = CRTFilter(rawValue: ud.string(forKey: "SMRPGCRTFilter") ?? "") ?? .trinitron
        self.crtFilter = savedFilter
        self.crtScanlines = ud.object(forKey: "SMRPGCRTScanlines") != nil ? ud.bool(forKey: "SMRPGCRTScanlines") : (savedFilter != .off)
        self.crtMask      = ud.object(forKey: "SMRPGCRTMask") != nil ? ud.bool(forKey: "SMRPGCRTMask") : (savedFilter == .trinitron || savedFilter == .tv)
        self.crtGlow      = ud.object(forKey: "SMRPGCRTGlow") != nil ? ud.bool(forKey: "SMRPGCRTGlow") : (savedFilter != .off)
        self.crtCurvature = ud.object(forKey: "SMRPGCRTCurvature") != nil ? ud.bool(forKey: "SMRPGCRTCurvature") : (savedFilter == .tv)

        self.controlMode = ControlMode(rawValue: ud.string(forKey: "SMRPGControlMode") ?? "") ?? .hybrid
        self.autoRun = ud.object(forKey: "SMRPGAutoRun") != nil ? ud.bool(forKey: "SMRPGAutoRun") : true
        let ff = ud.integer(forKey: "SMRPGFFSpeed")
        self.fastForwardSpeed = (2...6).contains(ff) ? ff : 3
        self.swapScreens = ud.bool(forKey: "SMRPGSwapScreens")
        self.revealEnemyHP = ud.bool(forKey: "SMRPGRevealEnemyHP")

        self.audio = AudioPlayer(bridge: bridge)
        var activityClosure: (() -> Void)?
        self.gamepad = GamepadManager(bridge: bridge) { activityClosure?() }
        activityClosure = { [weak self] in self?.noteInputActivity() }

        self.gamepad.onCompanion = { [weak self] action in
            self?.handleCompanionAction(action)
        }

        bridge.setAutoRun(autoRun)
        bridge.setFastForwardSpeed(fastForwardSpeed)

        try? fm.createDirectory(at: savesURL, withIntermediateDirectories: true)
        autoBootIfRomPresent()
    }

    deinit {
        stopDisplayLink()
        audio.stop()
        bridge.stop()
    }

    // MARK: - ROM Management

    private func autoBootIfRomPresent() {
        // Support -SMRPGRom /path/to/smrpg.sfc launch arg for Simulator testing.
        if let launchRom = UserDefaults.standard.string(forKey: "SMRPGRom"),
           fm.fileExists(atPath: launchRom) {
            startROM(at: URL(fileURLWithPath: launchRom))
            return
        }
        if fm.fileExists(atPath: storedRomURL.path) {
            startROM(at: storedRomURL)
            return
        }
        // Scan Documents for any .sfc / .smc dropped via Files app.
        if let files = try? fm.contentsOfDirectory(at: docsURL, includingPropertiesForKeys: nil) {
            for f in files where ["sfc", "smc"].contains(f.pathExtension.lowercased()) {
                if SMRPGEngineBridge.checkROM(atPath: f.path) == .ok {
                    startROM(at: f)
                    return
                }
            }
        }
    }

    func importAndStartROM(from url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }

        let status = SMRPGEngineBridge.checkROM(atPath: url.path)
        switch status {
        case .ok:
            do {
                if fm.fileExists(atPath: storedRomURL.path) { try fm.removeItem(at: storedRomURL) }
                try fm.copyItem(at: url, to: storedRomURL)
                romError = nil
                startROM(at: storedRomURL)
            } catch {
                romError = "Could not copy ROM into app storage: \(error.localizedDescription)"
            }
        case .wrongSize:
            romError = "Wrong file size. Please select an unmodified 4 MB Super Mario RPG (USA) SNES ROM (.sfc or .smc)."
        case .wrongGame:
            romError = "This doesn't match the unmodified Super Mario RPG: Legend of the Seven Stars (USA) ROM (CRC32 1b8a0625)."
        case .unreadable:
            romError = "Could not read the selected file."
        @unknown default:
            romError = "Unsupported ROM file."
        }
    }

    func startROM(at url: URL) {
        try? fm.createDirectory(at: savesURL, withIntermediateDirectories: true)
        guard bridge.start(withROMPath: url.path, saveDirectory: savesURL.path) else {
            romError = "Failed to initialize Super Mario RPG engine."
            return
        }
        if let descData = bridge.copyDescFontData() {
            SMRPGPixelFont.shared.loadDesc(from: descData)
        }
        if let menuData = bridge.copyMenuFontData() {
            SMRPGPixelFont.shared.loadMenu(from: menuData)
        }
        isRunning = true
        refreshStateSlots()
        game = bridge.copySnapshot()
        startDisplayLink()

        if bridge.resumeAvailable() {
            bridge.setPaused(true)
            isPaused = true
            resumeTimestampText = formatResumeDate()
            presentResumePrompt = true
        } else {
            isPaused = false
            presentResumePrompt = false
            resumeTimestampText = nil
            audio.start()
            noteInputActivity()
        }
    }

    func continueFromResume() {
        guard presentResumePrompt else { return }
        let ok = bridge.resumeSuspended()
        presentResumePrompt = false
        resumeTimestampText = nil
        isPaused = false
        bridge.setPaused(false)
        game = bridge.copySnapshot()
        audio.start()
        haptics.play(.click)
        if ok {
            showBanner("Picked up where you left off.")
        }
        noteInputActivity()
    }

    func startFreshFromTitle() {
        guard presentResumePrompt else { return }
        let resumeURL = savesURL.appendingPathComponent("resume.state")
        try? fm.removeItem(at: resumeURL)
        bridge.resetGame()
        presentResumePrompt = false
        resumeTimestampText = nil
        isPaused = false
        bridge.setPaused(false)
        game = bridge.copySnapshot()
        audio.start()
        haptics.play(.click)
        noteInputActivity()
    }

    private func formatResumeDate() -> String? {
        let resumeURL = savesURL.appendingPathComponent("resume.state")
        guard let attrs = try? fm.attributesOfItem(atPath: resumeURL.path),
              let modified = attrs[.modificationDate] as? Date else {
            return nil
        }
        let fmt = RelativeDateTimeFormatter()
        fmt.unitsStyle = .short
        return "Saved \(fmt.localizedString(for: modified, relativeTo: Date()))"
    }

    func attachMetalView(_ view: MTKView) {
        if activeMetalView !== view {
            activeMetalView = view
        }
    }

    // MARK: - Display Link & Lifecycle

    private func startDisplayLink() {
        stopDisplayLink()
        let link = CADisplayLink(target: DisplayLinkProxy(self), selector: #selector(DisplayLinkProxy.tick(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 60, preferred: 60)
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
    }

    fileprivate func onVsync(_ link: CADisplayLink) {
        // 1. Present the already-finished SNES frame on this exact hardware VBlank.
        activeMetalView?.draw()

        // 2. Immediately wake the emulation thread to render the next frame during the ~15 ms window before next VBlank.
        let tsNs = Int64(link.timestamp * 1_000_000_000.0)
        bridge.vsync(withTimestampNanos: tsNs)

        // Only mutate @Observable properties when values actually change — unconditional
        // 60 Hz writes force full SwiftUI RootView/TouchControlDeck rebuilds every frame.
        let tw = bridge.topWidth
        let th = bridge.topHeight
        if tw != topWidth { topWidth = tw }
        if th != topHeight { topHeight = th }
        let ff = bridge.isFastForward
        if ff != isFastForward { isFastForward = ff }
        let sc = bridge.scene
        if sc != scene { scene = sc }
        let idle = bridge.isFieldIdle
        if idle != isFieldIdle { isFieldIdle = idle }

        let haptic = bridge.takeHaptic()
        if haptic != .none {
            haptics.play(haptic)
        }

        vsyncTick += 1
        if vsyncTick % 6 == 0 {
            let gen = bridge.snapshotGeneration
            if gen != lastSnapGen {
                lastSnapGen = gen
                game = bridge.copySnapshot()
            }
        }

        let idleSec = CACurrentMediaTime() - lastActivityTime
        let shouldDim = idleSec > 180.0
        if shouldDim != isDimmed { isDimmed = shouldDim }
    }

    private final class DisplayLinkProxy: NSObject {
        weak var owner: EmulatorSession?
        init(_ owner: EmulatorSession) { self.owner = owner }
        @objc func tick(_ link: CADisplayLink) { owner?.onVsync(link) }
    }

    func handleScenePhase(_ phase: ScenePhase) {
        switch phase {
        case .active:
            if isRunning && !presentResumePrompt {
                bridge.setPaused(false)
                isPaused = false
                audio.resume()
                noteInputActivity()
            }
        case .inactive:
            if isRunning {
                gamepad.releaseAll()
            }
        case .background:
            if isRunning {
                gamepad.releaseAll()
                bridge.setPaused(true)
                isPaused = true
                if !presentResumePrompt {
                    bridge.suspend()
                }
                audio.pause()
            }
        @unknown default:
            break
        }
    }

    func noteInputActivity() {
        lastActivityTime = CACurrentMediaTime()
        if isDimmed { isDimmed = false }
    }

    // MARK: - Actions & Saves

    func toggleAutoRun() {
        autoRun.toggle()
        haptics.play(.tick)
        noteInputActivity()
    }

    func toggleFastForward() {
        bridge.toggleFastForward()
        isFastForward = bridge.isFastForward
        haptics.play(.tick)
        noteInputActivity()
    }

    func saveState(_ slot: Int) {
        if bridge.saveStateSlot(slot) {
            refreshStateSlots()
            haptics.play(.click)
            showBanner("Saved to Slot \(slot)")
        } else {
            showBanner("Save failed")
        }
        noteInputActivity()
    }

    func loadState(_ slot: Int) {
        if bridge.loadStateSlot(slot) {
            game = bridge.copySnapshot()
            haptics.play(.click)
            showBanner("Loaded Slot \(slot)")
        } else {
            showBanner("Slot \(slot) is empty")
        }
        noteInputActivity()
    }

    func refreshStateSlots() {
        stateSlotsUsed = (1...3).map { bridge.hasStateSlot($0) }
    }

    func resetGame() {
        bridge.resetGame()
        game = bridge.copySnapshot()
        haptics.play(.click)
        showBanner("Game Reset")
        noteInputActivity()
    }

    func importBatterySave(from url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else {
            showBanner("Could not read save file")
            return
        }
        let code = bridge.importSave(data)
        if code == 0 {
            game = bridge.copySnapshot()
            showBanner("Battery save imported")
        } else if code == 1 {
            showBanner("Not a valid 32 KB SMRPG .srm save")
        } else {
            showBanner("Save import failed")
        }
    }

    func showBanner(_ text: String) {
        bannerTask?.cancel()
        withAnimation(.easeInOut(duration: 0.18)) { statusBanner = text }
        bannerTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.25)) { self.statusBanner = nil }
            }
        }
    }

    private func handleCompanionAction(_ action: CompanionAction) {
        let all = CompanionTab.allCases
        switch action {
        case .nextTab:
            if let idx = all.firstIndex(of: companionTab) {
                companionTab = all[(idx + 1) % all.count]
                haptics.play(.tick)
            }
        case .prevTab:
            if let idx = all.firstIndex(of: companionTab) {
                companionTab = all[(idx - 1 + all.count) % all.count]
                haptics.play(.tick)
            }
        case .scrollUp:
            companionScrollRequest -= 1
        case .scrollDown:
            companionScrollRequest += 1
        }
    }

    private func applyCRTPresetDefaults(_ preset: CRTFilter) {
        suppressCRTPresetSync = true
        switch preset {
        case .off:
            crtScanlines = false; crtMask = false; crtGlow = false; crtCurvature = false
        case .pvm:
            crtScanlines = true; crtMask = false; crtGlow = true; crtCurvature = false
        case .trinitron:
            crtScanlines = true; crtMask = true; crtGlow = true; crtCurvature = false
        case .tv:
            crtScanlines = true; crtMask = true; crtGlow = true; crtCurvature = true
        }
        suppressCRTPresetSync = false
    }

    private func syncCRTFilterFromToggles() {
        guard !suppressCRTPresetSync else { return }
        suppressCRTPresetSync = true
        if !crtScanlines && !crtMask && !crtGlow && !crtCurvature {
            crtFilter = .off
        } else if crtFilter == .off {
            crtFilter = .trinitron
        }
        suppressCRTPresetSync = false
    }
}
