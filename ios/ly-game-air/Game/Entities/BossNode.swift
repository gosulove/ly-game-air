import SpriteKit

final class BossNode: SKSpriteNode {
    enum LaserState {
        case idle
        case charging(remaining: TimeInterval)
        case firing(remaining: TimeInterval)
    }

    let definition: EnemiesCatalog.BossDefinition
    private let intactTexture: SKTexture
    private let phase2DamagedTexture: SKTexture

    private(set) var hp: Int
    private(set) var isPhase2: Bool = false
    private(set) var isEntering: Bool = true
    private(set) var isDefeated: Bool = false

    private var elapsed: TimeInterval = 0
    private var entryElapsed: TimeInterval = 0
    private let startY: CGFloat
    private let hoverY: CGFloat
    private let centerX: CGFloat

    // Phase 1 timers
    private var turretCooldown: TimeInterval = 1.0
    private var spiralCooldown: TimeInterval = 0.35
    private var spiralAngle: CGFloat = -.pi / 2.0
    private var turretToggle: Bool = false

    // Phase 2 timers
    private var radialCooldown: TimeInterval = 1.2
    private var laserCooldown: TimeInterval = 2.8
    private var droneCooldown: TimeInterval = 4.2
    private var smokeCooldown: TimeInterval = 0.0
    private var laserState: LaserState = .idle

    private var telegraphNode: SKShapeNode?
    private var laserNode: SKSpriteNode?

