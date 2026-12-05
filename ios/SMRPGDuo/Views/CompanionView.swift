import SwiftUI
import UIKit

/// Native Super Mario RPG Duo companion screen rendered on an integer pixel grid
/// using the game's own bitmap font (read live from the user's ROM), royal-indigo beveled
/// windows, Star Piece tracker, shared FP meter, and 6 interactive tabs.
struct CompanionView: View {
    @Bindable var session: EmulatorSession

    @State private var scroll = 0
    @State private var dragStartScroll: Int? = nil
    @State private var selectedMember = 0   // character id 0..4
    @State private var itemSubTab: ItemSubTab = .consumable
    @State private var equipFilter: EquipFilter = .all

    var body: some View {
        GeometryReader { geo in
            let px = pixelSize(for: geo.size)
            let w = max(160, Int(geo.size.width / px))
            let h = max(84, Int(geo.size.height / px))
            let frame = render(width: w, height: h)
            ZStack {
                if let cg = frame.image {
                    Image(decorative: cg, scale: 1, orientation: .up)
                        .interpolation(.none)
                        .antialiased(false)
                        .resizable()
                        .frame(width: CGFloat(w) * px, height: CGFloat(h) * px)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            .clipped()
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        if dragStartScroll == nil { dragStartScroll = scroll }
                        if abs(v.translation.height) > 6, let start = dragStartScroll {
                            scroll = clampScroll(start - Int(v.translation.height / px), frame.maxScroll)
                        }
                    }
                    .onEnded { v in
                        dragStartScroll = nil
                        if abs(v.translation.height) <= 6 && abs(v.translation.width) <= 6 {
                            let p = (x: Int(v.location.x / px), y: Int(v.location.y / px))
                            if let hit = frame.hits.last(where: { $0.contains(p.x, p.y) }) {
                                handle(hit.action)
                            }
                        }
                        session.noteInputActivity()
                    }
            )
            .onChange(of: session.companionTab) { _, _ in scroll = 0 }
            .onChange(of: session.companionScrollRequest) { old, new in
                scroll = clampScroll(scroll + (new - old) * 20, frame.maxScroll)
            }
        }
    }

    private func pixelSize(for size: CGSize) -> CGFloat {
        let scale = UIScreen.main.scale
        let preferred = max(2, floor(scale * 1.35))
        let maxByWidth = floor(size.width * scale / 280)
        let maxByHeight = floor(size.height * scale / 140)
        let dev = max(scale, min(preferred, min(maxByWidth, maxByHeight)))
        return dev / scale
    }

    private func clampScroll(_ v: Int, _ maxScroll: Int) -> Int { max(0, min(maxScroll, v)) }

    private func handle(_ action: CompanionHitAction) {
        switch action {
        case .tab(let t):
            session.companionTab = t
            session.haptics.play(.tick)
        case .member(let id):
            selectedMember = id
            scroll = 0
            session.haptics.play(.tick)
        case .itemSub(let sub):
            itemSubTab = sub
            scroll = 0
            session.haptics.play(.tick)
        case .equipFilter(let f):
            equipFilter = f
            scroll = 0
            session.haptics.play(.tick)
        case .openGameMenu:
            session.gamepad.pulseButton(.X)
            session.haptics.play(.click)
        case .setControlMode(let mode):
            session.controlMode = mode
            session.haptics.play(.tick)
        case .setFastForwardSpeed(let speed):
            session.fastForwardSpeed = speed
            session.haptics.play(.tick)
        case .setRevealEnemyHP(let show):
            session.revealEnemyHP = show
            session.haptics.play(.tick)
        case .setCRTFilter(let filter):
            session.crtFilter = filter
            session.haptics.play(.tick)
        case .setAutoRun(let on):
            session.autoRun = on
            session.haptics.play(.tick)
        case .setSwapScreens(let swapped):
            session.swapScreens = swapped
            session.haptics.play(.tick)
        case .openQuickMenu:
            session.presentQuickMenu = true
            session.haptics.play(.tick)
        case .saveSlot(let slot):
            session.saveState(slot)
        case .loadSlot(let slot):
            session.loadState(slot)
        }
    }

    private func render(width: Int, height: Int) -> RenderedCompanionFrame {
        let _ = SMRPGPixelFont.shared.revision
        var r = SMRPGCompanionRenderer(
            width: width,
            height: height,
            game: session.game,
            tab: session.companionTab,
            selectedMember: selectedMember,
            itemSubTab: itemSubTab,
            equipFilter: equipFilter,
            revealEnemyHP: session.revealEnemyHP,
            crtFilter: session.crtFilter,
            autoRun: session.autoRun,
            controlMode: session.controlMode,
            fastForwardSpeed: session.fastForwardSpeed,
            swapScreens: session.swapScreens,
            stateSlotsUsed: session.stateSlotsUsed,
            scroll: scroll
        )
        return r.render()
    }
}

// MARK: - Supporting Types

enum ItemSubTab: String, CaseIterable {
    case consumable = "ITEMS"
    case special    = "SPECIAL"
}

