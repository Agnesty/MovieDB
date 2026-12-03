import SwiftUI

struct MovieListView: View {
    @State private var presenter: MovieListPresenter

    init(presenter: MovieListPresenter) {
        _presenter = State(initialValue: presenter)
    }

    var body: some View {
        let list = presenter.list
        Group {
            switch list.state {
            case .idle, .loading:
                LoadingView()
            case .empty:
                EmptyStateView(
                    title: "No Movies",
                    message: "We couldn't find any \(presenter.genre.name) movies.",
                    systemImage: "film.stack"
                )
            case let .failed(message):
                ErrorStateView(message: message) { Task { await list.reload() } }
            case .loaded:
                List {
                    ForEach(list.items) { movie in
                        NavigationLink {
                            presenter.detailView(for: movie)
                        } label: {
                            MovieRow(
                                movie: movie,
                                posterURL: presenter.posterURL(for: movie),
                                subtitle: presenter.subtitle(for: movie)
                            )
                        }
                        .onAppear { presenter.movieDidAppear(movie) }
                    }
                    PagingFooter(
                        isLoading: list.isLoadingMore,
                        errorMessage: list.loadMoreError,
                        retry: { Task { await list.loadNext() } }
                    )
                    .listRowSeparator(.hidden)
                }
                .listStyle(.plain)
                .refreshable { await list.reload() }
            }
        }
        .navigationTitle(presenter.genre.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { await presenter.loadIfNeeded() }
    }
}

private struct MovieRow: View {
    let movie: Movie
    let posterURL: URL?
    let subtitle: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            PosterImage(url: posterURL)
            VStack(alignment: .leading, spacing: 4) {
                Text(movie.title).font(.headline)
                if !subtitle.isEmpty {
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                }
                if !movie.overview.isEmpty {
                    Text(movie.overview).font(.footnote).foregroundStyle(.secondary).lineLimit(3)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}
