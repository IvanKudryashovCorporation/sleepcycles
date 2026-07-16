import Foundation

/// Агрегат датчиков за одну минуту — единица входных данных для `SleepDetector`.
public struct MinuteSample: Codable, Equatable, Sendable {
    /// Конец минуты, за которую собраны данные.
    public let date: Date
    /// Уровень движения за минуту: дисперсия величины ускорения (актиграфия).
    /// 0 — полная неподвижность; порядок значений задаётся `SleepDetectorConfig`.
    public let activity: Double
    /// Средний пульс за минуту (уд/мин). `nil`, если датчик не дал значений.
    public let heartRate: Double?

    public init(date: Date, activity: Double, heartRate: Double?) {
        self.date = date
        self.activity = activity
        self.heartRate = heartRate
    }
}
