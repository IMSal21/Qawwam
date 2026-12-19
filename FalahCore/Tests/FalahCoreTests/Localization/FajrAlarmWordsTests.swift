import Foundation
import Testing

@testable import FalahCore

@Suite struct FajrAlarmWordsTests {
    static let arabic = Words(.arabic)
    static let english = Words(.english)

    /// Friday 18 December 2026, Fajr 5:12 AM Riyadh time, with the alarm `minutesBefore` earlier.
    static func alarm(minutesBefore: Int) -> FajrAlarm {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        let fajr = calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 5, minute: 12))!
        return FajrAlarm(
            day: DayKey(year: 2026, month: 12, day: 18), fajr: fajr,
            fireDate: fajr.addingTimeInterval(TimeInterval(-minutesBefore * 60)), minutesBefore: minutesBefore)
    }

    @Test func choices() {
        #expect(Self.arabic.fajrAlarmChoice(0) == "وقت الأذان")
        #expect(Self.arabic.fajrAlarmChoice(10) == "قبل 10 دقائق")
        #expect(Self.arabic.fajrAlarmChoice(15) == "قبل 15 دقيقة")
        #expect(Self.arabic.fajrAlarmChoice(60) == "قبل ساعة")
        #expect(Self.english.fajrAlarmChoice(0) == "At the adhan")
        #expect(Self.english.fajrAlarmChoice(15) == "15 minutes before")
        #expect(Self.english.fajrAlarmChoice(60) == "1 hour before")
        #expect(Self.arabic.fajrAlarmChoice(-5) == "بعد الأذان بـ5 دقائق")
        #expect(Self.arabic.fajrAlarmChoice(-10) == "بعد الأذان بـ10 دقائق")
        #expect(Self.english.fajrAlarmChoice(-5) == "5 minutes after the adhan")
    }

    @Test func theAlarmsTitle() {
        #expect(Self.arabic.fajrAlarmAlert(Self.alarm(minutesBefore: 0)) == "الفجر 5:12 ص")
        #expect(Self.arabic.fajrAlarmAlert(Self.alarm(minutesBefore: 15)) == "الفجر بعد 15 دقيقة · 5:12 ص")
        #expect(Self.english.fajrAlarmAlert(Self.alarm(minutesBefore: 0)) == "Fajr 5:12 AM")
        #expect(Self.english.fajrAlarmAlert(Self.alarm(minutesBefore: 10)) == "Fajr in 10 minutes · 5:12 AM")
        #expect(Self.arabic.fajrAlarmAlert(Self.alarm(minutesBefore: -10)) == "أذّن الفجر قبل 10 دقائق · 5:12 ص")
        #expect(Self.english.fajrAlarmAlert(Self.alarm(minutesBefore: -5)) == "Fajr adhan 5 minutes ago · 5:12 AM")
    }

    @Test func nextAlarmAndUntilWhen() {
        #expect(Self.arabic.nextFajrAlarm(Self.alarm(minutesBefore: 15)) == "المنبّه القادم: الجمعة 4:57 ص")
        #expect(Self.english.nextFajrAlarm(Self.alarm(minutesBefore: 15)) == "Next alarm: Friday 4:57 AM")
        let day = DayKey(year: 2026, month: 12, day: 31)
        #expect(Self.arabic.fajrAlarmSetUntil(day) == "مضبوط حتى 31 ديسمبر 2026م، ويتجدد كلما فتحت فلاح.")
        #expect(
            Self.english.fajrAlarmSetUntil(day) == "Set until 31 December 2026. It renews every time you open Falah.")
    }

    @Test func settingsAndNotifications() {
        #expect(Self.arabic.fajrAlarmTitle == "منبّه الفجر")
        #expect(Self.english.fajrAlarmTitle == "Fajr alarm")
        #expect(Self.arabic.fajrAlarmOff == "مطفأ")
        #expect(Self.arabic.snooze == "غفوة")
        #expect(Self.arabic.fajrAlarmTest == "جرّب المنبّه")
        #expect(Self.english.fajrAlarmTest == "Test the alarm")
        #expect(Self.arabic.fajrAlarmTestTitle == "تجربة منبّه الفجر")
        #expect(Self.arabic.fajrCheckInTitle == "صلّيت الفجر؟")
        #expect(Self.arabic.prayedAction == "صلّيت")
        #expect(Self.english.prayedAction == "I prayed")
        #expect(Self.arabic.fajrAlarmBody == "حيّ على الصلاة، حيّ على الفلاح")
    }

    @Test func theRingingAlarmSaysHayyaAlaAlFalahAndNamesTheSnooze() {
        #expect(Self.arabic.fajrAlarmRingTitle == "حيّ على الفلاح")
        #expect(Self.arabic.snoozeButton(10) == "غفوة 10 دقائق")
        #expect(Self.arabic.snoozeButton(15) == "غفوة 15 دقيقة")
        #expect(Self.english.snoozeButton(5) == "Snooze 5 minutes")
        #expect(Self.arabic.fajrAlarmSnoozeTitle == "مدة الغفوة")
        #expect(Self.arabic.snoozeChoice(20) == "20 دقيقة")
        #expect(Self.arabic.stopAlarm == "إيقاف")
        #expect(Self.english.stopAlarm == "Stop")
    }

    @Test func soundCreditNamesTheRecordingAndLicence() {
        #expect(Self.arabic.fajrAlarmSoundCredit.contains("Seyfula Islam"))
        #expect(Self.arabic.fajrAlarmSoundCredit.contains("CC BY 3.0"))
        #expect(Self.english.fajrAlarmSoundCredit.contains("CC BY 3.0"))
    }
}
