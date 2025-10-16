import Foundation
import Combine

public final class RetryingNetworkClient: NetworkClientCombine {
    public let baseURL: URL
    private let inner: NetworkClientCombine
    private let maxAttempts: Int
    private let baseDelay: TimeInterval
    private let logger: Logger?

    public init(inner: NetworkClientCombine, maxAttempts: Int = 3, baseDelay: TimeInterval = 0.3, logger: Logger? = nil) {
        self.inner = inner
        self.baseURL = inner.baseURL
        self.maxAttempts = maxAttempts
        self.baseDelay = baseDelay
        self.logger = logger
    }

    public func performRequest<T>(_ request: NetworkRequest, decoder: JSONDecoder = JSONDecoder()) -> AnyPublisher<T, NetworkError> {
        return inner.performRequest(request, decoder: decoder)
            .retryWithExponentialBackoff(maxAttempts: maxAttempts, baseDelay: baseDelay, jitter: true, scheduler: DispatchQueue.global(), logger: logger)
            .eraseToAnyPublisher()
    }
}
