import XCTest
@testable import MovieDB

final class APIClientTests: XCTestCase {
    private func makeClient(_ session: HTTPSession, apiKey: String = "TEST_KEY") -> APIClient {
        APIClient(session: session, config: AppConfig(host: "example.test", apiKey: apiKey, imageBaseURL: ""))
    }

    // MARK: Positive

    func testDecodesSnakeCaseResponse() async throws {
        let json = #"{"page":1,"results":[{"id":1,"title":"A","overview":"O","poster_path":"/a.jpg","release_date":"2024-01-01","vote_average":8.1}],"total_pages":3,"total_results":55}"#
        let client = makeClient(StubSession(json: json))

        let page: Paginated<Movie> = try await client.send(.discoverMovies(genreID: 28, page: 1))

        XCTAssertEqual(page.totalPages, 3)
        XCTAssertEqual(page.results.first?.posterPath, "/a.jpg")
        XCTAssertEqual(page.results.first?.voteAverage, 8.1)
    }

    func testRequestContainsHostPathAndAPIKey() async throws {
        let session = StubSession(json: #"{"genres":[]}"#)
        let client = makeClient(session)

        let _: GenreResponse = try await client.send(.genres())

        let url = try XCTUnwrap(session.lastRequest?.url)
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        XCTAssertEqual(url.host, "example.test")
        XCTAssertEqual(url.path, "/3/genre/movie/list")
        XCTAssertTrue(items.contains(URLQueryItem(name: "api_key", value: "TEST_KEY")))
    }

    func testDiscoverEndpointSendsGenreAndPage() {
        let endpoint = Endpoint.discoverMovies(genreID: 35, page: 4)
        XCTAssertTrue(endpoint.queryItems.contains(URLQueryItem(name: "with_genres", value: "35")))
        XCTAssertTrue(endpoint.queryItems.contains(URLQueryItem(name: "page", value: "4")))
    }

    // MARK: Negative

    func testMissingAPIKeyFailsBeforeAnyRequest() async {
        let session = StubSession()
        let client = makeClient(session, apiKey: "")

        await assertThrows(APIError.missingAPIKey) { let _: GenreResponse = try await client.send(.genres()) }
        XCTAssertNil(session.lastRequest)
    }

    func testUnauthorizedMapsToHTTPError() async {
        let client = makeClient(StubSession(status: 401, json: #"{"status_message":"Invalid API key","status_code":7}"#))

        await assertThrows(APIError.http(status: 401, message: "Invalid API key")) {
            let _: GenreResponse = try await client.send(.genres())
        }
    }

    func testNotFoundMapsToHTTPError() async {
        let client = makeClient(StubSession(status: 404, json: "not json"))

        await assertThrows(APIError.http(status: 404, message: nil)) {
            let _: MovieDetail = try await client.send(.movieDetail(id: 0))
        }
    }

    func testMalformedJSONMapsToDecodingError() async {
        let client = makeClient(StubSession(json: #"{"unexpected":true}"#))

        await assertThrows(APIError.decoding) { let _: GenreResponse = try await client.send(.genres()) }
    }

    func testOfflineMapsToNoConnection() async {
        let client = makeClient(StubSession(error: URLError(.notConnectedToInternet)))

        await assertThrows(APIError.noConnection) { let _: GenreResponse = try await client.send(.genres()) }
    }

    func testTimeoutMapsToTimeout() async {
        let client = makeClient(StubSession(error: URLError(.timedOut)))

        await assertThrows(APIError.timeout) { let _: GenreResponse = try await client.send(.genres()) }
    }

    func testCancelledRequestThrowsCancellationError() async {
        let client = makeClient(StubSession(error: URLError(.cancelled)))

        do {
            let _: GenreResponse = try await client.send(.genres())
            XCTFail("Expected CancellationError")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
    }

    func testErrorMessagesAreUserFriendly() {
        XCTAssertNotNil(APIError.noConnection.errorDescription)
        XCTAssertTrue(APIError.http(status: 401, message: nil).errorDescription?.contains("API key") == true)
        XCTAssertTrue(APIError.http(status: 500, message: nil).errorDescription?.contains("500") == true)
    }

    // MARK: Helpers

    private func assertThrows(
        _ expected: APIError,
        file: StaticString = #filePath,
        line: UInt = #line,
        _ body: () async throws -> Void
    ) async {
        do {
            try await body()
            XCTFail("Expected \(expected) to be thrown", file: file, line: line)
        } catch {
            XCTAssertEqual(error as? APIError, expected, file: file, line: line)
        }
    }
}
