import SwiftUI

/// Онбординг: три экрана «как это работает» + запрос разрешений по кнопке «Начать».
struct OnboardingView: View {
    let onFinish: () -> Void
    @State private var page = 0

    private struct Page {
        let icon: String
        let title: String
        let text: String
    }

    private let pages = [
        Page(
            icon: "moon.stars.fill",
            title: "Сон идёт циклами",
            text: "Каждые ~90 минут мозг проходит цикл сна. Просыпаться в конце цикла — легко, посередине — тяжело. SleepCycles будит только в конце цикла."
        ),
        Page(
            icon: "applewatch",
            title: "Часы всё сделают сами",
            text: "Наденьте Apple Watch и нажмите «Сплю» перед сном. Часы по пульсу и движению поймут, когда вы уснули, и посчитают циклы именно от этого момента."
        ),
        Page(
            icon: "chart.line.uptrend.xyaxis",
            title: "Статистика и советы",
            text: "Каждое утро — пара вопросов о сне. Приложение накопит статистику и подскажет, сколько циклов вам нужно и во сколько сегодня лечь."
        ),
    ]

    var body: some View {
        VStack {
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { index in
                    VStack(spacing: 24) {
                        Image(systemName: pages[index].icon)
                            .font(.system(size: 72))
                            .foregroundStyle(.indigo)
                        Text(pages[index].title)
                            .font(.title.bold())
                            .multilineTextAlignment(.center)
                        Text(pages[index].text)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button {
                if page < pages.count - 1 {
                    withAnimation { page += 1 }
                } else {
                    onFinish()
                }
            } label: {
                Text(page < pages.count - 1 ? "Дальше" : "Начать")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding()
        }
    }
}
