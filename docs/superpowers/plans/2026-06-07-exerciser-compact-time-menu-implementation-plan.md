# Exerciser Compact Time Menu Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add compact remaining-time rows to the right-click menu for the Exerciser menu-bar timer.

**Architecture:** Keep UI integration in `StatusItemController`, but move the state-to-label calculation into a pure helper so it can be tested without AppKit menu interaction. `StatusItemController.showMenu()` will compute labels at menu-open time, add disabled menu items, then add the existing Quit item.

**Tech Stack:** Swift 5, AppKit, XCTest, Xcode project generated from the existing `project.yml`.

---

## File Structure

- Modify `Exerciser/TimerState.swift`: keep the enum unchanged unless test visibility requires no change.
- Create `Exerciser/TimerMenuStatusFormatter.swift`: pure formatting helper for two status rows.
- Modify `Exerciser/StatusItemController.swift`: use the formatter in `showMenu()` and insert disabled rows plus a separator before Quit.
- Modify `project.yml`: add an `ExerciserTests` XCTest target if no test target exists.
- Create `Tests/ExerciserTests/TimerMenuStatusFormatterTests.swift`: focused tests for every timer state and duration formatting boundary.

## Task 1: Add Test Target And Failing Formatter Tests

**Files:**
- Modify: `project.yml`
- Create: `Tests/ExerciserTests/TimerMenuStatusFormatterTests.swift`

- [ ] **Step 1: Add an XCTest target to `project.yml`**

Add this under `targets` alongside `Exerciser`:

```yaml
  ExerciserTests:
    type: bundle.unit-test
    platform: macOS
    sources:
      - Tests/ExerciserTests
    dependencies:
      - target: Exerciser
```

- [ ] **Step 2: Regenerate the Xcode project if `xcodegen` is available**

Run:

```bash
xcodegen generate
```

Expected: `Exerciser.xcodeproj` is updated with the new test target.

If `xcodegen` is unavailable, update the existing Xcode project manually in Xcode or install/use the repo's expected generator before continuing.

- [ ] **Step 3: Write failing tests**

Create `Tests/ExerciserTests/TimerMenuStatusFormatterTests.swift`:

```swift
import XCTest
@testable import Exerciser

final class TimerMenuStatusFormatterTests: XCTestCase {
    private let now = Date(timeIntervalSinceReferenceDate: 1_000)

    func testIdleRedLabels() {
        let labels = TimerMenuStatusFormatter.labels(
            for: .idleRed,
            now: now,
            activeDuration: 50 * 60,
            idleDuration: 60 * 60
        )

        XCTAssertEqual(labels, ["Red now", "Not counting down"])
    }

    func testActiveLabelsShowTimeToRedAndFlash() {
        let greenSince = now.addingTimeInterval(-(18 * 60))

        let labels = TimerMenuStatusFormatter.labels(
            for: .active(greenSince: greenSince),
            now: now,
            activeDuration: 50 * 60,
            idleDuration: 60 * 60
        )

        XCTAssertEqual(labels, ["Time to red: 32m", "Time to flash: 1h 32m"])
    }

    func testIdleLabelsShowRedNowAndTimeToFlash() {
        let redSince = now.addingTimeInterval(-(18 * 60))

        let labels = TimerMenuStatusFormatter.labels(
            for: .idle(redSince: redSince),
            now: now,
            activeDuration: 50 * 60,
            idleDuration: 60 * 60
        )

        XCTAssertEqual(labels, ["Red now", "Time to flash: 42m"])
    }

    func testFlashingLabels() {
        let labels = TimerMenuStatusFormatter.labels(
            for: .flashing(redSince: now.addingTimeInterval(-(61 * 60))),
            now: now,
            activeDuration: 50 * 60,
            idleDuration: 60 * 60
        )

        XCTAssertEqual(labels, ["Red now", "Flashing now"])
    }

    func testPositiveSubMinuteDurationRoundsUpToOneMinute() {
        XCTAssertEqual(TimerMenuStatusFormatter.formatDuration(30), "1m")
    }

    func testExpiredDurationClampsToZeroMinutes() {
        XCTAssertEqual(TimerMenuStatusFormatter.formatDuration(-12), "0m")
    }

    func testHourDurationOmitsZeroMinuteComponent() {
        XCTAssertEqual(TimerMenuStatusFormatter.formatDuration(60 * 60), "1h")
    }
}
```

- [ ] **Step 4: Run tests and verify they fail because the formatter does not exist**

Run:

```bash
xcodebuild -project Exerciser.xcodeproj -scheme Exerciser -configuration Debug -derivedDataPath .derivedData test
```

