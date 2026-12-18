//
//  APIClient.swift
//  Football_team
//
//  Sends requests with URLSession, decodes JSON with Codable,
//  keeps a cache and stays under the APIs' rate limits.
//

import Foundation

// MARK: - APIError

enum APIError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case network(Error)
    case rateLimited
    case invalidAPIKey
    case badStatus(Int)
    case decoding(Error)

    /// Messages shown to the user on the error screen.
    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "API key is missing. Add it to Secrets.xcconfig."
        case .invalidURL:
            return "The request address is invalid."
        case .network:
            return "Could not connect to the internet. Check your connection."
        case .rateLimited:
            return "Too many requests. Please try again in a minute."
        case .invalidAPIKey:
            return "The API key is invalid or has no access to this data."
        case .badStatus(let code):
            return "The server returned an error (code \(code))."
        case .decoding:
            return "Could not read the data sent by the server."
        }
    }
}

// MARK: - RateLimiter

// Free API plans allow only a few requests per minute
// (football-data.org: 10, TheSportsDB: 30). When the limit is reached,
// the next request waits instead of being sent and blocked by the server.
// It is a class, not a struct: every request must share the same list of
// timestamps, so the limiter needs one identity.
final class RateLimiter {

    private let maxRequests: Int
    private let window: TimeInterval
    private var startTimes: [Date] = []
    private let queue = DispatchQueue(label: "RateLimiter.queue")

    init(maxRequests: Int, per window: TimeInterval) {
        self.maxRequests = maxRequests
        self.window = window
    }

    /// Runs `work` now, or later if `maxRequests` already started within `window` seconds.
    func schedule(_ work: @escaping () -> Void) {
        queue.async {
            let now = Date()
            self.startTimes.removeAll { now.timeIntervalSince($0) >= self.window }

            var startTime = now
            if self.startTimes.count >= self.maxRequests {
                let blockingStart = self.startTimes[self.startTimes.count - self.maxRequests]
                startTime = blockingStart.addingTimeInterval(self.window)
            }
            self.startTimes.append(startTime)

            let delay = max(0, startTime.timeIntervalSince(now))
            self.queue.asyncAfter(deadline: .now() + delay, execute: work)
        }
    }
}

// MARK: - APIClient

// Sends requests with URLSession, decodes the JSON with Codable
// and returns the result on the main thread.
// It is a class: all screens share one cache and one set of rate limiters.
final class APIClient {

    static let shared = APIClient()

    // MARK: - Properties

    private let session: URLSession
    private let decoder = JSONDecoder()
    private let cacheLifetime: TimeInterval = 10 * 60
    private var cache: [URL: (data: Data, savedAt: Date)] = [:]
    private let cacheQueue = DispatchQueue(label: "APIClient.cache")
    private let limiters: [Endpoint.Host: RateLimiter] = [
        .footballData: RateLimiter(maxRequests: 9, per: 60),
        .sportsDB: RateLimiter(maxRequests: 25, per: 60)
    ]

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - Public

    func fetch<T: Decodable>(_ endpoint: Endpoint,
                             as type: T.Type,
                             completion: @escaping (Result<T, APIError>) -> Void) {
        let request: URLRequest
        switch endpoint.makeRequest() {
        case .success(let builtRequest):
            request = builtRequest
        case .failure(let error):
            finish(.failure(error), completion: completion)
            return
        }

        guard let url = request.url else {
            finish(.failure(.invalidURL), completion: completion)
            return
        }

        if let cachedData = cachedData(for: url) {
            finish(decode(cachedData, as: type), completion: completion)
            return
        }

        let limiter = limiters[endpoint.host]
        let send: () -> Void = { [weak self] in
            self?.send(request, url: url, as: type, completion: completion)
        }
        if let limiter {
            limiter.schedule(send)
        } else {
            send()
        }
    }

    // MARK: - Private

    private func send<T: Decodable>(_ request: URLRequest,
                                    url: URL,
                                    as type: T.Type,
                                    completion: @escaping (Result<T, APIError>) -> Void) {
        session.dataTask(with: request) { [weak self] data, response, error in
            guard let self else { return }

            if let error {
                self.finish(.failure(.network(error)), completion: completion)
                return
            }
            guard let httpResponse = response as? HTTPURLResponse, let data else {
                self.finish(.failure(.badStatus(0)), completion: completion)
                return
            }
            switch httpResponse.statusCode {
            case 200...299:
                let result = self.decode(data, as: type)
                if case .success = result {
                    self.store(data, for: url)
                }
                self.finish(result, completion: completion)
            case 429:
                self.finish(.failure(.rateLimited), completion: completion)
            case 400, 401, 403:
                self.finish(.failure(.invalidAPIKey), completion: completion)
            default:
                self.finish(.failure(.badStatus(httpResponse.statusCode)), completion: completion)
            }
        }.resume()
    }

    private func decode<T: Decodable>(_ data: Data, as type: T.Type) -> Result<T, APIError> {
        do {
            return .success(try decoder.decode(type, from: data))
        } catch {
            return .failure(.decoding(error))
        }
    }

    /// UIKit may be used only on the main thread, so every result goes there.
    private func finish<T>(_ result: Result<T, APIError>,
                           completion: @escaping (Result<T, APIError>) -> Void) {
        DispatchQueue.main.async {
            completion(result)
        }
    }

    private func cachedData(for url: URL) -> Data? {
        cacheQueue.sync {
            guard let entry = cache[url],
                  Date().timeIntervalSince(entry.savedAt) < cacheLifetime else {
                return nil
            }
            return entry.data
        }
    }

    private func store(_ data: Data, for url: URL) {
        cacheQueue.sync {
            cache[url] = (data, Date())
        }
    }
}
