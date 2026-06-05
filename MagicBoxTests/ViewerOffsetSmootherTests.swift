//
//  ViewerOffsetSmootherTests.swift
//  MagicBoxTests
//
//  Created by Codex on 6/5/26.
//

import Testing
@testable import MagicBox

struct ViewerOffsetSmootherTests {

    @Test func smoothingMovesPartwayTowardNextOffset() {
        let smoother = ViewerOffsetSmoother(smoothingFactor: 0.25)

        let offset = smoother.smoothed(
            previous: ViewerOffset(x: 0, y: 0, z: 0),
            next: ViewerOffset(x: 1, y: -1, z: 0.5)
        )

        #expect(offset == ViewerOffset(x: 0.25, y: -0.25, z: 0.125))
    }

    @Test func smoothingFactorIsClamped() {
        let smoother = ViewerOffsetSmoother(smoothingFactor: 2)

        let offset = smoother.smoothed(
            previous: ViewerOffset.zero,
            next: ViewerOffset(x: 1, y: 1, z: 1)
        )

        #expect(offset == ViewerOffset(x: 1, y: 1, z: 1))
    }

}
