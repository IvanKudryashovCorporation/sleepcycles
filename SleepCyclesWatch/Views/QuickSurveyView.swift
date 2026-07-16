import SwiftUI

/// Быстрая оценка сна одним тапом. Полный опрос — на телефоне.
struct QuickSurveyView: View {
    @EnvironmentObject private var sessionManager: SleepSessionManager

    private static let ratingEmoji = ["😫", "😕", "😐", "🙂", "😌"]

    var body: some View {
        VStack(spacing: 12) {
            Text("Как спалось?")
                .font(.headline)

            HStack(spacing: 6) {
                ForEach(1...5, id: \.self) { value in
                    Button {
                        sessionManager.submitSurvey(rating: value)
                    } label: {
                        Text(Self.ratingEmoji[value - 1])
                            .font(.title3)
                    }
                    .buttonStyle(.plain)
                }
            }

            Button("Пропустить") { sessionManager.submitSurvey(rating: nil) }
                .font(.footnote)
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
        }
    }
}
