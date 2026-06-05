//
//  ContentView.swift
//  MagicBox
//
//  Created by Mario Raposo on 6/2/26.
//

import Combine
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

    private let level = PuzzleLevel.sampleMaze
    private let viewerOffset = ViewerOffset.zero

    var body: some View {
        if hasCompletedCameraOnboarding {
            GeometryReader { proxy in
                ZStack(alignment: .top) {
                    GameSceneView(
                        level: level,
                        viewerOffset: viewerOffset,
                        puzzleState: PuzzleState(level: level),
                        tiltSample: motionInput.tiltSample,
                        viewSize: proxy.size,
                        sceneController: sceneController
                    )
                    .ignoresSafeArea()

                    HStack {
                        Text(statusText)
                            .font(.headline)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(.regularMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 8))

                        Spacer()

                        Button("Restart") {
                            sceneController.restart()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                }
            }
            .onAppear {
                motionInput.start()
            }
            .onDisappear {
                motionInput.stop()
            }
        } else {
            OnboardingView {
                hasCompletedCameraOnboarding = true
            }
        }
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
