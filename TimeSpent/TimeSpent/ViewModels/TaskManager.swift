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
    @Published var showCompletionFlash: Bool = false

    private let persistence: PersistenceController
    private var timer: Timer?
    private var sessionStart: Date? // when current tracking session began
    private var currentSession: TimeSession? // the active TimeSession record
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
        let seconds = Int(elapsedTime) % 60
        if hours > 0 {
            return String(format: "%dh %02dm %02ds", hours, minutes, seconds)
        }
        return String(format: "%dm %02ds", minutes, seconds)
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
        beginSession()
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
        closeSession()
        sessionStart = Date() // reset session start
        persistence.save()
    }

    // MARK: - TimeSession Management

    /// Create a new TimeSession record for the current task
    private func beginSession() {
        guard let task = currentTask else { return }
        let context = persistence.container.viewContext
        let session = TimeSession(context: context)
        session.id = UUID()
        session.startedAt = Date()
        session.task = task
        currentSession = session
        persistence.save()
    }

    /// Close the current TimeSession record with end time and duration
    private func closeSession() {
        guard let session = currentSession, let start = session.startedAt else { return }
        let now = Date()
        session.endedAt = now
        session.duration = now.timeIntervalSince(start)
        currentSession = nil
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
            enterIdle()
        }
        // Start a fresh tracking session
        sessionStart = Date()
        isPaused = false
        beginSession()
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

    /// Transition to the IDLE state, reusing the single IDLE entry if it exists
    private func enterIdle() {
        let context = persistence.container.viewContext
        let request: NSFetchRequest<TaskEntry> = TaskEntry.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@", "IDLE")
        request.fetchLimit = 1

        let idleTask: TaskEntry
        if let existing = try? context.fetch(request).first {
            idleTask = existing
        } else {
            idleTask = TaskEntry(context: context)
            idleTask.id = UUID()
            idleTask.name = "IDLE"
        }
        idleTask.state = TaskState.active.rawValue
        idleTask.startedAt = Date()
        idleTask.accumulatedTime = 0
        idleTask.endedAt = nil
        currentTask = idleTask
        sessionStart = Date()
        beginSession()
        persistence.save()
        updateElapsedTime()
    }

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
        beginSession()
        persistence.save()
        updateElapsedTime()
    }

    func markCurrentComplete() {
        guard let task = currentTask else { return }
        flushSessionTime()
        task.state = TaskState.completed.rawValue
        task.endedAt = Date()
        persistence.save()
        showCompletionFlash = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.showCompletionFlash = false
            self?.enterIdle()
        }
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

        // Reactivate the existing entry
        task.state = TaskState.active.rawValue
        task.endedAt = nil
        currentTask = task
        sessionStart = Date()
        beginSession()
        persistence.save()
        updateElapsedTime()
    }

    func fetchInactiveTasks() -> [TaskEntry] {
        let context = persistence.container.viewContext
        let request: NSFetchRequest<TaskEntry> = TaskEntry.fetchRequest()
        request.predicate = NSPredicate(format: "state == %@", TaskState.inactive.rawValue)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TaskEntry.endedAt, ascending: false)]

        guard let results = try? context.fetch(request) else { return [] }
        let currentId = currentTask?.id
        return results.filter { $0.id != currentId }
    }

    func fetchCompletedTasks() -> [TaskEntry] {
        let context = persistence.container.viewContext
        let request: NSFetchRequest<TaskEntry> = TaskEntry.fetchRequest()
        request.predicate = NSPredicate(format: "state == %@ AND name != %@", TaskState.completed.rawValue, "IDLE")
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TaskEntry.endedAt, ascending: false)]

        return (try? context.fetch(request)) ?? []
    }

    func deleteTask(_ task: TaskEntry) {
        let context = persistence.container.viewContext
        context.delete(task)
        persistence.save()
    }

    func fetchAllTasks() -> [TaskEntry] {
        let context = persistence.container.viewContext
        let request: NSFetchRequest<TaskEntry> = TaskEntry.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TaskEntry.startedAt, ascending: false)]
        return (try? context.fetch(request)) ?? []
    }
}
