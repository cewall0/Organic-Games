//
//  ChairBuildView.swift
//  Organic Games
//
//  Organic Games Plus: Build the Chair (Ch. 6.6). A cyclohexane named in the book; put its groups on the chair
//  in the lowest-energy conformation. All 12 axial and equatorial spots are open; empty spots are H.
//  The chair is the book's own (traced from the 6.6 figures, p. 146), with equatorial bonds drawn parallel to the
//  ring bonds once removed, the rule the book teaches with its "M and W".
//  Any carbon can be carbon 1, either way around, so the grading checks what the book checks (6.6.3):
//    1. the groups' spacing on the ring (1,2 / 1,3 / 1,4),
//    2. cis or trans (both up or both down = cis, one up one down = trans),
//    3. the lower-energy chair: bigger groups equatorial (1,3-diaxial interactions, 6.6.2).
//  When both chairs are equal (cis-1,2-dimethyl, trans-1,3-diethyl), either one is right.
//  No flip button (Dr. Wallace, 2026-12-06): students work out the flip themselves; the answer card shows their
//  chair and its flip side by side.
//  Built 2026-12-06 at Dr. Wallace's request.
//

import SwiftUI

// MARK: Model

enum ChairPiece: String, CaseIterable, Identifiable {
    case methyl, ethyl, propyl, isopropyl, tBu, bromo, chloro, fluoro
    var id: String { rawValue }

    /// The tile's name, the way the book's names spell it
    var name: String {
        switch self {
        case .tBu: "t-butyl"
        default: rawValue
        }
    }
    var formula: String {
        switch self {
        case .methyl: "CH₃"
        case .ethyl: "CH₂CH₃"
        case .propyl: "CH₂CH₂CH₃"
        case .isopropyl: "CH(CH₃)₂"
        case .tBu: "C(CH₃)₃"
        case .bromo: "Br"
        case .chloro: "Cl"
        case .fluoro: "F"
        }
    }
    /// How much the group dislikes being axial (kcal/mol, standard values); only the order matters here,
    /// and only the book's "larger groups prefer equatorial" cases come up in the rounds.
    var size: Double {
        switch self {
        case .methyl: 1.7
        case .ethyl: 1.8
        case .propyl: 1.8
        case .isopropyl: 2.2
        case .tBu: 4.9
        case .bromo: 0.4
        case .chloro: 0.5
        case .fluoro: 0.25
        }
    }
    static let rows: [[ChairPiece]] = [[.methyl, .ethyl, .propyl], [.isopropyl, .tBu, .bromo]]
}

struct ChairSite: Hashable {
    let carbon: Int      // 0…5 around the ring
    let axial: Bool
}

typealias ChairState = [ChairSite: ChairPiece]

enum ChairGeo {
    /// Up carbons point up in the drawing; axial bonds go straight up on them, straight down on the others.
    static func isUpCarbon(_ k: Int) -> Bool { k % 2 == 1 }
    /// A group points up (toward the top face) if it's axial on an up carbon or equatorial on a down carbon.
    static func pointsUp(_ s: ChairSite) -> Bool { isUpCarbon(s.carbon) == s.axial }

    static let allSites: [ChairSite] = (0..<6).flatMap { [ChairSite(carbon: $0, axial: true), ChairSite(carbon: $0, axial: false)] }

    /// A chair flip: every axial group becomes equatorial and every equatorial group axial; up stays up.
    /// Drawn on the mirror-image chair (the book's flipped drawing), carbon k lands on carbon (3 − k) there:
    /// the footrest (left tip) flips up, the headrest (right tip) flips down, and every carbon keeps its
    /// left-to-right place and its front or back edge, as in the real motion (same handedness).
    static func flipCarbon(_ k: Int) -> Int { ((3 - k) % 6 + 6) % 6 }
    static func flipped(_ s: ChairState) -> ChairState {
        var out = ChairState()
        for (site, p) in s { out[ChairSite(carbon: flipCarbon(site.carbon), axial: !site.axial)] = p }
        return out
    }

