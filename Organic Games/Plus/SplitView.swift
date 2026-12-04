//
//  SplitView.swift
//  Organic Games Plus: ¹H Splitting (Ch. 12.7). A book drawing with one carbon's H's
//  circled; pick the multiplicity by the N+1 rule. Names follow the book's Pascal
//  triangle (singlet…septet) plus multiplet for benzene-ring H's. No OH items: OH H's
//  may or may not couple (Ch. 12.8), Chad 2026-12-04. Data in SplitData.swift.
//

import SwiftUI

enum SplitPattern: String, CaseIterable {
    case singlet, doublet, triplet, quartet, quintet, sextet, septet, multiplet
    var label: String { rawValue.capitalized }
}

struct SplitItem: Identifiable {
    let id: String
    let pattern: SplitPattern
    let why: String
    var image: String { "nmr-split-\(id)" }
    static func byID(_ id: String) -> SplitItem? { all.first { $0.id == id } }
}

struct SplitView: View {
    static let setID = "nmr-split"
    static var keys: [String] { SplitItem.all.map(\.id) }
    static let chapterURL = URL(string: "https://organicchemistryguide.com/1h-nmr-splitting-patterns/")!
    private let roundLength = 10
    private let label = "Review splitting (Ch. 12) in the free textbook"

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.nmr-split") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [SplitItem] = []
    @State private var index = 0
    @State private var picked: SplitPattern?
    @State private var correctCount = 0
    @State private var showPaywall = false

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(spacing: 14) {
                if round.isEmpty && locked {
                    PlusLockedCard(title: "¹H Splitting", things: "hydrogens", chapterLabel: label,
                                   chapterURL: Self.chapterURL, freeKey: "freeRounds.nmr-split") { showPaywall = true }
                } else if roundDone {
                    PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "hydrogens",
                                     isPlus: plus.isPlus, chapterLabel: label, chapterURL: Self.chapterURL,
                                     next: startRound, paywall: { showPaywall = true }, back: { dismiss() })
                } else if index < round.count {
                    question(round[index])
                }
            }
            .padding()
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .onChange(of: picked) { _, p in
            if p != nil { withAnimation { proxy.scrollTo("why", anchor: .bottom) } }
        }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("¹H Splitting")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "hydrogens")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
    }

    private func question(_ q: SplitItem) -> some View {
        VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            Text("How is the circled H's peak split?").font(.headline)
            Image(q.image)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(maxWidth: 300, maxHeight: 160)
                .frame(maxWidth: .infinity, minHeight: 176)
                .paperCard()
                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                .accessibilityLabel("Molecule with one carbon's hydrogens circled")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(SplitPattern.allCases, id: \.self) { p in
                    Button { pick(p, for: q) } label: {
                        Text(p.label).font(.headline).foregroundStyle(.black)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .paperCard(highlight: highlight(p, answer: q.pattern))
                    }
                    .buttonStyle(.plain)
                }
            }
            // A right answer moves on by itself; a miss stops to explain
            if let picked, picked != q.pattern {
                VStack(alignment: .leading, spacing: 6) {
                    Label(q.pattern.label, systemImage: "xmark.circle.fill").font(.headline).foregroundStyle(.red)
                    Text(q.why).font(.subheadline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    private func highlight(_ p: SplitPattern, answer: SplitPattern) -> Color? {
        guard let picked else { return nil }
        if p == answer { return .green }
        if p == picked { return .red }
        return nil
    }

    /// Most-needed first, but no more than 3 of one answer in a round (there are many singlets and triplets)
    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(SplitItem.byID)
        var counts: [SplitPattern: Int] = [:]
        var pick: [SplitItem] = []
        for item in order where pick.count < roundLength && counts[item.pattern, default: 0] < 3 {
            pick.append(item); counts[item.pattern, default: 0] += 1
        }
        round = pick.shuffled()
        #if DEBUG   // tests: -firstItem p33 puts p33 first
        if let first = debugFirstItems().lazy.compactMap(SplitItem.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        picked = nil
    }

    private func pick(_ p: SplitPattern, for q: SplitItem) {
        guard picked == nil else { return }
        picked = p
        let right = p == q.pattern
        if right {
            correctCount += 1
            let current = index
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { if index == current { next() } }
        }
        mastery.record(q.id, setID: Self.setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }   // the free round counts from the first answer
    }

    private func next() {
        picked = nil
        index += 1
    }
}
