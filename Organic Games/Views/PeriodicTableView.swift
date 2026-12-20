//
//  PeriodicTableView.swift
//  Organic Games
//
//  Free game: Memorize the Periodic Table (Ch. 1.1, problems 1.1–1.5 and 1.16). The 16 elements Dr. Wallace asks
//  students to know, one mnemonic at a time: "H He", "LiBe BCNOFNe", "Fat Clowns Bring In Attention", "NO PeaS".
//  Each step is done once with the mnemonic showing and once from memory; then all 16 from memory, timed.
//  The table is the book's (Figures 1.3–1.5), with the middle columns narrower on a phone so the spots are big
//  enough to drop on. The book's song is left out on purpose (Disney's).
//  Built 2026-12-20 at Dr. Wallace's request.
//

import SwiftUI
import StoreKit
import WallaceAds

// MARK: Model

enum PeriodicTable {
    struct Cell: Identifiable {
        let symbol: String
        let row: Int    // 0...6
        let col: Int    // 0...17
        var id: String { symbol }
    }

    private static let rows: [[(Int, String)]] = [
        [(0, "H"), (17, "He")],
        [(0, "Li Be"), (12, "B C N O F Ne")],
        [(0, "Na Mg"), (12, "Al Si P S Cl Ar")],
        [(0, "K Ca Sc Ti V Cr Mn Fe Co Ni Cu Zn Ga Ge As Se Br Kr")],
        [(0, "Rb Sr Y Zr Nb Mo Tc Ru Rh Pd Ag Cd In Sn Sb Te I Xe")],
        [(0, "Cs Ba Lu Hf Ta W Re Os Ir Pt Au Hg Tl Pb Bi Po At Rn")],
        [(0, "Fr Ra")],
    ]
    static let cells: [Cell] = rows.enumerated().flatMap { r, runs in
        runs.flatMap { start, text in
            text.split(separator: " ").enumerated().map { Cell(symbol: String($1), row: r, col: start + $0) }
        }
    }
    static func cell(_ s: String) -> Cell { cells.first { $0.symbol == s }! }

    static let names: [String: String] = [
        "H": "hydrogen", "He": "helium", "Li": "lithium", "Be": "beryllium", "B": "boron", "C": "carbon",
        "N": "nitrogen", "O": "oxygen", "F": "fluorine", "Ne": "neon", "P": "phosphorus", "S": "sulfur",
        "Cl": "chlorine", "Br": "bromine", "I": "iodine", "At": "astatine",
    ]
    /// Every element the game asks for
    static let all = ["H", "He", "Li", "Be", "B", "C", "N", "O", "F", "Ne", "P", "S", "Cl", "Br", "I", "At"]
}

struct TableStep: Identifiable {
    let id: Int
    let mnemonic: String
    let place: String           // what part of the table, for the menu
    let explain: String         // the book's explanation, with the mnemonic showing
    let symbols: [String]
    var decoys: [String] = []   // extra tiles in the from-memory pass

    static let all: [TableStep] = [
        TableStep(id: 0, mnemonic: "H He", place: "The top corners",
                  explain: "It's so easy, it makes you want to laugh, “Ha ha.” But instead we say “H He.” H is the top left corner and He is the top right.",
                  symbols: ["H", "He"]),
        TableStep(id: 1, mnemonic: "LiBe BCNOFNe", place: "The second row",
                  explain: "Squeeze the second row together and say it: Lih-bee Bik-noff-nee. LiBe is on the left side and BCNOFNe is on the right. Say it out loud five times.",
                  symbols: ["Li", "Be", "B", "C", "N", "O", "F", "Ne"]),
        TableStep(id: 2, mnemonic: "Fat Clowns Bring In Attention", place: "The halogens",
                  explain: "The halogens, from top to bottom: F, Cl, Br, I, At. Notice that Br is bromine, not B. B is the symbol for boron.",
                  symbols: ["F", "Cl", "Br", "I", "At"], decoys: ["B"]),
        TableStep(id: 3, mnemonic: "NO PeaS", place: "Phosphorus and sulfur",
                  explain: "N and O are above P and S.",
                  symbols: ["N", "O", "P", "S"]),
    ]

    private static let confusable: [Set<String>] = [["B", "Br"], ["B", "Be"], ["C", "Cl"], ["N", "Ne"], ["H", "He"]]

