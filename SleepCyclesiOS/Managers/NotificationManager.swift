import Foundation
import UserNotifications
import SleepCore

/// Локальные уведомления iPhone: резервный будильник и напоминание об отбое.
enum NotificationManager {

    private static let backupIdentifier = "backup-alarm"
    private static let bedtimeIdentifier = "bedtime-reminder"

    static func requestAuthorization() async {
        _ = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound])
    }

    // MARK: - Резервный будильник (если часы разрядились/сняты)

    static func scheduleBackupAlarm(at date: Date) {
        cancelBackupAlarm()

        let content = UNMutableNotificationContent()
        content.title = "Пора вставать"
        content.body = "Резервный будильник SleepCycles. Если часы уже разбудили вас — просто смахните."
        content.sound = .default
        // Требует entitlement time-sensitive (см. project.yml); без него
        // уведомление просто придёт с обычным приоритетом.
        content.interruptionLevel = .timeSensitive

        add(identifier: backupIdentifier, content: content, at: date)
    }

    static func cancelBackupAlarm() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [backupIdentifier])
    }

    // MARK: - Напоминание об отбое

    /// Ставит напоминание за 30 минут до рекомендованного отбоя перед ближайшей целью.
    /// Вызывается при каждом изменении настроек и при выходе приложения на передний план —
    /// уведомление одноразовое, «ежедневность» обеспечивается перепланированием.
    static func rescheduleBedtimeReminder(preferences: UserPreferences) {
        cancelBedtimeReminder()
        guard preferences.bedtimeReminderEnabled, !preferences.useCycleCountMode else { return }

        let now = Date.now
        let targetWake = preferences.nextTargetWake(after: now)
        let bedtime = preferences.recommendedBedtime(now: now)
        let reminderDate = bedtime.addingTimeInterval(-30 * 60)
        // Отбой уже близко или прошёл — не спамим; перепланируемся на следующий цикл суток.
        guard reminderDate > now else { return }

        let content = UNMutableNotificationContent()
        content.title = "Скоро отбой"
        content.body = "Чтобы проспать \(preferences.cycleCount) циклов и встать в "
            + "\(SleepFormat.timeText(targetWake)), ложитесь к \(SleepFormat.timeText(bedtime))."
        content.sound = .default

        add(identifier: bedtimeIdentifier, content: content, at: reminderDate)
    }

    static func cancelBedtimeReminder() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [bedtimeIdentifier])
    }

    // MARK: - Общее

    private static func add(identifier: String, content: UNMutableNotificationContent, at date: Date) {
        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: date
        )
        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        )
        UNUserNotificationCenter.current().add(request)
    }
}
