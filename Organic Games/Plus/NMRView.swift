//
//  NMRView.swift
//  Organic Games
//
//  Organic Games Plus, Ch. 12 NMR:
//  - Count the Signals: how many ¹H and ¹³C signals for one of the book's molecules.
//  - ¹H Chemical Shifts: drag the arrow from a molecule (the target H's carbon circled) onto the ppm bar where those H's appear.
//    The bars are the book's Fig. 12.7 regions, unlabeled until answered; tapping a bar also answers.
//  - ¹³C Chemical Shifts: the same game for one circled carbon on the book's four ¹³C regions (12.9.1, Problems 12.10, 12.14).
//  - DEPT: one carbon's peak drawn in the regular ¹³C, DEPT-135, DEPT-90 and DEPT-45 rows (p. 347); is it C, CH,
//    CH₂ or CH₃?
//  Rounds of 10, weakest items first. Without Plus, the first round of each is a free preview.
//

import SwiftUI

// MARK: Data

struct NMRMolecule: Identifiable {
    let id: String              // book problem: "1a" is 12.1a, "12f" is 12.12f
    let protonSignals: Int?     // nil: asked for ¹³C only
    let carbonSignals: Int
    let protonWhy: String?
    let carbonWhy: String

    var image: String { "nmr-\(id)" }
    var problem: String { "Problem 12.\(id)" }
    static func byID(_ id: String) -> NMRMolecule? { all.first { $0.id == id } }
}

/// Which chemical shift game: ¹H on Fig. 12.7's regions, or ¹³C on the four regions of 12.9.1
enum Nucleus {
    case proton, carbon

    var bars: [ShiftBar] { self == .proton ? [.cooh, .cho, .ar, .alkene, .xch, .co, .reg] : [.c150, .c100, .c50, .c0] }
    var top: Double { self == .proton ? 12 : 220 }        // left end of the ppm line
    var tick: Int { self == .proton ? 1 : 20 }             // a labeled tick every this many ppm
    var slack: Double { self == .proton ? 0.15 : 2 }       // how far past a bar's end a drop still counts
    var items: [ShiftItem] { self == .proton ? ShiftItem.all : ShiftItem.carbon }
    var setID: String { self == .proton ? "nmr-shift" : "nmr-c13" }
    var keys: [String] { items.map(\.id) }
    var title: String { self == .proton ? "¹H Chemical Shifts" : "¹³C Chemical Shifts" }
    var things: String { self == .proton ? "hydrogens" : "carbons" }
    var prompt: String { self == .proton ? "Drag the arrow to the bar where the circled carbon's H's show up." : "Drag the arrow to the bar where the circled carbon shows up." }
    var chapterURL: URL { URL(string: self == .proton ? "https://organicchemistryguide.com/1h-nmr-chemical-shifts/" : "https://organicchemistryguide.com/13c-nmr/")! }
}

/// The ¹H regions of Fig. 12.7, widened to typical real values where the figure is narrower (checked with Chad),
/// and the four ¹³C regions of 12.9.1
enum ShiftBar: String, CaseIterable {
    case cooh, cho, ar, alkene, xch, co, reg
    case c150, c100, c50, c0

    var range: ClosedRange<Double> {
        switch self {
        case .cooh: return 10.5...12
        case .cho: return 9...10
        case .ar: return 6.5...8
        case .alkene: return 4.5...6
        case .xch: return 3...4.3
        case .co: return 2...2.7
        case .reg: return 0.9...1.5
        case .c150: return 150...220
        case .c100: return 100...150
        case .c50: return 50...100
        case .c0: return 0...50
        }
    }

