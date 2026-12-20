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

    func testSelectableAircraftCatalogAndUltraCannonConfig() throws {
        let loader = ConfigLoader(bundle: Bundle(for: GameScene.self))
        let bundle = try loader.loadStageBundle(levelFile: "level_01")

        // Verify all 3 playable aircraft and differentiated specs
        XCTAssertEqual(bundle.aircraft.aircraft.count, 3)
        let striker = bundle.aircraft.definition(for: "balanced_striker")
        let phoenix = bundle.aircraft.definition(for: "red_phoenix")
        let bomber = bundle.aircraft.definition(for: "heavy_bomber")

        XCTAssertEqual(striker.speedRating, 6)
        XCTAssertEqual(striker.firepowerRating, 6)
        XCTAssertEqual(striker.armorRating, 6)
        XCTAssertEqual(striker.maxHP, 100)

        XCTAssertEqual(phoenix.speedRating, 9)
        XCTAssertEqual(phoenix.firepowerRating, 7)
        XCTAssertEqual(phoenix.armorRating, 4)
        XCTAssertLessThan(phoenix.maxHP, striker.maxHP)
        XCTAssertGreaterThan(phoenix.moveSmoothing, striker.moveSmoothing)
        XCTAssertLessThan(phoenix.fireRateMultiplier, striker.fireRateMultiplier)

        XCTAssertEqual(bomber.speedRating, 4)
        XCTAssertEqual(bomber.firepowerRating, 9)
        XCTAssertEqual(bomber.armorRating, 9)
        XCTAssertGreaterThan(bomber.maxHP, striker.maxHP)
        XCTAssertLessThan(bomber.moveSmoothing, striker.moveSmoothing)
        XCTAssertGreaterThan(bomber.damageMultiplier, striker.damageMultiplier)
        XCTAssertGreaterThan(bomber.missileSplashRadius, 0)

        // Verify Ultra Cannon specs (25-30 kills to charge, 3.0s beam duration)
        let ultra = bundle.gameConfig.ultraCannon
        XCTAssertGreaterThanOrEqual(ultra.killsToFullCharge, 25)
        XCTAssertLessThanOrEqual(ultra.killsToFullCharge, 30)
        XCTAssertEqual(ultra.duration, 3.0, accuracy: 0.01)

        // Verify GameState Ultra Cannon charge accumulation, 100% readiness, and reset
        let state = GameState()
        state.reset(with: bundle, selectedAircraftId: "heavy_bomber")
        XCTAssertEqual(state.maxHP, bomber.maxHP)
        XCTAssertEqual(state.hp, bomber.maxHP)
        XCTAssertFalse(state.isUltraCannonReady)

        state.addUltraCharge(ultra.killsToFullCharge - 1)
        XCTAssertFalse(state.isUltraCannonReady)
        XCTAssertLessThanOrEqual(state.ultraChargePercentage, 99)

        state.addUltraCharge(1)
        XCTAssertTrue(state.isUltraCannonReady)
        XCTAssertEqual(state.ultraChargePercentage, 100)

        state.consumeUltraCharge()
        XCTAssertEqual(state.ultraCharge, 0)
        XCTAssertFalse(state.isUltraCannonReady)
    }

    func testPlayerProfileStorePersistence() {
        let suiteName = "com.leongyutrading.lygameair.tests.profile"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)

        let store = PlayerProfileStore(defaults: defaults)
        XCTAssertNil(store.savedName)
        XCTAssertNil(store.savedAircraftId)

        // Blank whitespace should not be saved
        XCTAssertNil(store.saveName("   "))
        XCTAssertNil(store.savedName)

        // Valid name and selected aircraft persist across re-instantiation
        XCTAssertEqual(store.saveName("  Ace Pilot  "), "Ace Pilot")
        store.saveAircraftId("red_phoenix")

        let reloadedStore = PlayerProfileStore(defaults: defaults)
        XCTAssertEqual(reloadedStore.savedName, "Ace Pilot")
        XCTAssertEqual(reloadedStore.savedAircraftId, "red_phoenix")

        reloadedStore.clearName()
        XCTAssertNil(reloadedStore.savedName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    func testBundledStage1BGMAudioExists() {
        let appBundle = Bundle(for: GameScene.self)
        let bgmURL = ArcadeAudioEngine.resolveAudioURL(resourceName: "bgm_stage1", fileExtension: "mp3", bundle: appBundle)
        XCTAssertNotNil(bgmURL, "Expected bundled bgm_stage1.mp3 in Audio resources")
    }
}
