import Foundation

/// Observable app state: coordinates motion detection and dice generation.
@MainActor
public final class DiceViewModel: ObservableObject {
    @Published public private(set) var currentValue: Int?
    @Published public private(set) var isRolling = false
    @Published public private(set) var rollHistory: [RollResult] = []
    @Published public private(set) var motionStatus: MotionStatus = .waiting
    @Published public private(set) var detectorState: RollState = .idle
    @Published public private(set) var lastSample: MotionSample?
    @Published public private(set) var eventLog: [String] = []
    @Published public var config = RollDetectorConfig()
    @Published public private(set) var hasEverRolled = false

    public let motionService: HeadphoneMotionService
    private let detector: RollDetector
    private let clock: () -> TimeInterval
    private let maxLogEntries = 120

    public init(
        motionService: HeadphoneMotionService? = nil,
        detector: RollDetector? = nil,
        clock: @escaping () -> TimeInterval = { Date().timeIntervalSinceReferenceDate }
    ) {
        self.motionService = motionService ?? HeadphoneMotionService()
        let d = detector ?? RollDetector()
        self.detector = d
        self.clock = clock
        self.config = d.config
        wireService()
    }

    private func wireService() {
        motionService.onSample = { [weak self] sample in
            guard let self else { return }
            Task { @MainActor in
                self.handleSample(sample)
            }
        }
        motionService.onDisconnect = { [weak self] in
            guard let self else { return }
            Task { @MainActor in
                self.handleDisconnect()
            }
        }
        motionService.onError = { [weak self] message in
            guard let self else { return }
            Task { @MainActor in
                self.handleServiceMessage(message)
            }
        }
    }

    // MARK: - Lifecycle

    public func startMotionTracking() {
        appendLog("Motion updates started (requested)")
        motionService.start()
        motionStatus = motionService.status
        if motionService.status == .waiting {
            appendLog("Waiting for AirPods — no compatible motion device")
        } else if motionService.status == .unavailable {
            appendLog("Motion updates stopped / unavailable")
        }
    }

    public func stopMotionTracking() {
        motionService.stop()
        appendLog("Motion updates stopped")
    }

    public func applyConfig() {
        detector.config = config
        appendLog(String(
            format: "Thresholds updated: rotStart=%.1f rotStop=%.1f accStart=%.1f settle=%.0fms cool=%.0fs",
            config.rotationStartThreshold,
            config.rotationStopThreshold,
            config.accelerationStartThreshold,
            config.settlingDuration * 1000,
            config.cooldownDuration
        ))
    }

    // MARK: - Sample handling

    private func handleSample(_ sample: MotionSample) {
        lastSample = sample
        motionStatus = motionService.status
        // First real sample proves the stream is alive (matters for out-of-ears testing).
        if motionService.sampleCount <= 1 {
            appendLog("Motion sample received (stream alive)")
        }
        detector.config = config
        let event = detector.process(sample: sample, now: clock())
        detectorState = detector.state
        handleDetectorEvent(event, simulated: false)
        // Mirror detector activity in the top-level status when streaming.
        if motionService.isStreaming {
            switch detector.state {
            case .rolling, .settling:
                motionStatus = .rolling
                isRolling = true
            case .cooldown:
                isRolling = false
            case .idle:
                if isRolling {
                    isRolling = false
                    motionService.setRollingStatus(false, hasResult: currentValue != nil)
                }
                motionStatus = motionService.status == .rolling ? .ready : motionService.status
            }
        }
    }

    private func handleDetectorEvent(_ event: RollDetectorEvent, simulated: Bool) {
        let tag = simulated ? "[SIM] " : ""
        switch event {
        case .none:
            break
        case .didEnterRolling:
            isRolling = true
            motionStatus = .rolling
            motionService.setRollingStatus(true)
            appendLog("\(tag)Roll detected (ROLLING)")
        case .didEnterSettling:
            appendLog("\(tag)Settling detected")
        case .didCancelSettling:
            appendLog("\(tag)Settling cancelled — movement resumed (ROLLING)")
        case .didCompleteRoll:
            let value = Int.random(in: 1...6)
            completeRoll(value: value, isSimulated: simulated)
        }
    }

    private func completeRoll(value: Int, isSimulated: Bool) {
        precondition((1...6).contains(value))
        currentValue = value
        hasEverRolled = true
        isRolling = false
        let result = RollResult(value: value, isSimulated: isSimulated)
        rollHistory.insert(result, at: 0)
        if rollHistory.count > 20 {
            rollHistory = Array(rollHistory.prefix(20))
        }
        motionStatus = .result
        motionService.setRollingStatus(false, hasResult: !isSimulated)
        if isSimulated {
            appendLog("[SIM] Dice result generated: \(value)")
        } else {
            appendLog("Dice result generated: \(value)")
        }
    }

    // MARK: - Manual test mode

    /// Clearly-labeled simulation for UI testing without AirPods.
    /// Never claims motion is connected.
    public func simulateRoll() {
        let value = Int.random(in: 1...6)
        isRolling = true
        // Brief rolling beat so the animation matches a real roll.
        let captured = value
        appendLog("[SIM] Simulate Roll pressed")
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 600_000_000)
            self.completeRoll(value: captured, isSimulated: true)
        }
    }

    // MARK: - Disconnect / errors

    private func handleDisconnect() {
        let wasActive = detector.cancelForDisconnection()
        detectorState = detector.state
        isRolling = false
        motionService.notifyDisconnected()
        motionStatus = .waiting
        if wasActive {
            appendLog("AirPods motion disconnected — incomplete roll cancelled (no result)")
        } else {
            appendLog("AirPods motion disconnected")
        }
    }

    private func handleServiceMessage(_ message: String) {
        if message == "__availability_changed__" {
            appendLog("AirPods motion device appeared — restart tracking to connect")
            return
        }
        motionStatus = motionService.status
        appendLog(message)
    }

    // MARK: - Test hooks

    /// Feed a synthetic sample with explicit time (unit tests / previews).
    public func injectSampleForTesting(_ sample: MotionSample, at now: TimeInterval) {
        lastSample = sample
        let event = detector.process(sample: sample, now: now)
        detectorState = detector.state
        handleDetectorEvent(event, simulated: false)
    }

    public func disconnectForTesting() {
        handleDisconnect()
    }

    // MARK: - Log

    private func appendLog(_ message: String) {
        let time = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        eventLog.append("[\(time)] \(message)")
        if eventLog.count > maxLogEntries {
            eventLog.removeFirst(eventLog.count - maxLogEntries)
        }
    }

    public var lastFiveResults: [RollResult] {
        Array(rollHistory.prefix(5))
    }
}
