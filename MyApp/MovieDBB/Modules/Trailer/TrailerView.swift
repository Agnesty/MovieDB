import SwiftUI
import WebKit

struct TrailerView: View {
    @State private var presenter: TrailerPresenter
    @State private var reloadToken = 0
    @Environment(\.dismiss) private var dismiss

    init(presenter: TrailerPresenter) {
        _presenter = State(initialValue: presenter)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                if presenter.state != .failed {
                    YouTubeWebView(
                        html: presenter.embedHTML,
                        reloadToken: reloadToken,
                        onFinish: { presenter.webViewDidFinish() },
                        onFail: { presenter.webViewDidFail() }
                    )
                    if presenter.state == .loading {
                        ProgressView().tint(.white).controlSize(.large)
                    }
                } else {
                    failure
                }
            }
            .navigationTitle(presenter.movieTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var failure: some View {
        ContentUnavailableView {
            Label("Trailer unavailable", systemImage: "play.slash")
        } description: {
            Text("The trailer couldn't be loaded. Check your connection and try again.")
        } actions: {
            if presenter.isKeyValid {
                Button("Try Again") {
                    presenter.retry()
                    reloadToken += 1
                }
                .buttonStyle(.borderedProminent)
            }
            if let url = presenter.youTubeWatchURL {
                Link("Open in YouTube", destination: url)
            }
        }
        .environment(\.colorScheme, .dark)
    }
}

private struct YouTubeWebView: UIViewRepresentable {
    let html: String
    let reloadToken: Int
    let onFinish: () -> Void
    let onFail: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish, onFail: onFail)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.scrollView.isScrollEnabled = false
        webView.isOpaque = false
        webView.backgroundColor = .black
        load(into: webView, coordinator: context.coordinator)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.onFinish = onFinish
        context.coordinator.onFail = onFail
        if context.coordinator.lastReloadToken != reloadToken {
            load(into: webView, coordinator: context.coordinator)
        }
    }

    private func load(into webView: WKWebView, coordinator: Coordinator) {
        coordinator.lastReloadToken = reloadToken
        // A real https base URL is required, otherwise YouTube refuses to play embedded videos.
        webView.loadHTMLString(html, baseURL: URL(string: "https://www.youtube.com"))
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var onFinish: () -> Void
        var onFail: () -> Void
        var lastReloadToken = 0

        init(onFinish: @escaping () -> Void, onFail: @escaping () -> Void) {
            self.onFinish = onFinish
            self.onFail = onFail
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { onFinish() }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { onFail() }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { onFail() }

        /// Keep playback inside the embed; open any other link outside the app.
        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard navigationAction.navigationType == .linkActivated, let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            UIApplication.shared.open(url)
            decisionHandler(.cancel)
        }
    }
}
