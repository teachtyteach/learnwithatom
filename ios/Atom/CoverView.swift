import UIKit

/// What shows before the site is ready: Atom, then a message and a button if there is no internet.
final class CoverView: UIView {
    var onRetry: (() -> Void)?
    private(set) var isShowingProblem = false

    private let atom = UIImageView(image: UIImage(named: "Launch"))
    private let title = UILabel()
    private let note = UILabel()
    private let button = UIButton(configuration: .filled())
    private let text = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(named: "Paper")
        atom.contentMode = .scaleAspectFit
        atom.translatesAutoresizingMaskIntoConstraints = false
        addSubview(atom)

        let ink = UIColor(red: 0.11, green: 0.11, blue: 0.10, alpha: 1)
        let serif = UIFont.systemFont(ofSize: 26, weight: .bold)
        title.font = UIFontMetrics(forTextStyle: .title1).scaledFont(for: serif.fontDescriptor.withDesign(.serif).map { UIFont(descriptor: $0, size: 26) } ?? serif)
        title.textColor = ink
        note.font = .preferredFont(forTextStyle: .body)
        note.textColor = ink.withAlphaComponent(0.7)
        for label in [title, note] {
            label.numberOfLines = 0
            label.textAlignment = .center
            label.adjustsFontForContentSizeCategory = true
        }
        button.configuration?.title = "Try again"
        button.configuration?.cornerStyle = .capsule
        button.configuration?.baseBackgroundColor = ink
        button.configuration?.baseForegroundColor = .white
        button.configuration?.contentInsets = .init(top: 14, leading: 28, bottom: 14, trailing: 28)
        button.addAction(UIAction { [weak self] _ in self?.onRetry?() }, for: .touchUpInside)

        text.axis = .vertical
        text.alignment = .center
        text.spacing = 12
        [title, note, button].forEach(text.addArrangedSubview)
        text.setCustomSpacing(24, after: note)
        text.isHidden = true
        text.translatesAutoresizingMaskIntoConstraints = false
        addSubview(text)

        NSLayoutConstraint.activate([
            atom.centerXAnchor.constraint(equalTo: centerXAnchor),
            atom.centerYAnchor.constraint(equalTo: centerYAnchor),
            text.topAnchor.constraint(equalTo: atom.bottomAnchor, constant: 8),
            text.centerXAnchor.constraint(equalTo: centerXAnchor),
            text.leadingAnchor.constraint(greaterThanOrEqualTo: safeAreaLayoutGuide.leadingAnchor, constant: 32),
            text.widthAnchor.constraint(lessThanOrEqualToConstant: 380),
        ])
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func showLoading() {
        isShowingProblem = false
        text.isHidden = true
        reveal()
    }

    func showProblem(firstTime: Bool) {
        isShowingProblem = true
        title.text = "No internet"
        note.text = firstTime ? "Atom needs internet the first time. After that, it works offline." : "Check your Wi-Fi. Your progress is safe on this device."
        text.isHidden = false
        reveal()
    }

    func hide() {
        isShowingProblem = false
        guard !isHidden else { return }
        UIView.animate(withDuration: 0.25, animations: { self.alpha = 0 }, completion: { _ in if self.alpha == 0 { self.isHidden = true } })
    }

    private func reveal() {
        layer.removeAllAnimations()
        isHidden = false
        alpha = 1
    }
}
