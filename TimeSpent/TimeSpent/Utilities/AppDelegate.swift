import Foundation
import AppKit
import Combine

class AppDelegate: NSObject, NSApplicationDelegate {
    var taskManager: TaskManager?
    var unlockObserver: UnlockObserver?
    private var hourlyTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupHourlyTimer()
        setupUnlockObserver()
    }

    func applicationWillTerminate(_ notification: Notification) {
        // Save accumulated time before quitting so it doesn't count offline time
        taskManager?.pauseTracking()
    }

    func setupHourlyTimer() {
        hourlyTimer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in
            self?.showChangeTaskWindow()
        }
    }

    func setupUnlockObserver() {
        unlockObserver?.onUnlock { [weak self] in
            self?.showChangeTaskWindow()
        }
    }

    func showChangeTaskWindow() {
        DispatchQueue.main.async {
            NSApplication.shared.activate(ignoringOtherApps: true)
            // Open the Change Task window via notification
            NotificationCenter.default.post(name: .showChangeTaskWindow, object: nil)
        }
    }
}

extension Notification.Name {
    static let showChangeTaskWindow = Notification.Name("showChangeTaskWindow")
}