Expected: FAIL with errors similar to `Cannot find 'TimerMenuStatusFormatter' in scope`.

## Task 2: Implement Pure Menu Status Formatter

**Files:**
- Create: `Exerciser/TimerMenuStatusFormatter.swift`
- Test: `Tests/ExerciserTests/TimerMenuStatusFormatterTests.swift`

- [ ] **Step 1: Create `TimerMenuStatusFormatter.swift`**

```swift
import Foundation

enum TimerMenuStatusFormatter {
    static func labels(
        for state: TimerState,
        now: Date = Date(),
        activeDuration: TimeInterval,
        idleDuration: TimeInterval
    ) -> [String] {
        switch state {
        case .idleRed:
            return ["Red now", "Not counting down"]
        case .active(let greenSince):
            let redAt = greenSince.addingTimeInterval(activeDuration)
            let flashAt = redAt.addingTimeInterval(idleDuration)
            return [
                "Time to red: \(formatDuration(redAt.timeIntervalSince(now)))",
                "Time to flash: \(formatDuration(flashAt.timeIntervalSince(now)))",
            ]
        case .idle(let redSince):
            let flashAt = redSince.addingTimeInterval(idleDuration)
            return [
                "Red now",
                "Time to flash: \(formatDuration(flashAt.timeIntervalSince(now)))",
            ]
        case .flashing:
            return ["Red now", "Flashing now"]
        }
    }

    static func formatDuration(_ duration: TimeInterval) -> String {
        guard duration > 0 else { return "0m" }

        let totalMinutes = max(1, Int(ceil(duration / 60)))
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours > 0 {
            return minutes > 0 ? "\(hours)h \(minutes)m" : "\(hours)h"
        }

        return "\(minutes)m"
    }
}
```

- [ ] **Step 2: Run formatter tests**

Run:

```bash
xcodebuild -project Exerciser.xcodeproj -scheme Exerciser -configuration Debug -derivedDataPath .derivedData test
```

Expected: PASS for `TimerMenuStatusFormatterTests`.

- [ ] **Step 3: Commit formatter and tests**

```bash
git add project.yml Exerciser.xcodeproj Tests/ExerciserTests/TimerMenuStatusFormatterTests.swift Exerciser/TimerMenuStatusFormatter.swift
git commit -m "Add timer menu status formatter"
```

## Task 3: Add Compact Rows To The Right-click Menu

**Files:**
- Modify: `Exerciser/StatusItemController.swift`

- [ ] **Step 1: Update `showMenu()` to insert status labels**

Change `showMenu()` so it builds the menu like this:

```swift
private func showMenu() {
    let menu = NSMenu()

    TimerMenuStatusFormatter.labels(
        for: state,
        activeDuration: activeDuration,
        idleDuration: idleDuration
    ).forEach { title in
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        menu.addItem(item)
    }

    menu.addItem(.separator())
    menu.addItem(
        withTitle: "Quit Exerciser",
        action: #selector(NSApplication.terminate(_:)),
        keyEquivalent: "q"
    )

    statusItem.menu = menu
    statusItem.button?.performClick(nil)
    statusItem.menu = nil
}
```

- [ ] **Step 2: Run the full build and test command**

Run:

```bash
xcodebuild -project Exerciser.xcodeproj -scheme Exerciser -configuration Debug -derivedDataPath .derivedData test
```

Expected: BUILD SUCCEEDED and TEST SUCCEEDED.

- [ ] **Step 3: Manually verify the menu in the app**

Run the app from Xcode or:

```bash
open .derivedData/Build/Products/Debug/Exerciser.app
```

Verify:

- Fresh launch: right-click shows `Red now` and `Not counting down`.
- After left-click: right-click shows `Time to red: ...` and `Time to flash: ...`.
- The menu still includes `Quit Exerciser`.
- Left-click still resets the timer.

- [ ] **Step 4: Commit menu integration**

```bash
git add Exerciser/StatusItemController.swift
git commit -m "Show timer status in menu"
```

## Task 4: Final Verification

**Files:**
- No planned source changes.

- [ ] **Step 1: Check worktree**

Run:

```bash
git status --short
```

Expected: no source changes except intentionally ignored local artifacts.

- [ ] **Step 2: Run final verification**

Run:

```bash
xcodebuild -project Exerciser.xcodeproj -scheme Exerciser -configuration Debug -derivedDataPath .derivedData test
```

Expected: BUILD SUCCEEDED and TEST SUCCEEDED.

- [ ] **Step 3: Report completion**

Report the commits, verification command, and any manual verification that could not be performed in the current environment.
