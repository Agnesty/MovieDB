import Foundation
import Observation

/// Reusable endless-scrolling state machine used by the movie list and the review list.
/// It owns the pages loaded so far, guards against duplicate/concurrent loads and
/// keeps first-page errors separate from "load more" errors.
@MainActor
@Observable
final class PagedList<Item: Identifiable & Decodable & Sendable> where Item.ID: Hashable & Sendable {
    enum State: Equatable {
        case idle
        case loading
        case loaded
        case empty
        case failed(String)
    }

    /// TMDB rejects page numbers above 500.
    static var maxPage: Int { 500 }

    private(set) var items: [Item] = []
    private(set) var state: State = .idle
    private(set) var isLoadingMore = false
    private(set) var loadMoreError: String?

    private var currentPage = 0
    private var totalPages = 1
    private let prefetchDistance: Int
    private let fetch: @Sendable (Int) async throws -> Paginated<Item>

    init(prefetchDistance: Int = 4, fetch: @escaping @Sendable (Int) async throws -> Paginated<Item>) {
        self.prefetchDistance = prefetchDistance
        self.fetch = fetch
    }

    var hasMore: Bool { currentPage < min(totalPages, Self.maxPage) }

    /// Loads (or reloads) the first page.
    func reload() async {
        guard state != .loading else { return }
        state = .loading
        loadMoreError = nil
        do {
            let response = try await fetch(1)
            currentPage = response.page
            totalPages = response.totalPages
            items = Self.unique(response.results)
            state = items.isEmpty ? .empty : .loaded
        } catch is CancellationError {
            state = items.isEmpty ? .idle : .loaded
        } catch {
            items = []
            state = .failed(Self.message(for: error))
        }
    }

    /// Call from `onAppear` of each row; loads the next page when the user nears the end.
    func loadNextIfNeeded(current item: Item) async {
        guard state == .loaded, !isLoadingMore, hasMore else { return }
        guard let index = items.firstIndex(where: { $0.id == item.id }),
              index >= items.count - prefetchDistance else { return }
        await loadNext()
    }

    /// Explicit retry for a failed "load more".
    func loadNext() async {
        guard state == .loaded, !isLoadingMore, hasMore else { return }
        isLoadingMore = true
        loadMoreError = nil
        defer { isLoadingMore = false }
        do {
            let response = try await fetch(currentPage + 1)
            currentPage = response.page
            totalPages = response.totalPages
            let known = Set(items.map(\.id))
            items.append(contentsOf: Self.unique(response.results).filter { !known.contains($0.id) })
        } catch is CancellationError {
            // Row disappeared / view left; the next appearance will retry.
        } catch {
            loadMoreError = Self.message(for: error)
        }
    }

    private static func unique(_ source: [Item]) -> [Item] {
        var seen = Set<Item.ID>()
        return source.filter { seen.insert($0.id).inserted }
    }

    private static func message(for error: Error) -> String {
        APIError.from(error).errorDescription ?? "Something went wrong."
    }
}
