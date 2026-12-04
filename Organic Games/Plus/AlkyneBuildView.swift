//
//  AlkyneBuildView.swift
//  Organic Games
//
//  Organic Games Plus: Build the Product: Alkynes (Ch. 11). The book's propyne / 2-butyne reactions and the
//  acetylide steps. First the student says what happens to the triple bond (stays, double, single or cut); the
//  board redraws as the book draws that kind of product (H₃C–C≡C–H, the alkene with groups up and down, the
//  fully added single bond, or two acids), then pieces go on the spots. An empty spot is H.
//  Hints: wrong bond (too far / not far enough / cut or not / leave the triple bond), the enol (it tautomerizes),
//  cis vs trans (2-butyne's second CH₃ is tapped up or down), Markovnikov, and acid vs C=O after a cut.
//  Design approved by Dr. Wallace 2026-12-04.
//

import SwiftUI

// MARK: Model

enum AlkyneBond: String, CaseIterable {
    case triple, double, single, cut

    var symbol: String {
        switch self {
        case .triple: return "≡"
        case .double: return "="
        case .single: return "–"
        case .cut: return "Cut"
        }
    }
    var caption: String {
        switch self {
        case .triple: return "stays"
        case .double: return "alkene"
        case .single: return "all the way"
        case .cut: return "break it"
        }
    }
    var spoken: String {
        switch self {
        case .triple: return "triple bond stays"
        case .double: return "double bond"
        case .single: return "single bond"
        case .cut: return "cut the bond"
        }
    }
}

enum AlkSlot: String, CaseIterable {
    case rEnd, lUp, lDown, rUp, rDown, lSide, rSide

    /// The carbon that has the original CH₃ on its left (L) or the other one (R)
    var onLeft: Bool { self == .lUp || self == .lDown || self == .lSide }
    var spoken: String {
        switch self {
        case .rEnd: return "end of the triple bond"
        case .lUp: return "left carbon, up"
        case .lDown: return "left carbon, down"
        case .rUp: return "right carbon, up"
        case .rDown: return "right carbon, down"
        case .lSide: return "left piece, open end"
        case .rSide: return "right piece, open end"
        }
    }
}

enum AlkPiece: String, CaseIterable, Identifiable {
    case oh = "OH", br = "Br", cl = "Cl", oxo = "=O", na = "Na⁺", ag = "Ag", cu = "Cu", et = "Et"

    var id: String { rawValue }
    static let row1: [AlkPiece] = [.oh, .br, .cl, .oxo]
    static let row2: [AlkPiece] = [.na, .ag, .cu, .et]

    func fits(_ slot: AlkSlot, bond: AlkyneBond) -> Bool {
        switch self {
        case .oxo: return (slot == .lUp || slot == .rUp) && (bond == .single || bond == .cut)
        case .na, .ag, .cu, .et: return slot == .rEnd
        default: return !(bond == .cut && (slot == .lUp || slot == .rUp))
        }
    }
    /// Written from the other end when the bond comes in from the right (HO)
    var leftLabel: String { self == .oh ? "HO" : rawValue }
    var spoken: String {
        switch self {
        case .oh: return "O H"
        case .br: return "bromine"
        case .cl: return "chlorine"
        case .oxo: return "double-bonded O"
        case .na: return "sodium, as the acetylide"
        case .ag: return "silver"
        case .cu: return "copper"
        case .et: return "ethyl"
        }
    }
}

enum AlkMolecule {
    case propyne, butyne
    init(_ r: OrgReaction) { self = r.group == .butyne ? .butyne : .propyne }
}

struct AlkState: Equatable {
    var bond: AlkyneBond = .triple
    var pieces: [AlkSlot: AlkPiece] = [:]
    var methylUp = true     // 2-butyne as an alkene: the right CH₃ up (cis to the left one) or down
}

struct AlkAnswer {
    let bond: AlkyneBond
    var pieces: [AlkSlot: AlkPiece] = [:]
    var methylUp: Bool? = nil   // set for the 2-butyne alkenes
    var eitherFace = false      // anti-Markovnikov HBr: E and Z both count
    var note: String? = nil
    var hints: [Verdict: String] = [:]   // this reaction's own wording, in place of the general hint