enum EquipFilter: String, CaseIterable {
    case all = "ALL"
    case weapon = "WPN"
    case armor = "ARM"
    case accessory = "ACC"
}

enum CompanionHitAction {
    case tab(CompanionTab)
    case member(Int)
    case itemSub(ItemSubTab)
    case equipFilter(EquipFilter)
    case openGameMenu
    case setControlMode(ControlMode)
    case setFastForwardSpeed(Int)
    case setRevealEnemyHP(Bool)
    case setCRTFilter(CRTFilter)
    case setAutoRun(Bool)
    case setSwapScreens(Bool)
    case openQuickMenu
    case saveSlot(Int)
    case loadSlot(Int)
}

struct HitRect {
    let x, y, w, h: Int
    let action: CompanionHitAction
    func contains(_ px: Int, _ py: Int) -> Bool {
        px >= x && px < x + w && py >= y && py < y + h
    }
}

struct RenderedCompanionFrame {
    let image: CGImage?
    let hits: [HitRect]
    let maxScroll: Int
}

// MARK: - Pixel Companion Renderer

private struct SMRPGCompanionRenderer {
    let width: Int
    let height: Int
    let game: SMRPGGameSnapshot?
    let tab: CompanionTab
    let selectedMember: Int
    let itemSubTab: ItemSubTab
    let equipFilter: EquipFilter
    let revealEnemyHP: Bool
    let crtFilter: CRTFilter
    let autoRun: Bool
    let controlMode: ControlMode
    let fastForwardSpeed: Int
    let swapScreens: Bool
    let stateSlotsUsed: [Bool]
    let scroll: Int

    var canvas: SMRPGPixelCanvas
    var hits: [HitRect] = []
    var maxScroll: Int = 0

    init(
        width: Int,
        height: Int,
        game: SMRPGGameSnapshot?,
        tab: CompanionTab,
        selectedMember: Int,
        itemSubTab: ItemSubTab,
        equipFilter: EquipFilter,
        revealEnemyHP: Bool,
        crtFilter: CRTFilter,
        autoRun: Bool,
        controlMode: ControlMode,
        fastForwardSpeed: Int,
        swapScreens: Bool,
        stateSlotsUsed: [Bool],
        scroll: Int
    ) {
        self.width = width
        self.height = height
        self.game = game
        self.tab = tab
        self.selectedMember = selectedMember
        self.itemSubTab = itemSubTab
        self.equipFilter = equipFilter
        self.revealEnemyHP = revealEnemyHP
        self.crtFilter = crtFilter
        self.autoRun = autoRun
        self.controlMode = controlMode
        self.fastForwardSpeed = fastForwardSpeed
        self.swapScreens = swapScreens
        self.stateSlotsUsed = stateSlotsUsed
        self.scroll = scroll
        self.canvas = SMRPGPixelCanvas(width: width, height: height, fill: SMRPGTheme.hexBg)
    }

    mutating func render() -> RenderedCompanionFrame {
        canvas.backdrop(0, 0, width, height, palette: SMRPGTheme.tileBackdrop)

        let headerH = drawHeader()
        let tabH = 15
        let tabY = headerH + 2
        drawTabs(y: tabY, h: tabH)

        let bodyY = tabY + tabH + 2
        let bodyH = max(20, height - bodyY - 2)

        switch tab {
        case .party:
            drawPartyTab(y: bodyY, h: bodyH)
        case .items:
            drawItemsTab(y: bodyY, h: bodyH)
        case .special:
            drawSpecialTab(y: bodyY, h: bodyH)
        case .equip:
            drawEquipTab(y: bodyY, h: bodyH)
        case .config:
            drawConfigTab(y: bodyY, h: bodyH)
        case .save:
            drawSaveTab(y: bodyY, h: bodyH)
        }

        return RenderedCompanionFrame(image: canvas.makeCGImage(), hits: hits, maxScroll: maxScroll)
    }

    // MARK: - Header (Area, 7 Star Pieces, Shared FP, Coins, Frog Coins)

