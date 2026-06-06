//
//  GameSceneView.swift
//  MagicBox
//
//  Created by Mario Raposo on 6/3/26.
//

import Combine
import RealityKit
import SwiftUI
import UIKit

final class PuzzleSceneController: ObservableObject {
    @Published private(set) var restartCount = 0
    @Published private(set) var status = PuzzleGameStatus.playing
    @Published private(set) var cameraDebugSummary = ""
    @Published private(set) var isCameraDebugEnabled = false

    func restart() {
        status = .playing
        restartCount += 1
    }

    func updateStatus(_ status: PuzzleGameStatus) {
        guard self.status != status else {
            return
        }

        self.status = status
    }

    func updateCameraDebugSummary(_ summary: String) {
        guard cameraDebugSummary != summary else {
            return
        }

        cameraDebugSummary = summary
    }

    func setCameraDebugEnabled(_ isEnabled: Bool) {
        guard isCameraDebugEnabled != isEnabled else {
            return
        }

        isCameraDebugEnabled = isEnabled

        if !isEnabled {
            cameraDebugSummary = ""
        }
    }
}

struct GameSceneView: UIViewRepresentable {
    let level: PuzzleLevel
    let viewerOffset: ViewerOffset
    let puzzleState: PuzzleState
    let tiltSample: MotionSample
    let viewSize: CGSize

    @ObservedObject var sceneController: PuzzleSceneController

    init(
        level: PuzzleLevel = .sampleMaze,
        viewerOffset: ViewerOffset = .zero,
        puzzleState: PuzzleState = .preview,
        tiltSample: MotionSample = .placeholderTilt,
        viewSize: CGSize = .zero,
        sceneController: PuzzleSceneController
    ) {
        self.level = level
        self.viewerOffset = viewerOffset
        self.puzzleState = puzzleState
        self.tiltSample = tiltSample
        self.viewSize = viewSize
        self.sceneController = sceneController
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(
            frame: .zero,
            cameraMode: .nonAR,
            automaticallyConfigureSession: false
        )

        view.environment.background = .color(.systemBackground)

        let sceneRoot = Entity()
        sceneRoot.name = EntityName.sceneRoot

        let anchor = AnchorEntity(world: .zero)
        anchor.addChild(sceneRoot)
        view.scene.anchors.append(anchor)

        context.coordinator.configureSceneRoot(
            sceneRoot,
            level: level,
            puzzleState: puzzleState,
            viewSize: viewSize
        )
        context.coordinator.startPhysicsUpdates(
            in: view,
            sceneController: sceneController
        )
        context.coordinator.updateScene(
            level: level,
            viewerOffset: viewerOffset,
            puzzleState: puzzleState,
            tiltSample: tiltSample,
            sceneController: sceneController
        )

        return view
    }

    func updateUIView(_ uiView: ARView, context: Context) {
        context.coordinator.updateScene(
            level: level,
            viewerOffset: viewerOffset,
            puzzleState: puzzleState,
            tiltSample: tiltSample,
            sceneController: sceneController
        )
    }
}

extension GameSceneView {
    final class Coordinator {
        private var sceneMetrics = PuzzleSceneMetrics(screenSize: CGSize(width: 1, height: 1))
        private let floorHeight: Float = 0.04
        private let floorVisualHeight: Float = 0.2
        private let wallHeight: Float = 0.12
        private let wallVisualJoinOverlap: Float = 0.012
        private let wallVisualThicknessScale: Float = 0.82
        private let ballRadius: Float = 0.022
        private let holeRadiusScale: Float = 0.4
        private let tiltAccelerationScale: Float = 18.0
        private let tiltVelocityLimit: Float = 2.2
        private let tiltVelocityDamping: Float = 0.985
        private let screenAnchoredCameraRig = ScreenAnchoredCameraRig()
        private let viewerSmoother = ViewerOffsetSmoother(smoothingFactor: 0.18)

