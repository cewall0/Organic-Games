//
//  LookAlikesView.swift
//  Organic Games Plus: amino acid Look-Alikes. One of the 20 drawings with four
//  names, the wrong three being its look-alikes; plus 1-letter-code questions for
//  the codes that don't match the name's first letter. Chad approved 2026-12-04.
//

import SwiftUI

struct LookAlike: Identifiable {
    let id: String          // "Asn" for a name question, "code-Asn" for a code question
    let aa: String          // 3-letter abbreviation (AminoAcid.id)
    let isCode: Bool
    let choices: [String]   // answer first; shuffled for display
    let clue: String

    var answer: String { choices[0] }
    var aminoAcid: AminoAcid { AminoAcid.byID(aa)! }

    static func byID(_ id: String) -> LookAlike? { all.first { $0.id == id } }

    static let oneLetter: [String: String] = [
        "Ala": "A", "Arg": "R", "Asn": "N", "Asp": "D", "Cys": "C", "Gln": "Q", "Glu": "E", "Gly": "G", "His": "H", "Ile": "I",
        "Leu": "L", "Lys": "K", "Met": "M", "Phe": "F", "Pro": "P", "Ser": "S", "Thr": "T", "Trp": "W", "Tyr": "Y", "Val": "V",
    ]

    private static func n(_ aa: String, _ rivals: [String], _ clue: String) -> LookAlike {
        let name = { (a: String) in AminoAcid.byID(a)!.name }
        return LookAlike(id: aa, aa: aa, isCode: false, choices: ([aa] + rivals).map(name), clue: clue)
    }
    private static func c(_ aa: String, _ rivals: [String], _ clue: String) -> LookAlike {
        LookAlike(id: "code-" + aa, aa: aa, isCode: true, choices: [oneLetter[aa]!] + rivals, clue: clue)
    }

    static let all: [LookAlike] = [
        n("Ala", ["Gly", "Val", "Ser"], "The side chain is just CH₃. Gly has only H; Val has a branched CH(CH₃)₂."),
        n("Arg", ["Lys", "His", "Gln"], "Three CH₂'s, then NH–C(=NH)–NH₂. Lys ends in a plain NH₂ after four CH₂'s."),
        n("Asn", ["Gln", "Asp", "Glu"], "One CH₂, then an amide (C=O with NH₂). Gln has two CH₂'s; Asp has OH where Asn has NH₂."),
        n("Asp", ["Glu", "Asn", "Gln"], "One CH₂, then COOH. Glu has two CH₂'s; Asn has NH₂ where Asp has OH."),
        n("Cys", ["Ser", "Met", "Ala"], "CH₂–SH. Ser has OH where Cys has SH; Met has its S between two carbons."),
        n("Gln", ["Asn", "Glu", "Asp"], "Two CH₂'s, then an amide (C=O with NH₂). Asn has one CH₂; Glu has OH where Gln has NH₂."),
        n("Glu", ["Asp", "Gln", "Asn"], "Two CH₂'s, then COOH. Asp has one CH₂; Gln has NH₂ where Glu has OH."),
        n("Gly", ["Ala", "Ser", "Pro"], "The side chain is just H, the only amino acid with no stereocenter. Ala has CH₃."),
        n("His", ["Trp", "Arg", "Lys"], "CH₂, then a five-membered ring with two N's. Trp's five-membered ring has one N and is fused to a benzene ring."),
        n("Ile", ["Leu", "Val", "Thr"], "It branches at the first carbon: CH(CH₃)–CH₂–CH₃. Leu branches one carbon later; Val has one less carbon."),
        n("Leu", ["Ile", "Val", "Met"], "CH₂ first, then the branch: CH₂–CH(CH₃)₂. Ile branches right away."),
        n("Lys", ["Arg", "His", "Leu"], "Four CH₂'s, then NH₂. Arg ends in NH–C(=NH)–NH₂."),
        n("Met", ["Cys", "Leu", "Ile"], "CH₂–CH₂–S–CH₃, with S between two carbons. Cys ends in SH."),
        n("Phe", ["Tyr", "Trp", "His"], "CH₂, then a plain benzene ring. Tyr has an OH on the ring."),
        n("Pro", ["Gly", "Val", "Ile"], "The side chain loops back to the N, making a ring. No other amino acid does that."),
        n("Ser", ["Thr", "Cys", "Ala"], "CH₂–OH. Thr has CH(OH)–CH₃; Cys has SH where Ser has OH."),
        n("Thr", ["Ser", "Val", "Cys"], "CH(OH)–CH₃. Ser is just CH₂–OH; Val has CH₃ where Thr has OH."),
        n("Trp", ["His", "Phe", "Tyr"], "CH₂, then two fused rings with an NH. His has one five-membered ring with two N's."),
        n("Tyr", ["Phe", "Trp", "Ser"], "CH₂, then a benzene ring with OH at the far end. Phe has no OH."),
        n("Val", ["Ile", "Leu", "Ala"], "CH(CH₃)₂: it branches right away and has three carbons. Ile and Leu have four."),
        // 1-letter codes that don't follow the first letter of the name
        c("Phe", ["P", "Y", "W"], "F, as in \u{201C}Fenylalanine.\u{201D} P is proline."),
        c("Trp", ["T", "Y", "F"], "W, as in \u{201C}tWyptophan\u{201D} (think of its double ring). T is threonine."),
        c("Tyr", ["T", "W", "F"], "Y, as in \u{201C}tYrosine.\u{201D} T is threonine."),
        c("Lys", ["L", "R", "Y"], "K, the letter just before L. L is leucine."),
        c("Asp", ["A", "E", "N"], "D, as in \u{201C}asparDic.\u{201D} A is alanine; E is glutamic acid."),
        c("Glu", ["G", "Q", "D"], "E, as in \u{201C}glutEmic.\u{201D} G is glycine; Q is glutamine."),
        c("Asn", ["A", "Q", "D"], "N, as in \u{201C}asparagiNe.\u{201D} A is alanine; D is aspartic acid."),
        c("Gln", ["G", "E", "N"], "Q, as in \u{201C}Q-tamine.\u{201D} G is glycine; E is glutamic acid."),
        c("Arg", ["A", "K", "H"], "R, as in \u{201C}aRginine.\u{201D} A is alanine; K is lysine."),
    ]
}

