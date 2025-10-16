import UIKit

public enum ValueSource {
    case json
    case calculated

    var labelText: String {
        switch self {
        case .json: return "JSON"
        case .calculated: return "CALC"
        }
    }

    var tintColor: UIColor {
        switch self {
        case .json: return .systemBlue
        case .calculated: return .systemGray
        }
    }

    var symbolName: String { "arrowtriangle.right.fill" }
}

/// PortfolioHeaderView with source badges and chevron; exposes intrinsic height measurement.
final class PortfolioHeaderView: UIView {
    // MARK: UI
    private let titleLabel = UILabel()

    private let currentValueLabel = UILabel()
    private let currentValueSourceView = SourceBadgeView()

    private let totalPnlLabel = UILabel()
    private let totalPnlSourceView = SourceBadgeView()

    private let todaysPnlLabel = UILabel()
    private let todaysPnlSourceView = SourceBadgeView()

    private let subtitleStack = UIStackView()
    private let container = UIStackView()

    private let toggleButton = UIButton(type: .system)
    private let chevronImageView = UIImageView()

    // small content container to fade in/out during transitions
    private let contentContainer = UIView()

    private var isExpanded: Bool = true
    var onToggle: ((Bool) -> Void)?

    // MARK: Init
    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func setup() {
        backgroundColor = .secondarySystemGroupedBackground
        layer.cornerRadius = 12
        clipsToBounds = true

        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.text = "Portfolio Summary"

        currentValueLabel.font = .preferredFont(forTextStyle: .title2)
        totalPnlLabel.font = .preferredFont(forTextStyle: .subheadline)
        todaysPnlLabel.font = .preferredFont(forTextStyle: .subheadline)

        subtitleStack.axis = .vertical
        subtitleStack.spacing = 8

        let currentRow = makeRow(valueLabel: currentValueLabel, badge: currentValueSourceView)
        let totalPnlRow = makeRow(valueLabel: totalPnlLabel, badge: totalPnlSourceView)
        let todaysRow = makeRow(valueLabel: todaysPnlLabel, badge: todaysPnlSourceView)

        subtitleStack.addArrangedSubview(currentRow)
        subtitleStack.addArrangedSubview(totalPnlRow)
        subtitleStack.addArrangedSubview(todaysRow)

        container.axis = .horizontal
        container.alignment = .center
        container.spacing = 12
        container.translatesAutoresizingMaskIntoConstraints = false

        toggleButton.setTitle("Collapse", for: .normal)
        toggleButton.addTarget(self, action: #selector(toggleTapped), for: .touchUpInside)

        chevronImageView.image = UIImage(systemName: "chevron.down")?.withRenderingMode(.alwaysTemplate)
        chevronImageView.tintColor = .systemGray
        chevronImageView.contentMode = .scaleAspectFit
        chevronImageView.translatesAutoresizingMaskIntoConstraints = false
        chevronImageView.widthAnchor.constraint(equalToConstant: 14).isActive = true
        chevronImageView.heightAnchor.constraint(equalToConstant: 14).isActive = true

        let toggleStack = UIStackView(arrangedSubviews: [toggleButton, chevronImageView])
        toggleStack.axis = .horizontal
        toggleStack.alignment = .center
        toggleStack.spacing = 6

        let leftV = UIStackView(arrangedSubviews: [titleLabel, subtitleStack])
        leftV.axis = .vertical
        leftV.spacing = 8

        // contentContainer holds leftV + spacer + toggleStack so we can fade it
        contentContainer.translatesAutoresizingMaskIntoConstraints = false
        contentContainer.addSubview(leftV)
        leftV.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            leftV.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            leftV.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            leftV.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor),
        ])

        contentContainer.addSubview(toggleStack)
        toggleStack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            toggleStack.centerYAnchor.constraint(equalTo: contentContainer.centerYAnchor),
            toggleStack.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor)
        ])

        // put contentContainer into the main container
        container.addArrangedSubview(contentContainer)
        container.addArrangedSubview(UIView()) // spacer
        // the rightmost element will be a small container with the toggleStack; we already added toggle inside contentContainer to keep constraints simple
        // but to keep layout consistent, add an empty view as last arranged subview
        // NOTE: contentContainer already contains the toggle, so no need to add again

        addSubview(container)
        NSLayoutConstraint.activate([
            container.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            container.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            container.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            container.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12)
        ])

        // Hook toggle: we want toggleStack to react; we already set up toggleButton to call toggleTapped
        // initial chevron/expanded state
        setExpanded(isExpanded, animated: false)
        isAccessibilityElement = true
        accessibilityTraits = .header
    }

    private func makeRow(valueLabel: UILabel, badge: SourceBadgeView) -> UIStackView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 8

        valueLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        badge.setContentHuggingPriority(.required, for: .horizontal)

        stack.addArrangedSubview(valueLabel)
        stack.addArrangedSubview(UIView())
        stack.addArrangedSubview(badge)
        return stack
    }

    // MARK: Configure
    func configure(summary: PortfolioSummary?, expanded: Bool, sourceMap: [String: ValueSource]? = nil) {
        currentValueLabel.text = "Current: \(format(summary?.currentValue ?? 0))"
        totalPnlLabel.text = "Total P&L: \(format(summary?.totalPNL ?? 0))"
        todaysPnlLabel.text = "Today: \(format(summary?.todaysPNL ?? 0))"

        let currentSrc = sourceMap?["current"] ?? .calculated
        let totalSrc = sourceMap?["totalPNL"] ?? .calculated
        let todaySrc = sourceMap?["todaysPNL"] ?? .json

        currentValueSourceView.configure(source: currentSrc)
        totalPnlSourceView.configure(source: totalSrc)
        todaysPnlSourceView.configure(source: todaySrc)

        totalPnlLabel.textColor = (summary?.totalPNL ?? 0) >= 0 ? .systemGreen : .systemRed

        setExpanded(expanded, animated: false)
        accessibilityLabel = "Portfolio summary. Current value \(format(summary?.currentValue ?? 0)). Total P&L \(format(summary?.totalPNL ?? 0))"
    }

    // Animate chevron and optionally other header visuals
    public func setExpanded(_ expanded: Bool, animated: Bool) {
        isExpanded = expanded
        toggleButton.setTitle(expanded ? "Collapse" : "Expand", for: .normal)
        let angle: CGFloat = expanded ? 0 : -.pi
        let transform = CGAffineTransform(rotationAngle: angle)
        if animated {
            UIView.animate(withDuration: 0.22, delay: 0, options: [.curveEaseInOut]) {
                self.chevronImageView.transform = transform
            }
        } else {
            chevronImageView.transform = transform
        }
    }

    @objc private func toggleTapped() {
        let newState = !isExpanded
        setExpanded(newState, animated: true)
        DispatchQueue.main.async { self.onToggle?(newState) }
    }

    // MARK: - Height measurement helper (Auto Layout)
    /// Returns the preferred height for the header when constrained to the specified width.
    /// This uses Auto Layout's systemLayoutSizeFitting with a target width and compressed height.
    public func preferredHeight(forWidth width: CGFloat) -> CGFloat {
        // Temporarily constrain width to compute fitting size
        // Use a temporary container so we don't affect current constraints
        let targetSize = CGSize(width: width - (12 + 12), height: UIView.layoutFittingCompressedSize.height)
        // force layout pass
        setNeedsLayout()
        layoutIfNeeded()
        // systemLayoutSizeFitting on self with required horizontal size
        let size = systemLayoutSizeFitting(CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
                                           withHorizontalFittingPriority: .required,
                                           verticalFittingPriority: .fittingSizeLevel)
        return ceil(size.height)
    }

    private func format(_ value: Double) -> String { String(format: "%.2f", value) }
}


