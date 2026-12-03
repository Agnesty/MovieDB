import XCTest
@testable import MovieDB

@MainActor
final class PagedListTests: XCTestCase {
    /// Thread-safe call log shared with the `@Sendable` fetch closure.
    private final class CallLog: @unchecked Sendable {
        private let lock = NSLock()
        private var pages: [Int] = []
        func record(_ page: Int) { lock.withLock { pages.append(page) } }
        var all: [Int] { lock.withLock { pages } }
    }

    private func makeList(
        log: CallLog = CallLog(),
        _ handler: @escaping @Sendable (Int) async throws -> Paginated<Movie>
    ) -> PagedList<Movie> {
        PagedList(prefetchDistance: 2) { page in
            log.record(page)
            return try await handler(page)
        }
    }

    // MARK: Positive

    func testFirstPageLoads() async {
        let list = makeList { _ in Fixtures.page(1, of: 3, ids: [1, 2, 3]) }

        await list.reload()

        XCTAssertEqual(list.state, .loaded)
        XCTAssertEqual(list.items.map(\.id), [1, 2, 3])
        XCTAssertTrue(list.hasMore)
    }

    func testScrollingNearEndLoadsNextPage() async {
        let list = makeList { page in Fixtures.page(page, of: 2, ids: page == 1 ? [1, 2, 3] : [4, 5, 6]) }
        await list.reload()

        await list.loadNextIfNeeded(current: list.items[2])

        XCTAssertEqual(list.items.map(\.id), [1, 2, 3, 4, 5, 6])
        XCTAssertFalse(list.hasMore)
    }

    func testScrollingFarFromEndDoesNotLoad() async {
        let log = CallLog()
        let list = makeList(log: log) { _ in Fixtures.page(1, of: 5, ids: [1, 2, 3, 4, 5, 6]) }
        await list.reload()

        await list.loadNextIfNeeded(current: list.items[0])

        XCTAssertEqual(log.all, [1])
    }

    func testDoesNotRequestPastLastPage() async {
        let log = CallLog()
        let list = makeList(log: log) { _ in Fixtures.page(1, of: 1, ids: [1, 2]) }
        await list.reload()

        await list.loadNextIfNeeded(current: list.items[1])

        XCTAssertEqual(log.all, [1])
        XCTAssertFalse(list.hasMore)
    }

    func testDuplicateItemsAcrossPagesAreIgnored() async {
        let list = makeList { page in Fixtures.page(page, of: 2, ids: page == 1 ? [1, 2] : [2, 3]) }
        await list.reload()

        await list.loadNext()

        XCTAssertEqual(list.items.map(\.id), [1, 2, 3])
    }

    func testConcurrentLoadMoreOnlyFetchesOnce() async {
        let log = CallLog()
        let list = makeList(log: log) { page in
            try await Task.sleep(nanoseconds: 50_000_000)
            return Fixtures.page(page, of: 3, ids: [page * 10, page * 10 + 1])
        }
        await list.reload()

        async let first: Void = list.loadNext()
        async let second: Void = list.loadNext()
        _ = await (first, second)

        XCTAssertEqual(log.all, [1, 2])
    }

    func testPageCapAt500() async {
        let list = makeList { _ in Fixtures.page(500, of: 40_000, ids: [1]) }
        await list.reload()

        XCTAssertFalse(list.hasMore, "TMDB rejects pages above 500")
    }

    // MARK: Negative

    func testEmptyFirstPageShowsEmptyState() async {
        let list = makeList { _ in Fixtures.page(1, of: 0, ids: []) }

        await list.reload()

        XCTAssertEqual(list.state, .empty)
    }

    func testFirstPageFailureShowsErrorAndRecoversOnReload() async {
        let shouldFail = LockedFlag(true)
        let list = makeList { _ in
            if shouldFail.value { throw APIError.noConnection }
            return Fixtures.page(1, of: 1, ids: [1])
        }

        await list.reload()
        XCTAssertEqual(list.state, .failed(APIError.noConnection.errorDescription!))
        XCTAssertTrue(list.items.isEmpty)

        shouldFail.value = false
        await list.reload()
        XCTAssertEqual(list.state, .loaded)
    }

    func testLoadMoreFailureKeepsExistingItemsAndCanRetry() async {
        let shouldFail = LockedFlag(true)
        let list = makeList { page in
            if page == 2, shouldFail.value { throw APIError.timeout }
            return Fixtures.page(page, of: 2, ids: page == 1 ? [1, 2] : [3])
        }
        await list.reload()

        await list.loadNext()
        XCTAssertEqual(list.state, .loaded, "A failed next page must not wipe the list")
        XCTAssertEqual(list.items.map(\.id), [1, 2])
        XCTAssertEqual(list.loadMoreError, APIError.timeout.errorDescription)

        shouldFail.value = false
        await list.loadNext()
        XCTAssertEqual(list.items.map(\.id), [1, 2, 3])
        XCTAssertNil(list.loadMoreError)
    }
}

final class LockedFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var _value: Bool
    init(_ value: Bool) { _value = value }
    var value: Bool {
        get { lock.withLock { _value } }
        set { lock.withLock { _value = newValue } }
    }
}
