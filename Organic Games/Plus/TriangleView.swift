//
//  TriangleView.swift
//  Organic Games
//
//  Organic Games Plus: Triangle Reactions (Ch. 11, 14, 15). Dr. Wallace's "triangle reactions" (11.6, 15.9): a
//  three-membered ring (mercurinium, bromonium, or epoxide) opened by a nucleophile. A + triangle has its money
//  under the most bags, so even a weak criminal reaches for the more substituted carbon; a neutral (O) triangle has
//  no money, and the strong criminal punches the side easiest to reach, the less substituted carbon.
//  The starting molecule is drawn from the book: tap the carbon the nucleophile attacks; the book's product follows.
//  Built 2026-12-05 at Dr. Wallace's request. Drawings: Tools/book_triangle_cut.py → Triangle/tr-*.
//  Left out: reactions where both carbons get the same group (Br₂ alone, the anti-diols, symmetric alkenes),
//  since the product can't show which carbon was attacked.
//

import SwiftUI

struct TRItem: Identifiable {
    enum Triangle { case plus, neutral }
    let id: String
    let name: String
    let source: String           // "11.3 c" (answer key) or "15.10.1" (worked in the chapter)
    let fromKey: Bool
    let reagents: String
    let nucleophile: String      // as the student sees it attack: "H₂O", "CH₃⁻ (the Grignard)"
    let triangle: Triangle
    let weak: Bool
    let sites: [(Double, Double)]   // the two triangle carbons, in fractions of the drawing
    let answer: Int
    let note: String

    var image: String { id }
    /// an alkene: the triangle (mercurinium or bromonium) isn't drawn, it forms first
    var ring: String? { reagents.contains("Hg") ? "mercurinium" : reagents.contains("Br₂") ? "bromonium" : nil }
    var prompt: String {
        if ring != nil { return "Which carbon of the triangle does \(nucleophile) attack? Tap it." }
        return "Which carbon of the triangle does \(nucleophile) attack? Tap it."
    }
    var answerImage: String { id + "-answer" }
    /// an alkene's triangle intermediate (made from its drawing): the picture to tap, with its two carbons
    var triangleImage: String? { triangleIntermediateSites[id] == nil ? nil : id + "-tri" }
    var pickerSites: [(String, Double, Double, Double, Double)] {
        (triangleIntermediateSites[id] ?? sites).map { ("C", $0.0, $0.1, $0.0, $0.1) }
    }
    /// the first step only: it makes the triangle ("1. Hg(OAc)₂, H₂O" → "Hg(OAc)₂, H₂O")
    var firstStep: String {
        let line = reagents.split(separator: "\n").first.map(String.init) ?? reagents
        return line.hasPrefix("1. ") || line.hasPrefix("1) ") ? String(line.dropFirst(3)) : line
    }

    var hint: String {
        switch triangle {
        case .plus:
            return "The triangle holds up a + sign: the victim has money, and it's in the pocket under the most bags (the more substituted carbon)."
                + (weak ? " \(nucleophile) is a weak criminal: he only reaches for the money." : " \(nucleophile) goes for the money.")
        case .neutral:
            return "The triangle holds up an O sign: no money. \(nucleophile) is a strong criminal: he punches the side that's easiest to reach (the less substituted carbon)."
        }
    }

    static func byID(_ id: String) -> TRItem? { all.first { $0.id == id } }
    private static func t(_ k: String, _ name: String, _ src: String, key: Bool, _ rg: String, _ nuc: String, _ tri: Triangle,
                          weak: Bool, _ s: [(Double, Double)], _ ans: Int, _ note: String) -> TRItem {
        TRItem(id: "tr-" + k, name: name, source: src, fromKey: key, reagents: rg, nucleophile: nuc, triangle: tri, weak: weak,
               sites: s, answer: ans, note: note)
    }

