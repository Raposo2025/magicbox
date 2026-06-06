//
//  ScreenAnchoredCameraRig.swift
//  MagicBox
//
//  Created by Codex on 6/5/26.
//

import Foundation
import Spatial
import simd

nonisolated struct ScreenAnchoredCameraBounds: Equatable, Sendable {
    let left: Float
    let right: Float
    let bottom: Float
    let top: Float
}

nonisolated struct ScreenAnchoredCameraDebugState: Equatable, Sendable {
    let rawViewerOffset: ViewerOffset
    let smoothedViewerOffset: ViewerOffset
    let computedEyePosition: SIMD3<Float>
    let cameraPosition: SIMD3<Float>
    let screenBounds: ScreenAnchoredCameraBounds
    let frustumBounds: ScreenAnchoredCameraBounds
    let offAxisProjectionActive: Bool
    let cameraTranslationActive: Bool
    let cameraRollDegrees: Float
    let cameraParallaxActive: Bool
}

nonisolated extension ScreenAnchoredCameraBounds {
    static let zero = ScreenAnchoredCameraBounds(left: 0, right: 0, bottom: 0, top: 0)
}

nonisolated extension ScreenAnchoredCameraDebugState {
    static let zero = ScreenAnchoredCameraDebugState(
        rawViewerOffset: .zero,
        smoothedViewerOffset: .zero,
        computedEyePosition: .zero,
        cameraPosition: .zero,
        screenBounds: .zero,
        frustumBounds: .zero,
        offAxisProjectionActive: false,
        cameraTranslationActive: false,
        cameraRollDegrees: 0,
        cameraParallaxActive: false
    )

    var summaryText: String {
        String(
            format: "raw(%.2f, %.2f, %.2f) smooth(%.2f, %.2f, %.2f) eye(%.3f, %.3f, %.3f) cam(%.3f, %.3f, %.3f) frustum[l %.3f r %.3f b %.3f t %.3f] active:%@",
            rawViewerOffset.x,
            rawViewerOffset.y,
            rawViewerOffset.z,
            smoothedViewerOffset.x,
            smoothedViewerOffset.y,
            smoothedViewerOffset.z,
            computedEyePosition.x,
            computedEyePosition.y,
            computedEyePosition.z,
            cameraPosition.x,
            cameraPosition.y,
            cameraPosition.z,
            frustumBounds.left,
            frustumBounds.right,
            frustumBounds.bottom,
            frustumBounds.top,
            cameraParallaxActive ? "yes" : "no"
        )
    }
}

nonisolated extension ScreenAnchoredCameraDebugState: CustomStringConvertible {
    var description: String {
        summaryText
    }
}

nonisolated struct ScreenAnchoredCameraPose: Equatable, Sendable {
    let position: SIMD3<Float>
    let projectionMatrix: simd_float4x4
    let debug: ScreenAnchoredCameraDebugState
}