    static func ringDistance(_ a: Int, _ b: Int) -> Int { let d = abs(a - b) % 6; return min(d, 6 - d) }

    /// Spoken positions, matching the drawing
    static let place = ["left", "upper left", "upper middle", "right", "lower right", "lower middle"]
    static func spoken(_ s: ChairSite) -> String {
        "\(place[s.carbon]) carbon, \(s.axial ? "axial" : "equatorial") \(pointsUp(s) ? "up" : "down")"
    }
}

struct ChairQuestion: Identifiable {
    let id: String
    let name: String               // as the book prints it
    let source: String             // where it is in the book
    let groups: [(locant: Int, piece: ChairPiece)]
    let cis: Bool?                 // nil for one group

    enum Verdict: Equatable {
        case empty, wrongGroups, sameCarbon, spacing(Int), cisTrans(madeCis: Bool), notLowest([ChairPiece]), right
    }

    var pieces: [ChairPiece] { groups.map(\.piece) }
    var spacing: Int { groups.count == 2 ? groups[1].locant - groups[0].locant : 0 }

    static func energy(_ s: ChairState) -> Double { s.filter { $0.key.axial }.map { $0.value.size }.reduce(0, +) }

    func grade(_ s: ChairState) -> Verdict {
        if s.isEmpty { return .empty }
        if s.values.map(\.rawValue).sorted() != pieces.map(\.rawValue).sorted() { return .wrongGroups }
        let sites = Array(s.keys)
        if sites.count == 2 {
            if sites[0].carbon == sites[1].carbon { return .sameCarbon }
            let d = ChairGeo.ringDistance(sites[0].carbon, sites[1].carbon)
            if d != spacing { return .spacing(d + 1) }
            let madeCis = ChairGeo.pointsUp(sites[0]) == ChairGeo.pointsUp(sites[1])
            if let cis, madeCis != cis { return .cisTrans(madeCis: madeCis) }
        }
        if Self.energy(s) > Self.energy(ChairGeo.flipped(s)) + 0.01 {
            return .notLowest(s.filter { $0.key.axial }.map(\.value))
        }
        return .right
    }

    /// The book's answer drawn one way: the first group on the upper-left carbon when it can go there
    var answer: ChairState {
        var best: (ChairState, Int)?
        func consider(_ s: ChairState) {
            guard grade(s) == .right else { return }
            let first = s.first { $0.value == groups[0].piece }?.key
            let score = (first?.carbon == 1 ? 0 : 10) + (first?.axial == false ? 0 : 1)
            if best == nil || score < best!.1 { best = (s, score) }
        }
        if groups.count == 1 {
            for a in ChairGeo.allSites { consider([a: groups[0].piece]) }
        } else {
            for a in ChairGeo.allSites { for b in ChairGeo.allSites where b.carbon != a.carbon {
                consider([a: groups[0].piece, b: groups[1].piece])
            } }
        }
        return best?.0 ?? [:]
    }

    private func list(_ ps: [ChairPiece]) -> String {
        if ps.count == 2 && ps[0] == ps[1] { return "two \(ps[0].name) groups" }
        return ps.map { "one \($0.name)" }.joined(separator: " and ")
    }

    func hint(_ v: Verdict) -> String {
        switch v {
        case .empty: return "Drag a group onto an axial or equatorial spot."
        case .wrongGroups:
            return "The name calls for \(list(pieces)), and nothing else: every other spot is H."
        case .sameCarbon:
            return "Put each group on its own carbon: they're on carbons 1 and \(1 + spacing)."
        case .spacing(let have):
            return "Your groups are 1,\(have). The name says 1,\(1 + spacing): count the carbons around the ring."
        case .cisTrans(let madeCis):
            return madeCis
                ? "Both groups point up (or both down), so that's cis. The name says trans: one up, one down."
                : "One group points up and one down, so that's trans. The name says cis: both up or both down."
        case .notLowest(let axial):
            if groups.count == 1 {
                return "Right carbon, wrong chair: the \(axial.first?.name ?? "group") is axial, crowding the axial H's two carbons away (1,3-diaxial). Bigger groups go equatorial."
            }
            if axial.count == 2 {
                return "Both groups are axial. Flip the chair in your head: they'd both be equatorial, which is more stable."
            }
            let big = axial.first ?? pieces[0]
            let other = pieces.first { $0 != big } ?? big
            return "The \(big.name) is axial. After a chair flip it would be equatorial and the \(other.name) axial. The bigger group wants the equatorial spot."
        case .right: return ""
        }
    }

