//
//  Ch13ReagentsView.swift
//  Organic Games
//
//  Organic Games Plus: Name the Reagents and Reaction Tiles for Ch. 13 (alcohol synthesis). Every reaction in the
//  book's 13.8 summary (a–w, hh–ll; hh is two reactions), drawn from the book (Tools/book_ch13_rxn_cut.py →
//  Ch13Rxn/c13-*). Ch. 13 is where students first meet Grignard and hydride reactions, so they're here even though
//  Ch. 17 repeats them. Built 2026-12-04 at Dr. Wallace's request.
//  Shelf choices: one acid tile, "H₃O⁺ (H⁺, H₂O)", serves acid hydration and every workup (Chad didn't want two tiles
//  meaning the same acid); the same product made two ways (Markovnikov alcohol c/d, cis glycol f/g) accepts both.
//  Esters and acid chlorides take CH₃MgBr twice (Chad, 2026-12-04); one CH₃MgBr also counts, as the book draws it.
//

import SwiftUI

enum C13Rgt: String, ShelfReagent {
    case nash = "NaSH", naoh = "NaOH", h3o = "H₃O⁺ (H⁺, H₂O)"
    case hg = "Hg(OAc)₂", nabh4 = "NaBH₄", lialh4 = "LiAlH₄"
    case bh3 = "BH₃·THF", h2o2 = "H₂O₂, OH⁻", oso4 = "OsO₄"
    case kmno4 = "KMnO₄, cold", rco3h = "RCO₃H", acetylide = "RC≡C⁻ Na⁺"
    case mg = "Mg, ether", li = "Li", grig = "CH₃MgBr"
    case cui = "CuI", gilman = "R′₂CuLi", raney = "H₂, Raney Ni"

    var id: String { rawValue }
    var label: String { rawValue }
    var spoken: String {
        switch self {
        case .nash: return "N a S H"
        case .naoh: return "N a O H"
        case .h3o: return "H 3 O plus, acid and water"
        case .hg: return "H g, O A c, 2, mercuric acetate"
        case .nabh4: return "N a B H 4"
        case .lialh4: return "L i A l H 4"
        case .bh3: return "B H 3, T H F"
        case .h2o2: return "H 2 O 2 with O H minus"
        case .oso4: return "O s O 4"
        case .kmno4: return "K M n O 4, cold"
        case .rco3h: return "R C O 3 H, a peroxyacid"
        case .acetylide: return "an acetylide, R C triple bond C minus, N a plus"
        case .mg: return "M g in ether"
        case .li: return "L i, lithium"
        case .grig: return "C H 3 M g B r"
        case .cui: return "C u I"
        case .gilman: return "R prime 2 C u L i, a Gilman reagent"
        case .raney: return "H 2 with Raney nickel"
        }
    }
}

struct C13Rxn: BookReagentItem {
    let id: String
    let start: String
    let product: String
    let startName: String
    let productName: String
    let reagents: String
    let accepted: [[C13Rgt]]
    var workup = false                  // a trailing H₃O⁺ also counts (the book shows none)
    var hints: [C13Rgt: String] = [:]   // picking this reagent (as the first step) gets this hint
    let note: String
    let family: String

    func isRight(_ steps: [C13Rgt]) -> Bool {
        accepted.contains(steps) || (workup && steps.last == .h3o && accepted.contains(Array(steps.dropLast())))
    }

    func hint(_ steps: [C13Rgt]) -> String {
        if let first = steps.first, let own = hints[first] { return own }
        let needsWorkup = accepted.allSatisfy { $0.last == .h3o && $0.count > 1 }
        if needsWorkup && !steps.isEmpty && steps.last != .h3o && accepted.contains(steps + [.h3o]) {
            return "Right reagent. What turns the O⁻ into OH at the end?"
        }
        if steps == [.h3o] && needsWorkup { return "H₃O⁺ is only the workup here. What does the real change?" }
        if steps.count > 1 && accepted.allSatisfy({ $0.count == 1 }) && accepted.contains([steps[0]]) {
            return "Right first step, and that's all it takes. Drop the extra step."
        }
        return "Not quite. Look at what changed from the \(startName) to the \(productName)."
    }

