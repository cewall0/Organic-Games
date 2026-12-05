//
//  Ch22ReagentsView.swift
//  Organic Games
//
//  Organic Games Plus: Name the Reagents and Reaction Tiles for Ch. 22 (amines and nitriles). The reactions of the
//  answer key to 22.3–22.14 (pp. 680–683), drawn from the book (Tools/book_ch22_rxn_cut.py → Ch22Rxn/c22-*).
//  Left out: 22.3 f (no reaction), 22.9 b/c, 22.10 b–e and 22.12 b–e (drawn with condensed formulas, the same
//  reaction as a), 22.13 b, and the long synthesis of 22.14 e (only its aniline → benzonitrile step is here).
//  Dr. Wallace's calls (2026-12-05): one cyanide button, NaCN (the key's KCN is shown as NaCN). H₂, Ni is taken for
//  nitriles, imines and nitro groups (it works for all three); for amides LiAlH₄ is the reliable reagent, and H₂, Ni is
//  still taken because the book's 22.6 b uses it. NH₃ without heat is right for an ester (slow but it goes); an acid
//  needs heat (cold, it only makes the ammonium salt). Built 2026-12-05.
//

import SwiftUI

enum A22Rgt: String, ShelfReagent {
    case nh3 = "NH₃", nh3heat = "NH₃, heat", etnh2 = "EtNH₂ (excess)"
    case me2nh = "Me₂NH (excess)", menh2 = "CH₃NH₂", nacn = "NaCN"
    case lialh4 = "LiAlH₄", h3o = "H₃O⁺"
    case pcc = "PCC", h2ni = "H₂, Ni", nitrate = "HNO₃, H₂SO₄"
    case fe = "Fe, HCl", oh = "OH⁻", nano2 = "NaNO₂, HCl"
    case hbf4 = "HBF₄", cucn = "CuCN", cubr = "CuBr"
    case cucl = "CuCl", ki = "KI", h3po2 = "H₃PO₂"
    case socl2 = "SOCl₂", mgbr = "CH₃MgBr", etmgbr = "EtMgBr"

    var id: String { rawValue }
    var label: String { rawValue }
    var spoken: String {
        switch self {
        case .nh3: return "N H 3, ammonia"
        case .nh3heat: return "N H 3, heat"
        case .etnh2: return "ethylamine, excess"
        case .me2nh: return "dimethylamine, excess"
        case .menh2: return "methylamine, C H 3 N H 2"
        case .nacn: return "N a C N"
        case .lialh4: return "L i A l H 4"
        case .h3o: return "H 3 O plus"
        case .pcc: return "P C C"
        case .h2ni: return "H 2, nickel"
        case .nitrate: return "H N O 3, H 2 S O 4"
        case .fe: return "iron, H C l"
        case .oh: return "O H minus"
        case .nano2: return "N a N O 2, H C l"
        case .hbf4: return "H B F 4"
        case .cucn: return "C u C N"
        case .cubr: return "C u B r"
        case .cucl: return "C u C l"
        case .ki: return "K I"
        case .h3po2: return "H 3 P O 2"
        case .socl2: return "S O C l 2, thionyl chloride"
        case .mgbr: return "C H 3 M g B r"
        case .etmgbr: return "ethyl M g B r"
        }
    }
}

struct C22Rxn: BookReagentItem {
    let id: String
    let start: String
    let product: String
    let startName: String
    let productName: String
    let reagents: String
    let accepted: [[A22Rgt]]
    var hints: [A22Rgt: String] = [:]          // picking this reagent (as the first step) gets this hint
    var stepHints: [[A22Rgt]: String] = [:]    // a whole wrong answer that deserves its own hint
    let note: String
    let family: String

    func isRight(_ steps: [A22Rgt]) -> Bool { accepted.contains(steps) }

    func hint(_ steps: [A22Rgt]) -> String {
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
                          _ ok: [[A22Rgt]], family: String, hints: [A22Rgt: String] = [:],
                          stepHints: [[A22Rgt]: String] = [:], _ note: String) -> C22Rxn {
        C22Rxn(id: "c22-" + k, start: "c22-" + sm, product: "c22-" + pr, startName: smName, productName: prName,
               reagents: book, accepted: ok, hints: hints, stepHints: stepHints, note: note, family: family)
    }

    private static let cuNeeded = "Swapping the N₂⁺ for CN takes the copper salt, CuCN (a Sandmeyer reaction)."
    private static let wrongAmine = "That amine would end up on the carbon. Look at which N group the product has."
    private static let diazoFirst = "First turn the NH₂ into the N₂⁺ leaving group: NaNO₂, HCl."