    private mutating func drawHeader() -> Int {
        let h = 24
        canvas.window(2, 1, width - 4, h, lit: false)

        guard let g = game, g.inGame else {
            canvas.icon(.star, at: 7, y: 5, color: SMRPGTheme.hexGold)
            canvas.text("SUPER MARIO RPG", at: 17, y: 5, palette: SMRPGTheme.textGold)
            canvas.text("Start or load a file to view live stats", at: 17, y: 14, palette: SMRPGTheme.textGrey)
            return h + 1
        }

        // Top row: Area name on left, Coins & Frog Coins on right
        let loc = g.locationName.isEmpty ? "Mushroom World" : g.locationName
        canvas.text(truncate(loc, maxW: width - 118), at: 7, y: 4, palette: SMRPGTheme.textWhite)

        // Right top: Coins + Frog Coins
        let frogStr = "\(g.frogCoins)"
        let frogW = SMRPGPixelFont.shared.measure(frogStr)
        let frogX = width - 7 - frogW
        canvas.text(frogStr, at: frogX, y: 4, palette: SMRPGTheme.textGreen)
        canvas.icon(.frog, at: frogX - 9, y: 4, color: SMRPGTheme.hexFrog)

        let coinStr = "\(g.coins)"
        let coinW = SMRPGPixelFont.shared.measure(coinStr)
        let coinX = frogX - 15 - coinW
        canvas.text(coinStr, at: coinX, y: 4, palette: SMRPGTheme.textGold)
        canvas.icon(.coin, at: coinX - 9, y: 4, color: SMRPGTheme.hexGold)

        // Bottom row: 7 Star Pieces on left, Shared FP + Bar on right
        var sx = 7
        for i in 0..<7 {
            let lit = i < g.starPieces
            canvas.icon(.star, at: sx, y: 14, color: lit ? SMRPGTheme.hexGold : 0x2A3864, shadow: lit ? SMRPGTheme.goldDark : nil)
            sx += 9
        }

        let fpStr = "FP \(g.fp)/\(g.maxFp)"
        let fpW = SMRPGPixelFont.shared.measure(fpStr)
        let barW = min(58, max(28, width - sx - fpW - 26))
        let barX = width - 7 - barW
        canvas.bar(barX, 15, barW, 6, value: g.fp, max: max(1, g.maxFp), fill: SMRPGTheme.hexGreen)
        canvas.text(fpStr, at: barX - fpW - 4, y: 14, palette: SMRPGTheme.textGreen)
        canvas.icon(.flower, at: barX - fpW - 13, y: 14, color: SMRPGTheme.hexGreen)

        return h + 1
    }

    // MARK: - 6-Tab Strip

    private mutating func drawTabs(y: Int, h: Int) {
        let tabs = CompanionTab.allCases
        let gap = 2
        let usable = width - 4 - gap * (tabs.count - 1)
        let tabW = usable / tabs.count
        let useShort = tabW < 42

        for (i, t) in tabs.enumerated() {
            let tx = 2 + i * (tabW + gap)
            let tw = (i == tabs.count - 1) ? (width - 2 - tx) : tabW
            let active = (t == tab)
            canvas.window(tx, y, tw, h, lit: active, gold: active)
            let label = useShort ? t.shortTitle : t.title.uppercased()
            canvas.textCenter(label, centerX: tx + tw / 2, y: y + (h - 8) / 2,
                              palette: active ? SMRPGTheme.textGold : SMRPGTheme.textGrey)
            hits.append(HitRect(x: tx, y: y, w: tw, h: h, action: .tab(t)))
        }
    }

    // MARK: - PARTY Tab (Live Party Status + Battle Enemy Roster)

