import Foundation

/// All failures the networking layer can surface to the rest of the app.
enum APIError: Error, Equatable, LocalizedError {
    case missingAPIKey
    case invalidURL
    case noConnection
    case timeout
    case http(status: Int, message: String?)
    case decoding
    case unknown

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "TMDB API key is missing. Add TMDB_API_KEY to Config/Secrets.xcconfig."
        case .invalidURL:
            return "The request URL is invalid."
        case .noConnection:
            return "No internet connection. Please check your network and try again."
        case .timeout:
            return "The request timed out. Please try again."
        case let .http(status, message):
            if status == 401 { return "Invalid API key. Please check your TMDB API key." }
            if status == 404 { return "The requested content could not be found." }
            if status == 429 { return "Too many requests. Please wait a moment and try again." }
            return message ?? "Server error (\(status)). Please try again later."
        case .decoding:
            return "We received an unexpected response from the server."
        case .unknown:
            return "Something went wrong. Please try again."
        }
    }

    /// Maps any thrown error to an `APIError`.
    static func from(_ error: Error) -> APIError {
        if let apiError = error as? APIError { return apiError }
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                return .noConnection
            case .timedOut:
                return .timeout
            default:
                return .unknown
            }
        }
        if error is DecodingError { return .decoding }
        return .unknown
    }
}
