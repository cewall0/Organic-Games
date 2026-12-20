//
//  GameChoiceView.swift
//  Organic Games
//
//  Created by Chad Wallace on 8/8/24.
//

import SwiftUI
import WallaceAds

struct GameChoiceView: View {
    @Environment(GameViewModel.self) private var viewModel
    @State var path = NavigationPath()
    private let plus = PlusStore.shared
    @AppStorage("lastGame") private var lastGame = ""
    @State private var showPaywall = false

    func reset() {
        self.path = NavigationPath()
    }

    var body: some View {
        NavigationStack(path: $path) {
            VStack {
                HStack{
                    if WallaceAds.privacyOptionsRequired {
                        Button {
                            WallaceAds.presentPrivacyOptions()
                        } label: {
                            Image(systemName: "hand.raised.circle")
                                .resizable()
                                .frame(width: 30, height: 30)
                                .padding(.leading)
                                .foregroundColor(.gray)
                        }
                        .accessibilityLabel("Ad privacy settings")
                    }
                    Spacer()
                    Link(destination: URL(string: "https://wallacewaysoftware.com/organic-games/")!) {
                        Image(systemName: "questionmark.circle")
                            .resizable()
                            .frame(width: 30, height: 30)
                            .padding(.trailing)
                            .foregroundColor(.gray)
                    }
                    .accessibilityLabel("Help")
                }
                ScrollView {
                    VStack(spacing: 14) {
                        Image("OrganicGamesTitle")
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: 300)

                        // Pick up where they left off
                        if let (topic, game) = GameType(rawValue: lastGame).flatMap(GameTopic.containing) {
                            Button { open(game.type, fromHome: true) } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "play.circle.fill").font(.title).foregroundStyle(topic.tint)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Continue").font(.caption.bold()).foregroundStyle(.secondary)
                                        Text(game.title).font(.headline).foregroundStyle(.primary)
                                        if let p = game.progress {
                                            Text("\(p.done) of \(p.total) mastered").font(.caption).foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                }
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 14).fill(topic.tint.opacity(0.12)))
                            }
                            .buttonStyle(.plain)
                        }

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            ForEach(GameTopic.all) { topic in
                                NavigationLink(value: topic) { TopicCard(topic: topic, isPlus: plus.isPlus) }
                                    .buttonStyle(.plain)
                            }
                        }

                        if !plus.isPlus && plus.canSell {
                            Button { showPaywall = true } label: { PlusHomeCard() }
                                .buttonStyle(.plain)
                        }

                        TextbookCard()
                    }
                    .padding(.horizontal)
                    .padding(.bottom)
                    .frame(maxWidth: 600)
                    .frame(maxWidth: .infinity)
                }

                Spacer(minLength: 0)

                if !plus.isPlus {
                    BannerAdView()
                }

            }
            .onAppear(perform: {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                WallaceAds.start()
                            }
                        })

            .sheet(isPresented: $showPaywall) { NavigationStack { PlusPaywall() } }
            .onAppear { FreeRounds.refresh() }
            #if DEBUG
            .onAppear { if CommandLine.arguments.contains("-openPaywall") { showPaywall = true } }   // screenshots
            #endif

            .navigationDestination(for: GameTopic.self) { topic in
                TopicView(topic: topic) { open($0, fromHome: false) }
            }
            .navigationDestination(for: GameType.self) { gameType in
                switch gameType {
                case .game6:
                    // This will navigate to AminoAcidChoiceView to make selections
                    AminoAcidChoiceView(path: $path)
                case .game6Started:
                    // This will navigate to GameView for Game 6 after selections are made
                    GameView(path: $path, gameType: .game6)
                case .game7:
                    // This will navigate to RSGameView
                    RSGameView(path: $path)
                case .irSpectra:
                    NameThatSpectrumView()
                case .irTiles:
                    if let set = StudySet.all.first(where: { $0.id == "ir-tiles" }) {
                        TileGameView(pile: TilePile(set: set))
                    }
                case .msPatterns:
                    NameThatPatternView()
                case .msTiles:
                    if let set = StudySet.all.first(where: { $0.id == "ms-tiles" }) {
                        TileGameView(pile: TilePile(set: set))
                    }
                case .rxnPredict:
                    ReactionQuizView(mode: .product)
                case .rxnReagents:
                    ReactionQuizView(mode: .reagents)
                case .rxnTiles:
                    ReactionTilesMenu()
                case .synthesis:
                    SynthesisView()
                case .mechanism:
                    MechanismView()
                case .aromaticRoadmap:
                    BenzeneRoadmapView()
                case .aromaticBuild:
                    AromaticBuildView()
                case .alcoholBuild:
                    AlcoholBuildView()
                case .rxnReagentsAlcohol:
                    AlcoholReagentsView()
                case .rxnTilesAlcohol:
                    TileGameView(pile: .alcohol)
                case .rxnReagentsCh13:
                    Ch13ReagentsView()
                case .rxnTilesCh13:
                    TileGameView(pile: .ch13)
                case .rxnReagentsCh21:
                    Ch21ReagentsView()
                case .rxnTilesCh21:
                    TileGameView(pile: .ch21)
                case .newBond:
                    NewBondView()
                case .nameCondensation:
                    NameCondensationView()
                case .decarbBlitz:
                    DecarbBlitzView()
                case .rxnReagentsCh16:
                    Ch16ReagentsView()
                case .dielsAlder:
                    NewBondView(game: .dielsAlder)
                case .dielsAlderPick:
                    DielsAlderPickView()
                case .aromaticity:
                    AromaticityView()
                case .chairBuild:
                    ChairBuildView()
                case .chairFlip:
                    ChairFlipView()
                case .chairDraw:
                    ChairDrawView()
                case .newman:
                    NewmanView()
                case .periodicTable:
                    PeriodicTableView(tryPlus: { path.append($0) })
                case .alkaneName:
                    AlkaneNameView()
                case .findNucleophile:
                    NucElecView(game: .nucleophile)
                case .findElectrophile:
                    NucElecView(game: .electrophile)
                case .drawArrow:
                    DrawArrowView()
                case .resonanceCharge:
                    ResonanceChargeView()
                case .acidBase:
                    AcidBaseView()
                case .rxnTilesCh16:
                    TileGameView(pile: .ch16)
                case .triangle:
                    TriangleView()
                case .rxnReagentsCh22:
                    Ch22ReagentsView()
                case .rxnTilesCh22:
                    TileGameView(pile: .ch22)
                case .rxnReagentsCh15:
                    Ch15ReagentsView()
                case .rxnTilesCh15:
                    TileGameView(pile: .ch15)
                case .aromaticDirectors:
                    DirectorBlitzView()
                case .chiralBlitz:
                    ChiralBlitzView()
                case .spotStereocenters:
                    SpotStereocentersView()
                case .isomerMatch:
                    IsomerMatchView()
                case .fischerRS:
                    FischerRSView()
                case .nmrCount:
                    CountSignalsView()
                case .nmrShift:
                    ShiftDropView(nucleus: .proton)
                case .nmrC13:
                    ShiftDropView(nucleus: .carbon)
                case .nmrDEPT:
                    DEPTView()
                case .rxnBuild:
                    BuildProductView()
                case .rxnBuildAlkyne:
                    AlkyneBuildView()
                case .aaClasses:
                    SideChainView()
                case .aaLookAlikes:
                    LookAlikesView()
                case .aaCharge:
                    ChargeView()
                case .nmrSplit:
                    SplitView()
                case .rxnBuildCarbonyl:
                    CarbonylBuildView()
                case .rxnReagentsCarbonyl:
                    CarbonylReagentsView()
                case .rxnTilesCarbonyl:
                    TileGameView(pile: .carbonyl)
                case .rxn9Predict:
                    ReactionQuizView(mode: .product, chapter: .ch9)
                case .rxn9Reagents:
                    ReactionQuizView(mode: .reagents, chapter: .ch9)
                case .rxn9Tiles:
                    TileGameView(pile: TilePile(chapter: .ch9))
                case .rxn10Reagents:
                    ReactionQuizView(mode: .reagents, chapter: .ch10)
                case .rxn10Tiles:
                    TileGameView(pile: TilePile(chapter: .ch10))
                case .rxnTilesAlkene:
                    TileGameView(pile: TilePile(reactions: .alkene))
                case .rxnTilesPropyne:
                    TileGameView(pile: TilePile(reactions: .propyne))
                case .rxnTilesButyne:
                    TileGameView(pile: TilePile(reactions: .butyne))
                default:
                    // All other games navigate to GameView as usual
                    GameView(path: $path, gameType: gameType)
                }
            }
        }
    }

    /// Starts a game: from the home page (Continue) the stack starts fresh; from a topic page the game goes on
    /// top, so Back returns to the topic.
    private func open(_ type: GameType, fromHome: Bool) {
        if fromHome { reset() }
        switch type {
        case .game1, .game2, .game3, .game4, .game5:
            viewModel.gameType = type
            viewModel.resetGame(for: type)
        case .game6:
            viewModel.gameType = .game6   // AminoAcidChoiceView picks the amino acids first
        default:
            break
        }
        path.append(type)
        lastGame = type.rawValue
    }
}
