//
//  AromaticBuildView.swift
//  Organic Games
//
//  Organic Games Plus: Build the Product: Aromatics (Ch. 21). Replaces Benzene Roadmap's multiple choice.
//  The book's 21.20 roadmap one arrow at a time, plus the 21.14 Birch examples (anisole, benzoic acid).
//  The app draws the ring (group at the top, open spots ortho, meta and para). The student drops a group on the
//  ring, drops a new group on top of the old one (Clemmensen, nitro reduction, diazotization, Sandmeyer), changes
//  the ring (aromatic, or a 1,4-diene with its C=C's vertical or slanted), or taps No reaction.
//  Hints: which group the reagents add, o,p vs meta director, Friedel–Crafts on a deactivated ring, change the
//  group vs add one, and for Birch where the H's add (away from a donor, onto a withdrawer's carbon).
//  Design approved by Dr. Wallace 2026-12-04.
//

import SwiftUI

// MARK: Model

enum ARRing: String, CaseIterable {
    case aromatic, vertical, slanted

    var caption: String {
        switch self {
        case .aromatic: return "aromatic"
        case .vertical: return "vertical C=C"
        case .slanted: return "slanted C=C"
        }
    }
    var spoken: String {
        switch self {
        case .aromatic: return "ring stays aromatic"
        case .vertical: return "1,4-diene, double bonds on the vertical sides"
        case .slanted: return "1,4-diene, slanted double bonds, one at the top carbon"
        }
    }
    /// Ring edges with a double bond (edge k joins vertex k and k + 1; vertex 0 is the top)
    var doubleEdges: [Int] {
        switch self {
        case .aromatic: return [0, 2, 4]
        case .vertical: return [1, 4]
        case .slanted: return [0, 3]
        }
    }
}

enum ARSlot: Int, CaseIterable {
    case top, o1, m1, para, m2, o2

    var spoken: String {
        switch self {
        case .top: return "top carbon"
        case .o1: return "ortho, right"
        case .m1: return "meta, right"
        case .para: return "para"
        case .m2: return "meta, left"
        case .o2: return "ortho, left"
        }
    }
    var ring: [ARSlot] { [] }
}

enum ARPiece: String, CaseIterable, Identifiable {
    case br = "Br", cl = "Cl", i = "I", f = "F", oh = "OH"
    case no2 = "NO₂", nh2 = "NH₂", n2 = "N₂⁺", cn = "CN", so3h = "SO₃H"
    case et = "CH₂CH₃", ac = "COCH₃", cho = "CHO", h = "H"
    case och3 = "OCH₃", co2h = "CO₂H"      // only on a starting ring (anisole, benzoic acid)

    var id: String { rawValue }
    static let rows: [[ARPiece]] = [[.br, .cl, .i, .f, .oh], [.no2, .nh2, .n2, .cn, .so3h], [.et, .ac, .cho, .h]]

    /// Written from the other end, for the left side of the ring
    var leftLabel: String {
        switch self {
        case .oh: return "HO"
        case .no2: return "O₂N"
        case .nh2: return "H₂N"
        case .n2: return "⁺N₂"
        case .cn: return "NC"
        case .so3h: return "HO₃S"
        case .et: return "H₃CH₂C"
        case .ac: return "H₃COC"
        case .cho: return "OHC"
        case .och3: return "H₃CO"
        case .co2h: return "HO₂C"
        default: return rawValue
        }
    }
    var spoken: String {
        switch self {
        case .br: return "bromine"
        case .cl: return "chlorine"
        case .i: return "iodine"
        case .f: return "fluorine"
        case .oh: return "O H"
        case .no2: return "N O 2, nitro"
        case .nh2: return "N H 2, amino"
        case .n2: return "N 2 plus, diazonium"
        case .cn: return "C N, nitrile"
        case .so3h: return "S O 3 H, sulfonic acid"
        case .et: return "ethyl"
        case .ac: return "C O C H 3, acetyl"
        case .cho: return "C H O, aldehyde"
        case .h: return "H"
        case .och3: return "O C H 3, methoxy"
        case .co2h: return "C O 2 H, carboxylic acid"
        }
    }
}

