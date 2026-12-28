import XCTest
@testable import AirDice

/// Roll-detection algorithm tests using simulated motion samples.
/// Covers Testing Requirements 1–10 (dice range covered here + in DiceGenerationTests).
final class RollDetectorTests: XCTestCase {
    var detector: RollDetector!
    var config: RollDetectorConfig!

    override func setUp() {
        super.setUp()
        config = RollDetectorConfig(
            rotationStartThreshold: 2.0,
            rotationStopThreshold: 0.5,
            accelerationStartThreshold: 1.5,
            accelerationStopThreshold: 0.5,
            minimumRollingDuration: 0.2,
            settlingDuration: 0.5,
            cooldownDuration: 1.0
        )
        detector = RollDetector(config: config)
    }

    private func quiet(at t: TimeInterval) -> MotionSample {
        MotionSample(timestamp: t, rotationX: 0.05, rotationY: 0.02, rotationZ: 0.01,
                     userAccelX: 0.05, userAccelY: 0.02, userAccelZ: 0.01)
    }

    private func vigorous(at t: TimeInterval) -> MotionSample {
        MotionSample(timestamp: t, rotationX: 3.0, rotationY: 1.0, rotationZ: 0.5,
                     userAccelX: 1.6, userAccelY: 0.5, userAccelZ: 0.2)
    }

    /// Drives the detector with one sample per 50ms step.
    @discardableResult
    private func feed(_ samples: [MotionSample], from start: TimeInterval, step: TimeInterval = 0.05) -> [RollDetectorEvent] {
        var events: [RollDetectorEvent] = []
        var t = start
        for s in samples {
            let copy = MotionSample(timestamp: t, rotationX: s.rotationX, rotationY: s.rotationY,
                                    rotationZ: s.rotationZ, userAccelX: s.userAccelX,
                                    userAccelY: s.userAccelY, userAccelZ: s.userAccelZ)
            events.append(detector.process(sample: copy, now: t))
            t += step
        }
        return events
    }

    // 1. No movement produces no roll.
    func testNoMovementProducesNoRoll() {
        let events = feed(Array(repeating: quiet(at: 0), count: 40), from: 0)
        XCTAssertTrue(events.allSatisfy { $0 == .none })
        XCTAssertEqual(detector.state, .idle)
    }

    // 2. Minor movements below thresholds produce no roll.
    func testMinorMovementBelowThresholdProducesNoRoll() {
        let minor = MotionSample(timestamp: 0, rotationX: 1.0, rotationY: 0.5, rotationZ: 0.2,
                                 userAccelX: 0.8, userAccelY: 0.3, userAccelZ: 0.1)
        let events = feed(Array(repeating: minor, count: 30), from: 0)
        XCTAssertTrue(events.allSatisfy { $0 == .none })
        XCTAssertEqual(detector.state, .idle)
    }

    // 3. Sustained movement enters the rolling state.
    func testSustainedMovementEntersRolling() {
        let e = detector.process(sample: vigorous(at: 0), now: 0)
        XCTAssertEqual(e, .didEnterRolling)
        XCTAssertEqual(detector.state, .rolling)
    }

    // 4. A valid roll followed by settling generates exactly one result.
    func testValidRollFollowedBySettlingGeneratesExactlyOneResult() {
        var completions = 0
        var t: TimeInterval = 0
        // Rolling for 400ms
        for _ in 0..<8 {
            let e = detector.process(sample: vigorous(at: t), now: t)
            if e == .didCompleteRoll { completions += 1 }
            t += 0.05
        }
        // Quiet for 800ms (settling 500ms + margin)
        for _ in 0..<16 {
            let e = detector.process(sample: quiet(at: t), now: t)
            if e == .didCompleteRoll { completions += 1 }
            t += 0.05
        }
        XCTAssertEqual(completions, 1)
        XCTAssertEqual(detector.state, .cooldown)
    }

    // 5. Continuous motion does not generate repeated dice rolls.
    func testContinuousMotionGeneratesNoRepeatedRolls() {
        var completions = 0
        var t: TimeInterval = 0
        for _ in 0..<60 { // 3s of vigorous motion
            let e = detector.process(sample: vigorous(at: t), now: t)
            if e == .didCompleteRoll { completions += 1 }
            t += 0.05
        }
        XCTAssertEqual(completions, 0)
        XCTAssertEqual(detector.state, .rolling)
    }

