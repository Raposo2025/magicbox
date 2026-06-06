//
//  ViewerPositionMappingTests.swift
//  MagicBoxTests
//
//  Created by Codex on 6/5/26.
//

import CoreGraphics
import Testing
@testable import MagicBox

struct ViewerPositionMappingTests {

    private let viewSize = CGSize(width: 200, height: 400)
    private let maxOffsetX: Float = 0.07
    private let maxOffsetY: Float = 0.12

    @Test func centerTouchMapsToCenteredViewer() {
        let position = ViewerPositionMapper.mapTouchToViewerPosition(
            touch: CGPoint(x: 100, y: 200),
            viewSize: viewSize,
            maxOffsetX: maxOffsetX,
            maxOffsetY: maxOffsetY
        )

        #expect(abs(position.x) < 0.0001)
        #expect(abs(position.y) < 0.0001)
        #expect(abs(position.z - 0.20) < 0.0001)
    }

    @Test func leftAndRightEdgesMapToExpectedHorizontalOffsets() {
        let left = ViewerPositionMapper.mapTouchToViewerPosition(
            touch: CGPoint(x: 0, y: 200),
            viewSize: viewSize,
            maxOffsetX: maxOffsetX,
            maxOffsetY: maxOffsetY
        )
        let right = ViewerPositionMapper.mapTouchToViewerPosition(
            touch: CGPoint(x: 200, y: 200),
            viewSize: viewSize,
            maxOffsetX: maxOffsetX,
            maxOffsetY: maxOffsetY
        )

        #expect(left.x < 0)
        #expect(right.x > 0)
        #expect(abs(left.z - 0.20) < 0.0001)
        #expect(abs(right.z - 0.20) < 0.0001)
    }

    @Test func topAndBottomEdgesMapToExpectedVerticalOffsets() {
        let top = ViewerPositionMapper.mapTouchToViewerPosition(
            touch: CGPoint(x: 100, y: 0),
            viewSize: viewSize,
            maxOffsetX: maxOffsetX,
            maxOffsetY: maxOffsetY
        )
        let bottom = ViewerPositionMapper.mapTouchToViewerPosition(
            touch: CGPoint(x: 100, y: 400),
            viewSize: viewSize,
            maxOffsetX: maxOffsetX,
            maxOffsetY: maxOffsetY
        )

        #expect(top.y > 0)
        #expect(bottom.y < 0)
        #expect(abs(top.z - 0.20) < 0.0001)
        #expect(abs(bottom.z - 0.20) < 0.0001)
    }
}
