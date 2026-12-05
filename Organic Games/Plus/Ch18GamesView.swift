//
//  Ch18GamesView.swift
//  Organic Games
//
//  Two more Ch. 18 Enolates games (Organic Games Plus):
//  Name That Condensation: a product drawn in the book (the Find the New Bond products); which reaction made it?
//  Decarboxylation Blitz: an acid (or not) drawn in the book; does it lose CO₂ when heated? (18.10 and the chapter's own acids)
//

import SwiftUI

// MARK: Name That Condensation

enum Condensation: String, CaseIterable {
    case aldol, crossedAldol, claisen, crossedClaisen, dieckmann, michael, robinson, acetoacetic, malonic, enolateSN2

    var label: String {
        switch self {
        case .aldol: "Aldol"
        case .crossedAldol: "Crossed aldol"
        case .claisen: "Claisen"
        case .crossedClaisen: "Crossed Claisen"
        case .dieckmann: "Dieckmann"
        case .michael: "Michael addition"
        case .robinson: "Robinson annulation"
        case .acetoacetic: "Acetoacetic ester synthesis"
        case .malonic: "Malonic ester synthesis"
        case .enolateSN2: "Enolate SN2 (LDA, R–X)"
        }
    }

    /// "It's \(inSentence)"
    var inSentence: String {
        switch self {
        case .aldol: "an aldol"
        case .crossedAldol: "a crossed aldol"
        case .claisen: "a Claisen"
        case .crossedClaisen: "a crossed Claisen"
        case .dieckmann: "a Dieckmann"
        case .michael: "a Michael addition"
        case .robinson: "a Robinson annulation"
        case .acetoacetic: "an acetoacetic ester synthesis"
        case .malonic: "a malonic ester synthesis"
        case .enolateSN2: "an enolate SN2"
        }
    }

    /// what in the product gives it away
    var clue: String {
        switch self {
        case .aldol: "A C=C conjugated with a C=O (or an OH on the carbon β to the C=O). Cover each half at that bond with your thumb: both halves are the same molecule."
        case .crossedAldol: "A C=C conjugated with a C=O (or an OH on the carbon β to the C=O). Cover each half at that bond with your thumb: the two halves are different molecules."
        case .claisen: "A β-keto ester: two C=O's with one carbon between. Cover it with your thumb (H on one side, OEt on the other): both halves are the same ester."
        case .crossedClaisen: "A β-dicarbonyl (two C=O's with one carbon between) made from two different molecules. One of them, like ethyl benzoate, has no α-H."
        case .dieckmann: "A β-keto ester in a ring: a Claisen inside one molecule."
        case .michael: "Two C=O's (or a C=O and a C≡N) with three carbons between: an enolate added to the end of a C=C."
        case .robinson: "A new six-membered ring with a C=C conjugated to its C=O, built onto the old ring: a Michael addition, then an aldol."
        case .acetoacetic: "A methyl ketone (CH₃–C=O) with a new group on the other α-carbon: what's left after the CO₂Et leaves as CO₂."
        case .malonic: "A carboxylic acid with a new group on its α-carbon: what's left of malonic ester after one CO₂H leaves as CO₂."
        case .enolateSN2: "A ketone with a new alkyl group on its α-carbon, and nothing lost: LDA makes the enolate, then it attacks R–X."
        }
    }

    /// wrong answers that look like this one; each question shows 3 of them at random, so the set doesn't give the answer away.
    /// Never one that's partly right: a Dieckmann is a Claisen (in a ring), a Robinson is a Michael then an aldol.
    var traps: [Condensation] {
        switch self {
        case .aldol: [.crossedAldol, .claisen, .michael, .crossedClaisen, .dieckmann]
        case .crossedAldol: [.aldol, .crossedClaisen, .michael, .claisen, .robinson]
        case .claisen: [.crossedClaisen, .aldol, .dieckmann, .crossedAldol, .michael]
        case .crossedClaisen: [.claisen, .crossedAldol, .michael, .aldol, .acetoacetic]
        case .dieckmann: [.robinson, .aldol, .crossedClaisen, .michael, .crossedAldol]
        case .michael: [.aldol, .robinson, .claisen, .crossedAldol, .enolateSN2]
        case .robinson: [.dieckmann, .claisen, .crossedClaisen, .enolateSN2]
        case .acetoacetic: [.malonic, .enolateSN2, .claisen, .michael, .crossedClaisen]
        case .malonic: [.acetoacetic, .enolateSN2, .michael, .claisen]
        case .enolateSN2: [.acetoacetic, .malonic, .aldol, .michael]
        }
    }
}

