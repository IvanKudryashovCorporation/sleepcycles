import Foundation
@testable import SleepCore

/// Календарь с фиксированной таймзоной — тесты не зависят от настроек машины.
let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

/// Дата в UTC. По умолчанию — тестовая «ночь» 14–15 марта 2026.
func date(day: Int = 14, hour: Int, minute: Int = 0) -> Date {
    var components = DateComponents()
    components.year = 2026
    components.month = 3
    components.day = day
    components.hour = hour
    components.minute = minute
    components.timeZone = TimeZone(identifier: "UTC")
    return utc.date(from: components)!
}

/// Серия минутных сэмплов начиная с `start` (первый сэмпл — `start`, шаг 1 минута).
func samples(from start: Date, minutes: Int, activity: Double, heartRate: Double?) -> [MinuteSample] {
    (0..<minutes).map { i in
        MinuteSample(
            date: start.addingTimeInterval(Double(i) * 60),
            activity: activity,
            heartRate: heartRate
        )
    }
}