    var ppm: String {
        if self == .c150 { return "over 150 ppm" }   // the book's ">150"
        func f(_ v: Double) -> String { v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v) }
        return "\(f(range.lowerBound))–\(f(range.upperBound)) ppm"
    }

    var name: String {
        switch self {
        case .cooh: return "Carboxylic acid O–H"
        case .cho: return "Aldehyde H"
        case .ar: return "H on an aromatic ring"
        case .alkene: return "H on a double bond"
        case .xch: return "H on a C next to O, N or a halogen"
        case .co: return "H on a C next to C=O or C≡N"
        case .reg: return "Regular C–H"
        case .c150: return "C=O carbons"
        case .c100: return "Aromatic and C=C carbons"
        case .c50: return "C bonded to O, N or a halogen"
        case .c0: return "Regular sp³ carbons"
        }
    }

    var why: String {
        switch self {
        case .cooh: return "The O–H of a carboxylic acid is next to two oxygens and a C=O, so it is the most deshielded: 10.5–12 ppm."
        case .cho: return "An aldehyde H sits on the C=O: the electronegative O and the π bond's induced field put it at 9–10 ppm."
        case .ar: return "The benzene ring current reinforces the magnetic field at the ring H's, moving them downfield to about 6.5–8 ppm."
        case .alkene: return "A C=C's smaller ring current moves H's on the double bond to about 4.5–6 ppm."
        case .xch: return "O, N or a halogen on the same carbon pulls electron density away: about 3–4 ppm."
        case .co: return "A C=O on the next carbon is three bonds from the H and pulls it a little downfield: about 2–2.7 ppm."
        case .reg: return "Nothing special next door: regular, shielded C–H at around 1 ppm (about 0.9–1.5 ppm)."
        case .c150: return "A carbonyl carbon is sp² and bonded to an electronegative O: the most deshielded carbons, over 150 ppm."
        case .c100: return "sp² carbons of a C=C or an aromatic ring show up at 100–150 ppm."
        case .c50: return "An sp³ carbon bonded to O, N or a halogen is pulled downfield to 50–100 ppm."
        case .c0: return "An sp³ carbon with no O, N or halogen on it shows up at 0–50 ppm."
        }
    }
}

struct ShiftItem: Identifiable {
    let id: String              // "h01"
    let molecule: String        // book problem, as in NMRMolecule.id ("12f" is 12.12f); later chapters spell it out ("16.10b")
    let bar: ShiftBar
    let why: String?            // overrides the bar's explanation

    var image: String { id.hasPrefix("k") ? "nmr-c13-\(id.dropFirst())" : "nmr-shift-\(id.dropFirst())" }
    var problem: String { molecule.contains(".") ? "Problem \(molecule)" : "Problem 12.\(molecule)" }
    static func byID(_ id: String) -> ShiftItem? { (all + carbon).first { $0.id == id } }
}

enum DEPTType: String, CaseIterable {
    case c = "C", ch = "CH", ch2 = "CH2", ch3 = "CH3"

    enum Peak { case up, down, absent, small }

    var label: String {
        switch self {
        case .c: return "C"
        case .ch: return "CH"
        case .ch2: return "CH₂"
        case .ch3: return "CH₃"
        }
    }

    /// Regular ¹³C, DEPT-135, DEPT-90, DEPT-45 (the book's order, top to bottom)
    var peaks: [Peak] {
        switch self {
        case .c: return [.small, .absent, .absent, .absent]
        case .ch: return [.up, .up, .up, .up]
        case .ch2: return [.up, .down, .absent, .up]
        case .ch3: return [.up, .up, .absent, .up]
        }
    }

    var why: String {
        switch self {
        case .c: return "No H on the carbon: it shows only in the regular spectrum (and small there). DEPT-45, 90 and 135 show only carbons with H's."
        case .ch: return "One H: CH is the only carbon in DEPT-90, and it points up in DEPT-135."
        case .ch2: return "Two H's: in DEPT-45, gone from DEPT-90, and the only carbon that points down in DEPT-135."
        case .ch3: return "Three H's: in DEPT-45, gone from DEPT-90, and up in DEPT-135 (odd number of H's, like CH)."
        }
    }

    /// Where such a carbon really shows up, so the peak positions look like real spectra
    var shifts: [ClosedRange<Double>] {
        switch self {
        case .c: return [30...45, 125...150, 165...210]      // quaternary alkyl, aromatic C, C=O
        case .ch: return [25...55, 65...75, 115...140]       // alkyl, next to O, aromatic/alkene CH
        case .ch2: return [20...45, 60...70, 110...118]      // alkyl, next to O, =CH₂
        case .ch3: return [8...30, 50...58]                  // alkyl, OCH₃
        }
    }
}

struct DEPTQuestion: Identifiable {
    let id = UUID()
    let type: DEPTType
    let ppm: Double
}

