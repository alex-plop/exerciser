# Exerciser

A lightweight macOS menu-bar timer that nudges you to take movement breaks. It
lives in the status bar, shows a compact countdown, and pulses when it's time to
get up and move.

## Requirements

- macOS 14.0 or later
- Xcode 15+ (with Command Line Tools)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) — the Xcode project is generated
  from `project.yml` and is not checked into git

Install XcodeGen if you don't have it:

```sh
brew install xcodegen
```

## Running

1. Generate the Xcode project from `project.yml`:

   ```sh
   xcodegen generate
   ```

2. Build and run with Xcode:

   ```sh
   open Exerciser.xcodeproj
   ```

   Then press **⌘R** (or pick the `Exerciser` scheme and hit Run).

   The app has no main window — once it launches, look for its icon in the menu
   bar at the top-right of the screen.

### Build from the command line

To build and launch without opening Xcode:

```sh
xcodegen generate
xcodebuild -project Exerciser.xcodeproj -scheme Exerciser -configuration Debug build
open ~/Library/Developer/Xcode/DerivedData/Exerciser-*/Build/Products/Debug/Exerciser.app
```

## Project layout

| Path | Purpose |
|------|---------|
| `Exerciser/ExerciserApp.swift` | App entry point and `NSApplicationDelegate` |
| `Exerciser/StatusItemController.swift` | Manages the menu-bar status item |
| `Exerciser/TimerState.swift` | Timer model and countdown logic |
| `Exerciser/PulseView.swift` | Pulse animation shown when a break is due |
| `project.yml` | XcodeGen spec — source of truth for the project |
