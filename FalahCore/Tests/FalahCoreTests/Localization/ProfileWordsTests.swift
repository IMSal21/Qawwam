import Testing

@testable import FalahCore

@Suite struct ProfileWordsTests {
    static let arabic = Words(.arabic)
    static let english = Words(.english)

    @Test func levelCard() {
        #expect(Self.arabic.levelProgressLabel(7) == "التقدم نحو المستوى 7")
        #expect(Self.english.levelProgressLabel(7) == "Progress to level 7")
        #expect(Self.arabic.pointsToLevel(380, level: 7) == "باقي 380 نقطة للمستوى 7")
        #expect(Self.english.pointsToLevel(380, level: 7) == "380 points to level 7")
    }

    @Test func streaks() {
        #expect(Self.arabic.streakTitle == "السلسلة")
        #expect(Self.arabic.fajrStreakTitle == "سلسلة الفجر في وقته")
        #expect(Self.english.fajrStreakTitle == "On-time Fajr streak")
        #expect(Self.arabic.best(13) == "الأفضل: 13 يومًا")
        #expect(Self.english.best(13) == "Best: 13 days")
    }

    @Test func nextBonus() {
        #expect(Self.arabic.streakBonus(30, inDays: 18) == "مكافأة 30 يومًا بعد 18 يومًا")
        #expect(Self.arabic.streakBonus(7, inDays: 2) == "مكافأة 7 أيام بعد يومين")
        #expect(Self.english.streakBonus(30, inDays: 18) == "30-day bonus in 18 days")
        #expect(Self.arabic.bonusPoints(100) == "+100 نقطة")
        #expect(Self.arabic.bonusPoints(50) == "+50 نقطة")
        #expect(Self.english.bonusPoints(100) == "+100 points")
    }

    @Test func week() {
        #expect(Self.arabic.thisWeek == "هذا الأسبوع")
        let short: [String] = (0..<7).map(Self.arabic.shortWeekday)
        #expect(short == ["أحد", "إثنين", "ثلاثاء", "أربعاء", "خميس", "جمعة", "سبت"])
        #expect(Self.english.shortWeekday(0) == "Sun")
        #expect(Self.arabic.allFiveOnTime == "الخمس في وقتها")
        #expect(Self.arabic.notComeYet == "لم يأت بعد")
        #expect(Self.arabic.notYet == "لم يحن")
        #expect(Self.english.notYet == "Not yet")
    }

    @Test func badges() {
        #expect(Self.arabic.badgesTitle == "الأوسمة")
        #expect(Self.arabic.badgeEarned(3, building: .well) == "وسام 3 أيام: حصلت عليه، فتح البئر")
        #expect(
            Self.arabic.badgeNext(30, building: .courtyard, inDays: 18) == "وسام 30 يومًا: بعد 18 يومًا، يفتح الفناء")
        #expect(Self.arabic.badgeLater(40, building: .gate) == "وسام 40 يومًا: يفتح البوابة")
        #expect(Self.english.badgeEarned(3, building: .well) == "3-day badge: earned, unlocked the Well")
        #expect(
            Self.english.badgeNext(30, building: .courtyard, inDays: 18)
                == "30-day badge: in 18 days, unlocks the Courtyard")
        #expect(Self.english.badgeLater(40, building: .gate) == "40-day badge: unlocks the Gate")
    }

    @Test func settings() {
        #expect(Self.arabic.settings == "الإعدادات")
        #expect(Self.arabic.cityRow == "المدينة")
        #expect(Self.english.settings == "Settings")
        #expect(Self.english.cityRow == "City")
        #expect(Self.arabic.privacyPolicy == "سياسة الخصوصية")
        #expect(Self.arabic.support == "الدعم والتواصل")
        #expect(Self.english.privacyPolicy == "Privacy Policy")
        #expect(Self.english.support == "Support")
    }
}
