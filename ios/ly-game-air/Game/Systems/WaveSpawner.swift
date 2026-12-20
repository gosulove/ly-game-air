import SpriteKit

final class WaveSpawner {
    private struct PendingSpawn {
        let spawnTime: TimeInterval
        let enemyType: String
        let xNormalized: CGFloat
        let pattern: String
        let guaranteedDrop: PickupKind?
    }

    private let level: LevelConfig
    private let catalog: EnemiesCatalog
    private var queue: [PendingSpawn] = []
    private var cursor: Int = 0

    init(level: LevelConfig, catalog: EnemiesCatalog) {
        self.level = level
        self.catalog = catalog
        reset()
    }

    func reset() {
        cursor = 0
        var scheduled: [PendingSpawn] = []

        for wave in level.waves {
            let guaranteedKind = wave.guaranteedDrop.flatMap { PickupKind(rawValue: $0) }
            let positions = computeFormationXPositions(
                formation: wave.formation,
                count: wave.count,
                startX: CGFloat(wave.startXNormalized)
            )
            for i in 0..<wave.count {
                let spawnTime = wave.time + Double(i) * wave.interval
                // Assign guaranteed drop to the last aircraft of the wave so completing a wave feels rewarding
                let drop: PickupKind? = (i == wave.count - 1) ? guaranteedKind : nil
                scheduled.append(
                    PendingSpawn(
                        spawnTime: spawnTime,
                        enemyType: wave.enemyType,
                        xNormalized: positions[i],
                        pattern: wave.pattern,
                        guaranteedDrop: drop
                    )
                )
            }
        }

        queue = scheduled.sorted { $0.spawnTime < $1.spawnTime }
    }

    func update(
        stageTime: TimeInterval,
        sceneSize: CGSize,
        onSpawnEnemy: (EnemyNode) -> Void
    ) {
        while cursor < queue.count && queue[cursor].spawnTime <= stageTime {
            let item = queue[cursor]
            cursor += 1
            guard let def = catalog.enemies[item.enemyType] else { continue }
            let spawnX = max(30, min(sceneSize.width - 30, sceneSize.width * item.xNormalized))
            let spawnPos = CGPoint(x: spawnX, y: sceneSize.height + CGFloat(def.height) * 0.65)
            let enemy = EnemyNode(
                definition: def,
                spawnPosition: spawnPos,
                pattern: item.pattern,
                guaranteedDrop: item.guaranteedDrop,
                sceneHeight: sceneSize.height
            )
            onSpawnEnemy(enemy)
        }
    }

    private func computeFormationXPositions(formation: String, count: Int, startX: CGFloat) -> [CGFloat] {
        guard count > 0 else { return [] }
        switch formation {
        case "line_diagonal_right":
            return (0..<count).map { i in
                min(0.88, startX + CGFloat(i) * 0.13)
            }
        case "line_diagonal_left":
            return (0..<count).map { i in
                max(0.12, startX - CGFloat(i) * 0.13)
            }
        case "v_shape":
            return (0..<count).map { i in
                if i == 0 { return startX }
                let rank = CGFloat((i + 1) / 2)
                let side: CGFloat = (i % 2 == 1) ? -1.0 : 1.0
                return max(0.12, min(0.88, startX + side * rank * 0.14))
            }
        case "dual_flank":
            if count == 2 { return [0.26, 0.74] }
            return (0..<count).map { i in
                0.20 + CGFloat(i) * (0.60 / CGFloat(max(1, count - 1)))
            }
        case "spread_row":
            if count == 1 { return [startX] }
            return (0..<count).map { i in
                0.16 + CGFloat(i) * (0.68 / CGFloat(count - 1))
            }
        default:
            return Array(repeating: startX, count: count)
        }
    }
}
