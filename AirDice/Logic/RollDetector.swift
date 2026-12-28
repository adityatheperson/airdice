import Foundation

/// Experimental, adjustable detection thresholds.
/// These values are NOT calibrated for actual AirPods hardware.
public struct RollDetectorConfig: Equatable, Sendable {
    public var rotationStartThreshold: Double = 2.0
    public var rotationStopThreshold: Double = 0.5
    public var accelerationStartThreshold: Double = 1.5
    public var accelerationStopThreshold: Double = 0.5
    public var minimumRollingDuration: TimeInterval = 0.2
    public var settlingDuration: TimeInterval = 0.5
    public var cooldownDuration: TimeInterval = 1.0

    public init(
        rotationStartThreshold: Double = 2.0,
        rotationStopThreshold: Double = 0.5,
        accelerationStartThreshold: Double = 1.5,
        accelerationStopThreshold: Double = 0.5,
        minimumRollingDuration: TimeInterval = 0.2,
        settlingDuration: TimeInterval = 0.5,
        cooldownDuration: TimeInterval = 1.0
    ) {
        self.rotationStartThreshold = rotationStartThreshold
        self.rotationStopThreshold = rotationStopThreshold
        self.accelerationStartThreshold = accelerationStartThreshold
        self.accelerationStopThreshold = accelerationStopThreshold
        self.minimumRollingDuration = minimumRollingDuration
        self.settlingDuration = settlingDuration
        self.cooldownDuration = cooldownDuration
    }
}

/// Events emitted by the roll detector.
public enum RollDetectorEvent: Equatable, Sendable {
    case none
    case didEnterRolling
    case didEnterSettling
    case didCancelSettling
    case didCompleteRoll
}

/// Finite-state machine: IDLE -> ROLLING -> SETTLING -> (cooldown) -> IDLE.
///
/// - Thread-safety: this class is not thread-safe on its own. Call it from a
///   single serial context (e.g. the main actor via DiceViewModel).
/// - Time source: callers pass `now` explicitly so tests can use simulated time.
public final class RollDetector {
    public private(set) var state: RollState = .idle
    public var config: RollDetectorConfig

    private var rollingStartedAt: TimeInterval = 0
    private var lastActiveAt: TimeInterval = 0
    private var settlingStartedAt: TimeInterval = 0
    private var cooldownUntil: TimeInterval = 0

    public init(config: RollDetectorConfig = RollDetectorConfig()) {
        self.config = config
    }

    public func reset() {
        state = .idle
        rollingStartedAt = 0
        lastActiveAt = 0
        settlingStartedAt = 0
        cooldownUntil = 0
    }

    /// Cancel an in-progress roll (e.g. on motion disconnection).
    /// Returns true if a roll was in progress.
    @discardableResult
    public func cancelForDisconnection() -> Bool {
        let wasActive = (state == .rolling || state == .settling)
        reset()
        return wasActive
    }

    private func isActiveMotion(_ sample: MotionSample) -> Bool {
        sample.rotationMagnitude >= config.rotationStartThreshold ||
        sample.accelerationMagnitude >= config.accelerationStartThreshold
    }

    private func isQuietMotion(_ sample: MotionSample) -> Bool {
        sample.rotationMagnitude < config.rotationStopThreshold &&
        sample.accelerationMagnitude < config.accelerationStopThreshold
    }

    /// Process one sample. `now` is seconds (same clock for a session).
    @discardableResult
    public func process(sample: MotionSample, now: TimeInterval) -> RollDetectorEvent {
        switch state {
        case .idle:
            if isActiveMotion(sample) {
                state = .rolling
                rollingStartedAt = now
                lastActiveAt = now
                return .didEnterRolling
            }
            return .none

        case .rolling:
            if isActiveMotion(sample) {
                lastActiveAt = now
                return .none
            }
            if isQuietMotion(sample) {
                let activeDuration = lastActiveAt - rollingStartedAt
                if activeDuration >= config.minimumRollingDuration {
                    state = .settling
                    settlingStartedAt = now
                    return .didEnterSettling
                }
                // Brief spike without sustained motion: if quiet persists,
                // discard it as noise and return to idle (no result).
                if now - lastActiveAt >= config.settlingDuration {
                    reset()
                    return .none
                }
                return .none
            }
            return .none

        case .settling:
            if isActiveMotion(sample) {
                // Significant movement resumed: back to ROLLING.
                state = .rolling
                lastActiveAt = now
                return .didCancelSettling
            }
            if !isQuietMotion(sample) {
                // In the hysteresis band: stay settling, do not restart timer.
                return .none
            }
            if now - settlingStartedAt >= config.settlingDuration {
                state = .cooldown
                cooldownUntil = now + config.cooldownDuration
                return .didCompleteRoll
            }
            return .none

        case .cooldown:
            if now >= cooldownUntil {
                state = .idle
                // Re-process this same sample as idle so a new roll
                // starting exactly at cooldown end is not missed.
                return process(sample: sample, now: now)
            }
            return .none
        }
    }
}
