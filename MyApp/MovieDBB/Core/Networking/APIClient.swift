import Foundation

/// Abstraction over `URLSession` so networking can be stubbed in tests.
protocol HTTPSession: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: HTTPSession {}

protocol APIClientProtocol: Sendable {
    func send<T: Decodable & Sendable>(_ endpoint: Endpoint) async throws -> T
}

// `JSONDecoder` is only used for decoding after configuration, so sharing it across tasks is safe.
final class APIClient: APIClientProtocol, @unchecked Sendable {
    private let session: HTTPSession
    private let config: AppConfig
    private let decoder: JSONDecoder

    init(session: HTTPSession = URLSession.shared, config: AppConfig = .live) {
        self.session = session
        self.config = config
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        self.decoder = decoder
    }

    func send<T: Decodable & Sendable>(_ endpoint: Endpoint) async throws -> T {
        let request = try makeRequest(for: endpoint)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw CancellationError()
        } catch {
            throw APIError.from(error)
        }

        guard let http = response as? HTTPURLResponse else { throw APIError.unknown }
        guard (200..<300).contains(http.statusCode) else {
            let message = (try? decoder.decode(TMDBErrorBody.self, from: data))?.statusMessage
            throw APIError.http(status: http.statusCode, message: message)
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decoding
        }
    }

    private func makeRequest(for endpoint: Endpoint) throws -> URLRequest {
        guard !config.apiKey.isEmpty else { throw APIError.missingAPIKey }
        var components = URLComponents()
        components.scheme = "https"
        components.host = config.host
        components.path = endpoint.path
        components.queryItems = endpoint.queryItems + [URLQueryItem(name: "api_key", value: config.apiKey)]
        guard let url = components.url else { throw APIError.invalidURL }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }
}

private struct TMDBErrorBody: Decodable {
    let statusMessage: String?
}
