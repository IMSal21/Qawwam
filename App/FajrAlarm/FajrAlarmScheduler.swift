import FalahCore
import Foundation
import SwiftUI
import UserNotifications

#if canImport(AlarmKit)
    import ActivityKit
    import AlarmKit
#endif

/// Whether the user let Falah set alarms (AlarmKit) or send notifications (the fallback).
enum FajrAlarmAuthorization: Equatable, Sendable {
    case notDetermined, authorized, denied
}

/// Puts a `FajrAlarmPlan` on the phone. AlarmKit from iOS 26.1, time-sensitive notifications before it.
protocol FajrAlarmScheduling: Sendable {
    /// True when the alarm is a real AlarmKit alarm that rings through silent mode.
    var usesAlarmKit: Bool { get }
    func authorization() async -> FajrAlarmAuthorization
    /// Asks once; later calls answer with what the user chose.
    func requestAuthorization() async -> Bool
    /// Asks for notifications only, for the adhan notifications.
    func requestNotificationAuthorization() async -> Bool
    /// Sets one alarm a minute from now, with the same look and sound as the real ones, so the user can hear it.
    /// Its id is not a Fajr alarm id, so a reschedule leaves it alone.
    func scheduleTest(snoozeMinutes: Int, words: Words) async
    /// Makes what is scheduled match `plan` and `adhans`: cancels what isn't in them and adds what is missing.
    func apply(_ plan: FajrAlarmPlan, adhans: [AdhanNotice], words: Words) async
    /// Removes the «صلّيت …؟» notifications about `prayer` on `day`, right when it is logged.
    func withdrawFollowUps(for prayer: Prayer, on day: DayKey)
}

extension FajrAlarmScheduling {
    func requestNotificationAuthorization() async -> Bool {
        await FajrNotifications.requestAuthorization()
    }

    func withdrawFollowUps(for prayer: Prayer, on day: DayKey) {
        PrayedFollowUps.withdraw(prayer, on: day)
    }
}

/// The alarm's sound: the opening of the adhan at Masjid al-Haram, recorded by Seyfula Islam on 21 January 2013,
/// CC BY 3.0 (Wikimedia Commons). Credited on the alarm screen. Under 30 seconds, as iOS requires.
enum FajrAlarmSound {
    static let fileName = "adhan-haram.caf"
    /// False until the file is in the app; the system sound plays instead.
    static var isBundled: Bool { Bundle.main.url(forResource: "adhan-haram", withExtension: "caf") != nil }
    static var notificationSound: UNNotificationSound {
        isBundled ? UNNotificationSound(named: UNNotificationSoundName(fileName)) : .default
    }
}

enum FajrAlarmSchedulers {
    /// The scheduler for this phone.
    static func system() -> FajrAlarmScheduling {
        #if canImport(AlarmKit)
            if #available(iOS 26.1, *) { return AlarmKitFajrScheduler() }
        #endif
        return NotificationFajrScheduler()
    }
}

/// For UI tests and screenshots: always allowed, schedules nothing.
struct PreviewFajrAlarmScheduler: FajrAlarmScheduling {
    var usesAlarmKit = true
    func authorization() async -> FajrAlarmAuthorization { .authorized }
    func requestAuthorization() async -> Bool { true }
    func requestNotificationAuthorization() async -> Bool { true }
    func scheduleTest(snoozeMinutes: Int, words: Words) async {}
    func apply(_ plan: FajrAlarmPlan, adhans: [AdhanNotice], words: Words) async {}
    func withdrawFollowUps(for prayer: Prayer, on day: DayKey) {}
}

