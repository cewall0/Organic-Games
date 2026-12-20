//
//  PlusStore.swift
//  Organic Games
//
//  Organic Games Plus: an auto-renewing subscription that unlocks the study sets in full,
//  tracks mastery, and removes ads. Also the upsell pieces the games share: the paywall,
//  the free-round pitch, the cross-sell from free games, the home card and the rating ask.
//

import StoreKit
import SwiftUI

@MainActor
@Observable
final class PlusStore {
    static let shared = PlusStore()

    /// Display order on the paywall: yearly (best value) first, monthly (lowest commitment) last.
    static let productIDs = ["com.Wallace.OrganicGames.plus.yearly", "com.Wallace.OrganicGames.plus.semester",
                                    "com.Wallace.OrganicGames.plus.monthly"]
    static let yearlyID = "com.Wallace.OrganicGames.plus.yearly"
    static let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let privacyURL = URL(string: "https://wallacewaysoftware.com/organic-games/privacy/")!

    private(set) var isPlus = false
    /// Plus is on sale here and the store answered. False in storefronts where Plus isn't offered (the EU,
    /// for now), so the extra upsells (home card, cross-sell) stay hidden where they would lead nowhere.
    private(set) var canSell = false
    private var updates: Task<Void, Never>?

    private init() {
        #if DEBUG
        if CommandLine.arguments.contains("-plusDemo") { isPlus = true; return }
        if CommandLine.arguments.contains("-upsellDemo") { canSell = true }   // simulator screenshots without StoreKit
        #endif
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refresh()
            }
        }
        Task { await refresh() }
        Task { await loadAvailability() }
    }

    func refresh() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, Self.productIDs.contains(t.productID), t.revocationDate == nil {
                active = true
            }
        }
        isPlus = active
    }

    private func loadAvailability() async {
        if let found = try? await Product.products(for: Self.productIDs), !found.isEmpty { canSell = true }
    }
}

// MARK: What's in Plus

extension GameTopic {
    static var plusGames: [GameEntry] { all.flatMap(\.games).filter(\.isPlus) }

    /// Practice questions across the Plus games, rounded down to a ten ("520+")
    static var plusQuestionCount: Int {
        let n = plusGames.reduce(0) { sum, g in sum + g.mastery.reduce(0) { $0 + $1.keys.count } }
        return n / 10 * 10
    }
}

/// A free round that just ended, so the paywall can speak to it.
struct PaywallContext {
    let correct: Int
    let total: Int
    let things: String      // "molecules", "spectra", ...

    /// 80% or better
    var isStrong: Bool { total > 0 && correct * 5 >= total * 4 }

    var headline: String {
        if correct == total { return "Perfect round!" }
        return isStrong ? "\(correct) of \(total). Nice work!" : "You missed \(total - correct) of \(total)."
    }

    var pitch: String {
        isStrong ? "Keep it going with unlimited rounds of every Plus game."
                 : "Plus brings those \(things) back until they stick."
    }
}

// MARK: Paywall

/// The subscription screen. The billed price is the largest text on each plan and on the
/// buy button; the free trial and the per-month figure are smaller lines under it (App Review guideline 3.1.2(c)).
struct PlusPaywall: View {
    /// The free round that brought the student here, if any. A round with no questions counts as none.
    var context: PaywallContext? = nil

    @Environment(\.dismiss) private var dismiss

    @State private var products: [Product] = []
    @State private var trialEligible: Set<String> = []
    @State private var selectedID = PlusStore.yearlyID
    @State private var purchasing = false
    @State private var redeeming = false
    @State private var errorText: String?

