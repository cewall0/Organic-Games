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
//  Built 2026-12-06 at Dr. Wallace's request. Cycloalkanes added 2026-12-07 (6.5: the book's named ring drawings,
//  AlkaneRingData.swift): tap the base ring, tap #1 then #2 when there are two groups, cis-/trans- tiles.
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
    // cycloalkanes (6.5)
    var ring: [Int]? = nil               // the base ring's carbons in order around the ring
    var styles: [Int] = []               // per bond: 0 line, 1 wedge, 2 dash (narrow end at the bond's first atom)
    var labels: [Int: (String, Int)] = [:]   // atoms drawn as text (CH₃, CH₂CH₃), text to the right (1) or left (-1)
    var stereo: String? = nil            // "cis" / "trans" when the drawing has wedges or dashes

    var isRing: Bool { ring != nil }
    /// One group on a ring: the book leaves the number off (isopropylcyclopentane)
    var singleRingGroup: Bool { isRing && groups.count == 1 && groups[0].0.count == 1 }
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

    static var all: [AlkaneMol] { alkaneMolecules + ringMolecules }
    static func byID(_ id: String) -> AlkaneMol? { all.first { $0.id == id } }
    static let parents = ["", "methane", "ethane", "propane", "butane", "pentane", "hexane", "heptane", "octane", "nonane", "decane", "undecane"]
}