    private mutating func drawPartyTab(y: Int, h: Int) {
        guard let g = game, g.inGame else {
            drawWaitingCard(y: y, h: h, message: "Party & Battle stats appear once you enter the game.")
            return
        }

        let leftW = max(96, Int(Double(width - 6) * 0.42))
        let rightX = 2 + leftW + 2
        let rightW = width - rightX - 2

        // Left column: Active Party cards (up to 3) + Reserve strip
        let party = g.party
        let cardCount = max(1, min(3, party.count))
        let hasReserve = !g.reserve.isEmpty
        let reserveH = hasReserve ? 16 : 0
        let cardsH = h - reserveH - (hasReserve ? 2 : 0)
        let cardH = max(24, (cardsH - (cardCount - 1) * 2) / cardCount)

        let activeMember = party.first(where: { $0.characterId == selectedMember })
            ?? g.reserve.first(where: { $0.characterId == selectedMember })
            ?? party.first

        for (idx, m) in party.prefix(3).enumerated() {
            let cy = y + idx * (cardH + 2)
            let isSel = (activeMember?.characterId == m.characterId)
            canvas.window(2, cy, leftW, cardH, lit: isSel, gold: isSel)
            let lowHp = m.maxHp > 0 && m.hp * 4 <= m.maxHp
            canvas.text(m.name, at: 7, y: cy + 4, palette: isSel ? SMRPGTheme.textGold : SMRPGTheme.textWhite)
            canvas.textRight("LV\(m.level)", rightX: 2 + leftW - 5, y: cy + 4, palette: SMRPGTheme.textCyan)

            let hpStr = "\(m.hp)/\(m.maxHp)"
            let hpPal = lowHp ? SMRPGTheme.textRed : SMRPGTheme.textWhite
            canvas.text("HP", at: 7, y: cy + 13, palette: SMRPGTheme.textGrey)
            canvas.textRight(hpStr, rightX: 2 + leftW - 5, y: cy + 13, palette: hpPal)

            if cardH >= 28 {
                let hpColor = lowHp ? SMRPGTheme.hexRed : SMRPGTheme.hexGreen
                canvas.bar(7, cy + 22, leftW - 10, 5, value: m.hp, max: max(1, m.maxHp), fill: hpColor)
            }
            hits.append(HitRect(x: 2, y: cy, w: leftW, h: cardH, action: .member(m.characterId)))
        }

        if hasReserve {
            let ry = y + h - reserveH
            canvas.window(2, ry, leftW, reserveH, lit: false)
            var rx = 6
            canvas.text("RES:", at: rx, y: ry + 4, palette: SMRPGTheme.textGrey)
            rx += SMRPGPixelFont.shared.measure("RES:") + 3
            for r in g.reserve {
                let isSel = (activeMember?.characterId == r.characterId)
                let label = r.name
                let lw = SMRPGPixelFont.shared.measure(label)
                if rx + lw < leftW {
                    canvas.text(label, at: rx, y: ry + 4, palette: isSel ? SMRPGTheme.textGold : SMRPGTheme.textWhite)
                    hits.append(HitRect(x: rx - 2, y: ry, w: lw + 4, h: reserveH, action: .member(r.characterId)))
                    rx += lw + 6
                }
            }
        }

        // Right column: Battle Enemy Roster (if enemies active) OR Selected Member Dossier
        if !g.enemies.isEmpty {
            canvas.window(rightX, y, rightW, h, lit: true, gold: true)
            canvas.text("BATTLE", at: rightX + 6, y: y + 4, palette: SMRPGTheme.textGold)
            if g.superJumpStreak > 0 {
                canvas.textRight("SJ x\(g.superJumpStreak)", rightX: rightX + rightW - 6, y: y + 4, palette: SMRPGTheme.textCyan)
            }
            var ey = y + 16
            for e in g.enemies {
                if ey + 14 > y + h - 4 { break }
                canvas.text(truncate(e.name, maxW: rightW - 56), at: rightX + 6, y: ey, palette: SMRPGTheme.textWhite)
                if revealEnemyHP {
                    canvas.textRight("\(e.hp)/\(e.maxHp)", rightX: rightX + rightW - 6, y: ey, palette: SMRPGTheme.textRed)
                }
                var wx = rightX + 6
                if e.weakFire    { canvas.text("FIRE", at: wx, y: ey + 9, palette: SMRPGTheme.textRed); wx += 24 }
                if e.weakIce     { canvas.text("ICE", at: wx, y: ey + 9, palette: SMRPGTheme.textCyan); wx += 20 }
                if e.weakThunder { canvas.text("THDR", at: wx, y: ey + 9, palette: SMRPGTheme.textGold); wx += 26 }
                if e.weakJump    { canvas.text("JUMP", at: wx, y: ey + 9, palette: SMRPGTheme.textGreen); wx += 26 }
                ey += 20
            }
            return
        }

        canvas.window(rightX, y, rightW, h, lit: true)
        guard let m = activeMember else { return }

        canvas.text(m.name, at: rightX + 6, y: y + 5, palette: SMRPGTheme.textGold)
        canvas.textRight("LEVEL \(m.level)", rightX: rightX + rightW - 6, y: y + 5, palette: SMRPGTheme.textCyan)
        canvas.hline(rightX + 5, y + 15, rightW - 10, color: SMRPGTheme.frameMid)

        // Equipped gear
        var cy = y + 19
        canvas.icon(.sword, at: rightX + 6, y: cy, color: SMRPGTheme.hexGold)
        canvas.text(truncate(m.weapon, maxW: rightW - 22), at: rightX + 16, y: cy, palette: SMRPGTheme.textWhite)
        cy += 10
        canvas.icon(.shield, at: rightX + 6, y: cy, color: SMRPGTheme.hexCyan)
        canvas.text(truncate(m.armor, maxW: rightW - 22), at: rightX + 16, y: cy, palette: SMRPGTheme.textWhite)
        cy += 10
        canvas.icon(.ring, at: rightX + 6, y: cy, color: SMRPGTheme.hexGreen)
        canvas.text(truncate(m.accessory, maxW: rightW - 22), at: rightX + 16, y: cy, palette: SMRPGTheme.textWhite)

        // Two-column stat block
        let sy = cy + 13
        let midX = rightX + rightW / 2
        if sy + 30 <= y + h {
            drawStatRow("ATK", val: m.attack, x: rightX + 6, rightX: midX - 4, y: sy)
            drawStatRow("MATK", val: m.magicAttack, x: midX + 2, rightX: rightX + rightW - 6, y: sy)
            drawStatRow("DEF", val: m.defense, x: rightX + 6, rightX: midX - 4, y: sy + 10)
            drawStatRow("MDEF", val: m.magicDefense, x: midX + 2, rightX: rightX + rightW - 6, y: sy + 10)
            drawStatRow("SPD", val: m.speed, x: rightX + 6, rightX: midX - 4, y: sy + 20)
        }

        // EXP / NEXT footer
        let ey = y + h - 13
        if ey > sy + 24 {
            canvas.hline(rightX + 5, ey - 3, rightW - 10, color: SMRPGTheme.frameMid)
            canvas.text("EXP \(m.exp)", at: rightX + 6, y: ey, palette: SMRPGTheme.textGrey)
            canvas.textRight("NEXT \(m.expNext)", rightX: rightX + rightW - 6, y: ey, palette: SMRPGTheme.textGold)
        }
    }

