//
//  NewBondView.swift
//  Organic Games
//
//  Organic Games Plus: Find the New Bond (Ch. 18 Enolates). A product drawn in the book (an aldol, Claisen,
//  Dieckmann, Michael, Robinson or enolate-alkylation product): tap the C–C bond that the reaction made. Then the
//  starting molecules appear. It's the book's "thumb" trick (18.3.2, 18.4.3): cover the product at the new bond and
//  you can see what it was made from. Built 2026-12-05 at Dr. Wallace's request; he doesn't drill LDA vs NaOH.
//  Drawings and every bond's position come from the book's own vector lines (Tools/book_newbond_cut.py →
//  NewBond/nb-* and NewBondBonds.swift); `answers` are indexes into that bond list.
//

import SwiftUI

struct NBItem: Identifiable {
    let id: String
    let product: String          // image name, also the key into newBondBonds
    let productName: String
    let reaction: String
    let answers: [Int]
    let starts: [String]         // the book's drawings of what it was made from
    var plus: String? = nil      // a reagent drawn as text ("CH₃Br")
    var startNote: String? = nil // when the book doesn't draw them ("benzaldehyde + heptanal")
    let hint: String
    let note: String

    var bonds: [[Double]] { newBondBonds[product] ?? [] }
    /// after the answer: the book's mechanism for these molecules, or its step-by-step scheme when it has no exact mechanism
    var more: NBMore? { let k = String(id.dropFirst(3)); return NBItem.more[k] ?? NBItem.dielsAlderMore[k] }
}

extension NBItem {
    private static func n(_ k: String, _ name: String, _ rxn: String, _ ans: [Int], _ starts: [String], plus: String? = nil,
                          startNote: String? = nil, hint: String, _ note: String) -> NBItem {
        NBItem(id: "nb-" + k, product: "nb-" + k, productName: name, reaction: rxn, answers: ans, starts: starts.map { "nb-" + $0 },
               plus: plus, startNote: startNote, hint: hint, note: note)
    }

    static let thumbCC = "In an aldol condensation, the new bond is the C=C made when water leaves. Put your thumb over one half at the C=C: H's on one side, O on the other."
    static let aldolOH = "The new bond joins the α-carbon of one molecule to the carbonyl carbon of the other: the carbon that now holds the OH."
    static let claisen = "The new bond joins one ester's α-carbon to the other's carbonyl carbon. Look between the two C=O's."
    static let michael = "The enolate's α-carbon adds to the β-carbon of the C=C. Find the carbon α to one C=O and the carbon β to the other."
    static let alkyl = "The enolate's α-carbon attacked CH₃Br. Which carbon came from CH₃Br?"

    private static let sameAldol = "Same arrows as your reaction. The book shows them with acetone + benzaldehyde."
    private static let sameMichael = "Same arrows as your reaction. The book shows them with a malonic ester enolate + methyl vinyl ketone."
    static let more: [String: NBMore] = [
        "aldol-enone": .mechanism(["aldol"]), "aldol-oh": .mechanism(["aldol"]), "crossed-oh": .mechanism(["crossed-aldol"]),
        "chalcone": .mechanism(["crossed-aldol"], note: sameAldol), "jasmine": .mechanism(["crossed-aldol"], note: sameAldol),
        "ring-aldol": .mechanism(["ring-aldol"]),
        "claisen": .mechanism(["claisen"]), "dieckmann": .mechanism(["dieckmann"]),
        "crossed-claisen": .mechanism(["crossed-claisen"]), "acetone-claisen": .mechanism(["acetone-claisen"]),
        "michael-mvk": .mechanism(["michael"], note: sameMichael), "michael-cn": .mechanism(["michael"], note: sameMichael),
        "michael-malonate": .mechanism(["michael"]),
        "robinson": .mechanism(["robinson-1", "robinson-2"]),
        "acetoacetic": .steps("acetoacetic", ["1) NaOEt\n2) CH₃Br", "H⁺, heat", "– CO₂"]),
        "malonic": .steps("malonic", ["1) NaOEt\n2) CH₃Br", "H⁺, heat", "– CO₂"]),
        "alkylation": .steps("alkylation", ["LDA", "CH₃Br"]),
    ]

