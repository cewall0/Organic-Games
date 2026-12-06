//
//  ChairFlipView.swift
//  Organic Games
//
//  Organic Games Plus: Chair Flip (Ch. 6.6). A chair from the book with its carbons numbered; drag each group to
//  where it lands on the flipped chair (axial ↔ equatorial, up stays up, same carbon), then pick the more
//  stable chair. The flip step Build the Chair leaves to the student (Dr. Wallace, 2026-12-06).
//  Chairs: Figure 6.21 (methylcyclohexane), 6.23 a–d, the 6.6.3 worked examples, 6.24, 6.25 b, 6.31 b, 6.32 c, 6.34 c.
//  Built 2026-12-06 at Dr. Wallace's request.
//

import SwiftUI

struct FlipItem: Identifiable {
    let id: String
    let name: String
    let source: String
    let start: ChairState         // on the first chair (the book's drawing)
    let c1: Int                   // drawing position of carbon 1
    let step: Int                 // +1 or −1: which way the numbering runs

    var flipped: ChairState { ChairGeo.flipped(start) }
    var pieces: [ChairPiece] { Array(Set(start.values)).sorted { $0.rawValue < $1.rawValue } }

    func number(_ k: Int) -> Int { (((k - c1) * step) % 6 + 6) % 6 + 1 }
    /// Carbon numbers by drawing position, on the first chair and on the flipped chair
    var startNumbers: [Int: Int] { Dictionary(uniqueKeysWithValues: (0..<6).map { ($0, number($0)) }) }
    var flipNumbers: [Int: Int] { Dictionary(uniqueKeysWithValues: (0..<6).map { (((1 - $0) % 6 + 6) % 6, number($0)) }) }

    enum Stable: String, CaseIterable { case first, flipped, same
        var label: String { switch self { case .first: "First chair"; case .flipped: "Flipped chair"; case .same: "Same energy" } }
    }
    var stable: Stable {
        let a = ChairQuestion.energy(start), b = ChairQuestion.energy(flipped)
        return abs(a - b) < 0.01 ? .same : a < b ? .first : .flipped
    }

    private func axialText(_ s: ChairState) -> String {
        let ax = s.filter { $0.key.axial }.map(\.value.name).sorted()
        if ax.isEmpty { return "no groups axial" }
        if ax.count == 2 && ax[0] == ax[1] { return "both \(ax[0]) groups axial" }
        return ax.joined(separator: " and ") + " axial"
    }
    var why: String {
        let a = axialText(start), b = axialText(flipped)
        switch stable {
        case .same: return "First chair: \(a). Flipped: \(b). The same groups end up axial either way, so the two chairs have the same energy."
        case .first: return "First chair: \(a). Flipped: \(b). Axial groups crowd the axial H's two carbons away (1,3-diaxial), and bigger groups crowd more, so the first chair is more stable."
        case .flipped: return "First chair: \(a). Flipped: \(b). Axial groups crowd the axial H's two carbons away (1,3-diaxial), and bigger groups crowd more, so the flipped chair is more stable."
        }
    }

    enum Verdict: Equatable { case empty, keptAxial(ChairPiece, Int, Bool), wrongCarbon(ChairPiece, Int), extra, missing, right }

    func grade(_ s: ChairState) -> Verdict {
        if s.isEmpty { return .empty }
        if s == flipped { return .right }
        let flipCarbonOf = { (k: Int) in ((1 - k) % 6 + 6) % 6 }
        for (site, p) in s where flipped[site] != p {
            let n = flipNumbers[site.carbon] ?? 0
            if flipped[ChairSite(carbon: site.carbon, axial: !site.axial)] == p {
                return .keptAxial(p, n, site.axial)
            }
            // where it belongs: the same carbon number as on the first chair
            if let home = start.first(where: { $0.value == p && s[ChairSite(carbon: flipCarbonOf($0.key.carbon), axial: !$0.key.axial)] != p }) {
                return .wrongCarbon(p, number(home.key.carbon))
            }
            return .extra
        }
        return .missing
    }

