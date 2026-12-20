import XCTest
@testable import ly_game_air

final class GameConfigTests: XCTestCase {

    func testStage1BundleLoadsSuccessfully() throws {
        let loader = ConfigLoader(bundle: Bundle(for: GameScene.self))
        let bundle = try loader.loadStageBundle(levelFile: "level_01")

        // Verify Player & Combat specs
        XCTAssertEqual(bundle.gameConfig.player.maxHP, 100)
        XCTAssertEqual(bundle.gameConfig.player.hitboxWidth, 6.0)
        XCTAssertEqual(bundle.gameConfig.player.hitboxHeight, 6.0)
        XCTAssertEqual(bundle.gameConfig.damage.enemyBullet, 20)
        XCTAssertEqual(bundle.gameConfig.damage.enemyCollision, 25)
        XCTAssertEqual(bundle.gameConfig.damage.bossBodyOrLaser, 30)
        XCTAssertEqual(bundle.gameConfig.bomb.startingCount, 2)
        XCTAssertEqual(bundle.gameConfig.bomb.maxCount, 3)

        // Verify LV.3 / LV.4 narrowed fan spread covers <= 65% of screen width at mid-upper screen
        let canvasW = bundle.gameConfig.designCanvas.width
        for lvl in [3, 4] {
            let emitters = bundle.weapons.config(forLevel: lvl).emitters
            XCTAssertEqual(emitters.count, 5)
            let maxAngleDeg = emitters.map { abs($0.angleDegrees) }.max() ?? 0
            let maxOffsetX = emitters.map { abs($0.offsetX) }.max() ?? 0
            let travelY = 580.0
            let coverageWidth = 2.0 * (maxOffsetX + travelY * tan(maxAngleDeg * .pi / 180.0))
            XCTAssertLessThanOrEqual(coverageWidth / canvasW, 0.65, "LV.\(lvl) spread exceeds 65% screen width")
        }

        // Verify LV.4 Homing Missile specs & Boss damage multiplier
        let missileCfg = try XCTUnwrap(bundle.weapons.config(forLevel: 4).homingMissile)
        XCTAssertTrue(missileCfg.enabled)
        XCTAssertGreaterThanOrEqual(missileCfg.interval, 0.8)
        XCTAssertLessThanOrEqual(missileCfg.interval, 1.0)
        XCTAssertLessThan(missileCfg.bossDamageMultiplier ?? 1.0, 1.0)

        // Verify all 6 Enemy Archetypes
        XCTAssertEqual(bundle.enemies.enemies.count, 6)
        XCTAssertEqual(bundle.enemies.enemies["swift_drone"]?.maxHP, 30)
        XCTAssertEqual(bundle.enemies.enemies["red_interceptor"]?.maxHP, 60)
        XCTAssertEqual(bundle.enemies.enemies["stealth_dart"]?.maxHP, 80)
        XCTAssertEqual(bundle.enemies.enemies["tactical_helicopter"]?.maxHP, 140)
        XCTAssertEqual(bundle.enemies.enemies["heavy_gunship"]?.maxHP, 220)
        XCTAssertEqual(bundle.enemies.enemies["twin_prop_bomber"]?.maxHP, 350)

        // Verify 3 Rotating Coastal Defense Turrets buffed HP
        XCTAssertEqual(bundle.enemies.coastalTargets["aa_battery"]?.maxHP, 450)
        XCTAssertEqual(bundle.enemies.coastalTargets["sam_launcher"]?.maxHP, 550)
        XCTAssertEqual(bundle.enemies.coastalTargets["coastal_cannon"]?.maxHP, 650)

        // Verify Boss Titan buffed to 12,000 HP
        XCTAssertEqual(bundle.enemies.bosses["aerial_fortress_titan"]?.maxHP, 12000)
    }

