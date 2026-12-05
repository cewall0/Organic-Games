//
//  BookReagentsGame.swift
//  Organic Games
//
//  The Name the Reagents game for chapters drawn from the book's own reaction summaries (Ch. 13, Ch. 14):
//  starting material → product as cut from the book, an empty arrow, and one fixed shelf of real reagents to tap in
//  order. Each chapter supplies its shelf (a ShelfReagent enum) and its reactions (BookReagentItem), and wraps this
//  view in its own small view for the catalog (AlcoholReagentsView, Ch13ReagentsView).
//

import SwiftUI

protocol ShelfReagent: Hashable, Identifiable, CaseIterable {
    var label: String { get }
    var spoken: String { get }
}

protocol BookReagentItem: Identifiable where ID == String {
    associatedtype R: ShelfReagent
    var id: String { get }
    var start: String { get }           // image names
    var product: String { get }
    var startName: String { get }
    var productName: String { get }
    var reagents: String { get }        // as the book writes them
    var accepted: [[R]] { get }         // the first is the book's own
    var note: String { get }
    var family: String { get }          // look-alikes share a family, so a round doesn't give two in a row
    func isRight(_ steps: [R]) -> Bool
    func hint(_ steps: [R]) -> String
}

struct BookReagentSet<Item: BookReagentItem> {
    let setID: String
    let title: String                   // "Name the Reagents: Alcohols"
    let chapterURL: URL
    let linkLabel: String
    let items: [Item]

    var keys: [String] { items.map(\.id) }
    func byID(_ id: String) -> Item? { items.first { $0.id == id } }

    /// Shuffles a round so the same family never comes twice in a row (when that's possible)
    static func spread(_ items: [Item]) -> [Item] {
        var left = items.shuffled(), out: [Item] = []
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

struct BookReagentsGame<Item: BookReagentItem>: View {
    let set: BookReagentSet<Item>
    private let roundLength = 10
    /// 3 steps, or more when a reaction needs them (Ch. 22's 22.5 b takes 4)
    private var maxSteps: Int { max(3, set.items.map { $0.accepted.map(\.count).max() ?? 0 }.max() ?? 0) }

    private enum Phase: Equatable { case pick, wrong, right, shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage private var freeRoundsUsed: Int
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [Item] = []
    @State private var index = 0
    @State private var steps: [Item.R] = []
    @State private var phase: Phase = .pick
    @State private var tries = 0
    @State private var correctCount = 0
    @State private var showPaywall = false
    @State private var hintText = ""

    init(set: BookReagentSet<Item>) {
        self.set = set
        _freeRoundsUsed = AppStorage(wrappedValue: 0, "freeRounds.\(set.setID)")
    }

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 14) {
                    if round.isEmpty && locked {
                        PlusLockedCard(title: set.title, things: "reactions", chapterLabel: set.linkLabel,
                                       chapterURL: set.chapterURL, freeKey: "freeRounds.\(set.setID)") { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: set.setID, keys: set.keys, things: "reactions",
                                         isPlus: plus.isPlus, chapterLabel: set.linkLabel, chapterURL: set.chapterURL,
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

    private func numbered(_ s: [Item.R]) -> String {
        s.count == 1 ? s[0].label : s.enumerated().map { "\($0.offset + 1)) \($0.element.label)" }.joined(separator: "\n")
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

    private func question(_ r: Item) -> some View {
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
            ForEach(Array(Item.R.allCases)) { g in
                Button {
                    if steps.count < maxSteps { steps.append(g) }
                } label: {
                    Text(g.label).font(.subheadline.weight(.semibold)).foregroundStyle(.black)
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

    private func check(_ r: Item) {
        tries += 1
        let right = r.isRight(steps)
        if tries == 1 {
            mastery.record(r.id, setID: set.setID, firstTry: right)
            if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }   // the free round counts from the first answer
            if right { correctCount += 1 }
        }
        hintText = right ? "" : r.hint(steps)
        phase = right ? .right : .wrong
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: set.setID, keys: set.keys).compactMap(set.byID)
        round = BookReagentSet.spread(Array(order.prefix(roundLength)))
        #if DEBUG   // screenshots and tests: -firstItem alr-h puts alr-h first
        if let first = debugFirstItems().lazy.compactMap(set.byID).first {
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

// MARK: Reaction Tiles from a reagent set

extension TilePile {
    /// "2° alcohol + PBr₃" ↔ the book's product drawing. `sameProduct` groups products drawn alike, so they never
    /// share a pile.
    static func bookReactions<Item: BookReagentItem>(id: String, title: String, chapter: String, set: BookReagentSet<Item>,
                                                     sameProduct: [String: String] = [:]) -> TilePile {
        TilePile(id: id, title: title, chapter: chapter, chapterURL: set.chapterURL,
                 pairs: set.items.map { r in
                     let reagents = r.reagents.contains("1)") ? r.reagents
                         : r.reagents.replacingOccurrences(of: "\n(", with: " (").replacingOccurrences(of: "\n", with: ", ")
                     return Pair(key: r.id, a: .text("\(r.startName)\n+ \(reagents)"),
                                 b: .image(r.product, label: r.productName),
                                 answerKey: sameProduct[r.product] ?? r.product,
                                 promptKey: r.id)
                 },
                 maxPairs: 8)
    }
}
