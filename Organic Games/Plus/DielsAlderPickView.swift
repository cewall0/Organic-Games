//
//  DielsAlderPickView.swift
//  Organic Games
//
//  Organic Games Plus: Diels–Alder: Pick the Product (Ch. 19). The book's diene + dienophile; which of two products forms?
//  Each pair tests one rule: the endo rule, regiochemistry (1,2 / 1,4, not 1,3), or syn addition (cis stays cis).
//  Built 2026-12-05 at Dr. Wallace's request. The right products and the endo/1,3 wrong ones the book draws itself
//  (19.9.5, 19.9.6, answers to 19.9–19.11); the rest are made from the book's answer drawings by moving its own
//  strokes (Tools/book_newbond_cut.py MADE → NewBond/dap-*). "See why" shows the book's reasoning figures.
//

import SwiftUI

struct DAPick: Identifiable {
    let id: String
    let starts: String
    let right: String
    let wrong: String
    let rule: String
    let why: String
    let sheet: [String]
    var sheetNote: String? = nil

    static func byID(_ id: String) -> DAPick? { all.first { $0.id == id } }

    private static let regio14 = ["nbm-da-why-14-1", "nbm-da-why-14-2", "nbm-da-why-14-3"]
    private static let regio12 = ["nbm-da-why-12-1", "nbm-da-why-12-2"]

    static let all: [DAPick] = [
        DAPick(id: "dap-endo", starts: "nb-da-s-endo", right: "nb-da-endo", wrong: "nb-da-not-endo", rule: "Endo rule",
               why: "The CN has a π bond, so it lines up under the diene (secondary overlap) and ends up endo: pointing down, away from the CH₂ bridge. The other drawing has it exo.",
               sheet: ["nbm-da-why-endo"], sheetNote: "The book shows the secondary overlap with propenal: the same idea puts the CN endo."),
        DAPick(id: "dap-10a", starts: "nb-da-s-10a", right: "nb-da-10a", wrong: "dap-10a-exo", rule: "Endo rule",
               why: "The CN's π bond overlaps with the furan under it, so the CN ends up endo: pointing down, away from the O bridge. The H takes the exo spot.",
               sheet: ["nbm-da-why-endo"], sheetNote: "The book shows the secondary overlap with propenal: the same idea puts the CN endo."),
        DAPick(id: "dap-add14", starts: "nb-da-s-add14", right: "nb-da-add14", wrong: "nb-da-13-ome2", rule: "Regiochemistry",
               why: "The OCH₃ makes the diene's CH₂ next to it the most negative end, and the dienophile's CH₂ is its most positive end. Those two bond, so OCH₃ and CN end up 1,4, not 1,3.",
               sheet: regio14),
        DAPick(id: "dap-add12", starts: "nb-da-s-add12", right: "nb-da-add12", wrong: "nb-da-13-ome1", rule: "Regiochemistry",
               why: "The OCH₃ pushes electrons to the far end of the diene, its most negative site. That end bonds to the dienophile's CH₂ (its most positive site), which puts OCH₃ and CN next to each other: 1,2, not 1,3.",
               sheet: regio12),
        DAPick(id: "dap-11a", starts: "nb-da-s-11a", right: "nb-da-11a", wrong: "dap-11a-13", rule: "Regiochemistry",
               why: "Like 2-methoxy-1,3-butadiene: the OCH₃ makes the furan carbon next to it the most negative diene end, and it bonds to the CH₂ of the dienophile. That puts OCH₃ and CN 1,4, not 1,3 (with the CN endo).",
               sheet: regio14, sheetNote: "The book works it out for 2-methoxy-1,3-butadiene; 3-methoxyfuran follows the same arrows."),
        DAPick(id: "dap-11b", starts: "nb-da-s-11b", right: "nb-da-11b", wrong: "dap-11b-13", rule: "Regiochemistry",
               why: "Like 1-methoxy-1,3-butadiene: the NH₂ pushes electrons to the far end of the diene, which bonds to the CH₂ of propenal. That puts NH₂ and CHO 1,2, not 1,3 (with the CHO endo).",
               sheet: regio12, sheetNote: "The book works it out for 1-methoxy-1,3-butadiene; the NH₂ pushes electrons the same way."),
        DAPick(id: "dap-9a", starts: "nb-da-s-9a", right: "nb-da-9a", wrong: "dap-9a-trans", rule: "Syn addition",
               why: "The two CH₃'s are cis on the dienophile, so they stay cis in the ring (both wedges). The reaction is concerted: there's no time for a group to change sides.",
               sheet: ["nbm-da-why-syn"]),
        DAPick(id: "dap-9b", starts: "nb-da-s-9b", right: "nb-da-9b", wrong: "dap-9b-cis", rule: "Syn addition",
               why: "The two CH₃'s are trans on the dienophile, so they stay trans in the ring (one wedge, one dash). The reaction is concerted: there's no time for a group to change sides.",
               sheet: ["nbm-da-why-syn"]),
        DAPick(id: "dap-9c", starts: "nb-da-s-9c", right: "nb-da-9c", wrong: "dap-9c-trans", rule: "Syn addition",
               why: "The two CN's are cis on the dienophile, so they stay cis in the ring (both wedges). The reaction is concerted: there's no time for a group to change sides.",
               sheet: ["nbm-da-why-syn"]),
    ]
}