    init(definition: EnemiesCatalog.BossDefinition, sceneSize: CGSize) {
        self.definition = definition
        self.hp = definition.maxHP
        self.intactTexture = SKTexture(imageNamed: definition.normalSprite)
        self.intactTexture.filteringMode = .linear
        self.phase2DamagedTexture = SKTexture(imageNamed: definition.damagedSprite)
        self.phase2DamagedTexture.filteringMode = .linear

        let size = CGSize(width: definition.width, height: definition.height)
        self.centerX = sceneSize.width * 0.5
        self.startY = sceneSize.height + size.height * 0.7
        self.hoverY = sceneSize.height * CGFloat(definition.hoverYNormalized)

        super.init(texture: intactTexture, color: .clear, size: size)

        self.name = "boss_\(definition.id)"
        self.position = CGPoint(x: centerX, y: startY)
        self.zPosition = ZLayer.boss

        let shadow = SKSpriteNode(texture: intactTexture, color: .black, size: CGSize(width: size.width * 0.90, height: size.height * 0.90))
        shadow.colorBlendFactor = 1.0
        shadow.alpha = 0.26
        shadow.position = CGPoint(x: 16, y: -22)
        shadow.zPosition = -1
        addChild(shadow)

        let body = SKPhysicsBody(rectangleOf: CGSize(width: definition.hitboxWidth, height: definition.hitboxHeight))
        body.isDynamic = true
        body.affectedByGravity = false
        body.allowsRotation = false
        body.categoryBitMask = PhysicsCategory.boss
        body.collisionBitMask = PhysicsCategory.none
        body.contactTestBitMask = PhysicsCategory.player | PhysicsCategory.playerBullet
        self.physicsBody = body
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(
        dt: TimeInterval,
        sceneSize: CGSize,
        playerPosition: CGPoint,
        onFireBullet: (CGPoint, CGVector, String, CGFloat) -> Void,
        onSpawnDrone: (CGPoint) -> Void,
        onSpawnSmoke: (CGPoint) -> Void,
        onLaserFired: () -> Void
    ) {
        guard !isDefeated else { return }

        if isEntering {
            entryElapsed += dt
            let t = min(1.0, entryElapsed / definition.entryDuration)
            // Ease-out cubic glide into battle position
            let eased = 1.0 - pow(1.0 - t, 3.0)
            position.y = startY + (hoverY - startY) * CGFloat(eased)
            if t >= 1.0 {
                isEntering = false
            }
            return
        }

        elapsed += dt

        // Horizontal weaving (paused while firing core laser so the beam telegraph stays fair)
        let isLaserLocked: Bool
        switch laserState {
        case .idle:
            isLaserLocked = false
        case .charging, .firing:
            isLaserLocked = true
        }

        if !isLaserLocked {
            let amp = CGFloat(isPhase2 ? definition.phase2.weaveAmplitude : definition.phase1.weaveAmplitude)
            let period = isPhase2 ? definition.phase2.weavePeriod : definition.phase1.weavePeriod
            let maxSafeAmp = max(16.0, (sceneSize.width - size.width * 0.86) * 0.5)
            let effectiveAmp = min(amp, maxSafeAmp)
            let offsetX = sin(CGFloat(elapsed * 2.0 * .pi / period)) * effectiveAmp
            position.x = centerX + offsetX
            position.y = hoverY + sin(CGFloat(elapsed * 1.4)) * 7.0
        }

        if !isPhase2 {
            updatePhase1(dt: dt, playerPosition: playerPosition, onFireBullet: onFireBullet)
        } else {
            updatePhase2(
                dt: dt,
                sceneSize: sceneSize,
                onFireBullet: onFireBullet,
                onSpawnDrone: onSpawnDrone,
                onSpawnSmoke: onSpawnSmoke,
                onLaserFired: onLaserFired
            )
        }
    }

    private func updatePhase1(
        dt: TimeInterval,
        playerPosition: CGPoint,
        onFireBullet: (CGPoint, CGVector, String, CGFloat) -> Void
    ) {
        let p1 = definition.phase1

        // 1. Alternating left & right wing turrets firing aimed fan spreads
        turretCooldown -= dt
        if turretCooldown <= 0 {
            turretCooldown = p1.turretInterval
            turretToggle.toggle()
            let turretX = position.x + (turretToggle ? -size.width * 0.28 : size.width * 0.28)
            let turretY = position.y - size.height * 0.22
            let origin = CGPoint(x: turretX, y: turretY)

            let baseAngle = atan2(playerPosition.y - origin.y, playerPosition.x - origin.x)
            let count = max(3, p1.fanBulletCount)
            let halfSpan: CGFloat = 26.0 * .pi / 180.0
            let step = (halfSpan * 2.0) / CGFloat(max(1, count - 1))
            let speed = CGFloat(p1.bulletSpeed)

            for i in 0..<count {
                let angle = baseAngle - halfSpan + step * CGFloat(i)
                let vel = CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
                onFireBullet(origin, vel, p1.bulletSprite, 14.0)
            }
        }

        // 2. Twin rotary cannons firing sweeping spiral streams
        spiralCooldown -= dt
        if spiralCooldown <= 0 {
            spiralCooldown = p1.spiralInterval
            spiralAngle += 0.26
            let speed = CGFloat(p1.bulletSpeed) * 0.92
            let leftGun = CGPoint(x: position.x - size.width * 0.14, y: position.y - size.height * 0.44)
            let rightGun = CGPoint(x: position.x + size.width * 0.14, y: position.y - size.height * 0.44)

            let a1 = -CGFloat.pi / 2.0 + sin(spiralAngle) * 0.65
            let a2 = -CGFloat.pi / 2.0 - sin(spiralAngle) * 0.65
            onFireBullet(leftGun, CGVector(dx: cos(a1) * speed, dy: sin(a1) * speed), p1.bulletSprite, 13.0)
            onFireBullet(rightGun, CGVector(dx: cos(a2) * speed, dy: sin(a2) * speed), p1.bulletSprite, 13.0)
        }
    }

    private func updatePhase2(
        dt: TimeInterval,
        sceneSize: CGSize,
        onFireBullet: (CGPoint, CGVector, String, CGFloat) -> Void,
        onSpawnDrone: (CGPoint) -> Void,
        onSpawnSmoke: (CGPoint) -> Void,
        onLaserFired: () -> Void
    ) {
        let p2 = definition.phase2

        // Continuous damage smoke & embers from ruptured wing/core
        smokeCooldown -= dt
        if smokeCooldown <= 0 {
            smokeCooldown = 0.14
            let smokePos = CGPoint(
                x: position.x + CGFloat.random(in: 12...size.width * 0.26),
                y: position.y + CGFloat.random(in: -18...16)
            )
            onSpawnSmoke(smokePos)
        }

        // Dense radial orb rings
        radialCooldown -= dt
        if radialCooldown <= 0 {
            radialCooldown = p2.radialInterval
            let count = max(8, p2.radialBulletCount)
            let speed = CGFloat(p2.bulletSpeed)
            let origin = CGPoint(x: position.x, y: position.y - 6)
            let phaseShift = CGFloat(elapsed * 0.7)
            for i in 0..<count {
                let angle = phaseShift + (2.0 * .pi * CGFloat(i) / CGFloat(count))
                // Bias downward hemisphere so bullets stay dense in combat space
                let vel = CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
                onFireBullet(origin, vel, p2.bulletSprite, 15.0)
            }
        }

        // Wing bay Swift Drone launchers
        droneCooldown -= dt
        if droneCooldown <= 0 {
            droneCooldown = p2.droneLaunchInterval
            let leftBay = CGPoint(x: position.x - size.width * 0.34, y: position.y - size.height * 0.12)
            let rightBay = CGPoint(x: position.x + size.width * 0.34, y: position.y - size.height * 0.12)
            onSpawnDrone(leftBay)
            if p2.droneCount >= 2 {
                onSpawnDrone(rightBay)
            }
        }

        // Core wide laser state machine
        switch laserState {
        case .idle:
            laserCooldown -= dt
            if laserCooldown <= 0 {
                laserState = .charging(remaining: p2.laserChargeDuration)
                showLaserTelegraph(sceneHeight: sceneSize.height)
            }

        case .charging(let remaining):
            let next = remaining - dt
            if next <= 0 {
                removeLaserTelegraph()
                laserState = .firing(remaining: p2.laserActiveDuration)
                activateCoreLaser(sceneHeight: sceneSize.height)
                onLaserFired()
            } else {
                laserState = .charging(remaining: next)
                telegraphNode?.alpha = (sin(CGFloat(elapsed * 26.0)) > 0) ? 0.85 : 0.25
            }

        case .firing(let remaining):
            let next = remaining - dt
            if next <= 0 {
                deactivateCoreLaser()
                laserState = .idle
                laserCooldown = p2.laserCooldown
            } else {
                laserState = .firing(remaining: next)
            }
        }
    }

    private func showLaserTelegraph(sceneHeight: CGFloat) {
        removeLaserTelegraph()
        let beamHeight = sceneHeight
        let line = SKShapeNode(rectOf: CGSize(width: 6, height: beamHeight))
        line.fillColor = UIColor(red: 1.0, green: 0.25, blue: 0.10, alpha: 0.75)
        line.strokeColor = UIColor(red: 1.0, green: 0.85, blue: 0.35, alpha: 0.95)
        line.lineWidth = 1.5
        line.glowWidth = 6.0
        line.position = CGPoint(x: 0, y: -beamHeight * 0.5 - 8)
        line.zPosition = ZLayer.bossLaser - ZLayer.boss
        addChild(line)
        telegraphNode = line
    }

    private func removeLaserTelegraph() {
        telegraphNode?.removeFromParent()
        telegraphNode = nil
    }

    private func activateCoreLaser(sceneHeight: CGFloat) {
        deactivateCoreLaser()
        let width = CGFloat(definition.phase2.laserWidth)
        let beamHeight = sceneHeight
        let texture = SKTexture(imageNamed: "boss_laser_beam")
        texture.filteringMode = .linear

        let beam = SKSpriteNode(texture: texture, size: CGSize(width: width, height: beamHeight))
        beam.name = "boss_core_laser"
        beam.anchorPoint = CGPoint(x: 0.5, y: 1.0)
        beam.position = CGPoint(x: 0, y: -8)
        beam.zPosition = ZLayer.bossLaser - ZLayer.boss
        beam.blendMode = .alpha

        let body = SKPhysicsBody(rectangleOf: CGSize(width: width * 0.62, height: beamHeight), center: CGPoint(x: 0, y: -beamHeight * 0.5))
        body.isDynamic = true
        body.affectedByGravity = false
        body.allowsRotation = false
        body.categoryBitMask = PhysicsCategory.bossLaser
        body.collisionBitMask = PhysicsCategory.none
        body.contactTestBitMask = PhysicsCategory.player
        beam.physicsBody = body

        let pulse = SKAction.sequence([
            SKAction.scaleX(to: 1.08, duration: 0.08),
            SKAction.scaleX(to: 0.92, duration: 0.08)
        ])
        beam.run(SKAction.repeatForever(pulse))
        addChild(beam)
        laserNode = beam
    }

    func deactivateCoreLaser() {
        removeLaserTelegraph()
        laserNode?.removeFromParent()
        laserNode = nil
    }

    /// Applies damage and returns (enteredPhase2, defeated).
    func applyDamage(_ amount: Int) -> (enteredPhase2: Bool, defeated: Bool) {
        guard !isDefeated, !isEntering else { return (false, false) }
        hp = max(0, hp - amount)
        flashHit()

        var newlyEnteredPhase2 = false
        let hpFraction = Double(hp) / Double(max(1, definition.maxHP))
        if !isPhase2 && hp > 0 && hpFraction <= definition.phase2Threshold {
            isPhase2 = true
            newlyEnteredPhase2 = true
            self.texture = phase2DamagedTexture
        }

        if hp == 0 {
            isDefeated = true
            deactivateCoreLaser()
            self.physicsBody = nil
            return (newlyEnteredPhase2, true)
        }
        return (newlyEnteredPhase2, false)
    }

    private func flashHit() {
        removeAction(forKey: "hit_flash")
        let flash = SKAction.sequence([
            SKAction.colorize(with: .white, colorBlendFactor: 0.72, duration: 0.03),
            SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.055)
        ])
        run(flash, withKey: "hit_flash")
    }
}
