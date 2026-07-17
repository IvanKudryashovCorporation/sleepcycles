import XCTest
@testable import SleepCore

final class UserPreferencesTests: XCTestCase {

    /// JSON старой версии приложения (без bedtimeReminderEnabled) должен
    /// декодироваться без потери пользовательских значений; новое поле — по умолчанию.
    func testDecodingOldJSONKeepsValuesAndDefaultsNewFields() throws {
        let oldJSON = """
        {"cycleLengthMinutes":85,"earlyWindowMinutes":40,"lateWindowMinutes":15,\
        "fallAsleepAllowanceMinutes":10,"useCycleCountMode":true,\
        "targetHour":6,"targetMinute":45,"cycleCount":4}
        """
        let decoded = try JSONDecoder().decode(UserPreferences.self, from: Data(oldJSON.utf8))

        XCTAssertEqual(decoded.cycleLengthMinutes, 85)
        XCTAssertEqual(decoded.earlyWindowMinutes, 40)
        XCTAssertEqual(decoded.lateWindowMinutes, 15)
        XCTAssertEqual(decoded.fallAsleepAllowanceMinutes, 10)
        XCTAssertTrue(decoded.useCycleCountMode)
        XCTAssertEqual(decoded.targetHour, 6)
        XCTAssertEqual(decoded.targetMinute, 45)
        XCTAssertEqual(decoded.cycleCount, 4)
        // Новое поле — значение по умолчанию.
        XCTAssertTrue(decoded.bedtimeReminderEnabled)
    }

    func testEncodeDecodeRoundTrip() throws {
        var preferences = UserPreferences()
        preferences.targetHour = 8
        preferences.bedtimeReminderEnabled = false

        let data = try JSONEncoder().encode(preferences)
        let decoded = try JSONDecoder().decode(UserPreferences.self, from: data)

        XCTAssertEqual(decoded, preferences)
    }

    /// Отбой для цели 7:30, 5 циклов по 90 мин + 15 мин на засыпание = 23:45 накануне.
    func testRecommendedBedtime() {
        let preferences = UserPreferences()
        let bedtime = preferences.recommendedBedtime(now: date(hour: 20), calendar: utc)
        XCTAssertEqual(bedtime, date(hour: 23, minute: 45))
    }
}
