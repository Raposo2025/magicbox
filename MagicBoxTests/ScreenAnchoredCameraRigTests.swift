//
//  ScreenAnchoredCameraRigTests.swift
//  MagicBoxTests
//
//  Created by Codex on 6/5/26.
//

import Foundation
import Testing
@testable import MagicBox

struct ScreenAnchoredCameraRigTests {

    private let rig = ScreenAnchoredCameraRig()
    private let metrics = PuzzleSceneMetrics(screenSize: CGSize(width: 390, height: 844))
    private let screenPlaneHeight: Float = 0.14

    @Test func centeredViewerKeepsSymmetricFrustum() {
        let pose = rig.pose(
            sceneMetrics: metrics,
            viewerOffset: .zero,
            screenPlaneHeight: screenPlaneHeight
        )

        #expect(abs(pose.debug.frustumBounds.left + pose.debug.frustumBounds.right) < 0.0001)
        #expect(abs(pose.debug.frustumBounds.bottom + pose.debug.frustumBounds.top) < 0.0001)
        #expect(pose.debug.offAxisProjectionActive == false)
        #expect(pose.debug.cameraRollDegrees == 0)
    }

    @Test func horizontalViewerMotionShiftsFrustumWithoutChangingRoll() {
        let pose = rig.pose(
            sceneMetrics: metrics,
            viewerOffset: ViewerOffset(x: 0.5, y: 0, z: 1),
            screenPlaneHeight: screenPlaneHeight
        )

        #expect(pose.debug.offAxisProjectionActive == true)
        #expect(pose.debug.cameraRollDegrees == 0)
        #expect(pose.debug.frustumBounds.left != pose.debug.frustumBounds.right)
        #expect(pose.debug.cameraTranslationActive == true)
        #expect(pose.position.x != 0)
    }

    @Test func cameraMovesSubtlyWhileEyePositionMovesInsideProjectionMath() {
        let pose = rig.pose(
            sceneMetrics: metrics,
            viewerOffset: ViewerOffset(x: -0.6, y: 0.4, z: 0),
            screenPlaneHeight: screenPlaneHeight
        )

        #expect(abs((pose.position.y - screenPlaneHeight) - pose.debug.computedEyePosition.z) < 0.0001)
        #expect(pose.position.x != 0)
        #expect(pose.position.z != 0)
        #expect(pose.debug.computedEyePosition.x != 0)
        #expect(pose.debug.computedEyePosition.y != 0)
        #expect(abs(pose.position.x) < abs(pose.debug.computedEyePosition.x))
        #expect(abs(pose.position.z) < abs(pose.debug.computedEyePosition.y))
    }

    @Test func viewerDepthIsIgnored() {
        let near = rig.pose(
            sceneMetrics: metrics,
            viewerOffset: ViewerOffset(x: 0.2, y: -0.2, z: 0),
            screenPlaneHeight: screenPlaneHeight
        )

        let far = rig.pose(
            sceneMetrics: metrics,
            viewerOffset: ViewerOffset(x: 0.2, y: -0.2, z: 1),
            screenPlaneHeight: screenPlaneHeight
        )

        #expect(near.debug.computedEyePosition == far.debug.computedEyePosition)
        #expect(near.debug.frustumBounds == far.debug.frustumBounds)
    }
}
