import Testing

@testable import QawwamCore

@Suite struct AccountWordsTests {
    static let arabic = Words(.arabic)
    static let english = Words(.english)

    @Test func welcomeStep() {
        #expect(Self.arabic.saveFarmTitle == "احفظ مزرعتك")
        #expect(
            Self.arabic.saveFarmSubtitle
                == "سجّل دخولك لتبقى صلواتك ومزرعتك محفوظة، وترجع لك لو غيّرت جوالك أو حذفت التطبيق.")
        #expect(Self.english.saveFarmTitle == "Save your farm")
        #expect(Self.arabic.continueWith(.apple) == "المتابعة باستخدام Apple")
        #expect(Self.arabic.continueWith(.google) == "المتابعة باستخدام Google")
        #expect(Self.english.continueWith(.apple) == "Continue with Apple")
        #expect(Self.arabic.later == "لاحقًا، ابدأ مزرعتي")
        #expect(Self.english.later == "Later, start my farm")
        #expect(Self.arabic.termsNote == "بالمتابعة توافق على الشروط وسياسة الخصوصية")
    }

    @Test func signInFailure() {
        #expect(Self.arabic.signInFailed == "تعذّر تسجيل الدخول. حاول مرة أخرى.")
        #expect(Self.english.signInFailed == "Couldn't sign in. Please try again.")
        #expect(Self.arabic.ok == "حسنًا")
    }

    @Test func saveCard() {
        #expect(Self.arabic.saveProgressTitle == "احفظ تقدمك")
        #expect(Self.arabic.saveProgressBody == "سجّل دخولك ليبقى سجلك ومزرعتك محفوظين حتى لو غيّرت جوالك.")
        #expect(Self.english.saveProgressTitle == "Save your progress")
    }

    @Test func timeAgo() {
        #expect(Self.arabic.ago(seconds: 20) == "الآن")
        #expect(Self.arabic.ago(seconds: 60) == "قبل دقيقة")
        #expect(Self.arabic.ago(seconds: 150) == "قبل دقيقتين")
        #expect(Self.arabic.ago(seconds: 5 * 60) == "قبل 5 دقائق")
        #expect(Self.arabic.ago(seconds: 25 * 60) == "قبل 25 دقيقة")
        #expect(Self.arabic.ago(seconds: 3600) == "قبل ساعة")
        #expect(Self.arabic.ago(seconds: 2 * 3600) == "قبل ساعتين")
        #expect(Self.arabic.ago(seconds: 3 * 3600) == "قبل 3 ساعات")
        #expect(Self.arabic.ago(seconds: 86_400) == "قبل يوم")
        #expect(Self.arabic.ago(seconds: 2 * 86_400) == "قبل يومين")
        #expect(Self.arabic.ago(seconds: 12 * 86_400) == "قبل 12 يومًا")
        #expect(Self.english.ago(seconds: 20) == "just now")
        #expect(Self.english.ago(seconds: 60) == "1 minute ago")
        #expect(Self.english.ago(seconds: 150) == "2 minutes ago")
        #expect(Self.english.ago(seconds: 3600) == "1 hour ago")
        #expect(Self.english.ago(seconds: 2 * 86_400) == "2 days ago")
    }

    @Test func savedStatus() {
        #expect(Self.arabic.savedStatus(seconds: 150) == "محفوظ · آخر حفظ قبل دقيقتين")
        #expect(Self.english.savedStatus(seconds: 150) == "Saved · last saved 2 minutes ago")
        #expect(Self.arabic.notSavedYet == "لم يُحفظ بعد")
    }

    @Test func accountPage() {
        #expect(Self.arabic.accountTitle == "حسابي")
        #expect(Self.arabic.emailLabel == "البريد")
        #expect(Self.arabic.methodLabel == "طريقة الدخول")
        #expect(Self.arabic.lastSavedLabel == "آخر حفظ")
        #expect(Self.arabic.signOut == "تسجيل الخروج")
        #expect(Self.arabic.deleteAccount == "حذف الحساب")
        #expect(Self.arabic.deleteNote == "حذف الحساب يمسح بياناتك من السحابة، ويبقى سجلك على هذا الجوال.")
        #expect(Self.arabic.deleteConfirmTitle == "حذف الحساب؟")
        #expect(Self.arabic.delete == "حذف")
        #expect(Self.arabic.cancel == "إلغاء")
        #expect(Self.english.accountTitle == "My account")
        #expect(Self.english.signOut == "Sign out")
        #expect(Self.english.deleteAccount == "Delete account")
        #expect(Self.arabic.method(.apple) == "Apple")
        #expect(Self.arabic.method(.google) == "Google")
    }

    @Test func arabicWordsHaveNoLatinLettersExceptBrands() {
        let words = Self.arabic
        let all = [
            words.saveFarmTitle, words.saveFarmSubtitle, words.later, words.termsNote, words.saveProgressTitle,
            words.saveProgressBody, words.notSavedYet, words.accountTitle, words.emailLabel, words.methodLabel,
            words.lastSavedLabel, words.signOut, words.deleteAccount, words.deleteNote, words.deleteConfirmTitle,
            words.delete, words.cancel, words.savedStatus(seconds: 7200),
        ]
        #expect(all.allSatisfy { !$0.contains(where: { $0.isASCII && $0.isLetter }) })
    }
}