struct ARState: Equatable {
    var ring: ARRing = .aromatic
    var pieces: [ARSlot: ARPiece] = [:]

    /// H counts as an empty spot
    var groups: [ARSlot: ARPiece] { pieces.filter { $0.value != .h } }
}

struct ARQuestion: Identifiable {
    enum Answer {
        case anywhere(ARPiece)              // benzene: the group goes on any carbon
        case replaceTop(ARPiece?)           // the group that's there becomes this one (nil: H)
        case place(ARPiece, meta: Bool)     // a new group, meta or ortho/para to the one at the top
        case noReaction
        case birch(ARRing?)                 // nil: benzene, either diene
    }
    enum Verdict { case right, unchanged, reacts, noReaction, ringShould, ringShouldNot, birchFlip, wrongGroup, wrongSpot, changeTop, keepTop, tooMany }

    let id: String
    let top: ARPiece?           // the starting ring's group (nil: benzene)
    let startName: String
    let reagents: String
    let spoken: String
    let answer: Answer
    let productImage: String?
    let productName: String
    let note: String
    let family: String
    var hints: [Verdict: String] = [:]

    var start: ARState { ARState(pieces: top.map { [.top: $0] } ?? [:]) }

    var shown: ARState {
        switch answer {
        case .anywhere(let p): return ARState(pieces: [.top: p])
        case .replaceTop(let p): return ARState(pieces: p.map { [.top: $0] } ?? [:])
        case .place(let p, let meta): var s = start; s.pieces[meta ? .m1 : .para] = p; return s
        case .noReaction: return start
        case .birch(let ring): var s = start; s.ring = ring ?? .vertical; return s
        }
    }
    var isNoReaction: Bool { if case .noReaction = answer { return true } else { return false } }

    func grade(_ s: ARState, none: Bool = false) -> Verdict {
        if none { return isNoReaction ? .right : .reacts }
        if s.groups == start.groups && s.ring == start.ring { return .unchanged }
        if isNoReaction { return .noReaction }
        let ring = s.groups.filter { $0.key != .top }
        let topNow = s.groups[.top]
        if case .birch(let want) = answer {
            if s.ring == .aromatic { return .ringShould }
            if s.groups != start.groups { return .wrongGroup }
            return want == nil || s.ring == want ? .right : .birchFlip
        }
        if s.ring != .aromatic { return .ringShouldNot }
        switch answer {
        case .anywhere(let p):
            let all = Array(s.groups.values)
            if all.count > 1 { return .tooMany }
            return all == [p] ? .right : .wrongGroup
        case .replaceTop(let p):
            if topNow == top && !ring.isEmpty { return .changeTop }
            if topNow == p { return ring.isEmpty ? .right : .tooMany }
            return .wrongGroup
        case .place(let p, let meta):
            if topNow != top { return .keepTop }
            if ring.values.contains(where: { $0 != p }) { return .wrongGroup }
            let allowed: Set<ARSlot> = meta ? [.m1, .m2] : [.o1, .o2, .para]
            return Set(ring.keys).isSubset(of: allowed) ? .right : .wrongSpot
        default:
            return .wrongGroup
        }
    }

    func hint(_ v: Verdict) -> String {
        if let own = hints[v] { return own }
        let name = top?.rawValue ?? "group"
        switch v {
        case .unchanged: return "That's still the starting material. Place a group, change the ring, or tap No reaction."
        case .reacts: return "This one does react. What do the reagents do to the ring?"
        case .noReaction: return "Nothing happens here."
        case .ringShould: return "Na, NH₃ doesn't put a group on the ring. It reduces the ring itself: pick a diene."
        case .ringShouldNot: return "The ring stays aromatic here. Only the Birch reduction (Na, NH₃) changes the ring."
        case .birchFlip:
            return top == .och3
                ? "OCH₃ donates electrons, and the carbanions avoid it. The H's add away from it, so OCH₃ stays on a double bond: slanted."
                : "\(name) withdraws electrons and holds the carbanion, so an H adds to its own carbon: the C=C's are on the sides, vertical."
        case .wrongGroup: return "Look at the reagents again. Which group do they put on the ring?"
        case .wrongSpot:
            if case .place(_, let meta) = answer {
                return meta ? "Right group, wrong spot. \(name) is a meta director." : "Right group, wrong spot. \(name) is an ortho, para director."
            }
            return "Right group, wrong spot."
        case .changeTop: return "These reagents change the group that's already there. Drop the new group on top of it."
        case .keepTop: return "The \(name) stays. The new group goes on the ring."
        case .tooMany: return "Only one group adds here."
        case .right: return ""
        }
    }