        private var sceneRoot: Entity?
        private var updateSubscription: (any Cancellable)?
        private var camera: PerspectiveCamera?
        private var ball: ModelEntity?
        private var ballVisual: ModelEntity?
        private var target: Entity?
        private var currentLevel = PuzzleLevel.sampleMaze
        private var currentTilt = MotionSample.placeholderTilt
        private var lastRestartCount = 0
        private var isBallDropping = false
        private var activeHoleCenter: SIMD3<Float>?
        private var autoRestartWorkItem: DispatchWorkItem?
        private var rawViewerOffset = ViewerOffset.zero
        private var smoothedViewerOffset = ViewerOffset.zero
        private var wallVisualLayers: [ParallaxLayer] = []
        private var holeLayers: [ParallaxLayer] = []
        private var targetLayer: ParallaxLayer?

        private struct ParallaxLayer {
            let entity: Entity
            let basePosition: SIMD3<Float>
            let depthFactor: Float
        }

        private var sceneWidth: Float {
            sceneMetrics.sceneWidth
        }

        private var sceneDepth: Float {
            sceneMetrics.sceneDepth
        }

        private var screenPlaneHeight: Float {
            floorHeight / 2 + wallHeight
        }

        func configureSceneRoot(
            _ sceneRoot: Entity,
            level: PuzzleLevel,
            puzzleState: PuzzleState,
            viewSize: CGSize
        ) {
            self.sceneRoot = sceneRoot
            self.currentLevel = level
            self.sceneMetrics = PuzzleSceneMetrics(screenSize: viewSize)
            wallVisualLayers = []
            holeLayers = []
            targetLayer = nil

            let floor = makeFloor()
            let walls = level.walls.map { wall in
                makeWall(wall, boardSize: level.boardSize)
            }
            let holes = level.holes.map { hole in
                makeHole(hole, boardSize: level.boardSize)
            }
            let target = makeTarget()
            let ball = makeBall()
            let camera = makeCamera()
            let light = makeLight()

            sceneRoot.addChild(floor)
            walls.forEach { wall in
                sceneRoot.addChild(wall)
            }
            holes.forEach { hole in
                sceneRoot.addChild(hole)
            }
            sceneRoot.addChild(target)
            sceneRoot.addChild(ball)
            sceneRoot.addChild(camera)
            sceneRoot.addChild(light)

            self.target = target
            self.ball = ball
            self.camera = camera

            resetBall(to: puzzleState, in: level)
        }

        func startPhysicsUpdates(
            in view: ARView,
            sceneController: PuzzleSceneController
        ) {
            updateSubscription = view.scene.subscribe(to: SceneEvents.Update.self) { [weak self] event in
                self?.updateBall(
                    sceneController: sceneController,
                    deltaTime: Float(event.deltaTime)
                )
            }
        }

        func updateScene(
            level: PuzzleLevel,
            viewerOffset: ViewerOffset,
            puzzleState: PuzzleState,
            tiltSample: MotionSample,
            sceneController: PuzzleSceneController
        ) {
            currentTilt = tiltSample
            currentLevel = level

            target?.position = scenePosition(
                for: puzzleState.targetPosition,
                boardSize: level.boardSize,
                height: 0.045
            )

            if sceneController.restartCount != lastRestartCount {
                resetBall(to: puzzleState, in: level)
                lastRestartCount = sceneController.restartCount
            }

            updateCameraRig(viewerOffset: viewerOffset)
            updateCamera(sceneController: sceneController)
        }

