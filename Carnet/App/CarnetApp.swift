import SwiftUI

@main @MainActor
struct CarnetApp: App {
    @State private var launch: Launch
    @State private var steps = StepCounter()

    init() { _launch = State(initialValue: Launch.run(file: .standard())) }

    var body: some Scene {
        WindowGroup {
            Group {
                switch launch {
                case .ready(let store, let recovered):
                    RootView(store: store, steps: steps, recovered: recovered)
                case .blocked(let message):
                    BlockedView(message: message) { launch = .restart(file: .standard(), with: $0) }
                }
            }
            .preferredColorScheme(.light)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
    }
}
