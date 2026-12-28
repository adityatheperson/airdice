import SwiftUI

/// Physical, tactile six-sided die with recessed pip wells and spring motion.
public struct DiceView: View {
    public var value: Int?
    public var isRolling: Bool
    public var size: CGFloat = 208

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animatedFace: Int = 5
    @State private var tumbleDirection: Double = 1.0

    public init(value: Int?, isRolling: Bool, size: CGFloat = 208) {
        self.value = value
        self.isRolling = isRolling
        self.size = size
    }

    private var cornerRadius: CGFloat { size * 0.21 }

    public var body: some View {
        ZStack {
            // Die body: warm obsidian slate with subtle top-lit bevel
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.19, green: 0.21, blue: 0.27),
                            Color(red: 0.10, green: 0.11, blue: 0.15)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: .black.opacity(0.65), radius: size * 0.13, x: 0, y: size * 0.08)

            // Recessed inner face well
            RoundedRectangle(cornerRadius: cornerRadius * 0.80, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.11, green: 0.12, blue: 0.16),
                            Color(red: 0.15, green: 0.17, blue: 0.22)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .padding(size * 0.075)

            // Face content
            if isRolling {
                pipGrid(for: animatedFace)
                    .frame(width: size, height: size)
            } else if let value {
                pipGrid(for: value)
                    .frame(width: size, height: size)
                    .transition(.scale(scale: 0.88).combined(with: .opacity))
            } else {
                idlePlaceholder
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(
            .degrees(isRolling && !reduceMotion ? 8.0 * tumbleDirection : 0)
        )
        .rotation3DEffect(
            .degrees(isRolling && !reduceMotion ? 12.0 * tumbleDirection : 0),
            axis: (x: 1, y: -1, z: 0),
            perspective: 0.55
        )
        .scaleEffect(isRolling && !reduceMotion ? (tumbleDirection > 0 ? 1.03 : 0.97) : 1.0)
        .animation(.easeInOut(duration: 0.09), value: tumbleDirection)
        .animation(.spring(response: 0.34, dampingFraction: 0.76), value: isRolling)
        .animation(.spring(response: 0.36, dampingFraction: 0.72), value: value)
        .onChange(of: isRolling) { _, rolling in
            if rolling {
                tumbleDirection = 1.0
                cycleFaces()
            } else {
                tumbleDirection = 0.0
            }
        }
        .onAppear {
            if isRolling {
                tumbleDirection = 1.0
                cycleFaces()
            } else {
                tumbleDirection = 0.0
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        if isRolling {
            return "Die rolling"
        } else if let value {
            return "Die showing \(value)"
        } else {
            return "Die waiting for first roll"
        }
    }

    private var idlePlaceholder: some View {
        pipGrid(for: 6)
            .opacity(0.22)
    }

    private func cycleFaces() {
        guard isRolling else {
            tumbleDirection = 0.0
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.095) {
            if isRolling {
                var next = Int.random(in: 1...6)
                if next == animatedFace {
                    next = (next % 6) + 1
                }
                animatedFace = next
                tumbleDirection = (tumbleDirection >= 0) ? -1.0 : 1.0
                cycleFaces()
            } else {
                tumbleDirection = 0.0
            }
        }
    }

    @ViewBuilder
    private func pipGrid(for face: Int) -> some View {
        let pips = Self.pipPositions(for: face)
        let isAce = (face == 1)
        GeometryReader { geo in
            let cell = min(geo.size.width, geo.size.height) / 3.25
            let pipDiameter = isAce ? cell * 0.56 : cell * 0.43
            ForEach(0..<pips.count, id: \.self) { i in
                let (col, row) = pips[i]
                Circle()
                    .fill(
                        isAce
                            ? LinearGradient(
                                colors: [
                                    Color(red: 0.98, green: 0.36, blue: 0.34),
                                    Color(red: 0.82, green: 0.20, blue: 0.22)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            : LinearGradient(
                                colors: [
                                    Color(red: 0.97, green: 0.98, blue: 1.0),
                                    Color(red: 0.84, green: 0.87, blue: 0.93)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                    )
                    .frame(width: pipDiameter, height: pipDiameter)
                    .shadow(color: .black.opacity(0.45), radius: 2, x: 0, y: 1.5)
                    .position(
                        x: geo.size.width / 2 + CGFloat(col) * cell * 0.64,
                        y: geo.size.height / 2 + CGFloat(row) * cell * 0.64
                    )
            }
        }
    }

    /// (col, row) offsets in units of -1 / 0 / +1.
    public static func pipPositions(for face: Int) -> [(Int, Int)] {
        switch face {
        case 1: return [(0, 0)]
        case 2: return [(-1, -1), (1, 1)]
        case 3: return [(-1, -1), (0, 0), (1, 1)]
        case 4: return [(-1, -1), (1, -1), (-1, 1), (1, 1)]
        case 5: return [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)]
        default: return [(-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1)]
        }
    }
}

/// Compact mini die face used in the roll history strip.
public struct MiniDieTile: View {
    public let result: RollResult

    public init(result: RollResult) {
        self.result = result
    }

    public var body: some View {
        VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Color(red: 0.14, green: 0.16, blue: 0.22))
                    .frame(width: 46, height: 46)

                miniPips(for: result.value)
                    .frame(width: 46, height: 46)
            }

            Text(result.isSimulated ? "SIM" : "#\(result.value)")
                .font(.caption2.monospacedDigit().weight(.medium))
                .foregroundStyle(
                    result.isSimulated
                        ? Color(red: 0.96, green: 0.76, blue: 0.32)
                        : Color(red: 0.62, green: 0.67, blue: 0.78)
                )
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Roll \(result.value)\(result.isSimulated ? ", simulated" : "")")
    }

    @ViewBuilder
    private func miniPips(for face: Int) -> some View {
        let pips = DiceView.pipPositions(for: face)
        let isAce = (face == 1)
        GeometryReader { geo in
            let cell = min(geo.size.width, geo.size.height) / 3.3
            let d = isAce ? cell * 0.55 : cell * 0.42
            ForEach(0..<pips.count, id: \.self) { i in
                let (col, row) = pips[i]
                Circle()
                    .fill(
                        isAce
                            ? Color(red: 0.96, green: 0.36, blue: 0.34)
                            : Color(red: 0.93, green: 0.95, blue: 0.99)
                    )
                    .frame(width: d, height: d)
                    .position(
                        x: geo.size.width / 2 + CGFloat(col) * cell * 0.66,
                        y: geo.size.height / 2 + CGFloat(row) * cell * 0.66
                    )
            }
        }
    }
}

#Preview {
    VStack(spacing: 28) {
        DiceView(value: 1, isRolling: false)
        DiceView(value: 6, isRolling: false)
    }
    .padding()
    .background(Color(red: 0.06, green: 0.07, blue: 0.10))
}
