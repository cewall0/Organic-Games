//
//  ChairDrawView.swift
//  Organic Games
//
//  Organic Games Plus: Draw the Chair (Ch. 6.6, problems 6.19–6.21). The book's bare chair; the student drags out
//  from each carbon to draw its bonds: the six axial bonds, then the six equatorial bonds, then all twelve, and the
//  same three again on the flipped chair. A drawn bond snaps to the nearest direction a pencil uses on a chair
//  (straight up or down, or parallel to one of the three ring-bond directions), so the book's "wrong way" bonds can
//  be drawn and are caught. Hints use the book's rules (Figures 6.18–6.19); when an equatorial bond is slanted the
//  wrong way, the book's "M" and "W" zigzag is drawn over the chair in orange.
//  Built 2026-12-06 at Dr. Wallace's request.
//

import SwiftUI

// MARK: Model

struct PenBond: Hashable {
    let carbon: Int
    let dir: Int        // index into ChairPen.directions
}

enum ChairPen {
    /// The directions a pencil uses on a chair: straight up, straight down, both ways along each of the
    /// three ring-bond directions (every equatorial bond is parallel to one of them), and the steep wrong slant
    static func directions(mirrored: Bool) -> [CGPoint] {
        var out = [CGPoint(x: 0, y: -1), CGPoint(x: 0, y: 1)]
        for e in 0..<3 {
            let a = ChairLayout.vertex(e, mirrored: mirrored), b = ChairLayout.vertex(e + 1, mirrored: mirrored)
            let l = hypot(b.x - a.x, b.y - a.y), d = CGPoint(x: (b.x - a.x) / l, y: (b.y - a.y) / l)
            out += [d, CGPoint(x: -d.x, y: -d.y)]
        }
        // the steep slant the other way (the book's "Down right … the wrong way"), never right, so a student who
        // leans a bond the wrong way gets a wrong slant instead of being snapped to straight down
        let s = out[2]
        out += [CGPoint(x: -s.x, y: s.y), CGPoint(x: s.x, y: -s.y)]
        return out
    }
    static func snap(_ d: CGPoint, mirrored: Bool) -> Int {
        let dirs = directions(mirrored: mirrored)
        return dirs.indices.max { dirs[$0].x * d.x + dirs[$0].y * d.y < dirs[$1].x * d.x + dirs[$1].y * d.y }!
    }
    static func index(_ s: ChairSite, mirrored: Bool) -> Int { snap(ChairLayout.dir(s, mirrored: mirrored), mirrored: mirrored) }
    static func isVertical(_ i: Int) -> Bool { i < 2 }

    /// Where a carbon sits on the screen ("upper left"), left and right swapped on the mirror-drawn chair
    static func place(_ k: Int, mirrored: Bool) -> String {
        let p = ChairGeo.place[k]
        guard mirrored else { return p }
        return p.replacingOccurrences(of: "left", with: "#").replacingOccurrences(of: "right", with: "left").replacingOccurrences(of: "#", with: "right")
    }

    /// Plain words for a direction, for VoiceOver ("steeply up and to the right")
    static func words(_ d: CGPoint) -> String {
        if abs(d.x) < 0.05 { return d.y < 0 ? "straight up" : "straight down" }
        let v = d.y < 0 ? "up" : "down", h = d.x > 0 ? "right" : "left"
        return abs(d.y) > abs(d.x) ? "steeply \(v) and to the \(h)" : "out to the \(h), slightly \(v)"
    }

    /// The book's "M" and "W" (Figure 6.19): a middle carbon's equatorial bond, the next two ring bonds and the
    /// equatorial bond two carbons over make a zigzag. Carbons 2 and 4 share one, 5 and 1 the other.
    static func zigzag(for k: Int) -> Int? {
        switch k {
        case 2, 4: 2
        case 5, 1: 5
        default: nil
        }
    }
}

struct DrawTask: Identifiable {
    enum Kind { case axial, equatorial, both }
    let id: String
    let kind: Kind
    let mirrored: Bool
    let source: String

    var title: String {
        switch kind {
        case .axial: "Draw the six axial bonds"
        case .equatorial: "Draw the six equatorial bonds"
        case .both: "Draw all 12 axial and equatorial bonds"
        }
    }
    var perCarbon: Int { kind == .both ? 2 : 1 }
    var sites: [ChairSite] {
        (0..<6).flatMap { k -> [ChairSite] in
            switch kind {
            case .axial: [ChairSite(carbon: k, axial: true)]
            case .equatorial: [ChairSite(carbon: k, axial: false)]
            case .both: [ChairSite(carbon: k, axial: true), ChairSite(carbon: k, axial: false)]
            }
        }
    }
    var answer: [PenBond] { sites.map { PenBond(carbon: $0.carbon, dir: ChairPen.index($0, mirrored: mirrored)) } }

