//
//  ViewerPosition.swift
//  MagicBox
//
//  Created by Codex on 6/5/26.
//

import CoreGraphics
import Foundation

nonisolated struct ViewerPosition: Equatable, Sendable {
    let x: Float
    let y: Float
    let z: Float

    init(x: Float = 0, y: Float = 0, z: Float = 0.20) {
        self.x = x
        self.y = y
        self.z = z
    }
}

nonisolated extension ViewerPosition {
    static let centered = ViewerPosition()
}

nonisolated enum ViewerPositionSource: String, Equatable, Sendable {
    case faceTracking
    case simulatedTouch
    case defaultCentered
}

nonisolated enum ViewerPositionMapper {
    static func mapTouchToViewerPosition(
        touch: CGPoint,
        viewSize: CGSize,
        maxOffsetX: Float = 0.07,
        maxOffsetY: Float = 0.12,
        viewerDistance: Float = 0.20
    ) -> ViewerPosition {
        guard viewSize.width > 0, viewSize.height > 0 else {
            return ViewerPosition(z: viewerDistance)
        }

        let normalizedX = Float((touch.x / viewSize.width) * 2 - 1)
        let normalizedY = Float(-((touch.y / viewSize.height) * 2 - 1))

        return ViewerPosition(
            x: normalizedX * maxOffsetX,
            y: normalizedY * maxOffsetY,
            z: viewerDistance
        )
    }
}

nonisolated extension ViewerPosition {
    func normalizedViewerOffset(
        maxOffsetX: Float = 0.07,
        maxOffsetY: Float = 0.12
    ) -> ViewerOffset {
        let safeMaxOffsetX = max(maxOffsetX, .leastNonzeroMagnitude)
        let safeMaxOffsetY = max(maxOffsetY, .leastNonzeroMagnitude)

        return ViewerOffset(
            x: Double(min(max(x / safeMaxOffsetX, -1), 1)),
            y: Double(min(max(y / safeMaxOffsetY, -1), 1)),
            z: Double(z)
        )
    }
}