    static let all: [NBItem] = [
        n("aldol-enone", "aldol product", "Aldol condensation", [3], ["2-acetone"], hint: thumbCC,
          "Two acetones: one's α-carbon adds to the other's C=O carbon, and losing water makes the C=C."),
        n("chalcone", "crossed aldol product", "Crossed aldol condensation", [3], ["acetophenone-benzaldehyde"], hint: thumbCC,
          "Acetophenone's α-carbon adds to benzaldehyde's C=O carbon, and losing water makes the C=C. Benzaldehyde has no α-H, so it can't make its own enolate."),
        n("aldol-oh", "aldol (before dehydration)", "Aldol addition", [8], ["2-acetone"], hint: aldolOH,
          "Two acetones: the enolate's α-carbon adds to the other acetone's C=O carbon, which becomes the C–OH."),
        n("crossed-oh", "crossed aldol (before dehydration)", "Crossed aldol addition", [8], ["acetone"], plus: "PhCHO", hint: aldolOH,
          "Acetone's α-carbon adds to benzaldehyde's C=O carbon, which becomes the C–OH."),
        n("jasmine", "jasmine aldehyde", "Crossed aldol condensation", [7], ["benzaldehyde-heptanal"], hint: thumbCC,
          "Cover each half at the C=C: benzaldehyde on one side, heptanal (CH₃(CH₂)₅CHO) on the other. Heptanal's α-carbon made the bond."),
        n("ring-aldol", "cyclopentenone", "Intramolecular aldol", [4], ["diketone"],
          hint: "One molecule with two C=O's: a CH₃ on one end attacks the other C=O, closing the ring. Losing water makes the C=C.",
          "The CH₃ next to one C=O becomes an enolate and attacks the other C=O, making a five-membered ring. Losing water gives the C=C."),
        n("claisen", "β-keto ester", "Claisen condensation", [4], ["2-ethyl-acetate"], hint: claisen,
          "Two ethyl acetates: one's α-carbon attacks the other's C=O, and ⁻OEt leaves. Covering the product with your thumb (as H on one side, OEt on the other) shows both esters."),
        n("dieckmann", "cyclic β-keto ester", "Dieckmann condensation", [3], ["diester"],
          hint: "A Dieckmann is a Claisen inside one molecule: the ring closes between one ester's α-carbon and the other's C=O.",
          "One ester's α-carbon attacks the other ester's C=O, ⁻OEt leaves, and a six-membered ring closes."),
        n("crossed-claisen", "β-keto ester", "Crossed Claisen condensation", [4], ["ethyl-acetate", "ethyl-benzoate"], hint: claisen,
          "Ethyl acetate's α-carbon attacks ethyl benzoate's C=O, and ⁻OEt leaves. Ethyl benzoate has no α-H, so only ethyl acetate makes the enolate."),
        n("acetone-claisen", "β-diketone", "Crossed Claisen condensation", [4], ["acetone", "ethyl-benzoate2"], hint: claisen,
          "Acetone's enolate attacks ethyl benzoate's C=O, and ⁻OEt leaves: a ketone enolate can attack an ester too."),
        n("michael-mvk", "1,5-diketone", "Michael addition", [4], ["acetone-blue", "mvk"], hint: michael,
          "Acetone's α-carbon adds to the end of methyl vinyl ketone's C=C (1,4-addition). The C=C disappears."),
        n("michael-cn", "keto nitrile", "Michael addition", [2], ["acetophenone", "acrylonitrile"], hint: michael,
          "Acetophenone's α-carbon adds to the end of acrylonitrile's C=C. The C=C disappears."),
        n("michael-malonate", "Michael product", "Michael addition", [3], ["malonate-mvk"], hint: michael,
          "The malonic ester's middle carbon (α to both C=O's) adds to the end of methyl vinyl ketone's C=C."),
        n("robinson", "Robinson product", "Robinson annulation", [6, 10], ["cyclohexanone-mvk"],
          hint: "A Robinson annulation makes two bonds: a Michael C–C, then an aldol C=C that closes the new ring.",
          "Michael addition first: cyclohexanone's α-carbon adds to methyl vinyl ketone (the C–C). Then an aldol closes the ring, and losing water makes the C=C."),
        n("acetoacetic", "methyl ketone", "Acetoacetic ester synthesis", [3], ["acetoacetic-ester"], plus: "CH₃Br", hint: alkyl,
          "The enolate of acetoacetic ester attacks CH₃Br (SN2). Acid and heat then take off the CO₂Et as CO₂, leaving a ketone."),
        n("malonic", "carboxylic acid", "Malonic ester synthesis", [3], ["malonic-ester"], plus: "CH₃Br", hint: alkyl,
          "The enolate of malonic ester attacks CH₃Br (SN2). Acid and heat then take one CO₂H off as CO₂, leaving an acid."),
        n("alkylation", "alkylated ketone", "Enolate SN2", [4], ["deoxybenzoin"], plus: "CH₃Br", hint: alkyl,
          "LDA makes the enolate, and its α-carbon attacks CH₃Br (SN2)."),
    ]

