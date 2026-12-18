//
//  SportsDBModels.swift
//  Football_team
//
//  Models of TheSportsDB: player photo and transfer history.
//

import Foundation

// MARK: - SportsDBPlayer

// TheSportsDB: photo and transfer history of a player.
// GET searchplayers.php?p={name}
// GET lookupformerteams.php?id={idPlayer}
struct SportsDBPlayerResponse: Decodable {
    let player: [SportsDBPlayer]?
}

struct SportsDBPlayer: Decodable {
    let id: String
    let name: String
    let sport: String?
    let team: String?
    let dateBorn: String?
    let thumb: String?
    let cutout: String?
    let height: String?
    let signing: String?

    enum CodingKeys: String, CodingKey {
        case id = "idPlayer"
        case name = "strPlayer"
        case sport = "strSport"
        case team = "strTeam"
        case dateBorn
        case thumb = "strThumb"
        case cutout = "strCutout"
        case height = "strHeight"
        case signing = "strSigning"
    }

    var photoURL: URL? {
        let candidates = [cutout, thumb].compactMap { $0 }.filter { !$0.isEmpty }
        return candidates.first.flatMap { URL(string: $0) }
    }
}

struct FormerTeamsResponse: Decodable {
    let formerTeams: [FormerTeam]?

    enum CodingKeys: String, CodingKey {
        case formerTeams = "formerteams"
    }
}

struct FormerTeam: Decodable {
    let teamName: String
    let joined: String?
    let departed: String?
    let moveType: String?

    enum CodingKeys: String, CodingKey {
        case teamName = "strFormerTeam"
        case joined = "strJoined"
        case departed = "strDeparted"
        case moveType = "strMoveType"
    }

    var moveTypeText: String {
        switch moveType?.lowercased() {
        case "loan": return "loan"
        case "youth": return "youth team"
        default: return "transfer"
        }
    }

    /// For example: "2019 – 2021 · Las Palmas (loan)".
    var lineText: String {
        let start = Self.year(from: joined) ?? "?"
        let end = Self.year(from: departed) ?? "?"
        return "\(start) – \(end) · \(teamName) (\(moveTypeText))"
    }

    private static func year(from text: String?) -> String? {
        guard let text, text.count >= 4 else { return nil }
        return String(text.prefix(4))
    }
}

/// Everything the player screen loads from TheSportsDB.
struct PlayerProfile {
    let player: SportsDBPlayer?
    let formerTeams: [FormerTeam]
}
