//
//  CarbonylBuildView.swift
//  Organic Games
//
//  Organic Games Plus: Build the Product: Carbonyls (Ch. 17). The book's 17.5 reaction summary (a–u, without the
//  protecting-group and enone examples). The board starts as the reactant's carbonyl carbon: R on the left, the
//  C=O up and a group on the right. First the student says what the top becomes (C=O stays, C=N–R′, C=CH–R, or two
//  single bonds, which opens a spot below); then pieces go on the spots. Every spot needs a piece, H included.
//  Grading: with two single bonds only which three groups are on the carbon counts; otherwise the top and the right.
//  Hints: too far / not far enough, the hemiacetal, a leaving group that should have left (Grignard and LiAlH₄ add
//  twice), imine vs amide, the salt. After answering, the book's own product drawing appears.
//  Design approved by Dr. Wallace 2026-12-04.
//

import SwiftUI

// MARK: Model

enum COTop: String, CaseIterable {
    case oxo, imine, alkene, single

    var symbol: String {
        switch self {
        case .oxo: return "=O"
        case .imine: return "=N–R′"
        case .alkene: return "=CH–R"
        case .single: return "– –"
        }
    }
    var caption: String {
        switch self {
        case .oxo: return "C=O stays"
        case .imine: return "imine"
        case .alkene: return "alkene"
        case .single: return "two singles"
        }
    }
    var spoken: String {
        switch self {
        case .oxo: return "C double bond O stays"
        case .imine: return "C double bond N R prime, an imine"
        case .alkene: return "C double bond C H R, an alkene"
        case .single: return "two single bonds"
        }
    }
}

enum COSlot: String, CaseIterable {
    case up, right, down

    var spoken: String {
        switch self {
        case .up: return "top spot"
        case .right: return "right spot"
        case .down: return "bottom spot"
        }
    }
}

enum COPiece: String, CaseIterable, Identifiable {
    case h = "H", r = "R", rp = "R′", me = "CH₃", oh = "OH"
    case orp = "OR′", ome = "OCH₃", cl = "Cl", nhr = "NHR′", salt = "O⁻ Na⁺"
    case oet = "OEt"    // only on a starting ester, never in the tray

    var id: String { rawValue }
    static let row1: [COPiece] = [.h, .r, .rp, .me, .oh]
    static let row2: [COPiece] = [.orp, .ome, .cl, .nhr, .salt]

    /// Groups that leave when a nucleophile adds to the C=O
    var leaves: Bool { [.cl, .orp, .ome, .oet].contains(self) }
    var spoken: String {
        switch self {
        case .h: return "H"
        case .r: return "R"
        case .rp: return "R prime"
        case .me: return "C H 3"
        case .oh: return "O H"
        case .orp: return "O R prime"
        case .ome: return "O C H 3"
        case .cl: return "chlorine"
        case .nhr: return "N H R prime"
        case .salt: return "O minus, N A plus"
        case .oet: return "O ethyl"
        }
    }
}

struct COState: Equatable {
    var top: COTop = .oxo
    var pieces: [COSlot: COPiece] = [:]

    var open: [COSlot] { top == .single ? [.up, .right, .down] : [.right] }
    var groups: [String] { open.map { pieces[$0]?.rawValue ?? "" }.sorted() }
}

struct CORxn: Identifiable {
    let id: String
    var left = "R"
    let start: COState
    let startName: String
    let reagents: String
    let spoken: String          // the reagents, for VoiceOver
    let answer: COState
    let productImage: String
    let productName: String
    let note: String
    var hints: [Verdict: String] = [:]   // this reaction's own wording, in place of the general hint
    var noReaction = false               // the answer is the No reaction button; answer = start

    enum Verdict { case right, empty, unchanged, noReaction, reacts, notFarEnough, tooFar, wrongTop, hemiacetal, leaving, keptGroup, wrongRight, wrongPieces }

    /// `none`: the student tapped No reaction
    func grade(_ s: COState, none: Bool = false) -> Verdict {
        if none { return noReaction ? .right : .reacts }
        if s == start { return .unchanged }
        if noReaction { return .noReaction }
        if s.open.contains(where: { s.pieces[$0] == nil }) { return .empty }
        if answer.top == .single {
            if s.top != .single { return .notFarEnough }
            if s.groups == answer.groups { return .right }
            let ors = answer.groups.filter { $0 == COPiece.orp.rawValue }.count
            if ors == 2 && s.groups.contains(COPiece.oh.rawValue) && s.groups.contains(COPiece.orp.rawValue) { return .hemiacetal }
            if leftBehind(s) != nil { return .leaving }
            return .wrongPieces
        }
        if s.top == .single { return .tooFar }
        if s.top != answer.top { return .wrongTop }
        if s.pieces[.right] == answer.pieces[.right] { return .right }
        if s.pieces[.right] == start.pieces[.right] { return .keptGroup }
        return .wrongRight
    }