#if canImport(AlarmKit)
    /// Real alarms: full screen, through silent mode and Focus, with Stop and the snooze length the user chose.
    @available(iOS 26.1, *)
    struct AlarmKitFajrScheduler: FajrAlarmScheduling {
        var usesAlarmKit: Bool { true }

        func authorization() async -> FajrAlarmAuthorization {
            switch AlarmManager.shared.authorizationState {
            case .authorized: .authorized
            case .denied: .denied
            case .notDetermined: .notDetermined
            @unknown default: .notDetermined
            }
        }

        func requestAuthorization() async -> Bool {
            let granted = (try? await AlarmManager.shared.requestAuthorization()) == .authorized
            // The «صلّيت الفجر؟» follow-up is a notification; the alarm works without it.
            _ = await FajrNotifications.requestAuthorization()
            return granted
        }

        func apply(_ plan: FajrAlarmPlan, adhans: [AdhanNotice], words: Words) async {
            let manager = AlarmManager.shared
            let existing = ((try? manager.alarms) ?? []).filter { FajrAlarmPlan.isFajrAlarm($0.id) }
            let changes = plan.changes(scheduled: Set(existing.map(\.id)))
            // A ringing or snoozed alarm is left alone; it ends when the user stops it.
            for alarm in existing where changes.cancel.contains(alarm.id) && alarm.state == .scheduled {
                try? manager.cancel(id: alarm.id)
            }
            if manager.authorizationState == .authorized {
                for alarm in changes.add {
                    _ = try? await manager.schedule(id: alarm.id, configuration: configuration(alarm, words: words))
                }
            }
            // Clears any fallback alarms left from before an iOS update, and sets the follow-ups.
            await FajrNotifications.schedule(alarms: [], checkIns: plan.checkIns, adhans: adhans, words: words)
        }

        func scheduleTest(snoozeMinutes: Int, words: Words) async {
            let test = FajrAlarm(
                day: DayKey(year: 2026, month: 1, day: 1), fajr: Date(), fireDate: Date().addingTimeInterval(60),
                minutesBefore: 0, snoozeMinutes: snoozeMinutes)
            _ = try? await AlarmManager.shared.schedule(
                id: UUID(), configuration: configuration(test, words: words))
        }

        private func configuration(_ alarm: FajrAlarm, words: Words)
            -> AlarmManager.AlarmConfiguration<FajrAlarmMetadata>
        {
            // The button is filled with the tint, so its text is white; palm on palm showed a blank pill.
            let snooze = AlarmButton(
                text: LocalizedStringResource(stringLiteral: words.snoozeButton(alarm.snoozeMinutes)),
                textColor: .white, systemImageName: "zzz")
            let alert = AlarmPresentation.Alert(
                title: LocalizedStringResource(stringLiteral: words.fajrAlarmRingTitle),
                secondaryButton: snooze, secondaryButtonBehavior: .countdown)
            let countdown = AlarmPresentation.Countdown(
                title: LocalizedStringResource(stringLiteral: words.fajrAlarmTitle))
            let attributes = AlarmAttributes<FajrAlarmMetadata>(
                presentation: AlarmPresentation(alert: alert, countdown: countdown),
                metadata: FajrAlarmMetadata(), tintColor: Theme.palm)
            // The name needs its extension, or AlarmKit plays the default sound.
            let sound: AlertConfiguration.AlertSound =
                FajrAlarmSound.isBundled ? .named(FajrAlarmSound.fileName) : .default
            let snoozeFor = TimeInterval(alarm.snoozeMinutes * 60)
            return AlarmManager.AlarmConfiguration(
                countdownDuration: Alarm.CountdownDuration(preAlert: nil, postAlert: snoozeFor),
                schedule: .fixed(alarm.fireDate), attributes: attributes, sound: sound)
        }
    }
#endif

/// Before iOS 26.1: a time-sensitive notification at the alarm time. It doesn't ring in silent mode.
struct NotificationFajrScheduler: FajrAlarmScheduling {
    var usesAlarmKit: Bool { false }

    func authorization() async -> FajrAlarmAuthorization {
        await FajrNotifications.authorization()
    }

    func requestAuthorization() async -> Bool {
        await FajrNotifications.requestAuthorization()
    }

