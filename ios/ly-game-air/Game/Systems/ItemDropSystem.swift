import Foundation

/// Data-driven drop gatekeeper enforcing strict per-stage limits for P / B / H pickups:
/// - Power (P): Never dropped once player is already at max weapon level (LV.4).
/// - Bomb (B): At most 1 drop per entire stage, and only when player bombs < maxBombCount.
/// - Health (H): At most 1 drop per entire stage, and only when player HP < threshold (~65%).
final class ItemDropSystem {
    struct PlayerSnapshot {
        let weaponLevel: Int
        let maxWeaponLevel: Int
        let bombCount: Int
        let maxBombCount: Int
        let hp: Int
        let maxHP: Int
        let activePowerPickups: Int
        let activeBombPickups: Int
        let activeHealthPickups: Int
    }

    private let limits: GameConfig.StageDropLimits
    private(set) var bombDropsCount: Int = 0
    private(set) var healthDropsCount: Int = 0

    init(limits: GameConfig.StageDropLimits) {
        self.limits = limits
    }

    func reset() {
        bombDropsCount = 0
        healthDropsCount = 0
    }

    func canDrop(_ kind: PickupKind, snapshot: PlayerSnapshot) -> Bool {
        switch kind {
        case .coin:
            return true

        case .power:
            if limits.suppressPowerAtMaxLevel {
                return (snapshot.weaponLevel + snapshot.activePowerPickups) < snapshot.maxWeaponLevel
            }
            return true

        case .bomb:
            guard bombDropsCount < limits.maxBombDropsPerStage else { return false }
            return (snapshot.bombCount + snapshot.activeBombPickups) < snapshot.maxBombCount

        case .health:
            guard healthDropsCount < limits.maxHealthDropsPerStage else { return false }
            guard snapshot.activeHealthPickups == 0 else { return false }
            guard snapshot.maxHP > 0 else { return false }
            let hpFraction = Double(snapshot.hp) / Double(snapshot.maxHP)
            return hpFraction < limits.healthDropHPThreshold
        }
    }

    /// Resolves an enemy drop (guaranteed or weighted random) subject to strict stage caps.
    func resolveEnemyDrop(
        guaranteed: PickupKind?,
        dropChance: Double,
        weights: [String: Int],
        snapshot: PlayerSnapshot
    ) -> PickupKind? {
        if let guaranteed {
            guard canDrop(guaranteed, snapshot: snapshot) else {
                // Suppressed P/B/H drops do NOT leak extra P/B/H items; return nil cleanly
                return nil
            }
            recordDrop(guaranteed)
            return guaranteed
        }

        guard Double.random(in: 0...1) <= dropChance else { return nil }

        // Filter out ineligible item types before weighted roll
        var eligible: [(PickupKind, Int)] = []
        for kind in PickupKind.allCases {
            let w = weights[kind.rawValue] ?? 0
            if w > 0 && canDrop(kind, snapshot: snapshot) {
                eligible.append((kind, w))
            }
        }
        let total = eligible.reduce(0) { $0 + $1.1 }
        guard total > 0 else { return nil }

        var roll = Int.random(in: 0..<total)
        for (kind, weight) in eligible {
            if roll < weight {
                recordDrop(kind)
                return kind
            }
            roll -= weight
        }
        return nil
    }

    /// Resolves a coastal building / turret drop (strictly respecting stage caps; favors coins).
    func resolveCoastalDrop(
        dropChance: Double,
        preferPower: Bool = false,
        snapshot: PlayerSnapshot
    ) -> PickupKind? {
        guard Double.random(in: 0...1) <= dropChance else { return nil }

        if preferPower && canDrop(.power, snapshot: snapshot) && Double.random(in: 0...1) < 0.35 {
            recordDrop(.power)
            return .power
        }

        // Occasionally offer a clutch Health or Bomb drop ONLY if strictly eligible under stage caps
        let roll = Double.random(in: 0...1)
        if roll < 0.14 && canDrop(.health, snapshot: snapshot) {
            recordDrop(.health)
            return .health
        }
        if roll < 0.22 && canDrop(.bomb, snapshot: snapshot) {
            recordDrop(.bomb)
            return .bomb
        }
        return .coin
    }

    private func recordDrop(_ kind: PickupKind) {
        switch kind {
        case .bomb:
            bombDropsCount += 1
        case .health:
            healthDropsCount += 1
        case .power, .coin:
            break
        }
    }
}
