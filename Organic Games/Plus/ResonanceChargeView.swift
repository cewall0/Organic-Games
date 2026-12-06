//
//  ResonanceChargeView.swift
//  Organic Games
//
//  Organic Games Plus: Where Does the Charge Go? (Ch. 4 resonance). A molecule drawn in the book: tap every atom that
//  shares the charge through resonance (or, for a neutral molecule, every partially positive atom), then Check.
//  The book's answer-key drawing follows (its red circles, or its red resonance structure).
//  Built 2026-12-05 at Dr. Wallace's request. Items are the exercises answered in the book: 4.3–4.13, 4.15
//  (answers pp. 637–640). Drawings and atoms: Tools/book_resonance_cut.py → Resonance/rs-* and ResonanceSites.swift;
//  `answers` are indexes into that atom list.
//

import SwiftUI

struct RSItem: Identifiable {
    enum Ask { case plus, minus, partialPlus }
    let id: String
    let name: String
    let ask: Ask
    let answers: Set<Int>
    let note: String

    var sites: [(String, Double, Double, Double, Double)] { (resonanceSites[id] ?? []).map { ($0.0, $0.1, $0.2, $0.1, $0.2) } }
    var answerImage: String { id + "-answer" }
    var prompt: String {
        switch ask {
        case .plus: "Tap every atom that shares the + charge."
        case .minus: "Tap every atom that shares the − charge."
        case .partialPlus: "Tap every atom that is partially positive."
        }
    }
    /// What to look for, in big type above the molecule (Dr. Wallace: the gray prompt alone was easy to miss)
    var goal: (symbol: String, title: String) {
        switch ask {
        case .plus: ("+", "Find the + charge")
        case .minus: ("−", "Find the − charge")
        case .partialPlus: ("δ+", "No charge drawn: find the δ+ atoms")
        }
    }

    static func byID(_ id: String) -> RSItem? { all.first { $0.id == id } }
    private static func r(_ k: String, _ name: String, _ ask: Ask, _ ans: Set<Int>, _ note: String) -> RSItem {
        RSItem(id: "rs-" + k, name: name, ask: ask, answers: ans, note: note)
    }
    static let all: [RSItem] = [
        r("4-3a", "cyclopentenyl cation", .plus, [1, 3],
          "The π electrons next to the + move one full step toward it, so the + moves to the far end of the double bond."),
        r("4-3b", "cyclopentenyl cation", .plus, [2],
          "No resonance: the π electrons would have to move 2 steps to reach the cation. The + stays on its carbon."),
        r("4-4", "hexadienyl cation", .plus, [0, 2, 4],
          "Each π bond moves one step toward the +, so the + lands on every other carbon: three in all."),
        r("4-5", "cycloheptatrienyl cation", .plus, [0, 1, 2, 3, 4, 5, 6],
          "The book draws seven resonance structures: the + visits every carbon of the ring."),
        r("4-6", "cyclohexenone", .partialPlus, [6, 4],
          "The O pulls the C=O π electrons toward itself (+ on the C=O carbon); then the C=C π electrons move toward that +, putting + on the far carbon of the C=C."),
        r("4-7", "a nitrile", .partialPlus, [0, 2, 4],
          "N pulls the C≡N π electrons (+ on the C of C≡N); then each C=C moves toward the +. That gives + on three carbons."),
        r("4-8", "benzaldehyde", .partialPlus, [8, 3, 6, 4],
          "O pulls the C=O π electrons (+ on the C=O carbon); then the ring's π bonds move it to both ortho carbons and the para carbon."),
        r("4-9", "an enolate", .minus, [0, 3],
          "The lone pair makes a C=C as the C=O π electrons move onto the O: the − is on the carbon and the O."),
        r("4-10", "1-nitropropane", .minus, [1, 2],
          "A lone pair on the O⁻ makes N=O as the other N=O π electrons move onto that O. The − trades between the two O's."),
        r("4-11", "cyclopentadienyl anion", .minus, [0, 1, 2, 3, 4],
          "The book draws five resonance structures: the − visits every carbon of the ring."),
        r("4-12", "phenoxide", .minus, [0, 2, 5, 3],
          "The O's lone pair moves into the ring: the − lands on the O, both ortho carbons, and the para carbon."),
        r("4-13", "a dienolate", .minus, [0, 3, 5],
          "The − moves from the end carbon through the C=C to the middle carbon, then onto the O."),
        r("4-15", "a hexadienyl anion", .minus, [0, 2, 4],
          "The lone pair makes a new π bond and each old π bond moves one step: the − lands on every other carbon."),
    ]
}