private let nmrLinkLabel = "Review NMR (Ch. 12) in the free textbook"

private func roundHeader(_ index: Int, _ total: Int, _ correct: Int) -> some View {
    HStack {
        Text("\(index + 1) of \(total)").font(.subheadline.bold()).foregroundStyle(.secondary)
        Spacer()
        Label("\(correct)", systemImage: "checkmark.circle.fill")
            .font(.subheadline.bold()).foregroundStyle(.green)
            .accessibilityLabel("\(correct) correct")
    }
}

private func explanation(_ title: String, ok: Bool, lines: [String], source: String?) -> some View {
    VStack(alignment: .leading, spacing: 6) {
        Label(title, systemImage: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
            .font(.headline).foregroundStyle(ok ? .green : .red)
        ForEach(lines, id: \.self) { Text($0).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
        if let source { Text(source).font(.caption).foregroundStyle(.secondary) }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(12)
    .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
}

// MARK: Count the Signals

struct CountSignalsView: View {
    static let setID = "nmr-count"
    static var keys: [String] { NMRMolecule.all.map(\.id) }
    static let chapterURL = URL(string: "https://organicchemistryguide.com/how-many-nmr-peaks/")!
    private let roundLength = 10

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.nmr-count") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [NMRMolecule] = []
    @State private var index = 0
    @State private var pickedH: Int?
    @State private var pickedC: Int?
    @State private var correctCount = 0
    @State private var showPaywall = false

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if round.isEmpty && locked {
                    PlusLockedCard(title: "Count the Signals", things: "molecules", chapterLabel: nmrLinkLabel,
                                   chapterURL: Self.chapterURL, freeKey: "freeRounds.nmr-count") { showPaywall = true }
                } else if roundDone {
                    PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "molecules",
                                     isPlus: plus.isPlus, chapterLabel: nmrLinkLabel, chapterURL: Self.chapterURL,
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
        .navigationTitle("Count the Signals")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "molecules")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
    }

    private func question(_ m: NMRMolecule) -> some View {
        let askH = m.protonSignals != nil
        let hDone = !askH || pickedH != nil
        return VStack(spacing: 14) {
            roundHeader(index, round.count, correctCount)
            StructureImage(name: m.image, scale: zoom(m.image), label: "\(m.problem) molecule")
                .frame(maxWidth: .infinity, minHeight: 150)
                .paperCard()
                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
            if askH {
                Text("How many ¹H NMR signals?").font(.headline)
                numberGrid(picked: pickedH, answer: m.protonSignals ?? 0) { pickH($0) }
            }
            if hDone {
                Text("How many ¹³C NMR signals?").font(.headline)
                numberGrid(picked: pickedC, answer: m.carbonSignals) { pickC($0, for: m) }
            }
            if let pickedC, !isRight(m, h: pickedH, c: pickedC) {
                explanation(answerTitle(m), ok: false, lines: whyLines(m), source: m.problem)
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
            }
        }
    }

    private func numberGrid(picked: Int?, answer: Int, choose: @escaping (Int) -> Void) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
            ForEach(1...8, id: \.self) { n in
                Button { choose(n) } label: {
                    Text("\(n)").font(.title3.weight(.bold)).foregroundStyle(.black)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .paperCard(highlight: highlight(n, picked: picked, answer: answer))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(n) signal\(n == 1 ? "" : "s")")
            }
        }
    }

    private func highlight(_ n: Int, picked: Int?, answer: Int) -> Color? {
        guard let picked else { return nil }
        if n == answer { return .green }
        if n == picked { return .red }
        return nil
    }

    private func isRight(_ m: NMRMolecule, h: Int?, c: Int) -> Bool {
        (m.protonSignals == nil || h == m.protonSignals) && c == m.carbonSignals
    }

    private func answerTitle(_ m: NMRMolecule) -> String {
        let c = "\(m.carbonSignals) ¹³C"
        guard let h = m.protonSignals else { return c }
        return "\(h) ¹H, \(c)"
    }

    private func whyLines(_ m: NMRMolecule) -> [String] {
        var lines: [String] = []
        if let h = m.protonSignals, let why = m.protonWhy { lines.append("¹H, \(h): \(why).") }
        lines.append("¹³C, \(m.carbonSignals): \(m.carbonWhy).")
        return lines
    }

    /// Small book drawings grow to about 150 pt tall; big ones stay as they are
    private func zoom(_ image: String) -> CGFloat {
        min(2.0, 150 / (UIImage(named: image)?.size.height ?? 150))
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(NMRMolecule.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // App Store screenshots: -firstItem h04,16k puts 16k first
        if let first = debugFirstItems().lazy.compactMap(NMRMolecule.byID).first { round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength)) }
        #endif
        index = 0
        correctCount = 0
        pickedH = nil
        pickedC = nil
    }

    private func pickH(_ n: Int) {
        guard pickedH == nil else { return }
        pickedH = n
    }

    /// Mastery needs both counts right; both right moves on by itself, a miss stops to explain
    private func pickC(_ n: Int, for m: NMRMolecule) {
        guard pickedC == nil else { return }
        pickedC = n
        let right = isRight(m, h: pickedH, c: n)
        mastery.record(m.id, setID: Self.setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }   // the free round counts from the first answer, so leaving early doesn't save it
        if right {
            correctCount += 1
            let current = index
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { if index == current { next() } }
        }
    }

    private func next() {
        pickedH = nil
        pickedC = nil
        index += 1
    }
}

