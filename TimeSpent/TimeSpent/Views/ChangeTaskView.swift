import SwiftUI

struct ChangeTaskView: View {
    @ObservedObject var taskManager: TaskManager
    @Binding var showReport: Bool
    @Environment(\.openWindow) private var openWindow
    @State private var newTaskName: String = ""
    @State private var inactiveTasks: [TaskEntry] = []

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

            // Action buttons
            HStack(spacing: 12) {
                Button(action: markComplete) {
                    Label("Mark Complete", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .disabled(taskManager.currentTask?.name == "IDLE")

                Button(action: openReport) {
                    Label("View Report", systemImage: "chart.bar.doc.horizontal")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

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
                                        Text("paused")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                                    .background(Color.blue.opacity(0.05))
                                    .cornerRadius(6)
                                }
                                .buttonStyle(.plain)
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
            inactiveTasks = taskManager.fetchInactiveTasks()
        }
    }

    private func markComplete() {
        taskManager.markCurrentComplete()
        inactiveTasks = taskManager.fetchInactiveTasks()
    }

    private func switchToNew() {
        let name = newTaskName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        taskManager.switchTask(to: name)
        newTaskName = ""
        inactiveTasks = taskManager.fetchInactiveTasks()
    }

    private func resumeTask(_ task: TaskEntry) {
        taskManager.resumeTask(task)
        inactiveTasks = taskManager.fetchInactiveTasks()
    }

    private func openReport() {
        openWindow(id: "report")
    }
}
