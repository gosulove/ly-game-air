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
        aircraft: AircraftCatalog.AircraftDefinition,
        playerPosition: CGPoint,
        onSpawnBullet: (ProjectileNode) -> Void,
        onCannonFired: () -> Void,
        onMissileFired: () -> Void
    ) {
        let levelConfig = config.config(forLevel: level)

        // Primary automatic cannon tailored to selected aircraft
        cannonTimer -= dt
        if cannonTimer <= 0 {
            cannonTimer = max(0.055, levelConfig.fireInterval * aircraft.fireRateMultiplier)
            for emitter in levelConfig.emitters {
                let rad = CGFloat((90.0 - emitter.angleDegrees) * .pi / 180.0)
                let speedMultiplier: Double = (aircraft.id == "red_phoenix") ? 1.14 : 1.0
                let speed = CGFloat(emitter.speed * speedMultiplier)
                let vel = CGVector(dx: cos(rad) * speed, dy: sin(rad) * speed)
                let pos = CGPoint(
                    x: playerPosition.x + CGFloat(emitter.offsetX),
                    y: playerPosition.y + CGFloat(emitter.offsetY)
                )
                let spriteName = aircraft.primaryBulletSpriteOverride ?? emitter.sprite
                let scaledDamage = max(1, Int(round(Double(emitter.damage) * aircraft.damageMultiplier)))
                let bullet = ProjectileNode(
                    textureName: spriteName,
                    size: CGSize(
                        width: emitter.width * aircraft.bulletWidthScale,
                        height: emitter.height * aircraft.bulletHeightScale
                    ),
                    position: pos,
                    velocity: vel,
                    damage: scaledDamage,
                    isPlayerProjectile: true
                )
                onSpawnBullet(bullet)
            }
            onCannonFired()
        }

        // Wing-mounted missiles (Balanced Striker & Red Phoenix at LV.4; Heavy Bomber burst missiles from LV.2+)
        let baseMissileCfg = levelConfig.homingMissile ?? config.config(forLevel: config.maxLevel).homingMissile
        if level >= aircraft.missileMinLevel, let missileCfg = baseMissileCfg, missileCfg.enabled {
            missileTimer -= dt
            if missileTimer <= 0 {
                let earlyTierScale: Double = (level < config.maxLevel) ? 1.48 : 1.0
                missileTimer = max(0.55, missileCfg.interval * aircraft.missileIntervalScale * earlyTierScale)
                let missileSprite = aircraft.missileSpriteOverride ?? missileCfg.sprite
                let missileDmg = max(1, Int(round(Double(missileCfg.damage) * (aircraft.missileSplashRadius > 0 ? 1.08 : 1.0))))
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
                        textureName: missileSprite,
                        size: CGSize(width: missileCfg.width, height: missileCfg.height),
                        position: pos,
                        velocity: vel,
                        damage: missileDmg,
                        bossDamageMultiplier: missileCfg.bossDamageMultiplier ?? 1.0,
                        isPlayerProjectile: true,
                        isHoming: true,
                        turnRateDegreesPerSecond: missileCfg.turnRateDegreesPerSecond,
                        splashRadius: CGFloat(aircraft.missileSplashRadius)
                    )
                    onSpawnBullet(missile)
                }
                onMissileFired()
            }
        }
    }
}
