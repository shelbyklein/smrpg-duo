import CoreGraphics
import Foundation
import Observation
import SwiftUI
import UIKit

/// Super Mario RPG Duo palette: royal indigo/cobalt menu windows, starlight gold highlights,
/// flower-point emerald, and warm Mario crimson accents.
enum SMRPGTheme {
    static let hexBg: UInt32       = 0x0D132B
    static let hexBg2: UInt32      = 0x162048
    static let hexPanel: UInt32    = 0x1D2B64
    static let hexPanelHi: UInt32  = 0x2A408E
    static let hexBorder: UInt32   = 0x7CA2F2
    static let hexText: UInt32     = 0xF6F8FF
    static let hexDim: UInt32      = 0x8C9EC8
    static let hexGold: UInt32     = 0xFFD848
    static let hexGreen: UInt32    = 0x58E07C
    static let hexFrog: UInt32     = 0x38D490
    static let hexRed: UInt32      = 0xF85C54
    static let hexCyan: UInt32     = 0x64DCFF
    static let hexBarBg: UInt32    = 0x070B1A

    static let bg      = Color(red: 0x0D / 255.0, green: 0x13 / 255.0, blue: 0x2B / 255.0)
    static let bg2     = Color(red: 0x16 / 255.0, green: 0x20 / 255.0, blue: 0x48 / 255.0)
    static let panel   = Color(red: 0x1D / 255.0, green: 0x2B / 255.0, blue: 0x64 / 255.0)
    static let panelHi = Color(red: 0x2A / 255.0, green: 0x40 / 255.0, blue: 0x8E / 255.0)
    static let gold    = Color(red: 0xFF / 255.0, green: 0xD8 / 255.0, blue: 0x48 / 255.0)
    static let green   = Color(red: 0x58 / 255.0, green: 0xE0 / 255.0, blue: 0x7C / 255.0)
    static let red     = Color(red: 0xF8 / 255.0, green: 0x5C / 255.0, blue: 0x54 / 255.0)

    // Beveled SMRPG window chrome (cobalt blue frames + Star Piece gold focus frame).
    static let frameDark: UInt32  = 0x070B1C
    static let frameMid: UInt32   = 0x4262B4
    static let frameLight: UInt32 = 0x86ACFA
    static let frameHi: UInt32    = 0xDCE8FF

    static let goldDark: UInt32   = 0x3A2204
    static let goldMid: UInt32    = 0xB88218
    static let goldLight: UInt32  = 0xFFD848
    static let goldHi: UInt32     = 0xFFF4B0

    // Subtle textured royal-indigo window tiles.
    static let tileBackdrop: [UInt32] = [0x0D132B, 0x0F1632, 0x0B1126, 0x121A3A, 0x0A0F24, 0x111936]
    static let tileDark: [UInt32]     = [0x16214C, 0x182452, 0x1B285A, 0x141E46, 0x1D2B60, 0x121B40]
    static let tileLight: [UInt32]    = [0x24367A, 0x283C84, 0x2C428E, 0x203070, 0x304898, 0x1E2E68]

    // 2bpp shaded text palettes (shadow, mid, body).
    static let textWhite: (UInt32, UInt32, UInt32) = (0x080C1C, 0x8CA2D4, 0xF8FAFF)
    static let textGrey: (UInt32, UInt32, UInt32)  = (0x080C1C, 0x3E4E78, 0x94A6D0)
    static let textGold: (UInt32, UInt32, UInt32)  = (0x2E1A04, 0xB47E18, 0xFFD848)
    static let textGreen: (UInt32, UInt32, UInt32) = (0x082614, 0x2A8C4A, 0x58E884)
    static let textCyan: (UInt32, UInt32, UInt32)  = (0x081E34, 0x2C86B8, 0x68E0FF)
    static let textRed: (UInt32, UInt32, UInt32)   = (0x380808, 0xA82424, 0xFF645C)
}

/// Super Mario RPG's own 8x8 description font (0x37D800) and 8x12 menu font (0x249400),
/// read live from the user's ROM at runtime (with a crisp built-in 5x7 fallback before ROM load).
@Observable
final class SMRPGPixelFont {
    static let shared = SMRPGPixelFont()