        private func makeFloor() -> ModelEntity {
            let collisionSize = SIMD3<Float>(sceneWidth, floorHeight, sceneDepth)
            let collisionMesh = MeshResource.generateBox(size: collisionSize)
            let material = SimpleMaterial(
                color: .systemGray4,
                roughness: 0.8,
                isMetallic: false
            )
            let entity = ModelEntity(
                mesh: collisionMesh,
                materials: [
                    SimpleMaterial(
                        color: .clear,
                        roughness: 0.8,
                        isMetallic: false
                    )
                ]
            )
            entity.name = EntityName.floor
            entity.position = SIMD3<Float>(0, 0, 0)
            entity.collision = CollisionComponent(shapes: [.generateBox(size: collisionSize)])
            entity.physicsBody = PhysicsBodyComponent(
                massProperties: .default,
                material: PhysicsMaterialResource.generate(
                    staticFriction: 0,
                    dynamicFriction: 0,
                    restitution: 0
                ),
                mode: .static
            )

            let visual = ModelEntity(
                mesh: MeshResource.generateBox(size: SIMD3<Float>(sceneWidth, floorVisualHeight, sceneDepth)),
                materials: [material]
            )
            visual.position = SIMD3<Float>(0, (floorHeight - floorVisualHeight) / 2, 0)
            entity.addChild(visual)

            return entity
        }

        private func makeWall(_ wall: PuzzleWall, boardSize: PuzzleSize) -> ModelEntity {
            let size = sceneSize(for: wall.frame, boardSize: boardSize, height: wallHeight)
            let mesh = MeshResource.generateBox(size: size)
            let isHorizontal = size.x >= size.z
            let visualSize = SIMD3<Float>(
                isHorizontal ? size.x + wallVisualJoinOverlap : size.x * wallVisualThicknessScale,
                size.y,
                isHorizontal ? size.z * wallVisualThicknessScale : size.z + wallVisualJoinOverlap
            )
            let visualMesh = MeshResource.generateBox(size: visualSize)
            let material = SimpleMaterial(
                color: .systemGray,
                roughness: 0.7,
                isMetallic: false
            )
            let root = ModelEntity(
                mesh: mesh,
                materials: [
                    SimpleMaterial(
                        color: .clear,
                        roughness: 0.7,
                        isMetallic: false
                    )
                ]
            )
            root.name = EntityName.wall
            root.position = sceneCenter(
                for: wall.frame,
                boardSize: boardSize,
                height: floorHeight / 2 + wallHeight / 2
            )
            root.collision = CollisionComponent(shapes: [.generateBox(size: size)])
            root.physicsBody = PhysicsBodyComponent(
                massProperties: .default,
                material: PhysicsMaterialResource.generate(
                    staticFriction: 0,
                    dynamicFriction: 0,
                    restitution: 0.15
                ),
                mode: .static
            )

            let visual = ModelEntity(mesh: visualMesh, materials: [material])
            visual.name = EntityName.wallVisual
            root.addChild(visual)

            wallVisualLayers.append(
                ParallaxLayer(
                    entity: visual,
                    basePosition: .zero,
                    depthFactor: wallDepthFactor(wall, boardSize: boardSize)
                )
            )

            return root
        }

        private func makeBall() -> ModelEntity {
            let mesh = MeshResource.generateSphere(radius: ballRadius)
            let material = SimpleMaterial(
                color: .systemBlue,
                roughness: 0.4,
                isMetallic: false
            )
            let root = ModelEntity(
                mesh: mesh,
                materials: [
                    SimpleMaterial(
                        color: .clear,
                        roughness: 0.4,
                        isMetallic: false
                    )
                ]
            )
            root.name = EntityName.ball
            root.collision = CollisionComponent(shapes: [.generateSphere(radius: ballRadius)])
            root.physicsBody = PhysicsBodyComponent(
                massProperties: .default,
                material: PhysicsMaterialResource.generate(
                    staticFriction: 0,
                    dynamicFriction: 0,
                    restitution: 0.05
                ),
                mode: .dynamic
            )
            root.physicsMotion = PhysicsMotionComponent()

            let visual = ModelEntity(mesh: mesh, materials: [material])
            visual.name = EntityName.ballVisual
            root.addChild(visual)

            ballVisual = visual

            return root
        }

