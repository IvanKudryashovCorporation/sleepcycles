import Foundation

/// Движок рекомендаций. Протокол позволяет позже подменить правила на AI (LLM)
/// без изменения UI: экраны работают только со списком `Recommendation`.
public protocol RecommendationEngine: Sendable {
    func recommendations(
        history: [SleepSessionSummary],
        preferences: UserPreferences,
        now: Date,
        calendar: Calendar
    ) -> [Recommendation]
}

/// MVP-движок: детерминированные правила по статистике за последние 7 дней.
public struct RuleBasedRecommendationEngine: RecommendationEngine {

    /// Сколько последних дней истории учитываем.
    public var historyWindowDays: Int
    /// Порог недосыпа: средняя длительность ниже — советуем спать больше.
    public var sleepDebtThreshold: TimeInterval
    /// Порог нерегулярности отбоя, минуты.
    public var consistencyThresholdMinutes: Double
    /// Минимальная разница средних оценок, чтобы советовать число циклов.
    public var qualityGapThreshold: Double

    public init(
        historyWindowDays: Int = 7,
        sleepDebtThreshold: TimeInterval = 7 * 3600,
        consistencyThresholdMinutes: Double = 60,
        qualityGapThreshold: Double = 0.7
    ) {
        self.historyWindowDays = historyWindowDays
        self.sleepDebtThreshold = sleepDebtThreshold
        self.consistencyThresholdMinutes = consistencyThresholdMinutes
        self.qualityGapThreshold = qualityGapThreshold
    }

    public func recommendations(
        history: [SleepSessionSummary],
        preferences: UserPreferences,
        now: Date,
        calendar: Calendar = .current
    ) -> [Recommendation] {
        let windowStart = now.addingTimeInterval(-Double(historyWindowDays) * 24 * 3600)
        let recent = history.filter { $0.wakeTime >= windowStart && $0.wakeTime <= now }

        guard recent.count >= 3, let stats = SleepStatistics.compute(from: recent, calendar: calendar) else {
            return [Recommendation(
                kind: .keepTracking,
                title: "Продолжайте отслеживать сон",
                message: "После трёх ночей с часами появятся персональные рекомендации."
            )]
        }

        var result: [Recommendation] = []

        if let debt = sleepDebtRecommendation(stats: stats, preferences: preferences, now: now, calendar: calendar) {
            result.append(debt)
        }
        if let cycles = qualityCyclesRecommendation(sessions: recent) {
            result.append(cycles)
        }
        if let consistency = consistencyRecommendation(stats: stats) {
            result.append(consistency)
        }
        return result
    }

    // MARK: - Правило 1: недосып

    private func sleepDebtRecommendation(
        stats: SleepStatistics,
        preferences: UserPreferences,
        now: Date,
        calendar: Calendar
    ) -> Recommendation? {
        guard stats.averageDuration < sleepDebtThreshold else { return nil }

        // Сколько циклов нужно, чтобы перекрыть порог недосыпа.
        let cyclesNeeded = max(
            5,
            Int((sleepDebtThreshold / preferences.cycleLength).rounded(.up))
        )
        let targetWake = preferences.nextTargetWake(after: now, calendar: calendar)
        let bedtime = CycleCalculator.recommendedBedtime(
            targetWake: targetWake,
            cycles: cyclesNeeded,
            cycleLength: preferences.cycleLength,
            fallAsleepAllowance: TimeInterval(preferences.fallAsleepAllowanceMinutes * 60)
        )

        let avgText = SleepFormat.hoursMinutes(stats.averageDuration)
        let needText = SleepFormat.hoursMinutes(Double(cyclesNeeded) * preferences.cycleLength)
        return Recommendation(
            kind: .sleepDebt,
            title: "Вы недосыпаете",
            message: "Средний сон за неделю — \(avgText). Сегодня стоит проспать "
                + "\(cyclesNeeded) циклов (\(needText)): чтобы проснуться в "
                + "\(SleepFormat.timeText(targetWake, calendar: calendar)), лягте до "
                + "\(SleepFormat.timeText(bedtime, calendar: calendar))."
        )
    }

    // MARK: - Правило 2: качество и число циклов

    /// Сравниваем оценки ночей с ≥5 циклами и с <5: если «длинные» ночи стабильно
    /// оцениваются лучше — советуем целиться в это число циклов (и наоборот).
    private func qualityCyclesRecommendation(sessions: [SleepSessionSummary]) -> Recommendation? {
        let rated = sessions.filter { $0.qualityRating != nil }
        let long = rated.filter { $0.cyclesSlept >= 5 }
        let short = rated.filter { $0.cyclesSlept < 5 }
        guard long.count >= 2, short.count >= 2 else { return nil }

        let longAvg = Double(long.compactMap(\.qualityRating).reduce(0, +)) / Double(long.count)
        let shortAvg = Double(short.compactMap(\.qualityRating).reduce(0, +)) / Double(short.count)

        if longAvg - shortAvg >= qualityGapThreshold {
            return Recommendation(
                kind: .qualityCycles,
                title: "Вам лучше спится подольше",
                message: "В ночи с 5 и более циклами вы оцениваете сон заметно выше "
                    + "(\(SleepFormat.ratingText(longAvg)) против \(SleepFormat.ratingText(shortAvg))). "
                    + "Планируйте минимум 5 циклов."
            )
        }
        if shortAvg - longAvg >= qualityGapThreshold {
            return Recommendation(
                kind: .qualityCycles,
                title: "Дольше — не значит лучше",
                message: "Ночи с 4 циклами и меньше вы оцениваете выше "
                    + "(\(SleepFormat.ratingText(shortAvg)) против \(SleepFormat.ratingText(longAvg))). "
                    + "Возможно, вам важнее регулярность, чем длительность."
            )
        }
        return nil
    }

    // MARK: - Правило 3: регулярность отбоя

    private func consistencyRecommendation(stats: SleepStatistics) -> Recommendation? {
        guard let stdDev = stats.bedtimeStdDevMinutes, stdDev > consistencyThresholdMinutes else {
            return nil
        }
        return Recommendation(
            kind: .consistency,
            title: "Ложитесь в одно и то же время",
            message: "Время отбоя за неделю гуляет в среднем на \(Int(stdDev.rounded())) минут. "
                + "Стабильный отбой — самый простой способ засыпать быстрее и вставать легче."
        )
    }

}

/// Форматирование длительностей и времени для текстов рекомендаций и UI.
public enum SleepFormat {
    /// «7 ч 30 мин» / «8 ч».
    public static func hoursMinutes(_ interval: TimeInterval) -> String {
        let totalMinutes = Int((interval / 60).rounded())
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        return minutes == 0 ? "\(hours) ч" : "\(hours) ч \(minutes) мин"
    }

    /// «07:30».
    public static func timeText(_ date: Date, calendar: Calendar = .current) -> String {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", components.hour ?? 0, components.minute ?? 0)
    }

    /// «4.5» — средняя оценка.
    public static func ratingText(_ value: Double) -> String {
        String(format: "%.1f", value)
    }
}
