import Foundation
import Combine

extension Publisher where Failure == NetworkError {
    /// Retry with exponential backoff + jitter. `maxAttempts` includes the first attempt.
    func retryWithExponentialBackoff(maxAttempts: Int = 3,
                                     baseDelay: TimeInterval = 0.3,
                                     jitter: Bool = true,
                                     scheduler: DispatchQueue = DispatchQueue.global(),
                                     logger: Logger? = nil) -> AnyPublisher<Output, Failure> {
        precondition(maxAttempts >= 1)

        func attemptPublisher(_ attempt: Int, upstream: AnyPublisher<Output, Failure>) -> AnyPublisher<Output, Failure> {
            upstream.catch { error -> AnyPublisher<Output, Failure> in
                if attempt >= maxAttempts {
                    logger?.log(.debug, "Retry exhausted after \(attempt) attempts: \(error)")
                    return Fail(error: error).eraseToAnyPublisher()
                }
                let backoff = baseDelay * pow(2.0, Double(attempt - 1))
                let jitterValue = jitter ? Double.random(in: 0...baseDelay) : 0
                let delay = backoff + jitterValue
                logger?.log(.warning, "Attempt \(attempt) failed — retrying in \(String(format: "%.2f", delay))s: \(error)")
                return Just(())
                    .delay(for: .seconds(delay), scheduler: scheduler)
                    .flatMap { _ in attemptPublisher(attempt + 1, upstream: upstream) }
                    .eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()
        }

        return attemptPublisher(1, self.eraseToAnyPublisher())
    }
}
