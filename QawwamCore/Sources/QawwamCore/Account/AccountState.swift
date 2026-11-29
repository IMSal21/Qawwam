import Foundation

/// Everything the profile's account card, the account row and حسابي show.
public struct AccountState: Equatable, Sendable {
    public struct SaveCard: Equatable, Sendable {
        public let title: String
        public let body: String
        public let apple: String
        public let google: String
    }

    public struct SignedIn: Equatable, Sendable {
        public let initial: String
        public let name: String
        /// "محفوظ · آخر حفظ قبل دقيقتين".
        public let status: String
        public let email: String
        public let method: String
        public let lastSaved: String
    }

    /// Shown when signed out.
    public let saveCard: SaveCard?
    /// Shown when signed in.
    public let signedIn: SignedIn?

    public init(account: Account?, lastSaved: Date?, words: Words, now: Date) {
        guard let account else {
            saveCard = SaveCard(
                title: words.saveProgressTitle, body: words.saveProgressBody,
                apple: words.continueWith(.apple), google: words.continueWith(.google))
            signedIn = nil
            return
        }
        saveCard = nil
        let email = Self.masked(account.email)
        let trimmed = account.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = !trimmed.isEmpty ? trimmed : !email.isEmpty ? email : words.accountName(account.method)
        let seconds = lastSaved.map { max(0, Int(now.timeIntervalSince($0))) }
        signedIn = SignedIn(
            initial: name.first.map { String($0).uppercased() } ?? "",
            name: name,
            status: seconds.map(words.savedStatus) ?? words.notSavedYet,
            email: email,
            method: words.method(account.method),
            lastSaved: seconds.map { words.ago(seconds: $0) } ?? words.notSavedYet)
    }

    /// "abdullah@icloud.com" becomes "a•••@icloud.com".
    public static func masked(_ email: String) -> String {
        guard let first = email.first else { return "" }
        guard let at = email.firstIndex(of: "@") else { return "\(first)•••" }
        return "\(first)•••\(email[at...])"
    }
}
