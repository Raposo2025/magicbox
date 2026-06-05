//
//  ViewerOffset.swift
//  MagicBox
//
//  Created by Mario Raposo on 6/3/26.
//

nonisolated struct ViewerOffset: Equatable, Sendable {
    let x: Double
    let y: Double
    let z: Double

    init(x: Double = 0, y: Double = 0, z: Double = 0) {
        self.x = x
        self.y = y
        self.z = z
    }
}

nonisolated extension ViewerOffset {
    static let zero = ViewerOffset()
}

nonisolated struct ViewerOffsetSmoother: Equatable, Sendable {
    let smoothingFactor: Double

    init(smoothingFactor: Double = 0.2) {
        self.smoothingFactor = min(max(smoothingFactor, 0), 1)
    }

    func smoothed(previous: ViewerOffset, next: ViewerOffset) -> ViewerOffset {
        ViewerOffset(
            x: smoothedValue(previous: previous.x, next: next.x),
            y: smoothedValue(previous: previous.y, next: next.y),
            z: smoothedValue(previous: previous.z, next: next.z)
        )
    }

    private func smoothedValue(previous: Double, next: Double) -> Double {
        previous + (next - previous) * smoothingFactor
    }
}