    private(set) var revision: Int = 0
    private(set) var descLoaded: Bool = false
    private(set) var menuLoaded: Bool = false

    private var descGlyphs = [UInt8](repeating: 0, count: 128 * 16)
    private var descWidths = [UInt8](repeating: 7, count: 128)
    private var menuGlyphs = [UInt8](repeating: 0, count: 128 * 24)
    private var menuWidths = [UInt8](repeating: 7, count: 128)

    private init() {}

    func loadDesc(from data: Data) {
        guard data.count >= 128 * 16 + 128 else { return }
        descGlyphs = [UInt8](data.prefix(128 * 16))
        descWidths = [UInt8](data.subdata(in: (128 * 16)..<(128 * 16 + 128)))
        descLoaded = true
        revision += 1
    }

    func loadMenu(from data: Data) {
        guard data.count >= 128 * 24 + 128 else { return }
        menuGlyphs = [UInt8](data.prefix(128 * 24))
        menuWidths = [UInt8](data.subdata(in: (128 * 24)..<(128 * 24 + 128)))
        menuLoaded = true
        revision += 1
    }

    var lineHeight: Int { descLoaded ? 8 : 7 }
    var menuLineHeight: Int { menuLoaded ? 12 : 8 }

    /// Maps ASCII characters to SMRPG's description-font glyph indices (0..127).
    /// Verified against Super Mario RPG (USA) ROM 0x37D800: glyph index = ASCII - 0x20.
    static func descCode(for ch: Character) -> Int? {
        guard let u = ch.unicodeScalars.first?.value else { return nil }
        if u == 0x20 { return 0x00 }
        if u >= 0x30 && u <= 0x39 { return Int(u - 0x20) } // 0..9 -> 0x10..0x19
        if u >= 0x41 && u <= 0x5A { return Int(u - 0x20) } // A..Z -> 0x21..0x3A
        if u >= 0x61 && u <= 0x7A { return Int(u - 0x20) } // a..z -> 0x41..0x5A
        switch ch {
        case "!": return 0x01
        case "\"": return 0x02
        case "'": return 0x07
        case "(": return 0x08
        case ")": return 0x09
        case ",": return 0x0C
        case "-": return 0x0D
        case ".": return 0x0E
        case "/": return 0x0F
        case "?": return 0x1F
        case "&": return 0x6C
        case ":": return -2   // crisp synthesized vertical colon
        default: return nil
        }
    }

    private func advance(for code: Int, fixedDigits: Bool) -> Int {
        if code == 0x00 { return 4 }
        if code == -2 { return 4 }
        if fixedDigits && code >= 0x10 && code <= 0x19 { return 6 }
        let w = Int(descWidths[code])
        if w >= 3 && w <= 8 { return w }
        return 6
    }

    func measure(_ text: String, scale: Int = 1, fixedDigits: Bool = true) -> Int {
        let s = max(1, scale)
        guard descLoaded else {
            return max(0, (text.count * 6 - 1) * s)
        }
        var w = 0
        for ch in text {
            if let c = Self.descCode(for: ch), c < 128 {
                w += advance(for: c, fixedDigits: fixedDigits) * s
            } else {
                w += 5 * s
            }
        }
        return w
    }

