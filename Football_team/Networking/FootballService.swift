//
//  FootballService.swift
//  Football_team
//
//  Turns API responses into the data each screen needs.
//  View controllers call this service and never build URLs themselves.
//

import Foundation

// MARK: - FootballService

/// Data of the club screen.
struct ClubDetails {
    let standing: Standing?
    let lastMatches: [Match]
    let nextMatch: Match?
}

final class FootballService {

    static let shared = FootballService()

    private let client: APIClient
    private let lastMatchesCount = 5

    init(client: APIClient = .shared) {
        self.client = client
    }

    // MARK: - Clubs

    /// Loads the teams of each league (one request per league)
    /// and keeps only the clubs of the catalog, in catalog order.
    func fetchClubs(completion: @escaping (Result<[ClubItem], APIError>) -> Void) {
        let group = DispatchGroup()
        var teamsById: [Int: Team] = [:]
        var firstError: APIError?

        for league in ClubCatalog.leagues {
            group.enter()
            client.fetch(.competitionTeams(league), as: TeamsResponse.self) { result in
                switch result {
                case .success(let response):
                    for team in response.teams {
                        teamsById[team.id] = team
                    }
                case .failure(let error):
                    firstError = firstError ?? error
                }
                group.leave()
            }
        }

        group.notify(queue: .main) {
            let items = ClubCatalog.clubs.compactMap { club -> ClubItem? in
                guard let team = teamsById[club.id] else { return nil }
                return ClubItem(club: club, team: team)
            }
            if items.isEmpty, let firstError {
                completion(.failure(firstError))
            } else {
                completion(.success(items))
            }
        }
    }

    // MARK: - Club details

    /// Loads the league table and the matches of the club at the same time.
    func fetchDetails(for club: Club, completion: @escaping (Result<ClubDetails, APIError>) -> Void) {
        let group = DispatchGroup()
        var standing: Standing?
        var matches: [Match] = []
        var firstError: APIError?

        group.enter()
        client.fetch(.standings(club.league), as: StandingsResponse.self) { result in
            switch result {
            case .success(let response):
                let total = response.standings.first { $0.type == "TOTAL" }
                standing = total?.table.first { $0.team.id == club.id }
            case .failure(let error):
                firstError = firstError ?? error
            }
            group.leave()
        }

        group.enter()
        client.fetch(.teamMatches(teamId: club.id), as: MatchesResponse.self) { result in
            switch result {
            case .success(let response):
                matches = response.matches
            case .failure(let error):
                firstError = firstError ?? error
            }
            group.leave()
        }

        group.notify(queue: .main) { [lastMatchesCount] in
            if let firstError {
                completion(.failure(firstError))
                return
            }
            let sorted = matches.sorted { ($0.date ?? .distantPast) < ($1.date ?? .distantPast) }
            let details = ClubDetails(
                standing: standing,
                lastMatches: Array(sorted.filter { $0.isFinished }.suffix(lastMatchesCount).reversed()),
                nextMatch: sorted.first { $0.isUpcoming }
            )
            completion(.success(details))
        }
    }

    // MARK: - Player profile

    /// Finds the player on TheSportsDB, then loads the former teams.
    /// 1. Search by the short name ("Pedri").
    /// 2. If no result is the right player, search again with the full name
    ///    from players_stats.json ("Pedro Gonzalez Lopez").
    func fetchProfile(for player: SquadPlayer,
                      teamName: String,
                      completion: @escaping (Result<PlayerProfile, APIError>) -> Void) {
        searchPlayer(named: player.name, for: player, teamName: teamName) { [weak self] result in
            guard let self else { return }
            switch result {
            case .failure(let error):
                completion(.failure(error))
            case .success(let match?):
                self.loadFormerTeams(of: match, completion: completion)
            case .success(nil):
                self.searchByFullName(for: player, teamName: teamName, completion: completion)
            }
        }
    }

    /// Second try with the full name stored in players_stats.json.
    private func searchByFullName(for player: SquadPlayer,
                                  teamName: String,
                                  completion: @escaping (Result<PlayerProfile, APIError>) -> Void) {
        let noProfile = PlayerProfile(player: nil, formerTeams: [])
        guard let fullName = PlayerStatsStore.shared.stats(forPlayerNamed: player.name)?.fullName else {
            completion(.success(noProfile))
            return
        }
        searchPlayer(named: fullName, for: player, teamName: teamName) { [weak self] result in
            if case .success(let match?) = result, let self {
                self.loadFormerTeams(of: match, completion: completion)
            } else {
                completion(.success(noProfile))
            }
        }
    }

    private func searchPlayer(named name: String,
                              for player: SquadPlayer,
                              teamName: String,
                              completion: @escaping (Result<SportsDBPlayer?, APIError>) -> Void) {
        client.fetch(.searchPlayer(name: name), as: SportsDBPlayerResponse.self) { result in
            completion(result.map { response in
                Self.bestMatch(in: response.player ?? [], for: player, teamName: teamName)
            })
        }
    }

    private func loadFormerTeams(of match: SportsDBPlayer,
                                 completion: @escaping (Result<PlayerProfile, APIError>) -> Void) {
        client.fetch(.formerTeams(playerId: match.id), as: FormerTeamsResponse.self) { result in
            let formerTeams = (try? result.get())?.formerTeams ?? []
            completion(.success(PlayerProfile(player: match, formerTeams: formerTeams)))
        }
    }

    /// Several players can have the same name (there is more than one "Pedri"),
    /// so the search result is checked by date of birth, then by club.
    /// If nothing matches, no player is returned rather than a wrong one.
    private static func bestMatch(in candidates: [SportsDBPlayer],
                                  for player: SquadPlayer,
                                  teamName: String) -> SportsDBPlayer? {
        let footballers = candidates.filter { $0.sport == "Soccer" }

        if let birthDate = player.dateOfBirth?.prefix(10),
           let sameBirthday = footballers.first(where: { $0.dateBorn?.prefix(10) == birthDate }) {
            return sameBirthday
        }

        // The two APIs write club names differently ("Club Atlético de Madrid" and
        // "Atlético Madrid"), so the names match when they share a word.
        let clubWords = significantWords(in: teamName)
        return footballers.first { candidate in
            guard let team = candidate.team else { return false }
            return !clubWords.isDisjoint(with: significantWords(in: team))
        }
    }

    /// Words that are too common in club names to tell two clubs apart.
    private static let commonClubWords: Set<String> = ["club", "football", "united", "city", "real", "sport", "sporting"]

    /// "FC Barcelona" -> ["barcelona"]
    private static func significantWords(in text: String) -> Set<String> {
        let words = simplified(text)
            .split { !$0.isLetter }
            .map(String.init)
            .filter { $0.count >= 4 && !commonClubWords.contains($0) }
        return Set(words)
    }

    /// "FC Barcelona" -> "fc barcelona", "Atlético" -> "atletico".
    private static func simplified(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
