import SwiftUI

/// One matte ivory face. Animation work is cancelled when the roll or view ends.
public struct DiceView: View {
    public var value: Int?
    public var isRolling: Bool
    public var size: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animatedFace = 2
    @State private var tilt = 0.0

    public init(value: Int?, isRolling: Bool, size: CGFloat = 248) {
        self.value = value
        self.isRolling = isRolling
        self.size = size
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.15, style: .continuous)
                .fill(Color(red: 0.79, green: 0.76, blue: 0.69))
                .offset(y: size * 0.02)

            RoundedRectangle(cornerRadius: size * 0.15, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(red: 1, green: 0.99, blue: 0.94),
                             Color(red: 0.93, green: 0.91, blue: 0.85)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))

            if isRolling && !reduceMotion {
                pips(animatedFace)
            } else if !isRolling, let value {
                pips(value)
            } else {
                Image(systemName: "airpods")
                    .font(.system(size: size * 0.32, weight: .regular))
                    .foregroundStyle(ink.opacity(0.78))
            }
        }
        .frame(width: size, height: size)
        .compositingGroup()
        .shadow(color: .black.opacity(0.25), radius: 5, x: 0, y: 5)
        .shadow(color: .black.opacity(0.22), radius: 22, x: 0, y: 14)
        .rotationEffect(.degrees(isRolling && !reduceMotion ? tilt : 0))
        .offset(y: isRolling && !reduceMotion ? -5 : 0)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: isRolling)
        .task(id: animationKey) {
            tilt = 0
            guard isRolling && !reduceMotion else { return }
            let faces = [2, 5, 3, 6, 1, 4]
            var index = 0
            while !Task.isCancelled {
                animatedFace = faces[index % faces.count]
                withAnimation(.easeInOut(duration: 0.11)) {
                    tilt = index.isMultiple(of: 2) ? 7 : -7
                }
                index += 1
                do {
                    try await Task.sleep(for: .milliseconds(110))
                } catch {
                    return
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isRolling ? "Die rolling" :
            value.map { "Die showing \($0)" } ?? "Die waiting for first roll")
    }

    private var ink: Color { Color(red: 0.06, green: 0.15, blue: 0.13) }
    private var animationKey: String { "\(isRolling)-\(reduceMotion)" }

    private func pips(_ face: Int) -> some View {
        let positions = Self.pipPositions(for: face)
        return ZStack {
            ForEach(positions.indices, id: \.self) { index in
                Circle()
                    .fill(ink)
                    .frame(width: size * (face == 1 ? 0.18 : 0.14),
                           height: size * (face == 1 ? 0.18 : 0.14))
                    .offset(x: CGFloat(positions[index].0) * size * 0.26,
                            y: CGFloat(positions[index].1) * size * 0.26)
            }
        }
    }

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
