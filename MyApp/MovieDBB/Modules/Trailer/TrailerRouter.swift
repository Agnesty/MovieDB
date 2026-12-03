import SwiftUI

@MainActor
struct TrailerRouter {
    func makeModule(videoKey: String, movieTitle: String) -> TrailerView {
        TrailerView(presenter: TrailerPresenter(videoKey: videoKey, movieTitle: movieTitle))
    }
}
