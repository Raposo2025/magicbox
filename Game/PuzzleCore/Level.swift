//
//  Level.swift
//  MagicBox
//
//  Created by Mario Raposo on 6/3/26.
//

nonisolated struct PuzzleSize: Equatable, Sendable {
    let width: Double
    let height: Double
}

nonisolated struct PuzzlePoint: Equatable, Sendable {
    let x: Double
    let y: Double
}

nonisolated struct PuzzleRect: Equatable, Sendable {
    let origin: PuzzlePoint
    let size: PuzzleSize

    init(origin: PuzzlePoint, size: PuzzleSize) {
        self.origin = origin
        self.size = size
    }

    init(x: Double, y: Double, width: Double, height: Double) {
        origin = PuzzlePoint(x: x, y: y)
        size = PuzzleSize(width: width, height: height)
    }
}

nonisolated struct PuzzleWall: Equatable, Sendable {
    let frame: PuzzleRect
}

nonisolated struct PuzzleHole: Equatable, Sendable {
    let center: PuzzlePoint
    let radius: Double
}

nonisolated struct PuzzleLevel: Equatable, Sendable {
    let id: String
    let name: String
    let boardSize: PuzzleSize
    let walls: [PuzzleWall]
    let holes: [PuzzleHole]
    let ballStartPosition: PuzzlePoint
    let finishZone: PuzzleRect
}

nonisolated extension PuzzleLevel {
    static let sampleMaze = PuzzleLevel(
        id: "sample-maze-1",
        name: "Sample Tilt Maze",
        boardSize: PuzzleSize(width: 12, height: 18),
        walls: [
            PuzzleWall(frame: PuzzleRect(x: 0, y: 0, width: 12, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 0, y: 17.6, width: 12, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 0, y: 0, width: 0.4, height: 18)),
            PuzzleWall(frame: PuzzleRect(x: 11.6, y: 0, width: 0.4, height: 18)),
            PuzzleWall(frame: PuzzleRect(x: 2.2, y: 2.6, width: 0.4, height: 9.2)),
            PuzzleWall(frame: PuzzleRect(x: 4.2, y: 11.4, width: 5.2, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 7.2, y: 3.2, width: 0.4, height: 6.8)),
            PuzzleWall(frame: PuzzleRect(x: 3.8, y: 5.6, width: 4.8, height: 0.4))
        ],
        holes: [
            PuzzleHole(center: PuzzlePoint(x: 4.4, y: 4.2), radius: 0.45),
            PuzzleHole(center: PuzzlePoint(x: 6.1, y: 9.5), radius: 0.45),
            PuzzleHole(center: PuzzlePoint(x: 9.2, y: 13.1), radius: 0.5)
        ],
        ballStartPosition: PuzzlePoint(x: 1.2, y: 1.2),
        finishZone: PuzzleRect(x: 9.7, y: 15.7, width: 1.5, height: 1.5)
    )
}