    /// Why a tile doesn't go where it was dropped: look-alike symbols first, then the mnemonic
    static func hint(_ s: String, droppedOn spot: String, step: TableStep?) -> String {
        let names = PeriodicTable.names
        if let step, step.decoys.contains(s) {
            return "\(s) is \(names[s]!), so it isn't a halogen. Br is bromine."
        }
        var out = ""
        if confusable.contains([s, spot]) { out = "\(s) is \(names[s]!). \(spot) is \(names[spot]!). " }
        return out + rule(s, halogens: step?.id == 2, peas: step?.id == 3)
    }

    private static func rule(_ s: String, halogens: Bool, peas: Bool) -> String {
        let clowns = "“Fat Clowns Bring In Attention”: "
        switch s {
        case "H": return "“H He”: H is the top left corner."
        case "He": return "“H He”: He is the top right corner."
        case "F" where halogens: return clowns + "F is Fat, at the top."
        case "Cl": return clowns + "Cl is Clowns, second from the top."
        case "Br": return clowns + "Br is Bring, third from the top."
        case "I": return clowns + "I is In, fourth from the top."
        case "At": return clowns + "At is Attention, at the bottom."
        case "N" where peas: return "“NO PeaS”: N and O are side by side, above P and S."
        case "O" where peas: return "“NO PeaS”: O is right after N, above S."
        case "P": return "“NO PeaS”: P is under N."
        case "S": return "“NO PeaS”: S is under O."
        case "Li": return "“LiBe BCNOFNe”: Li starts the second row, on the left."
        case "B": return "“LiBe BCNOFNe”: B starts the right side of the second row."
        default:
            let row = all[1].symbols
            guard let i = row.firstIndex(of: s), i > 0 else { return "" }
            return "“LiBe BCNOFNe”: \(s) comes right after \(row[i - 1])."
        }
    }
}

// MARK: Table

/// Cell sizes for a given width: on a phone the 10 middle columns give up room to the 8 the game uses
struct TableLayout {
    let width: CGFloat
    private var main: CGFloat { width >= 560 ? width / 18 : width * 0.0775 }
    private var mid: CGFloat { (width - 8 * main) / 10 }
    var rowHeight: CGFloat { min(46, max(34, main * 1.25)) }
    var height: CGFloat { rowHeight * 7 }

    func rect(_ c: PeriodicTable.Cell) -> CGRect {
        let x = c.col < 2 ? CGFloat(c.col) * main
              : c.col < 12 ? 2 * main + CGFloat(c.col - 2) * mid
              : 2 * main + 10 * mid + CGFloat(c.col - 12) * main
        return CGRect(x: x, y: CGFloat(c.row) * rowHeight, width: c.col < 2 || c.col >= 12 ? main : mid, height: rowHeight)
    }
    func isMiddle(_ c: PeriodicTable.Cell) -> Bool { c.col >= 2 && c.col < 12 }

    /// The open spot nearest a point, if it's close enough to mean it
    func spot(near p: CGPoint, among open: [String]) -> String? {
        open.map { s -> (String, CGFloat) in
            let r = rect(PeriodicTable.cell(s))
            return (s, hypot(max(r.minX - p.x, 0, p.x - r.maxX), max(r.minY - p.y, 0, p.y - r.maxY)))
        }
        .filter { $0.1 < 26 }
        .min { $0.1 < $1.1 }?.0
    }
}

private let bookBlue = Color(red: 0.78, green: 0.98, blue: 1.0)   // the book's shading

private struct TableBoard: View {
    let layout: TableLayout
    let open: [String]          // spots still empty
    let placed: Set<String>     // filled in by the student, shaded like the book
    var target: String? = nil   // the spot under the tile being dragged
    var missed: String? = nil   // the spot a wrong tile was just dropped on
    let canTap: Bool
    let tap: (String) -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(PeriodicTable.cells) { c in
                let r = layout.rect(c)
                cell(c)
                    .frame(width: r.width, height: r.height)
                    .offset(x: r.minX, y: r.minY)
            }
        }
        .frame(width: layout.width, height: layout.height, alignment: .topLeading)
    }

    @ViewBuilder private func cell(_ c: PeriodicTable.Cell) -> some View {
        if open.contains(c.symbol) {
            let hot = target == c.symbol, bad = missed == c.symbol
            Rectangle()
                .fill(bad ? Color.red.opacity(0.3) : hot ? Color.orange.opacity(0.65) : Color.orange.opacity(0.16))
                .overlay(Rectangle().stroke(bad ? .red : .orange, lineWidth: hot || bad ? 2.5 : 1.5))
                .contentShape(Rectangle())
                .onTapGesture { tap(c.symbol) }
                .accessibilityElement()
                .accessibilityLabel("Empty spot, row \(c.row + 1), column \(c.col + 1)")
                .accessibilityIdentifier("spot-\(c.symbol)")
                .accessibilityAddTraits(.isButton)
                .accessibilityHint(canTap ? "Places the selected element here" : "Select an element first")
                .accessibilityAction { tap(c.symbol) }
                .zIndex(hot || bad ? 2 : 1)
        } else {
            let known = PeriodicTable.names[c.symbol] != nil, mine = placed.contains(c.symbol)
            Text(c.symbol)
                .font(.system(size: layout.isMiddle(c) ? min(13, layout.rect(c).width * 0.56) : min(17, layout.rect(c).width * 0.52),
                              weight: known ? .bold : .regular))
                .lineLimit(1).fixedSize()
                .foregroundStyle(known ? Color.black : Color(white: 0.5))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(mine ? bookBlue : .white)
                .overlay(Rectangle().stroke(Color(white: known ? 0.35 : 0.75), lineWidth: 0.75))
                .accessibilityHidden(!known)
                .accessibilityLabel(PeriodicTable.names[c.symbol] ?? c.symbol)
        }
    }
}

