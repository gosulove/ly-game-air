import SpriteKit

struct CoastalFirePayload {
    let origin: CGPoint
    let velocity: CGVector
    let sprite: String
    let bulletSize: CGFloat
    let isHomingSAM: Bool
    let soundEffect: ArcadeAudioEngine.SoundEffect?
}

final class CoastalStructureNode: SKSpriteNode {
    let definition: EnemiesCatalog.CoastalTargetDefinition
    let scrollSpeedMultiplier: CGFloat

    private(set) var hp: Int
    private(set) var isDestroyed: Bool = false
    private var fireCooldown: TimeInterval
    private var turretNode: SKSpriteNode?

    init(
        definition: EnemiesCatalog.CoastalTargetDefinition,
        position: CGPoint,
        scrollSpeedMultiplier: CGFloat = 1.0,
        zPositionOverride: CGFloat? = nil
    ) {
        self.definition = definition
        self.scrollSpeedMultiplier = scrollSpeedMultiplier
        self.hp = definition.maxHP
        self.fireCooldown = TimeInterval.random(in: 0.65...max(0.9, min(1.5, definition.fireInterval)))

        let baseSpriteName = definition.baseSprite ?? definition.sprite
        let baseTexture = SKTexture(imageNamed: baseSpriteName)
        baseTexture.filteringMode = .linear
        let size = CGSize(width: definition.width, height: definition.height)

        super.init(texture: baseTexture, color: .clear, size: size)

        self.name = "coastal_\(definition.id)"
        self.position = position
        self.zPosition = zPositionOverride ?? ZLayer.coastalTarget

        // Optional rotating top turret assembly (stationary bunker base + player-tracking gun/launcher)
        if let turretName = definition.turretSprite {
            let turretTex = SKTexture(imageNamed: turretName)
            turretTex.filteringMode = .linear
            let turret = SKSpriteNode(texture: turretTex, size: size)
            turret.position = .zero
            turret.zPosition = 2
            // Start facing downward toward approaching player
            turret.zRotation = .pi
            addChild(turret)
            self.turretNode = turret
        }

        if definition.destructible {
            let body = SKPhysicsBody(rectangleOf: CGSize(width: size.width * 0.72, height: size.height * 0.72))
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

    /// Scrolls downward with the coastline/sea and rotates turret to lock onto the player.
    /// Returns true if scrolled off bottom.
    func update(
        dt: TimeInterval,
        scrollSpeed: CGFloat,
        sceneSize: CGSize,
        playerPosition: CGPoint,
        onFire: (CoastalFirePayload) -> Void
    ) -> Bool {
        position.y -= scrollSpeed * scrollSpeedMultiplier * CGFloat(dt)

        let onScreen = position.y < sceneSize.height - 24 && position.y > sceneSize.height * 0.16

        if !isDestroyed, let turret = turretNode {
            // Smoothly rotate turret barrel (pointing +Y at zRotation == 0) toward player
            let aimAngle = atan2(playerPosition.y - position.y, playerPosition.x - position.x)
            let desiredRotation = aimAngle - (.pi / 2.0)
            var delta = desiredRotation - turret.zRotation
            while delta > .pi { delta -= 2.0 * .pi }
            while delta < -.pi { delta += 2.0 * .pi }
            let maxTurn = CGFloat(3.4 * dt)
            turret.zRotation += max(-maxTurn, min(maxTurn, delta))
        }

        if !isDestroyed,
           onScreen,
           definition.fireInterval > 0 {
            fireCooldown -= dt
            if fireCooldown <= 0 {
                fireCooldown = definition.fireInterval
                fireAttack(towards: playerPosition, onFire: onFire)
            }
        }

        return position.y < -size.height - 90
    }

    private func fireAttack(towards playerPos: CGPoint, onFire: (CoastalFirePayload) -> Void) {
        let bulletSpeed = CGFloat(definition.bulletSpeed)
        let bulletSize = CGFloat(definition.bulletSize ?? 13.5)

        // Aim along current turret orientation if rotating turret exists, else direct toward player
        let aimAngle: CGFloat
        if let turret = turretNode {
            aimAngle = turret.zRotation + (.pi / 2.0)
        } else {
            aimAngle = atan2(playerPos.y - position.y, playerPos.x - position.x)
        }

        let muzzleDist = size.height * 0.34
        let muzzleCenter = CGPoint(
            x: position.x + cos(aimAngle) * muzzleDist,
            y: position.y + sin(aimAngle) * muzzleDist
        )

        switch definition.attackType {
        case "aa_twin":
            // Twin rapid barrels firing parallel medium-speed red rounds
            let perpX = -sin(aimAngle) * 5.5
            let perpY = cos(aimAngle) * 5.5
            let vel = CGVector(dx: cos(aimAngle) * bulletSpeed, dy: sin(aimAngle) * bulletSpeed)
            onFire(CoastalFirePayload(
                origin: CGPoint(x: muzzleCenter.x + perpX, y: muzzleCenter.y + perpY),
                velocity: vel,
                sprite: definition.bulletSprite,
                bulletSize: bulletSize,
                isHomingSAM: false,
                soundEffect: nil
            ))
            onFire(CoastalFirePayload(
                origin: CGPoint(x: muzzleCenter.x - perpX, y: muzzleCenter.y - perpY),
                velocity: vel,
                sprite: definition.bulletSprite,
                bulletSize: bulletSize,
                isHomingSAM: false,
                soundEffect: nil
            ))
            playTurretRecoil(distance: 3.0)

        case "heavy_cannon":
            // Heavy armored artillery firing 3-way blazing cannon shell spread
            for offsetDeg in [-14.0, 0.0, 14.0] {
                let rad = aimAngle + CGFloat(offsetDeg * .pi / 180.0)
                let spd = (offsetDeg == 0.0) ? bulletSpeed * 1.12 : bulletSpeed * 0.94
                let vel = CGVector(dx: cos(rad) * spd, dy: sin(rad) * spd)
                onFire(CoastalFirePayload(
                    origin: muzzleCenter,
                    velocity: vel,
                    sprite: definition.bulletSprite,
                    bulletSize: (offsetDeg == 0.0) ? bulletSize * 1.15 : bulletSize * 0.92,
                    isHomingSAM: false,
                    soundEffect: (offsetDeg == 0.0) ? .heavyCannonShot : nil
                ))
            }
            playTurretRecoil(distance: 5.5)

        case "sam_homing":
            // Quad SAM rack launching a slowly player-tracking anti-air missile
            let vel = CGVector(dx: cos(aimAngle) * bulletSpeed, dy: sin(aimAngle) * bulletSpeed)
            onFire(CoastalFirePayload(
                origin: muzzleCenter,
                velocity: vel,
                sprite: definition.bulletSprite,
                bulletSize: bulletSize,
                isHomingSAM: true,
                soundEffect: .missileLaunch
            ))
            playTurretRecoil(distance: 2.5)

        default:
            // Armed patrol boat forward deck turret
            let vel = CGVector(dx: cos(aimAngle) * bulletSpeed, dy: sin(aimAngle) * bulletSpeed)
            onFire(CoastalFirePayload(
                origin: CGPoint(x: position.x, y: position.y + size.height * 0.14),
                velocity: vel,
                sprite: definition.bulletSprite,
                bulletSize: bulletSize,
                isHomingSAM: false,
                soundEffect: nil
            ))
        }
    }

    private func playTurretRecoil(distance: CGFloat) {
        guard let turret = turretNode else { return }
        let angle = turret.zRotation + (.pi / 2.0)
        let kick = CGPoint(x: -cos(angle) * distance, y: -sin(angle) * distance)
        turret.removeAction(forKey: "recoil")
        turret.run(SKAction.sequence([
            SKAction.move(to: kick, duration: 0.05),
            SKAction.move(to: .zero, duration: 0.12)
        ]), withKey: "recoil")
    }

    @discardableResult
    func applyDamage(_ amount: Int) -> Bool {
        guard definition.destructible, !isDestroyed else { return false }
        hp = max(0, hp - amount)
        flashHit()

        if hp == 0 {
            isDestroyed = true
            self.physicsBody = nil
            turretNode?.removeFromParent()
            turretNode = nil

            if definition.id == "patrol_boat" {
                // Sink patrol boat smoothly under the waves
                run(SKAction.sequence([
                    SKAction.group([
                        SKAction.fadeOut(withDuration: 0.35),
                        SKAction.scale(to: 0.72, duration: 0.35)
                    ]),
                    SKAction.removeFromParent()
                ]))
            } else {
                // Leave darkened scorched bunker/building crater on the island
                run(SKAction.group([
                    SKAction.colorize(with: .black, colorBlendFactor: 0.78, duration: 0.12),
                    SKAction.fadeAlpha(to: 0.52, duration: 0.12)
                ]))
            }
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
        turretNode?.run(flash, withKey: "hit_flash")
    }
}
