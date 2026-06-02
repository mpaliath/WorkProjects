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
                        Text(formatDuration(start: task.startedAt, end: task.endedAt, state: task.state))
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

    private func formatDuration(start: Date?, end: Date?, state: String?) -> String {
        guard let start = start else { return "—" }
        let endDate = end ?? (state == TaskState.active.rawValue ? Date() : start)
        let interval = endDate.timeIntervalSince(start)
        let hours = Int(interval) / 3600
        let minutes = (Int(interval) % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
}

struct StateBadge: View {
    let state: String

    var body: some View {
        Text(state)
            .font(.caption)
            .fontWeight(.semibold)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(backgroundColor)
            .foregroundColor(foregroundColor)
            .cornerRadius(4)
    }

    private var backgroundColor: Color {
        switch state {
        case TaskState.active.rawValue: return .green.opacity(0.15)
        case TaskState.inactive.rawValue: return .orange.opacity(0.15)
        case TaskState.completed.rawValue: return .blue.opacity(0.15)
        default: return .gray.opacity(0.15)
        }
    }

    private var foregroundColor: Color {
        switch state {
        case TaskState.active.rawValue: return .green
        case TaskState.inactive.rawValue: return .orange
        case TaskState.completed.rawValue: return .blue
        default: return .gray
        }
    }
}