    private static func c(_ k: String, _ sm: String, _ pr: String, _ book: String, _ ok: [[C13Rgt]], family: String,
                          workup: Bool = false, hints: [C13Rgt: String] = [:], _ note: String) -> C13Rxn {
        C13Rxn(id: "c13-" + k, start: "c13-\(k)-sm", product: "c13-\(k)-pr", startName: sm, productName: pr, reagents: book,
               accepted: ok, workup: workup, hints: hints, note: note, family: family)
    }

    private static let antiMark = "Hydroboration puts the OH on the less substituted carbon (anti-Markovnikov). This OH is on the more substituted carbon."
    private static let mark = "That puts the OH on the more substituted carbon (Markovnikov). This OH is on the less substituted carbon: anti-Markovnikov."
    private static let cisNotTrans = "OsO₄ and KMnO₄ add both OH's from the same side: a cis glycol. This glycol is trans."
    private static let tooWeak = "NaBH₄ is too weak to reduce an ester or a carboxylic acid. It takes LiAlH₄."
    private static let addsC = "A hydride adds H. This product gained a CH₃: which reagent adds a carbon?"
    private static let addsH = "A Grignard adds a carbon. This product only gained an H: which reagent adds H⁻?"
    private static let grig1 = [[C13Rgt.grig, .h3o]]
    private static let grig2 = [[C13Rgt.grig, .grig, .h3o], [.grig, .h3o]]
    private static let hydride = [[C13Rgt.nabh4], [.lialh4]]

