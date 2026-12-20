import SpriteKit
import UIKit

final class GameScene: SKScene, SKPhysicsContactDelegate {
    private let bundle: GameDataBundle
    private let gameState: GameState

    private let worldNode = SKNode()
    private var player: PlayerNode!
    private var boss: BossNode?

    private var enemies: [EnemyNode] = []
    private var coastalTargets: [CoastalStructureNode] = []
    private var playerProjectiles: [ProjectileNode] = []
    private var enemyProjectiles: [ProjectileNode] = []
    private var pickups: [PickupNode] = []

    private var environmentScroller: EnvironmentScroller!
    private var weaponSystem: WeaponSystem!
    private var waveSpawner: WaveSpawner!
    private var itemDropSystem: ItemDropSystem!
    private var vfx: VFXManager!

    private var lastUpdateTime: TimeInterval = 0
    private var stageTime: TimeInterval = 0
    private var bossWarningTimer: TimeInterval = 0
    private var introTimer: TimeInterval = 0

    private var activeTouch: UITouch?
    private var targetPlayerPosition: CGPoint = .zero
    private var isBombActive: Bool = false

    private var selectedAircraft: AircraftCatalog.AircraftDefinition
    private var ultraBeamNode: UltraCannonBeamNode?
    private var ultraTimeRemaining: TimeInterval = 0
    private var ultraDamageTickTimer: TimeInterval = 0
    private var ultraAudioPulseTimer: TimeInterval = 0

    private let impactLight = UIImpactFeedbackGenerator(style: .light)
    private let impactMedium = UIImpactFeedbackGenerator(style: .medium)
    private let impactHeavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notificationHaptic = UINotificationFeedbackGenerator()

    init(size: CGSize, bundle: GameDataBundle, gameState: GameState) {
        self.bundle = bundle
        self.gameState = gameState
        self.selectedAircraft = bundle.aircraft.definition(for: gameState.selectedAircraftId)
        super.init(size: size)
        self.scaleMode = .aspectFill
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.08, green: 0.28, blue: 0.46, alpha: 1.0)
        physicsWorld.gravity = .zero
        physicsWorld.contactDelegate = self

        addChild(worldNode)
        vfx = VFXManager(scene: self)
        environmentScroller = EnvironmentScroller(worldNode: worldNode, level: bundle.level, enemiesCatalog: bundle.enemies)
        weaponSystem = WeaponSystem(config: bundle.weapons)
        waveSpawner = WaveSpawner(level: bundle.level, catalog: bundle.enemies)
        itemDropSystem = ItemDropSystem(limits: bundle.gameConfig.pickups.stageLimits)

        impactLight.prepare()
        impactMedium.prepare()
        impactHeavy.prepare()