    enum Issue: Equatable {
        case empty
        case axialWrongWay(Int)     // vertical, but the wrong way for this carbon
        case notVertical(Int)       // an axial-only drawing with a slanted bond
        case axialNotEq(Int)        // an equatorial-only drawing with a vertical bond
        case eqWrongSide(Int)       // equatorial pointing up on an up carbon (or down on a down carbon)
        case eqSlant(Int)           // right side, wrong slant: the M and W
        case missing([Int])
    }
    struct Grade {
        var wrong: Set<PenBond> = []
        var missing: [Int] = []
        var issue: Issue? = nil
        var right: Bool { issue == nil }
    }

    private func rank(_ i: Issue) -> Int {
        switch i {
        case .empty: 0
        case .axialWrongWay: 1
        case .notVertical: 2
        case .axialNotEq: 3
        case .eqWrongSide: 4
        case .eqSlant: 5
        case .missing: 6
        }
    }

    func grade(_ bonds: [PenBond]) -> Grade {
        var g = Grade()
        if bonds.isEmpty { g.issue = .empty; return g }
        let dirs = ChairPen.directions(mirrored: mirrored)
        var issues: [Issue] = []
        for b in bonds {
            let ax = ChairPen.index(ChairSite(carbon: b.carbon, axial: true), mirrored: mirrored)
            let eq = ChairPen.index(ChairSite(carbon: b.carbon, axial: false), mirrored: mirrored)
            let wanted = kind == .axial ? [ax] : kind == .equatorial ? [eq] : [ax, eq]
            if wanted.contains(b.dir) { continue }
            g.wrong.insert(b)
            if ChairPen.isVertical(b.dir) {
                issues.append(kind == .equatorial ? .axialNotEq(b.carbon) : .axialWrongWay(b.carbon))
            } else if kind == .axial {
                issues.append(.notVertical(b.carbon))
            } else if (dirs[b.dir].y > 0) != (dirs[eq].y > 0) {
                issues.append(.eqWrongSide(b.carbon))
            } else {
                issues.append(.eqSlant(b.carbon))
            }
        }
        for s in sites where !bonds.contains(PenBond(carbon: s.carbon, dir: ChairPen.index(s, mirrored: mirrored))) {
            if !g.missing.contains(s.carbon) && !g.wrong.contains(where: { $0.carbon == s.carbon }) { g.missing.append(s.carbon) }
        }
        if !g.missing.isEmpty { issues.append(.missing(g.missing)) }
        // a carbon missing a bond is circled even when the hint is about a wrong bond elsewhere
        g.issue = issues.min { rank($0) < rank($1) }
        return g
    }

    func hint(_ i: Issue) -> String {
        let at = { (k: Int) in "the carbon at the \(ChairPen.place(k, mirrored: mirrored))" }
        switch i {
        case .empty:
            return "Drag out from a carbon to draw a bond."
        case .axialWrongWay(let k):
            let up = ChairGeo.isUpCarbon(k)
            return "Axial bonds point straight up on up carbons and straight down on down carbons. \(at(k).prefix(1).uppercased() + at(k).dropFirst()) is \(up ? "an up" : "a down") carbon, so its axial bond goes straight \(up ? "up" : "down")."
        case .notVertical:
            return "Axial bonds point straight up or straight down, much like the axis of the earth goes through the poles."
        case .axialNotEq:
            return "Straight up or down is axial. Equatorial bonds point more towards the side, much like the equator of the earth."
        case .eqWrongSide(let k):
            let up = ChairGeo.isUpCarbon(k)
            return "For every up carbon, an equatorial bond is drawn down, and for every down carbon, an equatorial bond is drawn up. \(at(k).prefix(1).uppercased() + at(k).dropFirst()) is \(up ? "an up" : "a down") carbon."
        case .eqSlant(let k):
            if ChairPen.zigzag(for: k) != nil {
                let up = ChairGeo.isUpCarbon(k), v = up ? "down" : "up"
                return "\(v.capitalized) left or \(v) right? Look for the “M” and “W” (in orange): the equatorial bond makes a zigzag with the ring, parallel to the ring bonds one carbon over."
            }
            return "Equatorial bonds are parallel to the ring bonds one carbon over (in orange)."
        case .missing(let ks):
            let what = kind == .axial ? "an axial bond" : kind == .equatorial ? "an equatorial bond" : "its axial and equatorial bonds"
            return ks.count == 1 ? "\(at(ks[0]).prefix(1).uppercased() + at(ks[0]).dropFirst()) still needs \(what) (circled in red)."
                                 : "Every carbon needs \(what). The circled carbons are still missing one."
        }
    }

