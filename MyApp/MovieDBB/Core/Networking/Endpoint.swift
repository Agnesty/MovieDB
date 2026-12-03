import Foundation

/// Describes a single TMDB request (path + query). The API key and base URL are added by `APIClient`.
struct Endpoint: Equatable, Sendable {
    let path: String
    var queryItems: [URLQueryItem] = []
}

extension Endpoint {
    static func genres() -> Endpoint {
        Endpoint(path: "/3/genre/movie/list", queryItems: [.init(name: "language", value: "en")])
    }

    static func discoverMovies(genreID: Int, page: Int) -> Endpoint {
        Endpoint(path: "/3/discover/movie", queryItems: [
            .init(name: "with_genres", value: String(genreID)),
            .init(name: "sort_by", value: "popularity.desc"),
            .init(name: "include_adult", value: "false"),
            .init(name: "page", value: String(page))
        ])
    }

    static func movieDetail(id: Int) -> Endpoint {
        Endpoint(path: "/3/movie/\(id)")
    }

    static func reviews(movieID: Int, page: Int) -> Endpoint {
        Endpoint(path: "/3/movie/\(movieID)/reviews", queryItems: [.init(name: "page", value: String(page))])
    }

    static func videos(movieID: Int) -> Endpoint {
        Endpoint(path: "/3/movie/\(movieID)/videos")
    }
}