    private mutating func drawStatRow(_ label: String, val: Int, x: Int, rightX: Int, y: Int) {
        canvas.text(label, at: x, y: y, palette: SMRPGTheme.textGrey)
        canvas.textRight("\(val)", rightX: rightX, y: y, palette: SMRPGTheme.textWhite)
    }

    // MARK: - ITEMS Tab (Consumables + Special Key Items)

    private mutating func drawItemsTab(y: Int, h: Int) {
        let subH = 14
        let halfW = (width - 6) / 2
        for (i, sub) in ItemSubTab.allCases.enumerated() {
            let sx = 2 + i * (halfW + 2)
            let sw = (i == 1) ? (width - 2 - sx) : halfW
            let active = (sub == itemSubTab)
            canvas.window(sx, y, sw, subH, lit: active, gold: active)
            canvas.textCenter(sub.rawValue, centerX: sx + sw / 2, y: y + 3,
                              palette: active ? SMRPGTheme.textGold : SMRPGTheme.textGrey)
            hits.append(HitRect(x: sx, y: y, w: sw, h: subH, action: .itemSub(sub)))
        }

        let listY = y + subH + 2
        let listH = max(16, h - subH - 2)
        canvas.window(2, listY, width - 4, listH, lit: false)

        guard let g = game, g.inGame else {
            canvas.textCenter("No active save", centerX: width / 2, y: listY + listH / 2 - 4, palette: SMRPGTheme.textGrey)
            return
        }

        let entries = (itemSubTab == .consumable) ? g.items : g.specialItems
        if entries.isEmpty {
            canvas.textCenter("Bag is empty", centerX: width / 2, y: listY + listH / 2 - 4, palette: SMRPGTheme.textGrey)
            return
        }

        let cols = (width >= 240) ? 2 : 1
        let rowH = 12
        let rows = (entries.count + cols - 1) / cols
        let contentH = rows * rowH + 8
        maxScroll = max(0, contentH - (listH - 6))
        let s = min(scroll, maxScroll)

        let colW = (width - 14) / cols
        for (idx, it) in entries.enumerated() {
            let r = idx / cols
            let c = idx % cols
            let iy = listY + 5 + r * rowH - s
            if iy < listY + 3 || iy + 9 > listY + listH - 2 { continue }
            let ix = 7 + c * (colW + 2)
            canvas.text(truncate(it.name, maxW: colW - 24), at: ix, y: iy, palette: SMRPGTheme.textWhite)
            if itemSubTab == .consumable {
                canvas.textRight("x\(it.count)", rightX: ix + colW - 4, y: iy, palette: SMRPGTheme.textGold)
            }
        }
    }

    // MARK: - SPECIAL Tab (Learned Magic + FP Cost + Timed Hit Tips)

    private mutating func drawSpecialTab(y: Int, h: Int) {
        guard let g = game, g.inGame else {
            drawWaitingCard(y: y, h: h, message: "Special moves & Timed Hit tips appear in-game.")
            return
        }

        let members = g.party + g.reserve
        let active = members.first(where: { $0.characterId == selectedMember }) ?? members.first
        let barH = 14
        let count = max(1, members.count)
        let btnW = (width - 4 - (count - 1) * 2) / count

        for (i, m) in members.enumerated() {
            let bx = 2 + i * (btnW + 2)
            let bw = (i == members.count - 1) ? (width - 2 - bx) : btnW
            let isSel = (active?.characterId == m.characterId)
            canvas.window(bx, y, bw, barH, lit: isSel, gold: isSel)
            canvas.textCenter(truncate(m.name, maxW: bw - 4), centerX: bx + bw / 2, y: y + 3,
                              palette: isSel ? SMRPGTheme.textGold : SMRPGTheme.textGrey)
            hits.append(HitRect(x: bx, y: y, w: bw, h: barH, action: .member(m.characterId)))
        }

        let listY = y + barH + 2
        let listH = max(16, h - barH - 2)
        canvas.window(2, listY, width - 4, listH, lit: false)

        guard let m = active else { return }
        if m.spells.isEmpty {
            canvas.textCenter("No Special moves learned yet", centerX: width / 2, y: listY + listH / 2 - 4, palette: SMRPGTheme.textGrey)
            return
        }

        let rowH = 21
        let contentH = m.spells.count * rowH + 6
        maxScroll = max(0, contentH - (listH - 6))
        let s = min(scroll, maxScroll)

        for (i, sp) in m.spells.enumerated() {
            let sy = listY + 4 + i * rowH - s
            if sy < listY + 2 || sy + 18 > listY + listH - 2 { continue }
            let canAfford = g.fp >= sp.fpCost
            canvas.text(sp.name, at: 8, y: sy, palette: canAfford ? SMRPGTheme.textWhite : SMRPGTheme.textGrey)

            let elem = elementTag(sp.element)
            let fpText = "\(sp.fpCost) FP"
            let fpW = SMRPGPixelFont.shared.measure(fpText)
            canvas.textRight(fpText, rightX: width - 8, y: sy, palette: canAfford ? SMRPGTheme.textGreen : SMRPGTheme.textRed)
            if !elem.0.isEmpty {
                canvas.textRight(elem.0, rightX: width - 12 - fpW, y: sy, palette: elem.1)
            }

            let tip = timedHitTip(for: sp.spellId)
            canvas.text(truncate(tip, maxW: width - 18), at: 10, y: sy + 9, palette: SMRPGTheme.textGrey)
            if i + 1 < m.spells.count && sy + 19 < listY + listH - 3 {
                canvas.hline(6, sy + 19, width - 12, color: 0x26356A)
            }
        }
    }

