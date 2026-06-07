import Foundation

enum TimerState: Equatable {
    case idleRed
    case active(greenSince: Date)
    case idle(redSince: Date)
    case flashing(redSince: Date)
}