private struct ElementTile: View {
    let symbol: String
    var selected = false
    var body: some View {
        Text(symbol)
            .font(.system(size: 20, weight: .bold)).foregroundStyle(.black)
            .frame(width: 46, height: 46)
            .background(RoundedRectangle(cornerRadius: 8).fill(selected ? Color(red: 1, green: 0.85, blue: 0.65) : bookBlue))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(selected ? Color.orange : Color(white: 0.35), lineWidth: selected ? 3 : 1))
    }
}

// MARK: Game

struct PeriodicTableView: View {
    static let title = "Memorize the Periodic Table"
    static let chapterURL = URL(string: "https://organicchemistryguide.com/memorizing-periodic-table/")!
    static let missPenalty = 5

    private enum Screen: Equatable {
        case menu
        case learn(Int)     // mnemonic showing
        case recall(Int)    // same spots, from memory
        case timed          // all 16
    }
    private enum Note: Equatable { case right(String), wrong(String) }

    var tryPlus: (GameType) -> Void = { _ in }

    @Environment(\.requestReview) private var requestReview
    @AppStorage("periodicTable.steps") private var stepsDone = 0        // one bit per mnemonic
    @AppStorage("periodicTable.best") private var best = 0              // seconds, 0 = none yet
    @AppStorage("completedGames") private var completedGames = 0

    @State private var screen: Screen = .menu
    @State private var tray: [String] = []
    @State private var open: [String] = []
    @State private var placed: Set<String> = []
    @State private var selected: String?
    @State private var dragging: String?
    @State private var finger: CGPoint = .zero
    @State private var missedSpot: String?
    @State private var missesBy: [String: Int] = [:]
    @State private var misses = 0
    @State private var note: Note?
    @State private var started = Date()
    @State private var finalTime = 0
    @State private var newBest = false
    @State private var askedForReview = false
    @State private var tableOrigin: CGPoint = .zero
    @State private var width: CGFloat = 360

