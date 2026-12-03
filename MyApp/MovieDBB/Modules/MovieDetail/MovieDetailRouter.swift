import SwiftUI

@MainActor
struct MovieDetailRouter: MovieDetailRouting {
    let dependencies: AppDependencies

    func makeModule(movieID: Int) -> MovieDetailView {
        let interactor = MovieDetailInteractor(client: dependencies.apiClient)
        let config = dependencies.config
        let presenter = MovieDetailPresenter(
            movieID: movieID,
            interactor: interactor,
            router: self,
            imageURLBuilder: { config.imageURL(path: $0, size: $1) }
        )
        return MovieDetailView(presenter: presenter)
    }

    func makeReviews(movieID: Int, movieTitle: String) -> ReviewsView {
        ReviewsRouter(dependencies: dependencies).makeModule(movieID: movieID, movieTitle: movieTitle)
    }

    func makeTrailer(videoKey: String, movieTitle: String) -> TrailerView {
        TrailerRouter().makeModule(videoKey: videoKey, movieTitle: movieTitle)
    }
}