    /// Why the answer is what it is, in the book's terms
    var why: String {
        if groups.count == 1 {
            let g = groups[0].piece
            if g == .tBu { return "t-Butyl is so large it is essentially always equatorial. Axial, it would crash into the axial H's two carbons away (1,3-diaxial)." }
            return "Bigger groups go equatorial. Axial, the \(g.name) would crowd the axial H's two carbons away (1,3-diaxial interaction)."
        }
        let a = answer
        let axial = a.filter { $0.key.axial }.map(\.value)
        let rel = "\(cis == true ? "cis" : "trans")-1,\(1 + spacing)"
        let how = cis == true ? "both up or both down" : "one up, one down"
        if axial.isEmpty {
            return "\(rel) (\(how)) can put both groups equatorial, so that chair is the most stable."
        }
        let flipAxial = ChairGeo.flipped(a).filter { $0.key.axial }.map(\.value)
        if abs(ChairQuestion.energy(a) - ChairQuestion.energy(ChairGeo.flipped(a))) < 0.01 && axial == flipAxial {
            return "In \(rel) (\(how)), one \(axial[0].name) is axial in either chair, so both chairs have the same energy. Either one is right."
        }
        let eqGroup = a.first { !$0.key.axial }?.value ?? pieces[0]
        return "In \(rel) (\(how)), one group has to be axial in either chair. The bigger \(eqGroup.name) takes the equatorial spot, so the \(axial[0].name) is axial."
    }

    static func byID(_ id: String) -> ChairQuestion? { all.first { $0.id == id } }

    private static func one(_ id: String, _ name: String, _ src: String, _ p: ChairPiece) -> ChairQuestion {
        ChairQuestion(id: "ch-" + id, name: name, source: src, groups: [(1, p)], cis: nil)
    }
    private static func two(_ id: String, _ name: String, _ src: String, _ cis: Bool,
                            _ a: ChairPiece, _ n: Int, _ b: ChairPiece) -> ChairQuestion {
        ChairQuestion(id: "ch-" + id, name: name, source: src, groups: [(1, a), (n, b)], cis: cis)
    }

    static let all: [ChairQuestion] = [
        one("ethyl", "ethylcyclohexane", "6.22", .ethyl),
        one("propyl", "propylcyclohexane", "6.31 a", .propyl),
        one("isopropyl", "isopropylcyclohexane", "6.26 a", .isopropyl),
        one("tbu", "t-butylcyclohexane", "6.6.2", .tBu),
        two("t14me", "trans-1,4-dimethylcyclohexane", "6.6.3", false, .methyl, 4, .methyl),
        two("t13ipme", "trans-1-isopropyl-3-methylcyclohexane", "6.6.3", false, .isopropyl, 3, .methyl),
        two("6-25a", "trans-1,2-diethylcyclohexane", "6.25 a", false, .ethyl, 2, .ethyl),
        two("6-25b", "cis-1-(1,1-dimethylethyl)-4-propylcyclohexane", "6.25 b", true, .tBu, 4, .propyl),
        two("c12me", "cis-1,2-dimethylcyclohexane", "6.31 b", true, .methyl, 2, .methyl),
        two("t12ipme", "trans-1-isopropyl-2-methylcyclohexane", "6.31 c", false, .isopropyl, 2, .methyl),
        two("t14et", "trans-1,4-diethylcyclohexane", "6.31 h", false, .ethyl, 4, .ethyl),
        two("t14meip", "trans-1-methyl-4-isopropylcyclohexane", "6.32 b", false, .methyl, 4, .isopropyl),
        two("c14meip", "cis-1-methyl-4-isopropylcyclohexane", "6.32 c", true, .methyl, 4, .isopropyl),
        two("c13bret", "cis-1-bromo-3-ethylcyclohexane", "6.34 c", true, .bromo, 3, .ethyl),
        two("t14etme", "trans-1-ethyl-4-methylcyclohexane", "6.24 a", false, .ethyl, 4, .methyl),
        two("t13et", "trans-1,3-diethylcyclohexane", "6.24 b", false, .ethyl, 3, .ethyl),
    ]
}

