# Exerciser Compact Time Menu

## Goal

Show the remaining timer information in the existing right-click menu without changing the app's minimal menu-bar icon behavior.

## User Experience

Right-clicking the Exerciser status item opens a compact menu with two disabled status rows, a separator, and the existing quit action.

When the timer is green:

```text
Time to red: 32m
Time to flash: 1h 32m
---
Quit Exerciser
```

When the timer is red:

```text
Red now
Time to flash: 42m
---
Quit Exerciser
```

When the timer is flashing:

```text
Red now
Flashing now
---
Quit Exerciser
```

When the app has launched but the timer has not been started:

```text
Red now
Not counting down
---
Quit Exerciser
```

## Behavior

The menu labels are computed when the menu opens. They do not update live while the menu remains open. This keeps the feature simple and matches the expected use: open the menu, quickly read the remaining time, then close it.

The countdown calculations use the existing timestamp-based `TimerState` values:

- `active(greenSince:)`: time to red is `greenSince + activeDuration - now`; time to flash is `greenSince + activeDuration + idleDuration - now`.
- `idle(redSince:)`: red is already current; time to flash is `redSince + idleDuration - now`.
- `flashing`: red and flashing are already current.
- `idleRed`: red is current, but no countdown is running.

Expired remaining values are clamped instead of showing negative durations.

## Duration Formatting

Durations should be compact:

- Less than 1 hour: `42m`
- 1 hour or more: `1h 32m`
- Less than 1 minute but still positive: `1m`
- Expired or zero values: `0m`, unless the state-specific wording uses `now`

## Implementation Shape

Keep the change inside `StatusItemController`.

Add a helper that returns the two menu status labels for the current state and a supplied `Date`. Add a small duration formatter used by that helper. In `showMenu()`, insert disabled `NSMenuItem`s for the two status rows, then a separator, then `Quit Exerciser`.

Left-click reset behavior and timer transition behavior remain unchanged.

## Testing

Add focused tests for the status-label helper and duration formatter if the project gains a test target. At minimum, manually verify the compiled app behavior for:

- Fresh launch before the first left click
- Active green countdown
- Red idle countdown
- Flashing state