/// SourceBadgeView unchanged
private final class SourceBadgeView: UIView {
    private let imageView = UIImageView()
    private let label = UILabel()
    private let container = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func setup() {
        container.axis = .horizontal
        container.alignment = .center
        container.spacing = 6
        container.translatesAutoresizingMaskIntoConstraints = false

        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .label
        imageView.setContentHuggingPriority(.required, for: .horizontal)
        imageView.widthAnchor.constraint(equalToConstant: 12).isActive = true
        imageView.heightAnchor.constraint(equalToConstant: 12).isActive = true

        label.font = .preferredFont(forTextStyle: .caption2)
        label.textColor = .secondaryLabel

        addSubview(container)
        container.addArrangedSubview(imageView)
        container.addArrangedSubview(label)

        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: topAnchor),
            container.bottomAnchor.constraint(equalTo: bottomAnchor),
            container.leadingAnchor.constraint(equalTo: leadingAnchor),
            container.trailingAnchor.constraint(equalTo: trailingAnchor),
            heightAnchor.constraint(greaterThanOrEqualToConstant: 18)
        ])

        layer.cornerRadius = 10
        backgroundColor = UIColor.tertiarySystemFill.withAlphaComponent(0.7)
    }

    func configure(source: ValueSource) {
        label.text = source.labelText
        label.textColor = source.tintColor
        imageView.image = UIImage(systemName: source.symbolName)?.withRenderingMode(.alwaysTemplate)
        imageView.tintColor = source.tintColor
        accessibilityLabel = source.labelText
    }
}