extension NBItem {
    var condensation: Condensation {
        switch String(id.dropFirst(3)) {
        case "aldol-enone", "aldol-oh", "ring-aldol": .aldol
        case "chalcone", "crossed-oh", "jasmine": .crossedAldol
        case "claisen": .claisen
        case "crossed-claisen", "acetone-claisen": .crossedClaisen
        case "dieckmann": .dieckmann
        case "robinson": .robinson
        case "acetoacetic": .acetoacetic
        case "malonic": .malonic
        case "alkylation": .enolateSN2
        default: .michael
        }
    }

    /// the clue, with a word for the one aldol that closes a ring
    var condensationClue: String {
        id == "nb-ring-aldol"
            ? "A C=C conjugated with a C=O, inside a new ring: the aldol happened within one molecule with two C=O's (18.5)."
            : condensation.clue
    }
}

struct NameCondensationView: View {
    static let setID = "name-condensation-ch18"
    static var keys: [String] { NBItem.all.map(\.id) }
    private let roundLength = 10
    private let linkLabel = "Review Ch. 18 Enolates in the free textbook"

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.name-condensation-ch18") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [NBItem] = []
    @State private var choices: [Condensation] = []
    @State private var index = 0
    @State private var picked: Condensation?
    @State private var correctCount = 0
    @State private var showPaywall = false

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 14) {
                    if round.isEmpty && locked {
                        PlusLockedCard(title: "Name That Condensation", things: "products", chapterLabel: linkLabel,
                                       chapterURL: NewBondView.chapterURL, freeKey: "freeRounds.\(Self.setID)") { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "products",
                                         isPlus: plus.isPlus, chapterLabel: linkLabel, chapterURL: NewBondView.chapterURL,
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
                if new != nil { withAnimation { proxy.scrollTo("why", anchor: .top) } }
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Name That Condensation")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "products")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
        .sensoryFeedback(trigger: picked) { _, new in
            guard let new, index < round.count else { return nil }
            return new == round[index].condensation ? .success : .error
        }
    }

    private func question(_ r: NBItem) -> some View {
        let answer = r.condensation
        return VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            StructureImage(name: r.product, scale: 1.1, label: "product")
                .frame(maxWidth: .infinity, minHeight: 150, maxHeight: 220)
                .padding(.vertical, 8)
                .paperCard(highlight: picked == nil ? nil : picked == answer ? .green : .red)
                .accessibilityIdentifier("product")
            Text("Which reaction made this?").font(.headline)
            VStack(spacing: 10) {
                ForEach(choices, id: \.self) { c in
                    Button { pick(c, for: r) } label: {
                        Text(c.label).font(.title3.weight(.semibold)).foregroundStyle(.black)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .padding(.horizontal, 8)
                            .paperCard(highlight: highlight(c, answer: answer))
                    }
                    .buttonStyle(.plain)
                }
            }
            if let picked {
                let right = picked == answer
                VStack(alignment: .leading, spacing: 6) {
                    Label(right ? "Correct!" : "It's \(answer.inSentence)",
                          systemImage: right ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.headline).foregroundStyle(right ? .green : .red)
                    Text(r.condensationClue).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
                .id("why")
                NBAnswerExtras(item: r)
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
            }
        }
    }

    private func highlight(_ c: Condensation, answer: Condensation) -> Color? {
        guard let picked else { return nil }
        if c == answer { return .green }
        if c == picked { return .red }
        return nil
    }

    private func pick(_ c: Condensation, for r: NBItem) {
        guard picked == nil else { return }
        picked = c
        let right = c == r.condensation
        if right { correctCount += 1 }
        mastery.record(r.id, setID: Self.setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(NBItem.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem nb-robinson puts it first
        if let first = debugFirstItems().lazy.compactMap(NBItem.byID).first {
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
        let a = round[index].condensation
        choices = ([a] + a.traps.shuffled().prefix(3)).shuffled()
    }

    private func next() {
        index += 1
        setUp()
    }
}

// MARK: Decarboxylation Blitz

struct DecarbItem: Identifiable {
    let id: String       // image name
    let loses: Bool
    let what: String     // for VoiceOver
    let why: String

    static func byID(_ id: String) -> DecarbItem? { all.first { $0.id == id } }

    static let all: [DecarbItem] = [
        DecarbItem(id: "nb-dc-18-10a", loses: true, what: "3-oxobutanoic acid",
                   why: "A β-keto acid: the CO₂H is β to the ketone C=O (one CH₂ between). With heat, the C=O takes the acid's H through a six-membered ring and CO₂ leaves (18.10)."),
        DecarbItem(id: "nb-dc-18-10d", loses: true, what: "2-oxocyclopentanecarboxylic acid",
                   why: "The CO₂H sits on the carbon next to the ring C=O, so the C=O is β to it. It loses CO₂ (18.10)."),
        DecarbItem(id: "nb-dc-keto-acid-r", loses: true, what: "an alkylated acetoacetic acid",
                   why: "A β-keto acid from the acetoacetic ester synthesis: it loses CO₂, leaving a substituted acetone (18.5)."),
        DecarbItem(id: "nbm-steps-acetoacetic-3", loses: true, what: "2-methyl-3-oxobutanoic acid",
                   why: "A β-keto acid from the acetoacetic ester synthesis: the CO₂H is β to the ketone C=O, so it loses CO₂."),
        DecarbItem(id: "nb-dc-malonic-acid", loses: true, what: "malonic acid",
                   why: "Each CO₂H is β to the other's C=O, so malonic acid loses one CO₂ and leaves acetic acid (18.6)."),
        DecarbItem(id: "nbm-steps-malonic-3", loses: true, what: "methylmalonic acid",
                   why: "From the malonic ester synthesis: each CO₂H is β to the other's C=O, so one leaves as CO₂."),
        DecarbItem(id: "nb-dc-michael-diacid", loses: true, what: "the diacid from a Michael addition",
                   why: "Two CO₂H's on one carbon: each is β to the other's C=O, so one leaves as CO₂ (18.7)."),
        DecarbItem(id: "nb-dc-18-10b", loses: false, what: "2-oxopropanoic acid",
                   why: "The ketone C=O is right next to the CO₂H (α), not one carbon away (β), so the six-membered ring can't form (18.10)."),
        DecarbItem(id: "nb-dc-18-10c", loses: false, what: "2-methyl-3-oxobutanal",
                   why: "No CO₂H at all: a keto aldehyde has no CO₂ to lose (18.10)."),
        DecarbItem(id: "nb-dc-18-10e", loses: false, what: "(2-oxocyclopentyl)acetic acid",
                   why: "Count from the CO₂H: CH₂ (α), ring CH (β), then the ring C=O. The C=O is γ, not β, so it keeps its CO₂ (18.10)."),
        DecarbItem(id: "nb-dc-michael-keto-acid", loses: false, what: "5-oxohexanoic acid",
                   why: "The ketone C=O is too far from the CO₂H (three CH₂'s between). This is the Michael product after CO₂ was already lost (18.7)."),
        DecarbItem(id: "nbm-steps-malonic-4", loses: false, what: "propanoic acid",
                   why: "Only one C=O: nothing β to the CO₂H can take its H. This is what's left after the malonic ester synthesis loses CO₂."),
        DecarbItem(id: "nbm-steps-acetoacetic-4", loses: false, what: "2-butanone",
                   why: "No CO₂H: this ketone is what's left after the acetoacetic ester synthesis loses CO₂."),
        DecarbItem(id: "nb-dc-18-9a", loses: false, what: "3-phenylpropanoic acid",
                   why: "Only one C=O: there's no carbonyl β to the CO₂H, so it keeps its CO₂ (answer to 18.9a)."),
        DecarbItem(id: "nb-dc-18-12", loses: false, what: "3-methyl-5-oxopentanoic acid",
                   why: "The aldehyde C=O is too far from the CO₂H (CH₂, CH, CH₂ between), so it keeps its CO₂ (answer to 18.12)."),
    ]
}

struct DecarbBlitzView: View {
    static let setID = "decarb-blitz-ch18"
    static var keys: [String] { DecarbItem.all.map(\.id) }
    static var chapterURL: URL { NewBondView.chapterURL }
    private let roundLength = 10
    private let linkLabel = "Review decarboxylation (Ch. 18) in the free textbook"

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.decarb-blitz-ch18") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [DecarbItem] = []
    @State private var index = 0
    @State private var picked: Bool?
    @State private var correctCount = 0
    @State private var showPaywall = false

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if round.isEmpty && locked {
                    PlusLockedCard(title: "Decarboxylation Blitz", things: "molecules", chapterLabel: linkLabel,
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
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Decarboxylation Blitz")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "molecules")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
        .sensoryFeedback(trigger: picked) { _, new in
            guard let new, index < round.count else { return nil }
            return new == round[index].loses ? .success : .error
        }
    }

    private func question(_ q: DecarbItem) -> some View {
        VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            DecarbPicture(item: q, showLetters: picked != nil)
                .frame(maxWidth: .infinity, minHeight: 150, maxHeight: 230)
                .padding(.vertical, 8)
                .paperCard()
                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
            Text("Heat it. Does it lose CO₂?").font(.headline)
            HStack(spacing: 10) {
                choice("Loses CO₂", true, q)
                choice("Keeps it", false, q)
            }
            // Right answers move on by themselves; a miss stops to explain
            if let picked, picked != q.loses {
                VStack(alignment: .leading, spacing: 6) {
                    Label(q.loses ? "It loses CO₂" : "It keeps its CO₂", systemImage: "xmark.circle.fill")
                        .font(.headline).foregroundStyle(.red)
                    Text(q.why).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
            }
        }
    }

    private func choice(_ title: String, _ value: Bool, _ q: DecarbItem) -> some View {
        let color: Color? = picked == nil ? nil : value == q.loses ? .green : value == picked ? .red : nil
        return Button { answer(value, for: q) } label: {
            Text(title).font(.title3.weight(.semibold)).foregroundStyle(.black)
                .frame(maxWidth: .infinity, minHeight: 60)
                .paperCard(highlight: color)
        }
        .buttonStyle(.plain)
    }

    private func answer(_ v: Bool, for q: DecarbItem) {
        guard picked == nil else { return }
        picked = v
        let right = v == q.loses
        if right {
            correctCount += 1
            let current = index
            // long enough to see the α, β letters
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { if index == current { next() } }
        }
        mastery.record(q.id, setID: Self.setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }   // the free round counts from the first answer
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(DecarbItem.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG
        if let first = debugFirstItems().lazy.compactMap(DecarbItem.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        picked = nil
    }

    private func next() {
        picked = nil
        index += 1
    }
}

/// The book's drawing; after an answer, red α, β, γ, δ on the carbons counted out from the CO₂H carbon
private struct DecarbPicture: View {
    let item: DecarbItem
    let showLetters: Bool

    var body: some View {
        let size = UIImage(named: item.id)?.size ?? CGSize(width: 150, height: 100)
        let letters = decarbLabels[item.id] ?? []
        Image(item.id).resizable().interpolation(.high)
            .aspectRatio(size, contentMode: .fit)
            .overlay {
                if showLetters {
                    GeometryReader { geo in
                        let k = geo.size.width / size.width
                        ForEach(Array(letters.enumerated()), id: \.offset) { _, l in
                            Text(l.0).font(.system(size: 17 * k, weight: .semibold)).foregroundStyle(.red)
                                .position(x: l.1 * geo.size.width, y: l.2 * geo.size.height)
                        }
                    }
                    .transition(.opacity)
                }
            }
            .animation(.easeIn(duration: 0.2), value: showLetters)
            .frame(maxWidth: size.width * 1.3, maxHeight: min(230, size.height * 1.3))
            .accessibilityElement()
            .accessibilityLabel(showLetters && !letters.isEmpty
                                ? "\(item.what), carbons marked " + letters.map(\.0).joined(separator: ", ")
                                : item.what)
            .accessibilityIdentifier("molecule")
    }
}
