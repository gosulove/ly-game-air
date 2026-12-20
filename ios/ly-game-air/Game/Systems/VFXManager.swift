import SpriteKit

final class VFXManager {
    enum ExplosionStyle {
        /// Light aircraft (Swift Drone, Stealth Dart): flash -> fireball -> sparks -> smoke ring -> dissipate
        case light
        /// Medium aircraft (Red Interceptor, Tactical Helicopter, Heavy Gunship): intense flash -> plume -> hull chunks -> rolling embers
        case medium
        /// Heavy Bomber & Boss Titan: chain reaction -> shockwave ring -> engulfing blaze -> tumbling armor & embers
        case heavy
        /// Ground buildings & coastal defense turrets: upward detonation pillar -> dome shockwave -> concrete rubble -> mushroom plume -> burning smoke
        case ground
    }

    private weak var scene: SKScene?
    private let lightFrames: [SKTexture]
    private let mediumFrames: [SKTexture]
    private let heavyFrames: [SKTexture]
    private let groundFrames: [SKTexture]
    private let shockwaveTexture: SKTexture
    private let ultraImpactTexture: SKTexture

    init(scene: SKScene) {
        self.scene = scene

        func loadSequence(_ prefix: String, count: Int) -> [SKTexture] {
            (1...count).map { idx in
                let t = SKTexture(imageNamed: "\(prefix)_\(idx)")
                t.filteringMode = .linear
                return t
            }
        }

        self.lightFrames = loadSequence("fx_exp_light", count: 5)
        self.mediumFrames = loadSequence("fx_exp_medium", count: 5)
        self.heavyFrames = loadSequence("fx_exp_heavy", count: 6)
        self.groundFrames = loadSequence("fx_exp_ground", count: 5)

        self.shockwaveTexture = SKTexture(imageNamed: "fx_bomb_shockwave")
        self.shockwaveTexture.filteringMode = .linear

        self.ultraImpactTexture = SKTexture(imageNamed: "fx_ultra_impact")
        self.ultraImpactTexture.filteringMode = .linear
    }

    func spawnExplosion(at position: CGPoint, style: ExplosionStyle = .medium, scale: CGFloat = 1.0) {
        guard let scene else { return }

        let frames: [SKTexture]
        let baseDimension: CGFloat
        let timePerFrame: TimeInterval
        let allowRandomRotation: Bool
        let endScale: CGFloat

        switch style {
        case .light:
            frames = lightFrames
            baseDimension = 76
            timePerFrame = 0.068
            allowRandomRotation = true
            endScale = 1.18
        case .medium:
            frames = mediumFrames
            baseDimension = 98
            timePerFrame = 0.075
            allowRandomRotation = true
            endScale = 1.22
        case .heavy:
            frames = heavyFrames
            baseDimension = 144
            timePerFrame = 0.088
            allowRandomRotation = false
            endScale = 1.26
        case .ground:
            frames = groundFrames
            baseDimension = 108
            timePerFrame = 0.082
            allowRandomRotation = false
            endScale = 1.16
        }

        guard let firstFrame = frames.first else { return }
        let node = SKSpriteNode(texture: firstFrame)
        node.position = position
        node.size = CGSize(width: baseDimension * scale, height: baseDimension * scale)
        node.zRotation = allowRandomRotation ? CGFloat.random(in: 0...(2 * .pi)) : 0
        node.zPosition = ZLayer.vfx
        scene.addChild(node)

        let totalDuration = timePerFrame * Double(frames.count)
        let anim = SKAction.animate(with: frames, timePerFrame: timePerFrame, resize: false, restore: false)
        let grow = SKAction.scale(to: endScale, duration: totalDuration)
        let fade = SKAction.sequence([
            SKAction.wait(forDuration: totalDuration * 0.72),
            SKAction.fadeOut(withDuration: totalDuration * 0.28)
        ])
        node.run(SKAction.sequence([
            SKAction.group([anim, grow, fade]),
            SKAction.removeFromParent()
        ]))
    }

