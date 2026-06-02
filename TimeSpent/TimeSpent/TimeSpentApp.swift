import SwiftUI

@main
struct TimeSpentApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var taskManager = TaskManager()
    @StateObject private var unlockObserver = UnlockObserver()
    @State private var showReport = false
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(
                taskManager: taskManager,
                showChangeTask: .constant(false),
                showReport: $showReport
            )
        } label: {
            Text(taskManager.menuBarTitle)
        }

        Window("Change Task", id: "change-task") {
            ChangeTaskView(taskManager: taskManager, showReport: $showReport)
                .frame(minWidth: 400, minHeight: 350)
                .onReceive(NotificationCenter.default.publisher(for: .showChangeTaskWindow)) { _ in
                    NSApplication.shared.activate(ignoringOtherApps: true)
                }
        }
        .windowStyle(.titleBar)
        .windowResizability(.contentSize)

        Window("Time Report", id: "report") {
            ReportView(taskManager: taskManager)
                .frame(minWidth: 600, minHeight: 400)
        }
        .windowStyle(.titleBar)
        .windowResizability(.contentMinSize)
    }

    init() {
        // Hide dock icon - menu bar only app
        NSApplication.shared.setActivationPolicy(.accessory)
    }
}
