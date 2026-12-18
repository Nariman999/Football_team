//
//  PlayerDetailViewController.swift
//  Football_team
//
//  Screen 5: one player. Ratings (local JSON), age, photo and transfers (TheSportsDB).
//

import UIKit

final class PlayerDetailViewController: UIViewController {

    // MARK: - Outlets

    @IBOutlet private weak var photoImageView: UIImageView!
    @IBOutlet private weak var nameLabel: UILabel!
    @IBOutlet private weak var positionLabel: UILabel!
    @IBOutlet private weak var infoLabel: UILabel!
    @IBOutlet private weak var overallLabel: UILabel!
    @IBOutlet private var statRows: [StatRowView]!
    @IBOutlet private weak var statsMissingLabel: UILabel!
    @IBOutlet private weak var transfersIndicator: UIActivityIndicatorView!
    @IBOutlet private weak var transfersLabel: UILabel!

    // MARK: - Properties

    /// Set by the squad screen before the push.
    var player: SquadPlayer?
    /// Short name for the screen ("Barça").
    var teamName = ""
    /// Full name used to check the player's club on TheSportsDB ("FC Barcelona").
    var fullTeamName = ""

    private let service = FootballService.shared
    private let statsStore = PlayerStatsStore.shared
    private var infoLines: [String] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.largeTitleDisplayMode = .never
        photoImageView.image = UIImage(systemName: "person.crop.circle")
        showBasicInfo()
        showStats()
        loadProfile()
    }

    // MARK: - Basic info

    private func showBasicInfo() {
        guard let player else { return }
        title = player.name
        nameLabel.text = player.name
        positionLabel.text = [player.position, teamName]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")

        infoLines = []
        if let age = player.age {
            infoLines.append("Age: \(age)")
        }
        if let nationality = player.nationality {
            infoLines.append("Nationality: \(nationality)")
        }
        infoLabel.text = infoLines.joined(separator: "\n")
    }

    // MARK: - Ratings

    private func showStats() {
        guard let player, let stats = statsStore.stats(forPlayerNamed: player.name) else {
            overallLabel.text = "Overall rating: –"
            statRows.forEach { $0.isHidden = true }
            statsMissingLabel.isHidden = false
            return
        }
        overallLabel.text = "Overall rating: \(stats.overall)"
        statsMissingLabel.isHidden = true

        // Rows are ordered by their tag (1...6) in Main.storyboard.
        let rows = statRows.sorted { $0.tag < $1.tag }
        let items = stats.items
        for (index, row) in rows.enumerated() {
            guard index < items.count else {
                row.isHidden = true
                continue
            }
            row.isHidden = false
            row.configure(title: items[index].title, value: items[index].value)
        }
    }

    // MARK: - Photo and transfers

    private func loadProfile() {
        guard let player else { return }
        transfersIndicator.startAnimating()
        transfersLabel.text = "Loading…"

        service.fetchProfile(for: player, teamName: fullTeamName) { [weak self] result in
            guard let self else { return }
            self.transfersIndicator.stopAnimating()
            switch result {
            case .success(let profile):
                self.show(profile)
            case .failure(let error):
                self.transfersLabel.text = error.localizedDescription
            }
        }
    }

    private func show(_ profile: PlayerProfile) {
        if let photoURL = profile.player?.photoURL {
            photoImageView.setRemoteImage(photoURL, placeholder: UIImage(systemName: "person.crop.circle"))
        }

        var lines = infoLines
        if let height = profile.player?.height, !height.isEmpty {
            lines.append("Height: \(height)")
        }
        if let signing = profile.player?.signing, !signing.isEmpty {
            lines.append("Transfer fee: \(signing)")
        }
        infoLabel.text = lines.joined(separator: "\n")

        if profile.formerTeams.isEmpty {
            transfersLabel.text = "No information about former clubs"
        } else {
            let history = profile.formerTeams
                .sorted { ($0.joined ?? "") < ($1.joined ?? "") }
                .map { $0.lineText }
            transfersLabel.text = (history + ["Now · \(teamName)"]).joined(separator: "\n")
        }
    }
}