    static let all: [C22Rxn] = [
        // 22.3) SN2 with amines and cyanide
        c("3a", "cl-cp", "alkyl chloride", "amine-cp", "1° amine", "Excess NH₃", [[.nh3], [.nh3heat]], family: "sn2-n",
          hints: [.etnh2: wrongAmine, .me2nh: wrongAmine, .menh2: wrongAmine],
          "1° amine: NH₃ pushes out the Cl (SN2). The excess keeps the new amine from reacting again."),
        c("3b", "ots", "tosylate", "nitrile-b", "nitrile", "NaCN", [[.nacn]], family: "sn2-cn",
          hints: [.cucn: "CuCN is for a diazonium salt. An alkyl tosylate takes NaCN by SN2."],
          "Nitrile: cyanide pushes out the OTs leaving group (SN2). One carbon longer."),
        c("3c", "neo-i", "alkyl iodide", "neo-nhet", "2° amine", "Excess Et-NH₂", [[.etnh2]], family: "sn2-n",
          hints: [.nh3: wrongAmine, .nh3heat: wrongAmine, .me2nh: wrongAmine, .menh2: wrongAmine],
          "2° amine: ethylamine pushes out the I (SN2), so the N carries the ethyl group."),
        c("3d", "benzyl-br", "benzyl bromide", "benzyl-cn", "nitrile", "NaCN", [[.nacn]], family: "sn2-cn",
          hints: [.cucn: "CuCN is for a diazonium salt. An alkyl bromide takes NaCN by SN2."],
          "Nitrile: cyanide pushes out the Br (SN2)."),
        c("3e", "propyl-i", "alkyl iodide", "nme2", "3° amine", "Excess Me₂NH", [[.me2nh]], family: "sn2-n",
          hints: [.nh3: wrongAmine, .nh3heat: wrongAmine, .etnh2: wrongAmine, .menh2: wrongAmine],
          "3° amine: dimethylamine pushes out the I (SN2), so the N carries two methyls."),
        // 22.4) nitriles to amines
        c("4a", "cy-cn", "nitrile", "cy-ch2nh2", "1° amine", "1) LiAlH₄\n2) H₃O⁺", [[.lialh4, .h3o], [.h2ni]], family: "red",
          "1° amine: two hydrides add to the C≡N carbon, and acid protonates the N. The CN becomes CH₂NH₂. H₂, Ni works too."),
        c("4b", "alkyl-br", "alkyl bromide", "alkyl-nh2", "1° amine", "1) NaCN\n2) LiAlH₄\n3) H₃O⁺", [[.nacn, .lialh4, .h3o], [.nacn, .h2ni]], family: "red",
          "1° amine, one carbon longer: cyanide pushes out the Br (SN2), then LiAlH₄ and acid (or H₂, Ni) reduce the nitrile to CH₂NH₂."),
        // 22.5) imines to amines
        c("5a", "cyclohexanone", "ketone", "n-me-amine", "2° amine", "1) NH₂-CH₃\n2) LiAlH₄\n3) H₃O⁺",
          [[.menh2, .lialh4, .h3o], [.menh2, .h2ni]], family: "imine",
          hints: [.nh3: "NH₃ would give an NH₂. This N carries a methyl: CH₃NH₂."],
          "2° amine: CH₃NH₂ and the ketone lose water to make an imine (C=N), then LiAlH₄ and acid (or H₂, Ni) reduce it."),
        c("5b", "benzyl-oh", "1° alcohol", "benzylamine", "1° amine", "1) PCC\n2) NH₃\n3) LiAlH₄\n4) H₃O⁺",
          [[.pcc, .nh3, .lialh4, .h3o], [.pcc, .nh3heat, .lialh4, .h3o], [.pcc, .nh3, .h2ni], [.pcc, .nh3heat, .h2ni]], family: "imine",
          hints: [.nh3: "An alcohol doesn't make an imine. First make the aldehyde: PCC."],
          stepHints: [[.pcc, .menh2, .lialh4, .h3o]: "CH₃NH₂ would leave a methyl on the N. This product is NH₂: use NH₃."],
          "1° amine: PCC makes the aldehyde, NH₃ makes the imine (losing water), then LiAlH₄ and acid (or H₂, Ni) reduce the C=N."),
        // 22.6) amides to amines
        c("6a", "amide-a", "amide", "amine-a", "2° amine", "1) LiAlH₄\n2) H₃O⁺", [[.lialh4, .h3o], [.h2ni]], family: "amide-red",
          "2° amine: LiAlH₄ (then acid) reduces the amide's C=O all the way to CH₂. That's the reliable way: amides are hard to hydrogenate, and H₂, Ni needs harsh conditions."),
        c("6b", "amide-b", "amide", "amine-b", "3° amine", "1) LiAlH₄\n2) H₃O⁺\nor H₂, Ni", [[.lialh4, .h3o], [.h2ni]], family: "amide-red",
          "3° amine: LiAlH₄, then acid, reduces the amide's C=O to CH₂. H₂, Ni can too, but amides are hard to hydrogenate: it needs harsh conditions."),
        // 22.7) nitration and reduction
        c("7a", "propylbenzene", "propylbenzene", "nitro", "nitro compound", "HNO₃, H₂SO₄", [[.nitrate]], family: "arom",
          "Nitro: nitric and sulfuric acid put NO₂ on the ring. The propyl group is o,p-directing, and para is less crowded."),
        c("7b", "nitro", "nitro compound", "aniline-p", "aniline", "1) Fe, HCl\n2) OH⁻", [[.fe, .oh], [.h2ni]], family: "arom",
          "Aniline: iron and HCl reduce the NO₂ (fewer N–O bonds) to NH₂, and hydroxide frees the amine. H₂, Ni (or Pd, Pt) works too."),
        // 22.8) diazonium salts
        c("8", "aniline", "aniline", "diazonium", "diazonium salt", "NaNO₂, HCl", [[.nano2]], family: "diazo",
          "Diazonium salt: NaNO₂ and HCl turn the NH₂ into N₂⁺, the world's greatest leaving group (stable only below 10 °C)."),
        c("8f", "diazonium", "diazonium salt", "ar-f", "aryl fluoride", "HBF₄", [[.hbf4]], family: "sandmeyer",
          "Aryl fluoride: with HBF₄, fluoride replaces the N₂ (N₂ gas leaves)."),
        c("8cn", "diazonium", "diazonium salt", "ar-cn", "benzonitrile", "CuCN", [[.cucn]], family: "sandmeyer",
          hints: [.nacn: cuNeeded],
          "Benzonitrile: CuCN puts CN where the N₂ was (a Sandmeyer reaction)."),
        c("8br", "diazonium", "diazonium salt", "ar-br", "aryl bromide", "CuBr", [[.cubr]], family: "sandmeyer",
          "Aryl bromide: CuBr puts Br where the N₂ was (a Sandmeyer reaction)."),
        c("8cl", "diazonium", "diazonium salt", "ar-cl", "aryl chloride", "CuCl", [[.cucl]], family: "sandmeyer",
          "Aryl chloride: CuCl puts Cl where the N₂ was (a Sandmeyer reaction)."),
        c("8oh", "diazonium", "diazonium salt", "ar-oh", "phenol", "H₃O⁺", [[.h3o]], family: "sandmeyer",
          "Phenol: with acid and water, water replaces the N₂ and loses an H⁺."),
        c("8h", "diazonium", "diazonium salt", "ar-h", "benzene", "H₃PO₂", [[.h3po2]], family: "sandmeyer",
          "Benzene: hypophosphorous acid, H₃PO₂, replaces the N₂ with an H."),
        c("8i", "diazonium", "diazonium salt", "ar-i", "aryl iodide", "KI", [[.ki]], family: "sandmeyer",
          "Aryl iodide: potassium iodide puts I where the N₂ was. No copper needed."),
        // 22.9) acid → acid chloride → amide
        c("9a", "benzoic", "carboxylic acid", "amide-et", "amide", "1) SOCl₂\n2) 2 H₂N-Et", [[.socl2, .etnh2]], family: "amide",
          hints: [.etnh2: "An acid and an amine just make a salt here. First make the acid chloride: SOCl₂."],
          "Amide: SOCl₂ makes the acid chloride, and the amine swaps in for the Cl. The second equivalent of amine takes up the HCl."),
        c("9a1", "benzoic", "carboxylic acid", "benzoyl-cl", "acid chloride", "SOCl₂", [[.socl2]], family: "amide",
          "Acid chloride: SOCl₂ swaps the OH for Cl."),
        c("9a2", "benzoyl-cl", "acid chloride", "amide-et", "amide", "2 H₂N-Et", [[.etnh2]], family: "amide",
          hints: [.nh3: "NH₃ would give an NH₂ amide. This N carries an ethyl: EtNH₂."],
          "Amide: ethylamine swaps in for the Cl. Two equivalents: the second takes up the HCl."),
        // 22.10, 22.12) amides by heating
        c("10a", "benzoic-10", "carboxylic acid", "benzamide", "amide", "NH₃, heat", [[.nh3heat]], family: "heat",
          hints: [.nh3: "Mixed cold, the acid and NH₃ just make a salt. Heat drives off water to make the amide."],
          "Amide: heat drives water out of the acid and NH₃."),
        c("12a", "ester-12", "ester", "benzamide-12", "amide", "NH₃, heat", [[.nh3heat], [.nh3]], family: "heat",
          "Amide: NH₃ swaps in for the OCH₃ (CH₃OH leaves). It goes without heat, just slowly; heat speeds it up."),
        // 22.13, 22.14) nitriles to ketones and acids
        c("13a", "cp-cn", "nitrile", "cp-ketone", "methyl ketone", "1) CH₃MgBr\n2) H₃O⁺", [[.mgbr, .h3o]], family: "grig",
          hints: [.etmgbr: "EtMgBr would add an ethyl. This ketone has a CH₃."],
          "Methyl ketone: the Grignard adds CH₃ to the C≡N carbon, and acid hydrolyzes the imine to C=O."),
        c("14a", "butyronitrile", "nitrile", "methyl-ketone", "methyl ketone", "1) CH₃MgBr\n2) H₃O⁺", [[.mgbr, .h3o]], family: "grig",
          hints: [.etmgbr: "EtMgBr would add an ethyl. This ketone has a CH₃."],
          "Methyl ketone: CH₃MgBr adds to the nitrile, and acid turns the C=N into C=O."),
        c("14b", "cp-ch2br", "alkyl bromide", "cp-acid", "carboxylic acid", "1) NaCN\n2) H₃O⁺", [[.nacn, .h3o]], family: "acid",
          "Carboxylic acid, one carbon longer: cyanide pushes out the Br (SN2), and acid hydrolyzes the C≡N all the way to COOH."),
        c("14c", "ipr-cn", "nitrile", "ipr-acid", "carboxylic acid", "H₃O⁺", [[.h3o]], family: "acid",
          "Carboxylic acid: acid and water hydrolyze the C≡N all the way to COOH."),
        c("14d", "alkyl-br-d", "alkyl bromide", "ketone-d", "ketone", "1) NaCN\n2) EtMgBr\n3) H₃O⁺", [[.nacn, .etmgbr, .h3o]], family: "grig",
          stepHints: [[.nacn, .mgbr, .h3o]: "CH₃MgBr would add a methyl. Count the carbons on the far side of the C=O: an ethyl."],
          "Ketone: cyanide pushes out the Br (SN2), EtMgBr adds an ethyl to the C≡N carbon, and acid turns the C=N into C=O."),
        c("14e", "aniline-e", "aniline", "benzonitrile", "benzonitrile", "1) NaNO₂, HCl\n2) CuCN", [[.nano2, .cucn]], family: "diazo",
          hints: [.cucn: diazoFirst, .nacn: diazoFirst],
          stepHints: [[.nano2, .nacn]: cuNeeded],
          "Benzonitrile: NaNO₂ and HCl make the diazonium salt, and CuCN swaps the N₂ for CN (a Sandmeyer reaction)."),
    ]
}

