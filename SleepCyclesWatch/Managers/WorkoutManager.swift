import Foundation
import HealthKit

/// Ночная workout-сессия (.mindAndBody): держит приложение живым в фоне всю ночь
/// и отдаёт поток пульса через HKLiveWorkoutBuilder.
final class WorkoutManager: NSObject {

    private let store = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?

    /// Свежие значения пульса (уд/мин) — SleepSessionManager направляет их в SensorCollector.
    var onHeartRate: ((Double) -> Void)?

    func requestAuthorization() async {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        let read: Set<HKObjectType> = [
            HKQuantityType(.heartRate),
            HKQuantityType(.restingHeartRate),
        ]
        let share: Set<HKSampleType> = [HKQuantityType.workoutType()]
        try? await store.requestAuthorization(toShare: share, read: read)
    }

    /// Покойный пульс из HealthKit — калибрует порог детекции засыпания.
    func fetchRestingHeartRate() async -> Double? {
        let type = HKQuantityType(.restingHeartRate)
        return await withCheckedContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let query = HKSampleQuery(
                sampleType: type, predicate: nil, limit: 1, sortDescriptors: [sort]
            ) { _, samples, _ in
                let bpm = (samples?.first as? HKQuantitySample)?
                    .quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                continuation.resume(returning: bpm)
            }
            store.execute(query)
        }
    }

    func startNightSession() async throws {
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .mindAndBody
        configuration.locationType = .indoor

        let session = try HKWorkoutSession(healthStore: store, configuration: configuration)
        let builder = session.associatedWorkoutBuilder()
        builder.dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: configuration)

        session.delegate = self
        builder.delegate = self

        self.session = session
        self.builder = builder

        session.startActivity(with: .now)
        try await builder.beginCollection(at: .now)
    }

    func end() {
        session?.end()
        builder?.endCollection(withEnd: .now) { [weak self] _, _ in
            // Ночную «тренировку» в историю тренировок не записываем — просто закрываем сбор.
            self?.builder?.discardWorkout()
            self?.session = nil
            self?.builder = nil
        }
    }
}

// MARK: - Delegates

extension WorkoutManager: HKWorkoutSessionDelegate {
    func workoutSession(
        _ workoutSession: HKWorkoutSession,
        didChangeTo toState: HKWorkoutSessionState,
        from fromState: HKWorkoutSessionState,
        date: Date
    ) {}

    func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {}
}

extension WorkoutManager: HKLiveWorkoutBuilderDelegate {
    func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        let heartRateType = HKQuantityType(.heartRate)
        guard collectedTypes.contains(heartRateType),
              let statistics = workoutBuilder.statistics(for: heartRateType),
              let quantity = statistics.mostRecentQuantity() else { return }

        let bpm = quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
        onHeartRate?(bpm)
    }

    func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}
}
