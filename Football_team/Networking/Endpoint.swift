//
//  Endpoint.swift
//  Football_team
//
//  Every request the app makes, and the API keys they use.
//

import Foundation

// MARK: - APIConfig

// Reads the API keys. The keys are not written in the code:
// Secrets.xcconfig (not in git) -> build settings -> Info.plist -> here.
enum APIConfig {

    // MARK: - Keys

    static var footballDataKey: String? {
        value(forInfoKey: "FootballDataAPIKey")
    }

    static var sportsDBKey: String? {
        value(forInfoKey: "SportsDBAPIKey")
    }

    // MARK: - Private

    private static func value(forInfoKey key: String) -> String? {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: key) as? String else {
            return nil
        }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        // When Secrets.xcconfig is missing, the value is empty or stays as "$(NAME)".
        // "PASTE_..." is the placeholder of Secrets.example.xcconfig.
        guard !trimmed.isEmpty, !trimmed.hasPrefix("$("), !trimmed.hasPrefix("PASTE_") else {
            return nil
        }
        return trimmed
    }
}

// MARK: - Endpoint

// Every request the app makes, in one place.
enum Endpoint {
    case competitionTeams(League)
    case standings(League)
    case teamMatches(teamId: Int)
    case searchPlayer(name: String)
    case formerTeams(playerId: String)

    /// The two APIs have different limits, so each has its own rate limiter.
    enum Host {
        case footballData
        case sportsDB
    }

    var host: Host {
        switch self {
        case .competitionTeams, .standings, .teamMatches:
            return .footballData
        case .searchPlayer, .formerTeams:
            return .sportsDB
        }
    }

    // MARK: - Request

    func makeRequest() -> Result<URLRequest, APIError> {
        switch host {
        case .footballData:
            return makeFootballDataRequest()
        case .sportsDB:
            return makeSportsDBRequest()
        }
    }

    // MARK: - Private

    private func makeFootballDataRequest() -> Result<URLRequest, APIError> {
        guard let key = APIConfig.footballDataKey else {
            return .failure(.missingAPIKey)
        }
        let path: String
        switch self {
        case .competitionTeams(let league):
            path = "competitions/\(league.rawValue)/teams"
        case .standings(let league):
            path = "competitions/\(league.rawValue)/standings"
        case .teamMatches(let teamId):
            path = "teams/\(teamId)/matches"
        case .searchPlayer, .formerTeams:
            return .failure(.invalidURL)
        }
        guard let url = URL(string: "https://api.football-data.org/v4/" + path) else {
            return .failure(.invalidURL)
        }
        var request = URLRequest(url: url)
        request.setValue(key, forHTTPHeaderField: "X-Auth-Token")
        return .success(request)
    }

    private func makeSportsDBRequest() -> Result<URLRequest, APIError> {
        guard let key = APIConfig.sportsDBKey else {
            return .failure(.missingAPIKey)
        }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "www.thesportsdb.com"
        switch self {
        case .searchPlayer(let name):
            components.path = "/api/v1/json/\(key)/searchplayers.php"
            // TheSportsDB expects "Pedro_Gonzalez_Lopez": no accents, no apostrophes,
            // "_" instead of spaces.
            let searchName = name
                .folding(options: .diacriticInsensitive, locale: nil)
                .replacingOccurrences(of: "'", with: "")
                .replacingOccurrences(of: " ", with: "_")
            components.queryItems = [URLQueryItem(name: "p", value: searchName)]
        case .formerTeams(let playerId):
            components.path = "/api/v1/json/\(key)/lookupformerteams.php"
            components.queryItems = [URLQueryItem(name: "id", value: playerId)]
        case .competitionTeams, .standings, .teamMatches:
            return .failure(.invalidURL)
        }
        guard let url = components.url else {
            return .failure(.invalidURL)
        }
        return .success(URLRequest(url: url))
    }
}
