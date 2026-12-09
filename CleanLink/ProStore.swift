import Foundation
import Observation
import StoreKit

enum ProPlanKind: String, Equatable, Sendable {
    case yearly
    case lifetime
}

@MainActor
@Observable
final class ProStore {
    static let shared = ProStore()

    static let yearlyID = "com.zhuziming.cleanlink.pro.yearly"
    static let lifetimeID = "com.zhuziming.cleanlink.pro.lifetime"
    static let welcomeLifetimeID = "com.zhuziming.cleanlink.pro.lifetime.welcome"
    static let welcomeOfferDuration: TimeInterval = 24 * 60 * 60
    static let subscriptionGroupID = "21900001"
    static let freeCustomRuleLimit = 3
    private static let firstInstallDateKey = "pro.firstInstallDate.v1"

    var products: [String: Product] = [:]
    private(set) var hasActiveEntitlement = false
    private(set) var activePlan: ProPlanKind?
    private(set) var firstInstallDate: Date

    #if DEBUG
    var debugProOverride: Bool = false
    #endif

    var isPro: Bool {
        #if DEBUG
        hasActiveEntitlement || debugProOverride
        #else
        hasActiveEntitlement
        #endif
    }

    var purchasingID: String?
    var restoring = false
    var statusMessage: String?
    var purchasedSuccessfully = false

    @ObservationIgnored
    private var updatesTask: Task<Void, Never>?

    init() {
        let storedTimestamp = SharedDefaults.suite.double(forKey: Self.firstInstallDateKey)
        if storedTimestamp > 0 {
            self.firstInstallDate = Date(timeIntervalSince1970: storedTimestamp)
        } else {
            let legacyTimestamp = UserDefaults.standard.double(forKey: Self.firstInstallDateKey)
            let anchor = legacyTimestamp > 0 ? Date(timeIntervalSince1970: legacyTimestamp) : Date()
            self.firstInstallDate = anchor
            SharedDefaults.set(anchor.timeIntervalSince1970, forKey: Self.firstInstallDateKey)
        }

        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await self?.refreshEntitlements()
                }
            }
        }
    }

    var welcomeOfferDeadline: Date {
        firstInstallDate.addingTimeInterval(Self.welcomeOfferDuration)
    }

    func isWelcomeOfferActive(at now: Date = Date()) -> Bool {
        Self.isWelcomeOfferActive(installDate: firstInstallDate, isPro: isPro, at: now)
    }

    func welcomeOfferRemaining(at now: Date = Date()) -> TimeInterval {
        max(0, welcomeOfferDeadline.timeIntervalSince(now))
    }

    func activeLifetimeProductID(at now: Date = Date()) -> String {
        isWelcomeOfferActive(at: now) ? Self.welcomeLifetimeID : Self.lifetimeID
    }

    nonisolated static func isWelcomeOfferActive(installDate: Date, isPro: Bool, at now: Date = Date()) -> Bool {
        guard !isPro else { return false }
        let deadline = installDate.addingTimeInterval(welcomeOfferDuration)
        return now < deadline
    }

    nonisolated static func formatCountdown(_ remaining: TimeInterval) -> String {
        let clamped = max(0, Int(remaining.rounded(.down)))
        let hours = clamped / 3600
        let minutes = (clamped % 3600) / 60
        let seconds = clamped % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }

    func refreshWelcomeOfferAnchor() async {
        guard let result = try? await AppTransaction.shared,
              case .verified(let appTx) = result,
              appTx.environment != .xcode else {
            return
        }
        let anchor = min(firstInstallDate, appTx.originalPurchaseDate)
        if anchor < firstInstallDate {
            firstInstallDate = anchor
            SharedDefaults.set(anchor.timeIntervalSince1970, forKey: Self.firstInstallDateKey)
        }
    }

    func loadProducts() async {
        guard let list = try? await Product.products(for: [Self.yearlyID, Self.lifetimeID, Self.welcomeLifetimeID]),
              !list.isEmpty else {
            return
        }
        products = Dictionary(list.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func refreshEntitlements() async {
        await refreshWelcomeOfferAnchor()
        var ownsLifetime = false
        var ownsYearly = false
        let now = Date()

        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            guard transaction.revocationDate == nil else { continue }
            if let expirationDate = transaction.expirationDate, expirationDate <= now {
                continue
            }

            if transaction.productID == Self.lifetimeID || transaction.productID == Self.welcomeLifetimeID {
                ownsLifetime = true
            } else if transaction.productID == Self.yearlyID {
                ownsYearly = true
            }
        }

        if ownsLifetime {
            activePlan = .lifetime
            hasActiveEntitlement = true
        } else if ownsYearly {
            activePlan = .yearly
            hasActiveEntitlement = true
        } else {
            activePlan = nil
            hasActiveEntitlement = false
        }
    }

    func purchase(_ productID: String) async {
        if products[productID] == nil {
            await loadProducts()
        }
        guard let product = products[productID] else {
            statusMessage = L10n.text("pro.storeUnavailable")
            return
        }

        purchasingID = productID
        defer { purchasingID = nil }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(.verified(let tx)):
                await tx.finish()
                await refreshEntitlements()
                purchasedSuccessfully = true
            case .success(.unverified(_, let error)):
                statusMessage = error.localizedDescription
            case .userCancelled, .pending:
                break
            @unknown default:
                break
            }
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func restorePurchases() async {
        restoring = true
        defer { restoring = false }

        do {
            try await AppStore.sync()
            await refreshEntitlements()
            statusMessage = hasActiveEntitlement
                ? L10n.text("pro.restoredSuccess")
                : L10n.text("pro.restoredNone")
        } catch {
            statusMessage = error.localizedDescription
        }
    }
}

@MainActor
@Observable
final class PrivacyStatsStore {
    static let shared = PrivacyStatsStore()

    private static let linksCleanedKey = "privacyStats.totalLinksCleaned.v1"
    private static let paramsRemovedKey = "privacyStats.totalParamsRemoved.v1"

    private(set) var totalLinksCleaned: Int
    private(set) var totalParamsRemoved: Int

    init() {
        self.totalLinksCleaned = SharedDefaults.readInteger(forKey: Self.linksCleanedKey)
        self.totalParamsRemoved = SharedDefaults.readInteger(forKey: Self.paramsRemovedKey)
    }

    func record(removedCount: Int) {
        guard removedCount > 0 else { return }
        SharedDefaults.recordCleanedStats(removedCount: removedCount)
        reloadFromDefaults()
    }

    func reloadFromDefaults() {
        totalLinksCleaned = SharedDefaults.readInteger(forKey: Self.linksCleanedKey)
        totalParamsRemoved = SharedDefaults.readInteger(forKey: Self.paramsRemovedKey)
    }

    func reset() {
        totalLinksCleaned = 0
        totalParamsRemoved = 0
        SharedDefaults.removeObject(forKey: Self.linksCleanedKey)
        SharedDefaults.removeObject(forKey: Self.paramsRemovedKey)
    }
}
