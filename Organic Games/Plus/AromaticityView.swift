//
//  AromaticityView.swift
//  Organic Games
//
//  Organic Games Plus: Aromatic, Antiaromatic, or Nonaromatic? (Ch. 20). A molecule drawn in the book; which is it?
//  The book's three rules (20.5): a ring, completely conjugated (a p orbital on every ring atom), and flat. Break one
//  and it's nonaromatic; otherwise count π electrons: 4N+2 aromatic, 4N antiaromatic (Hückel, 20.4.1).
//  Built 2026-12-05 at Dr. Wallace's request. Drawings: Tools/book_aromatic_cut.py → Aromaticity/arom-*.
//  20.4 d is 2H-indene, nonaromatic (Dr. Wallace, 2026-12-05: no benzene ring on the left).
//  Left out: 20.4 i (acenaphthylene; Dr. Wallace said leave it out, 2026-12-05). Also left out at his
//  choice: the cycloheptatrienyl anion (antiaromatic if flat in 20.4 g, but 20.5 b says it isn't flat).
//

import SwiftUI

enum Aromaticity: String, CaseIterable {
    case aromatic, antiaromatic, nonaromatic
    var label: String { rawValue.capitalized }
}

struct AromItem: Identifiable {
    let id: String
    let name: String
    let kind: Aromaticity
    let why: String

    static func byID(_ id: String) -> AromItem? { all.first { $0.id == id } }
    private static func a(_ k: String, _ name: String, _ kind: Aromaticity, _ why: String) -> AromItem {
        AromItem(id: "arom-" + k, name: name, kind: kind, why: why)
    }

    static let all: [AromItem] = [
        // aromatic
        a("20-4a", "cyclopropenyl cation", .aromatic,
          "The + is an empty p orbital, so the flat ring is completely conjugated. 1 C=C = 2 π electrons = 4(0)+2: aromatic."),
        a("benzene", "benzene", .aromatic, "Flat, a p orbital on every carbon. 3 C=C = 6 π electrons = 4(1)+2: aromatic."),
        a("tropylium", "tropylium ion", .aromatic,
          "The + is an empty p orbital, so all 7 carbons are conjugated. 3 C=C = 6 π electrons: aromatic."),
        a("cot-dianion", "cyclooctatetraenyl dianion", .aromatic,
          "Each − is a lone pair in a p orbital. 3 C=C (6) + 2 lone pairs (4) = 10 π electrons = 4(2)+2: aromatic."),
        a("cp-anion", "cyclopentadienyl anion", .aromatic,
          "The − lone pair is in a p orbital. 2 C=C (4) + 2 = 6 π electrons: aromatic. That's why cyclopentadiene's H is so acidic (pKa 16)."),
        a("thiophene", "thiophene", .aromatic,
          "One S lone pair joins the π system: 2 C=C (4) + 2 = 6 π electrons, aromatic. The other lone pair sits in an sp² orbital, outside it."),
        a("furan", "furan", .aromatic,
          "One O lone pair joins the π system: 2 C=C (4) + 2 = 6 π electrons, aromatic. The other lone pair sits in an sp² orbital, outside it."),
        a("pyrrole", "pyrrole", .aromatic,
          "N's lone pair joins the π system: 2 C=C (4) + 2 = 6 π electrons, aromatic. Using the lone pair this way is why pyrrole is not basic."),
        a("pyridine", "pyridine", .aromatic,
          "3 C=C = 6 π electrons: aromatic. N's lone pair is in an sp² orbital, outside the π system, so pyridine is still basic."),
        a("20-4e", "a fused 5-7-5 ring anion", .aromatic,
          "Every ring carbon is sp² (the − is a lone pair in a p orbital). 6 C=C (12) + 2 = 14 π electrons = 4(3)+2: aromatic."),
        a("20-4f", "a fused 5-5 ring dication", .aromatic,
          "Each + is an empty p orbital, so every ring carbon is conjugated. 3 C=C = 6 π electrons: aromatic."),
        // antiaromatic
        a("cyclobutadiene", "cyclobutadiene", .antiaromatic,
          "Flat, every carbon in a C=C. 2 C=C = 4 π electrons = 4(1): antiaromatic."),
        a("cp-cation", "cyclopentadienyl cation", .antiaromatic,
          "The + is an empty p orbital, so the ring is completely conjugated, but it adds no electrons. 2 C=C = 4 π electrons: antiaromatic."),
        a("cp-cation-2", "cyclopentadienyl cation", .antiaromatic,
          "The + is an empty p orbital: conjugated, but no electrons. 2 C=C = 4 π electrons: antiaromatic. That's why 20.6 d doesn't go well."),
        a("20-4c", "cyclopropenyl anion", .antiaromatic,
          "The − lone pair is in a p orbital. 1 C=C (2) + 2 = 4 π electrons: antiaromatic. That's why cyclopropene's H isn't acidic (pKa 61)."),
        a("20-4b", "pentalene", .antiaromatic, "Every carbon is in a C=C. 4 C=C = 8 π electrons = 4(2): antiaromatic."),
        // nonaromatic
        a("20-3a", "1,3-butadiene", .nonaromatic, "Not a ring (rule 1), so it can't be aromatic or antiaromatic."),
        a("20-4h", "an open-chain triene", .nonaromatic, "Not a ring (rule 1), so it can't be aromatic or antiaromatic."),
        a("20-3b", "a twisted ring", .nonaromatic, "Not flat (rule 3): the p orbitals can't all overlap."),
        a("20-4d", "2H-indene", .nonaromatic,
          "Not completely conjugated (rule 2): the ring carbon at the far right is a CH₂ (H's not drawn), sp³ with no p orbital."),
        a("20-3c", "a ring with a CH₂", .nonaromatic,
          "Not completely conjugated (rule 2): the CH₂ at the top is sp³, with no p orbital."),
        a("cyclopentadiene", "cyclopentadiene", .nonaromatic,
          "The CH₂ carbon is sp³, with no p orbital, so the ring isn't completely conjugated (rule 2)."),
        a("cyclopropene", "cyclopropene", .nonaromatic,
          "The CH₂ carbon is sp³, with no p orbital, so the ring isn't completely conjugated (rule 2)."),
        a("cycloheptatriene", "cycloheptatriene", .nonaromatic,
          "The carbon with the H drawn is a CH₂: sp³, no p orbital, so the ring isn't completely conjugated (rule 2)."),
        a("cycloheptatrienol", "cycloheptatrienol", .nonaromatic,
          "The carbon holding the OH is sp³, with no p orbital, so the ring isn't completely conjugated (rule 2)."),
        a("cot", "cyclooctatetraene", .nonaromatic,
          "With 8 π electrons it would be antiaromatic if it were flat, so it bends into a tub instead. Not flat (rule 3): nonaromatic (20.5)."),
        a("piperidine", "piperidine", .nonaromatic, "No π bonds at all: every ring atom is sp³ (rule 2)."),
        a("pyrrolidine", "pyrrolidine", .nonaromatic, "No π bonds at all: every ring atom is sp³ (rule 2)."),
    ]
}

