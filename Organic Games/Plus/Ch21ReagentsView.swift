//
//  Ch21ReagentsView.swift
//  Organic Games
//
//  Organic Games Plus: Name the Reagents and Reaction Tiles for Ch. 21 (aromatic reactions). The reactions of the
//  book's 21.18 summary, drawn from the book (Tools/book_ch21_rxn_cut.py → Ch21Rxn/c21-*). Left out: f/g (the
//  directors, which Director Blitz drills) and s–u (Gilman reagents, which Ch. 13's games have). Sulfonation (e) and
//  the Sandmeyer route (m) are each split in two, and the four Sandmeyer-like reactions (n) are one item each.
//  Built 2026-12-04 at Dr. Wallace's request.
//

import SwiftUI

enum A21Rgt: String, ShelfReagent {
    case br2 = "Br₂, FeBr₃", cl2 = "Cl₂, AlCl₃", i2 = "I₂, HNO₃"
    case nitr = "HNO₃, H₂SO₄", so3 = "SO₃, H₂SO₄", desulf = "H⁺, H₂O, heat"
    case rcl = "R–Cl, AlCl₃", rcocl = "RCOCl, AlCl₃", gk = "CO, HCl, AlCl₃, CuCl"
    case clem = "Zn(Hg), HCl", fe = "Fe, HCl", oh = "OH⁻"
    case nano2 = "NaNO₂, HCl", cux = "CuX", h3o = "H₃O⁺ / H⁺"
    case hbf4 = "HBF₄", ki = "KI", h3po2 = "H₃PO₂"
    case accl = "CH₃COCl", nh3 = "NH₃, heat, pressure", nanh2 = "NaNH₂, NH₃"
    case cl2hv = "Cl₂, heat or hν", h2 = "H₂, metal, 1000 psi", birch = "Na, NH₃, CH₃OH"
    case kmno4 = "KMnO₄", nbs = "Br₂, hν or NBS", cr = "Na₂Cr₂O₇, H₂SO₄"

    var id: String { rawValue }
    var label: String { rawValue }
    var spoken: String {
        switch self {
        case .br2: return "B r 2, F e B r 3"
        case .cl2: return "C l 2, A l C l 3"
        case .i2: return "I 2, H N O 3"
        case .nitr: return "H N O 3, H 2 S O 4"
        case .so3: return "S O 3, H 2 S O 4, fuming sulfuric acid"
        case .desulf: return "H plus, H 2 O, heat"
        case .rcl: return "R C l, A l C l 3"
        case .rcocl: return "R C O C l, an acid chloride, A l C l 3"
        case .gk: return "C O, H C l, A l C l 3, C u C l"
        case .clem: return "Z n, H g, H C l"
        case .fe: return "F e, H C l"
        case .oh: return "O H minus"
        case .nano2: return "N a N O 2, H C l"
        case .cux: return "C u X"
        case .h3o: return "H 3 O plus, acid"
        case .hbf4: return "H B F 4"
        case .ki: return "K I"
        case .h3po2: return "H 3 P O 2"
        case .accl: return "C H 3 C O C l, acetyl chloride"
        case .nh3: return "N H 3, heat, pressure"
        case .nanh2: return "N a N H 2 in N H 3"
        case .cl2hv: return "C l 2 with heat or light"
        case .h2: return "H 2 with a metal catalyst, 1000 p s i"
        case .birch: return "N a, N H 3, C H 3 O H"
        case .kmno4: return "K M n O 4"
        case .nbs: return "B r 2 with light, or N B S"
        case .cr: return "N a 2 C r 2 O 7, H 2 S O 4"
        }
    }
}

struct C21Rxn: BookReagentItem {
    let id: String
    let start: String
    let product: String
    let startName: String
    let productName: String
    let reagents: String
    let accepted: [[A21Rgt]]
    var hints: [A21Rgt: String] = [:]   // picking this reagent (as the first step) gets this hint
    let note: String
    let family: String

    func isRight(_ steps: [A21Rgt]) -> Bool { accepted.contains(steps) }

    func hint(_ steps: [A21Rgt]) -> String {
        if let first = steps.first, let own = hints[first] { return own }
        if !steps.isEmpty, accepted.contains(where: { $0.count > steps.count && Array($0.prefix(steps.count)) == steps }) {
            return "Right start. What step comes next?"
        }
        if steps.count > 1 && accepted.allSatisfy({ $0.count == 1 }) && accepted.contains([steps[0]]) {
            return "Right first step, and that's all it takes. Drop the extra step."
        }
        return "Not quite. Look at what changed from the \(startName) to the \(productName)."
    }

