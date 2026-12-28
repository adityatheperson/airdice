import Foundation

/// High-level motion-tracking state shown in the UI.
public enum MotionStatus: String, Equatable, Sendable {
    case waiting = "Waiting for AirPods"
    case ready = "Ready to Roll"
    case unavailable = "Motion Unavailable"
    case rolling = "Rolling..."
    case result = "Result"

    public var displayText: String { rawValue }
}

/// Finite-state-machine states for roll detection.
public enum RollState: String, Equatable, Sendable {
    case idle = "IDLE"
    case rolling = "ROLLING"
    case settling = "SETTLING"
    case cooldown = "COOLDOWN"

    public var displayText: String { rawValue }
}
