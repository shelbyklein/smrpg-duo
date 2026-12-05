import SwiftUI
import UIKit

/// Royal-indigo textured SMRPG pixel backdrop matching the companion windows.
struct SMRPGDeckBackground: View {
    var topDivider: Bool = true

    var body: some View {
        SMRPGPixelSurface(pixelSize: 1.5, fontRevision: 0) { c in
            c.backdrop(0, 0, c.width, c.height, palette: SMRPGTheme.tileBackdrop)
            if topDivider {
                c.fill(0, 0, c.width, 1, color: SMRPGTheme.frameDark)
            }
        }
    }
}

/// Pixel-art SMRPG utility strip (`Menu`, `Run`, `Pause`, `FF`, `⇅` Swap, `•••`).
struct DeckUtilityBar: View {
    let compact: Bool
    let isAutoRun: Bool
    let isFastForward: Bool
    let topPad: CGFloat
    let bottomPad: CGFloat
    let onPulseButton: (SMRPGButton) -> Void
    let onToggleAutoRun: () -> Void
    let onToggleFastForward: () -> Void
    let onSwapScreens: () -> Void
    let onOpenMenu: () -> Void

    init(
        compact: Bool,
        isAutoRun: Bool,
        isFastForward: Bool,
        topPad: CGFloat = 6,
        bottomPad: CGFloat = 5,
        onPulseButton: @escaping (SMRPGButton) -> Void,
        onToggleAutoRun: @escaping () -> Void,
        onToggleFastForward: @escaping () -> Void,
        onSwapScreens: @escaping () -> Void,
        onOpenMenu: @escaping () -> Void
    ) {
        self.compact = compact
        self.isAutoRun = isAutoRun
        self.isFastForward = isFastForward
        self.topPad = topPad
        self.bottomPad = bottomPad
        self.onPulseButton = onPulseButton
        self.onToggleAutoRun = onToggleAutoRun
        self.onToggleFastForward = onToggleFastForward
        self.onSwapScreens = onSwapScreens
        self.onOpenMenu = onOpenMenu
    }

    var body: some View {
        let pillPx: CGFloat = compact ? 1.25 : 1.333
        HStack(spacing: compact ? 5 : 7) {
            DeckPillButton("Menu", icon: .menu, active: false, pixelSize: pillPx) {
                onPulseButton(.X)
            }
            DeckPillButton("Run", icon: .run, active: isAutoRun, pixelSize: pillPx) {
                onToggleAutoRun()
            }
            if !compact {
                DeckPillButton("Pause", icon: .game, active: false, pixelSize: pillPx) {
                    onPulseButton(.start)
                }
            }
            DeckPillButton("FF", icon: .ff, active: isFastForward, pixelSize: pillPx) {
                onToggleFastForward()
            }
            .frame(width: compact ? 54 : 66)

            SMRPGIconButton(icon: .swap, accessibilityLabel: "Swap Screens", pixelSize: pillPx) {
                onSwapScreens()
            }
            .frame(width: compact ? 34 : 40)

            SMRPGIconButton(icon: .more, accessibilityLabel: "Settings", pixelSize: pillPx) {
                onOpenMenu()
            }
            .frame(width: compact ? 34 : 40)
        }
        .frame(height: compact ? 28 : 34)
        .padding(.horizontal, compact ? 10 : 14)
        .padding(.top, topPad)
        .padding(.bottom, bottomPad)
        .background(SMRPGDeckBackground())
    }
}

/// Dedicated bottom pixelated Super Mario RPG touch control deck:
/// - Left (Hybrid mode): native UIKit containerless floating-origin 8-way analog thumbstick.
/// - Right: native UIKit zero-latency `Jump / B` + bezel-rounded Star Gold `OK / A` pads,
///   plus compact `Y Spcl` and `X Item` chips tucked cleanly above for full 4-button battle input.
struct TouchControlDeck: View {
    let compact: Bool
    let showStick: Bool
    let showUtilityBar: Bool
    let isAutoRun: Bool
    let isFastForward: Bool
    let onHoldButton: (SMRPGButton, Bool) -> Void
    let onPulseButton: (SMRPGButton) -> Void
    let onToggleAutoRun: () -> Void
    let onToggleFastForward: () -> Void
    let onSwapScreens: () -> Void
    let onOpenMenu: () -> Void