    /// A leaving group from the reactant still on the carbon in a two-single-bond answer
    func leftBehind(_ s: COState) -> COPiece? {
        s.open.compactMap { s.pieces[$0] }.first { $0.leaves && !answer.groups.contains($0.rawValue) }
    }

    func hint(_ v: Verdict, _ s: COState) -> String {
        if let own = hints[v] { return own }
        switch v {
        case .empty: return "Fill every spot. An empty spot needs a piece, even if it's H."
        case .unchanged:
            if noReaction || answer.top != start.top {
                return "That's still the starting material. Build the product, or tap No reaction if nothing happens."
            }
            return "That's still the starting material. " + (hints[.keptGroup] ?? hint(.keptGroup, s))
        case .noReaction: return "Nothing happens here. Look again at how strong this reagent is."
        case .reacts: return "This one does react. What does the reagent do to the \(startName)?"
        case .notFarEnough: return "Not far enough. The C=O doesn't survive this reagent: the carbon ends with four single bonds."
        case .tooFar: return "Too far. The carbon keeps a double bond in this reaction."
        case .wrongTop:
            switch answer.top {
            case .oxo: return "The C=O stays in this reaction. Only the group on the right changes."
            case .imine: return "The O leaves as water, and the N of R′NH₂ takes its place with a double bond: an imine."
            case .alkene: return "The ylide's carbon takes the O's place: the C=O becomes a C=C."
            case .single: return ""
            }
        case .hemiacetal: return "That's the hemiacetal. With excess R′OH and H⁺ it keeps going: the OH leaves and a second OR′ adds."
        case .leaving:
            let x = leftBehind(s)?.rawValue ?? "group"
            return "The \(x) is a leaving group. It leaves, and the reagent adds a second time."
        case .keptGroup:
            return "Right double bond. The \(start.pieces[.right]?.rawValue ?? "group") on the right doesn't stay: what takes its place?"
        case .wrongRight: return "Right double bond. Now look again at the group on the right."
        case .wrongPieces: return "Right bonds, wrong pieces. What does the reagent add, and what leaves?"
        case .right: return ""
        }
    }

    // The reactants, as the book draws them (R on the left of the carbonyl carbon)
    private static let ketone = COState(top: .oxo, pieces: [.right: .r])
    private static let aldehyde = COState(top: .oxo, pieces: [.right: .h])
    private static let acid = COState(top: .oxo, pieces: [.right: .oh])
    private static let acidChloride = COState(top: .oxo, pieces: [.right: .cl])
    private static func sp2(_ top: COTop, _ right: COPiece) -> COState { COState(top: top, pieces: [.right: right]) }
    private static func sp3(_ up: COPiece, _ right: COPiece, _ down: COPiece) -> COState {
        COState(top: .single, pieces: [.up: up, .right: right, .down: down])
    }
    private static let grignard = "1) CH₃MgBr\n2) H₃O⁺"
    private static let grignardSpoken = "1, C H 3 M g B r. 2, H 3 O plus"
    private static let grignard2 = "1) 2 CH₃MgBr\n2) H₃O⁺"   // two equivalents: the leaving group goes, then a second CH₃ adds
    private static let grignard2Spoken = "1, two C H 3 M g B r. 2, H 3 O plus"

