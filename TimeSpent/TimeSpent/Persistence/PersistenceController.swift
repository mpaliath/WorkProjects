import CoreData

struct PersistenceController {
    static let shared = PersistenceController()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "TimeSpent")

        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }

        // Enable lightweight migration for schema changes
        let description = container.persistentStoreDescriptions.first
        description?.setOption(true as NSNumber, forKey: NSMigratePersistentStoresAutomaticallyOption)
        description?.setOption(true as NSNumber, forKey: NSInferMappingModelAutomaticallyOption)

        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        }

        container.viewContext.automaticallyMergesChangesFromParent = true

        backfillSessions()
    }

    /// One-time migration: create a synthetic TimeSession for existing tasks that have
    /// accumulated time but no session records yet.
    private func backfillSessions() {
        let key = "didBackfillSessions"
        guard !UserDefaults.standard.bool(forKey: key) else { return }

        let context = container.viewContext
        let request: NSFetchRequest<TaskEntry> = TaskEntry.fetchRequest()
        request.predicate = NSPredicate(format: "accumulatedTime > 0 AND sessions.@count == 0")

        guard let tasks = try? context.fetch(request), !tasks.isEmpty else { return }

        for task in tasks {
            let session = TimeSession(context: context)
            session.id = UUID()
            session.task = task
            session.duration = task.accumulatedTime

            let start = task.startedAt ?? Date()
            session.startedAt = start
            session.endedAt = start.addingTimeInterval(task.accumulatedTime)
        }

        save()
        UserDefaults.standard.set(true, forKey: key)
    }

    func save() {
        let context = container.viewContext
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                let nsError = error as NSError
                print("Error saving CoreData context: \(nsError), \(nsError.userInfo)")
            }
        }
    }
}
