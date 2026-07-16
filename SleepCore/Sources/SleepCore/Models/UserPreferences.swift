import Foundation

/// Настройки пользователя. Хранятся как JSON в UserDefaults на телефоне,
/// синхронизируются на часы через WCSession applicationContext.
public struct UserPreferences: Codable, Equatable, Sendable {
    /// Длина цикла сна в минутах (80–100).
    public var cycleLengthMinutes: Int
    /// Окно «раньше цели», минуты.
    public var earlyWindowMinutes: Int
    /// Окно «позже цели», минуты.
    public var lateWindowMinutes: Int
    /// Среднее время на засыпание — участвует в расчёте рекомендованного отбоя.
    public var fallAsleepAllowanceMinutes: Int
    /// true — режим «проспать N циклов», false — режим «проснуться к времени».
    public var useCycleCountMode: Bool
    /// Целевое время подъёма (часы:минуты локального времени).
    public var targetHour: Int
    public var targetMinute: Int
    /// N для режима «проспать N циклов».
    public var cycleCount: Int

    public static let cycleLengthRange = 80...100
    public static let cycleCountRange = 1...8

    public init(
        cycleLengthMinutes: Int = 90,
        earlyWindowMinutes: Int = 45,
        lateWindowMinutes: Int = 20,
        fallAsleepAllowanceMinutes: Int = 15,
        useCycleCountMode: Bool = false,
        targetHour: Int = 7,
        targetMinute: Int = 30,
        cycleCount: Int = 5
    ) {
        self.cycleLengthMinutes = cycleLengthMinutes
        self.earlyWindowMinutes = earlyWindowMinutes
        self.lateWindowMinutes = lateWindowMinutes
        self.fallAsleepAllowanceMinutes = fallAsleepAllowanceMinutes
        self.useCycleCountMode = useCycleCountMode
        self.targetHour = targetHour
        self.targetMinute = targetMinute
        self.cycleCount = cycleCount
    }

    public var cycleLength: TimeInterval { TimeInterval(cycleLengthMinutes * 60) }

    /// Ближайшее будущее наступление целевого времени (`targetHour:targetMinute`).
    public func nextTargetWake(after now: Date, calendar: Calendar = .current) -> Date {
        var components = DateComponents()
        components.hour = targetHour
        components.minute = targetMinute
        return calendar.nextDate(
            after: now,
            matching: components,
            matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(8 * 3600)
    }

    /// Конфигурация будильника на предстоящую ночь.
    public func alarmConfig(now: Date, calendar: Calendar = .current) -> AlarmConfig {
        let mode: AlarmMode = useCycleCountMode
            ? .cycleCount(cycleCount)
            : .targetTime(nextTargetWake(after: now, calendar: calendar))
        return AlarmConfig(
            mode: mode,
            cycleLength: cycleLength,
            earlyWindow: TimeInterval(earlyWindowMinutes * 60),
            lateWindow: TimeInterval(lateWindowMinutes * 60)
        )
    }
}
