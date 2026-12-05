//
//  NucElecView.swift
//  Organic Games
//
//  Organic Games Plus: Find the Nucleophile (Ch. 8, exercise 8.5). A molecule drawn in the book: tap its most negative,
//  nucleophilic site, where the arrow would start (an atom with a lone pair or a − charge, a π bond, or the bond to a
//  metal). Then the book's answer-key drawing appears with its red arrow and notes.
//  Built 2026-12-05 at Dr. Wallace's request, first of three: Find the Electrophile (8.6) and Draw the Arrow (8.7) next.
//  Drawings and every tappable site come from the book (Tools/book_nucelec_cut.py → NucElec/ne-* and NucElecSites.swift);
//  `answers` are indexes into that site list (any of them is right, like the book's "either is acceptable").
//

import SwiftUI

struct NEItem: Identifiable {
    let id: String
    let name: String
    let answers: [Int]
    let note: String

    var sites: [(String, Double, Double, Double, Double)] { nucElecSites[id] ?? [] }
    var answerImage: String { id + "-answer" }

    static func byID(_ id: String) -> NEItem? { (nucleophiles + electrophiles).first { $0.id == id } }
    private static func n(_ k: String, _ name: String, _ ans: [Int], _ note: String) -> NEItem {
        NEItem(id: "ne-" + k, name: name, answers: ans, note: note)
    }

    static let metal = "When a metal is attached, the atom (or bond) next to the metal is the most negative site. Your arrow starts there."
    static let nucleophiles: [NEItem] = [
        n("nanh2", "sodium amide", [1], "Na⁺ is attached to the N, so the N is negative (NH₂⁻). The arrow starts at the N."),
        n("kotbu", "potassium t-butoxide", [8], "K⁺ is attached to the O, so the O is negative (t-butoxide). The arrow starts at the O."),
        n("nh3", "ammonia", [5], "No charge and no π bond, so look for lone pairs: the N's lone pair is the nucleophilic site."),
        n("buli", "butyl lithium", [3, 10], "Li⁺ is attached to the end carbon, so that carbon is negative. Start the arrow at the carbon or at the C–Li bond: either is acceptable."),
        n("alh4-ion", "lithium aluminum hydride", [0, 1, 2, 3, 4, 5, 9, 11, 12, 13],
          "Aluminum is a positive metal, so the H's attached to it are negative hydrides. Start the arrow at an H or an Al–H bond."),
        n("thf", "tetrahydrofuran (THF)", [5], "There are lone pairs of electrons on the O that are not drawn. They're the nucleophilic site."),
        n("bumgbr", "butyl magnesium bromide", [9, 13], "Mg⁺ is attached to the end carbon, so that carbon is negative. Start the arrow at the carbon or the C–Mg bond."),
        n("nh2-anion", "amide ion", [2], "The N has the − charge (and its lone pairs): the most negative site."),
        n("butyl-anion", "butyl anion", [9], "The carbon with the − charge and the lone pair is the most negative site."),
        n("ether", "an ether", [10], "No charge and no π bond: the O's lone pairs (not drawn) are the nucleophilic site."),
        n("pyridine", "pyridine", [5], "The N's lone pair is the most negative site. The ring's π electrons are tied up in the aromatic ring."),
        n("propyne", "propyne", [0, 1], "No charge and no lone pairs: the triple bond's π electrons are the nucleophilic site."),
        n("alkene", "2-methylpropene", [0], "No charge and no lone pairs: the double bond's π electrons are the nucleophilic site."),
        n("methanol", "methanol", [4], "The O's lone pairs (not drawn) are the nucleophilic site."),
        n("nacc", "sodium propynide", [3], "The negative C next to the Na⁺ is much more negative than the π bond. Start the arrow at the Na–C bond."),
        n("tbuok", "potassium t-butoxide", [1], "The K⁺ is attached to the O⁻. The arrow starts at the O."),
        n("benzene", "benzene", [0, 2, 4], "No charge and no lone pairs: a π bond of the ring is the nucleophilic site."),
        n("lialh4", "lithium aluminum hydride", [2], "The H⁻ is attached to Al. The arrow starts at the H."),
        n("epoxide", "ethylene oxide (an epoxide)", [3], "The O's lone pairs (not drawn) are the nucleophilic site."),
    ]

