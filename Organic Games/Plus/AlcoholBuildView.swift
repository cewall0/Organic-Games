//
//  AlcoholBuildView.swift
//  Organic Games
//
//  Organic Games Plus: Build the Product: Alcohols (Ch. 14). The book's 14.10 reaction summary: the alkoxide (a),
//  OH to Cl, Br, I, OTs and OMs for 1°, 2° and 3° alcohols (d–r), and oxidation with PCC (u–w) and
//  Na₂Cr₂O₇/H₂SO₄ (x–z). The board is the carbinol carbon: R on the left, the OH up, and below and to the right
//  H or R depending on the class. First the student says whether the top stays a single bond or becomes C=O;
//  then pieces go on the spots (the OH spot, and for a 1° alcohol the H on the right, which becomes OH in an acid).
//  A 3° alcohol can't be oxidized: the answer is the No reaction button.
//  Hints follow the book: which atom the reagent brings, PCC stops at the aldehyde, chromic acid keeps going to the
//  acid, a 3° alcohol has no H on the carbinol carbon to lose. After answering, the book's own product drawing appears.
//  Chad asked for it to be built 2026-12-04 ("just build it").
//

import SwiftUI

// MARK: Model

enum ALTop: String, CaseIterable {
    case single, oxo

    var caption: String { self == .single ? "stays single" : "becomes C=O" }
    var spoken: String { self == .single ? "the top bond stays single" : "the top becomes C double bond O" }
}

enum ALSlot: String, CaseIterable {
    case up, right

    var spoken: String { self == .up ? "top spot" : "right spot" }
}

enum ALPiece: String, CaseIterable, Identifiable {
    case oh = "OH", cl = "Cl", br = "Br", i = "I"
    case ots = "OTs", oms = "OMs", salt = "O⁻ Na⁺", h = "H"

    var id: String { rawValue }
    static let row1: [ALPiece] = [.oh, .cl, .br, .i]
    static let row2: [ALPiece] = [.ots, .oms, .salt, .h]

    var spoken: String {
        switch self {
        case .oh: return "O H"
        case .cl: return "chlorine"
        case .br: return "bromine"
        case .i: return "iodine"
        case .ots: return "O T s, tosylate"
        case .oms: return "O M s, mesylate"
        case .salt: return "O minus, N A plus"
        case .h: return "H"
        }
    }
}

struct ALState: Equatable {
    var degree = 1            // 1°, 2° or 3° alcohol: fixes what is drawn on the right and below
    var top: ALTop = .single
    var pieces: [ALSlot: ALPiece] = [:]

    /// The spots: the top while it's a single bond, and the right for a 1° alcohol (its H can become an acid's OH)
    var open: [ALSlot] { (top == .single ? [.up] : []) + (degree == 1 ? [.right] : []) }
    static func alcohol(_ degree: Int) -> ALState {
        ALState(degree: degree, top: .single, pieces: degree == 1 ? [.up: .oh, .right: .h] : [.up: .oh])
    }
}

struct ALRxn: Identifiable {
    let id: String
    let degree: Int
    let reagents: String
    let spoken: String          // the reagents, for VoiceOver
    let short: String           // the reagent in a hint: "SOCl₂"
    let answer: ALState
    let productImage: String
    let productName: String
    let note: String
    var noReaction = false      // the answer is the No reaction button

    var start: ALState { .alcohol(degree) }
    var startName: String { "\(degree)° alcohol" }
    /// Reactions with the same reagent type share a family, so a round doesn't give two in a row
    var family: String {
        if reagents == "PCC" { return "pcc" }
        if short == "Na₂Cr₂O₇" { return "chromic" }
        return answer.pieces[.up]?.rawValue ?? id
    }

    enum Verdict { case right, empty, unchanged, noReaction, reacts, noH, notOxidized, notOxidation, tooFar, notFarEnough, wrongRight, keptOH, wrongUp }

