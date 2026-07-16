import Foundation
import HealthKit
import SleepCore

/// HealthKit на стороне iPhone: авторизация и запись итога ночи в Здоровье.
final class HealthKitManager: ObservableObject {

    private let store = HKHealthStore()

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    private var sleepType: HKCategoryType {
        HKCategoryType(.sleepAnalysis)
    }

    /// Запрашиваем при онбординге. Часы запрашивают свой доступ отдельно.
    func requestAuthorization() async {
        guard isAvailable else { return }
        let read: Set<HKObjectType> = [
            HKQuantityType(.heartRate),
            HKQuantityType(.restingHeartRate),
            sleepType,
        ]
        let share: Set<HKSampleType> = [sleepType]
        try? await store.requestAuthorization(toShare: share, read: read)
    }

    /// Дублируем ночь в Здоровье, чтобы сон был виден другим приложениям.
    func saveSleep(_ summary: SleepSessionSummary) async {
        guard isAvailable else { return }
        let start = summary.sleepOnset ?? summary.bedTime
        guard summary.wakeTime > start else { return }

        let sample = HKCategorySample(
            type: sleepType,
            value: HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
            start: start,
            end: summary.wakeTime
        )
        try? await store.save(sample)
    }
}