    private static func e(_ k: String, _ name: String, _ ans: [Int], _ note: String) -> NEItem {
        NEItem(id: "el-" + k, name: name, answers: ans, note: note)
    }
    static let electrophiles: [NEItem] = [
        e("tbu-cation", "t-butyl cation", [8], "The C with the + charge has only 6 electrons around it. The arrow ends there."),
        e("hcl", "hydrogen chloride", [1], "Cl is more electronegative than H, so the H is positive. The arrow ends at the H."),
        e("h2so4", "sulfuric acid", [6, 12], "Each O pulls electron density away from its H, so either H is the most positive site."),
        e("alcl3", "aluminum chloride", [7], "Al is a positive metal next to three electronegative Cl atoms, and it has only 6 electrons around it."),
        e("ch3br", "bromomethane", [2], "Br is more electronegative than C, so the C attached to Br is positive."),
        e("acetone", "acetone", [8], "The O pulls electron density from the C=O carbon, so that carbon is the most positive site."),
        e("propanol", "1-propanol", [5], "O is the most electronegative atom. It pulls the most electron density from the H, making the H very positive. The H is also on the outside, easy for the nucleophile to reach."),
        e("co2", "carbon dioxide", [3], "Two O atoms pull electron density from the C in the middle, so the C is the most positive site."),
        e("borane", "a dialkylborane", [13], "B only has 6 electrons around it, so the B is the electrophilic site."),
        e("epoxide", "ethylene oxide (an epoxide)", [4, 5], "O is more electronegative than C, making each C positive. Either C works here."),
        e("mesylate", "an alkyl mesylate", [19], "The C attached to the electronegative O is the most positive. (The C on the S side is attached to the less electronegative S.)"),
        e("ester", "ethyl acetate (an ester)", [9], "Two O atoms pull electron density from the C=O carbon, so that carbon is the most positive site."),
        e("febr3", "iron(III) bromide", [7], "Fe is a positive metal next to three electronegative Br atoms."),
        e("iodide", "an alkyl iodide", [10], "The C attached to the electronegative I is the most positive."),
    ]
}

/// Which Ch. 8 site game: Find the Nucleophile (8.5) or Find the Electrophile (8.6).
struct NEGame {
    let setID: String
    let title: String
    let chapterURL: URL
    let linkLabel: String
    let items: [NEItem]
    let prompt: String
    let hint: String
    var keys: [String] { items.map(\.id) }

    static let nucleophile = NEGame(
        setID: "find-nucleophile-ch8", title: "Find the Nucleophile",
        chapterURL: URL(string: "https://organicchemistryguide.com/finding-nucleophilic-sites/")!,
        linkLabel: "Review finding nucleophilic sites (Ch. 8) in the free textbook", items: NEItem.nucleophiles,
        prompt: "Tap the most negative, nucleophilic site: where the arrow starts.",
        hint: "Look for a − charge or a metal first, then lone pairs, then π bonds.")
    static let electrophile = NEGame(
        setID: "find-electrophile-ch8", title: "Find the Electrophile",
        chapterURL: URL(string: "https://organicchemistryguide.com/finding-electrophilic-sites/")!,
        linkLabel: "Review finding electrophilic sites (Ch. 8) in the free textbook", items: NEItem.electrophiles,
        prompt: "Tap the most positive, electrophilic site: where the arrow ends.",
        hint: "Look for a + charge or an atom without a full octet first, then an atom attached to an electronegative atom.")
}

struct NucElecView: View {
    let game: NEGame
    private var setID: String { game.setID }
    private var keys: [String] { game.keys }
    private var title: String { game.title }
    private var chapterURL: URL { game.chapterURL }
    private var linkLabel: String { game.linkLabel }
    private let roundLength = 10

