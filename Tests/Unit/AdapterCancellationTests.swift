import XCTest
@testable import YourAppTargetName

final class AdapterCancellationTests: XCTestCase {
    // A Combine client which never emits/completes
    final class NeverCombineClient: NetworkClientCombine {
        let baseURL: URL
        init(baseURL: URL = URL(string: "https://example.com")!) { self.baseURL = baseURL }
        func performRequest<T>(_ request: NetworkRequest, decoder: JSONDecoder = JSONDecoder()) -> AnyPublisher<T, NetworkError> where T : Decodable {
            return Empty<T, NetworkError>(completeImmediately: false).eraseToAnyPublisher()
        }
    }

    func test_adapter_propagatesTaskCancellation() async {
        let combineClient = NeverCombineClient()
        let adapter = CombineToAsyncNetworkClientAdapter(combineClient: combineClient)
        let req = NetworkRequest(path: "holdings", method: .GET)

        let task = Task { () -> Result<Void, Error> in
            do {
                let _: HoldingsResponseDTO = try await adapter.performRequest(req, decoder: JSONDecoder())
                return .success(())
            } catch {
                return .failure(error)
            }
        }

        // cancel the task immediately
        task.cancel()

        // await the task's value (Task.value returns Result as coded above)
        let result = await task.value
        switch result {
        case .success:
            XCTFail("Expected cancelled, got success")
        case .failure(let err):
            if let net = err as? NetworkError {
                switch net {
                case .cancelled:
                    // expected
                    XCTAssertTrue(true)
                default:
                    XCTFail("Expected NetworkError.cancelled, got \(net)")
                }
            } else {
                XCTFail("Expected NetworkError.cancelled, got \(err)")
            }
        }
    }
}
