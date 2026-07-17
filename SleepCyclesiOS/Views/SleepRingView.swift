import SwiftUI
import SleepCore

/// Циферблат-кольцо ночи: 24-часовая шкала, дуга сна от отбоя до подъёма,
/// поверх — жёлтая дуга окна будильника, маркеры луны (отбой) и колокольчика (цель).
/// В центре — целевое время и рекомендованный отбой.
struct SleepRingView: View {
    let preferences: UserPreferences

    private let ringSize: CGFloat = 260
    private let ringWidth: CGFloat = 16

    var body: some View {
        let now = Date.now
        let targetWake = preferences.nextTargetWake(after: now)
        let bedtime = preferences.recommendedBedtime(now: now)
        let windowStart = targetWake.addingTimeInterval(-TimeInterval(preferences.earlyWindowMinutes * 60))
        let windowEnd = targetWake.addingTimeInterval(TimeInterval(preferences.lateWindowMinutes * 60))

        return ZStack {
            // Фоновая шкала суток
            Circle()
                .stroke(Color.white.opacity(0.08), style: StrokeStyle(lineWidth: ringWidth))

            if preferences.useCycleCountMode {
                // Режим «N циклов»: дуга длительности, закреплённая сверху
                arc(
                    fraction: cycleModeFraction,
                    startDegrees: 0,
                    style: StrokeStyle(lineWidth: ringWidth, lineCap: .round),
                    shape: AnyShapeStyle(LinearGradient.violet)
                )
            } else {
                // Дуга ночи: отбой → подъём
                arc(
                    fraction: fractionBetween(bedtime, targetWake),
                    startDegrees: dayDegrees(bedtime),
                    style: StrokeStyle(lineWidth: ringWidth, lineCap: .round),
                    shape: AnyShapeStyle(LinearGradient.violet)
                )
                // Окно будильника поверх — тоньше и жёлтым
                arc(
                    fraction: fractionBetween(windowStart, windowEnd),
                    startDegrees: dayDegrees(windowStart),
                    style: StrokeStyle(lineWidth: 6, lineCap: .round),
                    shape: AnyShapeStyle(Color.moonYellow)
                )
                marker("moon.fill", background: .accentViolet, at: dayFraction(bedtime))
                marker("bell.fill", background: .moonYellow, at: dayFraction(targetWake))
            }

            // Центр
            VStack(spacing: 6) {
                if preferences.useCycleCountMode {
                    Text("\(preferences.cycleCount) циклов")
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                    Text("≈ \(SleepFormat.hoursMinutes(Double(preferences.cycleCount) * preferences.cycleLength))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    Text(SleepFormat.timeText(targetWake))
                        .font(.system(size: 52, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .minimumScaleFactor(0.6)
                    Label("лечь до \(SleepFormat.timeText(bedtime))", systemImage: "moon.fill")
                        .font(.footnote)
                        .foregroundStyle(Color.moonYellow)
                }
            }
            .padding(.horizontal, 36)
        }
        .frame(width: ringSize, height: ringSize)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText(bedtime: bedtime, targetWake: targetWake,
                                              windowStart: windowStart, windowEnd: windowEnd))
    }

    // MARK: - Геометрия

    /// Доля суток для момента времени: 0 — полночь, 0.5 — полдень.
    private func dayFraction(_ date: Date) -> Double {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        return Double((components.hour ?? 0) * 60 + (components.minute ?? 0)) / 1440
    }

    private func dayDegrees(_ date: Date) -> Double { dayFraction(date) * 360 }

    /// Длина дуги от `start` до `end` как доля суток (с переходом через полночь).
    private func fractionBetween(_ start: Date, _ end: Date) -> Double {
        var f = dayFraction(end) - dayFraction(start)
        if f < 0 { f += 1 }
        return f
    }

    private var cycleModeFraction: Double {
        min(Double(preferences.cycleCount) * preferences.cycleLength / (24 * 3600), 1)
    }

    /// Дуга по кольцу: trim от нуля + поворот. Circle().trim идёт по часовой
    /// от «3 часов», поэтому −90° переносит старт наверх (на полночь шкалы).
    private func arc(
        fraction: Double,
        startDegrees: Double,
        style: StrokeStyle,
        shape: AnyShapeStyle
    ) -> some View {
        Circle()
            .trim(from: 0, to: fraction)
            .stroke(shape, style: style)
            .rotationEffect(.degrees(startDegrees - 90))
    }

    /// Маркер на кольце (луна/колокольчик) в позиции доли суток.
    private func marker(_ systemName: String, background: Color, at fraction: Double) -> some View {
        let angle = fraction * 2 * .pi
        let radius = ringSize / 2
        return Image(systemName: systemName)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(Color.nightDeep)
            .frame(width: 28, height: 28)
            .background(background, in: Circle())
            .offset(x: sin(angle) * radius, y: -cos(angle) * radius)
    }

    private func accessibilityText(
        bedtime: Date, targetWake: Date, windowStart: Date, windowEnd: Date
    ) -> String {
        if preferences.useCycleCountMode {
            return "Будильник через \(preferences.cycleCount) циклов сна после засыпания, примерно "
                + SleepFormat.hoursMinutes(Double(preferences.cycleCount) * preferences.cycleLength)
        }
        return "Подъём около \(SleepFormat.timeText(targetWake)). "
            + "Рекомендованный отбой \(SleepFormat.timeText(bedtime)). "
            + "Будильник прозвонит между \(SleepFormat.timeText(windowStart)) "
            + "и \(SleepFormat.timeText(windowEnd))."
    }
}