// MARK: ¹H and ¹³C Chemical Shifts

struct ShiftDropView: View {
    let nucleus: Nucleus
    private let roundLength = 10
    private var setID: String { nucleus.setID }
    private var keys: [String] { nucleus.keys }

    @Environment(\.dismiss) private var dismiss
    @AppStorage private var freeRoundsUsed: Int

    init(nucleus: Nucleus = .proton) {
        self.nucleus = nucleus
        _freeRoundsUsed = AppStorage(wrappedValue: 0, "freeRounds." + nucleus.setID)
    }
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [ShiftItem] = []
    @State private var index = 0
    @State private var picked: ShiftBar?
    @State private var arrowEnd: CGPoint?        // nil: the arrow rests just under the molecule
    @State private var hover: ShiftBar?          // the bar under the arrowhead while dragging
    @State private var hint: String?
    @State private var scaleFrame: CGRect = .zero
    @State private var cardFrame: CGRect = .zero
    @State private var correctCount = 0
    @State private var showPaywall = false

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        VStack(spacing: 14) {
            if round.isEmpty && locked {
                ScrollView {
                    PlusLockedCard(title: nucleus.title, things: nucleus.things, chapterLabel: nmrLinkLabel,
                                   chapterURL: nucleus.chapterURL, freeKey: "freeRounds." + setID) { showPaywall = true }
                }
            } else if roundDone {
                ScrollView {
                    PlusRoundSummary(correct: correctCount, total: round.count, setID: setID, keys: keys, things: nucleus.things,
                                     isPlus: plus.isPlus, chapterLabel: nmrLinkLabel, chapterURL: nucleus.chapterURL,
                                     next: startRound, paywall: { showPaywall = true }, back: { dismiss() })
                }
            } else if index < round.count {
                board(round[index])
            }
        }
        .padding()
        .frame(maxWidth: 700, maxHeight: .infinity, alignment: .top)
        .frame(maxWidth: .infinity)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(nucleus.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: nucleus.things)) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
    }

    private func board(_ item: ShiftItem) -> some View {
        VStack(spacing: 14) {
            roundHeader(index, round.count, correctCount)
            Text(nucleus.prompt)
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .opacity(picked == nil ? 1 : 0)
            StructureImage(name: item.image, scale: zoom(item.image), label: "\(item.problem) molecule, one carbon circled")
                .frame(maxWidth: 320, minHeight: 120)
                .paperCard(highlight: picked.map { $0 == item.bar ? Color.green : Color.red })
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("shiftBoard")) } action: { cardFrame = $0 }
            // Fixed layout so nothing above the explanation moves when it appears
            Color.clear.frame(height: 56)   // room for the resting arrow
            Text(hover?.ppm ?? hint ?? " ")   // the bar under the arrowhead (the finger hides it), or a hint
                .font(hover == nil ? .subheadline.bold() : .headline.monospacedDigit()).foregroundStyle(.orange)
                .frame(height: 24)
            ShiftScale(nucleus: nucleus, answer: picked == nil ? nil : item.bar, picked: picked, hover: hover) { choose($0, item: item) }
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("shiftBoard")) } action: { scaleFrame = $0 }
            if let picked {
                let bar = item.bar
                explanation(picked == bar ? "Right: \(bar.name), \(bar.ppm)" : "\(nucleus == .proton ? "These H's go" : "This carbon goes") on the \(bar.ppm) bar: \(bar.name)",
                            ok: picked == bar, lines: [item.why ?? bar.why], source: item.problem)
                if picked != bar {
                    PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                }
            }
            Spacer(minLength: 0)
        }
        .coordinateSpace(.named("shiftBoard"))
        .overlay(alignment: .topLeading) { arrow(item) }
        .sensoryFeedback(.selection, trigger: hover) { _, new in new != nil }
        .sensoryFeedback(trigger: picked) { _, new in new.map { $0 == item.bar ? .success : .error } }
    }

    /// The arrow from the molecule. Its head is the handle: drag it onto a bar and let go to answer.
    @ViewBuilder private func arrow(_ item: ShiftItem) -> some View {
        if cardFrame.width > 0 {
            let start = CGPoint(x: cardFrame.midX, y: cardFrame.maxY + 4)
            // answered: aim at the chosen bar wherever it now sits (the explanation below moves things)
            let end = picked.map(center(of:)) ?? arrowEnd ?? CGPoint(x: start.x, y: start.y + 48)
            let tint: Color = picked.map { $0 == item.bar ? .green : .red } ?? .orange
            ZStack(alignment: .topLeading) {
                ArrowShape(from: start, to: end)
                    .stroke(tint, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                    .allowsHitTesting(false)
                Circle()
                    .fill(tint.opacity(arrowEnd == nil ? 0.18 : 0.1))
                    .overlay(Circle().stroke(tint.opacity(0.5), lineWidth: 1.5))
                    .frame(width: 48, height: 48)
                    .scaleEffect(arrowEnd == nil && picked == nil ? 1 : 0.8)
                    .contentShape(Circle().inset(by: -10))
                    .position(end)
                    .opacity(picked == nil ? 1 : 0)
                    .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("shiftBoard"))
                        .onChanged { v in
                            guard picked == nil else { return }
                            arrowEnd = v.location; hint = nil
                            hover = bar(at: v.location)
                        }
                        .onEnded { v in drop(at: v.location, item: item) })
                    .accessibilityIdentifier("shiftArrow")
                    .accessibilityLabel("Arrow")
                    .accessibilityHint("Drag onto a bar on the ppm line, or choose a bar below")
            }
        }
    }

    private func zoom(_ image: String) -> CGFloat {
        min(1.8, 130 / (UIImage(named: image)?.size.height ?? 130))
    }

    /// The bar under a point on or near the ppm line, a little forgiving at the ends of each bar
    private func bar(at p: CGPoint) -> ShiftBar? {
        guard scaleFrame.width > 0, scaleFrame.insetBy(dx: -12, dy: -50).contains(p) else { return nil }
        let ppm = ShiftScale.ppm(atX: p.x - scaleFrame.minX, width: scaleFrame.width, top: nucleus.top)
        let bars = nucleus.bars
        return bars.first { $0.range ~= ppm } ?? bars.first { ($0.range.lowerBound - nucleus.slack)...($0.range.upperBound + nucleus.slack) ~= ppm }
    }

    /// The middle of a bar, where an answered arrow points
    private func center(of bar: ShiftBar) -> CGPoint {
        let mid = (bar.range.lowerBound + bar.range.upperBound) / 2
        return CGPoint(x: scaleFrame.minX + ShiftScale.x(mid, width: scaleFrame.width, top: nucleus.top), y: scaleFrame.minY + 22)
    }

    /// Letting go on a bar answers. Letting go anywhere else isn't an answer: the arrow springs back with a hint.
    private func drop(at p: CGPoint, item: ShiftItem) {
        guard picked == nil else { return }
        hover = nil
        if let bar = bar(at: p) {
            choose(bar, item: item)
        } else {
            withAnimation(.spring(duration: 0.35)) { arrowEnd = nil }
            if hypot(p.x - cardFrame.midX, p.y - cardFrame.maxY) > 70 {
                hint = scaleFrame.insetBy(dx: -12, dy: -50).contains(p) ? "That's between bars. Let go on a bar." : "Drag the arrow down to a bar."
            }
        }
    }

    private func choose(_ bar: ShiftBar, item: ShiftItem) {
        guard picked == nil else { return }
        picked = bar
        hint = nil
        hover = nil
        let right = bar == item.bar
        mastery.record(item.id, setID: setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }   // the free round counts from the first answer, so leaving early doesn't save it
        if right {
            correctCount += 1
            let current = index
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { if index == current { next() } }
        }
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: setID, keys: keys).compactMap(ShiftItem.byID)
        // Every round visits every bar (the acid, aldehyde and alkene items are few): the neediest item of each
        // bar first, then the rest of the round from the top of the practice order
        var picks = nucleus.bars.compactMap { bar in order.first { $0.bar == bar } }
        picks += order.filter { item in !picks.contains { $0.id == item.id } }.prefix(roundLength - picks.count)
        round = picks.shuffled()
        #if DEBUG   // App Store screenshots: -firstItem h04,16k puts h04 first
        if let first = debugFirstItems().lazy.compactMap(ShiftItem.byID).first { round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength)) }
        #endif
        index = 0
        correctCount = 0
        picked = nil
        arrowEnd = nil
        hover = nil
        hint = nil
    }

    private func next() {
        picked = nil
        arrowEnd = nil
        hover = nil
        hint = nil
        index += 1
    }
}