    static let all: [CORxn] = [
        // a) imines
        CORxn(id: "co-a1", start: ketone, startName: "ketone", reagents: "R′NH₂\n−H₂O", spoken: "R prime N H 2, minus water",
              answer: sp2(.imine, .r), productImage: "co-a1", productName: "imine",
              note: "Imine: the O left as water, and N–R′ took its place with a double bond."),
        CORxn(id: "co-a2", start: aldehyde, startName: "aldehyde", reagents: "R′NH₂\n−H₂O", spoken: "R prime N H 2, minus water",
              answer: sp2(.imine, .h), productImage: "co-a2", productName: "imine",
              note: "Imine: the O left as water, and N–R′ took its place with a double bond."),
        // b) Wittig
        CORxn(id: "co-b", left: "R′", start: sp2(.oxo, .rp), startName: "ketone", reagents: "Ph₃P=CH–R\n(the ylide)",
              spoken: "the ylide, P h 3 P double bond C H R",
              answer: sp2(.alkene, .rp), productImage: "co-b", productName: "alkene",
              note: "Alkene: the ylide's CH–R took the O's place, so the C=O became a C=C. The O leaves as Ph₃P=O."),
        // c, d) acetals
        CORxn(id: "co-c", start: aldehyde, startName: "aldehyde", reagents: "excess R′OH\nH⁺", spoken: "excess R prime O H, H plus",
              answer: sp3(.orp, .h, .orp), productImage: "co-c2", productName: "acetal",
              note: "Acetal: two OR′ on the old carbonyl carbon. The hemiacetal (one OR′, one OH) forms on the way."),
        CORxn(id: "co-d", start: ketone, startName: "ketone", reagents: "excess R′OH\nH⁺", spoken: "excess R prime O H, H plus",
              answer: sp3(.orp, .r, .orp), productImage: "co-d2", productName: "acetal",
              note: "Acetal (the old name is ketal): two OR′ on the old carbonyl carbon."),
        // f) deprotonation
        CORxn(id: "co-f", start: acid, startName: "carboxylic acid", reagents: "NaOH", spoken: "N a O H",
              answer: sp2(.oxo, .salt), productImage: "co-f", productName: "carboxylate salt",
              note: "Carboxylate salt: NaOH takes the H from the OH, leaving O⁻ Na⁺.",
              hints: [.keptGroup: "Right: the C=O stays. NaOH is a base. What does it take from the OH?"]),
        // g) Fischer esterification
        CORxn(id: "co-g", start: acid, startName: "carboxylic acid", reagents: "R′OH\nH⁺", spoken: "R prime O H, H plus",
              answer: sp2(.oxo, .orp), productImage: "co-g", productName: "ester",
              note: "Fischer esterification: the OH leaves as water, and OR′ takes its place."),
        // h) acid → acid chloride → ester
        CORxn(id: "co-h1", start: acid, startName: "carboxylic acid", reagents: "SOCl₂", spoken: "S O C l 2, thionyl chloride",
              answer: sp2(.oxo, .cl), productImage: "co-h1", productName: "acid chloride",
              note: "Acid chloride: thionyl chloride swaps the OH for Cl."),
        CORxn(id: "co-h2", start: acidChloride, startName: "acid chloride", reagents: "R′OH\nbase", spoken: "R prime O H, base",
              answer: sp2(.oxo, .orp), productImage: "co-h2", productName: "ester",
              note: "Ester: the Cl leaves, and OR′ takes its place."),
        // i) amide
        CORxn(id: "co-i", start: acidChloride, startName: "acid chloride", reagents: "2 R′NH₂", spoken: "2 R prime N H 2",
              answer: sp2(.oxo, .nhr), productImage: "co-i", productName: "amide",
              note: "Amide: the Cl leaves, and NHR′ takes its place. The second R′NH₂ picks up the HCl.",
              hints: [.wrongTop: "Not an imine: with an acid chloride the C=O stays. Only the Cl leaves."]),
        // j) acid → ketone
        CORxn(id: "co-j", start: acid, startName: "carboxylic acid", reagents: "1) LiOH or LiR′\n2) LiR′\n3) H₂O",
              spoken: "1, L i O H or L i R prime. 2, L i R prime. 3, water",
              answer: sp2(.oxo, .rp), productImage: "co-j", productName: "ketone",
              note: "Ketone: R′ took the OH's place. The hydrate in between loses water, so the C=O comes back.",
              hints: [.tooFar: "That's the hydrate in the middle of the reaction. It loses water: the C=O comes back."]),
        // k) NaBH₄ / LiAlH₄
        CORxn(id: "co-k1", start: ketone, startName: "ketone", reagents: "NaBH₄ or LiAlH₄", spoken: "N a B H 4 or L i A l H 4",
              answer: sp3(.oh, .r, .h), productImage: "co-k1", productName: "alcohol",
              note: "Alcohol: H adds to the carbon, and the O becomes OH.",
              hints: [.notFarEnough: "Not far enough. The hydride adds H to the C=O carbon, so the C=O becomes a single bond with OH."]),
        CORxn(id: "co-k2", start: aldehyde, startName: "aldehyde", reagents: "NaBH₄ or LiAlH₄", spoken: "N a B H 4 or L i A l H 4",
              answer: sp3(.oh, .h, .h), productImage: "co-k2", productName: "alcohol",
              note: "1° alcohol: H adds to the carbon, and the O becomes OH.",
              hints: [.notFarEnough: "Not far enough. The hydride adds H to the C=O carbon, so the C=O becomes a single bond with OH."]),
        // l, m, n) acid chloride, ester and acid to 1° alcohols
        CORxn(id: "co-l", start: acidChloride, startName: "acid chloride", reagents: "NaBH₄ or LiAlH₄", spoken: "N a B H 4 or L i A l H 4",
              answer: sp3(.oh, .h, .h), productImage: "co-l", productName: "alcohol",
              note: "1° alcohol: the Cl leaves, giving an aldehyde, and a second H adds.",
              hints: [.notFarEnough: "Not far enough. The Cl leaves, but the hydride doesn't stop at the aldehyde: a second H adds."]),
        CORxn(id: "co-m", start: sp2(.oxo, .orp), startName: "ester", reagents: "LiAlH₄", spoken: "L i A l H 4",
              answer: sp3(.oh, .h, .h), productImage: "co-m", productName: "alcohol",
              note: "1° alcohol: the OR′ leaves, giving an aldehyde, and a second H adds.",
              hints: [.notFarEnough: "Not far enough. The OR′ leaves, but LiAlH₄ doesn't stop at the aldehyde: it adds a second H."]),
        CORxn(id: "co-n", start: acid, startName: "carboxylic acid", reagents: "LiAlH₄", spoken: "L i A l H 4",
              answer: sp3(.oh, .h, .h), productImage: "co-n", productName: "alcohol",
              note: "1° alcohol: LiAlH₄ is strong enough to take a carboxylic acid all the way down."),
        // NaBH₄ is too weak for esters and acids: the book gives only LiAlH₄ for m and n
        CORxn(id: "co-nr-ester", start: sp2(.oxo, .orp), startName: "ester", reagents: "NaBH₄", spoken: "N a B H 4",
              answer: sp2(.oxo, .orp), productImage: "", productName: "no reaction",
              note: "No reaction: NaBH₄ is too weak to reduce an ester. It takes LiAlH₄.",
              hints: [.noReaction: "NaBH₄ is too weak to reduce an ester. Only LiAlH₄ does."], noReaction: true),
        CORxn(id: "co-nr-acid", start: acid, startName: "carboxylic acid", reagents: "NaBH₄", spoken: "N a B H 4",
              answer: acid, productImage: "", productName: "no reaction",
              note: "No reaction: NaBH₄ is too weak to reduce a carboxylic acid. It takes LiAlH₄.",
              hints: [.noReaction: "NaBH₄ is too weak to reduce a carboxylic acid. Only LiAlH₄ does."], noReaction: true),
        // o, p) stopping at the aldehyde
        CORxn(id: "co-o", start: acidChloride, startName: "acid chloride", reagents: "LiAlH(OᵗBu)₃", spoken: "L i A l H, O tert-butyl, 3",
              answer: sp2(.oxo, .h), productImage: "co-o2", productName: "aldehyde",
              note: "Aldehyde: the bulky, gentle hydride replaces the Cl and stops there.",
              hints: [.tooFar: "Too far. LiAlH(OᵗBu)₃ is a mild hydride: it stops at the aldehyde."]),
        CORxn(id: "co-p1", start: acid, startName: "carboxylic acid", reagents: "H⁺, CH₃OH", spoken: "H plus, C H 3 O H",
              answer: sp2(.oxo, .ome), productImage: "co-p1", productName: "ester",
              note: "Methyl ester: the OH leaves as water, and OCH₃ takes its place.",
              hints: [.wrongRight: "Close. The alcohol here is CH₃OH, so the new group is OCH₃."]),
        CORxn(id: "co-p2", start: sp2(.oxo, .ome), startName: "ester", reagents: "DIBAL-H", spoken: "DIBAL-H",
              answer: sp2(.oxo, .h), productImage: "co-p2", productName: "aldehyde",
              note: "Aldehyde: DIBAL-H swaps the OCH₃ for H and stops there.",
              hints: [.tooFar: "Too far. DIBAL-H stops at the aldehyde: the OCH₃ leaves and the C=O stays."]),
        // r–u) Grignard
        CORxn(id: "co-r", start: ketone, startName: "ketone", reagents: grignard, spoken: grignardSpoken,
              answer: sp3(.oh, .r, .me), productImage: "co-r", productName: "3° alcohol",
              note: "3° alcohol: CH₃ adds to the carbon, and the O becomes OH.",
              hints: [.notFarEnough: "Not far enough. The Grignard adds CH₃ to the C=O carbon, so the C=O becomes a single bond with OH."]),
        CORxn(id: "co-s", start: aldehyde, startName: "aldehyde", reagents: grignard, spoken: grignardSpoken,
              answer: sp3(.oh, .h, .me), productImage: "co-s", productName: "2° alcohol",
              note: "2° alcohol: CH₃ adds to the carbon, and the O becomes OH.",
              hints: [.notFarEnough: "Not far enough. The Grignard adds CH₃ to the C=O carbon, so the C=O becomes a single bond with OH."]),
        CORxn(id: "co-t", start: acidChloride, startName: "acid chloride", reagents: grignard2, spoken: grignard2Spoken,
              answer: sp3(.oh, .me, .me), productImage: "co-t", productName: "3° alcohol",
              note: "3° alcohol: the Cl leaves, giving a ketone, and a second CH₃MgBr adds. Two CH₃ groups.",
              hints: [.notFarEnough: "Not far enough. The Cl leaves to give a ketone, but the Grignard doesn't stop there: a second CH₃MgBr adds."]),
        CORxn(id: "co-u", start: sp2(.oxo, .oet), startName: "ester", reagents: grignard2, spoken: grignard2Spoken,
              answer: sp3(.oh, .me, .me), productImage: "co-u", productName: "3° alcohol",
              note: "3° alcohol: the OEt leaves, giving a ketone, and a second CH₃MgBr adds. Two CH₃ groups.",
              hints: [.notFarEnough: "Not far enough. The OEt leaves to give a ketone, but the Grignard doesn't stop there: a second CH₃MgBr adds."]),
    ]

