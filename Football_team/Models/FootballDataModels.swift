//
//  FootballDataModels.swift
//  Football_team
//
//  Models of football-data.org: teams, squads, matches, league tables.
//

import Foundation

// MARK: - Team

// football-data.org: GET /v4/competitions/{code}/teams
struct TeamsResponse: Decodable {
    let teams: [Team]
}

struct Team: Decodable {
    let id: Int
    let name: String
    let shortName: String?
    let crest: String?
    let venue: String?
    let founded: Int?
    let squad: [SquadPlayer]?

    var displayName: String {
        shortName ?? name
    }

    /// Some crests are SVG files, which UIImageView cannot show.
    /// The same crest is also available as PNG, so the extension is swapped.
    var crestURL: URL? {
        guard let crest else { return nil }
        let pngPath = crest.hasSuffix(".svg") ? String(crest.dropLast(4)) + ".png" : crest
        return URL(string: pngPath)
    }
}

/// A team from the API together with our own catalog data (league, default rating).
struct ClubItem {
    let club: Club
    let team: Team
}

// MARK: - SquadPlayer

// A player from the squad list of football-data.org.
struct SquadPlayer: Decodable {
    let id: Int
    let name: String
    let position: String?
    let dateOfBirth: String?
    let nationality: String?

    var positionGroup: Position {
        Position(apiValue: position)
    }

    /// Age in full years, worked out from the date of birth.
    var age: Int? {
        guard let dateOfBirth,
              let birthDate = DateFormatter.apiDay.date(from: String(dateOfBirth.prefix(10))) else {
            return nil
        }
        return Calendar.current.dateComponents([.year], from: birthDate, to: Date()).year
    }
}

// MARK: - Match

// football-data.org: GET /v4/teams/{id}/matches
struct MatchesResponse: Decodable {
    let matches: [Match]
}

struct Match: Decodable {
    let id: Int
    let utcDate: String
    let status: String
    let competition: Competition
    let homeTeam: MatchTeam
    let awayTeam: MatchTeam
    let score: Score

    struct Competition: Decodable {
        let name: String
    }

    struct MatchTeam: Decodable {
        let id: Int?
        let name: String?
        let shortName: String?

        var displayName: String {
            shortName ?? name ?? "—"
        }
    }

    struct Score: Decodable {
        let fullTime: Goals
    }

    struct Goals: Decodable {
        let home: Int?
        let away: Int?
    }

    // MARK: - Computed properties

    var date: Date? {
        ISO8601DateFormatter().date(from: utcDate)
    }

    var isFinished: Bool {
        status == "FINISHED"
    }

    var isUpcoming: Bool {
        status == "SCHEDULED" || status == "TIMED"
    }

    var teamsText: String {
        "\(homeTeam.displayName) – \(awayTeam.displayName)"
    }

    var scoreText: String {
        guard let home = score.fullTime.home, let away = score.fullTime.away else {
            return "vs"
        }
        return "\(home) : \(away)"
    }

    /// Win, draw or loss from the point of view of the given team.
    func result(for teamId: Int) -> MatchResult? {
        guard isFinished,
              let home = score.fullTime.home,
              let away = score.fullTime.away else {
            return nil
        }
        let isHome = homeTeam.id == teamId
        let goalsFor = isHome ? home : away
        let goalsAgainst = isHome ? away : home
        if goalsFor > goalsAgainst { return .win }
        if goalsFor < goalsAgainst { return .loss }
        return .draw
    }
}

enum MatchResult {
    case win
    case draw
    case loss

    var shortTitle: String {
        switch self {
        case .win: return "W"
        case .draw: return "D"
        case .loss: return "L"
        }
    }
}

// MARK: - Standing

// football-data.org: GET /v4/competitions/{code}/standings
struct StandingsResponse: Decodable {
    let standings: [StandingGroup]
}

struct StandingGroup: Decodable {
    /// "TOTAL", "HOME" or "AWAY". The app uses only "TOTAL".
    let type: String
    let table: [Standing]
}

struct Standing: Decodable {
    let position: Int
    let team: TeamReference
    let played: Int
    let won: Int
    let draw: Int
    let lost: Int
    let points: Int
    let goalDifference: Int

    struct TeamReference: Decodable {
        let id: Int
        let name: String
    }

    /// The API calls it "playedGames"; the app calls it "played".
    enum CodingKeys: String, CodingKey {
        case position
        case team
        case played = "playedGames"
        case won
        case draw
        case lost
        case points
        case goalDifference
    }

    var titleText: String {
        "\(position)\(Self.ordinalSuffix(for: position)) place · \(points) points"
    }

    var detailText: String {
        let difference = goalDifference > 0 ? "+\(goalDifference)" : "\(goalDifference)"
        return "\(played) played · \(won) won, \(draw) drawn, \(lost) lost · goal difference \(difference)"
    }

    /// 1 -> "st", 2 -> "nd", 3 -> "rd", 11 -> "th".
    private static func ordinalSuffix(for number: Int) -> String {
        if (11...13).contains(number % 100) { return "th" }
        switch number % 10 {
        case 1: return "st"
        case 2: return "nd"
        case 3: return "rd"
        default: return "th"
        }
    }
}
