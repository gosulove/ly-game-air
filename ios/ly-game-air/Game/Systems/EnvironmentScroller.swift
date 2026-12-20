import SpriteKit

final class EnvironmentScroller {
    private weak var worldNode: SKNode?
    private let level: LevelConfig
    private let enemiesCatalog: EnemiesCatalog

    private var seaTiles: [SKSpriteNode] = []
    private var tileHeight: CGFloat = 0
    private var scenicProps: [(node: SKSpriteNode, speedMultiplier: CGFloat)] = []
    private var clouds: [(node: SKSpriteNode, speed: CGFloat)] = []
    private var nextEventIndex: Int = 0
    private var cloudSpawnTimer: TimeInterval = 0.8

    init(worldNode: SKNode, level: LevelConfig, enemiesCatalog: EnemiesCatalog) {
        self.worldNode = worldNode
        self.level = level
        self.enemiesCatalog = enemiesCatalog
    }

    func setup(sceneSize: CGSize) {
        guard let worldNode else { return }
        seaTiles.forEach { $0.removeFromParent() }
        seaTiles.removeAll()
        scenicProps.forEach { $0.node.removeFromParent() }
        scenicProps.removeAll()
        clouds.forEach { $0.node.removeFromParent() }
        clouds.removeAll()
        nextEventIndex = 0
        cloudSpawnTimer = 0.6

        let seaTexture = SKTexture(imageNamed: level.seaTileSprite)
        seaTexture.filteringMode = .linear

        // Square tile stretched proportionally to cover full scene width seamlessly
        let tileSide = max(sceneSize.width, sceneSize.height * 0.65)
        self.tileHeight = tileSide
        let tilesNeeded = Int(ceil(sceneSize.height / tileSide)) + 2

        for i in 0..<tilesNeeded {
            let tile = SKSpriteNode(texture: seaTexture, size: CGSize(width: tileSide, height: tileSide))
            tile.anchorPoint = CGPoint(x: 0.5, y: 0.0)
            tile.position = CGPoint(x: sceneSize.width * 0.5, y: CGFloat(i) * tileSide)
            tile.zPosition = ZLayer.sea
            worldNode.addChild(tile)
            seaTiles.append(tile)
        }

        // Pre-seed two atmospheric clouds for instant depth on launch
        spawnCloud(sceneSize: sceneSize, y: sceneSize.height * 0.72, xNormalized: 0.14)
        spawnCloud(sceneSize: sceneSize, y: sceneSize.height * 0.36, xNormalized: 0.86)
    }

    func update(
        dt: TimeInterval,
        stageTime: TimeInterval,
        sceneSize: CGSize,
        onSpawnCoastalTarget: (CoastalStructureNode) -> Void
    ) {
        let baseSpeed = CGFloat(level.scrollSpeed)

        // 1. Scroll seamless ocean tiles
        let dy = baseSpeed * CGFloat(dt)
        for tile in seaTiles {
            tile.position.y -= dy
        }
        if let highestY = seaTiles.map(\.position.y).max() {
            var currentTop = highestY
            for tile in seaTiles where tile.position.y + tileHeight < -4 {
                tile.position.y = currentTop + tileHeight
                currentTop = tile.position.y
            }
        }

        // 2. Trigger data-driven coastal islands, boats, and structures
        while nextEventIndex < level.environmentEvents.count,
              level.environmentEvents[nextEventIndex].time <= stageTime {
            let event = level.environmentEvents[nextEventIndex]
            nextEventIndex += 1
            spawnEnvironmentEvent(event, sceneSize: sceneSize, onSpawnCoastalTarget: onSpawnCoastalTarget)
        }

        // 3. Scroll islands & boats
        scenicProps.removeAll { item in
            item.node.position.y -= baseSpeed * item.speedMultiplier * CGFloat(dt)
            if item.node.position.y < -item.node.size.height - 120 {
                item.node.removeFromParent()
                return true
            }
            return false
        }

        // 4. Parallax clouds
        cloudSpawnTimer -= dt
        if cloudSpawnTimer <= 0 {
            cloudSpawnTimer = TimeInterval.random(in: 3.4...5.8)
            let sideX: CGFloat = Bool.random() ? CGFloat.random(in: 0.05...0.22) : CGFloat.random(in: 0.78...0.95)
            spawnCloud(sceneSize: sceneSize, y: sceneSize.height + 150, xNormalized: sideX)
        }

        clouds.removeAll { item in
            item.node.position.y -= item.speed * CGFloat(dt)
            if item.node.position.y < -220 {
                item.node.removeFromParent()
                return true
            }
            return false
        }
    }

    private func spawnEnvironmentEvent(
        _ event: LevelConfig.EnvironmentEvent,
        sceneSize: CGSize,
        onSpawnCoastalTarget: (CoastalStructureNode) -> Void
    ) {
        guard let worldNode else { return }

        let texture = SKTexture(imageNamed: event.sprite)
        texture.filteringMode = .linear
        let size = CGSize(width: event.width, height: event.height)
        let x = sceneSize.width * CGFloat(event.xNormalized)
        let y = sceneSize.height + size.height * 0.55

        let node = SKSpriteNode(texture: texture, size: size)
        node.position = CGPoint(x: x, y: y)
        node.zPosition = (event.kind == "boat") ? ZLayer.boat : ZLayer.island
        if event.kind == "boat" {
            // Patrol boat sails slightly angled across the waves
            node.zRotation = CGFloat.random(in: -0.25...0.25)
        }
        worldNode.addChild(node)
        scenicProps.append((node: node, speedMultiplier: CGFloat(event.speedMultiplier)))

        // Attach coastal military structures (AA Battery, Hangar, Radar, Fuel Tanks, Naval Dock)
        if let structures = event.structures {
            for placement in structures {
                guard let def = enemiesCatalog.coastalTargets[placement.targetId] else { continue }
                let pos = CGPoint(x: x + CGFloat(placement.offsetX), y: y + CGFloat(placement.offsetY))
                let structureNode = CoastalStructureNode(definition: def, position: pos)
                worldNode.addChild(structureNode)
                onSpawnCoastalTarget(structureNode)
            }
        }
    }

    private func spawnCloud(sceneSize: CGSize, y: CGFloat, xNormalized: CGFloat) {
        guard let worldNode else { return }
        let name = Bool.random() ? "cloud_soft_1" : "cloud_soft_2"
        let texture = SKTexture(imageNamed: name)
        texture.filteringMode = .linear
        let scale = CGFloat.random(in: 0.34...0.52)
        let cloud = SKSpriteNode(texture: texture)
        cloud.size = CGSize(width: 640 * scale, height: 420 * scale)
        cloud.position = CGPoint(x: sceneSize.width * xNormalized, y: y)
        cloud.alpha = CGFloat.random(in: 0.36...0.54)
        cloud.zPosition = ZLayer.cloud
        worldNode.addChild(cloud)
        let speed = CGFloat(level.scrollSpeed) * CGFloat.random(in: 1.45...1.95)
        clouds.append((node: cloud, speed: speed))
    }
}
