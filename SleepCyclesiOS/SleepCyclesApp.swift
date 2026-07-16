import SwiftUI
import SwiftData
import SleepCore

@main
struct SleepCyclesApp: App {
    private let container: ModelContainer
    @StateObject private var preferencesStore: PreferencesStore
    @StateObject private var healthKit: HealthKitManager
    @StateObject private var connectivity: PhoneConnectivityManager
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

    init() {
        let container = try! ModelContainer(for: SleepSessionRecord.self)
        self.container = container

        let preferencesStore = PreferencesStore()
        let healthKit = HealthKitManager()
        let connectivity = PhoneConnectivityManager(container: container, healthKit: healthKit)
        // Любое изменение настроек сразу улетает на часы.
        preferencesStore.onChange = { [weak connectivity] in connectivity?.sendPreferences($0) }

        _preferencesStore = StateObject(wrappedValue: preferencesStore)
        _healthKit = StateObject(wrappedValue: healthKit)
        _connectivity = StateObject(wrappedValue: connectivity)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(preferencesStore)
                .environmentObject(healthKit)
                .fullScreenCover(isPresented: .init(
                    get: { !hasSeenOnboarding },
                    set: { hasSeenOnboarding = !$0 }
                )) {
                    OnboardingView {
                        hasSeenOnboarding = true
                        Task {
                            await healthKit.requestAuthorization()
                            await NotificationManager.requestAuthorization()
                        }
                    }
                }
        }
        .modelContainer(container)
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { HomeView() }
                .tabItem { Label("Сон", systemImage: "bed.double.fill") }

            NavigationStack { StatsView() }
                .tabItem { Label("Статистика", systemImage: "chart.bar.fill") }
        }
    }
}
