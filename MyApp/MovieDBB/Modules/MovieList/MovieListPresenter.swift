import Foundation
import Observation

@MainActor
@Observable
final class MovieListPresenter {
    let genre: Genre
    let list: PagedList<Movie>

    private let router: MovieListRouting
    private let imageURLBuilder: @Sendable (String?) -> URL?

    init(
        genre: Genre,
        interactor: MovieListInteracting,
        router: MovieListRouting,
        imageURLBuilder: @escaping @Sendable (String?) -> URL?
    ) {
        self.genre = genre
        self.router = router
        self.imageURLBuilder = imageURLBuilder
        let genreID = genre.id
        self.list = PagedList { page in
            try await interactor.fetchMovies(genreID: genreID, page: page)
        }
    }

    func loadIfNeeded() async {
        guard list.state == .idle else { return }
        await list.reload()
    }

    func movieDidAppear(_ movie: Movie) {
        Task { await list.loadNextIfNeeded(current: movie) }
    }

    func posterURL(for movie: Movie) -> URL? {
        imageURLBuilder(movie.posterPath)
    }

    func subtitle(for movie: Movie) -> String {
        var parts: [String] = []
        if let year = Formatters.year(from: movie.releaseDate) { parts.append(year) }
        if movie.voteAverage > 0 { parts.append("★ \(Formatters.rating(movie.voteAverage))") }
        return parts.joined(separator: "  ·  ")
    }

    func detailView(for movie: Movie) -> MovieDetailView {
        router.makeMovieDetail(movieID: movie.id)
    }
}
