//
//  PuzzleStatusRulesTests.swift
//  MagicBoxTests
//
//  Created by Codex on 6/5/26.
//

import Testing
@testable import MagicBox

struct PuzzleStatusRulesTests {

    @Test func ballOverlappingHoleFailsLevel() {
        let rules = PuzzleStatusRules(level: .sampleMaze, ballRadius: 0.55)

        let status = rules.status(for: PuzzlePoint(x: 4.4, y: 4.2))

        #expect(status == .failed)
    }

    @Test func ballOverlappingFinishZoneCompletesLevel() {
        let rules = PuzzleStatusRules(level: .sampleMaze, ballRadius: 0.55)

        let status = rules.status(for: PuzzlePoint(x: 10.45, y: 16.45))

        #expect(status == .completed)
    }

    @Test func ballAwayFromHazardsAndFinishKeepsPlaying() {
        let rules = PuzzleStatusRules(level: .sampleMaze, ballRadius: 0.55)

        let status = rules.status(for: PuzzlePoint(x: 1.2, y: 1.2))

        #expect(status == .playing)
    }

    @Test func holeFailureTakesPriorityOverFinishZone() {
        let level = PuzzleLevel(
            id: "overlap",
            name: "Overlap",
            boardSize: PuzzleSize(width: 4, height: 4),
            walls: [],
            holes: [
                PuzzleHole(center: PuzzlePoint(x: 2, y: 2), radius: 0.5)
            ],
            ballStartPosition: PuzzlePoint(x: 1, y: 1),
            finishZone: PuzzleRect(x: 1.5, y: 1.5, width: 1, height: 1)
        )
        let rules = PuzzleStatusRules(level: level, ballRadius: 0.25)

        let status = rules.status(for: PuzzlePoint(x: 2, y: 2))

        #expect(status == .failed)
    }

    @Test func reducedHoleScaleRequiresCloserOverlapToFail() {
        let rules = PuzzleStatusRules(level: .sampleMaze, ballRadius: 0.2, holeRadiusScale: 0.4)

        let safeStatus = rules.status(for: PuzzlePoint(x: 5.0, y: 4.2))
        let failStatus = rules.status(for: PuzzlePoint(x: 4.55, y: 4.2))

        #expect(safeStatus == .playing)
        #expect(failStatus == .failed)
    }

}
