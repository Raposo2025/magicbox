//
//  MotionCalibration.swift
//  MagicBox
//
//  Created by Mario Raposo on 6/3/26.
//

nonisolated struct MotionCalibration: Equatable, Sendable {
    let neutralRoll: Double
    let neutralPitch: Double

    init(neutralRoll: Double = 0, neutralPitch: Double = 0) {
        self.neutralRoll = neutralRoll
        self.neutralPitch = neutralPitch
    }

    func sample(
        roll: Double,
        pitch: Double,
        timestamp: Double = 0,
        settings: MotionInputSettings = MotionInputSettings()
    ) -> MotionSample {
        let normalizedRoll = normalizedTilt(
            angle: roll,
            neutralAngle: neutralRoll,
            settings: settings
        )
        let normalizedPitch = normalizedTilt(
            angle: pitch,
            neutralAngle: neutralPitch,
            settings: settings
        )

        return MotionSample(
            tiltX: normalizedRoll,
            tiltY: normalizedPitch,
            timestamp: timestamp
        )
    }

    private func normalizedTilt(
        angle: Double,
        neutralAngle: Double,
        settings: MotionInputSettings
    ) -> Double {
        let scaledValue = ((angle - neutralAngle) / settings.fullTiltRadians) * settings.sensitivity

        return applyingDeadZone(to: scaledValue, deadZone: settings.deadZone)
    }

    private func applyingDeadZone(to value: Double, deadZone: Double) -> Double {
        let magnitude = abs(value)

        guard magnitude > deadZone else {
            return 0
        }

        guard deadZone < 1 else {
            return 0
        }

        let rescaledMagnitude = (magnitude - deadZone) / (1 - deadZone)
        let sign = value < 0 ? -1.0 : 1.0

        return sign * min(rescaledMagnitude, 1)
    }
}
