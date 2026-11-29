import Foundation
import Testing

@testable import QawwamCore

@Suite struct AccountStateTests {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)
    static let account = Account(name: "عبدالله", email: "abdullah@icloud.com", method: .apple)

    @Test func signedOutShowsTheSaveCardOnly() {
        let state = AccountState(account: nil, lastSaved: nil, words: Words(.arabic), now: Self.now)

        #expect(state.saveCard?.title == "احفظ تقدمك")
        #expect(state.saveCard?.apple == "المتابعة باستخدام Apple")
        #expect(state.saveCard?.google == "المتابعة باستخدام Google")
        #expect(state.signedIn == nil)
    }

    @Test func signedInShowsTheRowAndThePage() throws {
        let state = AccountState(
            account: Self.account, lastSaved: Self.now.addingTimeInterval(-120), words: Words(.arabic), now: Self.now)

        #expect(state.saveCard == nil)
        let signedIn = try #require(state.signedIn)
        #expect(signedIn.initial == "ع")
        #expect(signedIn.name == "عبدالله")
        #expect(signedIn.status == "محفوظ · آخر حفظ قبل دقيقتين")
        #expect(signedIn.email == "a•••@icloud.com")
        #expect(signedIn.method == "Apple")
        #expect(signedIn.lastSaved == "قبل دقيقتين")
    }

    @Test func notSavedYet() throws {
        let state = AccountState(account: Self.account, lastSaved: nil, words: Words(.arabic), now: Self.now)

        let signedIn = try #require(state.signedIn)
        #expect(signedIn.status == "لم يُحفظ بعد")
        #expect(signedIn.lastSaved == "لم يُحفظ بعد")
    }

    @Test func englishInitialIsUppercase() throws {
        let account = Account(name: "sara", email: "sara@gmail.com", method: .google)
        let state = AccountState(account: account, lastSaved: Self.now, words: Words(.english), now: Self.now)

        let signedIn = try #require(state.signedIn)
        #expect(signedIn.initial == "S")
        #expect(signedIn.status == "Saved · last saved just now")
        #expect(signedIn.method == "Google")
    }

    @Test func aMissingNameFallsBackToTheEmail() throws {
        let account = Account(name: " ", email: "x7@privaterelay.appleid.com", method: .apple)
        let state = AccountState(account: account, lastSaved: nil, words: Words(.arabic), now: Self.now)

        let signedIn = try #require(state.signedIn)
        #expect(signedIn.name == "x•••@privaterelay.appleid.com")
        #expect(signedIn.initial == "X")
    }

    @Test func noNameAndNoEmailShowsTheMethod() throws {
        let account = Account(name: "", email: "", method: .apple, userID: "001.abc")

        let arabic = try #require(
            AccountState(account: account, lastSaved: nil, words: Words(.arabic), now: Self.now).signedIn)
        let english = try #require(
            AccountState(account: account, lastSaved: nil, words: Words(.english), now: Self.now).signedIn)

        #expect(arabic.name == "حساب Apple")
        #expect(english.name == "Apple account")
    }

    @Test func maskedEmail() {
        #expect(AccountState.masked("abdullah@icloud.com") == "a•••@icloud.com")
        #expect(AccountState.masked("m@gmail.com") == "m•••@gmail.com")
        #expect(AccountState.masked("") == "")
        #expect(AccountState.masked("no-at-sign") == "n•••")
    }
}