    // MARK: - EQUIP Tab (Active Gear + Equipment Bag + Menu Shortcut)

    private mutating func drawEquipTab(y: Int, h: Int) {
        let topH = 14
        let filters = EquipFilter.allCases
        let menuBtnW = 64
        let filterArea = width - 6 - menuBtnW - 2
        let fw = (filterArea - (filters.count - 1) * 2) / filters.count

        for (i, f) in filters.enumerated() {
            let fx = 2 + i * (fw + 2)
            let active = (f == equipFilter)
            canvas.window(fx, y, fw, topH, lit: active, gold: active)
            canvas.textCenter(f.rawValue, centerX: fx + fw / 2, y: y + 3,
                              palette: active ? SMRPGTheme.textGold : SMRPGTheme.textGrey)
            hits.append(HitRect(x: fx, y: y, w: fw, h: topH, action: .equipFilter(f)))
        }

        let mx = width - 2 - menuBtnW
        canvas.window(mx, y, menuBtnW, topH, lit: true)
        canvas.textCenter("MENU (X)", centerX: mx + menuBtnW / 2, y: y + 3, palette: SMRPGTheme.textCyan)
        hits.append(HitRect(x: mx, y: y, w: menuBtnW, h: topH, action: .openGameMenu))

        let listY = y + topH + 2
        let listH = max(16, h - topH - 2)
        canvas.window(2, listY, width - 4, listH, lit: false)

        guard let g = game, g.inGame else {
            canvas.textCenter("Equipment bag appears in-game", centerX: width / 2, y: listY + listH / 2 - 4, palette: SMRPGTheme.textGrey)
            return
        }

        let filtered = g.equipment.filter { item in
            switch equipFilter {
            case .all: return true
            case .weapon: return item.kind == 0
            case .armor: return item.kind == 1
            case .accessory: return item.kind == 2
            }
        }

        if filtered.isEmpty {
            canvas.textCenter("No unequipped gear in bag", centerX: width / 2, y: listY + listH / 2 - 4, palette: SMRPGTheme.textGrey)
            return
        }

        let cols = (width >= 240) ? 2 : 1
        let rowH = 12
        let rows = (filtered.count + cols - 1) / cols
        maxScroll = max(0, rows * rowH + 8 - (listH - 6))
        let s = min(scroll, maxScroll)
        let colW = (width - 14) / cols

        for (idx, it) in filtered.enumerated() {
            let r = idx / cols
            let c = idx % cols
            let iy = listY + 5 + r * rowH - s
            if iy < listY + 3 || iy + 9 > listY + listH - 2 { continue }
            let ix = 7 + c * (colW + 2)
            let ic: SMRPGIcon = (it.kind == 0) ? .sword : (it.kind == 1 ? .shield : .ring)
            let icCol: UInt32 = (it.kind == 0) ? SMRPGTheme.hexGold : (it.kind == 1 ? SMRPGTheme.hexCyan : SMRPGTheme.hexGreen)
            canvas.icon(ic, at: ix, y: iy, color: icCol)
            canvas.text(truncate(it.name, maxW: colW - 28), at: ix + 10, y: iy, palette: SMRPGTheme.textWhite)
            if it.count > 1 {
                canvas.textRight("x\(it.count)", rightX: ix + colW - 4, y: iy, palette: SMRPGTheme.textGold)
            }
        }
    }

    // MARK: - CONFIG Tab (Live Pixel Toggles matching Chrono Duo)

