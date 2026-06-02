import Foundation
import CoreData
import Combine
import AppKit

enum TaskState: String {
    case active = "ACTIVE"
    case inactive = "INACTIVE"
    case completed = "COMPLETED"
}

class TaskManager: ObservableObject {
    @Published var currentTask: TaskEntry?
    @Published var elapsedTime: TimeInterval = 0

    private let persistence: PersistenceController
    private var timer: Timer?
    private var cancellables = Set<AnyCancellable>()

    var menuBarTitle: String {
        guard let task = currentTask, let name = task.name else {
            return "IDLE · 0m"
        }
        return "\(name) · \(formattedElapsed)"
    }

    var formattedElapsed: String {
        let hours = Int(elapsedTime) / 3600
        let minutes = (Int(elapsedTime) % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }

    init(persistence: PersistenceController = .shared) {
        self.persistence = persistence
        loadOrCreateCurrentTask()
        startTimer()
    }

    private func loadOrCreateCurrentTask() {
        let context = persistence.container.viewContext
        let request: NSFetchRequest<TaskEntry> = TaskEntry.fetchRequest()
        request.predicate = NSPredicate(format: "state == %@", TaskState.active.rawValue)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TaskEntry.startedAt, ascending: false)]
        request.fetchLimit = 1

        if let existing = try? context.fetch(request).first {
            currentTask = existing
            updateElapsedTime()
        } else {
            createTask(name: "IDLE")
        }
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                self?.updateElapsedTime()
            }
        }
    }

    private func updateElapsedTime() {
        guard let startedAt = currentTask?.startedAt else {
            elapsedTime = 0
            return
        }
        elapsedTime = Date().timeIntervalSince(startedAt)
    }

    func createTask(name: String) {
        let context = persistence.container.viewContext
        let task = TaskEntry(context: context)
        task.id = UUID()
        task.name = name
        task.startedAt = Date()
        task.state = TaskState.active.rawValue
        currentTask = task
        persistence.save()
        updateElapsedTime()
    }

    func markCurrentComplete() {
        guard let task = currentTask else { return }
        task.state = TaskState.completed.rawValue
        task.endedAt = Date()
        persistence.save()
        createTask(name: "IDLE")
    }

    func switchTask(to name: String) {
        guard let task = currentTask else { return }
        task.state = TaskState.inactive.rawValue
        task.endedAt = Date()
        persistence.save()
        createTask(name: name)
    }

    func resumeTask(_ task: TaskEntry) {
        // Pause current task
        if let current = currentTask {
            current.state = TaskState.inactive.rawValue
            current.endedAt = Date()
        }

        // Create a new active entry for the resumed task
        let context = persistence.container.viewContext
        let newEntry = TaskEntry(context: context)
        newEntry.id = UUID()
        newEntry.name = task.name
        newEntry.startedAt = Date()
        newEntry.state = TaskState.active.rawValue
        currentTask = newEntry
        persistence.save()
        updateElapsedTime()
    }

    func fetchInactiveTasks() -> [TaskEntry] {
        let context = persistence.container.viewContext
        let request: NSFetchRequest<TaskEntry> = TaskEntry.fetchRequest()
        request.predicate = NSPredicate(format: "state == %@", TaskState.inactive.rawValue)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TaskEntry.endedAt, ascending: false)]

        // Deduplicate by name - only show unique task names
        guard let results = try? context.fetch(request) else { return [] }
        var seen = Set<String>()
        var unique = [TaskEntry]()
        for entry in results {
            if let name = entry.name, !seen.contains(name) {
                seen.insert(name)
                unique.append(entry)
            }
        }
        return unique
    }

    func fetchAllTasks() -> [TaskEntry] {
        let context = persistence.container.viewContext
        let request: NSFetchRequest<TaskEntry> = TaskEntry.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TaskEntry.startedAt, ascending: false)]
        return (try? context.fetch(request)) ?? []
    }
}