    private var selected: Product? { products.first { $0.id == selectedID } }
    private var round: PaywallContext? { context.flatMap { $0.total > 0 ? $0 : nil } }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                if products.isEmpty {
                    ProgressView().padding(.vertical, 40)
                } else {
                    ForEach(products) { product in
                        PlanRow(product: product, trial: trial(for: product), badge: badge(for: product),
                                isSelected: product.id == selectedID)
                            .onTapGesture { selectedID = product.id }
                    }
                }
                if let errorText {
                    Text(errorText).font(.footnote).foregroundStyle(.red)
                }
                if let selected {
                    Button { Task { await buy(selected) } } label: {
                        Text("Subscribe for \(selected.displayPrice)/\(Self.unit(selected))")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    .disabled(purchasing)
                    Text(terms(for: selected))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                PlusGameList()
                HStack(spacing: 24) {
                    Button("Restore Purchases") { Task { await restore() } }
                    Button("Redeem a Code") { redeeming = true }
                }
                .font(.subheadline)
                HStack(spacing: 20) {
                    Link("Terms of Use", destination: PlusStore.termsURL)
                    Link("Privacy Policy", destination: PlusStore.privacyURL)
                }
                .font(.caption)
            }
            .padding()
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
        }
        .offerCodeRedemption(isPresented: $redeeming) { _ in
            Task {
                await PlusStore.shared.refresh()
                if PlusStore.shared.isPlus { dismiss() }
            }
        }
        .task { await load() }
    }

    private var header: some View {
        VStack(spacing: 14) {
            Image(systemName: round?.isStrong == true ? "star.circle.fill" : "graduationcap.fill")
                .font(.system(size: 52))
                .foregroundStyle(.orange)
                .accessibilityHidden(true)
            if let round {
                Text(round.headline).font(.title2.bold()).multilineTextAlignment(.center)
                Text(round.pitch).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            } else {
                Text("Organic Games Plus").font(.title.bold())
                Text("\(GameTopic.plusGames.count) exam-style games from Dr. Chad Wallace's organic chemistry textbook")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            VStack(alignment: .leading, spacing: 10) {
                Label("Unlimited rounds of all \(GameTopic.plusGames.count) Plus games: \(GameTopic.plusQuestionCount)+ questions on stereochemistry, spectroscopy, mechanisms and reactions",
                      systemImage: "books.vertical.fill")
                Label("Brings back what you miss until you've mastered it", systemImage: "chart.bar.fill")
                Label("New games added through the semester", systemImage: "sparkles")
                Label("No ads", systemImage: "nosign")
            }
            .font(.subheadline)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// "Best value · $1.25/month" on the yearly plan
    private func badge(for product: Product) -> String? {
        guard product.id == PlusStore.yearlyID else { return nil }
        return "Best value · \((product.price / 12).formatted(product.priceFormatStyle))/month"
    }

    /// "3-day free trial" when this account can still get the product's introductory offer.
    private func trial(for product: Product) -> String? {
        guard trialEligible.contains(product.id),
              let offer = product.subscription?.introductoryOffer, offer.paymentMode == .freeTrial else { return nil }
        let p = offer.period
        let unit = switch p.unit {
        case .day: "day"
        case .week: "week"
        case .month: "month"
        case .year: "year"
        @unknown default: "day"
        }
        return "\(p.value)-\(unit) free trial"
    }

    private func terms(for product: Product) -> String {
        let renew = "\(product.displayPrice)/\(Self.unit(product)), renews automatically until you cancel in Settings at least 24 hours before the period ends."
        guard let trial = trial(for: product) else { return "Billed \(renew)" }
        return "Billed \(renew) Starts with a \(trial); cancel before it ends and you won't be charged."
    }

    /// "year", "month" or "6 months".
    static func unit(_ product: Product) -> String {
        guard let p = product.subscription?.subscriptionPeriod else { return "" }
        let name = switch p.unit {
        case .day: "day"
        case .week: "week"
        case .month: "month"
        case .year: "year"
        @unknown default: ""
        }
        return p.value == 1 ? name : "\(p.value) \(name)s"
    }

    private func load() async {
        do {
            let found = try await Product.products(for: PlusStore.productIDs)
            products = PlusStore.productIDs.compactMap { id in found.first { $0.id == id } }
            for p in products where await p.subscription?.isEligibleForIntroOffer == true {
                trialEligible.insert(p.id)
            }
            if products.isEmpty { errorText = "Couldn't load subscriptions. Check your connection and try again." }
        } catch {
            errorText = "Couldn't load subscriptions. Check your connection and try again."
        }
    }

    private func buy(_ product: Product) async {
        purchasing = true
        errorText = nil
        defer { purchasing = false }
        do {
            if case .success(let result) = try await product.purchase(), case .verified(let transaction) = result {
                await transaction.finish()
                await PlusStore.shared.refresh()
                dismiss()
            }
        } catch {
            errorText = "The purchase didn't go through. Please try again."
        }
    }

    private func restore() async {
        try? await AppStore.sync()
        await PlusStore.shared.refresh()
        if PlusStore.shared.isPlus { dismiss() } else { errorText = "No active Organic Games Plus subscription found for this Apple Account." }
    }
}

/// One plan: its price is the most prominent text; the per-month figure and the trial are smaller lines beneath.
private struct PlanRow: View {
    let product: Product
    let trial: String?
    let badge: String?
    let isSelected: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(product.displayPrice) / \(PlusPaywall.unit(product))")
                    .font(.title2.bold())
                Text(product.displayName)
                    .font(.subheadline)
                if let badge {
                    Text(badge)
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                }
                if let trial {
                    Text(trial)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(isSelected ? Color.orange : Color.secondary)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemBackground)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(isSelected ? Color.orange : .clear, lineWidth: 2))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// Every Plus game by chapter, built from the catalog so it never falls behind a release.
private struct PlusGameList: View {
    var body: some View {
        DisclosureGroup("See all \(GameTopic.plusGames.count) Plus games") {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(GameTopic.all.filter { $0.games.contains(where: \.isPlus) }) { topic in
                    VStack(alignment: .leading, spacing: 4) {
                        Label(topic.title, systemImage: topic.icon).font(.subheadline.bold()).foregroundStyle(topic.tint)
                        ForEach(Array(topic.sections.enumerated()), id: \.offset) { _, section in
                            let games = section.games.filter(\.isPlus)
                            if !games.isEmpty {
                                (Text(section.title.map { "\($0): " } ?? "").bold()
                                 + Text(games.map(\.title).joined(separator: ", ")))
                                    .font(.caption)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 8)
        }
        .font(.subheadline)
        .tint(.orange)
    }
}

// MARK: Weekly free rounds

/// Each Plus game's free round comes back a week after it was played. The games keep their own
/// "freeRounds.<set>" counters (1 = used); this notes when a counter was first seen used ("freeRoundsAt.<set>")
/// and clears it after seven days. Called when the app becomes active and when the home or a topic page appears.
enum FreeRounds {
    static let period: TimeInterval = 7 * 24 * 3600
    private static let prefix = "freeRounds."
    private static func stampKey(_ key: String) -> String { "freeRoundsAt." + key.dropFirst(prefix.count) }

    static func refresh(now: Date = .now) {
        let d = UserDefaults.standard
        for (key, value) in d.dictionaryRepresentation() where key.hasPrefix(prefix) {
            guard ((value as? NSNumber)?.intValue ?? 0) >= 1 else { continue }
            let stamp = stampKey(key), at = d.double(forKey: stamp)
            if at == 0 {
                d.set(now.timeIntervalSince1970, forKey: stamp)
            } else if now.timeIntervalSince1970 - at >= period {
                d.set(0, forKey: key)
                d.removeObject(forKey: stamp)
            }
        }
    }

    /// When this game's free round comes back (a week from now if it was only just used)
    static func comesBack(_ key: String) -> Date {
        let at = UserDefaults.standard.double(forKey: stampKey(key))
        return Date(timeIntervalSince1970: (at == 0 ? Date.now.timeIntervalSince1970 : at) + period)
    }
}

/// "Your next free round: Monday, December 14." on a locked game
struct FreeRoundReturn: View {
    let key: String
    var body: some View {
        Text("Your next free round: \(FreeRounds.comesBack(key).formatted(.dateTime.weekday(.wide).month(.wide).day())).")
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
    }
}

// MARK: Upsells in the games

/// Under a free round's score: praise a strong round, or name what was missed.
struct FreeRoundPitch: View {
    let correct: Int
    let total: Int
    let things: String

    var body: some View {
        let context = PaywallContext(correct: correct, total: total, things: things)
        let others = GameTopic.plusGames.count - 1
        Text(context.isStrong
             ? "That was this week's free round. Plus has unlimited rounds of this game and \(others) more, and tracks what you've mastered."
             : "That was this week's free round. Plus brings back the \(things) you missed until they stick, and tracks what you've mastered.")
            .multilineTextAlignment(.center).font(.subheadline)
    }
}

/// On a free game's finish screen: an invitation to the free round of a related Plus game.
/// Hidden for subscribers, where Plus isn't sold, and once the student has used those free rounds.
struct PlusCrossSell: View {
    let from: GameType
    let open: (GameType) -> Void

    private static let next: [GameType: [GameType]] = [
        .game1: [.irSpectra, .mechanism], .game2: [.irSpectra, .mechanism],
        .game3: [.mechanism, .chiralBlitz], .game4: [.mechanism, .chiralBlitz], .game5: [.mechanism, .chiralBlitz],
        .periodicTable: [.acidBase, .resonanceCharge],
        .game6: [.chiralBlitz, .isomerMatch], .game7: [.fischerRS, .chiralBlitz],
    ]
    /// The @AppStorage key each of those games counts its free round under
    private static let freeRoundKey: [GameType: String] = [
        .irSpectra: "freeRounds.ir-spectra", .mechanism: "freeRounds.mechanism", .chiralBlitz: "freeRounds.chiral-blitz",
        .isomerMatch: "freeRounds.isomer-match", .fischerRS: "freeRounds.fischer-rs",
        .acidBase: "freeRounds.\(AcidBaseView.setID)", .resonanceCharge: "freeRounds.\(ResonanceChargeView.setID)",
    ]

    private var suggestion: GameEntry? {
        let plus = PlusStore.shared
        guard !plus.isPlus, plus.canSell else { return nil }
        let unused = Self.next[from]?.first { type in
            Self.freeRoundKey[type].map { UserDefaults.standard.integer(forKey: $0) == 0 } ?? false
        }
        return unused.flatMap { GameTopic.containing($0)?.1 }
    }

    var body: some View {
        if let game = suggestion {
            Button { open(game.type) } label: {
                VStack(spacing: 2) {
                    Text("Try a free round of \(game.title)").font(.headline)
                    Text("A Plus game, free to try").font(.caption)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .buttonStyle(.bordered)
            .tint(.orange)
        }
    }
}

/// Home-page card for students without Plus
struct PlusHomeCard: View {
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "graduationcap.fill").font(.title2).foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text("Organic Games Plus").font(.headline).foregroundStyle(.primary)
                Text("\(GameTopic.plusGames.count) exam-style games, each with a free round every week")
                    .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.orange.opacity(0.12)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.orange.opacity(0.5), lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// Subscribers who just had a strong round (80%+) get the rating prompt, once per app version.
/// Free students are asked from the free games instead, so this never crowds the Plus pitch.
private struct RateAfterStrongRound: ViewModifier {
    let correct: Int
    let total: Int
    @Environment(\.requestReview) private var requestReview
    @AppStorage("ratingAskedVersion") private var askedVersion = ""

    func body(content: Content) -> some View {
        content.onAppear {
            let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
            guard PlusStore.shared.isPlus, total > 0, correct * 5 >= total * 4, askedVersion != version else { return }
            askedVersion = version
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { requestReview() }
        }
    }
}

extension View {
    func rateAfterStrongRound(correct: Int, total: Int) -> some View {
        modifier(RateAfterStrongRound(correct: correct, total: total))
    }
}
