import Foundation

public enum SignInMethod: String, Codable, Sendable, CaseIterable {
    case apple, google
}

/// Who is signed in.
public struct Account: Equatable, Codable, Sendable {
    public let name: String
    public let email: String
    public let method: SignInMethod
    /// The provider's id for the user (Apple's user identifier), used to check the sign-in is still valid.
    public let userID: String?

    public init(name: String, email: String, method: SignInMethod, userID: String? = nil) {
        self.name = name
        self.email = email
        self.method = method
        self.userID = userID
    }
}

/// What is kept in the cloud: the log and the city. Points, streaks and badges are worked out from the log.
public struct CloudBackup: Equatable, Codable, Sendable {
    public let log: PrayerLog
    public let cityID: String?

    public init(log: PrayerLog, cityID: String?) {
        self.log = log
        self.cityID = cityID
    }
}

/// Sign-in and the cloud backup. The real one is `AppleAccountService` with Firebase behind it.
public protocol AccountService: Sendable {
    func signIn(with method: SignInMethod) async throws -> Account
    func signOut() async throws
    func deleteAccount() async throws
    func load() async throws -> CloudBackup?
    func save(_ backup: CloudBackup) async throws
    /// False when the provider says the sign-in was revoked, so the phone signs out.
    func isStillSignedIn(_ account: Account) async -> Bool
}

extension AccountService {
    public func isStillSignedIn(_ account: Account) async -> Bool { true }
}

/// Why sign-in, or a delete that confirms with the provider, didn't happen.
public enum AccountError: Error, Equatable, Sendable {
    /// The user closed the provider's sheet. Nothing is shown.
    case canceled
    /// This sign-in method isn't offered (Google, for now).
    case unavailable
    /// The provider answered without the token the cloud needs.
    case missingToken
}

/// A cloud kept in memory, for tests, screenshots and until the real service is wired.
public actor InMemoryAccountService: AccountService {
    private let account: Account
    private var backup: CloudBackup?

    public init(account: Account, backup: CloudBackup? = nil) {
        self.account = account
        self.backup = backup
    }

    public func signIn(with method: SignInMethod) async throws -> Account {
        Account(name: account.name, email: account.email, method: method)
    }

    public func signOut() async throws {}

    public func deleteAccount() async throws {
        backup = nil
    }

    public func load() async throws -> CloudBackup? {
        backup
    }

    public func save(_ backup: CloudBackup) async throws {
        self.backup = backup
    }
}