    /// `none`: the student tapped No reaction
    func grade(_ s: ALState, none: Bool = false) -> Verdict {
        if none { return noReaction ? .right : .reacts }
        if s == start { return .unchanged }
        if noReaction { return s.top == .oxo ? .noH : .noReaction }
        if s.open.contains(where: { s.pieces[$0] == nil }) { return .empty }
        if answer.top == .oxo {
            if s.top == .single { return .notOxidized }
            if s.pieces[.right] == answer.pieces[.right] { return .right }
            if answer.pieces[.right] == .oh && s.pieces[.right] == .h { return .notFarEnough }
            if answer.pieces[.right] == .h && s.pieces[.right] == .oh { return .tooFar }
            return .wrongRight
        }
        if s.top == .oxo { return .notOxidation }
        if s.pieces[.right] != answer.pieces[.right] { return .wrongRight }
        if s.pieces[.up] == answer.pieces[.up] { return .right }
        if s.pieces[.up] == .oh { return .keptOH }
        return .wrongUp
    }

    func hint(_ v: Verdict) -> String {
        let salt = answer.pieces[.up] == .salt
        switch v {
        case .empty: return "Fill every spot. An empty spot needs a piece, even if it's H."
        case .unchanged: return "That's still the starting alcohol. Build the product, or tap No reaction if nothing happens."
        case .noReaction: return "Look at the carbon with the OH. Does it have an H to lose?"
        case .noH: return "A 3° alcohol has no H on the carbon with the OH. It can't lose two H atoms, so it can't be oxidized."
        case .reacts: return "This one does react. What does \(short) do to the \(startName)?"
        case .notOxidized: return "\(short) is an oxidizer: the alcohol loses two H atoms, and the C–O becomes C=O."
        case .notOxidation:
            return salt ? "No oxidation here: the carbon keeps its single bonds. Only the O–H changes."
                        : "No oxidation here: the carbon keeps its single bonds. \(short) swaps the OH for a new group."
        case .tooFar: return "Too far. PCC is a weak oxidizer: a 1° alcohol stops at the aldehyde."
        case .notFarEnough: return "Not far enough. Na₂Cr₂O₇ with H₂SO₄ (chromic acid) is a strong oxidizer: the aldehyde keeps going to the carboxylic acid."
        case .wrongRight:
            return answer.top == .oxo ? "Right C=O. Now look again at the group on the right."
                                      : "Only the OH changes here. The H on the right stays."
        case .keptOH:
            return salt ? "The O stays, but the H on it doesn't. What does Na take off?"
                        : "The OH doesn't stay. What does \(short) turn it into?"
        case .wrongUp:
            return salt ? "Na takes the H off the O. What's left on the oxygen?"
                        : "Look at the reagent again. What does \(short) put where the OH was?"
        case .right: return ""
        }
    }

    private static func swap(_ degree: Int, _ to: ALPiece) -> ALState {
        var s = ALState.alcohol(degree); s.pieces[.up] = to; return s
    }
    private static func oxo(_ degree: Int, _ right: ALPiece? = nil) -> ALState {
        ALState(degree: degree, top: .oxo, pieces: right.map { [.right: $0] } ?? [:])
    }
    private static let chromic = "Na₂Cr₂O₇\nH₂SO₄"
    private static let chromicSpoken = "N a 2 C r 2 O 7, H 2 S O 4"
    private static let degreeWord = [1: "1°", 2: "2°", 3: "3°"]

    private static func halide(_ id: String, _ degree: Int, _ reagents: String, _ spoken: String, _ short: String,
                               _ x: ALPiece, _ name: String, _ why: String) -> ALRxn {
        ALRxn(id: id, degree: degree, reagents: reagents, spoken: spoken, short: short, answer: swap(degree, x),
              productImage: id, productName: "\(degreeWord[degree]!) \(name)", note: why)
    }

