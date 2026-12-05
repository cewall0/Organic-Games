//
//  Ch16ReagentsView.swift
//  Organic Games
//
//  Organic Games Plus: Name the Reagents and Reaction Tiles for Ch. 16 (making aldehydes, ketones and carboxylic
//  acids). The reactions of the book's 16.8 summary, drawn from the book (Tools/book_ch16_rxn_cut.py → Ch16Rxn/c16-*).
//  Left out: c/f (a 3° alcohol doesn't oxidize: no product) and p (the same product as m, by KMnO₄, so m takes either).
//  h and i are each split in two, and each also comes whole (acid → aldehyde, either route). Built 2026-12-05.
//

import SwiftUI

enum A16Rgt: String, ShelfReagent {
    case pcc = "PCC", chromic = "Na₂Cr₂O₇, H₂SO₄"
    case lialh4 = "LiAlH₄", socl2 = "SOCl₂", lialhotbu = "LiAlH(OᵗBu)₃", esterify = "H⁺, CH₃OH", dibal = "DIBAL-H"
    case hg = "HgSO₄, H₂SO₄", sia2bh = "Sia₂BH", h2o2 = "H₂O₂, NaOH"
    case o3 = "O₃", me2s = "Me₂S", h2o = "H₂O"
    case kmno4hot = "KMnO₄, OH⁻, warm", kmno4neutral = "KMnO₄, neutral", kmno4 = "KMnO₄", hio4 = "HIO₄"
    case bulirx = "BuLi, then R–X", hgcl2 = "HgCl₂, H⁺, H₂O"
    case rli = "LiOH or LiR′, then LiR′", nitrile = "R′–C≡N", co2 = "CO₂", h3o = "H₃O⁺"

    var id: String { rawValue }
    var label: String { rawValue }
    var spoken: String {
        switch self {
        case .pcc: return "P C C"
        case .chromic: return "N a 2 C r 2 O 7, H 2 S O 4, chromic acid"
        case .lialh4: return "L i A l H 4"
        case .socl2: return "S O C l 2, thionyl chloride"
        case .lialhotbu: return "L i A l H, O t-butyl, 3"
        case .esterify: return "H plus, C H 3 O H"
        case .dibal: return "DIBAL-H"
        case .hg: return "H g S O 4, H 2 S O 4"
        case .sia2bh: return "disiamylborane, S i a 2 B H"
        case .h2o2: return "H 2 O 2, N a O H"
        case .o3: return "O 3, ozone"
        case .me2s: return "M e 2 S, dimethyl sulfide"
        case .h2o: return "H 2 O, water"
        case .kmno4hot: return "K M n O 4, O H minus, warm, concentrated"
        case .kmno4neutral: return "K M n O 4, H 2 O, neutral"
        case .kmno4: return "K M n O 4"
        case .hio4: return "H I O 4, periodic acid"
        case .bulirx: return "butyl lithium, then R X"
        case .hgcl2: return "H g C l 2, H plus, H 2 O"
        case .rli: return "L i O H or L i R prime, then L i R prime"
        case .nitrile: return "R prime C N, a nitrile"
        case .co2: return "C O 2"
        case .h3o: return "H 3 O plus"
        }
    }
}

struct C16Rxn: BookReagentItem {
    let id: String
    let start: String
    let product: String
    let startName: String
    let productName: String
    let reagents: String
    let accepted: [[A16Rgt]]
    var hints: [A16Rgt: String] = [:]          // picking this reagent (as the first step) gets this hint
    var stepHints: [[A16Rgt]: String] = [:]    // a whole wrong answer that deserves its own hint
    let note: String
    let family: String

    func isRight(_ steps: [A16Rgt]) -> Bool { accepted.contains(steps) }

    func hint(_ steps: [A16Rgt]) -> String {
        if let own = stepHints[steps] { return own }
        if let first = steps.first, let own = hints[first] { return own }
        if !steps.isEmpty, accepted.contains(where: { $0.count > steps.count && Array($0.prefix(steps.count)) == steps }) {
            return "Right start. What step comes next?"
        }
        if steps.count > 1 && accepted.allSatisfy({ $0.count == 1 }) && accepted.contains([steps[0]]) {
            return "Right first step, and that's all it takes. Drop the extra step."
        }
        return "Not quite. Look at what changed from the \(startName) to the \(productName)."
    }

    private static func c(_ k: String, _ sm: String, _ smName: String, _ pr: String, _ prName: String, _ book: String,
                          _ ok: [[A16Rgt]], family: String, hints: [A16Rgt: String] = [:],
                          stepHints: [[A16Rgt]: String] = [:], _ note: String) -> C16Rxn {
        C16Rxn(id: "c16-" + k, start: "c16-" + sm, product: "c16-" + pr, startName: smName, productName: prName,
               reagents: book, accepted: ok, hints: hints, stepHints: stepHints, note: note, family: family)
    }

