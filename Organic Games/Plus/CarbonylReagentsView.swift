//
//  CarbonylReagentsView.swift
//  Organic Games
//
//  Organic Games Plus: Name the Reagents: Carbonyls (Ch. 17). The reactant → product from the book's 17.5 summary
//  (the same reactions as Build the Product: Carbonyls), drawn by the app, with an empty arrow. The student taps
//  reagents from one fixed shelf of real Ch. 17 reagents, in order (1, 2, …), then checks. No made-up distractors:
//  every tile is a reagent students actually confuse. Where the book says "NaBH₄ or LiAlH₄", either counts.
//  Hints: too weak (NaBH₄ on esters and acids), too strong (LiAlH₄ where it stops at the aldehyde), the H₃O⁺ workup
//  after a Grignard, hydride vs Grignard, acid vs base for esters.
//  Design approved by Dr. Wallace 2026-12-04.
//

import SwiftUI

// MARK: Model

enum CORgt: String, CaseIterable, Identifiable {
    case nabh4 = "NaBH₄", lialh4 = "LiAlH₄", dibal = "DIBAL-H", latb = "LiAlH(OᵗBu)₃"
    case grig = "CH₃MgBr", lir = "LiR′", h3o = "H₃O⁺", naoh = "NaOH"
    case socl2 = "SOCl₂", rohH = "R′OH, H⁺", rohBase = "R′OH, base", rnh2 = "R′NH₂", ylide = "Ph₃P=CH–R"

    var id: String { rawValue }
    var isHydride: Bool { [.nabh4, .lialh4, .dibal, .latb].contains(self) }
    var spoken: String {
        switch self {
        case .nabh4: return "N a B H 4"
        case .lialh4: return "L i A l H 4"
        case .dibal: return "DIBAL-H"
        case .latb: return "L i A l H, O tert-butyl, 3"
        case .grig: return "C H 3 M g B r"
        case .lir: return "L i R prime"
        case .h3o: return "H 3 O plus"
        case .naoh: return "N a O H"
        case .socl2: return "S O C l 2"
        case .rohH: return "R prime O H with H plus"
        case .rohBase: return "R prime O H with base"
        case .rnh2: return "R prime N H 2"
        case .ylide: return "the ylide, P h 3 P double bond C H R"
        }
    }
}

struct COReagentAnswer {
    let accepted: [[CORgt]]
    var workupOK = false          // the book shows no H₃O⁺ step; adding one still counts
    var hints: [CORgt: String] = [:]   // picking this reagent (as the first step) gets this hint

    func isRight(_ steps: [CORgt]) -> Bool {
        accepted.contains(steps) || (workupOK && steps.last == .h3o && accepted.contains(Array(steps.dropLast())))
    }

    private static let hydride: [CORgt: String] = [
        .grig: "A Grignard adds a carbon. This product only gained an H: which reagent adds H⁻?",
    ]
    private static let alcoholFromCarbonyl = COReagentAnswer(accepted: [[.nabh4], [.lialh4]], workupOK: true, hints: hydride)

