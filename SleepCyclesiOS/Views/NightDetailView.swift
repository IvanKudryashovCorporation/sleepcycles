import SwiftUI
import SleepCore

/// Детали одной ночи: полоса «засыпание → сон», времена, циклы, опрос.
/// Показывает ровно то, что реально измерено — без выдуманных фаз.
struct NightDetailView: View {
    let session: SleepSessionRecord
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient.nightSky.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        timelineCard
                        detailsCard
                        if session.qualityRating != nil || session.restedness != nil || session.note != nil {
                            surveyCard
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle(session.wakeTime.formatted(.dateTime.day().month(.wide)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
            .preferredColorScheme(.dark)
            .tint(.accentViolet)
        }
    }

    // MARK: - Полоса ночи

    private var timelineCard: some View {
        let summary = session.summary
        let total = max(summary.wakeTime.timeIntervalSince(summary.bedTime), 60)
        let fallingAsleep = (summary.sleepOnset ?? summary.bedTime)
            .timeIntervalSince(summary.bedTime)
        let fallingFraction = min(max(fallingAsleep / total, 0), 1)

        return VStack(alignment: .leading, spacing: 10) {
            Text("Ночь")
                .font(.headline)

            GeometryReader { geometry in
                HStack(spacing: 2) {
                    if fallingFraction > 0.01 {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.white.opacity(0.15))
                            .frame(width: geometry.size.width * fallingFraction)
                    }
                    RoundedRectangle(cornerRadius: 6)
                        .fill(LinearGradient.violet)
                }
            }
            .frame(height: 22)

            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Отбой")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(SleepFormat.timeText(session.bedTime))
                        .font(.footnote.weight(.semibold))
                        .monospacedDigit()
                }
                Spacer()
                if let onset = session.sleepOnset {
                    VStack(spacing: 1) {
                        Text("Уснули")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(SleepFormat.timeText(onset))
                            .font(.footnote.weight(.semibold))
                            .monospacedDigit()
                    }
                    Spacer()
                }
                VStack(alignment: .trailing, spacing: 1) {
                    Text("Подъём")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(SleepFormat.timeText(session.wakeTime))
                        .font(.footnote.weight(.semibold))
                        .monospacedDigit()
                }
            }
        }
        .nightCard()
        .accessibilityElement(children: .combine)
    }

    // MARK: - Показатели

    private var detailsCard: some View {
        VStack(spacing: 0) {
            row("Проспали", value: SleepFormat.hoursMinutes(session.summary.sleepDuration))
            divider
            row("Циклов сна", value: "\(session.cyclesSlept)")
            if session.interruptions > 0 {
                divider
                row("Пробуждений за ночь", value: "\(session.interruptions)")
            }
            divider
            row("Будильник", value: alarmReasonText)
        }
        .nightCard()
    }

    private var alarmReasonText: String {
        switch session.summary.alarmReason {
        case .cycleBoundary: "в конце цикла — оптимально"
        case .fallbackTargetTime: "ровно в целевое время"
        case .cycleCountReached: "после заданных циклов"
        case .minimumOneCycle: "через один цикл (поздний отбой)"
        case nil: "без будильника"
        }
    }

    // MARK: - Опрос

    private var surveyCard: some View {
        VStack(spacing: 0) {
            if let rating = session.qualityRating {
                row("Оценка сна", value: "\(MorningSurveyView.ratingEmoji[max(0, min(4, rating - 1))]) \(rating) / 5")
            }
            if let restedness = session.restedness {
                if session.qualityRating != nil { divider }
                row("Самочувствие", value: restednessText(restedness))
            }
            if let note = session.note {
                if session.qualityRating != nil || session.restedness != nil { divider }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Заметка")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(note)
                        .font(.subheadline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 10)
            }
        }
        .nightCard()
    }

    private func restednessText(_ restedness: Restedness) -> String {
        switch restedness {
        case .rested: "Выспался"
        case .partial: "Частично"
        case .tired: "Разбит"
        }
    }

    // MARK: - Вспомогательное

    private func row(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 10)
    }

    private var divider: some View {
        Divider().overlay(Color.white.opacity(0.08))
    }
}
