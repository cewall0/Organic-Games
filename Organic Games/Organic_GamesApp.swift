//
//  Organic_GamesApp.swift
//  Organic Games
//
//  Created by Chad Wallace on 8/8/24.
//

import SwiftUI
import WallaceAds

@main
struct Organic_GamesApp: App {
    
    @State private var tiles = GameViewModel(gameType: .game1)
    
    init() {
        #if DEBUG
        // UI tests: -clearFreeRound <set> starts that game's free round fresh (a -freeRounds.<set> 0 argument would
        // pin the counter at 0 and hide what the game saves)
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "-clearFreeRound"), i + 1 < args.count {
            UserDefaults.standard.removeObject(forKey: "freeRounds." + args[i + 1])
            UserDefaults.standard.removeObject(forKey: "freeRoundsAt." + args[i + 1])
        }
        let useTestAds = true
        #else
        let useTestAds = false
        #endif
        WallaceAds.configure(.init(
            bannerID: "ca-app-pub-5511806561009019/7821042125",
            interstitialID: "ca-app-pub-5511806561009019/1523861549",
            interstitialInterval: 300, // rounds are short, so at most one every 5 minutes
            useTestAds: useTestAds,
            removeAdsProductID: "com.Wallace.OrganicGames.removeads"
        ))
    }
    
    var body: some Scene {
        WindowGroup {
            SplashScreenView()
                .environment(tiles)
                .onAppear { UIApplication.shared.isIdleTimerDisabled = true } // keep the screen awake during play
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                    FreeRounds.refresh()   // a week-old free round comes back
                }
        }
    }
}
