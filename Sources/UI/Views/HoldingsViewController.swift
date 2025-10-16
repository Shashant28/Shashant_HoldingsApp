import UIKit
import Combine

final class HoldingsViewController: UIViewController {
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let headerView = PortfolioHeaderView()
    private let offlineBanner = OfflineBannerView()

    private enum Section { case main }
    private typealias Snapshot = NSDiffableDataSourceSnapshot<Section, Holding>
    private var dataSource: UITableViewDiffableDataSource<Section, Holding>!

    private let viewModel: HoldingsViewModel
    private var cancellables = Set<AnyCancellable>()
    private let refreshControlHolder = UIRefreshControl()

    // animation config (spring)
    private let headerAnimationDuration: TimeInterval = 0.35
    private let headerSpringDamping: CGFloat = 0.82
    private let headerInitialVelocity: CGFloat = 0.6

    // MARK: - Init
    init(viewModel: HoldingsViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
        title = "Holdings"
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupTableView()
        setupDataSource()
        setupBindings()

        // sync header initial state from VM
        headerView.setExpanded(viewModel.isHeaderExpanded, animated: false)
        adjustHeaderFrame(animated: false)

        viewModel.load(forceRefresh: false)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        adjustHeaderFrame(animated: false)
    }

    // MARK: - Setup
    private func setupTableView() {
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.register(HoldingsCell.self, forCellReuseIdentifier: HoldingsCell.reuseIdentifier)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 72

        tableView.tableHeaderView = headerView

        tableView.addSubview(offlineBanner)
        offlineBanner.translatesAutoresizingMaskIntoConstraints = false

        refreshControlHolder.addTarget(self, action: #selector(pulledToRefresh), for: .valueChanged)
        tableView.refreshControl = refreshControlHolder

        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            offlineBanner.leadingAnchor.constraint(equalTo: tableView.leadingAnchor),
            offlineBanner.trailingAnchor.constraint(equalTo: tableView.trailingAnchor),
            offlineBanner.topAnchor.constraint(equalTo: tableView.topAnchor),
        ])

        // User interaction: header toggles update the VM (VM will publish change)
        headerView.onToggle = { [weak self] newExpanded in
            self?.viewModel.setHeaderExpanded(newExpanded)
        }
    }

    private func setupDataSource() {
        dataSource = UITableViewDiffableDataSource<Section, Holding>(tableView: tableView) { tableView, indexPath, holding in
            guard let cell = tableView.dequeueReusableCell(withIdentifier: HoldingsCell.reuseIdentifier, for: indexPath) as? HoldingsCell else {
                return UITableViewCell()
            }
            cell.configure(with: holding, ltpSource: .json, pnlSource: .calculated)
            return cell
        }
    }

    // MARK: - Bindings
    private func setupBindings() {
        // holdings -> table
        viewModel.$holdings
            .receive(on: DispatchQueue.main)
            .sink { [weak self] holdings in
                guard let self = self else { return }
                var snapshot = Snapshot()
                snapshot.appendSections([.main])
                snapshot.appendItems(holdings, toSection: .main)
                self.dataSource.apply(snapshot, animatingDifferences: true)
                self.updateHeaderContent() // recalc header values
            }
            .store(in: &cancellables)

        // header expanded -> animate header height with springy cross-fade
        viewModel.$isHeaderExpanded
            .receive(on: DispatchQueue.main)
            .sink { [weak self] expanded in
                guard let self = self else { return }
                self.headerView.setExpanded(expanded, animated: true)
                self.animateHeaderHeightChange(animated: true)
            }
            .store(in: &cancellables)

        viewModel.$isLoading
            .receive(on: DispatchQueue.main)
            .sink { [weak self] loading in
                guard let self = self else { return }
                if !loading { self.refreshControlHolder.endRefreshing() }
            }
            .store(in: &cancellables)

        viewModel.$isOfflineMode
            .receive(on: DispatchQueue.main)
            .sink { [weak self] offline in
                self?.offlineBanner.isHidden = !offline
            }
            .store(in: &cancellables)

        viewModel.$errorMessage
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] message in
                self?.presentError(message)
            }
            .store(in: &cancellables)
    }

    // MARK: - Header sizing & animations
    /// Compute header preferred height given current table width
    private func computeHeaderHeight() -> CGFloat {
        let width = tableView.bounds.width
        guard width > 0 else { return 120 } // fallback
        return headerView.preferredHeight(forWidth: width)
    }

    /// Animate header height change using a spring cross-fade
    private func animateHeaderHeightChange(animated: Bool) {
        let newHeight = computeHeaderHeight()
        guard let header = tableView.tableHeaderView else { return }

        // snapshot current header to cross-fade
        let snapshot = header.snapshotView(afterScreenUpdates: true)
        snapshot?.frame = header.frame
        if let snap = snapshot {
            tableView.addSubview(snap)
        }

        let duration = animated ? headerAnimationDuration : 0.0

        UIView.animate(withDuration: duration,
                       delay: 0,
                       usingSpringWithDamping: headerSpringDamping,
                       initialSpringVelocity: headerInitialVelocity,
                       options: [.curveEaseInOut],
                       animations: {
            header.frame.size.height = newHeight
            self.tableView.tableHeaderView = header
            snapshot?.alpha = 0.0
            self.tableView.layoutIfNeeded()
        }, completion: { _ in
            snapshot?.removeFromSuperview()
        })
    }

    /// non-animated adjust (used on rotation / layout)
    private func adjustHeaderFrame(animated: Bool) {
        let height = computeHeaderHeight()
        guard let header = tableView.tableHeaderView else { return }
        if animated {
            UIView.animate(withDuration: headerAnimationDuration) {
                header.frame.size.height = height
                self.tableView.tableHeaderView = header
                self.tableView.layoutIfNeeded()
            }
        } else {
            header.frame.size.height = height
            tableView.tableHeaderView = header
        }
    }

    // MARK: - Helpers
    private func updateHeaderContent() {
        let holdings = viewModel.holdings
        let currentValue = holdings.reduce(0.0) { $0 + $1.currentValue }
        let totalInvestment = holdings.reduce(0.0) { $0 + $1.investmentValue }
        let totalPNL = currentValue - totalInvestment
        let todaysPNL = holdings.reduce(0.0) { $0 + $1.todaysPnl }
        let summary = PortfolioSummary(currentValue: currentValue,
                                       totalInvestment: totalInvestment,
                                       totalPNL: totalPNL,
                                       todaysPNL: todaysPNL,
                                       totalQuantity: holdings.reduce(0) { $0 + $1.quantity })
        let sourceMap: [String: ValueSource] = [
            "current": .calculated,
            "totalPNL": .calculated,
            "todaysPNL": .json
        ]

        headerView.configure(summary: summary, expanded: viewModel.isHeaderExpanded, sourceMap: sourceMap)
        // ensure size is correct without animating layout here
        adjustHeaderFrame(animated: false)
    }

    private func presentError(_ message: String) {
        let alert = UIAlertController(title: "Error", message: message, preferredStyle: .alert)
        alert.addAction(.init(title: "OK", style: .default))
        present(alert, animated: true)
    }

    @objc private func pulledToRefresh() {
        viewModel.load(forceRefresh: true)
    }
}
