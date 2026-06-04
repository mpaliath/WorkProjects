import Foundation
import AppKit
import SwiftUI
import Combine

class AppDelegate: NSObject, NSApplicationDelegate {
    let taskManager = TaskManager()
    var unlockObserver: UnlockObserver?
    private var hourlyTimer: Timer?
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        setupPopover()
        setupObservers()
        setupHourlyTimer()
        setupUnlockObserver()
    }

    func applicationWillTerminate(_ notification: Notification) {
        taskManager.pauseTracking()
    }

    // MARK: - Status Item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(togglePopover)
            button.wantsLayer = true
            button.layer?.cornerRadius = 4
        }
        updateStatusItemAppearance()
    }

    private func setupPopover() {
        popover = NSPopover()
        popover.contentSize = NSSize(width: 340, height: 450)
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(
            rootView: MenuBarView(taskManager: taskManager)
        )
    }

    private func setupObservers() {
        taskManager.$currentTask
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.updateStatusItemAppearance()
                self?.closePopover()
            }
            .store(in: &cancellables)

        taskManager.$elapsedTime
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updateStatusItemTitle() }
            .store(in: &cancellables)

        taskManager.$showCompletionFlash
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updateStatusItemAppearance() }
            .store(in: &cancellables)
    }

    private func updateStatusItemAppearance() {
        updateStatusItemTitle()
        guard let button = statusItem.button, let layer = button.layer else { return }

        if taskManager.showCompletionFlash {
            layer.backgroundColor = NSColor.systemGreen.cgColor
        } else if taskManager.currentTask?.name == "IDLE" || taskManager.currentTask == nil {
            layer.backgroundColor = NSColor(red: 0.45, green: 0.08, blue: 0.08, alpha: 1.0).cgColor
        } else {
            layer.backgroundColor = nil
        }
    }

    private func updateStatusItemTitle() {
        guard let button = statusItem.button else { return }
        let title = taskManager.menuBarTitle
        let isColored = taskManager.showCompletionFlash ||
            taskManager.currentTask?.name == "IDLE" ||
            taskManager.currentTask == nil

        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 12, weight: .medium),
            .foregroundColor: isColored ? NSColor.white : NSColor.controlTextColor
        ]
        button.attributedTitle = NSAttributedString(string: title, attributes: attrs)
    }

    private func closePopover() {
        if popover?.isShown == true {
            popover.performClose(nil)
        }
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    // MARK: - Timers & Observers

    func setupHourlyTimer() {
        hourlyTimer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                self?.togglePopover()
            }
        }
    }

    func setupUnlockObserver() {
        unlockObserver?.onUnlock { [weak self] in
            DispatchQueue.main.async {
                self?.togglePopover()
            }
        }
    }
}
