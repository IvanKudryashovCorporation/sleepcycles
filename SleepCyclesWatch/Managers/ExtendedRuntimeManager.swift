import Foundation
import WatchKit

/// Страховка будильника: запланированная smart-alarm-сессия (WKExtendedRuntimeSession).
/// Если ночную workout-сессию убила система, в назначенное время watchOS всё равно
/// поднимет приложение и даст 30 минут фоновой работы, чтобы разбудить пользователя.
final class ExtendedRuntimeManager: NSObject {

    private var session: WKExtendedRuntimeSession?

    /// Сессия стартовала в назначенное время — SleepSessionManager проверит,
    /// не пора ли звонить (основной таймер мог уже отработать).
    var onSessionStarted: (() -> Void)?

    func scheduleBackup(at date: Date) {
        cancel()
        let session = WKExtendedRuntimeSession()
        session.delegate = self
        session.start(at: date)
        self.session = session
    }

    /// Системная вибрация smart-alarm-сессии — повторяется, пока сессию не погасили.
    func notifyUser() {
        session?.notifyUser(hapticType: .notification) { _ in
            // Интервал повтора системной вибрации, секунды.
            return 2.0
        }
    }

    func cancel() {
        session?.invalidate()
        session = nil
    }
}

extension ExtendedRuntimeManager: WKExtendedRuntimeSessionDelegate {
    func extendedRuntimeSessionDidStart(_ extendedRuntimeSession: WKExtendedRuntimeSession) {
        onSessionStarted?()
    }

    func extendedRuntimeSessionWillExpire(_ extendedRuntimeSession: WKExtendedRuntimeSession) {}

    func extendedRuntimeSession(
        _ extendedRuntimeSession: WKExtendedRuntimeSession,
        didInvalidateWith reason: WKExtendedRuntimeSessionInvalidationReason,
        error: Error?
    ) {
        if extendedRuntimeSession === session {
            session = nil
        }
    }
}