    /// Vivid electric blue discharge burst paired with HD ground explosion for Power Station destruction.
    func spawnElectricExplosion(at position: CGPoint) {
        guard let scene else { return }
        spawnExplosion(at: position, style: .ground, scale: 1.15)

        let ring = SKShapeNode(circleOfRadius: 16)
        ring.fillColor = UIColor(red: 0.30, green: 0.84, blue: 1.0, alpha: 0.55)
        ring.strokeColor = UIColor(red: 0.72, green: 0.96, blue: 1.0, alpha: 1.0)
        ring.lineWidth = 3.0
        ring.glowWidth = 8.0
        ring.position = position
        ring.zPosition = ZLayer.vfx + 1
        scene.addChild(ring)
        ring.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 4.5, duration: 0.34),
                SKAction.fadeOut(withDuration: 0.34)
            ]),
            SKAction.removeFromParent()
        ]))

        for i in 0..<7 {
            let baseAngle = (2.0 * .pi / 7.0) * CGFloat(i) + CGFloat.random(in: -0.25...0.25)
            let path = CGMutablePath()
            path.move(to: .zero)
            for seg in 1...4 {
                let dist = CGFloat(seg) * CGFloat.random(in: 14...21)
                let jitter = baseAngle + CGFloat.random(in: -0.35...0.35)
                path.addLine(to: CGPoint(x: cos(jitter) * dist, y: sin(jitter) * dist))
            }
            let bolt = SKShapeNode(path: path)
            bolt.strokeColor = (i % 2 == 0)
                ? UIColor(red: 0.45, green: 0.92, blue: 1.0, alpha: 1.0)
                : UIColor(red: 0.85, green: 0.98, blue: 1.0, alpha: 1.0)
            bolt.lineWidth = 2.6
            bolt.glowWidth = 5.0
            bolt.position = position
            bolt.zPosition = ZLayer.vfx + 2
            scene.addChild(bolt)

            bolt.run(SKAction.sequence([
                SKAction.wait(forDuration: Double(i) * 0.025),
                SKAction.fadeAlpha(to: 0.25, duration: 0.06),
                SKAction.fadeAlpha(to: 1.0, duration: 0.05),
                SKAction.fadeOut(withDuration: 0.22),
                SKAction.removeFromParent()
            ]))
        }

        for _ in 0..<14 {
            let spark = SKShapeNode(circleOfRadius: CGFloat.random(in: 2.2...4.0))
            spark.fillColor = UIColor(red: 0.60, green: 0.95, blue: 1.0, alpha: 1.0)
            spark.strokeColor = .white
            spark.lineWidth = 0.8
            spark.position = position
            spark.zPosition = ZLayer.vfx + 2
            scene.addChild(spark)
            let ang = CGFloat.random(in: 0...(2 * .pi))
            let rad = CGFloat.random(in: 38...88)
            spark.run(SKAction.sequence([
                SKAction.group([
                    SKAction.moveBy(x: cos(ang) * rad, y: sin(ang) * rad, duration: 0.40),
                    SKAction.fadeOut(withDuration: 0.40)
                ]),
                SKAction.removeFromParent()
            ]))
        }
    }

    /// Dramatic multi-blast ground chain detonation for Munitions Depot and Fuel Storage Tanks.
    func spawnChainDetonation(at position: CGPoint, worldNode: SKNode) {
        guard let scene else { return }

        let wave = SKSpriteNode(texture: shockwaveTexture)
        wave.position = position
        wave.size = CGSize(width: 36, height: 36)
        wave.zPosition = ZLayer.vfx + 1
        wave.blendMode = .add
        scene.addChild(wave)
        wave.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 5.5, duration: 0.42),
                SKAction.fadeOut(withDuration: 0.42)
            ]),
            SKAction.removeFromParent()
        ]))

        for i in 0..<5 {
            let delay = Double(i) * 0.085
            let offset = (i == 0) ? CGPoint.zero : CGPoint(x: CGFloat.random(in: -34...34), y: CGFloat.random(in: -26...26))
            let scale: CGFloat = (i == 0) ? 1.35 : CGFloat.random(in: 0.85...1.15)
            scene.run(SKAction.sequence([
                SKAction.wait(forDuration: delay),
                SKAction.run { [weak self, weak worldNode] in
                    guard let self else { return }
                    self.spawnExplosion(at: CGPoint(x: position.x + offset.x, y: position.y + offset.y), style: .ground, scale: scale)
                    if let worldNode {
                        self.shakeCamera(worldNode: worldNode, intensity: 7.0, duration: 0.16)
                    }
                    ArcadeAudioEngine.shared.play(i == 0 ? .explosionLarge : .explosionSmall)
                }
            ]))
        }
    }

    func spawnHitSpark(at position: CGPoint) {
        guard let scene else { return }
        let spark = SKShapeNode(circleOfRadius: 5.0)
        spark.fillColor = UIColor(red: 1.0, green: 0.90, blue: 0.45, alpha: 0.95)
        spark.strokeColor = .white
        spark.lineWidth = 1.0
        spark.position = position
        spark.zPosition = ZLayer.vfx
        scene.addChild(spark)

        spark.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 2.1, duration: 0.10),
                SKAction.fadeOut(withDuration: 0.10)
            ]),
            SKAction.removeFromParent()
        ]))
    }

    func spawnBulletCancelSpark(at position: CGPoint) {
        guard let scene else { return }
        let ring = SKShapeNode(circleOfRadius: 6.0)
        ring.fillColor = UIColor(red: 1.0, green: 0.88, blue: 0.40, alpha: 0.65)
        ring.strokeColor = .white
        ring.lineWidth = 1.5
        ring.position = position
        ring.zPosition = ZLayer.vfx
        scene.addChild(ring)

        ring.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 2.4, duration: 0.18),
                SKAction.fadeOut(withDuration: 0.18)
            ]),
            SKAction.removeFromParent()
        ]))
    }

    func spawnMissileTrail(at position: CGPoint, isEnemySAM: Bool = false) {
        guard let scene else { return }

        let smokeRadius: CGFloat = isEnemySAM ? 4.2 : 5.2
        let smoke = SKShapeNode(circleOfRadius: smokeRadius)
        smoke.fillColor = UIColor(white: 0.96, alpha: isEnemySAM ? 0.72 : 0.84)
        smoke.strokeColor = UIColor(white: 1.0, alpha: 0.35)
        smoke.lineWidth = 1.0
        smoke.position = CGPoint(
            x: position.x + CGFloat.random(in: -1.8...1.8),
            y: position.y + CGFloat.random(in: -1.8...1.8)
        )
        smoke.zPosition = ZLayer.projectile - 2
        scene.addChild(smoke)

        let smokeLife: TimeInterval = isEnemySAM ? 0.38 : 0.44
        smoke.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 2.6, duration: smokeLife),
                SKAction.fadeOut(withDuration: smokeLife)
            ]),
            SKAction.removeFromParent()
        ]))

        let flame = SKShapeNode(circleOfRadius: isEnemySAM ? 3.2 : 4.2)
        flame.fillColor = isEnemySAM
            ? UIColor(red: 1.0, green: 0.42, blue: 0.12, alpha: 0.95)
            : UIColor(red: 1.0, green: 0.78, blue: 0.22, alpha: 0.95)
        flame.strokeColor = UIColor(red: 1.0, green: 0.96, blue: 0.75, alpha: 0.9)
        flame.lineWidth = 1.0
        flame.position = position
        flame.zPosition = ZLayer.projectile - 1
        scene.addChild(flame)

        flame.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 0.35, duration: 0.13),
                SKAction.fadeOut(withDuration: 0.13)
            ]),
            SKAction.removeFromParent()
        ]))
    }

    func spawnDamageSmoke(at position: CGPoint) {
        guard let scene else { return }
        let puff = SKShapeNode(circleOfRadius: CGFloat.random(in: 5...9))
        puff.fillColor = UIColor(white: 0.18, alpha: 0.65)
        puff.strokeColor = UIColor(red: 1.0, green: 0.45, blue: 0.10, alpha: 0.40)
        puff.lineWidth = 1.0
        puff.position = position
        puff.zPosition = ZLayer.vfx - 2
        scene.addChild(puff)

        let drift = SKAction.moveBy(x: CGFloat.random(in: -14...14), y: CGFloat.random(in: 20...38), duration: 0.55)
        puff.run(SKAction.sequence([
            SKAction.group([
                drift,
                SKAction.scale(to: 2.2, duration: 0.55),
                SKAction.fadeOut(withDuration: 0.55)
            ]),
            SKAction.removeFromParent()
        ]))
    }

    func spawnBombShockwave(at origin: CGPoint, duration: TimeInterval) {
        guard let scene else { return }

        let wave = SKSpriteNode(texture: shockwaveTexture)
        wave.position = origin
        wave.size = CGSize(width: 60, height: 60)
        wave.zPosition = ZLayer.vfx + 2
        wave.blendMode = .add
        scene.addChild(wave)

        let maxDim = max(scene.size.width, scene.size.height) * 2.5
        let scaleTarget = maxDim / 60.0
        wave.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: scaleTarget, duration: duration),
                SKAction.sequence([
                    SKAction.wait(forDuration: duration * 0.45),
                    SKAction.fadeOut(withDuration: duration * 0.55)
                ])
            ]),
            SKAction.removeFromParent()
        ]))

        let flash = SKSpriteNode(color: UIColor(red: 1.0, green: 0.96, blue: 0.85, alpha: 0.72), size: scene.size)
        flash.position = CGPoint(x: scene.size.width * 0.5, y: scene.size.height * 0.5)
        flash.zPosition = ZLayer.vfx + 3
        scene.addChild(flash)

        flash.run(SKAction.sequence([
            SKAction.fadeOut(withDuration: 0.35),
            SKAction.removeFromParent()
        ]))
    }

    func spawnFloatingText(_ text: String, at position: CGPoint, color: UIColor = UIColor(red: 1.0, green: 0.90, blue: 0.32, alpha: 1.0), fontSize: CGFloat = 14) {
        guard let scene else { return }
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = text
        label.fontSize = fontSize
        label.fontColor = color
        label.position = position
        label.zPosition = ZLayer.popup

        let shadow = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        shadow.text = text
        shadow.fontSize = fontSize
        shadow.fontColor = UIColor.black.withAlphaComponent(0.85)
        shadow.position = CGPoint(x: 1.5, y: -1.5)
        shadow.zPosition = -1
        label.addChild(shadow)

        scene.addChild(label)

        label.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: 36, duration: 0.75),
                SKAction.sequence([
                    SKAction.wait(forDuration: 0.38),
                    SKAction.fadeOut(withDuration: 0.37)
                ])
            ]),
            SKAction.removeFromParent()
        ]))
    }

    func spawnUltraImpact(at position: CGPoint, scale: CGFloat = 1.0) {
        guard let scene else { return }
        let node = SKSpriteNode(texture: ultraImpactTexture)
        node.position = position
        let dim: CGFloat = 96.0 * scale
        node.size = CGSize(width: dim, height: dim)
        node.zPosition = ZLayer.vfx + 3
        node.blendMode = .add
        node.zRotation = CGFloat.random(in: 0...(2 * .pi))
        node.setScale(0.45)
        scene.addChild(node)

        node.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 1.28, duration: 0.22),
                SKAction.rotate(byAngle: CGFloat.random(in: -0.7...0.7), duration: 0.22),
                SKAction.sequence([
                    SKAction.wait(forDuration: 0.08),
                    SKAction.fadeOut(withDuration: 0.14)
                ])
            ]),
            SKAction.removeFromParent()
        ]))
    }

    func shakeCamera(worldNode: SKNode, intensity: CGFloat = 8.0, duration: TimeInterval = 0.28) {
        worldNode.removeAction(forKey: "screen_shake")
        let steps = max(4, Int(duration / 0.035))
        var actions: [SKAction] = []
        for i in 0..<steps {
            let decay = 1.0 - (CGFloat(i) / CGFloat(steps))
            let dx = CGFloat.random(in: -intensity...intensity) * decay
            let dy = CGFloat.random(in: -intensity...intensity) * decay
            actions.append(SKAction.move(to: CGPoint(x: dx, y: dy), duration: 0.035))
        }
        actions.append(SKAction.move(to: .zero, duration: 0.03))
        worldNode.run(SKAction.sequence(actions), withKey: "screen_shake")
    }
}

