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
    private var sessionStart: Date? // when current tracking session began
    private var isPaused: Bool = false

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
        setupScreenObservers()
    }

    // MARK: - Session Tracking

    /// Begin a new tracking session (app launch or screen unlock)
    func resumeTracking() {
        guard isPaused else { return }
        isPaused = false
        sessionStart = Date()
        startTimer()
    }

    /// Pause tracking (app quit or screen lock) - saves accumulated time
    func pauseTracking() {
        guard !isPaused else { return }
        isPaused = true
        flushSessionTime()
        timer?.invalidate()
        timer = nil
    }

    /// Flush the current session's elapsed time into CoreData's accumulatedTime
    private func flushSessionTime() {
        guard let task = currentTask, let start = sessionStart else { return }
        let sessionElapsed = Date().timeIntervalSince(start)
        task.accumulatedTime += sessionElapsed
        sessionStart = Date() // reset session start
        persistence.save()
    }

    // MARK: - Lifecycle

    private func loadOrCreateCurrentTask() {
        let context = persistence.container.viewContext
        let request: NSFetchRequest<TaskEntry> = TaskEntry.fetchRequest()
        request.predicate = NSPredicate(format: "state == %@", TaskState.active.rawValue)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TaskEntry.startedAt, ascending: false)]
        request.fetchLimit = 1

        if let existing = try? context.fetch(request).first {
            currentTask = existing
        } else {
            createTask(name: "IDLE")
        }
        // Start a fresh tracking session
        sessionStart = Date()
        isPaused = false
        updateElapsedTime()
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                self?.updateElapsedTime()
            }
        }
    }

    private func updateElapsedTime() {
        guard let task = currentTask else {
            elapsedTime = 0
            return
        }
        let stored = task.accumulatedTime
        let sessionElapsed = sessionStart.map { Date().timeIntervalSince($0) } ?? 0
        elapsedTime = stored + sessionElapsed
    }

    private func setupScreenObservers() {
        // Screen lock -> pause tracking
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(screenDidLock),
            name: NSNotification.Name("com.apple.screenIsLocked"),
            object: nil
        )
        // Screen unlock -> resume tracking
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(screenDidUnlock),
            name: NSNotification.Name("com.apple.screenIsUnlocked"),
            object: nil
        )
    }

    @objc private func screenDidLock() {
        DispatchQueue.main.async { [weak self] in
            self?.pauseTracking()
        }
    }

    @objc private func screenDidUnlock() {
        DispatchQueue.main.async { [weak self] in
            self?.resumeTracking()
        }
    }

    // MARK: - Task Actions

    func createTask(name: String) {
        let context = persistence.container.viewContext
        let task = TaskEntry(context: context)
        task.id = UUID()
        task.name = name
        task.startedAt = Date()
        task.accumulatedTime = 0
        task.state = TaskState.active.rawValue
        currentTask = task
        sessionStart = Date()
        persistence.save()
        updateElapsedTime()
    }

    func markCurrentComplete() {
        guard let task = currentTask else { return }
        flushSessionTime()
        task.state = TaskState.completed.rawValue
        task.endedAt = Date()
        persistence.save()
        createTask(name: "IDLE")
    }

    func switchTask(to name: String) {
        guard let task = currentTask else { return }
        flushSessionTime()
        task.state = TaskState.inactive.rawValue
        task.endedAt = Date()
        persistence.save()
        createTask(name: name)
    }

    func resumeTask(_ task: TaskEntry) {
        // Pause current task
        if let current = currentTask {
            flushSessionTime()
            current.state = TaskState.inactive.rawValue
            current.endedAt = Date()
        }

        // Create a new active entry for the resumed task
        let context = persistence.container.viewContext
        let newEntry = TaskEntry(context: context)
        newEntry.id = UUID()
        newEntry.name = task.name
        newEntry.startedAt = Date()
        newEntry.accumulatedTime = 0
        newEntry.state = TaskState.active.rawValue
        currentTask = newEntry
        sessionStart = Date()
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
