//
//  AlkaneNameView.swift
//  Organic Games
//
//  Organic Games Plus: Name the Alkane (Ch. 6.2), the book's IUPAC rules one step at a time:
//    1. tap the carbons of the base chain (Rule 1: longest, then most substituents),
//    2. tap carbon #1 (Rule 2: lowest numbers; 6.2.3: on a tie, the group first in the alphabet gets the lower number),
//    3. build the name from tiles (Rules 3–6: group names, di-/tri-, alphabetical order; punctuation is automatic).
//  Plus "Fix the name" rounds: a student's name with one mistake; pick what's wrong.
//  Molecules are the answer-key structures of 6.2, 6.3 and 6.5 and the 6.2.3 example, traced from the book's
//  vector drawings (AlkaneNameData.swift); every name was checked against the answer key.
//  Built 2026-12-06 at Dr. Wallace's request.
//

import SwiftUI

// MARK: Model

struct AlkaneMol: Identifiable {
    let id: String
    let source: String
    let name: String
    let parent: String
    let atoms: [(Double, Double)]
    let bonds: [(Int, Int)]
    let chains: [[Int]]          // every right base chain, ordered from carbon #1
    let candidates: [[Int]]      // longest chains with the most substituents (some number worse)
    let groups: [([Int], String)]

    var length: Int { chains[0].count }
    func neighbors(_ a: Int) -> [Int] { bonds.compactMap { $0.0 == a ? $0.1 : $0.1 == a ? $0.0 : nil } }
    /// How many branches come off this chain
    func substituents(_ chain: [Int]) -> Int {
        let s = Set(chain)
        return chain.reduce(0) { $0 + neighbors($1).filter { !s.contains($0) }.count }
    }
    /// The chain's carbon numbers that carry a branch, numbering from chain[0]
    func locants(_ chain: [Int]) -> [Int] {
        let s = Set(chain)
        return chain.enumerated().flatMap { i, a in Array(repeating: i + 1, count: neighbors(a).filter { !s.contains($0) }.count) }
    }
    /// The atoms in order if they form one unbranched chain, else nil
    func asPath(_ sel: Set<Int>) -> [Int]? {
        guard sel.count >= 2 else { return nil }
        let inner = { (a: Int) in self.neighbors(a).filter { sel.contains($0) } }
        let ends = sel.filter { inner($0).count == 1 }
        guard ends.count == 2, sel.allSatisfy({ inner($0).count <= 2 }) else { return nil }
        var path = [ends.min()!], seen: Set<Int> = [path[0]]
        while let n = inner(path.last!).first(where: { !seen.contains($0) }) { path.append(n); seen.insert(n) }
        return path.count == sel.count ? path : nil
    }

    static func byID(_ id: String) -> AlkaneMol? { alkaneMolecules.first { $0.id == id } }
    static let parents = ["", "methane", "ethane", "propane", "butane", "pentane", "hexane", "heptane", "octane", "nonane", "decane", "undecane"]
}

struct AlkaneFix: Identifiable {
    enum Mistake: String, CaseIterable {
        case chain, end, alpha, locant
        var choice: String {
            switch self {
            case .chain: "The base chain isn't the longest"
            case .end: "Numbered from the wrong end"
            case .alpha: "Not in alphabetical order"
            case .locant: "A substituent is missing its number"
            }
        }
        var rule: String {
            switch self {
            case .chain: "Rule 1: find the longest continuous chain of carbon atoms. Watch out, the base chain may not be in a straight line!"
            case .end: "Rule 2: we want the smallest numbers we can get, so begin numbering the chain from the end closest to a substituent."
            case .alpha: "Rule 5: put substituents in alphabetical order, not including the di-, tri-, tetra- prefixes."
            case .locant: "Rule 4: every substituent gets a number. Two methyls on carbon 2 are 2,2-dimethyl, not 2-dimethyl."
            }
        }
    }
    let mol: String
    let mistake: Mistake
    let wrong: String
    var id: String { "fx-\(mol)-\(mistake.rawValue)" }
}

