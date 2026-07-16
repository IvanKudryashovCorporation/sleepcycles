import SwiftUI
import SleepCore

/// Настройка будильника: режим, целевое время / число циклов, тонкие параметры.
struct AlarmSetupView: View {
    @EnvironmentObject private var preferencesStore: PreferencesStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Режим", selection: modeBinding) {
                        Text("Ко времени").tag(false)
                        Text("По циклам").tag(true)
                    }
                    .pickerStyle(.segmented)

                    if preferencesStore.preferences.useCycleCountMode {
                        Stepper(value: cycleCountBinding, in: UserPreferences.cycleCountRange) {
                            HStack {
                                Text("Циклов сна")
                                Spacer()
                                Text("\(preferencesStore.preferences.cycleCount)")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        LabeledContent(
                            "Длительность сна",
                            value: "≈ " + SleepFormat.hoursMinutes(
                                Double(preferencesStore.preferences.cycleCount)
                                    * preferencesStore.preferences.cycleLength
                            )
                        )
                    } else {
                        DatePicker(
                            "Проснуться около",
                            selection: targetTimeBinding,
                            displayedComponents: .hourAndMinute
                        )
                    }
                } footer: {
                    Text(preferencesStore.preferences.useCycleCountMode
                        ? "Будильник прозвонит ровно через выбранное число циклов после того, как вы уснёте."
                        : "Будильник прозвонит в конце цикла сна, ближайшего к выбранному времени — так просыпаться легче всего.")
                }

                Section("Тонкая настройка") {
                    Stepper(value: cycleLengthBinding, in: UserPreferences.cycleLengthRange, step: 5) {
                        HStack {
                            Text("Длина цикла")
                            Spacer()
                            Text("\(preferencesStore.preferences.cycleLengthMinutes) мин")
                                .foregroundStyle(.secondary)
                        }
                    }
                    Stepper(value: earlyWindowBinding, in: 15...60, step: 5) {
                        HStack {
                            Text("Можно раньше цели на")
                            Spacer()
                            Text("\(preferencesStore.preferences.earlyWindowMinutes) мин")
                                .foregroundStyle(.secondary)
                        }
                    }
                    Stepper(value: lateWindowBinding, in: 0...30, step: 5) {
                        HStack {
                            Text("Можно позже цели на")
                            Spacer()
                            Text("\(preferencesStore.preferences.lateWindowMinutes) мин")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Будильник")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
    }

    // MARK: - Биндинги в PreferencesStore

    private var modeBinding: Binding<Bool> {
        Binding(
            get: { preferencesStore.preferences.useCycleCountMode },
            set: { preferencesStore.preferences.useCycleCountMode = $0 }
        )
    }

    private var cycleCountBinding: Binding<Int> {
        Binding(
            get: { preferencesStore.preferences.cycleCount },
            set: { preferencesStore.preferences.cycleCount = $0 }
        )
    }

    private var cycleLengthBinding: Binding<Int> {
        Binding(
            get: { preferencesStore.preferences.cycleLengthMinutes },
            set: { preferencesStore.preferences.cycleLengthMinutes = $0 }
        )
    }

    private var earlyWindowBinding: Binding<Int> {
        Binding(
            get: { preferencesStore.preferences.earlyWindowMinutes },
            set: { preferencesStore.preferences.earlyWindowMinutes = $0 }
        )
    }

    private var lateWindowBinding: Binding<Int> {
        Binding(
            get: { preferencesStore.preferences.lateWindowMinutes },
            set: { preferencesStore.preferences.lateWindowMinutes = $0 }
        )
    }

    private var targetTimeBinding: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(
                    bySettingHour: preferencesStore.preferences.targetHour,
                    minute: preferencesStore.preferences.targetMinute,
                    second: 0,
                    of: .now
                ) ?? .now
            },
            set: { newValue in
                let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                preferencesStore.preferences.targetHour = components.hour ?? 7
                preferencesStore.preferences.targetMinute = components.minute ?? 30
            }
        )
    }
}
