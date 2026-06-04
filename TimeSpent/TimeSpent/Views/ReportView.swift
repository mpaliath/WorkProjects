import SwiftUI

struct ReportView: View {
    @ObservedObject var taskManager: TaskManager
    @State private var tasks: [TaskEntry] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Time Report")
                .font(.title)
                .fontWeight(.bold)
                .padding(.bottom, 4)

            if tasks.isEmpty {
                Text("No tasks recorded yet.")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Table(tasks) {
                    TableColumn("Task") { task in
                        Text(task.name ?? "Unknown")
                            .fontWeight(.medium)
                    }
                    .width(min: 120, ideal: 180)

                    TableColumn("State") { task in
                        StateBadge(state: task.state ?? "ACTIVE")
                    }
                    .width(min: 80, ideal: 100)

                    TableColumn("Started") { task in
                        Text(formatDate(task.startedAt))
                            .font(.system(.body, design: .monospaced))
                    }
                    .width(min: 140, ideal: 160)

                    TableColumn("Time Spent") { task in
                        Text(formatDuration(task: task))
                            .font(.system(.body, design: .monospaced))
                    }
                    .width(min: 80, ideal: 100)
                }
            }
        }
        .padding(20)
        .onAppear {
            tasks = taskManager.fetchAllTasks()
        }
    }

    private func formatDate(_ date: Date?) -> String {
        guard let date = date else { return "—" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, HH:mm"
        return formatter.string(from: date)
    }

    private func formatDuration(task: TaskEntry) -> String {
        let interval = task.accumulatedTime
        let hours = Int(interval) / 3600
        let minutes = (Int(interval) % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
}