    func drawGame(_ text: String, at x0: Int, y y0: Int,
                  palette: (UInt32, UInt32, UInt32) = SMRPGTheme.textWhite,
                  scale: Int = 1, fixedDigits: Bool = true, into canvas: inout SMRPGPixelCanvas) {
        let s = max(1, scale)
        guard descLoaded else {
            drawFallback(text, at: x0, y: y0 + s, color: palette.0, scale: s, into: &canvas)
            drawFallback(text, at: x0, y: y0, color: palette.2, scale: s, into: &canvas)
            return
        }
        // SMRPG ROM 2bpp encoding: 1 = foreground body, 2 = drop shadow, 3 = mid highlight.
        let shadowCol = SMRPGPixelCanvas.pack(palette.0)
        let midCol    = SMRPGPixelCanvas.pack(palette.1)
        let bodyCol   = SMRPGPixelCanvas.pack(palette.2)
        let colors: [UInt32] = [0, bodyCol, shadowCol, midCol]

        var x = x0
        for ch in text {
            guard let c = Self.descCode(for: ch), c < 128 else {
                x += 5 * s
                continue
            }
            if c == -2 {
                // Synthesized crisp vertical colon ':'
                canvas.fill(x + s, y0 + 2 * s + s, s, s, color: palette.0)
                canvas.fill(x + s, y0 + 5 * s + s, s, s, color: palette.0)
                canvas.fill(x + s, y0 + 2 * s, s, s, color: palette.2)
                canvas.fill(x + s, y0 + 5 * s, s, s, color: palette.2)
                x += 4 * s
                continue
            }
            if c != 0x00 {
                let base = c * 16
                // First pass: soft 1px drop shadow behind foreground strokes
                for gy in 0..<8 {
                    let lo = descGlyphs[base + gy * 2]
                    let hi = descGlyphs[base + gy * 2 + 1]
                    for gx in 0..<8 {
                        let bit = 7 - gx
                        let v = Int((lo >> bit) & 1) | (Int((hi >> bit) & 1) << 1)
                        if v == 1 || v == 3 {
                            if s == 1 {
                                canvas.put(x + gx + 1, y0 + gy + 1, packed: shadowCol)
                            } else {
                                canvas.fill(x + (gx + 1) * s, y0 + (gy + 1) * s, s, s, color: palette.0)
                            }
                        }
                    }
                }
                // Second pass: crisp ROM glyph pixels
                for gy in 0..<8 {
                    let lo = descGlyphs[base + gy * 2]
                    let hi = descGlyphs[base + gy * 2 + 1]
                    for gx in 0..<8 {
                        let bit = 7 - gx
                        let v = Int((lo >> bit) & 1) | (Int((hi >> bit) & 1) << 1)
                        if v == 0 { continue }
                        if s == 1 {
                            canvas.put(x + gx, y0 + gy, packed: colors[v])
                        } else {
                            for dy in 0..<s {
                                for dx in 0..<s {
                                    canvas.put(x + gx * s + dx, y0 + gy * s + dy, packed: colors[v])
                                }
                            }
                        }
                    }
                }
            }
            x += advance(for: c, fixedDigits: fixedDigits) * s
        }
    }

    func draw(_ text: String, at x0: Int, y y0: Int,
              color: UInt32, shadow: UInt32? = SMRPGTheme.hexBarBg,
              scale: Int = 1, into canvas: inout SMRPGPixelCanvas) {
        let s = max(1, scale)
        if descLoaded {
            let sh = shadow ?? SMRPGTheme.textWhite.0
            let mid = Self.blend(color, sh, 0.45)
            drawGame(text, at: x0, y: y0, palette: (sh, mid, color), scale: s, into: &canvas)
            return
        }
        if let sh = shadow {
            drawFallback(text, at: x0, y: y0 + s, color: sh, scale: s, into: &canvas)
            drawFallback(text, at: x0 + s, y: y0 + s, color: sh, scale: s, into: &canvas)
        }
        drawFallback(text, at: x0, y: y0, color: color, scale: s, into: &canvas)
    }

    static func blend(_ a: UInt32, _ b: UInt32, _ t: Double) -> UInt32 {
        func ch(_ v: UInt32, _ sh: UInt32) -> Double { Double((v >> sh) & 0xff) }
        func mix(_ sh: UInt32) -> UInt32 { UInt32(ch(a, sh) * (1 - t) + ch(b, sh) * t) << sh }
        return mix(16) | mix(8) | mix(0)
    }

    private func drawFallback(_ text: String, at x0: Int, y y0: Int, color: UInt32, scale s: Int, into canvas: inout SMRPGPixelCanvas) {
        var x = x0
        for ch in text.uppercased() {
            if let rows = Self.fallback5x7[ch] {
                for (ry, bits) in rows.enumerated() {
                    for rx in 0..<5 where (bits & (1 << (4 - rx))) != 0 {
                        canvas.fill(x + rx * s, y0 + ry * s, s, s, color: color)
                    }
                }
            }
            x += 6 * s
        }
    }

