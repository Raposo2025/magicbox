//
//  MotionGravityMappingTests.swift
//  MagicBoxTests
//
//  Created by Codex on 6/4/26.
//

import Testing
@testable import MagicBox

struct MotionGravityMappingTests {

    @Test func flatPhoneProducesNoTilt() {
        let sample = MotionSample.fromGravity(x: 0, y: 0)

        #expect(sample.tiltX == 0)
        #expect(sample.tiltY == 0)
    }

    @Test func gravityComponentsRespectSensitivity() {
        let settings = MotionInputSettings(sensitivity: 2, deadZone: 0)
        let sample = MotionSample.fromGravity(x: 0.25, y: -0.1, settings: settings)

        #expect(abs(sample.tiltX - 0.5) < 0.0001)
        #expect(abs(sample.tiltY + 0.2) < 0.0001)
    }

    @Test func deadZoneSuppressesSmallGravityNoise() {
        let settings = MotionInputSettings(sensitivity: 1, deadZone: 0.2)
        let sample = MotionSample.fromGravity(x: 0.1, y: -0.1, settings: settings)

        #expect(sample.tiltX == 0)
        #expect(sample.tiltY == 0)
    }

    @Test func tinyTiltStillRegistersWhenDeadZoneIsZero() {
        let settings = MotionInputSettings(sensitivity: 1, deadZone: 0)
        let sample = MotionSample.fromGravity(x: 0.02, y: -0.015, settings: settings)

        #expect(sample.tiltX > 0)
        #expect(sample.tiltY < 0)
    }
}