    var rule: String {
        switch kind {
        case .axial: "Axial bonds point straight up on up carbons and straight down on down carbons."
        case .equatorial: "Equatorial bonds point down on up carbons and up on down carbons, parallel to the ring bonds one carbon over: the “M” and “W”."
        case .both: "Each carbon has one axial bond (straight up or down) and one equatorial bond pointing the other way, out to the side."
        }
    }

    static let all: [DrawTask] = [
        DrawTask(id: "ax", kind: .axial, mirrored: false, source: "6.19"),
        DrawTask(id: "eq", kind: .equatorial, mirrored: false, source: "6.20"),
        DrawTask(id: "both", kind: .both, mirrored: false, source: "6.21"),
        DrawTask(id: "ax-f", kind: .axial, mirrored: true, source: "6.19, flipped chair"),
        DrawTask(id: "eq-f", kind: .equatorial, mirrored: true, source: "6.20, flipped chair"),
        DrawTask(id: "both-f", kind: .both, mirrored: true, source: "6.21, flipped chair"),
    ]
}

// MARK: Board

struct PenBoard: View {
    let mirrored: Bool
    let bonds: [PenBond]
    var wrong: Set<PenBond> = []
    var missing: [Int] = []
    var overlay: Int? = nil          // the carbon whose equatorial slant is being explained
    var bondColor: Color = .black
    var editable = true
    var add: (PenBond) -> Void = { _ in }
    var remove: (PenBond) -> Void = { _ in }

