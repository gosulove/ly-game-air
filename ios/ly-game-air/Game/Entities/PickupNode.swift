import SpriteKit

final class PickupNode: SKSpriteNode {
    let kind: PickupKind
    private let fallSpeed: CGFloat
    private let magnetRadius: CGFloat
    private var age: TimeInterval = 0

    init(kind: PickupKind, spriteName: String, size: CGFloat, position: CGPoint, fallSpeed: Double, magnetRadius: Double) {
        self.kind = kind
        self.fallSpeed = CGFloat(fallSpeed)
        self.magnetRadius = CGFloat(magnetRadius)

        let texture = SKTexture(imageNamed: spriteName)
        texture.filteringMode = .linear

        super.init(texture: texture, color: .clear, size: CGSize(width: size, height: size))

        self.name = "pickup_\(kind.rawValue)"
        self.position = position
        self.zPosition = ZLayer.pickup

        let pulse = SKAction.sequence([
            SKAction.scale(to: 1.10, duration: 0.35),
            SKAction.scale(to: 0.95, duration: 0.35)
        ])
        run(SKAction.repeatForever(pulse))
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Returns (.collected, .expired, or .active)
    enum UpdateResult {
        case active
        case collected
        case expired
    }

    func update(dt: TimeInterval, playerPosition: CGPoint, sceneHeight: CGFloat) -> UpdateResult {
        age += dt

        let dx = playerPosition.x - position.x
        let dy = playerPosition.y - position.y
        let dist = hypot(dx, dy)

        // Generous arcade collection radius (28pt) even while player bullet hurtbox stays 6x6
        if dist < 28.0 {
            return .collected
        }

        if dist < magnetRadius {
            let pullSpeed: CGFloat = 340.0
            position.x += (dx / max(1, dist)) * pullSpeed * CGFloat(dt)
            position.y += (dy / max(1, dist)) * pullSpeed * CGFloat(dt)
        } else {
            position.y -= fallSpeed * CGFloat(dt)
            position.x += sin(CGFloat(age * 3.2)) * 18.0 * CGFloat(dt)
        }

        if position.y < -48.0 || position.y > sceneHeight + 80.0 {
            return .expired
        }
        return .active
    }
}
