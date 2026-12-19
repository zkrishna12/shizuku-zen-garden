import Combine
import SpriteKit
import UIKit

final class ZenGardenScene: SKScene {
    var activeTool: GardenTool = .rake
    var rakeStyle: RakeStyle = .fine
    var placementSize: PlacementSize = .medium
    var activeTheme: GardenTheme = .morning
    var onFirstInteraction: (() -> Void)?
    var onUndoAvailabilityChanged: ((Bool) -> Void)?

    private var hasInteracted = false
    private let storageKey = "com.mossrake.garden.v1"

    // Sand field & sprite
    private var sandField: SandField!
    private var sandSprite: SKSpriteNode!
    private var rakeCursor: SKNode?
    private var sunWashNode: SKSpriteNode?

    // Garden layers
    private let stoneLayer = SKNode()
    private let mossLayer = SKNode()
    private let rippleLayer = SKNode()
    private let ambientLayer = SKNode()

    // Data records
    private var stoneRecords: [StoneRecord] = []
    private var mossRecords: [MossRecord] = []
    private var stoneNodes: [UUID: SKNode] = [:]
    private var mossNodes: [UUID: SKNode] = [:]

    // Active drag state
    private var lastTouchPoint: CGPoint?
    private var lastTouchTime: TimeInterval = 0
    private var draggedStoneID: UUID?
    private var dragOffset: CGPoint = .zero
    private var didMoveDraggedStone = false
    private var lastMossStampPoint: CGPoint?
    private var lastTapTime: TimeInterval = 0
    private var lastTapStoneID: UUID?

    // Active heightfield ripples
    private struct ActiveRipple {
        let centerNorm: CGPoint
        var elapsed: TimeInterval
        let duration: TimeInterval
        let maxRadiusNorm: CGFloat
        var lastStampedStep: Int
    }
    private var activeRipples: [ActiveRipple] = []