/// A 12–0 (¹H) or 220–0 (¹³C) ppm line with the shift bars above it. Bars are unlabeled until answered; each is also a button.
struct ShiftScale: View {
    var nucleus: Nucleus = .proton
    let answer: ShiftBar?
    let picked: ShiftBar?
    var hover: ShiftBar? = nil
    let choose: (ShiftBar) -> Void

    static func x(_ ppm: Double, width: CGFloat, top: Double) -> CGFloat { CGFloat((top - ppm) / top) * width }
    static func ppm(atX x: CGFloat, width: CGFloat, top: Double) -> Double { top - Double(x / width) * top }
    private var top: Double { nucleus.top }

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack(alignment: .topLeading) {
                ForEach(nucleus.bars, id: \.self) { bar in
                    let x0 = Self.x(bar.range.upperBound, width: w, top: top) + (nucleus == .carbon ? 2 : 0), x1 = Self.x(bar.range.lowerBound, width: w, top: top) - (nucleus == .carbon ? 2 : 0)   // ¹³C bars touch: a small gap
                    Button { choose(bar) } label: {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(fill(bar))
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.orange.opacity(0.9), lineWidth: 1))
                            .frame(width: max(8, x1 - x0), height: 30)
                            .scaleEffect(bar == hover ? 1.25 : 1)
                            .animation(.spring(duration: 0.2), value: hover)
                            .frame(width: max(24, x1 - x0), height: 44)   // a comfortable touch target
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(answer != nil)
                    .position(x: (x0 + x1) / 2, y: 22)
                    .accessibilityLabel(answer == nil ? "\(bar.ppm) bar" : "\(bar.ppm), \(bar.name)")
                }
                Path { p in
                    p.move(to: CGPoint(x: 0, y: 50)); p.addLine(to: CGPoint(x: w, y: 50))
                    for v in stride(from: 0, through: Int(top), by: nucleus.tick) {
                        let x = Self.x(Double(v), width: w, top: top)
                        p.move(to: CGPoint(x: x, y: 50)); p.addLine(to: CGPoint(x: x, y: 56))
                    }
                }
                .stroke(Color.secondary, lineWidth: 1)
                .accessibilityHidden(true)
                ForEach(Array(stride(from: 0, through: Int(top), by: nucleus.tick)), id: \.self) { v in
                    Text("\(v)").font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                        .position(x: Self.x(Double(v), width: w, top: top), y: 66)
                        .accessibilityHidden(true)
                }
                Text("ppm").font(.caption2).foregroundStyle(.secondary)
                    .position(x: w / 2, y: 82)
                    .accessibilityHidden(true)
            }
        }
        .frame(height: 90)
    }

    private func fill(_ bar: ShiftBar) -> Color {
        if bar == answer { return .green }
        if bar == picked { return .red }
        if bar == hover { return Color.orange.opacity(0.75) }
        return Color.orange.opacity(0.28)
    }
}

