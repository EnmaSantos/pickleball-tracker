import XCTest
@testable import PickleballKit

final class SideOutScoringTests: XCTestCase {
    let doubles = MatchConfig(scoringMode: .sideOut, format: .doubles)
    let singles = MatchConfig(scoringMode: .sideOut, format: .singles)

    func testDoublesGameStartsAtZeroZeroTwo() {
        let state = ScoringEngine.state(of: [], config: doubles)
        XCTAssertEqual(state.currentGame.servingTeam, .a)
        XCTAssertEqual(state.currentGame.serverNumber, 2)
        XCTAssertEqual(state.callout, "0-0-2")
    }

    func testServingTeamScoresAndKeepsServing() {
        let state = ScoringEngine.state(of: log(rallies(3, wonBy: .a)), config: doubles)
        XCTAssertEqual(state.currentGame.pointsA, 3)
        XCTAssertEqual(state.currentGame.pointsB, 0)
        XCTAssertEqual(state.currentGame.servingTeam, .a)
        XCTAssertEqual(state.currentGame.serverNumber, 2)
        XCTAssertEqual(state.callout, "3-0-2")
    }

    func testReceivingTeamWinningRallyScoresNoPoint() {
        let state = ScoringEngine.state(of: log(rallies(1, wonBy: .b)), config: doubles)
        XCTAssertEqual(state.currentGame.pointsA, 0)
        XCTAssertEqual(state.currentGame.pointsB, 0)
    }

    func testFirstServingTeamSidesOutAfterOneLostRally() {
        // Game starts on server 2, so one lost rally hands the serve over.
        let state = ScoringEngine.state(of: log(rallies(1, wonBy: .b)), config: doubles)
        XCTAssertEqual(state.currentGame.servingTeam, .b)
        XCTAssertEqual(state.currentGame.serverNumber, 1)
        XCTAssertEqual(state.callout, "0-0-1")
    }

    func testServerProgressionOneThenTwoThenSideOut() {
        // B sides out A, then loses two rallies: server 1 -> server 2 -> side-out.
        var kinds: [MatchEvent.Kind] = rallies(1, wonBy: .b) // A out, B serves at 1
        kinds += rallies(1, wonBy: .a) // B's server 1 loses -> server 2
        var state = ScoringEngine.state(of: log(kinds), config: doubles)
        XCTAssertEqual(state.currentGame.servingTeam, .b)
        XCTAssertEqual(state.currentGame.serverNumber, 2)
        XCTAssertEqual(state.currentGame.pointsA, 0, "receivers do not score in side-out")

        kinds += rallies(1, wonBy: .a) // B's server 2 loses -> side-out to A
        state = ScoringEngine.state(of: log(kinds), config: doubles)
        XCTAssertEqual(state.currentGame.servingTeam, .a)
        XCTAssertEqual(state.currentGame.serverNumber, 1)
    }

    func testSinglesHasNoServerNumber() {
        let state = ScoringEngine.state(of: log(rallies(2, wonBy: .a)), config: singles)
        XCTAssertNil(state.currentGame.serverNumber)
        XCTAssertEqual(state.callout, "2-0")
    }

    func testSinglesSideOutOnFirstLostRally() {
        let state = ScoringEngine.state(of: log(rallies(1, wonBy: .b)), config: singles)
        XCTAssertEqual(state.currentGame.servingTeam, .b)
        XCTAssertEqual(state.currentGame.pointsB, 0)
        XCTAssertEqual(state.callout, "0-0")
    }

    func testCalloutPutsServingTeamScoreFirst() {
        // A scores 2, sides out; B scores 1. B now serving: "1-2-...".
        var kinds = rallies(2, wonBy: .a)
        kinds += rallies(1, wonBy: .b) // side-out (A was on server 2)
        kinds += rallies(1, wonBy: .b) // B scores
        let state = ScoringEngine.state(of: log(kinds), config: doubles)
        XCTAssertEqual(state.callout, "1-2-1")
    }
}
