import SwiftUI

@main
struct TimeSpentApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var taskManager = TaskManager()

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(taskManager: taskManager)
        } label: {
            Text(taskManager.menuBarTitle)
        }
        .menuBarExtraStyle(.window)
    }

    init() {
        // Hide dock icon - menu bar only app
        NSApplication.shared.setActivationPolicy(.accessory)
    }
}
