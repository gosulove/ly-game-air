import SpriteKit

final class ProjectileNode: SKSpriteNode {
    let damage: Int
    let bossDamageMultiplier: Double
    let isPlayerProjectile: Bool
    let isHoming: Bool
    let splashRadius: CGFloat

    var damageAgainstBoss: Int {
        max(1, Int(round(Double(damage) * bossDamageMultiplier)))
    }

    var velocity: CGVector
    private let speedMagnitude: CGFloat
    private let turnRateRadians: CGFloat
    private let maxHomingDuration: TimeInterval
    private var age: TimeInterval = 0
    private var trailTimer: TimeInterval = 0

    init(
        textureName: String,
        size: CGSize,
        position: CGPoint,
        velocity: CGVector,
        damage: Int,
        bossDamageMultiplier: Double = 1.0,
        isPlayerProjectile: Bool,
        isHoming: Bool = false,
        turnRateDegreesPerSecond: Double = 0,
        maxHomingDuration: TimeInterval = 10.0,
        splashRadius: CGFloat = 0.0
    ) {
        self.damage = damage
        self.bossDamageMultiplier = bossDamageMultiplier
        self.isPlayerProjectile = isPlayerProjectile
        self.isHoming = isHoming
        self.splashRadius = splashRadius
        self.velocity = velocity
        self.speedMagnitude = max(1.0, hypot(velocity.dx, velocity.dy))
        self.turnRateRadians = CGFloat(turnRateDegreesPerSecond * .pi / 180.0)
        self.maxHomingDuration = maxHomingDuration

        let texture = SKTexture(imageNamed: textureName)
        texture.filteringMode = .linear

        super.init(texture: texture, color: .clear, size: size)

        self.name = isPlayerProjectile
            ? (isHoming ? "player_missile" : "player_bullet")
            : (isHoming ? "enemy_sam_missile" : "enemy_bullet")
        self.position = position
        self.zPosition = ZLayer.projectile

        updateOrientation()

        let body: SKPhysicsBody
        if isPlayerProjectile {
            body = SKPhysicsBody(rectangleOf: CGSize(width: size.width * 0.72, height: size.height * 0.78))
            body.categoryBitMask = PhysicsCategory.playerBullet
            body.contactTestBitMask = PhysicsCategory.enemy | PhysicsCategory.boss | PhysicsCategory.coastalTarget
        } else {
            let radius = min(size.width, size.height) * 0.34
            body = SKPhysicsBody(circleOfRadius: max(3.5, radius))
            body.categoryBitMask = PhysicsCategory.enemyBullet
            body.contactTestBitMask = PhysicsCategory.player
        }
        body.isDynamic = true
        body.affectedByGravity = false
        body.allowsRotation = false
        body.collisionBitMask = PhysicsCategory.none
        self.physicsBody = body
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func updateOrientation() {
        let angle = atan2(velocity.dy, velocity.dx)
        if isPlayerProjectile {
            // Player bullet & homing missile sprites point UP (+Y = pi/2)
            zRotation = angle - (.pi / 2.0)
        } else {
            // Enemy teardrop, cannon shell, and SAM missile sprites point DOWN (-Y = -pi/2)
            zRotation = angle + (.pi / 2.0)
        }
    }

    /// Returns true if projectile left the playfield and should be removed.
    func update(
        dt: TimeInterval,
        sceneSize: CGSize,
        homingTarget: CGPoint?,
        onSpawnMissileTrail: ((CGPoint, Bool) -> Void)? = nil
    ) -> Bool {
        age += dt

        if isHoming {
            let currentAngle = atan2(velocity.dy, velocity.dx)
            var desiredAngle: CGFloat?

            if age <= maxHomingDuration, let target = homingTarget {
                desiredAngle = atan2(target.y - position.y, target.x - position.x)
            } else if isPlayerProjectile && homingTarget == nil {
                // When sky is clear, straighten player homing missiles smoothly straight UP (+Y)
                desiredAngle = .pi / 2.0
            }

            if let targetAngle = desiredAngle {
                var delta = targetAngle - currentAngle
                while delta > .pi { delta -= 2.0 * .pi }
                while delta < -.pi { delta += 2.0 * .pi }

                let maxTurn = turnRateRadians * CGFloat(dt)
                let clampedDelta = max(-maxTurn, min(maxTurn, delta))
                let newAngle = currentAngle + clampedDelta
                velocity = CGVector(dx: cos(newAngle) * speedMagnitude, dy: sin(newAngle) * speedMagnitude)
                updateOrientation()
            }

            // Dense smoke + tail flame emission directly from missile nozzle
            trailTimer += dt
            let emitGap: TimeInterval = isPlayerProjectile ? 0.022 : 0.045
            if trailTimer >= emitGap {
                trailTimer = 0
                let tailOffset = size.height * 0.44
                let nx = velocity.dx / speedMagnitude
                let ny = velocity.dy / speedMagnitude
                let nozzlePos = CGPoint(x: position.x - nx * tailOffset, y: position.y - ny * tailOffset)
                onSpawnMissileTrail?(nozzlePos, !isPlayerProjectile)
            }
        }

        position.x += velocity.dx * CGFloat(dt)
        position.y += velocity.dy * CGFloat(dt)

        let margin: CGFloat = 72.0
        return position.x < -margin
            || position.x > sceneSize.width + margin
            || position.y < -margin
            || position.y > sceneSize.height + margin
    }
}