    static func byID(_ id: String) -> ARQuestion? { all.first { $0.id == id } }

    private static func why(_ letter: String) -> String { RoadmapQuestion.byID("21.20\(letter)")?.why ?? "" }
    private static func eas(_ l: String, _ reagents: String, _ spoken: String, _ p: ARPiece, _ image: String, _ name: String,
                            hint: String) -> ARQuestion {
        ARQuestion(id: "ar-\(l)", top: nil, startName: "benzene", reagents: reagents, spoken: spoken, answer: .anywhere(p),
                   productImage: image, productName: name, note: why(l), family: "eas", hints: [.wrongGroup: hint])
    }
    private static func sandmeyer(_ l: String, _ reagent: String, _ spoken: String, _ p: ARPiece?, _ image: String, _ name: String) -> ARQuestion {
        ARQuestion(id: "ar-\(l)", top: .n2, startName: "diazonium salt", reagents: reagent, spoken: spoken, answer: .replaceTop(p),
                   productImage: image, productName: name, note: why(l), family: "sandmeyer",
                   hints: [.wrongGroup: "N₂ is a great leaving group. Which group does \(reagent) put in its place?"])
    }

    static let all: [ARQuestion] = [
        eas("A", "Br₂, FeBr₃", "B r 2, F e B r 3", .br, "arom-bromo", "bromobenzene", hint: "FeBr₃ makes Br₂ attack the ring. Which group goes on?"),
        eas("B", "Cl₂, AlCl₃", "C l 2, A l C l 3", .cl, "arom-chloro", "chlorobenzene", hint: "AlCl₃ makes Cl₂ attack the ring. Which group goes on?"),
        eas("C", "HNO₃, H₂SO₄", "H N O 3, H 2 S O 4", .no2, "arom-nitro", "nitrobenzene", hint: "Nitric and sulfuric acid make NO₂⁺. Which group goes on?"),
        eas("D", "SO₃, H₂SO₄", "S O 3, H 2 S O 4", .so3h, "arom-sulfonic", "benzenesulfonic acid", hint: "Fuming sulfuric acid adds SO₃. Which group goes on?"),
        eas("E", "CH₃CH₂Cl, AlCl₃", "C H 3 C H 2 C l, A l C l 3", .et, "arom-ethyl", "ethylbenzene", hint: "A Friedel–Crafts alkylation: the alkyl group of the alkyl chloride goes on."),
        eas("F", "CH₃COCl, AlCl₃", "C H 3 C O C l, A l C l 3", .ac, "arom-acetophenone", "acetophenone", hint: "A Friedel–Crafts acylation: the acyl group of the acid chloride goes on."),
        eas("G", "CO, HCl, AlCl₃, CuCl", "C O, H C l, A l C l 3, C u C l", .cho, "arom-benzaldehyde", "benzaldehyde", hint: "The Gattermann–Koch reaction: CO and HCl act like H–C(=O)–Cl."),
        ARQuestion(id: "ar-H", top: .ac, startName: "acetophenone", reagents: "Zn(Hg), HCl", spoken: "Z n, H g, H C l", answer: .replaceTop(.et),
                   productImage: "arom-ethyl", productName: "ethylbenzene", note: why("H"), family: "change",
                   hints: [.wrongGroup: "The Clemmensen reduction turns the C=O into CH₂. What does COCH₃ become?"]),
        ARQuestion(id: "ar-I", top: .no2, startName: "nitrobenzene", reagents: "1) Fe, HCl\n2) OH⁻", spoken: "1, F e, H C l. 2, O H minus",
                   answer: .replaceTop(.nh2), productImage: "arom-aniline", productName: "aniline", note: why("I"), family: "change",
                   hints: [.wrongGroup: "Fe and HCl reduce the nitro group. What does NO₂ become?"]),
        ARQuestion(id: "ar-J", top: .nh2, startName: "aniline", reagents: "NaNO₂, HCl", spoken: "N a N O 2, H C l", answer: .replaceTop(.n2),
                   productImage: "arom-diazonium", productName: "diazonium salt", note: why("J"), family: "change",
                   hints: [.wrongGroup: "Nitrous acid turns an aromatic NH₂ into a diazonium salt."]),
        sandmeyer("N", "CuBr", "C u B r", .br, "arom-arbr", "bromobenzene"),
        sandmeyer("O", "CuCl", "C u C l", .cl, "arom-arcl", "chlorobenzene"),
        sandmeyer("S", "CuCN", "C u C N", .cn, "arom-arcn", "benzonitrile"),
        sandmeyer("P", "HBF₄", "H B F 4", .f, "arom-arf", "fluorobenzene"),
        sandmeyer("Q", "KI", "K I", .i, "arom-ari", "iodobenzene"),
        sandmeyer("R", "H₃O⁺", "H 3 O plus", .oh, "arom-aroh", "phenol"),
        sandmeyer("T", "H₃PO₂", "H 3 P O 2", nil, "arom-benzene2", "benzene"),
        ARQuestion(id: "ar-K", top: .et, startName: "ethylbenzene", reagents: "HNO₃, H₂SO₄", spoken: "H N O 3, H 2 S O 4",
                   answer: .place(.no2, meta: false), productImage: nil, productName: "ortho and para nitro",
                   note: (RoadmapQuestion.byID("21.20K")?.why ?? "") + " Ortho and para both form, so either spot counts.", family: "director"),
        ARQuestion(id: "ar-L", top: .ac, startName: "acetophenone", reagents: "Cl₂, AlCl₃", spoken: "C l 2, A l C l 3",
                   answer: .place(.cl, meta: true), productImage: nil, productName: "meta chloro",
                   note: RoadmapQuestion.byID("21.20L")?.why ?? "", family: "director"),
        ARQuestion(id: "ar-M", top: .cho, startName: "benzaldehyde", reagents: "CH₃CH₂Cl, AlCl₃", spoken: "C H 3 C H 2 C l, A l C l 3",
                   answer: .noReaction, productImage: nil, productName: "no reaction",
                   note: RoadmapQuestion.byID("21.20M")?.why ?? "", family: "director",
                   hints: [.noReaction: "Friedel–Crafts reactions fail on a ring with a meta deactivator like CHO."]),
        ARQuestion(id: "ar-U", top: .cl, startName: "chlorobenzene", reagents: "HNO₃, H₂SO₄", spoken: "H N O 3, H 2 S O 4",
                   answer: .place(.no2, meta: false), productImage: nil, productName: "ortho and para nitro",
                   note: (RoadmapQuestion.byID("21.20U")?.why ?? "") + " Ortho and para both form, so either spot counts.", family: "director",
                   hints: [.wrongSpot: "Right group, wrong spot. Cl deactivates the ring, but it's still an ortho, para director."]),
        ARQuestion(id: "ar-V", top: nil, startName: "benzene", reagents: "Na, NH₃, CH₃OH", spoken: "N a, N H 3, C H 3 O H",
                   answer: .birch(nil), productImage: "arom-diene", productName: "cyclohexa-1,4-diene", note: why("V"), family: "birch"),
        ARQuestion(id: "ar-W", top: .och3, startName: "anisole", reagents: "Na, NH₃, CH₃OH", spoken: "N a, N H 3, C H 3 O H",
                   answer: .birch(.slanted), productImage: "arom-birch-anisole", productName: "Birch product",
                   note: "Carbanions avoid an electron donor, so the two H's add away from OCH₃. OCH₃ stays on a double bond.", family: "birch"),
        ARQuestion(id: "ar-X", top: .co2h, startName: "benzoic acid", reagents: "Na, NH₃, CH₃OH", spoken: "N a, N H 3, C H 3 O H",
                   answer: .birch(.vertical), productImage: "arom-birch-benzoic", productName: "Birch product",
                   note: "An electron-withdrawing group holds the carbanion, so an H adds to the carbon with CO₂H and another across the ring.", family: "birch"),
    ]

