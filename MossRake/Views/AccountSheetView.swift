import AuthenticationServices
import SwiftUI

struct AccountSheetView: View {
    @ObservedObject var auth: AuthManager
    @ObservedObject var subscription: SubscriptionManager
    var theme: GardenTheme
    var onOpenPaywall: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var nameInput: String = ""
    @State private var emailInput: String = ""
    @State private var showDeleteConfirm: Bool = false

    var body: some View {
        NavigationStack {
            ZStack {
                theme.backgroundColor.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        // Header avatar
                        VStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(BotanicalPalette.mossGreen.opacity(0.16))
                                    .frame(width: 68, height: 68)
                                Image(systemName: auth.isSignedIn ? "person.crop.circle.fill" : "leaf.circle.fill")
                                    .font(.system(size: 36))
                                    .foregroundStyle(BotanicalPalette.mossGreen)
                            }
                            Text(auth.isSignedIn ? auth.displayName : "Welcome to MossRake")
                                .font(.system(size: 20, weight: .semibold, design: .serif))
                                .foregroundStyle(theme.inkColor)
                            Text(auth.isSignedIn ? (auth.email ?? "Signed in") : "Sign in to sync your calm profile & membership")
                                .font(.system(size: 13, design: .rounded))
                                .foregroundStyle(theme.subtleInkColor)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 12)

                        // Membership Status Card
                        Button {
                            onOpenPaywall()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        Image(systemName: subscription.isSubscribed ? "sparkles" : "tag.fill")
                                            .font(.system(size: 12))
                                            .foregroundStyle(BotanicalPalette.mossGreen)
                                        Text(subscription.isSubscribed ? "MossRake+ Active" : "New Year Offer · 80% Off")
                                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                                            .foregroundStyle(theme.inkColor)
                                    }
                                    Text(subscription.isSubscribed ? "All 7 soundscapes & themes unlocked." : "$10/yr (regularly $50/yr) — unlock everything.")
                                        .font(.system(size: 12, design: .rounded))
                                        .foregroundStyle(theme.subtleInkColor)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(theme.subtleInkColor)
                            }
                            .padding(16)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(BotanicalPalette.mossGreen.opacity(0.35), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)

                        if !auth.isSignedIn {
                            // Native Sign in with Apple (Guideline 4.8 compliant)
                            SignInWithAppleButton(.signIn) { request in
                                request.requestedScopes = [.fullName, .email]
                            } onCompletion: { result in
                                auth.handleAppleSignInResult(result)
                            }
                            .signInWithAppleButtonStyle(theme.isDark ? .white : .black)
                            .frame(height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                            // Divider
                            HStack {
                                Rectangle().fill(theme.subtleInkColor.opacity(0.25)).frame(height: 0.8)
                                Text("or continue with profile")
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .foregroundStyle(theme.subtleInkColor)
                                Rectangle().fill(theme.subtleInkColor.opacity(0.25)).frame(height: 0.8)
                            }
                            .padding(.vertical, 2)

                            // Optional local profile form (helpful for guest/simulator login testing)
                            VStack(spacing: 10) {
                                TextField("Your name", text: $nameInput)
                                    .textContentType(.name)
                                    .padding(12)
                                    .background(Color.white.opacity(theme.isDark ? 0.12 : 0.72), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                TextField("Email (optional)", text: $emailInput)
                                    .textContentType(.emailAddress)
                                    .keyboardType(.emailAddress)
                                    .textInputAutocapitalization(.never)
                                    .padding(12)
                                    .background(Color.white.opacity(theme.isDark ? 0.12 : 0.72), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                                Button {
                                    auth.signInWithLocalProfile(name: nameInput, email: emailInput)
                                    HapticsManager.shared.playToolSelect()
                                } label: {
                                    Text("Sign In")
                                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 13)
                                        .background(BotanicalPalette.mossGreen, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }

                            if let err = auth.authError {
                                Text(err)
                                    .font(.system(size: 12, design: .rounded))
                                    .foregroundStyle(.red.opacity(0.85))
                                    .multilineTextAlignment(.center)
                            }
                        } else {
                            // Signed-in actions
                            VStack(spacing: 10) {
                                Button {
                                    auth.signOut()
                                    HapticsManager.shared.playToolSelect()
                                } label: {
                                    Text("Sign Out")
                                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                                        .foregroundStyle(theme.inkColor)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 13)
                                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                }
                                .buttonStyle(.plain)

                                Button(role: .destructive) {
                                    showDeleteConfirm = true
                                } label: {
                                    Text("Delete Account & Local Data")
                                        .font(.system(size: 13, weight: .medium, design: .rounded))
                                        .foregroundStyle(.red.opacity(0.85))
                                        .padding(.vertical, 8)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(BotanicalPalette.mossGreen)
                }
            }
            .alert("Delete Account?", isPresented: $showDeleteConfirm) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    auth.deleteAccount()
                }
            } message: {
                Text("This signs you out and clears your saved garden from this device.")
            }
        }
        .preferredColorScheme(theme.isDark ? .dark : .light)
    }
}
