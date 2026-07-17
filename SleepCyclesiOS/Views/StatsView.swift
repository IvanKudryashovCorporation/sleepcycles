import SwiftUI
import SwiftData
import Charts
import SleepCore

/// Статистика сна: сводные плитки, график длительности, график качества, список ночей.
/// Каждая метрика — на своём графике (без двойных осей), один цвет на график.
struct StatsView: View {
    @Query(sort: \SleepSessionRecord.wakeTime, order: .reverse)
    private var sessions: [SleepSessionRecord]
    @Environment(\.modelContext) private var context

    @State private var periodDays = 7
    @State private var detailSession: SleepSessionRecord?

    private var visibleSessions: [SleepSessionRecord] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -periodDays, to: .now) ?? .now
        return sessions.filter { $0.wakeTime >= cutoff }
    }

    var body: some View {
        ZStack {
            LinearGradient.nightSky.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Picker("Период", selection: $periodDays) {
                        Text("Неделя").tag(7)
                        Text("Месяц").tag(30)
                    }
                    .pickerStyle(.segmented)

                    if visibleSessions.isEmpty {
                        emptyState
                    } else {
                        summaryTiles
                        durationChart
                        qualityChart
                        nightsList
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Статистика")
        .toolbarBackground(.hidden, for: .navigationBar)
        .sheet(item: $detailSession) { session in NightDetailView(session: session) }
        #if DEBUG
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Демо-данные") { DebugSeeder.seed(context: context) }
            }
        }
        #endif
    }

    // MARK: - Пустое состояние

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 56))
                .foregroundStyle(Color.accentViolet)
                .shadow(color: .accentViolet.opacity(0.55), radius: 22)
            Text("Пока нет данных")
                .font(.title3.bold())
            Text("Проведите первую ночь с часами —\nздесь появятся графики и рекомендации.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    // MARK: - Сводные плитки

    @ViewBuilder
    private var summaryTiles: some View {
        if let stats = SleepStatistics.compute(from: visibleSessions.map(\.summary)) {
            HStack(spacing: 12) {
                tile(title: "Средний сон", value: SleepFormat.hoursMinutes(stats.averageDuration))
                tile(title: "Циклов за ночь", value: String(format: "%.1f", stats.averageCycles))
                if let quality = stats.averageQuality {
                    tile(title: "Оценка сна", value: SleepFormat.ratingText(quality) + " / 5")
                }
            }
        }
    }

    private func tile(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.bold())
                .monospacedDigit()
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color.cardFill, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Длительность сна по ночам

    private var averageHours: Double? {
        guard !visibleSessions.isEmpty else { return nil }
        let total = visibleSessions.map { $0.summary.sleepDuration / 3600 }.reduce(0, +)
        return total / Double(visibleSessions.count)
    }

    private var durationChart: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Длительность сна, часы")
                .font(.headline)
            Chart {
                ForEach(visibleSessions) { session in
                    BarMark(
                        x: .value("Ночь", session.wakeTime, unit: .day),
                        y: .value("Часы", session.summary.sleepDuration / 3600)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.accentViolet, .accentViolet.opacity(0.35)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .cornerRadius(5)
                    .opacity(Calendar.current.isDateInToday(session.wakeTime) ? 1 : 0.72)
                }
                if let averageHours {
                    RuleMark(y: .value("Среднее", averageHours))
                        .foregroundStyle(.white.opacity(0.4))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        .annotation(position: .top, alignment: .trailing) {
                            Text("среднее")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                }
            }
            .chartYAxis {
                AxisMarks(values: [0, 3, 6, 9]) { _ in
                    AxisGridLine().foregroundStyle(.white.opacity(0.08))
                    AxisValueLabel().foregroundStyle(.secondary)
                }
            }
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel().foregroundStyle(.secondary)
                }
            }
            .frame(height: 190)
            .accessibilityLabel("График длительности сна по ночам")
        }
        .nightCard()
    }

    // MARK: - Оценка качества по ночам

    @ViewBuilder
    private var qualityChart: some View {
        let rated = visibleSessions.filter { $0.qualityRating != nil }
        if rated.count >= 2 {
            VStack(alignment: .leading, spacing: 10) {
                Text("Оценка сна, 1–5")
                    .font(.headline)
                Chart {
                    ForEach(rated) { session in
                        AreaMark(
                            x: .value("Ночь", session.wakeTime, unit: .day),
                            y: .value("Оценка", session.qualityRating ?? 0)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.qualityTeal.opacity(0.35), .clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .interpolationMethod(.catmullRom)

                        LineMark(
                            x: .value("Ночь", session.wakeTime, unit: .day),
                            y: .value("Оценка", session.qualityRating ?? 0)
                        )
                        .foregroundStyle(Color.qualityTeal)
                        .lineStyle(StrokeStyle(lineWidth: 2))
                        .interpolationMethod(.catmullRom)

                        PointMark(
                            x: .value("Ночь", session.wakeTime, unit: .day),
                            y: .value("Оценка", session.qualityRating ?? 0)
                        )
                        .foregroundStyle(Color.qualityTeal)
                    }
                }
                .chartYScale(domain: 0...5)
                .chartYAxis {
                    AxisMarks(values: [1, 3, 5]) { _ in
                        AxisGridLine().foregroundStyle(.white.opacity(0.08))
                        AxisValueLabel().foregroundStyle(.secondary)
                    }
                }
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel().foregroundStyle(.secondary)
                    }
                }
                .frame(height: 150)
                .accessibilityLabel("График оценок сна по ночам")
            }
            .nightCard()
        }
    }

    // MARK: - Список ночей

    private var nightsList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ночи")
                .font(.headline)
            ForEach(visibleSessions) { session in
                Button {
                    detailSession = session
                } label: {
                    HStack(spacing: 12) {
                        CircledIcon(systemName: "moon.zzz.fill")
                        VStack(alignment: .leading, spacing: 2) {
                            Text(session.wakeTime.formatted(.dateTime.weekday(.wide).day().month()))
                                .font(.subheadline.weight(.semibold))
                            Text("\(SleepFormat.hoursMinutes(session.summary.sleepDuration)) · \(session.cyclesSlept) циклов")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if let rating = session.qualityRating {
                            Text(MorningSurveyView.ratingEmoji[max(0, min(4, rating - 1))])
                        }
                        Image(systemName: "chevron.right")
                            .font(.caption.bold())
                            .foregroundStyle(.tertiary)
                    }
                    .nightCard()
                }
                .buttonStyle(.plain)
            }
        }
    }
}
