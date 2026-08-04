import XCTest
@testable import PickleballKit

final class RallyScoringAndGameEndTests: XCTestCase {
    let rally = MatchConfig(scoringMode: .rally, format: .doubles)
    let sideOut = MatchConfig(scoringMode: .sideOut, format: .doubles)

    // MARK: Rally scoring

    func testEveryRallyScoresForItsWinner() {
        let state = ScoringEngine.state(
            of: log(rallies(2, wonBy: .a) + rallies(3, wonBy: .b)),
            config: rally
        )
        XCTAssertEqual(state.currentGame.pointsA, 2)
        XCTAssertEqual(state.currentGame.pointsB, 3)
    }

    func testServePassesToReceivingTeamWhenTheyWin() {
        let state = ScoringEngine.state(of: log(rallies(1, wonBy: .b)), config: rally)
        XCTAssertEqual(state.currentGame.servingTeam, .b)
        XCTAssertNil(state.currentGame.serverNumber, "rally scoring has no server numbers")
        XCTAssertEqual(state.callout, "1-0")
    }

    // MARK: Game end

    func testGameEndsAtTargetWithTwoPointLead() {
        let state = ScoringEngine.state(of: log(rallies(11, wonBy: .a)), config: rally)
        XCTAssertEqual(state.currentGame.winner, .a)
        XCTAssertTrue(state.currentGame.isComplete)
    }

    func testNoWinnerAtElevenTen() {
        let kinds = rallies(10, wonBy: .a) + rallies(10, wonBy: .b) + rallies(1, wonBy: .a)
        let state = ScoringEngine.state(of: log(kinds), config: rally)
        XCTAssertEqual(state.currentGame.pointsA, 11)
        XCTAssertEqual(state.currentGame.pointsB, 10)
        XCTAssertNil(state.currentGame.winner)
    }

    func testWinnerAtTwelveTen() {
        let kinds = rallies(10, wonBy: .a) + rallies(10, wonBy: .b) + rallies(2, wonBy: .a)
        let state = ScoringEngine.state(of: log(kinds), config: rally)
        XCTAssertEqual(state.currentGame.winner, .a)
    }

    func testWinByTwoDisabledEndsGameAtElevenTen() {
        var config = rally
        config.winByTwo = false
        let kinds = rallies(10, wonBy: .a) + rallies(10, wonBy: .b) + rallies(1, wonBy: .a)
        let state = ScoringEngine.state(of: log(kinds), config: config)
        XCTAssertEqual(state.currentGame.winner, .a)
    }

    func testSideOutGameEndsAtEleven() {
        // A serves the whole game out from 0-0-2.
        let state = ScoringEngine.state(of: log(rallies(11, wonBy: .a)), config: sideOut)
        XCTAssertEqual(state.currentGame.winner, .a)
    }

    // MARK: Multi-game flow

    func testNextRallyAfterGameEndOpensGameTwoWithAlternatedServe() {
        let kinds = rallies(11, wonBy: .a) + rallies(1, wonBy: .b)
        let state = ScoringEngine.state(of: log(kinds), config: rally)
        XCTAssertEqual(state.completedGames.count, 1)
        XCTAssertEqual(state.completedGames[0].winner, .a)
        XCTAssertEqual(state.gamesWon(by: .a), 1)
        // Game 2: B serves first (alternated), and just won the opening rally.
        XCTAssertEqual(state.currentGame.index, 1)
        XCTAssertEqual(state.currentGame.pointsB, 1)
        XCTAssertEqual(state.currentGame.pointsA, 0)
    }

    func testGameTwoStartsAtZeroZeroTwoInSideOut() {
        let kinds = rallies(11, wonBy: .a) + rallies(1, wonBy: .b)
        let state = ScoringEngine.state(of: log(kinds), config: sideOut)
        // B serves game 2 (alternated) starting on server 2 and won its own
        // opening rally: 1-0-2.
        XCTAssertEqual(state.currentGame.servingTeam, .b)
        XCTAssertEqual(state.callout, "1-0-2")
    }
}
