import Foundation
import UIKit
import RealmSwift

public final class DIContainer {
    public let baseURL: URL
    public let logger: Logger

    // Realm configuration (set schemaVersion and migration block as needed)
    private lazy var realmConfig: Realm.Configuration = {
        var cfg = Realm.Configuration.defaultConfiguration
        cfg.schemaVersion = 1
        cfg.migrationBlock = { migration, oldSchemaVersion in
            // put migration logic here if needed
        }
        return cfg
    }()

    // Cache (Realm)
    private(set) lazy var cache: Cache = {
        return RealmCache(configuration: realmConfig)
    }()

    // Combine network chain
    private(set) lazy var combineClient: NetworkClientCombine = {
        let base = URLSessionCombineNetworkClient(baseURL: baseURL, session: .shared, logger: logger)
        return RetryingNetworkClient(inner: base, maxAttempts: 3, baseDelay: 0.3, logger: logger)
    }()

    // adapter for async callers
    private(set) lazy var asyncNetworkAdapter: NetworkClient = {
        return CombineToAsyncNetworkClientAdapter(combineClient: combineClient)
    }()

    public init(baseURL: URL, logger: Logger = ConsoleLogger(minLevel: .info)) {
        self.baseURL = baseURL
        self.logger = logger
    }

    // Compose holdings pieces
    public func makeHoldingsAPI() -> HoldingsAPIProtocol { HoldingsAPI() }
    public func makeHoldingsRepository() -> HoldingsRepository {
        DefaultHoldingsRepository(api: makeHoldingsAPI(), client: asyncNetworkAdapter, cache: cache, logger: logger)
    }
    public func makeFetchHoldingsUseCase() -> FetchHoldingsUseCase {
        DefaultFetchHoldingsUseCase(repository: makeHoldingsRepository())
    }
    public func makeHoldingsViewModel() -> HoldingsViewModel {
        HoldingsViewModel(fetchUseCase: makeFetchHoldingsUseCase(), logger: logger)
    }

    public func makeAppCoordinator(window: UIWindow) -> AppCoordinator {
        AppCoordinator(window: window, container: self)
    }
}
