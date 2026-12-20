import Testing

@testable import FalahCore

/// The counted nouns other words files build on, such as the Fajr alarm's minutes.
@Suite struct ArabicCountedNounTests {
    @Test func minutesAfterAPreposition() {
        let minute = ArabicCountedNoun.minuteAfter
        #expect(minute.counted(1, digits: "1") == "دقيقة")
        #expect(minute.counted(2, digits: "2") == "دقيقتين")
        #expect(minute.counted(5, digits: "5") == "5 دقائق")
        #expect(minute.counted(25, digits: "25") == "25 دقيقة")
    }

    @Test func hoursAndDaysAfterAPreposition() {
        #expect(ArabicCountedNoun.hourAfter.counted(2, digits: "2") == "ساعتين")
        #expect(ArabicCountedNoun.hourAfter.counted(3, digits: "3") == "3 ساعات")
        #expect(ArabicCountedNoun.dayAgo.counted(12, digits: "12") == "12 يومًا")
    }
}