    static let all: [C13Rxn] = [
        // a, b) SN2 on an alkyl halide
        c("a", "alkyl halide", "thiol", "NaSH", [[.nash]], family: "sn2",
          hints: [.naoh: "NaOH would put on OH. This product has SH: which nucleophile brings S?"],
          "Thiol: the hydrosulfide ion, SH⁻, attacks the carbon (SN2) and X⁻ leaves."),
        c("b", "alkyl halide", "alcohol", "NaOH", [[.naoh]], family: "sn2",
          hints: [.nash: "NaSH would put on SH. This product has OH."],
          "Alcohol: hydroxide, OH⁻, attacks the carbon (SN2) and X⁻ leaves."),
        // c–h) alkenes to alcohols (Ch. 11 review)
        c("c", "alkene", "Markovnikov alcohol", "H⁺/H₂O", [[.h3o], [.hg, .nabh4]], family: "alkene",
          hints: [.bh3: antiMark],
          "Markovnikov alcohol: acid adds H to the less substituted carbon, and water adds to the carbocation. Oxymercuration gives the same product without rearrangements."),
        c("d", "alkene", "Markovnikov alcohol", "1. Hg(OAc)₂\n2. NaBH₄", [[.hg, .nabh4], [.h3o]], family: "alkene",
          hints: [.bh3: antiMark],
          "Markovnikov alcohol: oxymercuration–demercuration in water. Acid hydration (H⁺/H₂O) gives the same product, but can rearrange."),
        c("e", "alkene", "anti-Markovnikov alcohol", "1. BH₃·THF\n2. H₂O₂, OH⁻", [[.bh3, .h2o2]], family: "alkene",
          hints: [.h3o: mark, .hg: mark,
                  .oso4: "OsO₄ adds two OH's. This product has one OH, on the less substituted carbon."],
          "Anti-Markovnikov alcohol: BH₃ adds B to the less substituted carbon (syn), and H₂O₂/OH⁻ swaps the B for OH."),
        c("f", "alkene", "cis glycol", "1. OsO₄\n2. H₂O₂", [[.oso4], [.oso4, .h2o2], [.kmno4]], family: "alkene",
          hints: [.rco3h: "RCO₃H then H₃O⁺ opens an epoxide from the back side: a trans glycol. This glycol is cis."],
          "cis glycol: OsO₄ adds both OH's from the same side (syn). Cold, dilute KMnO₄ does the same."),
        c("g", "alkene", "cis glycol", "KMnO₄, neutral,\ncold and dilute", [[.kmno4], [.oso4], [.oso4, .h2o2]], family: "alkene",
          hints: [.rco3h: "RCO₃H then H₃O⁺ opens an epoxide from the back side: a trans glycol. This glycol is cis."],
          "cis glycol: cold, dilute KMnO₄ adds both OH's from the same side (syn), like OsO₄. Hot KMnO₄ would cut the C=C."),
        c("h", "alkene", "trans glycol", "1. RCO₃H\n2. H₃O⁺", [[.rco3h, .h3o]], family: "alkene",
          hints: [.oso4: cisNotTrans, .kmno4: cisNotTrans],
          "trans glycol: RCO₃H makes the epoxide, and H₃O⁺ opens it. Water attacks from the back side, so the two OH's end up trans."),
        // l, m) acetylides
        c("l", "epoxide", "alkynyl alcohol", "1) R′–C≡C–Na\n2) H₃O⁺", [[.acetylide, .h3o]], family: "acetylide",
          hints: [.grig: "A Grignard would add CH₃. This product gained a C≡C–R′: which nucleophile brings a triple bond?"],
          "Alcohol: the acetylide attacks the less hindered epoxide carbon (SN2), the ring opens, and H₃O⁺ turns the O⁻ into OH."),
        c("m", "ketone", "3° alcohol", "1) R–C≡C–Na\n2) H₃O⁺", [[.acetylide, .h3o]], family: "acetylide",
          hints: [.grig: "A Grignard would add CH₃. This product gained a C≡C–R: which nucleophile brings a triple bond?"],
          "3° alcohol: the acetylide adds to the C=O carbon, and H₃O⁺ turns the O⁻ into OH."),
        // n, o) making organometallics
        c("n", "alkyl halide", "Grignard reagent", "Mg, ether", [[.mg]], family: "organometal",
          hints: [.li: "Li makes an organolithium, R–Li. This product has Mg in it."],
          "Grignard reagent: Mg slips in between the carbon and the halogen, R–MgX."),
        c("o", "alkyl halide", "organolithium", "2 Li", [[.li]], family: "organometal",
          hints: [.mg: "Mg makes a Grignard reagent, R–MgX. This product has Li."],
          "Organolithium: two Li atoms; one bonds to the carbon (R–Li), the other takes the halogen (LiX)."),
        // p–u) Grignard
        c("p", "ketone", "3° alcohol", "1) CH₃MgBr\n2) H₃O⁺", grig1, family: "grignard",
          hints: [.nabh4: addsC, .lialh4: addsC],
          "3° alcohol: CH₃ adds to the C=O carbon, and H₃O⁺ turns the O⁻ into OH."),
        c("q", "aldehyde", "2° alcohol", "1) CH₃MgBr\n2) H₃O⁺", grig1, family: "grignard",
          hints: [.nabh4: addsC, .lialh4: addsC],
          "2° alcohol: CH₃ adds to the C=O carbon, and H₃O⁺ turns the O⁻ into OH."),
        c("r", "ester", "3° alcohol", "1) 2 CH₃MgBr\n2) H₃O⁺", grig2, family: "grignard",
          hints: [.nabh4: addsC, .lialh4: addsC],
          "3° alcohol: the first CH₃MgBr adds and OEt leaves, giving a ketone; a second CH₃MgBr adds to that. Two CH₃ groups."),
        c("s", "acid chloride", "3° alcohol", "1) 2 CH₃MgBr\n2) H₃O⁺", grig2, family: "grignard",
          hints: [.nabh4: addsC, .lialh4: addsC],
          "3° alcohol: the first CH₃MgBr adds and Cl leaves, giving a ketone; a second CH₃MgBr adds to that. Two CH₃ groups."),
        c("t", "carboxylic acid", "carboxylate", "CH₃MgBr", [[.grig]], family: "grignard",
          hints: [.naoh: "NaOH would make the sodium salt. This one formed from a Grignard: it's the acid's H that the Grignard grabs."],
          "Carboxylate: a Grignard is a strong base. It just takes the acid's H, giving the carboxylate and CH₄. No new C–C bond."),
        c("u", "epoxide", "alcohol", "1) CH₃MgBr\n2) H₃O⁺", grig1, family: "grignard-epoxide",
          hints: [.acetylide: "An acetylide would add a C≡C. This product gained a CH₃."],
          "Alcohol: CH₃ attacks the less hindered epoxide carbon, the ring opens, and H₃O⁺ turns the O⁻ into OH. Two carbons from the OH."),
        // v, w) Gilman
        c("v", "alkyl bromide", "Gilman reagent", "1) Li\n2) CuI", [[.li, .cui]], family: "organometal",
          hints: [.mg: "Mg makes a Grignard reagent. A Gilman reagent starts from an organolithium."],
          "Gilman reagent: Li makes 2 R–Li, and CuI joins two R's on one copper: R₂CuLi."),
        c("w", "alkyl bromide", "coupled alkane", "R′₂CuLi", [[.gilman]], family: "organometal",
          hints: [.grig: "A Grignard won't couple with an alkyl halide. The book uses a Gilman reagent, R′₂CuLi."],
          "New C–C bond: the Gilman reagent swaps the Br for R′."),
        // hh–kk) hydride reductions
        c("hh1", "ketone", "2° alcohol", "NaBH₄ or LiAlH₄", hydride, family: "hydride", workup: true,
          hints: [.grig: addsH], "2° alcohol: H⁻ adds to the C=O carbon, and the O becomes OH. NaBH₄ or LiAlH₄ both work."),
        c("hh2", "aldehyde", "1° alcohol", "NaBH₄ or LiAlH₄", hydride, family: "hydride", workup: true,
          hints: [.grig: addsH], "1° alcohol: H⁻ adds to the C=O carbon, and the O becomes OH. NaBH₄ or LiAlH₄ both work."),
        c("ii", "acid chloride", "1° alcohol", "NaBH₄ or LiAlH₄", hydride, family: "hydride", workup: true,
          hints: [.grig: addsH], "1° alcohol: Cl leaves, giving an aldehyde, and a second H⁻ adds. NaBH₄ or LiAlH₄ both work."),
        c("jj", "ester", "1° alcohol", "LiAlH₄", [[.lialh4]], family: "hydride", workup: true,
          hints: [.nabh4: tooWeak, .grig: addsH], "1° alcohol: OR leaves, giving an aldehyde, and a second H⁻ adds. Only LiAlH₄ is strong enough."),
        c("kk", "carboxylic acid", "1° alcohol", "LiAlH₄", [[.lialh4]], family: "hydride", workup: true,
          hints: [.nabh4: tooWeak, .grig: addsH], "1° alcohol: LiAlH₄ is strong enough to take a carboxylic acid all the way down."),
        // ll) catalytic hydrogenation
        c("ll", "enone", "alcohol", "H₂, Raney Ni", [[.raney]], family: "raney",
          hints: [.nabh4: "NaBH₄ reduces the C=O but leaves the C=C. This product lost both: H₂ adds to each.",
                  .lialh4: "LiAlH₄ reduces the C=O but leaves the C=C. This product lost both: H₂ adds to each."],
          "Alcohol: H₂ with Raney nickel reduces both the C=C and the C=O."),
    ]
}

