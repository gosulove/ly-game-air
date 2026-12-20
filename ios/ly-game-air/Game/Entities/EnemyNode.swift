import SpriteKit

final class EnemyNode: SKSpriteNode {
    let definition: EnemiesCatalog.EnemyDefinition
    let pattern: String
    let guaranteedDrop: PickupKind?

    private(set) var hp: Int
    private var elapsed: TimeInterval = 0
    private var fireCooldown: TimeInterval
    private let baseX: CGFloat
    private let hoverStopY: CGFloat
    private let sineAmplitude: CGFloat
    private let sineFrequency: CGFloat
    private var rotorBlurNode: SKShapeNode?

    var isDead: Bool { hp <= 0 }

    init(
        definition: EnemiesCatalog.EnemyDefinition,
        spawnPosition: CGPoint,
        pattern: String,
        guaranteedDrop: PickupKind?,
        sceneHeight: CGFloat
    ) {
        self.definition = definition
        self.pattern = pattern
        self.guaranteedDrop = guaranteedDrop
        self.hp = definition.maxHP
        self.baseX = spawnPosition.x
        self.hoverStopY = sceneHeight * CGFloat.random(in: 0.62...0.76)
        self.sineAmplitude = CGFloat.random(in: 36...58)
        self.sineFrequency = CGFloat.random(in: 2.0...2.8)
        self.fireCooldown = TimeInterval.random(in: 0.40...min(1.0, definition.fireInterval))

        let texture = SKTexture(imageNamed: definition.sprite)
        texture.filteringMode = .linear
        let size = CGSize(width: definition.width, height: definition.height)

        super.init(texture: texture, color: .clear, size: size)

        self.name = "enemy_\(definition.id)"
        self.position = spawnPosition
        self.zPosition = ZLayer.enemy

        // Subtle altitude shadow
        let shadow = SKSpriteNode(texture: texture, color: .black, size: CGSize(width: size.width * 0.84, height: size.height * 0.84))
        shadow.colorBlendFactor = 1.0
        shadow.alpha = 0.24
        shadow.position = CGPoint(x: 10, y: -14)
        shadow.zPosition = -1
        addChild(shadow)

        // Spinning translucent rotor disc for tactical helicopter
        if definition.id == "tactical_helicopter" {
            let disc = SKShapeNode(circleOfRadius: size.width * 0.48)
            disc.strokeColor = UIColor(white: 0.92, alpha: 0.32)
            disc.fillColor = UIColor(white: 0.85, alpha: 0.12)
            disc.lineWidth = 2.0
            disc.position = CGPoint(x: 0, y: 2)
            disc.zPosition = 2
            addChild(disc)
            self.rotorBlurNode = disc
        }

        let hitbox = CGSize(
            width: size.width * CGFloat(definition.hitboxScale),
            height: size.height * CGFloat(definition.hitboxScale)
        )
        let body = SKPhysicsBody(rectangleOf: hitbox)
        body.isDynamic = true
        body.affectedByGravity = false
        body.allowsRotation = false
        body.categoryBitMask = PhysicsCategory.enemy
        body.collisionBitMask = PhysicsCategory.none
        body.contactTestBitMask = PhysicsCategory.player | PhysicsCategory.playerBullet
        self.physicsBody = body
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Returns true if the enemy should be removed (flew off-screen).
    func update(
        dt: TimeInterval,
        sceneSize: CGSize,
        playerPosition: CGPoint,
        onFireBullet: (CGPoint, CGVector, String, CGFloat) -> Void
    ) -> Bool {
        elapsed += dt

        if let rotor = rotorBlurNode {
            rotor.zRotation += CGFloat(dt * 18.0)
        }

        let speed = CGFloat(definition.speed)

        switch pattern {
        case "sine":
            let newY = position.y - speed * CGFloat(dt)
            let newX = baseX + sin(CGFloat(elapsed) * sineFrequency) * sineAmplitude
            let clampedX = max(26, min(sceneSize.width - 26, newX))
            position = CGPoint(x: clampedX, y: newY)

        case "dive_right":
            // High-speed diagonal swoop from upper-left to lower-right (Stealth Dart)
            let vx = speed * 0.56
            let vy = -speed * 0.92
            position.x += vx * CGFloat(dt)
            position.y += vy * CGFloat(dt)
            zRotation = atan2(vy, vx) + (.pi / 2.0)

        case "dive_left":
            // High-speed diagonal swoop from upper-right to lower-left (Stealth Dart)
            let vx = -speed * 0.56
            let vy = -speed * 0.92
            position.x += vx * CGFloat(dt)
            position.y += vy * CGFloat(dt)
            zRotation = atan2(vy, vx) + (.pi / 2.0)

        case "hover_strafe":
            if elapsed < 4.6 && position.y > hoverStopY {
                position.y -= speed * 1.45 * CGFloat(dt)
            } else if elapsed < 4.6 {
                let strafeX = baseX + sin(CGFloat(elapsed) * 1.65) * 44.0
                position.x = max(36, min(sceneSize.width - 36, strafeX))
            } else {
                position.y -= speed * 1.35 * CGFloat(dt)
            }

        case "slow_advance":
            let newY = position.y - speed * CGFloat(dt)
            let driftX = baseX + sin(CGFloat(elapsed) * 0.9) * 26.0
            position = CGPoint(x: max(46, min(sceneSize.width - 46, driftX)), y: newY)

        default: // "straight"
            position.y -= speed * CGFloat(dt)
        }

        // Only fire while comfortably visible on screen
        if definition.fireInterval > 0,
           position.x > 16,
           position.x < sceneSize.width - 16,
           position.y < sceneSize.height - 28,
           position.y > sceneSize.height * 0.22 {
            fireCooldown -= dt
            if fireCooldown <= 0 {
                fireCooldown = definition.fireInterval
                firePattern(towards: playerPosition, onFireBullet: onFireBullet)
            }
        }

        return position.y < -size.height - 48
            || position.x < -size.width - 60
            || position.x > sceneSize.width + size.width + 60
    }

    private func firePattern(
        towards playerPos: CGPoint,
        onFireBullet: (CGPoint, CGVector, String, CGFloat) -> Void
    ) {
        let bulletSpeed = CGFloat(definition.bulletSpeed)
        let origin = CGPoint(x: position.x, y: position.y - size.height * 0.35)
        let bulletSize = CGFloat(definition.bulletSize)

        switch definition.bulletPattern {
        case "single_aimed":
            let dx = playerPos.x - origin.x
            let dy = playerPos.y - origin.y
            let len = max(1, hypot(dx, dy))
            let vel = CGVector(dx: dx / len * bulletSpeed, dy: dy / len * bulletSpeed)
            onFireBullet(origin, vel, definition.bulletSprite, bulletSize)

        case "double_aimed":
            let dx = playerPos.x - origin.x
            let dy = playerPos.y - origin.y
            let baseAngle = atan2(dy, dx)
            for offsetDeg in [-6.5, 6.5] {
                let rad = baseAngle + CGFloat(offsetDeg * .pi / 180.0)
                let vel = CGVector(dx: cos(rad) * bulletSpeed, dy: sin(rad) * bulletSpeed)
                onFireBullet(origin, vel, definition.bulletSprite, bulletSize)
            }

        case "double_forward":
            let leftOrigin = CGPoint(x: origin.x - 10, y: origin.y)
            let rightOrigin = CGPoint(x: origin.x + 10, y: origin.y)
            let vel = CGVector(dx: 0, dy: -bulletSpeed)
            onFireBullet(leftOrigin, vel, definition.bulletSprite, bulletSize)
            onFireBullet(rightOrigin, vel, definition.bulletSprite, bulletSize)

        case "fan_3":
            let baseAngle = atan2(playerPos.y - origin.y, playerPos.x - origin.x)
            for offsetDeg in [-16.0, 0.0, 16.0] {
                let rad = baseAngle + CGFloat(offsetDeg * .pi / 180.0)
                let vel = CGVector(dx: cos(rad) * bulletSpeed, dy: sin(rad) * bulletSpeed)
                onFireBullet(origin, vel, definition.bulletSprite, bulletSize)
            }

        case "fan_4_heavy":
            // Heavy Gunship twin forward cannon fan barrage
            let baseAngle = atan2(playerPos.y - origin.y, playerPos.x - origin.x)
            let leftCannon = CGPoint(x: position.x - size.width * 0.20, y: position.y - size.height * 0.36)
            let rightCannon = CGPoint(x: position.x + size.width * 0.20, y: position.y - size.height * 0.36)
            for offsetDeg in [-18.0, -6.0] {
                let rad = baseAngle + CGFloat(offsetDeg * .pi / 180.0)
                onFireBullet(leftCannon, CGVector(dx: cos(rad) * bulletSpeed, dy: sin(rad) * bulletSpeed), definition.bulletSprite, bulletSize)
            }
            for offsetDeg in [6.0, 18.0] {
                let rad = baseAngle + CGFloat(offsetDeg * .pi / 180.0)
                onFireBullet(rightCannon, CGVector(dx: cos(rad) * bulletSpeed, dy: sin(rad) * bulletSpeed), definition.bulletSprite, bulletSize)
            }

        case "fan_5":
            let baseAngle = -CGFloat.pi / 2.0
            for offsetDeg in [-28.0, -14.0, 0.0, 14.0, 28.0] {
                let rad = baseAngle + CGFloat(offsetDeg * .pi / 180.0)
                let vel = CGVector(dx: cos(rad) * bulletSpeed, dy: sin(rad) * bulletSpeed)
                onFireBullet(origin, vel, definition.bulletSprite, bulletSize)
            }

        default:
            onFireBullet(origin, CGVector(dx: 0, dy: -bulletSpeed), definition.bulletSprite, bulletSize)
        }
    }

    @discardableResult
    func applyDamage(_ amount: Int) -> Bool {
        guard hp > 0 else { return false }
        hp = max(0, hp - amount)
        flashHit()
        return hp == 0
    }

    private func flashHit() {
        removeAction(forKey: "hit_flash")
        let flash = SKAction.sequence([
            SKAction.colorize(with: .white, colorBlendFactor: 0.80, duration: 0.035),
            SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.06)
        ])
        run(flash, withKey: "hit_flash")
    }
}
