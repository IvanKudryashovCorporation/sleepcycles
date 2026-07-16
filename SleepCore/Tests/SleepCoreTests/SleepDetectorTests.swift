import XCTest
@testable import SleepCore

final class SleepDetectorTests: XCTestCase {

    private let config = SleepDetectorConfig(restingHeartRate: 55)

    /// 20 активных минут, затем тишина с низким пульсом →
    /// засыпание фиксируется на 10-й тихой минуте, а датой засыпания
    /// считается НАЧАЛО тихого отрезка.
    func testDetectsSleepOnset() {
        var detector = SleepDetector(config: config)
        let bedTime = date(hour: 23, minute: 0)
        let quietStart = bedTime.addingTimeInterval(20 * 60)

        var events: [SleepDetector.Event] = []
        for sample in samples(from: bedTime, minutes: 20, activity: 0.2, heartRate: 70)
            + samples(from: quietStart, minutes: 15, activity: 0.005, heartRate: 58) {
            if let event = detector.ingest(sample) { events.append(event) }
        }

        XCTAssertEqual(events, [.fellAsleep(quietStart)])
        XCTAssertTrue(detector.isAsleep)
        XCTAssertEqual(detector.sleepOnset, quietStart)
    }

    /// Неподвижность есть, но пульс высокий (лежит и смотрит в телефон) — сна нет.
    func testNoOnsetWhileHeartRateHigh() {
        var detector = SleepDetector(config: config)

        for sample in samples(from: date(hour: 23, minute: 0), minutes: 20, activity: 0.005, heartRate: 75) {
            XCTAssertNil(detector.ingest(sample))
        }
        XCTAssertFalse(detector.isAsleep)
        XCTAssertNil(detector.sleepOnset)
    }

    /// Датчик пульса не дал данных — детекция работает по одному движению.
    func testOnsetWithoutHeartRateData() {
        var detector = SleepDetector(config: config)
        let quietStart = date(hour: 23, minute: 10)

        var events: [SleepDetector.Event] = []
        for sample in samples(from: date(hour: 23, minute: 0), minutes: 10, activity: 0.3, heartRate: nil)
            + samples(from: quietStart, minutes: 12, activity: 0.001, heartRate: nil) {
            if let event = detector.ingest(sample) { events.append(event) }
        }

        XCTAssertEqual(events, [.fellAsleep(quietStart)])
    }

    /// Без известного покойного пульса работает условие «пульс не растёт».
    func testOnsetWithHeartRateTrend() {
        var detector = SleepDetector(config: SleepDetectorConfig()) // restingHeartRate = nil
        let bedTime = date(hour: 23, minute: 0)
        let quietStart = bedTime.addingTimeInterval(10 * 60)

        var events: [SleepDetector.Event] = []
        // Активные минуты с пульсом 72, затем тихие с плавно падающим пульсом.
        var night = samples(from: bedTime, minutes: 10, activity: 0.2, heartRate: 72)
        for i in 0..<12 {
            night.append(MinuteSample(
                date: quietStart.addingTimeInterval(Double(i) * 60),
                activity: 0.005,
                heartRate: 68 - Double(i) // 68 → 57
            ))
        }
        for sample in night {
            if let event = detector.ingest(sample) { events.append(event) }
        }

        XCTAssertEqual(events, [.fellAsleep(quietStart)])
    }

    /// Одна активная минута обнуляет накопленный «тихий» отрезок.
    func testMovementResetsQuietRun() {
        var detector = SleepDetector(config: config)
        let start = date(hour: 23, minute: 0)

        var night = samples(from: start, minutes: 9, activity: 0.005, heartRate: 58)
        night += samples(from: start.addingTimeInterval(9 * 60), minutes: 1, activity: 0.3, heartRate: 60)
        let secondQuietStart = start.addingTimeInterval(10 * 60)
        night += samples(from: secondQuietStart, minutes: 10, activity: 0.005, heartRate: 58)

        var events: [SleepDetector.Event] = []
        for sample in night {
            if let event = detector.ingest(sample) { events.append(event) }
        }

        // Засыпание — от начала ВТОРОГО тихого отрезка.
        XCTAssertEqual(events, [.fellAsleep(secondQuietStart)])
    }

    /// После засыпания серия активных минут даёт событие пробуждения.
    func testDetectsWake() {
        var detector = SleepDetector(config: config)
        let quietStart = date(hour: 23, minute: 0)
        let wakeStart = quietStart.addingTimeInterval(60 * 60)

        var events: [SleepDetector.Event] = []
        for sample in samples(from: quietStart, minutes: 60, activity: 0.005, heartRate: 56)
            + samples(from: wakeStart, minutes: 5, activity: 0.3, heartRate: 70) {
            if let event = detector.ingest(sample) { events.append(event) }
        }

        XCTAssertEqual(events.first, .fellAsleep(quietStart))
        XCTAssertEqual(events.count, 2)
        if case .wokeUp = events[1] {} else {
            XCTFail("Ожидалось событие wokeUp, получено \(events[1])")
        }
        XCTAssertFalse(detector.isAsleep)
        XCTAssertEqual(detector.interruptions, 1)
        // Первый момент засыпания сохраняется и после пробуждения.
        XCTAssertEqual(detector.sleepOnset, quietStart)
    }

    /// Классификатор целой ночи: бодрствование → сон → бодрствование.
    func testClassifierSplitsNightIntoIntervals() {
        let bedTime = date(hour: 23, minute: 0)
        let quietStart = bedTime.addingTimeInterval(15 * 60)
        let wakeStart = quietStart.addingTimeInterval(120 * 60)

        let night = samples(from: bedTime, minutes: 15, activity: 0.2, heartRate: 70)
            + samples(from: quietStart, minutes: 120, activity: 0.005, heartRate: 56)
            + samples(from: wakeStart, minutes: 10, activity: 0.3, heartRate: 72)

        let intervals = SleepClassifier.intervals(from: night, config: config)

        XCTAssertEqual(intervals.count, 3)
        XCTAssertEqual(intervals[0].state, .awake)
        XCTAssertEqual(intervals[1].state, .asleep)
        XCTAssertEqual(intervals[1].start, quietStart)
        XCTAssertEqual(intervals[2].state, .awake)
    }
}
