//
//  CustomViews.swift
//  Football_team
//
//  Reusable views placed in Main.storyboard.
//

import UIKit

// MARK: - ViewState

/// What a screen shows while its data is loading.
enum ViewState {
    case loading
    case loaded
    case empty(String)
    case failed(String)
}

// MARK: - StateView

// Loading, empty and error view. It is placed over the content in Main.storyboard
// on every screen that loads data, so the logic is written once, here.
final class StateView: UIView {

    // MARK: - Outlets

    @IBOutlet private weak var activityIndicator: UIActivityIndicatorView!
    @IBOutlet private weak var messageLabel: UILabel!
    @IBOutlet private weak var retryButton: UIButton!

    // MARK: - Properties

    /// Called when the user taps "Retry".
    var onRetry: (() -> Void)?

    // MARK: - Lifecycle

    override func awakeFromNib() {
        super.awakeFromNib()
        retryButton.addTarget(self, action: #selector(retryTapped), for: .touchUpInside)
    }

    // MARK: - Public

    func apply(_ state: ViewState) {
        switch state {
        case .loading:
            isHidden = false
            activityIndicator.startAnimating()
            messageLabel.text = "Loading…"
            retryButton.isHidden = true
        case .loaded:
            isHidden = true
            activityIndicator.stopAnimating()
        case .empty(let message):
            isHidden = false
            activityIndicator.stopAnimating()
            messageLabel.text = message
            retryButton.isHidden = true
        case .failed(let message):
            isHidden = false
            activityIndicator.stopAnimating()
            messageLabel.text = message
            retryButton.isHidden = onRetry == nil
        }
    }

    // MARK: - Actions

    @objc private func retryTapped() {
        onRetry?()
    }
}

// MARK: - StatRowView

// One rating row of the player screen: title, value and a bar.
// The six rows are laid out in Main.storyboard.
final class StatRowView: UIView {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var valueLabel: UILabel!
    @IBOutlet private weak var progressView: UIProgressView!

    func configure(title: String, value: Int) {
        titleLabel.text = title
        valueLabel.text = "\(value)"
        progressView.progress = Float(value) / 100
        progressView.progressTintColor = Self.color(for: value)
    }

    private static func color(for value: Int) -> UIColor {
        switch value {
        case 85...: return .systemGreen
        case 70..<85: return .systemYellow
        default: return .systemOrange
        }
    }
}