    private enum Phase: Equatable { case pick, wrong, right, shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage private var freeRoundsUsed: Int
    init(game: NEGame = .nucleophile) {
        self.game = game
        _freeRoundsUsed = AppStorage(wrappedValue: 0, "freeRounds.\(game.setID)")
    }
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [NEItem] = []
    @State private var index = 0
    @State private var tapped: Int?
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
                        PlusLockedCard(title: title, things: "molecules", chapterLabel: linkLabel,
                                       chapterURL: chapterURL, freeKey: "freeRounds.\(setID)") { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: setID, keys: keys, things: "molecules",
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
            .onChange(of: phase) { _, new in
                if new != .pick { withAnimation { proxy.scrollTo("why", anchor: .bottom) } }
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(title)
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

    private func question(_ q: NEItem) -> some View {
        let border: Color? = switch phase {
        case .right, .shown: .green
        case .wrong: .red
        case .pick: nil
        }
        let mark: [Int: Color] = switch phase {
        case .pick: [:]
        case .wrong: tapped.map { [$0: .red] } ?? [:]
        case .right: tapped.map { [$0: .green] } ?? [:]
        case .shown: [q.answers[0]: .green]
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
                SitePicker(image: q.id, name: q.name, sites: q.sites, marks: mark, enabled: phase == .pick) { tap(q, $0) }
                Text(q.name).font(.caption).foregroundStyle(.red)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .paperCard(highlight: border)

            switch phase {
            case .pick:
                Text(game.prompt)
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .id("why")
            case .wrong:
                result("Not that one", ok: false, line: game.hint)
                HStack(spacing: 10) {
                    Button { tapped = nil; phase = .pick } label: {
                        Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    PlusWideButton(title: "Show answer") { tapped = nil; phase = .shown }
                }
                .id("why")
            case .right, .shown:
                result(phase == .shown ? "Here it is" : missed ? "Correct, after a miss" : "Correct!", ok: phase == .right, line: q.note)
                VStack(spacing: 6) {
                    Text("From the answer key").font(.caption.bold()).foregroundStyle(.secondary)
                    StructureImage(name: q.answerImage, scale: 1.3, label: "answer key drawing with the arrow").frame(maxHeight: 160)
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

    private func tap(_ q: NEItem, _ site: Int) {
        guard phase == .pick else { return }
        tapped = site
        let right = q.answers.contains(site)
        if !missed { mastery.record(q.id, setID: setID, firstTry: right); if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) } }
        if right {
            if !missed { correctCount += 1 }
            phase = .right
        } else {
            missed = true
            phase = .wrong
        }
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: setID, keys: keys).compactMap(NEItem.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem ne-thf puts it first
        if let first = debugFirstItems().lazy.compactMap(NEItem.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        tapped = nil
        missed = false
        phase = .pick
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}

/// A book drawing with every atom and bond tappable: a tap goes to the nearest site. A marked bond is drawn over in
/// color, a marked atom gets a ring.
struct SitePicker: View {
    let image: String
    let name: String
    let sites: [(String, Double, Double, Double, Double)]
    let marks: [Int: Color]
    let enabled: Bool
    let onTap: (Int) -> Void

    var body: some View {
        let size = UIImage(named: image)?.size ?? CGSize(width: 200, height: 120)
        // small drawings are enlarged so each site is easy to tap
        let s = min(max(1.3, min(230 / size.width, 150 / size.height)), 330 / size.width, 230 / size.height, 2.6)
        let w = size.width * s, h = size.height * s
        return ZStack(alignment: .topLeading) {
            Image(image).resizable().interpolation(.high).frame(width: w, height: h)
                .accessibilityHidden(true)
            // the marks: a colored stroke over a bond, a ring around an atom (drawn as shapes, so a ring at the
            // drawing's edge isn't cut off)
            ForEach(marks.keys.sorted().filter { $0 < sites.count }, id: \.self) { i in
                let t = sites[i], color = marks[i] ?? .clear
                if t.0 == "bond" {
                    Path { p in p.move(to: CGPoint(x: t.1 * w, y: t.2 * h)); p.addLine(to: CGPoint(x: t.3 * w, y: t.4 * h)) }
                        .stroke(color.opacity(0.75), style: StrokeStyle(lineWidth: 9, lineCap: .round))
                        .frame(width: w, height: h)
                        .allowsHitTesting(false).accessibilityHidden(true)
                } else {
                    Circle().stroke(color.opacity(0.85), lineWidth: 3.5).frame(width: 26, height: 26)
                        .position(x: t.1 * w, y: t.2 * h)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            // one invisible element per site, for VoiceOver (and UI tests); a tap anywhere picks the nearest site
            ForEach(Array(sites.enumerated()), id: \.offset) { i, t in
                Color.clear.frame(width: 6, height: 6).position(x: (t.1 + t.3) / 2 * w, y: (t.2 + t.4) / 2 * h)
                    .accessibilityElement()
                    .accessibilityLabel(t.0 == "bond" ? "Bond" : t.0)
                    .accessibilityIdentifier("site-\(i)")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { if enabled { onTap(i) } }
                    .allowsHitTesting(false)
            }
        }
        .frame(width: w, height: h)
        .contentShape(Rectangle())
        .onTapGesture(coordinateSpace: .local) { p in
            guard enabled, let i = nearest(p, w, h) else { return }
            onTap(i)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(name)
        .accessibilityIdentifier("molecule")
    }

    /// The site closest to the tap (an atom counts a little closer than a bond, so a label beside a bond is easy to hit)
    private func nearest(_ p: CGPoint, _ w: CGFloat, _ h: CGFloat) -> Int? {
        var best: (Int, CGFloat)?
        for (i, t) in sites.enumerated() {
            let a = CGPoint(x: t.1 * w, y: t.2 * h), c = CGPoint(x: t.3 * w, y: t.4 * h)
            let dx = c.x - a.x, dy = c.y - a.y, len2 = max(dx * dx + dy * dy, 0.01)
            let u = max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2))
            var d = hypot(p.x - (a.x + u * dx), p.y - (a.y + u * dy))
            if t.0 != "bond" { d -= 4 }
            if best == nil || d < best!.1 { best = (i, d) }
        }
        guard let best, best.1 < 28 else { return nil }
        return best.0
    }
}
