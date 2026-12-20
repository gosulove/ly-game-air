import SpriteKit

final class ProjectileNode: SKSpriteNode {
    let damage: Int
    let isPlayerProjectile: Bool
    let isHoming: Bool

    var velocity: CGVector
    private let speedMagnitude: CGFloat
    private let turnRateRadians: CGFloat
    private var trailTimer: TimeInterval = 0

    init(
        textureName: String,
        size: CGSize,
        position: CGPoint,
        velocity: CGVector,
        damage: Int,
        isPlayerProjectile: Bool,
        isHoming: Bool = false,
        turnRateDegreesPerSecond: Double = 0
    ) {
        self.damage = damage
        self.isPlayerProjectile = isPlayerProjectile
        self.isHoming = isHoming
        self.velocity = velocity
        self.speedMagnitude = hypot(velocity.dx, velocity.dy)
        self.turnRateRadians = CGFloat(turnRateDegreesPerSecond * .pi / 180.0)

        let texture = SKTexture(imageNamed: textureName)
        texture.filteringMode = .linear

        super.init(texture: texture, color: .clear, size: size)

        self.name = isPlayerProjectile ? (isHoming ? "player_missile" : "player_bullet") : "enemy_bullet"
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
            body = SKPhysicsBody(circleOfRadius: max(3.0, radius))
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
            // Player bullet & missile sprites point UP (+Y = pi/2)
            zRotation = angle - (.pi / 2.0)
        } else {
            // Enemy teardrop bullets point DOWN (-Y = -pi/2)
            zRotation = angle + (.pi / 2.0)
        }
    }

    /// Returns true if projectile left the playfield and should be removed.
    func update(
        dt: TimeInterval,
        sceneSize: CGSize,
        homingTarget: CGPoint?,
        onSpawnMissileTrail: ((CGPoint) -> Void)? = nil
    ) -> Bool {
        if isHoming, let target = homingTarget {
            let desiredAngle = atan2(target.y - position.y, target.x - position.x)
            let currentAngle = atan2(velocity.dy, velocity.dx)
            var delta = desiredAngle - currentAngle
            while delta > .pi { delta -= 2.0 * .pi }
            while delta < -.pi { delta += 2.0 * .pi }

            let maxTurn = turnRateRadians * CGFloat(dt)
            let clampedDelta = max(-maxTurn, min(maxTurn, delta))
            let newAngle = currentAngle + clampedDelta
            velocity = CGVector(dx: cos(newAngle) * speedMagnitude, dy: sin(newAngle) * speedMagnitude)
            updateOrientation()
        }

        if isHoming {
            trailTimer += dt
            if trailTimer >= 0.03 {
                trailTimer = 0
                onSpawnMissileTrail?(position)
            }
        }

        position.x += velocity.dx * CGFloat(dt)
        position.y += velocity.dy * CGFloat(dt)

        let margin: CGFloat = 64.0
        return position.x < -margin
            || position.x > sceneSize.width + margin
            || position.y < -margin
            || position.y > sceneSize.height + margin
    }
}
