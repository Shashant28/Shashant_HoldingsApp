import Foundation

@MainActor
public final class HoldingsViewModel: ObservableObject {
    // Data
    @Published public private(set) var holdings: [Holding] = []
    @Published public private(set) var isLoading: Bool = false
    @Published public private(set) var errorMessage: String?
    @Published public private(set) var isOfflineMode: Bool = false

    // Header expansion state exposed to app (VM owns persistence)
    @Published public var isHeaderExpanded: Bool

    private let fetchUseCase: FetchHoldingsUseCase
    private var currentTask: Task<Void, Never>?
    private let logger: Logger?

    // Persistence key (bump if schema changes)
    private let headerExpandedKey = "holdings_header_expanded_v1"

    public init(fetchUseCase: FetchHoldingsUseCase, logger: Logger? = nil) {
        self.fetchUseCase = fetchUseCase
        self.logger = logger

        // Restore header expanded state from UserDefaults; default true
        if UserDefaults.standard.object(forKey: headerExpandedKey) == nil {
            self.isHeaderExpanded = true
        } else {
            self.isHeaderExpanded = UserDefaults.standard.bool(forKey: headerExpandedKey)
        }
    }

    // MARK: - Loading
    public func load(forceRefresh: Bool = false) {
        currentTask?.cancel()
        isLoading = true
        errorMessage = nil

        currentTask = Task { [weak self] in
            guard let self = self else { return }
            do {
                let items = try await self.fetchUseCase.execute(forceRefresh: forceRefresh)
                self.holdings = items
                self.isOfflineMode = false
            } catch {
                self.logger?.log(.warning, "Load failed: \(error)")
                self.errorMessage = (error as? NetworkError)?.description ?? error.localizedDescription
                if !self.holdings.isEmpty { self.isOfflineMode = true }
            }
            self.isLoading = false
        }
    }

    public func cancel() {
        currentTask?.cancel()
        currentTask = nil
        isLoading = false
    }

    // MARK: - Header state API (VM owns persistence & broadcast)
    /// Set header expansion state; persists to UserDefaults and publishes change.
    public func setHeaderExpanded(_ expanded: Bool) {
        guard expanded != isHeaderExpanded else { return }
        isHeaderExpanded = expanded
        UserDefaults.standard.set(expanded, forKey: headerExpandedKey)
        logger?.log(.debug, "Header expanded state set to \(expanded)")
    }

    /// Toggle header expansion (convenience)
    public func toggleHeaderExpanded() {
        setHeaderExpanded(!isHeaderExpanded)
    }
}
