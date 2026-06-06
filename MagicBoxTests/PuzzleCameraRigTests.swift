//
//  PuzzleCameraRigTests.swift
//  MagicBoxTests
//
//  Created by Codex on 6/4/26.
//

import Foundation
import Testing
@testable import MagicBox

struct PuzzleCameraRigTests {

    private let metrics = PuzzleSceneMetrics(screenSize: CGSize(width: 390, height: 844))
    private let rig = PuzzleCameraRig()

    @Test func zeroInputsKeepCameraCenteredAboveBoard() {
        let pose = rig.pose(
            sceneMetrics: metrics,
            viewerOffset: .zero
        )

        #expect(pose.position == SIMD3<Float>(0, 1.9, 0))
        #expect(abs(pose.projectionMatrix[2, 0]) < 0.0001)
        #expect(abs(pose.projectionMatrix[2, 1]) < 0.0001)
        #expect(pose.debug.cameraTranslation == SIMD3<Float>(0, 0, 0))
    }

    @Test func viewerOffsetChangesProjectionWithoutTranslatingTheBoard() {
        let pose = rig.pose(
            sceneMetrics: metrics,
            viewerOffset: ViewerOffset(x: 0.5, y: -0.5, z: 1)
        )

        #expect(pose.position == SIMD3<Float>(0, 1.9, 0))
        #expect(abs(pose.projectionMatrix[2, 0]) > 0.0001)
        #expect(abs(pose.projectionMatrix[2, 1]) > 0.0001)
        #expect(pose.debug.cameraTranslation == SIMD3<Float>(0, 0, 0))
        #expect(pose.debug.rawViewerOffset == ViewerOffset(x: 0.5, y: -0.5, z: 1))
    }

    @Test func zeroViewerOffsetKeepsCameraCentered() {
        let pose = rig.pose(
            sceneMetrics: metrics,
            viewerOffset: .zero
        )

        #expect(pose.position == SIMD3<Float>(0, 1.9, 0))
    }

    @Test func viewerOffsetAdjustsProjectionWithoutRotatingTheMaze() {
        let pose = rig.pose(
            sceneMetrics: metrics,
            viewerOffset: ViewerOffset(x: -0.4, y: 0.3, z: 0)
        )

        #expect(pose.position == SIMD3<Float>(0, 1.9, 0))
        #expect(abs(pose.projectionMatrix[2, 0]) > 0.0001)
        #expect(abs(pose.projectionMatrix[2, 1]) > 0.0001)
        #expect(pose.debug.projectionShift.x != 0)
        #expect(pose.debug.projectionShift.y != 0)
    }

    @Test func cameraTravelIsClampedToBoardScale() {
        let pose = rig.pose(
            sceneMetrics: metrics,
            viewerOffset: ViewerOffset(x: 10, y: -10, z: 0)
        )

        let clampedPose = rig.pose(
            sceneMetrics: metrics,
            viewerOffset: ViewerOffset(x: 1, y: -1, z: 0)
        )

        #expect(pose.position == clampedPose.position)
        #expect(abs(pose.projectionMatrix[2, 0] - clampedPose.projectionMatrix[2, 0]) < 0.0001)
        #expect(abs(pose.projectionMatrix[2, 1] - clampedPose.projectionMatrix[2, 1]) < 0.0001)
        #expect(abs(pose.debug.projectionShift.x - clampedPose.debug.projectionShift.x) < 0.0001)
        #expect(abs(pose.debug.projectionShift.y - clampedPose.debug.projectionShift.y) < 0.0001)
    }

    @Test func viewerDepthIsIgnoredForProjectionForNow() {
        let nearPose = rig.pose(
            sceneMetrics: metrics,
            viewerOffset: ViewerOffset(x: 0.2, y: -0.15, z: 0)
        )

        let farPose = rig.pose(
            sceneMetrics: metrics,
            viewerOffset: ViewerOffset(x: 0.2, y: -0.15, z: 1)
        )

        #expect(nearPose.position == farPose.position)
        #expect(abs(nearPose.projectionMatrix[2, 0] - farPose.projectionMatrix[2, 0]) < 0.0001)
        #expect(abs(nearPose.projectionMatrix[2, 1] - farPose.projectionMatrix[2, 1]) < 0.0001)
        #expect(nearPose.debug.rawViewerOffset.z == 0)
        #expect(farPose.debug.rawViewerOffset.z == 1)
        #expect(nearPose.debug.projectionShift == farPose.debug.projectionShift)
    }
}