struct LookAlikesView: View {
    static let setID = "aa-lookalikes"
    static var keys: [String] { LookAlike.all.map(\.id) }
    private let roundLength = 10

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.aa-lookalikes") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [LookAlike] = []
    @State private var shown: [String] = []     // this question's choices in display order
    @State private var index = 0
    @State private var picked: String?
    @State private var correctCount = 0
    @State private var showPaywall = false

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(spacing: 14) {
                if round.isEmpty && locked {
                    PlusLockedCard(title: "Look-Alikes", things: "amino acids", chapterLabel: "",
                                   chapterURL: nil, freeKey: "freeRounds.aa-lookalikes") { showPaywall = true }
                } else if roundDone {
                    PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "questions",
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
        .navigationTitle("Look-Alikes")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "amino acids")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
    }

    private func question(_ q: LookAlike) -> some View {
        let aa = q.aminoAcid
        return VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            Text(q.isCode ? "What is the 1-letter code for \(aa.name)?" : "Which amino acid is this?")
                .font(.headline).multilineTextAlignment(.center)
            Image(aa.image)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(maxWidth: 240, maxHeight: 170)
                .frame(maxWidth: .infinity, minHeight: 186)
                .paperCard()
                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                .accessibilityLabel(q.isCode || picked != nil ? "\(aa.name) structure" : "Amino acid structure")
            if picked != nil {
                Text("\(aa.name) · \(aa.id) · \(LookAlike.oneLetter[aa.id]!)").font(.title3.bold())
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(shown, id: \.self) { choice in
                    Button { pick(choice, for: q) } label: {
                        Text(choice).font(q.isCode ? .title.bold() : .headline).foregroundStyle(.black)
                            .lineLimit(1).minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .paperCard(highlight: highlight(choice, q: q))
                    }
                    .buttonStyle(.plain)
                }
            }
            // A right answer moves on by itself; a miss stops to explain
            if let picked, picked != q.answer {
                VStack(alignment: .leading, spacing: 6) {
                    Label(q.answer, systemImage: "xmark.circle.fill").font(.headline).foregroundStyle(.red)
                    Text(q.clue).font(.subheadline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    private func highlight(_ choice: String, q: LookAlike) -> Color? {
        guard let picked else { return nil }
        if choice == q.answer { return .green }
        if choice == picked { return .red }
        return nil
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(LookAlike.byID)
        var pick = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // tests: -firstItem code-Lys puts that question first
        if let first = debugFirstItems().lazy.compactMap(LookAlike.byID).first {
            pick.removeAll { $0.id == first.id }; pick.insert(first, at: 0); pick = Array(pick.prefix(roundLength))
        }
        #endif
        // Keep a name question and the code question for the same amino acid apart
        for i in 1..<max(1, pick.count) where pick[i].aa == pick[i - 1].aa {
            if let j = pick.indices.first(where: { $0 > i && pick[$0].aa != pick[i - 1].aa }) { pick.swapAt(i, j) }
        }
        round = pick
        index = 0
        correctCount = 0
        picked = nil
        shown = round.first?.choices.shuffled() ?? []
    }

    private func pick(_ choice: String, for q: LookAlike) {
        guard picked == nil else { return }
        picked = choice
        let right = choice == q.answer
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
        if index < round.count { shown = round[index].choices.shuffled() }
    }
}
