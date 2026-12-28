import Foundation

/// One completed dice roll.
public struct RollResult: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let value: Int
    public let timestamp: Date
    public let isSimulated: Bool

    public init(value: Int, timestamp: Date = Date(), isSimulated: Bool = false) {
        precondition((1...6).contains(value), "Dice value must be 1...6")
        self.id = UUID()
        self.value = value
        self.timestamp = timestamp
        self.isSimulated = isSimulated
    }
}