    static func byID(_ id: String) -> CORxn? { all.first { $0.id == id } }

    /// Reactions that look alike to a student (two Fischer esterifications, two imines...) share a family
    var family: String {
        switch id {
        case "co-g", "co-p1": return "fischer"
        case "co-a1", "co-a2": return "imine"
        case "co-c", "co-d": return "acetal"
        case "co-k1", "co-k2", "co-l": return "hydride"
        case "co-m", "co-n", "co-nr-ester", "co-nr-acid": return "lialh4"
        case "co-o", "co-p2": return "aldehyde"
        case "co-r", "co-s", "co-t", "co-u": return "grignard"
        case "co-h1", "co-h2", "co-i": return "acid chloride"
        default: return id
        }
    }

    /// Shuffles a round so the same family never comes twice in a row (when that's possible)
    static func spread(_ items: [CORxn]) -> [CORxn] {
        var left = items.shuffled(), out: [CORxn] = []
        while !left.isEmpty {
            // take from the family with the most left, never the one just used, so the last few don't bunch up
            let last = out.last?.family
            let counts = Dictionary(grouping: left, by: \.family).mapValues(\.count)
            let pick = left.indices.filter { left[$0].family != last }
                .max { counts[left[$0].family]! < counts[left[$1].family]! } ?? left.startIndex
            out.append(left.remove(at: pick))
        }
        return out
    }
}

