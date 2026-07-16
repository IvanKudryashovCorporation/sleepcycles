import SwiftUI
import SwiftData
import SleepCore

/// Главный экран: цель на сегодня, опрос за прошедшую ночь, рекомендации.
struct HomeView: View {
    @EnvironmentObject private var preferencesStore: PreferencesStore
    @Query(sort: \SleepSessionRecord.wakeTime, order: .reverse)
    private var sessions: [SleepSessionRecord]

    @State private var showingAlarmSetup = false
    @State private var surveySession: SleepSessionRecord?

    private let engine = RuleBasedRecommendationEngine()

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                alarmCard
                if let pending = sessions.first, pending.needsSurvey {
                    surveyBanner(for: pending)
                }
                recommendationCards
                howToCard
            }
            .padding()
        }
        .navigationTitle("SleepCycles")
        .sheet(isPresented: $showingAlarmSetup) { AlarmSetupView() }
        .sheet(item: $surveySession) { session in MorningSurveyView(session: session) }
    }

    // MARK: - Карточка будильника

    private var alarmCard: some View {
        let preferences = preferencesStore.preferences
        return VStack(spacing: 8) {
            Text(preferences.useCycleCountMode ? "Проспать" : "Проснуться около")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if preferences.useCycleCountMode {
                Text("\(preferences.cycleCount) циклов")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                Text("≈ \(SleepFormat.hoursMinutes(Double(preferences.cycleCount) * preferences.cycleLength))")
                    .foregroundStyle(.secondary)
            } else {
                Text(String(format: "%02d:%02d", preferences.targetHour, preferences.targetMinute))
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text("будильник в конце ближайшего цикла сна")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Button("Изменить") { showingAlarmSetup = true }
                .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }

    // MARK: - Опрос за прошедшую ночь

    private func surveyBanner(for session: SleepSessionRecord) -> some View {
        Button {
            surveySession = session
        } label: {
            HStack {
                Image(systemName: "sun.max.fill")
                    .font(.title2)
                VStack(alignment: .leading) {
                    Text("Как вам спалось?")
                        .font(.headline)
                    Text("Пара вопросов о прошедшей ночи — это займёт 10 секунд")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
            }
            .padding()
            .background(.yellow.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Рекомендации

    @ViewBuilder
    private var recommendationCards: some View {
        let recommendations = engine.recommendations(
            history: sessions.map(\.summary),
            preferences: preferencesStore.preferences,
            now: .now,
            calendar: .current
        )
        ForEach(recommendations) { recommendation in
            VStack(alignment: .leading, spacing: 6) {
                Label(recommendation.title, systemImage: icon(for: recommendation.kind))
                    .font(.headline)
                Text(recommendation.message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private func icon(for kind: Recommendation.Kind) -> String {
        switch kind {
        case .sleepDebt: "moon.zzz.fill"
        case .consistency: "clock.fill"
        case .qualityCycles: "chart.line.uptrend.xyaxis"
        case .keepTracking: "applewatch"
        }
    }

    // MARK: - Подсказка

    private var howToCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Как начать ночь", systemImage: "applewatch.radiowaves.left.and.right")
                .font(.headline)
            Text("Наденьте часы и нажмите «Сплю» в приложении SleepCycles на Apple Watch, когда ляжете. Часы сами поймут, когда вы уснули, и разбудят в конце цикла.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}
