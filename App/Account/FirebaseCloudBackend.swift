import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
import Foundation
import QawwamCore

/// The backup in Firestore at `users/{uid}`, signed in to Firebase Auth with the Apple credential.
/// Used only when `GoogleService-Info.plist` is in the app (it is never committed).
struct FirebaseCloudBackend: CloudBackend {
    /// Sets up Firebase if its config file is in the app. False means no Firebase, so no real sign-in.
    @MainActor static func configure() -> Bool {
        guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else { return false }
        if FirebaseApp.app() == nil { FirebaseApp.configure() }
        return true
    }

    func signIn(with credential: AppleCredential, nonce: String) async throws {
        _ = try await Auth.auth().signIn(with: try firebaseCredential(credential, nonce: nonce))
    }

    func signOut() async throws {
        try Auth.auth().signOut()
    }

    /// Signs in again with the fresh credential, deletes the backup, revokes the Apple sign-in (Apple's rule),
    /// then deletes the Firebase user.
    func deleteAccount(confirmedWith credential: AppleCredential, nonce: String) async throws {
        guard let code = credential.authorizationCode else { throw AccountError.missingToken }
        let user = try await Auth.auth().signIn(with: try firebaseCredential(credential, nonce: nonce)).user
        try await document(user.uid).delete()
        try await Auth.auth().revokeToken(withAuthorizationCode: code)
        try await user.delete()
    }

    func load() async throws -> CloudBackup? {
        guard let uid = Auth.auth().currentUser?.uid else { return nil }
        let snapshot = try await document(uid).getDocument()
        guard let data = snapshot.data()?["backup"] as? Data else { return nil }
        return try JSONDecoder().decode(CloudBackup.self, from: data)
    }

    func save(_ backup: CloudBackup) async throws {
        guard let uid = Auth.auth().currentUser?.uid else { throw AccountError.missingToken }
        let data = try JSONEncoder().encode(backup)
        try await document(uid).setData(["backup": data, "savedAt": FieldValue.serverTimestamp()])
    }

    private func firebaseCredential(_ credential: AppleCredential, nonce: String) throws -> AuthCredential {
        guard let token = credential.identityToken else { throw AccountError.missingToken }
        return OAuthProvider.appleCredential(withIDToken: token, rawNonce: nonce, fullName: nil)
    }

    private func document(_ uid: String) -> DocumentReference {
        Firestore.firestore().collection("users").document(uid)
    }
}
