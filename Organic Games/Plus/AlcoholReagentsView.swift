//
//  AlcoholReagentsView.swift
//  Organic Games
//
//  Organic Games Plus: Name the Reagents: Alcohols (Ch. 14). Every reaction in the book's 14.10 summary that has
//  reagents to name (all but the two "no reaction" oxidations): starting material → product, both cut from the
//  book's own drawings (Tools/book_alcohol_rxn_cut.py → AlcoholRxn/alr-*), with an empty arrow. The student taps
//  reagents from one fixed shelf of real Ch. 14 reagents, in order, then checks.
//  Book rules (Table 2, Dr. Wallace 2026-12-04): HX for 3° alcohols; SOCl₂, PBr₃, P/I₂ for 1° and 2°. HX on a 1° or
//  2° alcohol counts as wrong, with a hint back to SOCl₂ / PBr₃ / P/I₂. PCC stops at the aldehyde; chromic acid
//  goes on to the acid; either makes a ketone. The esterifications are here too: this chapter comes before Ch. 17.
//

import SwiftUI

// MARK: Model

enum ALRgt: String, CaseIterable, Identifiable {
    case na = "Na", h2so4 = "H₂SO₄", hplus = "H⁺"
    case socl2 = "SOCl₂", pbr3 = "PBr₃", pi2 = "P/I₂"
    case hcl = "HCl", hbr = "HBr", hi = "HI"
    case lucas = "HCl, ZnCl₂", tscl = "TsCl, pyridine", mscl = "MsCl, pyridine"
    case pcc = "PCC", chromic = "Na₂Cr₂O₇, H₂SO₄", lialh4 = "LiAlH₄"
    case rx = "R–X", kotbu = "KOᵗBu", hio4 = "HIO₄"
    case rohH = "R′OH, H⁺", rohBase = "R′OH, base", dtt = "DTT"
    case hno3 = "HNO₃"

    var id: String { rawValue }
    var isHX: Bool { [.hcl, .hbr, .hi, .lucas].contains(self) }
    var isPX: Bool { [.socl2, .pbr3, .pi2].contains(self) }
    var spoken: String {
        switch self {
        case .na: return "N a, sodium"
        case .h2so4: return "H 2 S O 4"
        case .hplus: return "H plus"
        case .socl2: return "S O C l 2"
        case .pbr3: return "P B r 3"
        case .pi2: return "P and I 2"
        case .hcl: return "H C l"
        case .hbr: return "H B r"
        case .hi: return "H I"
        case .lucas: return "H C l with Z n C l 2, the Lucas reagent"
        case .tscl: return "T s C l with pyridine"
        case .mscl: return "M s C l with pyridine"
        case .pcc: return "P C C"
        case .chromic: return "N a 2 C r 2 O 7 with H 2 S O 4"
        case .lialh4: return "L i A l H 4"
        case .rx: return "R X, an alkyl halide"
        case .kotbu: return "K O tert-butyl"
        case .hio4: return "H I O 4, periodic acid"
        case .rohH: return "R prime O H with H plus"
        case .rohBase: return "R prime O H with base"
        case .dtt: return "D T T"
        case .hno3: return "H N O 3"
        }
    }
}

struct ALRgtRxn: Identifiable {
    let id: String
    let start: String           // image names
    let product: String
    let startName: String
    let productName: String
    let reagents: String        // as the book writes them
    let accepted: [[ALRgt]]
    var degree: Int? = nil      // for OH → X: the alcohol's class
    var hints: [ALRgt: String] = [:]   // picking this reagent (as the first step) gets this hint
    let note: String

    func isRight(_ steps: [ALRgt]) -> Bool { accepted.contains(steps) }

