//
//  ContentView.swift
//  MagicBox
//
//  Created by Mario Raposo on 6/2/26.
//

import Combine
import Foundation
import SwiftUI

@MainActor
final class MotionInputViewModel: ObservableObject {
    @Published private(set) var tiltSample = MotionSample.zero

    private let motionInputService = MotionInputService()

    func start() {
        motionInputService.start { [weak self] sample in
            Task { @MainActor in
                self?.tiltSample = sample
            }
        }
    }

    func stop() {
        motionInputService.stop()
        tiltSample = .zero
    }
}

struct ContentView: View {
    @StateObject private var sceneController = PuzzleSceneController()
    @StateObject private var motionInput = MotionInputViewModel()
    @State private var hasCompletedCameraOnboarding = false
    @State private var showsDebugOverlay = false
    @State private var visualParallaxNeutral: MotionSample?
    @State private var visualParallaxCalibrationSampleCount = 0
    @State private var visualParallaxCalibrationSumX = 0.0
    @State private var visualParallaxCalibrationSumY = 0.0

    private let level = PuzzleLevel.sampleMaze
    private let isVisualParallaxEnabled = true
    private let gyroParallaxScaleX = 1.15
    private let gyroParallaxScaleY = 1.55
    private let visualParallaxCalibrationSamples = 8

    var body: some View {
        if hasCompletedCameraOnboarding {
            GeometryReader { proxy in
                ZStack(alignment: .top) {
                    GameSceneView(
                        level: level,
                        viewerOffset: activeViewerOffset,
                        puzzleState: PuzzleState(level: level),
                        tiltSample: motionInput.tiltSample,
                        viewSize: proxy.size,
                        sceneController: sceneController
                    )
                    .ignoresSafeArea()

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Text(statusText)
                                .font(.headline)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(.regularMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                            Button(showsDebugOverlay ? "Hide Debug" : "Show Debug") {
                                showsDebugOverlay.toggle()
                                sceneController.setCameraDebugEnabled(!showsDebugOverlay)
                            }
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(.regularMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }

                        if showsDebugOverlay {
                            Text(sceneController.cameraDebugSummary)
                                .font(.caption.monospaced())
                                .padding(12)
                                .background(.regularMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    .padding()
                }
            }
            .onAppear {
                // MotionInput drives ball physics; ViewerOffset drives only visual parallax.
                visualParallaxNeutral = nil
                visualParallaxCalibrationSampleCount = 0
                visualParallaxCalibrationSumX = 0
                visualParallaxCalibrationSumY = 0
                motionInput.start()
            }
            .onDisappear {
                motionInput.stop()
            }
            .onReceive(motionInput.$tiltSample) { sample in
                guard visualParallaxNeutral == nil else {
                    return
                }

                visualParallaxCalibrationSampleCount += 1
                visualParallaxCalibrationSumX += sample.tiltX
                visualParallaxCalibrationSumY += sample.tiltY

                guard visualParallaxCalibrationSampleCount >= visualParallaxCalibrationSamples else {
                    return
                }

                visualParallaxNeutral = MotionSample(
                    tiltX: visualParallaxCalibrationSumX / Double(visualParallaxCalibrationSampleCount),
                    tiltY: visualParallaxCalibrationSumY / Double(visualParallaxCalibrationSampleCount)
                )
            }
        } else {
            OnboardingView {
                hasCompletedCameraOnboarding = true
            }
        }
    }

    private var activeViewerOffset: ViewerOffset {
        guard isVisualParallaxEnabled else {
            return .zero
        }

        let neutral = visualParallaxNeutral ?? .zero
        let relativeX = motionInput.tiltSample.tiltX - neutral.tiltX
        let relativeY = motionInput.tiltSample.tiltY - neutral.tiltY

        // For this experiment, gameplay tilt and visual parallax both come from
        // gyro-derived motion, but they stay as separate values so we can tune
        // the render response independently from the physics response.
        return ViewerOffset(
            x: -limited(relativeX * gyroParallaxScaleX, range: 1),
            y: limited(relativeY * gyroParallaxScaleY, range: 1),
            z: 0
        )
    }

    private func limited(_ value: Double, range: Double) -> Double {
        min(max(value, -range), range)
    }

    private var statusText: String {
        switch sceneController.status {
        case .playing:
            "Playing"
        case .failed:
            "Failed"
        case .completed:
            "Completed"
        }
    }
}

#Preview {
    ContentView()
}