// MARK: Drawing

enum ChairLayout {
    static let size = CGSize(width: 440, height: 330)
    /// The book's chair (PDF points, p. 146)
    private static let book: [CGPoint] = [
        CGPoint(x: 200.3, y: 400.5), CGPoint(x: 214.4, y: 374.9), CGPoint(x: 243.8, y: 383.0),
        CGPoint(x: 272.3, y: 375.0), CGPoint(x: 258.0, y: 400.6), CGPoint(x: 228.7, y: 392.6),
    ]
    private static let scale: CGFloat = 2.6
    static let bond: CGFloat = 62

    static func vertex(_ k: Int, mirrored: Bool = false) -> CGPoint {
        let b = book[k]
        let x = (b.x - 236.3) * scale + size.width / 2
        return CGPoint(x: mirrored ? size.width - x : x, y: (b.y - 387.8) * scale + size.height / 2)
    }
    static let center = CGPoint(x: size.width / 2, y: size.height / 2)

    /// Unit vector of a site's bond: axial straight up or down; equatorial parallel to the ring bonds once removed
    static func dir(_ s: ChairSite, mirrored: Bool = false) -> CGPoint {
        if s.axial { return CGPoint(x: 0, y: ChairGeo.isUpCarbon(s.carbon) ? -1 : 1) }
        let a = vertex((s.carbon + 1) % 6, mirrored: mirrored), b = vertex((s.carbon + 2) % 6, mirrored: mirrored)
        var d = CGPoint(x: b.x - a.x, y: b.y - a.y)
        let l = hypot(d.x, d.y); d = CGPoint(x: d.x / l, y: d.y / l)
        let wantDown = ChairGeo.isUpCarbon(s.carbon)     // equatorial on an up carbon points slightly down
        if (d.y > 0) != wantDown { d = CGPoint(x: -d.x, y: -d.y) }
        return d
    }
    static func end(_ s: ChairSite, _ len: CGFloat = bond, mirrored: Bool = false) -> CGPoint {
        let v = vertex(s.carbon, mirrored: mirrored), d = dir(s, mirrored: mirrored)
        return CGPoint(x: v.x + d.x * len, y: v.y + d.y * len)
    }
}

struct ChairBoard: View {
    let state: ChairState
    var mirrored = false
    var pieceColor: Color = .black
    var showSpots = true
    var showEmptyBonds = true
    var markAxial = false            // axial groups in red, with the axial H's they crowd
    var numbers: [Int: Int] = [:]    // drawing position → carbon number, drawn inside the ring as the book does
    var armed: ChairPiece? = nil
    var hover: ChairSite? = nil
    var tap: (ChairSite) -> Void = { _ in }