    func hint(_ v: Verdict) -> String {
        switch v {
        case .empty: return "Drag each group onto the flipped chair."
        case .keptAxial(let p, let n, let isAxial):
            return isAxial
                ? "The \(p.name) on carbon \(n) is still axial. In a flip, axial groups become equatorial (it keeps pointing the same way, up or down)."
                : "The \(p.name) on carbon \(n) is still equatorial. In a flip, equatorial groups become axial (it keeps pointing the same way, up or down)."
        case .wrongCarbon(let p, let n):
            return "A flip doesn't move groups to other carbons: the \(p.name) stays on carbon \(n). Find carbon \(n) on the flipped chair."
        case .extra: return "Only the groups on the first chair move over: \(start.count == 1 ? "one group" : "two groups"), nothing else."
        case .missing: return "Every group on the first chair needs a spot on the flipped chair."
        case .right: return ""
        }
    }

    static func byID(_ id: String) -> FlipItem? { all.first { $0.id == id } }

    private static func s(_ k: Int, _ axial: Bool) -> ChairSite { ChairSite(carbon: k, axial: axial) }
    private static func f(_ id: String, _ name: String, _ src: String, _ c1: Int, _ step: Int, _ start: ChairState) -> FlipItem {
        FlipItem(id: "cf-" + id, name: name, source: src, start: start, c1: c1, step: step)
    }

    static let all: [FlipItem] = [
        f("me-ax", "methylcyclohexane", "Figure 6.21", 1, 1, [s(1, true): .methyl]),
        f("me-eq", "methylcyclohexane", "Figure 6.21", 4, 1, [s(4, false): .methyl]),
        f("6-23a", "chlorocyclohexane", "6.23 a", 3, 1, [s(3, false): .chloro]),
        f("6-23b", "methylcyclohexane", "6.23 b", 5, 1, [s(5, true): .methyl]),
        f("6-23c", "fluorocyclohexane", "6.23 c", 4, 1, [s(4, true): .fluoro]),
        f("6-23d", "ethylcyclohexane", "6.23 d", 0, 1, [s(0, false): .ethyl]),
        f("tbu", "t-butylcyclohexane", "6.6.2", 3, 1, [s(3, true): .tBu]),
        f("t14me", "trans-1,4-dimethylcyclohexane", "6.6.3", 1, 1, [s(1, true): .methyl, s(4, true): .methyl]),
        f("t13ipme", "trans-1-isopropyl-3-methylcyclohexane", "6.6.3", 1, 1, [s(1, true): .isopropyl, s(3, false): .methyl]),
        f("c12me", "cis-1,2-dimethylcyclohexane", "6.31 b", 3, 1, [s(3, true): .methyl, s(4, false): .methyl]),
        f("6-25b", "cis-1-(1,1-dimethylethyl)-4-propylcyclohexane", "6.25 b", 1, 1, [s(1, false): .tBu, s(4, true): .propyl]),
        f("c13bret", "cis-1-bromo-3-ethylcyclohexane", "6.34 c", 0, 1, [s(0, false): .bromo, s(2, false): .ethyl]),
        f("t13et", "trans-1,3-diethylcyclohexane", "6.24 b", 1, 1, [s(1, true): .ethyl, s(3, false): .ethyl]),
        f("c14meip", "cis-1-methyl-4-isopropylcyclohexane", "6.32 c", 2, 1, [s(2, true): .methyl, s(5, false): .isopropyl]),
    ]
}

struct ChairFlipView: View {
    static let setID = "chair-flip"
    static var keys: [String] { FlipItem.all.map(\.id) }
    static let title = "Chair Flip"
    static let chapterURL = URL(string: "https://organicchemistryguide.com/cyclohexane-chair/")!
    private static let freeKey = "freeRounds.chair-flip"
    private let roundLength = 10
    private let linkLabel = "Review cyclohexane chairs (6.6) in the free textbook"

