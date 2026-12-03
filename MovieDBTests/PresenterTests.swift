import XCTest
@testable import MovieDB

@MainActor
final class GenresPresenterTests: XCTestCase {
    private func makePresenter(_ result: Result<[Genre], Error>) -> GenresPresenter {
        let deps = Fixtures.dependencies(client: MockAPIClient())
        return GenresPresenter(interactor: MockGenresInteractor(result: result), router: GenresRouter(dependencies: deps))
    }

    func testLoadsGenres() async {
        let presenter = makePresenter(.success([Fixtures.action, Fixtures.comedy]))
        await presenter.load()
        XCTAssertEqual(presenter.state, .loaded([Fixtures.action, Fixtures.comedy]))
    }

    func testEmptyGenres() async {
        let presenter = makePresenter(.success([]))
        await presenter.load()
        XCTAssertEqual(presenter.state, .empty)
    }

    func testFailureShowsFriendlyMessage() async {
        let presenter = makePresenter(.failure(APIError.noConnection))
        await presenter.load()
        XCTAssertEqual(presenter.state, .failed(APIError.noConnection.errorDescription!))
    }

    func testLoadIfNeededDoesNotReloadAfterSuccess() async {
        let interactor = MockGenresInteractor(result: .success([Fixtures.action]))
        let presenter = GenresPresenter(
            interactor: interactor,
            router: GenresRouter(dependencies: Fixtures.dependencies(client: MockAPIClient()))
        )
        await presenter.loadIfNeeded()
        interactor.result = .failure(APIError.unknown)
        await presenter.loadIfNeeded()
        XCTAssertEqual(presenter.state, .loaded([Fixtures.action]))
    }

    func testInteractorSortsAndFetchesGenresFromAPI() async throws {
        let client = MockAPIClient { _ in GenreResponse(genres: [Fixtures.comedy, Fixtures.action]) }
        let genres = try await GenresInteractor(client: client).fetchGenres()
        XCTAssertEqual(genres.map(\.name), ["Action", "Comedy"])
        XCTAssertEqual(client.requests.first?.path, "/3/genre/movie/list")
    }
}

@MainActor
final class MovieDetailPresenterTests: XCTestCase {
    private func makePresenter(_ interactor: MovieDetailInteracting) -> MovieDetailPresenter {
        MovieDetailPresenter(
            movieID: 1,
            interactor: interactor,
            router: MovieDetailRouter(dependencies: Fixtures.dependencies(client: MockAPIClient())),
            imageURLBuilder: { Fixtures.config.imageURL(path: $0, size: $1) }
        )
    }

    func testLoadsDetailAndTrailer() async {
        let presenter = makePresenter(MockMovieDetailInteractor(detail: .success(Fixtures.detail()), trailer: .success(Fixtures.video(key: "yt1"))))
        await presenter.load()
        XCTAssertEqual(presenter.state, .loaded(Fixtures.detail()))
        XCTAssertEqual(presenter.trailerState, .available(key: "yt1"))
    }

    func testMovieWithoutTrailer() async {
        let presenter = makePresenter(MockMovieDetailInteractor(detail: .success(Fixtures.detail()), trailer: .success(nil)))
        await presenter.load()
        XCTAssertEqual(presenter.trailerState, .unavailable)
    }

    func testTrailerFailureDoesNotBreakDetail() async {
        let presenter = makePresenter(MockMovieDetailInteractor(detail: .success(Fixtures.detail()), trailer: .failure(APIError.timeout)))
        await presenter.load()
        XCTAssertEqual(presenter.state, .loaded(Fixtures.detail()))
        XCTAssertEqual(presenter.trailerState, .failed)
    }

    func testRetryTrailerRecovers() async {
        let interactor = MockMovieDetailInteractor(detail: .success(Fixtures.detail()), trailer: .failure(APIError.timeout))
        let presenter = makePresenter(interactor)
        await presenter.load()

        interactor.trailer = .success(Fixtures.video(key: "again"))
        await presenter.retryTrailer()

        XCTAssertEqual(presenter.trailerState, .available(key: "again"))
    }

    func testDetailFailureShowsError() async {
        let presenter = makePresenter(MockMovieDetailInteractor(detail: .failure(APIError.http(status: 404, message: nil)), trailer: .success(nil)))
        await presenter.load()
        XCTAssertEqual(presenter.state, .failed(APIError.http(status: 404, message: nil).errorDescription!))
    }

