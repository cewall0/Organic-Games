//
//  Reactions.swift
//  Organic Games
//
//  End-of-chapter reaction summaries: starting material, reagents and product drawings cut from the textbook's
//  own figures. Ch. 11 (organicchemistryguide.com 11.25, Assets.xcassets/Reactions) with the two-step acetylide
//  sequences split into single steps; Ch. 9 and Ch. 10 from the book PDF (Assets.xcassets/ReactionsCh9, @3x).
//  Reactions with the same product share a productName, so a question never offers two right answers.
//

import SwiftUI

enum ReactionGroup: String, CaseIterable {
    case alkene, propyne, butyne, acetylide, metathesis     // Ch. 11
    case allylic, alcoholToHalide                          // Ch. 9
    case dihalide                                           // Ch. 10 (all its eliminations)

    /// Groups whose products make fair distractors for each other
    var family: Int {
        switch self {
        case .alkene: return 0
        case .propyne, .butyne, .acetylide: return 1
        case .metathesis: return 2
        case .allylic, .alcoholToHalide, .dihalide: return 3
        }
    }

    var chapter: ReactionChapter {
        switch self {
        case .allylic, .alcoholToHalide: return .ch9
        case .dihalide: return .ch10
        default: return .ch11
        }
    }
}

/// One chapter's reaction summary: its own games and mastery
enum ReactionChapter: String {
    case ch9 = "9", ch10 = "10", ch11 = "11"

    var url: URL {
        switch self {
        case .ch9: return URL(string: "https://organicchemistryguide.com/alkyl-halide-reaction-summary/")!
        case .ch10: return URL(string: "https://organicchemistryguide.com/alkene-alkyne-synthesis-summary/")!
        case .ch11: return URL(string: "https://organicchemistryguide.com/alkene-alkyne-reaction-summary/")!
        }
    }
    var reactions: [OrgReaction] { OrgReaction.all.filter { $0.group.chapter == self } }
}

struct OrgReaction: Identifiable, Hashable {
    let id: String
    let group: ReactionGroup
    let name: String
    let note: String            // why, shown after answering
    let reagents: String        // spoken by VoiceOver
    let productName: String     // also the duplicate key: same name, same product
    let smImage: String
    let reagentsImage: String
    let productImage: String
    var reversible = false
    var caption: String? = nil  // what the starting material is ("1° alcohol"), for tiles that don't show it
    var makes: String? = nil    // reagents that do the same job ("chloride") are never wrong answers for each other

    static func byID(_ id: String) -> OrgReaction? { all.first { $0.id == id } ?? decoys.first { $0.id == id } }

    /// Up to `count` other products for a multiple-choice question: same group first, then the same family,
    /// never one that is the same compound as the answer.
    func distractors(_ count: Int) -> [OrgReaction] {
        var seen: Set<String> = [productName]
        return pick(count) { r in seen.insert(r.productName).inserted }
    }

    /// Up to `count` other reagent sets: never one that also makes this product, and never the same reagents twice.
    func reagentDistractors(_ count: Int) -> [OrgReaction] {
        if let traps = Self.reagentTraps[id] { return Array(traps.compactMap(Self.byID).prefix(count)) }
        var seen: Set<String> = [reagents]
        return pick(count) { r in
            r.productName != productName && (makes == nil || r.makes != makes) && seen.insert(r.reagents).inserted
        }
    }

