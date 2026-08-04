import Foundation
@testable import PickleballKit

/// Builds an event log with evenly spaced timestamps, for tests where only
/// the order matters.
func log(_ kinds: [MatchEvent.Kind], startingAt start: TimeInterval = 10, spacing: TimeInterval = 30) -> [MatchEvent] {
    kinds.enumerated().map { offset, kind in
        MatchEvent(ts: start + TimeInterval(offset) * spacing, kind: kind)
    }
}

/// `count` consecutive rallies won by `team`.
func rallies(_ count: Int, wonBy team: Team) -> [MatchEvent.Kind] {
    Array(repeating: .pointWon(by: team), count: count)
}
