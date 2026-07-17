import SwiftUI
import SwiftData
import SleepCore

/// Главный экран: кольцо ночи, окно будильника, опрос за прошедшую ночь, рекомендации.
struct HomeView: View {
    @EnvironmentObject private var preferencesStore: PreferencesStore
    @EnvironmentObject private var connectivity: PhoneConnectivityManager
    @Query(sort: \SleepSessionRecord.wakeTime, order: .reverse)
    private var sessions: [SleepSessionRecord]

    @State private var showingAlarmSetup = false
    @State private var surveySession: SleepSessionRecord?

    private let engine = RuleBasedRecommendationEngine()

    var body: some View {
        ZStack {
            LinearGradient.nightSky.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    ringSection

                    if let pending = sessions.first, pending.needsSurvey {
                        surveyBanner(for: pending)
                    }
                    recommendationCards
                    watchCard
                }
                .padding()
            }
        }
        .navigationTitle("SleepCycles")
        .toolbarBackground(.hidden, for: .navigationBar)
        .sheet(isPresented: $showingAlarmSetup) { AlarmSetupView() }
        .sheet(item: $surveySession) { session in MorningSurveyView(session: session) }
    }

    // MARK: - Кольцо и кнопка будильника

    private var ringSection: some View {
        let preferences = preferencesStore.preferences
        return VStack(spacing: 14) {
            SleepRingView(preferences: preferences)
                .padding(.top, 12)

            if !preferences.useCycleCountMode {
                let target = preferences.nextTargetWake(after: .now)
                let windowStart = target.addingTimeInterval(-TimeInterval(preferences.earlyWindowMinutes * 60))
                let windowEnd = target.addingTimeInterval(TimeInterval(preferences.lateWindowMinutes * 60))
                Text("Прозвонит между \(SleepFormat.timeText(windowStart)) и \(SleepFormat.timeText(windowEnd)) — в конце цикла сна")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button("Изменить будильник") { showingAlarmSetup = true }
                .buttonStyle(PrimaryButtonStyle())
        }
    }

    // MARK: - Опрос за прошедшую ночь

    private func surveyBanner(for session: SleepSessionRecord) -> some View {
        Button {
            surveySession = session
        } label: {
            HStack(spacing: 12) {
                CircledIcon(systemName: "sun.max.fill", color: .moonYellow)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Как вам спалось?")
                        .font(.headline)
                    Text("Пара вопросов о прошедшей ночи — 10 секунд")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.bold())
                    .foregroundStyle(.tertiary)
            }
            .nightCard()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Ответить на утренний опрос о прошедшей ночи")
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
            HStack(alignment: .top, spacing: 12) {
                CircledIcon(
                    systemName: icon(for: recommendation.kind),
                    color: color(for: recommendation.kind)
                )
                VStack(alignment: .leading, spacing: 4) {
                    Text(recommendation.title)
                        .font(.headline)
                    Text(recommendation.message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .nightCard()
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

    private func color(for kind: Recommendation.Kind) -> Color {
        switch kind {
        case .sleepDebt: .moonYellow
        case .consistency: .accentViolet
        case .qualityCycles: .qualityTeal
        case .keepTracking: .white
        }
    }

    // MARK: - Часы

    @ViewBuilder
    private var watchCard: some View {
        if connectivity.isWatchAvailable {
            HStack(alignment: .top, spacing: 12) {
                CircledIcon(systemName: "applewatch.radiowaves.left.and.right", color: .successGreen)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Как начать ночь")
                        .font(.headline)
                    Text("Наденьте часы и нажмите «Сплю» в приложении SleepCycles на Apple Watch. Часы сами поймут, когда вы уснули, и разбудят в конце цикла.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .nightCard()
        } else {
            HStack(alignment: .top, spacing: 12) {
                CircledIcon(systemName: "applewatch.slash", color: .moonYellow)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Нужны Apple Watch")
                        .font(.headline)
                    Text("Трекинг сна и умный будильник работают на часах: сопрягите Apple Watch с этим iPhone и установите на них SleepCycles через приложение Watch.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .nightCard()
        }
    }
}
