//
//  NewmanView.swift
//  Organic Games
//
//  Organic Games Plus: Newman Projections (Ch. 6.4). Two kinds of rounds, mixed:
//    • Build it: a compound and the bond to look down; pick staggered or eclipsed, then drag each group onto the
//      front carbon (the dot) or the back carbon (the circle) to make the conformation asked for (anti, gauche,
//      eclipsed, totally eclipsed, most or least stable). Empty bonds are H's, as in the book's drawings.
//    • Name it: one of the book's Newman projections; pick Anti, Gauche, Eclipsed or Totally eclipsed.
//  Drawn the book's way (Figure 6.8): front bonds from the center dot, back bonds from the circle's edge;
//  in eclipsed forms the back bonds sit just beside the front ones.
//  Items from Figure 6.8 and problems 6.8–6.11, 6.30, 6.37–6.41.
//  Built 2026-12-06 at Dr. Wallace's request.
//

import SwiftUI

// MARK: Model

enum NPiece: String, CaseIterable, Identifiable {
    case methyl, ethyl, propyl, chloro, a, b
    var id: String { rawValue }
    var text: String {
        switch self {
        case .methyl: "CH₃"
        case .ethyl: "CH₂CH₃"
        case .propyl: "CH₂CH₂CH₃"
        case .chloro: "Cl"
        case .a: "A"
        case .b: "B"
        }
    }
    /// Written from the left side of a bond so the bonded C touches it (H₃C–, H₃CH₂C–), as the book does (6.8 d)
    var leftText: String {
        switch self {
        case .methyl: "H₃C"
        case .ethyl: "H₃CH₂C"
        case .propyl: "H₃CH₂CH₂C"
        default: text
        }
    }
    var name: String {
        switch self {
        case .methyl: "methyl"
        case .ethyl: "ethyl"
        case .propyl: "propyl"
        case .chloro: "chloro"
        case .a: "A"
        case .b: "B"
        }
    }
    /// How big the group is, for the energy of gauche and eclipsed contacts (H = 0)
    var size: Double {
        switch self {
        case .methyl: 1.0
        case .ethyl: 1.1
        case .propyl: 1.15
        case .chloro: 0.7
        case .a, .b: 1.0
        }
    }
}

/// Slots 0–2 are the front carbon's bonds (90°, 210°, 330°); 3–5 the back carbon's
/// (staggered 270°, 30°, 150°; eclipsed 90°, 210°, 330°, drawn a little to the side).
typealias NewmanState = [Int: NPiece]

enum NewmanGeo {
    static let front = [0, 1, 2], back = [3, 4, 5]
    static func isFront(_ s: Int) -> Bool { s < 3 }
    /// The bond's nominal angle in degrees, counterclockwise from 3 o'clock
    static func angle(_ s: Int, eclipsed: Bool) -> Double {
        if isFront(s) { return 90 + 120 * Double(s) }
        return (eclipsed ? 90 : 270) + 120 * Double(s - 3)
    }
    /// 0, 60, 120 or 180: how far apart two bonds are when you look down the C–C bond
    static func apart(_ s: Int, _ t: Int, eclipsed: Bool) -> Int {
        let d = abs(angle(s, eclipsed: eclipsed) - angle(t, eclipsed: eclipsed)).truncatingRemainder(dividingBy: 360)
        return Int(min(d, 360 - d).rounded())
    }

    /// The energy the book's rules give: eclipsed bonds cost (torsional strain), more when groups overlap;
    /// staggered groups 60° apart cost a little (gauche); 120° and 180° cost nothing.
    static func energy(_ s: NewmanState, eclipsed: Bool) -> Double {
        var e = 0.0
        for f in front {
            for b in back {
                let x = s[f]?.size ?? 0, y = s[b]?.size ?? 0
                switch apart(f, b, eclipsed: eclipsed) {
                case 0: e += 1.0 + 1.4 * (x + y) + 2.5 * x * y
                case 60: e += 0.9 * x * y
                default: break
                }
            }
        }
        return e
    }

    /// Every way to put these groups on the two carbons (either carbon in front)
    static func placements(_ a: [NPiece], _ b: [NPiece]) -> [NewmanState] {
        func spots(_ pieces: [NPiece], _ slots: [Int]) -> [NewmanState] {
            var out: [NewmanState] = []
            func go(_ i: Int, _ cur: NewmanState) {
                if i == pieces.count { out.append(cur); return }
                for s in slots where cur[s] == nil { var n = cur; n[s] = pieces[i]; go(i + 1, n) }
            }
            go(0, [:]); return out
        }
        var out: [NewmanState] = []
        for (f, k) in [(a, b), (b, a)] {
            for x in spots(f, front) { for y in spots(k, back) { out.append(x.merging(y) { $1 }) } }
        }
        return out
    }
}

