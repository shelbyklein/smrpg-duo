import SwiftUI
import UniformTypeIdentifiers

struct RootView: View {
    @Bindable var session: EmulatorSession
    @Environment(\.scenePhase) private var scenePhase

    @State private var coverFocusCompanion = false
    @State private var showCompactCompanion = false

    var body: some View {
        GeometryReader { geo in
            // Simulator test switches:
            // -SMRPGDuoCover 1 forces the cover screen layout
            // -SMRPGDuoPreview 1 simulates the unfolded Duo inner display (669x951 portrait)
            // -SMRPGDuoPreviewSize WxH simulates any custom screen size
            let forcedCover = UserDefaults.standard.bool(forKey: "SMRPGDuoCover")
            let preview = UserDefaults.standard.bool(forKey: "SMRPGDuoPreview")
            let custom = UserDefaults.standard.string(forKey: "SMRPGDuoPreviewSize")?
                .split(separator: "x").compactMap { Double($0) }
            let isSimulatedSize = preview || custom?.count == 2
            let size: CGSize = custom?.count == 2
                ? CGSize(width: custom![0], height: custom![1])
                : preview ? CGSize(width: 669, height: 951) : geo.size
            let topInset: CGFloat = isSimulatedSize ? 0 : geo.safeAreaInsets.top
            let isCover = forcedCover || DuoDevice.isCover(size)
            let isLandscape = size.width > size.height
            let isUnfoldedInner = !isCover && min(size.width, size.height) >= DuoDevice.coverLimit

            ZStack {
                Color.black.ignoresSafeArea()

                HingeSensorView(observer: session.hinge)
                    .frame(width: 1, height: 1)
                    .allowsHitTesting(false)

                if !session.isRunning {
                    RomPickerView(session: session, compact: isCover || size.width < 460)
                        .padding(.top, topInset)
                } else if isUnfoldedInner && !isLandscape {
                    unfoldedPortraitLayout(size: size, topInset: topInset)
                } else if isUnfoldedInner && isLandscape {
                    unfoldedLandscapeLayout(size: size, topInset: topInset)
                } else if isLandscape {
                    compactLandscapeLayout(
                        size: size,
                        leadingInset: isSimulatedSize ? 0 : geo.safeAreaInsets.leading,
                        trailingInset: isSimulatedSize ? 0 : geo.safeAreaInsets.trailing
                    )
                } else {
                    compactPortraitLayout(size: size, topInset: topInset)
                }

                if session.presentResumePrompt {
                    resumePromptOverlay(
                        size: size,
                        topInset: topInset,
                        isUnfoldedInner: isUnfoldedInner,
                        isLandscape: isLandscape
                    )
                    .transition(.opacity)
                }

                if let banner = session.statusBanner {
                    VStack {
                        Text(banner)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.2), lineWidth: 1))
                            .padding(.top, max(12, topInset + 4))
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .allowsHitTesting(false)
                }
            }
            .frame(width: size.width, height: size.height)
            .scaleEffect(isSimulatedSize
                         ? min(geo.size.width / size.width, geo.size.height / size.height)
                         : 1.0)
            .frame(width: geo.size.width, height: geo.size.height)
            .onChange(of: geo.size, initial: true) { _, newSize in
                DuoDevice.recordScreenSize(newSize)
            }
        }
        .ignoresSafeArea()
        .background(Color.black.ignoresSafeArea())
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .defersSystemGestures(on: .all)
        .onChange(of: scenePhase) { _, phase in
            session.handleScenePhase(phase)
        }
        .fileImporter(
            isPresented: $session.presentRomPicker,
            allowedContentTypes: [.data, .item],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    session.importAndStartROM(from: url)
                }
            case .failure(let error):
                session.romError = "Could not open file: \(error.localizedDescription)"
            }
        }
        .background(
            Color.clear
                .fileImporter(
                    isPresented: $session.presentSaveImporter,
                    allowedContentTypes: [.data, .item],
                    allowsMultipleSelection: false
                ) { result in
                    if case .success(let urls) = result, let url = urls.first {
                        session.importBatterySave(from: url)
                    }
                }
        )
        .sheet(isPresented: $session.presentQuickMenu) {
            quickMenuSheet
        }
    }

    private var showBottomTouchDeck: Bool {
        session.directTouchEnabled && !session.gamepad.hasPhysicalController
    }

    private let duoHingeGap: CGFloat = 18
    private let duoHingeRadius: CGFloat = 26

    // MARK: - Unfolded Duo Portrait / Clamshell

    @ViewBuilder
    private func unfoldedPortraitLayout(size: CGSize, topInset: CGFloat) -> some View {
        let upperH = floor((size.height - duoHingeGap) * 0.5)
        let lowerH = size.height - duoHingeGap - upperH
        let stripH: CGFloat = showBottomTouchDeck ? 0 : 24
        let upperClip = UnevenRoundedRectangle(
            topLeadingRadius: 0, bottomLeadingRadius: duoHingeRadius,
            bottomTrailingRadius: duoHingeRadius, topTrailingRadius: 0, style: .continuous
        )
        let lowerClip = UnevenRoundedRectangle(
            topLeadingRadius: duoHingeRadius, bottomLeadingRadius: 0,
            bottomTrailingRadius: 0, topTrailingRadius: duoHingeRadius, style: .continuous
        )

        if session.swapScreens {
            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    ZStack {
                        SMRPGTheme.bg
                        bottomScreenView
                            .padding(.top, topInset)
                            .padding(.bottom, 6)
                    }
                    if stripH > 0 {
                        hingeControlStrip(compact: false)
                            .frame(width: size.width, height: stripH)
                    }
                }
                .frame(width: size.width, height: upperH)
                .clipShape(upperClip)

                Color.black.frame(width: size.width, height: duoHingeGap)

                swappedLowerGamePane(size: CGSize(width: size.width, height: lowerH), compact: false)
                    .clipShape(lowerClip)
            }
            .background(Color.black)
        } else {
            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    topScreenContainer
                        .padding(.top, topInset)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    if stripH > 0 {
                        hingeControlStrip(compact: false)
                            .frame(width: size.width, height: stripH)
                    }
                }
                .frame(width: size.width, height: upperH)
                .background(Color.black)
                .clipShape(upperClip)

                Color.black.frame(width: size.width, height: duoHingeGap)

                bottomPaneContainer(size: CGSize(width: size.width, height: lowerH), compact: false, topPad: 6)
                    .clipShape(lowerClip)
            }
            .background(Color.black)
        }
    }

    @ViewBuilder
    private func swappedLowerGamePane(size: CGSize, compact: Bool) -> some View {
        if showBottomTouchDeck {
            let deckH = round(size.height * 0.36)
            let gameH = max(120, size.height - deckH)
            VStack(spacing: 0) {
                topScreenContainer
                    .frame(width: size.width, height: gameH)
                    .background(Color.black)
                deckView(compact: compact, showUtilityBar: true)
                    .frame(width: size.width, height: deckH)
            }
            .frame(width: size.width, height: size.height)
        } else if session.showTouchPad {
            let flankW = max(116, min(142, size.width * 0.20))
            ZStack {
                Color.black
                HStack(spacing: 4) {
                    leftFlankControls(width: flankW)
                    topScreenContainer.frame(maxWidth: .infinity, maxHeight: .infinity)
                    rightFlankControls(width: flankW)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
            }
            .frame(width: size.width, height: size.height)
        } else {
            topScreenContainer
                .frame(width: size.width, height: size.height)
                .background(Color.black)
        }
    }

    @ViewBuilder
    private func bottomPaneContainer(size: CGSize, compact: Bool, topPad: CGFloat = 0) -> some View {
        if showBottomTouchDeck {
            let barTop = max(4, topPad + 2)
            let barBottom: CGFloat = compact ? 4 : 5
            let barH = (compact ? 28.0 : 34.0) + barTop + barBottom
            let isHybrid = session.controlMode == .hybrid
            let padH: CGFloat = compact
                ? round(min(148, max(116, size.height * (isHybrid ? 0.36 : 0.29))))
                : round(min(188, max(142, size.height * (isHybrid ? 0.38 : 0.30))))
            let compH = max(110, size.height - barH - padH)

            VStack(spacing: 0) {
                deckUtilityBar(compact: compact, topPad: barTop, bottomPad: barBottom)
                    .frame(width: size.width, height: barH)

                ZStack {
                    SMRPGTheme.bg
                    bottomScreenView
                }
                .frame(width: size.width, height: compH)

                deckView(compact: compact, showUtilityBar: false)
                    .frame(width: size.width, height: padH)
            }
            .frame(width: size.width, height: size.height)
        } else {
            ZStack {
                SMRPGTheme.bg
                if session.showTouchPad {
                    let flankW = max(116, min(142, size.width * 0.20))
                    HStack(spacing: 4) {
                        leftFlankControls(width: flankW)
                        bottomScreenView.padding(.top, topPad)
                        rightFlankControls(width: flankW)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                } else {
                    bottomScreenView.padding(.top, topPad)
                }
            }
            .frame(width: size.width, height: size.height)
        }
    }

    // MARK: - Unfolded Duo Landscape (Book Split)

    @ViewBuilder
    private func unfoldedLandscapeLayout(size: CGSize, topInset: CGFloat) -> some View {
        let leftW = floor((size.width - duoHingeGap) * 0.5)
        let rightW = size.width - duoHingeGap - leftW
        let leftClip = UnevenRoundedRectangle(
            topLeadingRadius: 0, bottomLeadingRadius: 0,
            bottomTrailingRadius: duoHingeRadius, topTrailingRadius: duoHingeRadius, style: .continuous
        )
        let rightClip = UnevenRoundedRectangle(
            topLeadingRadius: duoHingeRadius, bottomLeadingRadius: duoHingeRadius,
            bottomTrailingRadius: 0, topTrailingRadius: 0, style: .continuous
        )

        let gameW = session.swapScreens ? rightW : leftW
        let compW = session.swapScreens ? leftW : rightW

        let gameColumn = VStack(spacing: 0) {
            if !showBottomTouchDeck {
                hingeControlStrip(compact: false)
                    .padding(.top, topInset)
                    .frame(height: 24 + topInset)
            }
            topScreenContainer
                .padding(.top, showBottomTouchDeck ? topInset : 0)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if session.showTouchPad {
                compactBottomGamepadRow(height: 150)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 6)
            }
        }
        .frame(width: gameW, height: size.height)
        .background(Color.black)

        let companionColumn = Group {
            if showBottomTouchDeck {
                let barTop = max(6, topInset + 4)
                let barBottom: CGFloat = 4
                let barH = 28.0 + barTop + barBottom
                let isHybrid = session.controlMode == .hybrid
                let padH = round(min(180, max(124, size.height * (isHybrid ? 0.34 : 0.26))))
                let compH = max(120, size.height - barH - padH)

                VStack(spacing: 0) {
                    deckUtilityBar(compact: true, topPad: barTop, bottomPad: barBottom)
                        .frame(width: compW, height: barH)
                    ZStack {
                        SMRPGTheme.bg
                        bottomScreenView
                    }
                    .frame(width: compW, height: compH)
                    deckView(compact: true, showUtilityBar: false)
                        .frame(width: compW, height: padH)
                }
                .frame(width: compW, height: size.height)
            } else {
                ZStack {
                    SMRPGTheme.bg
                    bottomScreenView
                }
                .frame(width: compW, height: size.height)
            }
        }

        HStack(spacing: 0) {
            if session.swapScreens {
                companionColumn.clipShape(leftClip)
                Color.black.frame(width: duoHingeGap, height: size.height)
                gameColumn.clipShape(rightClip)
            } else {
                gameColumn.clipShape(leftClip)
                Color.black.frame(width: duoHingeGap, height: size.height)
                companionColumn.clipShape(rightClip)
            }
        }
        .background(Color.black)
    }

    // MARK: - Cover Screen / Slab iPhone (Portrait)

    @ViewBuilder
    private func compactPortraitLayout(size: CGSize, topInset: CGFloat) -> some View {
        let usableH = max(320, size.height - topInset)
        let minLowerH: CGFloat = showBottomTouchDeck ? 260 : 180
        let maxTopH = max(200, usableH - minLowerH)
        let naturalTopH = min(maxTopH, round(size.width * 3.0 / 4.0))
        let topRegionH = naturalTopH + topInset

        if showBottomTouchDeck {
            let remainingH = max(200, size.height - topRegionH)
            let isHybrid = session.controlMode == .hybrid

            VStack(spacing: 0) {
                if session.swapScreens {
                    let deckH = round(min(isHybrid ? 176 : 136, max(isHybrid ? 142 : 110, remainingH * (isHybrid ? 0.50 : 0.38))))
                    let compH = max(92, remainingH - deckH)
                    ZStack {
                        SMRPGTheme.bg
                        bottomScreenView
                    }
                    .padding(.top, topInset)
                    .frame(width: size.width, height: compH + topInset)
                    .background(SMRPGTheme.bg)

                    topScreenContainer
                        .frame(width: size.width, height: naturalTopH)
                        .background(Color.black)

                    deckView(compact: true, showUtilityBar: true)
                        .frame(width: size.width, height: deckH)
                } else {
                    let barH: CGFloat = 34
                    let padH = round(min(isHybrid ? 148 : 108, max(isHybrid ? 118 : 90, remainingH * (isHybrid ? 0.42 : 0.32))))
                    let midCompH = max(90, remainingH - barH - padH)

                    topScreenContainer
                        .padding(.top, topInset)
                        .frame(width: size.width, height: topRegionH)
                        .background(Color.black)

                    deckUtilityBar(compact: true, topPad: 3, bottomPad: 3)
                        .frame(width: size.width, height: barH)

                    ZStack {
                        SMRPGTheme.bg
                        bottomScreenView
                    }
                    .frame(width: size.width, height: midCompH)

                    deckView(compact: true, showUtilityBar: false)
                        .frame(width: size.width, height: padH)
                }
            }
        } else {
            VStack(spacing: 0) {
                if !session.swapScreens {
                    topScreenContainer
                        .padding(.top, topInset)
                        .frame(width: size.width, height: topRegionH)
                        .background(Color.black)
                } else {
                    ZStack {
                        SMRPGTheme.bg
                        bottomScreenView
                    }
                    .padding(.top, topInset)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(SMRPGTheme.bg)
                }

                HStack(spacing: 8) {
                    if session.showTouchPad {
                        Button { coverFocusCompanion.toggle() } label: {
                            Label(coverFocusCompanion ? "Controls" : "Full Companion",
                                  systemImage: coverFocusCompanion ? "gamecontroller" : "rectangle.expand.vertical")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Color.white.opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                    if let name = session.gamepad.connectedControllerName {
                        Label(name, systemImage: "gamecontroller.fill")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(SMRPGTheme.gold)
                            .lineLimit(1)
                    }
                    Button { session.swapScreens.toggle() } label: {
                        Image(systemName: "arrow.up.arrow.down")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color(white: 0.85))
                    }
                    .buttonStyle(.plain)
                    menuButton
                }
                .padding(.horizontal, 10)
                .frame(width: size.width, height: 28)
                .background(SMRPGTheme.bg2)

                if session.swapScreens {
                    topScreenContainer
                        .frame(width: size.width, height: naturalTopH)
                        .background(Color.black)
                } else {
                    ZStack {
                        SMRPGTheme.bg
                        bottomScreenView
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                if !coverFocusCompanion && session.showTouchPad {
                    compactBottomGamepadRow(height: min(172, size.height * 0.27))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(SMRPGTheme.bg2)
                }
            }
        }
    }

    // MARK: - Cover Screen / Slab iPhone (Landscape)

    @ViewBuilder
    private func compactLandscapeLayout(size: CGSize, leadingInset: CGFloat, trailingInset: CGFloat) -> some View {
        let controllerOnly = session.gamepad.hasPhysicalController || session.controlMode == .controllerOnly
        let companionVisible = showCompactCompanion
        let railH: CGFloat = controllerOnly ? 44 : 62
        let stageH = max(160, size.height - railH)

        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                topScreenContainer(holdJoystick: !controllerOnly)
                    .frame(width: size.width, height: stageH)
                    .background(Color.black)

                if companionVisible {
                    ZStack {
                        SMRPGTheme.bg
                        bottomScreenView
                    }
                    .frame(width: size.width, height: stageH)
                    .transition(.opacity)

                    DeckPillButton("Game", icon: .close, active: false) {
                        withAnimation(.easeInOut(duration: 0.16)) { showCompactCompanion = false }
                        session.noteInputActivity()
                    }
                    .frame(width: 78, height: 28)
                    .padding(.top, 8)
                    .padding(.trailing, max(10, trailingInset))
                }
            }
            .frame(width: size.width, height: stageH)

            CompactLandscapeRail(
                controllerOnly: controllerOnly,
                controllerName: session.gamepad.connectedControllerName,
                isAutoRun: session.autoRun,
                isFastForward: session.isFastForward,
                companionOpen: companionVisible,
                leadingInset: leadingInset,
                trailingInset: trailingInset,
                onHoldButton: { btn, down in session.gamepad.setButton(btn, down: down) },
                onPulseButton: { btn in session.gamepad.pulseButton(btn) },
                onToggleAutoRun: { session.toggleAutoRun() },
                onToggleFastForward: { session.toggleFastForward() },
                onToggleCompanion: {
                    withAnimation(.easeInOut(duration: 0.16)) { showCompactCompanion.toggle() }
                    session.noteInputActivity()
                },
                onOpenMenu: { session.presentQuickMenu = true }
            )
            .frame(width: size.width, height: railH)
        }
        .frame(width: size.width, height: size.height)
    }

    // MARK: - Shared Components

    private var topScreenContainer: some View {
        topScreenContainer(holdJoystick: false)
    }

    private func topScreenContainer(holdJoystick: Bool) -> some View {
        GeometryReader { geo in
            ZStack {
                Color.black
                ScreenMetalView(
                    bridge: session.bridge,
                    crtFilter: session.crtFilter,
                    crtFlags: session.crtFlags,
                    onAttachMetalView: { view in session.attachMetalView(view) }
                )
                    .aspectRatio(session.topAspectRatio, contentMode: .fit)
                    .opacity(session.isDimmed ? 0.35 : 1)

                if holdJoystick || session.controlMode != .controllerOnly {
                    GameTouchSurface(
                        holdJoystickMode: holdJoystick,
                        onHoldButton: { btn, down in session.gamepad.setButton(btn, down: down) },
                        onPulseButton: { btn in session.gamepad.pulseButton(btn) },
                        onInputActivity: { session.noteInputActivity() }
                    )
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private var bottomScreenView: some View {
        CompanionView(session: session)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .opacity(session.isDimmed ? 0.35 : 1)
    }

    private func deckUtilityBar(compact: Bool, topPad: CGFloat = 6, bottomPad: CGFloat = 5) -> some View {
        DeckUtilityBar(
            compact: compact,
            isAutoRun: session.autoRun,
            isFastForward: session.isFastForward,
            topPad: topPad,
            bottomPad: bottomPad,
            onPulseButton: { btn in session.gamepad.pulseButton(btn) },
            onToggleAutoRun: { session.toggleAutoRun() },
            onToggleFastForward: { session.toggleFastForward() },
            onSwapScreens: {
                session.swapScreens.toggle()
                session.noteInputActivity()
            },
            onOpenMenu: { session.presentQuickMenu = true }
        )
    }

    private func deckView(compact: Bool, showUtilityBar: Bool) -> some View {
        TouchControlDeck(
            compact: compact,
            showStick: session.controlMode == .hybrid,
            showUtilityBar: showUtilityBar,
            isAutoRun: session.autoRun,
            isFastForward: session.isFastForward,
            onHoldButton: { btn, down in session.gamepad.setButton(btn, down: down) },
            onPulseButton: { btn in session.gamepad.pulseButton(btn) },
            onToggleAutoRun: { session.toggleAutoRun() },
            onToggleFastForward: { session.toggleFastForward() },
            onSwapScreens: {
                session.swapScreens.toggle()
                session.noteInputActivity()
            },
            onOpenMenu: { session.presentQuickMenu = true }
        )
    }

    private func hingeControlStrip(compact: Bool) -> some View {
        HStack(spacing: compact ? 5 : 8) {
            if session.hinge.isClamshell, let deg = session.hinge.angleDegrees {
                Label("\(Int(deg.rounded()))°", systemImage: "laptopcomputer")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color(white: 0.6))
            }
            if let name = session.gamepad.connectedControllerName {
                Label(name, systemImage: "gamecontroller.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(SMRPGTheme.gold)
                    .lineLimit(1)
            }
            Spacer()
            Button {
                session.swapScreens.toggle()
                session.noteInputActivity()
            } label: {
                Label("Swap", systemImage: "arrow.up.arrow.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color(white: 0.85))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.10), in: Capsule())
            }
            .buttonStyle(.plain)
            menuButton
        }
        .padding(.horizontal, compact ? 8 : 12)
        .background(SMRPGTheme.bg2)
    }

    private var menuButton: some View {
        Button { session.presentQuickMenu = true } label: {
            Image(systemName: "ellipsis.circle.fill")
                .font(.system(size: 16))
                .foregroundStyle(Color(white: 0.85))
        }
        .buttonStyle(.plain)
    }

    private func leftFlankControls(width: CGFloat) -> some View {
        VStack(spacing: 10) {
            TouchPillButton("L") { session.gamepad.setButton(.L, down: $0) }.frame(height: 28)
            Spacer(minLength: 4)
            TouchDPadView { btn, down in session.gamepad.setButton(btn, down: down) }
                .frame(width: width - 8, height: width - 8)
            Spacer(minLength: 4)
            TouchPillButton("SELECT") { session.gamepad.setButton(.select, down: $0) }.frame(height: 26)
        }
        .frame(width: width)
    }

    private func rightFlankControls(width: CGFloat) -> some View {
        VStack(spacing: 10) {
            TouchPillButton("R") { session.gamepad.setButton(.R, down: $0) }.frame(height: 28)
            Spacer(minLength: 4)
            TouchFaceDiamondView { btn, down in session.gamepad.setButton(btn, down: down) }
                .frame(width: width - 8, height: width - 8)
            Spacer(minLength: 4)
            TouchPillButton("START") { session.gamepad.setButton(.start, down: $0) }.frame(height: 26)
        }
        .frame(width: width)
    }

    private func compactBottomGamepadRow(height: CGFloat) -> some View {
        HStack(spacing: 12) {
            TouchDPadView { btn, down in session.gamepad.setButton(btn, down: down) }
                .frame(width: height - 10, height: height - 10)
            VStack(spacing: 8) {
                TouchPillButton("L") { session.gamepad.setButton(.L, down: $0) }.frame(height: 26)
                TouchPillButton("R") { session.gamepad.setButton(.R, down: $0) }.frame(height: 26)
                TouchPillButton("SELECT") { session.gamepad.setButton(.select, down: $0) }.frame(height: 26)
                TouchPillButton("START") { session.gamepad.setButton(.start, down: $0) }.frame(height: 26)
            }
            .frame(maxWidth: 74)
            TouchFaceDiamondView { btn, down in session.gamepad.setButton(btn, down: down) }
                .frame(width: height - 10, height: height - 10)
        }
        .frame(height: height)
    }

    // MARK: - Launch Resume Prompt

    @ViewBuilder
    private func resumePromptOverlay(size: CGSize, topInset: CGFloat, isUnfoldedInner: Bool, isLandscape: Bool) -> some View {
        let card = VStack(spacing: 16) {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(red: 0.13, green: 0.19, blue: 0.42))
                        .frame(width: 48, height: 48)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(SMRPGTheme.gold.opacity(0.85), lineWidth: 1.5)
                        )
                    Image(systemName: "star.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(SMRPGTheme.gold)
                }

                Text("Welcome Back")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                if let savedText = session.resumeTimestampText {
                    Text(savedText)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(SMRPGTheme.gold.opacity(0.92))
                }

                Text("Pick up right where you left off, or start fresh from the title screen.")
                    .font(.system(size: 13))
                    .foregroundStyle(Color(white: 0.78))
                    .multilineTextAlignment(.center)
                    .padding(.top, 2)
            }

            VStack(spacing: 10) {
                Button {
                    session.continueFromResume()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 14, weight: .bold))
                        Text("Continue Where I Left Off")
                            .font(.system(size: 15, weight: .bold))
                    }
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(SMRPGTheme.gold)
                    )
                }
                .buttonStyle(.plain)

                Button {
                    session.startFreshFromTitle()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Start New Game")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color(red: 0.14, green: 0.20, blue: 0.44))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(Color.white.opacity(0.22), lineWidth: 1)
                            )
                    )
                }
                .buttonStyle(.plain)
            }

            Text("Your in-game saves and quick slots stay intact.")
                .font(.system(size: 11))
                .foregroundStyle(Color(white: 0.56))
                .multilineTextAlignment(.center)
        }
        .padding(20)
        .frame(maxWidth: 340)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.08, green: 0.11, blue: 0.27),
                            Color(red: 0.05, green: 0.07, blue: 0.19)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(SMRPGTheme.gold.opacity(0.65), lineWidth: 1.5)
                )
                .shadow(color: .black.opacity(0.6), radius: 22, y: 10)
        )
        .padding(16)

        ZStack {
            Color.black.opacity(0.72)
                .ignoresSafeArea()

            if isUnfoldedInner && !isLandscape {
                // Place cleanly in the top screen, completely clear of the horizontal hinge.
                let upperH = floor((size.height - duoHingeGap) * 0.5)
                VStack(spacing: 0) {
                    ZStack { card }
                        .padding(.top, topInset)
                        .frame(width: size.width, height: upperH)
                    Spacer(minLength: 0)
                }
            } else if isUnfoldedInner && isLandscape {
                // Place cleanly in the left (game) screen, completely clear of the vertical hinge.
                let leftW = floor((size.width - duoHingeGap) * 0.5)
                HStack(spacing: 0) {
                    ZStack { card }
                        .padding(.top, topInset)
                        .frame(width: leftW, height: size.height)
                    Spacer(minLength: 0)
                }
            } else if !isLandscape {
                VStack(spacing: 0) {
                    card
                        .padding(.top, max(12, topInset + 12))
                    Spacer(minLength: 0)
                }
            } else {
                card
            }
        }
        .frame(width: size.width, height: size.height)
    }

    // MARK: - Settings Sheet

    private var quickMenuSheet: some View {
        NavigationStack {
            List {
                Section("Display & CRT Filter") {
                    Picker("CRT Preset", selection: $session.crtFilter) {
                        ForEach(CRTFilter.allCases) { f in Text(f.label).tag(f) }
                    }
                    Toggle("Scanlines", isOn: $session.crtScanlines)
                    Toggle("Phosphor Mask", isOn: $session.crtMask)
                    Toggle("Glow / Bloom", isOn: $session.crtGlow)
                    Toggle("Tube Curvature", isOn: $session.crtCurvature)
                    Toggle("Swap Top / Bottom Screens", isOn: $session.swapScreens)
                }

                Section("Gameplay & Controls") {
                    Picker("Control Style", selection: $session.controlMode) {
                        ForEach(ControlMode.allCases) { m in Text(m.label).tag(m) }
                    }
                    Picker("Fast-Forward Speed", selection: $session.fastForwardSpeed) {
                        Text("2×").tag(2)
                        Text("3×").tag(3)
                        Text("4×").tag(4)
                        Text("6×").tag(6)
                    }
                    Toggle("Auto-Run (Hold Y on Field)", isOn: $session.autoRun)
                    Toggle("Show Enemy HP in Companion", isOn: $session.revealEnemyHP)
                }

                Section("Quick Save States") {
                    ForEach(1...3, id: \.self) { slot in
                        HStack {
                            Text("Slot \(slot)")
                            Spacer()
                            Button("Save") { session.saveState(slot) }
                                .buttonStyle(.borderedProminent)
                                .tint(SMRPGTheme.gold)
                                .foregroundStyle(.black)
                            Button("Load") {
                                session.loadState(slot)
                                session.presentQuickMenu = false
                            }
                            .buttonStyle(.bordered)
                            .disabled(!(slot - 1 < session.stateSlotsUsed.count && session.stateSlotsUsed[slot - 1]))
                        }
                    }
                }

                Section("Saves & ROM") {
                    Button("Import SNES .srm Battery Save…") {
                        session.presentQuickMenu = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            session.presentSaveImporter = true
                        }
                    }
                    Button("Choose Different ROM…") {
                        session.presentQuickMenu = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            session.presentRomPicker = true
                        }
                    }
                    Button("Reset Super Mario RPG", role: .destructive) {
                        session.resetGame()
                        session.presentQuickMenu = false
                    }
                }
            }
            .navigationTitle("Mario RPG Duo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { session.presentQuickMenu = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
