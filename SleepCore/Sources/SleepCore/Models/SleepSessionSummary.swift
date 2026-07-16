import Foundation

/// Самочувствие после пробуждения (ответ утреннего опроса).
public enum Restedness: String, Codable, CaseIterable, Sendable {
    case rested   // «выспался»
    case partial  // «частично»
    case tired    // «разбит»
}

/// Итог одной ночи — вход для статистики и рекомендаций.
/// Это чистая модель ядра; на iPhone она дублируется в SwiftData-записи.
public struct SleepSessionSummary: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    /// Когда пользователь нажал «Сплю».
    public var bedTime: Date
    /// Детектированный момент засыпания. `nil`, если детекция не сработала.
    public var sleepOnset: Date?
    /// Момент пробуждения (когда нажал «Встаю» или закончил сессию).
    public var wakeTime: Date
    /// Целевое время подъёма, если был режим `targetTime`.
    public var targetWake: Date?
    /// Полных циклов сна за ночь.
    public var cyclesSlept: Int
    /// Почему сработал будильник.
    public var alarmReason: AlarmDecision.Reason?
    /// Оценка сна 1–5 (быстрый опрос на часах или телефоне).
    public var qualityRating: Int?
    public var restedness: Restedness?
    public var note: String?
    /// Число пробуждений среди ночи (по детектору).
    public var interruptions: Int

    public init(
        id: UUID = UUID(),
        bedTime: Date,
        sleepOnset: Date?,
        wakeTime: Date,
        targetWake: Date? = nil,
        cyclesSlept: Int = 0,
        alarmReason: AlarmDecision.Reason? = nil,
        qualityRating: Int? = nil,
        restedness: Restedness? = nil,
        note: String? = nil,
        interruptions: Int = 0
    ) {
        self.id = id
        self.bedTime = bedTime
        self.sleepOnset = sleepOnset
        self.wakeTime = wakeTime
        self.targetWake = targetWake
        self.cyclesSlept = cyclesSlept
        self.alarmReason = alarmReason
        self.qualityRating = qualityRating
        self.restedness = restedness
        self.note = note
        self.interruptions = interruptions
    }

    /// Фактическая длительность сна: от засыпания (или отбоя, если детекции не было) до подъёма.
    public var sleepDuration: TimeInterval {
        wakeTime.timeIntervalSince(sleepOnset ?? bedTime)
    }
}