struct DielsAlderPickView: View {
    static let setID = "da-pick-ch19"
    static var keys: [String] { DAPick.all.map(\.id) }
    static let title = "Diels–Alder: Pick the Product"
    private let roundLength = 10
    private var chapterURL: URL { NBGame.dielsAlder.chapterURL }
    private var linkLabel: String { NBGame.dielsAlder.linkLabel }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.da-pick-ch19") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [DAPick] = []
    @State private var choices: [String] = []
    @State private var index = 0
    @State private var picked: String?
    @State private var correctCount = 0
    @State private var showPaywall = false
    @State private var showWhy = false

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 14) {
                    if round.isEmpty && locked {
                        PlusLockedCard(title: Self.title, things: "reactions", chapterLabel: linkLabel,
                                       chapterURL: chapterURL, freeKey: "freeRounds.\(Self.setID)") { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "reactions",
                                         isPlus: plus.isPlus, chapterLabel: linkLabel, chapterURL: chapterURL,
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
        .navigationTitle("Pick the Product")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "reactions")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
        .sensoryFeedback(trigger: picked) { _, new in
            guard let new, index < round.count else { return nil }
            return new == round[index].right ? .success : .error
        }
    }

    private func question(_ r: DAPick) -> some View {
        // both products at one scale, so neither looks bigger or smaller than the other
        let sizes = choices.map { UIImage(named: $0)?.size ?? CGSize(width: 150, height: 120) }
        let maxW = sizes.map(\.width).max() ?? 150, maxH = sizes.map(\.height).max() ?? 120
        let f = min(2.2, 160 / maxW, 160 / maxH)
        // the diene + dienophile: the answer key's small drawings are enlarged to fill the card
        let ss = UIImage(named: r.starts)?.size ?? CGSize(width: 200, height: 100)
        let sf = min(2.4, 300 / ss.width, 130 / ss.height)
        return VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            VStack(spacing: 6) {
                Text(r.rule).font(.caption.bold()).foregroundStyle(.secondary)
                Image(r.starts).resizable().interpolation(.high)
                    .frame(width: ss.width * sf, height: ss.height * sf)
                    .accessibilityLabel("diene and dienophile")
            }
            .frame(maxWidth: .infinity)
            .padding(10)
            .paperCard(highlight: nil)
            .accessibilityIdentifier("starts")
            Text("Which product forms?").font(.headline)
            HStack(spacing: 10) {
                ForEach(Array(choices.enumerated()), id: \.element) { i, c in
                    let s = sizes[i]
                    Button { pick(c, for: r) } label: {
                        Image(c).resizable().interpolation(.high)
                            .frame(width: s.width * f, height: s.height * f)
                            .frame(maxWidth: .infinity, minHeight: maxH * f + 20)
                            .paperCard(highlight: highlight(c, r))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Product \(i + 1)")
                    .accessibilityIdentifier(c)
                }
            }
            if let picked {
                let right = picked == r.right
                VStack(alignment: .leading, spacing: 6) {
                    Label(right ? "Correct!" : "It's the other one", systemImage: right ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.headline).foregroundStyle(right ? .green : .red)
                    Text(r.why).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
                Button { showWhy = true } label: {
                    Label("See why", systemImage: "lightbulb").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.bordered).tint(.blue)
                .sheet(isPresented: $showWhy) {
                    NavigationStack { MechanismSheet(title: r.rule, images: r.sheet, note: r.sheetNote) }
                }
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    private func highlight(_ c: String, _ r: DAPick) -> Color? {
        guard let picked else { return nil }
        if c == r.right { return .green }
        if c == picked { return .red }
        return nil
    }

    private func pick(_ c: String, for r: DAPick) {
        guard picked == nil else { return }
        picked = c
        let right = c == r.right
        if right { correctCount += 1 }
        mastery.record(r.id, setID: Self.setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(DAPick.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem dap-endo puts it first
        if let first = debugFirstItems().lazy.compactMap(DAPick.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        setUp()
    }

    private func setUp() {
        picked = nil
        guard index < round.count else { return }
        let r = round[index]
        choices = [r.right, r.wrong].shuffled()
        #if DEBUG   // tests: -rightFirst puts the right product on the left
        if ProcessInfo.processInfo.arguments.contains("-rightFirst") { choices = [r.right, r.wrong] }
        #endif
    }

    private func next() {
        index += 1
        setUp()
    }
}