    var body: some View {
        let pillPx: CGFloat = compact ? 1.25 : 1.333
        let hPad: CGFloat = compact ? 10 : 14
        let bPad: CGFloat = compact ? 14 : 20

        VStack(spacing: compact ? 5 : 7) {
            if showUtilityBar {
                DeckUtilityBar(
                    compact: compact,
                    isAutoRun: isAutoRun,
                    isFastForward: isFastForward,
                    topPad: 0,
                    bottomPad: 0,
                    onPulseButton: onPulseButton,
                    onToggleAutoRun: onToggleAutoRun,
                    onToggleFastForward: onToggleFastForward,
                    onSwapScreens: onSwapScreens,
                    onOpenMenu: onOpenMenu
                )
            }

            GeometryReader { geo in
                let gap: CGFloat = compact ? 8 : 12
                let stickW = showStick ? floor((geo.size.width - gap) * 0.38) : 0
                let padsW = showStick ? max(120, geo.size.width - stickW - gap) : geo.size.width

                HStack(spacing: gap) {
                    if showStick {
                        PixelFloatingStick(isAutoRun: isAutoRun, onHoldButton: onHoldButton)
                            .frame(width: stickW, height: geo.size.height)
                    }

                    VStack(spacing: compact ? 5 : 6) {
                        HStack(spacing: compact ? 6 : 8) {
                            DeckHoldPad(label: "Y Spcl", accent: .green, compact: true, pixelSize: pillPx) { down in
                                onHoldButton(.Y, down)
                            }
                            DeckHoldPad(label: "X Item", accent: .cyan, compact: true, pixelSize: pillPx) { down in
                                onHoldButton(.X, down)
                            }
                        }
                        .frame(height: compact ? 26 : 30)

                        HStack(spacing: compact ? 6 : 8) {
                            DeckHoldPad(label: "Jump / B", accent: .blue, compact: compact, pixelSize: pillPx) { down in
                                onHoldButton(.B, down)
                            }
                            DeckHoldPad(label: "OK / A", accent: .gold, compact: compact, pixelSize: pillPx, roundedBottomRight: true) { down in
                                onHoldButton(.A, down)
                            }
                        }
                        .frame(maxHeight: .infinity)
                    }
                    .frame(width: padsW, height: geo.size.height)
                }
            }
            .padding(.horizontal, hPad)
            .padding(.top, showUtilityBar ? 0 : (compact ? 6 : 8))
            .padding(.bottom, bPad)
        }
        .background(SMRPGDeckBackground(topDivider: true))
    }
}

/// Ultra-slim bottom rail for compact landscape (folded cover screen / slab iPhone landscape).
struct CompactLandscapeRail: View {
    let controllerOnly: Bool
    let controllerName: String?
    let isAutoRun: Bool
    let isFastForward: Bool
    let companionOpen: Bool
    let leadingInset: CGFloat
    let trailingInset: CGFloat
    let onHoldButton: (SMRPGButton, Bool) -> Void
    let onPulseButton: (SMRPGButton) -> Void
    let onToggleAutoRun: () -> Void
    let onToggleFastForward: () -> Void
    let onToggleCompanion: () -> Void
    let onOpenMenu: () -> Void

    var body: some View {
        let px: CGFloat = 1.25
        HStack(spacing: 6) {
            DeckPillButton(companionOpen ? "Game" : "Comp", icon: companionOpen ? .close : .star, active: companionOpen, pixelSize: px) {
                onToggleCompanion()
            }
            .frame(width: 74, height: 32)

            DeckPillButton("Run", icon: .run, active: isAutoRun, pixelSize: px) {
                onToggleAutoRun()
            }
            .frame(width: 58, height: 32)

            DeckPillButton("FF", icon: .ff, active: isFastForward, pixelSize: px) {
                onToggleFastForward()
            }
            .frame(width: 50, height: 32)

            Spacer(minLength: 4)

            if controllerOnly {
                if let name = controllerName {
                    Text(name)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(SMRPGTheme.gold)
                        .lineLimit(1)
                }
            } else {
                DeckHoldPad(label: "Y", accent: .green, compact: true, pixelSize: px) { onHoldButton(.Y, $0) }
                    .frame(width: 44, height: 38)
                DeckHoldPad(label: "X", accent: .cyan, compact: true, pixelSize: px) { onHoldButton(.X, $0) }
                    .frame(width: 44, height: 38)
                DeckHoldPad(label: "Jump", accent: .blue, compact: true, pixelSize: px) { onHoldButton(.B, $0) }
                    .frame(width: 68, height: 42)
                DeckHoldPad(label: "OK / A", accent: .gold, compact: true, pixelSize: px) { onHoldButton(.A, $0) }
                    .frame(width: 78, height: 42)
            }

            SMRPGIconButton(icon: .more, accessibilityLabel: "Settings", pixelSize: px) {
                onOpenMenu()
            }
            .frame(width: 36, height: 32)
        }
        .padding(.leading, max(10, leadingInset))
        .padding(.trailing, max(10, trailingInset))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(SMRPGDeckBackground(topDivider: true))
    }
}