    private static let fallback5x7: [Character: [UInt8]] = [
        "A": [0x0E,0x11,0x11,0x1F,0x11,0x11,0x11], "B": [0x1E,0x11,0x11,0x1E,0x11,0x11,0x1E],
        "C": [0x0E,0x11,0x10,0x10,0x10,0x11,0x0E], "D": [0x1C,0x12,0x11,0x11,0x11,0x12,0x1C],
        "E": [0x1F,0x10,0x10,0x1E,0x10,0x10,0x1F], "F": [0x1F,0x10,0x10,0x1E,0x10,0x10,0x10],
        "G": [0x0E,0x11,0x10,0x17,0x11,0x11,0x0F], "H": [0x11,0x11,0x11,0x1F,0x11,0x11,0x11],
        "I": [0x0E,0x04,0x04,0x04,0x04,0x04,0x0E], "J": [0x07,0x02,0x02,0x02,0x02,0x12,0x0C],
        "K": [0x11,0x12,0x14,0x18,0x14,0x12,0x11], "L": [0x10,0x10,0x10,0x10,0x10,0x10,0x1F],
        "M": [0x11,0x1B,0x15,0x15,0x11,0x11,0x11], "N": [0x11,0x11,0x19,0x15,0x13,0x11,0x11],
        "O": [0x0E,0x11,0x11,0x11,0x11,0x11,0x0E], "P": [0x1E,0x11,0x11,0x1E,0x10,0x10,0x10],
        "Q": [0x0E,0x11,0x11,0x11,0x15,0x12,0x0D], "R": [0x1E,0x11,0x11,0x1E,0x14,0x12,0x11],
        "S": [0x0F,0x10,0x10,0x0E,0x01,0x01,0x1E], "T": [0x1F,0x04,0x04,0x04,0x04,0x04,0x04],
        "U": [0x11,0x11,0x11,0x11,0x11,0x11,0x0E], "V": [0x11,0x11,0x11,0x11,0x11,0x0A,0x04],
        "W": [0x11,0x11,0x11,0x15,0x15,0x15,0x0A], "X": [0x11,0x11,0x0A,0x04,0x0A,0x11,0x11],
        "Y": [0x11,0x11,0x11,0x0A,0x04,0x04,0x04], "Z": [0x1F,0x01,0x02,0x04,0x08,0x10,0x1F],
        "0": [0x0E,0x11,0x13,0x15,0x19,0x11,0x0E], "1": [0x04,0x0C,0x04,0x04,0x04,0x04,0x0E],
        "2": [0x0E,0x11,0x01,0x02,0x04,0x08,0x1F], "3": [0x1F,0x02,0x04,0x02,0x01,0x11,0x0E],
        "4": [0x02,0x06,0x0A,0x12,0x1F,0x02,0x02], "5": [0x1F,0x10,0x1E,0x01,0x01,0x11,0x0E],
        "6": [0x06,0x08,0x10,0x1E,0x11,0x11,0x0E], "7": [0x1F,0x01,0x02,0x04,0x08,0x08,0x08],
        "8": [0x0E,0x11,0x11,0x0E,0x11,0x11,0x0E], "9": [0x0E,0x11,0x11,0x0F,0x01,0x02,0x0C],
        "/": [0x01,0x02,0x02,0x04,0x08,0x08,0x10], " ": [0x00,0x00,0x00,0x00,0x00,0x00,0x00],
        ".": [0x00,0x00,0x00,0x00,0x00,0x0C,0x0C], ",": [0x00,0x00,0x00,0x00,0x0C,0x04,0x08],
        "-": [0x00,0x00,0x00,0x1F,0x00,0x00,0x00], "+": [0x00,0x04,0x04,0x1F,0x04,0x04,0x00],
        ":": [0x00,0x0C,0x0C,0x00,0x0C,0x0C,0x00], "!": [0x04,0x04,0x04,0x04,0x04,0x00,0x04],
        "?": [0x0E,0x11,0x01,0x06,0x04,0x00,0x04], "'": [0x04,0x04,0x08,0x00,0x00,0x00,0x00],
        "(": [0x02,0x04,0x08,0x08,0x08,0x04,0x02], ")": [0x08,0x04,0x02,0x02,0x02,0x04,0x08],
        "&": [0x0C,0x12,0x14,0x08,0x15,0x12,0x0D], "%": [0x19,0x19,0x02,0x04,0x08,0x13,0x13]
    ]
}

/// Crisp 7x7 pixel icons for Super Mario RPG controls & companion HUD.
enum SMRPGIcon {
    case menu, run, game, ff, swap, more, close, star, flower, coin, frog, sword, shield, ring, jump