struct NewmanItem: Identifiable {
    enum Target: Equatable { case anti, gauche, eclipsed, totallyEclipsed, mostStable, leastStable, staggered }
    enum Kind { case build(Target), name(answer: String, choices: [String]) }

    let id: String
    let compound: String
    let bond: (String, String)            // ("C2", "C3"): front carbon first
    let front: [NPiece]                   // the front carbon's groups besides H
    let back: [NPiece]
    let kind: Kind
    let source: String
    var shown: NewmanState = [:]          // name items: the drawing
    var shownEclipsed = false
    var plain = false                     // 6.38: unlabeled bonds instead of H's

    var isBuild: Bool { if case .build = kind { return true }; return false }
    var target: Target? { if case .build(let t) = kind { return t }; return nil }
    var wantsEclipsed: Bool {
        switch target {
        case .eclipsed, .totallyEclipsed, .leastStable: true
        default: false
        }
    }

    var prompt: String {
        switch kind {
        case .name: return "Anti, gauche or eclipsed?"
        case .build(let t):
            switch t {
            case .anti: return "Build the anti conformation"
            case .gauche: return "Build a gauche conformation"
            case .eclipsed: return "Build an eclipsed conformation"
            case .totallyEclipsed: return "Build the totally eclipsed conformation"
            case .mostStable: return "Build the most stable conformation"
            case .leastStable: return "Build the least stable conformation"
            case .staggered: return "Build a staggered conformation"
            }
        }
    }
    var view: String { "\(compound), looking down the \(bond.0)–\(bond.1) bond" }

    static func label(_ t: Target) -> String {
        switch t {
        case .anti: "anti"
        case .gauche: "gauche"
        case .eclipsed: "eclipsed"
        case .totallyEclipsed: "totally eclipsed"
        case .mostStable: "most stable"
        case .leastStable: "least stable"
        case .staggered: "staggered"
        }
    }
    static func meaning(_ t: Target) -> String {
        switch t {
        case .anti: "Anti: the big groups are 180° apart, as far away from each other as possible. It's the best, lowest-energy conformation."
        case .gauche: "Gauche: staggered, with the big groups only 60° apart. Good, but not as good as anti."
        case .eclipsed: "Eclipsed: the bonds overlap, and each big group overlaps an H. Bad."
        case .totallyEclipsed: "Totally eclipsed: the big groups overlap each other. The worst, highest-energy conformation."
        case .mostStable: "The most stable conformation is staggered, with the biggest groups as far apart as possible."
        case .leastStable: "The least stable conformation is eclipsed, with the biggest groups overlapping each other."
        case .staggered: "Staggered: the back bonds sit in between the front bonds, so no bonds overlap."
        }
    }

    // MARK: Grading a build

    enum Verdict: Equatable {
        case noSkeleton, wrongSkeleton, empty, missing, wrongCarbons, made(Target), notLowest, notHighest, right
    }

    private func sorted(_ p: [NPiece]) -> [String] { p.map(\.rawValue).sorted() }

    func grade(_ s: NewmanState, eclipsed: Bool?) -> Verdict {
        guard let target, let eclipsed else { return .noSkeleton }
        if eclipsed != wantsEclipsed { return .wrongSkeleton }
        let all = front + back
        if s.isEmpty && !all.isEmpty { return .empty }
        if s.count < all.count { return .missing }
        let f = sorted(NewmanGeo.front.compactMap { s[$0] }), b = sorted(NewmanGeo.back.compactMap { s[$0] })
        guard (f == sorted(front) && b == sorted(back)) || (f == sorted(back) && b == sorted(front)) else { return .wrongCarbons }
        switch target {
        case .mostStable, .staggered:
            let best = NewmanGeo.placements(front, back).map { NewmanGeo.energy($0, eclipsed: false) }.min() ?? 0
            return NewmanGeo.energy(s, eclipsed: false) <= best + 0.01 ? .right : .notLowest
        case .leastStable:
            let worst = NewmanGeo.placements(front, back).map { NewmanGeo.energy($0, eclipsed: true) }.max() ?? 0
            return NewmanGeo.energy(s, eclipsed: true) >= worst - 0.01 ? .right : .notHighest
        default:
            let made = Self.name(s, eclipsed: eclipsed)
            return made == target ? .right : made.map { .made($0) } ?? .wrongCarbons
        }
    }

