//
//  AcidBaseView.swift
//  Organic Games
//
//  Organic Games Plus: Which Is Stronger? (Ch. 5 Acids and Bases). Two (or three) compounds from the book: tap the most
//  acidic one, or the stronger base. Then the book's reason: compare the conjugate bases with the four rules
//  (1 the atom with the charge, 2 resonance, 3 the inductive effect, 4 the orbital the lone pair is in).
//  Built 2026-12-05 at Dr. Wallace's request. Items: exercises 5.3–5.6 and 5.8 (answers pp. 641–642) and the worked
//  examples in 5.2.2–5.2.4. Drawn molecules: Tools/book_acid_cut.py → Acid/ab-*; typed formulas are set as text.
//

import SwiftUI

struct ABItem: Identifiable {
    enum Choice { case image(String), text(String) }
    let id: String
    let base: Bool          // ask for the stronger base (else the most acidic)
    let choices: [Choice]
    let answer: Int
    let note: String

    static func byID(_ id: String) -> ABItem? { all.first { $0.id == id } }
    private static func acid(_ id: String, _ c: [Choice], _ a: Int, _ note: String) -> ABItem {
        ABItem(id: "ab-" + id, base: false, choices: c, answer: a, note: note)
    }
    private static func base(_ id: String, _ c: [Choice], _ a: Int, _ note: String) -> ABItem {
        ABItem(id: "ab-" + id, base: true, choices: c, answer: a, note: note)
    }
    static let all: [ABItem] = [
        // Rule 1: the atom with the negative charge (5.3, 5.4)
        acid("5-3a", [.text("R–NH₂"), .text("R–CH₃")], 0,
             "Compare the conjugate bases, R–NH⁻ and R–CH₂⁻. N and C are in the same row: N is more electronegative and holds the − charge better."),
        acid("5-3b", [.text("H₂O"), .text("NH₃")], 0,
             "Compare OH⁻ and NH₂⁻. Same row: O is more electronegative and is happier with the − charge."),
        acid("5-3c", [.text("R–CH₃"), .text("R–OH")], 1,
             "Compare R–CH₂⁻ and R–O⁻. Same row: O is much more electronegative than C, so R–O⁻ is the happier conjugate base."),
        acid("5-4a", [.text("HBr"), .text("HI")], 1,
             "Br and I are in the same column. I is larger and spreads the − charge out more. Size trumps electronegativity here."),
        acid("5-4b", [.text("CH₃–SH"), .text("CH₃–OH")], 0,
             "S and O are in the same column. S is larger, so CH₃S⁻ spreads out the − charge better than CH₃O⁻."),
        acid("5-4c", [.text("HF"), .text("HCl")], 1,
             "F and Cl are in the same column. Cl is larger and spreads out the − charge better, so HCl is the stronger acid."),
        // Rule 2: resonance (5.2.2 example, 5.5)
        acid("ethanol-acetic", [.image("ab-ethanol"), .image("ab-acetic-acid")], 1,
             "Both conjugate bases have a negative O, a tie. But acetate can spread its − charge over two O atoms by resonance. Acetic acid is about 100 billion times more acidic."),
        acid("5-5a", [.image("ab-phenol"), .image("ab-cyclohexanol")], 0,
             "Both make a negative O. Phenoxide's − charge spreads into the ring by resonance; cyclohexoxide's is stuck on the O."),
        acid("5-5b", [.image("ab-hydroxyacetone"), .image("ab-acetic-acid-2")], 1,
             "Both make a negative O. The carboxylate shares its − charge between two O atoms by resonance; the other O⁻ can't."),
        // Rule 3: the inductive effect (5.2.3 example, 5.6)
        acid("cl3-h3", [.image("ab-cl3-ethanol"), .image("ab-h3-ethanol")], 0,
             "Both make a negative O, with no resonance. The three Cl atoms pull electron density through the σ bonds and take part of the − charge."),
        acid("5-6a", [.image("ab-f-ch2oh"), .image("ab-br-ch2oh")], 0,
             "F is more electronegative than Br, so it pulls more of the − charge off the O (the inductive effect)."),
        acid("5-6b", [.image("ab-cyclopentanol"), .image("ab-propanol")], 1,
             "Alkyl groups donate electron density toward the O⁻. The O on the ring carbon has more alkyl groups around it, so its conjugate base is less stable."),
        acid("5-6c", [.image("ab-br-ch2oh-2"), .image("ab-br-cme2oh")], 0,
             "The two CH₃ groups donate electron density toward the O⁻, making that conjugate base less stable."),
        acid("5-6d", [.image("ab-cl-far"), .image("ab-cl-near")], 1,
             "The inductive effect is stronger the closer the electronegative atom is. Here the Cl is right next to the CH₂OH carbon."),
        // Rule 4: the orbital the lone pair is in (5.2.4 example)
        acid("sp-sp2-sp3", [.image("ab-alkyne"), .image("ab-alkene"), .image("ab-alkane")], 0,
             "The − charge is on carbon in each, with no resonance. In the alkyne it sits in an sp orbital, held closest to the nucleus: about 10¹⁹ times more acidic than an alkene's C–H."),
        // Which is the better base? (5.8, the book's explanations)
        base("5-8a", [.text("NH₃"), .text("PH₃")], 0,
             "The lone pair is more spread out on the larger P atom than the N atom, making the electron density more concentrated on the N and ready to go react."),
        base("5-8b", [.text("F⁻"), .text("Br⁻")], 0,
             "The negative charge is spread out more on the larger Br⁻ than on F⁻, so F⁻ is the stronger base."),
        base("5-8c", [.text("NH₂⁻"), .text("OH⁻")], 0,
             "N and O are in the same row. O is more electronegative, so it is more stable with the negative charge, making NH₂⁻ the stronger base."),
        base("5-8d", [.text("HS⁻"), .text("Cl⁻")], 0,
             "Same row. Cl is more electronegative and more stable with the negative charge than S."),
        base("5-8e", [.text("CH₃O⁻"), .text("(CH₃)₂CHO⁻")], 1,
             "The alkyl groups donate electron density toward the negative charge. Isopropoxide has more alkyl groups, making its negative O less stable, more reactive, more basic."),
    ]
}

