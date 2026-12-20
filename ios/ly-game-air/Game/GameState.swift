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
    @Published var selectedAircraftId: String = "balanced_striker"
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

    // Ultra Cannon Energy State
    @Published var ultraCharge: Int = 0
    @Published var ultraChargeMax: Int = 26
    @Published var isUltraCannonActive: Bool = false
    @Published var ultraRemainingFraction: Double = 0.0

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

    var ultraChargeFraction: Double {
        guard ultraChargeMax > 0 else { return 0 }
        return max(0.0, min(1.0, Double(ultraCharge) / Double(ultraChargeMax)))
    }

    var ultraChargePercentage: Int {
        if ultraCharge >= ultraChargeMax { return 100 }
        return max(0, min(99, Int(floor(ultraChargeFraction * 100.0))))
    }

    var isUltraCannonReady: Bool {
        ultraCharge >= ultraChargeMax && !isUltraCannonActive
    }

    func addUltraCharge(_ amount: Int) {
        guard amount > 0, !isUltraCannonActive else { return }
        ultraCharge = min(ultraChargeMax, ultraCharge + amount)
    }

    func consumeUltraCharge() {
        ultraCharge = 0
    }

    func reset(with bundle: GameDataBundle, selectedAircraftId: String? = nil, initialPhase: GamePhase = .intro) {
        highScoreKey = bundle.gameConfig.scoring.highScoreStorageKey
        let storedHigh = UserDefaults.standard.integer(forKey: highScoreKey)

        let chosenId = selectedAircraftId ?? self.selectedAircraftId
        let aircraftDef = bundle.aircraft.definition(for: chosenId)
        self.selectedAircraftId = aircraftDef.id

        score = 0
        highScore = max(storedHigh, 0)
        hp = aircraftDef.maxHP
        maxHP = aircraftDef.maxHP
        bombCount = bundle.gameConfig.bomb.startingCount
        maxBombCount = bundle.gameConfig.bomb.maxCount
        weaponLevel = 1
        weaponName = bundle.weapons.config(forLevel: 1).name
        stageTitle = bundle.level.title
        stageSubtitle = bundle.level.subtitle

        ultraCharge = 0
        ultraChargeMax = max(1, bundle.gameConfig.ultraCannon.killsToFullCharge)
        isUltraCannonActive = false
        ultraRemainingFraction = 0.0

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
