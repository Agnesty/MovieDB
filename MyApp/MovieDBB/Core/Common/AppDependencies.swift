import Foundation

/// Composition root. Routers receive this to build each VIPER module.
struct AppDependencies: Sendable {
    let apiClient: APIClientProtocol
    let config: AppConfig

    static let live = AppDependencies(apiClient: APIClient(), config: .live)
}
