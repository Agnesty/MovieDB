import Foundation
import Observation

@MainActor
@Observable
final class ReviewsPresenter {
    let movieTitle: String
    let list: PagedList<Review>

    init(movieID: Int, movieTitle: String, interactor: ReviewsInteracting) {
        self.movieTitle = movieTitle
        self.list = PagedList { page in
            try await interactor.fetchReviews(movieID: movieID, page: page)
        }
    }

    func loadIfNeeded() async {
        guard list.state == .idle else { return }
        await list.reload()
    }

    func reviewDidAppear(_ review: Review) {
        Task { await list.loadNextIfNeeded(current: review) }
    }

    func ratingText(for review: Review) -> String? {
        guard let rating = review.authorDetails?.rating else { return nil }
        return "★ \(Formatters.rating(rating))"
    }

    func dateText(for review: Review) -> String {
        Formatters.reviewDate(review.createdAt)
    }
}
