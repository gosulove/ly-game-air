import SpriteKit

final class VFXManager {
    private weak var scene: SKScene?
    private let explosionTextures: [SKTexture]
    private let shockwaveTexture: SKTexture

    init(scene: SKScene) {
        self.scene = scene
        self.explosionTextures = ["fx_explosion_1", "fx_explosion_2", "fx_explosion_3"].map {
            let t = SKTexture(imageNamed: $0)
            t.filteringMode = .linear
            return t
        }
        self.shockwaveTexture = SKTexture(imageNamed: "fx_bomb_shockwave")
        self.shockwaveTexture.filteringMode = .linear
    }

    func spawnExplosion(at position: CGPoint, scale: CGFloat = 1.0) {
        guard let scene else { return }
        let node = SKSpriteNode(texture: explosionTextures[0])
        node.position = position
        node.size = CGSize(width: 68 * scale, height: 68 * scale)
        node.zRotation = CGFloat.random(in: 0...(2 * .pi))
        node.zPosition = ZLayer.vfx
        scene.addChild(node)

        let anim = SKAction.animate(with: explosionTextures, timePerFrame: 0.085, resize: false, restore: false)
        let grow = SKAction.scale(to: 1.25, duration: 0.26)
        let fade = SKAction.sequence([
            SKAction.wait(forDuration: 0.16),
            SKAction.fadeOut(withDuration: 0.12)
        ])
        node.run(SKAction.sequence([
            SKAction.group([anim, grow, fade]),
            SKAction.removeFromParent()
        ]))
    }

    /// Vivid electric blue discharge burst for Power Station destruction.
    func spawnElectricExplosion(at position: CGPoint) {
        guard let scene else { return }
        spawnExplosion(at: position, scale: 1.45)

        // Bright cyan-blue plasma flash ring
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

        // 7 jagged radiating electric lightning bolts
        for i in 0..<7 {
            let baseAngle = (2.0 * .pi / 7.0) * CGFloat(i) + CGFloat.random(in: -0.25...0.25)
            let path = CGMutablePath()
            path.move(to: .zero)
            var dist: CGFloat = 0
            for seg in 1...4 {
                dist = CGFloat(seg) * CGFloat.random(in: 14...21)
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

        // Flying blue electric spark motes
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

    /// Dramatic multi-blast chain detonation for Munitions Depot and Fuel Storage Tanks.
    func spawnChainDetonation(at position: CGPoint, worldNode: SKNode) {
        guard let scene else { return }

        // Local expanding blast wave ring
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

        // 5 staggered overlapping explosions
        for i in 0..<5 {
            let delay = Double(i) * 0.08
            let offset = (i == 0) ? CGPoint.zero : CGPoint(x: CGFloat.random(in: -34...34), y: CGFloat.random(in: -28...28))
            let scale: CGFloat = (i == 0) ? 1.85 : CGFloat.random(in: 1.05...1.55)
            scene.run(SKAction.sequence([
                SKAction.wait(forDuration: delay),
                SKAction.run { [weak self, weak worldNode] in
                    guard let self else { return }
                    self.spawnExplosion(at: CGPoint(x: position.x + offset.x, y: position.y + offset.y), scale: scale)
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

    /// Prominent billowing white smoke trail + vivid golden-orange exhaust flame glow for homing missiles.
    func spawnMissileTrail(at position: CGPoint, isEnemySAM: Bool = false) {
        guard let scene else { return }

        // 1. Billowing bright white smoke puff (clearly legible against deep blue ocean)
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

        // 2. Bright golden-orange nozzle fire spark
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
