//
//  DrawArrowView.swift
//  Organic Games
//
//  Organic Games Plus: Draw the Arrow (Ch. 8, exercise 8.7). Two molecules drawn in the book: tap where the arrow
//  starts (the most negative, nucleophilic site on the left molecule), then where it ends (the most positive,
//  electrophilic site on the right one). Then the book's answer-key drawing appears with its red arrow.
//  Built 2026-12-05 at Dr. Wallace's request, third of the Ch. 8 arrow games (after Find the Nucleophile / Electrophile).
//  Drawings and tappable sites come from the book (Tools/book_nucelec_cut.py → NucElec/ar-* and NucElecSites.swift);
//  `starts` and `ends` are indexes into that site list (any of them is right).
//

import SwiftUI

struct ARItem: Identifiable {
    let id: String
    let name: String
    let starts: [Int]
    let ends: [Int]
    let note: String

    var sites: [(String, Double, Double, Double, Double)] { nucElecSites[id] ?? [] }
    var answerImage: String { id + "-answer" }

    /// true if the site is on the left molecule: the two molecules are split at the widest horizontal gap between sites
    func onLeft(_ site: Int) -> Bool {
        let all = sites
        guard all.count > 1, site < all.count else { return true }
        var xs: [Double] = all.map { t in (t.1 + t.3) / 2 }
        xs.sort()
        var cut = 0.5, widest = -1.0
        for j in 0..<(xs.count - 1) {
            let gap: Double = xs[j + 1] - xs[j]
            if gap > widest { widest = gap; cut = (xs[j] + xs[j + 1]) / 2 }
        }
        let x: Double = (all[site].1 + all[site].3) / 2
        return x < cut
    }

    static func byID(_ id: String) -> ARItem? { all.first { $0.id == id } }
    private static func a(_ k: String, _ name: String, _ s: [Int], _ e: [Int], _ note: String) -> ARItem {
        ARItem(id: "ar-" + k, name: name, starts: s, ends: e, note: note)
    }
    static let all: [ARItem] = [
        a("meo-methyl", "methoxide + methyl cation", [6], [7], "From the O⁻ (lone pairs and a − charge) to the C⁺."),
        a("propynide-acetone", "propynide + acetone", [6], [11], "From the C⁻ of the triple bond to the C=O carbon, which the O makes positive."),
        a("amide-hcl", "amide ion + HCl", [3], [6], "From the N⁻ to the H. Cl pulls electron density away from the H, so the H is positive."),
        a("alkene-bh3", "an alkene + borane", [0], [8], "The alkene has no charge and no lone pairs, so the arrow starts at the π bond. It ends at the B, which has only 6 electrons."),
        a("alkene-br", "an alkene + Br⁺", [0], [5], "From the π bond to the positive Br⁺."),
        a("acetone-h2so4", "acetone + sulfuric acid", [9], [16, 17], "From a lone pair on the C=O oxygen to an H of the acid. The O–H oxygen makes that H positive."),
        a("grignard-acetone", "ethyl magnesium bromide + acetone", [5, 1], [12],
          "Mg is a positive metal, so the C attached to it is negative. Start at that C or the C–Mg bond, and end at the C=O carbon."),
        a("nacc-acetone", "sodium propynide + acetone", [3, 7], [13],
          "Na is a positive metal, so the C attached to it is negative. Start at the C–Na bond (or that C), and end at the C=O carbon."),
        a("hydride-formaldehyde", "hydride + formaldehyde", [3], [5], "From the H⁻ to the C=O carbon."),
        a("nh3-proton", "ammonia + H⁺", [6], [9], "From the lone pair on the N to the H⁺."),
        a("nacc-ch3br", "sodium propynide + bromomethane", [3, 5], [11],
          "Start at the C–Na bond (or the negative C next to Na), and end at the C attached to the electronegative Br."),
        a("benzene-alcl3", "benzene + AlCl₃", [0, 2, 4], [9], "Benzene has no charge and no lone pairs, so the arrow starts at a π bond. It ends at the Al, a positive metal with only 6 electrons."),
        a("benzene-no2", "benzene + nitronium ion", [0, 2, 4], [8], "From a π bond of the ring to the N with the + charge."),
        a("epoxide-proton", "an epoxide + H⁺", [3], [4], "From a lone pair on the O (not drawn) to the H⁺."),
        a("water-tbu", "water + t-butyl cation", [6], [8], "From a lone pair on the O (not drawn) to the C⁺."),
    ]
}

struct DrawArrowView: View {
    static let setID = "draw-arrow-ch8"
    static var keys: [String] { ARItem.all.map(\.id) }
    static let title = "Draw the Arrow"
    static let chapterURL = URL(string: "https://organicchemistryguide.com/finding-electrophilic-sites/")!
    private let roundLength = 10
    private let linkLabel = "Review nucleophiles and electrophiles (Ch. 8) in the free textbook"

