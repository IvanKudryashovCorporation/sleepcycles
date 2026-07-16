import Foundation

/// Агрегированная статистика по набору ночей — для графиков и правил рекомендаций.
public struct SleepStatistics: Equatable, Sendable {
    public let sessionsCount: Int
    public let averageDuration: TimeInterval
    public let averageCycles: Double
    /// Средняя оценка 1–5 по ночам, где пользователь ответил на опрос.
    public let averageQuality: Double?
    /// Разброс времени отбоя в минутах (стандартное отклонение). `nil`, если ночей < 2.
    public let bedtimeStdDevMinutes: Double?

    /// - Returns: `nil`, если ночей нет.
    public static func compute(
        from sessions: [SleepSessionSummary],
        calendar: Calendar = .current
    ) -> SleepStatistics? {
        guard !sessions.isEmpty else { return nil }

        let durations = sessions.map(\.sleepDuration)
        let averageDuration = durations.reduce(0, +) / Double(durations.count)

        let cycles = sessions.map { Double($0.cyclesSlept) }
        let averageCycles = cycles.reduce(0, +) / Double(cycles.count)

        let ratings = sessions.compactMap(\.qualityRating).map(Double.init)
        let averageQuality = ratings.isEmpty ? nil : ratings.reduce(0, +) / Double(ratings.count)

        var stdDev: Double?
        if sessions.count >= 2 {
            let minutes = sessions.map { bedtimeMinutes(of: $0.bedTime, calendar: calendar) }
            let mean = minutes.reduce(0, +) / Double(minutes.count)
            let variance = minutes.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(minutes.count)
            stdDev = variance.squareRoot()
        }

        return SleepStatistics(
            sessionsCount: sessions.count,
            averageDuration: averageDuration,
            averageCycles: averageCycles,
            averageQuality: averageQuality,
            bedtimeStdDevMinutes: stdDev
        )
    }

    /// Время отбоя в минутах от 18:00 (0…1439). Точка отсчёта 18:00 убирает разрыв на полуночи:
    /// 23:30 → 330, 00:30 → 390 — иначе стандартное отклонение для «23:30 и 00:30» было бы огромным.
    static func bedtimeMinutes(of date: Date, calendar: Calendar = .current) -> Double {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        let minutesFromMidnight = Double((components.hour ?? 0) * 60 + (components.minute ?? 0))
        let shifted = minutesFromMidnight - 18 * 60
        return shifted < 0 ? shifted + 24 * 60 : shifted
    }

    public init(
        sessionsCount: Int,
        averageDuration: TimeInterval,
        averageCycles: Double,
        averageQuality: Double?,
        bedtimeStdDevMinutes: Double?
    ) {
        self.sessionsCount = sessionsCount
        self.averageDuration = averageDuration
        self.averageCycles = averageCycles
        self.averageQuality = averageQuality
        self.bedtimeStdDevMinutes = bedtimeStdDevMinutes
    }
}