    static func byID(_ id: String) -> NBItem? { all.first { $0.id == id } ?? dielsAlder.first { $0.id == id } }

    // MARK: Ch. 19 Diels–Alder: Find the New Bonds (19.9–19.11 answers, the 19.9 figures, the Reaction Summary)
    static let daHint = "The ring's C=C was the middle of the diene. Walk two ring bonds out from each end of the C=C (in a bicyclic, skip the bridge): the second bond each way is new."
    private static let horn = "Every Diels–Alder uses these same three arrows “around the horn.” The book shows them with butadiene + ethene."
    private static func d(_ k: String, _ name: String, _ rxn: String, _ ans: [Int], _ note: String) -> NBItem {
        NBItem(id: "nb-da-" + k, product: "nb-da-" + k, productName: name, reaction: rxn, answers: ans, starts: ["nb-da-s-" + k],
               hint: daHint, note: note)
    }
    static let dielsAlderMore: [String: NBMore] = Dictionary(uniqueKeysWithValues: dielsAlder.map {
        (String($0.id.dropFirst(3)), NBMore.mechanism(["da-horn"], note: $0.id == "nb-da-cyclohexene" ? nil : horn))
    })

    static let dielsAlder: [NBItem] = [
        d("cyclohexene", "cyclohexene", "Diels–Alder reaction", [2, 4],
          "1,3-Butadiene (the diene) + ethene (the dienophile). Each end of the diene bonds to one dienophile carbon, and the new C=C sits between the diene's two middle carbons."),
        d("acrolein", "aldehyde product", "Diels–Alder reaction", [2, 4],
          "1,3-Butadiene + propenal. The diene's ends bond to the two C=C carbons of the dienophile; the CHO rides along on the dienophile carbon."),
        d("add14", "1,4-addition product", "Diels–Alder regiochemistry", [2, 4],
          "2-Methoxy-1,3-butadiene + cyanoethene. The diene's most negative end meets the dienophile's most positive end, so OCH₃ and CN end up 1,4."),
        d("add12", "1,2-addition product", "Diels–Alder regiochemistry", [2, 4],
          "1-Methoxy-1,3-butadiene + cyanoethene. The diene's most negative end meets the dienophile's most positive end, so OCH₃ and CN end up 1,2."),
        d("endo", "endo product", "Diels–Alder endo rule", [1, 6],
          "The dimethylcyclopentadiene's two ends become the bridgeheads and bond to the dienophile; its CH₂ becomes the one-carbon bridge. The CN points endo."),
        d("9a", "19.9 a product", "Diels–Alder reaction", [2, 4],
          "1-Methoxy-1,3-butadiene + cis-2-butene. The new bonds go to the two CH₃ carbons, and the CH₃'s stay cis (syn addition)."),
        d("9b", "19.9 b product", "Diels–Alder reaction", [2, 4],
          "A diene with OH on its end + trans-2-butene. The new bonds go to the two CH₃ carbons, and the CH₃'s stay trans."),
        d("9c", "19.9 c product", "Diels–Alder reaction", [2, 4],
          "A diene with OPh on its end + cis-butenedinitrile. The new bonds go to the two CN carbons, and the CN's stay cis."),
        d("10a", "19.10 a product", "Diels–Alder endo rule", [1, 5],
          "Furan + 2-propenenitrile. Furan's carbons next to O become the bridgeheads and bond to the dienophile; the O becomes the bridge. The CN points endo."),
        d("10b", "19.10 b product", "Diels–Alder endo rule", [1, 4],
          "1,3-Butadiene + propenal, drawn as the puckered envelope. The diene's ends bond to the dienophile's two carbons; the CHO points endo."),
        d("11a", "19.11 a product", "Diels–Alder regiochemistry", [1, 6],
          "3-Methoxyfuran + 2-propenenitrile. The furan's carbons next to O become the bridgeheads and bond to the dienophile: 1,4, not 1,3, with the CN endo."),
        d("11b", "19.11 b product", "Diels–Alder regiochemistry", [1, 5],
          "1-Amino-1,3-butadiene + propenal. The diene's NH₂ carbon bonds to the CHO carbon, so NH₂ and CHO end up 1,2 (not 1,3), with the CHO endo."),
    ]
}

