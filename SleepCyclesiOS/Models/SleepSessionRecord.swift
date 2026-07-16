import Foundation
import SwiftData
import SleepCore

/// Запись ночи в SwiftData. Хранение — на iPhone; часы передают `SleepSessionSummary`,
/// который конвертируется сюда и обратно.
/// Примечание: `.unique` придётся убрать при включении CloudKit (он не поддерживает
/// уникальные ограничения) — дедупликация уже делается вручную в PhoneConnectivityManager.
@Model
final class SleepSessionRecord {
    @Attribute(.unique) var id: UUID
    var bedTime: Date
    var sleepOnset: Date?
    var wakeTime: Date
    var targetWake: Date?
    var cyclesSlept: Int
    var alarmReasonRaw: String?
    var qualityRating: Int?
    var restednessRaw: String?
    var note: String?
    var interruptions: Int

    init(summary: SleepSessionSummary) {
        id = summary.id
        bedTime = summary.bedTime
        sleepOnset = summary.sleepOnset
        wakeTime = summary.wakeTime
        targetWake = summary.targetWake
        cyclesSlept = summary.cyclesSlept
        alarmReasonRaw = summary.alarmReason?.rawValue
        qualityRating = summary.qualityRating
        restednessRaw = summary.restedness?.rawValue
        note = summary.note
        interruptions = summary.interruptions
    }

    var summary: SleepSessionSummary {
        SleepSessionSummary(
            id: id,
            bedTime: bedTime,
            sleepOnset: sleepOnset,
            wakeTime: wakeTime,
            targetWake: targetWake,
            cyclesSlept: cyclesSlept,
            alarmReason: alarmReasonRaw.flatMap(AlarmDecision.Reason.init),
            qualityRating: qualityRating,
            restedness: restednessRaw.flatMap(Restedness.init),
            note: note,
            interruptions: interruptions
        )
    }

    /// Полный утренний опрос ещё не пройден (быстрая оценка с часов не считается).
    var needsSurvey: Bool { restednessRaw == nil }

    var restedness: Restedness? {
        get { restednessRaw.flatMap(Restedness.init) }
        set { restednessRaw = newValue?.rawValue }
    }
}
