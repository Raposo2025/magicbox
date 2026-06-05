//
//  MagicBoxTests.swift
//  MagicBoxTests
//
//  Created by Mario Raposo on 6/2/26.
//

import Testing
@testable import MagicBox

struct PuzzleLevelTests {

    @Test func sampleMazeDefinesRequiredLayout() {
        let level = PuzzleLevel.sampleMaze

        #expect(level.id == "sample-maze-1")
        #expect(level.boardSize == PuzzleSize(width: 12, height: 18))
        #expect(level.walls.count == 8)
        #expect(level.holes.count == 3)
        #expect(level.ballStartPosition == PuzzlePoint(x: 1.2, y: 1.2))
        #expect(level.finishZone == PuzzleRect(x: 9.7, y: 15.7, width: 1.5, height: 1.5))
    }

    @Test func puzzleRectConvenienceInitializerStoresOriginAndSize() {
        let rect = PuzzleRect(x: 1, y: 2, width: 3, height: 4)

        #expect(rect.origin == PuzzlePoint(x: 1, y: 2))
        #expect(rect.size == PuzzleSize(width: 3, height: 4))
    }

}
