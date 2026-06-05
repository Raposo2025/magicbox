//
//  MotionCalibrationTests.swift
//  MagicBoxTests
//
//  Created by Codex on 6/5/26.
//

import Testing
@testable import MagicBox

struct MotionCalibrationTests {

    @Test func neutralCalibrationRemovesRestingTilt() {
        let calibration = MotionCalibration(neutralRoll: 0.2, neutralPitch: -0.1)
        let settings = MotionInputSettings(deadZone: 0, fullTiltRadians: 0.5)

        let sample = calibration.sample(
            roll: 0.2,
            pitch: -0.1,
            settings: settings
        )

        #expect(sample.tiltX == 0)
        #expect(sample.tiltY == 0)
    }

    @Test func sensitivityScalesNormalizedTilt() {
        let calibration = MotionCalibration()
        let settings = MotionInputSettings(
            sensitivity: 2,
            deadZone: 0,
            fullTiltRadians: 1
        )

        let sample = calibration.sample(
            roll: 0.25,
            pitch: -0.1,
            settings: settings
        )

        #expect(sample.tiltX == 0.5)
        #expect(sample.tiltY == -0.2)
    }

    @Test func deadZoneSuppressesSmallTilt() {
        let calibration = MotionCalibration()
        let settings = MotionInputSettings(
            deadZone: 0.2,
            fullTiltRadians: 1
        )

        let sample = calibration.sample(
            roll: 0.1,
            pitch: -0.2,
            settings: settings
        )

        #expect(sample.tiltX == 0)
        #expect(sample.tiltY == 0)
    }

    @Test func tiltValuesAreClampedToNormalizedRange() {
        let calibration = MotionCalibration()
        let settings = MotionInputSettings(deadZone: 0, fullTiltRadians: 0.5)

        let sample = calibration.sample(
            roll: 2,
            pitch: -2,
            settings: settings
        )

        #expect(sample.tiltX == 1)
        #expect(sample.tiltY == -1)
    }

}
