//
//  ReactionQuizView.swift
//  Organic Games
//
//  Organic Games Plus: multiple-choice questions on one chapter's reaction summary (Ch. 9, 10 or 11).
//  Predict the Product: starting material and reagents shown, pick the product from four drawings.
//  Name the Reagents: starting material and product shown, pick the reagents.
//  Metathesis and polymerization are left out of both for now: each starts from its own compound, so the
//  wrong answers were unrelated skeletons (and every metathesis uses Grubbs catalyst).
//  Choices come from the same starting material when possible and never include a second right answer.
//  Rounds of 10, weakest reactions first. Without Plus, the first round is free.
//

import SwiftUI

struct ReactionQuizView: View {
    enum Mode {
        case product, reagents

        var title: String { self == .product ? "Predict the Product" : "Name the Reagents" }
        var prompt: String { self == .product ? "What's the product?" : "Which reagents?" }

        /// Ch. 11 keeps its original IDs, so saved mastery carries over
        func setID(_ chapter: ReactionChapter) -> String {
            let base = self == .product ? "rxn-predict" : "rxn-reagents"
            return chapter == .ch11 ? base : "\(base)-ch\(chapter.rawValue)"
        }

        func reactions(_ chapter: ReactionChapter) -> [OrgReaction] {
            chapter.reactions.filter { $0.group != .metathesis }
        }
    }

    let mode: Mode
    let chapter: ReactionChapter
    private let roundLength = 10

    @Environment(\.dismiss) private var dismiss
    @AppStorage private var freeRoundsUsed: Int
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [OrgReaction] = []
    @State private var choices: [OrgReaction] = []
    @State private var index = 0
    @State private var picked: OrgReaction?
    @State private var correctCount = 0
    @State private var showPaywall = false

    init(mode: Mode, chapter: ReactionChapter = .ch11) {
        self.mode = mode
        self.chapter = chapter
        _freeRoundsUsed = AppStorage(wrappedValue: 0, "freeRounds.\(mode.setID(chapter))")
    }

    private var setID: String { mode.setID(chapter) }
    private var keys: [String] { mode.reactions(chapter).map(\.id) }
    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if round.isEmpty && locked {   // came back after using the free round
                    lockedCard
                } else if roundDone {
                    summary
                } else if index < round.count {
                    question(round[index])
                }
            }
            .padding()
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(mode.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "reactions")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
    }

    // MARK: Question

    private func question(_ r: OrgReaction) -> some View {
        VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            // The answer is marked in the choices below; it stays a "?" here so nothing gets squeezed
            HStack(spacing: 8) {
                StructureImage(name: r.smImage, label: "Starting material")
                if mode == .product {
                    ReagentArrow(reagentsImage: r.reagentsImage, reversible: r.reversible, label: r.reagents)
                    Text("?").font(.largeTitle.bold()).foregroundStyle(.orange).frame(minWidth: 50)
                } else {
                    ReagentArrow(reagentsImage: nil, reversible: r.reversible)
                    StructureImage(name: r.productImage, label: r.productName)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 90)
            .paperCard()
            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)

            Text(mode.prompt).font(.headline)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(choices) { c in
                    Button { answer(c, for: r) } label: {
                        Group {
                            if mode == .product {
                                StructureImage(name: c.productImage, scale: 1.1, label: c.productName)
                            } else {
                                StructureImage(name: c.reagentsImage, scale: 1.1, label: c.reagents)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: mode == .product ? 96 : 72, maxHeight: mode == .product ? 96 : 72)
                        .paperCard(highlight: highlight(c, answer: r))
                    }
                    .buttonStyle(.plain)   // taps after answering are ignored in answer()
                }
            }
            if let picked {
                let right = isRight(picked, for: r)
                VStack(alignment: .leading, spacing: 6) {
                    Label(right ? "Correct! \(r.name)" : r.name,
                          systemImage: right ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(right ? .green : .red)
                    Text(r.note).font(.subheadline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
                wideButton(index + 1 < round.count ? "Next" : "Finish round") { next() }
            }
        }
    }

    /// The answer itself, or (for the product) another drawing of the same compound
    private func isRight(_ c: OrgReaction, for r: OrgReaction) -> Bool {
        mode == .product ? c.productName == r.productName : c.id == r.id
    }

    private func highlight(_ c: OrgReaction, answer r: OrgReaction) -> Color? {
        guard let picked else { return nil }
        if isRight(c, for: r) { return .green }
        if c.id == picked.id { return .red }
        return nil
    }

    // MARK: Summary and locked

    private var summary: some View {
        let done = mastery.masteredCount(setID: setID, keys: keys)
        return VStack(spacing: 16) {
            Image(systemName: correctCount >= round.count - 2 ? "star.circle.fill" : "checkmark.seal.fill")
                .font(.system(size: 56)).foregroundStyle(.orange)
            Text("\(correctCount) of \(round.count) right").font(.title.bold())
            Text("Mastered \(done) of \(keys.count) reactions").font(.headline).foregroundStyle(.secondary)
            ProgressView(value: Double(done), total: Double(keys.count)).tint(.orange)
            MasteryRule()
            if plus.isPlus {
                wideButton("Next round") { startRound() }
            } else {
                FreeRoundPitch(correct: correctCount, total: round.count, things: "reactions")
                wideButton("See Plus plans") { showPaywall = true }
            }
            Link("Review the Ch. \(chapter.rawValue) summary in the free textbook", destination: chapter.url).font(.subheadline)
            Button("Back to games") { dismiss() }.font(.subheadline)
        }
        .padding(.top, 30)
        .rateAfterStrongRound(correct: correctCount, total: round.count)
    }

    private var lockedCard: some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.circle.fill").font(.system(size: 56)).foregroundStyle(.orange)
            Text("Keep practicing with Plus").font(.title2.bold())
            Text("You've used this week's free round of \(mode.title). Plus unlocks every round, tracks what you've mastered and drills the reactions you miss.")
                .multilineTextAlignment(.center).font(.subheadline)
            FreeRoundReturn(key: "freeRounds.\(setID)")
            wideButton("See Plus plans") { showPaywall = true }
            Link("Review the Ch. \(chapter.rawValue) summary in the free textbook", destination: chapter.url).font(.subheadline)
        }
        .padding(.top, 40)
    }

    private func wideButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.headline).frame(maxWidth: .infinity, minHeight: 48)
        }
        .buttonStyle(.borderedProminent)
        .tint(.orange)
    }

    // MARK: Flow

    /// Ten reactions, weakest first, in random order
    private func startRound() {
        let order = mastery.practiceOrder(setID: setID, keys: keys).compactMap(OrgReaction.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem <id> goes first
        if let first = debugFirstItems().lazy.compactMap({ id in mode.reactions(chapter).first { $0.id == id } }).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        picked = nil
        makeChoices()
    }

    private func makeChoices() {
        guard index < round.count else { return }
        let r = round[index]
        choices = ([r] + (mode == .product ? r.distractors(3) : r.reagentDistractors(3))).shuffled()
    }

    private func answer(_ c: OrgReaction, for r: OrgReaction) {
        guard picked == nil else { return }
        picked = c
        let right = isRight(c, for: r)
        if right { correctCount += 1 }
        mastery.record(r.id, setID: setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }   // the free round counts from the first answer, so leaving early doesn't save it
    }

    private func next() {
        picked = nil
        index += 1
        makeChoices()
    }
}
