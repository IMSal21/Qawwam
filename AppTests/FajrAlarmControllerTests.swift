import FalahCore
import Foundation
import Testing

@testable import Falah

/// Records what it is asked to schedule, and answers permission as told.
private final class FakeScheduler: FajrAlarmScheduling, @unchecked Sendable {
    let allows: Bool
    var applied: [FajrAlarmPlan] = []

    init(allows: Bool) { self.allows = allows }

    var usesAlarmKit: Bool { true }
    func authorization() async -> FajrAlarmAuthorization { allows ? .authorized : .denied }
    func requestAuthorization() async -> Bool { allows }
    var adhans: [[AdhanNotice]] = []
    func requestNotificationAuthorization() async -> Bool { allows }
    var tests = 0
    var testSnooze: Int?
    func scheduleTest(snoozeMinutes: Int, words: Words) async {
        tests += 1
        testSnooze = snoozeMinutes
    }
    func apply(_ plan: FajrAlarmPlan, adhans: [AdhanNotice], words: Words) async {
        applied.append(plan)
        self.adhans.append(adhans)
    }
    var withdrawn: [(Prayer, DayKey)] = []
    func withdrawFollowUps(for prayer: Prayer, on day: DayKey) {
        withdrawn.append((prayer, day))
    }
}

@MainActor
@Suite struct FajrAlarmControllerTests {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let defaults = UserDefaults(suiteName: UUID().uuidString)!
    /// 10 November 2026, 3:20 PM Riyadh time.
    let now: Date = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        return calendar.date(from: DateComponents(year: 2026, month: 11, day: 10, hour: 15, minute: 20))!
    }()

    private func makeStore(_ scheduler: FakeScheduler) throws -> TodayStore {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = FilePrayerLogStore(fileURL: folder.appendingPathComponent("prayer-log.json"))
        OnboardingSettings(isDone: true, city: SaudiCities.riyadh).save(to: defaults)
        let now = now
        return TodayStore(
            store: file, defaults: defaults, words: Words(.arabic), clock: { now }, fajrAlarmScheduler: scheduler)
    }

    @Test func turningOnSavesAndSchedulesTwoWeeksFromTomorrow() async throws {
        let scheduler = FakeScheduler(allows: true)
        let store = try makeStore(scheduler)

        await store.setFajrAlarm(on: true)

        #expect(FajrAlarmSettings(defaults: defaults).isOn)
        let plan = try #require(scheduler.applied.last)
        #expect(plan.alarms.count == 14)
        #expect(plan.alarms.first?.day == DayKey(year: 2026, month: 11, day: 11))
        #expect(store.fajrAlarm.plan == plan)
    }

    @Test func refusedPermissionKeepsItOff() async throws {
        let scheduler = FakeScheduler(allows: false)
        let store = try makeStore(scheduler)

        await store.setFajrAlarm(on: true)

        #expect(!FajrAlarmSettings(defaults: defaults).isOn)
        #expect(store.fajrAlarm.isDenied)
        #expect(scheduler.applied.isEmpty)
    }

    @Test func changingTheMinutesMovesTheAlarms() async throws {
        let scheduler = FakeScheduler(allows: true)
        let store = try makeStore(scheduler)
        await store.setFajrAlarm(on: true)
        let before = try #require(scheduler.applied.last?.alarms.first)

        await store.setFajrAlarmMinutesBefore(30)

        let after = try #require(scheduler.applied.last?.alarms.first)
        #expect(after.fireDate == before.fajr.addingTimeInterval(-30 * 60))
        #expect(FajrAlarmSettings(defaults: defaults).minutesBefore == 30)
    }

    @Test func turningOffClearsThePlan() async throws {
        let scheduler = FakeScheduler(allows: true)
        let store = try makeStore(scheduler)
        await store.setFajrAlarm(on: true)

        await store.setFajrAlarm(on: false)

        #expect(scheduler.applied.last == .empty)
    }

    @Test func loggingAPrayerWithdrawsItsFollowUpsAtOnce() throws {
        let scheduler = FakeScheduler(allows: true)
        let store = try makeStore(scheduler)

        store.markPrayed(.asr, inCongregation: false)

        #expect(scheduler.withdrawn.count == 1)
        #expect(scheduler.withdrawn.first?.0 == .asr)
        #expect(scheduler.withdrawn.first?.1 == DayKey(year: 2026, month: 11, day: 10))
    }

    @Test func loggingChangesTheSignatureSoTheRemindersAreWorkedOutAgain() throws {
        let store = try makeStore(FakeScheduler(allows: true))
        let before = store.fajrAlarmSignature
        store.markPrayed(.asr, inCongregation: false)
        #expect(store.fajrAlarmSignature != before)
    }

    @Test func changingTheCityChangesTheSignature() throws {
        let store = try makeStore(FakeScheduler(allows: true))
        let before = store.fajrAlarmSignature
        store.changeCity(SaudiCities.city(id: "jeddah")!)
        #expect(store.fajrAlarmSignature != before)
        #expect(!before.isEmpty)
    }

    @Test func testingSetsOneTestAlarmAndLeavesTheSettingAlone() async throws {
        let scheduler = FakeScheduler(allows: true)
        let store = try makeStore(scheduler)

        #expect(await store.testFajrAlarm())

        #expect(scheduler.tests == 1)
        #expect(scheduler.testSnooze == 10)
        #expect(!FajrAlarmSettings(defaults: defaults).isOn)
    }

    @Test func aChosenSnoozeLengthIsSavedAndUsed() async throws {
        let scheduler = FakeScheduler(allows: true)
        let store = try makeStore(scheduler)
        await store.setFajrAlarm(on: true)

        await store.setFajrAlarmSnoozeMinutes(15)

        #expect(FajrAlarmSettings(defaults: defaults).snoozeMinutes == 15)
        #expect(scheduler.applied.last?.alarms.allSatisfy { $0.snoozeMinutes == 15 } == true)
        _ = await store.testFajrAlarm()
        #expect(scheduler.testSnooze == 15)
    }

    @Test func testingWithoutPermissionSetsNothing() async throws {
        let scheduler = FakeScheduler(allows: false)
        let store = try makeStore(scheduler)

        #expect(!(await store.testFajrAlarm()))

        #expect(scheduler.tests == 0)
        #expect(store.fajrAlarm.isDenied)
    }

    @Test func adhanNotificationsAreSavedAndScheduled() async throws {
        let scheduler = FakeScheduler(allows: true)
        let store = try makeStore(scheduler)

        await store.setAdhanNotifications(on: true)

        #expect(AdhanNotificationSettings(defaults: defaults).isOn)
        let adhans = try #require(scheduler.adhans.last)
        let onlyAdhans = adhans.filter { $0.kind == .adhan }
        #expect(onlyAdhans.count == 15)
        // At 3:20 PM Asr has come in, so the first adhan is Maghrib, and Asr's reminder is still ahead.
        #expect(onlyAdhans.first?.prayer == .maghrib)
        #expect(adhans.contains { $0.kind == .reminder && $0.prayer == .asr })
        #expect(scheduler.applied.last == .empty)
    }

    @Test func refusedNotificationsKeepAdhanOff() async throws {
        let scheduler = FakeScheduler(allows: false)
        let store = try makeStore(scheduler)

        await store.setAdhanNotifications(on: true)

        #expect(!AdhanNotificationSettings(defaults: defaults).isOn)
        #expect(scheduler.adhans.isEmpty)
    }
}