    /// The reactions students confuse with each one (Markovnikov vs anti-Markovnikov, syn vs anti, cold vs hot
    /// KMnO₄...). They always come first among the wrong answers.
    private static let rivals: [String: [String]] = [
        "r01": ["r02"], "r02": ["r01", "r07"],
        "r03": ["r07", "r01"], "r04": ["r07"], "r05": ["r07", "r06"], "r06": ["r05", "r07"], "r07": ["r05", "r02"],
        "r08": ["r09"], "r09": ["r08"],
        "r10": ["r11", "r16"], "r11": ["r16", "r10"], "r16": ["r11", "r18"], "r17": ["r11", "r18"],
        "r12": ["r14"], "r13": ["r14"], "r14": ["r12"],
        "r18": ["r19", "r17"], "r19": ["r18"],
        "r24": ["r25", "r29"], "r25": ["r24", "r27"], "r26": ["r27"], "r27": ["r26", "r25"], "r29": ["r24"],
        "r30": ["r31"], "r31": ["r30"], "r32": ["r33"], "r33": ["r32"], "r34": ["r33"],
        "r35a": ["r36a", "r37a"], "r36a": ["r37a", "r35a"], "r37a": ["r36a", "r35a"],
        "r35b": ["r36b"], "r36b": ["r35b"], "r37b": ["r35b"],
        // Ch. 9: same alcohol, other halide
        "r9g": ["r9j", "r9m"], "r9j": ["r9g", "r9m"], "r9m": ["r9g", "r9j"],
        "r9h": ["r9k", "r9n"], "r9k": ["r9h", "r9n"], "r9n": ["r9h", "r9k"],
        "r9i": ["r9l", "r9o"], "r9l": ["r9i", "r9o"], "r9o": ["r9i", "r9l"],
    ]

    private func pick(_ count: Int, _ keep: (OrgReaction) -> Bool) -> [OrgReaction] {
        var picks: [OrgReaction] = []
        let pools = [(Self.rivals[id] ?? []).compactMap(Self.byID),
                     Self.all.filter { $0.group == group }.shuffled(),
                     Self.all.filter { $0.group != group && $0.group.family == group.family }.shuffled()]
        for pool in pools {
            for r in pool where picks.count < count && keep(r) { picks.append(r) }
        }
        return picks
    }

    /// Exact wrong reagents for Ch. 9 and Ch. 10 questions. Every choice has the product's halogen in it, so students have to
    /// tell 1°/2° reagents (SOCl₂, PBr₃, P/I₂) from 3° ones (HX), and the halide salt or X₂ traps from both.
    private static let reagentTraps: [String: [String]] = [
        "r9g": ["r9i", "x-nacl", "x-cl2"], "r9h": ["r9i", "x-nacl", "x-cl2"], "r9i": ["r9g", "x-nacl", "x-cl2"],
        "r9j": ["r9l", "x-nabr", "r9e"], "r9k": ["r9l", "x-nabr", "r9e"], "r9l": ["r9j", "x-nabr", "r9e"],
        "r9m": ["r9o", "r10f", "x-i2"], "r9n": ["r9o", "r10f", "x-i2"], "r9o": ["r9m", "r10f", "x-i2"],
        // allylic bromination vs adding across the C=C
        "r9e": ["x-br2-ccl4", "r9l", "r9j"], "r9f": ["x-br2-ccl4", "r9l", "r9j"],
        // Ch. 10: exact wrong reagents. NaI, KI and Zn all dehalogenate, so they are never wrong answers for each
        // other; strong bases (NaOEt, KOᵗBu) are never wrong answers for the alkyne (they could do it too).
        "r10c": ["r10f", "r10h", "r10g"], "r10d": ["r10g", "r10h", "r10f"],
        "r10f": ["r10c", "r10h", "r10i"], "r10g": ["r10d", "r10h", "r10j"], "r10h": ["r10f", "r10c", "r10j"],
        "r10i": ["r10j", "r10l", "r10m"], "r10j": ["r10i", "r10l", "r10m"],
        "r10k": ["r10c", "r10l", "r10j"], "r10m": ["r10c", "r10l", "r10i"], "r10l": ["r10i", "r10j", "r10m"],
        "r10n": ["r10j", "r10l", "r10m"], "r10o": ["r10c", "r10l", "r10m"], "r10p": ["r10c", "r10l", "r10j"],
        "r10q": ["r10i", "r10j", "r10m"], "r10r": ["r10c", "r10l", "r10i"], "r10s": ["r10l", "r10m", "r10k"],
        "r10t": ["r10i", "r10j", "r10k"],
    ]

