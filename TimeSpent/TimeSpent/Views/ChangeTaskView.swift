import SwiftUI

struct ChangeTaskView: View {
    @ObservedObject var taskManager: TaskManager
    @Binding var showReport: Bool
    @Environment(\.openWindow) private var openWindow
    @State private var newTaskName: String = ""
    @State private var inactiveTasks: [TaskEntry] = []
    @State private var completedTasks: [TaskEntry] = []
    @State private var taskToDelete: TaskEntry?
    @State private var showDeleteConfirmation: Bool = false

    var body: some View {
        VStack(spacing: 20) {
            // Current task info
            GroupBox {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Current Task")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(taskManager.currentTask?.name ?? "IDLE")
                            .font(.title2)
                            .fontWeight(.semibold)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Elapsed")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(taskManager.formattedElapsed)
                            .font(.title2)
                            .fontWeight(.semibold)
                            .monospacedDigit()
                    }
                }
                .padding(.vertical, 4)
            }

            // Action button
            Button(action: markComplete) {
                Label("Mark Complete", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .disabled(taskManager.currentTask?.name == "IDLE")

            Divider()

            // Switch task section
            VStack(alignment: .leading, spacing: 12) {
                Text("Switch Task")
                    .font(.headline)

                HStack {
                    TextField("New task name…", text: $newTaskName)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit(switchToNew)

                    Button("Start", action: switchToNew)
                        .buttonStyle(.borderedProminent)
                        .disabled(newTaskName.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                if !inactiveTasks.isEmpty {
                    Text("Resume a paused task:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    ScrollView {
                        VStack(spacing: 4) {
                            ForEach(inactiveTasks, id: \.id) { task in
                                Button(action: { resumeTask(task) }) {
                                    HStack {
                                        Image(systemName: "play.circle")
                                            .foregroundColor(.blue)
                                        Text(task.name ?? "Unknown")
                                            .fontWeight(.medium)
                                        Spacer()
                                        Text(formattedTime(task.accumulatedTime))
                                            .font(.caption)
                                            .monospacedDigit()
                                            .foregroundColor(.secondary)
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                                    .background(Color.blue.opacity(0.05))
                                    .cornerRadius(6)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button(role: .destructive, action: { deleteTask(task) }) {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                    .frame(maxHeight: 150)
                }
            }

            // Completed tasks section
            if !completedTasks.isEmpty {
                Divider()

                VStack(alignment: .leading, spacing: 12) {
                    Text("Completed Tasks")
                        .font(.headline)

                    ScrollView {
                        VStack(spacing: 4) {
                            ForEach(completedTasks, id: \.id) { task in
                                Button(action: { newTaskName = task.name ?? "" }) {
                                    HStack {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(.green)
                                        Text(task.name ?? "Unknown")
                                            .fontWeight(.medium)
                                        Spacer()
                                        Text(formattedTime(task.accumulatedTime))
                                            .font(.caption)
                                            .monospacedDigit()
                                            .foregroundColor(.secondary)
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                                    .background(Color.green.opacity(0.05))
                                    .cornerRadius(6)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button(role: .destructive, action: { deleteTask(task) }) {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                    .frame(maxHeight: 150)
                }
            }

            Spacer()
        }
        .padding(20)
        .onAppear {
            reloadTasks()
        }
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

    private func reloadTasks() {
        inactiveTasks = taskManager.fetchInactiveTasks()
        completedTasks = taskManager.fetchCompletedTasks()
    }

    private func markComplete() {
        taskManager.markCurrentComplete()
        reloadTasks()
    }

    private func switchToNew() {
        let name = newTaskName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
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

    private func formattedTime(_ time: Double) -> String {
        let hours = Int(time) / 3600
        let minutes = (Int(time) % 3600) / 60
        if hours > 0 {
            return String(format: "%dh %02dm", hours, minutes)
        }
        return "\(minutes)m"
    }
}