    @State private var from: Int?
    @State private var finger: CGPoint?

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / ChairLayout.size.width
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in
                    ctx.scaleBy(x: k, y: k)
                    draw(&ctx)
                }
                ForEach(0..<6, id: \.self) { c in
                    let p = ChairLayout.vertex(c, mirrored: mirrored)
                    carbonElement(c)
                        .position(x: p.x * k, y: p.y * k)
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { v in
                    guard editable else { return }
                    let p = CGPoint(x: v.location.x / k, y: v.location.y / k)
                    if from == nil && finger == nil {
                        let s = CGPoint(x: v.startLocation.x / k, y: v.startLocation.y / k)
                        from = (0..<6).map { ($0, dist(ChairLayout.vertex($0, mirrored: mirrored), s)) }
                            .filter { $0.1 < 36 }.min { $0.1 < $1.1 }?.0
                    }
                    finger = p
                }
                .onEnded { v in
                    defer { from = nil; finger = nil }
                    guard editable else { return }
                    let moved = hypot(v.translation.width, v.translation.height) / k
                    if moved < 10 {
                        // a tap erases the bond nearest the finger
                        let p = CGPoint(x: v.location.x / k, y: v.location.y / k)
                        if let b = bonds.map({ ($0, dist(mid($0), p)) }).filter({ $0.1 < 28 }).min(by: { $0.1 < $1.1 })?.0 { remove(b) }
                    } else if let c = from, moved >= 18 {
                        let p = CGPoint(x: v.location.x / k, y: v.location.y / k), o = ChairLayout.vertex(c, mirrored: mirrored)
                        add(PenBond(carbon: c, dir: ChairPen.snap(CGPoint(x: p.x - o.x, y: p.y - o.y), mirrored: mirrored)))
                    }
                })
        }
        .aspectRatio(ChairLayout.size.width / ChairLayout.size.height, contentMode: .fit)
        .accessibilityElement(children: .contain)
    }

    /// An invisible handle on each carbon for VoiceOver (draw by action) and UI tests
    private func carbonElement(_ c: Int) -> some View {
        let dirs = ChairPen.directions(mirrored: mirrored)
        let here = bonds.filter { $0.carbon == c }.map { ChairPen.words(dirs[$0.dir]) }
        return Color.clear
            .frame(width: 30, height: 30)
            .allowsHitTesting(false)
            .accessibilityElement()
            .accessibilityIdentifier("pen-carbon-\(c)")
            .accessibilityLabel("Carbon at the \(ChairPen.place(c, mirrored: mirrored)), \(ChairGeo.isUpCarbon(c) ? "up" : "down") carbon")
            .accessibilityValue(here.isEmpty ? "no bonds" : "bonds " + here.joined(separator: ", "))
            .accessibilityActions {
                if editable {
                    ForEach(dirs.indices, id: \.self) { i in
                        Button("Draw a bond \(ChairPen.words(dirs[i]))") { add(PenBond(carbon: c, dir: i)) }
                    }
                    ForEach(bonds.filter { $0.carbon == c }, id: \.self) { b in
                        Button("Erase the bond \(ChairPen.words(dirs[b.dir]))") { remove(b) }
                    }
                }
            }
    }

    private func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }
    private func end(_ b: PenBond, _ len: CGFloat = ChairLayout.bond) -> CGPoint {
        let v = ChairLayout.vertex(b.carbon, mirrored: mirrored), d = ChairPen.directions(mirrored: mirrored)[b.dir]
        return CGPoint(x: v.x + d.x * len, y: v.y + d.y * len)
    }
    private func mid(_ b: PenBond) -> CGPoint { end(b, ChairLayout.bond * 0.6) }

    private func line(_ ctx: inout GraphicsContext, _ a: CGPoint, _ b: CGPoint, _ color: Color, _ w: CGFloat = 3.5) {
        var p = Path(); p.move(to: a); p.addLine(to: b)
        ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: w, lineCap: .round))
    }

    private func draw(_ ctx: inout GraphicsContext) {
        let v = { (k: Int) in ChairLayout.vertex(k, mirrored: mirrored) }
        // the M or W, drawn heavy under everything like the book's bold zigzag
        if let c = overlay {
            let orange = Color.orange.opacity(0.55)
            if let m = ChairPen.zigzag(for: c) {
                var p = Path()
                p.move(to: ChairLayout.end(ChairSite(carbon: m, axial: false), mirrored: mirrored))
                p.addLine(to: v(m)); p.addLine(to: v((m + 1) % 6)); p.addLine(to: v((m + 2) % 6))
                p.addLine(to: ChairLayout.end(ChairSite(carbon: (m + 2) % 6, axial: false), mirrored: mirrored))
                ctx.stroke(p, with: .color(orange), style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round))
            } else {
                for (a, b) in [((c + 1) % 6, (c + 2) % 6), ((c + 5) % 6, (c + 4) % 6)] { line(&ctx, v(a), v(b), orange, 12) }
            }
        }
        for e in 0..<6 { line(&ctx, v(e), v((e + 1) % 6), .black) }
        for b in bonds { line(&ctx, v(b.carbon), end(b), wrong.contains(b) ? .red : bondColor) }
        for c in missing {
            ctx.stroke(Path(ellipseIn: CGRect(x: v(c).x - 13, y: v(c).y - 13, width: 26, height: 26)),
                       with: .color(.red), style: StrokeStyle(lineWidth: 2.5, dash: [5, 3]))
        }
        if editable {
            for c in 0..<6 {
                ctx.fill(Path(ellipseIn: CGRect(x: v(c).x - 7, y: v(c).y - 7, width: 14, height: 14)), with: .color(Color.orange.opacity(from == c ? 0.8 : 0.3)))
            }
        }
        // the bond being drawn, already snapped to where it will land
        if let c = from, let f = finger {
            let o = v(c), d = CGPoint(x: f.x - o.x, y: f.y - o.y)
            if hypot(d.x, d.y) > 10 {
                line(&ctx, o, end(PenBond(carbon: c, dir: ChairPen.snap(d, mirrored: mirrored))), .orange, 4)
            }
        }
    }
}

// MARK: Game

struct ChairDrawView: View {
    static let setID = "draw-chair"
    static var keys: [String] { DrawTask.all.map(\.id) }
    static let title = "Draw the Chair"
    static let chapterURL = URL(string: "https://organicchemistryguide.com/cyclohexane-chair/")!
    private static let freeKey = "freeRounds.draw-chair"
    private let linkLabel = "Review cyclohexane chairs (6.6) in the free textbook"

