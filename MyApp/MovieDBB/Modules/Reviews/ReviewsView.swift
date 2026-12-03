import SwiftUI

struct ReviewsView: View {
    @State private var presenter: ReviewsPresenter

    init(presenter: ReviewsPresenter) {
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
                    title: "No Reviews Yet",
                    message: "Nobody has reviewed \(presenter.movieTitle) yet.",
                    systemImage: "text.bubble"
                )
            case let .failed(message):
                ErrorStateView(message: message) { Task { await list.reload() } }
            case .loaded:
                List {
                    ForEach(list.items) { review in
                        ReviewRow(
                            review: review,
                            ratingText: presenter.ratingText(for: review),
                            dateText: presenter.dateText(for: review)
                        )
                        .onAppear { presenter.reviewDidAppear(review) }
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
        .navigationTitle("Reviews")
        .navigationBarTitleDisplayMode(.inline)
        .task { await presenter.loadIfNeeded() }
    }
}

private struct ReviewRow: View {
    let review: Review
    let ratingText: String?
    let dateText: String
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(review.author).font(.headline)
                Spacer()
                if let ratingText { Text(ratingText).font(.subheadline.bold()) }
            }
            Text(dateText).font(.caption).foregroundStyle(.secondary)
            Text(review.content)
                .font(.subheadline)
                .lineLimit(isExpanded ? nil : 6)
            Button(isExpanded ? "Show less" : "Read more") {
                withAnimation { isExpanded.toggle() }
            }
            .font(.footnote)
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 4)
    }
}
