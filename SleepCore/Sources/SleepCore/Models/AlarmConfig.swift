import Foundation

/// Режим будильника.
public enum AlarmMode: Codable, Equatable, Sendable {
    /// Разбудить в конце цикла, ближайшего к целевому времени (основной режим MVP).
    case targetTime(Date)
    /// Разбудить ровно после N циклов от момента засыпания.
    case cycleCount(Int)
}

/// Полная конфигурация будильника на одну ночь.
public struct AlarmConfig: Codable, Equatable, Sendable {
    public var mode: AlarmMode
    /// Длина одного цикла сна. По умолчанию 90 минут, настраивается в диапазоне 80–100.
    public var cycleLength: TimeInterval
    /// Насколько раньше целевого времени разрешено будить.
    public var earlyWindow: TimeInterval
    /// Насколько позже целевого времени разрешено будить.
    public var lateWindow: TimeInterval

    public init(
        mode: AlarmMode,
        cycleLength: TimeInterval = 90 * 60,
        earlyWindow: TimeInterval = 45 * 60,
        lateWindow: TimeInterval = 20 * 60
    ) {
        self.mode = mode
        self.cycleLength = cycleLength
        self.earlyWindow = earlyWindow
        self.lateWindow = lateWindow
    }
}

/// Результат расчёта: когда и почему звонит будильник.
public struct AlarmDecision: Codable, Equatable, Sendable {
    public enum Reason: String, Codable, Sendable {
        /// Конец цикла сна внутри разрешённого окна.
        case cycleBoundary
        /// Границы цикла в окне нет (или засыпание не задетектировано) — звоним ровно в цель.
        case fallbackTargetTime
        /// Режим «N циклов»: N-й цикл завершён.
        case cycleCountReached
        /// Пользователь уснул позже целевого времени — даём проспать хотя бы один цикл.
        case minimumOneCycle
    }

    public let fireDate: Date
    public let reason: Reason
    /// Сколько полных циклов пройдёт от засыпания до звонка (0, если засыпание неизвестно).
    public let cyclesSlept: Int

    public init(fireDate: Date, reason: Reason, cyclesSlept: Int) {
        self.fireDate = fireDate
        self.reason = reason
        self.cyclesSlept = cyclesSlept
    }
}
