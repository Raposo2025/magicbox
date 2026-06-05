# AGENTS.md

## Project

MagicPlayBox is an iPhone game inspired by physical handheld puzzle toys such as bearing labyrinths and aqua play toys.

Phase 1 is a playable 3D maze prototype with:
- A shallow tray
- Raised maze walls
- A rolling ball
- Holes to avoid
- A finish zone
- Tilt controls
- Future camera/face-based parallax

## Development rules

- Make the smallest reasonable change.
- Keep gameplay logic separate from UI and rendering.
- Prefer pure Swift models for puzzle rules and testable logic.
- Do not add third-party dependencies unless explicitly asked.
- Do not change unrelated files.
- Add or update tests when possible.
- Use simple placeholder visuals before polished assets.
- Do not use Blender assets for Phase 1 unless explicitly requested.
- Physical iPhone testing is required for motion/camera behavior.
- Simulator testing is acceptable for pure logic and UI layout.

## Review guidelines

- Check that game logic is not tightly coupled to SwiftUI, RealityKit, ARKit, or Core Motion.
- Check that Codex keeps changes scoped to the issue.
- Check that no signing, bundle ID, provisioning, or Apple account settings are changed unless explicitly requested.
- Check that no third-party dependencies are added.
