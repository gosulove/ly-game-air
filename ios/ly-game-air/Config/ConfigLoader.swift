import Foundation

enum ConfigLoaderError: Error, LocalizedError {
    case missingResource(String)
    case decodingFailed(String, Error)

    var errorDescription: String? {
        switch self {
        case .missingResource(let name):
            return "Missing bundled configuration file: \(name).json"
        case .decodingFailed(let name, let underlying):
            return "Failed to decode \(name).json: \(underlying.localizedDescription)"
        }
    }
}

final class ConfigLoader {
    static let shared = ConfigLoader()

    private let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    func loadStageBundle(levelFile: String = "level_01") throws -> GameDataBundle {
        let gameConfig: GameConfig = try decode("game_config")
        let aircraft: AircraftCatalog = try decode("aircraft")
        let weapons: WeaponsConfig = try decode("weapons")
        let enemies: EnemiesCatalog = try decode("enemies")
        let level: LevelConfig = try decode(levelFile)
        return GameDataBundle(
            gameConfig: gameConfig,
            aircraft: aircraft,
            weapons: weapons,
            enemies: enemies,
            level: level
        )
    }

    func decode<T: Decodable>(_ resourceName: String) throws -> T {
        let url = bundle.url(forResource: resourceName, withExtension: "json", subdirectory: "Config")
            ?? bundle.url(forResource: resourceName, withExtension: "json")

        guard let fileURL = url else {
            throw ConfigLoaderError.missingResource(resourceName)
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            return try decoder.decode(T.self, from: data)
        } catch {
            throw ConfigLoaderError.decodingFailed(resourceName, error)
        }
    }
}
