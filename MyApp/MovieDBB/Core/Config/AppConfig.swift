import Foundation

struct AppConfig: Sendable {
    let host: String
    let apiKey: String
    let imageBaseURL: String

    /// Reads the API key injected through `Config/Secrets.xcconfig` -> Info.plist.
    static let live = AppConfig(
        host: "api.themoviedb.org",
        apiKey: (Bundle.main.object(forInfoDictionaryKey: "TMDBAPIKey") as? String) ?? "",
        imageBaseURL: "https://image.tmdb.org/t/p"
    )

    func imageURL(path: String?, size: String = "w500") -> URL? {
        guard let path, !path.isEmpty else { return nil }
        return URL(string: imageBaseURL + "/" + size + path)
    }
}
