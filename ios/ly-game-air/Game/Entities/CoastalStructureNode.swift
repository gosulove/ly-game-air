import SpriteKit

final class CoastalStructureNode: SKSpriteNode {
    let definition: EnemiesCatalog.CoastalTargetDefinition
    private(set) var hp: Int
    private(set) var isDestroyed: Bool = false
    private var fireCooldown: TimeInterval

    init(definition: EnemiesCatalog.CoastalTargetDefinition, position: CGPoint) {
        self.definition = definition
        self.hp = definition.maxHP
        self.fireCooldown = TimeInterval.random(in: 0.8...1.6)

        let texture = SKTexture(imageNamed: definition.sprite)
        texture.filteringMode = .linear
        let size = CGSize(width: definition.width, height: definition.height)

        super.init(texture: texture, color: .clear, size: size)

        self.name = "coastal_\(definition.id)"
        self.position = position
        self.zPosition = ZLayer.coastalTarget

        if definition.destructible {
            let body = SKPhysicsBody(rectangleOf: CGSize(width: size.width * 0.70, height: size.height * 0.70))
            body.isDynamic = true
            body.affectedByGravity = false
            body.allowsRotation = false
            body.categoryBitMask = PhysicsCategory.coastalTarget
            body.collisionBitMask = PhysicsCategory.none
            body.contactTestBitMask = PhysicsCategory.playerBullet
            self.physicsBody = body
        }
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Scrolls downward with the coastline. Returns true if scrolled off bottom.
    func update(
        dt: TimeInterval,
        scrollSpeed: CGFloat,
        sceneSize: CGSize,
        playerPosition: CGPoint,
        onFireBullet: (CGPoint, CGVector, String, CGFloat) -> Void
    ) -> Bool {
        position.y -= scrollSpeed * CGFloat(dt)

        if !isDestroyed,
           definition.fireInterval > 0,
           position.y < sceneSize.height - 40,
           position.y > sceneSize.height * 0.25 {
            fireCooldown -= dt
            if fireCooldown <= 0 {
                fireCooldown = definition.fireInterval
                let dx = playerPosition.x - position.x
                let dy = playerPosition.y - position.y
                let len = max(1, hypot(dx, dy))
                let speed = CGFloat(definition.bulletSpeed)
                onFireBullet(
                    position,
                    CGVector(dx: dx / len * speed, dy: dy / len * speed),
                    definition.bulletSprite,
                    13.0
                )
            }
        }

        return position.y < -size.height - 80
    }

    @discardableResult
    func applyDamage(_ amount: Int) -> Bool {
        guard definition.destructible, !isDestroyed else { return false }
        hp = max(0, hp - amount)
        flashHit()

        if hp == 0 {
            isDestroyed = true
            self.physicsBody = nil
            // Leave a darkened scorched ruin scrolling on the island
            run(SKAction.group([
                SKAction.colorize(with: .black, colorBlendFactor: 0.78, duration: 0.12),
                SKAction.fadeAlpha(to: 0.55, duration: 0.12)
            ]))
            return true
        }
        return false
    }

    private func flashHit() {
        removeAction(forKey: "hit_flash")
        let flash = SKAction.sequence([
            SKAction.colorize(with: .white, colorBlendFactor: 0.75, duration: 0.035),
            SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.06)
        ])
        run(flash, withKey: "hit_flash")
    }
}