    var rows: [String] {
        switch self {
        case .menu:
            return ["#######", ".......", "#######", ".......", "#######", ".......", "#######"]
        case .run:
            return ["....##.", "...##..", ".####..", "..##.#.", ".##....", "##..#..", "....##."]
        case .game:
            return [".#####.", "#.#.#.#", "#######", "#######", ".##.##.", ".......", "......."]
        case .ff:
            return ["#...#..", "##..##.", "###.###", "####.##", "###.###", "##..##.", "#...#.."]
        case .swap:
            return [".#.....", "###..#.", ".#...#.", ".#...#.", ".#..###", ".....#.", "......."]
        case .more:
            return [".......", ".......", "##.#.##", "##.#.##", ".......", ".......", "......."]
        case .close:
            return ["#.....#", ".#...#.", "..#.#..", "...#...", "..#.#..", ".#...#.", "#.....#"]
        case .star:
            return ["...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", "#.....#"]
        case .flower:
            return ["..###..", ".#####.", "##.#.##", ".#####.", "...#...", ".#.#.#.", "..###.."]
        case .coin:
            return ["..###..", ".#####.", "##.#.##", "##.#.##", "##.#.##", ".#####.", "..###.."]
        case .frog:
            return [".#...#.", "#######", "#.#.#.#", "#######", ".#####.", ".#...#.", "#.....#"]
        case .sword:
            return [".....##", "....##.", "...##..", "..##...", ".##....", "###....", "##....."]
        case .shield:
            return [".#####.", "#######", "#######", "#######", ".#####.", "..###..", "...#..."]
        case .ring:
            return ["..###..", ".#...#.", "#.....#", "#.....#", "#.....#", ".#...#.", "..###.."]
        case .jump:
            return ["...#...", "..###..", ".#####.", "...#...", "...#...", "..###..", "......."]
        }
    }
}

/// Integer-pixel RGBA canvas for Super Mario RPG companion panels and touch controls.
struct SMRPGPixelCanvas {
    let width: Int
    let height: Int
    var pixels: [UInt32]

    init(width: Int, height: Int, fill: UInt32? = nil) {
        self.width = max(1, width)
        self.height = max(1, height)
        let packed = fill.map { Self.pack($0) } ?? 0
        self.pixels = [UInt32](repeating: packed, count: self.width * self.height)
    }

    @inline(__always)
    static func pack(_ hex: UInt32, alpha: UInt8 = 0xFF) -> UInt32 {
        let r = (hex >> 16) & 0xFF
        let g = (hex >> 8) & 0xFF
        let b = hex & 0xFF
        return (UInt32(alpha) << 24) | (b << 16) | (g << 8) | r
    }

    @inline(__always)
    mutating func put(_ x: Int, _ y: Int, packed: UInt32) {
        guard x >= 0, y >= 0, x < width, y < height else { return }
        pixels[y * width + x] = packed
    }

    @inline(__always)
    mutating func put(_ x: Int, _ y: Int, color: UInt32) {
        put(x, y, packed: Self.pack(color))
    }

    mutating func fill(_ x: Int, _ y: Int, _ w: Int, _ h: Int, color: UInt32) {
        let x0 = max(0, x), y0 = max(0, y)
        let x1 = min(width, x + w), y1 = min(height, y + h)
        guard x0 < x1, y0 < y1 else { return }
        let p = Self.pack(color)
        for py in y0..<y1 {
            let row = py * width
            for px in x0..<x1 { pixels[row + px] = p }
        }
    }

    mutating func hline(_ x: Int, _ y: Int, _ w: Int, color: UInt32) { fill(x, y, w, 1, color: color) }
    mutating func vline(_ x: Int, _ y: Int, _ h: Int, color: UInt32) { fill(x, y, 1, h, color: color) }

