import SwiftUI
import SleepCore

/// Ночной экран: тусклый, пульсирующая луна, минимум света в глаза.
struct SleepingView: View {
    @EnvironmentObject private var sessionManager: SleepSessionManager
    @State private var pulsing = false

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "moon.zzz.fill")
                .font(.system(size: 30))
                .foregroundStyle(Color.accentViolet)
                .opacity(pulsing ? 1.0 : 0.45)
                .shadow(color: .accentViolet.opacity(pulsing ? 0.6 : 0.15), radius: 12)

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
                    .font(.system(.headline, design: .rounded))
                    .monospacedDigit()
            }

            HStack {
                Button("Отмена") { sessionManager.cancelNight() }
                    .tint(.red)
                Button("Встаю") { sessionManager.wakeUp() }
                    .tint(.accentViolet)
            }
            .font(.footnote)
            .buttonStyle(.bordered)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
                pulsing = true
            }
        }
    }
}