    static let all: [String: COReagentAnswer] = [
        "co-a1": COReagentAnswer(accepted: [[.rnh2]]),
        "co-a2": COReagentAnswer(accepted: [[.rnh2]]),
        "co-b": COReagentAnswer(accepted: [[.ylide]]),
        "co-c": COReagentAnswer(accepted: [[.rohH]],
                                hints: [.rohBase: "Acetals need acid: H⁺ helps the OH leave so the second OR′ can add."]),
        "co-d": COReagentAnswer(accepted: [[.rohH]],
                                hints: [.rohBase: "Acetals need acid: H⁺ helps the OH leave so the second OR′ can add."]),
        "co-f": COReagentAnswer(accepted: [[.naoh]]),
        "co-g": COReagentAnswer(accepted: [[.rohH], [.socl2, .rohBase], [.socl2, .rohH]],
                                hints: [.rohBase: "Base just takes the acid's H to make a salt. Fischer esterification needs acid."]),
        "co-h1": COReagentAnswer(accepted: [[.socl2]]),
        "co-h2": COReagentAnswer(accepted: [[.rohBase], [.rohH]]),
        "co-i": COReagentAnswer(accepted: [[.rnh2]]),
        "co-j": COReagentAnswer(accepted: [[.lir], [.lir, .lir], [.lir, .h3o], [.lir, .lir, .h3o]],
                                hints: [.grig: "A Grignard won't do it: the acid's H just destroys it. The book uses an organolithium, LiR′.",
                                        .socl2: "Too far. A Grignard or LiR′ adds twice to an acid chloride, all the way to the 3° alcohol. Stopping at the ketone from an acid chloride takes a Gilman reagent (Ch. 21). From the acid itself, use LiR′."]),
        "co-k1": alcoholFromCarbonyl,
        "co-k2": alcoholFromCarbonyl,
        "co-l": alcoholFromCarbonyl,
        "co-m": COReagentAnswer(accepted: [[.lialh4]], workupOK: true,
                                hints: [.nabh4: "NaBH₄ is too weak to reduce an ester. It takes LiAlH₄.",
                                        .dibal: "DIBAL-H stops at the aldehyde. This product went all the way to the alcohol."]),
        "co-n": COReagentAnswer(accepted: [[.lialh4], [.socl2, .nabh4], [.socl2, .lialh4], [.rohH, .lialh4]], workupOK: true,
                                hints: [.nabh4: "NaBH₄ is too weak to reduce a carboxylic acid. It takes LiAlH₄."]),
        "co-o": COReagentAnswer(accepted: [[.latb], [.dibal]], workupOK: true,
                                hints: [.lialh4: "Too strong. LiAlH₄ goes all the way to the alcohol. Which hydride stops at the aldehyde?",
                                        .nabh4: "Too strong. NaBH₄ takes an acid chloride all the way to the alcohol. Which hydride stops at the aldehyde?"]),
        "co-p1": COReagentAnswer(accepted: [[.rohH], [.socl2, .rohBase], [.socl2, .rohH]],
                                 hints: [.rohBase: "Base just takes the acid's H to make a salt. Fischer esterification needs acid."]),
        "co-p2": COReagentAnswer(accepted: [[.dibal]], workupOK: true,
                                 hints: [.lialh4: "Too strong. LiAlH₄ goes all the way to the alcohol. Which hydride stops at the aldehyde?",
                                         .nabh4: "NaBH₄ is too weak to reduce an ester at all."]),
        "co-r": COReagentAnswer(accepted: [[.grig, .h3o], [.lir, .h3o]]),
        "co-s": COReagentAnswer(accepted: [[.grig, .h3o], [.lir, .h3o]]),
        "co-t": COReagentAnswer(accepted: [[.grig, .h3o], [.grig, .grig, .h3o], [.lir, .h3o], [.lir, .lir, .h3o]]),
        "co-u": COReagentAnswer(accepted: [[.grig, .h3o], [.grig, .grig, .h3o], [.lir, .h3o], [.lir, .lir, .h3o]]),
    ]

    func hint(_ steps: [CORgt], _ r: CORxn) -> String {
        if let first = steps.first, let own = hints[first] { return own }
        let wantsGrignard = accepted.contains { $0.first == .grig }
        if wantsGrignard && (steps == [.grig] || steps == [.lir]) { return "Right reagent. What turns the O⁻ into OH at the end?" }
        if wantsGrignard && steps.first?.isHydride == true {
            return "A hydride adds H. This product gained a CH₃: which reagent adds a carbon?"
        }
        if steps.contains(.h3o) && steps.count == 1 { return "H₃O⁺ is only the workup here. What does the real change?" }
        if steps.count > 1 && accepted.allSatisfy({ $0.count == 1 }) && accepted.contains([steps[0]]) {
            return "Right first step, and that's all it takes. Drop the extra step."
        }
        return "Not quite. Look at what changed from the \(r.startName) to the \(r.productName)."
    }
}

// MARK: Game

struct CarbonylReagentsView: View {
    static let setID = "reagents-carbonyl"
    static var reactions: [CORxn] { CORxn.all.filter { COReagentAnswer.all[$0.id] != nil } }
    static var keys: [String] { reactions.map(\.id) }
    private static let freeKey = "freeRounds.reagents-carbonyl"
    private let roundLength = 10
    private let linkLabel = "Review the Ch. 17 summary in the free textbook"
    private let maxSteps = 3