    private static func c(_ k: String, _ sm: String, _ pr: String, _ book: String, _ ok: [[A21Rgt]], family: String,
                          start: String? = nil, hints: [A21Rgt: String] = [:], _ note: String) -> C21Rxn {
        C21Rxn(id: "c21-" + k, start: start ?? "c21-\(k)-sm", product: "c21-\(k)-pr", startName: sm, productName: pr,
               reagents: book, accepted: ok, hints: hints, note: note, family: family)
    }

    private static let sideChain = "With light, Br goes on the side chain, next to the ring. Benzene has no side chain: putting Br on the ring takes FeBr₃."
    private static let ringNotChain = "FeBr₃ puts Br on the ring. This Br went on the side chain, next to the ring: that takes light (or NBS)."
    private static let copper = "Copper salts (CuX) give Cl, Br or CN."

    static let all: [C21Rxn] = [
        // a–e) electrophilic aromatic substitution
        c("a", "benzene", "bromobenzene", "Br₂\nFeBr₃", [[.br2]], family: "eas",
          hints: [.cl2: "Cl₂ puts on Cl. This ring got Br.", .nbs: sideChain],
          "Bromobenzene: FeBr₃ makes Br₂ a strong enough electrophile, Br⁺, to attack the ring. H⁺ leaves."),
        c("b", "benzene", "chlorobenzene", "Cl₂\nAlCl₃", [[.cl2]], family: "eas",
          hints: [.br2: "Br₂ puts on Br. This ring got Cl.",
                  .cl2hv: "With heat or light, Cl₂ adds to all three C=C's. To swap one H for Cl, it takes AlCl₃."],
          "Chlorobenzene: AlCl₃ makes Cl⁺ from Cl₂, the ring attacks it, and H⁺ leaves."),
        c("c", "benzene", "iodobenzene", "I₂\nHNO₃", [[.i2]], family: "eas",
          hints: [.ki: "KI swaps a diazonium group for I. From benzene itself, I₂ needs HNO₃ to make I⁺."],
          "Iodobenzene: HNO₃ oxidizes I₂ to I⁺, the ring attacks it, and H⁺ leaves."),
        c("d", "benzene", "nitrobenzene", "HNO₃\nH₂SO₄", [[.nitr]], family: "eas",
          hints: [.i2: "That's for iodination. This ring got NO₂."],
          "Nitrobenzene: H₂SO₄ turns HNO₃ into the nitronium ion, NO₂⁺, and the ring attacks it."),
        c("e", "benzene", "benzenesulfonic acid", "SO₃, H₂SO₄\n(fuming sulfuric acid)", [[.so3]], family: "eas",
          hints: [.desulf: "That's the reverse: dilute acid and heat take SO₃H off. Putting it on takes fuming sulfuric acid."],
          "Benzenesulfonic acid: SO₃ in fuming sulfuric acid is the electrophile. The reaction can be reversed."),
        c("e2", "benzenesulfonic acid", "benzene", "H⁺, heat\nH₂O", [[.desulf]], family: "eas-reverse",
          hints: [.so3: "SO₃ puts SO₃H on. Here it comes off: dilute acid, water and heat.",
                  .h3o: "Close: it also takes heat. Sulfonation runs backward in hot, dilute acid."],
          "Benzene: in hot, dilute acid, sulfonation runs backward and the SO₃H comes off as H₂SO₄."),
        // h–k) Friedel-Crafts, Gattermann–Koch, Clemmensen
        c("h", "benzene", "alkylbenzene", "(CH₃)₂CHCl\nAlCl₃", [[.rcl]], family: "fc",
          hints: [.rcocl: "An acid chloride adds an acyl group, with a C=O. This new group has no C=O."],
          "Isopropylbenzene: AlCl₃ pulls Cl⁻ off the alkyl chloride, and the ring attacks the carbocation (Friedel-Crafts alkylation)."),
        c("i", "toluene", "aryl ketone", "CH₃CH₂COCl\nAlCl₃", [[.rcocl]], family: "fc",
          hints: [.rcl: "R–Cl adds an alkyl group, with no C=O. This new group has a C=O: it takes an acid chloride."],
          "Aryl ketone: AlCl₃ makes the acylium ion, RC≡O⁺, and the ring attacks it (Friedel-Crafts acylation). CH₃ directs it para."),
        c("j", "benzene", "benzaldehyde", "CO, HCl\nAlCl₃, CuCl", [[.gk]], family: "fc",
          hints: [.rcocl: "It would take formyl chloride, HCOCl, which doesn't keep. CO and HCl make it right in the flask."],
          "Benzaldehyde: CO and HCl act like formyl chloride, HCOCl, and add CHO to the ring (Gattermann–Koch formylation)."),
        c("k", "acetophenone", "ethylbenzene", "Zn(Hg)\nHCl(aq)", [[.clem]], family: "reduce",
          hints: [.h2: "H₂ at 1000 psi with a metal would reduce the ring too.",
                  .birch: "A Birch reduction reduces the ring. Here only the C=O became CH₂."],
          "Ethylbenzene: zinc amalgam in HCl turns the C=O into CH₂ (Clemmensen reduction)."),
        // l–n) anilines and diazonium salts
        c("l", "nitrobenzene", "aniline", "1) Fe, HCl\n2) OH⁻", [[.fe, .oh]], family: "amine",
          hints: [.clem: "Zn(Hg), HCl reduces a ketone's C=O. The book reduces NO₂ with Fe and HCl."],
          "Aniline: Fe and HCl reduce NO₂ to NH₃⁺, and OH⁻ takes off the extra H⁺ to give NH₂."),
        c("m", "aniline", "diazonium salt", "NaNO₂, HCl", [[.nano2]], family: "diazonium",
          "Diazonium salt: NaNO₂ and HCl make nitrous acid, which turns NH₂ into N₂⁺."),
        c("m2", "diazonium salt", "aryl halide or nitrile", "CuX\nX = CN, Br, Cl", [[.cux]], family: "sandmeyer",
          hints: [.ki: "KI gives only Ar–I. To put on Cl, Br or CN, it takes a copper salt."],
          "Aryl halide or nitrile: a copper salt, CuX, swaps N₂ for X = Cl, Br or CN (Sandmeyer reaction)."),
        c("n-oh", "diazonium salt", "phenol", "H₃O⁺", [[.h3o]], family: "sandmeyer", start: "c21-m2-sm",
          hints: [.oh: "OH⁻ isn't used here. The book adds water with acid: H₃O⁺."],
          "Phenol: water in acid swaps N₂ for OH."),
        c("n-f", "diazonium salt", "aryl fluoride", "HBF₄", [[.hbf4]], family: "sandmeyer", start: "c21-m2-sm",
          hints: [.cux: copper + " F takes HBF₄."],
          "Aryl fluoride: HBF₄ swaps N₂ for F."),
        c("n-i", "diazonium salt", "aryl iodide", "KI", [[.ki]], family: "sandmeyer", start: "c21-m2-sm",
          hints: [.cux: copper + " Iodide needs no copper: KI.", .i2: "I₂ with HNO₃ iodinates benzene. A diazonium only needs I⁻: KI."],
          "Aryl iodide: iodide, I⁻, swaps out N₂. No copper needed."),
        c("n-h", "diazonium salt", "benzene (Ar–H)", "H₃PO₂", [[.h3po2]], family: "sandmeyer", start: "c21-m2-sm",
          hints: [.h3o: "Water in acid gives Ar–OH. This product got an H: H₃PO₂."],
          "Ar–H: H₃PO₂ swaps N₂ for H. Useful for taking off an NH₂ once it has done its directing."),
        // o, p) amides
        c("o", "aniline", "acetanilide", "CH₃COCl", [[.accl]], family: "amide",
          hints: [.rcocl: "With AlCl₃ the acyl group would go on the ring. Here it goes on the N, and the amine needs no AlCl₃."],
          "N-phenylacetamide: the NH₂ attacks the acid chloride's C=O and Cl leaves. The amide is a good o,p-director, even in acid."),
        c("p", "amide", "aniline", "1) H₃O⁺\n2) OH⁻", [[.h3o, .oh]], family: "amide",
          "Amine: acid and water break the amide C–N bond, and OH⁻ takes the extra H⁺ off the NH₃⁺."),
        // q, r) nucleophilic aromatic substitution
        c("q", "2,4-dinitrochlorobenzene", "2,4-dinitroaniline", "2 NH₃\nheat, pressure", [[.nh3]], family: "snar",
          hints: [.nanh2: "NaNH₂ goes through benzyne and can put NH₂ at two spots. With two NO₂ groups, NH₃ adds and Cl leaves from the same carbon."],
          "2,4-Dinitroaniline: NH₃ adds to the carbon with Cl, the NO₂ groups hold the negative charge, and Cl⁻ leaves (addition–elimination)."),
        c("r", "aryl bromide", "anilines", "Na⁺NH₂⁻\nNH₃, -33 °C", [[.nanh2]], family: "snar",
          hints: [.nh3: "NH₃ only works when NO₂ groups pull on the ring. This ring has none: it takes NaNH₂ (benzyne)."],
          "Two anilines: NH₂⁻ pulls off H and Br leaves, giving benzyne. NH₂⁻ then adds to either end of the triple bond."),
        // v–x) addition and reduction of the ring
        c("v", "benzene", "hexachlorocyclohexane", "3 Cl₂\nheat, pressure or hν", [[.cl2hv]], family: "ring-add",
          hints: [.cl2: "With AlCl₃, Cl₂ swaps one H for Cl. This product added six Cl's: it takes heat and pressure, or light."],
          "Hexachlorocyclohexane: with heat or light, three Cl₂ add across all three C=C's."),
        c("w", "benzene", "cyclohexane", "3 H₂\n1000 psi\nmetal catalyst", [[.h2]], family: "ring-add",
          hints: [.birch: "A Birch reduction adds only two H's. Every C=C is gone here."],
          "Cyclohexane: it takes high pressure and a metal catalyst to add H₂ to all three C=C's. Benzene is that stable."),
        c("x", "benzoic acid", "1,4-cyclohexadiene", "Na, NH₃\nCH₃OH", [[.birch]], family: "ring-add",
          hints: [.h2: "H₂ at 1000 psi reduces all three C=C's. This product kept two."],
          "Cyclohexadiene: sodium in ammonia adds two H's across the ring (Birch reduction). With CO₂H on the ring, one H goes on the CO₂H carbon."),
        // y–aa) side chains and phenols
        c("y", "alkylbenzene", "dicarboxylic acid", "1) KMnO₄\n2) H⁺", [[.kmno4, .h3o]], family: "side-chain",
          hints: [.cr: "The book uses Na₂Cr₂O₇ to oxidize a phenol. A side chain takes KMnO₄."],
          "Dicarboxylic acid: hot KMnO₄ cuts each side chain with a benzylic H down to COO⁻, and H⁺ makes COOH."),
        c("z", "propylbenzene", "benzylic bromide", "Br₂, hν\nor NBS, hν", [[.nbs]], family: "side-chain",
          hints: [.br2: ringNotChain],
          "Benzylic bromide: light makes Br radicals, and Br goes on the carbon next to the ring, where the radical is most stable."),
        c("aa", "phenol", "quinone", "Na₂Cr₂O₇\nH₂SO₄", [[.cr]], family: "phenol",
          hints: [.kmno4: "The book oxidizes a side chain with KMnO₄. A phenol takes Na₂Cr₂O₇."],
          "Quinone: chromic acid oxidizes the phenol to a 1,4-quinone, two C=O's across the ring."),
    ]
}

