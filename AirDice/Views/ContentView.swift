import SwiftUI

public struct ContentView: View {
    @StateObject private var viewModel: DiceViewModel
    @State private var showDebug = false
    @State private var showSetup = false

    @MainActor
    public init(viewModel: DiceViewModel? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel ?? DiceViewModel())
    }

    // MARK: - Palette (tinted slate dark world)

    private let canvasTop = Color(red: 0.06, green: 0.07, blue: 0.11)
    private let canvasBottom = Color(red: 0.03, green: 0.04, blue: 0.07)
    private let elevatedSurface = Color(red: 0.10, green: 0.12, blue: 0.17)
    private let primaryText = Color(red: 0.95, green: 0.96, blue: 0.99)
    private let secondaryText = Color(red: 0.68, green: 0.73, blue: 0.84)
    private let mutedText = Color(red: 0.54, green: 0.59, blue: 0.70)
    private let accentBlue = Color(red: 0.27, green: 0.56, blue: 0.98)

    public var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [canvasTop, canvasBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 22) {
                        statusHeaderBar
                        dieStage
                        historyStrip
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                }
            }
            .safeAreaInset(edge: .bottom) {
                bottomControlBar
            }
            .navigationTitle("AirDice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showSetup = true
                    } label: {
                        Label("AirPods Setup", systemImage: "ear.badge.waveform")
                            .labelStyle(.iconOnly)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("AirPods setup instructions")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showDebug = true
                    } label: {
                        Label("Sensor Debug", systemImage: "slider.horizontal.3")
                            .labelStyle(.iconOnly)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Open sensor debugging and calibration")
                }
            }
            .sheet(isPresented: $showDebug) {
                DebugView(viewModel: viewModel)
            }
            .sheet(isPresented: $showSetup) {
                setupSheet
            }
            .onAppear {
                viewModel.startMotionTracking()
            }
        }
        .tint(accentBlue)
        .preferredColorScheme(.dark)
    }

    // MARK: - Top Status & Out-of-Ear Setup Strip

    private var statusHeaderBar: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 9, height: 9)

                Text(viewModel.motionStatus.displayText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(primaryText)

                if viewModel.lastSample != nil && viewModel.motionService.isStreaming {
                    Text("LIVE")
                        .font(.caption2.monospaced().weight(.bold))
                        .foregroundStyle(Color(red: 0.25, green: 0.88, blue: 0.56))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color(red: 0.25, green: 0.88, blue: 0.56).opacity(0.16))
                        )
                        .accessibilityLabel("Motion data is streaming live")
                }

                Spacer(minLength: 6)

                Button {
                    showSetup = true
                } label: {
                    HStack(spacing: 4) {
                        Text("Ear Detection Off?")
                            .font(.caption.weight(.medium))
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                    }
                    .foregroundStyle(secondaryText)
                }
                .frame(minHeight: 32)
            }

            if let sample = viewModel.lastSample, viewModel.motionService.isStreaming {
                HStack(spacing: 16) {
                    telemetryItem(
                        label: "ROT",
                        value: String(format: "%.1f rad/s", sample.rotationMagnitude),
                        highlighted: sample.rotationMagnitude >= viewModel.config.rotationStartThreshold
                    )
                    telemetryItem(
                        label: "ACC",
                        value: String(format: "%.2f g", sample.accelerationMagnitude),
                        highlighted: sample.accelerationMagnitude >= viewModel.config.accelerationStartThreshold
                    )
                    telemetryItem(
                        label: "FSM",
                        value: viewModel.detectorState.displayText,
                        highlighted: viewModel.detectorState == .rolling
                    )
                }
            } else {
                Text("Disable Automatic Ear Detection in Settings → Bluetooth → AirPods before rolling outside your ears.")
                    .font(.caption)
                    .foregroundStyle(secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(elevatedSurface)
        )
    }

    private func telemetryItem(label: String, value: String, highlighted: Bool) -> some View {
        HStack(spacing: 5) {
            Text(label)
                .font(.caption2.monospaced().weight(.semibold))
                .foregroundStyle(mutedText)
            Text(value)
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(highlighted ? Color(red: 0.98, green: 0.64, blue: 0.24) : primaryText)
        }
    }

    private var statusColor: Color {
        switch viewModel.motionStatus {
        case .ready:
            return Color(red: 0.25, green: 0.88, blue: 0.56)
        case .rolling:
            return Color(red: 0.98, green: 0.64, blue: 0.24)
        case .result:
            return accentBlue
        case .waiting:
            return Color(red: 0.96, green: 0.78, blue: 0.28)
        case .unavailable:
            return Color(red: 0.96, green: 0.36, blue: 0.36)
        }
    }

    // MARK: - Center Die Stage (unboxed focal point)

    private var dieStage: some View {
        VStack(spacing: 20) {
            DiceView(value: viewModel.currentValue, isRolling: viewModel.isRolling, size: 204)
                .padding(.top, 10)

            VStack(spacing: 6) {
                if viewModel.isRolling {
                    Text("Rolling...")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(primaryText)
                } else if let v = viewModel.currentValue {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("Rolled \(v)")
                            .font(.title.weight(.bold).monospacedDigit())
                            .foregroundStyle(primaryText)
                        if let latest = viewModel.rollHistory.first, latest.isSimulated {
                            Text("SIMULATED")
                                .font(.caption2.monospaced().weight(.bold))
                                .foregroundStyle(Color(red: 0.96, green: 0.78, blue: 0.28))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(Color(red: 0.96, green: 0.78, blue: 0.28).opacity(0.16))
                                )
                        }
                    }
                    .accessibilityLabel("Dice result \(v)")
                } else {
                    Text("Roll your AirPods")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(primaryText)
                }

                Text(statusMessage)
                    .font(.subheadline)
                    .foregroundStyle(secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    // MARK: - Last Five Rolls

    private var historyStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Recent Rolls")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(secondaryText)
                Spacer()
                if !viewModel.lastFiveResults.isEmpty {
                    Text("Last \(viewModel.lastFiveResults.count) of 5")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(mutedText)
                }
            }

            if viewModel.lastFiveResults.isEmpty {
                HStack(spacing: 10) {
                    ForEach(0..<5, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(elevatedSurface)
                            .frame(width: 46, height: 46)
                    }
                    Spacer(minLength: 0)
                }
                .accessibilityLabel("No rolls yet")
            } else {
                HStack(spacing: 10) {
                    ForEach(viewModel.lastFiveResults) { result in
                        MiniDieTile(result: result)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(.top, 4)
    }

    // MARK: - Bottom Pinned Control Bar

    private var bottomControlBar: some View {
        VStack(spacing: 6) {
            Button {
                viewModel.simulateRoll()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "dice.fill")
                    Text("Simulate Roll")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity, minHeight: 46)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(viewModel.isRolling)
            .accessibilityHint("Development and UI testing only. Does not use AirPods motion.")

            HStack {
                Text("Manual test mode — never reports AirPods connected.")
                    .font(.caption2)
                    .foregroundStyle(mutedText)
                Spacer()
                Button("Sensor Debug") {
                    showDebug = true
                }
                .font(.caption2.weight(.semibold))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial)
    }

    private var statusMessage: String {
        switch viewModel.motionStatus {
        case .waiting:
            return "Connect compatible AirPods (Pro or Max) to enable motion rolls."
        case .ready:
            return viewModel.hasEverRolled
                ? "Shake or roll your AirPods in your hand to roll again."
                : "Hold your AirPods outside your ears and shake to roll."
        case .unavailable:
            return viewModel.motionService.errorMessage
                ?? "AirPods are connected, but motion samples are not streaming."
        case .rolling:
            return "Motion detected — let the AirPods come to rest to reveal the face."
        case .result:
            return "Settled. Shake your AirPods again for the next roll."
        }
    }

    // MARK: - Setup Instructions Sheet

    private var setupSheet: some View {
        NavigationStack {
            List {
                Section("Required Before Rolling Outside Ears") {
                    setupStep(
                        number: "1",
                        title: "Connect Compatible AirPods",
                        detail: "Pair AirPods Pro, AirPods Max, or AirPods (3rd gen+) with motion sensors to this iPhone."
                    )
                    setupStep(
                        number: "2",
                        title: "Disable Automatic Ear Detection",
                        detail: "Open iPhone Settings → Bluetooth → tap ⓘ next to your AirPods → turn OFF Automatic Ear Detection."
                    )
                    setupStep(
                        number: "3",
                        title: "Hold AirPods Outside Your Ears",
                        detail: "Remove both AirPods from your ears and hold them in your hand like physical dice."
                    )
                    setupStep(
                        number: "4",
                        title: "Verify Live Sensor Stream",
                        detail: "Confirm the header shows “Ready to Roll” with the green LIVE badge before shaking."
                    )
                }

                Section("Hardware Limitation Notice") {
                    Text("Disabling Automatic Ear Detection does not guarantee motion data on every AirPods firmware or model. AirDice verifies that real CMHeadphoneMotionManager samples arrive and will explicitly report if your hardware stops streaming outside the ears.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("AirPods Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showSetup = false }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func setupStep(number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.subheadline.monospacedDigit().weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(Circle().fill(accentBlue))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ContentView()
}
