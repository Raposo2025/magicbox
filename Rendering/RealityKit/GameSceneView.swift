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
}

struct GameSceneView: UIViewRepresentable {
    let level: PuzzleLevel
    let viewerOffset: ViewerOffset
    let puzzleState: PuzzleState
    let tiltSample: MotionSample

    @ObservedObject var sceneController: PuzzleSceneController

    init(
        level: PuzzleLevel = .sampleMaze,
        viewerOffset: ViewerOffset = .zero,
        puzzleState: PuzzleState = .preview,
        tiltSample: MotionSample = .placeholderTilt,
        sceneController: PuzzleSceneController
    ) {
        self.level = level
        self.viewerOffset = viewerOffset
        self.puzzleState = puzzleState
        self.tiltSample = tiltSample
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
            puzzleState: puzzleState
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
        private let sceneWidth: Float = 1.2
        private let sceneDepth: Float = 1.8
        private let floorHeight: Float = 0.04
        private let wallHeight: Float = 0.12
        private let ballRadius: Float = 0.055
        private let tiltForceScale: Float = 0.35

        private var sceneRoot: Entity?
        private var updateSubscription: (any Cancellable)?
        private var camera: PerspectiveCamera?
        private var ball: ModelEntity?
        private var target: ModelEntity?
        private var currentLevel = PuzzleLevel.sampleMaze
        private var currentTilt = MotionSample.placeholderTilt
        private var lastRestartCount = 0

        func configureSceneRoot(
            _ sceneRoot: Entity,
            level: PuzzleLevel,
            puzzleState: PuzzleState
        ) {
            self.sceneRoot = sceneRoot
            self.currentLevel = level

            let floor = makeFloor()
            let walls = level.walls.map { wall in
                makeWall(wall, boardSize: level.boardSize)
            }
            let target = makeTarget()
            let ball = makeBall()
            let camera = makeCamera()
            let light = makeLight()

            sceneRoot.addChild(floor)
            walls.forEach { wall in
                sceneRoot.addChild(wall)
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
            updateSubscription = view.scene.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
                self?.updateBall(sceneController: sceneController)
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

            updateCamera(viewerOffset: viewerOffset)
        }

        private func makeFloor() -> ModelEntity {
            let size = SIMD3<Float>(sceneWidth, floorHeight, sceneDepth)
            let mesh = MeshResource.generateBox(size: size)
            let material = SimpleMaterial(
                color: .systemGray3,
                roughness: 0.8,
                isMetallic: false
            )
            let entity = ModelEntity(mesh: mesh, materials: [material])
            entity.name = EntityName.floor
            entity.position = SIMD3<Float>(0, 0, 0)
            entity.collision = CollisionComponent(shapes: [.generateBox(size: size)])
            entity.physicsBody = PhysicsBodyComponent(
                massProperties: .default,
                material: .default,
                mode: .static
            )

            return entity
        }

        private func makeWall(_ wall: PuzzleWall, boardSize: PuzzleSize) -> ModelEntity {
            let size = sceneSize(for: wall.frame, boardSize: boardSize, height: wallHeight)
            let mesh = MeshResource.generateBox(size: size)
            let material = SimpleMaterial(
                color: .systemGray,
                roughness: 0.7,
                isMetallic: false
            )
            let entity = ModelEntity(mesh: mesh, materials: [material])
            entity.name = EntityName.wall
            entity.position = sceneCenter(
                for: wall.frame,
                boardSize: boardSize,
                height: floorHeight / 2 + wallHeight / 2
            )
            entity.collision = CollisionComponent(shapes: [.generateBox(size: size)])
            entity.physicsBody = PhysicsBodyComponent(
                massProperties: .default,
                material: .default,
                mode: .static
            )

            return entity
        }

        private func makeBall() -> ModelEntity {
            let mesh = MeshResource.generateSphere(radius: ballRadius)
            let material = SimpleMaterial(
                color: .systemBlue,
                roughness: 0.4,
                isMetallic: false
            )
            let entity = ModelEntity(mesh: mesh, materials: [material])
            entity.name = EntityName.ball
            entity.collision = CollisionComponent(shapes: [.generateSphere(radius: ballRadius)])
            entity.physicsBody = PhysicsBodyComponent(
                massProperties: .default,
                material: PhysicsMaterialResource.generate(
                    staticFriction: 0.4,
                    dynamicFriction: 0.25,
                    restitution: 0.05
                ),
                mode: .dynamic
            )
            entity.physicsMotion = PhysicsMotionComponent()

            return entity
        }

        private func makeTarget() -> ModelEntity {
            let mesh = MeshResource.generateBox(width: 0.22, height: 0.02, depth: 0.22)
            let material = SimpleMaterial(
                color: .systemGreen,
                roughness: 0.6,
                isMetallic: false
            )
            let entity = ModelEntity(mesh: mesh, materials: [material])
            entity.name = EntityName.target

            return entity
        }

        private func makeCamera() -> PerspectiveCamera {
            let camera = PerspectiveCamera()
            camera.name = EntityName.camera

            return camera
        }

        private func makeLight() -> DirectionalLight {
            let light = DirectionalLight()
            light.name = EntityName.light
            light.light.intensity = 2_000
            light.position = SIMD3<Float>(0.4, 1.2, 0.8)
            light.look(
                at: SIMD3<Float>(0, 0, 0),
                from: light.position,
                relativeTo: nil
            )

            return light
        }

        private func updateCamera(viewerOffset: ViewerOffset) {
            guard let camera else {
                return
            }

            let cameraPosition = SIMD3<Float>(
                Float(viewerOffset.x) * 0.25,
                1.25 + Float(viewerOffset.y) * 0.2,
                1.55 + Float(viewerOffset.z) * 0.2
            )

            camera.look(
                at: SIMD3<Float>(0, 0, 0),
                from: cameraPosition,
                relativeTo: nil
            )
        }

        private func updateBall(sceneController: PuzzleSceneController) {
            evaluateStatus(sceneController: sceneController)

            guard sceneController.status == .playing else {
                return
            }

            applyTiltForce()
        }

        private func applyTiltForce() {
            guard let ball else {
                return
            }

            let force = SIMD3<Float>(
                Float(currentTilt.tiltX) * tiltForceScale,
                0,
                Float(currentTilt.tiltY) * tiltForceScale
            )

            ball.addForce(force, relativeTo: sceneRoot)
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
                ballRadius: boardBallRadius(for: currentLevel.boardSize)
            )
            let status = rules.status(for: ballPosition)

            guard status != .playing else {
                return
            }

            sceneController.updateStatus(status)
            stopBallMotion()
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
            ball.physicsMotion = PhysicsMotionComponent(
                linearVelocity: .zero,
                angularVelocity: .zero
            )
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
            let x = Float((puzzlePoint.x / boardSize.width) - 0.5) * 1.2
            let z = Float((puzzlePoint.y / boardSize.height) - 0.5) * 1.8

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
    }
}

private enum EntityName {
    static let sceneRoot = "GameSceneRoot"
    static let floor = "PuzzleFloor"
    static let wall = "PuzzleWall"
    static let ball = "PuzzleBall"
    static let target = "PuzzleTarget"
    static let camera = "PuzzleCamera"
    static let light = "PuzzleLight"
}