    private static let weakStops = "PCC is a weak oxidizer: it stops at the aldehyde."
    private static let strongGoesOn = "Na₂Cr₂O₇ is a strong oxidizer: it goes past the aldehyde to the carboxylic acid. Stopping at the aldehyde takes a weak oxidizer like PCC (or Swern, or DMP)."
    private static let tooStrong = "LiAlH₄ is too strong: it would go on past the aldehyde to the alcohol."
    private static let notStraight = "A carboxylic acid can't go straight to the aldehyde. First make an acid chloride (SOCl₂) or an ester (H⁺, CH₃OH)."

    static let all: [C16Rxn] = [
        // a, b, d, e) oxidation of alcohols
        c("a", "ethanol", "1° alcohol", "ethanal", "aldehyde", "PCC", [[.pcc]], family: "ox",
          hints: [.chromic: strongGoesOn, .kmno4: strongGoesOn],
          "Aldehyde: PCC takes two H's off the 1° alcohol (one C–O bond becomes two) and stops there. Swern and DMP work too."),
        c("b", "propan-2-ol", "2° alcohol", "acetone", "ketone", "PCC\nor Na₂Cr₂O₇, H₂SO₄", [[.pcc], [.chromic]], family: "ox",
          "Ketone: a 2° alcohol loses two H's to give a ketone, and there's no H left on that carbon to go further. Weak or strong oxidizer, same ketone."),
        c("d", "ethanol", "1° alcohol", "acetic-acid", "carboxylic acid", "Na₂Cr₂O₇\nH₂SO₄", [[.chromic]], family: "ox",
          hints: [.pcc: weakStops + " Going on to the carboxylic acid takes a strong one: Na₂Cr₂O₇, H₂SO₄."],
          "Carboxylic acid: the strong oxidizer takes the 1° alcohol to the aldehyde, then on to the acid (three C–O bonds)."),
        // g, h, i) reduction of carboxylic acids
        c("g", "rcooh", "carboxylic acid", "rch2oh", "1° alcohol", "LiAlH₄", [[.lialh4]], family: "acid-red",
          hints: [.dibal: "DIBAL-H stops an ester at the aldehyde. Taking an acid all the way to the alcohol takes LiAlH₄.",
                  .lialhotbu: "LiAlH(OᵗBu)₃ is weak: it stops an acid chloride at the aldehyde. All the way to the alcohol takes LiAlH₄."],
          "1° alcohol: LiAlH₄ is strong enough to reduce a carboxylic acid all the way down to the alcohol."),
        c("h", "rcooh", "carboxylic acid", "rcocl", "acid chloride", "SOCl₂", [[.socl2]], family: "acid-red",
          "Acid chloride: SOCl₂ swaps the OH for Cl."),
        c("h2", "rcocl", "acid chloride", "rcho", "aldehyde", "LiAlH(OᵗBu)₃", [[.lialhotbu]], family: "acid-red",
          hints: [.lialh4: tooStrong + " The bulky, weaker LiAlH(OᵗBu)₃ stops at the aldehyde."],
          "Aldehyde: the bulky LiAlH(OᵗBu)₃ adds one H, Cl leaves, and it's too weak to reduce the aldehyde."),
        c("i", "rcooh", "carboxylic acid", "rcooch3", "ester", "H⁺, CH₃OH", [[.esterify]], family: "acid-red",
          hints: [.socl2: "SOCl₂ gives the acid chloride. This product is a methyl ester: H⁺ and CH₃OH."],
          "Methyl ester: with acid, CH₃OH swaps in for the OH (Fischer esterification)."),
        c("i2", "rcooch3", "ester", "rcho", "aldehyde", "DIBAL-H", [[.dibal]], family: "acid-red",
          hints: [.lialh4: tooStrong + " DIBAL-H stops an ester at the aldehyde."],
          "Aldehyde: DIBAL-H adds one H to the ester, CH₃O leaves, and it stops at the aldehyde."),
        c("acid-aldehyde", "rcooh", "carboxylic acid", "rcho", "aldehyde", "1) SOCl₂\n2) LiAlH(OᵗBu)₃\nor 1) H⁺, CH₃OH\n2) DIBAL-H",
          [[.socl2, .lialhotbu], [.esterify, .dibal]], family: "acid-red",
          hints: [.lialh4: notStraight, .dibal: notStraight, .lialhotbu: notStraight],
          stepHints: [[.socl2, .dibal]: "DIBAL-H goes with an ester. An acid chloride takes LiAlH(OᵗBu)₃.",
                      [.esterify, .lialhotbu]: "LiAlH(OᵗBu)₃ goes with an acid chloride. An ester takes DIBAL-H.",
                      [.socl2, .lialh4]: tooStrong, [.esterify, .lialh4]: tooStrong],
          "Aldehyde in two steps: make the acid chloride and reduce it with LiAlH(OᵗBu)₃, or make the ester and reduce it with DIBAL-H."),
        // j–q) alkene and alkyne oxidations
        c("j", "terminal-alkyne", "terminal alkyne", "methyl-ketone", "methyl ketone", "HgSO₄\nH₂SO₄", [[.hg]], family: "alkyne",
          hints: [.sia2bh: "Sia₂BH, then H₂O₂ puts the O on the end carbon (anti-Markovnikov): an aldehyde. This C=O is on the inner carbon."],
          "Methyl ketone: water adds Markovnikov, the OH on the inner carbon. The enol isn't stable and turns into the ketone."),
        c("k", "terminal-alkyne-k", "terminal alkyne", "aldehyde-k", "aldehyde", "1) Sia₂BH\n2) H₂O₂, NaOH", [[.sia2bh, .h2o2]], family: "alkyne",
          hints: [.hg: "HgSO₄ puts the O on the inner carbon (Markovnikov): a ketone. This C=O is on the end carbon."],
          "Aldehyde: the bulky borane adds to the end carbon, H₂O₂ swaps B for OH (anti-Markovnikov), and the enol becomes the aldehyde."),
        c("l", "cyclopentene", "cyclopentene", "dialdehyde", "dialdehyde", "1) O₃\n2) Me₂S", [[.o3, .me2s]], family: "cleave",
          hints: [.kmno4hot: "Warm, concentrated KMnO₄ would take each new C=O on to COOH. Stopping at the aldehydes takes O₃, then Me₂S."],
          stepHints: [[.o3, .h2o]: "O₃ then H₂O cleaves an alkyne to acids. For an alkene, Me₂S stops at the aldehydes."],
          "Dialdehyde: ozone cuts the C=C, and Me₂S (a mild reducer) leaves two C=O's. The ring opens into one chain."),
        c("m", "internal-alkyne", "alkyne", "two-acids", "two carboxylic acids", "1) O₃\n2) H₂O\nor KMnO₄, OH⁻, warm, conc.",
          [[.o3, .h2o], [.kmno4hot]], family: "cleave",
          hints: [.kmno4neutral: "Cold, neutral KMnO₄ stops at the α-diketone. Cutting the triple bond takes warm, concentrated KMnO₄ (or O₃, then H₂O)."],
          stepHints: [[.o3, .me2s]: "Me₂S is for an alkene. For an alkyne, ozone then water gives the acids."],
          "Two carboxylic acids: the triple bond is cut, and each carbon ends up as a COOH. O₃ then H₂O, or warm, concentrated KMnO₄."),
        c("n", "methylcyclopentene", "1-methylcyclopentene", "keto-acid", "keto acid", "KMnO₄, OH⁻\nwarm, conc.", [[.kmno4hot]], family: "cleave",
          hints: [.o3: "O₃ then Me₂S stops at the aldehyde end. Here the end with an H went on to COOH: warm, concentrated KMnO₄.",
                  .kmno4neutral: "Cold, neutral KMnO₄ is for an alkyne's α-diketone. Cutting a C=C takes it warm and concentrated."],
          "Keto acid: hot KMnO₄ cuts the C=C. The carbon with CH₃ becomes a ketone; the one with an H goes all the way to COOH."),
        c("o", "dialkyl-alkyne", "alkyne", "diketone", "α-diketone", "KMnO₄\nH₂O, neutral", [[.kmno4neutral]], family: "cleave",
          hints: [.kmno4hot: "Warm, concentrated KMnO₄ cuts the triple bond into two acids. Cold, neutral KMnO₄ stops at the α-diketone.",
                  .o3: "Ozone cuts the triple bond. Here it wasn't cut: neutral KMnO₄ adds two O's and stops at the α-diketone."],
          "α-Diketone: neutral KMnO₄ puts an O on each carbon of the triple bond without cutting it."),
        c("q", "diol", "1,2-diol", "ketone-aldehyde", "ketone + aldehyde", "HIO₄", [[.hio4]], family: "cleave",
          hints: [.kmno4hot: "Hot KMnO₄ would take the aldehyde on to an acid. HIO₄ cuts a 1,2-diol and stops at the C=O's."],
          "Ketone + aldehyde: periodic acid cuts the C–C bond between the two OH's. Each OH carbon becomes a C=O."),
        // q) 1,3-dithiane
        c("dith-ald", "dithiane", "1,3-dithiane", "aldehyde-q", "aldehyde", "1) BuLi  2) R–X\nthen HgCl₂, H⁺, H₂O",
          [[.bulirx, .hgcl2]], family: "dithiane",
          "Aldehyde: BuLi pulls off an H between the two S's, the carbanion attacks R–X, and HgCl₂ in water takes off the S's to unmask the C=O."),
        c("dith-ket", "dithiane", "1,3-dithiane", "ketone-q", "ketone", "1) BuLi  2) R–X\n1) BuLi  2) R′–X\nthen HgCl₂, H⁺, H₂O",
          [[.bulirx, .bulirx, .hgcl2]], family: "dithiane",
          stepHints: [[.bulirx, .hgcl2]: "That gives the aldehyde. A ketone needs a second R: BuLi and R′–X again before HgCl₂."],
          "Ketone: two rounds of BuLi and an alkyl halide put two R groups between the S's, then HgCl₂ unmasks the C=O."),
        // r, s) ketones from carboxylic acids and nitriles
        c("r", "rcooh-r", "carboxylic acid", "ketone-r", "ketone", "1) LiOH or LiR′\n2) LiR′\n3) H₂O", [[.rli, .h2o]], family: "ketone",
          hints: [.nitrile: "A nitrile goes with a Grignard. From a carboxylic acid, a ketone takes two equivalents of LiR′, then water."],
          "Ketone: the first base makes the carboxylate, LiR′ adds to it to give a dianion, and water gives a hydrate that loses H₂O."),
        c("s", "grignard-x", "Grignard reagent", "ketone-s", "ketone", "1) R′–C≡N\n2) H₃O⁺", [[.nitrile, .h3o]], family: "grignard",
          hints: [.co2: "CO₂ gives a carboxylic acid. A ketone takes a nitrile, R′–C≡N, then H₃O⁺."],
          "Ketone: the Grignard adds to the nitrile's C≡N, and acid hydrolyzes the imine to the ketone (NH₃ leaves)."),
        // t–v) carboxylic acids
        c("t", "grignard-br", "Grignard reagent", "acid-t", "carboxylic acid", "1) CO₂\n2) H₃O⁺", [[.co2, .h3o]], family: "grignard",
          hints: [.nitrile: "A nitrile gives a ketone. A carboxylic acid takes CO₂, then H₃O⁺."],
          "Carboxylic acid: the Grignard adds to CO₂ to give a carboxylate, and acid protonates it. One carbon longer."),
        c("u", "nitrile", "nitrile", "acid-u", "carboxylic acid", "H₃O⁺", [[.h3o]], family: "acid",
          "Carboxylic acid: acid and water hydrolyze the C≡N all the way to COOH."),
        c("v", "alkylbenzene", "alkylbenzene", "benzoic-acid", "benzoic acid", "KMnO₄", [[.kmno4], [.kmno4hot]], family: "acid",
          "Benzoic acid: KMnO₄ cuts a side chain with a benzylic H down to COOH, however long it was."),
    ]
}

