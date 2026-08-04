/// How points are awarded and the serve rotates.
public enum ScoringMode: String, Codable, Equatable, Sendable {
    /// Traditional scoring: only the serving team scores. Doubles uses two
    /// server numbers per side-out and each game starts at "0-0-2".
    case sideOut
    /// Every rally scores for its winner. The serve passes to the winner when
    /// the receiving team takes a rally. No server numbers.
    ///
    /// Note: the MLP "freeze" rule (game point must be won on serve) is not
    /// implemented; `winByTwo` is the only end-of-game modifier.
    case rally
}

public enum MatchFormat: String, Codable, Equatable, Sendable {
    case singles
    case doubles
}

/// Match settings the scoring fold depends on. Immutable for the life of a
/// match — changing rules mid-match would make historical scores ambiguous.
public struct MatchConfig: Codable, Equatable, Sendable {
    public var scoringMode: ScoringMode
    public var format: MatchFormat
    /// Points needed to win a game (11, 15, or 21 in practice; not enforced).
    public var targetScore: Int
    public var winByTwo: Bool
    /// Team serving first in game 1. Subsequent games alternate the first
    /// serve; emit a `serverSet` event to override for a specific game.
    public var firstServingTeam: Team

    public init(
        scoringMode: ScoringMode = .sideOut,
        format: MatchFormat = .doubles,
        targetScore: Int = 11,
        winByTwo: Bool = true,
        firstServingTeam: Team = .a
    ) {
        self.scoringMode = scoringMode
        self.format = format
        self.targetScore = targetScore
        self.winByTwo = winByTwo
        self.firstServingTeam = firstServingTeam
    }
}