/// A tile in the name being built
enum NameTile: Hashable {
    case num(Int), pre(String), group(String), parent(String)
    var text: String {
        switch self {
        case .num(let n): "\(n)"
        case .pre(let s), .group(let s), .parent(let s): s
        }
    }
    static func render(_ t: [NameTile]) -> String {
        var s = "", prev: NameTile? = nil
        for x in t {
            switch (prev, x) {
            case (.num?, .num): s += ","
            case (.num?, _): s += "-"
            case (.group?, .num): s += "-"
            default: break
            }
            s += x.text; prev = x
        }
        return s
    }
}

enum AlkaneGrade {
    static let mult = ["", "", "di", "tri", "tetra", "penta", "hexa"]
    static func alphaKey(_ s: String) -> String { s.replacingOccurrences(of: "tert-", with: "").replacingOccurrences(of: "sec-", with: "") }

    /// nil = right; otherwise the hint
    static func check(_ tiles: [NameTile], _ m: AlkaneMol) -> String? {
        if tiles.isEmpty { return "Tap the tiles to build the name." }
        // parse: numbers, an optional di/tri…, a group; repeated; the parent last
        var groups: [(locs: [Int], pre: String, name: String)] = []
        var locs: [Int] = [], pre = "", parent: String? = nil
        let shape = "Build it as numbers, then di-, tri- if needed, then the group, and the base chain name last, like 3-ethyl-2,2-dimethylhexane."
        for t in tiles {
            if parent != nil { return shape }
            switch t {
            case .num(let n): if !pre.isEmpty { return shape }; locs.append(n)
            case .pre(let p): if !pre.isEmpty { return shape }; pre = p
            case .group(let g): groups.append((locs, pre, g)); locs = []; pre = ""
            case .parent(let p): if !locs.isEmpty || !pre.isEmpty { return shape }; parent = p
            }
        }
        guard let parent else { return "End the name with the base chain: it has \(m.length) carbons." }
        if !locs.isEmpty || !pre.isEmpty { return shape }
        if parent != m.parent { return "Count the base chain again: it has \(m.length) carbons, so the name ends in \(m.parent)." }
        let names = groups.map(\.name)
        if Set(names).count < names.count {
            return "If there is more than one of the same kind of substituent, put them together with di-, tri-: 2,3-dimethyl, not 2-methyl-3-methyl."
        }
        let want = Dictionary(uniqueKeysWithValues: m.groups.map { ($0.1, $0.0) })
        if Set(names) != Set(want.keys) {
            return "Name every branch off the base chain (Rule 3): one carbon is methyl, two is ethyl, three is propyl, or isopropyl for the “Y”."
        }
        for g in groups {
            let n = want[g.name]!.count
            if g.locs.isEmpty || (g.locs.count < n && g.pre == mult[n]) {
                return "Every substituent gets a number. Two methyl groups on carbon 2 are named 2,2-dimethyl, using “2” twice, not 2-dimethyl."
            }
            if g.pre != mult[min(g.locs.count, 6)] {
                return "Use di-, tri-, etc. to tell how many: di = 2, tri = 3, tetra = 4. One number, no prefix."
            }
            if g.locs.count != n { return "Count the \(g.name) groups again." }
        }
        for g in groups where g.locs.sorted() != want[g.name]! {
            return "The numbers don't match the numbered chain. Read each group's carbon number off the chain."
        }
        if names != names.sorted(by: { alphaKey($0) < alphaKey($1) }) {
            return "Put substituents in alphabetical order, not including the di-, tri-, tetra- prefixes: 3-ethyl-2,2-dimethylhexane, not 2,2-dimethyl-3-ethylhexane."
        }
        return nil
    }
}

// MARK: Board

struct AlkaneBoard: View {
    let mol: AlkaneMol
    var selected: Set<Int> = []
    var chain: [Int]? = nil           // highlighted base chain
    var numbered = false              // show the chain's numbers (chain[0] is #1)
    var tappable = false
    var tap: (Int) -> Void = { _ in }