    /// Anti, gauche, eclipsed or totally eclipsed, from the one big group on each carbon
    static func name(_ s: NewmanState, eclipsed: Bool) -> Target? {
        guard let f = NewmanGeo.front.first(where: { s[$0] != nil }), let b = NewmanGeo.back.first(where: { s[$0] != nil }) else { return nil }
        switch NewmanGeo.apart(f, b, eclipsed: eclipsed) {
        case 0: return .totallyEclipsed
        case 60: return .gauche
        case 120: return .eclipsed
        default: return .anti
        }
    }

    private func groups(_ p: [NPiece]) -> String {
        let named = p.map(\.text)
        let hs = 3 - p.count
        let parts = named + Array(repeating: "H", count: hs)
        return parts.count == 3 ? "\(parts[0]), \(parts[1]) and \(parts[2])" : parts.joined(separator: ", ")
    }

    func hint(_ v: Verdict) -> String {
        switch v {
        case .noSkeleton: return "First pick staggered or eclipsed."
        case .wrongSkeleton:
            switch target {
            case .mostStable: return "The most stable conformation is staggered. When bonds overlap (eclipsed), the electrons in them repel: torsional strain."
            case .leastStable: return "The least stable conformation is eclipsed: the bonds overlap and their electrons repel (torsional strain)."
            case .anti, .gauche, .staggered: return "Anti and gauche are staggered: the back bonds sit in between the front bonds."
            default: return "Eclipsed forms have each back bond lined up with a front bond."
            }
        case .empty: return "Drag the groups onto the bonds. Bonds you leave empty are H's."
        case .missing: return "Place every group. Bonds you leave empty are H's."
        case .wrongCarbons:
            return "Looking down the \(bond.0)–\(bond.1) bond, \(bond.0) is the dot in front, with \(groups(front)). \(bond.1) is the circle in back, with \(groups(back))."
        case .made(let t):
            return "That's \(Self.label(t)). " + Self.meaning(target ?? .anti)
        case .notLowest:
            return "It's staggered, but the big groups can get farther apart. Molecules twist to keep big groups away from each other: put the biggest ones anti (180°)."
        case .notHighest:
            return "It's eclipsed, but it can be worse: in the least stable form the biggest groups overlap each other."
        case .right: return ""
        }
    }

    var why: String {
        switch kind {
        case .build(let t): return Self.meaning(t)
        case .name(let a, _):
            let t: Target = a == "Anti" ? .anti : a == "Gauche" ? .gauche : a == "Totally eclipsed" ? .totallyEclipsed : .eclipsed
            if plain && t == .eclipsed { return "A and B overlap: the bonds are lined up (eclipsed)." }
            return Self.meaning(t)
        }
    }

    // MARK: Items

    static func byID(_ id: String) -> NewmanItem? { all.first { $0.id == id } }
    private static let four = ["Anti", "Gauche", "Eclipsed", "Totally eclipsed"]

    private static func b(_ id: String, _ c: String, _ bond: (String, String), _ f: [NPiece], _ k: [NPiece], _ t: Target, _ src: String) -> NewmanItem {
        NewmanItem(id: id, compound: c, bond: bond, front: f, back: k, kind: .build(t), source: src)
    }
    private static func n(_ id: String, _ c: String, _ bond: (String, String), _ s: NewmanState, ecl: Bool, _ a: String, _ src: String,
                          choices: [String] = four, plain: Bool = false) -> NewmanItem {
        NewmanItem(id: id, compound: c, bond: bond, front: [], back: [], kind: .name(answer: a, choices: choices), source: src,
                   shown: s, shownEclipsed: ecl, plain: plain)
    }

