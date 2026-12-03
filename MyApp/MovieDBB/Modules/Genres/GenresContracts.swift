import Foundation

/// Interactor: business logic / data access for the genre list.
protocol GenresInteracting: Sendable {
    func fetchGenres() async throws -> [Genre]
}

/// Router: builds the next module. Presenter never creates views itself.
@MainActor
protocol GenresRouting {
    func makeMovieList(for genre: Genre) -> MovieListView
}
