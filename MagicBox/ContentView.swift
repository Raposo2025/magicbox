//
//  ContentView.swift
//  MagicBox
//
//  Created by Mario Raposo on 6/2/26.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var sceneController = PuzzleSceneController()
    @State private var hasCompletedCameraOnboarding = false

    private let level = PuzzleLevel.sampleMaze
    private let viewerOffset = ViewerOffset.zero
    // Placeholder tilt until MotionInputService is wired into the scene.
    private let tiltSample = MotionSample.placeholderTilt

    var body: some View {
        if hasCompletedCameraOnboarding {
            ZStack(alignment: .top) {
                GameSceneView(
                    level: level,
                    viewerOffset: viewerOffset,
                    puzzleState: PuzzleState(level: level),
                    tiltSample: tiltSample,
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
