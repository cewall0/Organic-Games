//
//  GameCatalog.swift
//  Organic Games
//
//  The home page's topics and the games under each, free and Plus side by side. A new game or chapter is
//  one entry here (plus its navigation destination in GameChoiceView).
//

import SwiftUI

struct GameEntry: Identifiable {
    enum Style {
        case tiles, quiz, blitz, build

        var label: String {
            switch self {
            case .tiles: return "Tile match"
            case .quiz: return "Quiz"
            case .blitz: return "Blitz"
            case .build: return "Build"
            }
        }
        var icon: String {
            switch self {
            case .tiles: return "square.on.square"
            case .quiz: return "checklist"
            case .blitz: return "bolt.fill"
            case .build: return "hammer.fill"
            }
        }
    }

    let title: String
    let type: GameType
    let style: Style
    var isPlus = false
    var mastery: [(setID: String, keys: [String])] = []   // what "mastered" counts, for Plus games
    var id: GameType { type }

    /// Mastered items and total, or nil for games that don't track mastery
    var progress: (done: Int, total: Int)? {
        guard !mastery.isEmpty else { return nil }
        let store = MasteryStore.shared
        return mastery.reduce((0, 0)) { sum, m in (sum.0 + store.masteredCount(setID: m.setID, keys: m.keys), sum.1 + m.keys.count) }
    }
}

struct GameTopic: Identifiable, Hashable {
    struct Section {
        let title: String?
        let games: [GameEntry]
        var link: URL? = nil    // that chapter in the free textbook
    }

    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color
    let sections: [Section]

    var games: [GameEntry] { sections.flatMap(\.games) }

    var progress: (done: Int, total: Int)? {
        let parts = games.compactMap(\.progress)
        guard !parts.isEmpty else { return nil }
        return parts.reduce((0, 0)) { ($0.0 + $1.done, $0.1 + $1.total) }
    }

    static func == (a: GameTopic, b: GameTopic) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    static func containing(_ type: GameType) -> (GameTopic, GameEntry)? {
        for topic in all { if let game = topic.games.first(where: { $0.type == type }) { return (topic, game) } }
        return nil
    }

    static let textbookURL = URL(string: "https://organicchemistryguide.com/all-lessons/")!
    private static func textbook(_ slug: String) -> URL { URL(string: "https://organicchemistryguide.com/\(slug)/")! }
    private static func studySetKeys(_ id: String) -> [String] { StudySet.all.first { $0.id == id }?.keys ?? [] }
    private static func reactionKeys(_ group: ReactionGroup) -> [String] { OrgReaction.all.filter { $0.group == group }.map(\.id) }