    private static let pX = "For 1° and 2° alcohols the book uses SOCl₂, PBr₃ and P/I₂: no carbocation forms, so no rearrangements."
    private static let tX = "3° alcohols react with HCl, HBr or HI (through a carbocation) to make the alkyl halide."
    private static let ts = "Tosyl chloride and pyridine turn the OH into a tosylate, a great leaving group (even better than Cl⁻ or Br⁻)."
    private static let ms = "Mesyl chloride and pyridine turn the OH into a mesylate, a great leaving group (even better than Cl⁻ or Br⁻)."

    static let all: [ALRxn] = [
        // a) alkoxide
        ALRxn(id: "al-a", degree: 1, reagents: "Na\n(or NaH, K, KH)", spoken: "N a, or N a H, K, or K H", short: "Na",
              answer: swap(1, .salt), productImage: "al-a", productName: "alkoxide",
              note: "Alkoxide: Na takes the H off the O, leaving O⁻ Na⁺. The C–O bond doesn't change."),
        // d–l) halides
        halide("al-d", 1, "SOCl₂", "S O C l 2, thionyl chloride", "SOCl₂", .cl, "alkyl chloride", "Alkyl chloride: SOCl₂ swaps the OH for Cl. " + pX),
        halide("al-e", 2, "SOCl₂", "S O C l 2, thionyl chloride", "SOCl₂", .cl, "alkyl chloride", "Alkyl chloride: SOCl₂ swaps the OH for Cl. " + pX),
        halide("al-f", 3, "HCl\nor Lucas reagent\n(HCl, ZnCl₂)", "H C l, or the Lucas reagent, H C l with Z n C l 2", "HCl",
               .cl, "alkyl chloride", "Alkyl chloride: HCl swaps the OH for Cl. " + tX),
        halide("al-g", 1, "PBr₃", "P B r 3", "PBr₃", .br, "alkyl bromide", "Alkyl bromide: PBr₃ swaps the OH for Br. " + pX),
        halide("al-h", 2, "PBr₃", "P B r 3", "PBr₃", .br, "alkyl bromide", "Alkyl bromide: PBr₃ swaps the OH for Br. " + pX),
        halide("al-i", 3, "HBr", "H B r", "HBr", .br, "alkyl bromide", "Alkyl bromide: HBr swaps the OH for Br. " + tX),
        halide("al-j", 1, "P/I₂", "P and I 2", "P/I₂", .i, "alkyl iodide", "Alkyl iodide: P/I₂ swaps the OH for I. " + pX),
        halide("al-k", 2, "P/I₂", "P and I 2", "P/I₂", .i, "alkyl iodide", "Alkyl iodide: P/I₂ swaps the OH for I. " + pX),
        halide("al-l", 3, "HI", "H I", "HI", .i, "alkyl iodide", "Alkyl iodide: HI swaps the OH for I. " + tX),
        // m–r) sulfonates
        halide("al-m", 1, "TsCl\npyridine", "T s C l, pyridine", "TsCl", .ots, "tosylate", "Tosylate: " + ts),
        halide("al-n", 2, "TsCl\npyridine", "T s C l, pyridine", "TsCl", .ots, "tosylate", "Tosylate: " + ts),
        halide("al-o", 3, "TsCl\npyridine", "T s C l, pyridine", "TsCl", .ots, "tosylate", "Tosylate: " + ts + " It works for 3° alcohols too."),
        halide("al-p", 1, "MsCl\npyridine", "M s C l, pyridine", "MsCl", .oms, "mesylate", "Mesylate: " + ms),
        halide("al-q", 2, "MsCl\npyridine", "M s C l, pyridine", "MsCl", .oms, "mesylate", "Mesylate: " + ms),
        halide("al-r", 3, "MsCl\npyridine", "M s C l, pyridine", "MsCl", .oms, "mesylate", "Mesylate: " + ms + " It works for 3° alcohols too."),
        // u–w) PCC, a weak oxidizer
        ALRxn(id: "al-u", degree: 1, reagents: "PCC", spoken: "P C C", short: "PCC", answer: oxo(1, .h),
              productImage: "al-u", productName: "aldehyde",
              note: "Aldehyde: the alcohol loses two H atoms (1 C–O bond → 2). PCC is a weak oxidizer, so it stops at the aldehyde."),
        ALRxn(id: "al-v", degree: 2, reagents: "PCC", spoken: "P C C", short: "PCC", answer: oxo(2),
              productImage: "al-v", productName: "ketone",
              note: "Ketone: the alcohol loses two H atoms (1 C–O bond → 2). Ketones can't be oxidized further."),
        ALRxn(id: "al-w", degree: 3, reagents: "PCC", spoken: "P C C", short: "PCC", answer: .alcohol(3),
              productImage: "", productName: "no reaction",
              note: "No reaction: a 3° alcohol has no H on the carbon with the OH, so it can't lose two H atoms. It can't be oxidized.",
              noReaction: true),
        // x–z) chromic acid, a strong oxidizer
        ALRxn(id: "al-x", degree: 1, reagents: chromic, spoken: chromicSpoken, short: "Na₂Cr₂O₇", answer: oxo(1, .oh),
              productImage: "al-x", productName: "carboxylic acid",
              note: "Carboxylic acid: chromic acid is a strong oxidizer. The 1° alcohol goes to the aldehyde, and the aldehyde's C–H gets an O inserted (3 C–O bonds)."),
        ALRxn(id: "al-y", degree: 2, reagents: chromic, spoken: chromicSpoken, short: "Na₂Cr₂O₇", answer: oxo(2),
              productImage: "al-y", productName: "ketone",
              note: "Ketone: the alcohol loses two H atoms. Even chromic acid stops here: a ketone has no C–H on the carbonyl carbon."),
        ALRxn(id: "al-z", degree: 3, reagents: chromic, spoken: chromicSpoken, short: "Na₂Cr₂O₇", answer: .alcohol(3),
              productImage: "", productName: "no reaction",
              note: "No reaction: even a strong oxidizer can't oxidize a 3° alcohol. There's no H on the carbon with the OH to lose.",
              noReaction: true),
    ]

