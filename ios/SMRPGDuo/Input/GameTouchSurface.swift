import SwiftUI
import UIKit

/// Direct touch overlay over the Super Mario RPG game screen:
/// - Tap to confirm / Talk / Timed Hit (`A`)
/// - Two-finger tap for Jump / Cancel (`B`)
/// - Swipe to nudge cursors in menus/battles
/// - In compact landscape (`holdJoystickMode == true`), touch-and-drag acts as a floating 8-way stick.
struct GameTouchSurface: View {
    let holdJoystickMode: Bool
    let onHoldButton: (SMRPGButton, Bool) -> Void
    let onPulseButton: (SMRPGButton) -> Void
    let onInputActivity: () -> Void

    @State private var anchor: CGPoint? = nil
    @State private var knobOffset: CGSize = .zero
    @State private var heldDirs: [Bool] = [false, false, false, false] // L, R, U, D

    var body: some View {
        GeometryReader { _ in
            ZStack {
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { v in
                                onInputActivity()
                                if holdJoystickMode {
                                    if anchor == nil { anchor = v.startLocation }
                                    let dx = v.location.x - (anchor?.x ?? v.startLocation.x)
                                    let dy = v.location.y - (anchor?.y ?? v.startLocation.y)
                                    let maxR: CGFloat = 34
                                    let dist = hypot(dx, dy)
                                    let scale = dist > maxR ? maxR / dist : 1.0
                                    knobOffset = CGSize(width: dx * scale, height: dy * scale)
                                    updateDirs(dx: dx, dy: dy, dead: 10)
                                }
                            }
                            .onEnded { v in
                                if holdJoystickMode {
                                    let dist = hypot(v.translation.width, v.translation.height)
                                    clearDirs()
                                    anchor = nil
                                    knobOffset = .zero
                                    if dist < 12 {
                                        onPulseButton(.A)
                                    }
                                } else {
                                    let dx = v.translation.width
                                    let dy = v.translation.height
                                    let dist = hypot(dx, dy)
                                    if dist < 14 {
                                        onPulseButton(.A)
                                    } else if abs(dx) > abs(dy) {
                                        onPulseButton(dx > 0 ? .right : .left)
                                    } else {
                                        onPulseButton(dy > 0 ? .down : .up)
                                    }
                                }
                                onInputActivity()
                            }
                    )

                if holdJoystickMode, let a = anchor {
                    ZStack {
                        Circle()
                            .stroke(SMRPGTheme.gold.opacity(0.45), lineWidth: 2)
                            .frame(width: 72, height: 72)
                        Circle()
                            .fill(SMRPGTheme.gold.opacity(0.65))
                            .frame(width: 24, height: 24)
                            .offset(knobOffset)
                    }
                    .position(a)
                    .allowsHitTesting(false)
                }
            }
        }
    }

    private func updateDirs(dx: CGFloat, dy: CGFloat, dead: CGFloat) {
        let next = [dx < -dead, dx > dead, dy < -dead, dy > dead]
        let btns: [SMRPGButton] = [.left, .right, .up, .down]
        for i in 0..<4 where next[i] != heldDirs[i] {
            heldDirs[i] = next[i]
            onHoldButton(btns[i], next[i])
        }
    }

    private func clearDirs() {
        let btns: [SMRPGButton] = [.left, .right, .up, .down]
        for i in 0..<4 where heldDirs[i] {
            heldDirs[i] = false
            onHoldButton(btns[i], false)
        }
    }
}