    static let all: [GameTopic] = [
        GameTopic(id: "basics", title: "Basics", subtitle: "Periodic table, functional groups, charges, aromaticity",
                  icon: "atom", tint: .teal, sections: [
                    Section(title: "Ch. 1 Periodic Table and Trends", games: [
                        GameEntry(title: PeriodicTableView.title, type: .periodicTable, style: .build),
                    ], link: textbook("memorizing-periodic-table")),
                    Section(title: "Ch. 2 Bonding and Structure", games: [
                        GameEntry(title: "Functional Groups", type: .game1, style: .tiles),
                        GameEntry(title: "Functional Group Suffixes", type: .game2, style: .tiles),
                        GameEntry(title: "Formal Charges", type: .game3, style: .tiles),
                        GameEntry(title: "Hybridization", type: .game4, style: .tiles),
                    ], link: textbook("functional-group-study-cards")),
                    Section(title: "Ch. 4 Resonance", games: [
                        GameEntry(title: ResonanceChargeView.title, type: .resonanceCharge, style: .quiz, isPlus: true,
                                  mastery: [(ResonanceChargeView.setID, ResonanceChargeView.keys)]),
                    ], link: textbook("resonance-rules")),
                    Section(title: "Ch. 5 Acids and Bases", games: [
                        GameEntry(title: AcidBaseView.title, type: .acidBase, style: .quiz, isPlus: true,
                                  mastery: [(AcidBaseView.setID, AcidBaseView.keys)]),
                    ], link: textbook("acid-strength")),
                    Section(title: "Ch. 6 Alkanes", games: [
                        GameEntry(title: "Alkyl Groups", type: .game5, style: .tiles),
                        GameEntry(title: AlkaneNameView.title, type: .alkaneName, style: .quiz, isPlus: true,
                                  mastery: [(AlkaneNameView.setID, AlkaneNameView.keys)]),
                        GameEntry(title: NewmanView.title, type: .newman, style: .quiz, isPlus: true,
                                  mastery: [(NewmanView.setID, NewmanView.keys)]),
                        GameEntry(title: ChairDrawView.title, type: .chairDraw, style: .quiz, isPlus: true,
                                  mastery: [(ChairDrawView.setID, ChairDrawView.keys)]),
                        GameEntry(title: ChairFlipView.title, type: .chairFlip, style: .quiz, isPlus: true,
                                  mastery: [(ChairFlipView.setID, ChairFlipView.keys)]),
                        GameEntry(title: ChairBuildView.title, type: .chairBuild, style: .quiz, isPlus: true,
                                  mastery: [(ChairBuildView.setID, ChairBuildView.keys)]),
                    ], link: textbook("alkane-nomenclature")),
                    Section(title: "Ch. 8 Organic Reaction Basics", games: [
                        GameEntry(title: NEGame.nucleophile.title, type: .findNucleophile, style: .quiz, isPlus: true,
                                  mastery: [(NEGame.nucleophile.setID, NEGame.nucleophile.keys)]),
                        GameEntry(title: NEGame.electrophile.title, type: .findElectrophile, style: .quiz, isPlus: true,
                                  mastery: [(NEGame.electrophile.setID, NEGame.electrophile.keys)]),
                        GameEntry(title: DrawArrowView.title, type: .drawArrow, style: .quiz, isPlus: true,
                                  mastery: [(DrawArrowView.setID, DrawArrowView.keys)]),
                    ], link: textbook("finding-nucleophilic-sites")),
                    Section(title: "Ch. 20 Aromaticity", games: [
                        GameEntry(title: AromaticityView.title, type: .aromaticity, style: .quiz, isPlus: true,
                                  mastery: [(AromaticityView.setID, AromaticityView.keys)]),
                    ], link: textbook("aromatic-antiaromatic-nonaromatic")),
                  ]),
        GameTopic(id: "stereo", title: "Stereochemistry", subtitle: "Chirality, isomers, R and S",
                  icon: "arrow.triangle.2.circlepath", tint: .purple, sections: [
                    // In the book's order: 7.2 chirality, 7.3 R and S, 7.4 Fischer projections, 7.5 types of isomers
                    Section(title: "Ch. 7 Stereochemistry", games: [
                        GameEntry(title: "Chiral or Achiral?", type: .chiralBlitz, style: .blitz, isPlus: true,
                                  mastery: [(ChiralBlitzView.setID, ChiralBlitzView.keys)]),
                        GameEntry(title: "Spot the Stereocenters", type: .spotStereocenters, style: .quiz, isPlus: true,
                                  mastery: [(SpotStereocentersView.setID, SpotStereocentersView.keys)]),
                        GameEntry(title: "R & S Stereochemistry", type: .game7, style: .blitz),
                        GameEntry(title: "Fischer R and S", type: .fischerRS, style: .quiz, isPlus: true,
                                  mastery: [(FischerRSView.setID, FischerRSView.keys)]),
                        GameEntry(title: "Isomer Match", type: .isomerMatch, style: .quiz, isPlus: true,
                                  mastery: [(IsomerMatchView.setID, IsomerMatchView.keys)]),
                    ], link: textbook("stereochemistry-introduction")),
                  ]),
        GameTopic(id: "spectroscopy", title: "Spectroscopy", subtitle: "IR, mass spec and NMR",
                  icon: "waveform.path.ecg", tint: .blue, sections: [
                    Section(title: "Ch. 3 IR Spectroscopy", games: [
                        GameEntry(title: "Name That Spectrum", type: .irSpectra, style: .quiz, isPlus: true,
                                  mastery: [(NameThatSpectrumView.setID, IRSpectrum.all.map(\.id))]),
                        GameEntry(title: "IR Tile Match", type: .irTiles, style: .tiles, isPlus: true,
                                  mastery: [("ir-tiles", studySetKeys("ir-tiles"))]),
                    ], link: textbook("infrared-spectroscopy")),
                    Section(title: "Ch. 3 Mass Spectrometry", games: [
                        GameEntry(title: "Name That Pattern", type: .msPatterns, style: .quiz, isPlus: true,
                                  mastery: [(NameThatPatternView.setID, MSAtom.allCases.map(\.rawValue))]),
                        GameEntry(title: "Mass Spec Tile Match", type: .msTiles, style: .tiles, isPlus: true,
                                  mastery: [("ms-tiles", studySetKeys("ms-tiles"))]),
                    ], link: textbook("mass-spectrometry")),
                    Section(title: "Ch. 12 NMR", games: [
                        GameEntry(title: "Count the Signals", type: .nmrCount, style: .quiz, isPlus: true,
                                  mastery: [(CountSignalsView.setID, CountSignalsView.keys)]),
                        GameEntry(title: "¹H Chemical Shifts", type: .nmrShift, style: .quiz, isPlus: true,
                                  mastery: [(Nucleus.proton.setID, Nucleus.proton.keys)]),
                        GameEntry(title: "¹H Splitting", type: .nmrSplit, style: .quiz, isPlus: true,
                                  mastery: [(SplitView.setID, SplitView.keys)]),
                        GameEntry(title: "¹³C Chemical Shifts", type: .nmrC13, style: .quiz, isPlus: true,
                                  mastery: [(Nucleus.carbon.setID, Nucleus.carbon.keys)]),
                        GameEntry(title: "DEPT", type: .nmrDEPT, style: .blitz, isPlus: true,
                                  mastery: [(DEPTView.setID, DEPTView.keys)]),
                    ], link: textbook("nmr-introduction")),
                  ]),
        GameTopic(id: "reactions", title: "Reactions", subtitle: "Alkyl halides, alkenes, alkynes, alcohols, carbonyls and aromatics",
                  icon: "arrow.right.circle", tint: .orange, sections: [
                    // No Predict the Product here: the summary's wrong products differ only by halogen or skeleton,
                    // so they were too easy. Product questions for Ch. 9 belong in a mechanism game (SN1/SN2/E1/E2).
                    Section(title: "Ch. 9 Alkyl Halides", games: [
                        GameEntry(title: "Which Mechanism?", type: .mechanism, style: .quiz, isPlus: true,
                                  mastery: [(MechanismView.setID, MechanismQuestion.all.map(\.id))]),
                        GameEntry(title: "Name the Reagents", type: .rxn9Reagents, style: .quiz, isPlus: true,
                                  mastery: [(ReactionQuizView.Mode.reagents.setID(.ch9), ReactionQuizView.Mode.reagents.reactions(.ch9).map(\.id))]),
                        GameEntry(title: "Reaction Tiles", type: .rxn9Tiles, style: .tiles, isPlus: true,
                                  mastery: [("rxn-tiles-ch9", ReactionChapter.ch9.reactions.map(\.id))]),
                    ], link: textbook("alkyl-halides-introduction")),
                    Section(title: "Ch. 10 Alkenes & Alkynes", games: [
                        GameEntry(title: "Name the Reagents", type: .rxn10Reagents, style: .quiz, isPlus: true,
                                  mastery: [(ReactionQuizView.Mode.reagents.setID(.ch10), ReactionQuizView.Mode.reagents.reactions(.ch10).map(\.id))]),
                        GameEntry(title: "Reaction Tiles", type: .rxn10Tiles, style: .tiles, isPlus: true,
                                  mastery: [("rxn-tiles-ch10", ReactionChapter.ch10.reactions.map(\.id))]),
                    ], link: textbook("alkenes-and-alkynes")),
                    Section(title: "Ch. 11 Alkene & Alkyne Reactions", games: [
                        GameEntry(title: "Predict the Product", type: .rxnPredict, style: .quiz, isPlus: true,
                                  mastery: [(ReactionQuizView.Mode.product.setID(.ch11), ReactionQuizView.Mode.product.reactions(.ch11).map(\.id))]),
                        GameEntry(title: "Build the Product: Alkenes", type: .rxnBuild, style: .build, isPlus: true,
                                  mastery: [(BuildProductView.setID, BuildProductView.keys)]),
                        GameEntry(title: "Build the Product: Alkynes", type: .rxnBuildAlkyne, style: .build, isPlus: true,
                                  mastery: [(AlkyneBuildView.setID, AlkyneBuildView.keys)]),
                        GameEntry(title: "Name the Reagents", type: .rxnReagents, style: .quiz, isPlus: true,
                                  mastery: [(ReactionQuizView.Mode.reagents.setID(.ch11), ReactionQuizView.Mode.reagents.reactions(.ch11).map(\.id))]),
                        GameEntry(title: "Reaction Tiles", type: .rxnTiles, style: .tiles, isPlus: true,
                                  mastery: [ReactionGroup.alkene, .propyne, .butyne].map { ("rxn-tiles-\($0.rawValue)", reactionKeys($0)) }),
                    ], link: textbook("electrophilic-attack")),
                    Section(title: "Ch. 13 Alcohol Synthesis", games: [
                        GameEntry(title: "Name the Reagents", type: .rxnReagentsCh13, style: .quiz, isPlus: true,
                                  mastery: [(Ch13ReagentsView.setID, Ch13ReagentsView.keys)]),
                        GameEntry(title: "Reaction Tiles", type: .rxnTilesCh13, style: .tiles, isPlus: true,
                                  mastery: [("rxn-tiles-ch13", TilePile.ch13.keys)]),
                    ], link: textbook("alcohol-synthesis-summary")),
                    Section(title: "Ch. 14 Alcohol Reactions", games: [
                        GameEntry(title: "Build the Product: Alcohols", type: .alcoholBuild, style: .build, isPlus: true,
                                  mastery: [(AlcoholBuildView.setID, AlcoholBuildView.keys)]),
                        GameEntry(title: "Name the Reagents", type: .rxnReagentsAlcohol, style: .quiz, isPlus: true,
                                  mastery: [(AlcoholReagentsView.setID, AlcoholReagentsView.keys)]),
                        GameEntry(title: "Reaction Tiles", type: .rxnTilesAlcohol, style: .tiles, isPlus: true,
                                  mastery: [("rxn-tiles-ch14", TilePile.alcohol.keys)]),
                    ], link: textbook("alcohol-reaction-summary")),
                    Section(title: "Ch. 15 Ethers & Epoxides", games: [
                        GameEntry(title: "Triangle Reactions", type: .triangle, style: .quiz, isPlus: true,
                                  mastery: [(TriangleView.setID, TriangleView.keys)]),
                        GameEntry(title: "Name the Reagents", type: .rxnReagentsCh15, style: .quiz, isPlus: true,
                                  mastery: [(Ch15ReagentsView.setID, Ch15ReagentsView.keys)]),
                        GameEntry(title: "Reaction Tiles", type: .rxnTilesCh15, style: .tiles, isPlus: true,
                                  mastery: [("rxn-tiles-ch15", TilePile.ch15.keys)]),
                    ], link: textbook("triangle-reactions")),
                    Section(title: "Ch. 16 Carbonyl Compounds", games: [
                        GameEntry(title: "Name the Reagents", type: .rxnReagentsCh16, style: .quiz, isPlus: true,
                                  mastery: [(Ch16ReagentsView.setID, Ch16ReagentsView.keys)]),
                        GameEntry(title: "Reaction Tiles", type: .rxnTilesCh16, style: .tiles, isPlus: true,
                                  mastery: [("rxn-tiles-ch16", TilePile.ch16.keys)]),
                    ], link: textbook("carbonyl-synthesis-summary")),
                    Section(title: "Ch. 17 Carbonyl Reactions", games: [
                        GameEntry(title: "Build the Product: Carbonyls", type: .rxnBuildCarbonyl, style: .build, isPlus: true,
                                  mastery: [(CarbonylBuildView.setID, CarbonylBuildView.keys)]),
                        GameEntry(title: "Name the Reagents", type: .rxnReagentsCarbonyl, style: .quiz, isPlus: true,
                                  mastery: [(CarbonylReagentsView.setID, CarbonylReagentsView.keys)]),
                        GameEntry(title: "Reaction Tiles", type: .rxnTilesCarbonyl, style: .tiles, isPlus: true,
                                  mastery: [("rxn-tiles-ch17", TilePile.carbonyl.keys)]),
                    ], link: textbook("carbonyl-reaction-summary")),
                    Section(title: "Ch. 18 Enolates", games: [
                        GameEntry(title: "Find the New Bond", type: .newBond, style: .quiz, isPlus: true,
                                  mastery: [(NewBondView.setID, NewBondView.keys)]),
                        GameEntry(title: "Name That Condensation", type: .nameCondensation, style: .quiz, isPlus: true,
                                  mastery: [(NameCondensationView.setID, NameCondensationView.keys)]),
                        GameEntry(title: "Decarboxylation Blitz", type: .decarbBlitz, style: .quiz, isPlus: true,
                                  mastery: [(DecarbBlitzView.setID, DecarbBlitzView.keys)]),
                    ], link: textbook("enolate-reaction-summary")),
                    Section(title: "Ch. 19 Conjugated Alkenes", games: [
                        GameEntry(title: NBGame.dielsAlder.catalogTitle, type: .dielsAlder, style: .quiz, isPlus: true,
                                  mastery: [(NBGame.dielsAlder.setID, NBGame.dielsAlder.keys)]),
                        GameEntry(title: DielsAlderPickView.title, type: .dielsAlderPick, style: .quiz, isPlus: true,
                                  mastery: [(DielsAlderPickView.setID, DielsAlderPickView.keys)]),
                    ], link: textbook("diels-alder")),
                    Section(title: "Ch. 21 Aromatic Compound Reactions", games: [
                        GameEntry(title: "Build the Product: Aromatics", type: .aromaticBuild, style: .build, isPlus: true,
                                  mastery: [(AromaticBuildView.setID, AromaticBuildView.keys)]),
                        GameEntry(title: "Name the Reagents", type: .rxnReagentsCh21, style: .quiz, isPlus: true,
                                  mastery: [(Ch21ReagentsView.setID, Ch21ReagentsView.keys)]),
                        GameEntry(title: "Reaction Tiles", type: .rxnTilesCh21, style: .tiles, isPlus: true,
                                  mastery: [("rxn-tiles-ch21", TilePile.ch21.keys)]),
                        GameEntry(title: "Director Blitz", type: .aromaticDirectors, style: .blitz, isPlus: true,
                                  mastery: [(DirectorBlitzView.setID, DirectorQuestion.all.map(\.id))]),
                    ], link: textbook("aromatic-reactions-introduction")),
                    Section(title: "Ch. 22 Amines and Nitriles", games: [
                        GameEntry(title: "Name the Reagents", type: .rxnReagentsCh22, style: .quiz, isPlus: true,
                                  mastery: [(Ch22ReagentsView.setID, Ch22ReagentsView.keys)]),
                        GameEntry(title: "Reaction Tiles", type: .rxnTilesCh22, style: .tiles, isPlus: true,
                                  mastery: [("rxn-tiles-ch22", TilePile.ch22.keys)]),
                    ], link: textbook("amine-nitrile-reaction-summary")),
                    Section(title: "Synthesis (Ch. 9–11)", games: [
                        GameEntry(title: "Synthesis Steps", type: .synthesis, style: .quiz, isPlus: true,
                                  mastery: [(SynthesisView.setID, SynthesisGap.all.map(\.id))]),
                    ], link: textbook("alkene-and-alkyne-reaction-problems")),
                  ]),
        GameTopic(id: "biochem", title: "Biochemistry", subtitle: "Amino acids",
                  icon: "leaf", tint: .green, sections: [
                    Section(title: nil, games: [
                        GameEntry(title: "Amino Acids", type: .game6, style: .tiles),
                        GameEntry(title: "Side-Chain Classes", type: .aaClasses, style: .blitz, isPlus: true,
                                  mastery: [(SideChainView.setID, SideChainView.keys)]),
                        GameEntry(title: "Look-Alikes", type: .aaLookAlikes, style: .quiz, isPlus: true,
                                  mastery: [(LookAlikesView.setID, LookAlikesView.keys)]),
                        GameEntry(title: "Charge at pH 7", type: .aaCharge, style: .quiz, isPlus: true,
                                  mastery: [(ChargeView.setID, ChargeView.keys)]),
                    ]),
                  ]),
    ]
}