/// Real-time player-tracking ULTRA CANNON screen-spanning incandescent beam node.
/// Combines `fx_ultra_muzzle` (nose ignition halo), vertically seamless scrolling
/// `fx_ultra_beam_core` (lightning & incandescent plasma column), and soft white-gold bloom.
final class UltraCannonBeamNode: SKNode {
    private let beamWidth: CGFloat
    private let segmentHeight: CGFloat
    private let beamSegments: [SKSpriteNode]
    private let muzzleNode: SKSpriteNode
    private let coreGlowNode: SKSpriteNode
    private var scrollOffset: CGFloat = 0
    private var pulseTime: TimeInterval = 0

    init(beamWidth: CGFloat, sceneHeight: CGFloat) {
        self.beamWidth = beamWidth
        let beamHeight = sceneHeight + 200.0
        self.segmentHeight = max(220.0, beamWidth * 2.0)

        let beamTexture = SKTexture(imageNamed: "fx_ultra_beam_core")
        beamTexture.filteringMode = .linear

        let muzzleTexture = SKTexture(imageNamed: "fx_ultra_muzzle")
        muzzleTexture.filteringMode = .linear

        let segmentCount = Int(ceil(beamHeight / segmentHeight)) + 2
        var segments: [SKSpriteNode] = []
        for _ in 0..<segmentCount {
            let seg = SKSpriteNode(texture: beamTexture, size: CGSize(width: beamWidth * 1.48, height: segmentHeight))
            seg.anchorPoint = CGPoint(x: 0.5, y: 0.0)
            seg.blendMode = .add
            segments.append(seg)
        }
        self.beamSegments = segments

        self.coreGlowNode = SKSpriteNode(
            color: UIColor(red: 1.0, green: 0.96, blue: 0.78, alpha: 0.55),
            size: CGSize(width: beamWidth * 0.44, height: beamHeight)
        )
        self.coreGlowNode.anchorPoint = CGPoint(x: 0.5, y: 0.0)
        self.coreGlowNode.blendMode = .add
        self.coreGlowNode.zPosition = 1

        self.muzzleNode = SKSpriteNode(
            texture: muzzleTexture,
            size: CGSize(width: beamWidth * 1.95, height: beamWidth * 1.95)
        )
        self.muzzleNode.position = CGPoint(x: 0, y: 12)
        self.muzzleNode.blendMode = .add
        self.muzzleNode.zPosition = 4

        super.init()

        self.name = "ultra_cannon_beam"
        self.zPosition = ZLayer.projectile + 4

        // Crop beam strictly from aircraft nose (y = 0) upward off top of screen
        let cropNode = SKCropNode()
        let maskNode = SKSpriteNode(color: .white, size: CGSize(width: beamWidth * 2.4, height: beamHeight))
        maskNode.anchorPoint = CGPoint(x: 0.5, y: 0.0)
        maskNode.position = .zero
        cropNode.maskNode = maskNode
        cropNode.zPosition = 2

        cropNode.addChild(coreGlowNode)
        for (idx, seg) in beamSegments.enumerated() {
            seg.position = CGPoint(x: 0, y: CGFloat(idx - 1) * segmentHeight)
            seg.zPosition = 2
            cropNode.addChild(seg)
        }

        addChild(cropNode)
        addChild(muzzleNode)

        // Snappy horizontal beam ignition expand
        self.xScale = 0.12
        self.alpha = 0.0
        self.run(SKAction.group([
            SKAction.scaleX(to: 1.0, duration: 0.12),
            SKAction.fadeIn(withDuration: 0.09)
        ]))
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(dt: TimeInterval, scrollSpeed: CGFloat) {
        pulseTime += dt
        scrollOffset += scrollSpeed * CGFloat(dt)
        if scrollOffset >= segmentHeight {
            scrollOffset.formTruncatingRemainder(dividingBy: segmentHeight)
        }

        for (idx, seg) in beamSegments.enumerated() {
            seg.position.y = CGFloat(idx - 1) * segmentHeight + scrollOffset
        }

        // High-energy visual flicker on beam width & nose muzzle flash
        let flicker = 1.0 + 0.08 * sin(CGFloat(pulseTime) * 48.0)
        coreGlowNode.xScale = flicker
        muzzleNode.setScale(0.95 + 0.14 * abs(sin(CGFloat(pulseTime) * 32.0)))
        muzzleNode.zRotation = 0.08 * sin(CGFloat(pulseTime) * 26.0)
    }

    func shutdownAndRemove() {
        removeAllActions()
        run(SKAction.sequence([
            SKAction.group([
                SKAction.scaleX(to: 0.05, duration: 0.16),
                SKAction.fadeOut(withDuration: 0.16)
            ]),
            SKAction.removeFromParent()
        ]))
    }
}
