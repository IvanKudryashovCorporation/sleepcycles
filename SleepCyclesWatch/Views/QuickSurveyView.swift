import SwiftUI
import WatchKit

/// Быстрая оценка сна одним тапом. Полный опрос — на телефоне.
struct QuickSurveyView: View {
    @EnvironmentObject private var sessionManager: SleepSessionManager

    private static let ratingEmoji = ["😫", "😕", "😐", "🙂", "😌"]

    var body: some View {
        VStack(spacing: 12) {
            Text("Как спалось?")
                .font(.system(.headline, design: .rounded))

            HStack(spacing: 7) {
                ForEach(1...5, id: \.self) { value in
                    Button {
                        WKInterfaceDevice.current().play(.click)
                        sessionManager.submitSurvey(rating: value)
                    } label: {
                        Text(Self.ratingEmoji[value - 1])
                            .font(.system(size: 24))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Оценка \(value) из 5")
                }
            }

            Button("Пропустить") { sessionManager.submitSurvey(rating: nil) }
                .font(.footnote)
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
        }
    }
}