// MARK: Views

/// Home-page card pointing to the free textbook the chapter numbers come from
struct TextbookCard: View {
    var body: some View {
        Link(destination: GameTopic.textbookURL) {
            HStack(spacing: 12) {
                Image(systemName: "book.fill").font(.title2).foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Free textbook").font(.headline).foregroundStyle(.primary)
                    Text("Chapter numbers follow WallaceWay Organic, Dr. Wallace's free textbook at organicchemistryguide.com.")
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right").font(.caption.bold()).foregroundStyle(.tertiary)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.orange.opacity(0.35), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

/// A small PLUS, FREE or FREE + PLUS tag
struct PriceTag: View {
    let plus: Bool
    var mixed = false   // a topic with both free and Plus games
    var body: some View {
        let orange = plus || mixed
        Text(mixed ? "FREE + PLUS" : plus ? "PLUS" : "FREE")
            .font(.caption2.bold())
            .foregroundStyle(orange ? .orange : .green)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(Capsule().fill((orange ? Color.orange : Color.green).opacity(0.15)))
    }
}

/// A home-page card for one topic
struct TopicCard: View {
    let topic: GameTopic
    let isPlus: Bool    // the student has Plus: no tags needed

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: topic.icon).font(.title2).foregroundStyle(topic.tint)
                Spacer()
                if !isPlus {
                    let plusGames = topic.games.filter(\.isPlus).count
                    PriceTag(plus: plusGames == topic.games.count,
                             mixed: plusGames > 0 && plusGames < topic.games.count)
                }
            }
            Text(topic.title).font(.headline).foregroundStyle(.primary)
            Text(topic.subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(2, reservesSpace: true)
            HStack {
                Text("\(topic.games.count) game\(topic.games.count == 1 ? "" : "s")").font(.caption.bold()).foregroundStyle(.secondary)
                Spacer()
            }
            if let p = topic.progress {
                ProgressView(value: Double(p.done), total: Double(max(1, p.total))).tint(topic.tint)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(topic.tint.opacity(0.35), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

/// One row on a topic page
struct GameRow: View {
    let game: GameEntry
    let tint: Color
    let isPlus: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: game.style.icon)
                .font(.title3).foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 10).fill(tint.opacity(0.12)))
            VStack(alignment: .leading, spacing: 2) {
                Text(game.title).font(.body.weight(.semibold)).foregroundStyle(.primary)
                HStack(spacing: 6) {
                    Text(game.style.label)
                    if let p = game.progress { Text("· \(p.done) of \(p.total) mastered") }
                }
                .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if game.isPlus && !isPlus { PriceTag(plus: true) }
            Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

/// The games in one topic
struct TopicView: View {
    let topic: GameTopic
    let open: (GameType) -> Void
    private let plus = PlusStore.shared

    var body: some View {
        List {
            ForEach(Array(topic.sections.enumerated()), id: \.offset) { _, section in
                Section {
                    ForEach(section.games) { game in
                        Button { open(game.type) } label: { GameRow(game: game, tint: topic.tint, isPlus: plus.isPlus) }
                            .buttonStyle(.plain)   // black titles, not link blue
                    }
                } header: {
                    HStack {
                        Text(section.title ?? "")
                        Spacer()
                        if let link = section.link {
                            Link(destination: link) { Label("Textbook", systemImage: "book") }
                                .font(.caption.bold())
                                .textCase(nil)
                                .accessibilityLabel("Read \(section.title ?? "this chapter") in the free textbook")
                        }
                    }
                }
            }
            if topic.games.contains(where: \.isPlus) {
                Section { } footer: { MasteryRule().frame(maxWidth: .infinity) }
            }
        }
        .navigationTitle(topic.title)
        .onAppear { FreeRounds.refresh() }   // back from a game: note a free round just used
    }
}
