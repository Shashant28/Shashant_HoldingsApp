import XCTest
import Combine
@testable import YourAppTargetName

final class RetryBackoffTests: XCTestCase {
    var cancellables = Set<AnyCancellable>()

    final class FlakyCombineClient: NetworkClientCombine {
        let baseURL: URL
        var failTimes: Int
        var callCount = 0
        let successData: Data

        init(baseURL: URL = URL(string: "https://example.com")!, failTimes: Int, successData: Data) {
            self.baseURL = baseURL
            self.failTimes = failTimes
            self.successData = successData
        }

        func performRequest<T>(_ request: NetworkRequest, decoder: JSONDecoder = JSONDecoder()) -> AnyPublisher<T, NetworkError> where T : Decodable {
            callCount += 1
            if callCount <= failTimes {
                return Fail(error: NetworkError.transport(underlying: URLError(.timedOut))).eraseToAnyPublisher()
            }
            do {
                let decoded = try decoder.decode(T.self, from: successData)
                return Just(decoded).setFailureType(to: NetworkError.self).eraseToAnyPublisher()
            } catch {
                return Fail(error: NetworkError.decoding(underlying: error)).eraseToAnyPublisher()
            }
        }
    }

    func test_retryingNetworkClient_retriesAndSucceeds() {
        let json = """
        { "data": { "userHolding": [ { "symbol":"A", "quantity":1, "ltp":10, "avgPrice":9, "close":11 } ] } }
        """.data(using: .utf8)!

        let flaky = FlakyCombineClient(failTimes: 2, successData: json)
        let retrying = RetryingNetworkClient(inner: flaky, maxAttempts: 4, baseDelay: 0.02, logger: ConsoleLogger(minLevel: .debug))

        let req = NetworkRequest(path: "holdings", method: .GET)
        let exp = expectation(description: "should succeed after retries")

        var receivedCount: Int?
        retrying.performRequest(req, decoder: JSONDecoder())
            .sink { completion in
                if case .failure(let err) = completion {
                    XCTFail("Unexpected failure: \(err)")
                }
            } receiveValue: { (resp: HoldingsResponseDTO) in
                receivedCount = resp.data.userHolding.count
                exp.fulfill()
            }
            .store(in: &cancellables)

        waitForExpectations(timeout: 5.0)
        XCTAssertEqual(flaky.callCount, 3) // 2 fails + 1 success
        XCTAssertEqual(receivedCount, 1)
    }
}