    private var pad: Double { 0.9 }
    private var w: Double { (mol.atoms.map(\.0).max() ?? 1) + 2 * pad }
    private var h: Double { (mol.atoms.map(\.1).max() ?? 1) + 2 * pad }

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / w
            let ox = 0.0
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in draw(&ctx, k, ox) }
                if tappable {
                    ForEach(mol.atoms.indices, id: \.self) { i in
                        Button { tap(i) } label: {
                            Circle().fill(Color.white.opacity(0.001)).frame(width: 40, height: 40).contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .position(pt(i, k, ox))
                        .accessibilityIdentifier("atom-\(i)")
                        .accessibilityLabel("Carbon bonded to \(mol.neighbors(i).count) carbon\(mol.neighbors(i).count == 1 ? "" : "s")\(selected.contains(i) ? ", in the chain" : "")")
                    }
                }
            }
            .frame(height: h * k)
        }
        .aspectRatio(w / h, contentMode: .fit)
        .frame(maxWidth: w * 52)
    }

    private func pt(_ i: Int, _ k: Double, _ ox: Double) -> CGPoint {
        CGPoint(x: ox + (mol.atoms[i].0 + pad) * k, y: (mol.atoms[i].1 + pad) * k)
    }

    private func draw(_ ctx: inout GraphicsContext, _ k: Double, _ ox: Double) {
        let p = { (i: Int) in pt(i, k, ox) }
        // the base chain, like the book's blue boxes
        if let chain {
            var path = Path(); path.move(to: p(chain[0])); for a in chain.dropFirst() { path.addLine(to: p(a)) }
            ctx.stroke(path, with: .color(Color.blue.opacity(0.22)), style: StrokeStyle(lineWidth: k * 0.42, lineCap: .round, lineJoin: .round))
        } else if selected.count > 1 {
            for (a, b) in mol.bonds where selected.contains(a) && selected.contains(b) {
                var path = Path(); path.move(to: p(a)); path.addLine(to: p(b))
                ctx.stroke(path, with: .color(Color.blue.opacity(0.22)), style: StrokeStyle(lineWidth: k * 0.42, lineCap: .round))
            }
        }
        for (a, b) in mol.bonds {
            var path = Path(); path.move(to: p(a)); path.addLine(to: p(b))
            ctx.stroke(path, with: .color(.black), style: StrokeStyle(lineWidth: max(2.5, k * 0.055), lineCap: .round))
        }
        if tappable {
            for i in mol.atoms.indices {
                let c = p(i), r = selected.contains(i) ? 7.0 : 5.0
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)),
                         with: .color(selected.contains(i) ? Color.blue : Color.orange.opacity(0.45)))
            }
        }
        if numbered, let chain {
            for (n, a) in chain.enumerated() {
                // in the widest open gap between the carbon's bonds
                let angs = mol.neighbors(a).map { b in atan2(mol.atoms[b].1 - mol.atoms[a].1, mol.atoms[b].0 - mol.atoms[a].0) }.sorted()
                var best = -Double.pi / 2
                if angs.count == 1 { best = angs[0] + .pi } else if angs.count > 1 {
                    var gap = -1.0
                    for (i, x) in angs.enumerated() {
                        let y = i + 1 < angs.count ? angs[i + 1] : angs[0] + 2 * .pi
                        if y - x > gap { gap = y - x; best = (x + y) / 2 }
                    }
                }
                let dx = cos(best), dy = sin(best)
                let c = p(a)
                ctx.draw(Text("\(n + 1)").font(.system(size: max(15, k * 0.36), weight: .semibold)).foregroundStyle(Color.blue),
                         at: CGPoint(x: c.x + dx * k * 0.38, y: c.y + dy * k * 0.38))
            }
        }
    }
}

// MARK: Game

struct AlkaneNameView: View {
    static let setID = "name-alkane"
    static var keys: [String] { alkaneMolecules.map(\.id) + alkaneFixes.map(\.id) }
    static let title = "Name the Alkane"
    static let chapterURL = URL(string: "https://organicchemistryguide.com/alkane-nomenclature/")!
    private static let freeKey = "freeRounds.name-alkane"
    private let linkLabel = "Review naming alkanes (6.2) in the free textbook"

