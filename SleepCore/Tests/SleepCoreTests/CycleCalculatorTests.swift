import XCTest
@testable import SleepCore

final class CycleCalculatorTests: XCTestCase {

    /// Уснул в 23:30, цель 7:30. Границы циклов: 1:00, 2:30, 4:00, 5:30, 7:00, 8:30.
    /// В окне [6:45; 7:50] лежит только 7:00 — это конец 5-го цикла.
    func testPicksBoundaryClosestToTarget() {
        let config = AlarmConfig(mode: .targetTime(date(day: 15, hour: 7, minute: 30)))
        let decision = CycleCalculator.decision(sleepOnset: date(hour: 23, minute: 30), config: config)

        XCTAssertEqual(decision?.fireDate, date(day: 15, hour: 7, minute: 0))
        XCTAssertEqual(decision?.reason, .cycleBoundary)
        XCTAssertEqual(decision?.cyclesSlept, 5)
    }

    /// Уснул в 0:10 — ближайшая к цели граница (7:40) лежит ПОСЛЕ цели, но внутри окна.
    func testPicksBoundaryAfterTargetWhenCloser() {
        let config = AlarmConfig(mode: .targetTime(date(day: 15, hour: 7, minute: 30)))
        let decision = CycleCalculator.decision(sleepOnset: date(day: 15, hour: 0, minute: 10), config: config)

        XCTAssertEqual(decision?.fireDate, date(day: 15, hour: 7, minute: 40))
        XCTAssertEqual(decision?.reason, .cycleBoundary)
        XCTAssertEqual(decision?.cyclesSlept, 5)
    }

    /// Уснул в 23:00 — границы 6:30 и 8:00 обе вне окна [6:45; 7:50] → звоним ровно в цель.
    func testFallsBackToTargetWhenNoBoundaryInWindow() {
        let config = AlarmConfig(mode: .targetTime(date(day: 15, hour: 7, minute: 30)))
        let decision = CycleCalculator.decision(sleepOnset: date(hour: 23, minute: 0), config: config)

        XCTAssertEqual(decision?.fireDate, date(day: 15, hour: 7, minute: 30))
        XCTAssertEqual(decision?.reason, .fallbackTargetTime)
        XCTAssertEqual(decision?.cyclesSlept, 0)
    }

    /// Границы 7:00 и 8:30 равноудалены от цели 7:45 (окно ±45) → берём более раннюю.
    func testTiePrefersEarlierBoundary() {
        let config = AlarmConfig(
            mode: .targetTime(date(day: 15, hour: 7, minute: 45)),
            earlyWindow: 45 * 60,
            lateWindow: 45 * 60
        )
        let decision = CycleCalculator.decision(sleepOnset: date(hour: 23, minute: 30), config: config)

        XCTAssertEqual(decision?.fireDate, date(day: 15, hour: 7, minute: 0))
        XCTAssertEqual(decision?.cyclesSlept, 5)
    }

    /// Засыпание не задетектировано → страховочный звонок ровно в цель.
    func testNilOnsetFallsBackToTarget() {
        let target = date(day: 15, hour: 7, minute: 30)
        let decision = CycleCalculator.decision(sleepOnset: nil, config: AlarmConfig(mode: .targetTime(target)))

        XCTAssertEqual(decision?.fireDate, target)
        XCTAssertEqual(decision?.reason, .fallbackTargetTime)
    }

    /// Режим «N циклов» без момента засыпания — решения ещё нет.
    func testCycleCountModeNeedsOnset() {
        XCTAssertNil(CycleCalculator.decision(sleepOnset: nil, config: AlarmConfig(mode: .cycleCount(5))))
    }

    /// Режим «N циклов»: звонок ровно через N × cycleLength от засыпания.
    func testCycleCountMode() {
        let onset = date(hour: 23, minute: 30)
        let decision = CycleCalculator.decision(sleepOnset: onset, config: AlarmConfig(mode: .cycleCount(4)))

        XCTAssertEqual(decision?.fireDate, onset.addingTimeInterval(4 * 90 * 60))
        XCTAssertEqual(decision?.reason, .cycleCountReached)
        XCTAssertEqual(decision?.cyclesSlept, 4)
    }

    /// Уснул позже целевого времени → даём проспать хотя бы один полный цикл.
    func testOnsetAfterTargetGivesOneCycle() {
        let onset = date(day: 15, hour: 8, minute: 0) // цель 7:30 уже прошла
        let config = AlarmConfig(mode: .targetTime(date(day: 15, hour: 7, minute: 30)))
        let decision = CycleCalculator.decision(sleepOnset: onset, config: config)

        XCTAssertEqual(decision?.fireDate, onset.addingTimeInterval(90 * 60))
        XCTAssertEqual(decision?.reason, .minimumOneCycle)
        XCTAssertEqual(decision?.cyclesSlept, 1)
    }

    func testCycleBoundariesSpacing() {
        let onset = date(hour: 23, minute: 0)
        let boundaries = CycleCalculator.cycleBoundaries(onset: onset, cycleLength: 90 * 60, count: 3)

        XCTAssertEqual(boundaries, [
            date(day: 15, hour: 0, minute: 30),
            date(day: 15, hour: 2, minute: 0),
            date(day: 15, hour: 3, minute: 30),
        ])
    }

    /// 5 циклов по 90 минут + 15 минут на засыпание от цели 7:30 → отбой в 23:45 накануне.
    func testRecommendedBedtime() {
        let bedtime = CycleCalculator.recommendedBedtime(
            targetWake: date(day: 15, hour: 7, minute: 30),
            cycles: 5,
            cycleLength: 90 * 60,
            fallAsleepAllowance: 15 * 60
        )
        XCTAssertEqual(bedtime, date(hour: 23, minute: 45))
    }

    /// Нестандартная длина цикла тоже работает (100 минут).
    func testCustomCycleLength() {
        let onset = date(hour: 23, minute: 0)
        let config = AlarmConfig(
            mode: .targetTime(date(day: 15, hour: 7, minute: 30)),
            cycleLength: 100 * 60
        )
        let decision = CycleCalculator.decision(sleepOnset: onset, config: config)

        // Границы: 0:40, 2:20, 4:00, 5:40, 7:20, 9:00 → в окне [6:45; 7:50] лежит 7:20.
        XCTAssertEqual(decision?.fireDate, date(day: 15, hour: 7, minute: 20))
        XCTAssertEqual(decision?.cyclesSlept, 5)
    }
}
