import Foundation

final class MovieListInteractor: MovieListInteracting {
    private let client: APIClientProtocol

    init(client: APIClientProtocol) {
        self.client = client
    }

    func fetchMovies(genreID: Int, page: Int) async throws -> Paginated<Movie> {
        try await client.send(.discoverMovies(genreID: genreID, page: page))
    }
}