    static let all: [NewmanItem] = [
        // Build it
        b("bu-anti", "Butane", ("C2", "C3"), [.methyl], [.methyl], .anti, "Figure 6.8"),
        b("bu-gauche", "Butane", ("C2", "C3"), [.methyl], [.methyl], .gauche, "Figure 6.8"),
        b("bu-ecl", "Butane", ("C2", "C3"), [.methyl], [.methyl], .eclipsed, "Figure 6.8"),
        b("bu-tot", "Butane", ("C2", "C3"), [.methyl], [.methyl], .totallyEclipsed, "Figure 6.8"),
        b("bu-least", "Butane", ("C2", "C3"), [.methyl], [.methyl], .leastStable, "Figure 6.8"),
        b("pe-anti", "Pentane", ("C2", "C3"), [.methyl], [.ethyl], .anti, "6.8–6.9"),
        b("pe-gauche", "Pentane", ("C2", "C3"), [.methyl], [.ethyl], .gauche, "6.8–6.9"),
        b("pe-tot", "Pentane", ("C2", "C3"), [.methyl], [.ethyl], .totallyEclipsed, "6.8–6.9"),
        b("pe-c1c2", "Pentane", ("C1", "C2"), [], [.propyl], .mostStable, "6.11"),
        b("pr-stag", "Propane", ("C1", "C2"), [], [.methyl], .staggered, "6.30 a"),
        b("cl-anti", "1-Chloropropane", ("C1", "C2"), [.chloro], [.methyl], .anti, "6.39"),
        b("cl-gauche", "1-Chloropropane", ("C1", "C2"), [.chloro], [.methyl], .gauche, "6.39"),
        b("mp-most", "2-Methylpropane", ("C1", "C2"), [], [.methyl, .methyl], .mostStable, "6.37"),
        b("mp-least", "2-Methylpropane", ("C1", "C2"), [], [.methyl, .methyl], .leastStable, "6.37"),
        b("dmb-most", "2,2-Dimethylbutane", ("C2", "C3"), [.methyl, .methyl, .methyl], [.methyl], .mostStable, "6.40 c"),
        b("mpe-most", "2-Methylpentane", ("C2", "C3"), [.methyl, .methyl], [.ethyl], .mostStable, "6.41 b"),
        // Name it: Figure 6.8, 6.8–6.9 (pentane) and 6.38
        n("n-bu-anti", "Butane", ("C2", "C3"), [0: .methyl, 3: .methyl], ecl: false, "Anti", "Figure 6.8"),
        n("n-bu-ecl", "Butane", ("C2", "C3"), [1: .methyl, 3: .methyl], ecl: true, "Eclipsed", "Figure 6.8"),
        n("n-bu-gauche", "Butane", ("C2", "C3"), [0: .methyl, 5: .methyl], ecl: false, "Gauche", "Figure 6.8"),
        n("n-bu-tot", "Butane", ("C2", "C3"), [0: .methyl, 3: .methyl], ecl: true, "Totally eclipsed", "Figure 6.8"),
        n("n-pe-a", "Pentane", ("C2", "C3"), [1: .methyl, 4: .ethyl], ecl: false, "Anti", "6.8 a / 6.9"),
        n("n-pe-b", "Pentane", ("C2", "C3"), [0: .methyl, 3: .ethyl], ecl: true, "Totally eclipsed", "6.8 b / 6.9"),
        n("n-pe-c", "Pentane", ("C2", "C3"), [0: .methyl, 4: .ethyl], ecl: false, "Gauche", "6.8 c / 6.9"),
        n("n-pe-d", "Pentane", ("C2", "C3"), [0: .methyl, 5: .ethyl], ecl: true, "Eclipsed", "6.8 d / 6.9"),
        n("n-638a", "", ("", ""), [0: .a, 4: .b], ecl: false, "Gauche", "6.38 a", choices: ["Anti", "Eclipsed", "Gauche"], plain: true),
        n("n-638b", "", ("", ""), [0: .a, 3: .b], ecl: false, "Anti", "6.38 b", choices: ["Anti", "Eclipsed", "Gauche"], plain: true),
        n("n-638c", "", ("", ""), [0: .a, 3: .b], ecl: true, "Eclipsed", "6.38 c", choices: ["Anti", "Eclipsed", "Gauche"], plain: true),
    ]
}

// MARK: Board

enum NewmanLayout {
    static let size = CGSize(width: 340, height: 300)
    static let center = CGPoint(x: 170, y: 150)
    static let r: CGFloat = 46            // the back carbon's circle
    static let reach: CGFloat = 86        // where bonds end
    static let eclipsedReach: CGFloat = 112
    static let eclipsedTurn = 13.0        // eclipsed back bonds sit this many degrees to the side

