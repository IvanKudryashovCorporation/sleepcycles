import Foundation
import SleepCore

/// Сообщения между iPhone и часами поверх WCSession.
/// Настройки летят через `updateApplicationContext` (часы всегда видят последнюю версию),
/// итоги ночи — через `transferUserInfo` (надёжная очередь: доедет, когда телефон рядом).
enum WCPayloadType: String {
    case preferences
    case nightStarted   // часы: ночь началась → телефон ставит резервный будильник
    case nightCancelled // часы: пользователь отменил ночь → телефон снимает резерв
    case nightResult
}

/// Итог ночи, отправляемый с часов на телефон.
struct NightResultPayload: Codable {
    var version = 1
    var summary: SleepSessionSummary
}

/// Уведомление о старте ночи: телефон ставит резервное уведомление на target + 5 минут
/// на случай, если часы разрядятся или сессию убьёт система.
struct NightStartPayload: Codable {
    var version = 1
    /// Целевое время подъёма; `nil` в режиме «N циклов» (резерв не ставим — цель неизвестна).
    var targetWake: Date?
}

enum WCCodec {
    private static let typeKey = "type"
    private static let dataKey = "data"

    static func dictionary<T: Encodable>(_ value: T, type: WCPayloadType) throws -> [String: Any] {
        [typeKey: type.rawValue, dataKey: try JSONEncoder().encode(value)]
    }

    static func payloadType(of dictionary: [String: Any]) -> WCPayloadType? {
        (dictionary[typeKey] as? String).flatMap(WCPayloadType.init)
    }

    static func decode<T: Decodable>(_ type: T.Type, from dictionary: [String: Any]) -> T? {
        guard let data = dictionary[dataKey] as? Data else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