struct ResonanceChargeView: View {
    static let setID = "resonance-charge-ch4"
    static var keys: [String] { RSItem.all.map(\.id) }
    static let title = "Where Does the Charge Go?"
    static let chapterURL = URL(string: "https://organicchemistryguide.com/resonance-rules/")!
    private let roundLength = 10
    private let linkLabel = "Review resonance rules (Ch. 4) in the free textbook"

    private enum Phase: Equatable { case pick, wrong, right, shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.resonance-charge-ch4") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [RSItem] = []
    @State private var index = 0
    @State private var picked: Set<Int> = []
    @State private var phase: Phase = .pick
    @State private var missed = false
    @State private var correctCount = 0
    @State private var showPaywall = false

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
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
            .onChange(of: phase) { _, new in
                if new != .pick { withAnimation { proxy.scrollTo("why", anchor: .bottom) } }
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(Self.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "molecules")) } }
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

    private func marks(_ q: RSItem) -> [Int: Color] {
        var m: [Int: Color] = [:]
        switch phase {
        case .pick: for i in picked { m[i] = .orange }
        case .wrong: for i in picked { m[i] = q.answers.contains(i) ? .green : .red }
        case .right: for i in picked { m[i] = .green }
        case .shown: for i in q.answers { m[i] = .green }
        }
        return m
    }

    private func question(_ q: RSItem) -> some View {
        let border: Color? = switch phase {
        case .right, .shown: .green
        case .wrong: .red
        case .pick: nil
        }
        return VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            goalBanner(q)
            VStack(spacing: 6) {
                SitePicker(image: q.id, name: q.name, sites: q.sites, marks: marks(q), enabled: phase == .pick) { toggle($0) }
                Text(q.name).font(.caption).foregroundStyle(.red)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .paperCard(highlight: border)

            switch phase {
            case .pick:
                Text(q.prompt + " Tap again to unselect.")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                PlusWideButton(title: picked.isEmpty ? "Tap the atoms first" : "Check (\(picked.count) picked)") { check(q) }
                    .disabled(picked.isEmpty)
                    .opacity(picked.isEmpty ? 0.5 : 1)
                    .id("why")
            case .wrong:
                let wrongPicks = picked.subtracting(q.answers).count
                let left = q.answers.subtracting(picked).count
                result("Not quite", ok: false, line: [
                    wrongPicks > 0 ? "\(wrongPicks) of your atoms (red) never get the charge." : nil,
                    left > 0 ? "\(left) more atom\(left == 1 ? "" : "s") share\(left == 1 ? "s" : "") it." : nil,
                    "Move the electrons one step at a time and see where the charge lands.",
                ].compactMap { $0 }.joined(separator: " "))
                HStack(spacing: 10) {
                    Button { picked = picked.intersection(q.answers); phase = .pick } label: {
                        Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    PlusWideButton(title: "Show answer") { phase = .shown }
                }
                .id("why")
            case .right, .shown:
                result(phase == .shown ? "Here it is" : missed ? "Correct, after a miss" : "Correct!", ok: phase == .right, line: q.note)
                VStack(spacing: 6) {
                    Text("From the answer key").font(.caption.bold()).foregroundStyle(.secondary)
                    StructureImage(name: q.answerImage, scale: 1.3, label: "answer key drawing").frame(maxHeight: 170)
                }
                .frame(maxWidth: .infinity)
                .padding(10)
                .paperCard(highlight: nil)
                .environment(\.colorScheme, .light)
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    private func goalBanner(_ q: RSItem) -> some View {
        let tint: Color = q.ask == .minus ? .blue : .indigo
        return HStack(spacing: 12) {
            Text(q.goal.symbol)
                .font(.system(size: q.ask == .partialPlus ? 20 : 28, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(tint))
                .accessibilityHidden(true)
            Text(q.goal.title).font(.title3.bold()).foregroundStyle(tint)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(tint.opacity(0.12)))
        .accessibilityElement(children: .combine)
    }

    private func result(_ title: String, ok: Bool, line: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: ok ? "checkmark.circle.fill" : phase == .shown ? "info.circle.fill" : "xmark.circle.fill")
                .font(.headline).foregroundStyle(ok ? .green : phase == .shown ? .orange : .red)
            Text(line).font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
    }

    private func toggle(_ site: Int) {
        guard phase == .pick else { return }
        if picked.contains(site) { picked.remove(site) } else { picked.insert(site) }
    }

    private func check(_ q: RSItem) {
        let right = picked == q.answers
        if !missed { mastery.record(q.id, setID: Self.setID, firstTry: right); if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) } }
        if right {
            if !missed { correctCount += 1 }
            phase = .right
        } else {
            missed = true
            phase = .wrong
        }
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(RSItem.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem rs-4-12 puts it first
        if let first = debugFirstItems().lazy.compactMap(RSItem.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        picked = []
        missed = false
        phase = .pick
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}