    private mutating func drawConfigTab(y: Int, h: Int) {
        let rowH = 16
        let gap = 2
        let rows = 6
        let totalH = rows * rowH + (rows - 1) * gap
        maxScroll = max(0, totalH - h)
        let s = min(scroll, maxScroll)

        var ry = y - s
        drawConfigRow(label: "CONTROLS", y: ry, h: rowH, bodyY: y, bodyH: h, options: [
            ("HYBRID", controlMode == .hybrid, .setControlMode(.hybrid)),
            ("TOUCH",  controlMode == .touchScreen, .setControlMode(.touchScreen)),
            ("PAD",    controlMode == .touchPad, .setControlMode(.touchPad))
        ])
        ry += rowH + gap

        drawConfigRow(label: "FAST-FWD", y: ry, h: rowH, bodyY: y, bodyH: h, options: [
            ("2X", fastForwardSpeed == 2, .setFastForwardSpeed(2)),
            ("3X", fastForwardSpeed == 3, .setFastForwardSpeed(3)),
            ("4X", fastForwardSpeed == 4, .setFastForwardSpeed(4)),
            ("6X", fastForwardSpeed == 6, .setFastForwardSpeed(6))
        ])
        ry += rowH + gap

        drawConfigRow(label: "CRT", y: ry, h: rowH, bodyY: y, bodyH: h, options: [
            ("OFF", crtFilter == .off, .setCRTFilter(.off)),
            ("PVM", crtFilter == .pvm, .setCRTFilter(.pvm)),
            ("CRT", crtFilter == .trinitron, .setCRTFilter(.trinitron)),
            ("TV",  crtFilter == .tv, .setCRTFilter(.tv))
        ])
        ry += rowH + gap

        drawConfigRow(label: "AUTO RUN", y: ry, h: rowH, bodyY: y, bodyH: h, options: [
            ("ON",  autoRun, .setAutoRun(true)),
            ("OFF", !autoRun, .setAutoRun(false))
        ])
        ry += rowH + gap

        drawConfigRow(label: "ENEMY HP", y: ry, h: rowH, bodyY: y, bodyH: h, options: [
            ("SHOW", revealEnemyHP, .setRevealEnemyHP(true)),
            ("HIDE", !revealEnemyHP, .setRevealEnemyHP(false))
        ])
        ry += rowH + gap

        drawConfigRow(label: "SCREENS", y: ry, h: rowH, bodyY: y, bodyH: h, options: [
            ("GAME TOP", !swapScreens, .setSwapScreens(false)),
            ("SWAPPED",  swapScreens, .setSwapScreens(true))
        ])
    }

    private mutating func drawConfigRow(label: String, y: Int, h: Int, bodyY: Int, bodyH: Int,
                                        options: [(String, Bool, CompanionHitAction)]) {
        guard y + h > bodyY && y < bodyY + bodyH else { return }
        let labelW = min(68, max(52, width / 4))
        canvas.window(2, y, labelW, h, lit: false)
        canvas.text(label, at: 6, y: y + (h - 8) / 2, palette: SMRPGTheme.textGrey)

        let optStart = 2 + labelW + 2
        let optTotal = width - optStart - 2
        let count = options.count
        let ow = (optTotal - (count - 1) * 2) / count

        for (i, opt) in options.enumerated() {
            let ox = optStart + i * (ow + 2)
            let w = (i == count - 1) ? (width - 2 - ox) : ow
            canvas.window(ox, y, w, h, lit: opt.1, gold: opt.1)
            canvas.textCenter(opt.0, centerX: ox + w / 2, y: y + (h - 8) / 2,
                              palette: opt.1 ? SMRPGTheme.textGold : SMRPGTheme.textWhite)
            hits.append(HitRect(x: ox, y: y, w: w, h: h, action: opt.2))
        }
    }

    // MARK: - SAVE Tab (Quick Save Slots 1-3 + Adventure Progress)

    private mutating func drawSaveTab(y: Int, h: Int) {
        let leftW = max(130, Int(Double(width - 6) * 0.54))
        let rightX = 2 + leftW + 2
        let rightW = width - rightX - 2

        let slotH = min(28, max(18, (h - 4) / 3))
        for i in 0..<3 {
            let slot = i + 1
            let sy = y + i * (slotH + 2)
            let used = i < stateSlotsUsed.count && stateSlotsUsed[i]
            canvas.window(2, sy, leftW, slotH, lit: used)
            canvas.text("SLOT \(slot)", at: 7, y: sy + (slotH - 8) / 2,
                        palette: used ? SMRPGTheme.textWhite : SMRPGTheme.textGrey)

            let btnW = 36
            let loadX = 2 + leftW - 4 - btnW
            let saveX = loadX - 3 - btnW

            canvas.window(saveX, sy + 3, btnW, slotH - 6, lit: true, gold: true)
            canvas.textCenter("SAVE", centerX: saveX + btnW / 2, y: sy + (slotH - 8) / 2, palette: SMRPGTheme.textGold)
            hits.append(HitRect(x: saveX, y: sy + 2, w: btnW, h: slotH - 4, action: .saveSlot(slot)))

            canvas.window(loadX, sy + 3, btnW, slotH - 6, lit: used)
            canvas.textCenter("LOAD", centerX: loadX + btnW / 2, y: sy + (slotH - 8) / 2,
                              palette: used ? SMRPGTheme.textCyan : SMRPGTheme.textGrey)
            if used {
                hits.append(HitRect(x: loadX, y: sy + 2, w: btnW, h: slotH - 4, action: .loadSlot(slot)))
            }
        }

        // Right card: Adventure summary
        canvas.window(rightX, y, rightW, h, lit: false)
        canvas.text("JOURNEY", at: rightX + 6, y: y + 5, palette: SMRPGTheme.textGold)
        canvas.hline(rightX + 5, y + 15, rightW - 10, color: SMRPGTheme.frameMid)

        if let g = game, g.inGame {
            let hrs = g.playSeconds / 3600
            let mins = (g.playSeconds % 3600) / 60
            let timeStr = String(format: "%d:%02d", hrs, mins)
            var iy = y + 19
            drawSummaryLine("STARS", "\(g.starPieces)/7", x: rightX + 6, rightX: rightX + rightW - 6, y: iy, valPal: SMRPGTheme.textGold); iy += 10
            drawSummaryLine("CHESTS", "\(g.hiddenChests)/39", x: rightX + 6, rightX: rightX + rightW - 6, y: iy, valPal: SMRPGTheme.textCyan); iy += 10
            drawSummaryLine("COINS", "\(g.coins)", x: rightX + 6, rightX: rightX + rightW - 6, y: iy, valPal: SMRPGTheme.textGold); iy += 10
            drawSummaryLine("FROGS", "\(g.frogCoins)", x: rightX + 6, rightX: rightX + rightW - 6, y: iy, valPal: SMRPGTheme.textGreen); iy += 10
            if iy + 9 <= y + h - 3 {
                drawSummaryLine("TIME", timeStr, x: rightX + 6, rightX: rightX + rightW - 6, y: iy, valPal: SMRPGTheme.textWhite)
            }
        } else {
            canvas.text("No active file", at: rightX + 6, y: y + 22, palette: SMRPGTheme.textGrey)
        }
    }