/// A straight arrow with an open head at `to`
struct ArrowShape: Shape {
    let from: CGPoint, to: CGPoint
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: from); p.addLine(to: to)
        let angle = atan2(to.y - from.y, to.x - from.x), head: CGFloat = 14
        guard hypot(to.x - from.x, to.y - from.y) > 4 else { return p }
        for side in [-1.0, 1.0] {
            let a = angle + .pi + side * .pi / 6
            p.move(to: to); p.addLine(to: CGPoint(x: to.x + head * cos(a), y: to.y + head * sin(a)))
        }
        return p
    }
}

// MARK: DEPT

struct DEPTView: View {
    static let setID = "nmr-dept"
    static var keys: [String] { DEPTType.allCases.map(\.rawValue) }
    static let chapterURL = URL(string: "https://organicchemistryguide.com/13c-nmr-dept/")!
    private let roundLength = 10

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.nmr-dept") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [DEPTQuestion] = []
    @State private var index = 0
    @State private var picked: DEPTType?
    @State private var correctCount = 0
    @State private var showPaywall = false

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if round.isEmpty && locked {
                    PlusLockedCard(title: "DEPT", things: "carbons", chapterLabel: nmrLinkLabel,
                                   chapterURL: Self.chapterURL, freeKey: "freeRounds.nmr-dept") { showPaywall = true }
                } else if roundDone {
                    PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "carbon types",
                                     isPlus: plus.isPlus, chapterLabel: nmrLinkLabel, chapterURL: Self.chapterURL,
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
        .navigationTitle("DEPT")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "carbon types")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
    }

    private func question(_ q: DEPTQuestion) -> some View {
        VStack(spacing: 14) {
            roundHeader(index, round.count, correctCount)
            DEPTSpectrum(question: q)
                .frame(height: 260)
                .paperCard()
                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
            Text("Which kind of carbon made this peak?").font(.headline)
            HStack(spacing: 10) {
                ForEach(DEPTType.allCases, id: \.self) { t in
                    Button { pick(t, for: q) } label: {
                        Text(t.label).font(.title3.weight(.bold)).foregroundStyle(.black)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .paperCard(highlight: highlight(t, answer: q.type))
                    }
                    .buttonStyle(.plain)
                }
            }
            if let picked, picked != q.type {
                explanation("It's \(q.type.label)", ok: false, lines: [q.type.why], source: "DEPT, p. 347")
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
            }
        }
    }

    private func highlight(_ t: DEPTType, answer: DEPTType) -> Color? {
        guard let picked else { return nil }
        if t == answer { return .green }
        if t == picked { return .red }
        return nil
    }

    /// Ten peaks: the four carbon types weakest first, around again, each at a fresh realistic shift
    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(DEPTType.init(rawValue:))
        var picks: [DEPTQuestion] = []
        while picks.count < roundLength {
            for t in order where picks.count < roundLength {
                let r = t.shifts.randomElement()!
                picks.append(DEPTQuestion(type: t, ppm: Double.random(in: r)))
            }
        }
        round = Self.noTwoInARow(picks)
        index = 0
        correctCount = 0
        picked = nil
    }

    /// Shuffles so the same kind of carbon never comes up twice in a row. Builds the order one question at a time,
    /// always from a different type than the last; whichever type has the most left goes first when it has to
    /// (so the round can't paint itself into a corner), otherwise the pick is random.
    static func noTwoInARow(_ questions: [DEPTQuestion]) -> [DEPTQuestion] {
        var left = Dictionary(grouping: questions.shuffled(), by: \.type)
        var out: [DEPTQuestion] = []
        while !left.isEmpty {
            let remaining = left.values.reduce(0) { $0 + $1.count }
            let options = left.keys.filter { $0 != out.last?.type }
            guard !options.isEmpty else { out += left.values.flatMap { $0 }; break }   // only one type left: unavoidable
            let most = options.max { left[$0]!.count < left[$1]!.count }!
            let type = left[most]!.count * 2 >= remaining ? most : options.randomElement()!
            out.append(left[type]!.removeLast())
            if left[type]!.isEmpty { left[type] = nil }
        }
        return out
    }

    private func pick(_ t: DEPTType, for q: DEPTQuestion) {
        guard picked == nil else { return }
        picked = t
        let right = t == q.type
        mastery.record(q.type.rawValue, setID: Self.setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }   // the free round counts from the first answer, so leaving early doesn't save it
        if right {
            correctCount += 1
            let current = index
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { if index == current { next() } }
        }
    }

    private func next() {
        picked = nil
        index += 1
    }
}