    private enum Phase: Equatable { case build, wrong(FlipItem.Verdict), pick, picked(FlipItem.Stable), shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.chair-flip") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [FlipItem] = []
    @State private var index = 0
    @State private var state = ChairState()
    @State private var selected: ChairPiece?
    @State private var phase: Phase = .build
    @State private var tries = 0
    @State private var cleanFlip = true
    @State private var correctCount = 0
    @State private var showPaywall = false
    @State private var dragging: ChairPiece?
    @State private var dragPoint: CGPoint = .zero
    @State private var hover: ChairSite?
    @State private var boardFrame: CGRect = .zero

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 12) {
                    if round.isEmpty && locked {
                        PlusLockedCard(title: Self.title, things: "chairs", chapterLabel: linkLabel,
                                       chapterURL: Self.chapterURL, freeKey: Self.freeKey) { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "chairs",
                                         isPlus: plus.isPlus, chapterLabel: linkLabel, chapterURL: Self.chapterURL,
                                         next: startRound, paywall: { showPaywall = true }, back: { dismiss() })
                    } else if index < round.count {
                        question(round[index])
                    }
                }
                .padding()
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
                .coordinateSpace(.named("flip"))
                .overlay(alignment: .topLeading) { ghost }
            }
            .onChange(of: phase) { _, new in
                if new != .build { withAnimation { proxy.scrollTo("why", anchor: .bottom) } }
            }
        }
        .scrollDisabled(dragging != nil)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(Self.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "chairs")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
        .sensoryFeedback(.selection, trigger: hover) { _, new in new != nil }
        .sensoryFeedback(trigger: phase) { _, new in
            switch new {
            case .pick: return .success
            case .wrong: return .error
            case .picked(let s): return index < round.count && s == round[index].stable ? .success : .error
            default: return nil
            }
        }
    }

    private func question(_ q: FlipItem) -> some View {
        VStack(spacing: 10) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            VStack(spacing: 2) {
                ChairBoard(state: q.start, showSpots: false, showEmptyBonds: false, numbers: q.startNumbers)
                    .frame(maxWidth: 300)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("First chair: " + q.start.map { "\($0.value.name) on carbon \(q.number($0.key.carbon)), \($0.key.axial ? "axial" : "equatorial") \(ChairGeo.pointsUp($0.key) ? "up" : "down")" }.joined(separator: "; "))
                Text(q.name).font(.caption).foregroundStyle(.red).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
            .paperCard()

            Label("chair flip", systemImage: "arrow.down").font(.subheadline.bold()).foregroundStyle(.secondary)

            board(q)

            switch phase {
            case .build:
                Text("Drag each group to where it lands on the flipped chair.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                tray(q)
                HStack(spacing: 10) {
                    Button { state = [:]; selected = nil } label: {
                        Text("Clear").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    .disabled(state.isEmpty)
                    PlusWideButton(title: "Check") { check(q) }
                }
            case .wrong(let verdict):
                result(title: verdict == .empty ? "Nothing placed yet" : "Not quite", ok: false, lines: [q.hint(verdict)])
                HStack(spacing: 10) {
                    Button { phase = .build } label: {
                        Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    if verdict != .empty { PlusWideButton(title: "Show answer") { cleanFlip = false; phase = .shown } }
                }
                .id("why")
            case .pick, .shown:
                result(title: phase == .shown ? "The flipped chair" : tries == 1 ? "Flipped right!" : "Flipped right on try \(tries)",
                       ok: phase == .pick, lines: ["Every axial group is now equatorial and every equatorial group axial, each on the same carbon, still pointing the same way."])
                Text("Which chair is more stable?").font(.headline)
                HStack(spacing: 8) { ForEach(FlipItem.Stable.allCases, id: \.self) { choice($0, q) } }
                    .id("why")
            case .picked(let s):
                let right = s == q.stable
                result(title: right ? (cleanFlip ? "Correct!" : "Right chair") : "It's \(q.stable == .same ? "a tie" : "the " + q.stable.label.lowercased())",
                       ok: right, lines: [q.why])
                HStack(spacing: 8) { ForEach(FlipItem.Stable.allCases, id: \.self) { choice($0, q) } }
                Text("Book: \(q.source)").font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .trailing)
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    private func choice(_ k: FlipItem.Stable, _ q: FlipItem) -> some View {
        var color: Color? = nil
        if case .picked(let s) = phase { color = k == q.stable ? .green : k == s ? .red : nil }
        return Button { pick(k, q) } label: {
            Text(k.label).font(.subheadline.bold()).foregroundStyle(.black)
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 50)
                .padding(.horizontal, 2)
                .paperCard(highlight: color)
        }
        .buttonStyle(.plain)
    }

    private func board(_ q: FlipItem) -> some View {
        let border: Color? = switch phase {
        case .pick, .picked, .shown: .green
        case .wrong(let v): v == .empty ? nil : .red
        case .build: nil
        }
        let done: Bool = { if case .build = phase { return false }; if case .wrong = phase { return false }; return true }()
        return ChairBoard(state: done ? q.flipped : state, mirrored: true,
                          pieceColor: phase == .shown ? Color(red: 0.05, green: 0.5, blue: 0.2) : .black,
                          showSpots: phase == .build,
                          showEmptyBonds: phase == .build,
                          markAxial: done,
                          numbers: q.flipNumbers,
                          armed: dragging ?? selected,
                          hover: hover,
                          tap: { tapSpot($0) })
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("flip")) } action: { boardFrame = $0 }
            .frame(maxWidth: 420)
            .frame(maxWidth: .infinity)
            .paperCard(highlight: border)
            .overlay(alignment: .topLeading) {
                Text("Flipped").font(.caption.bold()).foregroundStyle(.secondary).padding(10)
            }
    }

    private func tray(_ q: FlipItem) -> some View {
        HStack(spacing: 8) { ForEach(q.pieces) { tile($0) } }
    }

    private func tileFace(_ p: ChairPiece) -> some View {
        VStack(spacing: 0) {
            Text(p.name).font(.headline).foregroundStyle(.black)
            Text(p.formula).font(.caption).foregroundStyle(.secondary)
        }
        .lineLimit(1).minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, minHeight: 46)
        .padding(.horizontal, 2)
    }

    private func tile(_ p: ChairPiece) -> some View {
        tileFace(p)
            .paperCard(highlight: selected == p ? .orange : nil)
            .opacity(dragging == p ? 0.4 : 1)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("flip"))
                .onChanged { v in
                    guard phase == .build else { return }
                    if dragging == nil && hypot(v.translation.width, v.translation.height) > 8 { dragging = p; selected = nil }
                    if dragging != nil {
                        dragPoint = v.location
                        hover = nearestSpot(to: v.location)
                    }
                }
                .onEnded { _ in
                    if dragging != nil {
                        if let h = hover { place(p, h) }
                    } else if phase == .build {
                        selected = selected == p ? nil : p
                    }
                    dragging = nil
                    hover = nil
                })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(p.name)
            .accessibilityAddTraits(selected == p ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { selected = selected == p ? nil : p }
    }

    @ViewBuilder private var ghost: some View {
        if let d = dragging {
            tileFace(d)
                .frame(width: 96)
                .paperCard(highlight: .orange)
                .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
                .scaleEffect(1.1)
                .position(x: dragPoint.x, y: dragPoint.y - 44)
                .allowsHitTesting(false)
        }
    }

    private func result(title: String, ok: Bool, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: ok ? "checkmark.circle.fill" : phase == .shown ? "info.circle.fill" : "xmark.circle.fill")
                .font(.headline).foregroundStyle(ok ? .green : phase == .shown ? .orange : .red)
            ForEach(lines, id: \.self) { Text($0).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
    }

    // MARK: Placing

    private func screenPoint(_ s: ChairSite) -> CGPoint {
        let k = boardFrame.width / ChairLayout.size.width, p = ChairLayout.end(s, mirrored: true)
        return CGPoint(x: boardFrame.minX + p.x * k, y: boardFrame.minY + p.y * k)
    }

    private func nearestSpot(to point: CGPoint) -> ChairSite? {
        let aim = CGPoint(x: point.x, y: point.y - 44)
        return ChairGeo.allSites
            .map { ($0, hypot(screenPoint($0).x - aim.x, screenPoint($0).y - aim.y)) }
            .filter { $0.1 < 40 }
            .min { $0.1 < $1.1 }?.0
    }

    private func place(_ piece: ChairPiece, _ s: ChairSite) {
        guard phase == .build else { return }
        state[s] = piece
        selected = nil
    }

    private func tapSpot(_ s: ChairSite) {
        guard phase == .build else { return }
        if let p = selected { place(p, s) }
        else if state[s] != nil { state[s] = nil }
    }

    // MARK: Flow

    private func check(_ q: FlipItem) {
        let verdict = q.grade(state)
        if verdict == .empty { phase = .wrong(verdict); return }
        tries += 1
        if verdict != .right { cleanFlip = false }
        selected = nil
        phase = verdict == .right ? .pick : .wrong(verdict)
    }

    /// The first pick of the more stable chair finishes the item; it counts as right only if the flip was right first try too
    private func pick(_ k: FlipItem.Stable, _ q: FlipItem) {
        guard phase == .pick || phase == .shown else { return }
        phase = .picked(k)
        let right = cleanFlip && k == q.stable
        if right { correctCount += 1 }
        mastery.record(q.id, setID: Self.setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(FlipItem.byID)
        round = Array(order.prefix(roundLength)).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem cf-t14me puts it first
        if let first = debugFirstItems().lazy.compactMap(FlipItem.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        state = [:]
        selected = nil
        tries = 0
        cleanFlip = true
        phase = .build
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}