        private func makeHole(_ hole: PuzzleHole, boardSize: PuzzleSize) -> Entity {
            let holeRoot = Entity()
            holeRoot.name = EntityName.hole
            holeRoot.position = scenePosition(
                for: hole.center,
                boardSize: boardSize,
                height: floorHeight / 2
            )

            let visualRadius = sceneHoleRadius(for: hole, boardSize: boardSize)
            let rimHeight: Float = 0.012
            let throatHeight: Float = floorVisualHeight * 1.08
            let shaftDepth: Float = floorVisualHeight * 1.45 + ballRadius * 2.6
            let rimRadius = visualRadius * 1.12
            let openingRadius = visualRadius * 1.08
            let throatRadius = max(visualRadius * 0.82, ballRadius * 1.04)
            let shaftRadius = max(visualRadius * 0.58, ballRadius * 0.9)

            let opening = ModelEntity(
                mesh: MeshResource.generateCylinder(height: 0.004, radius: openingRadius),
                materials: [
                    SimpleMaterial(
                        color: .black,
                        roughness: 1,
                        isMetallic: false
                    )
                ]
            )
            opening.position = SIMD3<Float>(0, -0.008, 0)

            let rim = ModelEntity(
                mesh: MeshResource.generateCylinder(height: rimHeight, radius: rimRadius),
                materials: [
                    SimpleMaterial(
                        color: .systemGray5,
                        roughness: 0.9,
                        isMetallic: false
                    )
                ]
            )
            rim.position = SIMD3<Float>(0, -0.002, 0)

            let throat = ModelEntity(
                mesh: MeshResource.generateCylinder(height: throatHeight, radius: throatRadius),
                materials: [
                    SimpleMaterial(
                        color: .systemGray4,
                        roughness: 0.95,
                        isMetallic: false
                    )
                ]
            )
            throat.position = SIMD3<Float>(0, -0.014 - throatHeight / 2, 0)

            let shaft = ModelEntity(
                mesh: MeshResource.generateCylinder(height: shaftDepth, radius: shaftRadius),
                materials: [
                    SimpleMaterial(
                        color: .black,
                        roughness: 1,
                        isMetallic: false
                    )
                ]
            )
            shaft.position = SIMD3<Float>(0, -0.014 - throatHeight - shaftDepth / 2, 0)

            holeRoot.addChild(opening)
            holeRoot.addChild(rim)
            holeRoot.addChild(throat)
            holeRoot.addChild(shaft)

            holeLayers.append(
                ParallaxLayer(
                    entity: holeRoot,
                    basePosition: holeRoot.position,
                    depthFactor: 1.0
                )
            )

            return holeRoot
        }

        private func makeTarget() -> Entity {
            let root = Entity()
            root.name = EntityName.target
            let material = SimpleMaterial(
                color: .systemYellow,
                roughness: 0.35,
                isMetallic: true
            )
            let starMesh = MeshResource.generateText(
                "★",
                extrusionDepth: 0.028,
                font: .systemFont(ofSize: 0.13, weight: .bold),
                containerFrame: .zero,
                alignment: .center,
                lineBreakMode: .byClipping
            )
            let star = ModelEntity(mesh: starMesh, materials: [material])
            star.name = EntityName.targetVisual
            star.orientation = simd_quatf(angle: -.pi / 2, axis: SIMD3<Float>(1, 0, 0))
            let starBounds = star.visualBounds(relativeTo: nil)
            star.position = -starBounds.center + SIMD3<Float>(0, 0.004, 0)
            root.addChild(star)

            targetLayer = ParallaxLayer(
                entity: root,
                basePosition: .zero,
                depthFactor: 0.85
            )

            return root
        }

        private func makeCamera() -> PerspectiveCamera {
            let camera = PerspectiveCamera()
            camera.name = EntityName.camera
            camera.look(
                at: SIMD3<Float>(0, screenPlaneHeight, 0),
                from: SIMD3<Float>(0, screenAnchoredCameraRig.baseHeight, 0),
                upVector: SIMD3<Float>(0, 0, -1),
                relativeTo: nil
            )

            return camera
        }

        private func makeLight() -> DirectionalLight {
            let light = DirectionalLight()
            light.name = EntityName.light
            light.light.intensity = 2_000
            light.position = SIMD3<Float>(0.0, 1.6, 0.0)
            light.look(
                at: SIMD3<Float>(0, 0, 0),
                from: light.position,
                relativeTo: nil
            )

            return light
        }