    private enum Phase: Equatable { case draw, wrong(DrawTask.Issue), right, shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.draw-chair") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [DrawTask] = []
    @State private var index = 0
    @State private var bonds: [PenBond] = []
    @State private var phase: Phase = .draw
    @State private var graded = DrawTask.Grade()
    @State private var tries = 0
    @State private var correctCount = 0
    @State private var showPaywall = false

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
            }
            .onChange(of: phase) { _, new in
                if new != .draw { withAnimation { proxy.scrollTo("why", anchor: .bottom) } }
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(Self.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "chairs")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
        .sensoryFeedback(.selection, trigger: bonds.count)
        .sensoryFeedback(trigger: phase) { _, new in
            switch new {
            case .right: return .success
            case .wrong(let i): return i == .empty ? nil : .error
            default: return nil
            }
        }
    }

    private func question(_ q: DrawTask) -> some View {
        VStack(spacing: 10) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            VStack(spacing: 4) {
                Text(q.title).font(.title3.bold()).multilineTextAlignment(.center)
                Text(q.mirrored ? "Now on the flipped chair" : "Drag out from each carbon. Tap a bond to erase it.")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(12)
            .paperCard()

            board(q)

            switch phase {
            case .draw:
                HStack(spacing: 10) {
                    Button { bonds = [] } label: {
                        Text("Clear").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    .disabled(bonds.isEmpty)
                    PlusWideButton(title: "Check") { check(q) }
                }
            case .wrong(let issue):
                result(title: issue == .empty ? "Nothing drawn yet" : "Not quite", ok: false, lines: [q.hint(issue)])
                HStack(spacing: 10) {
                    Button { tryAgain() } label: {
                        Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    if issue != .empty { PlusWideButton(title: "Show answer") { show(q) } }
                }
                .id("why")
            case .right, .shown:
                result(title: phase == .shown ? "Here's the chair" : tries == 1 ? "Correct!" : "Right on try \(tries)",
                       ok: phase == .right, lines: [q.rule])
                Text("Book: \(q.source)").font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .trailing)
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    private func board(_ q: DrawTask) -> some View {
        let border: Color? = switch phase {
        case .right, .shown: .green
        case .wrong(let i): i == .empty ? nil : .red
        case .draw: nil
        }
        var overlay: Int? = nil
        if case .wrong(.eqSlant(let k)) = phase { overlay = k }
        let wrongPhase: Bool = { if case .wrong = phase { return true }; return false }()
        return PenBoard(mirrored: q.mirrored,
                        bonds: phase == .shown ? q.answer : bonds,
                        wrong: wrongPhase ? graded.wrong : [],
                        missing: wrongPhase ? graded.missing : [],
                        overlay: overlay,
                        bondColor: phase == .shown ? Color(red: 0.05, green: 0.5, blue: 0.2) : .black,
                        editable: phase == .draw,
                        add: { add($0, q) },
                        remove: { b in bonds.removeAll { $0 == b } })
            .frame(maxWidth: 440)
            .frame(maxWidth: .infinity)
            .paperCard(highlight: border)
            .overlay(alignment: .topLeading) {
                if q.mirrored { Text("Flipped chair").font(.caption.bold()).foregroundStyle(.secondary).padding(10) }
            }
            .accessibilityIdentifier("pen-board")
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

    // MARK: Drawing

    /// A new bond replaces the carbon's bond in a one-bond drawing, or its oldest in the all-twelve drawing
    private func add(_ b: PenBond, _ q: DrawTask) {
        guard phase == .draw, !bonds.contains(b) else { return }
        let here = bonds.filter { $0.carbon == b.carbon }
        if here.count >= q.perCarbon, let old = here.first { bonds.removeAll { $0 == old } }
        bonds.append(b)
    }

    // MARK: Flow

    private func check(_ q: DrawTask) {
        graded = q.grade(bonds)
        if graded.issue == .empty { phase = .wrong(.empty); return }
        tries += 1
        if graded.right {
            phase = .right
            finish(q, right: tries == 1)
        } else {
            phase = .wrong(graded.issue!)
        }
    }

    private func tryAgain() {
        // wrong bonds come off so the student redraws them
        bonds.removeAll { graded.wrong.contains($0) }
        graded = DrawTask.Grade()
        phase = .draw
    }

    private func show(_ q: DrawTask) {
        phase = .shown
        finish(q, right: false)
    }

    private func finish(_ q: DrawTask, right: Bool) {
        if right { correctCount += 1 }
        mastery.record(q.id, setID: Self.setID, firstTry: right)
        if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }
    }

    private func startRound() {
        // the book's order: axial, equatorial, all twelve; then the same on the flipped chair
        round = DrawTask.all
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        bonds = []
        graded = DrawTask.Grade()
        tries = 0
        phase = .draw
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}
