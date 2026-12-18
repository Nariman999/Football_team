//
//  Storage.swift
//  Football_team
//
//  Data saved on the phone: the user's ratings (UserDefaults)
//  and player ratings (players_stats.json).
//

import Foundation

// MARK: - RatingStore

// Saves the user's rating and favourite clubs in UserDefaults,
// so they stay after the app is closed.
struct RatingStore {

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    // MARK: - Rating

    /// The user's rating, or the default rating of the catalog if the user has not rated yet.
    func rating(for club: Club) -> Int {
        let saved = defaults.integer(forKey: ratingKey(for: club))
        return saved > 0 ? saved : club.defaultRating
    }

    func setRating(_ rating: Int, for club: Club) {
        let clamped = min(max(rating, 1), 5)
        defaults.set(clamped, forKey: ratingKey(for: club))
    }

    // MARK: - Favourite

    func isFavorite(_ club: Club) -> Bool {
        defaults.bool(forKey: favoriteKey(for: club))
    }

    func setFavorite(_ isFavorite: Bool, for club: Club) {
        defaults.set(isFavorite, forKey: favoriteKey(for: club))
    }

    // MARK: - Private

    private func ratingKey(for club: Club) -> String {
        "rating.\(club.id)"
    }

    private func favoriteKey(for club: Club) -> String {
        "favorite.\(club.id)"
    }
}

// MARK: - PlayerStatsStore

// Reads players_stats.json from the app bundle.
// The file is a dictionary: player name -> ratings.
struct PlayerStatsStore {

    static let shared = PlayerStatsStore()

    private let statsByName: [String: PlayerStats]

    init(bundle: Bundle = .main, fileName: String = "players_stats") {
        guard let url = bundle.url(forResource: fileName, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: PlayerStats].self, from: data) else {
            statsByName = [:]
            return
        }
        var normalized: [String: PlayerStats] = [:]
        for (name, stats) in decoded {
            normalized[Self.normalize(name)] = stats
        }
        statsByName = normalized
    }

    func stats(forPlayerNamed name: String) -> PlayerStats? {
        statsByName[Self.normalize(name)]
    }

    /// "Pau Cubarsí" and "pau cubarsi" give the same key,
    /// so small differences in spelling do not matter.
    private static func normalize(_ name: String) -> String {
        name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