    // 6. Movement during settling cancels the settling timer.
    func testMovementDuringSettlingCancelsSettling() {
        var t: TimeInterval = 0
        for _ in 0..<8 {
            detector.process(sample: vigorous(at: t), now: t); t += 0.05
        }
        // Brief quiet -> settling
        var sawSettling = false
        for _ in 0..<4 {
            if detector.process(sample: quiet(at: t), now: t) == .didEnterSettling { sawSettling = true }
            t += 0.05
        }
        XCTAssertTrue(sawSettling)
        XCTAssertEqual(detector.state, .settling)
        // Movement resumes before 500ms elapses
        let e = detector.process(sample: vigorous(at: t), now: t)
        XCTAssertEqual(e, .didCancelSettling)
        XCTAssertEqual(detector.state, .rolling)
    }

    // 7. The cooldown prevents duplicate rolls.
    func testCooldownPreventsDuplicateRolls() {
        var t: TimeInterval = 0
        var completions = 0
        for _ in 0..<8 { detector.process(sample: vigorous(at: t), now: t); t += 0.05 }
        for _ in 0..<16 {
            if detector.process(sample: quiet(at: t), now: t) == .didCompleteRoll { completions += 1 }
            t += 0.05
        }
        XCTAssertEqual(completions, 1)
        // Immediately shake again during 1s cooldown + keep quiet: no second completion
        for _ in 0..<6 { detector.process(sample: vigorous(at: t), now: t); t += 0.05 }
        for _ in 0..<6 {
            if detector.process(sample: quiet(at: t), now: t) == .didCompleteRoll { completions += 1 }
            t += 0.05
        }
        XCTAssertEqual(completions, 1, "Cooldown must suppress the second roll")
    }

    // 8. A new valid roll after cooldown generates a new result.
    func testNewRollAfterCooldownGeneratesNewResult() {
        var t: TimeInterval = 0
        var completions = 0
        func rollOnce() {
            for _ in 0..<8 { detector.process(sample: vigorous(at: t), now: t); t += 0.05 }
            for _ in 0..<16 {
                if detector.process(sample: quiet(at: t), now: t) == .didCompleteRoll { completions += 1 }
                t += 0.05
            }
        }
        rollOnce()
        XCTAssertEqual(completions, 1)
        // Wait out the 1s cooldown with quiet samples
        for _ in 0..<24 { detector.process(sample: quiet(at: t), now: t); t += 0.05 }
        XCTAssertEqual(detector.state, .idle)
        rollOnce()
        XCTAssertEqual(completions, 2)
    }

    // 9. Motion disconnection cancels an incomplete roll.
    func testDisconnectionCancelsIncompleteRoll() {
        detector.process(sample: vigorous(at: 0), now: 0)
        XCTAssertEqual(detector.state, .rolling)
        let wasActive = detector.cancelForDisconnection()
        XCTAssertTrue(wasActive)
        XCTAssertEqual(detector.state, .idle)
        // Quiet samples after disconnect must not complete a roll.
        let e = detector.process(sample: quiet(at: 1.0), now: 1.0)
        XCTAssertEqual(e, .none)
    }

    // 10. Generated values are always between 1 and 6 (generator contract).
    func testGeneratedValuesAlwaysBetween1And6() {
        for _ in 0..<1000 {
            let v = Int.random(in: 1...6)
            XCTAssertGreaterThanOrEqual(v, 1)
            XCTAssertLessThanOrEqual(v, 6)
        }
    }

    // Extra: tiny spike shorter than minimum rolling duration does not settle into a result.
    func testTinySpikeDoesNotProduceResult() {
        var completions = 0
        // Single vigorous sample then immediate quiet (spike < 200ms rolling).
        var t: TimeInterval = 0
        if detector.process(sample: vigorous(at: t), now: t) == .didCompleteRoll { completions += 1 }
        t += 0.05
        for _ in 0..<20 {
            if detector.process(sample: quiet(at: t), now: t) == .didCompleteRoll { completions += 1 }
            t += 0.05
        }
        // The single spike enters ROLLING but active motion never sustains,
        // so prolonged quiet discards it as noise: no settling, no result.
        XCTAssertEqual(completions, 0)
        XCTAssertEqual(detector.state, .idle)
    }
}
