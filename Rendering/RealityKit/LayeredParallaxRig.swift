//
//  LayeredParallaxRig.swift
//  MagicBox
//
//  Created by Codex on 6/5/26.
//

import Foundation
import simd

nonisolated struct LayeredParallaxDepthFactors: Equatable, Sendable {
    let frame: Float
    let floor: Float
    let wall: Float
    let ball: Float
    let hole: Float
    let highlight: Float
}

nonisolated struct LayeredParallaxDebugState: Equatable, Sendable {
    let rawViewerOffset: ViewerOffset
    let smoothedViewerOffset: ViewerOffset
    let parallaxVector: SIMD2<Float>
    let exampleDepthFactors: LayeredParallaxDepthFactors
    let layeredParallaxActive: Bool
    let cameraParallaxDisabled: Bool
    let registeredVisualCount: Int
}

nonisolated extension LayeredParallaxDepthFactors {
    static let `default` = LayeredParallaxDepthFactors(
        frame: 0,
        floor: 0,
        wall: 0.45,
        ball: 0.85,
        hole: 1.0,
        highlight: 1.15
    )
}

nonisolated extension LayeredParallaxDebugState {
    static let zero = LayeredParallaxDebugState(
        rawViewerOffset: .zero,
        smoothedViewerOffset: .zero,
        parallaxVector: .zero,
        exampleDepthFactors: LayeredParallaxDepthFactors.default,
        layeredParallaxActive: false,
        cameraParallaxDisabled: true,
        registeredVisualCount: 0
    )

    var summaryText: String {
        String(
            format: "raw(%.2f, %.2f, %.2f) smoothed(%.2f, %.2f, %.2f) parallax(%.3f, %.3f) depths[f %.2f fl %.2f w %.2f b %.2f h %.2f hi %.2f] active:%@",
            rawViewerOffset.x,
            rawViewerOffset.y,
            rawViewerOffset.z,
            smoothedViewerOffset.x,
            smoothedViewerOffset.y,
            smoothedViewerOffset.z,
            parallaxVector.x,
            parallaxVector.y,
            exampleDepthFactors.frame,
            exampleDepthFactors.floor,
            exampleDepthFactors.wall,
            exampleDepthFactors.ball,
            exampleDepthFactors.hole,
            exampleDepthFactors.highlight,
            layeredParallaxActive ? "yes" : "no"
        )
    }
}

nonisolated extension LayeredParallaxDepthFactors: CustomStringConvertible {
    var description: String {
        String(
            format: "frame %.2f floor %.2f wall %.2f ball %.2f hole %.2f highlight %.2f",
            frame,
            floor,
            wall,
            ball,
            hole,
            highlight
        )
    }
}

nonisolated extension LayeredParallaxDebugState: CustomStringConvertible {
    var description: String {
        summaryText + " cameraParallaxDisabled:\(cameraParallaxDisabled) registered:\(registeredVisualCount)"
    }
}

nonisolated struct LayeredParallaxRig: Equatable, Sendable {
    let maxHorizontalShift: Float
    let maxVerticalShift: Float
    let clampMagnitude: Float

    init(
        maxHorizontalShift: Float = 0.18,
        maxVerticalShift: Float = 0.14,
        clampMagnitude: Float = 1.0
    ) {
        self.maxHorizontalShift = max(maxHorizontalShift, 0)
        self.maxVerticalShift = max(maxVerticalShift, 0)
        self.clampMagnitude = max(clampMagnitude, 0.01)
    }

    func parallaxVector(for viewerOffset: ViewerOffset) -> SIMD2<Float> {
        let clampedX = limited(value: Float(viewerOffset.x), range: clampMagnitude)
        let clampedY = limited(value: Float(viewerOffset.y), range: clampMagnitude)

        // Viewer input is mapped to a small world-space offset only. The main
        // board, camera, and physics bodies stay fixed.
        return SIMD2<Float>(
            -clampedX * maxHorizontalShift,
            -clampedY * maxVerticalShift
        )
    }

    func visualPosition(
        basePosition: SIMD3<Float>,
        viewerOffset: ViewerOffset,
        depthFactor: Float
    ) -> SIMD3<Float> {
        let parallax = parallaxVector(for: viewerOffset)
        return SIMD3<Float>(
            basePosition.x + parallax.x * depthFactor,
            basePosition.y,
            basePosition.z + parallax.y * depthFactor
        )
    }

    private func limited(value: Float, range: Float) -> Float {
        min(max(value, -range), range)
    }
}
