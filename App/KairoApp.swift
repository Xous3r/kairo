import KairoEmulation
import SwiftUI
import UIKit

@main
struct KairoApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        CoreLog.sendToSystemLog()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

/// Solo para decir qué orientaciones acepta la app: las de `OrientationLock`.
@MainActor
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        OrientationLock.mask
    }
}