    private static let pX = "SOCl₂ for Cl, PBr₃ for Br, P/I₂ for I"
    func hint(_ steps: [ALRgt]) -> String {
        if let first = steps.first, let own = hints[first] { return own }
        let want = accepted[0]
        if let d = degree, let first = steps.first {
            if d < 3 && first.isHX {
                return "HX works best on 3° alcohols, through a carbocation. For a \(d)° alcohol the book uses \(Self.pX)."
            }
            if d == 3 && first.isPX {
                return "For a 3° alcohol the book uses HX: HCl (or the Lucas reagent), HBr or HI. It reacts fast through the 3° carbocation."
            }
            if (first.isHX || first.isPX) && (want[0].isHX || want[0].isPX) {
                return "Right kind of reagent. Now look at which halogen ends up on the carbon."
            }
        }
        if steps.count > 1 && accepted.allSatisfy({ $0.count == 1 }) && accepted.contains([steps[0]]) {
            return "Right first step, and that's all it takes. Drop the extra step."
        }
        return "Not quite. Look at what changed from the \(startName) to the \(productName)."
    }

    /// Reactions that look alike to a student share a family, so a round doesn't give two in a row
    var family: String {
        switch id {
        case "alr-d", "alr-e", "alr-f": return "Cl"
        case "alr-g", "alr-h", "alr-i": return "Br"
        case "alr-j", "alr-k", "alr-l": return "I"
        case "alr-m", "alr-n", "alr-o", "alr-p", "alr-q", "alr-r": return "sulfonate"
        case "alr-u", "alr-v", "alr-x": return "oxidation"
        case "alr-dd", "alr-ee1", "alr-ee2": return "ester"
        case "alr-ff1", "alr-gg": return "thiol"
        case "alr-b", "alr-c", "alr-bb": return "acid"
        default: return id
        }
    }

    private static func hx(_ id: String, _ d: Int, _ rgs: [ALRgt], _ name: String, _ x: String, _ book: String) -> ALRgtRxn {
        let title = name.prefix(1).uppercased() + name.dropFirst()
        let why = d == 3 ? "\(title): 3° alcohols react with HCl, HBr or HI through a carbocation."
                         : "\(title): for 1° and 2° alcohols the book uses \(pX). No carbocation forms, so no rearrangements."
        return ALRgtRxn(id: "alr-" + id, start: "alr-\(id)-sm", product: "alr-\(id)-pr", startName: "\(d)° alcohol",
                        productName: name, reagents: book, accepted: rgs.map { [$0] }, degree: d,
                        hints: [.tscl: "TsCl makes a tosylate, OTs. This product has \(x) on the carbon.",
                                .mscl: "MsCl makes a mesylate, OMs. This product has \(x) on the carbon."],
                        note: why)
    }
    private static func sulf(_ id: String, _ d: Int, _ rg: ALRgt) -> ALRgtRxn {
        let ts = rg == .tscl
        let other: ALRgt = ts ? .mscl : .tscl
        return ALRgtRxn(id: "alr-" + id, start: "alr-\(id)-sm", product: "alr-\(id)-pr", startName: "\(d)° alcohol",
                        productName: ts ? "tosylate" : "mesylate", reagents: ts ? "TsCl\npyridine" : "MsCl\npyridine",
                        accepted: [[rg]], degree: d,
                        hints: [other: ts ? "MsCl makes a mesylate, OMs. This product is OTs: a tosylate."
                                          : "TsCl makes a tosylate, OTs. This product is OMs: a mesylate."],
                        note: (ts ? "Tosylate: tosyl chloride" : "Mesylate: mesyl chloride")
                            + " and pyridine turn the OH into a great leaving group, even better than Cl⁻ or Br⁻. It works for 1°, 2° and 3° alcohols.")
    }

    private static let tooFar = "Too far. Chromic acid is a strong oxidizer: it takes a 1° alcohol past the aldehyde to the carboxylic acid. Which oxidizer is weak enough to stop?"
    private static let tooWeak = "PCC is too weak to go past the aldehyde. Getting to the carboxylic acid takes a strong oxidizer."
    private static let acidEster = "Base just takes the acid's H to make a salt. Fischer esterification needs acid."

