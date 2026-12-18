import Testing

@testable import FalahCore

@Suite struct HomeWordsTests {
    static let arabic = Words(.arabic)
    static let english = Words(.english)

    @Test func whatPrayingEarns() {
        #expect(Self.arabic.growsTo(stage: 3, points: 10) == "تكبر نخلتك للمرحلة 3 · +10")
        #expect(Self.english.growsTo(stage: 3, points: 10) == "Your palm grows to stage 3 · +10")
    }

    @Test func palmGrew() {
        #expect(Self.arabic.palmGrew(stage: 3) == "نمت نخلتك! المرحلة 3 من 5")
        #expect(Self.english.palmGrew(stage: 3) == "Your palm grew! Stage 3 of 5")
    }

    @Test func prayersLeft() {
        #expect(
            [1, 2, 3].map(Self.arabic.prayersLeft)
                == ["صلاة واحدة وتكتمل نخلة اليوم", "صلاتان وتكتمل نخلة اليوم", "3 صلوات وتكتمل نخلة اليوم"])
        #expect(
            [1, 2].map(Self.english.prayersLeft)
                == ["1 more prayer and today's palm is complete", "2 more prayers and today's palm is complete"])
    }

    @Test func dayDone() {
        #expect(Self.arabic.fruitingToday == "نخلة مثمرة اليوم")
        #expect(Self.english.fruitingToday == "A fruiting palm today")
        #expect(Self.arabic.palmCompleteToday == "اكتملت نخلة اليوم")
        #expect(Self.english.palmCompleteToday == "Today's palm is complete")
    }

    @Test func notLogged() {
        #expect(Self.arabic.notLogged("العصر") == "لم تُسجَّل العصر · تُحسب متأخرة")
        #expect(Self.english.notLogged("Asr") == "Asr not logged · counts as late")
    }

    @Test func weekAndGoal() {
        #expect([1, 2, 12].map(Self.arabic.inARow) == ["يوم واحد", "يومان", "12 يومًا متتالية"])
        #expect([1, 12].map(Self.english.inARow) == ["1 day", "12 days in a row"])
        #expect(Self.arabic.goal(.courtyard, inDays: 18) == "الفناء بعد 18 يومًا")
        #expect(Self.arabic.goal(.gate, inDays: 2) == "البوابة بعد يومين")
        #expect(Self.english.goal(.courtyard, inDays: 18) == "Courtyard in 18 days")
    }

    @Test func farmLabels() {
        #expect(Self.arabic.todaysPalm == "نخلة اليوم")
        #expect(Self.english.todaysPalm == "Today's palm")
        #expect(Self.arabic.ofFive == "من 5")
        #expect(Self.english.ofFive == "of 5")
        #expect(Self.arabic.swipeHint == "اسحب للتدوير · اضغط على يوم")
        #expect(Self.english.swipeHint == "Swipe to turn · tap a day")
    }

    @Test func leftFromYesterday() {
        #expect(Self.arabic.leftFrom("الخميس", untilFajr: "5:20 ص") == "من صلوات الخميس · حتى الفجر 5:20 ص")
        #expect(
            Self.english.leftFrom("Thursday", untilFajr: "5:20 AM")
                == "From Thursday's prayers · until Fajr at 5:20 AM")
    }
}

@Suite struct HomeAdhanWordsTests {
    @Test func captionsNameThePrayer() {
        #expect(Words(.arabic).sinceAdhanOf("العشاء") == "مضى على العشاء")
        #expect(Words(.arabic).untilAdhanOf("الفجر") == "باقي على الفجر")
        #expect(Words(.english).sinceAdhanOf("Isha") == "Since Isha")
        #expect(Words(.english).untilAdhanOf("Fajr") == "Until Fajr")
    }
}
