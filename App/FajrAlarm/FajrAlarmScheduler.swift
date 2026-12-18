import FalahCore
import Foundation
import SwiftUI
import UserNotifications

#if canImport(AlarmKit)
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
    /// Makes what is scheduled match `plan`: cancels what isn't in it and adds what is missing.
    func apply(_ plan: FajrAlarmPlan, words: Words) async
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
    func apply(_ plan: FajrAlarmPlan, words: Words) async {}
}

#if canImport(AlarmKit)
    /// Real alarms: full screen, through silent mode and Focus, with Stop and a nine-minute Snooze.
    @available(iOS 26.1, *)
    struct AlarmKitFajrScheduler: FajrAlarmScheduling {
        static let snoozeSeconds: TimeInterval = 9 * 60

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

        func apply(_ plan: FajrAlarmPlan, words: Words) async {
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
            await FajrNotifications.schedule(alarms: [], checkIns: plan.checkIns, words: words)
        }

        private func configuration(_ alarm: FajrAlarm, words: Words)
            -> AlarmManager.AlarmConfiguration<FajrAlarmMetadata>
        {
            let snooze = AlarmButton(
                text: LocalizedStringResource(stringLiteral: words.snooze), textColor: Theme.palm,
                systemImageName: "zzz")
            let alert = AlarmPresentation.Alert(
                title: LocalizedStringResource(stringLiteral: words.fajrAlarmAlert(alarm)),
                secondaryButton: snooze, secondaryButtonBehavior: .countdown)
            let countdown = AlarmPresentation.Countdown(
                title: LocalizedStringResource(stringLiteral: words.fajrAlarmTitle))
            let attributes = AlarmAttributes<FajrAlarmMetadata>(
                presentation: AlarmPresentation(alert: alert, countdown: countdown),
                metadata: FajrAlarmMetadata(), tintColor: Theme.palm)
            return AlarmManager.AlarmConfiguration(
                countdownDuration: Alarm.CountdownDuration(preAlert: nil, postAlert: Self.snoozeSeconds),
                schedule: .fixed(alarm.fireDate), attributes: attributes)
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

    func apply(_ plan: FajrAlarmPlan, words: Words) async {
        await FajrNotifications.schedule(alarms: plan.alarms, checkIns: plan.checkIns, words: words)
    }
}

/// The Fajr notifications: the fallback alarm and the «صلّيت الفجر؟» follow-up with its «صلّيت» action.
enum FajrNotifications {
    static let checkInCategory = "FAJR_CHECK_IN"
    static let prayedAction = "FAJR_PRAYED"

    /// Adds the follow-up's «صلّيت» button. Called at launch, before any notification arrives.
    static func registerCategory(words: Words) {
        let prayed = UNNotificationAction(identifier: prayedAction, title: words.prayedAction, options: [])
        let category = UNNotificationCategory(
            identifier: checkInCategory, actions: [prayed], intentIdentifiers: [], options: [])
        UNUserNotificationCenter.current().setNotificationCategories([category])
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

    /// Replaces every pending Fajr notification with `alarms` and `checkIns`.
    static func schedule(alarms: [FajrAlarm], checkIns: [FajrCheckIn], words: Words) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests().map(\.identifier).filter {
            $0.hasPrefix(FajrAlarmPlan.alarmPrefix) || $0.hasPrefix(FajrAlarmPlan.checkInPrefix)
        }
        center.removePendingNotificationRequests(withIdentifiers: pending)

        for alarm in alarms {
            let content = UNMutableNotificationContent()
            content.title = words.fajrAlarmAlert(alarm)
            content.body = words.fajrAlarmBody
            content.sound = .default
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
            try? await center.add(
                UNNotificationRequest(identifier: checkIn.identifier, content: content, trigger: trigger(checkIn.date)))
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