/// Ch. 22's Name the Reagents: the shared BookReagentsGame with this chapter's shelf and reactions
struct Ch22ReagentsView: View {
    static let chapterURL = URL(string: "https://organicchemistryguide.com/amine-nitrile-reaction-summary/")!
    static let reagentSet = BookReagentSet(setID: "reagents-ch22", title: "Name the Reagents: Ch. 22",
                                           chapterURL: chapterURL,
                                           linkLabel: "Review the Ch. 22 summary in the free textbook", items: C22Rxn.all)
    static var setID: String { reagentSet.setID }
    static var keys: [String] { reagentSet.keys }

    var body: some View { BookReagentsGame(set: Self.reagentSet) }
}

extension TilePile {
    /// Ch. 22: the same product drawn twice, and 22.13 a / 22.14 a (same nitrile + CH₃MgBr prompt), never share a pile
    static var ch22: TilePile {
        .bookReactions(id: "rxn-tiles-ch22", title: "Reaction Tiles: Ch. 22", chapter: "Ch. 22", set: Ch22ReagentsView.reagentSet,
                       sameProduct: ["c22-benzamide": "benzamide", "c22-benzamide-12": "benzamide",
                                     "c22-ar-cn": "benzonitrile", "c22-benzonitrile": "benzonitrile",
                                     "c22-cp-ketone": "methyl-ketone", "c22-methyl-ketone": "methyl-ketone"])
    }
}
