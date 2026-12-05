import SwiftUI

/// Classic SNES D-Pad + face button diamond for Pad mode (flanking controls).
struct TouchDPadView: View {
    let onButton: (SMRPGButton, Bool) -> Void
    @State private var active: [Bool] = [false, false, false, false] // L, R, U, D

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.06))
                    .overlay(Circle().stroke(Color.white.opacity(0.14), lineWidth: 1))
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(white: 0.22))
                    .frame(width: s * 0.82, height: s * 0.28)
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(white: 0.22))
                    .frame(width: s * 0.28, height: s * 0.82)
                Circle()
                    .fill(Color(white: 0.14))
                    .frame(width: s * 0.18, height: s * 0.18)
            }
            .frame(width: s, height: s)
            .position(x: geo.size.width * 0.5, y: geo.size.height * 0.5)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        let cx = geo.size.width * 0.5
                        let cy = geo.size.height * 0.5
                        let dx = v.location.x - cx
                        let dy = v.location.y - cy
                        let dead = s * 0.12
                        let next = [dx < -dead, dx > dead, dy < -dead, dy > dead]
                        let btns: [SMRPGButton] = [.left, .right, .up, .down]
                        for i in 0..<4 where next[i] != active[i] {
                            active[i] = next[i]
                            onButton(btns[i], next[i])
                        }
                    }
                    .onEnded { _ in
                        let btns: [SMRPGButton] = [.left, .right, .up, .down]
                        for i in 0..<4 where active[i] {
                            active[i] = false
                            onButton(btns[i], false)
                        }
                    }
            )
        }
    }
}

struct TouchFaceDiamondView: View {
    let onButton: (SMRPGButton, Bool) -> Void

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            let btn = s * 0.34
            let r = s * 0.31
            let cx = geo.size.width * 0.5
            let cy = geo.size.height * 0.5

            ZStack {
                faceButton("X", color: Color(red: 0.35, green: 0.55, blue: 0.95), size: btn) { onButton(.X, $0) }
                    .position(x: cx, y: cy - r)
                faceButton("B", color: Color(red: 0.95, green: 0.80, blue: 0.22), size: btn) { onButton(.B, $0) }
                    .position(x: cx, y: cy + r)
                faceButton("Y", color: Color(red: 0.30, green: 0.82, blue: 0.48), size: btn) { onButton(.Y, $0) }
                    .position(x: cx - r, y: cy)
                faceButton("A", color: Color(red: 0.95, green: 0.34, blue: 0.32), size: btn) { onButton(.A, $0) }
                    .position(x: cx + r, y: cy)
            }
        }
    }

    private func faceButton(_ title: String, color: Color, size: CGFloat, onChange: @escaping (Bool) -> Void) -> some View {
        HoldButtonSurface(onChange: onChange) { pressed in
            ZStack {
                Circle()
                    .fill(pressed ? color : color.opacity(0.28))
                    .overlay(Circle().stroke(color.opacity(0.85), lineWidth: 1.5))
                Text(title)
                    .font(.system(size: max(12, size * 0.42), weight: .heavy, design: .rounded))
                    .foregroundStyle(pressed ? .black : .white)
            }
            .frame(width: size, height: size)
        }
    }
}

struct TouchPillButton: View {
    let label: String
    let onChange: (Bool) -> Void

    init(_ label: String, onChange: @escaping (Bool) -> Void) {
        self.label = label
        self.onChange = onChange
    }

    var body: some View {
        HoldButtonSurface(onChange: onChange) { pressed in
            Text(label)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(pressed ? .black : .white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(pressed ? SMRPGTheme.gold : Color.white.opacity(0.14), in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))
        }
    }
}

/// Zero-latency press-and-hold gesture wrapper (fires on initial touch-down for crisp Timed Hits!).
struct HoldButtonSurface<Content: View>: View {
    let onChange: (Bool) -> Void
    @ViewBuilder let content: (Bool) -> Content
    @State private var isDown = false

    var body: some View {
        content(isDown)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isDown {
                            isDown = true
                            onChange(true)
                        }
                    }
                    .onEnded { _ in
                        if isDown {
                            isDown = false
                            onChange(false)
                        }
                    }
            )
    }
}