    /// Subtle textured royal-indigo pixel pattern for SMRPG panels.
    mutating func backdrop(_ x: Int, _ y: Int, _ w: Int, _ h: Int, palette: [UInt32]) {
        let x0 = max(0, x), y0 = max(0, y)
        let x1 = min(width, x + w), y1 = min(height, y + h)
        guard x0 < x1, y0 < y1, !palette.isEmpty else { return }
        let packed = palette.map { Self.pack($0) }
        let count = packed.count
        for py in y0..<y1 {
            let row = py * width
            for px in x0..<x1 {
                // Subtle diagonal checkerboard + gentle starlight pixel grain
                let h = ((px &* 374761393) ^ (py &* 668265263) ^ ((px + py) &* 2246822519)) & 0x7FFFFFFF
                pixels[row + px] = packed[(h / 7) % count]
            }
        }
    }

    /// Beveled Super Mario RPG menu window (cobalt blue normally, Star Piece gold when focused).
    /// Set `bottomRightRadius > 0` to curve the bottom-right corner to match the iPhone Duo's outer bezel.
    mutating func window(_ x: Int, _ y: Int, _ w: Int, _ h: Int, lit: Bool = false, gold: Bool = false, bottomRightRadius: Int = 0) {
        guard w >= 6, h >= 6 else { return }

        let dark  = gold ? SMRPGTheme.goldDark  : SMRPGTheme.frameDark
        let mid   = gold ? SMRPGTheme.goldMid   : SMRPGTheme.frameMid
        let light = gold ? SMRPGTheme.goldLight : SMRPGTheme.frameLight
        let hi    = gold ? SMRPGTheme.goldHi    : SMRPGTheme.frameHi

        let br = min(max(0, bottomRightRadius), min(w, h) / 2)
        if br <= 2 {
            backdrop(x + 2, y + 2, w - 4, h - 4, palette: lit ? SMRPGTheme.tileLight : SMRPGTheme.tileDark)

            hline(x + 1, y, w - 2, color: dark)
            hline(x + 1, y + h - 1, w - 2, color: dark)
            vline(x, y + 1, h - 2, color: dark)
            vline(x + w - 1, y + 1, h - 2, color: dark)

            hline(x + 1, y + 1, w - 2, color: light)
            vline(x + 1, y + 1, h - 2, color: light)
            hline(x + 1, y + h - 2, w - 2, color: mid)
            vline(x + w - 2, y + 1, h - 2, color: mid)

            put(x + 1, y + 1, color: hi)
            put(x + 2, y + 1, color: hi)
            put(x + 1, y + 2, color: hi)
            put(x + w - 2, y + 1, color: hi)
            put(x + 1, y + h - 2, color: mid)
            put(x + w - 2, y + h - 2, color: dark)
            return
        }

        // Pixel-exact curved bottom-right corner (follows iPhone Duo's outer display bezel).
        let palette = (lit ? SMRPGTheme.tileLight : SMRPGTheme.tileDark).map { Self.pack($0) }
        let pCount = palette.count
        let darkP = Self.pack(dark), midP = Self.pack(mid), lightP = Self.pack(light), hiP = Self.pack(hi)

        let cx = Double(x + w - 1 - br)
        let cy = Double(y + h - 1 - br)
        let rf = Double(br)

        for py in y..<(y + h) {
            let ly = py - y
            for px in x..<(x + w) {
                let lx = px - x

                // Curved bottom-right quadrant
                if Double(px) >= cx && Double(py) >= cy {
                    let dist = hypot(Double(px) - cx, Double(py) - cy)
                    if dist > rf + 0.35 {
                        continue // outside rounded corner
                    } else if dist > rf - 0.80 {
                        put(px, py, packed: darkP)
                    } else if dist > rf - 2.05 {
                        put(px, py, packed: midP)
                    } else {
                        let hash = ((px &* 374761393) ^ (py &* 668265263) ^ ((px + py) &* 2246822519)) & 0x7FFFFFFF
                        put(px, py, packed: palette[(hash / 7) % pCount])
                    }
                    continue
                }

                // Standard notched 1px outer corners on top-left, top-right, bottom-left
                if (lx == 0 && ly == 0) || (lx == w - 1 && ly == 0) || (lx == 0 && ly == h - 1) {
                    continue
                }
                if ly == 0 || ly == h - 1 || lx == 0 || lx == w - 1 {
                    put(px, py, packed: darkP)
                } else if ly == 1 || lx == 1 {
                    let isSpec = (lx == 1 && ly == 1) || (lx == 2 && ly == 1) || (lx == 1 && ly == 2) || (lx == w - 2 && ly == 1)
                    put(px, py, packed: isSpec ? hiP : lightP)
                } else if ly == h - 2 || lx == w - 2 {
                    put(px, py, packed: midP)
                } else {
                    let hash = ((px &* 374761393) ^ (py &* 668265263) ^ ((px + py) &* 2246822519)) & 0x7FFFFFFF
                    put(px, py, packed: palette[(hash / 7) % pCount])
                }
            }
        }
    }