    static func unit(_ deg: Double) -> CGPoint { let a = deg * .pi / 180; return CGPoint(x: cos(a), y: -sin(a)) }
    static func drawnAngle(_ s: Int, eclipsed: Bool) -> Double {
        NewmanGeo.angle(s, eclipsed: eclipsed) + (eclipsed && !NewmanGeo.isFront(s) ? eclipsedTurn : 0)
    }
    static func start(_ s: Int, eclipsed: Bool) -> CGPoint {
        if NewmanGeo.isFront(s) { return center }
        let u = unit(drawnAngle(s, eclipsed: eclipsed)); return CGPoint(x: center.x + u.x * r, y: center.y + u.y * r)
    }
    static func end(_ s: Int, eclipsed: Bool) -> CGPoint {
        let u = unit(drawnAngle(s, eclipsed: eclipsed))
        let l = eclipsed && !NewmanGeo.isFront(s) ? eclipsedReach : reach
        return CGPoint(x: center.x + u.x * l, y: center.y + u.y * l)
    }
}

struct NewmanBoard: View {
    let eclipsed: Bool?
    let state: NewmanState
    var plain = false
    var pieceColor: Color = .black
    var showSpots = false
    var armed = false
    var hover: Int? = nil
    var tap: (Int) -> Void = { _ in }

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / NewmanLayout.size.width
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in
                    ctx.scaleBy(x: k, y: k)
                    draw(&ctx)
                }
                if showSpots, let e = eclipsed {
                    ForEach(0..<6, id: \.self) { s in
                        let p = NewmanLayout.end(s, eclipsed: e)
                        spot(s, e).position(x: p.x * k, y: p.y * k)
                    }
                }
            }
        }
        .aspectRatio(NewmanLayout.size.width / NewmanLayout.size.height, contentMode: .fit)
        .accessibilityElement(children: .contain)
    }

    private func spotName(_ s: Int, _ e: Bool) -> String {
        let a = NewmanLayout.drawnAngle(s, eclipsed: e).truncatingRemainder(dividingBy: 360)
        let clock = Int(((90 - a) / 30).rounded() + 12) % 12
        return "\(NewmanGeo.isFront(s) ? "front" : "back") bond at \(clock == 0 ? 12 : clock) o'clock"
    }

    private func spot(_ s: Int, _ e: Bool) -> some View {
        let filled = state[s]
        return Button { tap(s) } label: {
            Circle()
                .fill(Color.orange.opacity(hover == s ? 0.35 : armed ? 0.16 : filled == nil ? 0.07 : 0.001))
                .overlay(Circle().stroke(Color.orange.opacity(filled == nil || hover == s ? 0.85 : 0),
                                         style: StrokeStyle(lineWidth: hover == s ? 3 : 1.5, dash: hover == s ? [] : [5, 4])))
                .frame(width: 38, height: 38)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(spotName(s, e)): \(filled?.text ?? "H")")
        .accessibilityHint(armed ? "Places the selected group" : filled != nil ? "Removes the group" : "Select a group first")
    }

    private func line(_ ctx: inout GraphicsContext, _ a: CGPoint, _ b: CGPoint, _ w: CGFloat = 3) {
        var p = Path(); p.move(to: a); p.addLine(to: b)
        ctx.stroke(p, with: .color(.black), style: StrokeStyle(lineWidth: w, lineCap: .round))
    }

    private func draw(_ ctx: inout GraphicsContext) {
        let c = NewmanLayout.center, r = NewmanLayout.r
        ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .color(.black), lineWidth: 3)
        guard let e = eclipsed else {
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 4, y: c.y - 4, width: 8, height: 8)), with: .color(.black))
            return
        }
        // back bonds first, so front bonds sit on top where eclipsed ones nearly touch
        for s in [3, 4, 5, 0, 1, 2] {
            let a = NewmanLayout.start(s, eclipsed: e), b = NewmanLayout.end(s, eclipsed: e)
            line(&ctx, a, b)
            if showSpots && state[s] == nil { continue }
            let p = state[s]
            if p == nil && plain { continue }
            let u = NewmanLayout.unit(NewmanLayout.drawnAngle(s, eclipsed: e))
            let q = CGPoint(x: b.x + u.x * 4, y: b.y + u.y * 4)
            let color: Color = p == nil ? .black : pieceColor
            let t = p?.text ?? "H", lt = p?.leftText ?? "H"
            // a long label (H₃CH₂CH₂C on a left bond) shrinks to stay inside the picture
            let W = NewmanLayout.size.width
            func font(_ text: String, room: CGFloat) -> Font {
                let w = ctx.resolve(Text(text).font(.system(size: 22))).measure(in: CGSize(width: 600, height: 100)).width
                return .system(size: w > room ? max(13, 22 * room / w) : 22)
            }
            if u.x > 0.3 { ctx.draw(Text(t).font(font(t, room: W - q.x - 2)).foregroundStyle(color), at: q, anchor: .leading) }
            else if u.x < -0.3 { ctx.draw(Text(lt).font(font(lt, room: q.x - 2)).foregroundStyle(color), at: q, anchor: .trailing) }
            else {
                // straight up or down: the bonded atom (the first letter, the C of CH₂CH₃) sits on the bond, not the middle of the label
                let half = ctx.resolve(Text(String(t.prefix(1))).font(.system(size: 22))).measure(in: CGSize(width: 200, height: 100)).width / 2
                let at = CGPoint(x: q.x - half, y: q.y)
                ctx.draw(Text(t).font(font(t, room: W - at.x - 2)).foregroundStyle(color), at: at, anchor: u.y < 0 ? .bottomLeading : .topLeading)
            }
        }
    }
}

