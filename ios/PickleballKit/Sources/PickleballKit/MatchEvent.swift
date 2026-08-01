import Foundation

/// A timestamped fact on the recording timeline. Score state is never stored;
/// it is always a fold over these (see DATA_MODEL.md).
public struct MatchEvent: Identifiable, Codable, Equatable, Sendable {
    public enum Kind: Codable, Equatable, Sendable {
        /// A rally ended and `by` won it. Whether that becomes a point, a
        /// server change, or a side-out is the fold's job, not the caller's.
        case pointWon(by: Team)
        /// Rewrites the winner of an earlier `pointWon` event (identified by
        /// its id) without erasing it. The original stays in the log as a
        /// training label; the fold applies the corrected winner. The latest
        /// correction for a given target wins.
        case pointCorrected(target: UUID, winner: Team)
        /// Explicitly sets who serves next. Used at match start and for
        /// manual fixes; `serverNumber` is ignored outside side-out doubles.
        case serverSet(team: Team, serverNumber: Int?)
        /// Teams changed ends.
        case sideSwitch
    }

    public let id: UUID
    /// Seconds from recording start — must line up with video frames.
    public let ts: TimeInterval
    public let kind: Kind

    public init(id: UUID = UUID(), ts: TimeInterval, kind: Kind) {
        self.id = id
        self.ts = ts
        self.kind = kind
    }
}
