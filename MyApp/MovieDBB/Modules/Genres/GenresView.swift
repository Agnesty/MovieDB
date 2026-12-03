import SwiftUI

struct GenresView: View {
    @State private var presenter: GenresPresenter

    init(presenter: GenresPresenter) {
        _presenter = State(initialValue: presenter)
    }

    var body: some View {
        Group {
            switch presenter.state {
            case .idle, .loading:
                LoadingView()
            case let .loaded(genres):
                List(genres) { genre in
                    NavigationLink {
                        presenter.movieListView(for: genre)
                    } label: {
                        Text(genre.name)
                    }
                }
                .refreshable { await presenter.load() }
            case .empty:
                EmptyStateView(title: "No Genres", message: "There are no genres to show right now.", systemImage: "square.grid.2x2")
            case let .failed(message):
                ErrorStateView(message: message) { Task { await presenter.load() } }
            }
        }
        .navigationTitle("Genres")
        .task { await presenter.loadIfNeeded() }
    }
}
