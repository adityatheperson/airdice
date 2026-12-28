import SwiftUI

/// Developer screen: live sensor values, detector state, thresholds, event log.
public struct DebugView: View {
    @ObservedObject var viewModel: DiceViewModel
    @Environment(\.dismiss) private var dismiss

    public init(viewModel: DiceViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        NavigationStack {
            List {
                Section("Connection & Telemetry") {
                    row("Status", viewModel.motionStatus.displayText)
                    row("Streaming", viewModel.motionService.isStreaming ? "YES" : "NO")
                    row("Device motion available", viewModel.motionService.isDeviceMotionAvailable ? "YES" : "NO")
                    row("Samples received", "\(viewModel.motionService.sampleCount)")
                    row("Sample rate", String(format: "%.1f Hz", viewModel.motionService.estimatedSampleRate))
                    row("Sample age", sampleAgeText)
                }

                Section("Rotation (rad/s)") {
                    row("X", num(last?.rotationX))
                    row("Y", num(last?.rotationY))
                    row("Z", num(last?.rotationZ))
                    row("Magnitude", num(last?.rotationMagnitude))
                }

                Section("User Acceleration (g)") {
                    row("X", num(last?.userAccelX))
                    row("Y", num(last?.userAccelY))
                    row("Z", num(last?.userAccelZ))
                    row("Magnitude", num(last?.accelerationMagnitude))
                }

                Section("Orientation (rad)") {
                    row("Roll", num(last?.roll))
                    row("Pitch", num(last?.pitch))
                    row("Yaw", num(last?.yaw))
                }

                Section("Roll Detector FSM") {
                    row("Current state", viewModel.detectorState.displayText)
                }

                Section("Detection Thresholds (Experimental)") {
                    thresholdStepper(
                        "Rotation start (rad/s)",
                        value: $viewModel.config.rotationStartThreshold,
                        range: 0.5...8.0, step: 0.1
                    )
                    thresholdStepper(
                        "Rotation stop (rad/s)",
                        value: $viewModel.config.rotationStopThreshold,
                        range: 0.1...4.0, step: 0.1
                    )
                    thresholdStepper(
                        "Acceleration start (g)",
                        value: $viewModel.config.accelerationStartThreshold,
                        range: 0.5...5.0, step: 0.1
                    )
                    thresholdStepper(
                        "Acceleration stop (g)",
                        value: $viewModel.config.accelerationStopThreshold,
                        range: 0.1...3.0, step: 0.1
                    )
                    thresholdStepper(
                        "Settling duration (s)",
                        value: $viewModel.config.settlingDuration,
                        range: 0.2...1.5, step: 0.1
                    )
                    thresholdStepper(
                        "Cooldown duration (s)",
                        value: $viewModel.config.cooldownDuration,
                        range: 0.0...3.0, step: 0.1
                    )
                    Button("Apply Thresholds") {
                        viewModel.applyConfig()
                    }
                    .fontWeight(.semibold)
                }

                Section("Event Log (Bounded 120)") {
                    if viewModel.eventLog.isEmpty {
                        Text("No events yet.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(viewModel.eventLog.indices.reversed(), id: \.self) { i in
                            Text(viewModel.eventLog[i])
                                .font(.caption.monospaced())
                        }
                    }
                }
            }
            .navigationTitle("Sensor Debug")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var last: MotionSample? { viewModel.lastSample }

    private var sampleAgeText: String {
        guard let t = viewModel.motionService.lastSampleReceivedAt else { return "no samples" }
        return String(format: "%.2f s", Date().timeIntervalSince(t))
    }

    private func num(_ v: Double?) -> String {
        guard let v else { return "—" }
        return String(format: "%+.3f", v)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .font(.body.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private func thresholdStepper(
        _ label: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                Spacer()
                Text(String(format: "%.2f", value.wrappedValue))
                    .font(.body.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range, step: step)
        }
        .padding(.vertical, 2)
    }
}