        private func updateCamera(sceneController: PuzzleSceneController) {
            guard let camera else {
                return
            }

            // MotionInput affects physics only. ViewerOffset affects only the
            // render viewpoint, with the screen/window orientation staying fixed.
            let pose = screenAnchoredCameraRig.pose(
                sceneMetrics: sceneMetrics,
                viewerOffset: smoothedViewerOffset,
                screenPlaneHeight: screenPlaneHeight
            )

            camera.look(
                at: SIMD3<Float>(0, screenPlaneHeight, 0),
                from: pose.position,
                upVector: SIMD3<Float>(0, 0, -1),
                relativeTo: nil
            )
            camera.components.set(
                ProjectiveTransformCameraComponent(
                    projectionMatrix: pose.projectionMatrix
                )
            )
            guard sceneController.isCameraDebugEnabled else {
                return
            }

            let debugSummary = [
                String(format: "raw(%.2f, %.2f, %.2f)", rawViewerOffset.x, rawViewerOffset.y, rawViewerOffset.z),
                String(format: "smooth(%.2f, %.2f, %.2f)", smoothedViewerOffset.x, smoothedViewerOffset.y, smoothedViewerOffset.z),
                String(format: "cam(%.3f, %.3f, %.3f)", pose.position.x, pose.position.y, pose.position.z),
                String(format: "eye(%.3f, %.3f, %.3f)", pose.debug.computedEyePosition.x, pose.debug.computedEyePosition.y, pose.debug.computedEyePosition.z)
            ].joined(separator: "  ")
            DispatchQueue.main.async {
                guard sceneController.isCameraDebugEnabled else {
                    return
                }

                sceneController.updateCameraDebugSummary(debugSummary)
            }
        }

        private func updateCameraRig(viewerOffset: ViewerOffset) {
            rawViewerOffset = viewerOffset
            smoothedViewerOffset = viewerSmoother.smoothed(
                previous: smoothedViewerOffset,
                next: viewerOffset
            )
        }

        private func updateBall(
            sceneController: PuzzleSceneController,
            deltaTime: Float
        ) {
            evaluateStatus(sceneController: sceneController)

            guard sceneController.status == .playing else {
                if sceneController.status == .failed {
                    animateBallDrop(deltaTime: deltaTime)
                }

                return
            }

            applyTiltAcceleration(deltaTime: deltaTime)
        }

        private func applyTiltAcceleration(deltaTime: Float) {
            guard let ball else {
                return
            }

            // Device tilt drives gameplay physics only.
            let acceleration = SIMD3<Float>(
                Float(currentTilt.tiltX) * tiltAccelerationScale,
                0,
                Float(currentTilt.tiltY) * tiltAccelerationScale
            )

            var motion = ball.physicsMotion ?? PhysicsMotionComponent()
            motion.linearVelocity.x = limited(
                motion.linearVelocity.x + acceleration.x * deltaTime,
                range: tiltVelocityLimit
            )
            motion.linearVelocity.z = limited(
                motion.linearVelocity.z + acceleration.z * deltaTime,
                range: tiltVelocityLimit
            )
            motion.linearVelocity.x *= tiltVelocityDamping
            motion.linearVelocity.z *= tiltVelocityDamping
            ball.physicsMotion = motion
        }

        private func evaluateStatus(sceneController: PuzzleSceneController) {
            guard sceneController.status == .playing, let ball else {
                return
            }

            let ballPosition = boardPosition(
                for: ball.position,
                boardSize: currentLevel.boardSize
            )
            let rules = PuzzleStatusRules(
                level: currentLevel,
                ballRadius: boardBallRadius(for: currentLevel.boardSize),
                holeRadiusScale: Double(holeRadiusScale)
            )
            let status = rules.status(for: ballPosition)

            guard status != .playing else {
                return
            }

            sceneController.updateStatus(status)

            if status == .failed {
                startBallDrop(through: currentHole(for: ballPosition))
                scheduleAutoRestart(sceneController: sceneController, after: 1.1)
            } else {
                stopBallMotion()
                scheduleAutoRestart(sceneController: sceneController, after: 0.9)
            }
        }

