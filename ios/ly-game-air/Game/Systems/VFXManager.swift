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

    func spawnMissileTrail(at position: CGPoint) {
        guard let scene else { return }
        let puff = SKShapeNode(circleOfRadius: 3.5)
        puff.fillColor = UIColor(red: 0.35, green: 0.90, blue: 1.0, alpha: 0.75)
        puff.strokeColor = .clear
        puff.position = position
        puff.zPosition = ZLayer.projectile - 1
        scene.addChild(puff)

        puff.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 2.0, duration: 0.22),
                SKAction.fadeOut(withDuration: 0.22)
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

        // Expanding golden-white shockwave ring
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

        // Brief screen flash overlay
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
