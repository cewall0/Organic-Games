//
//  ChargeView.swift
//  Organic Games Plus: amino acid Charge at pH 7. One of the 20 drawings (drawn
//  uncharged); pick the overall charge at pH 7. ±2 choices catch students who
//  forget the backbone NH₃⁺/COO⁻ cancel. Each round holds the five ionizable
//  side chains (Asp, Glu, Lys, Arg, His) so "always 0" doesn't pay. 2026-12-04.
//

import SwiftUI

struct ChargeItem {
    let charge: Int
    let why: String

    private static let cancel = "At pH 7 the NH₂ is NH₃⁺ and the COOH is COO⁻, so those two cancel."

    static let all: [String: ChargeItem] = [
        "Ala": .init(charge: 0, why: "\(cancel) The CH₃ side chain has no charge: 0."),
        "Arg": .init(charge: 1, why: "\(cancel) The side chain's NH–C(=NH)–NH₂ (pKa ≈ 12.5) picks up H⁺: +1."),
        "Asn": .init(charge: 0, why: "\(cancel) The amide N isn't basic, so the side chain has no charge: 0."),
        "Asp": .init(charge: -1, why: "\(cancel) The side-chain COOH (pKa ≈ 3.9) also loses H⁺: −1."),
        "Cys": .init(charge: 0, why: "\(cancel) The SH (pKa ≈ 8.3) keeps its H at pH 7: 0."),
        "Gln": .init(charge: 0, why: "\(cancel) The amide N isn't basic, so the side chain has no charge: 0."),
        "Glu": .init(charge: -1, why: "\(cancel) The side-chain COOH (pKa ≈ 4.1) also loses H⁺: −1."),
        "Gly": .init(charge: 0, why: "\(cancel) The side chain is just H: 0."),
        "His": .init(charge: 0, why: "\(cancel) The ring N's pKa is about 6, just below 7, so most His is uncharged at pH 7: 0. It's basic, but only weakly."),
        "Ile": .init(charge: 0, why: "\(cancel) The side chain is only C and H: 0."),
        "Leu": .init(charge: 0, why: "\(cancel) The side chain is only C and H: 0."),
        "Lys": .init(charge: 1, why: "\(cancel) The side-chain NH₂ (pKa ≈ 10.5) picks up H⁺: +1."),
        "Met": .init(charge: 0, why: "\(cancel) The C–S–CH₃ side chain has no charge: 0."),
        "Phe": .init(charge: 0, why: "\(cancel) The benzene ring has no charge: 0."),
        "Pro": .init(charge: 0, why: "\(cancel) Proline's N is in the ring, but it still becomes NH₂⁺, and the side chain has no charge: 0."),
        "Ser": .init(charge: 0, why: "\(cancel) An alcohol OH keeps its H at pH 7: 0."),
        "Thr": .init(charge: 0, why: "\(cancel) An alcohol OH keeps its H at pH 7: 0."),
        "Trp": .init(charge: 0, why: "\(cancel) The ring NH isn't basic, so the side chain has no charge: 0."),
        "Tyr": .init(charge: 0, why: "\(cancel) The ring OH (pKa ≈ 10.1) keeps its H at pH 7: 0."),
        "Val": .init(charge: 0, why: "\(cancel) The side chain is only C and H: 0."),
    ]
    static let ionizable: Set<String> = ["Asp", "Glu", "Lys", "Arg", "His"]

    static func label(_ c: Int) -> String { c > 0 ? "+\(c)" : c < 0 ? "−\(-c)" : "0" }
}

struct ChargeView: View {
    static let setID = "aa-charge"
    static var keys: [String] { AminoAcid.all.map(\.id) }
    private let roundLength = 10
    private let choices = [-2, -1, 0, 1, 2]

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.aa-charge") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [AminoAcid] = []
    @State private var index = 0
    @State private var picked: Int?
    @State private var correctCount = 0
    @State private var showPaywall = false

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(spacing: 14) {
                if round.isEmpty && locked {
                    PlusLockedCard(title: "Charge at pH 7", things: "amino acids", chapterLabel: "",
                                   chapterURL: nil, freeKey: "freeRounds.aa-charge") { showPaywall = true }
                } else if roundDone {
                    PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "amino acids",
                                     isPlus: plus.isPlus, chapterLabel: "", chapterURL: nil,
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
        .navigationTitle("Charge at pH 7")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "amino acids")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
    }

    private func question(_ q: AminoAcid) -> some View {
        let item = ChargeItem.all[q.id]!
        return VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            Text("Overall charge at pH 7?").font(.headline)
            Image(q.image)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(maxWidth: 240, maxHeight: 170)
                .frame(maxWidth: .infinity, minHeight: 186)
                .paperCard()
                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                .accessibilityLabel("\(q.name) structure")
            Text("\(q.name) (\(q.id))").font(.title3.bold())
            HStack(spacing: 8) {
                ForEach(choices, id: \.self) { c in
                    Button { pick(c, for: q) } label: {
                        Text(ChargeItem.label(c)).font(.title2.bold()).foregroundStyle(.black)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .paperCard(highlight: highlight(c, answer: item.charge))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(c == 0 ? "zero" : c > 0 ? "plus \(c)" : "minus \(-c)")
                }
            }
            // A right answer moves on by itself; a miss stops to explain
            if let picked, picked != item.charge {
                VStack(alignment: .leading, spacing: 6) {
                    Label(ChargeItem.label(item.charge), systemImage: "xmark.circle.fill").font(.headline).foregroundStyle(.red)
                    if abs(picked) == 2 {
                        Text("Remember the backbone: its NH₃⁺ and COO⁻ cancel, so only the side chain changes the charge.")
                            .font(.subheadline.weight(.semibold))
                    }
                    Text(item.why).font(.subheadline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    private func highlight(_ c: Int, answer: Int) -> Color? {
        guard let picked else { return nil }
        if c == answer { return .green }
        if c == picked { return .red }
        return nil
    }

    /// Five ionizable side chains + five others, most-needed first
    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(AminoAcid.byID)
        let charged = order.filter { ChargeItem.ionizable.contains($0.id) }
        let other = order.filter { !ChargeItem.ionizable.contains($0.id) }
        round = (charged.prefix(5) + other.prefix(roundLength - 5)).shuffled()
        #if DEBUG   // tests: -firstItem Glu puts Glu first
        if let first = debugFirstItems().lazy.compactMap(AminoAcid.byID).first, let i = round.firstIndex(where: { $0.id == first.id }) {
            round.swapAt(0, i)
        }
        #endif
        index = 0
        correctCount = 0
        picked = nil
    }

    private func pick(_ c: Int, for q: AminoAcid) {
        guard picked == nil else { return }
        picked = c
        let right = c == ChargeItem.all[q.id]!.charge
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