    private enum Item: Identifiable {
        case build(AlkaneMol), fix(AlkaneFix, AlkaneMol)
        var id: String { switch self { case .build(let m): m.id; case .fix(let f, _): f.id } }
    }
    private enum Step: Equatable { case chain, number, name, done, picked(AlkaneFix.Mistake) }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.name-alkane") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [Item] = []
    @State private var index = 0
    @State private var step: Step = .chain
    @State private var selected: Set<Int> = []
    @State private var chain: [Int]? = nil
    @State private var numbered = false
    @State private var tiles: [NameTile] = []
    @State private var hint: String?
    @State private var misses = 0
    @State private var shown = false
    @State private var correctCount = 0
    @State private var showPaywall = false

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    private var main: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 12) {
                    if round.isEmpty && locked {
                        PlusLockedCard(title: Self.title, things: "alkanes", chapterLabel: linkLabel,
                                       chapterURL: Self.chapterURL, freeKey: Self.freeKey) { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "alkanes",
                                         isPlus: plus.isPlus, chapterLabel: linkLabel, chapterURL: Self.chapterURL,
                                         next: startRound, paywall: { showPaywall = true }, back: { dismiss() })
                    } else if index < round.count {
                        switch round[index] {
                        case .build(let m): build(m)
                        case .fix(let f, let m): fix(f, m)
                        }
                    }
                }
                .padding()
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .onChange(of: step) { _, new in
                if new == .done || new != .chain { withAnimation { proxy.scrollTo("bottom", anchor: .bottom) } }
            }
            .onChange(of: hint) { _, new in if new != nil { withAnimation { proxy.scrollTo("bottom", anchor: .bottom) } } }
        }
    }

    var body: some View {
        main
        .background(Color(.systemGroupedBackground))
        .navigationTitle(Self.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "alkanes")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
        .sensoryFeedback(.error, trigger: misses) { old, new in new > old }
        .sensoryFeedback(.success, trigger: step) { _, new in Self.isStepWin(new) }
    }

    private static func isStepWin(_ s: Step) -> Bool { s == .number || s == .name || s == .done }

    private var header: some View {
        HStack {
            Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
            Spacer()
            Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                .font(.subheadline.bold()).foregroundStyle(.green)
                .accessibilityLabel("\(correctCount) correct")
        }
    }

    private func card(_ title: String, _ sub: String) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.title3.bold()).multilineTextAlignment(.center)
            Text(sub).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .paperCard()
    }

    // MARK: Build it

    @ViewBuilder private func build(_ m: AlkaneMol) -> some View {
        VStack(spacing: 10) {
            header
            switch step {
            case .chain: card("Step 1: Find the base chain", "Tap every carbon of the longest continuous chain.")
            case .number: card("Step 2: Number it", "Tap the carbon that should be #1.")
            case .name: card("Step 3: Name it", "Tap the tiles in order. Dashes and commas are added for you.")
            default: card("Name the alkane", "")
            }
            AlkaneBoard(mol: m, selected: selected, chain: chain, numbered: numbered,
                        tappable: step == .chain || step == .number, tap: { tapAtom($0, m) })
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .paperCard(highlight: step == .done ? (shown || misses > 0 ? .orange : .green) : nil)

            if let hint {
                result(title: "Not quite", ok: false, lines: [hint])
            }
            switch step {
            case .chain:
                HStack(spacing: 10) {
                    Button { selected = []; hint = nil } label: {
                        Text("Clear").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange).disabled(selected.isEmpty)
                    PlusWideButton(title: "Check chain") { checkChain(m) }
                }
                if hint != nil { showMe { selected = Set(m.chains[0]); chain = m.chains[0]; advance(.number) } }
            case .number:
                if hint != nil { showMe { if let c = chain { let right = m.chains.first { Set($0) == Set(c) } ?? m.chains[0]; chain = right }; numbered = true; advance(.name) } }
            case .name:
                nameBuilder(m)
            case .done:
                result(title: shown ? "Here's the name" : misses == 0 ? "Correct!" : "Named, with \(misses) miss\(misses == 1 ? "" : "es")",
                       ok: !shown && misses == 0, lines: [m.name])
                footer(m.source)
            case .picked: EmptyView()
            }
            Color.clear.frame(height: 1).id("bottom")
        }
    }

    private func showMe(_ action: @escaping () -> Void) -> some View {
        Button { shown = true; action() } label: {
            Text("Show me").font(.subheadline.bold()).frame(maxWidth: .infinity, minHeight: 40)
        }
        .buttonStyle(.bordered).tint(.secondary)
    }

    private func nameBuilder(_ m: AlkaneMol) -> some View {
        let groupsAvailable = ["methyl", "ethyl", "propyl", "isopropyl", "butyl", "tert-butyl"]
        let parents = [m.length - 1, m.length, m.length + 1].filter { $0 >= 3 && $0 < AlkaneMol.parents.count }.map { AlkaneMol.parents[$0] }
        return VStack(spacing: 10) {
            Text(tiles.isEmpty ? "…" : NameTile.render(tiles))
                .font(.title3.bold())
                .lineLimit(2).minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(8)
                .paperCard(highlight: .orange)
                .accessibilityLabel("Your name: \(tiles.isEmpty ? "empty" : NameTile.render(tiles))")
            tileRow((1...max(m.length, 2)).map { NameTile.num($0) }, small: true)
            tileRow(["di", "tri", "tetra"].map { NameTile.pre($0) })
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                ForEach(groupsAvailable, id: \.self) { tileButton(.group($0)) }
            }
            tileRow(parents.map { NameTile.parent($0) })
            HStack(spacing: 10) {
                Button { if !tiles.isEmpty { tiles.removeLast() } } label: {
                    Label("Back", systemImage: "delete.left").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.bordered).tint(.orange).disabled(tiles.isEmpty)
                PlusWideButton(title: "Check name") { checkName(m) }
            }
            if hint != nil { showMe { finish(m.id, right: false); step = .done; hint = nil } }
        }
    }

    private func tileRow(_ t: [NameTile], small: Bool = false) -> some View {
        HStack(spacing: 6) { ForEach(t, id: \.self) { tileButton($0, small: small) } }
    }

    private func tileButton(_ t: NameTile, small: Bool = false) -> some View {
        Button { tiles.append(t); hint = nil } label: {
            Text(t.text).font(small ? .headline : .subheadline.bold()).foregroundStyle(.black)
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 40)
                .paperCard()
        }
        .buttonStyle(.plain)
    }

    private func tapAtom(_ i: Int, _ m: AlkaneMol) {
        switch step {
        case .chain:
            if selected.contains(i) { selected.remove(i) } else { selected.insert(i) }
            hint = nil
        case .number:
            guard let c = chain else { return }
            if i != c.first && i != c.last {
                hint = "Carbon #1 is at one end of the base chain."; misses += 1; return
            }
            let oriented = i == c.first ? c : c.reversed()
            if m.chains.contains(oriented) {
                chain = oriented; numbered = true; advance(.name)
            } else {
                misses += 1
                let mine = m.locants(oriented), other = m.locants(Array(oriented.reversed()))
                if mine.first != other.first {
                    hint = "We want the smallest numbers we can get, so begin numbering the chain from the end closest to a substituent. From here the first substituent is on carbon #\(mine.first ?? 0); from the other end it's on #\(other.first ?? 0)."
                } else if mine != other {
                    hint = "The first substituent gets #\(mine.first ?? 0) from either end, so look at the next ones: number so the next substituent gets the lower number."
                } else {
                    hint = "The numbers tie from either end, so we choose the name with the lower number written first: the group that comes first in the alphabet gets the lower number."
                }
            }
        default: break
        }
    }

    private func checkChain(_ m: AlkaneMol) {
        guard selected.count >= 2 else { hint = "Tap every carbon along the base chain."; return }
        guard let path = m.asPath(selected) else {
            hint = "The base chain is one continuous chain of carbons, end to end, with no branches in it."; misses += 1; return
        }
        if path.count < m.length {
            let ends = m.neighbors(path.first!).count == 1 && m.neighbors(path.last!).count == 1
            hint = ends ? "Longer base chains exist. Watch out, the base chain may not be in a straight line!"
                        : "Keep going: a base chain runs all the way to an end carbon. Longer base chains exist."
            misses += 1; return
        }
        if m.substituents(path) < m.substituents(m.chains[0]) {
            hint = "If two pathways have the same chain length, choose the one that gives the most substituents."; misses += 1; return
        }
        if !m.chains.contains(where: { Set($0) == selected }) {
            hint = "Same length and the same number of substituents, but another chain gives smaller numbers. Try a different path."; misses += 1; return
        }
        chain = path
        advance(.number)
    }

    private func checkName(_ m: AlkaneMol) {
        if let h = AlkaneGrade.check(tiles, m) {
            if !tiles.isEmpty { misses += 1 }
            hint = h
        } else {
            finish(m.id, right: misses == 0 && !shown)
            step = .done; hint = nil
        }
    }

    private func advance(_ s: Step) { hint = nil; withAnimation { step = s } }

    // MARK: Fix the name

    @ViewBuilder private func fix(_ f: AlkaneFix, _ m: AlkaneMol) -> some View {
        VStack(spacing: 10) {
            header
            VStack(spacing: 6) {
                Text("A student named this:").font(.subheadline).foregroundStyle(.secondary)
                Text(f.wrong).font(.title3.bold()).strikethrough(step != .chain, color: .red).multilineTextAlignment(.center)
                Text("What's wrong?").font(.subheadline.bold())
            }
            .frame(maxWidth: .infinity)
            .padding(12)
            .paperCard()
            AlkaneBoard(mol: m, chain: step == .chain ? nil : m.chains[0], numbered: step != .chain)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .paperCard()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Skeletal structure, \(m.atoms.count) carbons")
            VStack(spacing: 8) {
                ForEach(AlkaneFix.Mistake.allCases, id: \.self) { mistakeButton($0, f) }
            }
            if case .picked(let s) = step {
                result(title: s == f.mistake ? "Correct!" : "Not quite", ok: s == f.mistake,
                       lines: [f.mistake.rule, "The right name is \(m.name)."])
                footer(m.source)
            }
            Color.clear.frame(height: 1).id("bottom")
        }
    }

    private func mistakeButton(_ k: AlkaneFix.Mistake, _ f: AlkaneFix) -> some View {
        var color: Color? = nil
        if case .picked(let s) = step { color = k == f.mistake ? .green : k == s ? .red : nil }
        return Button { pick(k, f) } label: {
            Text(k.choice).font(.subheadline.bold()).foregroundStyle(.black)
                .frame(maxWidth: .infinity, minHeight: 46)
                .paperCard(highlight: color)
        }
        .buttonStyle(.plain)
    }

    private func pick(_ k: AlkaneFix.Mistake, _ f: AlkaneFix) {
        guard step == .chain else { return }
        step = .picked(k)
        finish(f.id, right: k == f.mistake)
    }

    // MARK: Shared

    private func footer(_ src: String) -> some View {
        VStack(spacing: 10) {
            Text("Book: \(src)").font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .trailing)
            PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
        }
    }

    private func result(title: String, ok: Bool, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: ok ? "checkmark.circle.fill" : title.hasPrefix("Not") ? "xmark.circle.fill" : "info.circle.fill")
                .font(.headline).foregroundStyle(ok ? .green : title.hasPrefix("Not") ? .red : .orange)
            ForEach(lines, id: \.self) { Text($0).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
    }

    private func finish(_ id: String, right: Bool) {
        if right { correctCount += 1 }
        mastery.record(id, setID: Self.setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }
    }

    private func item(_ id: String) -> Item? {
        if let m = AlkaneMol.byID(id) { return .build(m) }
        if let f = alkaneFixes.first(where: { $0.id == id }), let m = AlkaneMol.byID(f.mol) { return .fix(f, m) }
        return nil
    }

    private func startRound() {
        // six to name step by step and four to fix, in the order the mastery tracker prefers
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys)
        let builds = order.filter { !$0.hasPrefix("fx-") }.prefix(6), fixes = order.filter { $0.hasPrefix("fx-") }.prefix(4)
        round = (Array(builds) + Array(fixes)).compactMap(item).shuffled()
        #if DEBUG   // screenshots and tests: -firstItem 6-2b (or fx-6-2b-end) puts it first
        if let first = debugFirstItems().lazy.compactMap(item).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(10))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        step = .chain
        selected = []
        chain = nil
        numbered = false
        tiles = []
        hint = nil
        misses = 0
        shown = false
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}
