import Foundation

protocol MovieDetailInteracting: Sendable {
    func fetchDetail(id: Int) async throws -> MovieDetail
    func fetchTrailer(movieID: Int) async throws -> Video?
}

@MainActor
protocol MovieDetailRouting {
    func makeReviews(movieID: Int, movieTitle: String) -> ReviewsView
    func makeTrailer(videoKey: String, movieTitle: String) -> TrailerView
}