    private mutating func drawSummaryLine(_ k: String, _ v: String, x: Int, rightX: Int, y: Int, valPal: (UInt32, UInt32, UInt32)) {
        canvas.text(k, at: x, y: y, palette: SMRPGTheme.textGrey)
        canvas.textRight(v, rightX: rightX, y: y, palette: valPal)
    }

    // MARK: - Helpers

    private mutating func drawWaitingCard(y: Int, h: Int, message: String) {
        canvas.window(2, y, width - 4, h, lit: false)
        canvas.textCenter(truncate(message, maxW: width - 16), centerX: width / 2, y: y + h / 2 - 4, palette: SMRPGTheme.textGrey)
    }

    private func truncate(_ s: String, maxW: Int) -> String {
        if SMRPGPixelFont.shared.measure(s) <= maxW { return s }
        var out = s
        while !out.isEmpty && SMRPGPixelFont.shared.measure(out + ".") > maxW {
            out.removeLast()
        }
        return out + "."
    }

    private func elementTag(_ elem: Int) -> (String, (UInt32, UInt32, UInt32)) {
        switch elem {
        case 0: return ("ICE", SMRPGTheme.textCyan)
        case 1: return ("THDR", SMRPGTheme.textGold)
        case 2: return ("FIRE", SMRPGTheme.textRed)
        case 3: return ("JUMP", SMRPGTheme.textGreen)
        default: return ("", SMRPGTheme.textGrey)
        }
    }

    /// Concise Timed Hit action-command guidance for Mario, Mallow, Geno, Bowser, and Toadstool's specials.
    private func timedHitTip(for spellId: Int) -> String {
        switch spellId {
        case 0:  return "Timed Hit: Press Y right before landing"
        case 1:  return "Timed Hit: Tap Y repeatedly to launch more orbs"
        case 2:  return "Timed Hit: Press Y on each bounce (up to 100!)"
        case 3:  return "Timed Hit: Tap Y rapidly for extra fireballs"
        case 4:  return "Timed Hit: Press Y on every landing bounce"
        case 5:  return "Timed Hit: Mash Y rapidly to rain fireballs"
        case 6:  return "Timed Hit: Press Y as the flower opens"
        case 7:  return "Timed Hit: Press Y as petals surround party"
        case 8:  return "Timed Hit: Rotate D-pad quickly to lull foes"
        case 9:  return "Timed Hit: Press Y as star sparkles overhead"
        case 10: return "Timed Hit: Rotate D-pad rapidly to silence"
        case 11: return "Timed Hit: Tap Y repeatedly during barrage"
        case 12: return "Timed Hit: Tap Y rapidly to summon Big Boo"
        case 13: return "Timed Hit: Rotate D-pad fast to thicken cloud"
        case 14: return "Timed Hit: Press Y as spike rises under foe"
        case 15: return "Timed Hit: Tap Y rapidly to drop Mecha-Koopa"
        case 16: return "Timed Hit: Hold Y until 3rd star lights up"
        case 17: return "Timed Hit: Press Y right before arrows vanish"
        case 18: return "Timed Hit: Press Y as disc passes foe (9999!)"
        case 19: return "Timed Hit: Hold Y until 3rd star charges"
        case 20: return "Timed Hit: Hold Y until 3rd star charges"
        case 21: return "Timed Hit: Press Y just before flash ends"
        case 22: return "Timed Hit: Press Y as raindrop hits ally"
        case 23: return "Timed Hit: Press Y as spotlight shrinks (reveals HP)"
        case 24: return "Timed Hit: Press Y right before bolt strikes"
        case 25: return "Timed Hit: Rotate D-pad fast to grow snowman"
        case 26: return "Timed Hit: Press Y right before star hits"
        default: return "Special Move"
        }
    }
}
