import Foundation
import CoreGraphics

// MARK: - Global Game Config

struct GameConfig: Codable {
    struct DesignCanvas: Codable {
        let width: Double
        let height: Double
    }

    struct NormalizedPoint: Codable {
        let x: Double
        let y: Double
    }

    struct PlayerConfig: Codable {
        let sprite: String
        let width: Double
        let height: Double
        let maxHP: Int
        let startPositionNormalized: NormalizedPoint
        let touchOffsetY: Double
        let moveSmoothing: Double
        let hitboxWidth: Double
        let hitboxHeight: Double
        let hitboxOffsetY: Double
        let hitInvulnerabilityDuration: Double
        let bankMaxAngleDegrees: Double
        let screenMarginX: Double
        let screenMarginBottom: Double
        let screenMarginTop: Double
    }

    struct DamageConfig: Codable {
        let enemyBullet: Int
        let enemyCollision: Int
        let bossBodyOrLaser: Int
    }

    struct BombConfig: Codable {
        let startingCount: Int
        let maxCount: Int
        let invulnerabilityDuration: Double
        let smallEnemyDamage: Int
        let mediumEnemyDamage: Int
        let bossDamagePercent: Double
        let shockwaveDuration: Double
    }

    struct UltraCannonConfig: Codable {
        let killsToFullCharge: Int
        let duration: Double
        let beamWidth: Double
        let damageTickInterval: Double
        let damagePerTickEnemy: Int
        let damagePerTickBoss: Int
        let scrollSpeed: Double
        let enemyChargeWeight: Int
        let turretChargeWeight: Int
    }

    struct PickupSprites: Codable {
        let power: String
        let bomb: String
        let health: String
        let coin: String
    }

    struct StageDropLimits: Codable {
        let maxBombDropsPerStage: Int
        let maxHealthDropsPerStage: Int
        let healthDropHPThreshold: Double
        let suppressPowerAtMaxLevel: Bool
    }

    struct PickupsConfig: Codable {
        let fallSpeed: Double
        let magnetRadius: Double
        let powerMaxLevelBonusScore: Int
        let bombFullBonusScore: Int
        let healthRestoreAmount: Int
        let coinScore: Int
        let size: Double
        let stageLimits: StageDropLimits
        let sprites: PickupSprites
    }

    struct ScoringConfig: Codable {
        let remainingHPBonusMultiplier: Int
        let highScoreStorageKey: String
    }

    let designCanvas: DesignCanvas
    let player: PlayerConfig
    let damage: DamageConfig
    let bomb: BombConfig
    let ultraCannon: UltraCannonConfig
    let pickups: PickupsConfig
    let scoring: ScoringConfig
}

// MARK: - Weapons Config

struct WeaponsConfig: Codable {
    struct EmitterConfig: Codable {
        let offsetX: Double
        let offsetY: Double
        let angleDegrees: Double
        let damage: Int
        let speed: Double
        let sprite: String
        let width: Double
        let height: Double
    }

    struct HomingMissileConfig: Codable {
        let enabled: Bool
        let interval: Double
        let damage: Int
        let bossDamageMultiplier: Double?
        let speed: Double
        let turnRateDegreesPerSecond: Double
        let sprite: String
        let width: Double
        let height: Double
        let spawnOffsetsX: [Double]
        let spawnOffsetY: Double
    }

    struct WeaponLevelConfig: Codable {
        let level: Int
        let name: String
        let fireInterval: Double
        let emitters: [EmitterConfig]
        let homingMissile: HomingMissileConfig?
    }

    let maxLevel: Int
    let levels: [WeaponLevelConfig]

    func config(forLevel level: Int) -> WeaponLevelConfig {
        let clamped = max(1, min(maxLevel, level))
        return levels.first(where: { $0.level == clamped }) ?? levels[0]
    }
}

// MARK: - Enemies & Boss Config

enum EnemyTier: String, Codable {
    case small
    case medium
}

enum PickupKind: String, Codable, CaseIterable {
    case power
    case bomb
    case health
    case coin
}

struct EnemiesCatalog: Codable {
    struct EnemyDefinition: Codable {
        let id: String
        let displayName: String
        let tier: EnemyTier
        let maxHP: Int
        let score: Int
        let sprite: String
        let width: Double
        let height: Double
        let hitboxScale: Double
        let speed: Double
        let fireInterval: Double
        let bulletSpeed: Double
        let bulletPattern: String
        let bulletSprite: String
        let bulletSize: Double
        let dropChance: Double
        let dropWeights: [String: Int]
    }