    static func byID(_ id: String) -> ALRxn? { all.first { $0.id == id } }

    /// Shuffles a round so the same reagent family never comes twice in a row (when that's possible)
    static func spread(_ items: [ALRxn]) -> [ALRxn] {
        var left = items.shuffled(), out: [ALRxn] = []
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

/// The carbinol carbon in a 440 × 260 design space: R on the left, the OH up, H or R on the right and below
enum ALLayout {
    static let size = CGSize(width: 440, height: 260)
    static let c = CGPoint(x: 190, y: 140)

    static func spot(_ slot: ALSlot) -> CGPoint {
        slot == .up ? CGPoint(x: c.x, y: 44) : CGPoint(x: 296, y: c.y)
    }
}

struct AlcoholBoard: View {
    let state: ALState
    var pieceColor: Color = .black
    var showSpots = true
    var armed: ALPiece? = nil
    var hover: ALSlot? = nil
    var tap: (ALSlot) -> Void = { _ in }

    private let ink = Color.black
    private let font: CGFloat = 36

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / ALLayout.size.width
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in
                    ctx.scaleBy(x: k, y: k)
                    draw(&ctx)
                }
                if showSpots {
                    ForEach(state.open, id: \.self) { slot in
                        let p = ALLayout.spot(slot)
                        spotView(slot).position(x: p.x * k, y: p.y * k)
                    }
                }
            }
        }
        .aspectRatio(ALLayout.size.width / ALLayout.size.height, contentMode: .fit)
        .accessibilityElement(children: .contain)
    }

    private func spotView(_ slot: ALSlot) -> some View {
        let filled = state.pieces[slot]
        return Button { tap(slot) } label: {
            Circle()
                .fill(Color.orange.opacity(hover == slot ? 0.35 : armed != nil ? 0.18 : filled == nil ? 0.08 : 0.001))
                .overlay(Circle().stroke(Color.orange.opacity(filled == nil || hover == slot ? 0.9 : 0),
                                         style: StrokeStyle(lineWidth: hover == slot ? 3 : 1.6, dash: hover == slot ? [] : [5, 4])))
                .frame(width: 50, height: 50)
                .contentShape(Circle().inset(by: -6))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(slot.spoken): \(filled?.spoken ?? "empty")")
        .accessibilityHint(armed != nil ? "Places the selected piece" : filled != nil ? "Removes the piece" : "Select a piece first")
    }

    private func line(_ ctx: inout GraphicsContext, _ a: CGPoint, _ b: CGPoint, _ color: Color? = nil) {
        var p = Path(); p.move(to: a); p.addLine(to: b)
        ctx.stroke(p, with: .color(color ?? ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))
    }
    private func text(_ ctx: inout GraphicsContext, _ s: String, _ p: CGPoint, _ color: Color? = nil, anchor: UnitPoint = .center) {
        ctx.draw(Text(s).font(.system(size: font)).foregroundStyle(color ?? ink), at: p, anchor: anchor)
    }
    private func color(_ slot: ALSlot) -> Color? { state.pieces[slot] == nil ? nil : pieceColor }

    private func draw(_ ctx: inout GraphicsContext) {
        let c = ALLayout.c
        text(&ctx, "R", CGPoint(x: 82, y: c.y))
        line(&ctx, CGPoint(x: 104, y: c.y), CGPoint(x: c.x - 18, y: c.y))
        text(&ctx, "C", c)
        // right: a spot on a 1° alcohol (its H), otherwise R
        if state.degree == 1 {
            line(&ctx, CGPoint(x: c.x + 18, y: c.y), CGPoint(x: 258, y: c.y), color(.right))
            if let p = state.pieces[.right] { text(&ctx, p.rawValue, CGPoint(x: 266, y: c.y), pieceColor, anchor: .leading) }
        } else {
            line(&ctx, CGPoint(x: c.x + 18, y: c.y), CGPoint(x: 258, y: c.y))
            text(&ctx, "R", CGPoint(x: 266, y: c.y), anchor: .leading)
        }
        // below: the carbinol H of a 1° or 2° alcohol, which leaves when it's oxidized; R on a 3° alcohol
        if state.degree == 3 || state.top == .single {
            line(&ctx, CGPoint(x: c.x, y: c.y + 22), CGPoint(x: c.x, y: 210))
            text(&ctx, state.degree == 3 ? "R" : "H", CGPoint(x: c.x, y: 236))
        }
        if state.top == .single {
            line(&ctx, CGPoint(x: c.x, y: c.y - 22), CGPoint(x: c.x, y: 70), color(.up))
            if let p = state.pieces[.up] { text(&ctx, p.rawValue, ALLayout.spot(.up), pieceColor) }
        } else {
            for dx: CGFloat in [-6, 6] { line(&ctx, CGPoint(x: c.x + dx, y: c.y - 22), CGPoint(x: c.x + dx, y: 76)) }
            text(&ctx, "O", CGPoint(x: c.x, y: 52))
        }
    }
}