    /// Reagents that only ever appear as wrong answers (text cut from the book: Tools/book_reagent_text.py)
    private static let decoys: [OrgReaction] = [
        ("x-nacl", "NaCl"), ("x-cl2", "Cl₂"), ("x-nabr", "NaBr"), ("x-i2", "I₂"), ("x-br2-ccl4", "Br₂, CCl₄"),
    ].map { id, reagents in
        OrgReaction(id: id, group: .alcoholToHalide, name: "", note: "", reagents: reagents, productName: "",
                    smImage: "", reagentsImage: "bk-\(id)-reagents", productImage: "")
    }

    // MARK: Data

    private static func alkene(_ id: String, _ name: String, _ reagents: String, _ product: String, _ note: String) -> OrgReaction {
        OrgReaction(id: id, group: .alkene, name: name, note: note, reagents: reagents, productName: product,
                    smImage: "rxn-alkene-sm", reagentsImage: "rxn-\(id)-reagents", productImage: "rxn-\(id)-product")
    }

    private static func alkyne(_ id: String, _ group: ReactionGroup, _ name: String, _ reagents: String, _ product: String, _ note: String) -> OrgReaction {
        OrgReaction(id: id, group: group, name: name, note: note, reagents: reagents, productName: product,
                    smImage: group == .propyne ? "rxn-propyne-sm" : "rxn-butyne-sm",
                    reagentsImage: "rxn-\(id)-reagents", productImage: "rxn-\(id)-product")
    }

    private static func metathesis(_ id: String, _ name: String, _ reagents: String, _ product: String, _ note: String, reversible: Bool = true) -> OrgReaction {
        OrgReaction(id: id, group: .metathesis, name: name, note: note, reagents: reagents, productName: product,
                    smImage: "rxn-\(id)-sm", reagentsImage: "rxn-\(id)-reagents", productImage: "rxn-\(id)-product", reversible: reversible)
    }

    /// A reaction cut from the book PDF (bk-<id>-sm/reagents/product)
    private static func book(_ id: String, _ group: ReactionGroup, _ name: String, _ reagents: String, _ product: String,
                             _ note: String, caption: String, makes: String? = nil, reagentsFrom: String? = nil) -> OrgReaction {
        OrgReaction(id: id, group: group, name: name, note: note, reagents: reagents, productName: product,
                    smImage: "bk-\(id)-sm", reagentsImage: "bk-\(reagentsFrom ?? id)-reagents", productImage: "bk-\(id)-product",
                    caption: caption, makes: makes)
    }

    /// Step 1 (propyne to the acetylide) or step 2 (the acetylide on to the product) of a two-step sequence
    private static func step(_ seq: String, _ n: Int, _ name: String, _ reagents: String, _ product: String, _ note: String) -> OrgReaction {
        OrgReaction(id: "\(seq)\(n == 1 ? "a" : "b")", group: n == 1 ? .propyne : .acetylide, name: name, note: note,
                    reagents: reagents, productName: product,
                    smImage: n == 1 ? "rxn-propyne-sm" : "rxn-\(seq)-intermediate",
                    reagentsImage: "rxn-\(seq)-step\(n)",
                    productImage: n == 1 ? "rxn-\(seq)-intermediate" : "rxn-\(seq)-product")
    }

    static let all: [OrgReaction] = ch11 + ch9

