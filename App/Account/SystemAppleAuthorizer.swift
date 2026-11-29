import AuthenticationServices
import CryptoKit
import QawwamCore
import UIKit

/// Apple's sign-in sheet. Apple is given the SHA-256 of the nonce; Firebase checks the raw one against it.
struct SystemAppleAuthorizer: AppleAuthorizing {
    func authorize(nonce: String) async throws -> AppleCredential {
        try await AppleSheet.present(hashedNonce: Self.sha256(nonce))
    }

    func isAuthorized(userID: String) async -> Bool {
        do {
            let state = try await ASAuthorizationAppleIDProvider().credentialState(forUserID: userID)
            return state != .revoked && state != .notFound
        } catch {
            return true  // Can't tell (offline, say): stay signed in.
        }
    }

    static func sha256(_ text: String) -> String {
        SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

/// Runs one Apple sign-in sheet and turns its delegate calls into one answer.
@MainActor
private final class AppleSheet: NSObject, ASAuthorizationControllerDelegate,
    ASAuthorizationControllerPresentationContextProviding
{
    /// Keeps the sheet's delegate alive while the sheet is up.
    private static var current: AppleSheet?
    private var continuation: CheckedContinuation<AppleCredential, Error>?

    static func present(hashedNonce: String) async throws -> AppleCredential {
        let sheet = AppleSheet()
        current = sheet
        defer { current = nil }
        return try await withCheckedThrowingContinuation { continuation in
            sheet.continuation = continuation
            let request = ASAuthorizationAppleIDProvider().createRequest()
            request.requestedScopes = [.fullName, .email]
            request.nonce = hashedNonce
            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = sheet
            controller.presentationContextProvider = sheet
            controller.performRequests()
        }
    }

    private func finish(_ answer: Result<AppleCredential, Error>) {
        continuation?.resume(with: answer)
        continuation = nil
    }

    nonisolated func authorizationController(
        controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        let answer: Result<AppleCredential, Error>
        if let apple = authorization.credential as? ASAuthorizationAppleIDCredential {
            let name = apple.fullName.map { PersonNameComponentsFormatter().string(from: $0) }
            answer = .success(
                AppleCredential(
                    userID: apple.user, name: name, email: apple.email,
                    identityToken: apple.identityToken.flatMap { String(data: $0, encoding: .utf8) },
                    authorizationCode: apple.authorizationCode.flatMap { String(data: $0, encoding: .utf8) }))
        } else {
            answer = .failure(AccountError.missingToken)
        }
        MainActor.assumeIsolated { finish(answer) }
    }

    nonisolated func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        let canceled = (error as? ASAuthorizationError)?.code == .canceled
        let answer: Result<AppleCredential, Error> = .failure(canceled ? AccountError.canceled : error)
        MainActor.assumeIsolated { finish(answer) }
    }

    nonisolated func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        MainActor.assumeIsolated {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
            return scene?.keyWindow ?? scene?.windows.first ?? ASPresentationAnchor()
        }
    }
}
