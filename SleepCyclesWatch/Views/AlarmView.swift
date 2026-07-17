import SwiftUI
import SleepCore

/// Экран будильника: вибрация уже идёт, две крупные кнопки — «Встаю» и «+1 цикл».
struct AlarmView: View {
    @EnvironmentObject private var sessionManager: SleepSessionManager

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "alarm.fill")
                .font(.system(size: 34))
                .foregroundStyle(Color.moonYellow)
                .shadow(color: .moonYellow.opacity(0.6), radius: 14)
                .symbolEffect(.pulse)

            Text("Пора вставать!")
                .font(.system(.headline, design: .rounded))

            if let decision = sessionManager.alarmDecision, decision.cyclesSlept > 0 {
                Text("Вы проспали \(decision.cyclesSlept) циклов")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Button {
                sessionManager.wakeUp()
            } label: {
                Text("Встаю")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
            .tint(.successGreen)
            .foregroundStyle(.black)

            Button("+1 цикл") { sessionManager.snoozeOneCycle() }
                .buttonStyle(.bordered)
                .tint(.accentViolet)
                .font(.footnote)
        }
    }
}
