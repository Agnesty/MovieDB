import Foundation
import Observation

/// The trailer module has no Interactor: the video key is already known and there is no business logic,
/// so the presenter only validates the key and tracks the web view's load state.
@MainActor
@Observable
final class TrailerPresenter {
    enum State: Equatable {
        case loading
        case playing
        case failed
    }

    let movieTitle: String
    private(set) var state: State = .loading
    private let videoKey: String

    init(videoKey: String, movieTitle: String) {
        self.videoKey = videoKey
        self.movieTitle = movieTitle
        if !Self.isValid(key: videoKey) { state = .failed }
    }

    /// YouTube ids only contain letters, digits, "-" and "_". Anything else is rejected
    /// so it can never be injected into the embed HTML.
    static func isValid(key: String) -> Bool {
        !key.isEmpty && key.count <= 32 && key.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
    }

    var isKeyValid: Bool { Self.isValid(key: videoKey) }

    var embedHTML: String {
        """
        <!doctype html><html><head>
        <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1">
        <style>html,body{margin:0;height:100%;background:#000}iframe{border:0;width:100%;height:100%}</style>
        </head><body>
        <iframe src="https://www.youtube.com/embed/\(videoKey)?playsinline=1&rel=0"
                allow="autoplay; encrypted-media; picture-in-picture" allowfullscreen></iframe>
        </body></html>
        """
    }

    /// Fallback when the embed cannot play.
    var youTubeWatchURL: URL? {
        isKeyValid ? URL(string: "https://www.youtube.com/watch?v=\(videoKey)") : nil
    }

    func webViewDidFinish() {
        if state == .loading { state = .playing }
    }

    func webViewDidFail() {
        state = .failed
    }

    func retry() {
        guard isKeyValid else { return }
        state = .loading
    }
}
