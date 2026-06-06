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
        name: "Reference Maze",
        boardSize: PuzzleSize(width: 12, height: 18),
        walls: [
            PuzzleWall(frame: PuzzleRect(x: 0, y: 0, width: 12, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 0, y: 17.6, width: 12, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 0, y: 0, width: 0.4, height: 18)),
            PuzzleWall(frame: PuzzleRect(x: 11.6, y: 0, width: 0.4, height: 18)),
            PuzzleWall(frame: PuzzleRect(x: 4.6, y: 0.0, width: 0.4, height: 2.6)),
            PuzzleWall(frame: PuzzleRect(x: 1.4, y: 1.2, width: 2.2, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 6.0, y: 1.2, width: 4.2, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 3.2, y: 1.2, width: 0.4, height: 2.8)),
            PuzzleWall(frame: PuzzleRect(x: 8.2, y: 1.2, width: 0.4, height: 2.8)),
            PuzzleWall(frame: PuzzleRect(x: 0.0, y: 2.6, width: 1.6, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 4.6, y: 2.6, width: 1.8, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 10.0, y: 2.6, width: 2.0, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 6.4, y: 2.6, width: 0.4, height: 3.0)),
            PuzzleWall(frame: PuzzleRect(x: 3.2, y: 3.8, width: 2.2, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 8.2, y: 3.8, width: 2.0, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 2.8, y: 4.0, width: 0.4, height: 2.8)),
            PuzzleWall(frame: PuzzleRect(x: 6.4, y: 5.2, width: 2.2, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 0.0, y: 5.4, width: 1.6, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 3.2, y: 5.4, width: 2.0, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 1.4, y: 5.4, width: 0.4, height: 3.0)),
            PuzzleWall(frame: PuzzleRect(x: 3.2, y: 6.8, width: 3.2, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 8.2, y: 6.8, width: 0.4, height: 4.0)),
            PuzzleWall(frame: PuzzleRect(x: 3.2, y: 7.8, width: 0.4, height: 3.2)),
            PuzzleWall(frame: PuzzleRect(x: 5.2, y: 7.8, width: 0.4, height: 3.0)),
            PuzzleWall(frame: PuzzleRect(x: 6.8, y: 7.8, width: 0.4, height: 3.0)),
            PuzzleWall(frame: PuzzleRect(x: 4.8, y: 10.0, width: 2.0, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 0.0, y: 9.4, width: 3.0, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 10.0, y: 9.4, width: 2.0, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 1.4, y: 10.8, width: 0.4, height: 1.8)),
            PuzzleWall(frame: PuzzleRect(x: 4.6, y: 10.0, width: 0.4, height: 4.2)),
            PuzzleWall(frame: PuzzleRect(x: 6.8, y: 10.8, width: 1.8, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 2.0, y: 12.2, width: 3.2, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 8.2, y: 12.2, width: 0.4, height: 4.2)),
            PuzzleWall(frame: PuzzleRect(x: 3.2, y: 13.6, width: 2.0, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 6.8, y: 13.6, width: 2.2, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 0.0, y: 13.8, width: 1.6, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 10.0, y: 13.8, width: 2.0, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 1.4, y: 15.2, width: 2.0, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 4.6, y: 14.8, width: 0.4, height: 2.8)),
            PuzzleWall(frame: PuzzleRect(x: 6.0, y: 15.2, width: 3.0, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 8.0, y: 16.4, width: 2.0, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 1.8, y: 16.6, width: 0.4, height: 1.2)),
            PuzzleWall(frame: PuzzleRect(x: 3.2, y: 17.0, width: 2.0, height: 0.4)),
            PuzzleWall(frame: PuzzleRect(x: 6.8, y: 17.0, width: 2.2, height: 0.4))
        ],
        holes: [
            PuzzleHole(center: PuzzlePoint(x: 2.7, y: 4.1), radius: 0.65),
            PuzzleHole(center: PuzzlePoint(x: 7.5, y: 6.2), radius: 0.68),
            PuzzleHole(center: PuzzlePoint(x: 5.9, y: 11.7), radius: 0.7),
            PuzzleHole(center: PuzzlePoint(x: 3.1, y: 15.0), radius: 0.68)
        ],
        ballStartPosition: PuzzlePoint(x: 1.2, y: 3.8),
        finishZone: PuzzleRect(x: 8.9, y: 13.8, width: 1.0, height: 1.0)
    )
}
