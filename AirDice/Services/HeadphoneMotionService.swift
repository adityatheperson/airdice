import CoreMotion
import Foundation

/// Owns CMHeadphoneMotionManager and streams AirPods motion samples.
///
/// Never falls back to iPhone sensors. If headphone motion is unavailable,
/// it reports that explicitly instead of fabricating data.
@MainActor
public final class HeadphoneMotionService: ObservableObject {
    @Published public private(set) var status: MotionStatus = .waiting
    @Published public private(set) var lastSample: MotionSample?
    @Published public private(set) var lastSampleReceivedAt: Date?
    @Published public private(set) var errorMessage: String?
    @Published public private(set) var isStreaming = false
    @Published public private(set) var sampleCount: Int = 0

    /// Called on the main actor for every live AirPods sample.
    public var onSample: ((MotionSample) -> Void)?
    public var onDisconnect: (() -> Void)?
    public var onError: ((String) -> Void)?

    private let motionManager = CMHeadphoneMotionManager()
    private let motionQueue = OperationQueue()
    private var watchdogTimer: Timer?
    private var availabilityTimer: Timer?
    private var startTime = Date()

    public init() {
        motionQueue.name = "AirDice.HeadphoneMotion"
        motionQueue.maxConcurrentOperationCount = 1
    }

    public var isDeviceMotionAvailable: Bool {
        motionManager.isDeviceMotionAvailable
    }

    public func start() {
        guard !isStreaming else { return }
        errorMessage = nil

        guard motionManager.isDeviceMotionAvailable else {
            status = .waiting
            errorMessage = "No compatible AirPods motion device is available. Connect supported AirPods (Pro/Max with motion sensors)."
            scheduleAvailabilityPolling()
            onError?(errorMessage ?? "Motion unavailable")
            return
        }

        startTime = Date()
        sampleCount = 0
        isStreaming = true
        status = .ready

        motionManager.startDeviceMotionUpdates(
            to: motionQueue,
            withHandler: { [weak self] motion, error in
                guard let self else { return }
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.handleMotion(motion, error: error)
                }
            }
        )
        startWatchdog()
        stopAvailabilityPolling()
    }

    public func stop() {
        guard isStreaming else { return }
        motionManager.stopDeviceMotionUpdates()
        isStreaming = false
        watchdogTimer?.invalidate()
        watchdogTimer = nil
    }

    private func handleMotion(_ motion: CMDeviceMotion?, error: Error?) {
        if let error {
            errorMessage = "Motion error: \(error.localizedDescription)"
            status = .unavailable
            onError?(errorMessage ?? "Motion error")
            return
        }
        guard let motion else { return }

        let sample = MotionSample(
            timestamp: motion.timestamp,
            rotationX: motion.rotationRate.x,
            rotationY: motion.rotationRate.y,
            rotationZ: motion.rotationRate.z,
            userAccelX: motion.userAcceleration.x,
            userAccelY: motion.userAcceleration.y,
            userAccelZ: motion.userAcceleration.z,
            roll: motion.attitude.roll,
            pitch: motion.attitude.pitch,
            yaw: motion.attitude.yaw
        )
        lastSample = sample
        lastSampleReceivedAt = Date()
        sampleCount += 1
        onSample?(sample)
    }

    /// Approximate live sample rate (samples / second since start).
    public var estimatedSampleRate: Double {
        guard let last = lastSampleReceivedAt else { return 0 }
        let elapsed = last.timeIntervalSince(startTime)
        guard elapsed > 0.5 else { return 0 }
        return Double(sampleCount) / elapsed
    }

    /// Age of the most recent sample in seconds. Nil if none received.
    public var sampleAge: TimeInterval? {
        guard let last = lastSampleReceivedAt else { return nil }
        return Date().timeIntervalSince(last)
    }

    // MARK: - Watchdog & availability polling

    private func startWatchdog() {
        watchdogTimer?.invalidate()
        watchdogTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor [weak self] in
                guard let self, self.isStreaming else { return }
                // If the manager reports unavailable mid-stream, surface it.
                if !self.motionManager.isDeviceMotionAvailable {
                    self.status = .waiting
                    self.onDisconnect?()
                    return
                }
                // If samples stopped arriving, report honestly.
                if let age = self.sampleAge, age > 3.0 {
                    self.status = .unavailable
                    self.errorMessage = "AirPods connected but no motion samples received for \(String(format: "%.1f", age))s. The connected model may stop streaming when out of ears, or Automatic Ear Detection may be interfering."
                }
            }
        }
    }

    private func scheduleAvailabilityPolling() {
        stopAvailabilityPolling()
        availabilityTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                if self.motionManager.isDeviceMotionAvailable && !self.isStreaming {
                    // Device appeared; caller (ViewModel) restarts via start().
                    self.errorMessage = nil
                    self.onError?("__availability_changed__")
                }
            }
        }
    }

    private func stopAvailabilityPolling() {
        availabilityTimer?.invalidate()
        availabilityTimer = nil
    }

    /// Called when the detector reports rolling/result so the status line matches.
    public func setRollingStatus(_ rolling: Bool, hasResult: Bool = false) {
        guard isStreaming else { return }
        if rolling {
            status = .rolling
        } else if hasResult {
            status = .result
        } else {
            // Only downgrade rolling/result back to ready, never override
            // waiting/unavailable.
            if status == .rolling || status == .result {
                status = .ready
            }
        }
    }

    public func notifyDisconnected() {
        status = .waiting
    }
}