        prepareTitleScreen()
    }

    /// Runs live ocean & cloud backdrop with zero combat until player taps Start on the title screen.
    func prepareTitleScreen() {
        removeAllActions()
        stopUltraCannon(animated: false)
        ArcadeAudioEngine.shared.stopBGM()
        worldNode.removeAllChildren()
        worldNode.position = .zero

        enemies.removeAll()
        coastalTargets.removeAll()
        playerProjectiles.removeAll()
        enemyProjectiles.removeAll()
        pickups.removeAll()
        boss = nil

        lastUpdateTime = 0
        stageTime = 0
        bossWarningTimer = 0
        introTimer = 0
        isBombActive = false
        activeTouch = nil
        isPaused = false

        selectedAircraft = bundle.aircraft.definition(for: gameState.selectedAircraftId)
        gameState.reset(with: bundle, selectedAircraftId: selectedAircraft.id, initialPhase: .title)
        environmentScroller.setup(sceneSize: size)
        weaponSystem.reset()
        waveSpawner.reset()
        itemDropSystem.reset()

        let pCfg = bundle.gameConfig.player
        player = PlayerNode(config: pCfg, aircraft: selectedAircraft)
        let startX = size.width * CGFloat(pCfg.startPositionNormalized.x)
        let startY = size.height * CGFloat(pCfg.startPositionNormalized.y)
        player.position = CGPoint(x: startX, y: startY)
        player.isHidden = true
        targetPlayerPosition = CGPoint(x: startX, y: startY)
        worldNode.addChild(player)
    }

    func beginMission(aircraftId: String? = nil) {
        ArcadeAudioEngine.shared.prepareIfNeeded()
        startNewStage(aircraftId: aircraftId)
    }

    func startNewStage(aircraftId: String? = nil) {
        removeAllActions()
        stopUltraCannon(animated: false)
        worldNode.removeAllChildren()
        worldNode.position = .zero

        enemies.removeAll()
        coastalTargets.removeAll()
        playerProjectiles.removeAll()
        enemyProjectiles.removeAll()
        pickups.removeAll()
        boss = nil

        lastUpdateTime = 0
        stageTime = 0
        bossWarningTimer = 0
        introTimer = 1.05
        isBombActive = false
        activeTouch = nil
        isPaused = false

        let targetAircraftId = aircraftId ?? selectedAircraft.id
        selectedAircraft = bundle.aircraft.definition(for: targetAircraftId)
        gameState.reset(with: bundle, selectedAircraftId: selectedAircraft.id, initialPhase: .intro)
        environmentScroller.setup(sceneSize: size)
        weaponSystem.reset()
        waveSpawner.reset()
        itemDropSystem.reset()

        let pCfg = bundle.gameConfig.player
        player = PlayerNode(config: pCfg, aircraft: selectedAircraft)
        let startX = size.width * CGFloat(pCfg.startPositionNormalized.x)
        let startY = size.height * CGFloat(pCfg.startPositionNormalized.y)
        player.position = CGPoint(x: startX, y: -40)
        targetPlayerPosition = CGPoint(x: startX, y: startY)
        worldNode.addChild(player)

        // Start or restart looping stage BGM cleanly from 0:00
        ArcadeAudioEngine.shared.startBGMFromBeginning()

        vfx.spawnFloatingText(
            "\(bundle.level.title): \(bundle.level.subtitle)",
            at: CGPoint(x: size.width * 0.5, y: size.height * 0.56),
            color: .white,
            fontSize: 20
        )
    }

    func setGamePaused(_ paused: Bool) {
        isPaused = paused
        gameState.isPaused = paused
        if paused {
            ArcadeAudioEngine.shared.pauseBGM()
        } else {
            lastUpdateTime = 0
            if isGameplayControllable {
                ArcadeAudioEngine.shared.resumeBGM()
            }
        }
    }

    // MARK: - Touch Controls (Full-Screen Single-Finger Drag with Offset)

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isPaused, isGameplayControllable else { return }
        if activeTouch == nil, let touch = touches.first {
            activeTouch = touch
            updateTargetPosition(from: touch)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isPaused, isGameplayControllable else { return }
        if let active = activeTouch, touches.contains(active) {
            updateTargetPosition(from: active)
        } else if activeTouch == nil, let touch = touches.first {
            activeTouch = touch
            updateTargetPosition(from: touch)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let active = activeTouch, touches.contains(active) {
            activeTouch = nil
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let active = activeTouch, touches.contains(active) {
            activeTouch = nil
        }
    }

    private var isGameplayControllable: Bool {
        switch gameState.phase {
        case .intro, .playing, .bossWarning, .bossBattle:
            return true
        case .title, .bossDefeated, .stageClear, .gameOver:
            return false
        }
    }

    private func updateTargetPosition(from touch: UITouch) {
        let loc = touch.location(in: self)
        let offsetY = CGFloat(bundle.gameConfig.player.touchOffsetY)
        targetPlayerPosition = CGPoint(x: loc.x, y: loc.y + offsetY)
    }

    // MARK: - Bomb Mechanic (Screen-Clearing Shockwave)

    func triggerBomb() {
        guard !isPaused,
              !isBombActive,
              gameState.bombCount > 0,
              (gameState.phase == .playing || gameState.phase == .bossWarning || gameState.phase == .bossBattle) else {
            return
        }

        let bombCfg = bundle.gameConfig.bomb
        isBombActive = true
        gameState.bombCount -= 1

        player.activateInvulnerability(duration: bombCfg.invulnerabilityDuration, showShield: true)
        vfx.spawnBombShockwave(at: player.position, duration: bombCfg.shockwaveDuration)
        vfx.shakeCamera(worldNode: worldNode, intensity: 12.0, duration: 0.45)
        ArcadeAudioEngine.shared.play(.bombBlast)
        impactHeavy.impactOccurred()

        // 1. Clear all active enemy projectiles (including SAM homing missiles & heavy cannon shells)
        for bullet in enemyProjectiles {
            vfx.spawnBulletCancelSpark(at: bullet.position)
            bullet.removeFromParent()
        }
        enemyProjectiles.removeAll()

        // 2. Instant kill small enemies, heavy damage medium enemies
        let currentEnemies = enemies
        for enemy in currentEnemies where !enemy.isDead {
            let dmg = (enemy.definition.tier == .small) ? bombCfg.smallEnemyDamage : bombCfg.mediumEnemyDamage
            if enemy.applyDamage(dmg) {
                handleEnemyDestroyed(enemy)
            }
        }
        enemies.removeAll { $0.isDead }

        // 3. Heavy damage to destructible coastal targets, turrets, and patrol boats
        for target in coastalTargets where target.definition.destructible && !target.isDestroyed {
            if target.applyDamage(bombCfg.mediumEnemyDamage) {
                handleCoastalTargetDestroyed(target)
            }
        }

        // 4. Deal 15%-20% max HP damage to Boss Titan if active
        if let activeBoss = boss, !activeBoss.isEntering, !activeBoss.isDefeated {
            let bossDamage = Int(round(Double(activeBoss.definition.maxHP) * bombCfg.bossDamagePercent))
            damageBoss(bossDamage)
        }

        run(SKAction.sequence([
            SKAction.wait(forDuration: bombCfg.shockwaveDuration),
            SKAction.run { [weak self] in self?.isBombActive = false }
        ]))
    }

    // MARK: - ULTRA CANNON Ultimate (3.0s Real-Time Tracking Energy Beam)

    func triggerUltraCannon() {
        guard !isPaused,
              gameState.isUltraCannonReady,
              (gameState.phase == .playing || gameState.phase == .bossWarning || gameState.phase == .bossBattle) else {
            return
        }

        let cfg = bundle.gameConfig.ultraCannon
        gameState.consumeUltraCharge()
        gameState.isUltraCannonActive = true
        gameState.ultraRemainingFraction = 1.0

        ultraTimeRemaining = cfg.duration
        ultraDamageTickTimer = 0.0
        ultraAudioPulseTimer = 0.90

        stopUltraCannonBeamVisualOnly(animated: false)
        let beam = UltraCannonBeamNode(beamWidth: CGFloat(cfg.beamWidth), sceneHeight: size.height)
        beam.position = CGPoint(x: player.position.x, y: player.position.y + player.noseOffsetY)
        worldNode.addChild(beam)
        ultraBeamNode = beam

        vfx.shakeCamera(worldNode: worldNode, intensity: 10.5, duration: 0.36)
        vfx.spawnFloatingText(
            "ULTRA CANNON!",
            at: CGPoint(x: player.position.x, y: player.position.y + 72),
            color: UIColor(red: 1.0, green: 0.90, blue: 0.30, alpha: 1.0),
            fontSize: 18
        )
        ArcadeAudioEngine.shared.play(.ultraCannon)
        impactHeavy.impactOccurred()
    }

    private func awardUltraCharge(_ amount: Int) {
        guard amount > 0, !gameState.isUltraCannonActive else { return }
        let wasReady = gameState.isUltraCannonReady
        gameState.addUltraCharge(amount)
        if !wasReady && gameState.isUltraCannonReady {
            ArcadeAudioEngine.shared.play(.ultraReady)
            vfx.spawnFloatingText(
                "ULTRA CANNON READY!",
                at: CGPoint(x: size.width * 0.5, y: size.height * 0.34),
                color: UIColor(red: 1.0, green: 0.88, blue: 0.24, alpha: 1.0),
                fontSize: 17
            )
            notificationHaptic.notificationOccurred(.success)
        }
    }

    private func stopUltraCannonBeamVisualOnly(animated: Bool) {
        if let beam = ultraBeamNode {
            if animated {
                beam.shutdownAndRemove()
            } else {
                beam.removeFromParent()
            }
            ultraBeamNode = nil
        }
    }

    private func stopUltraCannon(animated: Bool) {
        stopUltraCannonBeamVisualOnly(animated: animated)
        ultraTimeRemaining = 0
        ultraDamageTickTimer = 0
        ultraAudioPulseTimer = 0
        if gameState.isUltraCannonActive {
            gameState.isUltraCannonActive = false
            gameState.ultraRemainingFraction = 0.0
        }
    }

    private func updateUltraCannon(dt: TimeInterval) {
        guard gameState.isUltraCannonActive else { return }

        guard isGameplayControllable else {
            stopUltraCannon(animated: true)
            return
        }

        let cfg = bundle.gameConfig.ultraCannon
        ultraTimeRemaining -= dt
        gameState.ultraRemainingFraction = max(0.0, min(1.0, ultraTimeRemaining / max(0.01, cfg.duration)))

        let noseY = player.position.y + player.noseOffsetY
        let beamX = player.position.x
        ultraBeamNode?.position = CGPoint(x: beamX, y: noseY)
        ultraBeamNode?.update(dt: dt, scrollSpeed: CGFloat(cfg.scrollSpeed))

        // Sustain booming laser energy roar across full 3.0s sweep
        ultraAudioPulseTimer -= dt
        if ultraAudioPulseTimer <= 0 && ultraTimeRemaining > 0.25 {
            ultraAudioPulseTimer = 0.90
            ArcadeAudioEngine.shared.play(.ultraCannon)
            impactLight.impactOccurred()
        }

        // Continuous high-damage corridor tick along beam width
        ultraDamageTickTimer -= dt
        if ultraDamageTickTimer <= 0 {
            ultraDamageTickTimer = max(0.05, cfg.damageTickInterval)
            let beamHalfW = CGFloat(cfg.beamWidth) * 0.5

            // 1. Enemies inside vertical beam corridor
            let activeEnemies = enemies
            for enemy in activeEnemies where !enemy.isDead {
                let halfW = enemy.size.width * 0.42
                if enemy.position.y + enemy.size.height * 0.4 >= noseY && abs(enemy.position.x - beamX) <= (beamHalfW + halfW) {
                    vfx.spawnUltraImpact(at: enemy.position, scale: 0.72)
                    if enemy.applyDamage(cfg.damagePerTickEnemy) {
                        handleEnemyDestroyed(enemy)
                    }
                }
            }
            enemies.removeAll { $0.isDead }

            // 2. Destructible coastal turrets, buildings, & patrol boats inside beam corridor
            for target in coastalTargets where target.definition.destructible && !target.isDestroyed {
                let halfW = target.size.width * 0.42
                if target.position.y + target.size.height * 0.4 >= noseY && abs(target.position.x - beamX) <= (beamHalfW + halfW) {
                    vfx.spawnUltraImpact(at: target.position, scale: 0.80)
                    if target.applyDamage(cfg.damagePerTickEnemy) {
                        handleCoastalTargetDestroyed(target)
                    }
                }
            }

            // 3. Stage 1 Boss Titan inside beam corridor
            if let activeBoss = boss, !activeBoss.isEntering, !activeBoss.isDefeated {
                let bossHalfW = CGFloat(activeBoss.definition.hitboxWidth) * 0.5
                if activeBoss.position.y + activeBoss.size.height * 0.35 >= noseY && abs(activeBoss.position.x - beamX) <= (beamHalfW + bossHalfW) {
                    let impactPoint = CGPoint(
                        x: max(activeBoss.position.x - bossHalfW * 0.8, min(activeBoss.position.x + bossHalfW * 0.8, beamX)),
                        y: activeBoss.position.y - activeBoss.size.height * 0.16
                    )
                    vfx.spawnUltraImpact(at: impactPoint, scale: 1.08)
                    damageBoss(cfg.damagePerTickBoss)
                }
            }
        }

        if ultraTimeRemaining <= 0 {
            stopUltraCannon(animated: true)
        }
    }

    // MARK: - Main Game Loop

    override func update(_ currentTime: TimeInterval) {
        if lastUpdateTime == 0 {
            lastUpdateTime = currentTime
            return
        }
        let dt = min(1.0 / 24.0, max(0.0, currentTime - lastUpdateTime))
        lastUpdateTime = currentTime

        guard !isPaused else { return }

        // Keep ocean and parallax clouds scrolling smoothly behind title screen & gameplay
        let envTime = (gameState.phase == .title) ? -1.0 : stageTime
        environmentScroller.update(dt: dt, stageTime: envTime, sceneSize: size) { [weak self] structure in
            self?.coastalTargets.append(structure)
        }

        if gameState.phase == .title {
            return
        }

        let pCfg = bundle.gameConfig.player
        let playBounds = CGRect(
            x: CGFloat(pCfg.screenMarginX),
            y: CGFloat(pCfg.screenMarginBottom),
            width: max(40, size.width - CGFloat(pCfg.screenMarginX) * 2),
            height: max(80, size.height - CGFloat(pCfg.screenMarginBottom) - CGFloat(pCfg.screenMarginTop))
        )

        if isGameplayControllable {
            player.update(dt: dt, targetPosition: targetPlayerPosition, bounds: playBounds)
        }

        updateUltraCannon(dt: dt)

        switch gameState.phase {
        case .title:
            break

        case .intro:
            introTimer -= dt
            if introTimer <= 0 {
                gameState.phase = .playing
            }

        case .playing:
            stageTime += dt
            waveSpawner.update(stageTime: stageTime, sceneSize: size) { [weak self] enemy in
                self?.worldNode.addChild(enemy)
                self?.enemies.append(enemy)
            }
            updatePlayerWeapons(dt: dt)

            if stageTime >= bundle.level.bossTriggerTime {
                beginBossWarning()
            }

        case .bossWarning:
            bossWarningTimer -= dt
            updatePlayerWeapons(dt: dt)
            if bossWarningTimer <= 0 {
                spawnBoss()
            }

        case .bossBattle:
            updatePlayerWeapons(dt: dt)
            updateBoss(dt: dt)

        case .bossDefeated, .stageClear, .gameOver:
            break
        }

        updateEnemies(dt: dt)
        updateCoastalTargets(dt: dt)
        updateProjectiles(dt: dt)
        updatePickups(dt: dt)
    }

    private func updatePlayerWeapons(dt: TimeInterval) {
        weaponSystem.update(
            dt: dt,
            level: gameState.weaponLevel,
            aircraft: selectedAircraft,
            playerPosition: player.position,
            onSpawnBullet: { [weak self] bullet in
                guard let self else { return }
                self.worldNode.addChild(bullet)
                self.playerProjectiles.append(bullet)
            },
            onCannonFired: {
                ArcadeAudioEngine.shared.play(.playerShot)
            },
            onMissileFired: {
                ArcadeAudioEngine.shared.play(.missileLaunch)
            }
        )
    }

    private func updateEnemies(dt: TimeInterval) {
        enemies.removeAll { enemy in
            if enemy.isDead {
                return true
            }
            let offScreen = enemy.update(
                dt: dt,
                sceneSize: size,
                playerPosition: player.position,
                onFireBullet: { [weak self] origin, velocity, sprite, bulletSize in
                    self?.spawnEnemyBullet(at: origin, velocity: velocity, sprite: sprite, bulletSize: bulletSize)
                }
            )
            if offScreen {
                enemy.removeFromParent()
                return true
            }
            return false
        }
    }

    private func updateCoastalTargets(dt: TimeInterval) {
        let scrollSpeed = CGFloat(bundle.level.scrollSpeed)
        coastalTargets.removeAll { target in
            if target.parent == nil { return true }
            let offScreen = target.update(
                dt: dt,
                scrollSpeed: scrollSpeed,
                sceneSize: size,
                playerPosition: player.position,
                onFire: { [weak self] payload in
                    guard let self else { return }
                    if let sfx = payload.soundEffect {
                        ArcadeAudioEngine.shared.play(sfx)
                    }
                    self.spawnEnemyBullet(
                        at: payload.origin,
                        velocity: payload.velocity,
                        sprite: payload.sprite,
                        bulletSize: payload.bulletSize,
                        isHomingSAM: payload.isHomingSAM
                    )
                }
            )
            if offScreen {
                target.removeFromParent()
                return true
            }
            return false
        }
    }

    private func updateBoss(dt: TimeInterval) {
        guard let activeBoss = boss, !activeBoss.isDefeated else { return }
        activeBoss.update(
            dt: dt,
            sceneSize: size,
            playerPosition: player.position,
            onFireBullet: { [weak self] origin, velocity, sprite, bulletSize in
                self?.spawnEnemyBullet(at: origin, velocity: velocity, sprite: sprite, bulletSize: bulletSize)
            },
            onSpawnDrone: { [weak self] spawnPos in
                guard let self, let droneDef = self.bundle.enemies.enemies[activeBoss.definition.phase2.droneType] else { return }
                let drone = EnemyNode(
                    definition: droneDef,
                    spawnPosition: spawnPos,
                    pattern: "sine",
                    guaranteedDrop: nil,
                    sceneHeight: self.size.height
                )
                self.worldNode.addChild(drone)
                self.enemies.append(drone)
            },
            onSpawnSmoke: { [weak self] pos in
                self?.vfx.spawnDamageSmoke(at: pos)
            },
            onLaserFired: { [weak self] in
                guard let self else { return }
                ArcadeAudioEngine.shared.play(.laserBeam)
                self.vfx.shakeCamera(worldNode: self.worldNode, intensity: 6.5, duration: 0.35)
            }
        )
    }

    private func updateProjectiles(dt: TimeInterval) {
        let highestHPTargetPos = findBestHomingTarget()

        playerProjectiles.removeAll { projectile in
            if projectile.parent == nil { return true }
            let remove = projectile.update(
                dt: dt,
                sceneSize: size,
                homingTarget: projectile.isHoming ? highestHPTargetPos : nil,
                onSpawnMissileTrail: { [weak self] pos, isEnemySAM in
                    self?.vfx.spawnMissileTrail(at: pos, isEnemySAM: isEnemySAM)
                }
            )
            if remove {
                projectile.removeFromParent()
                return true
            }
            return false
        }

        enemyProjectiles.removeAll { projectile in
            if projectile.parent == nil { return true }
            let remove = projectile.update(
                dt: dt,
                sceneSize: size,
                homingTarget: projectile.isHoming ? player.position : nil,
                onSpawnMissileTrail: { [weak self] pos, isEnemySAM in
                    self?.vfx.spawnMissileTrail(at: pos, isEnemySAM: isEnemySAM)
                }
            )
            if remove {
                projectile.removeFromParent()
                return true
            }
            return false
        }
    }

    private func updatePickups(dt: TimeInterval) {
        pickups.removeAll { pickup in
            let result = pickup.update(dt: dt, playerPosition: player.position, sceneHeight: size.height)
            switch result {
            case .active:
                return false
            case .collected:
                handlePickupCollected(pickup)
                pickup.removeFromParent()
                return true
            case .expired:
                pickup.removeFromParent()
                return true
            }
        }
    }

    /// Selects the highest-HP living target on screen (prioritizing Boss Titan) for LV.4 homing missiles.
    private func findBestHomingTarget() -> CGPoint? {
        if let activeBoss = boss, !activeBoss.isDefeated, !activeBoss.isEntering {
            return activeBoss.position
        }

        var bestPos: CGPoint?
        var bestHP = -1
        for enemy in enemies where !enemy.isDead && enemy.position.y < size.height && enemy.position.y > 0 {
            if enemy.hp > bestHP {
                bestHP = enemy.hp
                bestPos = enemy.position
            }
        }

        if bestPos == nil {
            for target in coastalTargets where target.definition.destructible && !target.isDestroyed && target.position.y < size.height && target.position.y > 40 {
                if target.hp > bestHP {
                    bestHP = target.hp
                    bestPos = target.position
                }
            }
        }
        return bestPos
    }

    private func spawnEnemyBullet(
        at position: CGPoint,
        velocity: CGVector,
        sprite: String,
        bulletSize: CGFloat,
        isHomingSAM: Bool = false
    ) {
        let aspect: CGFloat
        switch sprite {
        case "enemy_bullet_orb":
            aspect = 1.0
        case "enemy_sam_missile":
            aspect = 2.05
        case "enemy_cannon_shell":
            aspect = 1.80
        default:
            aspect = 1.38
        }

        let bullet = ProjectileNode(
            textureName: sprite,
            size: CGSize(width: bulletSize, height: bulletSize * aspect),
            position: position,
            velocity: velocity,
            damage: bundle.gameConfig.damage.enemyBullet,
            isPlayerProjectile: false,
            isHoming: isHomingSAM,
            turnRateDegreesPerSecond: isHomingSAM ? 66.0 : 0.0,
            maxHomingDuration: isHomingSAM ? 2.5 : 0.0
        )
        worldNode.addChild(bullet)
        enemyProjectiles.append(bullet)
    }

    // MARK: - Boss Encounter Lifecycle

    private func beginBossWarning() {
        gameState.phase = .bossWarning
        bossWarningTimer = bundle.level.bossWarningDuration
        ArcadeAudioEngine.shared.play(.bossWarning)
        notificationHaptic.notificationOccurred(.warning)
    }

    private func spawnBoss() {
        guard let bossDef = bundle.enemies.bosses[bundle.level.bossId] else { return }
        let titan = BossNode(definition: bossDef, sceneSize: size)
        worldNode.addChild(titan)
        boss = titan

        gameState.bossName = bossDef.shortName
        gameState.bossCodeName = bossDef.codeName
        gameState.bossMaxHP = bossDef.maxHP
        gameState.bossHP = bossDef.maxHP
        gameState.bossIsPhase2 = false
        gameState.bossActive = true
        gameState.phase = .bossBattle
    }

    private func damageBoss(_ amount: Int) {
        guard let activeBoss = boss, !activeBoss.isDefeated, !activeBoss.isEntering else { return }
        let outcome = activeBoss.applyDamage(amount)
        gameState.bossHP = activeBoss.hp

        if outcome.enteredPhase2 {
            gameState.bossIsPhase2 = true
            vfx.spawnExplosion(at: activeBoss.position, style: .heavy, scale: 1.15)
            vfx.shakeCamera(worldNode: worldNode, intensity: 10.0, duration: 0.4)
            vfx.spawnFloatingText("CORE EXPOSED!", at: CGPoint(x: activeBoss.position.x, y: activeBoss.position.y - 36), color: UIColor(red: 1.0, green: 0.42, blue: 0.16, alpha: 1.0), fontSize: 18)
            ArcadeAudioEngine.shared.play(.explosionLarge)
            impactHeavy.impactOccurred()
        }

        if outcome.defeated {
            triggerBossChainExplosion(activeBoss)
        }
    }

    private func triggerBossChainExplosion(_ defeatedBoss: BossNode) {
        stopUltraCannon(animated: true)
        gameState.phase = .bossDefeated
        gameState.addScore(defeatedBoss.definition.score)
        gameState.kills += 1

        for bullet in enemyProjectiles {
            vfx.spawnBulletCancelSpark(at: bullet.position)
            bullet.removeFromParent()
        }
        enemyProjectiles.removeAll()
        for enemy in enemies where !enemy.isDead {
            vfx.spawnExplosion(at: enemy.position, style: .light, scale: 1.0)
            enemy.removeFromParent()
        }
        enemies.removeAll()

        let bossPos = defeatedBoss.position
        let bossSize = defeatedBoss.size
        var sequence: [SKAction] = []

        for i in 0..<8 {
            sequence.append(SKAction.run { [weak self] in
                guard let self else { return }
                let rx = CGFloat.random(in: -bossSize.width * 0.36...bossSize.width * 0.36)
                let ry = CGFloat.random(in: -bossSize.height * 0.32...bossSize.height * 0.32)
                let style: VFXManager.ExplosionStyle = (i % 2 == 0) ? .heavy : .medium
                self.vfx.spawnExplosion(at: CGPoint(x: bossPos.x + rx, y: bossPos.y + ry), style: style, scale: CGFloat.random(in: 0.85...1.25))
                self.vfx.shakeCamera(worldNode: self.worldNode, intensity: 9.0, duration: 0.18)
                ArcadeAudioEngine.shared.play(i % 2 == 0 ? .explosionLarge : .explosionSmall)
                self.impactMedium.impactOccurred()
            })
            sequence.append(SKAction.wait(forDuration: 0.17))
        }

        sequence.append(SKAction.run { [weak self, weak defeatedBoss] in
            guard let self else { return }
            self.vfx.spawnBombShockwave(at: bossPos, duration: 0.72)
            self.vfx.spawnExplosion(at: bossPos, style: .heavy, scale: 2.15)
            self.vfx.shakeCamera(worldNode: self.worldNode, intensity: 15.0, duration: 0.52)
            defeatedBoss?.removeFromParent()
            self.boss = nil
            self.gameState.bossActive = false
            ArcadeAudioEngine.shared.stopBGM()
            ArcadeAudioEngine.shared.play(.stageClear)
            self.notificationHaptic.notificationOccurred(.success)
        })
        sequence.append(SKAction.wait(forDuration: 0.90))
        sequence.append(SKAction.run { [weak self] in
            guard let self else { return }
            self.gameState.finalizeStageClear(hpBonusMultiplier: self.bundle.gameConfig.scoring.remainingHPBonusMultiplier)
        })

        run(SKAction.sequence(sequence))
    }

    // MARK: - Physics Contact Handling

    func didBegin(_ contact: SKPhysicsContact) {
        let maskA = contact.bodyA.categoryBitMask
        let maskB = contact.bodyB.categoryBitMask
        let combined = maskA | maskB

        if combined == (PhysicsCategory.playerBullet | PhysicsCategory.enemy) {
            let bullet = (maskA == PhysicsCategory.playerBullet ? contact.bodyA.node : contact.bodyB.node) as? ProjectileNode
            let enemy = (maskA == PhysicsCategory.enemy ? contact.bodyA.node : contact.bodyB.node) as? EnemyNode
            if let bullet, let enemy, bullet.parent != nil, !enemy.isDead {
                let hitPos = bullet.position
                bullet.removeFromParent()
                vfx.spawnHitSpark(at: hitPos)
                if enemy.applyDamage(bullet.damage) {
                    handleEnemyDestroyed(enemy)
                } else {
                    ArcadeAudioEngine.shared.play(.enemyHit)
                }
                applyBurstMissileSplashIfNeeded(bullet: bullet, at: hitPos, excludingEnemy: enemy, excludingCoastal: nil)
            }
            return
        }

        if combined == (PhysicsCategory.playerBullet | PhysicsCategory.coastalTarget) {
            let bullet = (maskA == PhysicsCategory.playerBullet ? contact.bodyA.node : contact.bodyB.node) as? ProjectileNode
            let target = (maskA == PhysicsCategory.coastalTarget ? contact.bodyA.node : contact.bodyB.node) as? CoastalStructureNode
            if let bullet, let target, bullet.parent != nil, !target.isDestroyed {
                let hitPos = bullet.position
                bullet.removeFromParent()
                vfx.spawnHitSpark(at: hitPos)
                if target.applyDamage(bullet.damage) {
                    handleCoastalTargetDestroyed(target)
                } else {
                    ArcadeAudioEngine.shared.play(.enemyHit)
                }
                applyBurstMissileSplashIfNeeded(bullet: bullet, at: hitPos, excludingEnemy: nil, excludingCoastal: target)
            }
            return
        }

        if combined == (PhysicsCategory.playerBullet | PhysicsCategory.boss) {
            let bullet = (maskA == PhysicsCategory.playerBullet ? contact.bodyA.node : contact.bodyB.node) as? ProjectileNode
            if let bullet, bullet.parent != nil {
                let hitPos = bullet.position
                bullet.removeFromParent()
                vfx.spawnHitSpark(at: hitPos)
                ArcadeAudioEngine.shared.play(.enemyHit)
                damageBoss(bullet.damageAgainstBoss)
                applyBurstMissileSplashIfNeeded(bullet: bullet, at: hitPos, excludingEnemy: nil, excludingCoastal: nil)
            }
            return
        }

        if combined == (PhysicsCategory.player | PhysicsCategory.enemyBullet) {
            let bullet = (maskA == PhysicsCategory.enemyBullet ? contact.bodyA.node : contact.bodyB.node) as? ProjectileNode
            if let bullet, bullet.parent != nil {
                bullet.removeFromParent()
                applyPlayerDamage(bundle.gameConfig.damage.enemyBullet)
            }
            return
        }

        if combined == (PhysicsCategory.player | PhysicsCategory.enemy) {
            let enemy = (maskA == PhysicsCategory.enemy ? contact.bodyA.node : contact.bodyB.node) as? EnemyNode
            if let enemy, !enemy.isDead {
                applyPlayerDamage(bundle.gameConfig.damage.enemyCollision)
                if enemy.definition.tier == .small, enemy.applyDamage(enemy.hp) {
                    handleEnemyDestroyed(enemy)
                }
            }
            return
        }

        if combined == (PhysicsCategory.player | PhysicsCategory.boss)
            || combined == (PhysicsCategory.player | PhysicsCategory.bossLaser) {
            applyPlayerDamage(bundle.gameConfig.damage.bossBodyOrLaser)
        }
    }

    /// Heavy Bomber explosive burst missiles detonate with AoE splash damage on impact.
    private func applyBurstMissileSplashIfNeeded(
        bullet: ProjectileNode,
        at hitPos: CGPoint,
        excludingEnemy: EnemyNode?,
        excludingCoastal: CoastalStructureNode?
    ) {
        guard bullet.splashRadius > 0 else { return }
        vfx.spawnExplosion(at: hitPos, style: .medium, scale: 0.78)
        ArcadeAudioEngine.shared.play(.explosionSmall)

        let splashDmg = max(1, Int(round(Double(bullet.damage) * 0.55)))
        let activeEnemies = enemies
        for other in activeEnemies where other !== excludingEnemy && !other.isDead {
            if hypot(other.position.x - hitPos.x, other.position.y - hitPos.y) <= bullet.splashRadius {
                if other.applyDamage(splashDmg) {
                    handleEnemyDestroyed(other)
                }
            }
        }
        for other in coastalTargets where other !== excludingCoastal && other.definition.destructible && !other.isDestroyed {
            if hypot(other.position.x - hitPos.x, other.position.y - hitPos.y) <= bullet.splashRadius {
                if other.applyDamage(splashDmg) {
                    handleCoastalTargetDestroyed(other)
                }
            }
        }
    }

    // MARK: - Destruction, Pickups & Player Damage

    private func currentDropSnapshot() -> ItemDropSystem.PlayerSnapshot {
        var activePower = 0
        var activeBomb = 0
        var activeHealth = 0
        for p in pickups where p.parent != nil {
            switch p.kind {
            case .power: activePower += 1
            case .bomb: activeBomb += 1
            case .health: activeHealth += 1
            case .coin: break
            }
        }
        return ItemDropSystem.PlayerSnapshot(
            weaponLevel: gameState.weaponLevel,
            maxWeaponLevel: bundle.weapons.maxLevel,
            bombCount: gameState.bombCount,
            maxBombCount: gameState.maxBombCount,
            hp: gameState.hp,
            maxHP: gameState.maxHP,
            activePowerPickups: activePower,
            activeBombPickups: activeBomb,
            activeHealthPickups: activeHealth
        )
    }

    private func handleEnemyDestroyed(_ enemy: EnemyNode) {
        let pos = enemy.position
        let expStyle: VFXManager.ExplosionStyle
        let expScale: CGFloat
        let playLargeSound: Bool

        switch enemy.definition.id {
        case "swift_drone", "stealth_dart":
            expStyle = .light
            expScale = 1.0
            playLargeSound = false
        case "red_interceptor":
            expStyle = .medium
            expScale = 0.88
            playLargeSound = false
        case "tactical_helicopter", "heavy_gunship":
            expStyle = .medium
            expScale = 1.12
            playLargeSound = true
        case "twin_prop_bomber":
            expStyle = .heavy
            expScale = 1.08
            playLargeSound = true
        default:
            expStyle = (enemy.definition.tier == .medium) ? .medium : .light
            expScale = 1.0
            playLargeSound = (enemy.definition.tier == .medium)
        }

        vfx.spawnExplosion(at: pos, style: expStyle, scale: expScale)
        vfx.spawnFloatingText("+\(enemy.definition.score)", at: pos, color: .white, fontSize: 13)
        ArcadeAudioEngine.shared.play(playLargeSound ? .explosionLarge : .explosionSmall)
        if expStyle == .heavy {
            vfx.shakeCamera(worldNode: worldNode, intensity: 6.5, duration: 0.22)
            impactMedium.impactOccurred()
        } else if playLargeSound {
            vfx.shakeCamera(worldNode: worldNode, intensity: 4.5, duration: 0.16)
            impactLight.impactOccurred()
        }

        gameState.addScore(enemy.definition.score)
        gameState.kills += 1
        awardUltraCharge(bundle.gameConfig.ultraCannon.enemyChargeWeight)

        if let dropKind = itemDropSystem.resolveEnemyDrop(
            guaranteed: enemy.guaranteedDrop,
            dropChance: enemy.definition.dropChance,
            weights: enemy.definition.dropWeights,
            snapshot: currentDropSnapshot()
        ) {
            spawnPickup(kind: dropKind, at: pos)
        }

        enemy.removeFromParent()
    }

    private func handleCoastalTargetDestroyed(_ target: CoastalStructureNode) {
        let pos = target.position
        gameState.addScore(target.definition.score)
        gameState.kills += 1
        if target.definition.attackType != nil || target.definition.fireInterval > 0 {
            awardUltraCharge(bundle.gameConfig.ultraCannon.turretChargeWeight)
        }

        switch target.definition.deathEffect {
        case "coin_shower":
            // Command Tower: ground detonation + massive coin fountain!
            vfx.spawnExplosion(at: pos, style: .ground, scale: 1.25)
            vfx.spawnFloatingText("JACKPOT +\(target.definition.score)", at: pos, color: UIColor(red: 1.0, green: 0.90, blue: 0.25, alpha: 1.0), fontSize: 15)
            vfx.shakeCamera(worldNode: worldNode, intensity: 6.5, duration: 0.22)
            ArcadeAudioEngine.shared.play(.explosionLarge)
            impactMedium.impactOccurred()

            for i in 0..<6 {
                let angle = (2.0 * .pi / 6.0) * CGFloat(i) + CGFloat.random(in: -0.2...0.2)
                let offset = CGPoint(x: cos(angle) * CGFloat.random(in: 22...46), y: sin(angle) * CGFloat.random(in: 18...40))
                spawnPickup(kind: .coin, at: CGPoint(x: pos.x + offset.x, y: pos.y + offset.y))
            }

        case "chain_detonation":
            // Munitions Depot & Fuel Tanks: massive ground chain blast with splash damage!
            vfx.spawnChainDetonation(at: pos, worldNode: worldNode)
            vfx.spawnFloatingText("CHAIN BLAST +\(target.definition.score)", at: pos, color: UIColor(red: 1.0, green: 0.62, blue: 0.18, alpha: 1.0), fontSize: 15)
            impactHeavy.impactOccurred()

            let splashRadius: CGFloat = 115.0
            for enemy in enemies where !enemy.isDead {
                if hypot(enemy.position.x - pos.x, enemy.position.y - pos.y) <= splashRadius {
                    if enemy.applyDamage(140) {
                        handleEnemyDestroyed(enemy)
                    }
                }
            }
            for other in coastalTargets where other !== target && other.definition.destructible && !other.isDestroyed {
                if hypot(other.position.x - pos.x, other.position.y - pos.y) <= splashRadius {
                    if other.applyDamage(120) {
                        handleCoastalTargetDestroyed(other)
                    }
                }
            }

            if let drop = itemDropSystem.resolveCoastalDrop(
                dropChance: target.definition.dropChance,
                preferPower: true,
                snapshot: currentDropSnapshot()
            ) {
                spawnPickup(kind: drop, at: pos)
            }

        case "electric_burst":
            // Power Station: vivid blue electric arc discharge + ground blast!
            vfx.spawnElectricExplosion(at: pos)
            vfx.spawnFloatingText("POWER OUT +\(target.definition.score)", at: pos, color: UIColor(red: 0.45, green: 0.92, blue: 1.0, alpha: 1.0), fontSize: 15)
            vfx.shakeCamera(worldNode: worldNode, intensity: 6.5, duration: 0.24)
            ArcadeAudioEngine.shared.play(.electricExplosion)
            impactMedium.impactOccurred()

            if let drop = itemDropSystem.resolveCoastalDrop(
                dropChance: target.definition.dropChance,
                snapshot: currentDropSnapshot()
            ) {
                spawnPickup(kind: drop, at: pos)
            }

        default:
            // Coastal turrets (AA Battery, Coastal Cannon, SAM Launcher), buildings & Patrol Boat
            let scale: CGFloat = (target.definition.id == "coastal_cannon" || target.definition.id == "sam_launcher") ? 1.25 : 1.08
            vfx.spawnExplosion(at: pos, style: .ground, scale: scale)
            vfx.spawnFloatingText("+\(target.definition.score)", at: pos, color: UIColor(red: 1.0, green: 0.85, blue: 0.35, alpha: 1.0), fontSize: 14)
            vfx.shakeCamera(worldNode: worldNode, intensity: 5.5, duration: 0.2)
            ArcadeAudioEngine.shared.play(.explosionLarge)
            impactMedium.impactOccurred()

            if let drop = itemDropSystem.resolveCoastalDrop(
                dropChance: target.definition.dropChance,
                snapshot: currentDropSnapshot()
            ) {
                spawnPickup(kind: drop, at: pos)
            }
        }
    }

    private func spawnPickup(kind: PickupKind, at position: CGPoint) {
        let pCfg = bundle.gameConfig.pickups
        let spriteName: String
        switch kind {
        case .power: spriteName = pCfg.sprites.power
        case .bomb: spriteName = pCfg.sprites.bomb
        case .health: spriteName = pCfg.sprites.health
        case .coin: spriteName = pCfg.sprites.coin
        }

        let node = PickupNode(
            kind: kind,
            spriteName: spriteName,
            size: CGFloat(pCfg.size),
            position: position,
            fallSpeed: pCfg.fallSpeed,
            magnetRadius: pCfg.magnetRadius
        )
        worldNode.addChild(node)
        pickups.append(node)
    }

    private func handlePickupCollected(_ pickup: PickupNode) {
        let pCfg = bundle.gameConfig.pickups
        let pos = pickup.position

        switch pickup.kind {
        case .power:
            if gameState.weaponLevel < bundle.weapons.maxLevel {
                gameState.weaponLevel += 1
                let nextWeapon = bundle.weapons.config(forLevel: gameState.weaponLevel)
                gameState.weaponName = nextWeapon.name
                vfx.spawnFloatingText("LV.\(gameState.weaponLevel) \(nextWeapon.name)!", at: pos, color: UIColor(red: 1.0, green: 0.86, blue: 0.22, alpha: 1.0), fontSize: 15)
                ArcadeAudioEngine.shared.play(.powerUp)
                impactMedium.impactOccurred()
            } else {
                gameState.addScore(pCfg.powerMaxLevelBonusScore)
                vfx.spawnFloatingText("MAX POWER +\(pCfg.powerMaxLevelBonusScore)", at: pos, color: UIColor(red: 1.0, green: 0.90, blue: 0.35, alpha: 1.0), fontSize: 14)
                ArcadeAudioEngine.shared.play(.pickup)
                impactLight.impactOccurred()
            }

        case .bomb:
            if gameState.bombCount < gameState.maxBombCount {
                gameState.bombCount += 1
                vfx.spawnFloatingText("BOMB +1", at: pos, color: UIColor(red: 1.0, green: 0.42, blue: 0.38, alpha: 1.0), fontSize: 15)
            } else {
                gameState.addScore(pCfg.bombFullBonusScore)
                vfx.spawnFloatingText("BOMB FULL +\(pCfg.bombFullBonusScore)", at: pos, color: UIColor(red: 1.0, green: 0.65, blue: 0.40, alpha: 1.0), fontSize: 14)
            }
            ArcadeAudioEngine.shared.play(.powerUp)
            impactLight.impactOccurred()

        case .health:
            let oldHP = gameState.hp
            gameState.hp = min(gameState.maxHP, gameState.hp + pCfg.healthRestoreAmount)
            let healed = gameState.hp - oldHP
            let msg = healed > 0 ? "HP +\(healed)" : "HP FULL +200"
            if healed == 0 { gameState.addScore(200) }
            vfx.spawnFloatingText(msg, at: pos, color: UIColor(red: 0.35, green: 0.96, blue: 0.50, alpha: 1.0), fontSize: 15)
            ArcadeAudioEngine.shared.play(.pickup)
            impactLight.impactOccurred()

        case .coin:
            gameState.addScore(pCfg.coinScore)
            vfx.spawnFloatingText("+\(pCfg.coinScore)", at: pos, color: UIColor(red: 1.0, green: 0.92, blue: 0.38, alpha: 1.0), fontSize: 14)
            ArcadeAudioEngine.shared.play(.pickup)
        }
    }

    private func applyPlayerDamage(_ amount: Int) {
        guard isGameplayControllable, !player.isInvulnerable else { return }

        gameState.hp = max(0, gameState.hp - amount)
        gameState.damageFlashCounter += 1
        player.flashHit()
        vfx.shakeCamera(worldNode: worldNode, intensity: 8.5, duration: 0.25)
        ArcadeAudioEngine.shared.play(.playerHit)
        impactHeavy.impactOccurred()

        if gameState.hp <= 0 {
            stopUltraCannon(animated: true)
            ArcadeAudioEngine.shared.stopBGM()
            vfx.spawnExplosion(at: player.position, style: .heavy, scale: 1.3)
            player.isHidden = true
            player.physicsBody = nil
            gameState.phase = .gameOver
            ArcadeAudioEngine.shared.play(.explosionLarge)
            notificationHaptic.notificationOccurred(.error)
        } else {
            player.activateInvulnerability(duration: bundle.gameConfig.player.hitInvulnerabilityDuration, showShield: false)
        }
    }
}