    private enum Phase: Equatable { case pick, wrong, right, shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.reagents-carbonyl") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [CORxn] = []
    @State private var index = 0
    @State private var steps: [CORgt] = []
    @State private var phase: Phase = .pick
    @State private var tries = 0
    @State private var correctCount = 0
    @State private var showPaywall = false
    @State private var hintText = ""

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 14) {
                    if round.isEmpty && locked {
                        PlusLockedCard(title: "Name the Reagents: Carbonyls", things: "reactions", chapterLabel: linkLabel,
                                       chapterURL: CarbonylBuildView.chapterURL, freeKey: Self.freeKey) { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "reactions",
                                         isPlus: plus.isPlus, chapterLabel: linkLabel, chapterURL: CarbonylBuildView.chapterURL,
                                         next: startRound, paywall: { showPaywall = true }, back: { dismiss() })
                    } else if index < round.count, let answer = COReagentAnswer.all[round[index].id] {
                        question(round[index], answer)
                    }
                }
                .padding()
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .onChange(of: phase) { _, new in
                if new != .pick { withAnimation { proxy.scrollTo("why", anchor: .bottom) } }
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Name the Reagents")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "reactions")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
        .sensoryFeedback(trigger: phase) { _, new in
            switch new {
            case .right: return .success
            case .wrong: return .error
            default: return nil
            }
        }
    }

    // MARK: Question

    private func numbered(_ s: [CORgt]) -> String {
        s.count == 1 ? s[0].rawValue : s.enumerated().map { "\($0.offset + 1)) \($0.element.rawValue)" }.joined(separator: "\n")
    }

