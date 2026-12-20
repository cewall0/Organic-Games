//
//  AlcoholReagentsView.swift
//  Organic Games
//
//  Organic Games Plus: Name the Reagents: Alcohols (Ch. 14). Every reaction in the book's 14.10 summary that has
//  reagents to name (all but the two "no reaction" oxidations): starting material → product, both cut from the
//  book's own drawings (Tools/book_alcohol_rxn_cut.py → AlcoholRxn/alr-*), with an empty arrow. The student taps
//  reagents from one fixed shelf of real Ch. 14 reagents, in order, then checks.
//  Book rules (Table 2, Dr. Wallace 2026-12-04): HX for 3° alcohols; SOCl₂, PBr₃, P/I₂ for 1° and 2°. HX on a 1° or
//  2° alcohol counts as wrong, with a hint back to SOCl₂ / PBr₃ / P/I₂. PCC stops at the aldehyde; chromic acid
//  goes on to the acid; either makes a ketone. The esterifications are here too: this chapter comes before Ch. 17.
//

import SwiftUI

// MARK: Model

enum ALRgt: String, ShelfReagent {
    case na = "Na", h2so4 = "H₂SO₄ / H⁺"
    case socl2 = "SOCl₂", pbr3 = "PBr₃", pi2 = "P/I₂"
    case hcl = "HCl", hbr = "HBr", hi = "HI"
    case lucas = "HCl, ZnCl₂", tscl = "TsCl, pyridine", mscl = "MsCl, pyridine"
    case pcc = "PCC", chromic = "Na₂Cr₂O₇, H₂SO₄", lialh4 = "LiAlH₄"
    case rx = "R–X", kotbu = "KOᵗBu", hio4 = "HIO₄"
    case rohH = "R′OH, H⁺", rohBase = "R′OH, base", dtt = "DTT"
    case hno3 = "HNO₃"

    var id: String { rawValue }
    var label: String { rawValue }
    var isHX: Bool { [.hcl, .hbr, .hi, .lucas].contains(self) }
    var isPX: Bool { [.socl2, .pbr3, .pi2].contains(self) }
    var spoken: String {
        switch self {
        case .na: return "N a, sodium"
        case .h2so4: return "H 2 S O 4, or H plus, acid"
        case .socl2: return "S O C l 2"
        case .pbr3: return "P B r 3"
        case .pi2: return "P and I 2"
        case .hcl: return "H C l"
        case .hbr: return "H B r"
        case .hi: return "H I"
        case .lucas: return "H C l with Z n C l 2, the Lucas reagent"
        case .tscl: return "T s C l with pyridine"
        case .mscl: return "M s C l with pyridine"
        case .pcc: return "P C C"
        case .chromic: return "N a 2 C r 2 O 7 with H 2 S O 4"
        case .lialh4: return "L i A l H 4"
        case .rx: return "R X, an alkyl halide"
        case .kotbu: return "K O tert-butyl"
        case .hio4: return "H I O 4, periodic acid"
        case .rohH: return "R prime O H with H plus"
        case .rohBase: return "R prime O H with base"
        case .dtt: return "D T T"
        case .hno3: return "H N O 3"
        }
    }
}

struct ALRgtRxn: BookReagentItem {
    let id: String
    let start: String           // image names
    let product: String
    let startName: String
    let productName: String
    let reagents: String        // as the book writes them
    let accepted: [[ALRgt]]
    var degree: Int? = nil      // for OH → X: the alcohol's class
    var hints: [ALRgt: String] = [:]   // picking this reagent (as the first step) gets this hint
    let note: String

    func isRight(_ steps: [ALRgt]) -> Bool { accepted.contains(steps) }

    private static let pX = "SOCl₂ for Cl, PBr₃ for Br, P/I₂ for I"
    func hint(_ steps: [ALRgt]) -> String {
        if let first = steps.first, let own = hints[first] { return own }
        let want = accepted[0]
        if let d = degree, let first = steps.first {
            if d < 3 && first.isHX {
                return "HX works best on 3° alcohols, through a carbocation. For a \(d)° alcohol the book uses \(Self.pX)."
            }
            if d == 3 && first.isPX {
                return "For a 3° alcohol the book uses HX: HCl (or the Lucas reagent), HBr or HI. It reacts fast through the 3° carbocation."
            }
            if (first.isHX || first.isPX) && (want[0].isHX || want[0].isPX) {
                return "Right kind of reagent. Now look at which halogen ends up on the carbon."
            }
        }
        if steps.count > 1 && accepted.allSatisfy({ $0.count == 1 }) && accepted.contains([steps[0]]) {
            return "Right first step, and that's all it takes. Drop the extra step."
        }
        return "Not quite. Look at what changed from the \(startName) to the \(productName)."
    }

