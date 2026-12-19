import Combine
import Foundation
import StoreKit

@MainActor
final class SubscriptionManager: ObservableObject {
    static let shared = SubscriptionManager()

    // App Store Connect Product IDs (configure matching IDs in App Store Connect)
    static let regularAnnualID = "net.htkenterprises.shizuku.annual"       // $50.00 / year
    static let newYearOfferID = "net.htkenterprises.shizuku.newyear"       // $10.00 / year (New Year Special)

    @Published private(set) var products: [Product] = []
    @Published private(set) var isSubscribed: Bool = false
    @Published private(set) var activePlanID: String?
    @Published private(set) var isLoading: Bool = false
    @Published var statusMessage: String?

    private var updateTask: Task<Void, Never>?
    private let previewSubKey = "com.mossrake.subscription.previewActive"

    private init() {
        updateTask = listenForTransactions()
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    deinit {
        updateTask?.cancel()
    }

    var regularProduct: Product? {
        products.first(where: { $0.id == Self.regularAnnualID })
    }

    var newYearProduct: Product? {
        products.first(where: { $0.id == Self.newYearOfferID })
    }

    func loadProducts() async {
        do {
            let loaded = try await Product.products(for: [Self.newYearOfferID, Self.regularAnnualID])
            products = loaded.sorted(by: { $0.price < $1.price })
        } catch {
            // Products may be unavailable before App Store Connect setup or StoreKit scheme configuration
            products = []
        }
    }

    func purchase(productID: String) async {
        isLoading = true
        statusMessage = nil
        defer { isLoading = false }

        if let product = products.first(where: { $0.id == productID }) {
            do {
                let result = try await product.purchase()
                switch result {
                case .success(let verification):
                    let transaction = try checkVerified(verification)
                    isSubscribed = true
                    activePlanID = transaction.productID
                    statusMessage = "Welcome to Shizuku+."
                    await transaction.finish()
                case .userCancelled:
                    break
                case .pending:
                    statusMessage = "Purchase is pending approval."
                @unknown default:
                    break
                }
            } catch {
                statusMessage = "Purchase could not be completed: \(error.localizedDescription)"
            }
        } else {
            // Simulator / pre-App-Store-Connect notice
            statusMessage = "Connect this product ID in App Store Connect (or enable MossRake.storekit in Xcode Scheme) to test live billing."
        }
    }

    func restorePurchases() async {
        isLoading = true
        statusMessage = nil
        defer { isLoading = false }

        do {
            try await AppStore.sync()
            await refreshEntitlements()
            statusMessage = isSubscribed ? "Purchases restored." : "No active subscription found."
        } catch {
            statusMessage = "Could not restore purchases right now."
        }
    }

    func refreshEntitlements() async {
        var foundActive = false
        var foundID: String?

        for await result in Transaction.currentEntitlements {
            if let transaction = try? checkVerified(result),
               transaction.revocationDate == nil,
               (transaction.productID == Self.regularAnnualID || transaction.productID == Self.newYearOfferID) {
                foundActive = true
                foundID = transaction.productID
            }
        }

        if foundActive {
            isSubscribed = true
            activePlanID = foundID
        } else {
            isSubscribed = UserDefaults.standard.bool(forKey: previewSubKey)
            activePlanID = isSubscribed ? Self.newYearOfferID : nil
        }
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                guard let self = self else { return }
                if let transaction = try? await self.checkVerified(result) {
                    await self.refreshEntitlements()
                    await transaction.finish()
                }
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error):
            throw error
        case .verified(let safe):
            return safe
        }
    }
}