    enum Verdict {
        case right, enol, tooFar, notFarEnough, keepTriple, notTriple, shouldCut, shouldNotCut
        case cisTrans, acid, wrongCarbon, wrongPieces
    }

    private static func groups(_ p: [AlkSlot: AlkPiece], left: Bool) -> [String] {
        p.filter { $0.key.onLeft == left }.map(\.value.rawValue).sorted()
    }
    private static func sameCarbons(_ a: [AlkSlot: AlkPiece], _ b: [AlkSlot: AlkPiece]) -> Bool {
        groups(a, left: true) == groups(b, left: true) && groups(a, left: false) == groups(b, left: false)
    }

    func grade(_ s: AlkState) -> Verdict {
        let methylOK = methylUp.map { $0 == s.methylUp } ?? true
        if s.bond == bond && methylOK {
            // single bonds have no up/down; only which carbon matters
            if s.pieces == pieces || ((bond == .single || eitherFace) && Self.sameCarbons(s.pieces, pieces)) { return .right }
        }
        if bond == .single && pieces.values.contains(.oxo) && s.bond == .double && s.pieces.values.contains(.oh) { return .enol }
        if s.bond != bond {
            switch (bond, s.bond) {
            case (.cut, _): return .shouldCut
            case (_, .cut): return .shouldNotCut
            case (.triple, _): return .keepTriple
            case (_, .triple): return .notTriple
            case (.double, .single): return .tooFar
            default: return .notFarEnough
            }
        }
        if bond == .cut {
            var a = s.pieces, b = pieces
            a[.lSide] = nil; a[.rSide] = nil; b[.lSide] = nil; b[.rSide] = nil
            if a == b { return .acid }
        }
        if !methylOK && Self.sameCarbons(s.pieces, pieces) { return .cisTrans }
        if s.pieces.values.map(\.rawValue).sorted() == pieces.values.map(\.rawValue).sorted() { return .wrongCarbon }
        return .wrongPieces
    }

    static let hint: [Verdict: String] = [
        .enol: "That's the enol. Enols don't last: what does it tautomerize to?",
        .tooFar: "Too far. This reaction stops at the alkene.",
        .notFarEnough: "Not far enough. Two equivalents add, all the way to a single bond.",
        .keepTriple: "This reagent doesn't add to the triple bond. What happens to the H on the end carbon?",
        .notTriple: "The triple bond doesn't survive this reagent. What adds to it?",
        .shouldCut: "This reagent breaks the bond between the two carbons.",
        .shouldNotCut: "This reagent doesn't break the carbon–carbon bond.",
        .cisTrans: "Right alkene. Now cis or trans: do the two H's add to the same side or opposite sides?",
        .acid: "Right cut. Do the carbons stop at C=O, or go on to carboxylic acids?",
        .wrongCarbon: "Right pieces, wrong carbon. Which carbon is more substituted? Markovnikov or anti‑Markovnikov?",
        .wrongPieces: "Not quite. Look again at what the reagents add. Which pieces end up in the product?",
    ]

