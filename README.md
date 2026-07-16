# SleepCycles — умный будильник по циклам сна

Приложение iPhone + Apple Watch: вы указываете примерное время подъёма, часы определяют момент
засыпания, приложение считает циклы сна (~90 минут) и будит вас в конце цикла, ближайшего к
целевому времени — в фазе лёгкого сна, когда просыпаться комфортнее всего. Утром — короткий
опрос, по которому копится статистика и выдаются рекомендации по сну.

## Требования

| Что | Зачем |
|---|---|
| Mac с Xcode 15.4+ | Код iOS/watchOS собирается только на macOS |
| [XcodeGen](https://github.com/yonaskolb/XcodeGen) | Генерирует `.xcodeproj` из `project.yml` (`brew install xcodegen`) |
| iPhone (iOS 17+) и Apple Watch (watchOS 10+, Series 6+) | Симулятор не отдаёт пульс и акселерометр — тестировать детекцию сна можно только на реальных устройствах |
| Apple ID | Бесплатного хватает для запуска на своих устройствах (включая HealthKit). Платный Developer Program ($99/год) нужен только для TestFlight |

## Сборка (на Mac)

```bash
brew install xcodegen
cd Sleep
xcodegen generate          # создаст SleepCycles.xcodeproj
open SleepCycles.xcodeproj
```

В Xcode:
1. Выберите проект → таргет **SleepCycles** → Signing & Capabilities → укажите свой **Team**.
   То же для таргета **SleepCyclesWatch**.
2. Замените bundle id `com.example.sleepcycles` на свой уникальный (в `project.yml`, затем
   `xcodegen generate` заново; watch-таргет должен остаться `<ваш id>.watchkitapp`).
3. Схема **SleepCycles** → запуск на iPhone (или симуляторе).
   Схема **SleepCyclesWatch** → запуск на часах (или парном симуляторе часов).

## Тесты ядра

Вся математика циклов, детекция сна и рекомендации — в чистом Swift-пакете без зависимостей:

```bash
cd SleepCore
swift test
```

## Структура

```
project.yml            — описание Xcode-проекта (XcodeGen)
SleepCore/             — Swift Package: чистая логика + unit-тесты
  Sources/SleepCore/
    Models/            — типы: сэмплы, сессии, настройки, рекомендации
    CycleCalculator    — математика циклов и выбор момента будильника
    SleepDetector      — детекция засыпания/пробуждения по пульсу и движению
    RecommendationEngine — правила рекомендаций (protocol, подменяем на AI позже)
    SleepStatistics    — агрегаты для графиков и правил
SleepCyclesiOS/        — iOS-приложение (SwiftUI, SwiftData, Swift Charts, HealthKit)
SleepCyclesWatch/      — watchOS-приложение (workout-сессия, датчики, будильник)
Shared/                — код обоих таргетов: payload-модели WCSession, настройки
docs/algorithm-spec.md — платформо-нейтральная спецификация алгоритмов (для будущих
                         портов на Garmin / Wear OS / Huawei / Xiaomi)
```

## Как это работает ночью

1. На iPhone или часах задаёте цель: «проснуться около 7:30» (или «проспать N циклов»).
2. Перед сном на часах нажимаете **«Сплю»** — стартует workout-сессия (фоновая работа всю ночь),
   часы раз в минуту считают активность (акселерометр) и пульс.
3. `SleepDetector` фиксирует момент засыпания: ≥10 минут без движения + пульс у ночного базового уровня.
4. `CycleCalculator` строит границы циклов от момента засыпания и выбирает ближайшую к цели
   в окне [-45; +20] минут. Если детекция не сработала — будильник ровно в целевое время.
5. В выбранный момент — нарастающая вибрация. Кнопки: «Встаю» / «+1 цикл».
   Страховки: smart-alarm-сессия на часах и резервное уведомление на iPhone (цель + 5 минут).
6. После подъёма — оценка сна одним тапом на часах, полный опрос на телефоне.
   Результат ночи уходит на iPhone (WCSession), сохраняется в SwiftData и в Здоровье.

## Дорожная карта

- [x] MVP: iOS + Apple Watch, локальное хранение
- [ ] CloudKit-синхронизация (после покупки Developer Program — включается флагом в `project.yml`)
- [ ] Тюнинг порогов детекции по реальным ночам
- [ ] AI-рекомендации (подмена `RuleBasedRecommendationEngine` через протокол)
- [ ] Другие платформы: Garmin (Monkey C), Wear OS/Samsung (Kotlin), Huawei, Xiaomi —
      алгоритмы портируются по `docs/algorithm-spec.md`, появится общий бэкенд и аккаунты
