import Foundation
import SleepCore

/// Оркестратор ночи на часах: состояние, датчики, детекция сна, будильник.
///
/// Жизненный цикл: idle → (кнопка «Сплю») → tracking → (конец цикла) → alarming
/// → (кнопка «Встаю») → survey → (оценка) → idle.
@MainActor
final class SleepSessionManager: ObservableObject {

    enum NightState: Equatable {
        case idle
        case tracking
        case alarming
        case survey
    }

    @Published private(set) var state: NightState = .idle
    @Published private(set) var sleepOnset: Date?
    @Published private(set) var alarmDecision: AlarmDecision?

    private let workout = WorkoutManager()
    private let sensors = SensorCollector()
    private let haptics = AlarmHaptics()
    private let runtime = ExtendedRuntimeManager()
    private let connectivity: WatchConnectivityManager

    private var detector = SleepDetector()
    private var config: AlarmConfig?
    private var bedTime: Date?
    private var wakeTime: Date?
    private var alarmTimer: Timer?

    init(connectivity: WatchConnectivityManager) {
        self.connectivity = connectivity
        runtime.onSessionStarted = { [weak self] in
            Task { @MainActor in self?.backupSessionFired() }
        }
    }

    // MARK: - Старт ночи

    func startNight(preferences: UserPreferences) async {
        guard state == .idle else { return }

        await workout.requestAuthorization()

        let now = Date.now
        bedTime = now
        wakeTime = nil
        sleepOnset = nil
        let config = preferences.alarmConfig(now: now)
        self.config = config

        // Покойный пульс калибрует детектор; без него работает условие «пульс не растёт».
        let restingHeartRate = await workout.fetchRestingHeartRate()
        detector = SleepDetector(config: SleepDetectorConfig(restingHeartRate: restingHeartRate))

        do {
            try await workout.startNightSession()
        } catch {
            // Без workout-сессии фоновой работы не будет — ночь не начинаем.
            return
        }

        workout.onHeartRate = { [weak self] bpm in self?.sensors.addHeartRate(bpm) }
        sensors.onSample = { [weak self] sample in
            Task { @MainActor in self?.handle(sample) }
        }
        sensors.start()

        state = .tracking

        // Страховочный будильник до детекции засыпания (в режиме «ко времени» — ровно цель).
        if let provisional = CycleCalculator.decision(sleepOnset: nil, config: config) {
            schedule(provisional)
        }
        connectivity.sendNightStarted(targetWake: targetWake(of: config))
    }

    // MARK: - Минутные данные

    private func handle(_ sample: MinuteSample) {
        guard state == .tracking else { return }
        guard case .fellAsleep(let onset) = detector.ingest(sample), sleepOnset == nil else { return }

        // Первое засыпание за ночь: от него считаем циклы и перепланируем будильник.
        sleepOnset = onset
        if let config, let decision = CycleCalculator.decision(sleepOnset: onset, config: config) {
            schedule(decision)
        }
    }

    // MARK: - Планирование и срабатывание будильника

    private func schedule(_ decision: AlarmDecision) {
        alarmDecision = decision
        alarmTimer?.invalidate()

        let interval = decision.fireDate.timeIntervalSinceNow
        guard interval > 0 else {
            fireAlarm()
            return
        }

        let timer = Timer(timeInterval: interval, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.fireAlarm() }
        }
        RunLoop.main.add(timer, forMode: .common)
        alarmTimer = timer
        runtime.scheduleBackup(at: decision.fireDate)
    }

    private func fireAlarm() {
        guard state == .tracking else { return }
        state = .alarming
        haptics.start()
    }

    /// Smart-alarm-сессия стартовала: если основной таймер ещё не разбудил — будим.
    private func backupSessionFired() {
        if state == .tracking, let decision = alarmDecision, decision.fireDate <= .now {
            fireAlarm()
            runtime.notifyUser()
        }
    }

    // MARK: - Действия пользователя

    /// «+1 цикл»: дремлем ещё один полный цикл сна.
    func snoozeOneCycle() {
        guard state == .alarming, let config, let current = alarmDecision else { return }
        haptics.stop()
        state = .tracking
        schedule(AlarmDecision(
            fireDate: Date.now.addingTimeInterval(config.cycleLength),
            reason: current.reason,
            cyclesSlept: current.cyclesSlept + 1
        ))
    }

    /// «Встаю»: гасим будильник, останавливаем ночь, переходим к быстрому опросу.
    func wakeUp() {
        guard state == .alarming || state == .tracking else { return }
        wakeTime = .now
        stopNightMachinery()
        state = .survey
    }

    /// Отмена ночи с экрана трекинга (легли, передумали).
    func cancelNight() {
        stopNightMachinery()
        connectivity.sendNightCancelled()
        resetToIdle()
    }

    /// Быстрая оценка с часов (1–5) или пропуск (`nil`) — итог ночи улетает на телефон.
    func submitSurvey(rating: Int?) {
        defer { resetToIdle() }
        guard let bedTime else { return }

        let wake = wakeTime ?? .now
        let summary = SleepSessionSummary(
            bedTime: bedTime,
            sleepOnset: sleepOnset,
            wakeTime: wake,
            targetWake: config.flatMap(targetWake(of:)),
            cyclesSlept: cyclesSlept(wake: wake),
            alarmReason: alarmDecision?.reason,
            qualityRating: rating,
            // Если детектор сейчас «бодрствует», последнее пробуждение — утреннее, не считаем его.
            interruptions: max(0, detector.interruptions - (detector.isAsleep ? 0 : 1))
        )
        connectivity.sendNightResult(summary)
    }

    // MARK: - Вспомогательное

    private func cyclesSlept(wake: Date) -> Int {
        guard let onset = sleepOnset, let config, config.cycleLength > 0 else { return 0 }
        let slept = wake.timeIntervalSince(onset)
        return max(0, Int(slept / config.cycleLength))
    }

    private func targetWake(of config: AlarmConfig) -> Date? {
        if case .targetTime(let target) = config.mode { return target }
        return nil
    }

    private func stopNightMachinery() {
        haptics.stop()
        alarmTimer?.invalidate()
        alarmTimer = nil
        sensors.stop()
        workout.end()
        runtime.cancel()
    }

    private func resetToIdle() {
        bedTime = nil
        wakeTime = nil
        sleepOnset = nil
        alarmDecision = nil
        config = nil
        detector.reset()
        state = .idle
    }
}