        private func currentHole(for ballPosition: PuzzlePoint) -> PuzzleHole? {
            currentLevel.holes.first { hole in
                let xDistance = ballPosition.x - hole.center.x
                let yDistance = ballPosition.y - hole.center.y
                let overlapDistance = scaledHoleRadius(hole) + boardBallRadius(for: currentLevel.boardSize)

                return (xDistance * xDistance + yDistance * yDistance) <= overlapDistance * overlapDistance
            }
        }

        private func resetBall(to puzzleState: PuzzleState, in level: PuzzleLevel) {
            guard let ball else {
                return
            }

            let ballStart = scenePosition(
                for: puzzleState.ballPosition,
                boardSize: level.boardSize,
                height: floorHeight / 2 + ballRadius + 0.01
            )
            ball.position = ballStart
            ball.orientation = simd_quatf(angle: 0, axis: SIMD3<Float>(0, 1, 0))
            ball.scale = .one
            ballVisual?.scale = .one
            ball.physicsBody?.mode = .dynamic
            ball.physicsMotion = PhysicsMotionComponent(
                linearVelocity: .zero,
                angularVelocity: .zero
            )
            isBallDropping = false
            activeHoleCenter = nil
            autoRestartWorkItem?.cancel()
            autoRestartWorkItem = nil
        }

        private func startBallDrop(through hole: PuzzleHole?) {
            guard let ball else {
                return
            }

            isBallDropping = true
            ball.physicsBody?.mode = .kinematic
            ball.physicsMotion = PhysicsMotionComponent(
                linearVelocity: .zero,
                angularVelocity: .zero
            )
            activeHoleCenter = hole.map { hole in
                scenePosition(
                    for: hole.center,
                    boardSize: currentLevel.boardSize,
                    height: floorHeight / 2
                )
            }
        }

        private func animateBallDrop(deltaTime: Float) {
            guard isBallDropping, let ball else {
                return
            }

            if let activeHoleCenter {
                let approachRate: Float = 12
                let interpolation = min(deltaTime * approachRate, 1)
                ball.position.x += (activeHoleCenter.x - ball.position.x) * interpolation
                ball.position.z += (activeHoleCenter.z - ball.position.z) * interpolation
            }

            let dropSpeed: Float = 1.5
            let minimumHeight: Float = floorHeight / 2 - ballRadius * 3.4
            let nextHeight = max(ball.position.y - dropSpeed * deltaTime, minimumHeight)

            ball.position.y = nextHeight
            ball.orientation = simd_normalize(
                simd_quatf(
                    angle: deltaTime * 8,
                    axis: SIMD3<Float>(0.25, 1, 0.15)
                ) * ball.orientation
            )

            let normalizedDrop = min(
                max((floorHeight / 2 + ballRadius - nextHeight) / max(ballRadius * 4.4, 0.001), 0),
                1
            )
            let visualScale = max(1 - normalizedDrop * 0.8, 0.18)
            ballVisual?.scale = SIMD3<Float>(repeating: visualScale)
        }

        private func stopBallMotion() {
            ball?.physicsMotion = PhysicsMotionComponent(
                linearVelocity: .zero,
                angularVelocity: .zero
            )
        }

        private func scenePosition(
            for puzzlePoint: PuzzlePoint,
            boardSize: PuzzleSize,
            height: Float
        ) -> SIMD3<Float> {
            let x = Float((puzzlePoint.x / boardSize.width) - 0.5) * sceneWidth
            let z = Float((puzzlePoint.y / boardSize.height) - 0.5) * sceneDepth

            return SIMD3<Float>(x, height, z)
        }

