//
//  AppModels.swift
//  Football_team
//
//  The app's own data: leagues, the 20 clubs, positions and player ratings.
//

import Foundation

// MARK: - League

/// The five leagues of the app. The raw value is the competition code of football-data.org.
enum League: String, CaseIterable {
    case laLiga = "PD"
    case premierLeague = "PL"
    case bundesliga = "BL1"
    case serieA = "SA"
    case ligue1 = "FL1"

    var displayName: String {
        switch self {
        case .laLiga: return "La Liga"
        case .premierLeague: return "Premier League"
        case .bundesliga: return "Bundesliga"
        case .serieA: return "Serie A"
        case .ligue1: return "Ligue 1"
        }
    }

    var country: String {
        switch self {
        case .laLiga: return "Spain"
        case .premierLeague: return "England"
        case .bundesliga: return "Germany"
        case .serieA: return "Italy"
        case .ligue1: return "France"
        }
    }
}

// MARK: - Club

// The 20 clubs that the app shows. Only the ids are stored here:
// names, crests and squads are loaded from the API.
struct Club {
    /// Team id on football-data.org.
    let id: Int
    let league: League
    /// Rating shown before the user rates the club (1...5).
    let defaultRating: Int
}

enum ClubCatalog {

    static let clubs: [Club] = [
        Club(id: 81, league: .laLiga, defaultRating: 5),          // Barcelona
        Club(id: 86, league: .laLiga, defaultRating: 5),          // Real Madrid
        Club(id: 78, league: .laLiga, defaultRating: 4),          // Atlético Madrid
        Club(id: 77, league: .laLiga, defaultRating: 4),          // Athletic Bilbao
        Club(id: 90, league: .laLiga, defaultRating: 3),          // Real Betis
        Club(id: 61, league: .premierLeague, defaultRating: 4),   // Chelsea
        Club(id: 57, league: .premierLeague, defaultRating: 5),   // Arsenal
        Club(id: 65, league: .premierLeague, defaultRating: 5),   // Manchester City
        Club(id: 66, league: .premierLeague, defaultRating: 3),   // Manchester United
        Club(id: 73, league: .premierLeague, defaultRating: 3),   // Tottenham
        Club(id: 64, league: .premierLeague, defaultRating: 5),   // Liverpool
        Club(id: 5, league: .bundesliga, defaultRating: 5),       // Bayern
        Club(id: 4, league: .bundesliga, defaultRating: 4),       // Borussia Dortmund
        Club(id: 109, league: .serieA, defaultRating: 4),         // Juventus
        Club(id: 108, league: .serieA, defaultRating: 5),         // Inter
        Club(id: 113, league: .serieA, defaultRating: 4),         // Napoli
        Club(id: 98, league: .serieA, defaultRating: 4),          // Milan
        Club(id: 100, league: .serieA, defaultRating: 3),         // Roma
        Club(id: 524, league: .ligue1, defaultRating: 5),         // PSG
        Club(id: 521, league: .ligue1, defaultRating: 3)          // Lille
    ]

    /// Leagues that have at least one club in the catalog, in catalog order.
    static var leagues: [League] {
        var result: [League] = []
        for club in clubs where !result.contains(club.league) {
            result.append(club.league)
        }
        return result
    }
}

// MARK: - Position

/// The four groups of positions on the squad screen.
enum Position: Int, CaseIterable {
    case goalkeeper
    case defender
    case midfielder
    case forward

    /// The API sends detailed positions ("Centre-Back", "Left Winger")
    /// or general ones ("Defence", "Offence"). Both are mapped to a group.
    init(apiValue: String?) {
        let value = (apiValue ?? "").lowercased()
        switch value {
        case let text where text.contains("goalkeeper"):
            self = .goalkeeper
        case let text where text.contains("midfield"):
            self = .midfielder
        case let text where text.contains("back") || text.contains("defen"):
            self = .defender
        default:
            self = .forward
        }
    }

    var title: String {
        switch self {
        case .goalkeeper: return "Goalkeepers"
        case .defender: return "Defenders"
        case .midfielder: return "Midfielders"
        case .forward: return "Forwards"
        }
    }
}

// MARK: - PlayerStats

// Player ratings (0...100). No free API has them, so they are stored
// in the local file players_stats.json.
// Outfield players and goalkeepers have different ratings, as in EA FC.
struct PlayerStats: Decodable {

    // MARK: - Common

    /// Overall rating written in the JSON file (optional).
    private let overallRating: Int?
    /// Full name for players known by one name ("Pedri" -> "Pedro Gonzalez Lopez").
    /// Used to find the player on TheSportsDB (optional).
    let fullName: String?

    // MARK: - Outfield players

    let pace: Int?
    let shooting: Int?
    let passing: Int?
    let dribbling: Int?
    let defending: Int?
    let physical: Int?

    // MARK: - Goalkeepers

    let diving: Int?
    let handling: Int?
    let kicking: Int?
    let reflexes: Int?
    let speed: Int?
    let positioning: Int?

    enum CodingKeys: String, CodingKey {
        case overallRating = "overall"
        case fullName
        case pace, shooting, passing, dribbling, defending, physical
        case diving, handling, kicking, reflexes, speed, positioning
    }

    // MARK: - Computed properties

    /// A goalkeeper's entry has goalkeeper ratings instead of outfield ones.
    var isGoalkeeper: Bool {
        diving != nil
    }

    /// Title and value of each rating, in the order the screen shows them.
    /// Ratings missing from the file are skipped.
    var items: [(title: String, value: Int)] {
        let all: [(String, Int?)] = isGoalkeeper
            ? [("Diving", diving), ("Handling", handling), ("Kicking", kicking),
               ("Reflexes", reflexes), ("Speed", speed), ("Positioning", positioning)]
            : [("Pace", pace), ("Shooting", shooting), ("Passing", passing),
               ("Dribbling", dribbling), ("Defending", defending), ("Physical", physical)]
        return all.compactMap { title, value in
            value.map { (title: title, value: $0) }
        }
    }

    /// The rating from the JSON file. If the file has none,
    /// the average of the other ratings is used.
    var overall: Int {
        if let overallRating {
            return overallRating
        }
        let values = items.map { $0.value }
        return values.isEmpty ? 0 : values.reduce(0, +) / values.count
    }
}
