import Foundation
import WatchConnectivity
import SwiftData
import SleepCore

/// Связь с часами на стороне iPhone:
/// – отправляет настройки (`updateApplicationContext` — часы всегда видят последние);
/// – принимает старт ночи (ставит резервный будильник-уведомление);
/// – принимает итог ночи (сохраняет в SwiftData, пишет в Здоровье, снимает резерв).
final class PhoneConnectivityManager: NSObject, ObservableObject, WCSessionDelegate {

    private let container: ModelContainer
    private let healthKit: HealthKitManager

    /// Часы спарены и приложение на них установлено. Стартуем с true,
    /// чтобы карточка-подсказка не мигала до завершения активации WCSession.
    @Published var isWatchAvailable = true

    init(container: ModelContainer, healthKit: HealthKitManager) {
        self.container = container
        self.healthKit = healthKit
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    // MARK: - Отправка настроек на часы

    func sendPreferences(_ preferences: UserPreferences) {
        guard WCSession.default.activationState == .activated else { return }
        if let dictionary = try? WCCodec.dictionary(preferences, type: .preferences) {
            try? WCSession.default.updateApplicationContext(dictionary)
        }
    }

    // MARK: - Приём с часов

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        switch WCCodec.payloadType(of: userInfo) {
        case .nightStarted:
            guard let payload = WCCodec.decode(NightStartPayload.self, from: userInfo) else { return }
            if let target = payload.targetWake {
                NotificationManager.scheduleBackupAlarm(at: target.addingTimeInterval(5 * 60))
            }

        case .nightCancelled:
            NotificationManager.cancelBackupAlarm()

        case .nightResult:
            guard let payload = WCCodec.decode(NightResultPayload.self, from: userInfo) else { return }
            NotificationManager.cancelBackupAlarm()
            Task { @MainActor in
                self.store(payload.summary)
            }

        default:
            break
        }
    }

    @MainActor
    private func store(_ summary: SleepSessionSummary) {
        let context = container.mainContext
        let id = summary.id
        var descriptor = FetchDescriptor<SleepSessionRecord>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        let existing = (try? context.fetch(descriptor))?.first
        guard existing == nil else { return } // дубликат повторной доставки

        context.insert(SleepSessionRecord(summary: summary))
        try? context.save()

        Task {
            await healthKit.saveSleep(summary)
        }
    }

    // MARK: - Обязательные методы делегата

    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        updateWatchAvailability(session)
    }

    func sessionWatchStateDidChange(_ session: WCSession) {
        updateWatchAvailability(session)
    }

    private func updateWatchAvailability(_ session: WCSession) {
        let available = session.isPaired && session.isWatchAppInstalled
        DispatchQueue.main.async {
            self.isWatchAvailable = available
        }
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        // Пере-активация после смены пары часов.
        session.activate()
    }
}