    /// Shuffles a round so the same family never comes twice in a row (when that's possible)
    static func spread(_ items: [ARQuestion]) -> [ARQuestion] {
        var left = items.shuffled(), out: [ARQuestion] = []
        while !left.isEmpty {
            let last = out.last?.family
            let counts = Dictionary(grouping: left, by: \.family).mapValues(\.count)
            let pick = left.indices.filter { left[$0].family != last }
                .max { counts[left[$0].family]! < counts[left[$1].family]! } ?? left.startIndex
            out.append(left.remove(at: pick))
        }
        return out
    }
}

// MARK: Drawing

enum ARLayout {
    static let size = CGSize(width: 400, height: 360)
    static let center = CGPoint(x: 200, y: 186)
    static let r: CGFloat = 70

    static func unit(_ k: Int) -> CGPoint {
        let a = (-90 + 60 * Double(k)) * .pi / 180
        return CGPoint(x: cos(a), y: sin(a))
    }
    static func vertex(_ k: Int) -> CGPoint { let u = unit(k); return CGPoint(x: center.x + u.x * r, y: center.y + u.y * r) }
    static func out(_ k: Int, _ d: CGFloat) -> CGPoint { let u = unit(k); return CGPoint(x: center.x + u.x * (r + d), y: center.y + u.y * (r + d)) }
    static func spot(_ s: ARSlot) -> CGPoint { out(s.rawValue, 58) }
}

