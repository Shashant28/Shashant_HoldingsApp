import XCTest
@testable import YourAppTargetName
import RealmSwift

final class RealmCacheInMemoryTests: XCTestCase {
    func test_realmCache_set_and_get() throws {
        let cfg = TestRealm.inMemoryConfig(identifier: "cacheTest-\(UUID().uuidString)")
        let cache = RealmCache(configuration: cfg)
        let holdings = [Holding(symbol: "X", quantity: 2, ltp: 5, avgPrice: 4, close: 6)]
        cache.set(holdings, key: "v1_holdings")

        // wait briefly for async write on RealmCache queue
        let wait = expectation(description: "wait for write")
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.1) {
            wait.fulfill()
        }
        waitForExpectations(timeout: 1.0)

        let cached: [Holding]? = cache.get(key: "v1_holdings")
        XCTAssertNotNil(cached)
        XCTAssertEqual(cached?.count, 1)
        XCTAssertEqual(cached?.first?.symbol, "X")
    }
}
