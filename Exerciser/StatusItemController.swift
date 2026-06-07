import AppKit

private let activeDuration: TimeInterval = 50 * 60
private let idleDuration: TimeInterval = 60 * 60

final class StatusItemController: NSObject {
    private let statusItem: NSStatusItem
    private let pulseView: PulseView
    private var state: TimerState = .idleRed {
        didSet { applyState() }
    }
    private var countdownTimer: Timer?
    private var pulseTimer: Timer?
    private var pulseStartTime: Date?

    override init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        pulseView = PulseView()
        super.init()
        setupStatusItem()
        applyState()
    }

    private func setupStatusItem() {
        if let button = statusItem.button {
            button.addSubview(pulseView)
            pulseView.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                pulseView.topAnchor.constraint(equalTo: button.topAnchor),
                pulseView.bottomAnchor.constraint(equalTo: button.bottomAnchor),
                pulseView.leadingAnchor.constraint(equalTo: button.leadingAnchor),
                pulseView.trailingAnchor.constraint(equalTo: button.trailingAnchor),
            ])
            pulseView.onPrimaryClick = { [weak self] in self?.reset() }
            pulseView.onSecondaryClick = { [weak self] in self?.showMenu() }
        }
    }

    private func reset() {
        countdownTimer?.invalidate()
        stopFlashing()
        state = .active(greenSince: Date())
        countdownTimer = Timer.scheduledTimer(
            withTimeInterval: 1, repeats: true
        ) { [weak self] _ in self?.tick() }
    }

    private func showMenu() {
        let menu = NSMenu()
        menu.addItem(
            withTitle: "Quit Exerciser",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        // Assigning statusItem.menu and performing a click presents the menu
        // anchored under the status item; detach it again afterward. Left-click
        // resets are handled in PulseView, so clobbering the button action here
        // is harmless.
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    private func tick() {
        switch state {
        case .active(let t):
            if Date().timeIntervalSince(t) >= activeDuration {
                // Anchor the idle countdown to when active actually elapsed,
                // not "now" — keeps timing accurate across sleep/wake.
                state = .idle(redSince: t.addingTimeInterval(activeDuration))
            }
        case .idle(let t):
            if Date().timeIntervalSince(t) >= idleDuration {
                countdownTimer?.invalidate()
                countdownTimer = nil
                state = .flashing(redSince: t)
                startFlashing()
            }
        case .idleRed, .flashing:
            break
        }
    }

    private func applyState() {
        pulseView.color = state.isGreen ? .systemGreen : .systemRed
    }

    private func startFlashing() {
        pulseStartTime = Date()
        pulseTimer = Timer.scheduledTimer(withTimeInterval: 1.0/60, repeats: true) { [weak self] timer in
            guard let self, case .flashing = self.state else {
                timer.invalidate()
                return
            }
            let elapsed = Date().timeIntervalSince(self.pulseStartTime ?? Date())
            let t = (sin(elapsed * 2 * .pi * 2) + 1) / 2   // 2 Hz sine wave
            self.pulseView.pulseAlpha = CGFloat(t)
        }
    }

    private func stopFlashing() {
        pulseTimer?.invalidate()
        pulseTimer = nil
        pulseView.pulseAlpha = 0
    }
}

private extension TimerState {
    var isGreen: Bool {
        if case .active = self { true } else { false }
    }
}
