import SwiftUI

@MainActor
struct ReviewsRouter {
    let dependencies: AppDependencies

    func makeModule(movieID: Int, movieTitle: String) -> ReviewsView {
        let interactor = ReviewsInteractor(client: dependencies.apiClient)
        let presenter = ReviewsPresenter(movieID: movieID, movieTitle: movieTitle, interactor: interactor)
        return ReviewsView(presenter: presenter)
    }
}
