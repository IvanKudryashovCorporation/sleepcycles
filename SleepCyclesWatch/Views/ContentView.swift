import SwiftUI

/// Корневой экран часов: показывает то, что соответствует состоянию ночи.
struct ContentView: View {
    @EnvironmentObject private var sessionManager: SleepSessionManager

    var body: some View {
        switch sessionManager.state {
        case .idle:
            StartSleepView()
        case .tracking:
            SleepingView()
        case .alarming:
            AlarmView()
        case .survey:
            QuickSurveyView()
        }
    }
}
