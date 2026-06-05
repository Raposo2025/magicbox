//
//  MotionSample.swift
//  MagicBox
//
//  Created by Mario Raposo on 6/3/26.
//

nonisolated struct MotionSample: Equatable, Sendable {
    let tiltX: Double
    let tiltY: Double
    let timestamp: Double

    init(tiltX: Double, tiltY: Double, timestamp: Double = 0) {
        self.tiltX = MotionSample.clampedNormalized(tiltX)
        self.tiltY = MotionSample.clampedNormalized(tiltY)
        self.timestamp = timestamp
    }

    private static func clampedNormalized(_ value: Double) -> Double {
        min(max(value, -1), 1)
    }
}

nonisolated extension MotionSample {
    static let zero = MotionSample(tiltX: 0, tiltY: 0)
    static let placeholderTilt = MotionSample(tiltX: 0.18, tiltY: 0.08)

    static func fromGravity(
        x: Double,
        y: Double,
        timestamp: Double = 0,
        settings: MotionInputSettings = MotionInputSettings()
    ) -> MotionSample {
        MotionSample(
            tiltX: filteredGravityComponent(x, settings: settings),
            tiltY: filteredGravityComponent(y, settings: settings),
            timestamp: timestamp
        )
    }

    private static func filteredGravityComponent(
        _ component: Double,
        settings: MotionInputSettings
    ) -> Double {
        let scaled = component * settings.sensitivity
        let magnitude = abs(scaled)

        guard magnitude > settings.deadZone, settings.deadZone < 1 else {
            return 0
        }

        let rescaledMagnitude = (magnitude - settings.deadZone) / (1 - settings.deadZone)
        let sign = scaled < 0 ? -1.0 : 1.0

        return sign * min(rescaledMagnitude, 1)
    }
}

nonisolated struct MotionInputSettings: Equatable, Sendable {
    let sensitivity: Double
    let deadZone: Double
    let fullTiltRadians: Double

    init(sensitivity: Double = 1, deadZone: Double = 0, fullTiltRadians: Double = .pi / 6) {
        self.sensitivity = max(sensitivity, 0)
        self.deadZone = min(max(deadZone, 0), 1)
        self.fullTiltRadians = max(fullTiltRadians, .leastNonzeroMagnitude)
    }
}