nonisolated struct ScreenAnchoredCameraRig: Equatable, Sendable {
    let baseHeight: Float
    let nearPlane: Float
    let farPlane: Float
    let neutralEyeDistance: Float
    let maxEyeOffsetX: Float
    let maxEyeOffsetY: Float
    let cameraTranslationFactor: Float
    let deadzone: Float
    let debugEyeMotionScale: Float

    init(
        baseHeight: Float = 1.9,
        nearPlane: Float = 0.01,
        farPlane: Float = 10,
        neutralEyeDistance: Float = 1.9,
        maxEyeOffsetX: Float = 0.16,
        maxEyeOffsetY: Float = 0.2,
        cameraTranslationFactor: Float = 0.9,
        deadzone: Float = 0.02,
        debugEyeMotionScale: Float = 1.55
    ) {
        self.baseHeight = baseHeight
        self.nearPlane = max(nearPlane, 0.001)
        self.farPlane = max(farPlane, nearPlane + 0.001)
        self.neutralEyeDistance = max(neutralEyeDistance, 0.1)
        self.maxEyeOffsetX = max(maxEyeOffsetX, 0)
        self.maxEyeOffsetY = max(maxEyeOffsetY, 0)
        self.cameraTranslationFactor = max(cameraTranslationFactor, 0)
        self.deadzone = max(deadzone, 0)
        self.debugEyeMotionScale = max(debugEyeMotionScale, 1)
    }

    func pose(
        sceneMetrics: PuzzleSceneMetrics,
        viewerOffset: ViewerOffset,
        screenPlaneHeight: Float
    ) -> ScreenAnchoredCameraPose {
        let screenHalfWidth = max(sceneMetrics.sceneWidth * 0.5, 0.001)
        let screenHalfHeight = max(sceneMetrics.sceneDepth * 0.5, 0.001)
        let normalizedOffset = clampedViewerOffset(viewerOffset)
        let eyeOffsetX = normalizedOffset.x * maxEyeOffsetX * debugEyeMotionScale
        let eyeOffsetY = normalizedOffset.y * maxEyeOffsetY * debugEyeMotionScale
        let screenPlaneDistance = max(baseHeight - screenPlaneHeight, 0.1)

        // Move the virtual eye a little, then rotate it back toward the box
        // opening. The translation stays much smaller than the frustum shift so
        // the phone edges remain the dominant fixed frame.
        let cameraPosition = SIMD3<Float>(
            eyeOffsetX * cameraTranslationFactor,
            baseHeight,
            -eyeOffsetY * cameraTranslationFactor
        )
        let eyePosition = SIMD3<Float>(
            eyeOffsetX,
            eyeOffsetY,
            screenPlaneDistance
        )

        let screenBounds = ScreenAnchoredCameraBounds(
            left: -screenHalfWidth,
            right: screenHalfWidth,
            bottom: -screenHalfHeight,
            top: screenHalfHeight
        )

        let frustumBounds = frustumBounds(
            screenBounds: screenBounds,
            eyePosition: eyePosition
        )

        return ScreenAnchoredCameraPose(
            position: cameraPosition,
            projectionMatrix: offAxisProjectionMatrix(bounds: frustumBounds),
            debug: ScreenAnchoredCameraDebugState(
                rawViewerOffset: viewerOffset,
                smoothedViewerOffset: viewerOffset,
                computedEyePosition: eyePosition,
                cameraPosition: cameraPosition,
                screenBounds: screenBounds,
                frustumBounds: frustumBounds,
                offAxisProjectionActive: abs(eyeOffsetX) > 0.0001 || abs(eyeOffsetY) > 0.0001,
                cameraTranslationActive: abs(cameraPosition.x) > 0.0001 || abs(cameraPosition.z) > 0.0001,
                cameraRollDegrees: 0,
                cameraParallaxActive: abs(eyeOffsetX) > 0.0001 || abs(eyeOffsetY) > 0.0001
            )
        )
    }

    private func clampedViewerOffset(_ viewerOffset: ViewerOffset) -> SIMD3<Float> {
        let x = limited(value: Float(viewerOffset.x), range: 1)
        let y = limited(value: Float(viewerOffset.y), range: 1)
        let z: Float = 0

        let deadzonedX = abs(x) < deadzone ? 0 : x
        let deadzonedY = abs(y) < deadzone ? 0 : y

        return SIMD3<Float>(
            deadzonedX,
            deadzonedY,
            z
        )
    }

    private func frustumBounds(
        screenBounds: ScreenAnchoredCameraBounds,
        eyePosition: SIMD3<Float>
    ) -> ScreenAnchoredCameraBounds {
        let eyeDistance = max(eyePosition.z, 0.001)

        return ScreenAnchoredCameraBounds(
            left: nearPlane * (screenBounds.left - eyePosition.x) / eyeDistance,
            right: nearPlane * (screenBounds.right - eyePosition.x) / eyeDistance,
            bottom: nearPlane * (screenBounds.bottom - eyePosition.y) / eyeDistance,
            top: nearPlane * (screenBounds.top - eyePosition.y) / eyeDistance
        )
    }

    private func offAxisProjectionMatrix(bounds: ScreenAnchoredCameraBounds) -> simd_float4x4 {
        let projectiveTransform = ProjectiveTransform3DFloat(
            leftTangent: bounds.left / nearPlane,
            rightTangent: bounds.right / nearPlane,
            topTangent: bounds.top / nearPlane,
            bottomTangent: bounds.bottom / nearPlane,
            nearZ: nearPlane,
            farZ: farPlane,
            reverseZ: true
        )

        return projectiveTransform.matrix
    }

    private func limited(value: Float, range: Float) -> Float {
        min(max(value, -range), range)
    }
}