    private let ink = Color.black

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / ChairLayout.size.width
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in
                    ctx.scaleBy(x: k, y: k)
                    draw(&ctx)
                }
                if showSpots {
                    ForEach(ChairGeo.allSites, id: \.self) { s in
                        let p = ChairLayout.end(s, mirrored: mirrored)
                        spotView(s).position(x: p.x * k, y: p.y * k)
                    }
                }
            }
        }
        .aspectRatio(ChairLayout.size.width / ChairLayout.size.height, contentMode: .fit)
        .accessibilityElement(children: .contain)
    }

    private func spotView(_ s: ChairSite) -> some View {
        let filled = state[s]
        return Button { tap(s) } label: {
            Circle()
                .fill(Color.orange.opacity(hover == s ? 0.35 : armed != nil ? 0.16 : filled == nil ? 0.07 : 0.001))
                .overlay(Circle().stroke(Color.orange.opacity(filled == nil || hover == s ? 0.85 : 0),
                                         style: StrokeStyle(lineWidth: hover == s ? 3 : 1.5, dash: hover == s ? [] : [5, 4])))
                .frame(width: 40, height: 40)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(numbers[s.carbon].map { "carbon \($0), \(s.axial ? "axial" : "equatorial") \(ChairGeo.pointsUp(s) ? "up" : "down")" } ?? ChairGeo.spoken(s)): \(filled?.name ?? "empty")")
        .accessibilityHint(armed != nil ? "Places the selected group" : filled != nil ? "Removes the group" : "Select a group first")
    }

    private func line(_ ctx: inout GraphicsContext, _ a: CGPoint, _ b: CGPoint, _ color: Color, _ w: CGFloat = 3.5) {
        var p = Path(); p.move(to: a); p.addLine(to: b)
        ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: w, lineCap: .round))
    }

    private func rot(_ d: CGPoint, _ deg: Double) -> CGPoint {
        let a = deg * .pi / 180
        return CGPoint(x: d.x * cos(a) - d.y * sin(a), y: d.x * sin(a) + d.y * cos(a))
    }
    private func step(_ p: CGPoint, _ d: CGPoint, _ l: CGFloat) -> CGPoint { CGPoint(x: p.x + d.x * l, y: p.y + d.y * l) }

    private func label(_ ctx: inout GraphicsContext, _ text: String, _ left: String, at p: CGPoint, _ d: CGPoint, _ color: Color) {
        let gap: CGFloat = 4
        let q = CGPoint(x: p.x + d.x * gap, y: p.y + d.y * gap)
        let font = Font.system(size: 26)
        if d.x > 0.35 { ctx.draw(Text(text).font(font).foregroundStyle(color), at: q, anchor: .leading) }
        else if d.x < -0.35 { ctx.draw(Text(left).font(font).foregroundStyle(color), at: q, anchor: .trailing) }
        else if d.y < 0 { ctx.draw(Text(text).font(font).foregroundStyle(color), at: q, anchor: .bottom) }
        else { ctx.draw(Text(text).font(font).foregroundStyle(color), at: q, anchor: .top) }
    }

    private func draw(_ ctx: inout GraphicsContext) {
        let v = { (k: Int) in ChairLayout.vertex(k, mirrored: mirrored) }
        for e in 0..<6 { line(&ctx, v(e), v((e + 1) % 6), ink) }
        let c = ChairLayout.center
        for (k, n) in numbers {
            // in the open space between the carbon's axial and equatorial bonds
            let a = ChairLayout.dir(ChairSite(carbon: k, axial: true), mirrored: mirrored)
            let e = ChairLayout.dir(ChairSite(carbon: k, axial: false), mirrored: mirrored)
            let l = max(hypot(a.x + e.x, a.y + e.y), 0.01)
            let p = v(k), q = CGPoint(x: p.x + (a.x + e.x) / l * 22, y: p.y + (a.y + e.y) / l * 22)
            ctx.draw(Text("\(n)").font(.system(size: 18, weight: .semibold)).foregroundStyle(Color.blue), at: q)
        }
        // the H's crowded by axial groups (1,3-diaxial), drawn first so groups sit on top
        var crowded = Set<ChairSite>()
        if markAxial {
            for (s, _) in state where s.axial {
                for o in [(s.carbon + 2) % 6, (s.carbon + 4) % 6] {
                    let t = ChairSite(carbon: o, axial: true)
                    if state[t] == nil { crowded.insert(t) }
                }
            }
        }
        for s in ChairGeo.allSites {
            let start = v(s.carbon), d = ChairLayout.dir(s, mirrored: mirrored)
            guard let p = state[s] else {
                if crowded.contains(s) {
                    let e = ChairLayout.end(s, ChairLayout.bond * 0.6, mirrored: mirrored)
                    line(&ctx, start, e, .red, 2)
                    label(&ctx, "H", "H", at: e, d, .red)
                } else if showEmptyBonds {
                    line(&ctx, start, ChairLayout.end(s, ChairLayout.bond * 0.55, mirrored: mirrored), .gray.opacity(0.45), 2)
                }
                continue
            }
            let color = markAxial && s.axial ? Color.red : pieceColor
            let end = ChairLayout.end(s, mirrored: mirrored)
            line(&ctx, start, end, color)
            let l2 = ChairLayout.bond * 0.75
            // turn away from the ring for the next carbon of a chain
            let sign: Double = {
                let a = step(end, rot(d, 60), l2), b = step(end, rot(d, -60), l2)
                return hypot(a.x - c.x, a.y - c.y) >= hypot(b.x - c.x, b.y - c.y) ? 60 : -60
            }()
            switch p {
            case .methyl: label(&ctx, "CH₃", "H₃C", at: end, d, color)
            case .bromo: label(&ctx, "Br", "Br", at: end, d, color)
            case .chloro: label(&ctx, "Cl", "Cl", at: end, d, color)
            case .fluoro: label(&ctx, "F", "F", at: end, d, color)
            case .ethyl:
                line(&ctx, end, step(end, rot(d, sign), l2), color)
            case .propyl:
                let p2 = step(end, rot(d, sign), l2)
                line(&ctx, end, p2, color); line(&ctx, p2, step(p2, d, l2), color)
            case .isopropyl:
                line(&ctx, end, step(end, rot(d, 60), l2), color); line(&ctx, end, step(end, rot(d, -60), l2), color)
            case .tBu:
                // the book's cross; the side arms are kept short so they clear the ring
                let side = ChairLayout.bond * 0.5
                line(&ctx, end, step(end, d, l2), color)
                line(&ctx, end, step(end, rot(d, 90), side), color); line(&ctx, end, step(end, rot(d, -90), side), color)
            }
        }
    }
}

