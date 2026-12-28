import XCTest
@testable import AirDice

/// Verifies magnitude math, hysteresis helpers, and ViewModel wiring with injected samples.
final class MotionMathTests: XCTestCase {
    func testRotationMagnitude() {
        let s = MotionSample(timestamp: 0, rotationX: 3, rotationY: 4, rotationZ: 0,
                             userAccelX: 0, userAccelY: 0, userAccelZ: 0)
        XCTAssertEqual(s.rotationMagnitude, 5.0, accuracy: 1e-9)
    }

    func testAccelerationMagnitude() {
        let s = MotionSample(timestamp: 0, rotationX: 0, rotationY: 0, rotationZ: 0,
                             userAccelX: 1, userAccelY: 2, userAccelZ: 2)
        XCTAssertEqual(s.accelerationMagnitude, 3.0, accuracy: 1e-9)
    }

    func testHysteresisBandDoesNotRestartSettlingTimer() {
        // In-between values (above stop, below start) hold SETTLING without completing early.
        let detector = RollDetector(config: RollDetectorConfig(
            rotationStartThreshold: 2.0, rotationStopThreshold: 0.5,
            accelerationStartThreshold: 1.5, accelerationStopThreshold: 0.5,
            minimumRollingDuration: 0.2, settlingDuration: 0.5, cooldownDuration: 1.0
        ))
        var t: TimeInterval = 0
        for _ in 0..<8 {
            detector.process(sample: .vigorous(at: t), now: t); t += 0.05
        }
        // Enter settling
        var entered = false
        for _ in 0..<2 {
            if detector.process(sample: .stationary(at: t), now: t) == .didEnterSettling { entered = true }
            t += 0.05
        }
        XCTAssertTrue(entered)
        // Hysteresis-band sample: rotation 1.0 (between 0.5 stop and 2.0 start)
        let mid = MotionSample(timestamp: t, rotationX: 1.0, rotationY: 0, rotationZ: 0,
                               userAccelX: 0.2, userAccelY: 0, userAccelZ: 0)
        XCTAssertEqual(detector.process(sample: mid, now: t), .none)
        XCTAssertEqual(detector.state, .settling)
    }

    @MainActor
    func testViewModelGeneratesExactlyOneResultPerPhysicalRoll() {
        let vm = DiceViewModel()
        var t: TimeInterval = 0
        for _ in 0..<8 {
            vm.injectSampleForTesting(.vigorous(at: t), at: t); t += 0.05
        }
        for _ in 0..<16 {
            vm.injectSampleForTesting(.stationary(at: t), at: t); t += 0.05
        }
        XCTAssertEqual(vm.rollHistory.count, 1)
        XCTAssertNotNil(vm.currentValue)
        XCTAssertFalse(vm.isRolling, "The die must stop moving after a completed roll")
        XCTAssertEqual(
            MotionConnectionPresentation.resolve(
                service: vm.motionService, now: .now, requestedAt: .now
            ),
            .waiting,
            "A result alone must never imply a live headphone connection"
        )
        XCTAssertTrue(vm.eventLog.contains { $0.contains("Dice result generated") })
    }

    @MainActor
    func testViewModelDisconnectCancelsIncompleteRoll() {
        let vm = DiceViewModel()
        vm.injectSampleForTesting(.vigorous(at: 0), at: 0)
        XCTAssertEqual(vm.detectorState, .rolling)
        vm.disconnectForTesting()
        XCTAssertEqual(vm.detectorState, .idle)
        XCTAssertTrue(vm.rollHistory.isEmpty)
        XCTAssertTrue(vm.eventLog.contains { $0.contains("cancelled") })
    }
}
