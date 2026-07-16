import Foundation

/// Одна рекомендация по сну, готовая к показу в UI.
public struct Recommendation: Codable, Equatable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case sleepDebt      // недосып — сколько спать сегодня и во сколько лечь
        case consistency    // нестабильное время отбоя
        case qualityCycles  // оптимальное число циклов по оценкам качества
        case keepTracking   // данных пока мало
    }

    /// Стабильный id: по типу правила (одно правило — максимум одна карточка).
    public var id: String { kind.rawValue }
    public let kind: Kind
    public let title: String
    public let message: String

    public init(kind: Kind, title: String, message: String) {
        self.kind = kind
        self.title = title
        self.message = message
    }
}