    /// Reactions that look alike to a student share a family, so a round doesn't give two in a row
    var family: String {
        switch id {
        case "alr-d", "alr-e", "alr-f": return "Cl"
        case "alr-g", "alr-h", "alr-i": return "Br"
        case "alr-j", "alr-k", "alr-l": return "I"
        case "alr-m", "alr-n", "alr-p", "alr-q": return "sulfonate"
        case "alr-u", "alr-v", "alr-x": return "oxidation"
        case "alr-dd", "alr-ee1", "alr-ee2": return "ester"
        case "alr-ff1", "alr-gg": return "thiol"
        case "alr-b", "alr-c", "alr-bb": return "acid"
        default: return id
        }
    }

    private static func hx(_ id: String, _ d: Int, _ rgs: [ALRgt], _ name: String, _ x: String, _ book: String) -> ALRgtRxn {
        let title = name.prefix(1).uppercased() + name.dropFirst()
        let why = d == 3 ? "\(title): 3° alcohols react with HCl, HBr or HI through a carbocation."
                         : "\(title): for 1° and 2° alcohols the book uses \(pX). No carbocation forms, so no rearrangements."
        return ALRgtRxn(id: "alr-" + id, start: "alr-\(id)-sm", product: "alr-\(id)-pr", startName: "\(d)° alcohol",
                        productName: name, reagents: book, accepted: rgs.map { [$0] }, degree: d,
                        hints: [.tscl: "TsCl makes a tosylate, OTs. This product has \(x) on the carbon.",
                                .mscl: "MsCl makes a mesylate, OMs. This product has \(x) on the carbon."],
                        note: why)
    }
    private static func sulf(_ id: String, _ d: Int, _ rg: ALRgt) -> ALRgtRxn {
        let ts = rg == .tscl
        let other: ALRgt = ts ? .mscl : .tscl
        return ALRgtRxn(id: "alr-" + id, start: "alr-\(id)-sm", product: "alr-\(id)-pr", startName: "\(d)° alcohol",
                        productName: ts ? "tosylate" : "mesylate", reagents: ts ? "TsCl\npyridine" : "MsCl\npyridine",
                        accepted: [[rg]], degree: d,
                        hints: [other: ts ? "MsCl makes a mesylate, OMs. This product is OTs: a tosylate."
                                          : "TsCl makes a tosylate, OTs. This product is OMs: a mesylate."],
                        note: (ts ? "Tosylate: tosyl chloride" : "Mesylate: mesyl chloride")
                            + " and pyridine turn the OH into a great leaving group, even better than Cl⁻ or Br⁻. It works for 1° and 2° alcohols; a 3° alcohol is too crowded.")
    }

    private static let tooFar = "Too far. Chromic acid is a strong oxidizer: it takes a 1° alcohol past the aldehyde to the carboxylic acid. Which oxidizer is weak enough to stop?"
    private static let tooWeak = "PCC is too weak to go past the aldehyde. Getting to the carboxylic acid takes a strong oxidizer."
    private static let acidEster = "Base just takes the acid's H to make a salt. Fischer esterification needs acid."

