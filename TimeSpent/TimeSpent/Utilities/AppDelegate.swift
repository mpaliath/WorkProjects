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
        hourlyTimer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { _ in
            DispatchQueue.main.async {
                NSApplication.shared.activate(ignoringOtherApps: true)
            }
        }
    }

    func setupUnlockObserver() {
        unlockObserver?.onUnlock {
            DispatchQueue.main.async {
                NSApplication.shared.activate(ignoringOtherApps: true)
            }
        }
    }
}
