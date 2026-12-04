//
//  BuildProductView.swift
//  Organic Games
//
//  Organic Games Plus: Build the Product (Ch. 11 alkene reactions). The book's starting material
//  (1-methylcyclopentene) and reagents are shown; the student builds the product by dragging pieces onto a
//  1-methylcyclopentane ring drawn the way the book draws its products (tilted ring, methyl fixed UP on the
//  right carbon). Spots: DOWN on the methyl carbon, UP and DOWN on the other carbon, and a bridge spot below the
//  front bond. An empty spot is H. Right/wrong is checked exactly, so Markovnikov vs anti and syn vs anti both
//  count; a wrong answer gets a hint for the kind of mistake, then Try again or Show answer.
//  Cleavage (ozonolysis, hot KMnO₄): the Cut piece drops on the front bond and opens the ring the way the book
//  draws those products (Fig. 11.25): each carbon gets an =O spot, the carbon that had the H gets one more spot
//  (empty = H, the aldehyde; OH = the acid), and the methyl swings down. Cut and =O are in the tray for every
//  question, so the addition questions also test not cutting. Design approved by Dr. Wallace 2026-12-04.
//

import SwiftUI

// MARK: Model

enum BuildSlot: String, CaseIterable {
    case c1Down, c2Up, c2Down, bridge
    case cut, c1Oxo, c2Oxo, c2Extra   // ring opened

    var onMethylCarbon: Bool { self == .c1Down || self == .c1Oxo }
    /// Counted with a carbon when comparing where the pieces went (bridge and cut aren't on one carbon)
    var onCarbon: Bool { self != .bridge && self != .cut }
    var spoken: String {
        switch self {
        case .c1Down: return "methyl carbon, down"
        case .c2Up: return "other carbon, up"
        case .c2Down: return "other carbon, down"
        case .bridge: return "bridge below the two carbons"
        case .cut: return "bond between the two carbons"
        case .c1Oxo: return "methyl carbon, double bond"
        case .c2Oxo: return "other carbon, double bond"
        case .c2Extra: return "other carbon, extra spot"
        }
    }
}

enum BuildPiece: String, CaseIterable, Identifiable {
    case oh = "OH", br = "Br", cl = "Cl", or = "OR", oxo = "=O", epoxide = "O", ch2 = "CH₂", ccl2 = "CCl₂", cut = "Cut"

    var id: String { rawValue }
    var isBridge: Bool { self == .epoxide || self == .ch2 || self == .ccl2 }
    func fits(_ slot: BuildSlot) -> Bool {
        switch self {
        case .cut: return slot == .cut
        case .oxo: return slot == .c1Oxo || slot == .c2Oxo
        case .epoxide, .ch2, .ccl2: return slot == .bridge
        default: return [.c1Down, .c2Up, .c2Down, .c2Extra].contains(slot)
        }
    }

    static let groups: [BuildPiece] = [.oh, .br, .cl, .or, .oxo]
    static let bridges: [BuildPiece] = [.epoxide, .ch2, .ccl2, .cut]

    var caption: String? {
        switch self {
        case .epoxide: return "epoxide"
        case .ch2, .ccl2: return "cyclopropane"
        case .cut: return "C=C bond"
        default: return nil
        }
    }
    /// On the left side of the ring the book writes HO and RO
    var leftLabel: String {
        switch self {
        case .oh: return "HO"
        case .or: return "RO"
        default: return rawValue
        }
    }
    var spoken: String {
        switch self {
        case .oh: return "O H"
        case .br: return "bromine"
        case .cl: return "chlorine"
        case .or: return "O R"
        case .epoxide: return "epoxide oxygen"
        case .ch2: return "C H 2 bridge"
        case .ccl2: return "C Cl 2 bridge"
        case .oxo: return "double-bonded O"
        case .cut: return "cut the double bond"
        }
    }
}

typealias BuildState = [BuildSlot: BuildPiece]