// MARK: - Pixel Utility Buttons

struct DeckPillButton: View {
    let title: String
    let icon: SMRPGIcon
    let active: Bool
    let pixelSize: CGFloat
    let action: () -> Void
    @State private var pressed = false

    init(_ title: String, icon: SMRPGIcon, active: Bool, pixelSize: CGFloat = 1.333, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.active = active
        self.pixelSize = pixelSize
        self.action = action
    }

    var body: some View {
        let rev = SMRPGPixelFont.shared.revision
        SMRPGPixelSurface(pixelSize: pixelSize, fontRevision: rev) { c in
            let lit = active || pressed
            c.window(0, 0, c.width, c.height, lit: lit, gold: active)
            let tw = SMRPGPixelFont.shared.measure(title)
            let totalW = 7 + 4 + tw
            let x0 = max(4, (c.width - totalW) / 2)
            let yIc = (c.height - 7) / 2
            let yTx = (c.height - SMRPGPixelFont.shared.lineHeight) / 2
            let icColor = active ? SMRPGTheme.hexGold : SMRPGTheme.hexText
            let pal = active ? SMRPGTheme.textGold : SMRPGTheme.textWhite
            c.icon(icon, at: x0, y: yIc, color: icColor)
            c.text(title, at: x0 + 11, y: yTx, palette: pal)
        }
        .contentShape(Rectangle())
        .onTapGesture { action() }
    }
}

struct SMRPGIconButton: View {
    let icon: SMRPGIcon
    let accessibilityLabel: String
    let pixelSize: CGFloat
    let action: () -> Void

    var body: some View {
        SMRPGPixelSurface(pixelSize: pixelSize, fontRevision: 0) { c in
            c.window(0, 0, c.width, c.height, lit: false, gold: false)
            c.icon(icon, at: (c.width - 7) / 2, y: (c.height - 7) / 2, color: SMRPGTheme.hexText)
        }
        .accessibilityLabel(accessibilityLabel)
        .contentShape(Rectangle())
        .onTapGesture { action() }
    }
}

// MARK: - Native UIKit Momentary Action Pad (Zero-Latency Multi-Touch + 75ms Min Hold)

enum PadAccent: Equatable { case gold, blue, green, cyan }

struct DeckHoldPad: UIViewRepresentable {
    let label: String
    let accent: PadAccent
    let compact: Bool
    let pixelSize: CGFloat
    var roundedBottomRight: Bool = false
    let onChange: (Bool) -> Void

    func makeUIView(context: Context) -> MomentaryPadUIView {
        let v = MomentaryPadUIView()
        v.label = label
        v.accent = accent
        v.pixelSize = pixelSize
        v.roundedBottomRight = roundedBottomRight
        v.fontRevision = SMRPGPixelFont.shared.revision
        v.onChange = onChange
        return v
    }

    func updateUIView(_ uiView: MomentaryPadUIView, context: Context) {
        let rev = SMRPGPixelFont.shared.revision
        let changed = uiView.label != label
            || uiView.accent != accent
            || uiView.pixelSize != pixelSize
            || uiView.roundedBottomRight != roundedBottomRight
            || uiView.fontRevision != rev
        uiView.label = label
        uiView.accent = accent
        uiView.pixelSize = pixelSize
        uiView.roundedBottomRight = roundedBottomRight
        uiView.fontRevision = rev
        uiView.onChange = onChange
        if changed {
            uiView.setNeedsDisplay()
        }
    }

    /// Unpreventable immediate touch-down recognizer so taps fire on frame 0 without waiting
    /// on SwiftUI hosting gestures or iOS bottom-edge/corner disambiguation.
    final class ImmediatePressRecognizer: UIGestureRecognizer, UIGestureRecognizerDelegate {
        var onPressStart: (() -> Void)?
        var onPressEnd: (() -> Void)?
        private var tracked = Set<UITouch>()

