import SwiftUI
import SleepCore

/// Экран будильника: вибрация уже идёт, две кнопки — «Встаю» и «+1 цикл».
struct AlarmView: View {
    @EnvironmentObject private var sessionManager: SleepSessionManager

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "alarm.fill")
                .font(.largeTitle)
                .foregroundStyle(.orange)
                .symbolEffect(.pulse)

            Text("Пора вставать!")
                .font(.headline)

            if let decision = sessionManager.alarmDecision, decision.cyclesSlept > 0 {
                Text("Вы проспали \(decision.cyclesSlept) циклов")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Button {
                sessionManager.wakeUp()
            } label: {
                Text("Встаю")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)

            Button("+1 цикл") { sessionManager.snoozeOneCycle() }
                .buttonStyle(.bordered)
                .font(.footnote)
        }
    }
}
