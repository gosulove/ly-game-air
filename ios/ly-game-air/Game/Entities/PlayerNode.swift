import SpriteKit

final class PlayerNode: SKSpriteNode {
    private let config: GameConfig.PlayerConfig
    let aircraft: AircraftCatalog.AircraftDefinition
    private let shadowNode: SKSpriteNode
    private let shieldRing: SKShapeNode

    private(set) var isInvulnerable: Bool = false
    private var invulnerabilityTimer: TimeInterval = 0
    private var blinkAccumulator: TimeInterval = 0

    /// Vertical offset from aircraft center to forward nose cannon emitter (for Ultra Cannon beam anchor).
    var noseOffsetY: CGFloat {
        size.height * 0.45
    }

    init(config: GameConfig.PlayerConfig, aircraft: AircraftCatalog.AircraftDefinition) {
        self.config = config
        self.aircraft = aircraft
        let texture = SKTexture(imageNamed: aircraft.sprite)
        texture.filteringMode = .linear
        let spriteSize = CGSize(width: aircraft.width, height: aircraft.height)

        self.shadowNode = SKSpriteNode(
            texture: texture,
            color: .black,
            size: CGSize(width: aircraft.width * 0.88, height: aircraft.height * 0.88)
        )
        self.shadowNode.colorBlendFactor = 1.0
        self.shadowNode.alpha = 0.28
        self.shadowNode.position = CGPoint(x: 12, y: -16)
        self.shadowNode.zPosition = -1

        let ringRadius = max(aircraft.width, aircraft.height) * 0.62
        self.shieldRing = SKShapeNode(circleOfRadius: ringRadius)
        self.shieldRing.strokeColor = UIColor(red: 0.35, green: 0.90, blue: 1.0, alpha: 0.95)
        self.shieldRing.fillColor = UIColor(red: 0.25, green: 0.78, blue: 1.0, alpha: 0.16)
        self.shieldRing.lineWidth = 2.5
        self.shieldRing.glowWidth = 4.0
        self.shieldRing.isHidden = true
        self.shieldRing.zPosition = 2

        super.init(texture: texture, color: .clear, size: spriteSize)

        self.name = "player"
        self.zPosition = ZLayer.player
        addChild(shadowNode)
        addChild(shieldRing)

        // Cockpit core 6x6 hitbox for razor-sharp arcade bullet dodging
        let hitboxSize = CGSize(width: config.hitboxWidth, height: config.hitboxHeight)
        let hitboxCenter = CGPoint(x: 0, y: config.hitboxOffsetY)
        let body = SKPhysicsBody(rectangleOf: hitboxSize, center: hitboxCenter)
        body.isDynamic = true
        body.affectedByGravity = false
        body.allowsRotation = false
        body.categoryBitMask = PhysicsCategory.player
        body.collisionBitMask = PhysicsCategory.none
        body.contactTestBitMask = PhysicsCategory.enemy
            | PhysicsCategory.enemyBullet
            | PhysicsCategory.boss
            | PhysicsCategory.bossLaser
        self.physicsBody = body
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func activateInvulnerability(duration: TimeInterval, showShield: Bool) {
        isInvulnerable = true
        invulnerabilityTimer = max(invulnerabilityTimer, duration)
        shieldRing.isHidden = !showShield
        if showShield {
            shieldRing.removeAllActions()
            let pulse = SKAction.sequence([
                SKAction.scale(to: 1.08, duration: 0.2),
                SKAction.scale(to: 0.96, duration: 0.2)
            ])
            shieldRing.run(SKAction.repeatForever(pulse))
        }
    }

    func update(dt: TimeInterval, targetPosition: CGPoint, bounds: CGRect) {
        let clampedX = max(bounds.minX, min(bounds.maxX, targetPosition.x))
        let clampedY = max(bounds.minY, min(bounds.maxY, targetPosition.y))

        let factor = CGFloat(1.0 - exp(-aircraft.moveSmoothing * dt))
        let dx = (clampedX - position.x) * factor
        let dy = (clampedY - position.y) * factor
        position = CGPoint(x: position.x + dx, y: position.y + dy)

        // Subtle banking roll proportional to lateral velocity
        let maxBank = CGFloat(config.bankMaxAngleDegrees * .pi / 180.0)
        let lateralSpeed = dt > 0.0001 ? dx / CGFloat(dt) : 0
        let targetRoll = max(-maxBank, min(maxBank, -lateralSpeed / 480.0 * maxBank))
        zRotation += (targetRoll - zRotation) * min(1.0, CGFloat(dt * 14.0))

        // Invulnerability timer & blink feedback
        if isInvulnerable {
            invulnerabilityTimer -= dt
            if shieldRing.isHidden {
                blinkAccumulator += dt
                if blinkAccumulator >= 0.075 {
                    blinkAccumulator = 0
                    alpha = (alpha > 0.6) ? 0.30 : 1.0
                }
            } else {
                alpha = 1.0
            }

            if invulnerabilityTimer <= 0 {
                isInvulnerable = false
                invulnerabilityTimer = 0
                alpha = 1.0
                shieldRing.isHidden = true
                shieldRing.removeAllActions()
            }
        }
    }

    func flashHit() {
        removeAction(forKey: "hit_flash")
        let flash = SKAction.sequence([
            SKAction.colorize(with: .red, colorBlendFactor: 0.85, duration: 0.05),
            SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.09)
        ])
        run(flash, withKey: "hit_flash")
    }
}
