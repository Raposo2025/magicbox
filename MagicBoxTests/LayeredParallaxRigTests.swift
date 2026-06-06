//
//  LayeredParallaxRigTests.swift
//  MagicBoxTests
//
//  Created by Codex on 6/5/26.
//

import Foundation
import Testing
@testable import MagicBox

struct LayeredParallaxRigTests {

    private let rig = LayeredParallaxRig()

    @Test func zeroViewerOffsetProducesZeroParallax() {
        let parallax = rig.parallaxVector(for: .zero)

        #expect(parallax == SIMD2<Float>(0, 0))
    }

    @Test func depthIsAppliedOnlyAsLayerOffset() {
        let base = SIMD3<Float>(1, 0.2, -0.4)
        let position = rig.visualPosition(
            basePosition: base,
            viewerOffset: ViewerOffset(x: 0.5, y: -0.25, z: 1),
            depthFactor: 0.5
        )

        #expect(position.y == base.y)
        #expect(position.x != base.x)
        #expect(position.z != base.z)
    }

    @Test func viewerDepthIsIgnored() {
        let near = rig.visualPosition(
            basePosition: SIMD3<Float>(0, 0, 0),
            viewerOffset: ViewerOffset(x: 0.25, y: -0.2, z: 0),
            depthFactor: 0.5
        )

        let far = rig.visualPosition(
            basePosition: SIMD3<Float>(0, 0, 0),
            viewerOffset: ViewerOffset(x: 0.25, y: -0.2, z: 1),
            depthFactor: 0.5
        )

        #expect(near == far)
    }
}
