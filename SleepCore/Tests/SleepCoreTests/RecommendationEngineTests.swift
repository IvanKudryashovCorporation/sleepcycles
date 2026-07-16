import XCTest
@testable import SleepCore

final class RecommendationEngineTests: XCTestCase {

    private let engine = RuleBasedRecommendationEngine()
    private let preferences = UserPreferences()
    /// «Сейчас» — утро 15 марта 2026; история строится в пределах последних 7 дней.
    private let now = date(day: 15, hour: 9)

    /// Ночь, закончившаяся `daysAgo` дней назад относительно `now`.
    private func night(
        daysAgo: Int,
        durationHours: Double,
        cycles: Int,
        rating: Int? = nil,
        bedHour: Int = 23,
        bedMinute: Int = 0
    ) -> SleepSessionSummary {
        let wake = now.addingTimeInterval(-Double(daysAgo) * 24 * 3600 - 3600)
        let onset = wake.addingTimeInterval(-durationHours * 3600)
        // bedTime влияет только на правило регулярности — часы/минуты задаём явно.
        var components = utc.dateComponents([.year, .month, .day], from: onset)
        components.hour = bedHour
        components.minute = bedMinute
        components.timeZone = TimeZone(identifier: "UTC")
        let bed = utc.date(from: components)!
        return SleepSessionSummary(
            bedTime: bed,
            sleepOnset: onset,
            wakeTime: wake,
            cyclesSlept: cycles,
            qualityRating: rating
        )
    }

    private func kinds(_ history: [SleepSessionSummary]) -> [Recommendation.Kind] {
        engine.recommendations(history: history, preferences: preferences, now: now, calendar: utc)
            .map(\.kind)
    }

    func testKeepTrackingWhenLittleData() {
        let history = [
            night(daysAgo: 1, durationHours: 7, cycles: 5),
            night(daysAgo: 2, durationHours: 7, cycles: 5),
        ]
        XCTAssertEqual(kinds(history), [.keepTracking])
    }

    func testOldSessionsOutsideWindowAreIgnored() {
        let history = [
            night(daysAgo: 10, durationHours: 8, cycles: 5),
            night(daysAgo: 11, durationHours: 8, cycles: 5),
            night(daysAgo: 12, durationHours: 8, cycles: 5),
        ]
        XCTAssertEqual(kinds(history), [.keepTracking])
    }

    func testSleepDebtRule() {
        let history = (1...5).map { night(daysAgo: $0, durationHours: 6, cycles: 4) }
        let recommendations = engine.recommendations(
            history: history, preferences: preferences, now: now, calendar: utc
        )

        let debt = recommendations.first { $0.kind == .sleepDebt }
        XCTAssertNotNil(debt)
        XCTAssertTrue(debt?.message.contains("лягте до") == true)
        XCTAssertTrue(debt?.message.contains("5 циклов") == true)
    }

    func testNoSleepDebtWhenSleepingEnough() {
        let history = (1...5).map { night(daysAgo: $0, durationHours: 8, cycles: 5) }
        XCTAssertFalse(kinds(history).contains(.sleepDebt))
    }

    func testConsistencyRule() {
        // Отбои: 21:00, 23:30, 01:00, 22:00, 00:30 — разброс явно больше часа.
        let history = [
            night(daysAgo: 1, durationHours: 8, cycles: 5, bedHour: 21, bedMinute: 0),
            night(daysAgo: 2, durationHours: 8, cycles: 5, bedHour: 23, bedMinute: 30),
            night(daysAgo: 3, durationHours: 8, cycles: 5, bedHour: 1, bedMinute: 0),
            night(daysAgo: 4, durationHours: 8, cycles: 5, bedHour: 22, bedMinute: 0),
            night(daysAgo: 5, durationHours: 8, cycles: 5, bedHour: 0, bedMinute: 30),
        ]
        XCTAssertTrue(kinds(history).contains(.consistency))
    }

    func testNoConsistencyRuleWhenStable() {
        let history = (1...5).map {
            night(daysAgo: $0, durationHours: 8, cycles: 5, bedHour: 23, bedMinute: 0)
        }
        XCTAssertFalse(kinds(history).contains(.consistency))
    }

    /// Длинные ночи (≥5 циклов) стабильно оцениваются лучше коротких → совет «минимум 5 циклов».
    func testQualityCyclesRulePrefersLongNights() {
        let history = [
            night(daysAgo: 1, durationHours: 7.5, cycles: 5, rating: 5),
            night(daysAgo: 2, durationHours: 7.5, cycles: 5, rating: 4),
            night(daysAgo: 3, durationHours: 6, cycles: 4, rating: 3),
            night(daysAgo: 4, durationHours: 6, cycles: 4, rating: 2),
        ]
        let recommendations = engine.recommendations(
            history: history, preferences: preferences, now: now, calendar: utc
        )

        let quality = recommendations.first { $0.kind == .qualityCycles }
        XCTAssertNotNil(quality)
        XCTAssertTrue(quality?.message.contains("минимум 5 циклов") == true)
    }

    /// Оценок мало (нет двух ночей в каждой группе) — правило молчит.
    func testQualityCyclesRuleNeedsEnoughRatings() {
        let history = [
            night(daysAgo: 1, durationHours: 7.5, cycles: 5, rating: 5),
            night(daysAgo: 2, durationHours: 7.5, cycles: 5, rating: 4),
            night(daysAgo: 3, durationHours: 6, cycles: 4, rating: 3),
        ]
        XCTAssertFalse(kinds(history).contains(.qualityCycles))
    }
}
