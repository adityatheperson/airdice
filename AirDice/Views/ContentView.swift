import SwiftUI
import UIKit

enum TableStyle {
    static let background = Color(red: 0.039, green: 0.09, blue: 0.086)
    static let center = Color(red: 0.098, green: 0.23, blue: 0.204)
    static let ivory = Color(red: 0.965, green: 0.953, blue: 0.914)
    static let secondary = Color(red: 0.706, green: 0.784, blue: 0.753)
    static let mint = Color(red: 0.573, green: 0.898, blue: 0.78)
    static let amber = Color(red: 1, green: 0.824, blue: 0.541)
}

enum MotionConnectionPresentation {
    case waiting, checking, unavailable, live

    @MainActor
    static func resolve(service: HeadphoneMotionService, now: Date, requestedAt: Date) -> Self {
        if service.status == .unavailable { return .unavailable }
        guard service.isStreaming, service.status != .waiting else { return .waiting }
        if service.sampleCount > 0, service.errorMessage == nil,
           let last = service.lastSampleReceivedAt,
           (0...3).contains(now.timeIntervalSince(last)) {
            return .live
        }
        return service.sampleCount == 0 && now.timeIntervalSince(requestedAt) < 3
            ? .checking : .unavailable
    }

    var title: String {
        switch self {
        case .waiting: return "Waiting for AirPods"
        case .checking: return "Checking for motion…"
        case .unavailable: return "Motion unavailable"
        case .live: return "Ready to roll"
        }
    }
}