// MARK: Game

struct AlcoholBuildView: View {
    static let setID = "build-alcohol"
    static var keys: [String] { ALRxn.all.map(\.id) }
    static let chapterURL = URL(string: "https://organicchemistryguide.com/alcohol-reaction-summary/")!
    private static let freeKey = "freeRounds.build-alcohol"
    private let roundLength = 10
    private let linkLabel = "Review the Ch. 14 summary in the free textbook"

    private enum Phase: Equatable { case build, wrong(ALRxn.Verdict), right, shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.build-alcohol") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [ALRxn] = []
    @State private var index = 0
    @State private var state = ALState()
    @State private var selected: ALPiece?
    @State private var phase: Phase = .build
    @State private var tries = 0
    @State private var correctCount = 0
    @State private var showPaywall = false
    @State private var dragging: ALPiece?
    @State private var dragPoint: CGPoint = .zero
    @State private var hover: ALSlot?
    @State private var boardFrame: CGRect = .zero

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 14) {
                    if round.isEmpty && locked {
                        PlusLockedCard(title: "Build the Product: Alcohols", things: "reactions", chapterLabel: linkLabel,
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
                .coordinateSpace(.named("alcohol"))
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

    private func question(_ r: ALRxn) -> some View {
        VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            HStack(spacing: 8) {
                VStack(spacing: 2) {
                    AlcoholBoard(state: r.start, showSpots: false).frame(width: 130)
                    Text(r.startName).font(.caption).foregroundStyle(.red)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Starting material: \(r.startName)")
                ReagentArrow(reagentsImage: nil, label: r.spoken, reagentsText: r.reagents)
                    .accessibilityElement(children: .ignore).accessibilityLabel("Reagents: \(r.spoken)")
                Text("?").font(.largeTitle.bold()).foregroundStyle(.orange).frame(minWidth: 36)
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .paperCard()

            if phase == .build {
                VStack(spacing: 6) {
                    Text("1. Does the top stay a single bond, or become C=O?").font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.center)
                    topPicker
                }
                Text("2. Drag a piece onto each spot. Every spot needs one, even H.")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }

            board(r)

            switch phase {
            case .build:
                tray
                HStack(spacing: 10) {
                    Button { state = r.start; selected = nil } label: {
                        Text("Start over").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    .disabled(state == r.start)
                    Button { check(r, none: true) } label: {
                        Text("No reaction").font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    PlusWideButton(title: "Check") { check(r) }
                }
            case .wrong(let verdict):
                result(title: "Not quite", ok: false, lines: [r.hint(verdict)], product: nil)
                HStack(spacing: 10) {
                    Button { phase = .build } label: {
                        Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    PlusWideButton(title: "Show answer") { phase = .shown }
                }
                .id("why")
            case .right, .shown:
                let title = phase == .shown ? r.productName.capitalizedFirst : tries == 1 ? "Correct!" : "Correct on try \(tries)"
                result(title: title, ok: phase == .right, lines: [r.note], product: r.noReaction ? nil : r)
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    private var topPicker: some View {
        HStack(spacing: 8) {
            ForEach(ALTop.allCases, id: \.self) { t in
                let on = state.top == t
                Button {
                    guard t != state.top else { return }
                    state.pieces[.up] = nil      // a new top starts empty: the OH has to be put back on purpose
                    state.top = t
                    selected = nil
                } label: {
                    VStack(spacing: 0) {
                        topIcon(t, on ? .white : .black)
                        Text(t.caption).font(.caption2).lineLimit(1).minimumScaleFactor(0.6)
                            .foregroundStyle(on ? .white.opacity(0.9) : .secondary)
                    }
                    .foregroundStyle(on ? .white : .black)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .padding(.horizontal, 2)
                    .background(RoundedRectangle(cornerRadius: 12).fill(on ? Color.orange : .white))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(on ? Color.orange : .black.opacity(0.12)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t.spoken)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .frame(maxWidth: 320)
    }

    /// A C with a single bond up, or with O double-bonded on top
    private func topIcon(_ t: ALTop, _ color: Color) -> some View {
        VStack(spacing: 1) {
            if t == .oxo { Text("O").font(.caption.weight(.bold)).frame(height: 11) }
            HStack(spacing: 3) {
                Rectangle().fill(color).frame(width: 2.5, height: t == .oxo ? 7 : 11)
                if t == .oxo { Rectangle().fill(color).frame(width: 2.5, height: 7) }
            }
            Text("C").font(.subheadline.weight(.bold)).frame(height: 14)
        }
        .foregroundStyle(color)
        .frame(height: 34)
    }

    private func board(_ r: ALRxn) -> some View {
        let showing = phase == .shown || (phase == .right && r.noReaction)   // no reaction: back to the starting material
        let border: Color? = switch phase {
        case .right, .shown: .green
        case .wrong: .red
        case .build: nil
        }
        return AlcoholBoard(state: showing ? r.answer : state,
                            pieceColor: showing ? Color(red: 0.05, green: 0.5, blue: 0.2) : .black,
                            showSpots: phase == .build,
                            armed: dragging ?? selected,
                            hover: hover,
                            tap: { tapSpot($0) })
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("alcohol")) } action: { boardFrame = $0 }
            .frame(maxWidth: 400)
            .paperCard(highlight: border)
            .overlay(alignment: .bottomLeading) {
                if showing { Text("Answer").font(.caption.bold()).foregroundStyle(.green).padding(10) }
            }
    }

    private var tray: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) { ForEach(ALPiece.row1) { tile($0) } }
            HStack(spacing: 8) { ForEach(ALPiece.row2) { tile($0) } }
        }
    }

    private func tileFace(_ p: ALPiece) -> some View {
        Text(p.rawValue).font(.title3.weight(.semibold)).foregroundStyle(.black)
            .lineLimit(1).minimumScaleFactor(0.5)
            .frame(maxWidth: .infinity, minHeight: 46)
            .padding(.horizontal, 2)
    }

    private func tile(_ p: ALPiece) -> some View {
        tileFace(p)
            .paperCard(highlight: selected == p ? .orange : nil)
            .opacity(dragging == p ? 0.4 : 1)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("alcohol"))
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

    private func result(title: String, ok: Bool, lines: [String], product: ALRxn?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: ok ? "checkmark.circle.fill" : phase == .shown ? "info.circle.fill" : "xmark.circle.fill")
                .font(.headline).foregroundStyle(ok ? .green : phase == .shown ? .orange : .red)
            ForEach(lines, id: \.self) { Text($0).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
            if let product {
                HStack(spacing: 10) {
                    Text("In the book:").font(.caption).foregroundStyle(.secondary)
                    VStack(spacing: 2) {
                        StructureImage(name: product.productImage, label: product.productName)
                        Text(product.productName).font(.caption).foregroundStyle(.red)
                    }
                    .paperCard()
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
    }

    // MARK: Placing

    private func screenPoint(_ slot: ALSlot) -> CGPoint {
        let k = boardFrame.width / ALLayout.size.width, p = ALLayout.spot(slot)
        return CGPoint(x: boardFrame.minX + p.x * k, y: boardFrame.minY + p.y * k)
    }

    private func nearestSpot(to point: CGPoint) -> ALSlot? {
        let aim = CGPoint(x: point.x, y: point.y - 44)   // the piece is drawn above the finger
        return state.open
            .map { ($0, hypot(screenPoint($0).x - aim.x, screenPoint($0).y - aim.y)) }
            .filter { $0.1 < 60 }
            .min { $0.1 < $1.1 }?.0
    }

    private func place(_ piece: ALPiece, _ slot: ALSlot) {
        guard phase == .build, state.open.contains(slot) else { return }
        state.pieces[slot] = piece
        selected = nil
    }

    private func tapSpot(_ slot: ALSlot) {
        guard phase == .build else { return }
        if let s = selected { place(s, slot) }
        else if state.pieces[slot] != nil { state.pieces[slot] = nil }
    }

    // MARK: Flow

    private func check(_ r: ALRxn, none: Bool = false) {
        let verdict = r.grade(state, none: none)
        if verdict == .empty || verdict == .unchanged { phase = .wrong(verdict); return }   // not a try: nothing to grade yet
        tries += 1
        if tries == 1 {
            mastery.record(r.id, setID: Self.setID, firstTry: verdict == .right)
            if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }   // the free round counts from the first answer
            if verdict == .right { correctCount += 1 }
        }
        selected = nil
        phase = verdict == .right ? .right : .wrong(verdict)
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(ALRxn.byID)
        round = ALRxn.spread(Array(order.prefix(roundLength)))
        #if DEBUG   // screenshots and tests: -firstItem al-x puts al-x first
        if let first = debugFirstItems().lazy.compactMap(ALRxn.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        state = index < round.count ? round[index].start : ALState()
        selected = nil
        tries = 0
        phase = .build
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
