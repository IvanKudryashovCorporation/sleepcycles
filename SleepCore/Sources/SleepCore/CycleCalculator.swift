import Foundation

/// Математика циклов сна: границы циклов и выбор момента будильника.
/// Чистые функции без состояния — легко тестировать и портировать на другие платформы.
public enum CycleCalculator {

    /// Максимум циклов, которые рассматриваем за одну ночь (страховка от бесконечных циклов).
    public static let maxCycles = 16

    /// Границы циклов от момента засыпания: onset + i × cycleLength, i = 1...count.
    public static func cycleBoundaries(
        onset: Date,
        cycleLength: TimeInterval,
        count: Int = maxCycles
    ) -> [Date] {
        precondition(cycleLength > 0, "cycleLength must be positive")
        return (1...max(1, min(count, maxCycles))).map { i in
            onset.addingTimeInterval(Double(i) * cycleLength)
        }
    }

    /// Когда звонить будильнику.
    ///
    /// - Parameters:
    ///   - sleepOnset: детектированный момент засыпания; `nil` — детекции ещё/вообще не было.
    ///   - config: режим и параметры будильника.
    /// - Returns: решение о времени звонка, либо `nil`, если решение принять пока нельзя
    ///   (режим «N циклов» без известного момента засыпания).
    ///
    /// Правила режима `targetTime`:
    /// 1. Засыпание неизвестно → звоним ровно в цель (`fallbackTargetTime`).
    /// 2. Из границ циклов в окне `[target − earlyWindow; target + lateWindow]`
    ///    выбираем ближайшую к цели; при равном расстоянии — более раннюю.
    /// 3. В окне нет ни одной границы:
    ///    – цель ещё впереди → звоним в цель (недоспать цикл лучше, чем проспать цель);
    ///    – пользователь уснул уже после цели → даём проспать один полный цикл.
    public static func decision(sleepOnset: Date?, config: AlarmConfig) -> AlarmDecision? {
        switch config.mode {
        case .cycleCount(let count):
            guard let onset = sleepOnset else { return nil }
            let n = max(1, min(count, maxCycles))
            return AlarmDecision(
                fireDate: onset.addingTimeInterval(Double(n) * config.cycleLength),
                reason: .cycleCountReached,
                cyclesSlept: n
            )

        case .targetTime(let target):
            guard let onset = sleepOnset else {
                return AlarmDecision(fireDate: target, reason: .fallbackTargetTime, cyclesSlept: 0)
            }

            let windowStart = target.addingTimeInterval(-config.earlyWindow)
            let windowEnd = target.addingTimeInterval(config.lateWindow)

            var best: (index: Int, date: Date, distance: TimeInterval)?
            for (index, boundary) in cycleBoundaries(onset: onset, cycleLength: config.cycleLength).enumerated() {
                guard boundary >= windowStart, boundary <= windowEnd else { continue }
                let distance = abs(boundary.timeIntervalSince(target))
                // Строгое `<` при равном расстоянии оставляет более раннюю границу.
                if best == nil || distance < best!.distance {
                    best = (index + 1, boundary, distance)
                }
            }

            if let best {
                return AlarmDecision(fireDate: best.date, reason: .cycleBoundary, cyclesSlept: best.index)
            }
            if onset < target {
                return AlarmDecision(fireDate: target, reason: .fallbackTargetTime, cyclesSlept: 0)
            }
            // Уснул после целевого времени — будить сразу бессмысленно, даём один цикл.
            return AlarmDecision(
                fireDate: onset.addingTimeInterval(config.cycleLength),
                reason: .minimumOneCycle,
                cyclesSlept: 1
            )
        }
    }

    /// Рекомендованное время отбоя: чтобы проспать `cycles` циклов и проснуться в `targetWake`,
    /// с запасом `fallAsleepAllowance` на само засыпание.
    public static func recommendedBedtime(
        targetWake: Date,
        cycles: Int,
        cycleLength: TimeInterval,
        fallAsleepAllowance: TimeInterval
    ) -> Date {
        targetWake.addingTimeInterval(-(Double(max(1, cycles)) * cycleLength + fallAsleepAllowance))
    }
}