    mutating func bar(_ x: Int, _ y: Int, _ w: Int, _ h: Int,
                      value: Int, max maxVal: Int, fill fillColor: UInt32,
                      bg bgColor: UInt32 = SMRPGTheme.hexBarBg) {
        guard w >= 4, h >= 3 else { return }
        fill(x, y, w, h, color: SMRPGTheme.frameDark)
        fill(x + 1, y + 1, w - 2, h - 2, color: bgColor)
        let innerW = w - 2
        let frac = maxVal > 0 ? min(1.0, max(0.0, Double(value) / Double(maxVal))) : 0.0
        let fw = Int(round(Double(innerW) * frac))
        if fw > 0 {
            fill(x + 1, y + 1, fw, h - 2, color: fillColor)
            if h >= 4 {
                hline(x + 1, y + 1, fw, color: SMRPGPixelFont.blend(fillColor, 0xFFFFFF, 0.35))
            }
        }
    }

    mutating func icon(_ ic: SMRPGIcon, at x0: Int, y y0: Int, color: UInt32, shadow: UInt32? = SMRPGTheme.hexBarBg) {
        let rows = ic.rows
        if let sh = shadow {
            for (ry, line) in rows.enumerated() {
                for (rx, ch) in line.enumerated() where ch == "#" {
                    put(x0 + rx, y0 + ry + 1, color: sh)
                }
            }
        }
        for (ry, line) in rows.enumerated() {
            for (rx, ch) in line.enumerated() where ch == "#" {
                put(x0 + rx, y0 + ry, color: color)
            }
        }
    }

    mutating func text(_ s: String, at x: Int, y: Int,
                       palette: (UInt32, UInt32, UInt32) = SMRPGTheme.textWhite,
                       scale: Int = 1) {
        SMRPGPixelFont.shared.drawGame(s, at: x, y: y, palette: palette, scale: scale, into: &self)
    }

    mutating func textRight(_ s: String, rightX: Int, y: Int,
                            palette: (UInt32, UInt32, UInt32) = SMRPGTheme.textWhite,
                            scale: Int = 1) {
        let w = SMRPGPixelFont.shared.measure(s, scale: scale)
        SMRPGPixelFont.shared.drawGame(s, at: rightX - w, y: y, palette: palette, scale: scale, into: &self)
    }

    mutating func textCenter(_ s: String, centerX: Int, y: Int,
                             palette: (UInt32, UInt32, UInt32) = SMRPGTheme.textWhite,
                             scale: Int = 1) {
        let w = SMRPGPixelFont.shared.measure(s, scale: scale)
        SMRPGPixelFont.shared.drawGame(s, at: centerX - w / 2, y: y, palette: palette, scale: scale, into: &self)
    }

    func makeCGImage() -> CGImage? {
        let bytesPerRow = width * 4
        let data = pixels.withUnsafeBytes { Data($0) }
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }
}

/// SwiftUI view that renders a pixel-art canvas with crisp nearest-neighbor scaling.
struct SMRPGPixelSurface: View {
    let pixelSize: CGFloat
    let fontRevision: Int
    let draw: (inout SMRPGPixelCanvas) -> Void

    var body: some View {
        let _ = fontRevision
        GeometryReader { geo in
            let w = max(8, Int(floor(geo.size.width / pixelSize)))
            let h = max(8, Int(floor(geo.size.height / pixelSize)))
            let cg = render(w: w, h: h)
            if let cg {
                Image(decorative: cg, scale: 1, orientation: .up)
                    .interpolation(.none)
                    .antialiased(false)
                    .resizable()
                    .frame(width: geo.size.width, height: geo.size.height)
            }
        }
    }

    private func render(w: Int, h: Int) -> CGImage? {
        var c = SMRPGPixelCanvas(width: w, height: h)
        draw(&c)
        return c.makeCGImage()
    }
}
