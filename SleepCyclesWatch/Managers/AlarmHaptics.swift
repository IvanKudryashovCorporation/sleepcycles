import Foundation
import WatchKit

/// Нарастающая вибрация будильника: первые полминуты — раз в 2 секунды,
/// дальше — раз в секунду, пока пользователь не отреагирует.
final class AlarmHaptics {

    private var timer: Timer?
    private var playCount = 0

    func start() {
        stop()
        playCount = 0
        tick()
        scheduleNext()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func scheduleNext() {
        let interval: TimeInterval = playCount < 15 ? 2.0 : 1.0
        let timer = Timer(timeInterval: interval, repeats: false) { [weak self] _ in
            self?.tick()
            self?.scheduleNext()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func tick() {
        WKInterfaceDevice.current().play(.notification)
        playCount += 1
    }
}
