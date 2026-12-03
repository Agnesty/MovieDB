import Foundation

protocol ReviewsInteracting: Sendable {
    func fetchReviews(movieID: Int, page: Int) async throws -> Paginated<Review>
}

final class ReviewsInteractor: ReviewsInteracting {
    private let client: APIClientProtocol

    init(client: APIClientProtocol) {
        self.client = client
    }

    func fetchReviews(movieID: Int, page: Int) async throws -> Paginated<Review> {
        try await client.send(.reviews(movieID: movieID, page: page))
    }
}
