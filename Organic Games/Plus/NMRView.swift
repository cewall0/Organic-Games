//
//  NMRView.swift
//  Organic Games
//
//  Organic Games Plus, Ch. 12 NMR:
//  - Count the Signals: how many ¹H and ¹³C signals for one of the book's molecules.
//  - ¹H Chemical Shifts: drag a molecule tile (the target H's carbon circled) onto the ppm bar where those H's appear.
//    The bars are the book's Fig. 12.7 regions, unlabeled until answered; tapping a bar also answers.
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

/// The ¹H regions of Fig. 12.7, widened to typical real values where the figure is narrower (checked with Chad)
enum ShiftBar: String, CaseIterable {
    case cooh, cho, ar, alkene, xch, co, reg

    var range: ClosedRange<Double> {
        switch self {
        case .cooh: return 10.5...12
        case .cho: return 9...10
        case .ar: return 6.5...8
        case .alkene: return 4.5...6
        case .xch: return 3...4.3
        case .co: return 2...2.7
        case .reg: return 0.5...1.5
        }
    }

    var ppm: String {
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
        case .reg: return "Nothing special next door: regular, shielded C–H at about 0.5–1.5 ppm."
        }
    }
}

struct ShiftItem: Identifiable {
    let id: String              // "h01"
    let molecule: String        // book problem, as in NMRMolecule.id
    let bar: ShiftBar
    let why: String?            // overrides the bar's explanation

    var image: String { "nmr-shift-\(id.dropFirst())" }
    var problem: String { "Problem 12.\(molecule)" }
    static func byID(_ id: String) -> ShiftItem? { all.first { $0.id == id } }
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
        ForEach(lines, id: \.self) { Text($0).font(.subheadline) }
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
        if index >= round.count, !plus.isPlus { freeRoundsUsed += 1 }
    }
}

// MARK: ¹H Chemical Shifts

