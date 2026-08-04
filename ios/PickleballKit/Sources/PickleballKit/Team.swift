/// One of the two sides in a match. Which real players make up a team lives
/// in the data layer (see DATA_MODEL.md); the scoring engine only needs A vs B.
public enum Team: String, Codable, CaseIterable, Equatable, Sendable {
    case a
    case b

    public var opponent: Team {
        self == .a ? .b : .a
    }
}