        override init(target: Any?, action: Selector?) {
            super.init(target: target, action: action)
            cancelsTouchesInView = false
            delaysTouchesBegan = false
            delaysTouchesEnded = false
            delegate = self
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            let wasEmpty = tracked.isEmpty
            tracked.formUnion(touches)
            if wasEmpty && !tracked.isEmpty {
                state = .began
                onPressStart?()
            }
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
            tracked.subtract(touches)
            if tracked.isEmpty {
                state = .ended
                onPressEnd?()
            }
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
            tracked.subtract(touches)
            if tracked.isEmpty {
                state = .cancelled
                onPressEnd?()
            }
        }

        override func reset() {
            super.reset()
            if !tracked.isEmpty {
                tracked.removeAll()
                onPressEnd?()
            }
        }

        override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool { false }
        override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool { false }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            true
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRequireFailureOf otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            false
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            false
        }
    }

    final class MomentaryPadUIView: UIView {
        var label = ""
        var accent: PadAccent = .blue
        var pixelSize: CGFloat = 1.333
        var roundedBottomRight = false
        var fontRevision = 0
        var onChange: ((Bool) -> Void)?

        private var isDown = false
        private var fingerDown = false
        private var pressedAt: TimeInterval = 0
        private var pendingRelease: DispatchWorkItem?
        private var pendingReassert: DispatchWorkItem?
        private let haptics = UIImpactFeedbackGenerator(style: .light)
        private let pressGR = ImmediatePressRecognizer()

        override init(frame: CGRect) {
            super.init(frame: frame)
            // Tiny non-zero alpha guarantees UIKit hit-testing always lands on the full rect.
            backgroundColor = UIColor(white: 0, alpha: 0.004)
            isOpaque = false
            isMultipleTouchEnabled = true
            isExclusiveTouch = false

            pressGR.onPressStart = { [weak self] in self?.handlePressBegan() }
            pressGR.onPressEnd = { [weak self] in self?.handlePressEnded() }
            addGestureRecognizer(pressGR)
        }

        required init?(coder: NSCoder) { fatalError() }

        deinit {
            pendingRelease?.cancel()
            pendingReassert?.cancel()
            if isDown { onChange?(false) }
        }

        override func draw(_ rect: CGRect) {
            guard let ctx = UIGraphicsGetCurrentContext(), rect.width > 4, rect.height > 4 else { return }

            let px = max(1.0, pixelSize)
            let pw = max(12, Int((rect.width / px).rounded()))
            let ph = max(12, Int((rect.height / px).rounded()))

            var c = SMRPGPixelCanvas(width: pw, height: ph)
            let isGold = (accent == .gold)
            let brRadius = roundedBottomRight ? max(18, min(28, min(pw, ph) / 2)) : 0
            c.window(0, 0, pw, ph, lit: isDown, gold: isGold || isDown, bottomRightRadius: brRadius)

            let pal: (UInt32, UInt32, UInt32) = {
                if isDown { return SMRPGTheme.textGold }
                switch accent {
                case .gold: return SMRPGTheme.textGold
                case .green: return SMRPGTheme.textGreen
                case .cyan: return SMRPGTheme.textCyan
                case .blue: return SMRPGTheme.textWhite
                }
            }()
            let yTx = (ph - SMRPGPixelFont.shared.lineHeight) / 2
            c.textCenter(label, centerX: pw / 2, y: yTx, palette: pal)

            if let cg = c.makeCGImage() {
                ctx.interpolationQuality = .none
                UIImage(cgImage: cg).draw(in: rect)
            }
        }

        private func handlePressBegan() {
            fingerDown = true
            pendingReassert?.cancel()
            pendingReassert = nil

            // If user rapidly re-taps while a previous tap is finishing its minHold,
            // force a clean ~2-frame (36 ms) release before re-pressing so dialogue/menus see a fresh edge.
            if let pending = pendingRelease {
                pending.cancel()
                pendingRelease = nil
                if isDown {
                    isDown = false
                    onChange?(false)
                }
                let reassert = DispatchWorkItem { [weak self] in
                    guard let self else { return }
                    self.pendingReassert = nil
                    self.engageNow()
                    if !self.fingerDown {
                        self.scheduleRelease()
                    }
                }
                pendingReassert = reassert
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.036, execute: reassert)
                return
            }

            if !isDown {
                engageNow()
            }
        }

        private func engageNow() {
            guard !isDown else { return }
            isDown = true
            pressedAt = CACurrentMediaTime()
            haptics.impactOccurred(intensity: accent == .gold ? 0.6 : 0.45)
            onChange?(true)
            setNeedsDisplay()
        }

        private func handlePressEnded() {
            fingerDown = false
            // If lifted during the 36 ms rapid re-tap gap, the reassert closure will schedule release after engaging.
            if pendingReassert != nil { return }
            scheduleRelease()
        }

        private func scheduleRelease() {
            guard isDown else { return }
            let elapsed = CACurrentMediaTime() - pressedAt
            let minHold: TimeInterval = 0.090 // ~5.5 SNES frames so quick taps always register
            if elapsed >= minHold {
                isDown = false
                onChange?(false)
                setNeedsDisplay()
            } else {
                let delay = minHold - elapsed
                let item = DispatchWorkItem { [weak self] in
                    guard let self, self.isDown else { return }
                    self.pendingRelease = nil
                    self.isDown = false
                    self.onChange?(false)
                    self.setNeedsDisplay()
                }
                pendingRelease = item
                DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
            }
        }
    }
}