struct AcidBaseView: View {
    static let setID = "acid-base-ch5"
    static var keys: [String] { ABItem.all.map(\.id) }
    static let title = "Which Is Stronger?"
    static let chapterURL = URL(string: "https://organicchemistryguide.com/acid-strength/")!
    private let roundLength = 10
    private let linkLabel = "Review acid strength (Ch. 5) in the free textbook"

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.acid-base-ch5") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [ABItem] = []
    @State private var order: [Int] = []          // the choices' display order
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
                        PlusLockedCard(title: Self.title, things: "pairs", chapterLabel: linkLabel,
                                       chapterURL: Self.chapterURL, freeKey: "freeRounds.\(Self.setID)") { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "pairs",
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
            .onChange(of: picked) { _, new in
                if new != nil { withAnimation { proxy.scrollTo("why", anchor: .bottom) } }
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(Self.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "pairs")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
        .sensoryFeedback(trigger: picked) { _, new in
            guard let new, index < round.count else { return nil }
            return new == round[index].answer ? .success : .error
        }
    }

    private func question(_ q: ABItem) -> some View {
        VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            Text(q.base ? "Which is the stronger base?" : "Which is the most acidic?")
                .font(.title3.bold()).multilineTextAlignment(.center)
            let many = q.choices.count > 2
            let grid = Array(repeating: GridItem(.flexible(), spacing: 10), count: many ? 1 : 2)
            LazyVGrid(columns: grid, spacing: 10) {
                ForEach(order, id: \.self) { i in
                    choiceCard(q, i)
                }
            }
            if let p = picked {
                let ok = p == q.answer
                VStack(alignment: .leading, spacing: 6) {
                    Label(ok ? "Correct!" : "Not this time", systemImage: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.headline).foregroundStyle(ok ? .green : .red)
                    Text(q.note).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            } else {
                Text("Tap one.").font(.subheadline).foregroundStyle(.secondary).id("why")
            }
        }
    }

    private func choiceCard(_ q: ABItem, _ i: Int) -> some View {
        let border: Color? = picked == nil ? nil : i == q.answer ? .green : i == picked ? .red : nil
        return Button { pick(q, i) } label: {
            Group {
                switch q.choices[i] {
                case .image(let name):
                    // the book's drawings are small: fill the card (up to 3x), keeping their shape
                    let size = UIImage(named: name)?.size ?? CGSize(width: 100, height: 60)
                    let k = min(3, 140 / size.width, 120 / size.height)
                    Image(name).resizable().interpolation(.high).frame(width: size.width * k, height: size.height * k)
                        .accessibilityLabel("choice \(i + 1)")
                case .text(let t):
                    Text(t).font(.system(size: 30, weight: .medium)).foregroundStyle(.black)
                        .minimumScaleFactor(0.5).lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 110)
            .padding(10)
            .paperCard(highlight: border)
            .environment(\.colorScheme, .light)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("choice-\(i)")
    }

    private func pick(_ q: ABItem, _ i: Int) {
        guard picked == nil else { return }
        picked = i
        let right = i == q.answer
        mastery.record(q.id, setID: Self.setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }
        if right { correctCount += 1 }
    }

    private func startRound() {
        let ordered = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(ABItem.byID)
        round = Array(ordered.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem ab-5-5a puts it first
        if let first = debugFirstItems().lazy.compactMap(ABItem.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        picked = nil
        if index < round.count { order = Array(round[index].choices.indices).shuffled() }
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}
