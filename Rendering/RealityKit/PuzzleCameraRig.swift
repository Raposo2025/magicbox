//
//  PuzzleCameraRig.swift
//  MagicBox
//
//  Created by Codex on 6/4/26.
//

import Foundation
import simd

nonisolated struct PuzzleCameraPose: Equatable, Sendable {
    let position: SIMD3<Float>
    let projectionMatrix: simd_float4x4
    let debug: PuzzleCameraDebugInfo
}

nonisolated struct PuzzleCameraDebugInfo: Equatable, Sendable {
    let rawViewerOffset: ViewerOffset
    let normalizedViewerOffset: SIMD3<Float>
    let projectionShift: SIMD2<Float>
    let cameraTranslation: SIMD3<Float>
}

nonisolated struct PuzzleCameraRig: Equatable, Sendable {
    let baseHeight: Float
    let minimumHeight: Float
    let nearPlane: Float
    let farPlane: Float
    let verticalFieldOfViewDegrees: Float
    let viewerDistanceMeters: Float
    let maxHorizontalEyeOffsetMeters: Float
    let maxVerticalEyeOffsetMeters: Float
    let maxProjectionShiftX: Float
    let maxProjectionShiftY: Float

    init(
        baseHeight: Float = 1.9,
        minimumHeight: Float = 1.15,
        nearPlane: Float = 0.01,
        farPlane: Float = 10,
        verticalFieldOfViewDegrees: Float = 60,
        viewerDistanceMeters: Float = 0.3,
        maxHorizontalEyeOffsetMeters: Float = 0.08,
        maxVerticalEyeOffsetMeters: Float = 0.06,
        maxProjectionShiftX: Float = 0.5,
        maxProjectionShiftY: Float = 0.35
    ) {
        self.baseHeight = baseHeight
        self.minimumHeight = minimumHeight
        self.nearPlane = max(nearPlane, 0.001)
        self.farPlane = max(farPlane, nearPlane + 0.001)
        self.verticalFieldOfViewDegrees = min(max(verticalFieldOfViewDegrees, 1), 170)
        self.viewerDistanceMeters = max(viewerDistanceMeters, 0.1)
        self.maxHorizontalEyeOffsetMeters = max(maxHorizontalEyeOffsetMeters, 0)
        self.maxVerticalEyeOffsetMeters = max(maxVerticalEyeOffsetMeters, 0)
        self.maxProjectionShiftX = max(maxProjectionShiftX, 0)
        self.maxProjectionShiftY = max(maxProjectionShiftY, 0)
    }

    func pose(
        sceneMetrics: PuzzleSceneMetrics,
        viewerOffset: ViewerOffset
    ) -> PuzzleCameraPose {
        let projectionDetails = projectionShift(
            aspectRatio: sceneMetrics.aspectRatio,
            viewerOffset: viewerOffset
        )

        return PuzzleCameraPose(
            position: fixedViewpointPosition,
            projectionMatrix: projectionDetails.matrix,
            debug: projectionDetails.debug
        )
    }

    private var fixedViewpointPosition: SIMD3<Float> {
        // This is the orientation reference only. It never follows face/head/gaze
        // input, which keeps the camera roll and aim stable.
        SIMD3<Float>(0, max(baseHeight, minimumHeight), 0)
    }

    private func projectionShift(
        aspectRatio: Float,
        viewerOffset: ViewerOffset
    ) -> (matrix: simd_float4x4, debug: PuzzleCameraDebugInfo) {
        let safeAspectRatio = max(aspectRatio, 0.01)
        let verticalFieldOfViewRadians = verticalFieldOfViewDegrees * (.pi / 180)
        let baseTop = tan(verticalFieldOfViewRadians * 0.5) * nearPlane
        let baseRight = baseTop * safeAspectRatio

        // ViewerOffset is a normalized, already-calibrated translation of the
        // viewer/head relative to the screen. Use it only as a virtual eye
        // position for an asymmetric/off-axis projection. Do not convert it into
        // camera orientation, scene rotation, board rotation, or a lookAt target.
        let normalizedX = limited(
            value: Float(viewerOffset.x) * maxHorizontalEyeOffsetMeters,
            range: maxHorizontalEyeOffsetMeters
        )
        let normalizedY = limited(
            value: Float(viewerOffset.y) * maxVerticalEyeOffsetMeters,
            range: maxVerticalEyeOffsetMeters
        )
        let eyeDistance = viewerDistanceMeters

        // ViewerOffset.z is intentionally ignored for now so depth does not turn
        // into zoom or whole-box translation. We only use x/y to create a stable
        // off-axis frustum shift.
        let projectionShiftX = limited(
            value: normalizedX / eyeDistance,
            range: maxProjectionShiftX
        ) * baseRight
        let projectionShiftY = limited(
            value: normalizedY / eyeDistance,
            range: maxProjectionShiftY
        ) * baseTop

        let left = -baseRight - projectionShiftX
        let right = baseRight - projectionShiftX
        let bottom = -baseTop - projectionShiftY
        let top = baseTop - projectionShiftY

        return (
            matrix: offAxisProjectionMatrix(
                left: left,
                right: right,
                bottom: bottom,
                top: top
            ),
            debug: PuzzleCameraDebugInfo(
                rawViewerOffset: viewerOffset,
                normalizedViewerOffset: SIMD3<Float>(normalizedX, normalizedY, 0),
                projectionShift: SIMD2<Float>(projectionShiftX, projectionShiftY),
                cameraTranslation: SIMD3<Float>(0, 0, 0)
            )
        )
    }

    private func offAxisProjectionMatrix(
        left: Float,
        right: Float,
        bottom: Float,
        top: Float
    ) -> simd_float4x4 {
        let x = (2 * nearPlane) / (right - left)
        let y = (2 * nearPlane) / (top - bottom)
        let a = (right + left) / (right - left)
        let b = (top + bottom) / (top - bottom)
        let c = farPlane / (nearPlane - farPlane)
        let d = (farPlane * nearPlane) / (nearPlane - farPlane)

        return simd_float4x4(
            SIMD4<Float>(x, 0, 0, 0),
            SIMD4<Float>(0, y, 0, 0),
            SIMD4<Float>(a, b, c, -1),
            SIMD4<Float>(0, 0, d, 0)
        )
    }

    private func limited(value: Float, range: Float) -> Float {
        min(max(value, -range), range)
    }
}

nonisolated extension PuzzleSceneMetrics {
    var aspectRatio: Float {
        max(sceneWidth / sceneDepth, 0.01)
    }
}
