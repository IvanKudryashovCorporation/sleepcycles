import SwiftUI

/// Онбординг: три экрана «как это работает» + запрос разрешений по кнопке «Начать».
struct OnboardingView: View {
    let onFinish: () -> Void
    @State private var page = 0

    private struct Page {
        let icon: String
        let iconColor: Color
        let title: String
        let text: String
    }

    private let pages = [
        Page(
            icon: "moon.stars.fill",
            iconColor: .accentViolet,
            title: "Сон идёт циклами",
            text: "Каждые ~90 минут мозг проходит цикл сна. Просыпаться в конце цикла — легко, посередине — тяжело. SleepCycles будит только в конце цикла."
        ),
        Page(
            icon: "applewatch",
            iconColor: .successGreen,
            title: "Часы всё сделают сами",
            text: "Наденьте Apple Watch и нажмите «Сплю» перед сном. Часы по пульсу и движению поймут, когда вы уснули, и посчитают циклы именно от этого момента."
        ),
        Page(
            icon: "chart.line.uptrend.xyaxis",
            iconColor: .qualityTeal,
            title: "Статистика и советы",
            text: "Каждое утро — пара вопросов о сне. Приложение накопит статистику и подскажет, сколько циклов вам нужно и во сколько сегодня лечь."
        ),
    ]

    var body: some View {
        ZStack {
            LinearGradient.nightSky.ignoresSafeArea()

            VStack {
                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { index in
                        VStack(spacing: 26) {
                            Image(systemName: pages[index].icon)
                                .font(.system(size: 76))
                                .foregroundStyle(pages[index].iconColor)
                                .shadow(color: pages[index].iconColor.opacity(0.55), radius: 28)
                            Text(pages[index].title)
                                .font(.system(.title, design: .rounded).bold())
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

                Button(page < pages.count - 1 ? "Дальше" : "Начать") {
                    if page < pages.count - 1 {
                        withAnimation { page += 1 }
                    } else {
                        onFinish()
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            }
        }
        .preferredColorScheme(.dark)
    }
}
