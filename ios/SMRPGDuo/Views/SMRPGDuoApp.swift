import SwiftUI

@main
struct SMRPGDuoApp: App {
    @State private var session = EmulatorSession()

    var body: some Scene {
        WindowGroup {
            RootView(session: session)
                .preferredColorScheme(.dark)
        }
    }
}