// MARK: - Native UIKit Containerless Floating-Origin 8-Way Analog Stick

struct PixelFloatingStick: UIViewRepresentable {
    var isAutoRun: Bool = false
    let onHoldButton: (SMRPGButton, Bool) -> Void

    func makeUIView(context: Context) -> FloatingStickUIView {
        let v = FloatingStickUIView()
        v.isAutoRun = isAutoRun
        v.onChange = onHoldButton
        return v
    }

    func updateUIView(_ uiView: FloatingStickUIView, context: Context) {
        if uiView.isAutoRun != isAutoRun {
            uiView.isAutoRun = isAutoRun
            uiView.setNeedsDisplay()
        }
        uiView.onChange = onHoldButton
    }

    final class FloatingStickUIView: UIView {
        var isAutoRun = false
        var onChange: ((SMRPGButton, Bool) -> Void)?

        private var activeTouch: UITouch?
        private var stickCenter: CGPoint = .zero
        private var stickOffset: CGPoint = .zero
        private var activeDirs: Set<SMRPGButton> = []
        private let lightHaptic = UIImpactFeedbackGenerator(style: .light)

        override init(frame: CGRect) {
            super.init(frame: frame)
            backgroundColor = .clear
            isOpaque = false
            isMultipleTouchEnabled = false
        }

        required init?(coder: NSCoder) { fatalError() }

        deinit {
            for b in activeDirs { onChange?(b, false) }
        }

        private var wellRadius: CGFloat {
            let minDim = min(bounds.width, bounds.height)
            return min(46, max(22, minDim * 0.36))
        }

        private var maxTravel: CGFloat {
            max(18, wellRadius * 0.85)
        }

        override func draw(_ rect: CGRect) {
            guard let ctx = UIGraphicsGetCurrentContext(), rect.width > 4, rect.height > 4 else { return }

            let pixelSize: CGFloat = 2.0
            let pw = max(12, Int((rect.width / pixelSize).rounded()))
            let ph = max(12, Int((rect.height / pixelSize).rounded()))
            let sx = CGFloat(pw) / rect.width
            let sy = CGFloat(ph) / rect.height

            let engaged = activeTouch != nil
            let cx = Int(((engaged ? stickCenter.x : rect.midX) * sx).rounded())
            let cy = Int(((engaged ? stickCenter.y : rect.midY) * sy).rounded())
            let rad = max(10, Int((wellRadius * min(sx, sy)).rounded()))

            var c = SMRPGPixelCanvas(width: pw, height: ph)
            let ringColor = engaged ? SMRPGTheme.hexGold : SMRPGTheme.frameLight
            let tickColor = engaged ? SMRPGTheme.goldMid : SMRPGTheme.frameMid

            drawPixelCircle(&c, cx: cx, cy: cy, r: rad, color: ringColor)
            for d in -2...2 {
                c.put(cx + rad + d, cy, color: tickColor)
                c.put(cx - rad + d, cy, color: tickColor)
                c.put(cx, cy + rad + d, color: tickColor)
                c.put(cx, cy - rad + d, color: tickColor)
            }
            let diag = Int(Double(rad) * 0.707)
            c.put(cx + diag, cy + diag, color: tickColor)
            c.put(cx - diag, cy + diag, color: tickColor)
            c.put(cx + diag, cy - diag, color: tickColor)
            c.put(cx - diag, cy - diag, color: tickColor)

            let travelPx = maxTravel * min(sx, sy)
            let kx = cx + Int((stickOffset.x * travelPx).rounded())
            let ky = cy + Int((stickOffset.y * travelPx).rounded())
            let kr = max(5, Int((Double(rad) * 0.42).rounded()))
            drawPixelDisc(&c, cx: kx, cy: ky, r: kr, color: engaged ? SMRPGTheme.hexPanelHi : SMRPGTheme.hexPanel)
            drawPixelCircle(&c, cx: kx, cy: ky, r: kr, color: engaged ? SMRPGTheme.hexGold : SMRPGTheme.frameHi)
            drawPixelCircle(&c, cx: kx, cy: ky, r: max(2, kr - 3), color: engaged ? SMRPGTheme.goldHi : SMRPGTheme.frameLight)

            if let cg = c.makeCGImage() {
                ctx.interpolationQuality = .none
                UIImage(cgImage: cg).draw(in: rect)
            }
        }