    private static let hgNote = "Hg⁺ makes a mercurinium triangle (+). "
    static let all: [TRItem] = [
        // alkenes: the triangle forms first (mercurinium or bromonium), then the weak nucleophile opens it
        t("11-3c", "1-methylcyclopentene", "11.3 c", key: true, "1. Hg(OAc)₂, H₂O\n2. NaBH₄", "H₂O", .plus, weak: true,
          [(0.6227, 0.3936), (0.3344, 0.0624)], 0,
          hgNote + "Water attacks the more substituted carbon, and NaBH₄ swaps the Hg for H: the Markovnikov alcohol."),
        t("11-3d", "2-methylbut-1-ene", "11.3 d", key: true, "1. Hg(OAc)₂, CH₃OH\n2. NaBH₄", "CH₃OH", .plus, weak: true,
          [(0.6159, 0.457), (0.97, 0.457)], 0,
          hgNote + "Methanol attacks the more substituted carbon, so the OCH₃ ends up there (Markovnikov ether)."),
        t("11-5c", "1-methylcyclopentene", "11.5 c", key: true, "Br₂, H₂O", "H₂O", .plus, weak: true,
          [(0.6253, 0.3926), (0.327, 0.0431)], 0,
          "Br₂ makes a bromonium triangle (+). Water (there's far more of it than Br⁻) attacks the more substituted carbon, anti to the Br: a bromohydrin."),
        t("15-2", "propene", "15.2", key: true, "1. Hg(OAc)₂ in EtOH\n2. NaBH₄", "EtOH", .plus, weak: true,
          [(0.499, 0.1094), (0.9534, 0.7199)], 0,
          hgNote + "Ethanol attacks the middle (more substituted) carbon: ethyl isopropyl ether."),
        t("15-11b", "1-methylcyclopentene", "15.11 b", key: false, "1) Hg(OAc)₂, ROH\n2) NaBH₄", "ROH", .plus, weak: true,
          [(0.6752, 0.6386), (0.1501, 0.6421)], 0,
          hgNote + "The alcohol attacks the carbon with the methyl, so the OR ends up there."),
        t("15-11n", "1-methylcyclopentene", "15.11 n", key: false, "Br₂, H₂O", "H₂O", .plus, weak: true,
          [(0.7593, 0.686), (0.3341, 0.6833)], 0,
          "Br₂ makes a bromonium triangle (+). Water attacks the carbon with the methyl, anti to the Br: the OH goes there."),
        // epoxides in acid: protonated, a + triangle
        t("15-5b", "2,2-diethyloxirane", "15.5 B", key: true, "H⁺, CH₃OH", "CH₃OH", .plus, weak: true,
          [(0.6097, 0.4108), (0.9674, 0.4208)], 0,
          "The acid puts an H on the O (+). Methanol attacks the carbon with the two ethyls: the OCH₃ goes there, the OH on the CH₂."),
        t("15-5c", "2,2-diethyloxirane", "15.5 C", key: true, "HBr", "Br⁻", .plus, weak: false,
          [(0.6097, 0.4108), (0.9674, 0.4208)], 0,
          "HBr puts an H on the O (+). Br⁻ attacks the more substituted carbon: Br there, OH on the CH₂."),
        t("15-11p", "1-methylcyclopentene oxide", "15.11 p", key: false, "HBr", "Br⁻", .plus, weak: false,
          [(0.7216, 0.6088), (0.3914, 0.5867)], 0,
          "HBr puts an H on the O (+). Br⁻ attacks from the back side at the carbon with the methyl, anti to the OH."),
        t("15-11r", "2,2-dimethyloxirane", "15.11 r", key: false, "H⁺, CH₃OH", "CH₃OH", .plus, weak: true,
          [(0.657, 0.5264), (0.0441, 0.5343)], 0,
          "The acid puts an H on the O (+). Methanol attacks the carbon with two methyls: OCH₃ there, OH on the CH₂."),
        t("15-10-1", "trimethyloxirane", "15.10.1", key: false, "HBr", "Br⁻", .plus, weak: false,
          [(0.5996, 0.5542), (0.3204, 0.5564)], 0,
          "HBr puts an H on the O (+). Br⁻ attacks from the back side at the carbon with two CH₃'s, the one with more positive charge."),
        t("15-10-3", "2,2-dimethyloxirane", "15.10.3", key: false, "H⁺, CH₃OH", "CH₃OH", .plus, weak: true,
          [(0.6646, 0.6505), (0.0379, 0.6582)], 0,
          "The acid puts an H on the O (+). Methanol attacks the more substituted, more positive carbon: an ether anti to an OH."),
        // epoxides with a strong nucleophile: a neutral triangle
        t("15-5d", "2,2-diethyloxirane", "15.5 D", key: true, "1. CH₃MgBr\n2. H₃O⁺", "CH₃⁻ (the Grignard)", .neutral, weak: false,
          [(0.6097, 0.4108), (0.9674, 0.4208)], 1,
          "No acid: the epoxide stays neutral. The Grignard's CH₃ attacks the CH₂, and acid quenches the O⁻ to OH."),
        t("15-11s", "2,2-dimethyloxirane", "15.11 s", key: false, "1) CH₃MgBr\n2) H₃O⁺", "CH₃⁻ (the Grignard)", .neutral, weak: false,
          [(0.7337, 0.5212), (0.0526, 0.529)], 1,
          "The epoxide is neutral. The Grignard's CH₃ attacks the less crowded CH₂, and acid quenches the O⁻ to OH."),
        t("15-10-4", "2,2-dimethyloxirane", "15.10.4", key: false, "1. CH₃O⁻\n2. H₃O⁺", "CH₃O⁻", .neutral, weak: false,
          [(0.5895, 0.5606), (0.0285, 0.5682)], 1,
          "The epoxide is neutral. The aggressive CH₃O⁻ attacks the less substituted carbon: the opposite of the acid reaction (15.10.3)."),
        t("14-grignard", "2,2-dimethyloxirane", "Ch. 14", key: false, "1. CH₃MgBr\n2. H₃O⁺", "CH₃⁻ (the Grignard)", .neutral, weak: false,
          [(0.5383, 0.5087), (0.0319, 0.5159)], 1,
          "The Grignard attacks the easiest side, the CH₂. Two carbons end up between the new CH₃ and the OH."),
        t("11-24-4", "an epoxide", "11.24.4", key: false, "1. R–C≡C⁻\n2. H₂O, H⁺", "R–C≡C⁻ (an acetylide)", .neutral, weak: false,
          [(0.5355, 0.3823), (0.0262, 0.3835)], 1,
          "The epoxide is neutral (no + sign). The aggressive acetylide attacks the less crowded CH₂, then acid makes the OH."),
    ]
}