// MARK: Game

struct NewmanView: View {
    static let setID = "newman"
    static var keys: [String] { NewmanItem.all.map(\.id) }
    static let title = "Newman Projections"
    static let chapterURL = URL(string: "https://organicchemistryguide.com/conformations/")!
    private static let freeKey = "freeRounds.newman"
    private let roundLength = 10
    private let linkLabel = "Review conformations (6.4) in the free textbook"

    private enum Phase: Equatable { case build, wrong(NewmanItem.Verdict), done(Bool), shown, picked(String) }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.newman") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [NewmanItem] = []
    @State private var index = 0
    @State private var state = NewmanState()
    @State private var eclipsed: Bool?
    @State private var selected: NPiece?
    @State private var phase: Phase = .build
    @State private var tries = 0
    @State private var correctCount = 0
    @State private var showPaywall = false
    @State private var dragging: NPiece?
    @State private var dragPoint: CGPoint = .zero
    @State private var hover: Int?
    @State private var boardFrame: CGRect = .zero

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 12) {
                    if round.isEmpty && locked {
                        PlusLockedCard(title: Self.title, things: "conformations", chapterLabel: linkLabel,
                                       chapterURL: Self.chapterURL, freeKey: Self.freeKey) { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "conformations",
                                         isPlus: plus.isPlus, chapterLabel: linkLabel, chapterURL: Self.chapterURL,
                                         next: startRound, paywall: { showPaywall = true }, back: { dismiss() })
                    } else if index < round.count {
                        question(round[index])
                    }
                }
                .padding()
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
                .coordinateSpace(.named("newman"))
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
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "conformations")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
        .sensoryFeedback(.selection, trigger: hover) { _, new in new != nil }
        .sensoryFeedback(trigger: phase) { _, new in
            switch new {
            case .done(let ok): return ok ? .success : nil
            case .wrong(let v): return v == .empty || v == .noSkeleton ? nil : .error
            case .picked(let s): return index < round.count && s == answer(round[index]) ? .success : .error
            default: return nil
            }
        }
    }

    private func answer(_ q: NewmanItem) -> String? { if case .name(let a, _) = q.kind { return a }; return nil }

    private func question(_ q: NewmanItem) -> some View {
        VStack(spacing: 10) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            VStack(spacing: 4) {
                Text(q.prompt).font(.title3.bold()).multilineTextAlignment(.center)
                if !q.compound.isEmpty {
                    Text(q.view).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                } else {
                    Text("Where are A and B to each other?").font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(12)
            .paperCard()

            if q.isBuild { buildPart(q) } else { namePart(q) }
        }
    }

    // MARK: Build it

    @ViewBuilder private func buildPart(_ q: NewmanItem) -> some View {
        let building = phase == .build
        let done: Bool = { if case .done = phase { return true }; return phase == .shown }()
        if building || isWrong {
            HStack(spacing: 8) {
                skeletonButton("Staggered", false)
                skeletonButton("Eclipsed", true)
            }
        }
        board(q, done: done)
        switch phase {
        case .build:
            Text(eclipsed == nil ? "Staggered or eclipsed? Pick one, then drag the groups on. Empty bonds are H's."
                                 : "Drag each group onto a bond. Empty bonds are H's.")
                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            tray(q)
            HStack(spacing: 10) {
                Button { state = [:]; selected = nil } label: {
                    Text("Clear").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.bordered).tint(.orange)
                .disabled(state.isEmpty)
                PlusWideButton(title: "Check") { check(q) }
            }
        case .wrong(let v):
            result(title: v == .empty || v == .noSkeleton ? "Not yet" : "Not quite", ok: false, lines: [q.hint(v)])
            HStack(spacing: 10) {
                Button { phase = .build } label: {
                    Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.bordered).tint(.orange)
                if v != .empty && v != .noSkeleton { PlusWideButton(title: "Show answer") { show(q) } }
            }
            .id("why")
        case .done, .shown:
            result(title: phase == .shown ? "Here's one answer" : tries == 1 ? "Correct!" : "Right on try \(tries)",
                   ok: phase != .shown, lines: [q.why])
            footer(q)
        case .picked: EmptyView()
        }
    }

    private var isWrong: Bool { if case .wrong = phase { return true }; return false }

    private func skeletonButton(_ title: String, _ e: Bool) -> some View {
        Button {
            guard phase == .build else { return }
            if eclipsed != e { eclipsed = e }
        } label: {
            Text(title).font(.subheadline.bold()).foregroundStyle(.black)
                .frame(maxWidth: .infinity, minHeight: 44)
                .paperCard(highlight: eclipsed == e ? .orange : nil)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(eclipsed == e ? [.isSelected] : [])
    }

    private func board(_ q: NewmanItem, done: Bool) -> some View {
        let border: Color? = switch phase {
        case .done, .shown: .green
        case .wrong(let v): v == .empty || v == .noSkeleton ? nil : .red
        default: nil
        }
        let shownState = phase == .shown ? answerState(q) : state
        return NewmanBoard(eclipsed: phase == .shown ? q.wantsEclipsed : eclipsed, state: shownState,
                           pieceColor: phase == .shown ? Color(red: 0.05, green: 0.5, blue: 0.2) : .black,
                           showSpots: phase == .build,
                           armed: dragging != nil || selected != nil,
                           hover: hover,
                           tap: { tapSpot($0, q) })
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("newman")) } action: { boardFrame = $0 }
            .frame(maxWidth: 400)
            .frame(maxWidth: .infinity)
            .paperCard(highlight: border)
    }

    /// The lowest (or highest, or named) placement, for Show answer
    private func answerState(_ q: NewmanItem) -> NewmanState {
        let all = NewmanGeo.placements(q.front, q.back).filter { s in
            NewmanGeo.front.compactMap { s[$0] }.map(\.rawValue).sorted() == q.front.map(\.rawValue).sorted()
        }
        let e = q.wantsEclipsed
        return all.first { q.grade($0, eclipsed: e) == .right } ?? [:]
    }

    private func remaining(_ q: NewmanItem) -> [(NPiece, Int)] {
        var need: [NPiece: Int] = [:]
        for p in q.front + q.back { need[p, default: 0] += 1 }
        for p in state.values { need[p, default: 0] -= 1 }
        return NPiece.allCases.compactMap { p in need[p].map { (p, $0) } }
    }

    private func tray(_ q: NewmanItem) -> some View {
        HStack(spacing: 8) {
            ForEach(remaining(q), id: \.0) { p, left in tile(p, left: left) }
        }
    }

    private func tileFace(_ p: NPiece, left: Int? = nil) -> some View {
        VStack(spacing: 0) {
            Text(p.text).font(.headline).foregroundStyle(.black)
            Text(left.map { "\(p.name) · \($0) left" } ?? p.name).font(.caption).foregroundStyle(.secondary)
        }
        .lineLimit(1).minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, minHeight: 46)
        .padding(.horizontal, 2)
    }

    private func tile(_ p: NPiece, left: Int) -> some View {
        let usable = left > 0 && eclipsed != nil
        return tileFace(p, left: left)
            .paperCard(highlight: selected == p ? .orange : nil)
            .opacity(dragging == p ? 0.4 : usable ? 1 : 0.4)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("newman"))
                .onChanged { v in
                    guard phase == .build, usable else { return }
                    if dragging == nil && hypot(v.translation.width, v.translation.height) > 8 { dragging = p; selected = nil }
                    if dragging != nil { dragPoint = v.location; hover = nearestSpot(to: v.location) }
                }
                .onEnded { _ in
                    if dragging != nil {
                        if let h = hover { place(p, h) }
                    } else if phase == .build && usable {
                        selected = selected == p ? nil : p
                    }
                    dragging = nil
                    hover = nil
                })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(p.text), \(p.name), \(left) left")
            .accessibilityAddTraits(selected == p ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { if usable { selected = selected == p ? nil : p } }
    }

    @ViewBuilder private var ghost: some View {
        if let d = dragging {
            tileFace(d)
                .frame(width: 110)
                .paperCard(highlight: .orange)
                .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
                .scaleEffect(1.1)
                .position(x: dragPoint.x, y: dragPoint.y - 44)
                .allowsHitTesting(false)
        }
    }

    private func screenPoint(_ s: Int) -> CGPoint {
        let k = boardFrame.width / NewmanLayout.size.width, p = NewmanLayout.end(s, eclipsed: eclipsed ?? false)
        return CGPoint(x: boardFrame.minX + p.x * k, y: boardFrame.minY + p.y * k)
    }

    private func nearestSpot(to point: CGPoint) -> Int? {
        guard eclipsed != nil else { return nil }
        let aim = CGPoint(x: point.x, y: point.y - 44)
        return (0..<6).map { ($0, hypot(screenPoint($0).x - aim.x, screenPoint($0).y - aim.y)) }
            .filter { $0.1 < 36 }.min { $0.1 < $1.1 }?.0
    }

    private func place(_ p: NPiece, _ s: Int) {
        guard phase == .build else { return }
        state[s] = p
        selected = nil
    }

    private func tapSpot(_ s: Int, _ q: NewmanItem) {
        guard phase == .build else { return }
        if let p = selected, remaining(q).first(where: { $0.0 == p })?.1 ?? 0 > 0 || state[s] == p { place(p, s) }
        else if state[s] != nil { state[s] = nil }
    }

    // MARK: Name it

    @ViewBuilder private func namePart(_ q: NewmanItem) -> some View {
        NewmanBoard(eclipsed: q.shownEclipsed, state: q.shown, plain: q.plain)
            .frame(maxWidth: 340)
            .frame(maxWidth: .infinity)
            .paperCard(highlight: { if case .picked(let s) = phase { return s == answer(q) ? .green : .red }; return nil }())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(nameLabel(q))
        if case .name(let a, let choices) = q.kind {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(choices, id: \.self) { choice($0, a, q) }
            }
            if case .picked(let s) = phase {
                result(title: s == a ? "Correct!" : "It's \(a.lowercased())", ok: s == a, lines: [q.why])
                footer(q)
            }
        }
    }

    private func nameLabel(_ q: NewmanItem) -> String {
        let e = q.shownEclipsed
        let parts = q.shown.sorted { $0.key < $1.key }.map { s, p -> String in
            let a = NewmanLayout.drawnAngle(s, eclipsed: e).truncatingRemainder(dividingBy: 360)
            let clock = Int(((90 - a) / 30).rounded() + 12) % 12
            return "\(p.text) on the \(NewmanGeo.isFront(s) ? "front" : "back") carbon at \(clock == 0 ? 12 : clock) o'clock"
        }
        return "Newman projection, \(e ? "eclipsed" : "staggered"): " + parts.joined(separator: "; ")
    }

    private func choice(_ k: String, _ a: String, _ q: NewmanItem) -> some View {
        var color: Color? = nil
        if case .picked(let s) = phase { color = k == a ? .green : k == s ? .red : nil }
        return Button { pick(k, q) } label: {
            Text(k).font(.subheadline.bold()).foregroundStyle(.black)
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 50)
                .paperCard(highlight: color)
        }
        .buttonStyle(.plain)
    }

    private func pick(_ k: String, _ q: NewmanItem) {
        guard phase == .build else { return }
        phase = .picked(k)
        finish(q, right: k == answer(q))
    }

    // MARK: Shared

    private func footer(_ q: NewmanItem) -> some View {
        VStack(spacing: 10) {
            Text("Book: \(q.source)").font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .trailing)
            PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
        }
        .id("why")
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

    private func check(_ q: NewmanItem) {
        let v = q.grade(state, eclipsed: eclipsed)
        if v == .noSkeleton || v == .empty { phase = .wrong(v); return }
        tries += 1
        selected = nil
        if v == .right {
            phase = .done(true)
            finish(q, right: tries == 1)
        } else {
            phase = .wrong(v)
        }
    }

    private func show(_ q: NewmanItem) {
        phase = .shown
        finish(q, right: false)
    }

    private func finish(_ q: NewmanItem, right: Bool) {
        if right { correctCount += 1 }
        mastery.record(q.id, setID: Self.setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(NewmanItem.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem bu-anti puts it first
        if let first = debugFirstItems().lazy.compactMap(NewmanItem.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        state = [:]
        eclipsed = nil
        selected = nil
        tries = 0
        phase = .build
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}
