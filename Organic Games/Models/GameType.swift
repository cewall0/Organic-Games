// GameType.swift
import SwiftUI
import Foundation

enum GameType: String {   // raw value: remembering the last game played
    case game1
    case game2
    case game3
    case game4
    case game5
    case game6
    case game6Started // New case for Game 6 after selections are made.
    case game7
    case irSpectra   // Organic Games Plus: Name That Spectrum
    case irTiles     // Organic Games Plus: IR tile match
    case msPatterns  // Organic Games Plus: mass spec Name That Pattern
    case msTiles     // Organic Games Plus: mass spec tile match
    case rxnPredict  // Organic Games Plus: Ch. 11 Predict the Product
    case rxnReagents // Organic Games Plus: Ch. 11 Name the Reagents
    case rxnTiles    // Organic Games Plus: Ch. 11 Reaction Tiles (choose a pile)
    case rxnTilesAlkene, rxnTilesPropyne, rxnTilesButyne
    case rxn9Predict, rxn9Reagents, rxn9Tiles   // Organic Games Plus: Ch. 9 reaction summary
    case rxn10Reagents, rxn10Tiles             // Organic Games Plus: Ch. 10 reaction summary
    case aromaticRoadmap, aromaticDirectors   // Organic Games Plus: Ch. 21 Benzene Roadmap, Director Blitz
    case mechanism   // Organic Games Plus: Which Mechanism? (Ch. 9, SN1/SN2/E1/E2)
    case synthesis   // Organic Games Plus: Synthesis Steps (multistep routes from Ch. 11 problems)
    case chiralBlitz, spotStereocenters   // Organic Games Plus: Ch. 7 Chiral or Achiral?, Spot the Stereocenters
    case isomerMatch // Organic Games Plus: Ch. 7 Isomer Match
    case fischerRS   // Organic Games Plus: Ch. 7 Fischer R and S
    case nmrCount, nmrShift, nmrC13, nmrDEPT   // Organic Games Plus: Ch. 12 Count the Signals, ¹H and ¹³C Chemical Shifts, DEPT
    case rxnBuild    // Organic Games Plus: Ch. 11 Build the Product (alkenes)
    case rxnBuildAlkyne   // Organic Games Plus: Ch. 11 Build the Product: Alkynes
    case aaClasses   // Organic Games Plus: amino acid Side-Chain Classes
    case aaLookAlikes   // Organic Games Plus: amino acid Look-Alikes
    case aaCharge   // Organic Games Plus: amino acid Charge at pH 7
    case nmrSplit   // Organic Games Plus: Ch. 12 ¹H Splitting
    case rxnBuildCarbonyl   // Organic Games Plus: Ch. 17 Build the Product: Carbonyls
    case rxnReagentsCarbonyl   // Organic Games Plus: Ch. 17 Name the Reagents (reagent shelf)
    case rxnTilesCarbonyl   // Organic Games Plus: Ch. 17 Reaction Tiles
    case aromaticBuild   // Organic Games Plus: Ch. 21 Build the Product: Aromatics (replaces Benzene Roadmap in the catalog)
    case alcoholBuild    // Organic Games Plus: Ch. 14 Build the Product: Alcohols
    case rxnReagentsAlcohol   // Organic Games Plus: Ch. 14 Name the Reagents: Alcohols
    case rxnTilesAlcohol      // Organic Games Plus: Ch. 14 Reaction Tiles
    case rxnReagentsCh13      // Organic Games Plus: Ch. 13 Name the Reagents
    case rxnTilesCh13         // Organic Games Plus: Ch. 13 Reaction Tiles
    case rxnReagentsCh21      // Organic Games Plus: Ch. 21 Name the Reagents
    case rxnTilesCh21         // Organic Games Plus: Ch. 21 Reaction Tiles
    case newBond              // Organic Games Plus: Ch. 18 Find the New Bond
    case nameCondensation     // Organic Games Plus: Ch. 18 Name That Condensation
    case decarbBlitz          // Organic Games Plus: Ch. 18 Decarboxylation Blitz
    case rxnReagentsCh16      // Organic Games Plus: Ch. 16 Name the Reagents
    case rxnTilesCh16         // Organic Games Plus: Ch. 16 Reaction Tiles
    case rxnReagentsCh22      // Organic Games Plus: Ch. 22 Name the Reagents
    case rxnTilesCh22         // Organic Games Plus: Ch. 22 Reaction Tiles
    case rxnReagentsCh15      // Organic Games Plus: Ch. 15 Name the Reagents
    case rxnTilesCh15         // Organic Games Plus: Ch. 15 Reaction Tiles
    case dielsAlder           // Organic Games Plus: Ch. 19 Diels–Alder: Find the New Bonds
    case dielsAlderPick       // Organic Games Plus: Ch. 19 Diels–Alder: Pick the Product
    case aromaticity          // Organic Games Plus: Ch. 20 Aromatic, Antiaromatic, or Nonaromatic?
    case findNucleophile      // Organic Games Plus: Ch. 8 Find the Nucleophile
    case findElectrophile     // Organic Games Plus: Ch. 8 Find the Electrophile
    case drawArrow            // Organic Games Plus: Ch. 8 Draw the Arrow
    case resonanceCharge      // Organic Games Plus: Ch. 4 Where Does the Charge Go?
    case acidBase             // Organic Games Plus: Ch. 5 Which Is Stronger?
    case triangle             // Organic Games Plus: Ch. 11/14/15 Triangle Reactions
    case chairBuild           // Organic Games Plus: Ch. 6 Build the Chair
    case chairFlip            // Organic Games Plus: Ch. 6 Chair Flip
    case chairDraw            // Organic Games Plus: Ch. 6 Draw the Chair
    case newman               // Organic Games Plus: Ch. 6 Newman Projections
    case alkaneName           // Organic Games Plus: Ch. 6 Name the Alkane
    case periodicTable        // Free: Ch. 1 Memorize the Periodic Table
}
