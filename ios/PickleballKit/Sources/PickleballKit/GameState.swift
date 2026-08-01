/// Score of a single game, plus who serves. Produced by the fold — construct
/// via `ScoringEngine`, not by hand.
public struct GameState: Equatable, Sendable {
    public let config: MatchConfig
    /// 0-based position of this game within the match.
    public let index: Int

    public internal(set) var pointsA: Int
    public internal(set) var pointsB: Int
    public internal(set) var servingTeam: Team
    /// 1 or 2 in side-out doubles; nil in singles and rally scoring.
    public internal(set) var serverNumber: Int?

    /// Fresh game. Side-out doubles starts on server 2 (the "0-0-2" rule);
    /// first serve alternates between games starting from
    /// `config.firstServingTeam`.
    static func initial(config: MatchConfig, index: Int) -> GameState {
        GameState(
            config: config,
            index: index,
            pointsA: 0,
            pointsB: 0,
            servingTeam: index.isMultiple(of: 2)
                ? config.firstServingTeam
                : config.firstServingTeam.opponent,
            serverNumber: (config.scoringMode == .sideOut && config.format == .doubles) ? 2 : nil
        )
    }

    public func points(for team: Team) -> Int {
        team == .a ? pointsA : pointsB
    }

    public var winner: Team? {
        let leader: Team = pointsA >= pointsB ? .a : .b
        let lead = abs(pointsA - pointsB)
        guard points(for: leader) >= config.targetScore,
              lead >= (config.winByTwo ? 2 : 1)
        else { return nil }
        return leader
    }

    public var isComplete: Bool {
        winner != nil
    }

    /// The score as it would be called on court: serving team's score first,
    /// with the server number appended in side-out doubles ("6-4-2").
    public var callout: String {
        let s = points(for: servingTeam)
        let r = points(for: servingTeam.opponent)
        if let n = serverNumber {
            return "\(s)-\(r)-\(n)"
        }
        return "\(s)-\(r)"
    }
}

/// Full match view at a moment in time: finished games plus the game in
/// progress.
public struct MatchState: Equatable, Sendable {
    public let config: MatchConfig
    public internal(set) var completedGames: [GameState]
    public internal(set) var currentGame: GameState
    /// Toggled by each `sideSwitch` event. False means teams are on the ends
    /// they started the match on.
    public internal(set) var endsSwapped: Bool

    public func gamesWon(by team: Team) -> Int {
        completedGames.filter { $0.winner == team }.count
    }

    public var callout: String {
        currentGame.callout
    }
}
