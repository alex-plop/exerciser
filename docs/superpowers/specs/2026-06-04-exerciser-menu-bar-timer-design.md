# Exerciser — macOS Menu Bar Timer App

## Overview

A lightweight macOS menu bar app that displays a colored status icon (red/green) indicating a timed state, with automatic transitions and a pulse animation for overdue state. Designed as a generic visual timer — no domain-specific behavior.

## Behavior

- **Launch:** App starts with a red menu bar icon.
- **Click (any state):** Resets the timer to green and starts a 50-minute countdown.
- **50 minutes after last click:** Icon turns red. A 1-hour countdown begins.
- **1 hour after turning red:** Icon begins pulsing (brightness animation, red ↔ white).
- **Click during pulsing:** Stops the animation, turns icon green, resets both countdowns.

## State Machine

```
idleRed ──click──→ active ──50min──→ idle ──60min──→ flashing
   ↑                                                    │
   └────────────────── click ───────────────────────────┘
```

| State | Icon | Timer | Animation |
|-------|------|-------|-----------|
| `idleRed` | Red, static | None | None |
| `active` | Green, static | 50-min countdown active | None |
| `idle` | Red, static | 60-min countdown active | None |
| `flashing` | Red ↔ White pulsing | None | Sine-wave brightness pulse at ~2Hz |

Click always transitions to `active`, canceling all timers and animations.

## Architecture

### App Entry: SwiftUI `@main`

- `ExerciserApp.swift` — SwiftUI App struct with `@NSApplicationDelegateAdaptor`
- No windows, no dock icon (`Application is agent (UIElement) = YES` in Info.plist)
- On launch, instantiates `StatusItemController`

### Controller: `StatusItemController`

AppKit object managing the menu bar presence:
- Creates `NSStatusItem` with variable length
- Sets a custom `PulseView` as the button's view
- Owns the `TimerState`
- Manages two `Timer`s (1s ticks for countdowns — checks `Date()` against stored transition timestamps rather than counting ticks, making it resilient to sleep/wake)
- Manages `CADisplayLink` lifecycle for pulse animation
- Handles click events (always transitions to `active`)

### Rendering: `PulseView`

Custom `NSView` subclass sized to `NSStatusBar.system.thickness`:
- Draws a filled circle centered in the view
- **Active:** systemGreen fill
- **Idle/idleRed:** systemRed fill
- **Flashing:** systemRed base + white overlay whose alpha varies as `(sin(t * 2πf) + 1) / 2`, updated on each `CADisplayLink` tick (~2Hz period)
- Uses `NSColor` for automatic light/dark mode support

### Model: `TimerState`

Pure enum:

```swift
enum TimerState {
    case idleRed
    case active(greenSince: Date)
    case idle(redSince: Date)
    case flashing(redSince: Date)
}
```

Timestamp-bearing associated values enable sleep-resilient threshold checks.

## Timer Precision

- 1-second `Timer` for state transitions (checking `Date().timeIntervalSince(threshold)`)
- `CADisplayLink` (60 fps, throttled to ~2Hz visual pulse) for animation
- No high-precision timer needed — second-level accuracy is sufficient

## Edge Cases

| Case | Handling |
|------|----------|
| Computer sleep | Timestamps in state carry over; on tick after wake, `Date()` comparison catches up correctly |
| Multiple clicks | Click handler always resets to `active`, cancels previous timers/animation |
| Rapid clicking | Idempotent — no debounce needed, just state reset |
| Menu bar theme | `NSColor.systemRed`/`.systemGreen` adapt to light/dark mode |
| App quit | No background work — standard `NSApplication` termination |

## Project Structure

```
Exerciser/
├── ExerciserApp.swift       # SwiftUI @main entry point
├── StatusItemController.swift # NSStatusItem + timer logic
├── PulseView.swift          # Custom NSView for icon drawing
├── TimerState.swift         # State enum
├── Assets.xcassets/
└── Info.plist               # LSUIElement = YES
```

## Future Considerations (not in scope)

- Launch at login via `SMAppService`
- Configurable timer durations
- Sound on state transitions
- Menu with options and quit
- Multiple timer instances
