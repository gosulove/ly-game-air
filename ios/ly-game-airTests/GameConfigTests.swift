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

        // Verify Weapons LV.1 - LV.4
        XCTAssertEqual(bundle.weapons.maxLevel, 4)
        XCTAssertEqual(bundle.weapons.config(forLevel: 1).emitters.count, 2)
        XCTAssertEqual(bundle.weapons.config(forLevel: 2).emitters.count, 3)
        XCTAssertEqual(bundle.weapons.config(forLevel: 3).emitters.count, 5)
        XCTAssertEqual(bundle.weapons.config(forLevel: 4).emitters.count, 5)
        XCTAssertEqual(bundle.weapons.config(forLevel: 4).homingMissile?.enabled, true)
        XCTAssertEqual(bundle.weapons.config(forLevel: 4).homingMissile?.interval, 1.5)
        XCTAssertEqual(bundle.weapons.config(forLevel: 4).homingMissile?.spawnOffsetsX.count, 2)

        // Verify Stage 1 Enemies & Boss Titan HP
        XCTAssertEqual(bundle.enemies.enemies["swift_drone"]?.maxHP, 10)
        XCTAssertEqual(bundle.enemies.enemies["red_interceptor"]?.maxHP, 20)
        XCTAssertEqual(bundle.enemies.enemies["tactical_helicopter"]?.maxHP, 45)
        XCTAssertEqual(bundle.enemies.enemies["twin_prop_bomber"]?.maxHP, 120)
        XCTAssertEqual(bundle.enemies.bosses["aerial_fortress_titan"]?.maxHP, 2500)

        // Verify Stage 1 metadata & 45s Boss trigger
        XCTAssertEqual(bundle.level.stageNumber, 1)
        XCTAssertEqual(bundle.level.title, "STAGE 1")
        XCTAssertEqual(bundle.level.subtitle, "SEA FRONT")
        XCTAssertEqual(bundle.level.bossTriggerTime, 45.0)
        XCTAssertFalse(bundle.level.waves.isEmpty)
        XCTAssertFalse(bundle.level.environmentEvents.isEmpty)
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