// MARK: Game

struct ChairBuildView: View {
    static let setID = "build-chair"
    static var keys: [String] { ChairQuestion.all.map(\.id) }
    static let title = "Build the Chair"
    static let chapterURL = URL(string: "https://organicchemistryguide.com/cyclohexane-chair/")!
    private static let freeKey = "freeRounds.build-chair"
    private let roundLength = 10
    private let linkLabel = "Review cyclohexane chairs (6.6) in the free textbook"

    private enum Phase: Equatable { case build, wrong(ChairQuestion.Verdict), right, shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.build-chair") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [ChairQuestion] = []
    @State private var index = 0
    @State private var state = ChairState()
    @State private var selected: ChairPiece?
    @State private var phase: Phase = .build
    @State private var tries = 0
    @State private var correctCount = 0
    @State private var showPaywall = false
    @State private var dragging: ChairPiece?
    @State private var dragPoint: CGPoint = .zero
    @State private var hover: ChairSite?
    @State private var boardFrame: CGRect = .zero

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 12) {
                    if round.isEmpty && locked {
                        PlusLockedCard(title: Self.title, things: "chairs", chapterLabel: linkLabel,
                                       chapterURL: Self.chapterURL, freeKey: Self.freeKey) { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "chairs",
                                         isPlus: plus.isPlus, chapterLabel: linkLabel, chapterURL: Self.chapterURL,
                                         next: startRound, paywall: { showPaywall = true }, back: { dismiss() })
                    } else if index < round.count {
                        question(round[index])
                    }
                }
                .padding()
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
                .coordinateSpace(.named("chair"))
                .overlay(alignment: .topLeading) { ghost }
            }
            .onChange(of: phase) { _, new in
                if new != .build { withAnimation { proxy.scrollTo("why", anchor: .bottom) } }
            }
        }
        .scrollDisabled(dragging != nil)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(Self.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "chairs")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
        .sensoryFeedback(.selection, trigger: hover) { _, new in new != nil }
        .sensoryFeedback(trigger: phase) { _, new in
            switch new {
            case .right: return .success
            case .wrong: return .error
            default: return nil
            }
        }
    }

    private func question(_ q: ChairQuestion) -> some View {
        VStack(spacing: 10) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            VStack(spacing: 4) {
                Text(nameText(q.name)).font(.title3.bold()).multilineTextAlignment(.center)
                    .accessibilityIdentifier("chair-name")
                Text("Build its most stable chair").font(.subheadline).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .paperCard()

            board(q)

            switch phase {
            case .build:
                if state.isEmpty {
                    Text("Drag groups onto axial or equatorial spots. Empty spots are H.")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                tray
                HStack(spacing: 10) {
                    Button { state = [:]; selected = nil } label: {
                        Text("Clear").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    .disabled(state.isEmpty)
                    PlusWideButton(title: "Check") { check(q) }
                }
            case .wrong(let verdict):
                result(title: verdict == .empty ? "Nothing placed yet" : "Not quite", ok: false, lines: [q.hint(verdict)])
                HStack(spacing: 10) {
                    Button { phase = .build } label: {
                        Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    if verdict != .empty { PlusWideButton(title: "Show answer") { phase = .shown } }
                }
                .id("why")
            case .right, .shown:
                let title = phase == .shown ? "The most stable chair" : tries == 1 ? "Correct!" : "Correct on try \(tries)"
                result(title: title, ok: phase == .right, lines: [q.why])
                flipCompare(phase == .shown ? q.answer : state)
                Text("Book: \(q.source)").font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .trailing)
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    /// cis and trans in italics, as the book prints them
    private func nameText(_ name: String) -> AttributedString {
        var s = AttributedString(name)
        for word in ["cis", "trans"] where name.hasPrefix(word + "-") {
            if let r = s.range(of: word) { s[r].inlinePresentationIntent = .emphasized }
        }
        return s
    }

    private func board(_ q: ChairQuestion) -> some View {
        let border: Color? = switch phase {
        case .right, .shown: .green
        case .wrong(let v): v == .empty ? nil : .red
        case .build: nil
        }
        let showing = phase == .shown
        return ChairBoard(state: showing ? q.answer : state,
                          pieceColor: showing ? Color(red: 0.05, green: 0.5, blue: 0.2) : .black,
                          showSpots: phase == .build,
                          showEmptyBonds: phase == .build,
                          armed: dragging ?? selected,
                          hover: hover,
                          tap: { tapSpot($0) })
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("chair")) } action: { boardFrame = $0 }
            .frame(maxWidth: 420)
            .frame(maxWidth: .infinity)
            .paperCard(highlight: border)
            .overlay(alignment: .bottomLeading) {
                if showing { Text("Answer").font(.caption.bold()).foregroundStyle(.green).padding(10) }
            }
    }

    /// The chair and its flip, side by side, axial groups in red with the H's they crowd
    private func flipCompare(_ s: ChairState) -> some View {
        let f = ChairGeo.flipped(s)
        func axialLine(_ x: ChairState) -> String {
            let ax = x.filter { $0.key.axial }.map(\.value.name)
            return ax.isEmpty ? "no groups axial" : ax.count == 2 && ax[0] == ax[1] ? "both \(ax[0])s axial" : ax.joined(separator: " and ") + " axial"
        }
        let e0 = ChairQuestion.energy(s), e1 = ChairQuestion.energy(f)
        return VStack(spacing: 6) {
            HStack(alignment: .center, spacing: 4) {
                VStack(spacing: 2) {
                    ChairBoard(state: s, showSpots: false, showEmptyBonds: false, markAxial: true)
                    Text(axialLine(s)).font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                VStack(spacing: 0) {
                    Image(systemName: "arrow.left.arrow.right").font(.caption.bold()).foregroundStyle(.secondary)
                    Text("chair\nflip").font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                VStack(spacing: 2) {
                    ChairBoard(state: f, mirrored: true, showSpots: false, showEmptyBonds: false, markAxial: true)
                    Text(axialLine(f)).font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
            }
            Text(abs(e0 - e1) < 0.01 ? "Same energy: either chair is fine."
                 : e0 < e1 ? "Left is more stable: fewer, smaller groups axial." : "Right is more stable: fewer, smaller groups axial.")
                .font(.caption.bold()).foregroundStyle(.secondary)
        }
        .padding(10)
        .paperCard()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Chair flip: \(axialLine(s)), flipped: \(axialLine(f))")
    }

    private var tray: some View {
        VStack(spacing: 8) {
            ForEach(Array(ChairPiece.rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 8) { ForEach(row) { tile($0) } }
            }
        }
    }

    private func tileFace(_ p: ChairPiece) -> some View {
        VStack(spacing: 0) {
            Text(p.name).font(.headline).foregroundStyle(.black)
            Text(p.formula).font(.caption).foregroundStyle(.secondary)
        }
        .lineLimit(1).minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, minHeight: 46)
        .padding(.horizontal, 2)
    }

    private func tile(_ p: ChairPiece) -> some View {
        tileFace(p)
            .paperCard(highlight: selected == p ? .orange : nil)
            .opacity(dragging == p ? 0.4 : 1)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("chair"))
                .onChanged { v in
                    guard phase == .build else { return }
                    if dragging == nil && hypot(v.translation.width, v.translation.height) > 8 { dragging = p; selected = nil }
                    if dragging != nil {
                        dragPoint = v.location
                        hover = nearestSpot(to: v.location)
                    }
                }
                .onEnded { _ in
                    if dragging != nil {
                        if let h = hover { place(p, h) }
                    } else if phase == .build {
                        selected = selected == p ? nil : p
                    }
                    dragging = nil
                    hover = nil
                })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(p.name)
            .accessibilityAddTraits(selected == p ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { selected = selected == p ? nil : p }
    }

    @ViewBuilder private var ghost: some View {
        if let d = dragging {
            tileFace(d)
                .frame(width: 96)
                .paperCard(highlight: .orange)
                .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
                .scaleEffect(1.1)
                .position(x: dragPoint.x, y: dragPoint.y - 44)
                .allowsHitTesting(false)
        }
    }

    private func result(title: String, ok: Bool, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: ok ? "checkmark.circle.fill" : phase == .shown ? "info.circle.fill" : "xmark.circle.fill")
                .font(.headline).foregroundStyle(ok ? .green : phase == .shown ? .orange : .red)
            ForEach(lines, id: \.self) { Text($0).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
    }

    // MARK: Placing

    private func screenPoint(_ s: ChairSite) -> CGPoint {
        let k = boardFrame.width / ChairLayout.size.width, p = ChairLayout.end(s)
        return CGPoint(x: boardFrame.minX + p.x * k, y: boardFrame.minY + p.y * k)
    }

    private func nearestSpot(to point: CGPoint) -> ChairSite? {
        let aim = CGPoint(x: point.x, y: point.y - 44)   // the piece is drawn above the finger
        return ChairGeo.allSites
            .map { ($0, hypot(screenPoint($0).x - aim.x, screenPoint($0).y - aim.y)) }
            .filter { $0.1 < 40 }
            .min { $0.1 < $1.1 }?.0
    }

    private func place(_ piece: ChairPiece, _ s: ChairSite) {
        guard phase == .build else { return }
        // one group per carbon spot; a carbon holds a group and an H
        state[s] = piece
        selected = nil
    }

    private func tapSpot(_ s: ChairSite) {
        guard phase == .build else { return }
        if let p = selected { place(p, s) }
        else if state[s] != nil { state[s] = nil }
    }

    // MARK: Flow

    private func check(_ q: ChairQuestion) {
        let verdict = q.grade(state)
        if verdict == .empty { phase = .wrong(verdict); return }   // not a try
        tries += 1
        if tries == 1 {
            mastery.record(q.id, setID: Self.setID, firstTry: verdict == .right)
            if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }
            if verdict == .right { correctCount += 1 }
        }
        selected = nil
        phase = verdict == .right ? .right : .wrong(verdict)
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(ChairQuestion.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem ch-t14me puts it first
        if let first = debugFirstItems().lazy.compactMap(ChairQuestion.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        state = [:]
        selected = nil
        tries = 0
        phase = .build
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}
