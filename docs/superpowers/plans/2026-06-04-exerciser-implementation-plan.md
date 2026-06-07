# Exerciser Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a macOS menu bar app with a colored status icon (red/green) that transitions automatically based on timers and pulses when overdue.

**Architecture:** Hybrid SwiftUI + AppKit. SwiftUI `@main` entry point with `NSApplicationDelegateAdaptor`. `StatusItemController` owns an `NSStatusItem` with a custom `PulseView` for icon rendering. Pure `TimerState` enum drives all transitions.

**Tech Stack:** Swift 5.9+, SwiftUI, AppKit, macOS 14+ target, Xcode 15+

---

### Task 1: Create project skeleton

**Files:**
- Create: `Exerciser/Info.plist`
- Create: `Exerciser/TimerState.swift`

- [ ] **Step 1: Create directory structure**

```bash
mkdir -p Exerciser
```

- [ ] **Step 2: Write Info.plist**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>LSUIElement</key>
    <true/>
    <key>CFBundleName</key>
    <string>Exerciser</string>
    <key>CFBundleIdentifier</key>
    <string>com.example.exerciser</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
```

- [ ] **Step 3: Write TimerState.swift**

```swift
import Foundation

enum TimerState: Equatable {
    case idleRed
    case active(greenSince: Date)
    case idle(redSince: Date)
    case flashing(redSince: Date)
}
```

---

### Task 2: Write PulseView (custom NSView)

**Files:**
- Create: `Exerciser/PulseView.swift`

- [ ] **Step 1: Write PulseView**

```swift
import AppKit

final class PulseView: NSView {
    var color: NSColor = .systemRed {
        didSet { needsDisplay = true }
    }
    var pulseAlpha: CGFloat = 0 {
        didSet { needsDisplay = true }
    }

    override var intrinsicContentSize: NSSize {
        let thickness = NSStatusBar.system.thickness
        return NSSize(width: thickness, height: thickness)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        let thickness = NSStatusBar.system.thickness
        let margin: CGFloat = 4
        let diameter = thickness - margin * 2
        let rect = NSRect(
            x: (bounds.width - diameter) / 2,
            y: (bounds.height - diameter) / 2,
            width: diameter,
            height: diameter
        )
        let path = NSBezierPath(ovalIn: rect)

        color.setFill()
        path.fill()

        if pulseAlpha > 0 {
            NSColor.white.withAlphaComponent(pulseAlpha).setFill()
            path.fill()
        }
    }
}
```

---

### Task 3: Write StatusItemController (timer + state management)

**Files:**
- Create: `Exerciser/StatusItemController.swift`

- [ ] **Step 1: Set up status bar constants**

At top of file, define test-mode constants so we can verify behavior without waiting 110 minutes:

```swift
import AppKit

private let activeDuration: TimeInterval = 50 * 60    // 50 min
private let idleDuration: TimeInterval = 60 * 60      // 60 min
```

During development, temporarily change to:

```swift
private let activeDuration: TimeInterval = 10          // 10 sec for testing
private let idleDuration: TimeInterval = 10            // 10 sec for testing
```

Restore to 50/60 min before final commit.

- [ ] **Step 2: Write StatusItemController**

```swift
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
            button.action = #selector(didClick)
            button.target = self
        }
    }

    @objc private func didClick() {
        countdownTimer?.invalidate()
        stopFlashing()
        state = .active(greenSince: Date())
        countdownTimer = Timer.scheduledTimer(
            withTimeInterval: 1, repeats: true
        ) { [weak self] _ in self?.tick() }
    }

    private func tick() {
        switch state {
        case .active(let t):
            if Date().timeIntervalSince(t) >= activeDuration {
                countdownTimer?.invalidate()
                state = .idle(redSince: Date())
                countdownTimer = Timer.scheduledTimer(
                    withTimeInterval: 1, repeats: true
                ) { [weak self] _ in self?.tick() }
            }
        case .idle(let t):
            if Date().timeIntervalSince(t) >= idleDuration {
                countdownTimer?.invalidate()
                state = .flashing(redSince: t)
                startFlashing()
            }
        default:
            break
        }
    }

    private func applyState() {
        pulseView.color = state.isGreen ? .systemGreen : .systemRed

        if let button = statusItem.button {
            button.subviews.forEach { $0.removeFromSuperview() }
            button.addSubview(pulseView)
        }

        let thickness = NSStatusBar.system.thickness
        pulseView.frame = NSRect(x: 0, y: 0, width: thickness, height: thickness)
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
```

---

### Task 4: Write app entry point

**Files:**
- Create: `Exerciser/ExerciserApp.swift`

- [ ] **Step 1: Write ExerciserApp.swift**

```swift
import SwiftUI

@main
struct ExerciserApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        controller = StatusItemController()
    }
}
```

---

### Task 5: Generate Xcode project and build

**Files:**
- Create: `project.yml`

- [ ] **Step 1: Write project.yml**

```yaml
name: Exerciser
options:
  bundleIdPrefix: com.example
  deploymentTarget:
    macOS: "14.0"
settings:
  MARKETING_VERSION: "1.0"
  CURRENT_PROJECT_VERSION: "1"
targets:
  Exerciser:
    type: application
    platform: macOS
    sources:
      - Exerciser
    settings:
      PRODUCT_BUNDLE_IDENTIFIER: com.example.exerciser
      INFOPLIST_FILE: Exerciser/Info.plist
      CODE_SIGN_STYLE: Automatic
```

- [ ] **Step 2: Install xcodegen (if needed)**

```bash
which xcodegen || brew install xcodegen
```

- [ ] **Step 3: Generate Xcode project**

```bash
xcodegen generate
```

Expected: `Exerciser.xcodeproj` created.

- [ ] **Step 4: Build**

```bash
xcodebuild -project Exerciser.xcodeproj -scheme Exerciser build
```

Expected: `** BUILD SUCCEEDED **`

---

### Task 6: Set reduced timers and verify behavior

- [ ] **Step 1: Edit constants for testing**

In `StatusItemController.swift`, change:
```swift
private let activeDuration: TimeInterval = 50 * 60    // → 10
private let idleDuration: TimeInterval = 60 * 60      // → 10
```

- [ ] **Step 2: Rebuild and run**

```bash
xcodebuild -project Exerciser.xcodeproj -scheme Exerciser build
open build/Debug/Exerciser.app
```

- [ ] **Step 3: Verify state transitions**

1. Launch → red icon in menu bar
2. Click → turns green (10s countdown starts)
3. After 10s → turns red (10s idle starts)
4. After 10s idle → pulsing animation (red ↔ white, ~2Hz)
5. Click during pulse → green, pulse stops, 10s countdown resets

- [ ] **Step 4: Restore production timers**

```swift
private let activeDuration: TimeInterval = 50 * 60
private let idleDuration: TimeInterval = 60 * 60
```

- [ ] **Step 5: Final build**

```bash
xcodebuild -project Exerciser.xcodeproj -scheme Exerciser build
```
