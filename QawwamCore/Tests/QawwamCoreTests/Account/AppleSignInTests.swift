import Foundation
import Testing

@testable import QawwamCore

/// Stands in for Apple's sheet: answers each `authorize` with the next credential, or throws.
private actor FakeAppleAuthorizer: AppleAuthorizing {
    var answers: [Result<AppleCredential, AccountError>]
    var authorized: Set<String>
    private(set) var nonces: [String] = []

    init(_ answers: [Result<AppleCredential, AccountError>], authorized: Set<String> = []) {
        self.answers = answers
        self.authorized = authorized
    }

    func authorize(nonce: String) async throws -> AppleCredential {
        nonces.append(nonce)
        return try answers.removeFirst().get()
    }

    func isAuthorized(userID: String) async -> Bool {
        authorized.contains(userID)
    }
}

/// A JWT with `claims` as its payload and a dummy signature.
private func token(_ claims: [String: Any]) throws -> String {
    func base64URL(_ data: Data) -> String {
        let base64 = data.base64EncodedString().replacingOccurrences(of: "=", with: "")
        return base64.replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
    }
    let header = base64URL(try JSONSerialization.data(withJSONObject: ["alg": "RS256"]))
    let payload = base64URL(try JSONSerialization.data(withJSONObject: claims))
    return "\(header).\(payload).c2lnbmF0dXJl"
}

@Suite struct AppleSignInTests {
    let defaults = UserDefaults(suiteName: UUID().uuidString)!

    private func service(_ authorizer: FakeAppleAuthorizer, _ backend: InMemoryCloudBackend) -> AppleAccountService {
        AppleAccountService(authorizer: authorizer, backend: backend, defaults: defaults, makeNonce: { "nonce-1" })
    }

    private func firstTime() throws -> AppleCredential {
        AppleCredential(
            userID: "001.abc", name: "عبدالله", email: "abdullah@icloud.com",
            identityToken: try token(["sub": "001.abc", "email": "abdullah@icloud.com"]), authorizationCode: "code-1")
    }

    @Test func theFirstSignInUsesWhatAppleShares() async throws {
        let backend = InMemoryCloudBackend()
        let authorizer = FakeAppleAuthorizer([.success(try firstTime())])

        let account = try await service(authorizer, backend).signIn(with: .apple)

        #expect(account == Account(name: "عبدالله", email: "abdullah@icloud.com", method: .apple, userID: "001.abc"))
        #expect(await backend.signedInUserID == "001.abc")
        #expect(await authorizer.nonces == ["nonce-1"])
    }

    @Test func laterSignInsRememberTheName() async throws {
        let backend = InMemoryCloudBackend()
        let again = AppleCredential(userID: "001.abc", identityToken: try token(["sub": "001.abc"]))
        let authorizer = FakeAppleAuthorizer([.success(try firstTime()), .success(again)])
        let service = self.service(authorizer, backend)

        _ = try await service.signIn(with: .apple)
        try await service.signOut()
        let account = try await service.signIn(with: .apple)

        #expect(account.name == "عبدالله")
        #expect(account.email == "abdullah@icloud.com")
    }

    @Test func theEmailComesFromTheTokenWhenAppleDoesNotRepeatIt() async throws {
        let credential = AppleCredential(
            userID: "002.xyz", identityToken: try token(["sub": "002.xyz", "email": "x7@privaterelay.appleid.com"]))
        let authorizer = FakeAppleAuthorizer([.success(credential)])

        let account = try await service(authorizer, InMemoryCloudBackend()).signIn(with: .apple)

        #expect(account.email == "x7@privaterelay.appleid.com")
        #expect(account.name == "")
    }

    @Test func aDifferentAppleUserDoesNotGetTheRememberedName() {
        let remembered = Account(name: "عبدالله", email: "abdullah@icloud.com", method: .apple, userID: "001.abc")
        let credential = AppleCredential(userID: "002.xyz", identityToken: "not.a.jwt")

        let account = AppleAccountService.account(for: credential, remembered: remembered)

        #expect(account == Account(name: "", email: "", method: .apple, userID: "002.xyz"))
    }

