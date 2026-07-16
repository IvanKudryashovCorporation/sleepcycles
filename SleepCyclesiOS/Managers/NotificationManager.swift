import Foundation
import UserNotifications

/// Резервный будильник на iPhone: локальное уведомление на случай, если часы
/// разрядились/сняты или сессию на часах убила система.
enum NotificationManager {

    private static let backupIdentifier = "backup-alarm"

    static func requestAuthorization() async {
        _ = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound])
    }

    static func scheduleBackupAlarm(at date: Date) {
        cancelBackupAlarm()

        let content = UNMutableNotificationContent()
        content.title = "Пора вставать"
        content.body = "Резервный будильник SleepCycles. Если часы уже разбудили вас — просто смахните."
        content.sound = .default
        // Требует entitlement time-sensitive (включён в project.yml); без него
        // уведомление просто придёт с обычным приоритетом.
        content.interruptionLevel = .timeSensitive

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: date
        )
        let request = UNNotificationRequest(
            identifier: backupIdentifier,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        )
        UNUserNotificationCenter.current().add(request)
    }

    static func cancelBackupAlarm() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [backupIdentifier])
    }
}
