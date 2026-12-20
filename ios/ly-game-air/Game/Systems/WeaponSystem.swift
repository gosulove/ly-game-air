import SpriteKit

final class WeaponSystem {
    private let config: WeaponsConfig
    private var cannonTimer: TimeInterval = 0
    private var missileTimer: TimeInterval = 0

    init(config: WeaponsConfig) {
        self.config = config
    }

    func reset() {
        cannonTimer = 0
        missileTimer = 0.25
    }

    func update(
        dt: TimeInterval,
        level: Int,
        playerPosition: CGPoint,
        onSpawnBullet: (ProjectileNode) -> Void,
        onCannonFired: () -> Void,
        onMissileFired: () -> Void
    ) {
        let levelConfig = config.config(forLevel: level)

        // Primary automatic cannon
        cannonTimer -= dt
        if cannonTimer <= 0 {
            cannonTimer = levelConfig.fireInterval
            for emitter in levelConfig.emitters {
                let rad = CGFloat((90.0 - emitter.angleDegrees) * .pi / 180.0)
                let speed = CGFloat(emitter.speed)
                let vel = CGVector(dx: cos(rad) * speed, dy: sin(rad) * speed)
                let pos = CGPoint(
                    x: playerPosition.x + CGFloat(emitter.offsetX),
                    y: playerPosition.y + CGFloat(emitter.offsetY)
                )
                let bullet = ProjectileNode(
                    textureName: emitter.sprite,
                    size: CGSize(width: emitter.width, height: emitter.height),
                    position: pos,
                    velocity: vel,
                    damage: emitter.damage,
                    isPlayerProjectile: true
                )
                onSpawnBullet(bullet)
            }
            onCannonFired()
        }

        // LV.4 Wing-mounted homing missiles — always fire on interval even when no enemy is present
        if let missileCfg = levelConfig.homingMissile, missileCfg.enabled {
            missileTimer -= dt
            if missileTimer <= 0 {
                missileTimer = missileCfg.interval
                for (idx, offsetX) in missileCfg.spawnOffsetsX.enumerated() {
                    let spreadAngleDeg: Double = (idx == 0) ? -14.0 : 14.0
                    let rad = CGFloat((90.0 - spreadAngleDeg) * .pi / 180.0)
                    let speed = CGFloat(missileCfg.speed)
                    let vel = CGVector(dx: cos(rad) * speed, dy: sin(rad) * speed)
                    let pos = CGPoint(
                        x: playerPosition.x + CGFloat(offsetX),
                        y: playerPosition.y + CGFloat(missileCfg.spawnOffsetY)
                    )
                    let missile = ProjectileNode(
                        textureName: missileCfg.sprite,
                        size: CGSize(width: missileCfg.width, height: missileCfg.height),
                        position: pos,
                        velocity: vel,
                        damage: missileCfg.damage,
                        bossDamageMultiplier: missileCfg.bossDamageMultiplier ?? 1.0,
                        isPlayerProjectile: true,
                        isHoming: true,
                        turnRateDegreesPerSecond: missileCfg.turnRateDegreesPerSecond
                    )
                    onSpawnBullet(missile)
                }
                onMissileFired()
            }
        }
    }
}
