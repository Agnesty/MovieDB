import Foundation

struct AppDependencies: Sendable {
    let apiClient: APIClientProtocol
    let config: AppConfig

    static let live = AppDependencies(apiClient: APIClient(), config: .live)
}