struct AromaticBoard: View {
    let state: ARState
    var pieceColor: Color = .black
    var fixedTop: ARPiece? = nil        // the starting group, drawn in black until it changes
    var showSpots = true
    var armed: ARPiece? = nil
    var hover: ARSlot? = nil
    var tap: (ARSlot) -> Void = { _ in }

    private let ink = Color.black
    private let font: CGFloat = 28

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / ARLayout.size.width
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in
                    ctx.scaleBy(x: k, y: k)
                    draw(&ctx)
                }
                if showSpots {
                    ForEach(ARSlot.allCases, id: \.self) { slot in
                        let p = ARLayout.spot(slot)
                        spotView(slot).position(x: p.x * k, y: p.y * k)
                    }
                }
            }
        }
        .aspectRatio(ARLayout.size.width / ARLayout.size.height, contentMode: .fit)
        .accessibilityElement(children: .contain)
    }

    private func spotView(_ slot: ARSlot) -> some View {
        let filled = state.pieces[slot]
        return Button { tap(slot) } label: {
            Circle()
                .fill(Color.orange.opacity(hover == slot ? 0.35 : armed != nil ? 0.16 : filled == nil ? 0.07 : 0.001))
                .overlay(Circle().stroke(Color.orange.opacity(filled == nil || hover == slot ? 0.85 : 0),
                                         style: StrokeStyle(lineWidth: hover == slot ? 3 : 1.5, dash: hover == slot ? [] : [5, 4])))
                .frame(width: 44, height: 44)
                .contentShape(Circle().inset(by: -6))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(slot.spoken): \(filled?.spoken ?? "empty")")
        .accessibilityHint(armed != nil ? "Places the selected piece" : filled != nil ? "Removes the piece" : "Select a piece first")
    }

    private func line(_ ctx: inout GraphicsContext, _ a: CGPoint, _ b: CGPoint, _ color: Color? = nil) {
        var p = Path(); p.move(to: a); p.addLine(to: b)
        ctx.stroke(p, with: .color(color ?? ink), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
    }

    private func draw(_ ctx: inout GraphicsContext) {
        let c = ARLayout.center
        for e in 0..<6 {
            let a = ARLayout.vertex(e), b = ARLayout.vertex((e + 1) % 6)
            line(&ctx, a, b)
            if state.ring.doubleEdges.contains(e) {   // the inner line of a double bond, pulled in and shortened
                func inner(_ p: CGPoint, _ q: CGPoint) -> CGPoint {
                    let t: CGFloat = 0.16, pull: CGFloat = 0.8
                    let x = p.x + (q.x - p.x) * t, y = p.y + (q.y - p.y) * t
                    return CGPoint(x: c.x + (x - c.x) * pull, y: c.y + (y - c.y) * pull)
                }
                line(&ctx, inner(a, b), inner(b, a))
            }
        }
        for slot in ARSlot.allCases {
            guard let p = state.pieces[slot] else { continue }
            let k = slot.rawValue
            let color = slot == .top && p == fixedTop ? ink : pieceColor
            line(&ctx, ARLayout.vertex(k), ARLayout.out(k, 30), color)
            let end = ARLayout.out(k, 36)
            let label = Text(k >= 4 ? p.leftLabel : p.rawValue).font(.system(size: font)).foregroundStyle(color)
            switch k {
            case 1, 2: ctx.draw(label, at: CGPoint(x: end.x - 2, y: end.y + (k == 1 ? -8 : 8)), anchor: .leading)
            case 4, 5: ctx.draw(label, at: CGPoint(x: end.x + 2, y: end.y + (k == 5 ? -8 : 8)), anchor: .trailing)
            default:   // top and bottom: the bonded atom (C of CH₂CH₃, CHO) sits on the bond, the rest runs to the right
                let atom = p.rawValue.prefix(1) + p.rawValue.dropFirst().prefix { $0.isLowercase }
                let w = ctx.resolve(Text(String(atom)).font(.system(size: font))).measure(in: CGSize(width: 400, height: 100)).width
                let x = end.x - w / 2
                if k == 0 { ctx.draw(label, at: CGPoint(x: x, y: end.y - 4), anchor: .bottomLeading) }
                else { ctx.draw(label, at: CGPoint(x: x, y: end.y + 4), anchor: .topLeading) }
            }
        }
    }
}

/// A small ring for the ring picker
struct RingIcon: View {
    let ring: ARRing
    let color: Color
    var body: some View {
        Canvas { ctx, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2), r = min(size.width, size.height) / 2 - 2
            func v(_ k: Int) -> CGPoint { let a = (-90 + 60 * Double(k)) * .pi / 180; return CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r) }
            for e in 0..<6 {
                var p = Path(); p.move(to: v(e)); p.addLine(to: v((e + 1) % 6))
                ctx.stroke(p, with: .color(color), lineWidth: 1.6)
                if ring.doubleEdges.contains(e) {
                    let a = v(e), b = v((e + 1) % 6)
                    func inner(_ p: CGPoint, _ q: CGPoint) -> CGPoint {
                        let x = p.x + (q.x - p.x) * 0.2, y = p.y + (q.y - p.y) * 0.2
                        return CGPoint(x: c.x + (x - c.x) * 0.72, y: c.y + (y - c.y) * 0.72)
                    }
                    var q = Path(); q.move(to: inner(a, b)); q.addLine(to: inner(b, a))
                    ctx.stroke(q, with: .color(color), lineWidth: 1.6)
                }
            }
            var g = Path(); g.move(to: v(0)); g.addLine(to: CGPoint(x: c.x, y: 0))   // the group's bond at the top
            ctx.stroke(g, with: .color(color.opacity(0.5)), lineWidth: 1.6)
        }
        .frame(width: 30, height: 30)
    }
}

