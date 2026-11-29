import Foundation

/// What Apple's sign-in sheet returns. Apple shares the name and email only the first time the user signs in to
/// the app; after that they are nil.
public struct AppleCredential: Equatable, Sendable {
    public let userID: String
    public let name: String?
    public let email: String?
    /// The JWT Firebase checks, signed by Apple.
    public let identityToken: String?
    /// A one-time code, used to revoke the sign-in when the account is deleted.
    public let authorizationCode: String?

    public init(
        userID: String, name: String? = nil, email: String? = nil, identityToken: String? = nil,
        authorizationCode: String? = nil
    ) {
        self.userID = userID
        self.name = name
        self.email = email
        self.identityToken = identityToken
        self.authorizationCode = authorizationCode
    }
}

/// Apple's sign-in sheet and its credential check. AuthenticationServices in the app, a fake in tests.
public protocol AppleAuthorizing: Sendable {
    /// Shows Apple's sheet. `nonce` is the raw nonce; the sheet is given its SHA-256. Throws
    /// `AccountError.canceled` when the user closes it.
    func authorize(nonce: String) async throws -> AppleCredential
    /// False when the user stopped using Sign in with Apple for this app (Settings) or the id is unknown.
    func isAuthorized(userID: String) async -> Bool
}

/// Where the backup lives once signed in. Firebase in the app, in memory in tests.
public protocol CloudBackend: Sendable {
    func signIn(with credential: AppleCredential, nonce: String) async throws
    func signOut() async throws
    /// Revokes the Apple sign-in with the fresh credential, then deletes the user's data and the user.
    func deleteAccount(confirmedWith credential: AppleCredential, nonce: String) async throws
    func load() async throws -> CloudBackup?
    func save(_ backup: CloudBackup) async throws
}

/// Sign in with Apple, with the backup in a `CloudBackend`.
public actor AppleAccountService: AccountService {
    static let rememberedKey = "appleAccount"

    private let authorizer: AppleAuthorizing
    private let backend: CloudBackend
    private let defaults: UserDefaults
    private let makeNonce: @Sendable () -> String

    /// `defaultsSuite` names where the name and email are remembered; nil is the app's standard defaults.
    public init(
        authorizer: AppleAuthorizing, backend: CloudBackend, defaultsSuite: String? = nil,
        makeNonce: @escaping @Sendable () -> String = { SignInNonce.make() }
    ) {
        self.authorizer = authorizer
        self.backend = backend
        self.defaults = defaultsSuite.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        self.makeNonce = makeNonce
    }

    public func signIn(with method: SignInMethod) async throws -> Account {
        guard method == .apple else { throw AccountError.unavailable }
        let nonce = makeNonce()
        let credential = try await authorizer.authorize(nonce: nonce)
        guard credential.identityToken != nil else { throw AccountError.missingToken }
        try await backend.signIn(with: credential, nonce: nonce)
        let account = Self.account(for: credential, remembered: remembered)
        defaults.set(try JSONEncoder().encode(account), forKey: Self.rememberedKey)
        return account
    }

    /// The name and email stay remembered, since Apple won't share them again on the next sign-in.
    public func signOut() async throws {
        try await backend.signOut()
    }

    /// Asks Apple to confirm (a fresh credential is needed to revoke the sign-in), then deletes.
    public func deleteAccount() async throws {
        let nonce = makeNonce()
        let credential = try await authorizer.authorize(nonce: nonce)
        try await backend.deleteAccount(confirmedWith: credential, nonce: nonce)
        defaults.removeObject(forKey: Self.rememberedKey)
    }

    public func load() async throws -> CloudBackup? {
        try await backend.load()
    }

    public func save(_ backup: CloudBackup) async throws {
        try await backend.save(backup)
    }

    public func isStillSignedIn(_ account: Account) async -> Bool {
        guard account.method == .apple, let userID = account.userID else { return true }
        return await authorizer.isAuthorized(userID: userID)
    }

    private var remembered: Account? {
        defaults.data(forKey: Self.rememberedKey).flatMap { try? JSONDecoder().decode(Account.self, from: $0) }
    }

    /// The name from the credential, else the one remembered for the same Apple user. The email from the
    /// credential, else from the identity token, else the remembered one.
    static func account(for credential: AppleCredential, remembered: Account?) -> Account {
        let known = remembered?.userID == credential.userID ? remembered : nil
        let tokenEmail = credential.identityToken.flatMap(IdentityToken.email(in:))
        let name = nonEmpty(credential.name) ?? known?.name ?? ""
        let email = nonEmpty(credential.email) ?? tokenEmail ?? known?.email ?? ""
        return Account(name: name, email: email, method: .apple, userID: credential.userID)
    }

    private static func nonEmpty(_ text: String?) -> String? {
        let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }
}

/// A cloud kept in memory, for tests, screenshots, and trying Apple's sheet before Firebase is set up.
public actor InMemoryCloudBackend: CloudBackend {
    public private(set) var backup: CloudBackup?
    public private(set) var signedInUserID: String?
    public private(set) var deletedWith: AppleCredential?

    public init(backup: CloudBackup? = nil) {
        self.backup = backup
    }

    public func signIn(with credential: AppleCredential, nonce: String) async throws {
        signedInUserID = credential.userID
    }

    public func signOut() async throws {
        signedInUserID = nil
    }

    public func deleteAccount(confirmedWith credential: AppleCredential, nonce: String) async throws {
        deletedWith = credential
        backup = nil
        signedInUserID = nil
    }

    public func load() async throws -> CloudBackup? {
        backup
    }

    public func save(_ backup: CloudBackup) async throws {
        self.backup = backup
    }
}

/// The one-time value tied to a sign-in so a stolen token can't be replayed. Apple gets its SHA-256,
/// Firebase the raw value.
public enum SignInNonce {
    static let characters = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._")

    public static func make(length: Int = 32) -> String {
        var generator = SystemRandomNumberGenerator()
        return make(length: length, using: &generator)
    }

    public static func make(length: Int = 32, using generator: inout some RandomNumberGenerator) -> String {
        String((0..<max(0, length)).map { _ in characters.randomElement(using: &generator)! })
    }
}

/// Reads Apple's identity token (a JWT). The signature is checked by Firebase, not here.
public enum IdentityToken {
    /// The `email` claim, or nil if the token has none or can't be read.
    public static func email(in token: String) -> String? {
        let parts = token.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3 else { return nil }
        var base64 = parts[1].replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        base64 += String(repeating: "=", count: (4 - base64.count % 4) % 4)
        guard let data = Data(base64Encoded: base64),
            let claims = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let email = claims["email"] as? String, !email.isEmpty
        else { return nil }
        return email
    }
}
