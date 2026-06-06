//
//  PuzzleEngine.swift
//  MagicBox
//
//  Created by Mario Raposo on 6/3/26.
//

nonisolated struct PuzzleState: Equatable, Sendable {
    let boardSize: PuzzleSize
    let ballPosition: PuzzlePoint
    let targetPosition: PuzzlePoint

    init(
        boardSize: PuzzleSize,
        ballPosition: PuzzlePoint,
        targetPosition: PuzzlePoint
    ) {
        self.boardSize = boardSize
        self.ballPosition = ballPosition
        self.targetPosition = targetPosition
    }

    init(level: PuzzleLevel) {
        self.boardSize = level.boardSize
        self.ballPosition = level.ballStartPosition
        self.targetPosition = PuzzlePoint(
            x: level.finishZone.origin.x + level.finishZone.size.width / 2,
            y: level.finishZone.origin.y + level.finishZone.size.height / 2
        )
    }
}

nonisolated extension PuzzleState {
    static let preview = PuzzleState(level: .sampleMaze)
}

nonisolated enum PuzzleGameStatus: Equatable, Sendable {
    case playing
    case failed
    case completed
}

nonisolated struct PuzzleStatusRules: Equatable, Sendable {
    let level: PuzzleLevel
    let ballRadius: Double
    let holeRadiusScale: Double

    init(level: PuzzleLevel, ballRadius: Double, holeRadiusScale: Double = 1) {
        self.level = level
        self.ballRadius = ballRadius
        self.holeRadiusScale = holeRadiusScale
    }

    func status(for ballPosition: PuzzlePoint) -> PuzzleGameStatus {
        if overlapsAnyHole(ballPosition: ballPosition) {
            return .failed
        }

        if overlapsFinishZone(ballPosition: ballPosition) {
            return .completed
        }

        return .playing
    }

    func overlapsAnyHole(ballPosition: PuzzlePoint) -> Bool {
        level.holes.contains { hole in
            let xDistance = ballPosition.x - hole.center.x
            let yDistance = ballPosition.y - hole.center.y
            let overlapDistance = (hole.radius * holeRadiusScale) + ballRadius

            return (xDistance * xDistance + yDistance * yDistance) <= overlapDistance * overlapDistance
        }
    }

    func overlapsFinishZone(ballPosition: PuzzlePoint) -> Bool {
        circleIntersectsRect(
            center: ballPosition,
            radius: ballRadius,
            rect: level.finishZone
        )
    }

    private func circleIntersectsRect(
        center: PuzzlePoint,
        radius: Double,
        rect: PuzzleRect
    ) -> Bool {
        let closestX = min(max(center.x, rect.origin.x), rect.origin.x + rect.size.width)
        let closestY = min(max(center.y, rect.origin.y), rect.origin.y + rect.size.height)
        let xDistance = center.x - closestX
        let yDistance = center.y - closestY

        return (xDistance * xDistance + yDistance * yDistance) <= radius * radius
    }
}
