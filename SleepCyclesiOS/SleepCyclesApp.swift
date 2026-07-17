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
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let container = try! ModelContainer(for: SleepSessionRecord.self)
        self.container = container

        let preferencesStore = PreferencesStore()
        let healthKit = HealthKitManager()
        let connectivity = PhoneConnectivityManager(container: container, healthKit: healthKit)
        // Изменение настроек: сразу на часы + перепланировать напоминание об отбое.
        preferencesStore.onChange = { [weak connectivity] preferences in
            connectivity?.sendPreferences(preferences)
            NotificationManager.rescheduleBedtimeReminder(preferences: preferences)
        }

        _preferencesStore = StateObject(wrappedValue: preferencesStore)
        _healthKit = StateObject(wrappedValue: healthKit)
        _connectivity = StateObject(wrappedValue: connectivity)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(preferencesStore)
                .environmentObject(healthKit)
                .environmentObject(connectivity)
                .fullScreenCover(isPresented: .init(
                    get: { !hasSeenOnboarding },
                    set: { hasSeenOnboarding = !$0 }
                )) {
                    OnboardingView {
                        hasSeenOnboarding = true
                        Task {
                            await healthKit.requestAuthorization()
                            await NotificationManager.requestAuthorization()
                            NotificationManager.rescheduleBedtimeReminder(
                                preferences: preferencesStore.preferences
                            )
                        }
                    }
                }
                .onChange(of: scenePhase) { _, phase in
                    // Напоминание одноразовое — перепланируем при каждом возвращении в приложение.
                    if phase == .active, hasSeenOnboarding {
                        NotificationManager.rescheduleBedtimeReminder(
                            preferences: preferencesStore.preferences
                        )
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
        // Приложение для ночи: одна выверенная тёмная тема.
        .preferredColorScheme(.dark)
        .tint(.accentViolet)
    }
}
