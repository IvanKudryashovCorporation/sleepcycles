#if DEBUG
import Foundation
import SwiftData
import SleepCore

/// Сидер демо-данных: 14 синтетических ночей, чтобы смотреть статистику
/// и рекомендации на симуляторе без реальных ночей с часами.
enum DebugSeeder {
    static func seed(context: ModelContext, nights: Int = 14) {
        var generator = SystemRandomNumberGenerator()
        let calendar = Calendar.current

        for daysAgo in 1...nights {
            guard let day = calendar.date(byAdding: .day, value: -daysAgo, to: .now) else { continue }

            let bedHour = Int.random(in: 22...25, using: &generator) // 22:00–01:00
            let bedMinute = Int.random(in: 0..<60, using: &generator)
            var bedComponents = calendar.dateComponents([.year, .month, .day], from: day)
            bedComponents.hour = bedHour % 24
            bedComponents.minute = bedMinute
            guard var bedTime = calendar.date(from: bedComponents) else { continue }
            if bedHour < 24 {
                bedTime = calendar.date(byAdding: .day, value: -1, to: bedTime) ?? bedTime
            }

            let onset = bedTime.addingTimeInterval(Double(Int.random(in: 8...35, using: &generator)) * 60)
            let cycles = Int.random(in: 3...6, using: &generator)
            let wake = onset.addingTimeInterval(Double(cycles) * 90 * 60)

            let summary = SleepSessionSummary(
                bedTime: bedTime,
                sleepOnset: onset,
                wakeTime: wake,
                targetWake: wake,
                cyclesSlept: cycles,
                alarmReason: .cycleBoundary,
                // Корреляция для правила рекомендаций: длинные ночи оцениваются выше.
                qualityRating: cycles >= 5
                    ? Int.random(in: 4...5, using: &generator)
                    : Int.random(in: 2...4, using: &generator),
                restedness: cycles >= 5 ? .rested : .partial,
                interruptions: Int.random(in: 0...2, using: &generator)
            )
            context.insert(SleepSessionRecord(summary: summary))
        }
        try? context.save()
    }
}
#endif