    func scheduleTest(snoozeMinutes: Int, words: Words) async {
        let content = UNMutableNotificationContent()
        content.title = words.fajrAlarmTestTitle
        content.body = words.fajrAlarmBody
        content.sound = FajrAlarmSound.notificationSound
        content.interruptionLevel = .timeSensitive
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 60, repeats: false)
        try? await UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "falah-test-alarm", content: content, trigger: trigger))
    }

    func apply(_ plan: FajrAlarmPlan, adhans: [AdhanNotice], words: Words) async {
        await FajrNotifications.schedule(alarms: plan.alarms, checkIns: plan.checkIns, adhans: adhans, words: words)
    }
}

/// The app's notifications: the fallback Fajr alarm, the «صلّيت الفجر؟» follow-up, and one at each adhan. The
/// follow-up and the reminder an hour after each adhan carry a «صلّيت» button; `prayerKey` in their user info says which prayer it logs.
enum FajrNotifications {
    static let checkInCategory = "FAJR_CHECK_IN"
    static let adhanCategory = "ADHAN"
    static let prayedAction = "FAJR_PRAYED"
    static let prayerKey = "prayer"

    /// Adds the «صلّيت» button. Called at launch, before any notification arrives.
    static func registerCategory(words: Words) {
        let prayed = UNNotificationAction(identifier: prayedAction, title: words.prayedAction, options: [])
        let categories = [checkInCategory, adhanCategory].map {
            UNNotificationCategory(identifier: $0, actions: [prayed], intentIdentifiers: [], options: [])
        }
        UNUserNotificationCenter.current().setNotificationCategories(Set(categories))
    }

    static func authorization() async -> FajrAlarmAuthorization {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral: .authorized
        case .denied: .denied
        default: .notDetermined
        }
    }

    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Replaces every pending Falah notification with `alarms`, `checkIns` and `adhans`.
    static func schedule(alarms: [FajrAlarm], checkIns: [FajrCheckIn], adhans: [AdhanNotice], words: Words) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests().map(\.identifier).filter {
            $0.hasPrefix(FajrAlarmPlan.alarmPrefix) || $0.hasPrefix(FajrAlarmPlan.checkInPrefix)
                || $0.hasPrefix(AdhanNotice.prefix)
        }
        center.removePendingNotificationRequests(withIdentifiers: pending)

        for alarm in alarms {
            let content = UNMutableNotificationContent()
            content.title = words.fajrAlarmAlert(alarm)
            content.body = words.fajrAlarmBody
            content.sound = FajrAlarmSound.notificationSound
            content.interruptionLevel = .timeSensitive
            let id = FajrAlarmPlan.alarmPrefix + alarm.day.description
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger(alarm.fireDate)))
        }
        for checkIn in checkIns {
            let content = UNMutableNotificationContent()
            content.title = words.fajrCheckInTitle
            content.body = words.fajrCheckInBody
            content.sound = .default
            content.categoryIdentifier = checkInCategory
            content.userInfo = [prayerKey: Prayer.fajr.rawValue]
            try? await center.add(
                UNNotificationRequest(identifier: checkIn.identifier, content: content, trigger: trigger(checkIn.date)))
        }
        await add(adhans, words: words, to: center)
    }

    /// Called by `schedule` after the Fajr ones.
    private static func add(_ adhans: [AdhanNotice], words: Words, to center: UNUserNotificationCenter) async {
        for adhan in adhans {
            let content = UNMutableNotificationContent()
            content.sound = .default
            switch adhan.kind {
            case .adhan:
                // Just the adhan, with no button (Meshari, 2026-12-18).
                content.title = words.adhanTitle(adhan)
                content.body = words.adhanBody(adhan)
            case .reminder:
                content.title = words.reminderTitle(adhan)
                content.body = words.reminderBody
                content.categoryIdentifier = adhanCategory
                content.userInfo = [prayerKey: adhan.prayer.rawValue]
            }
            try? await center.add(
                UNNotificationRequest(identifier: adhan.identifier, content: content, trigger: trigger(adhan.date)))
        }
    }

    /// A one-off trigger at `date`, in Saudi time like every time in the app.
    private static func trigger(_ date: Date) -> UNCalendarNotificationTrigger {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = SharedStorage.timeZone
        var parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        parts.timeZone = SharedStorage.timeZone
        return UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
    }
}
