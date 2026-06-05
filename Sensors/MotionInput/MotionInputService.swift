//
//  MotionInputService.swift
//  MagicBox
//
//  Created by Mario Raposo on 6/3/26.
//

@preconcurrency import CoreMotion
import Foundation

nonisolated final class MotionInputService {
    typealias SampleHandler = @Sendable (MotionSample) -> Void

    private let motionManager: CMMotionManager
    private let updateQueue: OperationQueue
    private let lock = NSLock()

    private var storedCalibration: MotionCalibration
    private var storedSettings: MotionInputSettings

    var settings: MotionInputSettings {
        get {
            lock.lock()
            defer { lock.unlock() }

            return storedSettings
        }
        set {
            lock.lock()
            storedSettings = newValue
            lock.unlock()
        }
    }

    var calibration: MotionCalibration {
        lock.lock()
        defer { lock.unlock() }

        return storedCalibration
    }

    var isAvailable: Bool {
        motionManager.isDeviceMotionAvailable
    }

    var isRunning: Bool {
        motionManager.isDeviceMotionActive
    }

    init(
        settings: MotionInputSettings = MotionInputSettings(),
        calibration: MotionCalibration = MotionCalibration(),
        updateInterval: TimeInterval = 1.0 / 60.0,
        motionManager: CMMotionManager = CMMotionManager()
    ) {
        self.motionManager = motionManager
        self.storedSettings = settings
        self.storedCalibration = calibration
        self.updateQueue = OperationQueue()

        self.motionManager.deviceMotionUpdateInterval = updateInterval
        self.updateQueue.name = "MagicBox.MotionInputService"
        self.updateQueue.maxConcurrentOperationCount = 1
    }

    @discardableResult
    func start(sampleHandler: @escaping SampleHandler) -> Bool {
        guard motionManager.isDeviceMotionAvailable else {
            return false
        }

        motionManager.startDeviceMotionUpdates(to: updateQueue) { [weak self] deviceMotion, _ in
            guard let self, let deviceMotion else {
                return
            }

            sampleHandler(self.sample(from: deviceMotion))
        }

        return true
    }

    func stop() {
        motionManager.stopDeviceMotionUpdates()
    }

    @discardableResult
    func recenter() -> Bool {
        guard let deviceMotion = motionManager.deviceMotion else {
            return false
        }

        setCalibration(
            MotionCalibration(
                neutralRoll: deviceMotion.attitude.roll,
                neutralPitch: deviceMotion.attitude.pitch
            )
        )

        return true
    }

    func resetCalibration() {
        setCalibration(MotionCalibration())
    }

    private func sample(from deviceMotion: CMDeviceMotion) -> MotionSample {
        lock.lock()
        let calibration = storedCalibration
        let settings = storedSettings
        lock.unlock()

        return calibration.sample(
            roll: deviceMotion.attitude.roll,
            pitch: deviceMotion.attitude.pitch,
            timestamp: deviceMotion.timestamp,
            settings: settings
        )
    }

    private func setCalibration(_ calibration: MotionCalibration) {
        lock.lock()
        storedCalibration = calibration
        lock.unlock()
    }
}
