import UIKit

final class WatermarkOverlayView: UIView {

    private let projectLabel = UILabel()
    private let addressLabel = UILabel()
    private let timeLabel = UILabel()
    private let stack = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func setup() {
        backgroundColor = UIColor.black.withAlphaComponent(0.45)
        layer.cornerRadius = 8
        layoutMargins = UIEdgeInsets(top: 8, left: 10, bottom: 8, right: 10)

        projectLabel.font = .systemFont(ofSize: 14, weight: .bold)
        addressLabel.font = .systemFont(ofSize: 12)
        timeLabel.font = .systemFont(ofSize: 12)
        for label in [projectLabel, addressLabel, timeLabel] {
            label.textColor = .white
            label.numberOfLines = 1
        }

        stack.axis = .vertical
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(projectLabel)
        stack.addArrangedSubview(addressLabel)
        stack.addArrangedSubview(timeLabel)
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: layoutMarginsGuide.topAnchor),
            stack.leadingAnchor.constraint(equalTo: layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: layoutMarginsGuide.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: layoutMarginsGuide.bottomAnchor)
        ])
    }

    func update(project: String, address: String) {
        projectLabel.text = "工程：\(project.isEmpty ? "未命名" : project)"
        addressLabel.text = address
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        timeLabel.text = f.string(from: Date())
    }
}
