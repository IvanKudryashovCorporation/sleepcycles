import SwiftUI
import SleepCore

/// Ночной экран: тусклый, минимум информации, кнопки «Встаю»/«Отмена».
struct SleepingView: View {
    @EnvironmentObject private var sessionManager: SleepSessionManager

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "moon.zzz.fill")
                .font(.title2)
                .foregroundStyle(.indigo)

            if let onset = sessionManager.sleepOnset {
                Text("Уснули в \(SleepFormat.timeText(onset))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Text("Засыпайте…")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if let decision = sessionManager.alarmDecision {
                Text("Будильник ~\(SleepFormat.timeText(decision.fireDate))")
                    .font(.headline)
                    .monospacedDigit()
            }

            HStack {
                Button("Отмена") { sessionManager.cancelNight() }
                    .tint(.red)
                Button("Встаю") { sessionManager.wakeUp() }
            }
            .font(.footnote)
            .buttonStyle(.bordered)
        }
    }
}
