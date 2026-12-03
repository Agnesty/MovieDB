import Foundation
import Observation

@MainActor
@Observable
final class MovieDetailPresenter {
    enum State: Equatable {
        case idle
        case loading
        case loaded(MovieDetail)
        case failed(String)
    }

    /// The trailer is optional content: its failure must never block the detail screen.
    enum TrailerState: Equatable {
        case loading
        case available(key: String)
        case unavailable
        case failed
    }

    private(set) var state: State = .idle
    private(set) var trailerState: TrailerState = .loading

    private let movieID: Int
    private let interactor: MovieDetailInteracting
    private let router: MovieDetailRouting
    private let imageURLBuilder: @Sendable (String?, String) -> URL?

    init(
        movieID: Int,
        interactor: MovieDetailInteracting,
        router: MovieDetailRouting,
        imageURLBuilder: @escaping @Sendable (String?, String) -> URL?
    ) {
        self.movieID = movieID
        self.interactor = interactor
        self.router = router
        self.imageURLBuilder = imageURLBuilder
    }

    func loadIfNeeded() async {
        guard state == .idle else { return }
        await load()
    }

    func load() async {
        if case .loading = state { return }
        state = .loading
        trailerState = .loading

        let interactor = self.interactor
        let id = movieID
        let trailerTask = Task { try await interactor.fetchTrailer(movieID: id) }

        do {
            let detail = try await interactor.fetchDetail(id: id)
            state = .loaded(detail)
        } catch is CancellationError {
            trailerTask.cancel()
            state = .idle
            return
        } catch {
            trailerTask.cancel()
            state = .failed(APIError.from(error).errorDescription ?? "Something went wrong.")
            return
        }

        await applyTrailerResult(from: trailerTask)
    }

    /// Retries only the trailer request, leaving the already-loaded detail on screen.
    func retryTrailer() async {
        guard trailerState == .failed else { return }
        trailerState = .loading
        let interactor = self.interactor
        let id = movieID
        await applyTrailerResult(from: Task { try await interactor.fetchTrailer(movieID: id) })
    }

    private func applyTrailerResult(from task: Task<Video?, Error>) async {
        do {
            if let video = try await task.value {
                trailerState = .available(key: video.key)
            } else {
                trailerState = .unavailable
            }
        } catch {
            trailerState = .failed
        }
    }

    // MARK: - View helpers

    func backdropURL(for detail: MovieDetail) -> URL? {
        imageURLBuilder(detail.backdropPath ?? detail.posterPath, "w780")
    }

    func posterURL(for detail: MovieDetail) -> URL? {
        imageURLBuilder(detail.posterPath, "w342")
    }

    func metadata(for detail: MovieDetail) -> String {
        var parts: [String] = []
        if let year = Formatters.year(from: detail.releaseDate) { parts.append(year) }
        if let runtime = Formatters.runtime(minutes: detail.runtime) { parts.append(runtime) }
        if detail.voteCount > 0 {
            parts.append("★ \(Formatters.rating(detail.voteAverage)) (\(detail.voteCount))")
        }
        return parts.joined(separator: "  ·  ")
    }

    // MARK: - Navigation

    func reviewsView(for detail: MovieDetail) -> ReviewsView {
        router.makeReviews(movieID: detail.id, movieTitle: detail.title)
    }

    func trailerView(key: String, movieTitle: String) -> TrailerView {
        router.makeTrailer(videoKey: key, movieTitle: movieTitle)
    }
}
