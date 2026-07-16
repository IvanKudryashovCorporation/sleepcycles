import Foundation
import WatchConnectivity
import SleepCore

/// Связь с iPhone на стороне часов: приём настроек, отправка событий ночи.
final class WatchConnectivityManager: NSObject, ObservableObject, WCSessionDelegate {

    private let preferencesStore: PreferencesStore

    init(preferencesStore: PreferencesStore) {
        self.preferencesStore = preferencesStore
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    // MARK: - Отправка на телефон

    func sendPreferences(_ preferences: UserPreferences) {
        guard WCSession.default.activationState == .activated else { return }
        if let dictionary = try? WCCodec.dictionary(preferences, type: .preferences) {
            try? WCSession.default.updateApplicationContext(dictionary)
        }
    }

    func sendNightStarted(targetWake: Date?) {
        transfer(NightStartPayload(targetWake: targetWake), type: .nightStarted)
    }

    func sendNightCancelled() {
        transfer(NightStartPayload(targetWake: nil), type: .nightCancelled)
    }

    func sendNightResult(_ summary: SleepSessionSummary) {
        transfer(NightResultPayload(summary: summary), type: .nightResult)
    }

    /// transferUserInfo — надёжная очередь: доставит, когда телефон окажется рядом.
    private func transfer<T: Encodable>(_ payload: T, type: WCPayloadType) {
        if let dictionary = try? WCCodec.dictionary(payload, type: type) {
            WCSession.default.transferUserInfo(dictionary)
        }
    }

    // MARK: - Приём с телефона

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard WCCodec.payloadType(of: applicationContext) == .preferences,
              let preferences = WCCodec.decode(UserPreferences.self, from: applicationContext)
        else { return }
        Task { @MainActor in
            self.preferencesStore.applyRemote(preferences)
        }
    }

    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        // Контекст, отправленный телефоном до активации, доступен сразу после неё.
        let context = session.receivedApplicationContext
        if !context.isEmpty {
            self.session(session, didReceiveApplicationContext: context)
        }
    }
}