    private static let ch9: [OrgReaction] = [
        book("r9e", .allylic, "Allylic bromination (Br₂, light)", "Br₂, light", "3-bromocyclohexene",
             "Light makes Br radicals. The allylic H is removed because the allylic radical is stabilized by resonance, so Br ends up next to the C=C. Br₂ in CCl₄ (dark) would add across the C=C instead.",
             caption: "alkene"),
        book("r9f", .allylic, "Allylic bromination (NBS)", "NBS, heat", "3-bromocyclohexene",
             "NBS keeps the Br₂ concentration low, so Br substitutes at the allylic carbon instead of adding across the C=C.",
             caption: "alkene"),
        book("r9g", .alcoholToHalide, "1° alcohol to alkyl chloride", "SOCl₂", "chloroethane",
             "SOCl₂ turns the OH into a good leaving group and chloride replaces it (SN2). Used for 1° and 2° alcohols; HX is for 3°.",
             caption: "1° alcohol", makes: "chloride"),
        book("r9h", .alcoholToHalide, "2° alcohol to alkyl chloride", "SOCl₂", "2-chloropropane",
             "SOCl₂ turns the OH into a good leaving group and chloride replaces it (SN2). Used for 1° and 2° alcohols; HX is for 3°.",
             caption: "2° alcohol", makes: "chloride"),
        book("r9i", .alcoholToHalide, "3° alcohol to alkyl chloride", "HCl or Lucas reagent (HCl, ZnCl₂)", "2-chloro-2-methylpropane",
             "The protonated OH leaves as water, giving a 3° carbocation that Cl⁻ attacks (SN1). SOCl₂ needs SN2, which a 3° carbon blocks.",
             caption: "3° alcohol", makes: "chloride"),
        book("r9j", .alcoholToHalide, "1° alcohol to alkyl bromide", "PBr₃", "bromoethane",
             "PBr₃ turns the OH into a good leaving group and bromide replaces it (SN2). Used for 1° and 2° alcohols; HX is for 3°.",
             caption: "1° alcohol", makes: "bromide"),
        book("r9k", .alcoholToHalide, "2° alcohol to alkyl bromide", "PBr₃", "2-bromopropane",
             "PBr₃ turns the OH into a good leaving group and bromide replaces it (SN2). Used for 1° and 2° alcohols; HX is for 3°.",
             caption: "2° alcohol", makes: "bromide"),
        book("r9l", .alcoholToHalide, "3° alcohol to alkyl bromide", "HBr", "2-bromo-2-methylpropane",
             "The protonated OH leaves as water, giving a 3° carbocation that Br⁻ attacks (SN1). PBr₃ needs SN2, which a 3° carbon blocks.",
             caption: "3° alcohol", makes: "bromide"),
        book("r9m", .alcoholToHalide, "1° alcohol to alkyl iodide", "P/I₂", "iodoethane",
             "P and I₂ make PI₃, which works like PBr₃: iodide replaces the OH (SN2). Used for 1° and 2° alcohols; HI is for 3°.",
             caption: "1° alcohol", makes: "iodide"),
        book("r9n", .alcoholToHalide, "2° alcohol to alkyl iodide", "P/I₂", "2-iodopropane",
             "P and I₂ make PI₃, which works like PBr₃: iodide replaces the OH (SN2). Used for 1° and 2° alcohols; HI is for 3°.",
             caption: "2° alcohol", makes: "iodide"),
        book("r9o", .alcoholToHalide, "3° alcohol to alkyl iodide", "HI", "2-iodo-2-methylpropane",
             "The protonated OH leaves as water, giving a 3° carbocation that I⁻ attacks (SN1). P/I₂ needs SN2, which a 3° carbon blocks.",
             caption: "3° alcohol", makes: "iodide"),
        book("r10c", .dihalide, "Alkyne from a vicinal dihalide", "NaOH", "2-butyne",
             "A strong base removes HBr twice (two E2 eliminations), making a triple bond. Vicinal: the Br atoms are on neighboring carbons.",
             caption: "vicinal dihalide"),
        book("r10d", .dihalide, "Alkyne from a geminal dihalide", "NaOH", "2-butyne",
             "Geminal: both Br atoms are on the same carbon. Two E2 eliminations still give the alkyne.",
             caption: "geminal dihalide"),
        book("r10f", .dihalide, "Dehalogenation with NaI", "NaI, acetone", "2,3-dimethyl-2-butene",
             "I⁻ removes the two Br atoms from neighboring carbons (anti), forming a C=C, not a triple bond.",
             caption: "vicinal dihalide"),
        book("r10g", .dihalide, "Dehalogenation with zinc", "Zn, acetic acid", "2,3-dimethyl-2-butene",
             "Zinc removes the two Br atoms from neighboring carbons, forming a C=C, not a triple bond.",
             caption: "vicinal dihalide"),
        book("r10h", .dihalide, "Acid-catalyzed dehydration", "H₂SO₄", "3-ethyl-2-methyl-2-pentene",
             "H₂SO₄ protonates the OH, water leaves, and loss of H⁺ gives the more substituted alkene (Saytzeff).",
             caption: "alcohol"),
        // 10.10 a–e, from the answer key (Tools/book_ch10_key_cut.py)
        book("r10i", .dihalide, "E2 with a small base (Saytzeff)", "NaOEt", "3-ethyl-2-methyl-2-pentene",
             "Ethoxide is a strong, small base. E2 removes the H that gives the more substituted C=C: the Saytzeff product.",
             caption: "3° alkyl bromide"),
        book("r10j", .dihalide, "E2 with a bulky base (Hofmann)", "KOᵗBu", "3-ethyl-2-methyl-1-pentene",
             "tert-Butoxide is a strong, bulky base. It reaches the less hindered CH₃ hydrogens, so E2 gives the less substituted C=C: the Hofmann product.",
             caption: "3° alkyl bromide"),
        book("r10k", .dihalide, "Dehalogenation with zinc", "Zn, acetic acid", "3-ethyl-2-methyl-2-pentene",
             "Zinc removes the two Br atoms from neighboring carbons, forming a C=C.",
             caption: "vicinal dibromide"),
        book("r10l", .dihalide, "Acid-catalyzed dehydration", "H₂SO₄", "cyclopentene",
             "H₂SO₄ protonates the OH, water leaves, and loss of H⁺ gives the alkene (E1).",
             caption: "alcohol"),
        book("r10m", .dihalide, "Dehalogenation with KI", "KI", "(E)-3,4-dimethyl-3-hexene",
             "I⁻ removes the two Br atoms from neighboring carbons. They leave anti (anti-coplanar), which decides which groups end up on the same side of the C=C.",
             caption: "vicinal dibromide"),
        // 10.18, 10.19 and 10.21 d have no answer key: each product is made from the problem's own drawing
        // (Tools/book_ch10_elim_make.py), and the reagent text is reused from the cuts above
        book("r10n", .dihalide, "E2 with NaOH (Saytzeff)", "NaOH", "ethylidenecyclohexane",
             "NaOH is a strong, unhindered base. E2 removes the ring H, giving the more substituted C=C: the Saytzeff product.",
             caption: "2° alkyl bromide", reagentsFrom: "r10c"),
        book("r10o", .dihalide, "E2 with a bulky base (Hofmann)", "KOᵗBu", "vinylcyclohexane",
             "tert-Butoxide is bulky. It takes an H from the less hindered CH₃, giving the less substituted C=C: the Hofmann product.",
             caption: "2° alkyl bromide", reagentsFrom: "r10j"),
        book("r10p", .dihalide, "Dehalogenation with zinc", "Zn, acetic acid", "cyclopentene",
             "Zinc removes the two Br atoms from neighboring carbons, forming a C=C in the ring.",
             caption: "vicinal dibromide", reagentsFrom: "r10k"),
        book("r10q", .dihalide, "Acid-catalyzed dehydration", "H₂SO₄", "styrene",
             "H₂SO₄ protonates the OH and water leaves, giving a benzylic carbocation. Loss of H⁺ gives the C=C conjugated with the ring (E1).",
             caption: "alcohol", reagentsFrom: "r10l"),
        book("r10r", .dihalide, "Dehalogenation with KI", "KI", "4-methylcyclohexene",
             "I⁻ removes the two trans Br atoms (anti-coplanar when both are axial), forming a C=C in the ring.",
             caption: "vicinal dibromide", reagentsFrom: "r10m"),
        book("r10s", .dihalide, "E2 with KOᵗBu", "KOᵗBu", "(E)-2-pentene",
             "Both β carbons are the same here, so even a bulky base gives 2-pentene. E2 favors the more stable trans (E) alkene.",
             caption: "2° alkyl bromide", reagentsFrom: "r10j"),
        book("r10t", .dihalide, "Acid-catalyzed dehydration", "H₂SO₄", "cyclohexene",
             "H₂SO₄ protonates the OH, water leaves, and loss of H⁺ gives cyclohexene (E1).",
             caption: "alcohol", reagentsFrom: "r10l"),
    ]