struct BuildAnswer {
    let pieces: BuildState
    var eitherFace = false   // anti-Markovnikov HBr: no stereo to get right
    var stereoNote: String? = nil

    enum Verdict { case right, wrongPieces, wrongCarbon, wrongFace, wrongCut, wrongOxidation }

    func grade(_ s: BuildState) -> Verdict {
        func all(_ d: BuildState) -> [String] { d.values.map(\.rawValue).sorted() }
        func on(_ d: BuildState, methyl: Bool) -> [String] {
            d.filter { $0.key.onCarbon && $0.key.onMethylCarbon == methyl }.map(\.value.rawValue).sorted()
        }
        let sameCarbons = s[.bridge] == pieces[.bridge]
            && on(s, methyl: true) == on(pieces, methyl: true) && on(s, methyl: false) == on(pieces, methyl: false)
        if s == pieces || (eitherFace && sameCarbons) { return .right }
        if (s[.cut] != nil) != (pieces[.cut] != nil) { return .wrongCut }
        if pieces[.cut] != nil {
            // opened correctly: the usual slip is aldehyde vs acid on the carbon that had the H
            var a = s, b = pieces; a[.c2Extra] = nil; b[.c2Extra] = nil
            if a == b { return .wrongOxidation }
            return .wrongPieces
        }
        if all(s) != all(pieces) { return .wrongPieces }
        if !sameCarbons { return .wrongCarbon }
        return .wrongFace
    }

    var hint: [Verdict: String] {
        [.wrongCut: "Does this reagent break the C=C bond, or add to it?",
         .wrongOxidation: "Right cut. Now the carbon that had an H: does it stop at the aldehyde or go on to the carboxylic acid?",
         .wrongPieces: "Not quite. Look again at what the reagents add. Which pieces end up in the product?",
         .wrongCarbon: "Right pieces, wrong carbon. Which carbon is more substituted? Is this Markovnikov or anti‑Markovnikov?",
         .wrongFace: "Right pieces on the right carbons. Now the faces: is this addition syn (same side) or anti (opposite sides)?"]
    }

    /// All 19 alkene reactions from the Ch. 11 summary
    static let all: [String: BuildAnswer] = [
        "r18": BuildAnswer(pieces: [.cut: .cut, .c1Oxo: .oxo, .c2Oxo: .oxo, .c2Extra: .oh],
                           stereoNote: "That carbon's H is replaced by OH, so it's an acid, not an aldehyde."),
        "r19": BuildAnswer(pieces: [.cut: .cut, .c1Oxo: .oxo, .c2Oxo: .oxo],
                           stereoNote: "Me₂S stops at the aldehyde: leave the extra spot empty (it's the aldehyde's H)."),
        "r01": BuildAnswer(pieces: [.c1Down: .br]),
        "r02": BuildAnswer(pieces: [.c2Down: .br], eitherFace: true,
                           stereoNote: "Up or down both count: the radical path gives both."),
        "r03": BuildAnswer(pieces: [.c1Down: .oh]),
        "r04": BuildAnswer(pieces: [.c1Down: .oh]),
        "r05": BuildAnswer(pieces: [.c1Down: .oh]),
        "r06": BuildAnswer(pieces: [.c1Down: .or]),
        "r07": BuildAnswer(pieces: [.c2Down: .oh],
                           stereoNote: "The H on the methyl carbon and the OH add from the same face (both down), so the OH ends up trans to the methyl."),
        "r08": BuildAnswer(pieces: [.c1Down: .br, .c2Up: .br],
                           stereoNote: "One Br down on the methyl carbon, the other up: trans."),
        "r09": BuildAnswer(pieces: [.c1Down: .oh, .c2Up: .br],
                           stereoNote: "OH down on the methyl carbon, Br up on the other carbon: anti."),
        "r10": BuildAnswer(pieces: [.bridge: .epoxide]),
        "r11": BuildAnswer(pieces: [.c1Down: .oh, .c2Up: .oh],
                           stereoNote: "One OH down, the other up: the trans diol."),
        "r12": BuildAnswer(pieces: [.bridge: .ch2]),
        "r13": BuildAnswer(pieces: [.bridge: .ch2]),
        "r14": BuildAnswer(pieces: [.bridge: .ccl2]),
        "r15": BuildAnswer(pieces: [:],
                           stereoNote: "Every empty spot is H, so the answer is the bare ring: leave it empty and tap Check."),
        "r16": BuildAnswer(pieces: [.c1Down: .oh, .c2Down: .oh],
                           stereoNote: "Both OH groups down, on the same face: cis."),
        "r17": BuildAnswer(pieces: [.c1Down: .oh, .c2Down: .oh],
                           stereoNote: "Both OH groups down, on the same face: cis."),
    ]
}