    /// Propyne (r24–r29), the acetylide steps (r35–r37, a and b) and 2-butyne (r30–r34)
    static let all: [String: AlkAnswer] = [
        "r24": AlkAnswer(bond: .single, pieces: [.lUp: .br, .lDown: .br],
                         note: "Both Br atoms on the same carbon (a geminal dibromide).",
                         hints: [.notFarEnough: "Not far enough. Two HBr add, all the way to a single bond."]),
        "r25": AlkAnswer(bond: .double, pieces: [.rUp: .br], eitherFace: true,
                         note: "Up or down both count: the book shows both the E and Z alkenes.",
                         hints: [.tooFar: "Too far. Only one HBr adds here, so it stops at the alkene."]),
        "r26": AlkAnswer(bond: .single, pieces: [.lUp: .oxo]),
        "r27": AlkAnswer(bond: .single, pieces: [.rUp: .oxo]),
        "r28": AlkAnswer(bond: .single,
                         note: "Every empty spot is H: propane.",
                         hints: [.notFarEnough: "Not far enough. Two H₂ add, all the way to a single bond."]),
        "r29": AlkAnswer(bond: .single, pieces: [.lUp: .br, .lDown: .br, .rUp: .br, .rDown: .br],
                         hints: [.notFarEnough: "Not far enough. Two Br₂ add, all the way to a single bond."]),
        "r35a": AlkAnswer(bond: .triple, pieces: [.rEnd: .na]),
        "r36a": AlkAnswer(bond: .triple, pieces: [.rEnd: .ag]),
        "r37a": AlkAnswer(bond: .triple, pieces: [.rEnd: .cu]),
        "r35b": AlkAnswer(bond: .triple, pieces: [.rEnd: .et]),
        "r36b": AlkAnswer(bond: .triple,
                          note: "Nothing goes on the end: the empty spot is the H that comes back."),
        "r37b": AlkAnswer(bond: .triple,
                          note: "Nothing goes on the end: the empty spot is the H that comes back."),
        "r30": AlkAnswer(bond: .double, methylUp: true,
                         hints: [.tooFar: "Too far. The Lindlar catalyst is poisoned, so it stops at the alkene."]),
        "r31": AlkAnswer(bond: .double, methylUp: false,
                         hints: [.tooFar: "Too far. Na in NH₃ stops at the alkene."]),
        "r32": AlkAnswer(bond: .cut, pieces: [.lUp: .oxo, .lSide: .oh, .rUp: .oxo, .rSide: .oh]),
        "r33": AlkAnswer(bond: .single, pieces: [.lUp: .oxo, .rUp: .oxo]),
        "r34": AlkAnswer(bond: .cut, pieces: [.lUp: .oxo, .lSide: .oh, .rUp: .oxo, .rSide: .oh]),
    ]
}

// MARK: Drawing

/// Formula text the way the book writes it: digits become subscripts (H₃C, CH₃ are already Unicode)
private func chem(_ s: String, size: CGFloat, color: Color) -> Text {
    Text(s).font(.system(size: size)).foregroundStyle(color)
}

/// The alkyne and its products in a 640 × 300 design space, written out like the book's Fig. 11.25 drawings
enum AlkyneLayout {
    static let size = CGSize(width: 640, height: 300)

    static func spot(_ slot: AlkSlot, bond: AlkyneBond) -> CGPoint {
        switch bond {
        case .triple:
            return CGPoint(x: 452, y: 150)
        case .double:
            switch slot {
            case .lDown: return CGPoint(x: 200, y: 262)
            case .rUp: return CGPoint(x: 458, y: 70)
            default: return CGPoint(x: 448, y: 262)
            }
        case .single:
            switch slot {
            case .lUp: return CGPoint(x: 240, y: 62)
            case .lDown: return CGPoint(x: 240, y: 266)
            case .rUp: return CGPoint(x: 360, y: 62)
            default: return CGPoint(x: 360, y: 266)
            }
        case .cut:
            switch slot {
            case .lUp: return CGPoint(x: 205, y: 62)
            case .lSide: return CGPoint(x: 296, y: 165)
            case .rUp: return CGPoint(x: 500, y: 62)
            default: return CGPoint(x: 412, y: 165)
            }
        }
    }

    /// Spots that take a piece. 2-butyne's right CH₃ (alkene) isn't one: it's tapped to flip.
    static func open(_ s: AlkState, _ m: AlkMolecule) -> [AlkSlot] {
        switch s.bond {
        case .triple: return m == .propyne ? [.rEnd] : []
        case .double: return m == .propyne ? [.lDown, .rUp, .rDown] : [.lDown, s.methylUp ? .rDown : .rUp]
        case .single:
            var r: [AlkSlot] = [.lUp]
            if s.pieces[.lUp] != .oxo { r.append(.lDown) }
            r.append(.rUp)
            if s.pieces[.rUp] != .oxo { r.append(.rDown) }
            return r
        case .cut: return [.lUp, .lSide, .rUp, .rSide]
        }
    }
}

struct AlkyneBoard: View {
    let state: AlkState
    let molecule: AlkMolecule
    var pieceColor: Color = .black
    var showSpots = true
    var armed: AlkPiece? = nil
    var hover: AlkSlot? = nil
    var tap: (AlkSlot) -> Void = { _ in }
    var flipMethyl: (() -> Void)? = nil

