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
        XCTAssertGreaterThanOrEqual(bundle.gameConfig.bomb.bossDamagePercent, 0.15)
        XCTAssertLessThanOrEqual(bundle.gameConfig.bomb.bossDamagePercent, 0.20)

        // Verify Weapons LV.1 - LV.4 & reinforced LV.4 homing missiles
        XCTAssertEqual(bundle.weapons.maxLevel, 4)
        XCTAssertEqual(bundle.weapons.config(forLevel: 1).emitters.count, 2)
        XCTAssertEqual(bundle.weapons.config(forLevel: 2).emitters.count, 3)
        XCTAssertEqual(bundle.weapons.config(forLevel: 3).emitters.count, 5)
        XCTAssertEqual(bundle.weapons.config(forLevel: 4).emitters.count, 5)
        let missileCfg = try XCTUnwrap(bundle.weapons.config(forLevel: 4).homingMissile)
        XCTAssertTrue(missileCfg.enabled)
        XCTAssertGreaterThanOrEqual(missileCfg.interval, 0.8)
        XCTAssertLessThanOrEqual(missileCfg.interval, 1.0)
        XCTAssertEqual(missileCfg.spawnOffsetsX.count, 2)

        // Verify all 6 Enemy Archetypes & buffed HP values
        XCTAssertEqual(bundle.enemies.enemies.count, 6)
        XCTAssertEqual(bundle.enemies.enemies["swift_drone"]?.maxHP, 30)
        XCTAssertEqual(bundle.enemies.enemies["red_interceptor"]?.maxHP, 60)
        XCTAssertEqual(bundle.enemies.enemies["stealth_dart"]?.maxHP, 80)
        XCTAssertEqual(bundle.enemies.enemies["tactical_helicopter"]?.maxHP, 140)
        XCTAssertEqual(bundle.enemies.enemies["heavy_gunship"]?.maxHP, 220)
        XCTAssertEqual(bundle.enemies.enemies["twin_prop_bomber"]?.maxHP, 350)

        // Verify 3 Rotating Coastal Defense Turrets
        let aa = try XCTUnwrap(bundle.enemies.coastalTargets["aa_battery"])
        let cannon = try XCTUnwrap(bundle.enemies.coastalTargets["coastal_cannon"])
        let sam = try XCTUnwrap(bundle.enemies.coastalTargets["sam_launcher"])
        XCTAssertEqual(aa.maxHP, 200)
        XCTAssertEqual(cannon.maxHP, 300)
        XCTAssertEqual(sam.maxHP, 240)
        XCTAssertNotNil(aa.baseSprite)
        XCTAssertNotNil(aa.turretSprite)
        XCTAssertNotNil(cannon.baseSprite)
        XCTAssertNotNil(cannon.turretSprite)
        XCTAssertNotNil(sam.baseSprite)
        XCTAssertNotNil(sam.turretSprite)

        // Verify all 8 Non-Turret Coastal Buildings + Armed Patrol Boat
        let requiredBuildings = [
            "military_hangar", "radar_station", "fuel_tanks", "naval_dock",
            "command_tower", "munitions_depot", "power_station", "helipad", "patrol_boat"
        ]
        for id in requiredBuildings {
            XCTAssertNotNil(bundle.enemies.coastalTargets[id], "Missing coastal target \(id)")
        }

        // Verify Boss Titan buffed to 6500 HP
        XCTAssertEqual(bundle.enemies.bosses["aerial_fortress_titan"]?.maxHP, 6500)

        // Verify Stage 1 metadata & dense 0s-45s wave schedule
        XCTAssertEqual(bundle.level.stageNumber, 1)
        XCTAssertEqual(bundle.level.title, "STAGE 1")
        XCTAssertEqual(bundle.level.subtitle, "SEA FRONT")
        XCTAssertEqual(bundle.level.bossTriggerTime, 45.0)
        XCTAssertGreaterThanOrEqual(bundle.level.waves.count, 16)
        XCTAssertGreaterThanOrEqual(bundle.level.environmentEvents.count, 10)
    }

    func testGameStateScoringAndStageClearBonus() throws {
        let loader = ConfigLoader(bundle: Bundle(for: GameScene.self))
        let bundle = try loader.loadStageBundle(levelFile: "level_01")
        let state = GameState()
        state.reset(with: bundle)

        XCTAssertEqual(state.hp, 100)
        XCTAssertEqual(state.bombCount, 2)
        XCTAssertEqual(state.weaponLevel, 1)

        state.addScore(1500)
        state.hp = 80
        state.finalizeStageClear(hpBonusMultiplier: bundle.gameConfig.scoring.remainingHPBonusMultiplier)

        XCTAssertEqual(state.phase, .stageClear)
        XCTAssertEqual(state.hpBonus, 4000)
        XCTAssertEqual(state.score, 5500)
    }
}