/// Ch. 21's Name the Reagents: the shared BookReagentsGame with this chapter's shelf and reactions
struct Ch21ReagentsView: View {
    static let chapterURL = URL(string: "https://organicchemistryguide.com/aromatic-reaction-summary/")!
    static let reagentSet = BookReagentSet(setID: "reagents-ch21", title: "Name the Reagents: Ch. 21",
                                           chapterURL: chapterURL,
                                           linkLabel: "Review the Ch. 21 summary in the free textbook", items: C21Rxn.all)
    static var setID: String { reagentSet.setID }
    static var keys: [String] { reagentSet.keys }

    var body: some View { BookReagentsGame(set: Self.reagentSet) }
}

extension TilePile {
    /// Ch. 21: the general products (Ar–X, Ar–I, Ar–H) never share a pile with the drawn halobenzenes and benzene
    static var ch21: TilePile {
        .bookReactions(id: "rxn-tiles-ch21", title: "Reaction Tiles: Ch. 21", chapter: "Ch. 21", set: Ch21ReagentsView.reagentSet,
                       sameProduct: ["c21-a-pr": "halo", "c21-b-pr": "halo", "c21-m2-pr": "halo",
                                     "c21-c-pr": "iodo", "c21-n-i-pr": "iodo",
                                     "c21-e2-pr": "benzene", "c21-n-h-pr": "benzene"])
    }
}
