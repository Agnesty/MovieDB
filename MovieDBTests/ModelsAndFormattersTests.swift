import XCTest
@testable import MovieDB

final class ModelsAndFormattersTests: XCTestCase {
    func testDecodesMovieDetailWithMissingOptionalFields() throws {
        let json = #"{"id":1,"title":"T","overview":"","vote_average":0,"vote_count":0,"genres":[]}"#
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        let detail = try decoder.decode(MovieDetail.self, from: Data(json.utf8))

        XCTAssertNil(detail.posterPath)
        XCTAssertNil(detail.runtime)
        XCTAssertTrue(detail.genres.isEmpty)
    }

    func testDecodesReviewWithAuthorDetails() throws {
        let json = #"{"id":"r","author":"Ann","content":"Nice","created_at":"2024-03-01T10:00:00.000Z","author_details":{"rating":8,"avatar_path":null}}"#
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        let review = try decoder.decode(Review.self, from: Data(json.utf8))

        XCTAssertEqual(review.authorDetails?.rating, 8)
        XCTAssertNil(review.authorDetails?.avatarPath)
    }

    func testBestTrailerIsNilWhenNoYouTubeTrailer() {
        XCTAssertNil([Fixtures.video(site: "Vimeo"), Fixtures.video(type: "Teaser")].bestYouTubeTrailer)
        XCTAssertNil([Video]().bestYouTubeTrailer)
    }

    func testImageURLHandlesMissingPath() {
        XCTAssertNil(Fixtures.config.imageURL(path: nil))
        XCTAssertNil(Fixtures.config.imageURL(path: ""))
        XCTAssertEqual(Fixtures.config.imageURL(path: "/a.jpg", size: "w185")?.absoluteString, "https://img.test/t/p/w185/a.jpg")
    }

    func testYearFormatting() {
        XCTAssertEqual(Formatters.year(from: "2024-05-17"), "2024")
        XCTAssertNil(Formatters.year(from: ""))
        XCTAssertNil(Formatters.year(from: nil))
        XCTAssertNil(Formatters.year(from: "abcd-01-01"))
    }

    func testRuntimeFormatting() {
        XCTAssertEqual(Formatters.runtime(minutes: 135), "2h 15m")
        XCTAssertEqual(Formatters.runtime(minutes: 120), "2h")
        XCTAssertEqual(Formatters.runtime(minutes: 45), "45m")
        XCTAssertNil(Formatters.runtime(minutes: 0))
        XCTAssertNil(Formatters.runtime(minutes: nil))
    }

    func testReviewDateFallsBackToRawPrefixWhenMalformed() {
        XCTAssertEqual(Formatters.reviewDate("2024-03-01 garbage"), "2024-03-01")
    }
}