public struct ContentView: View {
    @StateObject private var viewModel: DiceViewModel
    @ObservedObject private var service: HeadphoneMotionService
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorSchemeContrast) private var contrast
    @State private var showDebug = false
    @State private var showSetup = false
    @State private var simulationInProgress = false
    @State private var trackingRequestedAt = Date()

    @MainActor
    public init(viewModel: DiceViewModel? = nil) {
        let model = viewModel ?? DiceViewModel()
        _viewModel = StateObject(wrappedValue: model)
        _service = ObservedObject(wrappedValue: model.motionService)
    }

    public var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let live = hasFreshMotion(at: context.date)
                    let compact = geometry.size.width > geometry.size.height
                        && !typeSize.isAccessibilitySize
                    ScrollView {
                        Group {
                            if compact {
                                HStack(spacing: 32) {
                                    die(live: live, size: min(geometry.size.height * 0.72, 248))
                                        .frame(maxWidth: .infinity)
                                    VStack(spacing: 24) {
                                        connection(live: live, now: context.date)
                                        caption(live: live)
                                        history
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                            } else {
                                VStack(spacing: 0) {
                                    connection(live: live, now: context.date)
                                    Spacer(minLength: 36)
                                    die(live: live, size: min(
                                        geometry.size.width * 0.64,
                                        max(176, geometry.size.height * 0.40), 292
                                    ))
                                    .padding(.bottom, 32)
                                    caption(live: live)
                                    Spacer(minLength: 40)
                                    history
                                }
                            }
                        }
                        .padding(.horizontal, geometry.size.width < 360 ? 20 : 28)
                        .padding(.top, 12)
                        .padding(.bottom, 28)
                        .frame(minHeight: geometry.size.height)
                    }
                    .scrollIndicators(.hidden)
                }
                .background {
                    RadialGradient(
                        colors: [TableStyle.center, TableStyle.background],
                        center: .init(x: 0.5, y: 0.40),
                        startRadius: 0, endRadius: geometry.size.width * 0.85
                    )
                    .ignoresSafeArea()
                }
            }
            .navigationTitle("AirDice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showSetup = true } label: {
                        Image(systemName: "questionmark.circle")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Set up AirPods")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showDebug = true } label: {
                        Image(systemName: "slider.horizontal.3")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Sensor debug and manual test")
                }
            }
            .sheet(isPresented: $showSetup) { setup }
            .sheet(isPresented: $showDebug) {
                DebugView(viewModel: viewModel, trackingRequestedAt: trackingRequestedAt) {
                    simulationInProgress = true
                    showDebug = false
                }
            }
            .task {
                trackingRequestedAt = .now
                viewModel.startMotionTracking()
                #if DEBUG
                // Explicit UI-review entry points; never synthesize sensor input.
                let arguments = ProcessInfo.processInfo.arguments
                showDebug = arguments.contains("-review-debug")
                showSetup = arguments.contains("-review-setup")
                if arguments.contains("-review-simulate") {
                    simulationInProgress = true
                    viewModel.simulateRoll()
                }
                #endif
            }
            .onChange(of: viewModel.isRolling) { _, rolling in
                if !rolling { simulationInProgress = false }
            }
            .onChange(of: viewModel.rollHistory.first?.id) { _, _ in
                guard let result = viewModel.rollHistory.first else { return }
                UIAccessibility.post(
                    notification: .announcement,
                    argument: "\(result.isSimulated ? "Simulated roll" : "Rolled") \(result.value)"
                )
            }
        }
        .tint(TableStyle.mint)
        .preferredColorScheme(.dark)
    }

    private var secondary: Color {
        contrast == .increased ? TableStyle.ivory : TableStyle.secondary
    }

    private func hasFreshMotion(at now: Date) -> Bool {
        MotionConnectionPresentation.resolve(
            service: service, now: now, requestedAt: trackingRequestedAt
        ) == .live
    }

    private func connection(live: Bool, now: Date) -> some View {
        let state = MotionConnectionPresentation.resolve(
            service: service, now: now, requestedAt: trackingRequestedAt
        )
        let fault = state == .unavailable
        let title = live
            ? (viewModel.isRolling && !simulationInProgress ? "AirPods active" : "Ready to roll")
            : state.title
        return Label(title, systemImage: fault ? "exclamationmark.circle" : "airpods")
            .font(.subheadline.weight(.medium))
            .foregroundStyle(live ? TableStyle.mint : (fault ? TableStyle.amber : secondary))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier("motion-status")
    }

    private func die(live: Bool, size: CGFloat) -> some View {
        DiceView(value: viewModel.currentValue,
                 isRolling: viewModel.isRolling && (live || simulationInProgress),
                 size: size)
    }

    private func caption(live: Bool) -> some View {
        VStack(spacing: 8) {
            Text(resultTitle(live: live))
                .font(.title2.weight(.semibold))
                .foregroundStyle(simulationInProgress || latestIsSimulated
                    ? TableStyle.amber : TableStyle.ivory)
                .multilineTextAlignment(.center)
                .contentTransition(.numericText())
                .accessibilityIdentifier("roll-caption")

            if live {
                Text(viewModel.isRolling ? "Let them come to rest." : "Hold them outside your ears.")
                    .font(.body)
                    .foregroundStyle(secondary)
                    .multilineTextAlignment(.center)
            } else {
                Button("Set up AirPods", systemImage: "arrow.up.right") {
                    showSetup = true
                }
                .font(.body.weight(.medium))
                .frame(minHeight: 44)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 92, alignment: .top)
    }

    private var latestIsSimulated: Bool {
        viewModel.rollHistory.first?.isSimulated == true
    }

    private func resultTitle(live: Bool) -> String {
        if simulationInProgress && viewModel.isRolling { return "Simulating…" }
        if viewModel.isRolling && live {
            return viewModel.detectorState == .settling ? "Let them settle" : "Rolling…"
        }
        if let value = viewModel.currentValue {
            if latestIsSimulated { return "Simulated roll: \(value)" }
            return live ? "Rolled \(value)" : "Last roll: \(value)"
        }
        switch MotionConnectionPresentation.resolve(
            service: service, now: .now, requestedAt: trackingRequestedAt
        ) {
        case .live: return "Shake your AirPods"
        case .waiting: return "Connect your AirPods"
        case .checking: return "Hold AirPods in your hand"
        case .unavailable: return "Check AirPods setup"
        }
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Recent rolls")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(secondary)
            if viewModel.lastFiveResults.isEmpty {
                Text("No rolls yet")
                    .font(.body)
                    .foregroundStyle(secondary)
                    .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
            } else if typeSize.isAccessibilitySize {
                ForEach(Array(viewModel.lastFiveResults.enumerated()), id: \.element.id) { index, result in
                    HStack {
                        Text(index == 0 ? "Latest" : "Previous")
                        Spacer()
                        Text("\(result.value)").monospacedDigit()
                        if result.isSimulated { Text("Sim").foregroundStyle(TableStyle.amber) }
                    }
                    .font(.body)
                    .foregroundStyle(TableStyle.ivory)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(historyLabel(at: index))
                }
            } else {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(0..<5, id: \.self) { index in
                        VStack(spacing: 5) {
                            if index < viewModel.lastFiveResults.count {
                                let result = viewModel.lastFiveResults[index]
                                Text("\(result.value)")
                                    .font(.title.weight(index == 0 ? .semibold : .regular).monospacedDigit())
                                    .foregroundStyle(index == 0 ? TableStyle.ivory : secondary)
                                Text(result.isSimulated ? "Sim" : " ")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(TableStyle.amber)
                            } else {
                                Text("—").font(.title).foregroundStyle(secondary.opacity(0.5))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(historyLabel(at: index))
                        .accessibilityHidden(index >= viewModel.lastFiveResults.count)
                    }
                }
            }
        }
        .frame(maxWidth: 360)
        .frame(maxWidth: .infinity)
    }

    private func historyLabel(at index: Int) -> String {
        guard index < viewModel.lastFiveResults.count else { return "" }
        let result = viewModel.lastFiveResults[index]
        return "\(index == 0 ? "Latest roll" : "Previous roll"), \(result.value)\(result.isSimulated ? ", simulated" : "")"
    }

    private var setup: some View {
        NavigationStack {
            List {
                Section {
                    Label {
                        Text("Your AirPods are the dice controller. Hold them in your hand, shake, then let them settle.")
                    } icon: {
                        Image(systemName: "airpods")
                    }
                }
                Section("Before your first roll") {
                    setupStep("1", "Connect your AirPods",
                              "Connect compatible AirPods to this iPhone.")
                    setupStep("2", "Turn off Automatic Ear Detection",
                              "Settings → Bluetooth → ⓘ beside your AirPods → Automatic Ear Detection off.")
                    setupStep("3", "Keep them outside your ears",
                              "Hold the AirPods in your hand. Wait for “Ready to roll,” then shake gently and let them come to rest.")
                }
                Section {
                    Text("Some AirPods models or firmware stop sending motion outside the ears, even with Automatic Ear Detection off. AirDice only shows readiness when real motion samples arrive.")
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Hardware compatibility")
                }
            }
            .navigationTitle("Set up AirPods")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showSetup = false }
                }
            }
        }
        .tint(TableStyle.mint)
        .preferredColorScheme(.dark)
    }

    private func setupStep(_ number: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(number).font(.body.monospacedDigit()).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
    }
}

#Preview {
    ContentView()
}
