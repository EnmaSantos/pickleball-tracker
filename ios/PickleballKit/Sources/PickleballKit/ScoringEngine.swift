import Foundation

/// Pure fold from an event log to match state. No mutable score lives
/// anywhere else in the system.
public enum ScoringEngine {

    /// Computes match state from an event log.
    ///
    /// - Parameters:
    ///   - events: the log, in any order; folded in timestamp order (ties keep
    ///     the array's relative order).
    ///   - config: the match's scoring rules.
    ///   - ts: if given, only events with `ts <= t` are folded — the state at
    ///     that moment of the recording, which is what a score overlay needs.
    ///     Corrections are an exception: they rewrite history, so every
    ///     correction in the log applies regardless of the cutoff. A score
    ///     fixed from the Watch ten seconds late still renders corrected at
    ///     the frame the rally actually ended.
    public static func state(
        of events: [MatchEvent],
        config: MatchConfig,
        at ts: TimeInterval? = nil
    ) -> MatchState {
        // Latest correction per target wins, determined across the whole log.
        var corrections: [UUID: (ts: TimeInterval, winner: Team)] = [:]
        for event in events {
            if case .pointCorrected(let target, let winner) = event.kind {
                if let existing = corrections[target], existing.ts > event.ts { continue }
                corrections[target] = (event.ts, winner)
            }
        }

        // Swift's sort is not guaranteed stable, so ties on ts keep their
        // original array order via the offset.
        let folded = events
            .filter { event in ts.map { event.ts <= $0 } ?? true }
            .enumerated()
            .sorted { ($0.element.ts, $0.offset) < ($1.element.ts, $1.offset) }
            .map(\.element)

        var state = MatchState(
            config: config,
            completedGames: [],
            currentGame: .initial(config: config, index: 0),
            endsSwapped: false
        )

        for event in folded {
            switch event.kind {
            case .pointWon(let taggedWinner):
                let winner = corrections[event.id]?.winner ?? taggedWinner
                applyRally(wonBy: winner, to: &state)

            case .pointCorrected:
                break // already resolved above

            case .serverSet(let team, let serverNumber):
                state.currentGame.servingTeam = team
                if state.config.scoringMode == .sideOut, state.config.format == .doubles {
                    state.currentGame.serverNumber = serverNumber ?? state.currentGame.serverNumber
                }

            case .sideSwitch:
                state.endsSwapped.toggle()
            }
        }

        return state
    }

    private static func applyRally(wonBy winner: Team, to state: inout MatchState) {
        // A rally after a finished game opens the next one.
        if state.currentGame.isComplete {
            state.completedGames.append(state.currentGame)
            state.currentGame = .initial(config: state.config, index: state.completedGames.count)
        }

        switch state.config.scoringMode {
        case .rally:
            addPoint(to: winner, in: &state.currentGame)
            if winner != state.currentGame.servingTeam {
                state.currentGame.servingTeam = winner
            }

        case .sideOut:
            if winner == state.currentGame.servingTeam {
                addPoint(to: winner, in: &state.currentGame)
            } else if state.config.format == .doubles, state.currentGame.serverNumber == 1 {
                state.currentGame.serverNumber = 2
            } else {
                state.currentGame.servingTeam = winner
                state.currentGame.serverNumber = state.config.format == .doubles ? 1 : nil
            }
        }
    }

    private static func addPoint(to team: Team, in game: inout GameState) {
        if team == .a {
            game.pointsA += 1
        } else {
            game.pointsB += 1
        }
    }
}