    static let all: [ALRgtRxn] = [
        ALRgtRxn(id: "alr-a", start: "alr-a-sm", product: "alr-a-pr", startName: "alcohol", productName: "alkoxide",
                 reagents: "Na\n(or NaH, K, KH)", accepted: [[.na]],
                 note: "Alkoxide: Na (or NaH, K, KH) takes the H off the O."),
        ALRgtRxn(id: "alr-b", start: "alr-b-sm", product: "alr-b-pr", startName: "two alcohols", productName: "ether",
                 reagents: "H₂SO₄", accepted: [[.h2so4], [.hplus]],
                 note: "Ether: with H₂SO₄, two alcohols lose a water molecule (−H₂O) and join through the O."),
        ALRgtRxn(id: "alr-c", start: "alr-c-sm", product: "alr-c-pr", startName: "alcohol", productName: "alkene",
                 reagents: "H₂SO₄", accepted: [[.h2so4], [.hplus], [.tscl, .kotbu], [.mscl, .kotbu]],
                 hints: [.kotbu: "OH⁻ is a poor leaving group, so a base can't push it off. Dehydration with acid (H₂SO₄) turns the OH into water, which leaves."],
                 note: "Alkene: H₂SO₄ turns the OH into H₂O, a good leaving group, and the alcohol loses water (dehydration)."),
        // d–l) OH to halide (Table 2)
        hx("d", 1, [.socl2], "alkyl chloride", "Cl", "SOCl₂"),
        hx("e", 2, [.socl2], "alkyl chloride", "Cl", "SOCl₂"),
        hx("f", 3, [.hcl, .lucas], "alkyl chloride", "Cl", "HCl or Lucas reagent (HCl, ZnCl₂)"),
        hx("g", 1, [.pbr3], "alkyl bromide", "Br", "PBr₃"),
        hx("h", 2, [.pbr3], "alkyl bromide", "Br", "PBr₃"),
        hx("i", 3, [.hbr], "alkyl bromide", "Br", "HBr"),
        hx("j", 1, [.pi2], "alkyl iodide", "I", "P/I₂"),
        hx("k", 2, [.pi2], "alkyl iodide", "I", "P/I₂"),
        hx("l", 3, [.hi], "alkyl iodide", "I", "HI"),
        // m–r) sulfonates
        sulf("m", 1, .tscl), sulf("n", 2, .tscl), sulf("o", 3, .tscl),
        sulf("p", 1, .mscl), sulf("q", 2, .mscl), sulf("r", 3, .mscl),
        // s) Williamson, t) E2
        ALRgtRxn(id: "alr-s", start: "alr-s-sm", product: "alr-s-pr", startName: "alkoxide", productName: "ether",
                 reagents: "R–X", accepted: [[.rx]],
                 note: "Williamson ether synthesis: the alkoxide attacks the alkyl halide (SN2), and X⁻ leaves."),
        ALRgtRxn(id: "alr-t", start: "alr-t-sm", product: "alr-t-pr", startName: "alkyl halide", productName: "alkene",
                 reagents: "KOᵗBu", accepted: [[.kotbu]],
                 hints: [.h2so4: "Acid dehydrates an alcohol. This starts from an alkyl halide: X is already a good leaving group, so a strong, bulky base does an E2."],
                 note: "E2 elimination: a strong base like KOᵗBu takes the H as the X leaves."),
        // u, v, x) oxidation
        ALRgtRxn(id: "alr-u", start: "alr-u-sm", product: "alr-u-pr", startName: "1° alcohol", productName: "aldehyde",
                 reagents: "PCC", accepted: [[.pcc]], hints: [.chromic: tooFar],
                 note: "Aldehyde: PCC is a weak oxidizer. It does the first oxidation (−2 H) and stops at the aldehyde."),
        ALRgtRxn(id: "alr-v", start: "alr-v-sm", product: "alr-v-pr", startName: "2° alcohol", productName: "ketone",
                 reagents: "PCC", accepted: [[.pcc], [.chromic]],
                 note: "Ketone: a 2° alcohol loses two H atoms. PCC or chromic acid both work: a ketone can't be oxidized further."),
        ALRgtRxn(id: "alr-x", start: "alr-x-sm", product: "alr-x-pr", startName: "1° alcohol", productName: "carboxylic acid",
                 reagents: "Na₂Cr₂O₇\nH₂SO₄", accepted: [[.chromic], [.chromic, .chromic], [.pcc, .chromic]],
                 hints: [.pcc: tooWeak],
                 note: "Carboxylic acid: chromic acid (Na₂Cr₂O₇ + H₂SO₄) is a strong oxidizer. The 1° alcohol goes to the aldehyde, and on to the acid."),
        // aa) reduction of an alcohol
        ALRgtRxn(id: "alr-aa", start: "alr-aa-sm", product: "alr-aa-pr", startName: "2° alcohol", productName: "alkane",
                 reagents: "1) TsCl, pyridine\n2) LiAlH₄", accepted: [[.tscl, .lialh4], [.mscl, .lialh4]],
                 hints: [.lialh4: "OH⁻ is a poor leaving group: LiAlH₄ can't push it off. First turn the OH into a good leaving group."],
                 note: "Alkane: TsCl turns the OH into a tosylate, then LiAlH₄'s H⁻ pushes the OTs off. The OH is replaced by H."),
        // bb) pinacol, cc) periodic acid
        ALRgtRxn(id: "alr-bb", start: "alr-bb-sm", product: "alr-bb-pr", startName: "pinacol", productName: "pinacolone",
                 reagents: "H⁺", accepted: [[.hplus], [.h2so4]],
                 hints: [.hio4: "HIO₄ cuts a diol's C–C bond into two carbonyls. Here the carbons stay joined: a methyl moved over."],
                 note: "Pinacol rearrangement: H⁺ makes one OH leave as water, a methyl shifts to the carbocation, and the other OH becomes C=O."),
        ALRgtRxn(id: "alr-cc", start: "alr-cc-sm", product: "alr-cc-pr", startName: "diol", productName: "ketone + aldehyde",
                 reagents: "HIO₄", accepted: [[.hio4]],
                 hints: [.hplus: "Acid would rearrange the diol (pinacol). Here the C–C bond between the OH carbons is cut."],
                 note: "Periodic acid cleavage: HIO₄ cuts the C–C bond between the two OH carbons. Each becomes a C=O."),
        // dd, ee) esters
        ALRgtRxn(id: "alr-dd", start: "alr-ee-acid", product: "alr-dd-pr", startName: "carboxylic acid", productName: "ester",
                 reagents: "R′OH, H⁺", accepted: [[.rohH], [.socl2, .rohBase], [.socl2, .rohH]],
                 hints: [.rohBase: acidEster],
                 note: "Fischer esterification: with H⁺, the acid's OH and the alcohol's H leave as water, and OR′ takes the OH's place."),
        ALRgtRxn(id: "alr-ee1", start: "alr-ee-acid", product: "alr-ee-cl", startName: "carboxylic acid", productName: "acid chloride",
                 reagents: "SOCl₂", accepted: [[.socl2]],
                 hints: [.hcl: "HCl won't swap a carboxylic acid's OH for Cl. Thionyl chloride does."],
                 note: "Acid chloride: thionyl chloride swaps the acid's OH for Cl."),
        ALRgtRxn(id: "alr-ee2", start: "alr-ee-cl", product: "alr-ee-pr", startName: "acid chloride", productName: "ester",
                 reagents: "R′OH, base", accepted: [[.rohBase], [.rohH]],
                 note: "Ester: the alcohol R′OH replaces the Cl. The base picks up the HCl that's given off."),
        // ff, gg) thiols
        ALRgtRxn(id: "alr-ff1", start: "alr-ff-ss", product: "alr-ff-sh", startName: "disulfide", productName: "thiol",
                 reagents: "DTT (reduction)", accepted: [[.dtt]],
                 note: "Thiols: reduction (with DTT) breaks the S–S bond, giving two R–SH."),
        ALRgtRxn(id: "alr-gg", start: "alr-gg-sm", product: "alr-gg-pr", startName: "thiol", productName: "sulfonic acid",
                 reagents: "HNO₃", accepted: [[.hno3]],
                 hints: [.pcc: "PCC is a weak oxidizer, used for alcohols. A sulfonic acid takes a strong oxidizer."],
                 note: "Sulfonic acid: HNO₃ is a strong oxidizer. It adds three O's to the S."),
    ]