        private func updateStick(for point: CGPoint?) {
            var nextDirs: Set<SMRPGButton> = []
            if let p = point {
                var dx = p.x - stickCenter.x
                var dy = p.y - stickCenter.y
                let travel = max(1, maxTravel)
                var rawDist = hypot(dx, dy)

                let followLimit = travel + 18
                if rawDist > followLimit {
                    let pull = rawDist - followLimit
                    let padX = min(14, bounds.width * 0.20)
                    let padY = min(14, bounds.height * 0.25)
                    stickCenter.x = max(padX, min(bounds.width - padX, stickCenter.x + (dx / rawDist) * pull))
                    stickCenter.y = max(padY, min(bounds.height - padY, stickCenter.y + (dy / rawDist) * pull))
                    dx = p.x - stickCenter.x
                    dy = p.y - stickCenter.y
                    rawDist = hypot(dx, dy)
                }

                let clamped = min(rawDist, travel)
                let scale = rawDist > 0.001 ? clamped / (rawDist * travel) : 0
                stickOffset = CGPoint(x: dx * scale, y: dy * scale)

                let dead: CGFloat = 10
                if dx < -dead { nextDirs.insert(.left) }
                if dx >  dead { nextDirs.insert(.right) }
                if dy < -dead { nextDirs.insert(.up) }
                if dy >  dead { nextDirs.insert(.down) }
            } else {
                stickOffset = .zero
            }

            if nextDirs != activeDirs {
                for b in activeDirs.subtracting(nextDirs) { onChange?(b, false) }
                for b in nextDirs.subtracting(activeDirs) { onChange?(b, true) }
                activeDirs = nextDirs
            }
            setNeedsDisplay()
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard activeTouch == nil, let t = touches.first else { return }
            activeTouch = t
            stickCenter = t.location(in: self)
            lightHaptic.impactOccurred(intensity: 0.35)
            updateStick(for: stickCenter)
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard let t = activeTouch, touches.contains(t) else { return }
            updateStick(for: t.location(in: self))
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard let t = activeTouch, touches.contains(t) else { return }
            activeTouch = nil
            updateStick(for: nil)
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard let t = activeTouch, touches.contains(t) else { return }
            activeTouch = nil
            updateStick(for: nil)
        }

        private func drawPixelCircle(_ c: inout SMRPGPixelCanvas, cx: Int, cy: Int, r: Int, color: UInt32) {
            var x = r, y = 0, err = 1 - r
            while x >= y {
                c.put(cx + x, cy + y, color: color); c.put(cx + y, cy + x, color: color)
                c.put(cx - y, cy + x, color: color); c.put(cx - x, cy + y, color: color)
                c.put(cx - x, cy - y, color: color); c.put(cx - y, cy - x, color: color)
                c.put(cx + y, cy - x, color: color); c.put(cx + x, cy - y, color: color)
                y += 1
                if err < 0 { err += 2 * y + 1 }
                else { x -= 1; err += 2 * (y - x + 1) }
            }
        }

        private func drawPixelDisc(_ c: inout SMRPGPixelCanvas, cx: Int, cy: Int, r: Int, color: UInt32) {
            for dy in -r...r {
                let span = Int(sqrt(Double(r * r - dy * dy)))
                c.hline(cx - span, cy + dy, span * 2 + 1, color: color)
            }
        }
    }
}