    private func question(_ r: CORxn, _ answer: COReagentAnswer) -> some View {
        let border: Color? = switch phase {
        case .right, .shown: .green
        case .wrong: .red
        case .pick: nil
        }
        let arrowText: String = phase == .shown ? r.reagents : steps.isEmpty ? "?" : numbered(steps)
        return VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            HStack(spacing: 6) {
                VStack(spacing: 2) {
                    CarbonylBoard(state: r.start, left: r.left, showSpots: false)
                    Text(r.startName).font(.caption).foregroundStyle(.red).lineLimit(1).minimumScaleFactor(0.7)
                }
                .accessibilityElement(children: .ignore).accessibilityLabel("Starting material: \(r.startName)")
                VStack(spacing: 3) {
                    Text(arrowText)
                        .font(steps.isEmpty && phase != .shown ? .title2.bold() : .caption.weight(.semibold))
                        .foregroundStyle(steps.isEmpty && phase != .shown ? .orange : phase == .shown ? Color(red: 0.05, green: 0.5, blue: 0.2) : .black)
                        .multilineTextAlignment(.center)
                        .fixedSize()
                    Canvas { ctx, size in
                        var p = Path(); p.move(to: CGPoint(x: 0, y: size.height / 2)); p.addLine(to: CGPoint(x: size.width - 2, y: size.height / 2))
                        ctx.stroke(p, with: .color(.black), lineWidth: 1.5)
                        var h = Path(); h.move(to: CGPoint(x: size.width, y: size.height / 2))
                        h.addLine(to: CGPoint(x: size.width - 9, y: size.height / 2 - 4)); h.addLine(to: CGPoint(x: size.width - 9, y: size.height / 2 + 4))
                        h.closeSubpath(); ctx.fill(h, with: .color(.black))
                    }
                    .frame(width: 84, height: 12)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(steps.isEmpty ? "Reagents: not chosen yet" : "Reagents: " + steps.map(\.spoken).joined(separator: ", then "))
                VStack(spacing: 2) {
                    CarbonylBoard(state: r.answer, left: r.left, showSpots: false)
                    Text(r.productName).font(.caption).foregroundStyle(.red).lineLimit(1).minimumScaleFactor(0.7)
                }
                .accessibilityElement(children: .ignore).accessibilityLabel("Product: \(r.productName)")
            }
            .frame(maxWidth: .infinity, minHeight: 90)
            .paperCard(highlight: border)

            switch phase {
            case .pick:
                Text(steps.isEmpty ? "Tap the reagent. For two steps, tap them in order." : "Add a step, or check.")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                shelf
                HStack(spacing: 10) {
                    Button { _ = steps.popLast() } label: {
                        Text("Undo").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    .disabled(steps.isEmpty)
                    PlusWideButton(title: "Check") { check(r, answer) }
                        .disabled(steps.isEmpty)
                        .opacity(steps.isEmpty ? 0.5 : 1)
                }
            case .wrong:
                result(title: "Not quite", ok: false, line: hintText)
                HStack(spacing: 10) {
                    Button { steps = []; phase = .pick } label: {
                        Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    PlusWideButton(title: "Show answer") { phase = .shown }
                }
                .id("why")
            case .right, .shown:
                let title = phase == .shown ? "In the book: \(r.reagents.replacingOccurrences(of: "\n", with: " "))"
                    : tries == 1 ? "Correct!" : "Correct on try \(tries)"
                let other = phase == .right && steps != answer.accepted[0] && Array(steps.dropLast()) != answer.accepted[0]
                result(title: title, ok: phase == .right,
                       line: other ? r.note + "\nThat works too. The book shows: " + r.reagents.replacingOccurrences(of: "\n", with: " ") : r.note)
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    private var shelf: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
            ForEach(CORgt.allCases) { g in
                Button {
                    if steps.count < maxSteps { steps.append(g) }
                } label: {
                    Text(g.rawValue).font(.subheadline.weight(.semibold)).foregroundStyle(.black)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .padding(.horizontal, 4)
                        .paperCard(highlight: steps.contains(g) ? .orange : nil)
                }
                .buttonStyle(.plain)
                .disabled(steps.count >= maxSteps)
                .accessibilityLabel(g.spoken)
            }
        }
    }

    private func result(title: String, ok: Bool, line: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: ok ? "checkmark.circle.fill" : phase == .shown ? "info.circle.fill" : "xmark.circle.fill")
                .font(.headline).foregroundStyle(ok ? .green : phase == .shown ? .orange : .red)
            Text(line).font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
    }

    // MARK: Flow

    private func check(_ r: CORxn, _ answer: COReagentAnswer) {
        tries += 1
        let right = answer.isRight(steps)
        if tries == 1 {
            mastery.record(r.id, setID: Self.setID, firstTry: right)
            if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }   // the free round counts from the first answer
            if right { correctCount += 1 }
        }
        hintText = right ? "" : answer.hint(steps, r)
        phase = right ? .right : .wrong
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(CORxn.byID)
        round = CORxn.spread(Array(order.prefix(roundLength)))
        #if DEBUG   // screenshots and tests: -firstItem co-m puts co-m first
        if let first = debugFirstItems().lazy.compactMap(CORxn.byID).first(where: { COReagentAnswer.all[$0.id] != nil }) {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        steps = []
        tries = 0
        phase = .pick
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}

// MARK: Reaction Tiles (Ch. 17)

extension TilePile {
    /// Ch. 17: "ketone + NaBH₄ or LiAlH₄" ↔ the book's product drawing. Reactions that make the same compound
    /// (the 1° alcohol from an aldehyde, acid chloride, ester or acid) never share a pile.
    /// What a product tile could stand for when R might be CH₃: one alcohol of each class, one ester, per pile
    private static func tileClass(_ r: CORxn) -> String {
        if r.answer.top == .single && r.answer.groups.contains(COPiece.oh.rawValue) && !r.answer.groups.contains(COPiece.orp.rawValue) {
            let carbons = 1 + r.answer.groups.filter { ["R", "R′", "CH₃"].contains($0) }.count
            return "alcohol-\(carbons)"
        }
        if r.answer.top == .oxo, let right = r.answer.pieces[.right], [.orp, .ome].contains(right) { return "ester" }
        return "\(r.left)|\(r.answer.top)|\(r.answer.groups.joined(separator: ","))"
    }

    static var carbonyl: TilePile {
        let reactions = CarbonylReagentsView.reactions
        return TilePile(id: "rxn-tiles-ch17", title: "Reaction Tiles: Ch. 17", chapter: "Ch. 17",
                        chapterURL: CarbonylBuildView.chapterURL,
                        pairs: reactions.map { r in
                            let reagents = r.reagents.contains(")") ? r.reagents : r.reagents.replacingOccurrences(of: "\n", with: ", ")
                            return Pair(key: r.id, a: .text("\(r.startName)\n+ \(reagents)"),
                                        b: .image(r.productImage, label: r.productName),
                                        answerKey: tileClass(r),
                                        promptKey: r.id)
                        },
                        maxPairs: 8)
    }
}
