import Foundation
import Combine
import AppKit

class UnlockObserver: ObservableObject {
    private var unlockCallback: (() -> Void)?

    init() {
        setupScreenUnlockObserver()
    }

    func onUnlock(_ callback: @escaping () -> Void) {
        self.unlockCallback = callback
    }

    private func setupScreenUnlockObserver() {
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(screenDidUnlock),
            name: NSNotification.Name("com.apple.screenIsUnlocked"),
            object: nil
        )
    }

    @objc private func screenDidUnlock() {
        DispatchQueue.main.async { [weak self] in
            self?.unlockCallback?()
        }
    }

    deinit {
        DistributedNotificationCenter.default().removeObserver(self)
    }
}