    func testMetadataFormatting() async {
        let presenter = makePresenter(MockMovieDetailInteractor(detail: .success(Fixtures.detail()), trailer: .success(nil)))
        XCTAssertEqual(presenter.metadata(for: Fixtures.detail()), "2024  ·  2h 15m  ·  ★ 7.5 (100)")
    }

    func testInteractorPicksOfficialYouTubeTrailer() async throws {
        let videos = VideoResponse(results: [
            Fixtures.video(key: "teaser", type: "Teaser"),
            Fixtures.video(key: "vimeo", site: "Vimeo"),
            Fixtures.video(key: "unofficial", official: false),
            Fixtures.video(key: "official", official: true)
        ])
        let interactor = MovieDetailInteractor(client: MockAPIClient { _ in videos })
        let trailer = try await interactor.fetchTrailer(movieID: 1)
        XCTAssertEqual(trailer?.key, "official")
    }
}

@MainActor
final class ReviewsPresenterTests: XCTestCase {
    private final class StubReviews: ReviewsInteracting {
        let result: Result<Paginated<Review>, Error>
        init(_ result: Result<Paginated<Review>, Error>) { self.result = result }
        func fetchReviews(movieID: Int, page: Int) async throws -> Paginated<Review> { try result.get() }
    }

    private func review(id: String, rating: Double?) -> Review {
        Review(id: id, author: "A", content: "Great", createdAt: "2024-03-01T10:00:00.000Z",
               authorDetails: .init(rating: rating, avatarPath: nil))
    }

    func testLoadsReviewsAndFormatsRating() async {
        let page = Paginated(page: 1, results: [review(id: "r1", rating: 9), review(id: "r2", rating: nil)], totalPages: 1, totalResults: 2)
        let presenter = ReviewsPresenter(movieID: 1, movieTitle: "M", interactor: StubReviews(.success(page)))
        await presenter.loadIfNeeded()
        XCTAssertEqual(presenter.list.items.count, 2)
        XCTAssertEqual(presenter.ratingText(for: presenter.list.items[0]), "★ 9.0")
        XCTAssertNil(presenter.ratingText(for: presenter.list.items[1]))
    }

    func testNoReviewsShowsEmptyState() async {
        let page = Paginated<Review>(page: 1, results: [], totalPages: 0, totalResults: 0)
        let presenter = ReviewsPresenter(movieID: 1, movieTitle: "M", interactor: StubReviews(.success(page)))
        await presenter.loadIfNeeded()
        XCTAssertEqual(presenter.list.state, .empty)
    }

    func testReviewsFailure() async {
        let presenter = ReviewsPresenter(movieID: 1, movieTitle: "M", interactor: StubReviews(.failure(APIError.noConnection)))
        await presenter.loadIfNeeded()
        XCTAssertEqual(presenter.list.state, .failed(APIError.noConnection.errorDescription!))
    }
}

@MainActor
final class TrailerPresenterTests: XCTestCase {
    func testValidKeyStartsLoadingThenPlays() {
        let presenter = TrailerPresenter(videoKey: "dQw4w9WgXcQ", movieTitle: "M")
        XCTAssertEqual(presenter.state, .loading)
        presenter.webViewDidFinish()
        XCTAssertEqual(presenter.state, .playing)
        XCTAssertTrue(presenter.embedHTML.contains("youtube.com/embed/dQw4w9WgXcQ"))
    }

    func testMaliciousKeyIsRejected() {
        let presenter = TrailerPresenter(videoKey: "x\"><script>alert(1)</script>", movieTitle: "M")
        XCTAssertEqual(presenter.state, .failed)
        XCTAssertNil(presenter.youTubeWatchURL)
    }

    func testEmptyKeyIsRejected() {
        XCTAssertEqual(TrailerPresenter(videoKey: "", movieTitle: "M").state, .failed)
    }

    func testWebViewFailureAndRetry() {
        let presenter = TrailerPresenter(videoKey: "abc_-123", movieTitle: "M")
        presenter.webViewDidFail()
        XCTAssertEqual(presenter.state, .failed)
        presenter.retry()
        XCTAssertEqual(presenter.state, .loading)
    }
}
