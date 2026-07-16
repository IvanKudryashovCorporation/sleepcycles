import SwiftUI

@main
struct SleepCyclesWatchApp: App {
    @StateObject private var preferencesStore: PreferencesStore
    @StateObject private var connectivity: WatchConnectivityManager
    @StateObject private var sessionManager: SleepSessionManager

    init() {
        let preferencesStore = PreferencesStore()
        let connectivity = WatchConnectivityManager(preferencesStore: preferencesStore)
        // Правки настроек на часах тоже синхронизируются на телефон.
        preferencesStore.onChange = { [weak connectivity] in connectivity?.sendPreferences($0) }

        _preferencesStore = StateObject(wrappedValue: preferencesStore)
        _connectivity = StateObject(wrappedValue: connectivity)
        _sessionManager = StateObject(wrappedValue: SleepSessionManager(connectivity: connectivity))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(preferencesStore)
                .environmentObject(sessionManager)
        }
    }
}
