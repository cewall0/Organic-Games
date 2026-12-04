//
//  SideChainView.swift
//  Organic Games Plus: Side-Chain Classes. One of the 20 amino acid drawings
//  (the free Amino Acids game's art, cut clean by Tools/build_aa_assets.py);
//  tap its class. Five classes, chosen with Chad 2026-12-04 (the textbook
//  doesn't cover amino acids); borderline cases say where other texts put them.
//

import SwiftUI

enum SideChainClass: String, CaseIterable {
    case nonpolar, aromatic, polar, acidic, basic

    var label: String {
        switch self {
        case .nonpolar: return "Nonpolar"
        case .aromatic: return "Aromatic"
        case .polar: return "Polar, no charge"
        case .acidic: return "Acidic (− charge)"
        case .basic: return "Basic (+ charge)"
        }
    }
}

struct AminoAcid: Identifiable {
    let id: String          // 3-letter abbreviation
    let name: String
    let image: String
    let sideClass: SideChainClass
    let why: String

    static func byID(_ id: String) -> AminoAcid? { all.first { $0.id == id } }

    private static func a(_ n: Int, _ name: String, _ abbr: String, _ c: SideChainClass, _ why: String) -> AminoAcid {
        AminoAcid(id: abbr, name: name, image: "aa-\(n)", sideClass: c, why: why)
    }

    // Image numbers follow the free game's alphabetical order (G6_1 = alanine … G6_20 = valine)
    static let all: [AminoAcid] = [
        a(1, "Alanine", "Ala", .nonpolar, "The side chain is CH₃, only C and H. Nonpolar."),
        a(2, "Arginine", "Arg", .basic, "The NH–C(=NH)–NH₂ group at the end picks up H⁺ and carries a + charge. Basic."),
        a(3, "Asparagine", "Asn", .polar, "The side chain is an amide (C=O with NH₂). Polar, but an amide N isn't basic, so no charge."),
        a(4, "Aspartic acid", "Asp", .acidic, "A second COOH in the side chain loses H⁺ and carries a − charge. Acidic."),
        a(5, "Cysteine", "Cys", .polar, "The SH makes it polar. Some texts call Cys nonpolar, since S–H is only weakly polar."),
        a(6, "Glutamine", "Gln", .polar, "The side chain ends in an amide (C=O with NH₂). Polar, but an amide N isn't basic, so no charge."),
        a(7, "Glutamic acid", "Glu", .acidic, "A second COOH in the side chain loses H⁺ and carries a − charge. Acidic."),
        a(8, "Glycine", "Gly", .nonpolar, "The side chain is just H. Nonpolar. Some texts call Gly polar."),
        a(9, "Histidine", "His", .basic, "The ring N picks up H⁺ and carries a + charge. Basic. The ring is aromatic too, but its basic N decides the class."),
        a(10, "Isoleucine", "Ile", .nonpolar, "The side chain is only C and H. Nonpolar."),
        a(11, "Leucine", "Leu", .nonpolar, "The side chain is only C and H. Nonpolar."),
        a(12, "Lysine", "Lys", .basic, "The NH₂ at the end of the chain picks up H⁺ and carries a + charge. Basic."),
        a(13, "Methionine", "Met", .nonpolar, "The S sits between two carbons (C–S–CH₃) with no H on it. Nonpolar."),
        a(14, "Phenylalanine", "Phe", .aromatic, "The side chain holds a benzene ring. Aromatic."),
        a(15, "Proline", "Pro", .nonpolar, "The side chain loops back to the N, making a ring of only C and H. Nonpolar."),
        a(16, "Serine", "Ser", .polar, "The OH makes it polar, with no charge. Polar."),
        a(17, "Threonine", "Thr", .polar, "The OH makes it polar, with no charge. Polar."),
        a(18, "Tryptophan", "Trp", .aromatic, "The side chain holds a benzene ring fused to a ring with NH. Aromatic. Some texts list Trp as nonpolar."),
        a(19, "Tyrosine", "Tyr", .aromatic, "The side chain holds a benzene ring. Aromatic. Its OH also makes it somewhat polar, so some texts list Tyr as polar."),
        a(20, "Valine", "Val", .nonpolar, "The side chain is only C and H. Nonpolar."),
    ]
}

struct SideChainView: View {
    static let setID = "aa-classes"
    static var keys: [String] { AminoAcid.all.map(\.id) }
    private let roundLength = 10

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.aa-classes") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [AminoAcid] = []
    @State private var index = 0
    @State private var picked: SideChainClass?
    @State private var correctCount = 0
    @State private var showPaywall = false

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(spacing: 14) {
                if round.isEmpty && locked {
                    PlusLockedCard(title: "Side-Chain Classes", things: "amino acids", chapterLabel: "",
                                   chapterURL: nil, freeKey: "freeRounds.aa-classes") { showPaywall = true }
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
        .navigationTitle("Side-Chain Classes")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "amino acids")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
    }

    private func question(_ q: AminoAcid) -> some View {
        VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            Text("Which class is this side chain?").font(.headline)
            Image(q.image)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(maxWidth: 240, maxHeight: 170)
                .frame(maxWidth: .infinity, minHeight: 186)
                .paperCard()
                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                .accessibilityLabel(picked == nil ? "Amino acid structure" : "\(q.name) structure")
            if picked != nil {
                Text("\(q.name) (\(q.id))").font(.title3.bold())
            }
            VStack(spacing: 10) {
                ForEach(SideChainClass.allCases, id: \.self) { c in
                    Button { pick(c, for: q) } label: {
                        Text(c.label).font(.headline).foregroundStyle(.black)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .paperCard(highlight: highlight(c, q: q))
                    }
                    .buttonStyle(.plain)
                }
            }
            // A right answer moves on by itself; a miss stops to explain
            if let picked, picked != q.sideClass {
                VStack(alignment: .leading, spacing: 6) {
                    Label(q.sideClass.label, systemImage: "xmark.circle.fill").font(.headline).foregroundStyle(.red)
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

    private func highlight(_ c: SideChainClass, q: AminoAcid) -> Color? {
        guard let picked else { return nil }
        if c == q.sideClass { return .green }
        if c == picked { return .red }
        return nil
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(AminoAcid.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // tests: -firstItem Tyr puts Tyr first
        if let first = debugFirstItems().lazy.compactMap(AminoAcid.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        picked = nil
    }

    private func pick(_ c: SideChainClass, for q: AminoAcid) {
        guard picked == nil else { return }
        picked = c
        let right = c == q.sideClass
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
