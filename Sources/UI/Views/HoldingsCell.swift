import UIKit

final class HoldingsCell: UITableViewCell {
    static let reuseIdentifier = "HoldingsCellV2"

    private let symbolLabel = UILabel()
    private let qtyLabel = UILabel()

    private let ltpLabel = UILabel()
    private let ltpSourceBadge = InlineSourceBadgeView()

    private let pnlLabel = UILabel()
    private let pnlSourceBadge = InlineSourceBadgeView()

    private let leftStack = UIStackView()
    private let rightStack = UIStackView()
    private let container = UIStackView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setup()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    private func setup() {
        selectionStyle = .none

        symbolLabel.font = .preferredFont(forTextStyle: .headline)
        qtyLabel.font = .preferredFont(forTextStyle: .subheadline)
        ltpLabel.font = .preferredFont(forTextStyle: .subheadline)
        pnlLabel.font = .preferredFont(forTextStyle: .subheadline)

        // left stack: symbol + qty
        leftStack.axis = .vertical
        leftStack.alignment = .leading
        leftStack.spacing = 4
        leftStack.addArrangedSubview(symbolLabel)
        leftStack.addArrangedSubview(qtyLabel)

        // right stack: two rows - (ltp + badge) and (pnl + badge)
        let ltpRow = UIStackView(arrangedSubviews: [ltpLabel, ltpSourceBadge])
        ltpRow.axis = .horizontal
        ltpRow.spacing = 6
        ltpRow.alignment = .center

        let pnlRow = UIStackView(arrangedSubviews: [pnlLabel, pnlSourceBadge])
        pnlRow.axis = .horizontal
        pnlRow.spacing = 6
        pnlRow.alignment = .center

        rightStack.axis = .vertical
        rightStack.alignment = .trailing
        rightStack.spacing = 4
        rightStack.addArrangedSubview(ltpRow)
        rightStack.addArrangedSubview(pnlRow)

        container.axis = .horizontal
        container.alignment = .center
        container.spacing = 8
        container.addArrangedSubview(leftStack)
        container.addArrangedSubview(UIView()) // spacer
        container.addArrangedSubview(rightStack)

        contentView.addSubview(container)
        container.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            container.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12),
            container.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            container.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
        ])

        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    /// Configure the cell with holding and explicit sources for the LTP and P&L values.
    /// - Parameters:
    ///   - holding: domain model
    ///   - ltpSource: .json if LTP comes from API, .calculated if locally computed
    ///   - pnlSource: .json if P&L is provided by API, .calculated if computed locally
    func configure(with holding: Holding, ltpSource: ValueSource = .json, pnlSource: ValueSource = .calculated) {
        symbolLabel.text = holding.symbol
        qtyLabel.text = "Qty: \(holding.quantity)"
        ltpLabel.text = "LTP: \(format(holding.ltp))"
        ltpSourceBadge.configure(source: ltpSource)

        let pnl = holding.pnl
        pnlLabel.text = "P&L: \(format(pnl))"
        pnlLabel.textColor = pnl >= 0 ? .systemGreen : .systemRed
        pnlSourceBadge.configure(source: pnlSource)

        accessibilityLabel = "\(holding.symbol), quantity \(holding.quantity), last traded price \(format(holding.ltp)), profit loss \(format(pnl))"
    }

    private func format(_ value: Double) -> String {
        return String(format: "%.2f", value)
    }
}

/// Inline small badge for rows (compact)
private final class InlineSourceBadgeView: UIView {
    private let imageView = UIImageView()
    private let label = UILabel()
    private let stack = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func setup() {
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false

        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .label
        imageView.widthAnchor.constraint(equalToConstant: 10).isActive = true
        imageView.heightAnchor.constraint(equalToConstant: 10).isActive = true

        label.font = .preferredFont(forTextStyle: .caption2)
        label.textColor = .secondaryLabel

        addSubview(stack)
        stack.addArrangedSubview(imageView)
        stack.addArrangedSubview(label)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])

        layer.cornerRadius = 8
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
