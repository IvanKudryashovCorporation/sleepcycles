import SwiftUI
import SleepCore

/// Стартовый экран часов: цель на ночь и большая «дышащая» кнопка «Сплю».
struct StartSleepView: View {
    @EnvironmentObject private var preferencesStore: PreferencesStore
    @EnvironmentObject private var sessionManager: SleepSessionManager
    @State private var showingSettings = false
    @State private var breathing = false

    var body: some View {
        VStack(spacing: 10) {
            if preferencesStore.preferences.useCycleCountMode {
                Text("Проспать")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("\(preferencesStore.preferences.cycleCount) циклов")
                    .font(.system(.title3, design: .rounded).bold())
            } else {
                Text("Подъём около")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(String(
                    format: "%02d:%02d",
                    preferencesStore.preferences.targetHour,
                    preferencesStore.preferences.targetMinute
                ))
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .monospacedDigit()
            }

            Button {
                let preferences = preferencesStore.preferences
                Task { await sessionManager.startNight(preferences: preferences) }
            } label: {
                VStack(spacing: 2) {
                    Image(systemName: "moon.zzz.fill")
                        .font(.system(size: 26))
                    Text("Сплю")
                        .font(.headline)
                }
                .foregroundStyle(.white)
                .frame(width: 96, height: 96)
                .background(LinearGradient.violet, in: Circle())
                .shadow(color: .accentViolet.opacity(0.5), radius: breathing ? 16 : 8)
            }
            .buttonStyle(.plain)
            .scaleEffect(breathing ? 1.05 : 1)
            .accessibilityLabel("Начать отслеживание сна")

            Button("Настроить") { showingSettings = true }
                .font(.footnote)
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                breathing = true
            }
        }
        .sheet(isPresented: $showingSettings) { WatchAlarmSettingsView() }
    }
}

/// Мини-настройка будильника прямо на часах.
struct WatchAlarmSettingsView: View {
    @EnvironmentObject private var preferencesStore: PreferencesStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Toggle("По циклам", isOn: Binding(
                    get: { preferencesStore.preferences.useCycleCountMode },
                    set: { preferencesStore.preferences.useCycleCountMode = $0 }
                ))
                .tint(.accentViolet)

                if preferencesStore.preferences.useCycleCountMode {
                    Stepper(value: Binding(
                        get: { preferencesStore.preferences.cycleCount },
                        set: { preferencesStore.preferences.cycleCount = $0 }
                    ), in: UserPreferences.cycleCountRange) {
                        Text("\(preferencesStore.preferences.cycleCount) циклов")
                    }
                } else {
                    HStack {
                        Picker("Час", selection: Binding(
                            get: { preferencesStore.preferences.targetHour },
                            set: { preferencesStore.preferences.targetHour = $0 }
                        )) {
                            ForEach(0..<24, id: \.self) { Text(String(format: "%02d", $0)) }
                        }
                        Picker("Мин", selection: Binding(
                            get: { preferencesStore.preferences.targetMinute },
                            set: { preferencesStore.preferences.targetMinute = $0 }
                        )) {
                            ForEach(Array(stride(from: 0, to: 60, by: 5)), id: \.self) {
                                Text(String(format: "%02d", $0))
                            }
                        }
                    }
                    .frame(height: 70)
                }

                Button("Готово") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .tint(.accentViolet)
            }
            .padding(.horizontal, 4)
        }
    }
}
