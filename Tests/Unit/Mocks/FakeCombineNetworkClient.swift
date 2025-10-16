import Foundation
import Combine
@testable import YourAppTargetName

final class FakeCombineNetworkClient: NetworkClientCombine {
    let baseURL: URL
    var resultData: Data?
    var errorToThrow: NetworkError?
    var callCount = 0

    init(baseURL: URL = URL(string: "https://example.com")!) {
        self.baseURL = baseURL
    }

    func performRequest<T>(_ request: NetworkRequest, decoder: JSONDecoder = JSONDecoder()) -> AnyPublisher<T, NetworkError> where T : Decodable {
        callCount += 1
        if let err = errorToThrow {
            return Fail(error: err).eraseToAnyPublisher()
        }
        guard let d = resultData else {
            return Fail(error: NetworkError.unknown).eraseToAnyPublisher()
        }
        do {
            let decoded = try decoder.decode(T.self, from: d)
            return Just(decoded).setFailureType(to: NetworkError.self).eraseToAnyPublisher()
        } catch {
            return Fail(error: NetworkError.decoding(underlying: error)).eraseToAnyPublisher()
        }
    }
}