        private func boardPosition(
            for scenePosition: SIMD3<Float>,
            boardSize: PuzzleSize
        ) -> PuzzlePoint {
            // RealityKit scene X/Z maps linearly to PuzzleCore board X/Y.
            PuzzlePoint(
                x: Double((scenePosition.x / sceneWidth) + 0.5) * boardSize.width,
                y: Double((scenePosition.z / sceneDepth) + 0.5) * boardSize.height
            )
        }

        private func boardBallRadius(for boardSize: PuzzleSize) -> Double {
            let xRadius = Double(ballRadius / sceneWidth) * boardSize.width
            let yRadius = Double(ballRadius / sceneDepth) * boardSize.height

            return max(xRadius, yRadius)
        }

        private func limited(_ value: Float, range: Float) -> Float {
            min(max(value, -range), range)
        }

        private func wallDepthFactor(
            _ wall: PuzzleWall,
            boardSize: PuzzleSize
        ) -> Float {
            let epsilon: Double = 0.0001
            let touchesLeftEdge = wall.frame.origin.x <= epsilon
            let touchesTopEdge = wall.frame.origin.y <= epsilon
            let touchesRightEdge = abs(wall.frame.origin.x + wall.frame.size.width - boardSize.width) <= epsilon
            let touchesBottomEdge = abs(wall.frame.origin.y + wall.frame.size.height - boardSize.height) <= epsilon

            if touchesLeftEdge || touchesTopEdge || touchesRightEdge || touchesBottomEdge {
                return 0
            }

            return 0.45
        }

        private func sceneCenter(
            for rect: PuzzleRect,
            boardSize: PuzzleSize,
            height: Float
        ) -> SIMD3<Float> {
            scenePosition(
                for: PuzzlePoint(
                    x: rect.origin.x + rect.size.width / 2,
                    y: rect.origin.y + rect.size.height / 2
                ),
                boardSize: boardSize,
                height: height
            )
        }

        private func sceneSize(
            for rect: PuzzleRect,
            boardSize: PuzzleSize,
            height: Float
        ) -> SIMD3<Float> {
            SIMD3<Float>(
                Float(rect.size.width / boardSize.width) * sceneWidth,
                height,
                Float(rect.size.height / boardSize.height) * sceneDepth
            )
        }

        private func sceneHoleRadius(for hole: PuzzleHole, boardSize: PuzzleSize) -> Float {
            max(
                Float((hole.radius * Double(holeRadiusScale)) / boardSize.width) * sceneWidth,
                Float((hole.radius * Double(holeRadiusScale)) / boardSize.height) * sceneDepth
            )
        }

        private func scaledHoleRadius(_ hole: PuzzleHole) -> Double {
            hole.radius * Double(holeRadiusScale)
        }

        private func scheduleAutoRestart(
            sceneController: PuzzleSceneController,
            after delay: TimeInterval
        ) {
            guard autoRestartWorkItem == nil else {
                return
            }

            let workItem = DispatchWorkItem { [weak sceneController] in
                sceneController?.restart()
            }
            autoRestartWorkItem = workItem
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
        }
    }
}

struct PuzzleSceneMetrics: Equatable, Sendable {
    let sceneWidth: Float
    let sceneDepth: Float

    init(screenSize: CGSize, sceneDepth: Float = 1.8) {
        self.sceneDepth = sceneDepth

        guard screenSize.width > 0, screenSize.height > 0 else {
            sceneWidth = sceneDepth
            return
        }

        sceneWidth = sceneDepth * Float(screenSize.width / screenSize.height)
    }
}

private enum EntityName {
    static let sceneRoot = "GameSceneRoot"
    static let floor = "PuzzleFloor"
    static let wall = "PuzzleWall"
    static let wallVisual = "PuzzleWallVisual"
    static let ball = "PuzzleBall"
    static let ballVisual = "PuzzleBallVisual"
    static let hole = "PuzzleHole"
    static let target = "PuzzleTarget"
    static let targetVisual = "PuzzleTargetVisual"
    static let camera = "PuzzleCamera"
    static let light = "PuzzleLight"
}
