import SwiftUI
import ServiceManagement

enum MenuBarTab: String, CaseIterable {
    case tasks = "Tasks"
    case report = "Report"
}

struct MenuBarView: View {
    @ObservedObject var taskManager: TaskManager
    @State private var selectedTab: MenuBarTab = .tasks
    @State private var newTaskName: String = ""
    @State private var inactiveTasks: [TaskEntry] = []
    @State private var completedTasks: [TaskEntry] = []
    @State private var allTasks: [TaskEntry] = []
    @State private var taskToDelete: TaskEntry?
    @State private var showDeleteConfirmation: Bool = false
    @State private var autoStartEnabled: Bool = SMAppService.mainApp.status == .enabled

    var body: some View {
        VStack(spacing: 0) {
            // Current task header
            currentTaskHeader

            Divider()

            // Tab picker
            Picker("", selection: $selectedTab) {
                ForEach(MenuBarTab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            // Tab content
            switch selectedTab {
            case .tasks:
                tasksContent
            case .report:
                reportContent
            }

            Divider()

            // Footer
            HStack {
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
                .font(.caption)

                Spacer()

                Button(action: toggleAutoStart) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(autoStartEnabled ? Color.green : Color.red)
                            .frame(width: 6, height: 6)
                        Text("Start at Login")
                    }
                }
                .buttonStyle(.plain)
                .foregroundColor(autoStartEnabled ? .primary : .secondary)
                .font(.caption)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .frame(width: 340, height: 420)
        .clipped()
        .onAppear { reloadTasks() }
        .alert("Delete Task", isPresented: $showDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                if let task = taskToDelete {
                    confirmDeleteTask(task)
                }
            }
            Button("Cancel", role: .cancel) {
                taskToDelete = nil
            }
        } message: {
            Text("This task has tracked time. Are you sure you want to delete it?")
        }
    }

    // MARK: - Current Task Header

    private var currentTaskHeader: some View {
        VStack(spacing: 8) {
            
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Current Task")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(taskManager.currentTask?.name ?? "IDLE")
                        .font(.headline)
                        .lineLimit(1)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Elapsed")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(taskManager.formattedElapsed)
                        .font(.headline)
                        .monospacedDigit()
                }
            }
            
            Button(action: markComplete) {
                Label("Mark Complete", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .disabled(taskManager.currentTask?.name == "IDLE" || taskManager.showCompletionFlash)
            .opacity(taskManager.currentTask?.name != "IDLE" || taskManager.showCompletionFlash ? 1 : 0)

        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    // MARK: - Tasks Tab

    private var tasksContent: some View {
        VStack(spacing: 10) {
            // New task input
            HStack(spacing: 6) {
                TextField("New task name…", text: $newTaskName)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(switchToNew)

                Button("Start", action: switchToNew)
                    .buttonStyle(.borderedProminent)
                    .disabled({
                        let name = newTaskName.trimmingCharacters(in: .whitespaces)
                        return name.isEmpty || name.uppercased() == "IDLE"
                    }())
            }
            .padding(.horizontal, 12)

            // All tasks in one list: paused first, then completed
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(inactiveTasks, id: \.id) { task in
                        taskRow(task, icon: "play.circle", color: .blue) {
                            resumeTask(task)
                        }
                    }
                    ForEach(completedTasks, id: \.id) { task in
                        taskRow(task, icon: "checkmark.circle.fill", color: .green) {
                            newTaskName = task.name ?? ""
                        }
                    }
                }
                .padding(.horizontal, 12)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
    }

    // MARK: - Report Tab

    private var reportContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            if allTasks.isEmpty {
                Text("No tasks recorded yet.")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 2) {
                        // Header
                        HStack {
                            Text("Task")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text("State")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(width: 70)
                            Text("Time")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(width: 80, alignment: .trailing)
                        }
                        .padding(.horizontal, 12)
                        .padding(.bottom, 4)

                        Divider()

                        ForEach(allTasks, id: \.id) { task in
                            HStack {
                                Text(task.name ?? "Unknown")
                                    .font(.system(.body, design: .default))
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                StateBadge(state: task.state ?? "ACTIVE")
                                    .frame(width: 70)
                                Text(formattedTime(task.accumulatedTime))
                                    .font(.system(.caption, design: .monospaced))
                                    .frame(width: 80, alignment: .trailing)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 8)
        .frame(minHeight: 200, maxHeight: 350)
        .onChange(of: selectedTab) { _ in
            if selectedTab == .report {
                allTasks = taskManager.fetchAllTasks()
            }
        }
    }

    // MARK: - Helpers

    private func taskRow(_ task: TaskEntry, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .foregroundColor(color)
                    .font(.system(size: 12))
                Text(task.name ?? "Unknown")
                    .lineLimit(1)
                    .font(.system(size: 12))
                Spacer()
                Text(formattedTime(task.accumulatedTime))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(color.opacity(0.05))
            .cornerRadius(5)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) { deleteTask(task) } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private func reloadTasks() {
        inactiveTasks = taskManager.fetchInactiveTasks()
        completedTasks = taskManager.fetchCompletedTasks()
        allTasks = taskManager.fetchAllTasks()
    }

    private func markComplete() {
        taskManager.markCurrentComplete()
        reloadTasks()
    }

    private func switchToNew() {
        let name = newTaskName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty, name.uppercased() != "IDLE" else { return }
        taskManager.switchTask(to: name)
        newTaskName = ""
        reloadTasks()
    }

    private func resumeTask(_ task: TaskEntry) {
        taskManager.resumeTask(task)
        reloadTasks()
    }

    private func deleteTask(_ task: TaskEntry) {
        if task.accumulatedTime > 0 {
            taskToDelete = task
            showDeleteConfirmation = true
        } else {
            confirmDeleteTask(task)
        }
    }

    private func confirmDeleteTask(_ task: TaskEntry) {
        taskManager.deleteTask(task)
        taskToDelete = nil
        reloadTasks()
    }

    private func toggleAutoStart() {
        do {
            if autoStartEnabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
            autoStartEnabled = SMAppService.mainApp.status == .enabled
        } catch {
            print("Failed to toggle auto-start: \(error)")
        }
    }

    private func formattedTime(_ time: Double) -> String {
        let hours = Int(time) / 3600
        let minutes = (Int(time) % 3600) / 60
        let seconds = Int(time) % 60
        if hours > 0 {
            return String(format: "%dh %02dm %02ds", hours, minutes, seconds)
        }
        return String(format: "%dm %02ds", minutes, seconds)
    }
}

struct StateBadge: View {
    let state: String

    var body: some View {
        Text(state)
            .font(.system(size: 9, weight: .semibold))
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(backgroundColor)
            .foregroundColor(foregroundColor)
            .cornerRadius(3)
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