    private static let ch11: [OrgReaction] = [
        alkene("r01", "Markovnikov addition of HBr", "HBr", "1-bromo-1-methylcyclopentane",
               "H adds to the less substituted carbon, so Br ends up on the more substituted carbon (the more stable carbocation)."),
        alkene("r02", "Anti-Markovnikov addition of HBr", "HBr, ROOR", "1-bromo-2-methylcyclopentane",
               "Peroxides start a radical chain: Br adds first to the less substituted carbon, so Br ends up there."),
        alkene("r03", "Acid-catalyzed hydration", "H₃O⁺", "1-methylcyclopentanol",
               "Markovnikov: OH goes to the more substituted carbon through the tertiary carbocation."),
        alkene("r04", "Hydration with sulfuric acid", "1) H₂SO₄ 2) H₂O, heat", "1-methylcyclopentanol",
               "H₂SO₄ adds Markovnikov; water then replaces the sulfate, so OH ends up on the more substituted carbon."),
        alkene("r05", "Oxymercuration–demercuration", "1) Hg(OAc)₂, H₂O 2) NaBH₄", "1-methylcyclopentanol",
               "Markovnikov OH without carbocation rearrangements."),
        alkene("r06", "Alkoxymercuration–demercuration", "1) Hg(OAc)₂, ROH 2) NaBH₄", "1-alkoxy-1-methylcyclopentane",
               "Like oxymercuration, but the alcohol (ROH) adds: a Markovnikov ether."),
        alkene("r07", "Hydroboration–oxidation", "1) BH₃·THF 2) H₂O₂, OH⁻", "2-methylcyclopentanol",
               "Anti-Markovnikov, syn addition: OH on the less substituted carbon."),
        alkene("r08", "Bromination", "Br₂, CCl₄", "trans-1,2-dibromo-1-methylcyclopentane",
               "Anti addition through a bromonium ion: the two Br atoms end up trans."),
        alkene("r09", "Halohydrin formation", "Br₂, H₂O", "2-bromo-1-methylcyclopentanol",
               "Water opens the bromonium ion at the more substituted carbon: OH there, Br anti on the other carbon."),
        alkene("r10", "Epoxidation", "MCPBA, CCl₄", "1-methylcyclopentene oxide",
               "A peroxyacid delivers one O to both carbons at once: an epoxide."),
        alkene("r11", "Anti dihydroxylation", "RCO₃H, H₂O", "trans-1-methylcyclopentane-1,2-diol",
               "The oxygens arrive one at a time: the epoxide forms, then water attacks from the back side, so the two OH groups end up trans. (OsO₄ or cold KMnO₄ gives the cis diol.)"),
        alkene("r12", "Cyclopropanation with diazomethane", "CH₂N₂", "1-methylbicyclo[3.1.0]hexane",
               "CH₂N₂ gives a carbene (:CH₂) that adds across the double bond: a cyclopropane."),
        alkene("r13", "Simmons–Smith cyclopropanation", "CH₂I₂, Zn(Cu)", "1-methylbicyclo[3.1.0]hexane",
               "CH₂I₂ and Zn(Cu) form a carbenoid that adds CH₂ across the double bond: a cyclopropane."),
        alkene("r14", "Dichlorocarbene addition", "CHCl₃, NaOH", "6,6-dichloro-1-methylbicyclo[3.1.0]hexane",
               "CHCl₃ and NaOH form :CCl₂, which adds to give a dichlorocyclopropane."),
        alkene("r15", "Catalytic hydrogenation", "H₂, Pt", "methylcyclopentane",
               "Two H atoms add from the same face: the alkane."),
        alkene("r16", "Syn dihydroxylation (OsO₄)", "1) OsO₄ 2) H₂O₂, OH⁻", "cis-1-methylcyclopentane-1,2-diol",
               "OsO₄ adds both oxygens at once through a cyclic osmate ester, so both OH groups end up on the same face: a cis diol. (Opening an epoxide gives the trans diol instead.)"),
        alkene("r17", "Syn dihydroxylation (cold KMnO₄)", "KMnO₄, H₂O, neutral, cold", "cis-1-methylcyclopentane-1,2-diol",
               "Cold, neutral KMnO₄ adds both oxygens at once through a cyclic manganate ester, so both OH groups end up on the same face: a cis diol. (Hot KMnO₄ cleaves the C=C instead.)"),
        alkene("r18", "Oxidative cleavage (hot KMnO₄)", "KMnO₄, OH⁻, warm, conc.", "5-oxohexanoic acid",
               "The double bond is cut: the carbon with an H becomes a carboxylic acid, the other a ketone."),
        alkene("r19", "Ozonolysis", "1) O₃ 2) Me₂S", "5-oxohexanal",
               "The double bond is cut; with Me₂S the carbon with an H becomes an aldehyde, the other a ketone."),
        metathesis("r20", "Ring-opening metathesis polymerization (ROMP)", "Grubbs catalyst", "ROMP polymer",
                   "Grubbs catalyst opens the strained ring and links the pieces into a polymer."),
        metathesis("r21", "Cross metathesis", "Grubbs catalyst", "3-ethyl-2-methylpent-2-ene",
                   "Grubbs catalyst swaps the alkene halves: a Me₂C= half joins an =CEt₂ half."),
        metathesis("r22", "Ring-closing metathesis", "Grubbs catalyst", "1-methylcyclopentene",
                   "The two ends of the diene join into a ring, releasing ethylene."),
        metathesis("r23", "Polymerization", "various reagents", "polyalkene",
                   "Alkene monomers add one after another to a growing chain.", reversible: false),
        alkyne("r24", .propyne, "Addition of 2 HBr", "2 HBr", "2,2-dibromopropane",
               "Markovnikov twice: both Br atoms end up on the more substituted carbon."),
        alkyne("r25", .propyne, "Anti-Markovnikov addition of HBr", "HBr, ROOR", "1-bromopropene",
               "Radical addition puts Br on the end carbon, giving a mix of E and Z alkenes."),
        alkyne("r26", .propyne, "Hydration (HgSO₄, H₂SO₄)", "HgSO₄, H₂SO₄", "acetone",
               "Markovnikov addition of water gives an enol, which tautomerizes to a ketone."),
        alkyne("r27", .propyne, "Hydroboration–oxidation", "1) Sia₂BH 2) H₂O₂, OH⁻", "propanal",
               "Anti-Markovnikov: the enol tautomerizes to an aldehyde. The bulky Sia₂BH adds only once."),
        alkyne("r28", .propyne, "Complete hydrogenation", "2 H₂, Pt", "propane",
               "Two H₂ add with Pt: all the way to the alkane."),
        alkyne("r29", .propyne, "Addition of 2 Br₂", "2 Br₂", "1,1,2,2-tetrabromopropane",
               "Two Br₂ add across the triple bond: a tetrabromide."),
        step("r35", 1, "Deprotonation with NaNH₂", "NaNH₂", "sodium propynide",
             "NaNH₂ removes the acidic terminal H: a sodium acetylide."),
        step("r36", 1, "Silver acetylide", "Ag⁺", "silver propynide",
             "Ag⁺ replaces the terminal H, forming a silver acetylide."),
        step("r37", 1, "Copper acetylide", "Cu⁺", "copper propynide",
             "Cu⁺ replaces the terminal H, forming a copper acetylide."),
        step("r35", 2, "Alkylation of an acetylide", "Et–Br", "2-pentyne",
             "The acetylide attacks Et–Br (SN2): a new C–C bond."),
        step("r36", 2, "Protonation", "HCl", "propyne",
             "HCl puts the H back: propyne again."),
        step("r37", 2, "Protonation", "HCl", "propyne",
             "HCl puts the H back: propyne again."),
        alkyne("r30", .butyne, "Lindlar reduction", "H₂, Lindlar catalyst", "cis-2-butene",
               "The poisoned catalyst stops at the alkene: syn addition gives the cis alkene."),
        alkyne("r31", .butyne, "Dissolving-metal reduction", "Na, NH₃", "trans-2-butene",
               "Na in NH₃ adds the H atoms one at a time: the trans alkene."),
        alkyne("r32", .butyne, "Oxidative cleavage (hot KMnO₄)", "KMnO₄, OH⁻, warm, conc.", "acetic acid",
               "The triple bond is cut: each carbon becomes a carboxylic acid."),
        alkyne("r33", .butyne, "Oxidation (neutral KMnO₄)", "KMnO₄, H₂O, neutral", "2,3-butanedione",
               "Under neutral conditions both carbons of the triple bond become C=O: a 1,2-diketone."),
        alkyne("r34", .butyne, "Ozonolysis", "1) O₃ 2) Me₂S", "acetic acid",
               "Ozonolysis cuts an internal alkyne into two carboxylic acids."),
    ]
}