    func testItemDropSystemEnforcesStrictStageCaps() throws {
        let loader = ConfigLoader(bundle: Bundle(for: GameScene.self))
        let bundle = try loader.loadStageBundle(levelFile: "level_01")
        let dropSystem = ItemDropSystem(limits: bundle.gameConfig.pickups.stageLimits)

        // 1. Power (P) must NOT drop once player reaches LV.4
        let maxPowerSnap = ItemDropSystem.PlayerSnapshot(
            weaponLevel: 4, maxWeaponLevel: 4,
            bombCount: 2, maxBombCount: 3,
            hp: 100, maxHP: 100,
            activePowerPickups: 0, activeBombPickups: 0, activeHealthPickups: 0
        )
        XCTAssertNil(dropSystem.resolveEnemyDrop(guaranteed: .power, dropChance: 1.0, weights: ["power": 100], snapshot: maxPowerSnap))

        // 2. Health (H) must NOT drop at full HP (or >= 65% HP)
        XCTAssertNil(dropSystem.resolveEnemyDrop(guaranteed: .health, dropChance: 1.0, weights: ["health": 100], snapshot: maxPowerSnap))

        // 3. Health (H) drops ONCE when HP < 65%, and NEVER a second time in the same stage
        let lowHPSnap = ItemDropSystem.PlayerSnapshot(
            weaponLevel: 2, maxWeaponLevel: 4,
            bombCount: 2, maxBombCount: 3,
            hp: 50, maxHP: 100,
            activePowerPickups: 0, activeBombPickups: 0, activeHealthPickups: 0
        )
        XCTAssertEqual(dropSystem.resolveEnemyDrop(guaranteed: .health, dropChance: 1.0, weights: [:], snapshot: lowHPSnap), .health)
        XCTAssertNil(dropSystem.resolveEnemyDrop(guaranteed: .health, dropChance: 1.0, weights: [:], snapshot: lowHPSnap))

        // 4. Bomb (B) must NOT drop when bombs are full (3/3), drops ONCE when < 3, and NEVER a second time
        let fullBombSnap = ItemDropSystem.PlayerSnapshot(
            weaponLevel: 2, maxWeaponLevel: 4,
            bombCount: 3, maxBombCount: 3,
            hp: 100, maxHP: 100,
            activePowerPickups: 0, activeBombPickups: 0, activeHealthPickups: 0
        )
        XCTAssertNil(dropSystem.resolveEnemyDrop(guaranteed: .bomb, dropChance: 1.0, weights: [:], snapshot: fullBombSnap))
        XCTAssertEqual(dropSystem.resolveEnemyDrop(guaranteed: .bomb, dropChance: 1.0, weights: [:], snapshot: lowHPSnap), .bomb)
        XCTAssertNil(dropSystem.resolveEnemyDrop(guaranteed: .bomb, dropChance: 1.0, weights: [:], snapshot: lowHPSnap))
    }

    func testGameStateScoringAndStageClearBonus() throws {
        let loader = ConfigLoader(bundle: Bundle(for: GameScene.self))
        let bundle = try loader.loadStageBundle(levelFile: "level_01")
        let state = GameState()
        state.reset(with: bundle)

        state.addScore(1500)
        state.hp = 80
        state.finalizeStageClear(hpBonusMultiplier: bundle.gameConfig.scoring.remainingHPBonusMultiplier)

        XCTAssertEqual(state.phase, .stageClear)
        XCTAssertEqual(state.hpBonus, 4000)
        XCTAssertEqual(state.score, 5500)
    }

    func testPlayerProfileStorePersistence() {
        let suiteName = "com.leongyutrading.lygameair.tests.profile"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)

        let store = PlayerProfileStore(defaults: defaults)
        XCTAssertNil(store.savedName)

        // Blank whitespace should not be saved
        XCTAssertNil(store.saveName("   "))
        XCTAssertNil(store.savedName)

        // Valid name persists across re-instantiation
        XCTAssertEqual(store.saveName("  Ace Pilot  "), "Ace Pilot")
        let reloadedStore = PlayerProfileStore(defaults: defaults)
        XCTAssertEqual(reloadedStore.savedName, "Ace Pilot")

        reloadedStore.clearName()
        XCTAssertNil(reloadedStore.savedName)
        defaults.removePersistentDomain(forName: suiteName)
    }
}