// MARK: Drawing

/// The carbonyl carbon in a 440 × 260 design space, laid out like the book's drawings: R on the left, the C=O up
enum COLayout {
    static let size = CGSize(width: 440, height: 260)
    static let c = CGPoint(x: 190, y: 140)

    static func spot(_ slot: COSlot) -> CGPoint {
        switch slot {
        case .up: return CGPoint(x: c.x, y: 44)
        case .right: return CGPoint(x: 296, y: c.y)
        case .down: return CGPoint(x: c.x, y: 236)
        }
    }
}

struct CarbonylBoard: View {
    let state: COState
    var left = "R"
    var pieceColor: Color = .black
    var showSpots = true
    var armed: COPiece? = nil
    var hover: COSlot? = nil
    var tap: (COSlot) -> Void = { _ in }

    private let ink = Color.black
    private let font: CGFloat = 36

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / COLayout.size.width
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in
                    ctx.scaleBy(x: k, y: k)
                    draw(&ctx)
                }
                if showSpots {
                    ForEach(state.open, id: \.self) { slot in
                        let p = COLayout.spot(slot)
                        spotView(slot).position(x: p.x * k, y: p.y * k)
                    }
                }
            }
        }
        .aspectRatio(COLayout.size.width / COLayout.size.height, contentMode: .fit)
        .accessibilityElement(children: .contain)
    }

    private func spotView(_ slot: COSlot) -> some View {
        let filled = state.pieces[slot]
        return Button { tap(slot) } label: {
            Circle()
                .fill(Color.orange.opacity(hover == slot ? 0.35 : armed != nil ? 0.18 : filled == nil ? 0.08 : 0.001))
                .overlay(Circle().stroke(Color.orange.opacity(filled == nil || hover == slot ? 0.9 : 0),
                                         style: StrokeStyle(lineWidth: hover == slot ? 3 : 1.6, dash: hover == slot ? [] : [5, 4])))
                .frame(width: 50, height: 50)
                .contentShape(Circle().inset(by: -6))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(slot.spoken): \(filled?.spoken ?? "empty")")
        .accessibilityHint(armed != nil ? "Places the selected piece" : filled != nil ? "Removes the piece" : "Select a piece first")
    }

    private func line(_ ctx: inout GraphicsContext, _ a: CGPoint, _ b: CGPoint, _ color: Color? = nil) {
        var p = Path(); p.move(to: a); p.addLine(to: b)
        ctx.stroke(p, with: .color(color ?? ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))
    }
    private func text(_ ctx: inout GraphicsContext, _ s: String, _ p: CGPoint, _ color: Color? = nil, anchor: UnitPoint = .center) {
        ctx.draw(Text(s).font(.system(size: font)).foregroundStyle(color ?? ink), at: p, anchor: anchor)
    }
    private func color(_ slot: COSlot) -> Color? { state.pieces[slot] == nil ? nil : pieceColor }

    private func draw(_ ctx: inout GraphicsContext) {
        let c = COLayout.c
        text(&ctx, left, CGPoint(x: 82, y: c.y))
        line(&ctx, CGPoint(x: 104, y: c.y), CGPoint(x: c.x - 18, y: c.y))
        text(&ctx, "C", c)
        // right: the bond, then the group written from its first atom
        line(&ctx, CGPoint(x: c.x + 18, y: c.y), CGPoint(x: 258, y: c.y), color(.right))
        if let p = state.pieces[.right] { text(&ctx, p.rawValue, CGPoint(x: 266, y: c.y), pieceColor, anchor: .leading) }
        if state.top == .single {
            line(&ctx, CGPoint(x: c.x, y: c.y - 22), CGPoint(x: c.x, y: 70), color(.up))
            if let p = state.pieces[.up] { text(&ctx, p.rawValue, COLayout.spot(.up), pieceColor) }
            line(&ctx, CGPoint(x: c.x, y: c.y + 22), CGPoint(x: c.x, y: 210), color(.down))
            if let p = state.pieces[.down] { text(&ctx, p.rawValue, COLayout.spot(.down), pieceColor) }
            return
        }
        let top = CGPoint(x: c.x, y: 52)
        for dx: CGFloat in [-6, 6] { line(&ctx, CGPoint(x: c.x + dx, y: c.y - 22), CGPoint(x: c.x + dx, y: 76)) }
        switch state.top {
        case .imine:   // N with R′ up and to the right, as in the book's imines
            text(&ctx, "N", top)
            line(&ctx, CGPoint(x: c.x + 16, y: 40), CGPoint(x: c.x + 52, y: 20))
            text(&ctx, "R′", CGPoint(x: c.x + 58, y: 16), anchor: .leading)
        case .alkene:
            text(&ctx, "C", top)
            text(&ctx, "H–R", CGPoint(x: c.x + 13, y: top.y), anchor: .leading)
        default:
            text(&ctx, "O", top)
        }
    }
}

