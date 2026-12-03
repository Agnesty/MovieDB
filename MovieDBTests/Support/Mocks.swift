import Foundation
@testable import MovieDB

// MARK: - Networking mocks

/// `APIClientProtocol` whose behaviour is defined per test through a handler.
final class MockAPIClient: APIClientProtocol, @unchecked Sendable {
    private let lock = NSLock()
    private var _requests: [Endpoint] = []
    var handler: @Sendable (Endpoint) async throws -> Any

    init(handler: @escaping @Sendable (Endpoint) async throws -> Any = { _ in throw APIError.unknown }) {
        self.handler = handler
    }

    var requests: [Endpoint] { lock.withLock { _requests } }

    func send<T: Decodable & Sendable>(_ endpoint: Endpoint) async throws -> T {
        lock.withLock { _requests.append(endpoint) }
        guard let value = try await handler(endpoint) as? T else { throw APIError.decoding }
        return value
    }
}

/// `HTTPSession` returning a canned response, or throwing a canned error.
final class StubSession: HTTPSession, @unchecked Sendable {
    private let lock = NSLock()
    private var _lastRequest: URLRequest?
    let result: Result<(Data, Int), Error>

    init(status: Int = 200, json: String = "{}") {
        result = .success((Data(json.utf8), status))
    }

    init(error: Error) {
        result = .failure(error)
    }

    var lastRequest: URLRequest? { lock.withLock { _lastRequest } }

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        lock.withLock { _lastRequest = request }
        switch result {
        case let .success((data, status)):
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
            return (data, response)
        case let .failure(error):
            throw error
        }
    }
}

// MARK: - Interactor mocks

final class MockGenresInteractor: GenresInteracting, @unchecked Sendable {
    var result: Result<[Genre], Error>
    init(result: Result<[Genre], Error>) { self.result = result }
    func fetchGenres() async throws -> [Genre] { try result.get() }
}

final class MockMovieDetailInteractor: MovieDetailInteracting, @unchecked Sendable {
    var detail: Result<MovieDetail, Error>
    var trailer: Result<Video?, Error>
    init(detail: Result<MovieDetail, Error>, trailer: Result<Video?, Error>) {
        self.detail = detail
        self.trailer = trailer
    }
    func fetchDetail(id: Int) async throws -> MovieDetail { try detail.get() }
    func fetchTrailer(movieID: Int) async throws -> Video? { try trailer.get() }
}

// MARK: - Fixtures

enum Fixtures {
    static let config = AppConfig(host: "example.test", apiKey: "TEST_KEY", imageBaseURL: "https://img.test/t/p")

    static func dependencies(client: APIClientProtocol) -> AppDependencies {
        AppDependencies(apiClient: client, config: config)
    }

    static let action = Genre(id: 28, name: "Action")
    static let comedy = Genre(id: 35, name: "Comedy")

    static func movie(_ id: Int) -> Movie {
        Movie(id: id, title: "Movie \(id)", overview: "Overview", posterPath: "/p\(id).jpg", releaseDate: "2024-01-01", voteAverage: 7.5)
    }

    static func page(_ page: Int, of total: Int, ids: [Int]) -> Paginated<Movie> {
        Paginated(page: page, results: ids.map(movie), totalPages: total, totalResults: total * 20)
    }

    static func detail(id: Int = 1) -> MovieDetail {
        MovieDetail(
            id: id, title: "Movie \(id)", tagline: "Tag", overview: "Overview",
            posterPath: "/p.jpg", backdropPath: "/b.jpg", releaseDate: "2024-05-17",
            runtime: 135, voteAverage: 7.456, voteCount: 100, genres: [action], status: "Released"
        )
    }

    static func video(key: String = "abc123", site: String = "YouTube", type: String = "Trailer", official: Bool? = true) -> Video {
        Video(id: key, key: key, site: site, type: type, official: official)
    }
}