/// Ch. 16's Name the Reagents: the shared BookReagentsGame with this chapter's shelf and reactions
struct Ch16ReagentsView: View {
    static let chapterURL = URL(string: "https://organicchemistryguide.com/carbonyl-synthesis-summary/")!
    static let reagentSet = BookReagentSet(setID: "reagents-ch16", title: "Name the Reagents: Ch. 16",
                                           chapterURL: chapterURL,
                                           linkLabel: "Review the Ch. 16 summary in the free textbook", items: C16Rxn.all)
    static var setID: String { reagentSet.setID }
    static var keys: [String] { reagentSet.keys }

    var body: some View { BookReagentsGame(set: Self.reagentSet) }
}

extension TilePile {
    /// Ch. 16: products drawn alike (R–CHO, R–CO–R′, R–COOH) never share a pile
    static var ch16: TilePile {
        .bookReactions(id: "rxn-tiles-ch16", title: "Reaction Tiles: Ch. 16", chapter: "Ch. 16", set: Ch16ReagentsView.reagentSet,
                       sameProduct: ["c16-rcho": "rcho", "c16-aldehyde-q": "rcho",
                                     "c16-ketone-q": "ketone", "c16-ketone-r": "ketone", "c16-ketone-s": "ketone",
                                     "c16-acid-t": "acid", "c16-acid-u": "acid"])
    }
}