struct ShiftDropView: View {
    static let setID = "nmr-shift"
    static var keys: [String] { ShiftItem.all.map(\.id) }
    static let chapterURL = URL(string: "https://organicchemistryguide.com/1h-nmr-chemical-shifts/")!
    private let roundLength = 10

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.nmr-shift") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [ShiftItem] = []
    @State private var index = 0
    @State private var picked: ShiftBar?
    @State private var drag: CGSize = .zero
    @State private var hint: String?
    @State private var scaleFrame: CGRect = .zero
    @State private var correctCount = 0
    @State private var showPaywall = false

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        VStack(spacing: 14) {
            if round.isEmpty && locked {
                ScrollView {
                    PlusLockedCard(title: "¹H Chemical Shifts", things: "hydrogens", chapterLabel: nmrLinkLabel,
                                   chapterURL: Self.chapterURL, freeKey: "freeRounds.nmr-shift") { showPaywall = true }
                }
            } else if roundDone {
                ScrollView {
                    PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "hydrogens",
                                     isPlus: plus.isPlus, chapterLabel: nmrLinkLabel, chapterURL: Self.chapterURL,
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
        .coordinateSpace(.named("shiftBoard"))
        .navigationTitle("¹H Chemical Shifts")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "hydrogens")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
    }

    private func board(_ item: ShiftItem) -> some View {
        VStack(spacing: 14) {
            roundHeader(index, round.count, correctCount)
            Text(picked == nil ? "Drag the molecule to where the circled carbon's H's show up." : " ")
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            StructureImage(name: item.image, scale: zoom(item.image), label: "\(item.problem) molecule, one carbon circled")
                .frame(maxWidth: 320, minHeight: 120)
                .paperCard(highlight: picked.map { $0 == item.bar ? Color.green : Color.red })
                .shadow(color: .black.opacity(drag == .zero ? 0.08 : 0.25), radius: drag == .zero ? 4 : 10, y: 2)
                .offset(drag)
                .zIndex(1)
                .gesture(DragGesture(coordinateSpace: .named("shiftBoard"))
                    .onChanged { v in if picked == nil { drag = v.translation; hint = nil } }
                    .onEnded { v in drop(at: v.location, item: item) })
                .accessibilityHint("Or choose a bar on the ppm line below")
            if let hint { Text(hint).font(.subheadline.bold()).foregroundStyle(.orange) }
            Spacer(minLength: 20)
            ShiftScale(answer: picked == nil ? nil : item.bar, picked: picked) { choose($0, item: item) }
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("shiftBoard")) } action: { scaleFrame = $0 }
            if let picked {
                let bar = item.bar
                explanation(picked == bar ? "Right: \(bar.name), \(bar.ppm)" : "These H's go on the \(bar.ppm) bar: \(bar.name)",
                            ok: picked == bar, lines: [item.why ?? bar.why], source: item.problem)
                if picked != bar {
                    PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func zoom(_ image: String) -> CGFloat {
        min(1.8, 130 / (UIImage(named: image)?.size.height ?? 130))
    }

    /// A drop on or near the line answers with the bar under the finger. A drop between bars, or away from the
    /// line, isn't an answer: the tile slides back with a hint.
    private func drop(at p: CGPoint, item: ShiftItem) {
        guard picked == nil else { return }
        defer { withAnimation(.spring(duration: 0.35)) { drag = .zero } }
        guard scaleFrame.width > 0, scaleFrame.insetBy(dx: -12, dy: -60).contains(p) else {
            hint = "Drop it on the ppm line."
            return
        }
        let ppm = ShiftScale.ppm(atX: p.x - scaleFrame.minX, width: scaleFrame.width)
        guard let bar = ShiftBar.allCases.first(where: { ($0.range.lowerBound - 0.15)...($0.range.upperBound + 0.15) ~= ppm }) else {
            hint = "That's between bars. Drop it on a bar."
            return
        }
        choose(bar, item: item)
    }

    private func choose(_ bar: ShiftBar, item: ShiftItem) {
        guard picked == nil else { return }
        picked = bar
        hint = nil
        let right = bar == item.bar
        mastery.record(item.id, setID: Self.setID, firstTry: right)
        if right {
            correctCount += 1
            let current = index
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { if index == current { next() } }
        }
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(ShiftItem.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // App Store screenshots: -firstItem h04,16k puts h04 first
        if let first = debugFirstItems().lazy.compactMap(ShiftItem.byID).first { round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength)) }
        #endif
        index = 0
        correctCount = 0
        picked = nil
        drag = .zero
        hint = nil
    }

    private func next() {
        picked = nil
        drag = .zero
        hint = nil
        index += 1
        if index >= round.count, !plus.isPlus { freeRoundsUsed += 1 }
    }
}

/// A 12–0 ppm line with the shift bars above it. Bars are unlabeled until answered; each is also a button.
struct ShiftScale: View {
    let answer: ShiftBar?
    let picked: ShiftBar?
    let choose: (ShiftBar) -> Void

    static let top = 12.0
    static func x(_ ppm: Double, width: CGFloat) -> CGFloat { CGFloat((top - ppm) / top) * width }
    static func ppm(atX x: CGFloat, width: CGFloat) -> Double { top - Double(x / width) * top }

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack(alignment: .topLeading) {
                ForEach(ShiftBar.allCases, id: \.self) { bar in
                    let x0 = Self.x(bar.range.upperBound, width: w), x1 = Self.x(bar.range.lowerBound, width: w)
                    Button { choose(bar) } label: {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(fill(bar))
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.orange.opacity(0.9), lineWidth: 1))
                            .frame(width: max(8, x1 - x0), height: 30)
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
                    for v in 0...Int(Self.top) {
                        let x = Self.x(Double(v), width: w)
                        p.move(to: CGPoint(x: x, y: 50)); p.addLine(to: CGPoint(x: x, y: 56))
                    }
                }
                .stroke(Color.secondary, lineWidth: 1)
                .accessibilityHidden(true)
                ForEach(0...Int(Self.top), id: \.self) { v in
                    Text("\(v)").font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                        .position(x: Self.x(Double(v), width: w), y: 66)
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
        return Color.orange.opacity(0.28)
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
        round = picks.shuffled()
        index = 0
        correctCount = 0
        picked = nil
    }

    private func pick(_ t: DEPTType, for q: DEPTQuestion) {
        guard picked == nil else { return }
        picked = t
        let right = t == q.type
        mastery.record(q.type.rawValue, setID: Self.setID, firstTry: right)
        if right {
            correctCount += 1
            let current = index
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { if index == current { next() } }
        }
    }

    private func next() {
        picked = nil
        index += 1
        if index >= round.count, !plus.isPlus { freeRoundsUsed += 1 }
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
