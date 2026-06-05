//
//  PuzzleSceneMetricsTests.swift
//  MagicBoxTests
//
//  Created by Codex on 6/4/26.
//

import Foundation
import Testing
@testable import MagicBox

struct PuzzleSceneMetricsTests {

    @Test func sceneWidthMatchesScreenAspectRatio() {
        let metrics = PuzzleSceneMetrics(screenSize: CGSize(width: 390, height: 844))

        #expect(metrics.sceneDepth == 1.8)
        #expect(abs(metrics.sceneWidth - 0.8318) < 0.0001)
    }

    @Test func zeroHeightFallsBackToSquareMetrics() {
        let metrics = PuzzleSceneMetrics(screenSize: CGSize(width: 390, height: 0))

        #expect(metrics.sceneWidth == 1.8)
        #expect(metrics.sceneDepth == 1.8)
    }
}
