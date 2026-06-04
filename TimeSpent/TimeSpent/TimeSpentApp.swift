import SwiftUI
import AppKit

@main
struct TimeSpentApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }

    init() {
        NSApplication.shared.setActivationPolicy(.accessory)
    }
}
