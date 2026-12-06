//
//  Ch15ReagentsView.swift
//  Organic Games
//
//  Organic Games Plus: Name the Reagents and Reaction Tiles for Ch. 15 (ethers, epoxides, sulfides). The 15.11
//  reaction summary's drawn reactions (d, j, l, m–s) and the answer key to 15.2–15.5 (p. 668), cut from the book
//  (Tools/book_ch15_rxn_cut.py → Ch15Rxn/c15-*). Left out: the summary reactions drawn with general R groups
//  (a, c, f, g, h, i, k) and 15.11 b (its product is a general OR; 15.2's ethyl isopropyl ether is the same reaction).
//  Added at Dr. Wallace's word ("generic ones might be OK, depends on the situation"): the general-R reactions that are
//  the book's only example of their reaction: c (ether from two alcohols), f (dialkyl ether cleavage), h
//  (autooxidation) and i (thiol → thiolate → sulfide). a, b and g stay out: 15.2 and 15.3 have them with real molecules.
//  Every right way to the product is taken: the epoxide also by bromohydrin + NaOH, the trans diol also by MCPBA then
//  acid or base, and 15.5 A's diol also by NaOH (hydroxide in water gives the same diol). Built 2026-12-05.
//

import SwiftUI

enum A15Rgt: String, ShelfReagent {
    case na = "Na", socl2 = "SOCl₂", h2so4 = "H₂SO₄"
    case hgetoh = "Hg(OAc)₂, EtOH", hgh2o = "Hg(OAc)₂, H₂O", nabh4 = "NaBH₄"
    case mcpba = "MCPBA, CCl₄", rco3h = "RCO₃H, H₂O"
    case br2h2o = "Br₂, H₂O", br2ccl4 = "Br₂, CCl₄", naoh = "NaOH"
    case hbr = "HBr", h3o = "H₃O⁺", hmeoh = "H⁺, CH₃OH", naome = "NaOCH₃, CH₃OH"
    case mgbr = "CH₃MgBr", ch3br = "CH₃Br", h2o2 = "H₂O₂"
    case hi = "HI", o2 = "O₂", rx = "R–X"

    var id: String { rawValue }
    var label: String { rawValue }
    var spoken: String {
        switch self {
        case .na: return "sodium metal"
        case .socl2: return "S O C l 2, thionyl chloride"
        case .h2so4: return "H 2 S O 4"
        case .hgetoh: return "mercuric acetate in ethanol"
        case .hgh2o: return "mercuric acetate in water"
        case .nabh4: return "N a B H 4"
        case .mcpba: return "M C P B A in C C l 4"
        case .rco3h: return "peroxyacid in water"
        case .br2h2o: return "B r 2 in water"
        case .br2ccl4: return "B r 2 in C C l 4"
        case .naoh: return "N a O H"
        case .hbr: return "H B r"
        case .h3o: return "H 3 O plus"
        case .hmeoh: return "acid in methanol"
        case .naome: return "sodium methoxide in methanol"
        case .mgbr: return "C H 3 M g B r"
        case .ch3br: return "C H 3 B r"
        case .h2o2: return "hydrogen peroxide"
        case .hi: return "H I"
        case .o2: return "O 2, oxygen"
        case .rx: return "R X, an alkyl halide"
        }
    }
}

struct C15Rxn: BookReagentItem {
    let id: String
    let start: String
    let product: String
    let startName: String
    let productName: String
    let reagents: String
    let accepted: [[A15Rgt]]
    var hints: [A15Rgt: String] = [:]          // picking this reagent (as the first step) gets this hint
    var stepHints: [[A15Rgt]: String] = [:]    // a whole wrong answer that deserves its own hint
    let note: String
    let family: String

    func isRight(_ steps: [A15Rgt]) -> Bool { accepted.contains(steps) }

    func hint(_ steps: [A15Rgt]) -> String {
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
                          _ ok: [[A15Rgt]], family: String, hints: [A15Rgt: String] = [:],
                          stepHints: [[A15Rgt]: String] = [:], _ note: String) -> C15Rxn {
        C15Rxn(id: "c15-" + k, start: "c15-" + sm, product: "c15-" + pr, startName: smName, productName: prName,
               reagents: book, accepted: ok, hints: hints, stepHints: stepHints, note: note, family: family)
    }

