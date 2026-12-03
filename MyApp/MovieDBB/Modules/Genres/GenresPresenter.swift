import Foundation
import Observation

@MainActor
@Observable
final class GenresPresenter {
    enum State: Equatable {
        case idle
        case loading
        case loaded([Genre])
        case empty
        case failed(String)
    }

    private(set) var state: State = .idle

    private let interactor: GenresInteracting
    private let router: GenresRouting

    init(interactor: GenresInteracting, router: GenresRouting) {
        self.interactor = interactor
        self.router = router
    }

    func loadIfNeeded() async {
        guard state == .idle else { return }
        await load()
    }

    func load() async {
        if case .loading = state { return }
        state = .loading
        do {
            let genres = try await interactor.fetchGenres()
            state = genres.isEmpty ? .empty : .loaded(genres)
        } catch is CancellationError {
            state = .idle
        } catch {
            state = .failed(APIError.from(error).errorDescription ?? "Something went wrong.")
        }
    }

    func movieListView(for genre: Genre) -> MovieListView {
        router.makeMovieList(for: genre)
    }
}
