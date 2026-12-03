import SwiftUI

@MainActor
struct MovieListRouter: MovieListRouting {
    let dependencies: AppDependencies

    func makeModule(genre: Genre) -> MovieListView {
        let interactor = MovieListInteractor(client: dependencies.apiClient)
        let config = dependencies.config
        let presenter = MovieListPresenter(
            genre: genre,
            interactor: interactor,
            router: self,
            imageURLBuilder: { config.imageURL(path: $0, size: "w185") }
        )
        return MovieListView(presenter: presenter)
    }

    func makeMovieDetail(movieID: Int) -> MovieDetailView {
        MovieDetailRouter(dependencies: dependencies).makeModule(movieID: movieID)
    }
}