/// One Find the New Bond game: the Ch. 18 enolate products, or the Ch. 19 Diels–Alder products
struct NBGame {
    let setID: String
    let title: String
    let catalogTitle: String
    let items: [NBItem]
    let chapterURL: URL
    let linkLabel: String
    var keys: [String] { items.map(\.id) }
    func byID(_ id: String) -> NBItem? { items.first { $0.id == id } }

    static let enolates = NBGame(setID: "new-bond-ch18", title: "Find the New Bond", catalogTitle: "Find the New Bond", items: NBItem.all,
                                 chapterURL: URL(string: "https://organicchemistryguide.com/enolate-reaction-summary/")!,
                                 linkLabel: "Review Ch. 18 Enolates in the free textbook")
    static let dielsAlder = NBGame(setID: "diels-alder-ch19", title: "Find the New Bonds", catalogTitle: "Diels–Alder: Find the New Bonds",
                                   items: NBItem.dielsAlder, chapterURL: URL(string: "https://organicchemistryguide.com/diels-alder/")!,
                                   linkLabel: "Review the Diels–Alder reaction in the free textbook")
}

struct NBMore {
    let isSteps: Bool
    let images: [String]
    var note: String? = nil
    var reagents: [String] = []   // steps: what goes on each arrow between the drawings
    static func mechanism(_ names: [String], note: String? = nil) -> NBMore { NBMore(isSteps: false, images: names.map { "nbm-" + $0 }, note: note) }
    /// the Reaction Summary's (18.9) molecules one under another, with the reagents on the arrows between
    static func steps(_ name: String, _ reagents: [String]) -> NBMore {
        NBMore(isSteps: true, images: (1...reagents.count + 1).map { "nbm-steps-\(name)-\($0)" }, reagents: reagents)
    }
}

struct NewBondView: View {
    static let setID = NBGame.enolates.setID
    static var keys: [String] { NBGame.enolates.keys }
    static let chapterURL = NBGame.enolates.chapterURL
    let game: NBGame
    private var linkLabel: String { game.linkLabel }
    private let roundLength = 10

    private enum Phase: Equatable { case pick, wrong, right, shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage private var freeRoundsUsed: Int