    @Test func googleIsNotOffered() async throws {
        let authorizer = FakeAppleAuthorizer([])

        await #expect(throws: AccountError.unavailable) {
            try await service(authorizer, InMemoryCloudBackend()).signIn(with: .google)
        }
        #expect(await authorizer.nonces.isEmpty)
    }

    @Test func closingApplesSheetIsACancel() async throws {
        let backend = InMemoryCloudBackend()
        let authorizer = FakeAppleAuthorizer([.failure(.canceled)])

        await #expect(throws: AccountError.canceled) { try await service(authorizer, backend).signIn(with: .apple) }
        #expect(await backend.signedInUserID == nil)
    }

    @Test func aCredentialWithoutATokenIsRefused() async throws {
        let backend = InMemoryCloudBackend()
        let authorizer = FakeAppleAuthorizer([.success(AppleCredential(userID: "001.abc"))])

        await #expect(throws: AccountError.missingToken) { try await service(authorizer, backend).signIn(with: .apple) }
        #expect(await backend.signedInUserID == nil)
    }

    @Test func deletingConfirmsWithAppleAndForgetsTheName() async throws {
        let backend = InMemoryCloudBackend(backup: CloudBackup(log: PrayerLog(), cityID: "riyadh"))
        let confirm = AppleCredential(
            userID: "001.abc", identityToken: try token(["sub": "001.abc"]), authorizationCode: "code-2")
        let again = AppleCredential(userID: "001.abc", identityToken: try token(["sub": "001.abc"]))
        let authorizer = FakeAppleAuthorizer([.success(try firstTime()), .success(confirm), .success(again)])
        let service = self.service(authorizer, backend)
        _ = try await service.signIn(with: .apple)

        try await service.deleteAccount()

        #expect(await backend.deletedWith == confirm)
        #expect(try await service.load() == nil)
        #expect(try await service.signIn(with: .apple).name == "")
    }

    @Test func cancellingTheDeleteKeepsTheAccount() async throws {
        let backup = CloudBackup(log: PrayerLog(), cityID: "riyadh")
        let backend = InMemoryCloudBackend(backup: backup)
        let authorizer = FakeAppleAuthorizer([.failure(.canceled)])

        await #expect(throws: AccountError.canceled) { try await service(authorizer, backend).deleteAccount() }
        #expect(await backend.backup == backup)
        #expect(await backend.deletedWith == nil)
    }

    @Test func aRevokedSignInIsNoLongerSignedIn() async {
        let authorizer = FakeAppleAuthorizer([], authorized: ["001.abc"])
        let service = self.service(authorizer, InMemoryCloudBackend())

        #expect(await service.isStillSignedIn(Account(name: "", email: "", method: .apple, userID: "001.abc")))
        #expect(!(await service.isStillSignedIn(Account(name: "", email: "", method: .apple, userID: "002.xyz"))))
        #expect(await service.isStillSignedIn(Account(name: "", email: "", method: .apple)))
    }

    @Test func otherServicesAreStillSignedInByDefault() async {
        let service = InMemoryAccountService(account: Account(name: "", email: "", method: .apple))

        #expect(await service.isStillSignedIn(Account(name: "", email: "", method: .apple, userID: "001.abc")))
    }

    @Test func theNonceUsesSafeCharacters() {
        var generator = SystemRandomNumberGenerator()
        let nonce = SignInNonce.make(length: 32, using: &generator)

        #expect(nonce.count == 32)
        #expect(nonce.allSatisfy { SignInNonce.characters.contains($0) })
        #expect(SignInNonce.make() != SignInNonce.make())
    }

    @Test func theTokenEmail() throws {
        #expect(IdentityToken.email(in: try token(["email": "abdullah@icloud.com"])) == "abdullah@icloud.com")
        #expect(IdentityToken.email(in: try token(["sub": "001.abc"])) == nil)
        #expect(IdentityToken.email(in: try token(["email": ""])) == nil)
        #expect(IdentityToken.email(in: "not-a-token") == nil)
        #expect(IdentityToken.email(in: "a.%%%.c") == nil)
    }
}