// MARK: Drawing

/// The book's tilted cyclopentane (Fig. 11.25 products), in a 640 × 330 design space. C1 (front right) has the
/// methyl, fixed up; C2 is front left.
enum BuildRing {
    static let size = CGSize(width: 640, height: 330)
    static let top = CGPoint(x: 340, y: 18), backLeft = CGPoint(x: 168, y: 72), backRight = CGPoint(x: 510, y: 74)
    static let c2 = CGPoint(x: 245, y: 162), c1 = CGPoint(x: 440, y: 162)
    static let methylEnd = CGPoint(x: 602, y: 76)
    static let apex = CGPoint(x: 342, y: 252)
    static let thin: CGFloat = 6, front: CGFloat = 16

    static let methylDown = CGPoint(x: 532, y: 252)   // after the cut the methyl hangs down, as in the book
    static let c2OxoO = CGPoint(x: 302, y: 162), c1OxoO = CGPoint(x: 383, y: 162)   // the O of each C=O

    static func carbon(_ s: BuildSlot) -> CGPoint { s.onMethylCarbon ? c1 : c2 }
    static func bondEnd(_ s: BuildSlot) -> CGPoint {
        switch s {
        case .c1Down: return methylDown
        case .c2Up: return CGPoint(x: 96, y: 92)
        case .c2Down, .c2Extra: return CGPoint(x: 152, y: 252)
        case .bridge: return apex
        case .c1Oxo: return c1OxoO
        case .c2Oxo: return c2OxoO
        case .cut: return CGPoint(x: 342, y: 162)
        }
    }
    /// Where the drop spot sits (over the label)
    static func spot(_ s: BuildSlot, cut: Bool = false) -> CGPoint {
        switch s {
        case .c1Down: return CGPoint(x: 574, y: 284)
        case .c2Up: return CGPoint(x: 52, y: 84)
        case .c2Down, .c2Extra: return CGPoint(x: 110, y: 284)
        case .bridge: return CGPoint(x: 342, y: 256)
        case .cut: return cut ? CGPoint(x: 342, y: 250) : CGPoint(x: 342, y: 162)   // once cut, a scissors spot below the gap undoes it
        case .c1Oxo: return c1OxoO
        case .c2Oxo: return c2OxoO
        }
    }

    /// Spots open for a state. Cut: only the opened-ring spots. Otherwise a bridge takes both DOWN spots, and
    /// either DOWN spot blocks the bridge.
    static func open(_ s: BuildState) -> [BuildSlot] {
        if s[.cut] != nil { return [.cut, .c1Oxo, .c2Oxo, .c2Extra] }
        return BuildSlot.allCases.filter { slot in
            switch slot {
            case .c1Down, .c2Down: return s[.bridge] == nil
            case .bridge: return s[.c1Down] == nil && s[.c2Down] == nil
            case .c2Up, .cut: return true
            case .c1Oxo, .c2Oxo, .c2Extra: return false
            }
        }
    }
}

