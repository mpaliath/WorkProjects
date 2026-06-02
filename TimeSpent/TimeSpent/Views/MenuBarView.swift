import SwiftUI

struct MenuBarView: View {
    @ObservedObject var taskManager: TaskManager
    @Binding var showChangeTask: Bool
    @Binding var showReport: Bool
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Current: \(taskManager.currentTask?.name ?? "IDLE")")
                .font(.headline)
            Text("Elapsed: \(taskManager.formattedElapsed)")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)

        Divider()

        Button("Change Task…") {
            openWindow(id: "change-task")
            NSApplication.shared.activate(ignoringOtherApps: true)
        }
        .keyboardShortcut("t", modifiers: .command)

        Button("View Report…") {
            openWindow(id: "report")
            NSApplication.shared.activate(ignoringOtherApps: true)
        }
        .keyboardShortcut("r", modifiers: .command)

        Divider()

        Button("Quit TimeSpent") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q", modifiers: .command)
    }
}