/// One carbon's peak in the four stacked spectra of the book's DEPT figure: a thin trace with a little noise,
/// 220–0 ppm, the peak up, down, small or missing in each row.
struct DEPTSpectrum: View {
    let question: DEPTQuestion
    private let rows = ["Regular ¹³C", "DEPT-135", "DEPT-90", "DEPT-45"]
    private let trace = Color(red: 0.55, green: 0.12, blue: 0.12)

    var body: some View {
        Canvas { ctx, size in
            let labelW: CGFloat = 78, axisH: CGFloat = 40
            let plotW = size.width - labelW - 6
            let rowH = (size.height - axisH) / CGFloat(rows.count)
            func x(_ ppm: Double) -> CGFloat { labelW + CGFloat((220 - ppm) / 220) * plotW }
            var rng = SeededNoise(seed: question.id.hashValue)
            for (i, name) in rows.enumerated() {
                let base = rowH * CGFloat(i) + rowH * 0.62
                ctx.draw(Text(name).font(.caption.bold()).foregroundColor(.black), at: CGPoint(x: 4, y: base), anchor: .leading)
                var path = Path()
                path.move(to: CGPoint(x: x(220), y: base))
                var px = x(220)
                while px < x(0) {
                    px += 2
                    path.addLine(to: CGPoint(x: px, y: base + CGFloat(rng.next()) * 1.6))
                }
                ctx.stroke(path, with: .color(trace), lineWidth: 1)
                let peak = question.type.peaks[i]
                let h: CGFloat = peak == .up ? -rowH * 0.5 : peak == .down ? rowH * 0.32 : peak == .small ? -rowH * 0.22 : 0
                if h != 0 {
                    var p = Path()
                    p.move(to: CGPoint(x: x(question.ppm), y: base)); p.addLine(to: CGPoint(x: x(question.ppm), y: base + h))
                    ctx.stroke(p, with: .color(trace), lineWidth: 1.6)
                }
            }
            let axisY = size.height - axisH + 6
            var axis = Path()
            axis.move(to: CGPoint(x: x(220), y: axisY)); axis.addLine(to: CGPoint(x: x(0), y: axisY))
            for v in stride(from: 0, through: 220, by: 20) {
                axis.move(to: CGPoint(x: x(Double(v)), y: axisY)); axis.addLine(to: CGPoint(x: x(Double(v)), y: axisY + 4))
                if v % 40 == 0 {
                    ctx.draw(Text("\(v)").font(.caption2).foregroundColor(.gray), at: CGPoint(x: x(Double(v)), y: axisY + 12))
                }
            }
            ctx.stroke(axis, with: .color(.gray), lineWidth: 1)
            ctx.draw(Text("ppm").font(.caption2).foregroundColor(.gray), at: CGPoint(x: x(110), y: axisY + 26))
        }
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let words = question.type.peaks.map { p -> String in
            switch p { case .up: return "points up"; case .down: return "points down"; case .absent: return "missing"; case .small: return "small, pointing up" }
        }
        return zip(rows, words).map { "\($0): \($1)" }.joined(separator: ". ") + ". Near \(Int(question.ppm)) ppm."
    }
}

#if DEBUG
/// The ids after -firstItem on the launch command line, comma-separated (App Store screenshots); each game uses
/// the one it knows
func debugFirstItems() -> [String] {
    let a = CommandLine.arguments
    guard let i = a.firstIndex(of: "-firstItem"), i + 1 < a.count else { return [] }
    return a[i + 1].split(separator: ",").map(String.init)
}
#endif

/// Repeatable baseline noise, so a spectrum doesn't change while it is on screen
private struct SeededNoise {
    private var state: UInt64
    init(seed: Int) { state = UInt64(bitPattern: Int64(seed)) | 1 }
    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double((state >> 33) % 2000) / 1000 - 1   // −1...1
    }
}
