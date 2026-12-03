import Foundation

struct Genre: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
}

struct GenreResponse: Decodable, Sendable {
    let genres: [Genre]
}

/// Generic TMDB paginated envelope.
struct Paginated<Item: Decodable & Sendable>: Decodable, Sendable {
    let page: Int
    let results: [Item]
    let totalPages: Int
    let totalResults: Int
}

struct Movie: Decodable, Identifiable, Hashable, Sendable {
    let id: Int
    let title: String
    let overview: String
    let posterPath: String?
    let releaseDate: String?
    let voteAverage: Double
}

struct MovieDetail: Decodable, Identifiable, Equatable, Sendable {
    let id: Int
    let title: String
    let tagline: String?
    let overview: String
    let posterPath: String?
    let backdropPath: String?
    let releaseDate: String?
    let runtime: Int?
    let voteAverage: Double
    let voteCount: Int
    let genres: [Genre]
    let status: String?
}

struct Review: Decodable, Identifiable, Hashable, Sendable {
    struct AuthorDetails: Decodable, Hashable, Sendable {
        let rating: Double?
        let avatarPath: String?
    }

    let id: String
    let author: String
    let content: String
    let createdAt: String
    let authorDetails: AuthorDetails?
}

struct Video: Decodable, Identifiable, Equatable, Sendable {
    let id: String
    let key: String
    let site: String
    let type: String
    let official: Bool?
}

struct VideoResponse: Decodable, Sendable {
    let results: [Video]
}

extension Array where Element == Video {
    /// The best YouTube trailer: official trailers first, otherwise any YouTube trailer, otherwise nil.
    var bestYouTubeTrailer: Video? {
        let trailers = filter { $0.site == "YouTube" && $0.type == "Trailer" }
        return trailers.first(where: { $0.official == true }) ?? trailers.first
    }
}
