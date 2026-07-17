import SwiftUI

/// Дизайн-система «ночного неба»: палитра, карточки, кнопки.
/// Компилируется в оба таргета (iPhone и часы) — только чистый SwiftUI.

extension Color {
    /// Верх фона — почти чёрный синий.
    static let nightDeep = Color(red: 11 / 255, green: 16 / 255, blue: 38 / 255)
    /// Низ фона — глубокий индиго.
    static let nightIndigo = Color(red: 30 / 255, green: 27 / 255, blue: 75 / 255)
    /// Основной акцент — фиолетовый.
    static let accentViolet = Color(red: 139 / 255, green: 92 / 255, blue: 246 / 255)
    /// Тёмный край акцентного градиента.
    static let accentVioletDeep = Color(red: 109 / 255, green: 40 / 255, blue: 217 / 255)
    /// «Луна» — тёплый жёлтый для будильника и подсветок.
    static let moonYellow = Color(red: 252 / 255, green: 211 / 255, blue: 77 / 255)
    /// Успех/качество — тёплый зелёный.
    static let successGreen = Color(red: 74 / 255, green: 222 / 255, blue: 128 / 255)
    /// Бирюза графика качества.
    static let qualityTeal = Color(red: 45 / 255, green: 212 / 255, blue: 191 / 255)
    /// Заливка карточек поверх градиента.
    static let cardFill = Color.white.opacity(0.07)
}

extension LinearGradient {
    /// Полноэкранный фон приложения.
    static let nightSky = LinearGradient(
        colors: [.nightDeep, .nightIndigo],
        startPoint: .top,
        endPoint: .bottom
    )

    /// Заливка главных кнопок и дуги сна.
    static let violet = LinearGradient(
        colors: [.accentViolet, .accentVioletDeep],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

/// Карточка на ночном фоне: мягкая заливка + тонкая обводка.
private struct NightCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.cardFill, in: RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(.white.opacity(0.08), lineWidth: 1)
            )
    }
}

extension View {
    func nightCard() -> some View { modifier(NightCard()) }
}

/// Главная кнопка: градиент, скругление, лёгкое сжатие при нажатии.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(LinearGradient.violet, in: RoundedRectangle(cornerRadius: 16))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

/// Иконка в цветном круге — для карточек рекомендаций и списков.
struct CircledIcon: View {
    let systemName: String
    var color: Color = .accentViolet

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: 34, height: 34)
            .background(color.opacity(0.18), in: Circle())
    }
}