    private static let inCCl4 = "In CCl₄, bromide opens the bromonium ion: two Br's. With water, water opens it: a Br and an OH."
    private static let wetPeracid = "In water, the epoxide opens right away to the diol. Keep the water out: MCPBA in CCl₄."
    private static let baseSide = "Methoxide (a strong base) attacks the less hindered carbon. Here the OCH₃ is on the more substituted carbon: that takes acid."
    private static let makeEpoxide = [[A15Rgt.mcpba], [.br2h2o, .naoh]]
    /// Bases strong enough for a thiol's S–H (more acidic than an alcohol's O–H), and the alkyl halides
    private static let thiolBases: [A15Rgt] = [.naoh, .na, .naome]
    private static let alkylHalides: [A15Rgt] = [.rx, .ch3br]

    static let all: [C15Rxn] = [
        // 15.11 summary
        c("d", "d-alcohol", "3° alcohol", "d-alkene", "alkene", "H₂SO₄", [[.h2so4]], family: "dehyd",
          hints: [.h3o: "Dilute acid in water favors adding water, not losing it. Dehydration takes H₂SO₄."],
          "Alkene: H₂SO₄ protonates the OH, water leaves (a 3° carbocation), and loss of H⁺ gives the more substituted C=C."),
        c("j", "j-dms", "dimethyl sulfide", "j-sulfonium", "sulfonium salt", "H₃C–Br", [[.ch3br]], family: "sulfur",
          "Sulfonium salt: sulfur's lone pair pushes out the Br (SN2). Sulfur is a great nucleophile."),
        c("l1", "l-dms", "dimethyl sulfide", "l-dmso", "DMSO", "H₂O₂", [[.h2o2]], family: "sulfur",
          "Sulfoxide (DMSO): hydrogen peroxide puts one O on the sulfur."),
        c("l2", "l-dmso", "DMSO", "l-sulfone", "sulfone", "H₂O₂", [[.h2o2]], family: "sulfur",
          "Sulfone: a second H₂O₂ puts another O on the sulfur."),
        c("l3", "l-dms", "dimethyl sulfide", "l-sulfone", "sulfone", "1) H₂O₂\n2) H₂O₂", [[.h2o2, .h2o2]], family: "sulfur",
          "Sulfone: two oxidations with H₂O₂, one O each (through DMSO)."),
        c("m", "m-alkene", "ring alkene", "m-epoxide", "epoxide", "MCPBA, CCl₄", makeEpoxide, family: "epox-make",
          hints: [.rco3h: wetPeracid, .br2ccl4: inCCl4],
          "Epoxide: the peroxyacid gives one O to both carbons at once. (Or make the bromohydrin with Br₂, H₂O and close it with NaOH.)"),
        c("n", "n-alkene", "ring alkene", "n-bromohydrin", "bromohydrin", "Br₂, H₂O", [[.br2h2o]], family: "halohydrin",
          hints: [.br2ccl4: inCCl4],
          "Bromohydrin: Br₂ makes a bromonium ion, and water opens it at the more substituted carbon (OH there, Br anti)."),
        c("o", "o-bromohydrin", "bromohydrin", "o-epoxide", "epoxide", "NaOH", [[.naoh]], family: "epox-make",
          "Epoxide: NaOH takes the OH's H, and the O⁻ pushes out the neighboring Br from the back (an SN2 inside the molecule)."),
        c("p", "p-epoxide", "ring epoxide", "p-bromo", "bromo alcohol", "HBr", [[.hbr]], family: "epox-open",
          "Bromo alcohol: H⁺ goes on the O, and Br⁻ attacks the more substituted carbon of the triangle, from the back."),
        c("q", "q-alkene", "ring alkene", "q-diol", "trans diol", "RCO₃H, H₂O",
          [[.rco3h], [.mcpba, .h3o], [.mcpba, .naoh]], family: "epox-open",
          hints: [.br2ccl4: inCCl4],
          "trans diol: the peroxyacid makes the epoxide, and water opens it from the back side, so the two OH's end up trans."),
        c("r", "r-epoxide", "dimethyl epoxide", "r-product", "ether alcohol", "H⁺, CH₃OH", [[.hmeoh]], family: "epox-open",
          hints: [.naome: baseSide],
          "Ether alcohol: H⁺ goes on the O, and methanol (a weak nucleophile) attacks the more substituted carbon of the triangle."),
        c("s", "s-epoxide", "dimethyl epoxide", "s-product", "alcohol", "1) CH₃MgBr\n2) H₃O⁺", [[.mgbr, .h3o]], family: "grig",
          "Alcohol, one carbon longer: the Grignard (a strong nucleophile) attacks the less hindered carbon of the triangle, and acid protonates the O⁻."),
        // general-R reactions (the book's only examples)
        c("c", "c-alcohols", "two alcohols", "c-ether", "ether", "H₂SO₄", [[.h2so4]], family: "dehyd",
          hints: [.h3o: "Dilute acid in water won't drive off water. Making the ether takes H₂SO₄."],
          "Ether: H₂SO₄ protonates one OH, and the other alcohol's O pushes out water (SN2). Works for simple 1° alcohols; hotter, they make alkenes instead."),
        c("f", "f-ether", "dialkyl ether", "f-halides", "alkyl halides", "2 HX (X = Br, I)", [[.hbr], [.hi]], family: "cleave",
          "Two alkyl halides: H⁺ goes on the O and X⁻ pushes out an alcohol; that alcohol reacts with more HX, so both R's end up as R–X, plus water."),
        c("h", "h-ether", "ether", "h-peroxides", "peroxides", "O₂ (slow)", [[.o2]], family: "sulfur-o",
          "Peroxides: O₂ slowly takes the H next to the ether O (a radical reaction). Old ether bottles collect explosive hydroperoxides and peroxides."),
        c("i1", "i-thiol", "thiol", "i-thiolate", "thiolate", "NaOH", thiolBases.map { [$0] }, family: "thiol",
          "Thiolate: a thiol is more acidic than an alcohol (S–H is weaker than O–H), so even NaOH takes its H."),
        c("i2", "i-thiolate", "thiolate", "i-sulfide", "sulfide", "R–X", alkylHalides.map { [$0] }, family: "thiol",
          "Sulfide: the thiolate is a great nucleophile and pushes out the halide (SN2)."),
        c("i3", "i-thiol", "thiol", "i-sulfide", "sulfide", "1) NaOH\n2) R–X",
          thiolBases.flatMap { b in alkylHalides.map { [b, $0] } }, family: "thiol",
          hints: [.rx: "A neutral thiol is a slow nucleophile. First make the thiolate: take the S–H's H with a base."],
          "Sulfide: a base takes the S–H's H, and the thiolate pushes out the halide (SN2), like a Williamson ether synthesis."),
        // 15.2) toward ethyl isopropyl ether
        c("2a", "2-ethanol", "ethanol", "2-chloroethane", "chloroethane", "SOCl₂", [[.socl2]], family: "alcohol",
          "Alkyl chloride: SOCl₂ swaps the OH for Cl, ready for a Williamson ether synthesis."),
        c("2b", "2-ipr-oh", "isopropanol", "2-ipr-o", "alkoxide", "Na", [[.na]], family: "alcohol",
          hints: [.naoh: "Hydroxide is too weak a base to take most of an alcohol's H. Sodium metal does it (H₂ bubbles off)."],
          "Alkoxide: sodium metal takes the OH's H, and H₂ gas leaves."),
        c("2c", "2-propene", "propene", "2-ether", "ethyl isopropyl ether", "1) Hg(OAc)₂ in EtOH\n2) NaBH₄", [[.hgetoh, .nabh4]], family: "hg",
          hints: [.hgh2o: "In water you get an alcohol. For an ethyl ether, ethanol has to be the nucleophile."],
          "Ether: ethanol adds Markovnikov (OEt on the middle carbon) with no rearrangements, and NaBH₄ takes off the Hg."),
        // 15.3) phenyl ether cleavage
        c("3", "3-ether", "aryl ether", "3-products", "phenol + alkyl bromide", "HBr", [[.hbr]], family: "cleave",
          "Phenol + alkyl bromide: H⁺ goes on the O, and Br⁻ attacks the alkyl carbon. It can't attack the ring carbon, so the phenol is left."),
        // 15.4) two ways to the epoxide
        c("4a", "4-hexene", "cis-3-hexene", "4-epoxide", "epoxide", "MCPBA in CCl₄", makeEpoxide, family: "epox-make",
          hints: [.rco3h: wetPeracid, .br2ccl4: inCCl4],
          "Epoxide: MCPBA gives one O to both carbons at once. Or make the bromohydrin (Br₂, H₂O) and close it with NaOH."),
        c("4b", "4-hexene", "cis-3-hexene", "4-bromohydrin", "bromohydrin", "Br₂ in H₂O", [[.br2h2o]], family: "halohydrin",
          hints: [.br2ccl4: inCCl4],
          "Bromohydrin: Br₂ makes a bromonium ion, and water opens it: a Br and an OH on neighboring carbons."),
        c("4c", "4-bromohydrin", "bromohydrin", "4-epoxide", "epoxide", "OH⁻", [[.naoh]], family: "epox-make",
          "Epoxide: hydroxide takes the OH's H, and the O⁻ pushes out the neighboring Br (SN2)."),
        // 15.5) one epoxide, four reagents
        c("5a", "5-epoxide", "diethyl epoxide", "5-diol", "diol", "H⁺, H₂O", [[.h3o], [.naoh]], family: "epox-open",
          "Diol: water opens the protonated epoxide at the more substituted carbon. (Hydroxide in water gives the same diol.)"),
        c("5b", "5-epoxide", "diethyl epoxide", "5-ether", "ether alcohol", "H⁺, CH₃OH", [[.hmeoh]], family: "epox-open",
          hints: [.naome: baseSide],
          "Ether alcohol: H⁺ goes on the O, and methanol attacks the more substituted carbon of the triangle."),
        c("5c", "5-epoxide", "diethyl epoxide", "5-bromo", "bromo alcohol", "HBr", [[.hbr]], family: "epox-open",
          "Bromo alcohol: H⁺ goes on the O, and Br⁻ attacks the more substituted carbon of the triangle."),
        c("5d", "5-epoxide", "diethyl epoxide", "5-alcohol", "3° alcohol", "1) CH₃MgBr\n2) H₃O⁺", [[.mgbr, .h3o]], family: "grig",
          "3° alcohol, one carbon longer: the Grignard attacks the less hindered CH₂ of the triangle, and acid protonates the O⁻."),
    ]
}

/// Ch. 15's Name the Reagents: the shared BookReagentsGame with this chapter's shelf and reactions
struct Ch15ReagentsView: View {
    static let chapterURL = URL(string: "https://organicchemistryguide.com/ether-epoxide-sulfide-reaction-summary/")!
    static let reagentSet = BookReagentSet(setID: "reagents-ch15", title: "Name the Reagents: Ch. 15",
                                           chapterURL: chapterURL,
                                           linkLabel: "Review the Ch. 15 summary in the free textbook", items: C15Rxn.all)
    static var setID: String { reagentSet.setID }
    static var keys: [String] { reagentSet.keys }

    var body: some View { BookReagentsGame(set: Self.reagentSet) }
}

extension TilePile {
    /// Ch. 15: 1-methylcyclopentene oxide is drawn twice (15.11 m and o); those never share a pile
    static var ch15: TilePile {
        .bookReactions(id: "rxn-tiles-ch15", title: "Reaction Tiles: Ch. 15", chapter: "Ch. 15", set: Ch15ReagentsView.reagentSet,
                       sameProduct: ["c15-m-epoxide": "mcp-oxide", "c15-o-epoxide": "mcp-oxide"])
    }
}
