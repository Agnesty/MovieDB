import Foundation

protocol MovieListInteracting: Sendable {
    func fetchMovies(genreID: Int, page: Int) async throws -> Paginated<Movie>
}

@MainActor
protocol MovieListRouting {
    func makeMovieDetail(movieID: Int) -> MovieDetailView
}
