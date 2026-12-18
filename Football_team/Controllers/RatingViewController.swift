//
//  RatingViewController.swift
//  Football_team
//
//  Screen 3 (modal): the user rates a club from 1 to 5 stars and can mark it as favourite.
//  The result goes back to the club screen through RatingViewControllerDelegate.
//

import UIKit

protocol RatingViewControllerDelegate: AnyObject {
    func ratingViewController(_ controller: RatingViewController, didSaveRating rating: Int, isFavorite: Bool)
}

final class RatingViewController: UIViewController {

    // MARK: - Outlets

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private var starButtons: [UIButton]!
    @IBOutlet private weak var ratingLabel: UILabel!
    @IBOutlet private weak var favoriteSwitch: UISwitch!

    // MARK: - Properties

    /// weak: the club screen owns this screen, so a strong reference would make a retain cycle.
    weak var delegate: RatingViewControllerDelegate?

    private var clubName = ""
    private var rating = 3
    private var isFavorite = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        titleLabel.text = "Rate \(clubName)"
        favoriteSwitch.isOn = isFavorite
        updateStars()
    }

    // MARK: - Public

    /// Called by the club screen before the screen is shown.
    func configure(clubName: String, rating: Int, isFavorite: Bool) {
        self.clubName = clubName
        self.rating = rating
        self.isFavorite = isFavorite
    }

    // MARK: - Actions

    /// Each star button has a tag from 1 to 5 in Main.storyboard.
    @IBAction private func starTapped(_ sender: UIButton) {
        rating = sender.tag
        updateStars()
    }

    @IBAction private func saveTapped(_ sender: UIButton) {
        delegate?.ratingViewController(self, didSaveRating: rating, isFavorite: favoriteSwitch.isOn)
        dismiss(animated: true)
    }

    @IBAction private func cancelTapped(_ sender: UIButton) {
        dismiss(animated: true)
    }

    // MARK: - Private

    private func updateStars() {
        for button in starButtons {
            let isFilled = button.tag <= rating
            button.setImage(UIImage(systemName: isFilled ? "star.fill" : "star"), for: .normal)
            button.tintColor = .systemYellow
        }
        ratingLabel.text = "\(rating) / 5"
    }
}
