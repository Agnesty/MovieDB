import Foundation

final class MovieDetailInteractor: MovieDetailInteracting {
    private let client: APIClientProtocol

    init(client: APIClientProtocol) {
        self.client = client
    }

    func fetchDetail(id: Int) async throws -> MovieDetail {
        try await client.send(.movieDetail(id: id))
    }

    func fetchTrailer(movieID: Int) async throws -> Video? {
        let response: VideoResponse = try await client.send(.videos(movieID: movieID))
        return response.results.bestYouTubeTrailer
    }
}