    private var done: Bool { screen != .menu && open.isEmpty }
    private var step: TableStep? {
        switch screen {
        case .learn(let i), .recall(let i): TableStep.all[i]
        default: nil
        }
    }
    private var layout: TableLayout { TableLayout(width: width) }
    /// The dragged tile rides above the finger so the spot isn't covered
    private var tilePoint: CGPoint { CGPoint(x: finger.x, y: finger.y - 44) }
    private var target: String? {
        guard dragging != nil else { return nil }
        return layout.spot(near: CGPoint(x: tilePoint.x - tableOrigin.x, y: tilePoint.y - tableOrigin.y), among: open)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 12) {
                    if screen == .menu { menu } else { board }
                }
                .padding(.horizontal, 10).padding(.vertical, 12)
                .frame(maxWidth: 780)
                .frame(maxWidth: .infinity)
                .coordinateSpace(name: "game")
                .overlay(alignment: .topLeading) {
                    if let s = dragging {
                        ElementTile(symbol: s, selected: true)
                            .shadow(radius: 5)
                            .position(tilePoint)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
            }
            .scrollDisabled(dragging != nil)
            if !PlusStore.shared.isPlus { BannerAdView() }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(Self.title)
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: target) { _, new in new != nil }
        .sensoryFeedback(.success, trigger: placed.count) { old, new in new > old }
        .sensoryFeedback(.error, trigger: misses) { old, new in new > old }
    }

    // MARK: Menu

    private var menu: some View {
        VStack(spacing: 12) {
            Text("You don't need to memorize the whole table, just the 16 elements you'll see most in organic chemistry. Four mnemonics get you there.")
                .font(.subheadline).frame(maxWidth: .infinity, alignment: .leading)
            ForEach(TableStep.all) { s in
                let finished = stepsDone & (1 << s.id) != 0
                Button { begin(.learn(s.id)) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: finished ? "checkmark.circle.fill" : "\(s.id + 1).circle")
                            .font(.title2).foregroundStyle(finished ? .green : .teal)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(s.mnemonic).font(.headline).foregroundStyle(.primary).multilineTextAlignment(.leading)
                            Text(s.place).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
                }
                .buttonStyle(.plain)
                .accessibilityValue(finished ? "done" : "")
            }
            Button { begin(.timed) } label: {
                VStack(spacing: 2) {
                    Label("All 16 from memory", systemImage: "stopwatch").font(.headline)
                    Text(best > 0 ? "Best time \(clock(best))" : "Timed, with no mnemonics showing").font(.caption)
                }
                .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.borderedProminent).tint(.orange)
            Link("Read 1.1 in the free textbook", destination: Self.chapterURL).font(.subheadline)
        }
    }

    // MARK: Board

    private var board: some View {
        VStack(spacing: 12) {
            heading
            TableBoard(layout: layout, open: open, placed: placed, target: target, missed: missedSpot,
                       canTap: selected != nil, tap: tapSpot)
                .onGeometryChange(for: CGPoint.self) { $0.frame(in: .named("game")).origin } action: { tableOrigin = $0 }
                .frame(maxWidth: .infinity)
                .paperCard(highlight: done ? .green : nil)
                .background(GeometryReader { g in
                    Color.clear.onChange(of: g.size.width, initial: true) { _, w in if w > 100 { width = w - 16 } }
                })
            if done { finished } else {
                noteLine
                trayView
            }
        }
    }

    private var heading: some View {
        VStack(spacing: 6) {
            switch screen {
            case .learn(let i):
                let s = TableStep.all[i]
                Text("“\(s.mnemonic)”").font(.title2.bold()).multilineTextAlignment(.center)
                Text(s.explain).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            case .recall(let i):
                Text(done ? "“\(TableStep.all[i].mnemonic)”" : "Now from memory").font(.title2.bold()).multilineTextAlignment(.center)
                if !done { Text("Say the mnemonic as you fill in the spots.").font(.subheadline).foregroundStyle(.secondary) }
            case .timed:
                HStack {
                    Text("All 16 from memory").font(.headline)
                    Spacer()
                    if done {
                        Text(clock(finalTime)).font(.title3.bold().monospacedDigit())
                    } else {
                        TimelineView(.periodic(from: started, by: 1)) { t in
                            Text(clock(elapsed(at: t.date))).font(.title3.bold().monospacedDigit())
                        }
                    }
                }
                Text("Each miss adds \(Self.missPenalty) seconds.").font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            case .menu: EmptyView()
            }
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
    }

    private var noteLine: some View {
        Group {
            switch note {
            case .right(let t): Label(t, systemImage: "checkmark.circle.fill").foregroundStyle(.green)
            case .wrong(let t): Label(t, systemImage: "xmark.circle.fill").foregroundStyle(.red)
            case nil: Text("Drag each element to its spot, or tap it and then tap the spot.").foregroundStyle(.secondary)
            }
        }
        .font(.subheadline)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
        .accessibilityIdentifier("note")
    }

    private var trayView: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 46, maximum: 46), spacing: 8)], spacing: 8) {
            ForEach(tray, id: \.self) { s in
                ElementTile(symbol: s, selected: selected == s)
                    .opacity(dragging == s ? 0.25 : 1)
                    .gesture(DragGesture(minimumDistance: 6, coordinateSpace: .named("game"))
                        .onChanged { v in
                            if dragging == nil { dragging = s; selected = nil; missedSpot = nil }
                            if dragging == s { finger = v.location }
                        }
                        .onEnded { _ in
                            let spot = target
                            if dragging == s { dragging = nil }
                            if let spot { place(s, on: spot) }
                        })
                    .onTapGesture { selected = selected == s ? nil : s }
                    .accessibilityElement()
                    .accessibilityLabel("\(s), \(PeriodicTable.names[s]!)")
                    .accessibilityIdentifier("tile-\(s)")
                    .accessibilityAddTraits(selected == s ? [.isButton, .isSelected] : .isButton)
                    .accessibilityAction { selected = selected == s ? nil : s }
            }
        }
    }

    @ViewBuilder private var finished: some View {
        switch screen {
        case .learn(let i):
            result("That's it!", "Now hide the mnemonic and fill in the same spots from memory.")
            PlusWideButton(title: "From memory") { begin(.recall(i)) }
        case .recall(let i):
            result(misses == 0 ? "No misses!" : "All filled in", misses == 0 ? "You know “\(TableStep.all[i].mnemonic)”."
                   : "\(misses) miss\(misses == 1 ? "" : "es"). Say “\(TableStep.all[i].mnemonic)” out loud and try it again, or go on.")
            if i + 1 < TableStep.all.count {
                PlusWideButton(title: "Next mnemonic") { begin(.learn(i + 1)) }
            } else {
                PlusWideButton(title: "All 16 from memory") { begin(.timed) }
            }
            HStack(spacing: 24) {
                Button("Do it again") { begin(.recall(i)) }
                Button("All mnemonics") { screen = .menu }
            }
            .font(.subheadline)
        case .timed:
            result(newBest ? "New best time: \(clock(finalTime))" : "Your time: \(clock(finalTime))",
                   (misses == 0 ? "All 16 with no misses!" : "\(misses) miss\(misses == 1 ? "" : "es") added \(misses * Self.missPenalty) seconds.")
                   + (newBest ? "" : " Best: \(clock(best))."))
            PlusWideButton(title: "Play again") {
                // natural break: an interstitial (if ready), unless we just asked for a rating or they have Plus
                if askedForReview || PlusStore.shared.isPlus { begin(.timed) }
                else { Interstitials.shared.showIfReady(onFinish: { begin(.timed) }) }
            }
            PlusCrossSell(from: .periodicTable, open: tryPlus)
            Button("Practice the mnemonics") { screen = .menu }.font(.subheadline)
        case .menu: EmptyView()
        }
    }

    private func result(_ title: String, _ line: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: "checkmark.circle.fill").font(.headline).foregroundStyle(.green)
            Text(line).font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
    }

    private func clock(_ s: Int) -> String { String(format: "%d:%02d", s / 60, s % 60) }
    private func elapsed(at now: Date) -> Int { max(0, Int(now.timeIntervalSince(started))) + misses * Self.missPenalty }

    // MARK: Flow

    private func begin(_ s: Screen) {
        screen = s
        placed = []; missesBy = [:]; misses = 0
        selected = nil; dragging = nil; missedSpot = nil; note = nil
        askedForReview = false; newBest = false
        switch s {
        case .learn(let i):
            open = TableStep.all[i].symbols
            tray = open     // in the mnemonic's order the first time
        case .recall(let i):
            open = TableStep.all[i].symbols
            tray = (open + TableStep.all[i].decoys).shuffled()
        case .timed:
            open = PeriodicTable.all
            tray = open.shuffled()
            started = Date()
        case .menu:
            open = []; tray = []
        }
    }

    private func tapSpot(_ spot: String) {
        guard let s = selected else { return }
        selected = nil
        place(s, on: spot)
    }

    private func place(_ s: String, on spot: String) {
        guard open.contains(spot), tray.contains(s) else { return }
        if s == spot {
            open.removeAll { $0 == s }
            tray.removeAll { $0 == s }
            placed.insert(s)
            missedSpot = nil
            note = .right("\(s) is \(PeriodicTable.names[s]!).")
            if open.isEmpty { finish() }
        } else {
            misses += 1
            missesBy[s, default: 0] += 1
            missedSpot = spot
            // the timed round is strictly from memory, so the mnemonic only comes back on a second miss
            note = .wrong(screen == .timed && missesBy[s]! < 2 ? "\(s) doesn't go there. Try again."
                                                               : TableStep.hint(s, droppedOn: spot, step: step))
        }
        if case .wrong(let t) = note { AccessibilityNotification.Announcement(t).post() }
        else if case .right(let t) = note { AccessibilityNotification.Announcement("Right. \(t)").post() }
    }

    private func finish() {
        switch screen {
        case .recall(let i):
            stepsDone |= 1 << i
        case .timed:
            finalTime = elapsed(at: Date())
            newBest = best == 0 || finalTime < best
            if newBest { best = finalTime }
            // a finished free game: ask for a rating after the 3rd, then every 10th (iOS limits how often it shows)
            completedGames += 1
            if completedGames == 3 || completedGames % 10 == 0 {
                askedForReview = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { requestReview() }
            }
        default: break
        }
    }
}
