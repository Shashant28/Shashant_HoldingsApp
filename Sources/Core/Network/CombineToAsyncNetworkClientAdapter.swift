import Foundation
import Combine

/// Adapter that bridges a Combine-based NetworkClientCombine to the async NetworkClient interface.
/// Guarantees single resume and immediate cancellation via withTaskCancellationHandler.
public final class CombineToAsyncNetworkClientAdapter: NetworkClient {
    private let combineClient: NetworkClientCombine
    public var baseURL: URL { combineClient.baseURL }

    public init(combineClient: NetworkClientCombine) {
        self.combineClient = combineClient
    }

    private final class ContinuationBox<T: Decodable> {
        private let lock = NSLock()
        private var continuation: CheckedContinuation<T, Error>?
        private var cancellable: AnyCancellable?
        private var resumed: Bool = false
        private var pendingResult: Result<T, Error>?

        func setContinuation(_ continuation: CheckedContinuation<T, Error>) {
            lock.lock()
            defer { lock.unlock() }
            self.continuation = continuation
            if let pending = pendingResult, !resumed {
                resumed = true
                deliver(result: pending)
            }
        }

        func setCancellable(_ cancellable: AnyCancellable?) {
            lock.lock()
            defer { lock.unlock() }
            self.cancellable = cancellable
        }

        func cancelSubscription() {
            lock.lock()
            if !resumed { pendingResult = .failure(NetworkError.cancelled) }
            resumed = resumed || (pendingResult != nil)
            let toCancel = cancellable
            lock.unlock()
            toCancel?.cancel()
        }

        func resumeOnce(_ result: Result<T, Error>) {
            lock.lock()
            if resumed {
                lock.unlock()
                return
            }
            if let cont = continuation {
                resumed = true
                lock.unlock()
                deliverToContinuation(cont, result: result)
            } else {
                pendingResult = result
                resumed = true
                lock.unlock()
            }
        }

        private func deliver(result: Result<T, Error>) {
            guard let cont = self.continuation else { return }
            deliverToContinuation(cont, result: result)
        }

        private func deliverToContinuation(_ cont: CheckedContinuation<T, Error>, result: Result<T, Error>) {
            switch result {
            case .success(let v): cont.resume(returning: v)
            case .failure(let e): cont.resume(throwing: e)
            }
        }
    }

    public func performRequest<T: Decodable>(_ request: NetworkRequest, decoder: JSONDecoder = JSONDecoder()) async throws -> T {
        let box = ContinuationBox<T>()

        return try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<T, Error>) in
                box.setContinuation(continuation)
                let publisher: AnyPublisher<T, NetworkError> = combineClient.performRequest(request, decoder: decoder)

                var cancellable: AnyCancellable? = nil
                cancellable = publisher.sink { completion in
                    switch completion {
                    case .failure(let netErr):
                        box.resumeOnce(.failure(netErr))
                    case .finished:
                        break
                    }
                    cancellable?.cancel()
                    cancellable = nil
                } receiveValue: { value in
                    box.resumeOnce(.success(value))
                    cancellable?.cancel()
                    cancellable = nil
                }

                box.setCancellable(cancellable)
            }
        }, onCancel: {
            box.cancelSubscription()
        })
    }
}