    init(game: NBGame = .enolates) {
        self.game = game
        _freeRoundsUsed = AppStorage(wrappedValue: 0, "freeRounds.\(game.setID)")
    }
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [NBItem] = []
    @State private var index = 0
    @State private var found: Set<Int> = []
    @State private var wrongBond: Int?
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
                        PlusLockedCard(title: game.catalogTitle, things: "products", chapterLabel: linkLabel,
                                       chapterURL: game.chapterURL, freeKey: "freeRounds.\(game.setID)") { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: game.setID, keys: game.keys, things: "products",
                                         isPlus: plus.isPlus, chapterLabel: linkLabel, chapterURL: game.chapterURL,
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
        .navigationTitle(game.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "products")) } }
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

    // MARK: Question

    private func question(_ r: NBItem) -> some View {
        let border: Color? = switch phase {
        case .right, .shown: .green
        case .wrong: .red
        case .pick: found.isEmpty ? nil : .orange
        }
        let two = r.answers.count > 1
        return VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            VStack(spacing: 6) {
                Text(r.reaction).font(.headline)
                BondPicker(item: r, found: found, wrong: phase == .wrong ? wrongBond : nil,
                           enabled: phase == .pick) { tap(r, $0) }
                Text(r.productName).font(.caption).foregroundStyle(.red)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .paperCard(highlight: border)

            switch phase {
            case .pick:
                Text(found.isEmpty ? (two ? "This reaction made two new C–C bonds. Tap one." : "Tap the C–C bond this reaction made.")
                                   : "One found. Tap the other new bond.")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .id("why")
            case .wrong:
                result(title: "Not that one", ok: false, line: r.hint)
                HStack(spacing: 10) {
                    Button { wrongBond = nil; phase = .pick } label: {
                        Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    PlusWideButton(title: "Show answer") { found = Set(r.answers); wrongBond = nil; phase = .shown }
                }
                .id("why")
            case .right, .shown:
                let title = phase == .shown ? "Here it is" : missed ? "Correct, after a miss" : "Correct!"
                result(title: title, ok: phase == .right, line: r.note)
                NBAnswerExtras(item: r)
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    private func result(title: String, ok: Bool, line: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: ok ? "checkmark.circle.fill" : phase == .shown ? "info.circle.fill" : "xmark.circle.fill")
                .font(.headline).foregroundStyle(ok ? .green : phase == .shown ? .orange : .red)
            Text(line).font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
    }

    // MARK: Flow

    private func tap(_ r: NBItem, _ bond: Int) {
        guard phase == .pick, !found.contains(bond) else { return }
        if r.answers.contains(bond) {
            found.insert(bond)
            guard found == Set(r.answers) else { return }
            if !missed { record(r, firstTry: true); correctCount += 1 }
            phase = .right
        } else {
            wrongBond = bond
            if !missed { missed = true; record(r, firstTry: false) }
            phase = .wrong
        }
    }

    /// The first try counts once: a miss as soon as it happens, a clean find when the last bond is found
    private func record(_ r: NBItem, firstTry: Bool) {
        mastery.record(r.id, setID: game.setID, firstTry: firstTry)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: game.setID, keys: game.keys).compactMap(game.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem nb-robinson puts it first
        if let first = debugFirstItems().lazy.compactMap(game.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        found = []
        wrongBond = nil
        missed = false
        phase = .pick
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}

/// The product drawing with every bond tappable: a tap goes to the nearest bond. Found bonds turn green, a wrong one red.
private struct BondPicker: View {
    let item: NBItem
    let found: Set<Int>
    let wrong: Int?
    let enabled: Bool
    let onTap: (Int) -> Void

    var body: some View {
        let size = UIImage(named: item.product)?.size ?? CGSize(width: 200, height: 120)
        // small drawings (the answer key's) are enlarged to at least 210 points wide (or 170 tall) so each bond is easy to tap
        let maxW = min(max(size.width * 1.1, min(210, 170 * size.width / size.height)), 330), maxH: CGFloat = 220
        let s = min(maxW / size.width, maxH / size.height)
        let w = size.width * s, h = size.height * s
        let bonds = item.bonds
        func pt(_ b: [Double], _ end: Int) -> CGPoint { CGPoint(x: b[end * 2] * w, y: b[end * 2 + 1] * h) }
        return ZStack(alignment: .topLeading) {
            Image(item.product).resizable().interpolation(.high).frame(width: w, height: h)
                .accessibilityHidden(true)
            Canvas { ctx, _ in
                for (i, b) in bonds.enumerated() {
                    let color: Color? = found.contains(i) ? .green : wrong == i ? .red : nil
                    guard let color else { continue }
                    var p = Path(); p.move(to: pt(b, 0)); p.addLine(to: pt(b, 1))
                    ctx.stroke(p, with: .color(color.opacity(0.75)), style: StrokeStyle(lineWidth: 9, lineCap: .round))
                }
            }
            .frame(width: w, height: h)
            .allowsHitTesting(false)
            // one invisible button per bond, at its middle: for VoiceOver (and UI tests); a tap anywhere picks the nearest bond
            ForEach(Array(bonds.enumerated()), id: \.offset) { i, b in
                let m = CGPoint(x: (b[0] + b[2]) / 2 * w, y: (b[1] + b[3]) / 2 * h)
                Color.clear.frame(width: 6, height: 6).position(m)
                    .accessibilityElement()
                    .accessibilityLabel("Bond \(i + 1)")
                    .accessibilityIdentifier("bond-\(i)")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { if enabled { onTap(i) } }
                    .allowsHitTesting(false)
            }
        }
        .frame(width: w, height: h)
        .contentShape(Rectangle())
        .onTapGesture(coordinateSpace: .local) { p in
            guard enabled, let i = nearest(p, bonds, w, h) else { return }
            onTap(i)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(item.productName), \(bonds.count) bonds")
        .accessibilityIdentifier("product")
    }

    /// The bond whose line passes closest to the tap, if any is within reach of a finger
    private func nearest(_ p: CGPoint, _ bonds: [[Double]], _ w: CGFloat, _ h: CGFloat) -> Int? {
        var best: (Int, CGFloat)?
        for (i, b) in bonds.enumerated() {
            let a = CGPoint(x: b[0] * w, y: b[1] * h), c = CGPoint(x: b[2] * w, y: b[3] * h)
            let dx = c.x - a.x, dy = c.y - a.y, len2 = max(dx * dx + dy * dy, 0.01)
            let t = max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2))
            let d = hypot(p.x - (a.x + t * dx), p.y - (a.y + t * dy))
            if best == nil || d < best!.1 { best = (i, d) }
        }
        guard let best, best.1 < 26 else { return nil }
        return best.0
    }
}

/// After an answer: the book's drawings of what the product was made from, and its mechanism or steps.
/// Shared by Find the New Bond and Name That Condensation.
struct NBAnswerExtras: View {
    let item: NBItem
    @State private var showMore = false

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 6) {
                Text("Made from").font(.caption.bold()).foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    ForEach(Array(item.starts.enumerated()), id: \.offset) { i, s in
                        if i > 0 { Text("+").font(.title3) }
                        StructureImage(name: s, scale: 1.2, label: "starting material").frame(maxHeight: 120)
                    }
                    if let p = item.plus { Text("+ " + p).font(.subheadline.weight(.semibold)) }
                }
                if let s = item.startNote { Text(s).font(.subheadline.weight(.semibold)) }
            }
            .frame(maxWidth: .infinity)
            .padding(10)
            .paperCard(highlight: nil)
            .accessibilityElement(children: .combine)
            if let more = item.more {
                Button { showMore = true } label: {
                    Label(more.isSteps ? "See the steps" : "See the mechanism",
                          systemImage: more.isSteps ? "list.number" : "arrow.triangle.branch")
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.bordered).tint(.blue)
                .sheet(isPresented: $showMore) {
                    NavigationStack {
                        MechanismSheet(title: item.reaction + (more.isSteps ? " steps" : " mechanism"), images: more.images,
                                       note: more.note, reagents: more.reagents)
                    }
                }
            }
        }
    }
}