    struct CoastalTargetDefinition: Codable {
        let id: String
        let displayName: String
        let maxHP: Int
        let score: Int
        let sprite: String
        let baseSprite: String?
        let turretSprite: String?
        let width: Double
        let height: Double
        let destructible: Bool
        let attackType: String?
        let fireInterval: Double
        let bulletSpeed: Double
        let bulletSprite: String
        let bulletSize: Double?
        let dropChance: Double
        let deathEffect: String?
    }

    struct BossPhase1Config: Codable {
        let weaveAmplitude: Double
        let weavePeriod: Double
        let turretInterval: Double
        let spiralInterval: Double
        let spiralBulletsPerTick: Int
        let fanBulletCount: Int
        let bulletSpeed: Double
        let bulletSprite: String
    }

    struct BossPhase2Config: Codable {
        let weaveAmplitude: Double
        let weavePeriod: Double
        let radialInterval: Double
        let radialBulletCount: Int
        let bulletSpeed: Double
        let bulletSprite: String
        let laserCooldown: Double
        let laserChargeDuration: Double
        let laserActiveDuration: Double
        let laserWidth: Double
        let droneLaunchInterval: Double
        let droneCount: Int
        let droneType: String
    }

    struct BossDefinition: Codable {
        let id: String
        let displayName: String
        let shortName: String
        let codeName: String
        let maxHP: Int
        let score: Int
        let normalSprite: String
        let damagedSprite: String
        let width: Double
        let height: Double
        let hitboxWidth: Double
        let hitboxHeight: Double
        let hoverYNormalized: Double
        let entryDuration: Double
        let phase2Threshold: Double
        let phase1: BossPhase1Config
        let phase2: BossPhase2Config
    }

    let enemies: [String: EnemyDefinition]
    let coastalTargets: [String: CoastalTargetDefinition]
    let bosses: [String: BossDefinition]
}

// MARK: - Level Timeline Config

struct LevelConfig: Codable {
    struct StructurePlacement: Codable {
        let targetId: String
        let offsetX: Double
        let offsetY: Double
    }

    struct EnvironmentEvent: Codable {
        let time: Double
        let kind: String
        let sprite: String
        let xNormalized: Double
        let width: Double
        let height: Double
        let speedMultiplier: Double
        let structures: [StructurePlacement]?
    }

    struct WaveEvent: Codable {
        let time: Double
        let enemyType: String
        let count: Int
        let interval: Double
        let formation: String
        let startXNormalized: Double
        let pattern: String
        let guaranteedDrop: String?
    }

    let id: String
    let stageNumber: Int
    let title: String
    let subtitle: String
    let scrollSpeed: Double
    let seaTileSprite: String
    let bossTriggerTime: Double
    let bossWarningDuration: Double
    let bossId: String
    let environmentEvents: [EnvironmentEvent]
    let waves: [WaveEvent]
}

// MARK: - Selectable Player Aircraft Config

struct AircraftCatalog: Codable {
    struct AircraftDefinition: Codable, Identifiable, Equatable {
        let id: String
        let displayName: String
        let roleTag: String
        let weaponSummary: String
        let sprite: String
        let width: Double
        let height: Double
        let speedRating: Int
        let firepowerRating: Int
        let armorRating: Int
        let maxHP: Int
        let moveSmoothing: Double
        let fireRateMultiplier: Double
        let damageMultiplier: Double
        let primaryBulletSpriteOverride: String?
        let bulletWidthScale: Double
        let bulletHeightScale: Double
        let missileStyle: String
        let missileMinLevel: Int
        let missileIntervalScale: Double
        let missileSpriteOverride: String?
        let missileSplashRadius: Double
        let accentColorHex: String
    }

    let defaultAircraftId: String
    let aircraft: [AircraftDefinition]

    func definition(for id: String?) -> AircraftDefinition {
        if let id, let match = aircraft.first(where: { $0.id == id }) {
            return match
        }
        return aircraft.first(where: { $0.id == defaultAircraftId }) ?? aircraft[0]
    }
}

// MARK: - Aggregated Game Data Bundle

struct GameDataBundle {
    let gameConfig: GameConfig
    let aircraft: AircraftCatalog
    let weapons: WeaponsConfig
    let enemies: EnemiesCatalog
    let level: LevelConfig
}
