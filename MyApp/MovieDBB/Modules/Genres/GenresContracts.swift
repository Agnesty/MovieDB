import Foundation

protocol GenresInteracting: Sendable {
    func fetchGenres() async throws -> [Genre]
}

@MainActor
protocol GenresRouting {
    func makeMovieList(for genre: Genre) -> MovieListView
}