/// The book's mechanism drawings, full width on white, pinch to zoom
struct MechanismSheet: View {
    let title: String
    let images: [String]
    var note: String? = nil
    var reagents: [String] = []
    @Environment(\.dismiss) private var dismiss
    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1

    var body: some View {
        GeometryReader { geo in
            ScrollView([.vertical, .horizontal]) {
                VStack(spacing: reagents.isEmpty ? 24 : 6) {
                    if let note {
                        Text(note).font(.subheadline).foregroundStyle(.black).multilineTextAlignment(.center)
                            .frame(width: geo.size.width - 32)
                    }
                    ForEach(Array(images.enumerated()), id: \.offset) { i, name in
                        let size = UIImage(named: name)?.size ?? CGSize(width: 300, height: 200)
                        // a step's single molecule is drawn at twice book size; a whole mechanism fits the width
                        let w = min(geo.size.width - 24, size.width * (reagents.isEmpty ? 1.4 : 2)) * zoom * pinch
                        Image(name).resizable().interpolation(.high).scaledToFit()
                            .frame(width: w)
                            .accessibilityLabel("\(title) from the book")
                            .accessibilityIdentifier("mechanism")
                        if i < reagents.count {
                            HStack(spacing: 12) {
                                Image(systemName: "arrow.down").font(.system(size: 30, weight: .light))
                                Text(reagents[i]).font(.body)
                            }
                            .foregroundStyle(.black)
                            .padding(.vertical, 4)
                            .accessibilityElement(children: .combine)
                        }
                    }
                    Text("Pinch to zoom").font(.caption).foregroundStyle(.gray)
                }
                .padding(12)
                .frame(minWidth: geo.size.width)
            }
            .gesture(MagnifyGesture()
                .updating($pinch) { v, s, _ in s = v.magnification }
                .onEnded { v in zoom = min(4, max(1, zoom * v.magnification)) })
        }
        .background(Color.white)
        .environment(\.colorScheme, .light)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
    }
}