/// The ring with whatever has been placed, drawn black on the white card like the book's figures
struct BuildBoard: View {
    let state: BuildState
    var pieceColor: Color = .black
    var showSpots = true
    var armed: BuildPiece? = nil
    var hover: BuildSlot? = nil
    var tap: (BuildSlot) -> Void = { _ in }

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / BuildRing.size.width
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in
                    ctx.scaleBy(x: k, y: k)
                    drawRing(&ctx)
                    drawPieces(&ctx)
                }
                if showSpots {
                    let cut = state[.cut] != nil
                    ForEach(BuildRing.open(state), id: \.self) { slot in
                        spotView(slot).position(x: BuildRing.spot(slot, cut: cut).x * k, y: BuildRing.spot(slot, cut: cut).y * k)
                    }
                }
            }
        }
        .aspectRatio(BuildRing.size.width / BuildRing.size.height, contentMode: .fit)
        .accessibilityElement(children: .contain)
    }

    private func spotView(_ slot: BuildSlot) -> some View {
        let filled = state[slot]
        let live = armed.map { $0.fits(slot) } ?? false
        return Button { tap(slot) } label: {
            Circle()
                .fill(Color.orange.opacity(hover == slot ? 0.35 : live ? 0.18 : filled == nil ? 0.08 : 0.001))
                .overlay(Circle().stroke(Color.orange.opacity(filled == nil || hover == slot ? 0.9 : 0),
                                         style: StrokeStyle(lineWidth: hover == slot ? 3 : 1.6, dash: hover == slot ? [] : [5, 4])))
                .overlay {
                    if slot == .cut && filled != nil {
                        Image(systemName: "scissors").font(.title3.weight(.semibold)).foregroundStyle(.orange)
                    }
                }
                .frame(width: 46, height: 46)
                .contentShape(Circle().inset(by: -6))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(slot.spoken): \(filled?.spoken ?? "empty")")
        .accessibilityHint(armed != nil ? "Places the selected piece" : filled != nil ? "Removes the piece" : "Select a piece first")
    }

    private func line(_ ctx: inout GraphicsContext, _ a: CGPoint, _ b: CGPoint, _ color: Color = .black, width: CGFloat = BuildRing.thin) {
        var p = Path(); p.move(to: a); p.addLine(to: b)
        ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }

    /// Solid wedge from a point (narrow) to a wide end, for the ring's sides coming toward the reader
    private func wedge(_ ctx: inout GraphicsContext, from a: CGPoint, to b: CGPoint, width: CGFloat) {
        let dx = b.x - a.x, dy = b.y - a.y, l = hypot(dx, dy), nx = -dy / l * width / 2, ny = dx / l * width / 2
        var p = Path()
        p.move(to: CGPoint(x: a.x, y: a.y))
        p.addLine(to: CGPoint(x: b.x + nx, y: b.y + ny))
        p.addLine(to: CGPoint(x: b.x - nx, y: b.y - ny))
        p.closeSubpath()
        ctx.fill(p, with: .color(.black))
    }

    private func drawRing(_ ctx: inout GraphicsContext) {
        line(&ctx, BuildRing.top, BuildRing.backLeft)
        line(&ctx, BuildRing.top, BuildRing.backRight)
        wedge(&ctx, from: BuildRing.backLeft, to: BuildRing.c2, width: BuildRing.front)
        wedge(&ctx, from: BuildRing.backRight, to: BuildRing.c1, width: BuildRing.front)
        if state[.cut] == nil {
            var f = Path(); f.move(to: BuildRing.c2); f.addLine(to: BuildRing.c1)
            ctx.stroke(f, with: .color(.black), style: StrokeStyle(lineWidth: BuildRing.front, lineCap: .butt))
            line(&ctx, BuildRing.c1, BuildRing.methylEnd)   // the methyl, up
        } else {
            line(&ctx, BuildRing.c1, BuildRing.methylDown)  // opened ring: the methyl hangs down, as in the book
        }
        // faint bonds where an empty spot is, so it's clear which way "up" and "down" go
        if showSpots {
            for slot in BuildRing.open(state) where state[slot] == nil && slot != .bridge && slot != .cut {
                line(&ctx, BuildRing.carbon(slot), BuildRing.bondEnd(slot), Color.black.opacity(0.13))
            }
        }
    }

    private func label(_ ctx: inout GraphicsContext, _ text: String, at p: CGPoint, anchor: UnitPoint) {
        ctx.draw(Text(text).font(.system(size: 46)).foregroundStyle(pieceColor), at: p, anchor: anchor)
    }

    /// C=O drawn as two parallel lines from the carbon to just short of the O
    private func doubleBond(_ ctx: inout GraphicsContext, _ c: CGPoint, _ o: CGPoint) {
        let dx = o.x - c.x, dy = o.y - c.y, l = hypot(dx, dy)
        let end = CGPoint(x: o.x - dx / l * 20, y: o.y - dy / l * 20), nx = -dy / l * 7, ny = dx / l * 7
        for s in [-1.0, 1.0] {
            line(&ctx, CGPoint(x: c.x + nx * s, y: c.y + ny * s), CGPoint(x: end.x + nx * s, y: end.y + ny * s), pieceColor, width: 5)
        }
        label(&ctx, "O", at: o, anchor: .center)
    }

    private func drawPieces(_ ctx: inout GraphicsContext) {
        if state[.cut] != nil {
            if state[.c1Oxo] != nil { doubleBond(&ctx, BuildRing.c1, BuildRing.c1OxoO) }
            if state[.c2Oxo] != nil { doubleBond(&ctx, BuildRing.c2, BuildRing.c2OxoO) }
            // the carbon that had the H: an empty spot is that H, drawn once it's a C=O (the aldehyde)
            let extra = state[.c2Extra]
            if extra != nil || state[.c2Oxo] != nil {
                let e = BuildRing.bondEnd(.c2Extra)
                line(&ctx, BuildRing.c2, e, pieceColor)
                label(&ctx, extra?.leftLabel ?? "H", at: CGPoint(x: e.x - 2, y: e.y + 2), anchor: .topTrailing)
            }
            return
        }
        for slot in [BuildSlot.c1Down, .c2Up, .c2Down] {
            guard let piece = state[slot] else { continue }
            let c = BuildRing.carbon(slot), e = BuildRing.bondEnd(slot)
            line(&ctx, c, e, pieceColor)
            switch slot {
            case .c1Down: label(&ctx, piece.rawValue, at: CGPoint(x: e.x + 2, y: e.y + 2), anchor: .topLeading)
            case .c2Down: label(&ctx, piece.leftLabel, at: CGPoint(x: e.x - 2, y: e.y + 2), anchor: .topTrailing)
            default: label(&ctx, piece.leftLabel, at: CGPoint(x: e.x - 6, y: e.y - 6), anchor: .trailing)
            }
        }
        guard let bridge = state[.bridge] else { return }
        let a = BuildRing.apex
        switch bridge {
        case .epoxide:
            let o = CGPoint(x: a.x, y: a.y + 10)
            for c in [BuildRing.c1, BuildRing.c2] { line(&ctx, c, CGPoint(x: c.x + (o.x - c.x) * 0.72, y: c.y + (o.y - c.y) * 0.72), pieceColor) }
            label(&ctx, "O", at: o, anchor: .center)
        case .ch2:
            line(&ctx, BuildRing.c1, a, pieceColor); line(&ctx, BuildRing.c2, a, pieceColor)
        default:   // CCl₂: the carbon is the apex, two Cl's hang below it
            line(&ctx, BuildRing.c1, a, pieceColor); line(&ctx, BuildRing.c2, a, pieceColor)
            line(&ctx, a, CGPoint(x: a.x - 70, y: a.y + 30), pieceColor)
            line(&ctx, a, CGPoint(x: a.x + 70, y: a.y + 30), pieceColor)
            label(&ctx, "Cl", at: CGPoint(x: a.x - 74, y: a.y + 32), anchor: .trailing)
            label(&ctx, "Cl", at: CGPoint(x: a.x + 74, y: a.y + 32), anchor: .leading)
        }
    }
}