// MARK: Drawing

/// One drawing from the textbook figure, at the same scale as the others (so the text sizes match),
/// shrinking only if it has to fit.
struct StructureImage: View {
    let name: String
    var scale: CGFloat = 1
    var label: String = ""

    var body: some View {
        let size = UIImage(named: name)?.size ?? CGSize(width: 100, height: 50)
        Image(name)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(maxWidth: size.width * scale, maxHeight: size.height * scale)
            .accessibilityLabel(label)
    }
}

/// A reaction arrow (or equilibrium arrows) with the reagents drawing above it
struct ReagentArrow: View {
    let reagentsImage: String?      // nil: a "?" for the reagents to name
    var reversible = false
    var scale: CGFloat = 1
    var label: String = ""
    var reagentsText: String? = nil // typeset reagents instead of a drawing (Ch. 21 roadmap)

    var body: some View {
        VStack(spacing: 3) {
            if let reagentsText {
                Text(reagentsText).font(.caption).multilineTextAlignment(.center).foregroundStyle(.black)
            } else if let reagentsImage {
                StructureImage(name: reagentsImage, scale: scale, label: label)
            } else {
                Text("?").font(.title.bold()).foregroundStyle(.orange)
            }
            Canvas { context, size in
                let y = size.height / 2
                var path = Path()
                if reversible {
                    path.move(to: CGPoint(x: 0, y: y - 2)); path.addLine(to: CGPoint(x: size.width, y: y - 2))
                    path.move(to: CGPoint(x: size.width - 7, y: y - 6)); path.addLine(to: CGPoint(x: size.width, y: y - 2))
                    path.move(to: CGPoint(x: size.width, y: y + 2)); path.addLine(to: CGPoint(x: 0, y: y + 2))
                    path.addLine(to: CGPoint(x: 7, y: y + 6))
                    context.stroke(path, with: .color(.black), lineWidth: 1.3)
                } else {
                    path.move(to: CGPoint(x: 0, y: y)); path.addLine(to: CGPoint(x: size.width - 2, y: y))
                    context.stroke(path, with: .color(.black), lineWidth: 1.5)
                    var head = Path()
                    head.move(to: CGPoint(x: size.width, y: y))
                    head.addLine(to: CGPoint(x: size.width - 9, y: y - 4))
                    head.addLine(to: CGPoint(x: size.width - 9, y: y + 4))
                    head.closeSubpath()
                    context.fill(head, with: .color(.black))
                }
            }
            .frame(height: 12)
        }
        .frame(minWidth: 56)
        .fixedSize()   // only as wide as the reagents, so the structures get the room
    }
}

/// White "paper" card the drawings sit on, in light and dark mode
struct PaperCard: ViewModifier {
    var highlight: Color? = nil
    func body(content: Content) -> some View {
        content
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 12).fill(.white))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(highlight ?? .black.opacity(0.12), lineWidth: highlight == nil ? 1 : 3))
    }
}

extension View {
    func paperCard(highlight: Color? = nil) -> some View { modifier(PaperCard(highlight: highlight)) }
}
