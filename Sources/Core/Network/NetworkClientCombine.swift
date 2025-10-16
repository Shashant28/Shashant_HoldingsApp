import Foundation
import Combine

public protocol NetworkClientCombine {
    var baseURL: URL { get }
    func performRequest<T: Decodable>(_ request: NetworkRequest, decoder: JSONDecoder) -> AnyPublisher<T, NetworkError>
}

public final class URLSessionCombineNetworkClient: NetworkClientCombine {
    public let baseURL: URL
    private let session: URLSession
    private let logger: Logger?

    public init(baseURL: URL, session: URLSession = .shared, logger: Logger? = nil) {
        self.baseURL = baseURL
        self.session = session
        self.logger = logger
    }

    public func performRequest<T: Decodable>(_ request: NetworkRequest, decoder: JSONDecoder = JSONDecoder()) -> AnyPublisher<T, NetworkError> {
        guard var comps = URLComponents(url: baseURL.appendingPathComponent(request.path), resolvingAgainstBaseURL: false) else {
            return Fail(error: NetworkError.invalidURL).eraseToAnyPublisher()
        }
        if !request.query.isEmpty { comps.queryItems = request.query }
        guard let url = comps.url else {
            return Fail(error: NetworkError.invalidURL).eraseToAnyPublisher()
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = request.method.rawValue
        urlRequest.httpBody = request.body
        request.headers.forEach { urlRequest.setValue($0.value, forHTTPHeaderField: $0.key) }
        if let timeout = request.timeout { urlRequest.timeoutInterval = timeout }

        logger?.log(.debug, "Combine Request: \(urlRequest.httpMethod ?? "-") \(url.absoluteString)")

        return session.dataTaskPublisher(for: urlRequest)
            .mapError { NetworkError.transport(underlying: $0) }
            .tryMap { data, response in
                if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                    throw NetworkError.http(statusCode: http.statusCode, data: data)
                }
                return data
            }
            .mapError { err -> NetworkError in
                if let net = err as? NetworkError { return net }
                return NetworkError.transport(underlying: err)
            }
            .flatMap { data -> AnyPublisher<T, NetworkError> in
                Just(data)
                    .decode(type: T.self, decoder: decoder)
                    .mapError { NetworkError.decoding(underlying: $0) }
                    .eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()
    }
}
