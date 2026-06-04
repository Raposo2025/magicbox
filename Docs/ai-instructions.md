# AI Instructions for MagicPlayBox

Project: MagicPlayBox
Platform: iOS
Language: Swift
UI: SwiftUI
3D/Rendering: RealityKit
Primary target: iPhone

## Product direction

MagicPlayBox is a digital version of old handheld physical puzzle toys, such as bearing labyrinths and aqua play toys.

The first playable prototype is a 3D tilt maze:
- A shallow tray
- Raised maze walls
- A rolling ball
- Holes to avoid
- A finish zone
- Tilt-based controls
- Future virtual parallax using camera/face tracking

## Development rules

- Make the smallest reasonable change.
- Keep gameplay logic separate from UI and rendering.
- Prefer pure Swift models for puzzle rules and testable logic.
- Do not add third-party dependencies unless explicitly asked.
- Do not change unrelated files.
- Add or update tests when possible.
- Avoid building the whole game in one task.
- Physical iPhone testing is required for motion/camera behavior.
- Simulator testing is acceptable for pure logic and UI layout.
- Use simple placeholder visuals before polished assets.