    static let all: [ALRgtRxn] = [
        ALRgtRxn(id: "alr-a", start: "alr-a-sm", product: "alr-a-pr", startName: "alcohol", productName: "alkoxide",
                 reagents: "Na\n(or NaH, K, KH)", accepted: [[.na]],
                 note: "Alkoxide: Na (or NaH, K, KH) takes the H off the O."),
        ALRgtRxn(id: "alr-b", start: "alr-b-sm", product: "alr-b-pr", startName: "two alcohols", productName: "ether",
                 reagents: "H₂SO₄", accepted: [[.h2so4]],
                 note: "Ether: with H₂SO₄, two alcohols lose a water molecule (−H₂O) and join through the O."),
        ALRgtRxn(id: "alr-c", start: "alr-c-sm", product: "alr-c-pr", startName: "alcohol", productName: "alkene",
                 reagents: "H₂SO₄", accepted: [[.h2so4], [.tscl, .kotbu], [.mscl, .kotbu]],
                 hints: [.kotbu: "OH⁻ is a poor leaving group, so a base can't push it off. Dehydration with acid (H₂SO₄) turns the OH into water, which leaves."],
                 note: "Alkene: H₂SO₄ turns the OH into H₂O, a good leaving group, and the alcohol loses water (dehydration)."),
        // d–l) OH to halide (Table 2)
        hx("d", 1, [.socl2], "alkyl chloride", "Cl", "SOCl₂"),
        hx("e", 2, [.socl2], "alkyl chloride", "Cl", "SOCl₂"),
        hx("f", 3, [.hcl, .lucas], "alkyl chloride", "Cl", "HCl or Lucas reagent (HCl, ZnCl₂)"),
        hx("g", 1, [.pbr3], "alkyl bromide", "Br", "PBr₃"),
        hx("h", 2, [.pbr3], "alkyl bromide", "Br", "PBr₃"),
        hx("i", 3, [.hbr], "alkyl bromide", "Br", "HBr"),
        hx("j", 1, [.pi2], "alkyl iodide", "I", "P/I₂"),
        hx("k", 2, [.pi2], "alkyl iodide", "I", "P/I₂"),
        hx("l", 3, [.hi], "alkyl iodide", "I", "HI"),
        // m–q) sulfonates: 1° and 2° only (a 3° alcohol is too crowded; out of the book since December 2026)
        sulf("m", 1, .tscl), sulf("n", 2, .tscl),
        sulf("p", 1, .mscl), sulf("q", 2, .mscl),
        // s) Williamson, t) E2
        ALRgtRxn(id: "alr-s", start: "alr-s-sm", product: "alr-s-pr", startName: "alkoxide", productName: "ether",
                 reagents: "R–X", accepted: [[.rx]],
                 note: "Williamson ether synthesis: the alkoxide attacks the alkyl halide (SN2), and X⁻ leaves."),
        ALRgtRxn(id: "alr-t", start: "alr-t-sm", product: "alr-t-pr", startName: "alkyl halide", productName: "alkene",
                 reagents: "KOᵗBu", accepted: [[.kotbu]],
                 hints: [.h2so4: "Acid dehydrates an alcohol. This starts from an alkyl halide: X is already a good leaving group, so a strong, bulky base does an E2."],
                 note: "E2 elimination: a strong base like KOᵗBu takes the H as the X leaves."),
        // u, v, x) oxidation
        ALRgtRxn(id: "alr-u", start: "alr-u-sm", product: "alr-u-pr", startName: "1° alcohol", productName: "aldehyde",
                 reagents: "PCC", accepted: [[.pcc]], hints: [.chromic: tooFar],
                 note: "Aldehyde: PCC is a weak oxidizer. It does the first oxidation (−2 H) and stops at the aldehyde."),
        ALRgtRxn(id: "alr-v", start: "alr-v-sm", product: "alr-v-pr", startName: "2° alcohol", productName: "ketone",
                 reagents: "PCC", accepted: [[.pcc], [.chromic]],
                 note: "Ketone: a 2° alcohol loses two H atoms. PCC or chromic acid both work: a ketone can't be oxidized further."),
        ALRgtRxn(id: "alr-x", start: "alr-x-sm", product: "alr-x-pr", startName: "1° alcohol", productName: "carboxylic acid",
                 reagents: "Na₂Cr₂O₇\nH₂SO₄", accepted: [[.chromic], [.chromic, .chromic], [.pcc, .chromic]],
                 hints: [.pcc: tooWeak],
                 note: "Carboxylic acid: chromic acid (Na₂Cr₂O₇ + H₂SO₄) is a strong oxidizer. The 1° alcohol goes to the aldehyde, and on to the acid."),
        // aa) reduction of an alcohol
        ALRgtRxn(id: "alr-aa", start: "alr-aa-sm", product: "alr-aa-pr", startName: "2° alcohol", productName: "alkane",
                 reagents: "1) TsCl, pyridine\n2) LiAlH₄", accepted: [[.tscl, .lialh4], [.mscl, .lialh4]],
                 hints: [.lialh4: "OH⁻ is a poor leaving group: LiAlH₄ can't push it off. First turn the OH into a good leaving group."],
                 note: "Alkane: TsCl turns the OH into a tosylate, then LiAlH₄'s H⁻ pushes the OTs off. The OH is replaced by H."),
        // bb) pinacol, cc) periodic acid
        ALRgtRxn(id: "alr-bb", start: "alr-bb-sm", product: "alr-bb-pr", startName: "pinacol", productName: "pinacolone",
                 reagents: "H⁺", accepted: [[.h2so4]],
                 hints: [.hio4: "HIO₄ cuts a diol's C–C bond into two carbonyls. Here the carbons stay joined: a methyl moved over."],
                 note: "Pinacol rearrangement: H⁺ makes one OH leave as water, a methyl shifts to the carbocation, and the other OH becomes C=O."),
        ALRgtRxn(id: "alr-cc", start: "alr-cc-sm", product: "alr-cc-pr", startName: "diol", productName: "ketone + aldehyde",
                 reagents: "HIO₄", accepted: [[.hio4]],
                 hints: [.h2so4: "Acid would rearrange the diol (pinacol). Here the C–C bond between the OH carbons is cut."],
                 note: "Periodic acid cleavage: HIO₄ cuts the C–C bond between the two OH carbons. Each becomes a C=O."),
        // dd, ee) esters
        ALRgtRxn(id: "alr-dd", start: "alr-ee-acid", product: "alr-dd-pr", startName: "carboxylic acid", productName: "ester",
                 reagents: "R′OH, H⁺", accepted: [[.rohH], [.socl2, .rohBase], [.socl2, .rohH]],
                 hints: [.rohBase: acidEster],
                 note: "Fischer esterification: with H⁺, the acid's OH and the alcohol's H leave as water, and OR′ takes the OH's place."),
        ALRgtRxn(id: "alr-ee1", start: "alr-ee-acid", product: "alr-ee-cl", startName: "carboxylic acid", productName: "acid chloride",
                 reagents: "SOCl₂", accepted: [[.socl2]],
                 hints: [.hcl: "HCl won't swap a carboxylic acid's OH for Cl. Thionyl chloride does."],
                 note: "Acid chloride: thionyl chloride swaps the acid's OH for Cl."),
        ALRgtRxn(id: "alr-ee2", start: "alr-ee-cl", product: "alr-ee-pr", startName: "acid chloride", productName: "ester",
                 reagents: "R′OH, base", accepted: [[.rohBase], [.rohH]],
                 note: "Ester: the alcohol R′OH replaces the Cl. The base picks up the HCl that's given off."),
        // ff, gg) thiols
        ALRgtRxn(id: "alr-ff1", start: "alr-ff-ss", product: "alr-ff-sh", startName: "disulfide", productName: "thiol",
                 reagents: "DTT (reduction)", accepted: [[.dtt]],
                 note: "Thiols: reduction (with DTT) breaks the S–S bond, giving two R–SH."),
        ALRgtRxn(id: "alr-gg", start: "alr-gg-sm", product: "alr-gg-pr", startName: "thiol", productName: "sulfonic acid",
                 reagents: "HNO₃", accepted: [[.hno3]],
                 hints: [.pcc: "PCC is a weak oxidizer, used for alcohols. A sulfonic acid takes a strong oxidizer."],
                 note: "Sulfonic acid: HNO₃ is a strong oxidizer. It adds three O's to the S."),
    ]
}