// MARK: Game

struct CarbonylBuildView: View {
    static let setID = "build-carbonyl"
    static var keys: [String] { CORxn.all.map(\.id) }
    static let chapterURL = URL(string: "https://organicchemistryguide.com/carbonyl-reaction-summary/")!
    private static let freeKey = "freeRounds.build-carbonyl"
    private let roundLength = 10
    private let linkLabel = "Review the Ch. 17 summary in the free textbook"

    private enum Phase: Equatable { case build, wrong(CORxn.Verdict), right, shown }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("freeRounds.build-carbonyl") private var freeRoundsUsed = 0
    private let plus = PlusStore.shared
    private let mastery = MasteryStore.shared

    @State private var round: [CORxn] = []
    @State private var index = 0
    @State private var state = COState()
    @State private var selected: COPiece?
    @State private var phase: Phase = .build
    @State private var tries = 0
    @State private var correctCount = 0
    @State private var showPaywall = false
    @State private var dragging: COPiece?
    @State private var dragPoint: CGPoint = .zero
    @State private var hover: COSlot?
    @State private var boardFrame: CGRect = .zero
    @State private var wrongState = COState()   // what was checked, for the hint

    private var roundDone: Bool { !round.isEmpty && index >= round.count }
    private var locked: Bool { !plus.isPlus && freeRoundsUsed >= 1 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 14) {
                    if round.isEmpty && locked {
                        PlusLockedCard(title: "Build the Product: Carbonyls", things: "reactions", chapterLabel: linkLabel,
                                       chapterURL: Self.chapterURL, freeKey: Self.freeKey) { showPaywall = true }
                    } else if roundDone {
                        PlusRoundSummary(correct: correctCount, total: round.count, setID: Self.setID, keys: Self.keys, things: "reactions",
                                         isPlus: plus.isPlus, chapterLabel: linkLabel, chapterURL: Self.chapterURL,
                                         next: startRound, paywall: { showPaywall = true }, back: { dismiss() })
                    } else if index < round.count {
                        question(round[index])
                    }
                }
                .padding()
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
                .coordinateSpace(.named("carbonyl"))
                .overlay(alignment: .topLeading) { ghost }
            }
            .onChange(of: phase) { _, new in
                if new != .build { withAnimation { proxy.scrollTo("why", anchor: .bottom) } }
            }
        }
        .scrollDisabled(dragging != nil)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Build the Product")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall(context: PaywallContext(correct: correctCount, total: round.count, things: "reactions")) } }
        .onAppear { if round.isEmpty && !locked { startRound() } }
        .onChange(of: plus.isPlus) { _, isPlus in if isPlus && round.isEmpty { startRound() } }
        .sensoryFeedback(.selection, trigger: hover) { _, new in new != nil }
        .sensoryFeedback(trigger: phase) { _, new in
            switch new {
            case .right: return .success
            case .wrong: return .error
            default: return nil
            }
        }
    }

    // MARK: Question

    private func question(_ r: CORxn) -> some View {
        VStack(spacing: 14) {
            HStack {
                Text("\(index + 1) of \(round.count)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Spacer()
                Label("\(correctCount)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.green)
                    .accessibilityLabel("\(correctCount) correct")
            }
            HStack(spacing: 8) {
                VStack(spacing: 2) {
                    CarbonylBoard(state: r.start, left: r.left, showSpots: false).frame(width: 130)
                    Text(r.startName).font(.caption).foregroundStyle(.red)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Starting material: \(r.startName)")
                ReagentArrow(reagentsImage: nil, label: r.spoken, reagentsText: r.reagents)
                    .accessibilityElement(children: .ignore).accessibilityLabel("Reagents: \(r.spoken)")
                Text("?").font(.largeTitle.bold()).foregroundStyle(.orange).frame(minWidth: 36)
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .paperCard()

            if phase == .build {
                VStack(spacing: 6) {
                    Text("1. What does the C=O become?").font(.subheadline.weight(.semibold))
                    topPicker
                }
                Text("2. Drag a piece onto each spot. Every spot needs one, even H.")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }

            board(r)

            switch phase {
            case .build:
                tray
                HStack(spacing: 10) {
                    Button { state = r.start; selected = nil } label: {
                        Text("Start over").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    .disabled(state == r.start)
                    Button { check(r, none: true) } label: {
                        Text("No reaction").font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    PlusWideButton(title: "Check") { check(r) }
                }
            case .wrong(let verdict):
                result(title: "Not quite", ok: false, lines: [r.hint(verdict, wrongState)], product: nil)
                HStack(spacing: 10) {
                    Button { phase = .build } label: {
                        Text("Try again").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    PlusWideButton(title: "Show answer") { phase = .shown }
                }
                .id("why")
            case .right, .shown:
                let title = phase == .shown ? r.productName.capitalizedFirst : tries == 1 ? "Correct!" : "Correct on try \(tries)"
                result(title: title, ok: phase == .right, lines: [r.note], product: r.noReaction ? nil : r)
                PlusWideButton(title: index + 1 < round.count ? "Next" : "Finish round") { next() }
                    .id("why")
            }
        }
    }

    private var topPicker: some View {
        HStack(spacing: 8) {
            ForEach(COTop.allCases, id: \.self) { t in
                Button {
                    guard t != state.top else { return }
                    if t == .single { state.pieces[.up] = nil; state.pieces[.down] = nil }
                    else { state.pieces = state.pieces.filter { $0.key == .right } }
                    state.top = t
                    selected = nil
                } label: {
                    VStack(spacing: 0) {
                        if t == .single {
                            singlesIcon(state.top == t ? .white : .black)
                        } else {
                            Text(t.symbol).font(.headline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.6)
                        }
                        Text(t.caption).font(.caption2).lineLimit(1).minimumScaleFactor(0.6)
                            .foregroundStyle(state.top == t ? .white.opacity(0.9) : .secondary)
                    }
                    .foregroundStyle(state.top == t ? .white : .black)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .padding(.horizontal, 2)
                    .background(RoundedRectangle(cornerRadius: 12).fill(state.top == t ? Color.orange : .white))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(state.top == t ? Color.orange : .black.opacity(0.12)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t.spoken)
                .accessibilityAddTraits(state.top == t ? .isSelected : [])
            }
        }
    }

    /// A C with a single bond up and a single bond down, as the board draws it
    private func singlesIcon(_ color: Color) -> some View {
        VStack(spacing: 1) {
            Rectangle().fill(color).frame(width: 2.5, height: 9)
            Text("C").font(.subheadline.weight(.bold)).frame(height: 14)
            Rectangle().fill(color).frame(width: 2.5, height: 9)
        }
        .foregroundStyle(color)
        .frame(height: 32)
    }

    private func board(_ r: CORxn) -> some View {
        let showing = phase == .shown || (phase == .right && r.noReaction)   // no reaction: back to the starting material
        let border: Color? = switch phase {
        case .right, .shown: .green
        case .wrong: .red
        case .build: nil
        }
        return CarbonylBoard(state: showing ? r.answer : state, left: r.left,
                             pieceColor: showing ? Color(red: 0.05, green: 0.5, blue: 0.2) : .black,
                             showSpots: phase == .build,
                             armed: dragging ?? selected,
                             hover: hover,
                             tap: { tapSpot($0) })
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("carbonyl")) } action: { boardFrame = $0 }
            .frame(maxWidth: 400)
            .paperCard(highlight: border)
            .overlay(alignment: .bottomLeading) {
                if showing { Text("Answer").font(.caption.bold()).foregroundStyle(.green).padding(10) }
            }
    }

    private var tray: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) { ForEach(COPiece.row1) { tile($0) } }
            HStack(spacing: 8) { ForEach(COPiece.row2) { tile($0) } }
        }
    }

    private func tileFace(_ p: COPiece) -> some View {
        Text(p.rawValue).font(.title3.weight(.semibold)).foregroundStyle(.black)
            .lineLimit(1).minimumScaleFactor(0.5)
            .frame(maxWidth: .infinity, minHeight: 46)
            .padding(.horizontal, 2)
    }

    private func tile(_ p: COPiece) -> some View {
        tileFace(p)
            .paperCard(highlight: selected == p ? .orange : nil)
            .opacity(dragging == p ? 0.4 : 1)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("carbonyl"))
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
            .accessibilityLabel(p.spoken)
            .accessibilityAddTraits(selected == p ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { selected = selected == p ? nil : p }
    }

    @ViewBuilder private var ghost: some View {
        if let d = dragging {
            tileFace(d)
                .frame(width: 84)
                .paperCard(highlight: .orange)
                .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
                .scaleEffect(1.1)
                .position(x: dragPoint.x, y: dragPoint.y - 44)
                .allowsHitTesting(false)
        }
    }

    private func result(title: String, ok: Bool, lines: [String], product: CORxn?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: ok ? "checkmark.circle.fill" : phase == .shown ? "info.circle.fill" : "xmark.circle.fill")
                .font(.headline).foregroundStyle(ok ? .green : phase == .shown ? .orange : .red)
            ForEach(lines, id: \.self) { Text($0).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
            if let product {
                HStack(spacing: 10) {
                    Text("In the book:").font(.caption).foregroundStyle(.secondary)
                    VStack(spacing: 2) {
                        StructureImage(name: product.productImage, label: product.productName)
                        Text(product.productName).font(.caption).foregroundStyle(.red)
                    }
                    .paperCard()
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
    }

    // MARK: Placing

    private func screenPoint(_ slot: COSlot) -> CGPoint {
        let k = boardFrame.width / COLayout.size.width, p = COLayout.spot(slot)
        return CGPoint(x: boardFrame.minX + p.x * k, y: boardFrame.minY + p.y * k)
    }

    private func nearestSpot(to point: CGPoint) -> COSlot? {
        let aim = CGPoint(x: point.x, y: point.y - 44)   // the piece is drawn above the finger
        return state.open
            .map { ($0, hypot(screenPoint($0).x - aim.x, screenPoint($0).y - aim.y)) }
            .filter { $0.1 < 60 }
            .min { $0.1 < $1.1 }?.0
    }

    private func place(_ piece: COPiece, _ slot: COSlot) {
        guard phase == .build, state.open.contains(slot) else { return }
        state.pieces[slot] = piece
        selected = nil
    }

    private func tapSpot(_ slot: COSlot) {
        guard phase == .build else { return }
        if let s = selected { place(s, slot) }
        else if state.pieces[slot] != nil { state.pieces[slot] = nil }
    }

    // MARK: Flow

    private func check(_ r: CORxn, none: Bool = false) {
        let verdict = r.grade(state, none: none)
        if verdict == .empty || verdict == .unchanged { wrongState = state; phase = .wrong(verdict); return }   // not a try: nothing to grade yet
        tries += 1
        if tries == 1 {
            mastery.record(r.id, setID: Self.setID, firstTry: verdict == .right)
            if !plus.isPlus { freeRoundsUsed = max(freeRoundsUsed, 1) }   // the free round counts from the first answer
            if verdict == .right { correctCount += 1 }
        }
        selected = nil
        wrongState = state
        phase = verdict == .right ? .right : .wrong(verdict)
    }

    private func startRound() {
        let order = mastery.practiceOrder(setID: Self.setID, keys: Self.keys).compactMap(CORxn.byID)
        round = CORxn.spread(Array(order.prefix(roundLength)))
        #if DEBUG   // screenshots and tests: -firstItem co-u puts co-u first
        if let first = debugFirstItems().lazy.compactMap(CORxn.byID).first {
            round.removeAll { $0.id == first.id }; round.insert(first, at: 0); round = Array(round.prefix(roundLength))
        }
        #endif
        index = 0
        correctCount = 0
        resetQuestion()
    }

    private func resetQuestion() {
        state = index < round.count ? round[index].start : COState()
        selected = nil
        tries = 0
        phase = .build
    }

    private func next() {
        index += 1
        resetQuestion()
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
