import Foundation

public enum SignInMethod: String, Codable, Sendable, CaseIterable {
    case apple, google
}

/// Who is signed in.
public struct Account: Equatable, Codable, Sendable {
    public let name: String
    public let email: String
    public let method: SignInMethod

    public init(name: String, email: String, method: SignInMethod) {
        self.name = name
        self.email = email
        self.method = method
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

/// Sign-in and the cloud backup. The real one (Apple, Google, Firebase) comes with the Apple account.
public protocol AccountService: Sendable {
    func signIn(with method: SignInMethod) async throws -> Account
    func signOut() async throws
    func deleteAccount() async throws
    func load() async throws -> CloudBackup?
    func save(_ backup: CloudBackup) async throws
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
