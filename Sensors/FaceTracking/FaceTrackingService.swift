//
//  FaceTrackingService.swift
//  MagicBox
//
//  Created by Mario Raposo on 6/3/26.
//

import ARKit
import AVFoundation
import Foundation

enum FaceTrackingServiceError: Error, Equatable {
    case unsupportedDevice
    case cameraPermissionDenied
    case trackingFailed
}

final class FaceTrackingService: NSObject {
    typealias OffsetHandler = @Sendable (ViewerOffset) -> Void
    typealias StartCompletion = @Sendable (Result<Void, FaceTrackingServiceError>) -> Void

    private let session: ARSession
    private let smoother: ViewerOffsetSmoother
    private let normalizationDistance: Double
    private var offsetHandler: OffsetHandler?
    private var currentOffset = ViewerOffset.zero
    private var neutralHeadPosition: SIMD3<Double>?
    private var isSessionRunning = false

    var isSupported: Bool {
        ARFaceTrackingConfiguration.isSupported
    }

    init(
        session: ARSession = ARSession(),
        smoother: ViewerOffsetSmoother = ViewerOffsetSmoother(),
        normalizationDistance: Double = 0.12
    ) {
        self.session = session
        self.smoother = smoother
        self.normalizationDistance = max(normalizationDistance, .leastNonzeroMagnitude)

        super.init()

        self.session.delegate = self
    }

    func start(
        offsetHandler: @escaping OffsetHandler,
        completion: StartCompletion? = nil
    ) {
        guard isSupported else {
            completion?(.failure(.unsupportedDevice))
            return
        }

        self.offsetHandler = offsetHandler

        requestCameraPermission { [weak self] granted in
            guard let self else {
                return
            }

            guard granted else {
                completion?(.failure(.cameraPermissionDenied))
                return
            }

            DispatchQueue.main.async {
                self.runSession()
                completion?(.success(()))
            }
        }
    }

    func stop() {
        session.pause()
        isSessionRunning = false
        offsetHandler = nil
        currentOffset = .zero
        neutralHeadPosition = nil
    }

    private func requestCameraPermission(completion: @escaping @Sendable (Bool) -> Void) {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            completion(true)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video, completionHandler: completion)
        case .denied, .restricted:
            completion(false)
        @unknown default:
            completion(false)
        }
    }

    private func runSession() {
        let configuration = ARFaceTrackingConfiguration()
        configuration.isLightEstimationEnabled = true

        session.run(
            configuration,
            options: [.resetTracking, .removeExistingAnchors]
        )
        isSessionRunning = true
    }

    private func updateOffset(from faceAnchor: ARFaceAnchor) {
        let rawOffset = normalizedOffset(from: faceAnchor)
        let smoothedOffset = smoother.smoothed(
            previous: currentOffset,
            next: rawOffset
        )

        currentOffset = smoothedOffset
        offsetHandler?(smoothedOffset)
    }

    private func normalizedOffset(from faceAnchor: ARFaceAnchor) -> ViewerOffset {
        let transform = faceAnchor.transform
        let headPosition = SIMD3<Double>(
            Double(transform.columns.3.x),
            Double(transform.columns.3.y),
            Double(transform.columns.3.z)
        )

        if self.neutralHeadPosition == nil {
            self.neutralHeadPosition = headPosition
        }

        guard let neutralHeadPosition = self.neutralHeadPosition else {
            return .zero
        }

        // Only translation becomes ViewerOffset. Face rotation/gaze is ignored
        // so the render camera never inherits roll or twist from tracking.
        let relativePosition = headPosition - neutralHeadPosition
        let x = relativePosition.x / normalizationDistance
        let y = relativePosition.y / normalizationDistance
        let z = relativePosition.z / normalizationDistance

        return ViewerOffset(
            x: clampedNormalized(x),
            y: clampedNormalized(y),
            z: clampedNormalized(z)
        )
    }

    private func clampedNormalized(_ value: Double) -> Double {
        min(max(value, -1), 1)
    }
}

extension FaceTrackingService: ARSessionDelegate {

    func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
        guard isSessionRunning else {
            return
        }

        guard let faceAnchor = anchors.compactMap({ $0 as? ARFaceAnchor }).first else {
            return
        }

        updateOffset(from: faceAnchor)
    }

    func session(_ session: ARSession, didFailWithError error: Error) {
        isSessionRunning = false
        offsetHandler?(.zero)
    }
}