    private enum Phase: Equatable { case start, end, wrongStart, wrongEnd, right, shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.draw-arrow-ch8") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [ARItem] = []
    @State private var index = 0
    @State private var startSite: Int?
    @State private var wrongSide = false   // tapped the right molecule first
    @State private var tapped: Int?
    @State private var phase: Phase = .start
    @State private var missed = false
    @State private var recorded = false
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
            .onChange(of: phase) { _, new in
                if new != .start && new != .end { withAnimation { proxy.scrollTo("why", anchor: .bottom) } }
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(Self.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "pairs")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
        .sensoryFeedback(trigger: phase) { _, new in
            switch new {
            case .right: return .success
            case .wrongStart, .wrongEnd: return .error
            default: return nil
            }
        }
    }

    private func question(_ q: ARItem) -> some View {
        let border: Color? = switch phase {
        case .right, .shown: .green
        case .wrongStart, .wrongEnd: .red
        default: nil
        }
        var mark: [Int: Color] = [:]
        switch phase {
        case .start: break
        case .wrongStart: if let t = tapped { mark[t] = .red }
        case .end: if let s = startSite { mark[s] = .green }
        case .wrongEnd: if let s = startSite { mark[s] = .green }; if let t = tapped { mark[t] = .red }
        case .right: if let s = startSite { mark[s] = .green }; if let t = tapped { mark[t] = .green }
        case .shown: mark[startSite ?? q.starts[0]] = .green; mark[q.ends[0]] = .green
        }
        return VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            VStack(spacing: 6) {
                SitePicker(image: q.id, name: q.name, sites: q.sites, marks: mark,
                           enabled: phase == .start || phase == .end) { tap(q, $0) }
                Text(q.name).font(.caption).foregroundStyle(.red)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .paperCard(highlight: border)

            switch phase {
            case .start:
                if wrongSide {
                    step(1, "That's the right molecule. The arrow starts on the left molecule: tap its most negative spot first.", warn: true)
                } else {
                    step(1, "Tap where the arrow starts: the most negative, nucleophilic site on the left molecule.")
                }
            case .end:
                step(2, "Now tap where the arrow ends: the most positive, electrophilic site on the right molecule.")
            case .wrongStart, .wrongEnd:
                result("Not that one", ok: false, line: phase == .wrongStart
                       ? "The arrow starts at the electrons: look for a − charge or a metal first, then lone pairs, then π bonds."
                       : "The arrow ends at the most positive atom: a + charge or an atom without a full octet first, then an atom attached to an electronegative atom.")
                HStack(spacing: 10) {
                    Button { tapped = nil; phase = phase == .wrongStart ? .start : .end } label: {
                        Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    PlusWideButton(title: "Show answer") { tapped = nil; record(q); phase = .shown }
                }
                .id("why")
            case .right, .shown:
                result(phase == .shown ? "Here it is" : missed ? "Correct, after a miss" : "Correct!", ok: phase == .right, line: q.note)
                VStack(spacing: 6) {
                    Text("From the answer key").font(.caption.bold()).foregroundStyle(.secondary)
                    StructureImage(name: q.answerImage, scale: 1.3, label: "answer key drawing with the arrow").frame(maxHeight: 190)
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

    private func step(_ n: Int, _ text: String, warn: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(n)").font(.subheadline.bold()).foregroundStyle(.white)
                .frame(width: 24, height: 24).background(Circle().fill(Color.orange))
            Text(text).font(warn ? .subheadline.bold() : .subheadline).foregroundStyle(warn ? Color.orange : Color.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .id("why")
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

    private func tap(_ q: ARItem, _ site: Int) {
        switch phase {
        case .start:
            if !q.onLeft(site) {   // not a miss: just point them to the left molecule
                wrongSide = true
            } else if q.starts.contains(site) {
                startSite = site
                wrongSide = false
                phase = .end
            } else {
                tapped = site; missed = true; wrongSide = false; phase = .wrongStart
            }
        case .end:
            tapped = site
            if q.ends.contains(site) {
                if !missed { correctCount += 1 }
                record(q)
                phase = .right
            } else {
                missed = true; phase = .wrongEnd
            }
        default: break
        }
    }

    /// once per pair: right on the first try only if neither tap missed
    private func record(_ q: ARItem) {
        guard !recorded else { return }
        recorded = true
        mastery.record(q.id, setID: Self.setID, firstTry: !missed && phase != .wrongStart && phase != .wrongEnd)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(ARItem.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem ar-meo-methyl puts it first
        if let first = debugFirstItems().lazy.compactMap(ARItem.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        tapped = nil
        startSite = nil
        wrongSide = false
        missed = false
        recorded = false
        phase = .start
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}
