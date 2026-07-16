import Foundation

/// Пороговые параметры детекции. Вынесены в одно место — тюнингуются по реальным ночам.
public struct SleepDetectorConfig: Codable, Equatable, Sendable {
    /// Минута считается «неподвижной», если активность ниже этого порога.
    public var quietActivityThreshold: Double
    /// Минута считается «активной» (признак пробуждения), если активность выше этого порога.
    public var wakeActivityThreshold: Double
    /// Сколько подряд неподвижных минут нужно, чтобы засчитать засыпание.
    public var minQuietMinutes: Int
    /// Сколько активных минут из последних `wakeLookback` считаем пробуждением.
    public var minActiveMinutesForWake: Int
    public var wakeLookback: Int
    /// Покойный пульс пользователя (из HealthKit). Если известен, засыпание дополнительно
    /// требует пульс ≤ resting + `heartRateMargin`.
    public var restingHeartRate: Double?
    public var heartRateMargin: Double

    public init(
        quietActivityThreshold: Double = 0.02,
        wakeActivityThreshold: Double = 0.08,
        minQuietMinutes: Int = 10,
        minActiveMinutesForWake: Int = 3,
        wakeLookback: Int = 5,
        restingHeartRate: Double? = nil,
        heartRateMargin: Double = 5
    ) {
        self.quietActivityThreshold = quietActivityThreshold
        self.wakeActivityThreshold = wakeActivityThreshold
        self.minQuietMinutes = minQuietMinutes
        self.minActiveMinutesForWake = minActiveMinutesForWake
        self.wakeLookback = wakeLookback
        self.restingHeartRate = restingHeartRate
        self.heartRateMargin = heartRateMargin
    }
}

/// Потоковый детектор сна (упрощённая актиграфия + пульс).
///
/// Скармливайте по одному `MinuteSample` в минуту; детектор возвращает событие,
/// когда состояние меняется. Работает и без пульса (только по движению) —
/// graceful degradation, если датчик пульса не дал данных.
public struct SleepDetector: Sendable {
    public enum Event: Equatable, Sendable {
        case fellAsleep(Date) // дата = начало неподвижного отрезка
        case wokeUp(Date)
    }

    public private(set) var isAsleep = false
    /// Первый детектированный момент засыпания за сессию (не сбрасывается при пробуждениях).
    public private(set) var sleepOnset: Date?
    /// Число пробуждений после первого засыпания.
    public private(set) var interruptions = 0

    private let config: SleepDetectorConfig
    /// Последние минуты — для окон детекции. Хранится максимум `bufferLimit`.
    private var recent: [MinuteSample] = []
    /// Начало текущего непрерывного «тихого» отрезка (пока бодрствуем).
    private var quietRunStart: Date?
    private var quietRunLength = 0

    private var bufferLimit: Int { max(config.minQuietMinutes, config.wakeLookback) + 2 }

    public init(config: SleepDetectorConfig = SleepDetectorConfig()) {
        self.config = config
    }

    public mutating func reset() {
        isAsleep = false
        sleepOnset = nil
        interruptions = 0
        recent.removeAll()
        quietRunStart = nil
        quietRunLength = 0
    }

    @discardableResult
    public mutating func ingest(_ sample: MinuteSample) -> Event? {
        recent.append(sample)
        if recent.count > bufferLimit {
            recent.removeFirst(recent.count - bufferLimit)
        }
        return isAsleep ? detectWake(sample) : detectSleepOnset(sample)
    }

    // MARK: - Засыпание

    private mutating func detectSleepOnset(_ sample: MinuteSample) -> Event? {
        if sample.activity < config.quietActivityThreshold {
            if quietRunStart == nil { quietRunStart = sample.date }
            quietRunLength += 1
        } else {
            quietRunStart = nil
            quietRunLength = 0
            return nil
        }

        guard quietRunLength >= config.minQuietMinutes, heartRateLooksAsleep() else { return nil }

        isAsleep = true
        // Засыпанием считаем начало тихого отрезка, а не момент срабатывания порога.
        // При повторном засыпании после ночного пробуждения первый onset сохраняем.
        let onset = quietRunStart ?? sample.date
        if sleepOnset == nil {
            sleepOnset = onset
        }
        quietRunStart = nil
        quietRunLength = 0
        return .fellAsleep(onset)
    }

    /// Пульсовое условие засыпания:
    /// – известен покойный пульс → средний пульс за последние 5 минут ≤ resting + margin;
    /// – покойный пульс неизвестен → пульс не растёт (среднее последних 5 минут не выше
    ///   среднего предыдущих 5 минут более чем на 2 уд/мин);
    /// – данных пульса нет вообще → условие считается выполненным (работаем по движению).
    private func heartRateLooksAsleep() -> Bool {
        let rates = recent.compactMap { sample -> (Date, Double)? in
            guard let hr = sample.heartRate else { return nil }
            return (sample.date, hr)
        }
        guard rates.count >= 4 else { return true } // мало данных пульса — не блокируем детекцию

        let lastFive = rates.suffix(5).map(\.1)
        let lastAvg = lastFive.reduce(0, +) / Double(lastFive.count)

        if let resting = config.restingHeartRate {
            return lastAvg <= resting + config.heartRateMargin
        }

        let earlier = rates.dropLast(5).suffix(5).map(\.1)
        guard !earlier.isEmpty else { return true }
        let earlierAvg = earlier.reduce(0, +) / Double(earlier.count)
        return lastAvg <= earlierAvg + 2
    }

    // MARK: - Пробуждение

    private mutating func detectWake(_ sample: MinuteSample) -> Event? {
        let window = recent.suffix(config.wakeLookback)
        let activeMinutes = window.filter { $0.activity > config.wakeActivityThreshold }.count
        guard activeMinutes >= config.minActiveMinutesForWake else { return nil }

        isAsleep = false
        interruptions += 1
        quietRunStart = nil
        quietRunLength = 0
        return .wokeUp(sample.date)
    }
}

// MARK: - Классификация целой ночи (для статистики)

/// Интервал сна или бодрствования внутри ночи.
public struct SleepInterval: Codable, Equatable, Sendable {
    public enum State: String, Codable, Sendable {
        case asleep, awake
    }
    public let start: Date
    public let end: Date
    public let state: State

    public init(start: Date, end: Date, state: State) {
        self.start = start
        self.end = end
        self.state = state
    }
}

public enum SleepClassifier {
    /// Прогоняет потоковый детектор по готовому массиву минут и возвращает интервалы ночи.
    public static func intervals(
        from samples: [MinuteSample],
        config: SleepDetectorConfig = SleepDetectorConfig()
    ) -> [SleepInterval] {
        guard let first = samples.first, let last = samples.last else { return [] }

        var detector = SleepDetector(config: config)
        var boundaries: [(date: Date, fellAsleep: Bool)] = []
        for sample in samples {
            switch detector.ingest(sample) {
            case .fellAsleep(let date): boundaries.append((date, true))
            case .wokeUp(let date): boundaries.append((date, false))
            case nil: break
            }
        }

        var intervals: [SleepInterval] = []
        var cursor = first.date
        var asleep = false
        for boundary in boundaries {
            if boundary.date > cursor {
                intervals.append(SleepInterval(start: cursor, end: boundary.date, state: asleep ? .asleep : .awake))
                cursor = boundary.date
            }
            asleep = boundary.fellAsleep
        }
        if last.date > cursor {
            intervals.append(SleepInterval(start: cursor, end: last.date, state: asleep ? .asleep : .awake))
        }
        return intervals
    }
}
