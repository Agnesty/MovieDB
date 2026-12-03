import SwiftUI

@MainActor
struct GenresRouter: GenresRouting {
    let dependencies: AppDependencies

    /// Assembles the VIPER stack (View <-> Presenter <-> Interactor, Presenter -> Router).
    func makeModule() -> GenresView {
        let interactor = GenresInteractor(client: dependencies.apiClient)
        let presenter = GenresPresenter(interactor: interactor, router: self)
        return GenresView(presenter: presenter)
    }

    func makeMovieList(for genre: Genre) -> MovieListView {
        MovieListRouter(dependencies: dependencies).makeModule(genre: genre)
    }
}