// MARK: Game

struct BuildProductView: View {
    static let setID = "build-alkene"
    static var reactions: [OrgReaction] { OrgReaction.all.filter { BuildAnswer.all[$0.id] != nil } }
    static var keys: [String] { reactions.map(\.id) }
    private static let freeKey = "freeRounds.build-alkene"
    private let roundLength = 10
    private let linkLabel = "Review the Ch. 11 summary in the free textbook"

    private enum Phase: Equatable { case build, wrong(BuildAnswer.Verdict), right, shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.build-alkene") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [OrgReaction] = []
    @State private var index = 0
    @State private var placed: BuildState = [:]
    @State private var selected: BuildPiece?
    @State private var phase: Phase = .build
    @State private var tries = 0
    @State private var correctCount = 0
    @State private var showPaywall = false
    // dragging
    @State private var dragging: BuildPiece?
    @State private var dragPoint: CGPoint = .zero
    @State private var hover: BuildSlot?
    @State private var boardFrame: CGRect = .zero

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if round.isEmpty && locked {
                    PlusLockedCard(title: "Build the Product", things: "reactions", chapterLabel: linkLabel,
                                   chapterURL: ReactionChapter.ch11.url, freeKey: Self.freeKey) { showPaywall = true }
                } else if roundDone {
                    PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "reactions",
                                     isPlus: plus.isPlus, chapterLabel: linkLabel, chapterURL: ReactionChapter.ch11.url,
                                     next: startRound, paywall: { showPaywall = true }, back: { dismiss() })
                } else if index < round.count, let answer = BuildAnswer.all[round[index].id] {
                    question(round[index], answer)
                }
            }
            .padding()
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
            .coordinateSpace(.named("build"))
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

    private func question(_ r: OrgReaction, _ answer: BuildAnswer) -> some View {
        VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            HStack(spacing: 8) {
                StructureImage(name: r.smImage, label: "1-methylcyclopentene")
                ReagentArrow(reagentsImage: r.reagentsImage, label: r.reagents)
                Text("?").font(.largeTitle.bold()).foregroundStyle(.orange).frame(minWidth: 44)
            }
            .frame(maxWidth: .infinity, minHeight: 80)
            .paperCard()

            Text(phase == .build ? "Drag pieces onto the ring. An empty spot is H." : " ")
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)

            board(answer)

            switch phase {
            case .build:
                tray
                HStack(spacing: 10) {
                    Button { placed = [:]; selected = nil } label: {
                        Text("Clear").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    .disabled(placed.isEmpty)
                    PlusWideButton(title: "Check") { check(r, answer) }
                }
            case .wrong(let verdict):
                result(title: "Not quite", ok: false, lines: [answer.hint[verdict] ?? ""], product: nil)
                HStack(spacing: 10) {
                    Button { phase = .build } label: {
                        Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    PlusWideButton(title: "Show answer") { phase = .shown }
                }
            case .right, .shown:
                let title = phase == .shown ? r.name : tries == 1 ? "Correct! \(r.name)" : "Correct on try \(tries): \(r.name)"
                result(title: title, ok: phase == .right, lines: [r.note] + [answer.stereoNote].compactMap { $0 }, product: r)
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
            }
        }
    }

    private func board(_ answer: BuildAnswer) -> some View {
        let showing = phase == .shown
        let border: Color? = switch phase {
        case .right: .green
        case .wrong: .red
        case .shown: .green
        case .build: nil
        }
        return BuildBoard(state: showing ? answer.pieces : placed,
                          pieceColor: showing ? Color(red: 0.05, green: 0.5, blue: 0.2) : .black,
                          showSpots: phase == .build,
                          armed: dragging ?? selected,
                          hover: hover) { slot in tapSpot(slot) }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("build")) } action: { boardFrame = $0 }
            .frame(maxWidth: 420)
            .paperCard(highlight: border)
            .overlay(alignment: .bottomLeading) {
                if showing { Text("Answer").font(.caption.bold()).foregroundStyle(.green).padding(10) }
            }
    }

    private var tray: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) { ForEach(BuildPiece.groups) { tile($0) } }
            HStack(spacing: 8) { ForEach(BuildPiece.bridges) { tile($0) } }
            Text("Bridges go below the two carbons. Cut goes on the bond between them.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func tileFace(_ p: BuildPiece) -> some View {
        VStack(spacing: 0) {
            if p == .cut {
                HStack(spacing: 3) {
                    Image(systemName: "scissors")
                    Text("Cut")
                }
                .font(.headline).foregroundStyle(.black)
                .lineLimit(1).minimumScaleFactor(0.6)
            } else {
                Text(p.rawValue).font(.title3.weight(.semibold)).foregroundStyle(.black)
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
            if let c = p.caption { Text(c).font(.caption2).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.6) }
        }
        .frame(maxWidth: .infinity, minHeight: 50)
        .padding(.horizontal, 2)
    }

    private func tile(_ p: BuildPiece) -> some View {
        tileFace(p)
            .paperCard(highlight: selected == p ? .orange : nil)
            .opacity(dragging == p ? 0.4 : 1)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("build"))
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
            .accessibilityLabel(p.spoken + (p.caption.map { ", \($0)" } ?? ""))
            .accessibilityAddTraits(selected == p ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { selected = selected == p ? nil : p }
    }

    /// The piece under the finger, a little above it so the finger doesn't hide it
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

    private func screenPoint(_ slot: BuildSlot) -> CGPoint {
        // the board sits inside the paper card's 8 pt padding; boardFrame is the board itself
        let k = boardFrame.width / BuildRing.size.width, p = BuildRing.spot(slot, cut: placed[.cut] != nil)
        return CGPoint(x: boardFrame.minX + p.x * k, y: boardFrame.minY + p.y * k)
    }

    private func nearestSpot(for piece: BuildPiece, to point: CGPoint) -> BuildSlot? {
        // the piece is drawn above the finger, so aim with where it is drawn
        let aim = CGPoint(x: point.x, y: point.y - 44)
        return BuildRing.open(placed).filter(piece.fits)
            .map { ($0, hypot(screenPoint($0).x - aim.x, screenPoint($0).y - aim.y)) }
            .filter { $0.1 < 60 }
            .min { $0.1 < $1.1 }?.0
    }

    private func place(_ piece: BuildPiece, _ slot: BuildSlot) {
        guard phase == .build, piece.fits(slot), BuildRing.open(placed).contains(slot) else { return }
        if piece == .cut { placed = [:] }   // opening the ring starts the drawing over
        placed[slot] = piece
        selected = nil
    }

    private func tapSpot(_ slot: BuildSlot) {
        guard phase == .build else { return }
        if let s = selected, s.fits(slot) { place(s, slot) }
        else if slot == .cut && placed[.cut] != nil { placed = [:] }   // un-cut: the ring closes again
        else if placed[slot] != nil { placed[slot] = nil }
    }

    // MARK: Flow

    private func check(_ r: OrgReaction, _ answer: BuildAnswer) {
        tries += 1
        let verdict = answer.grade(placed)
        if tries == 1 {
            mastery.record(r.id, setID: Self.setID, firstTry: verdict == .right)
            if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }   // the free round counts from the first answer
            if verdict == .right { correctCount += 1 }
        }
        selected = nil
        phase = verdict == .right ? .right : .wrong(verdict)
    }

    /// Ten reactions, weakest first, in random order
    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(OrgReaction.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem r08 puts r08 first
        if let first = debugFirstItems().lazy.compactMap(OrgReaction.byID).first(where: { BuildAnswer.all[$0.id] != nil }) {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        placed = [:]
        selected = nil
        tries = 0
        phase = .build
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}
