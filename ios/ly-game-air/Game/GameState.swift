import Foundation
import Combine

enum GamePhase: Equatable {
    case title
    case intro
    case playing
    case bossWarning
    case bossBattle
    case bossDefeated
    case stageClear
    case gameOver
}

/// Observable bridge between SpriteKit GameScene and SwiftUI HUD overlays.
final class GameState: ObservableObject {
    @Published var playerName: String = ""
    @Published var score: Int = 0
    @Published var highScore: Int = 0
    @Published var hp: Int = 100
    @Published var maxHP: Int = 100
    @Published var bombCount: Int = 2
    @Published var maxBombCount: Int = 3
    @Published var weaponLevel: Int = 1
    @Published var weaponName: String = "BASE CANNON"
    @Published var stageTitle: String = "STAGE 1"
    @Published var stageSubtitle: String = "SEA FRONT"

    @Published var phase: GamePhase = .title
    @Published var isPaused: Bool = false
    @Published var isMuted: Bool = false

    @Published var bossActive: Bool = false
    @Published var bossName: String = "AERIAL FORTRESS TITAN"
    @Published var bossCodeName: String = "BF-99"
    @Published var bossHP: Int = 12000
    @Published var bossMaxHP: Int = 12000
    @Published var bossIsPhase2: Bool = false

    @Published var kills: Int = 0
    @Published var hpBonus: Int = 0
    @Published var isNewHighScore: Bool = false
    @Published var damageFlashCounter: Int = 0

    private var highScoreKey: String = "ly_game_air_hi_score"

    var hpPercentage: Int {
        guard maxHP > 0 else { return 0 }
        return max(0, min(100, Int(round(Double(hp) / Double(maxHP) * 100.0))))
    }

    var bossHPFraction: Double {
        guard bossMaxHP > 0 else { return 0 }
        return max(0.0, min(1.0, Double(bossHP) / Double(bossMaxHP)))
    }

    func reset(with bundle: GameDataBundle, initialPhase: GamePhase = .intro) {
        highScoreKey = bundle.gameConfig.scoring.highScoreStorageKey
        let storedHigh = UserDefaults.standard.integer(forKey: highScoreKey)

        score = 0
        highScore = max(storedHigh, 0)
        hp = bundle.gameConfig.player.maxHP
        maxHP = bundle.gameConfig.player.maxHP
        bombCount = bundle.gameConfig.bomb.startingCount
        maxBombCount = bundle.gameConfig.bomb.maxCount
        weaponLevel = 1
        weaponName = bundle.weapons.config(forLevel: 1).name
        stageTitle = bundle.level.title
        stageSubtitle = bundle.level.subtitle

        phase = initialPhase
        isPaused = false
        bossActive = false
        if let bossDef = bundle.enemies.bosses[bundle.level.bossId] {
            bossName = bossDef.shortName
            bossCodeName = bossDef.codeName
            bossHP = bossDef.maxHP
            bossMaxHP = bossDef.maxHP
        }
        bossIsPhase2 = false
        kills = 0
        hpBonus = 0
        isNewHighScore = false
    }

    func addScore(_ points: Int) {
        guard points > 0 else { return }
        score += points
        if score > highScore {
            highScore = score
            isNewHighScore = true
            UserDefaults.standard.set(highScore, forKey: highScoreKey)
        }
    }

    func finalizeStageClear(hpBonusMultiplier: Int) {
        hpBonus = max(0, hp) * hpBonusMultiplier
        addScore(hpBonus)
        phase = .stageClear
    }
}
