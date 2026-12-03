import KairoEmulation
import SwiftUI

@main
struct KairoApp: App {
    init() {
        CoreLog.sendToSystemLog()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
