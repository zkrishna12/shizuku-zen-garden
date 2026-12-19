import AuthenticationServices
import Combine
import Foundation

@MainActor
final class AuthManager: ObservableObject {
    static let shared = AuthManager()

    @Published private(set) var isSignedIn: Bool = false
    @Published private(set) var userID: String?
    @Published private(set) var displayName: String = "Guest Gardener"
    @Published private(set) var email: String?
    @Published var authError: String?

    private let signedInKey = "com.mossrake.auth.signedIn"
    private let userIDKey = "com.mossrake.auth.userID"
    private let nameKey = "com.mossrake.auth.displayName"
    private let emailKey = "com.mossrake.auth.email"

    private init() {
        loadSavedSession()
    }

    private func loadSavedSession() {
        isSignedIn = UserDefaults.standard.bool(forKey: signedInKey)
        userID = UserDefaults.standard.string(forKey: userIDKey)
        if let savedName = UserDefaults.standard.string(forKey: nameKey), !savedName.isEmpty {
            displayName = savedName
        }
        email = UserDefaults.standard.string(forKey: emailKey)
    }

    func handleAppleSignInResult(_ result: Result<ASAuthorization, Error>) {
        authError = nil
        switch result {
        case .success(let auth):
            guard let credential = auth.credential as? ASAuthorizationAppleIDCredential else {
                authError = "Unable to read Apple ID credential."
                return
            }
            let uid = credential.user
            let fullName = [credential.fullName?.givenName, credential.fullName?.familyName]
                .compactMap { $0 }
                .joined(separator: " ")
            let resolvedName = fullName.isEmpty ? (displayName == "Guest Gardener" ? "Apple Gardener" : displayName) : fullName

            saveSession(userID: uid, name: resolvedName, email: credential.email ?? email)

        case .failure(let error):
            // Ignore user-cancelled sign-in quietly
            if let authErr = error as? ASAuthorizationError, authErr.code == .canceled {
                return
            }
            authError = error.localizedDescription
        }
    }

    /// Lightweight local sign-in option for simulator previews or email-free testing.
    func signInWithLocalProfile(name: String, email: String) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        saveSession(
            userID: "local-\(UUID().uuidString.prefix(8))",
            name: cleanName.isEmpty ? "Morning Gardener" : cleanName,
            email: cleanEmail.isEmpty ? nil : cleanEmail
        )
    }

    private func saveSession(userID: String, name: String, email: String?) {
        self.isSignedIn = true
        self.userID = userID
        self.displayName = name
        self.email = email

        UserDefaults.standard.set(true, forKey: signedInKey)
        UserDefaults.standard.set(userID, forKey: userIDKey)
        UserDefaults.standard.set(name, forKey: nameKey)
        if let email = email {
            UserDefaults.standard.set(email, forKey: emailKey)
        } else {
            UserDefaults.standard.removeObject(forKey: emailKey)
        }
    }

    func signOut() {
        isSignedIn = false
        userID = nil
        displayName = "Guest Gardener"
        email = nil
        authError = nil

        UserDefaults.standard.removeObject(forKey: signedInKey)
        UserDefaults.standard.removeObject(forKey: userIDKey)
        UserDefaults.standard.removeObject(forKey: nameKey)
        UserDefaults.standard.removeObject(forKey: emailKey)
    }

    /// Required by App Store Guideline 5.1.1(v) for apps supporting account creation/login.
    func deleteAccount() {
        signOut()
        UserDefaults.standard.removeObject(forKey: "com.mossrake.garden.v1")
    }
}
