import Foundation
import CoreMotion
import SleepCore

/// Собирает акселерометр (10 Гц) и пульс, раз в минуту отдаёт `MinuteSample`.
/// Метрика движения — дисперсия величины ускорения за минуту (актиграфия):
/// в покое |a| ≈ 1g с шумом сенсора, любое движение руки резко поднимает дисперсию.
final class SensorCollector {

    /// Частота акселерометра. 10 Гц достаточно для актиграфии и щадит батарею.
    private static let accelerometerHz = 10.0

    private let motion = CMMotionManager()
    private let queue = OperationQueue()
    private let lock = NSLock()

    private var magnitudes: [Double] = []
    private var heartRates: [Double] = []
    private var minuteTimer: Timer?

    /// Готовый минутный сэмпл. Вызывается на главном потоке.
    var onSample: ((MinuteSample) -> Void)?

    init() {
        queue.maxConcurrentOperationCount = 1
    }

    func start() {
        guard motion.isAccelerometerAvailable else { return }
        motion.accelerometerUpdateInterval = 1.0 / Self.accelerometerHz
        motion.startAccelerometerUpdates(to: queue) { [weak self] data, _ in
            guard let self, let a = data?.acceleration else { return }
            let magnitude = (a.x * a.x + a.y * a.y + a.z * a.z).squareRoot()
            self.lock.lock()
            self.magnitudes.append(magnitude)
            self.lock.unlock()
        }

        let timer = Timer(timeInterval: 60, repeats: true) { [weak self] _ in
            self?.flushMinute()
        }
        RunLoop.main.add(timer, forMode: .common)
        minuteTimer = timer
    }

    func stop() {
        motion.stopAccelerometerUpdates()
        minuteTimer?.invalidate()
        minuteTimer = nil
        lock.lock()
        magnitudes.removeAll()
        heartRates.removeAll()
        lock.unlock()
    }

    /// Пульс приходит из WorkoutManager по мере поступления.
    func addHeartRate(_ bpm: Double) {
        lock.lock()
        heartRates.append(bpm)
        lock.unlock()
    }

    private func flushMinute() {
        lock.lock()
        let minuteMagnitudes = magnitudes
        let minuteHeartRates = heartRates
        magnitudes.removeAll(keepingCapacity: true)
        heartRates.removeAll(keepingCapacity: true)
        lock.unlock()

        let activity = Self.variance(of: minuteMagnitudes)
        let heartRate = minuteHeartRates.isEmpty
            ? nil
            : minuteHeartRates.reduce(0, +) / Double(minuteHeartRates.count)

        let sample = MinuteSample(date: .now, activity: activity, heartRate: heartRate)
        DispatchQueue.main.async { [weak self] in
            self?.onSample?(sample)
        }
    }

    static func variance(of values: [Double]) -> Double {
        guard values.count > 1 else { return 0 }
        let mean = values.reduce(0, +) / Double(values.count)
        return values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(values.count)
    }
}
