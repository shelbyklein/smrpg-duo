import Foundation
import GameController
import Observation

/// Bridges physical MFi / PlayCase / DualSense / Xbox / Switch controllers & keyboards to `SMRPGEngineBridge`.
@Observable
final class GamepadManager {
    private let bridge: SMRPGEngineBridge
    private let onInputActivity: () -> Void

    var connectedControllerName: String? = nil
    var hasPhysicalController: Bool { connectedControllerName != nil }

    private var observers: [NSObjectProtocol] = []
    private var heldCount = Array(repeating: 0, count: 12)
    private var stickDirs = [false, false, false, false] // L, R, U, D
    private var dpadDirs = [false, false, false, false]
    private var ltDown = false
    private var rtDown = false
    private var scrollDir = 0

    var onCompanion: ((CompanionAction) -> Void)?

    init(bridge: SMRPGEngineBridge, onInputActivity: @escaping () -> Void) {
        self.bridge = bridge
        self.onInputActivity = onInputActivity
        startObserving()
    }

    deinit {
        for token in observers {
            NotificationCenter.default.removeObserver(token)
        }
    }

    func setButton(_ button: SMRPGButton, down: Bool) {
        let idx = button.rawValue
        guard idx >= 0 && idx < heldCount.count else { return }
        let was = heldCount[idx]
        heldCount[idx] = max(0, was + (down ? 1 : -1))
        if (was > 0) != (heldCount[idx] > 0) {
            bridge.setButton(button, pressed: heldCount[idx] > 0)
        }
        onInputActivity()
    }

    func pulseButton(_ button: SMRPGButton, durationMs: Int = 80) {
        setButton(button, down: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(durationMs)) { [weak self] in
            self?.setButton(button, down: false)
        }
    }

    func releaseAll() {
        for i in 0..<heldCount.count where heldCount[i] > 0 {
            heldCount[i] = 0
            if let b = SMRPGButton(rawValue: i) {
                bridge.setButton(b, pressed: false)
            }
        }
        stickDirs = [false, false, false, false]
        dpadDirs = [false, false, false, false]
        ltDown = false
        rtDown = false
        scrollDir = 0
        bridge.releaseAllButtons()
        bridge.setFastForwardHold(false)
    }

    private func startObserving() {
        let nc = NotificationCenter.default
        observers.append(
            nc.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] note in
                guard let self, let controller = note.object as? GCController else { return }
                self.bind(controller: controller)
                self.refreshConnectedState()
            }
        )
        observers.append(
            nc.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] _ in
                self?.releaseAll()
                self?.refreshConnectedState()
            }
        )
        observers.append(
            nc.addObserver(forName: .GCKeyboardDidConnect, object: nil, queue: .main) { [weak self] note in
                guard let self, let kb = note.object as? GCKeyboard else { return }
                self.bind(keyboard: kb)
            }
        )

        for controller in GCController.controllers() { bind(controller: controller) }
        if let kb = GCKeyboard.coalesced { bind(keyboard: kb) }
        refreshConnectedState()
    }

    private func refreshConnectedState() {
        let primary = GCController.controllers().first(where: { $0.extendedGamepad != nil || $0.microGamepad != nil })
        connectedControllerName = primary?.vendorName ?? (primary != nil ? "Controller" : nil)
    }

    private func bind(controller: GCController) {
        controller.handlerQueue = .main
        guard let pad = controller.extendedGamepad else { return }

        // Positional SNES mapping: Right = A (Talk/Attack), Bottom = B (Jump/Defend),
        // Top = X (Menu/Item), Left = Y (Run/Special).
        pad.buttonB.pressedChangedHandler = { [weak self] _, _, pressed in self?.setButton(.A, down: pressed) }
        pad.buttonA.pressedChangedHandler = { [weak self] _, _, pressed in self?.setButton(.B, down: pressed) }
        pad.buttonY.pressedChangedHandler = { [weak self] _, _, pressed in self?.setButton(.X, down: pressed) }
        pad.buttonX.pressedChangedHandler = { [weak self] _, _, pressed in self?.setButton(.Y, down: pressed) }

        pad.leftShoulder.pressedChangedHandler = { [weak self] _, _, pressed in self?.setButton(.L, down: pressed) }
        pad.rightShoulder.pressedChangedHandler = { [weak self] _, _, pressed in self?.setButton(.R, down: pressed) }
        pad.buttonMenu.pressedChangedHandler = { [weak self] _, _, pressed in self?.setButton(.start, down: pressed) }
        pad.buttonOptions?.pressedChangedHandler = { [weak self] _, _, pressed in self?.setButton(.select, down: pressed) }

        pad.dpad.valueChangedHandler = { [weak self] _, x, y in self?.updateDirection(&self!.dpadDirs, x: x, y: y) }
        pad.leftThumbstick.valueChangedHandler = { [weak self] _, x, y in self?.updateDirection(&self!.stickDirs, x: x, y: y) }

        // L2 cycles companion tabs.
        pad.leftTrigger.valueChangedHandler = { [weak self] _, value, pressed in
            guard let self else { return }
            let active = pressed || value > 0.5
            if active && !self.ltDown {
                self.onCompanion?(.nextTab)
                self.onInputActivity()
            }
            self.ltDown = active
        }

        // R2 holds fast-forward.
        pad.rightTrigger.valueChangedHandler = { [weak self] _, value, pressed in
            guard let self else { return }
            let active = pressed || value > 0.5
            if active != self.rtDown {
                self.rtDown = active
                self.bridge.setFastForwardHold(active)
                self.onInputActivity()
            }
        }

        // Right stick scrolls companion lists.
        pad.rightThumbstick.valueChangedHandler = { [weak self] _, _, y in
            guard let self else { return }
            let dir = y > 0.5 ? -1 : (y < -0.5 ? 1 : 0)
            if dir != 0 && dir != self.scrollDir {
                self.onCompanion?(dir < 0 ? .scrollUp : .scrollDown)
                self.onInputActivity()
            }
            self.scrollDir = dir
        }
    }

    private func updateDirection(_ state: inout [Bool], x: Float, y: Float) {
        let dead: Float = 0.30
        let next = [x < -dead, x > dead, y > dead, y < -dead]
        let buttons: [SMRPGButton] = [.left, .right, .up, .down]
        for i in 0..<4 where next[i] != state[i] {
            state[i] = next[i]
            setButton(buttons[i], down: next[i])
        }
    }

    private func bind(keyboard: GCKeyboard) {
        guard let input = keyboard.keyboardInput else { return }
        let map: [(GCKeyCode, SMRPGButton)] = [
            (.upArrow, .up), (.downArrow, .down), (.leftArrow, .left), (.rightArrow, .right),
            (.keyW, .up), (.keyS, .down), (.keyA, .left), (.keyD, .right),
            (.keyZ, .B), (.spacebar, .B), (.keyX, .A), (.returnOrEnter, .A),
            (.keyA, .Y), (.leftShift, .Y), (.keyC, .X), (.keyQ, .L), (.keyE, .R),
            (.tab, .select), (.escape, .start)
        ]
        for (code, btn) in map {
            input.button(forKeyCode: code)?.pressedChangedHandler = { [weak self] _, _, pressed in
                self?.setButton(btn, down: pressed)
            }
        }
    }
}
