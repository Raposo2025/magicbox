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