// MARK: Game

/// Ch. 14's Name the Reagents: the shared BookReagentsGame with this chapter's shelf and reactions
struct AlcoholReagentsView: View {
    static let reagentSet = BookReagentSet(setID: "reagents-alcohol", title: "Name the Reagents: Alcohols",
                                    chapterURL: AlcoholBuildView.chapterURL,
                                    linkLabel: "Review the Ch. 14 summary in the free textbook", items: ALRgtRxn.all)
    static var setID: String { reagentSet.setID }
    static var keys: [String] { reagentSet.keys }

    var body: some View { BookReagentsGame(set: Self.reagentSet) }
}

// MARK: Reaction Tiles (Ch. 14)

extension TilePile {
    /// Ch. 14: products the book draws alike (the two esters, the two ethers, the two alkenes) never share a pile
    static var alcohol: TilePile {
        .bookReactions(id: "rxn-tiles-ch14", title: "Reaction Tiles: Ch. 14", chapter: "Ch. 14", set: AlcoholReagentsView.reagentSet,
                       sameProduct: ["alr-dd-pr": "ester", "alr-ee-pr": "ester", "alr-b-pr": "ether", "alr-s-pr": "ether",
                                     "alr-c-pr": "alkene", "alr-t-pr": "alkene"])
    }
}