struct AromaticityView: View {
    static let setID = "aromaticity-ch20"
    static var keys: [String] { AromItem.all.map(\.id) }
    static let title = "Aromatic, Antiaromatic, or Nonaromatic?"
    static let chapterURL = URL(string: "https://organicchemistryguide.com/aromatic-antiaromatic-nonaromatic/")!
    private let roundLength = 12
    private let linkLabel = "Review aromaticity (Ch. 20) in the free textbook"

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.aromaticity-ch20") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [AromItem] = []
    @State private var index = 0
    @State private var picked: Aromaticity?
    @State private var correctCount = 0
    @State private var showPaywall = false

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if round.isEmpty && locked {
                    PlusLockedCard(title: Self.title, things: "molecules", chapterLabel: linkLabel,
                                   chapterURL: Self.chapterURL, freeKey: "freeRounds.\(Self.setID)") { showPaywall = true }
                } else if roundDone {
                    PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "molecules",
                                     isPlus: plus.isPlus, chapterLabel: linkLabel, chapterURL: Self.chapterURL,
                                     next: startRound, paywall: { showPaywall = true }, back: { dismiss() })
                } else if index < round.count {
                    question(round[index])
                }
            }
            .padding()
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Aromatic?")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "molecules")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
        .sensoryFeedback(trigger: picked) { _, new in
            guard let new, index < round.count else { return nil }
            return new == round[index].kind ? .success : .error
        }
    }

    private func question(_ q: AromItem) -> some View {
        let size = UIImage(named: q.id)?.size ?? CGSize(width: 120, height: 100)
        let f = min(2.0, 280 / size.width, 190 / size.height)
        return VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            Image(q.id).resizable().interpolation(.high)
                .frame(width: size.width * f, height: size.height * f)
                .frame(maxWidth: .infinity, minHeight: 210)
                .paperCard(highlight: picked == nil ? nil : picked == q.kind ? .green : .red)
                .accessibilityLabel(q.name)
                .accessibilityIdentifier("molecule")
            Text("Aromatic, antiaromatic, or nonaromatic?").font(.headline).multilineTextAlignment(.center)
            HStack(spacing: 8) {
                ForEach(Aromaticity.allCases, id: \.self) { k in choice(k, q) }
            }
            if let picked {
                let right = picked == q.kind
                VStack(alignment: .leading, spacing: 6) {
                    Label(right ? "Correct!" : "It's \(q.kind.rawValue)", systemImage: right ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.headline).foregroundStyle(right ? .green : .red)
                    Text(q.why).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
            }
        }
    }

    private func choice(_ k: Aromaticity, _ q: AromItem) -> some View {
        let color: Color? = picked == nil ? nil : k == q.kind ? .green : k == picked ? .red : nil
        return Button { answer(k, for: q) } label: {
            // one size that fits "Antiaromatic", so all three answers match (Chad 12-08)
            Text(k.label).font(.system(size: 15, weight: .semibold)).foregroundStyle(.black)
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: 56)
                .padding(.horizontal, 4)
                .paperCard(highlight: color)
        }
        .buttonStyle(.plain)
    }

    private func answer(_ k: Aromaticity, for q: AromItem) {
        guard picked == nil else { return }
        picked = k
        let right = k == q.kind
        if right { correctCount += 1 }
        mastery.record(q.id, setID: Self.setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(AromItem.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem arom-pyrrole puts it first
        if let first = debugFirstItems().lazy.compactMap(AromItem.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        picked = nil
    }

    private func next() {
        picked = nil
        index += 1
    }
}
