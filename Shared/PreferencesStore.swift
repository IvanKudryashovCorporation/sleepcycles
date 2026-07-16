import Foundation
import Combine
import SleepCore

/// Настройки пользователя: JSON в UserDefaults + хук для синхронизации на другое устройство.
/// Используется и на iPhone, и на часах.
@MainActor
final class PreferencesStore: ObservableObject {
    static let storageKey = "userPreferences"

    @Published var preferences: UserPreferences {
        didSet {
            save()
            onChange?(preferences)
        }
    }

    /// Вызывается при каждом изменении настроек — сюда вешается отправка через WCSession.
    var onChange: ((UserPreferences) -> Void)?

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.storageKey),
           let saved = try? JSONDecoder().decode(UserPreferences.self, from: data) {
            preferences = saved
        } else {
            preferences = UserPreferences()
        }
    }

    /// Применить настройки, пришедшие с другого устройства (без повторной отправки).
    func applyRemote(_ remote: UserPreferences) {
        guard remote != preferences else { return }
        let hook = onChange
        onChange = nil
        preferences = remote
        onChange = hook
    }

    private func save() {
        if let data = try? JSONEncoder().encode(preferences) {
            defaults.set(data, forKey: Self.storageKey)
        }
    }
}