    private let ink = Color.black
    private let font: CGFloat = 40

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / AlkyneLayout.size.width
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in
                    ctx.scaleBy(x: k, y: k)
                    switch state.bond {
                    case .triple: drawTriple(&ctx)
                    case .double: drawDouble(&ctx)
                    case .single: drawSingle(&ctx)
                    case .cut: drawCut(&ctx)
                    }
                }
                if showSpots {
                    ForEach(AlkyneLayout.open(state, molecule), id: \.self) { slot in
                        let p = AlkyneLayout.spot(slot, bond: state.bond)
                        spotView(slot).position(x: p.x * k, y: p.y * k)
                    }
                    if state.bond == .double && molecule == .butyne, let flipMethyl {
                        let p = AlkyneLayout.spot(state.methylUp ? .rUp : .rDown, bond: .double)
                        Button(action: flipMethyl) {
                            Image(systemName: state.methylUp ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                                .font(.title3).foregroundStyle(.orange)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .position(x: (p.x + 70) * k, y: p.y * k)
                        .accessibilityLabel(state.methylUp ? "CH₃ up" : "CH₃ down")
                        .accessibilityHint(state.methylUp ? "Moves the CH₃ down" : "Moves the CH₃ up")
                    }
                }
            }
        }
        .aspectRatio(AlkyneLayout.size.width / AlkyneLayout.size.height, contentMode: .fit)
        .accessibilityElement(children: .contain)
    }

    private func spotView(_ slot: AlkSlot) -> some View {
        let filled = state.pieces[slot]
        let live = armed.map { $0.fits(slot, bond: state.bond) } ?? false
        return Button { tap(slot) } label: {
            Circle()
                .fill(Color.orange.opacity(hover == slot ? 0.35 : live ? 0.18 : filled == nil ? 0.08 : 0.001))
                .overlay(Circle().stroke(Color.orange.opacity(filled == nil || hover == slot ? 0.9 : 0),
                                         style: StrokeStyle(lineWidth: hover == slot ? 3 : 1.6, dash: hover == slot ? [] : [5, 4])))
                .frame(width: 46, height: 46)
                .contentShape(Circle().inset(by: -6))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(slot.spoken): \(filled?.spoken ?? "empty")")
        .accessibilityHint(armed != nil ? "Places the selected piece" : filled != nil ? "Removes the piece" : "Select a piece first")
    }

    // MARK: primitives

    private func line(_ ctx: inout GraphicsContext, _ a: CGPoint, _ b: CGPoint, _ color: Color? = nil) {
        var p = Path(); p.move(to: a); p.addLine(to: b)
        ctx.stroke(p, with: .color(color ?? ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))
    }
    /// Two or three parallel lines (a multiple bond), offset sideways
    private func multiple(_ ctx: inout GraphicsContext, _ a: CGPoint, _ b: CGPoint, _ n: Int, _ color: Color? = nil) {
        let dx = b.x - a.x, dy = b.y - a.y, l = hypot(dx, dy), nx = -dy / l, ny = dx / l, gap: CGFloat = 11
        let offsets: [CGFloat] = n == 2 ? [-gap / 2, gap / 2] : [-gap, 0, gap]
        for o in offsets {
            line(&ctx, CGPoint(x: a.x + nx * o, y: a.y + ny * o), CGPoint(x: b.x + nx * o, y: b.y + ny * o), color)
        }
    }
    private func text(_ ctx: inout GraphicsContext, _ s: String, _ p: CGPoint, _ color: Color? = nil, anchor: UnitPoint = .center, size: CGFloat? = nil) {
        ctx.draw(chem(s, size: size ?? font, color: color ?? ink), at: p, anchor: anchor)
    }
    /// A placed piece in the piece color, an empty spot as H in black
    private func group(_ ctx: inout GraphicsContext, _ slot: AlkSlot, at p: CGPoint, left: Bool = false) {
        if let piece = state.pieces[slot] {
            text(&ctx, left ? piece.leftLabel : piece.rawValue, p, pieceColor)
        } else {
            text(&ctx, "H", p)
        }
    }
    private func bondColor(_ slot: AlkSlot) -> Color? { state.pieces[slot] == nil ? nil : pieceColor }

    // MARK: the four shapes

    /// H₃C—C≡C—H (or —Ag, —Cu, —Et; C:⁻ Na⁺), or H₃C—C≡C—CH₃
    private func drawTriple(_ ctx: inout GraphicsContext) {
        text(&ctx, "H₃C", CGPoint(x: 100, y: 150))
        line(&ctx, CGPoint(x: 140, y: 150), CGPoint(x: 205, y: 150))
        text(&ctx, "C", CGPoint(x: 225, y: 150))
        multiple(&ctx, CGPoint(x: 247, y: 150), CGPoint(x: 323, y: 150), 3)
        text(&ctx, "C", CGPoint(x: 345, y: 150))
        if molecule == .butyne {
            line(&ctx, CGPoint(x: 367, y: 150), CGPoint(x: 420, y: 150))
            text(&ctx, "CH₃", CGPoint(x: 460, y: 150))
            return
        }
        if state.pieces[.rEnd] == .na {   // the book's sodium acetylide: a lone pair, a negative charge, Na⁺ beside it
            text(&ctx, ":", CGPoint(x: 370, y: 148), pieceColor)
            text(&ctx, "⊖", CGPoint(x: 372, y: 108), pieceColor, size: 26)
            text(&ctx, "Na⁺", CGPoint(x: 452, y: 150), pieceColor)
        } else {
            line(&ctx, CGPoint(x: 367, y: 150), CGPoint(x: 422, y: 150), bondColor(.rEnd))
            group(&ctx, .rEnd, at: CGPoint(x: 452, y: 150))
        }
    }

    /// The alkene as in the book's Lindlar / Na, NH₃ products: H₃C up-left, groups up and down on each carbon
    private func drawDouble(_ ctx: inout GraphicsContext) {
        let l = CGPoint(x: 260, y: 165), r = CGPoint(x: 380, y: 165)
        text(&ctx, "C", l); text(&ctx, "C", r)
        multiple(&ctx, CGPoint(x: 282, y: 165), CGPoint(x: 358, y: 165), 2)
        line(&ctx, CGPoint(x: 248, y: 143), CGPoint(x: 212, y: 92))
        text(&ctx, "H₃C", CGPoint(x: 186, y: 70))
        line(&ctx, CGPoint(x: 248, y: 187), CGPoint(x: 212, y: 238), bondColor(.lDown))
        group(&ctx, .lDown, at: AlkyneLayout.spot(.lDown, bond: .double), left: true)
        for slot in [AlkSlot.rUp, .rDown] {
            let up = slot == .rUp
            let end = up ? CGPoint(x: 428, y: 92) : CGPoint(x: 428, y: 238)
            let isMethyl = molecule == .butyne && up == state.methylUp
            line(&ctx, CGPoint(x: 392, y: up ? 143 : 187), end, isMethyl ? nil : bondColor(slot))
            if isMethyl {
                text(&ctx, "CH₃", AlkyneLayout.spot(slot, bond: .double))
            } else {
                group(&ctx, slot, at: AlkyneLayout.spot(slot, bond: .double))
            }
        }
    }

    /// Everything added: each carbon with a group up and down (or a C=O up), like the book's 2 HBr / 2 Br₂ products
    private func drawSingle(_ ctx: inout GraphicsContext) {
        let lx: CGFloat = 240, rx: CGFloat = 360, y: CGFloat = 165
        text(&ctx, "H₃C", CGPoint(x: 100, y: y))
        line(&ctx, CGPoint(x: 140, y: y), CGPoint(x: 218, y: y))
        text(&ctx, "C", CGPoint(x: lx, y: y))
        line(&ctx, CGPoint(x: 262, y: y), CGPoint(x: 338, y: y))
        text(&ctx, "C", CGPoint(x: rx, y: y))
        line(&ctx, CGPoint(x: 382, y: y), CGPoint(x: 440, y: y))
        text(&ctx, molecule == .butyne ? "CH₃" : "H", CGPoint(x: molecule == .butyne ? 480 : 462, y: y))
        for (x, up, down) in [(lx, AlkSlot.lUp, AlkSlot.lDown), (rx, .rUp, .rDown)] {
            if state.pieces[up] == .oxo {
                multiple(&ctx, CGPoint(x: x, y: y - 22), CGPoint(x: x, y: 86), 2, pieceColor)
                text(&ctx, "O", CGPoint(x: x, y: 62), pieceColor)
            } else {
                line(&ctx, CGPoint(x: x, y: y - 22), CGPoint(x: x, y: 86), bondColor(up))
                group(&ctx, up, at: CGPoint(x: x, y: 62))
                line(&ctx, CGPoint(x: x, y: y + 22), CGPoint(x: x, y: 244), bondColor(down))
                group(&ctx, down, at: CGPoint(x: x, y: 266))
            }
        }
    }

    /// Cut in two: H₃C—C(=O)—? + ?—C(=O)—CH₃, like the book's two acetic acids
    private func drawCut(_ ctx: inout GraphicsContext) {
        let y: CGFloat = 165, lx: CGFloat = 205, rx: CGFloat = 500
        text(&ctx, "H₃C", CGPoint(x: 90, y: y))
        line(&ctx, CGPoint(x: 130, y: y), CGPoint(x: 183, y: y))
        text(&ctx, "C", CGPoint(x: lx, y: y))
        text(&ctx, "+", CGPoint(x: 354, y: y))
        text(&ctx, "C", CGPoint(x: rx, y: y))
        line(&ctx, CGPoint(x: 522, y: y), CGPoint(x: 560, y: y))
        text(&ctx, molecule == .butyne ? "CH₃" : "H", CGPoint(x: molecule == .butyne ? 598 : 580, y: y))
        for (x, up) in [(lx, AlkSlot.lUp), (rx, .rUp)] where state.pieces[up] == .oxo {
            multiple(&ctx, CGPoint(x: x, y: y - 22), CGPoint(x: x, y: 86), 2, pieceColor)
            text(&ctx, "O", CGPoint(x: x, y: 62), pieceColor)
        }
        // the open ends: an empty spot is H (an aldehyde) once that carbon has its C=O
        if state.pieces[.lSide] != nil || state.pieces[.lUp] == .oxo {
            line(&ctx, CGPoint(x: 227, y: y), CGPoint(x: 268, y: y), bondColor(.lSide))
            group(&ctx, .lSide, at: AlkyneLayout.spot(.lSide, bond: .cut))
        }
        if state.pieces[.rSide] != nil || state.pieces[.rUp] == .oxo {
            line(&ctx, CGPoint(x: 440, y: y), CGPoint(x: 478, y: y), bondColor(.rSide))
            group(&ctx, .rSide, at: AlkyneLayout.spot(.rSide, bond: .cut), left: true)
        }
    }
}

