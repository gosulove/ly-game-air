import Foundation

/// Persists the player's pilot name in UserDefaults for first-launch vs returning welcome screen.
final class PlayerProfileStore {
    static let defaultKey = "air_war_player_name"

    private let defaults: UserDefaults
    private let storageKey: String

    init(defaults: UserDefaults = .standard, storageKey: String = PlayerProfileStore.defaultKey) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    var savedName: String? {
        guard let raw = defaults.string(forKey: storageKey) else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    @discardableResult
    func saveName(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let clamped = String(trimmed.prefix(24))
        defaults.set(clamped, forKey: storageKey)
        return clamped
    }

    func clearName() {
        defaults.removeObject(forKey: storageKey)
    }
}