/// Ch. 13's Name the Reagents: the shared BookReagentsGame with this chapter's shelf and reactions
struct Ch13ReagentsView: View {
    static let chapterURL = URL(string: "https://organicchemistryguide.com/alcohol-synthesis-summary/")!
    static let reagentSet = BookReagentSet(setID: "reagents-ch13", title: "Name the Reagents: Ch. 13",
                                    chapterURL: chapterURL,
                                    linkLabel: "Review the Ch. 13 summary in the free textbook", items: C13Rxn.all)
    static var setID: String { reagentSet.setID }
    static var keys: [String] { reagentSet.keys }

    var body: some View { BookReagentsGame(set: Self.reagentSet) }
}

extension TilePile {
    /// Ch. 13: the same product reached two ways (the Markovnikov alcohol, the cis glycol, the 3° alcohol from an
    /// ester or acid chloride, the 2° alcohols, the 1° alcohols) never shares a pile: with R = CH₃ they could match
    static var ch13: TilePile {
        .bookReactions(id: "rxn-tiles-ch13", title: "Reaction Tiles: Ch. 13", chapter: "Ch. 13", set: Ch13ReagentsView.reagentSet,
                       sameProduct: ["c13-c-pr": "mark", "c13-d-pr": "mark", "c13-f-pr": "cis", "c13-g-pr": "cis",
                                     "c13-p-pr": "3-alcohol", "c13-r-pr": "3-alcohol", "c13-s-pr": "3-alcohol",
                                     "c13-q-pr": "2-alcohol", "c13-hh1-pr": "2-alcohol", "c13-u-pr": "2-alcohol", "c13-ll-pr": "2-alcohol",
                                     "c13-hh2-pr": "1-alcohol", "c13-ii-pr": "1-alcohol", "c13-jj-pr": "1-alcohol",
                                     "c13-kk-pr": "1-alcohol", "c13-b-pr": "1-alcohol"])
    }
}
