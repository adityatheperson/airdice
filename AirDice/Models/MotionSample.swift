import Foundation

/// A single headphone motion reading, decoupled from CoreMotion for testability.
public struct MotionSample: Equatable, Sendable {
    public let timestamp: TimeInterval
    public let rotationX: Double
    public let rotationY: Double
    public let rotationZ: Double
    public let userAccelX: Double
    public let userAccelY: Double
    public let userAccelZ: Double
    public let roll: Double
    public let pitch: Double
    public let yaw: Double

    public init(
        timestamp: TimeInterval,
        rotationX: Double,
        rotationY: Double,
        rotationZ: Double,
        userAccelX: Double,
        userAccelY: Double,
        userAccelZ: Double,
        roll: Double = 0,
        pitch: Double = 0,
        yaw: Double = 0
    ) {
        self.timestamp = timestamp
        self.rotationX = rotationX
        self.rotationY = rotationY
        self.rotationZ = rotationZ
        self.userAccelX = userAccelX
        self.userAccelY = userAccelY
        self.userAccelZ = userAccelZ
        self.roll = roll
        self.pitch = pitch
        self.yaw = yaw
    }

    /// rotationMagnitude = sqrt(x^2 + y^2 + z^2), rad/s
    public var rotationMagnitude: Double {
        (rotationX * rotationX + rotationY * rotationY + rotationZ * rotationZ).squareRoot()
    }

    /// accelerationMagnitude = sqrt(ax^2 + ay^2 + az^2), in g
    public var accelerationMagnitude: Double {
        (userAccelX * userAccelX + userAccelY * userAccelY + userAccelZ * userAccelZ).squareRoot()
    }

    /// A stationary sample (AirPods at rest).
    public static func stationary(at time: TimeInterval = 0) -> MotionSample {
        MotionSample(
            timestamp: time,
            rotationX: 0, rotationY: 0, rotationZ: 0,
            userAccelX: 0, userAccelY: 0, userAccelZ: 0
        )
    }

    /// A high-energy sample (hard shake / roll).
    public static func vigorous(at time: TimeInterval = 0) -> MotionSample {
        MotionSample(
            timestamp: time,
            rotationX: 3.0, rotationY: 2.0, rotationZ: 1.0,
            userAccelX: 1.5, userAccelY: 1.0, userAccelZ: 0.5
        )
    }
}