// MARK: Game

struct AlkyneBuildView: View {
    static let setID = "build-alkyne"
    static var reactions: [OrgReaction] { OrgReaction.all.filter { AlkAnswer.all[$0.id] != nil } }
    static var keys: [String] { reactions.map(\.id) }
    private static let freeKey = "freeRounds.build-alkyne"
    private let roundLength = 10
    private let linkLabel = "Review the Ch. 11 summary in the free textbook"

    private enum Phase: Equatable { case build, wrong(AlkAnswer.Verdict), right, shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.build-alkyne") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [OrgReaction] = []
    @State private var index = 0
    @State private var state = AlkState()
    @State private var selected: AlkPiece?
    @State private var phase: Phase = .build
    @State private var tries = 0
    @State private var correctCount = 0
    @State private var showPaywall = false
    @State private var dragging: AlkPiece?
    @State private var dragPoint: CGPoint = .zero
    @State private var hover: AlkSlot?
    @State private var boardFrame: CGRect = .zero

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if round.isEmpty && locked {
                    PlusLockedCard(title: "Build the Product: Alkynes", things: "reactions", chapterLabel: linkLabel,
                                   chapterURL: ReactionChapter.ch11.url, freeKey: Self.freeKey) { showPaywall = true }
                } else if roundDone {
                    PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "reactions",
                                     isPlus: plus.isPlus, chapterLabel: linkLabel, chapterURL: ReactionChapter.ch11.url,
                                     next: startRound, paywall: { showPaywall = true }, back: { dismiss() })
                } else if index < round.count, let answer = AlkAnswer.all[round[index].id] {
                    question(round[index], answer)
                }
            }
            .padding()
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
            .coordinateSpace(.named("alkyne"))
            .overlay(alignment: .topLeading) { ghost }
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

    private func question(_ r: OrgReaction, _ answer: AlkAnswer) -> some View {
        let molecule = AlkMolecule(r)
        return VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            HStack(spacing: 8) {
                StructureImage(name: r.smImage, label: "Starting material")
                ReagentArrow(reagentsImage: r.reagentsImage, label: r.reagents)
                Text("?").font(.largeTitle.bold()).foregroundStyle(.orange).frame(minWidth: 40)
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .paperCard()

            if phase == .build {
                VStack(spacing: 6) {
                    Text("1. What happens to the triple bond?").font(.subheadline.weight(.semibold))
                    bondPicker
                }
                Text(molecule == .butyne && state.bond == .double
                     ? "2. Drag a piece onto an H to replace it. Tap the arrow to move the CH₃ up or down."
                     : state.bond == .cut
                        ? "2. Drag pieces onto the spots."
                        : "2. Drag a piece onto an H to replace it.")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }

            board(answer, molecule)

            switch phase {
            case .build:
                tray
                HStack(spacing: 10) {
                    Button { state.pieces = [:]; selected = nil } label: {
                        Text("Clear").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    .disabled(state.pieces.isEmpty)
                    PlusWideButton(title: "Check") { check(r, answer) }
                }
            case .wrong(let verdict):
                result(title: "Not quite", ok: false, lines: [answer.hints[verdict] ?? AlkAnswer.hint[verdict] ?? ""], product: nil)
                HStack(spacing: 10) {
                    Button { phase = .build } label: {
                        Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    PlusWideButton(title: "Show answer") { phase = .shown }
                }
            case .right, .shown:
                let title = phase == .shown ? r.name : tries == 1 ? "Correct! \(r.name)" : "Correct on try \(tries): \(r.name)"
                result(title: title, ok: phase == .right, lines: [r.note] + [answer.note].compactMap { $0 }, product: r)
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
            }
        }
    }

    private var bondPicker: some View {
        HStack(spacing: 8) {
            ForEach(AlkyneBond.allCases, id: \.self) { b in
                Button {
                    guard b != state.bond else { return }
                    state.bond = b
                    state.pieces = [:]
                    selected = nil
                } label: {
                    VStack(spacing: 0) {
                        if b == .cut {
                            HStack(spacing: 3) { Image(systemName: "scissors"); Text("Cut") }
                                .font(.headline).lineLimit(1).minimumScaleFactor(0.6)
                        } else {
                            Text(b.symbol).font(.title2.weight(.bold))
                        }
                        Text(b.caption).font(.caption2).lineLimit(1).minimumScaleFactor(0.6)
                            .foregroundStyle(state.bond == b ? .white.opacity(0.9) : .secondary)
                    }
                    .foregroundStyle(state.bond == b ? .white : .black)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(RoundedRectangle(cornerRadius: 12).fill(state.bond == b ? Color.orange : .white))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(state.bond == b ? Color.orange : .black.opacity(0.12)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(b.spoken)
                .accessibilityAddTraits(state.bond == b ? .isSelected : [])
            }
        }
    }

    private func board(_ answer: AlkAnswer, _ molecule: AlkMolecule) -> some View {
        let showing = phase == .shown
        let border: Color? = switch phase {
        case .right, .shown: .green
        case .wrong: .red
        case .build: nil
        }
        let shownState = AlkState(bond: answer.bond, pieces: answer.pieces, methylUp: answer.methylUp ?? state.methylUp)
        return AlkyneBoard(state: showing ? shownState : state, molecule: molecule,
                           pieceColor: showing ? Color(red: 0.05, green: 0.5, blue: 0.2) : .black,
                           showSpots: phase == .build,
                           armed: dragging ?? selected,
                           hover: hover,
                           tap: { tapSpot($0) },
                           flipMethyl: { if phase == .build { state.methylUp.toggle() } })
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("alkyne")) } action: { boardFrame = $0 }
            .frame(maxWidth: 420)
            .paperCard(highlight: border)
            .overlay(alignment: .bottomLeading) {
                if showing { Text("Answer").font(.caption.bold()).foregroundStyle(.green).padding(10) }
            }
    }

    private var tray: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) { ForEach(AlkPiece.row1) { tile($0) } }
            HStack(spacing: 8) { ForEach(AlkPiece.row2) { tile($0) } }
        }
    }

    private func tileFace(_ p: AlkPiece) -> some View {
        Text(p.rawValue).font(.title3.weight(.semibold)).foregroundStyle(.black)
            .lineLimit(1).minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, minHeight: 46)
            .padding(.horizontal, 2)
    }

    private func tile(_ p: AlkPiece) -> some View {
        tileFace(p)
            .paperCard(highlight: selected == p ? .orange : nil)
            .opacity(dragging == p ? 0.4 : 1)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("alkyne"))
                .onChanged { v in
                    guard phase == .build else { return }
                    if dragging == nil && hypot(v.translation.width, v.translation.height) > 8 { dragging = p; selected = nil }
                    if dragging != nil {
                        dragPoint = v.location
                        hover = nearestSpot(for: p, to: v.location)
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
                .frame(width: 76)
                .paperCard(highlight: .orange)
                .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
                .scaleEffect(1.1)
                .position(x: dragPoint.x, y: dragPoint.y - 44)
                .allowsHitTesting(false)
        }
    }

    private func result(title: String, ok: Bool, lines: [String], product: OrgReaction?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: ok ? "checkmark.circle.fill" : phase == .shown ? "info.circle.fill" : "xmark.circle.fill")
                .font(.headline).foregroundStyle(ok ? .green : phase == .shown ? .orange : .red)
            ForEach(lines, id: \.self) { Text($0).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
            if let product {
                HStack(spacing: 10) {
                    Text("In the book:").font(.caption).foregroundStyle(.secondary)
                    StructureImage(name: product.productImage, label: product.productName).paperCard()
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
    }

    // MARK: Placing

    private var molecule: AlkMolecule { index < round.count ? AlkMolecule(round[index]) : .propyne }

    private func screenPoint(_ slot: AlkSlot) -> CGPoint {
        let k = boardFrame.width / AlkyneLayout.size.width, p = AlkyneLayout.spot(slot, bond: state.bond)
        return CGPoint(x: boardFrame.minX + p.x * k, y: boardFrame.minY + p.y * k)
    }

    private func nearestSpot(for piece: AlkPiece, to point: CGPoint) -> AlkSlot? {
        let aim = CGPoint(x: point.x, y: point.y - 44)   // the piece is drawn above the finger
        return AlkyneLayout.open(state, molecule).filter { piece.fits($0, bond: state.bond) }
            .map { ($0, hypot(screenPoint($0).x - aim.x, screenPoint($0).y - aim.y)) }
            .filter { $0.1 < 60 }
            .min { $0.1 < $1.1 }?.0
    }

    private func place(_ piece: AlkPiece, _ slot: AlkSlot) {
        guard phase == .build, piece.fits(slot, bond: state.bond), AlkyneLayout.open(state, molecule).contains(slot) else { return }
        state.pieces[slot] = piece
        if piece == .oxo && state.bond == .single { state.pieces[slot == .lUp ? .lDown : .rDown] = nil }   // C=O takes both
        selected = nil
    }

    private func tapSpot(_ slot: AlkSlot) {
        guard phase == .build else { return }
        if let s = selected, s.fits(slot, bond: state.bond) { place(s, slot) }
        else if state.pieces[slot] != nil { state.pieces[slot] = nil }
    }

    // MARK: Flow

    private func check(_ r: OrgReaction, _ answer: AlkAnswer) {
        tries += 1
        let verdict = answer.grade(state)
        if tries == 1 {
            mastery.record(r.id, setID: Self.setID, firstTry: verdict == .right)
            if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }   // the free round counts from the first answer
            if verdict == .right { correctCount += 1 }
        }
        selected = nil
        phase = verdict == .right ? .right : .wrong(verdict)
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(OrgReaction.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem r31 puts r31 first
        if let first = debugFirstItems().lazy.compactMap(OrgReaction.byID).first(where: { AlkAnswer.all[$0.id] != nil }) {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        state = AlkState(methylUp: Bool.random())   // 2-butyne's second CH₃ starts up or down at random
        #if DEBUG
        if CommandLine.arguments.contains("-methylUp") { state.methylUp = true }
        #endif
        selected = nil
        tries = 0
        phase = .build
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}
