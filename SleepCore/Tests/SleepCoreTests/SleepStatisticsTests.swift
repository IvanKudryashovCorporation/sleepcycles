import XCTest
@testable import SleepCore

final class SleepStatisticsTests: XCTestCase {

    private func session(
        bedDay: Int,
        bedHour: Int,
        bedMinute: Int = 0,
        durationHours: Double,
        cycles: Int,
        rating: Int? = nil
    ) -> SleepSessionSummary {
        let bed = date(day: bedDay, hour: bedHour, minute: bedMinute)
        let onset = bed.addingTimeInterval(15 * 60)
        return SleepSessionSummary(
            bedTime: bed,
            sleepOnset: onset,
            wakeTime: onset.addingTimeInterval(durationHours * 3600),
            cyclesSlept: cycles,
            qualityRating: rating
        )
    }

    func testEmptyHistoryGivesNil() {
        XCTAssertNil(SleepStatistics.compute(from: [], calendar: utc))
    }

    func testAverages() {
        let stats = SleepStatistics.compute(from: [
            session(bedDay: 10, bedHour: 23, durationHours: 6, cycles: 4, rating: 3),
            session(bedDay: 11, bedHour: 23, durationHours: 8, cycles: 5, rating: 5),
        ], calendar: utc)

        XCTAssertEqual(stats?.sessionsCount, 2)
        XCTAssertEqual(stats?.averageDuration, 7 * 3600)
        XCTAssertEqual(stats?.averageCycles, 4.5)
        XCTAssertEqual(stats?.averageQuality, 4.0)
    }

    func testQualityNilWhenNoRatings() {
        let stats = SleepStatistics.compute(from: [
            session(bedDay: 10, bedHour: 23, durationHours: 7, cycles: 5),
            session(bedDay: 11, bedHour: 23, durationHours: 7, cycles: 5),
        ], calendar: utc)

        XCTAssertNil(stats?.averageQuality)
    }

    /// Отбои в 23:30 и 00:30 — на самом деле разброс всего в час (стандартное
    /// отклонение 30 минут), а не «23 часа»: проверяем обработку перехода через полночь.
    func testBedtimeStdDevAcrossMidnight() {
        let stats = SleepStatistics.compute(from: [
            session(bedDay: 10, bedHour: 23, bedMinute: 30, durationHours: 7, cycles: 5),
            session(bedDay: 12, bedHour: 0, bedMinute: 30, durationHours: 7, cycles: 5),
        ], calendar: utc)

        XCTAssertEqual(stats?.bedtimeStdDevMinutes ?? -1, 30, accuracy: 0.001)
    }

    func testBedtimeMinutesReference() {
        XCTAssertEqual(SleepStatistics.bedtimeMinutes(of: date(hour: 18, minute: 0), calendar: utc), 0)
        XCTAssertEqual(SleepStatistics.bedtimeMinutes(of: date(hour: 23, minute: 30), calendar: utc), 330)
        XCTAssertEqual(SleepStatistics.bedtimeMinutes(of: date(hour: 0, minute: 30), calendar: utc), 390)
        XCTAssertEqual(SleepStatistics.bedtimeMinutes(of: date(hour: 12, minute: 0), calendar: utc), 1080)
    }
}