// MARK: Game

struct AromaticBuildView: View {
    static let setID = "build-aromatic"
    static var keys: [String] { ARQuestion.all.map(\.id) }
    static let chapterURL = URL(string: "https://organicchemistryguide.com/aromatic-reaction-summary/")!
    private static let freeKey = "freeRounds.build-aromatic"
    private let roundLength = 10
    private let linkLabel = "Review the Ch. 21 summary in the free textbook"

    private enum Phase: Equatable { case build, wrong(ARQuestion.Verdict), right, shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.build-aromatic") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [ARQuestion] = []
    @State private var index = 0
    @State private var state = ARState()
    @State private var selected: ARPiece?
    @State private var phase: Phase = .build
    @State private var tries = 0
    @State private var correctCount = 0
    @State private var showPaywall = false
    @State private var dragging: ARPiece?
    @State private var dragPoint: CGPoint = .zero
    @State private var hover: ARSlot?
    @State private var boardFrame: CGRect = .zero

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 12) {
                    if round.isEmpty && locked {
                        PlusLockedCard(title: "Build the Product: Aromatics", things: "reactions", chapterLabel: linkLabel,
                                       chapterURL: Self.chapterURL, freeKey: Self.freeKey) { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "reactions",
                                         isPlus: plus.isPlus, chapterLabel: linkLabel, chapterURL: Self.chapterURL,
                                         next: startRound, paywall: { showPaywall = true }, back: { dismiss() })
                    } else if index < round.count {
                        question(round[index])
                    }
                }
                .padding()
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
                .coordinateSpace(.named("aromatic"))
                .overlay(alignment: .topLeading) { ghost }
            }
            .onChange(of: phase) { _, new in
                if new != .build { withAnimation { proxy.scrollTo("why", anchor: .bottom) } }
            }
        }
        .scrollDisabled(dragging != nil)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Build the Product")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "reactions")) } }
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

    // MARK: Question

    private func question(_ q: ARQuestion) -> some View {
        VStack(spacing: 10) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            HStack(spacing: 8) {
                VStack(spacing: 2) {
                    AromaticBoard(state: q.start, fixedTop: q.top, showSpots: false).frame(width: 96)
                    Text(q.startName).font(.caption).foregroundStyle(.red).lineLimit(1).minimumScaleFactor(0.7)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Starting material: \(q.startName)")
                ReagentArrow(reagentsImage: nil, label: q.spoken, reagentsText: q.reagents)
                    .accessibilityElement(children: .ignore).accessibilityLabel("Reagents: \(q.spoken)")
                Text("?").font(.largeTitle.bold()).foregroundStyle(.orange).frame(minWidth: 36)
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .paperCard()

            if phase == .build {
                ringPicker
            }

            board(q)

            switch phase {
            case .build:
                tray
                HStack(spacing: 10) {
                    Button { state = q.start; selected = nil } label: {
                        Text("Start over").font(.headline).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    .disabled(state == q.start)
                    Button { check(q, none: true) } label: {
                        Text("No reaction").font(.headline).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    PlusWideButton(title: "Check") { check(q) }
                }
            case .wrong(let verdict):
                result(title: "Not quite", ok: false, lines: [q.hint(verdict)], product: nil)
                HStack(spacing: 10) {
                    Button { phase = .build } label: {
                        Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    PlusWideButton(title: "Show answer") { phase = .shown }
                }
                .id("why")
            case .right, .shown:
                let title = phase == .shown ? q.productName.prefix(1).uppercased() + q.productName.dropFirst()
                    : tries == 1 ? "Correct!" : "Correct on try \(tries)"
                result(title: title, ok: phase == .right, lines: [q.note], product: q)
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    private var ringPicker: some View {
        HStack(spacing: 8) {
            ForEach(ARRing.allCases, id: \.self) { r in
                Button {
                    state.ring = r
                    selected = nil
                } label: {
                    VStack(spacing: 2) {
                        RingIcon(ring: r, color: state.ring == r ? .white : .black)
                        Text(r.caption).font(.caption2).lineLimit(1).minimumScaleFactor(0.6)
                            .foregroundStyle(state.ring == r ? .white.opacity(0.9) : .secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 12).fill(state.ring == r ? Color.orange : .white))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(state.ring == r ? Color.orange : .black.opacity(0.12)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(r.spoken)
                .accessibilityAddTraits(state.ring == r ? .isSelected : [])
            }
        }
    }

    private func board(_ q: ARQuestion) -> some View {
        let showing = phase == .shown || (phase == .right && q.isNoReaction)
        let border: Color? = switch phase {
        case .right, .shown: .green
        case .wrong: .red
        case .build: nil
        }
        return AromaticBoard(state: showing ? q.shown : state,
                             pieceColor: showing ? Color(red: 0.05, green: 0.5, blue: 0.2) : .black,
                             fixedTop: q.top,
                             showSpots: phase == .build,
                             armed: dragging ?? selected,
                             hover: hover,
                             tap: { tapSpot($0) })
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("aromatic")) } action: { boardFrame = $0 }
            .frame(maxWidth: 230)
            .frame(maxWidth: .infinity)
            .paperCard(highlight: border)
            .overlay(alignment: .bottomLeading) {
                if showing { Text("Answer").font(.caption.bold()).foregroundStyle(.green).padding(10) }
            }
    }

    private var tray: some View {
        VStack(spacing: 8) {
            ForEach(Array(ARPiece.rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 8) { ForEach(row) { tile($0) } }
            }
        }
    }

    private func tileFace(_ p: ARPiece) -> some View {
        Text(p.rawValue).font(.headline).foregroundStyle(.black)
            .lineLimit(1).minimumScaleFactor(0.5)
            .frame(maxWidth: .infinity, minHeight: 38)
            .padding(.horizontal, 2)
    }

    private func tile(_ p: ARPiece) -> some View {
        tileFace(p)
            .paperCard(highlight: selected == p ? .orange : nil)
            .opacity(dragging == p ? 0.4 : 1)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("aromatic"))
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
            .accessibilityLabel(p.spoken)
            .accessibilityAddTraits(selected == p ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { selected = selected == p ? nil : p }
    }

    @ViewBuilder private var ghost: some View {
        if let d = dragging {
            tileFace(d)
                .frame(width: 84)
                .paperCard(highlight: .orange)
                .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
                .scaleEffect(1.1)
                .position(x: dragPoint.x, y: dragPoint.y - 44)
                .allowsHitTesting(false)
        }
    }

    private func result(title: String, ok: Bool, lines: [String], product: ARQuestion?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: ok ? "checkmark.circle.fill" : phase == .shown ? "info.circle.fill" : "xmark.circle.fill")
                .font(.headline).foregroundStyle(ok ? .green : phase == .shown ? .orange : .red)
            ForEach(lines, id: \.self) { Text($0).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
            if let product, let image = product.productImage {
                HStack(spacing: 10) {
                    Text("In the book:").font(.caption).foregroundStyle(.secondary)
                    StructureImage(name: image, label: product.productName).frame(maxHeight: 110).paperCard()
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
    }

    // MARK: Placing

    private func screenPoint(_ slot: ARSlot) -> CGPoint {
        let k = boardFrame.width / ARLayout.size.width, p = ARLayout.spot(slot)
        return CGPoint(x: boardFrame.minX + p.x * k, y: boardFrame.minY + p.y * k)
    }

    private func nearestSpot(to point: CGPoint) -> ARSlot? {
        let aim = CGPoint(x: point.x, y: point.y - 44)   // the piece is drawn above the finger
        return ARSlot.allCases
            .map { ($0, hypot(screenPoint($0).x - aim.x, screenPoint($0).y - aim.y)) }
            .filter { $0.1 < 50 }
            .min { $0.1 < $1.1 }?.0
    }

    private func place(_ piece: ARPiece, _ slot: ARSlot) {
        guard phase == .build else { return }
        state.pieces[slot] = piece
        selected = nil
    }

    private func tapSpot(_ slot: ARSlot) {
        guard phase == .build else { return }
        if let s = selected { place(s, slot) }
        else if state.pieces[slot] != nil { state.pieces[slot] = nil }
    }

    // MARK: Flow

    private func check(_ q: ARQuestion, none: Bool = false) {
        let verdict = q.grade(state, none: none)
        if verdict == .unchanged { phase = .wrong(verdict); return }   // not a try: nothing to grade yet
        tries += 1
        if tries == 1 {
            mastery.record(q.id, setID: Self.setID, firstTry: verdict == .right)
            if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }   // the free round counts from the first answer
            if verdict == .right { correctCount += 1 }
        }
        selected = nil
        phase = verdict == .right ? .right : .wrong(verdict)
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(ARQuestion.byID)
        round = ARQuestion.spread(Array(order.prefix(roundLength)))
        #if DEBUG   // screenshots and tests: -firstItem ar-W puts ar-W first
        if let first = debugFirstItems().lazy.compactMap(ARQuestion.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        state = index < round.count ? round[index].start : ARState()
        selected = nil
        tries = 0
        phase = .build
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}