    // Texture update throttling
    private var lastTextureRefresh: TimeInterval = 0

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.957, green: 0.937, blue: 0.902, alpha: 1.0)
        scaleMode = .resizeFill
        view.isMultipleTouchEnabled = false

        setupLayers()
        setupSandField()
        setupAmbientSunAndMotes()
        loadOrSeedGarden()
        AmbientSoundEngine.shared.start()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard oldSize != size, size.width > 0, size.height > 0 else { return }
        if sandSprite != nil {
            sandSprite.size = size
            sandSprite.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        }
        if sunWashNode != nil {
            sunWashNode?.size = size
            sunWashNode?.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        }
        layoutExistingNodes()
    }

    private func setupLayers() {
        stoneLayer.zPosition = 20
        mossLayer.zPosition = 15
        rippleLayer.zPosition = 25
        ambientLayer.zPosition = 40

        if mossLayer.parent == nil { addChild(mossLayer) }
        if stoneLayer.parent == nil { addChild(stoneLayer) }
        if rippleLayer.parent == nil { addChild(rippleLayer) }
        if ambientLayer.parent == nil { addChild(ambientLayer) }
    }

    private func setupSandField() {
        let aspect = max(1.2, min(2.4, size.height / max(1, size.width)))
        let bufW = 220
        let bufH = Int(CGFloat(bufW) * aspect)
        sandField = SandField(width: bufW, height: bufH)
        sandField.setTheme(activeTheme)

        let tex = sandField.updatedTexture()
        sandSprite = SKSpriteNode(texture: tex, size: size)
        sandSprite.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        sandSprite.zPosition = 0
        addChild(sandSprite)
    }

    private func setupAmbientSunAndMotes() {
        // Soft morning sunlit diagonal gradient from top-left
        let gradSize = CGSize(width: 256, height: 256)
        UIGraphicsBeginImageContextWithOptions(gradSize, false, 1.0)
        if let ctx = UIGraphicsGetCurrentContext() {
            let colors = [
                UIColor(red: 1.0, green: 0.99, blue: 0.95, alpha: 0.22).cgColor,
                UIColor(red: 0.85, green: 0.93, blue: 0.95, alpha: 0.04).cgColor,
                UIColor(red: 0.72, green: 0.80, blue: 0.71, alpha: 0.06).cgColor
            ] as CFArray
            let locations: [CGFloat] = [0.0, 0.55, 1.0]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locations) {
                ctx.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 0, y: 0),
                    end: CGPoint(x: gradSize.width, y: gradSize.height),
                    options: []
                )
            }
        }
        let img = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        if let img = img {
            let wash = SKSpriteNode(texture: SKTexture(image: img), size: size)
            wash.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            wash.zPosition = 35
            wash.blendMode = .alpha
            wash.isUserInteractionEnabled = false
            sunWashNode = wash
            addChild(wash)
        }

        // Gentle drifting botanical morning pollen / dew motes
        for i in 0..<14 {
            let radius = CGFloat.random(in: 1.6...3.2)
            let mote = SKShapeNode(circleOfRadius: radius)
            mote.fillColor = i % 3 == 0
                ? UIColor(red: 0.66, green: 0.81, blue: 0.86, alpha: 0.42)
                : UIColor(red: 0.98, green: 0.97, blue: 0.91, alpha: 0.55)
            mote.strokeColor = .clear
            mote.position = CGPoint(
                x: CGFloat.random(in: 0...max(1, size.width)),
                y: CGFloat.random(in: 0...max(1, size.height))
            )
            ambientLayer.addChild(mote)
            animateMote(mote)
        }

        setupCanopyShadows()
        setupMorningButterfly()
        scheduleDriftingPetal()
    }

    private func setupCanopyShadows() {
        // Soft dappled morning leaf shadows swaying gently in the upper corners
        let branchPositions: [(CGPoint, CGFloat, CGFloat)] = [
            (CGPoint(x: 34, y: size.height - 62), 78, -0.45),
            (CGPoint(x: 92, y: size.height - 34), 64, -0.22),
            (CGPoint(x: 20, y: size.height - 135), 54, -0.78),
            (CGPoint(x: size.width - 28, y: size.height - 110), 62, 0.58)
        ]

        for (i, spec) in branchPositions.enumerated() {
            let leafShadow = SKNode()
            leafShadow.position = spec.0
            leafShadow.zRotation = spec.2

            for j in 0..<3 {
                let path = CGMutablePath()
                let len = spec.1 * CGFloat(0.75 + Double(j) * 0.16)
                let wid = len * 0.36
                path.move(to: .zero)
                path.addQuadCurve(to: CGPoint(x: len, y: 0), control: CGPoint(x: len * 0.48, y: wid))
                path.addQuadCurve(to: .zero, control: CGPoint(x: len * 0.48, y: -wid))
                path.closeSubpath()

                let shape = SKShapeNode(path: path)
                shape.fillColor = UIColor(red: 0.38, green: 0.45, blue: 0.36, alpha: 0.055)
                shape.strokeColor = .clear
                shape.zRotation = CGFloat(j - 1) * 0.42
                leafShadow.addChild(shape)
            }

            ambientLayer.addChild(leafShadow)
            let swayDur = TimeInterval(5.2 + Double(i) * 0.8)
            let sway = SKAction.sequence([
                SKAction.rotate(byAngle: 0.075, duration: swayDur),
                SKAction.rotate(byAngle: -0.075, duration: swayDur * 1.15)
            ])
            sway.timingMode = .easeInEaseOut
            leafShadow.run(SKAction.repeatForever(sway))
        }
    }

    private func setupMorningButterfly() {
        let butterfly = SKNode()
        butterfly.name = "morningButterfly"
        butterfly.position = CGPoint(x: size.width * 0.22, y: size.height * 0.72)
        butterfly.zPosition = 46

        let leftWing = SKShapeNode(ellipseOf: CGSize(width: 9, height: 13))
        leftWing.fillColor = UIColor(red: 0.84, green: 0.92, blue: 0.95, alpha: 0.92)
        leftWing.strokeColor = UIColor(red: 0.46, green: 0.62, blue: 0.69, alpha: 0.55)
        leftWing.lineWidth = 0.7
        leftWing.position = CGPoint(x: -4.2, y: 1)
        leftWing.zRotation = 0.32
        leftWing.name = "leftWing"

        let rightWing = SKShapeNode(ellipseOf: CGSize(width: 9, height: 13))
        rightWing.fillColor = UIColor(red: 0.98, green: 0.96, blue: 0.90, alpha: 0.92)
        rightWing.strokeColor = UIColor(red: 0.46, green: 0.62, blue: 0.69, alpha: 0.55)
        rightWing.lineWidth = 0.7
        rightWing.position = CGPoint(x: 4.2, y: 1)
        rightWing.zRotation = -0.32
        rightWing.name = "rightWing"

        let body = SKShapeNode(ellipseOf: CGSize(width: 2.2, height: 8.5))
        body.fillColor = UIColor(red: 0.34, green: 0.40, blue: 0.36, alpha: 0.88)
        body.strokeColor = .clear

        // Tiny soft shadow beneath butterfly
        let shadow = SKShapeNode(ellipseOf: CGSize(width: 11, height: 7))
        shadow.fillColor = UIColor(red: 0.30, green: 0.35, blue: 0.30, alpha: 0.14)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 7, y: -11)

        butterfly.addChild(shadow)
        butterfly.addChild(leftWing)
        butterfly.addChild(rightWing)
        butterfly.addChild(body)
        ambientLayer.addChild(butterfly)

        let flapL = SKAction.sequence([
            SKAction.scaleX(to: 0.25, duration: 0.18),
            SKAction.scaleX(to: 1.0, duration: 0.18)
        ])
        let flapR = SKAction.sequence([
            SKAction.scaleX(to: 0.25, duration: 0.18),
            SKAction.scaleX(to: 1.0, duration: 0.18)
        ])
        leftWing.run(SKAction.repeatForever(flapL))
        rightWing.run(SKAction.repeatForever(flapR))

        wanderButterfly(butterfly)
    }

    private func wanderButterfly(_ butterfly: SKNode) {
        let target: CGPoint
        if let randomMoss = mossRecords.randomElement(), Bool.random() {
            target = scenePoint(fromNorm: randomMoss.nx, ny: randomMoss.ny)
        } else {
            target = CGPoint(
                x: CGFloat.random(in: size.width * 0.16...size.width * 0.84),
                y: CGFloat.random(in: size.height * 0.22...size.height * 0.78)
            )
        }
        let dx = target.x - butterfly.position.x
        let dy = target.y - butterfly.position.y
        let angle = atan2(dy, dx) - CGFloat.pi * 0.5
        let dur = max(3.6, Double(hypot(dx, dy)) / 52.0)

        let turn = SKAction.rotate(toAngle: angle, duration: 0.65, shortestUnitArc: true)
        let fly = SKAction.move(to: target, duration: dur)
        fly.timingMode = .easeInEaseOut
        let rest = SKAction.wait(forDuration: TimeInterval.random(in: 1.8...3.8))

        butterfly.run(SKAction.sequence([
            SKAction.group([turn, fly]),
            rest,
            SKAction.run { [weak self, weak butterfly] in
                guard let self = self, let b = butterfly else { return }
                self.wanderButterfly(b)
            }
        ]))
    }

    private func scheduleDriftingPetal() {
        let delay = TimeInterval.random(in: 4.5...9.5)
        run(SKAction.sequence([
            SKAction.wait(forDuration: delay),
            SKAction.run { [weak self] in
                self?.spawnDriftingPetal()
                self?.scheduleDriftingPetal()
            }
        ]))
    }

    private func spawnButterflySparkles(at pt: CGPoint) {
        for _ in 0..<7 {
            let dot = SKShapeNode(circleOfRadius: CGFloat.random(in: 1.8...3.2))
            dot.fillColor = Bool.random()
                ? UIColor(red: 0.99, green: 0.97, blue: 0.88, alpha: 0.92)
                : UIColor(red: 0.72, green: 0.88, blue: 0.94, alpha: 0.92)
            dot.strokeColor = .clear
            dot.position = pt
            dot.zPosition = 48
            ambientLayer.addChild(dot)

            let dx = CGFloat.random(in: -28...28)
            let dy = CGFloat.random(in: -24...32)
            dot.run(SKAction.sequence([
                SKAction.group([
                    SKAction.moveBy(x: dx, y: dy, duration: 0.75),
                    SKAction.scale(to: 0.2, duration: 0.75),
                    SKAction.fadeOut(withDuration: 0.75)
                ]),
                SKAction.removeFromParent()
            ]))
        }
    }

    private func spawnDriftingPetal() {
        let petal = SKShapeNode(ellipseOf: CGSize(width: 5.5, height: 9.0))
        petal.fillColor = Bool.random()
            ? UIColor(red: 0.99, green: 0.97, blue: 0.93, alpha: 0.82)
            : UIColor(red: 0.78, green: 0.89, blue: 0.93, alpha: 0.76)
        petal.strokeColor = .clear
        petal.position = CGPoint(x: CGFloat.random(in: 0...max(1, size.width)), y: size.height + 16)
        petal.zPosition = 42
        ambientLayer.addChild(petal)

        let dur = TimeInterval.random(in: 9.5...14.5)
        let driftX = CGFloat.random(in: -75...75)
        let move = SKAction.moveBy(x: driftX, y: -(size.height + 40), duration: dur)
        let spin = SKAction.rotate(byAngle: CGFloat.random(in: -3.2...3.2), duration: dur)
        let fade = SKAction.sequence([
            SKAction.wait(forDuration: dur * 0.72),
            SKAction.fadeOut(withDuration: dur * 0.28)
        ])
        petal.run(SKAction.sequence([SKAction.group([move, spin, fade]), SKAction.removeFromParent()]))
    }

    private func animateMote(_ mote: SKNode) {
        let dx = CGFloat.random(in: -35...45)
        let dy = CGFloat.random(in: -28...20)
        let duration = TimeInterval.random(in: 8.0...16.0)
        let move = SKAction.moveBy(x: dx, y: dy, duration: duration)
        move.timingMode = .easeInEaseOut
        let reverse = move.reversed()

        let fadeOut = SKAction.fadeAlpha(to: 0.16, duration: duration * 0.5)
        let fadeIn = SKAction.fadeAlpha(to: 0.65, duration: duration * 0.5)

        mote.run(SKAction.repeatForever(SKAction.sequence([move, reverse])))
        mote.run(SKAction.repeatForever(SKAction.sequence([fadeOut, fadeIn])))
    }

    // MARK: - Persistence & Initial Peaceful Garden

    private func loadOrSeedGarden() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let snapshot = try? JSONDecoder().decode(GardenSnapshot.self, from: data),
           (!snapshot.stones.isEmpty || !snapshot.mosses.isEmpty) {
            stoneRecords = snapshot.stones
            mossRecords = snapshot.mosses
        } else {
            seedDefaultMorningGarden()
        }

        for moss in mossRecords {
            addMossNode(for: moss, animated: false)
        }
        for stone in stoneRecords {
            addStoneNode(for: stone, animated: false)
            sandField.stampStoneRing(
                at: CGPoint(x: stone.nx, y: stone.ny),
                radiusNorm: CGFloat(stone.radiusRatio),
                ringCount: 3
            )
        }
        refreshSandTexture(force: true)
    }

    private func seedDefaultMorningGarden() {
        // Serene asymmetric Japanese botanical composition
        stoneRecords = [
            StoneRecord(
                id: UUID(),
                nx: 0.34,
                ny: 0.60,
                radiusRatio: 0.082,
                rotation: -0.25,
                variant: .riverSlate,
                aspectRatio: 1.24
            ),
            StoneRecord(
                id: UUID(),
                nx: 0.48,
                ny: 0.53,
                radiusRatio: 0.052,
                rotation: 0.45,
                variant: .warmLimestone,
                aspectRatio: 1.15
            ),
            StoneRecord(
                id: UUID(),
                nx: 0.72,
                ny: 0.34,
                radiusRatio: 0.068,
                rotation: 0.15,
                variant: .mossyGranite,
                aspectRatio: 1.32
            )
        ]

        mossRecords = [
            MossRecord(id: UUID(), nx: 0.25, ny: 0.65, scale: 1.05, rotation: 0.2, hasBlossom: true, colorSeed: 0),
            MossRecord(id: UUID(), nx: 0.29, ny: 0.67, scale: 0.78, rotation: -0.4, hasBlossom: false, colorSeed: 1),
            MossRecord(id: UUID(), nx: 0.79, ny: 0.38, scale: 0.92, rotation: 0.6, hasBlossom: true, colorSeed: 2),
            MossRecord(id: UUID(), nx: 0.76, ny: 0.29, scale: 0.68, rotation: 0.1, hasBlossom: false, colorSeed: 3)
        ]
    }

    private func saveGarden() {
        let snapshot = GardenSnapshot(stones: stoneRecords, mosses: mossRecords)
        if let data = try? JSONEncoder().encode(snapshot) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    // MARK: - Actions from SwiftUI HUD

    func smoothEntireGarden() {
        registerInteraction()
        sandField.pushUndoSnapshot()
        onUndoAvailabilityChanged?(sandField.canUndo)
        activeRipples.removeAll()
        sandField.clearSmooth()
        for stone in stoneRecords {
            sandField.stampStoneRing(
                at: CGPoint(x: stone.nx, y: stone.ny),
                radiusNorm: CGFloat(stone.radiusRatio),
                ringCount: 2
            )
        }
        refreshSandTexture(force: true)
        AmbientSoundEngine.shared.playChime(pitchIndex: 0)
        HapticsManager.shared.playRipple()
    }

    func applyTheme(_ theme: GardenTheme) {
        activeTheme = theme
        backgroundColor = UIColor(theme.backgroundColor)
        sunWashNode?.alpha = theme == .twilight ? 0.25 : 1.0
        guard sandField != nil else { return }
        sandField.setTheme(theme)
        refreshSandTexture(force: true)
        HapticsManager.shared.playToolSelect()
    }

    func undoLastAction() {
        guard sandField != nil, sandField.popUndoSnapshot() else { return }
        onUndoAvailabilityChanged?(sandField.canUndo)
        refreshSandTexture(force: true)
        AmbientSoundEngine.shared.playChime(pitchIndex: 2)
        HapticsManager.shared.playToolSelect()
    }

    func triggerWindGust() {
        registerInteraction()
        AmbientSoundEngine.shared.playWindGust()
        HapticsManager.shared.playRipple()
        for i in 0..<10 {
            run(SKAction.sequence([
                SKAction.wait(forDuration: TimeInterval(i) * 0.14),
                SKAction.run { [weak self] in
                    self?.spawnDriftingPetal()
                }
            ]))
        }
        if let butterfly = ambientLayer.childNode(withName: "morningButterfly") {
            butterfly.removeAllActions()
            wanderButterfly(butterfly)
        }
    }

    func emitGentleBreathRipple() {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.52)
        let ring = SKShapeNode(circleOfRadius: 24)
        ring.position = center
        ring.fillColor = .clear
        ring.strokeColor = activeTheme == .twilight
            ? UIColor(red: 0.92, green: 0.88, blue: 0.72, alpha: 0.38)
            : UIColor(red: 0.52, green: 0.70, blue: 0.77, alpha: 0.42)
        ring.lineWidth = 1.6
        rippleLayer.addChild(ring)
        let grow = SKAction.scale(to: 7.5, duration: 3.6)
        grow.timingMode = .easeInEaseOut
        let fade = SKAction.fadeOut(withDuration: 3.6)
        ring.run(SKAction.sequence([SKAction.group([grow, fade]), SKAction.removeFromParent()]))
    }

    func captureSnapshot() -> UIImage? {
        guard let skView = self.view else { return nil }
        let renderer = UIGraphicsImageRenderer(bounds: skView.bounds)
        return renderer.image { _ in
            skView.drawHierarchy(in: skView.bounds, afterScreenUpdates: true)
        }
    }

    func resetToMorningGarden() {
        registerInteraction()
        activeRipples.removeAll()
        stoneLayer.removeAllChildren()
        mossLayer.removeAllChildren()
        stoneNodes.removeAll()
        mossNodes.removeAll()
        stoneRecords.removeAll()
        mossRecords.removeAll()

        sandField.fillInitialZenPattern()
        seedDefaultMorningGarden()

        for moss in mossRecords {
            addMossNode(for: moss, animated: true)
        }
        for stone in stoneRecords {
            addStoneNode(for: stone, animated: true)
            sandField.stampStoneRing(
                at: CGPoint(x: stone.nx, y: stone.ny),
                radiusNorm: CGFloat(stone.radiusRatio),
                ringCount: 3
            )
        }
        refreshSandTexture(force: true)
        saveGarden()
        AmbientSoundEngine.shared.playChime(pitchIndex: 4)
        HapticsManager.shared.playStonePlace()
    }

    func clearItemsOnly() {
        registerInteraction()
        stoneLayer.removeAllChildren()
        mossLayer.removeAllChildren()
        stoneNodes.removeAll()
        mossNodes.removeAll()
        stoneRecords.removeAll()
        mossRecords.removeAll()
        saveGarden()
        AmbientSoundEngine.shared.playChime(pitchIndex: 2)
    }

    // MARK: - Touch Handling

    private func registerInteraction() {
        guard !hasInteracted else { return }
        hasInteracted = true
        onFirstInteraction?()
    }

    private func normalizedPoint(_ pt: CGPoint) -> CGPoint {
        CGPoint(
            x: max(0, min(1, pt.x / max(1, size.width))),
            y: max(0, min(1, pt.y / max(1, size.height)))
        )
    }

    private func scenePoint(fromNorm nx: Double, ny: Double) -> CGPoint {
        CGPoint(x: CGFloat(nx) * size.width, y: CGFloat(ny) * size.height)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let pt = touch.location(in: self)
        let now = touch.timestamp
        registerInteraction()

        lastTouchPoint = pt
        lastTouchTime = now
        didMoveDraggedStone = false

        // Interactive Butterfly Tap: gentle sparkle chime & happy flutter!
        if let butterfly = ambientLayer.childNode(withName: "morningButterfly"),
           hypot(pt.x - butterfly.position.x, pt.y - butterfly.position.y) < 34 {
            spawnButterflySparkles(at: butterfly.position)
            butterfly.removeAllActions()
            wanderButterfly(butterfly)
            AmbientSoundEngine.shared.playButterflySparkle()
            HapticsManager.shared.playMossPlace()
            return
        }

        if activeTool == .rake || activeTool == .smooth {
            sandField.pushUndoSnapshot()
            onUndoAvailabilityChanged?(sandField.canUndo)
        }

        switch activeTool {
        case .rake:
            showRakeCursor(at: pt)
            HapticsManager.shared.playRakeGrain(speed: 220)

        case .smooth:
            let norm = normalizedPoint(pt)
            sandField.smoothSegment(from: norm, to: norm, radius: 19.0, strength: 0.34)
            refreshSandTexture(force: false)

        case .stone:
            if let hitID = findStone(at: pt) {
                // Check for double-tap removal
                if hitID == lastTapStoneID && (now - lastTapTime) < 0.34 {
                    removeStone(id: hitID)
                    lastTapStoneID = nil
                    return
                }
                lastTapStoneID = hitID
                lastTapTime = now
                draggedStoneID = hitID
                if let node = stoneNodes[hitID] {
                    dragOffset = CGPoint(x: node.position.x - pt.x, y: node.position.y - pt.y)
                    node.run(SKAction.scale(to: 1.07, duration: 0.14))
                    node.zPosition = 32
                }
            } else {
                lastTapStoneID = nil
                placeStone(at: pt)
            }

        case .moss:
            placeMoss(at: pt)
            lastMossStampPoint = pt

        case .ripple:
            spawnRipple(at: pt)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let pt = touch.location(in: self)
        let now = touch.timestamp
        let prev = lastTouchPoint ?? pt
        let dt = max(0.008, now - lastTouchTime)
        let dist = hypot(pt.x - prev.x, pt.y - prev.y)
        let speed = dist / CGFloat(dt)

        switch activeTool {
        case .rake:
            if dist > 1.5 {
                let p0 = normalizedPoint(prev)
                let p1 = normalizedPoint(pt)
                let spacing: Float = rakeStyle == .wide ? 7.2 : (rakeStyle == .rippleComb ? 3.8 : 5.0)
                sandField.rakeSegment(
                    from: p0,
                    to: p1,
                    tines: rakeStyle.rawValue,
                    tineSpacing: spacing,
                    strength: 0.78
                )
                updateRakeCursor(at: pt, from: prev)
                AmbientSoundEngine.shared.updateRakeVelocity(speed)
                HapticsManager.shared.playRakeGrain(speed: speed)
            }

        case .smooth:
            if dist > 1.0 {
                sandField.smoothSegment(
                    from: normalizedPoint(prev),
                    to: normalizedPoint(pt),
                    radius: 21.0,
                    strength: 0.36
                )
                AmbientSoundEngine.shared.updateSmoothVelocity(speed)
                HapticsManager.shared.playRakeGrain(speed: speed * 0.5)
            }

        case .stone:
            if let dragID = draggedStoneID, let node = stoneNodes[dragID] {
                let target = CGPoint(x: pt.x + dragOffset.x, y: pt.y + dragOffset.y)
                node.position = target
                didMoveDraggedStone = true
            }

        case .moss:
            if let last = lastMossStampPoint, hypot(pt.x - last.x, pt.y - last.y) > 36 {
                placeMoss(at: pt)
                lastMossStampPoint = pt
            }

        case .ripple:
            if dist > 48 {
                spawnRipple(at: pt)
                lastTouchPoint = pt
                lastTouchTime = now
                return
            }
        }

        lastTouchPoint = pt
        lastTouchTime = now
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        endActiveTouch()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        endActiveTouch()
    }

    private func endActiveTouch() {
        AmbientSoundEngine.shared.stopRake()
        hideRakeCursor()
        lastMossStampPoint = nil

        if let dragID = draggedStoneID,
           let node = stoneNodes[dragID],
           let idx = stoneRecords.firstIndex(where: { $0.id == dragID }) {
            let norm = normalizedPoint(node.position)
            stoneRecords[idx].nx = Double(norm.x)
            stoneRecords[idx].ny = Double(norm.y)
            node.run(SKAction.scale(to: 1.0, duration: 0.16))
            node.zPosition = 20

            if didMoveDraggedStone {
                sandField.stampStoneRing(
                    at: norm,
                    radiusNorm: CGFloat(stoneRecords[idx].radiusRatio),
                    ringCount: 3
                )
                refreshSandTexture(force: true)
                AmbientSoundEngine.shared.playStoneTap()
                HapticsManager.shared.playStonePlace()
                saveGarden()
            }
        }

        draggedStoneID = nil
        didMoveDraggedStone = false
        lastTouchPoint = nil
    }

    // MARK: - Rake Cursor

    private func showRakeCursor(at pt: CGPoint) {
        rakeCursor?.removeFromParent()
        let container = SKNode()
        let count = rakeStyle.rawValue
        let step: CGFloat = rakeStyle == .wide ? 12 : (rakeStyle == .rippleComb ? 6.5 : 8.5)
        let span = CGFloat(count - 1) * step

        let bar = SKShapeNode(rectOf: CGSize(width: span + 12, height: 6), cornerRadius: 3)
        bar.fillColor = UIColor(red: 0.72, green: 0.65, blue: 0.55, alpha: 0.85)
        bar.strokeColor = UIColor(red: 0.45, green: 0.40, blue: 0.33, alpha: 0.65)
        bar.lineWidth = 1.0
        container.addChild(bar)

        for i in 0..<count {
            let tx = -span * 0.5 + CGFloat(i) * step
            let tine = SKShapeNode(circleOfRadius: 2.0)
            tine.fillColor = UIColor(red: 0.96, green: 0.94, blue: 0.89, alpha: 0.95)
            tine.strokeColor = UIColor(red: 0.48, green: 0.42, blue: 0.34, alpha: 0.75)
            tine.lineWidth = 0.8
            tine.position = CGPoint(x: tx, y: 0)
            container.addChild(tine)
        }

        container.position = pt
        container.zPosition = 50
        container.alpha = 0
        addChild(container)
        container.run(SKAction.fadeIn(withDuration: 0.12))
        rakeCursor = container
    }

    private func updateRakeCursor(at pt: CGPoint, from prev: CGPoint) {
        guard let cursor = rakeCursor else { return }
        cursor.position = pt
        let angle = atan2(pt.y - prev.y, pt.x - prev.x) - CGFloat.pi * 0.5
        cursor.zRotation = angle
    }

    private func hideRakeCursor() {
        guard let cursor = rakeCursor else { return }
        cursor.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.22), SKAction.removeFromParent()]))
        rakeCursor = nil
    }

    // MARK: - Stones

    private func findStone(at pt: CGPoint) -> UUID? {
        for record in stoneRecords.reversed() {
            guard let node = stoneNodes[record.id] else { continue }
            let hitRadius = max(24, CGFloat(record.radiusRatio) * size.width * 1.15)
            if hypot(pt.x - node.position.x, pt.y - node.position.y) <= hitRadius {
                return record.id
            }
        }
        return nil
    }

    private func placeStone(at pt: CGPoint) {
        guard stoneRecords.count < 28 else { return }
        let norm = normalizedPoint(pt)
        let variants = StoneVariant.allCases
        let record = StoneRecord(
            id: UUID(),
            nx: Double(norm.x),
            ny: Double(norm.y),
            radiusRatio: Double.random(in: placementSize.stoneRadiusRange),
            rotation: Double.random(in: -0.7...0.7),
            variant: variants.randomElement() ?? .riverSlate,
            aspectRatio: Double.random(in: 1.08...1.36)
        )
        stoneRecords.append(record)
        addStoneNode(for: record, animated: true)
        sandField.stampStoneRing(at: norm, radiusNorm: CGFloat(record.radiusRatio), ringCount: 3)
        refreshSandTexture(force: true)
        AmbientSoundEngine.shared.playStoneTap()
        HapticsManager.shared.playStonePlace()
        saveGarden()
    }

    private func removeStone(id: UUID) {
        guard let idx = stoneRecords.firstIndex(where: { $0.id == id }) else { return }
        stoneRecords.remove(at: idx)
        if let node = stoneNodes.removeValue(forKey: id) {
            node.run(SKAction.sequence([
                SKAction.group([
                    SKAction.scale(to: 0.2, duration: 0.18),
                    SKAction.fadeOut(withDuration: 0.18)
                ]),
                SKAction.removeFromParent()
            ]))
        }
        AmbientSoundEngine.shared.playChime(pitchIndex: 1)
        HapticsManager.shared.playMossPlace()
        saveGarden()
    }

    private func addStoneNode(for record: StoneRecord, animated: Bool) {
        let baseRadius = max(16, CGFloat(record.radiusRatio) * size.width)
        let rx = baseRadius * CGFloat(record.aspectRatio)
        let ry = baseRadius * 0.88

        let container = SKNode()
        container.position = scenePoint(fromNorm: record.nx, ny: record.ny)
        container.zPosition = 20

        let path = makeOrganicPebblePath(rx: rx, ry: ry, seed: record.id.hashValue)

        // Soft morning directional drop shadow (to bottom-right)
        let shadow = SKShapeNode(path: path)
        shadow.fillColor = UIColor(red: 0.34, green: 0.36, blue: 0.32, alpha: 0.22)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: baseRadius * 0.18, y: -baseRadius * 0.22)
        shadow.zRotation = CGFloat(record.rotation)
        container.addChild(shadow)

        // Main pebble body
        let body = SKShapeNode(path: path)
        let (fill, rim) = stoneColors(for: record.variant)
        body.fillColor = fill
        body.strokeColor = rim
        body.lineWidth = 1.2
        body.zRotation = CGFloat(record.rotation)
        container.addChild(body)

        // Sunlit top-left highlight crescent
        let highlight = SKShapeNode(ellipseOf: CGSize(width: rx * 0.72, height: ry * 0.44))
        highlight.fillColor = UIColor(white: 1.0, alpha: 0.18)
        highlight.strokeColor = .clear
        highlight.position = CGPoint(x: -rx * 0.18, y: ry * 0.22)
        highlight.zRotation = CGFloat(record.rotation) + 0.35
        container.addChild(highlight)

        // Moss patch on mossy granite pebbles
        if record.variant == .mossyGranite {
            let mossCap = SKShapeNode(ellipseOf: CGSize(width: rx * 0.65, height: ry * 0.48))
            mossCap.fillColor = UIColor(red: 0.45, green: 0.59, blue: 0.41, alpha: 0.72)
            mossCap.strokeColor = .clear
            mossCap.position = CGPoint(x: rx * 0.16, y: ry * 0.14)
            mossCap.zRotation = CGFloat(record.rotation) - 0.2
            container.addChild(mossCap)
        }

        // Subtle natural mineral speckles for organic tactile charm
        var seed = UInt64(abs(record.id.hashValue)) &+ 0xA5A5
        for _ in 0..<7 {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let fx = (CGFloat((seed >> 33) & 0xFF) / 255.0 - 0.5) * rx * 1.15
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let fy = (CGFloat((seed >> 33) & 0xFF) / 255.0 - 0.5) * ry * 1.05
            let speck = SKShapeNode(circleOfRadius: CGFloat.random(in: 1.0...1.8))
            speck.fillColor = UIColor(white: (seed & 1) == 0 ? 0.18 : 0.96, alpha: 0.16)
            speck.strokeColor = .clear
            speck.position = CGPoint(x: fx, y: fy)
            container.addChild(speck)
        }

        stoneLayer.addChild(container)
        stoneNodes[record.id] = container

        if animated {
            container.setScale(1.18)
            container.alpha = 0.0
            let appear = SKAction.group([
                SKAction.fadeIn(withDuration: 0.16),
                SKAction.scale(to: 1.0, duration: 0.24)
            ])
            appear.timingMode = .easeOut
            container.run(appear)
        }
    }

    private func makeOrganicPebblePath(rx: CGFloat, ry: CGFloat, seed: Int) -> CGPath {
        let path = CGMutablePath()
        let steps = 16
        let s = CGFloat(abs(seed % 1000)) * 0.013
        var pts: [CGPoint] = []
        for i in 0..<steps {
            let angle = (CGFloat(i) / CGFloat(steps)) * CGFloat.pi * 2.0
            let wobble = 1.0 + sin(angle * 2.0 + s) * 0.07 + cos(angle * 3.0 - s * 1.4) * 0.05
            pts.append(CGPoint(x: cos(angle) * rx * wobble, y: sin(angle) * ry * wobble))
        }
        path.move(to: CGPoint(x: (pts[steps - 1].x + pts[0].x) * 0.5, y: (pts[steps - 1].y + pts[0].y) * 0.5))
        for i in 0..<steps {
            let next = pts[(i + 1) % steps]
            let mid = CGPoint(x: (pts[i].x + next.x) * 0.5, y: (pts[i].y + next.y) * 0.5)
            path.addQuadCurve(to: mid, control: pts[i])
        }
        path.closeSubpath()
        return path
    }

    private func stoneColors(for variant: StoneVariant) -> (fill: UIColor, rim: UIColor) {
        switch variant {
        case .riverSlate:
            return (
                UIColor(red: 0.48, green: 0.54, blue: 0.56, alpha: 1.0),
                UIColor(red: 0.36, green: 0.42, blue: 0.44, alpha: 0.45)
            )
        case .warmLimestone:
            return (
                UIColor(red: 0.72, green: 0.69, blue: 0.63, alpha: 1.0),
                UIColor(red: 0.55, green: 0.52, blue: 0.46, alpha: 0.45)
            )
        case .mossyGranite:
            return (
                UIColor(red: 0.56, green: 0.58, blue: 0.55, alpha: 1.0),
                UIColor(red: 0.41, green: 0.44, blue: 0.40, alpha: 0.45)
            )
        case .creamQuartz:
            return (
                UIColor(red: 0.85, green: 0.83, blue: 0.78, alpha: 1.0),
                UIColor(red: 0.68, green: 0.65, blue: 0.59, alpha: 0.45)
            )
        }
    }

    // MARK: - Moss & Morning Blossoms

    private func placeMoss(at pt: CGPoint) {
        guard mossRecords.count < 85 else { return }
        let norm = normalizedPoint(pt)
        let record = MossRecord(
            id: UUID(),
            nx: Double(norm.x),
            ny: Double(norm.y),
            scale: Double.random(in: placementSize.mossScaleRange),
            rotation: Double.random(in: 0...(Double.pi * 2)),
            hasBlossom: Double.random(in: 0...1) < 0.42,
            colorSeed: Int.random(in: 0...3)
        )
        mossRecords.append(record)
        addMossNode(for: record, animated: true)
        AmbientSoundEngine.shared.playMossKalimba(seed: record.colorSeed + mossRecords.count)
        HapticsManager.shared.playMossPlace()
        saveGarden()
    }

    private func addMossNode(for record: MossRecord, animated: Bool) {
        let container = SKNode()
        container.position = scenePoint(fromNorm: record.nx, ny: record.ny)
        container.zPosition = 15

        let baseColors: [UIColor] = [
            UIColor(red: 0.43, green: 0.56, blue: 0.39, alpha: 0.94),
            UIColor(red: 0.52, green: 0.65, blue: 0.47, alpha: 0.94),
            UIColor(red: 0.36, green: 0.49, blue: 0.33, alpha: 0.94),
            UIColor(red: 0.60, green: 0.72, blue: 0.55, alpha: 0.94)
        ]

        let mainColor = baseColors[abs(record.colorSeed) % baseColors.count]
        let s = CGFloat(record.scale) * max(0.85, size.width / 390.0)

        // Soft shadow
        let shadow = SKShapeNode(circleOfRadius: 16 * s)
        shadow.fillColor = UIColor(red: 0.32, green: 0.38, blue: 0.30, alpha: 0.14)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 2.5 * s, y: -3.2 * s)
        container.addChild(shadow)

        // Multi-lobe mossy tuft
        let lobeOffsets: [CGPoint] = [
            CGPoint(x: -7 * s, y: 2 * s),
            CGPoint(x: 6 * s, y: 4 * s),
            CGPoint(x: 0, y: -5 * s),
            CGPoint(x: 2 * s, y: 7 * s),
            CGPoint(x: 0, y: 0)
        ]
        for (i, off) in lobeOffsets.enumerated() {
            let r = (i == 4 ? 10.5 : CGFloat(7.5 + Double(i % 2) * 2.0)) * s
            let lobe = SKShapeNode(circleOfRadius: r)
            lobe.fillColor = i % 2 == 0 ? mainColor : mainColor.withAlphaComponent(0.88)
            lobe.strokeColor = .clear
            lobe.position = off
            container.addChild(lobe)
        }

        // Optional delicate morning blossom
        if record.hasBlossom {
            let blossomColor = record.colorSeed % 2 == 0
                ? UIColor(red: 0.98, green: 0.96, blue: 0.92, alpha: 0.95) // cream daisy
                : UIColor(red: 0.74, green: 0.87, blue: 0.92, alpha: 0.95) // dewy sky-blue petal
            let flower = SKNode()
            flower.position = CGPoint(x: 3 * s, y: 4 * s)
            for p in 0..<5 {
                let angle = CGFloat(p) * (CGFloat.pi * 2.0 / 5.0)
                let petal = SKShapeNode(ellipseOf: CGSize(width: 4.5 * s, height: 7.2 * s))
                petal.fillColor = blossomColor
                petal.strokeColor = .clear
                petal.position = CGPoint(x: cos(angle) * 3.6 * s, y: sin(angle) * 3.6 * s)
                petal.zRotation = angle - CGFloat.pi * 0.5
                flower.addChild(petal)
            }
            let center = SKShapeNode(circleOfRadius: 2.2 * s)
            center.fillColor = UIColor(red: 0.89, green: 0.78, blue: 0.45, alpha: 0.95)
            center.strokeColor = .clear
            flower.addChild(center)
            container.addChild(flower)
        } else {
            // Tiny glistening morning dewdrop on bare moss tufts
            let dew = SKShapeNode(circleOfRadius: 2.4 * s)
            dew.fillColor = UIColor(red: 0.74, green: 0.88, blue: 0.94, alpha: 0.82)
            dew.strokeColor = UIColor.white.withAlphaComponent(0.75)
            dew.lineWidth = 0.6
            dew.position = CGPoint(x: -3.8 * s, y: 2.8 * s)
            container.addChild(dew)
            let shimmer = SKAction.sequence([
                SKAction.fadeAlpha(to: 0.45, duration: 2.2),
                SKAction.fadeAlpha(to: 0.95, duration: 2.2)
            ])
            dew.run(SKAction.repeatForever(shimmer))
        }

        container.zRotation = CGFloat(record.rotation)
        mossLayer.addChild(container)
        mossNodes[record.id] = container

        // Gentle morning breeze sway
        let swayAngle = CGFloat.random(in: 0.035...0.065)
        let swayDur = TimeInterval.random(in: 3.4...5.8)
        let sway = SKAction.sequence([
            SKAction.rotate(byAngle: swayAngle, duration: swayDur),
            SKAction.rotate(byAngle: -swayAngle * 2.0, duration: swayDur * 1.4),
            SKAction.rotate(byAngle: swayAngle, duration: swayDur * 0.8)
        ])
        container.run(SKAction.repeatForever(sway))

        if animated {
            container.setScale(0.15)
            container.alpha = 0
            let pop = SKAction.group([
                SKAction.fadeIn(withDuration: 0.2),
                SKAction.scale(to: 1.0, duration: 0.34)
            ])
            pop.timingMode = .easeOut
            container.run(pop)
        }
    }

    // MARK: - Dew Ripples

    private func spawnRipple(at pt: CGPoint) {
        let norm = normalizedPoint(pt)
        activeRipples.append(ActiveRipple(
            centerNorm: norm,
            elapsed: 0,
            duration: 1.65,
            maxRadiusNorm: 0.34,
            lastStampedStep: -1
        ))

        // Visual dewy sky-blue ring echoes
        for i in 0..<2 {
            let ring = SKShapeNode(circleOfRadius: 10)
            ring.position = pt
            ring.fillColor = .clear
            ring.strokeColor = UIColor(red: 0.52, green: 0.70, blue: 0.77, alpha: 0.52)
            ring.lineWidth = i == 0 ? 2.2 : 1.2
            rippleLayer.addChild(ring)

            let delay = SKAction.wait(forDuration: TimeInterval(i) * 0.22)
            let expand = SKAction.scale(to: CGFloat(10.5 + Double(i) * 3.0), duration: 1.45)
            expand.timingMode = .easeOut
            let fade = SKAction.fadeOut(withDuration: 1.45)
            ring.run(SKAction.sequence([delay, SKAction.group([expand, fade]), SKAction.removeFromParent()]))
        }

        AmbientSoundEngine.shared.playRippleChime()
        HapticsManager.shared.playRipple()
    }

    private func layoutExistingNodes() {
        for stone in stoneRecords {
            stoneNodes[stone.id]?.position = scenePoint(fromNorm: stone.nx, ny: stone.ny)
        }
        for moss in mossRecords {
            mossNodes[moss.id]?.position = scenePoint(fromNorm: moss.nx, ny: moss.ny)
        }
    }

    // MARK: - Frame Loop

    override func update(_ currentTime: TimeInterval) {
        // Advance ripples into the sand heightfield
        if !activeRipples.isEmpty {
            let dt = 1.0 / 60.0
            var kept: [ActiveRipple] = []
            for var ripple in activeRipples {
                ripple.elapsed += dt
                let progress = min(1.0, ripple.elapsed / ripple.duration)
                let step = Int(progress * 10.0)
                if step != ripple.lastStampedStep {
                    ripple.lastStampedStep = step
                    let rad = ripple.maxRadiusNorm * CGFloat(progress)
                    let amp = Float((1.0 - progress) * 0.52)
                    sandField.stampRippleWave(at: ripple.centerNorm, radiusNorm: rad, amplitude: amp)
                }
                if ripple.elapsed < ripple.duration {
                    kept.append(ripple)
                }
            }
            activeRipples = kept
        }

        // Refresh sand texture at smooth cadence when dirty
        if sandField.hasPendingChanges() && (currentTime - lastTextureRefresh) >= (1.0 / 45.0) {
            refreshSandTexture(force: false)
            lastTextureRefresh = currentTime
        }
    }

    private func refreshSandTexture(force: Bool) {
        guard force || sandField.hasPendingChanges() else { return }
        sandSprite.texture = sandField.updatedTexture()
    }
}
