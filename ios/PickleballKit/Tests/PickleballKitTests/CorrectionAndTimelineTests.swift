import XCTest
@testable import PickleballKit

final class CorrectionAndTimelineTests: XCTestCase {
    let doubles = MatchConfig(scoringMode: .sideOut, format: .doubles)

    func testCorrectionRewritesPointWinner() {
        // A serving, tapped as winning — corrected to B, which is a side-out.
        let wrongTap = MatchEvent(ts: 40, kind: .pointWon(by: .a))
        let events = [
            wrongTap,
            MatchEvent(ts: 55, kind: .pointCorrected(target: wrongTap.id, winner: .b)),
        ]
        let state = ScoringEngine.state(of: events, config: doubles)
        XCTAssertEqual(state.currentGame.pointsA, 0)
        XCTAssertEqual(state.currentGame.servingTeam, .b)
        XCTAssertEqual(state.callout, "0-0-1")
    }

    func testLatestCorrectionWins() {
        let tap = MatchEvent(ts: 40, kind: .pointWon(by: .a))
        let events = [
            tap,
            MatchEvent(ts: 55, kind: .pointCorrected(target: tap.id, winner: .b)),
            MatchEvent(ts: 70, kind: .pointCorrected(target: tap.id, winner: .a)),
        ]
        let state = ScoringEngine.state(of: events, config: doubles)
        XCTAssertEqual(state.currentGame.pointsA, 1)
        XCTAssertEqual(state.currentGame.servingTeam, .a)
    }

    func testCorrectionAppliesEvenWhenQueryingBeforeItsTimestamp() {
        // The overlay at ts 45 must show the *corrected* history even though
        // the correction was tapped at ts 55.
        let wrongTap = MatchEvent(ts: 40, kind: .pointWon(by: .a))
        let events = [
            wrongTap,
            MatchEvent(ts: 55, kind: .pointCorrected(target: wrongTap.id, winner: .b)),
        ]
        let state = ScoringEngine.state(of: events, config: doubles, at: 45)
        XCTAssertEqual(state.currentGame.pointsA, 0)
        XCTAssertEqual(state.currentGame.servingTeam, .b)
    }

    func testStateAtTimestampExcludesLaterRallies() {
        let events = log(rallies(5, wonBy: .a), startingAt: 10, spacing: 30) // ts 10..130
        let mid = ScoringEngine.state(of: events, config: doubles, at: 75)
        XCTAssertEqual(mid.currentGame.pointsA, 3, "only the rallies at ts 10, 40, 70")
        let end = ScoringEngine.state(of: events, config: doubles)
        XCTAssertEqual(end.currentGame.pointsA, 5)
    }

    func testEventOrderIndependence() {
        let events = log(rallies(3, wonBy: .a) + rallies(1, wonBy: .b), startingAt: 10)
        let shuffled = ScoringEngine.state(of: Array(events.reversed()), config: doubles)
        let ordered = ScoringEngine.state(of: events, config: doubles)
        XCTAssertEqual(shuffled, ordered)
    }

    func testServerSetOverridesServe() {
        let events = [MatchEvent(ts: 5, kind: .serverSet(team: .b, serverNumber: 1))]
        let state = ScoringEngine.state(of: events, config: doubles)
        XCTAssertEqual(state.currentGame.servingTeam, .b)
        XCTAssertEqual(state.currentGame.serverNumber, 1)
    }

    func testSideSwitchTogglesEnds() {
        var state = ScoringEngine.state(of: log([.sideSwitch]), config: doubles)
        XCTAssertTrue(state.endsSwapped)
        state = ScoringEngine.state(of: log([.sideSwitch, .sideSwitch]), config: doubles)
        XCTAssertFalse(state.endsSwapped)
    }

    func testEventsRoundTripThroughCodable() throws {
        let tap = MatchEvent(ts: 40, kind: .pointWon(by: .a))
        let events = [
            tap,
            MatchEvent(ts: 55, kind: .pointCorrected(target: tap.id, winner: .b)),
            MatchEvent(ts: 60, kind: .serverSet(team: .a, serverNumber: nil)),
            MatchEvent(ts: 65, kind: .sideSwitch),
        ]
        let data = try JSONEncoder().encode(events)
        let decoded = try JSONDecoder().decode([MatchEvent].self, from: data)
        XCTAssertEqual(decoded, events)
        XCTAssertEqual(
            ScoringEngine.state(of: decoded, config: doubles),
            ScoringEngine.state(of: events, config: doubles)
        )
    }
}