struct AlkaneFix: Identifiable {
    enum Mistake: String, CaseIterable {
        case chain, end, alpha, locant, base, ringNumber, stereo
        static let chainChoices: [Mistake] = [.chain, .end, .alpha, .locant]
        static let ringChoices: [Mistake] = [.base, .ringNumber, .stereo, .alpha]
        var choice: String {
            switch self {
            case .base: "The wrong part is the base"
            case .ringNumber: "Numbered the long way around the ring"
            case .stereo: "cis and trans are mixed up"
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
            case .base: "The part with more carbons is the base: a ring bigger than the chain on it, or the bigger of two rings. The smaller part is a branch ending in -yl, like isopropyl or cyclopropyl."
            case .ringNumber: "Carbon #1 gets a substituent. Then go around the ring the short way, toward the next substituent, so the numbers are as small as possible."
            case .stereo: "cis means both groups are on the same face of the ring (both wedges, or both dashes). trans means opposite faces (one wedge and one dash)."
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
    case num(Int), pre(String), group(String), parent(String), stereo(String)
    var text: String {
        switch self {
        case .num(let n): "\(n)"
        case .pre(let s), .group(let s), .parent(let s), .stereo(let s): s
        }
    }
    static func render(_ t: [NameTile]) -> String {
        var s = "", prev: NameTile? = nil
        for x in t {
            switch (prev, x) {
            case (.num?, .num): s += ","
            case (.num?, _): s += "-"
            case (.group?, .num): s += "-"
            case (.stereo?, _): s += "-"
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
        var locs: [Int] = [], pre = "", parent: String? = nil, stereo: String? = nil
        let shape = m.isRing
            ? "Build it as cis- or trans- first (only if there are wedges or dashes), then numbers, di-, tri- if needed, the groups, and the ring name last, like cis-1,2-dimethylcyclohexane."
            : "Build it as numbers, then di-, tri- if needed, then the group, and the base chain name last, like 3-ethyl-2,2-dimethylhexane."
        for (i, t) in tiles.enumerated() {
            if parent != nil { return shape }
            switch t {
            case .stereo(let x): if i != 0 { return shape }; stereo = x
            case .num(let n): if !pre.isEmpty { return shape }; locs.append(n)
            case .pre(let p): if !pre.isEmpty { return shape }; pre = p
            case .group(let g): groups.append((locs, pre, g)); locs = []; pre = ""
            case .parent(let p): if !locs.isEmpty || !pre.isEmpty { return shape }; parent = p
            }
        }
        guard let parent else { return m.isRing ? "End the name with the base ring: cyclo- plus the name for \(m.length) carbons." : "End the name with the base chain: it has \(m.length) carbons." }
        if !locs.isEmpty || !pre.isEmpty { return shape }
        if parent != m.parent {
            return m.isRing ? "Count the base ring again: it has \(m.length) carbons, so the name ends in \(m.parent)."
                            : "Count the base chain again: it has \(m.length) carbons, so the name ends in \(m.parent)."
        }
        if m.isRing {
            if m.stereo == nil && stereo != nil { return "There are no wedges or dashes in this drawing, so leave off cis and trans." }
            if m.stereo != nil, stereo == nil {
                return "The two groups are drawn with wedges or dashes, so the name starts with cis- or trans-. Look at which face each group is on."
            }
            if let want = m.stereo, stereo != want {
                return "cis means both groups are on the same face of the ring (both wedges, or both dashes). trans means opposite faces (one wedge and one dash)."
            }
        }
        let names = groups.map(\.name)
        if Set(names).count < names.count {
            return "If there is more than one of the same kind of substituent, put them together with di-, tri-: 2,3-dimethyl, not 2-methyl-3-methyl."
        }
        let want = Dictionary(uniqueKeysWithValues: m.groups.map { ($0.1, $0.0) })
        if Set(names) != Set(want.keys) {
            return m.isRing
                ? "Name every branch off the base ring: one carbon is methyl, two is ethyl, three is propyl or isopropyl for the “Y”, and a ring branch ends in -yl, like cyclopropyl."
                : "Name every branch off the base chain (Rule 3): one carbon is methyl, two is ethyl, three is propyl, or isopropyl for the “Y”."
        }
        // one group on a ring: no number needed (the book also accepts 1-isopropylcyclopentane)
        if m.singleRingGroup, let g = groups.first, g.pre.isEmpty, g.locs.isEmpty || g.locs == [1] { return nil }
        if m.singleRingGroup { return "With only one group on the ring, it is on carbon #1, so no number is needed: isopropylcyclopentane." }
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
            return m.isRing ? "The numbers don't match the numbered ring. Read each group's carbon number off the ring."
                            : "The numbers don't match the numbered chain. Read each group's carbon number off the chain."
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
    var firstOnly: Int? = nil         // ring numbering in progress: just a "1" on this carbon
    var tappable = false
    var tap: (Int) -> Void = { _ in }

    private var pad: Double { 0.9 }
    /// room for CH₃ / CH₂CH₃ text beside its bond
    private func labelRoom(_ side: Int) -> Double {
        mol.labels.values.filter { $0.1 == side }.map { Double($0.0.count) * 0.21 }.max() ?? 0
    }
    private var padL: Double { pad + labelRoom(-1) }
    private var w: Double { (mol.atoms.map(\.0).max() ?? 1) + padL + pad + labelRoom(1) }
    private var h: Double { (mol.atoms.map(\.1).max() ?? 1) + 2 * pad }

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / w
            let ox = 0.0
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in draw(&ctx, k, ox) }
                if tappable {
                    ForEach(mol.atoms.indices.filter { mol.labels[$0] == nil }, id: \.self) { i in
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
        CGPoint(x: ox + (mol.atoms[i].0 + padL) * k, y: (mol.atoms[i].1 + pad) * k)
    }

    private func draw(_ ctx: inout GraphicsContext, _ k: Double, _ ox: Double) {
        let p = { (i: Int) in pt(i, k, ox) }
        // the base chain, like the book's blue boxes
        if let ring = mol.ring, chain != nil {
            let rs = Set(ring)
            for (a, b) in mol.bonds where rs.contains(a) && rs.contains(b) {
                var path = Path(); path.move(to: p(a)); path.addLine(to: p(b))
                ctx.stroke(path, with: .color(Color.blue.opacity(0.22)), style: StrokeStyle(lineWidth: k * 0.42, lineCap: .round))
            }
        } else if let chain {
            var path = Path(); path.move(to: p(chain[0])); for a in chain.dropFirst() { path.addLine(to: p(a)) }
            ctx.stroke(path, with: .color(Color.blue.opacity(0.22)), style: StrokeStyle(lineWidth: k * 0.42, lineCap: .round, lineJoin: .round))
        } else if selected.count > 1 {
            for (a, b) in mol.bonds where selected.contains(a) && selected.contains(b) {
                var path = Path(); path.move(to: p(a)); path.addLine(to: p(b))
                ctx.stroke(path, with: .color(Color.blue.opacity(0.22)), style: StrokeStyle(lineWidth: k * 0.42, lineCap: .round))
            }
        }
        let lw = max(2.5, k * 0.055)
        for (n, (a, b)) in mol.bonds.enumerated() {
            let style = n < mol.styles.count ? mol.styles[n] : 0
            let pa = p(a), pb = p(b)
            let dx = pb.x - pa.x, dy = pb.y - pa.y, len = max(hypot(dx, dy), 1)
            let nx = -dy / len, ny = dx / len, half = k * 0.11
            switch style {
            case 1:   // wedge: narrow at a, wide at b
                var path = Path()
                path.move(to: pa)
                path.addLine(to: CGPoint(x: pb.x + nx * half, y: pb.y + ny * half))
                path.addLine(to: CGPoint(x: pb.x - nx * half, y: pb.y - ny * half))
                path.closeSubpath()
                ctx.fill(path, with: .color(.black))
            case 2:   // dash: short lines that widen toward b
                let count = 7
                for j in 1...count {
                    let t = Double(j) / Double(count), w = half * t
                    let c = CGPoint(x: pa.x + dx * t, y: pa.y + dy * t)
                    var path = Path()
                    path.move(to: CGPoint(x: c.x + nx * w, y: c.y + ny * w))
                    path.addLine(to: CGPoint(x: c.x - nx * w, y: c.y - ny * w))
                    ctx.stroke(path, with: .color(.black), style: StrokeStyle(lineWidth: max(1.5, lw * 0.6), lineCap: .round))
                }
            default:
                var path = Path(); path.move(to: pa); path.addLine(to: pb)
                ctx.stroke(path, with: .color(.black), style: StrokeStyle(lineWidth: lw, lineCap: .round))
            }
        }
        for (i, lab) in mol.labels {
            let c = p(i)
            let text = ctx.resolve(Text(lab.0).font(.system(size: max(14, k * 0.34))).foregroundStyle(.black))
            ctx.draw(text, at: CGPoint(x: c.x + Double(lab.1) * 3, y: c.y), anchor: lab.1 > 0 ? .leading : .trailing)
        }
        if tappable {
            for i in mol.atoms.indices where mol.labels[i] == nil {
                let c = p(i), r = selected.contains(i) ? 7.0 : 5.0
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)),
                         with: .color(selected.contains(i) ? Color.blue : Color.orange.opacity(0.45)))
            }
        }
        let shown: [Int]? = firstOnly.map { [$0] } ?? (numbered ? chain : nil)
        if let shown {
            for (n, a) in shown.enumerated() {
                // in the widest open gap between the carbon's bonds
                let angs = mol.neighbors(a).map { b in atan2(mol.atoms[b].1 - mol.atoms[a].1, mol.atoms[b].0 - mol.atoms[a].0) }.sorted()
                var best = -Double.pi / 2
                // ring carbons: only gaps that face out of the ring, like the book
                var outward: Double? = nil
                if let ring = mol.ring, ring.contains(a) {
                    let cx = ring.map { mol.atoms[$0].0 }.reduce(0, +) / Double(ring.count)
                    let cy = ring.map { mol.atoms[$0].1 }.reduce(0, +) / Double(ring.count)
                    outward = atan2(mol.atoms[a].1 - cy, mol.atoms[a].0 - cx)
                }
                if angs.count == 1 { best = angs[0] + .pi } else if angs.count > 1 {
                    var gap = -1.0
                    for (i, x) in angs.enumerated() {
                        let y = i + 1 < angs.count ? angs[i + 1] : angs[0] + 2 * .pi
                        let mid = (x + y) / 2
                        if let o = outward, cos(mid - o) <= 0 { continue }
                        if y - x > gap { gap = y - x; best = mid }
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
    static var keys: [String] { AlkaneMol.all.map(\.id) + (alkaneFixes + ringFixes).map(\.id) }
    static let ringKeys = Set(ringMolecules.map(\.id) + ringFixes.map(\.id))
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
    @State private var ringStart: Int? = nil     // ring numbering: carbon #1 tapped, waiting for #2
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
            case .chain where m.isRing: card("Step 1: Find the base ring", "Tap every carbon of the ring the name is built on.")
            case .chain: card("Step 1: Find the base chain", "Tap every carbon of the longest continuous chain.")
            case .number where m.isRing: card("Step 2: Number the ring", ringStart == nil ? "Tap the carbon that should be #1." : "Now tap the carbon that should be #2.")
            case .number: card("Step 2: Number it", "Tap the carbon that should be #1.")
            case .name: card("Step 3: Name it", "Tap the tiles in order. Dashes and commas are added for you.")
            default: card("Name the alkane", "")
            }
            AlkaneBoard(mol: m, selected: selected, chain: chain, numbered: numbered, firstOnly: ringStart,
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
                if hint != nil { showMe { selected = Set(m.chains[0]); chain = m.chains[0]; afterBase(m) } }
            case .number:
                if hint != nil { showMe { if let c = chain { let right = m.chains.first { Set($0) == Set(c) } ?? m.chains[0]; chain = right }; numbered = true; ringStart = nil; advance(.name) } }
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
        let groupsAvailable = m.isRing
            ? ["methyl", "ethyl", "propyl", "isopropyl", "isobutyl", "tert-butyl", "cyclopropyl", "cyclobutyl", "cyclopentyl"]
            : ["methyl", "ethyl", "propyl", "isopropyl", "butyl", "tert-butyl"]
        let parents = [m.length - 1, m.length, m.length + 1].filter { $0 >= 3 && $0 < AlkaneMol.parents.count }
            .map { (m.isRing ? "cyclo" : "") + AlkaneMol.parents[$0] }
        return VStack(spacing: 10) {
            Text(tiles.isEmpty ? "…" : NameTile.render(tiles))
                .font(.title3.bold())
                .lineLimit(2).minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(8)
                .paperCard(highlight: .orange)
                .accessibilityLabel("Your name: \(tiles.isEmpty ? "empty" : NameTile.render(tiles))")
            if m.isRing { tileRow([NameTile.stereo("cis"), .stereo("trans")]) }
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
        case .number where m.isRing:
            ringTap(i, m)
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

    /// Base found: two or more groups on a ring (or any chain) get numbered; one group on a ring needs no number
    private func afterBase(_ m: AlkaneMol) { advance(m.singleRingGroup ? .name : .number) }

    private func checkRing(_ m: AlkaneMol) {
        let rs = Set(m.ring ?? [])
        if selected == rs { chain = m.chains[0]; afterBase(m); return }
        misses += 1
        let inner = { (a: Int) in m.neighbors(a).filter { self.selected.contains($0) }.count }
        if selected.count >= 3, selected.isDisjoint(with: rs), selected.allSatisfy({ inner($0) == 2 }) {
            hint = "Pick the bigger ring: the part with more carbons is the base. The smaller ring is a branch, named with -yl, like cyclopropyl."
        } else if !selected.isSubset(of: rs) && m.asPath(selected) != nil {
            hint = "Here the ring has more carbons than the chain on it, so the ring is the base: cyclo- plus the alkane name."
        } else if selected.isSubset(of: rs) {
            hint = "Keep going: tap every carbon all the way around the ring."
        } else {
            hint = "Tap only the carbons in the base ring, all the way around."
        }
    }

    /// The ring in order, starting at #1 and going toward #2
    private func ringOrder(_ m: AlkaneMol, _ first: Int, _ second: Int) -> [Int] {
        let rs = Set(m.ring ?? [])
        var order = [first, second]
        while order.count < rs.count, let n = m.neighbors(order.last!).first(where: { rs.contains($0) && !order.contains($0) }) { order.append(n) }
        return order
    }

    private func ringTap(_ i: Int, _ m: AlkaneMol) {
        let rs = Set(m.ring ?? [])
        guard let s = ringStart else {
            guard rs.contains(i) else { hint = "Number the carbons of the base ring."; misses += 1; return }
            if !m.chains.contains(where: { $0[0] == i }) {
                misses += 1
                hint = m.neighbors(i).contains(where: { !rs.contains($0) })
                    ? "Both groups could be #1, and the numbers come out the same. When it's a tie, the group first in the alphabet gets #1."
                    : "Carbon #1 always has a substituent on it."
                return
            }
            ringStart = i; hint = nil
            return
        }
        if i == s { ringStart = nil; hint = nil; return }
        guard rs.contains(i), m.neighbors(s).contains(i) else {
            hint = "Carbon #2 is right next to carbon #1, one step around the ring."; misses += 1; return
        }
        let order = ringOrder(m, s, i)
        if m.chains.contains(order) {
            chain = order; numbered = true; ringStart = nil; advance(.name)
        } else {
            misses += 1
            let other = [s] + order.dropFirst().reversed()
            let mine = m.locants(order).map(String.init).joined(separator: ","), theirs = m.locants(other).map(String.init).joined(separator: ",")
            hint = "Go around the ring the short way, toward the next substituent. This way the groups get \(mine); the other way they get \(theirs)."
        }
    }

    private func checkChain(_ m: AlkaneMol) {
        if m.isRing { checkRing(m); return }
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
            AlkaneBoard(mol: m, chain: step == .chain ? nil : m.chains[0], numbered: step != .chain && !m.singleRingGroup)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .paperCard()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Skeletal structure, \(m.atoms.count) carbons")
            VStack(spacing: 8) {
                ForEach(m.isRing ? AlkaneFix.Mistake.ringChoices : AlkaneFix.Mistake.chainChoices, id: \.self) { mistakeButton($0, f) }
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
        if let f = (alkaneFixes + ringFixes).first(where: { $0.id == id }), let m = AlkaneMol.byID(f.mol) { return .fix(f, m) }
        return nil
    }

    private func startRound() {
        // six to name step by step (two of them rings) and four to fix (one a ring), in the order the mastery tracker prefers
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys)
        let ring = { (id: String) in Self.ringKeys.contains(id) }
        let builds = order.filter { !$0.hasPrefix("fx-") && !ring($0) }.prefix(4) + order.filter { !$0.hasPrefix("fx-") && ring($0) }.prefix(2)
        let fixes = order.filter { $0.hasPrefix("fx-") && !ring($0) }.prefix(3) + order.filter { $0.hasPrefix("fx-") && ring($0) }.prefix(1)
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
        ringStart = nil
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