struct TriangleView: View {
    static let setID = "triangle-reactions"
    static var keys: [String] { TRItem.all.map(\.id) }
    static let title = "Triangle Reactions"
    static let chapterURL = URL(string: "https://organicchemistryguide.com/triangle-reactions/")!
    private let roundLength = 10
    private let linkLabel = "Read Triangle Reactions in Dr. Wallace's free textbook"

    private enum Phase: Equatable { case pick, right, wrong }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.triangle-reactions") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [TRItem] = []
    @State private var index = 0
    @State private var picked: Int?
    @State private var phase: Phase = .pick
    @State private var correctCount = 0
    @State private var showPaywall = false
    @State private var showIntro = true

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 14) {
                    if showIntro {
                        intro
                    } else if round.isEmpty && locked {
                        PlusLockedCard(title: Self.title, things: "reactions", chapterLabel: linkLabel,
                                       chapterURL: Self.chapterURL, freeKey: "freeRounds.\(Self.setID)") { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "reactions",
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
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "reactions")) } }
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

    private func marks(_ q: TRItem) -> [Int: Color] {
        guard let picked else { return [:] }
        switch phase {
        case .pick: return [picked: .orange]
        case .right: return [picked: .green]
        case .wrong: return [picked: .red, q.answer: .green]
        }
    }

    private func question(_ q: TRItem) -> some View {
        let border: Color? = switch phase {
        case .right: .green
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
            Group {
                if let tri = q.triangleImage, let ring = q.ring {
                    // an alkene: its first step makes the + triangle, and that's what gets tapped
                    VStack(spacing: 8) {
                        HStack(spacing: 14) {
                            StructureImage(name: q.image, scale: 1.0, label: q.name).frame(maxHeight: 90)
                            VStack(spacing: 2) {
                                Text(q.firstStep).font(.subheadline.weight(.semibold)).foregroundStyle(.black)
                                Image(systemName: "arrow.right").font(.title2).foregroundStyle(.black)
                            }
                            .fixedSize()
                        }
                        Image(systemName: "arrow.down").font(.title3).foregroundStyle(.black)
                        SitePicker(image: tri, name: "\(ring) ion", sites: q.pickerSites, marks: marks(q), enabled: phase == .pick) { tap(q, $0) }
                        Text("\(ring) ion").font(.caption).foregroundStyle(.red)
                    }
                } else {
                    HStack(spacing: 18) {
                        SitePicker(image: q.image, name: q.name, sites: q.pickerSites, marks: marks(q), enabled: phase == .pick) { tap(q, $0) }
                        VStack(spacing: 4) {
                            Text(q.reagents).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading).foregroundStyle(.black)
                            Image(systemName: "arrow.right").font(.title2).foregroundStyle(.black)
                        }
                        .fixedSize()
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .paperCard(highlight: border)
            .environment(\.colorScheme, .light)
            Text(q.fromKey ? "Exercise \(q.source)" : "From the book, \(q.source)")
                .font(.caption).foregroundStyle(.secondary)

            switch phase {
            case .pick:
                Text(q.prompt)
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .id("why")
            case .right, .wrong:
                VStack(alignment: .leading, spacing: 6) {
                    Label(phase == .right ? "Correct!" : "Not quite", systemImage: phase == .right ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.headline).foregroundStyle(phase == .right ? .green : .red)
                    if phase == .wrong { Text(q.hint).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
                    Text(q.note).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
                VStack(spacing: 6) {
                    Text(q.fromKey ? "From the answer key" : "The book's product").font(.caption.bold()).foregroundStyle(.secondary)
                    StructureImage(name: q.answerImage, scale: 1.3, label: "product drawing").frame(maxHeight: 170)
                }
                .frame(maxWidth: .infinity)
                .padding(10)
                .paperCard(highlight: nil)
                .environment(\.colorScheme, .light)
                Link(destination: Self.chapterURL) {
                    Label("The triangle-reaction story, in Dr. Wallace's free textbook", systemImage: "book")
                        .font(.subheadline)
                }
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    /// Shown each time the game opens: where this way of teaching comes from (Dr. Wallace's own story, in his
    /// textbook), a link to it, and the button to start
    private var intro: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Dr. Wallace's Triangle Reactions", systemImage: "triangle").font(.title3.bold())
            Text("WallaceWay Organic, Dr. Wallace's free textbook, teaches these reactions in a unique way: with triangle intermediates and an analogy.")
                .font(.body).fixedSize(horizontal: false, vertical: true)
            Text("If you'd like to learn it that way, read it first. If you don't need it, that's fine: just play.")
                .font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Link(destination: Self.chapterURL) {
                Label("Read Triangle Reactions at organicchemistryguide.com", systemImage: "book")
                    .font(.subheadline.weight(.semibold))
            }
            PlusWideButton(title: "Play game") { showIntro = false }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .paperCard(highlight: nil)
    }

    private func tap(_ q: TRItem, _ site: Int) {
        guard phase == .pick else { return }
        picked = site
        let right = site == q.answer
        mastery.record(q.id, setID: Self.setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }
        if right { correctCount += 1 }
        phase = right ? .right : .wrong
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(TRItem.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem tr-15-5d puts it first
        if let first = debugFirstItems().lazy.compactMap(TRItem.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        picked = nil
        phase = .pick
    }

    private func next() {
        index += 1
        picked = nil
        phase = .pick
    }
}
