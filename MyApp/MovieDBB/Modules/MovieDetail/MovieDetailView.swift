import SwiftUI

struct MovieDetailView: View {
    @State private var presenter: MovieDetailPresenter
    @State private var trailerKey: TrailerSelection?

    init(presenter: MovieDetailPresenter) {
        _presenter = State(initialValue: presenter)
    }

    var body: some View {
        Group {
            switch presenter.state {
            case .idle, .loading:
                LoadingView()
            case let .failed(message):
                ErrorStateView(message: message) {
                    Task { await presenter.load() }
                }
            case let .loaded(detail):
                content(for: detail)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task { await presenter.loadIfNeeded() }
    }

    private func content(for detail: MovieDetail) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                AsyncImage(url: presenter.backdropURL(for: detail)) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    Rectangle()
                        .fill(Color.secondary.opacity(0.2))
                }
                .frame(height: 200)
                .clipped()
                .accessibilityHidden(true)

                HStack(alignment: .top, spacing: 12) {
                    PosterImage(url: presenter.posterURL(for: detail), width: 100, height: 150)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(detail.title).font(.title2.bold())
                        if let tagline = detail.tagline, !tagline.isEmpty {
                            Text(tagline)
                                .font(.subheadline.italic())
                                .foregroundStyle(.secondary)
                        }
                        let meta = presenter.metadata(for: detail)
                        if !meta.isEmpty {
                            Text(meta)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        if !detail.genres.isEmpty {
                            Text(detail.genres.map(\.name).joined(separator: ", "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Overview")
                        .font(.headline)
                    Text(detail.overview.isEmpty ? "No overview available." : detail.overview)
                        .foregroundStyle(detail.overview.isEmpty ? .secondary : .primary)
                }
                .padding(.horizontal)

                actions(for: detail)
                    .padding(.horizontal)
                    .padding(.bottom)
            }
        }
        .navigationTitle(detail.title)
        .sheet(item: $trailerKey) { selection in
            presenter.trailerView(key: selection.key, movieTitle: detail.title)
        }
    }

    private func actions(for detail: MovieDetail) -> some View {
        VStack(spacing: 12) {
            trailerButton
            NavigationLink {
                presenter.reviewsView(for: detail)
            } label: {
                Label("User Reviews", systemImage: "text.bubble")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
    }

    @ViewBuilder
    private var trailerButton: some View {
        switch presenter.trailerState {
        case .loading:
            Button {} label: {
                HStack { ProgressView(); Text("Loading trailer…") }
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(true)
        case let .available(key):
            Button {
                trailerKey = TrailerSelection(key: key)
            } label: {
                Label("Watch Trailer", systemImage: "play.rectangle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        case .unavailable:
            Label("No trailer available for this movie", systemImage: "video.slash")
                .font(.footnote)
                .foregroundStyle(.secondary)
        case .failed:
            Button {
                Task { await presenter.retryTrailer() }
            } label: {
                Label("Couldn't load trailer. Retry", systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
    }
}

private struct TrailerSelection: Identifiable {
    let key: String
    var id: String { key }
}
