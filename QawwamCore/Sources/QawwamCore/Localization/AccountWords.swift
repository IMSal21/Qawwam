/// Words for sign-in, the save card and حسابي.
extension Words {
    // MARK: Welcome step 4

    public var saveFarmTitle: String { pick("احفظ مزرعتك", "Save your farm") }
    public var saveFarmSubtitle: String {
        pick(
            "سجّل دخولك لتبقى صلواتك ومزرعتك محفوظة، وترجع لك لو غيّرت جوالك أو حذفت التطبيق.",
            "Sign in to keep your prayers and farm safe, and get them back if you change or delete the app.")
    }

    /// Apple's own wording for a custom "Continue with Apple" button.
    public func continueWith(_ method: SignInMethod) -> String {
        pick("المتابعة باستخدام \(self.method(method))", "Continue with \(self.method(method))")
    }

    public var signInFailed: String {
        pick("تعذّر تسجيل الدخول. حاول مرة أخرى.", "Couldn't sign in. Please try again.")
    }
    public var ok: String { pick("حسنًا", "OK") }

    /// Shown in place of the name when Apple shared neither the name nor the email.
    public func accountName(_ method: SignInMethod) -> String {
        pick("حساب \(self.method(method))", "\(self.method(method)) account")
    }

    public var later: String { pick("لاحقًا، ابدأ مزرعتي", "Later, start my farm") }
    public var termsNote: String {
        pick("بالمتابعة توافق على الشروط وسياسة الخصوصية", "By continuing you agree to the Terms and Privacy Policy")
    }

    // MARK: Profile

    public var saveProgressTitle: String { pick("احفظ تقدمك", "Save your progress") }
    public var saveProgressBody: String {
        pick(
            "سجّل دخولك ليبقى سجلك ومزرعتك محفوظين حتى لو غيّرت جوالك.",
            "Sign in to keep your log and farm safe, even if you change your phone.")
    }

    public func savedStatus(seconds: Int) -> String {
        pick("محفوظ · آخر حفظ \(ago(seconds: seconds))", "Saved · last saved \(ago(seconds: seconds))")
    }

    public var notSavedYet: String { pick("لم يُحفظ بعد", "Not saved yet") }

    /// "الآن", "قبل دقيقتين", "قبل 3 ساعات", "قبل 12 يومًا".
    public func ago(seconds: Int) -> String {
        let (count, arabic, english): (Int, ArabicCountedNoun, String) =
            switch seconds {
            case ..<60: (0, .minuteAfter, "")
            case ..<3600: (seconds / 60, .minuteAfter, "minute")
            case ..<86_400: (seconds / 3600, .hourAfter, "hour")
            default: (seconds / 86_400, .dayAgo, "day")
            }
        guard count > 0 else { return pick("الآن", "just now") }
        switch language {
        case .arabic: return "قبل \(arabic.counted(count, digits: number(count)))"
        case .english: return "\(number(count)) \(english)\(count == 1 ? "" : "s") ago"
        }
    }

    // MARK: حسابي

    public var accountTitle: String { pick("حسابي", "My account") }
    public var emailLabel: String { pick("البريد", "Email") }
    public var methodLabel: String { pick("طريقة الدخول", "Signed in with") }
    public var lastSavedLabel: String { pick("آخر حفظ", "Last saved") }
    public var signOut: String { pick("تسجيل الخروج", "Sign out") }
    public var deleteAccount: String { pick("حذف الحساب", "Delete account") }
    public var deleteNote: String {
        pick(
            "حذف الحساب يمسح بياناتك من السحابة، ويبقى سجلك على هذا الجوال.",
            "Deleting the account erases your data from the cloud. Your log stays on this phone.")
    }
    public var deleteConfirmTitle: String { pick("حذف الحساب؟", "Delete account?") }
    public var delete: String { pick("حذف", "Delete") }
    public var cancel: String { pick("إلغاء", "Cancel") }

    /// The brand names stay as they are in both languages.
    public func method(_ method: SignInMethod) -> String {
        switch method {
        case .apple: "Apple"
        case .google: "Google"
        }
    }
}

extension ArabicCountedNoun {
    /// Counted after "قبل": "قبل دقيقة", "قبل دقيقتين", "قبل 5 دقائق", "قبل 25 دقيقة".
    static let minuteAfter = ArabicCountedNoun(
        singular: "دقيقة", one: "دقيقة", two: "دقيقتين", plural: "دقائق", accusative: "دقيقة")
    static let hourAfter = ArabicCountedNoun(
        singular: "ساعة", one: "ساعة", two: "ساعتين", plural: "ساعات", accusative: "ساعة")
    static let dayAgo = ArabicCountedNoun(
        singular: "يوم", one: "يوم", two: "يومين", plural: "أيام", accusative: "يومًا")
}
