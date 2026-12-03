import Foundation

final class GenresInteractor: GenresInteracting {
    private let client: APIClientProtocol

    init(client: APIClientProtocol) {
        self.client = client
    }

    func fetchGenres() async throws -> [Genre] {
        let response: GenreResponse = try await client.send(.genres())
        return response.genres.sorted { $0.name < $1.name }
    }
}