    static func byID(_ id: String) -> ALRgtRxn? { all.first { $0.id == id } }

    static func spread(_ items: [ALRgtRxn]) -> [ALRgtRxn] {
        var left = items.shuffled(), out: [ALRgtRxn] = []
        while !left.isEmpty {
            let last = out.last?.family
            let counts = Dictionary(grouping: left, by: \.family).mapValues(\.count)
            let pick = left.indices.filter { left[$0].family != last }
                .max { counts[left[$0].family]! < counts[left[$1].family]! } ?? left.startIndex
            out.append(left.remove(at: pick))
        }
        return out
    }
}

// MARK: Game

struct AlcoholReagentsView: View {
    static let setID = "reagents-alcohol"
    static var keys: [String] { ALRgtRxn.all.map(\.id) }
    private static let freeKey = "freeRounds.reagents-alcohol"
    private let roundLength = 10
    private let linkLabel = "Review the Ch. 14 summary in the free textbook"
    private let maxSteps = 3

    private enum Phase: Equatable { case pick, wrong, right, shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.reagents-alcohol") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [ALRgtRxn] = []
    @State private var index = 0
    @State private var steps: [ALRgt] = []
    @State private var phase: Phase = .pick
    @State private var tries = 0
    @State private var correctCount = 0
    @State private var showPaywall = false
    @State private var hintText = ""

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 14) {
                    if round.isEmpty && locked {
                        PlusLockedCard(title: "Name the Reagents: Alcohols", things: "reactions", chapterLabel: linkLabel,
                                       chapterURL: AlcoholBuildView.chapterURL, freeKey: Self.freeKey) { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "reactions",
                                         isPlus: plus.isPlus, chapterLabel: linkLabel, chapterURL: AlcoholBuildView.chapterURL,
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
        .navigationTitle("Name the Reagents")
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

    // MARK: Question

    private func numbered(_ s: [ALRgt]) -> String {
        s.count == 1 ? s[0].rawValue : s.enumerated().map { "\($0.offset + 1)) \($0.element.rawValue)" }.joined(separator: "\n")
    }

    private func molecule(_ image: String, _ name: String, _ role: String) -> some View {
        VStack(spacing: 2) {
            StructureImage(name: image, scale: 0.8, label: name)
                .frame(maxHeight: 110)
            Text(name).font(.caption).foregroundStyle(.red).lineLimit(2).minimumScaleFactor(0.7)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore).accessibilityLabel("\(role): \(name)")
    }

    private func question(_ r: ALRgtRxn) -> some View {
        let border: Color? = switch phase {
        case .right, .shown: .green
        case .wrong: .red
        case .pick: nil
        }
        let arrowText: String = phase == .shown ? r.reagents : steps.isEmpty ? "?" : numbered(steps)
        return VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            HStack(spacing: 6) {
                molecule(r.start, r.startName, "Starting material")
                VStack(spacing: 3) {
                    Text(arrowText)
                        .font(steps.isEmpty && phase != .shown ? .title2.bold() : .caption.weight(.semibold))
                        .foregroundStyle(steps.isEmpty && phase != .shown ? .orange : phase == .shown ? Color(red: 0.05, green: 0.5, blue: 0.2) : .black)
                        .multilineTextAlignment(.center)
                        .fixedSize()
                    Canvas { ctx, size in
                        var p = Path(); p.move(to: CGPoint(x: 0, y: size.height / 2)); p.addLine(to: CGPoint(x: size.width - 2, y: size.height / 2))
                        ctx.stroke(p, with: .color(.black), lineWidth: 1.5)
                        var h = Path(); h.move(to: CGPoint(x: size.width, y: size.height / 2))
                        h.addLine(to: CGPoint(x: size.width - 9, y: size.height / 2 - 4)); h.addLine(to: CGPoint(x: size.width - 9, y: size.height / 2 + 4))
                        h.closeSubpath(); ctx.fill(h, with: .color(.black))
                    }
                    .frame(width: 70, height: 12)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(steps.isEmpty ? "Reagents: not chosen yet" : "Reagents: " + steps.map(\.spoken).joined(separator: ", then "))
                molecule(r.product, r.productName, "Product")
            }
            .frame(maxWidth: .infinity, minHeight: 90)
            .paperCard(highlight: border)

            switch phase {
            case .pick:
                Text(steps.isEmpty ? "Tap the reagent. For two steps, tap them in order." : "Add a step, or check.")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                shelf
                HStack(spacing: 10) {
                    Button { _ = steps.popLast() } label: {
                        Text("Undo").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    .disabled(steps.isEmpty)
                    PlusWideButton(title: "Check") { check(r) }
                        .disabled(steps.isEmpty)
                        .opacity(steps.isEmpty ? 0.5 : 1)
                }
            case .wrong:
                result(title: "Not quite", ok: false, line: hintText)
                HStack(spacing: 10) {
                    Button { steps = []; phase = .pick } label: {
                        Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    PlusWideButton(title: "Show answer") { phase = .shown }
                }
                .id("why")
            case .right, .shown:
                let book = r.reagents.replacingOccurrences(of: "\n", with: " ")
                let title = phase == .shown ? "In the book: \(book)" : tries == 1 ? "Correct!" : "Correct on try \(tries)"
                let other = phase == .right && steps != r.accepted[0]
                result(title: title, ok: phase == .right, line: other ? r.note + "\nThat works too. The book shows: " + book : r.note)
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    private var shelf: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
            ForEach(ALRgt.allCases) { g in
                Button {
                    if steps.count < maxSteps { steps.append(g) }
                } label: {
                    Text(g.rawValue).font(.subheadline.weight(.semibold)).foregroundStyle(.black)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .padding(.horizontal, 4)
                        .paperCard(highlight: steps.contains(g) ? .orange : nil)
                }
                .buttonStyle(.plain)
                .disabled(steps.count >= maxSteps)
                .accessibilityLabel(g.spoken)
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

    private func check(_ r: ALRgtRxn) {
        tries += 1
        let right = r.isRight(steps)
        if tries == 1 {
            mastery.record(r.id, setID: Self.setID, firstTry: right)
            if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }   // the free round counts from the first answer
            if right { correctCount += 1 }
        }
        hintText = right ? "" : r.hint(steps)
        phase = right ? .right : .wrong
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(ALRgtRxn.byID)
        round = ALRgtRxn.spread(Array(order.prefix(roundLength)))
        #if DEBUG   // screenshots and tests: -firstItem alr-h puts alr-h first
        if let first = debugFirstItems().lazy.compactMap(ALRgtRxn.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        steps = []
        tries = 0
        phase = .pick
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}

// MARK: Reaction Tiles (Ch. 14)

extension TilePile {
    /// Ch. 14: "2° alcohol + PBr₃" ↔ the book's product drawing. Products the book draws alike (the two esters, the two
    /// ethers, the two alkenes) never share a pile.
    private static func alcoholTileClass(_ r: ALRgtRxn) -> String {
        switch r.product {
        case "alr-dd-pr", "alr-ee-pr": return "ester"
        case "alr-b-pr", "alr-s-pr": return "ether"
        case "alr-c-pr", "alr-t-pr": return "alkene"
        default: return r.product
        }
    }

    static var alcohol: TilePile {
        TilePile(id: "rxn-tiles-ch14", title: "Reaction Tiles: Ch. 14", chapter: "Ch. 14",
                 chapterURL: AlcoholBuildView.chapterURL,
                 pairs: ALRgtRxn.all.map { r in
                     let reagents = r.reagents.contains("1)") ? r.reagents
                         : r.reagents.replacingOccurrences(of: "\n(", with: " (").replacingOccurrences(of: "\n", with: ", ")
                     return Pair(key: r.id, a: .text("\(r.startName)\n+ \(reagents)"),
                                 b: .image(r.product, label: r.productName),
                                 answerKey: alcoholTileClass(r),
                                 promptKey: r.id)
                 },
                 maxPairs: 8)
    }
}
