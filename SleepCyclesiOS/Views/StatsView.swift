import SwiftUI
import SwiftData
import Charts
import SleepCore

/// Статистика сна: длительность по ночам, качество, сводные показатели.
/// Каждая метрика — на своём графике (без двойных осей), один цвет на график.
struct StatsView: View {
    @Query(sort: \SleepSessionRecord.wakeTime, order: .reverse)
    private var sessions: [SleepSessionRecord]
    @Environment(\.modelContext) private var context

    @State private var periodDays = 7

    private var visibleSessions: [SleepSessionRecord] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -periodDays, to: .now) ?? .now
        return sessions.filter { $0.wakeTime >= cutoff }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Picker("Период", selection: $periodDays) {
                    Text("Неделя").tag(7)
                    Text("Месяц").tag(30)
                }
                .pickerStyle(.segmented)

                if visibleSessions.isEmpty {
                    ContentUnavailableView(
                        "Пока нет данных",
                        systemImage: "moon.zzz",
                        description: Text("Проведите первую ночь с часами — здесь появятся графики.")
                    )
                } else {
                    summaryTiles
                    durationChart
                    qualityChart
                }
            }
            .padding()
        }
        .navigationTitle("Статистика")
        #if DEBUG
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Демо-данные") { DebugSeeder.seed(context: context) }
            }
        }
        #endif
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
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Длительность сна по ночам

    private var durationChart: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Длительность сна, часы")
                .font(.headline)
            Chart(visibleSessions) { session in
                BarMark(
                    x: .value("Ночь", session.wakeTime, unit: .day),
                    y: .value("Часы", session.summary.sleepDuration / 3600)
                )
                .foregroundStyle(.indigo)
                .cornerRadius(4)
            }
            .chartYAxis {
                AxisMarks(values: [0, 3, 6, 9]) { _ in
                    AxisGridLine()
                    AxisValueLabel()
                }
            }
            .frame(height: 200)
        }
    }

    // MARK: - Оценка качества по ночам

    @ViewBuilder
    private var qualityChart: some View {
        let rated = visibleSessions.filter { $0.qualityRating != nil }
        if rated.count >= 2 {
            VStack(alignment: .leading, spacing: 8) {
                Text("Оценка сна, 1–5")
                    .font(.headline)
                Chart(rated) { session in
                    LineMark(
                        x: .value("Ночь", session.wakeTime, unit: .day),
                        y: .value("Оценка", session.qualityRating ?? 0)
                    )
                    .foregroundStyle(.teal)
                    .lineStyle(StrokeStyle(lineWidth: 2))
                    PointMark(
                        x: .value("Ночь", session.wakeTime, unit: .day),
                        y: .value("Оценка", session.qualityRating ?? 0)
                    )
                    .foregroundStyle(.teal)
                }
                .chartYScale(domain: 0...5)
                .frame(height: 160)
            }
        }
    }
}
