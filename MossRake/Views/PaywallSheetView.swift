import StoreKit
import SwiftUI

struct PaywallSheetView: View {
    @ObservedObject var subscription: SubscriptionManager
    var theme: GardenTheme
    @Environment(\.dismiss) private var dismiss

    @State private var selectedProductID: String = SubscriptionManager.newYearOfferID

    private let features: [(String, String)] = [
        ("music.note", "All 7 soothing procedural soundscapes & lullabies"),
        ("sun.max.fill", "All 4 lighting themes: Morning, Golden Hour, Mist & Twilight"),
        ("lungs.fill", "Guided 4-7-8 breathing with calm ripple cues"),
        ("moon.zzz.fill", "Sleep timer with gentle audio fade-out"),
        ("quote.opening", "Full Mindful Moments quote & reflection library"),
        ("camera.fill", "Unlimited garden photo snapshots")
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                theme.backgroundColor.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        // Hero header
                        VStack(spacing: 8) {
                            Text("NEW YEAR OFFER · SAVE 80%")
                                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                .tracking(1.1)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(BotanicalPalette.mossGreen, in: Capsule())

                            Text("Shizuku+")
                                .font(.system(size: 28, weight: .semibold, design: .serif))
                                .foregroundStyle(theme.inkColor)

                            Text("Unwind deeper with every soundscape, theme, and mindful ritual.")
                                .font(.system(size: 13.5, design: .rounded))
                                .foregroundStyle(theme.subtleInkColor)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 12)
                        }
                        .padding(.top, 8)

                        // Features card
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(features, id: \.1) { icon, label in
                                HStack(spacing: 11) {
                                    Image(systemName: icon)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(BotanicalPalette.mossGreen)
                                        .frame(width: 22)
                                    Text(label)
                                        .font(.system(size: 13, design: .rounded))
                                        .foregroundStyle(theme.inkColor)
                                }
                            }
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(Color.white.opacity(theme.isDark ? 0.22 : 0.65), lineWidth: 0.9)
                        )

                        // Plan cards: New Year Offer ($10/yr) vs Regular ($50/yr)
                        VStack(spacing: 10) {
                            planCard(
                                productID: SubscriptionManager.newYearOfferID,
                                title: "New Year Offer",
                                subtitle: "Special limited-time annual price",
                                price: subscription.newYearProduct?.displayPrice ?? "$10.00",
                                period: "/ year",
                                strikethrough: "$50.00",
                                badge: "BEST VALUE · 80% OFF"
                            )

                            planCard(
                                productID: SubscriptionManager.regularAnnualID,
                                title: "Annual Membership",
                                subtitle: "Standard yearly calm access",
                                price: subscription.regularProduct?.displayPrice ?? "$50.00",
                                period: "/ year",
                                strikethrough: nil,
                                badge: nil
                            )
                        }

                        // Primary CTA
                        Button {
                            Task {
                                await subscription.purchase(productID: selectedProductID)
                            }
                        } label: {
                            HStack(spacing: 8) {
                                if subscription.isLoading {
                                    ProgressView()
                                        .tint(.white)
                                }
                                Text(selectedProductID == SubscriptionManager.newYearOfferID
                                     ? "Claim New Year Offer — $10/yr"
                                     : "Continue — $50/yr")
                                    .font(.system(size: 15.5, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(BotanicalPalette.mossGreen, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .shadow(color: BotanicalPalette.mossGreen.opacity(0.28), radius: 10, x: 0, y: 5)
                        }
                        .buttonStyle(.plain)
                        .disabled(subscription.isLoading)

                        if let msg = subscription.statusMessage {
                            Text(msg)
                                .font(.system(size: 12, design: .rounded))
                                .foregroundStyle(theme.inkColor.opacity(0.85))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 8)
                        }

                        // Restore & Mandatory Subscription Disclosures (Guideline 3.1.2)
                        VStack(spacing: 8) {
                            Button {
                                Task {
                                    await subscription.restorePurchases()
                                }
                            } label: {
                                Text("Restore Purchases")
                                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                                    .foregroundStyle(BotanicalPalette.mossGreen)
                            }
                            .buttonStyle(.plain)

                            Text("Payment is charged to your Apple ID account at confirmation of purchase. Subscriptions renew automatically unless canceled at least 24 hours before the end of the current period. Manage or cancel anytime in App Store Account Settings.")
                                .font(.system(size: 10, design: .rounded))
                                .foregroundStyle(theme.subtleInkColor)
                                .multilineTextAlignment(.center)
                                .lineSpacing(1.5)

                            HStack(spacing: 16) {
                                Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                                Text("·").foregroundStyle(theme.subtleInkColor)
                                Link("Privacy Policy", destination: URL(string: "https://zkrishna12.github.io/shizuku-zen-garden/privacy-policy.html")!)
                            }
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.subtleInkColor)
                        }
                        .padding(.top, 2)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Shizuku+")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(BotanicalPalette.mossGreen)
                }
            }
        }
        .preferredColorScheme(theme.isDark ? .dark : .light)
    }

    private func planCard(
        productID: String,
        title: String,
        subtitle: String,
        price: String,
        period: String,
        strikethrough: String?,
        badge: String?
    ) -> some View {
        let isSelected = selectedProductID == productID
        return Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                selectedProductID = productID
            }
            HapticsManager.shared.playToolSelect()
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                if let badge = badge {
                    Text(badge)
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .tracking(0.8)
                        .foregroundStyle(BotanicalPalette.mossGreen)
                }
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 15, weight: .semibold, design: .serif))
                            .foregroundStyle(theme.inkColor)
                        Text(subtitle)
                            .font(.system(size: 11.5, design: .rounded))
                            .foregroundStyle(theme.subtleInkColor)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 1) {
                        if let strike = strikethrough {
                            Text(strike)
                                .font(.system(size: 11.5, design: .rounded))
                                .strikethrough()
                                .foregroundStyle(theme.subtleInkColor)
                        }
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text(price)
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundStyle(theme.inkColor)
                            Text(period)
                                .font(.system(size: 11, design: .rounded))
                                .foregroundStyle(theme.subtleInkColor)
                        }
                    }
                }
            }
            .padding(14)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        isSelected ? BotanicalPalette.mossGreen : Color.white.opacity(theme.isDark ? 0.20 : 0.60),
                        lineWidth: isSelected ? 2.0 : 0.9
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
