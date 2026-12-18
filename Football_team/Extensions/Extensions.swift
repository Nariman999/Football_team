//
//  Extensions.swift
//  Football_team
//
//  Small helpers used by several screens.
//

import UIKit
import Kingfisher

// MARK: - UIImageView+Remote

// Kingfisher (added with Swift Package Manager) downloads and caches images.
// It is used only in this file, so the rest of the app does not depend on it.
extension UIImageView {

    func setRemoteImage(_ url: URL?, placeholder: UIImage?) {
        kf.indicatorType = .activity
        kf.setImage(with: url, placeholder: placeholder, options: [.transition(.fade(0.2))])
    }

    /// Called from prepareForReuse: a reused cell must not show the old cell's image.
    func cancelRemoteImage() {
        kf.cancelDownloadTask()
        image = nil
    }
}

// MARK: - Int+Stars

extension Int {
    /// 4 -> "★★★★☆"
    var starsText: String {
        let filled = Swift.min(Swift.max(self, 0), 5)
        return String(repeating: "★", count: filled) + String(repeating: "☆", count: 5 - filled)
    }
}

// MARK: - DateFormatter+App

// Formatters are slow to create, so each one is made once and reused.
extension DateFormatter {

    /// "2003-03-18" from the API.
    static let apiDay: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter
    }()

    /// "Dec 16, 2026 at 8:00 PM" on screen.
    static let matchDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}
