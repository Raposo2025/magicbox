//
//  OnboardingView.swift
//  MagicBox
//
//  Created by Mario Raposo on 6/3/26.
//

import SwiftUI

struct OnboardingView: View {
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            VStack(spacing: 16) {
                Text("MagicPlayBox")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("Front Camera Parallax")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("MagicPlayBox can use the front camera to estimate your viewing position and create a subtle parallax effect while you play.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)

                Text("Camera data is processed on-device and is not stored.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: 420)

            Button("Continue") {
                onContinue()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Spacer()
        }
        .padding(32)
    }
}

#Preview {
    OnboardingView {}
}
