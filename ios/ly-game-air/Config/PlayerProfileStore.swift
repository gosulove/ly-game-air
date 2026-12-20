import Foundation

/// Persists the player's pilot name and selected aircraft in UserDefaults.
final class PlayerProfileStore {
    static let defaultKey = "air_war_player_name"
    static let defaultAircraftKey = "air_war_selected_aircraft_id"

    private let defaults: UserDefaults
    private let storageKey: String
    private let aircraftStorageKey: String

    init(
        defaults: UserDefaults = .standard,
        storageKey: String = PlayerProfileStore.defaultKey,
        aircraftStorageKey: String = PlayerProfileStore.defaultAircraftKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
        self.aircraftStorageKey = aircraftStorageKey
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

    var savedAircraftId: String? {
        guard let raw = defaults.string(forKey: aircraftStorageKey) else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    func saveAircraftId(_ aircraftId: String) {
        let trimmed = aircraftId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        defaults.set(trimmed, forKey: aircraftStorageKey)
    }
}
