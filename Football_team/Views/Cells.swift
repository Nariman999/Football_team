//
//  Cells.swift
//  Football_team
//
//  Table view cells of all screens. Their layout is in Main.storyboard.
//

import UIKit

// MARK: - UITableView+Reusable

/// A cell type whose reuse identifier is the same as its class name.
protocol ReusableCell: UITableViewCell {}

extension ReusableCell {
    static var reuseIdentifier: String {
        String(describing: self)
    }
}

extension UITableView {
    func dequeue<Cell: ReusableCell>(_ type: Cell.Type, for indexPath: IndexPath) -> Cell {
        // The identifier is set in Main.storyboard, so this cast cannot fail.
        dequeueReusableCell(withIdentifier: Cell.reuseIdentifier, for: indexPath) as! Cell
    }
}

// MARK: - ClubCell

final class ClubCell: UITableViewCell, ReusableCell {

    @IBOutlet private weak var crestImageView: UIImageView!
    @IBOutlet private weak var nameLabel: UILabel!
    @IBOutlet private weak var leagueLabel: UILabel!
    @IBOutlet private weak var ratingLabel: UILabel!

    override func prepareForReuse() {
        super.prepareForReuse()
        crestImageView.cancelRemoteImage()
    }

    func configure(with item: ClubItem, rating: Int, isFavorite: Bool) {
        nameLabel.text = isFavorite ? "\(item.team.displayName) ❤️" : item.team.displayName
        leagueLabel.text = "\(item.club.league.displayName) · \(item.club.league.country)"
        ratingLabel.text = rating.starsText
        crestImageView.setRemoteImage(item.team.crestURL, placeholder: UIImage(systemName: "shield"))
    }
}

// MARK: - ClubHeaderCell

// First cell of the club screen: crest, name, league and rating.
// The "Rate" button opens the rating screen with a segue from Main.storyboard.
final class ClubHeaderCell: UITableViewCell, ReusableCell {

    @IBOutlet private weak var crestImageView: UIImageView!
    @IBOutlet private weak var nameLabel: UILabel!
    @IBOutlet private weak var infoLabel: UILabel!
    @IBOutlet private weak var ratingLabel: UILabel!

    override func prepareForReuse() {
        super.prepareForReuse()
        crestImageView.cancelRemoteImage()
    }

    func configure(with item: ClubItem, rating: Int, isFavorite: Bool) {
        nameLabel.text = item.team.name
        crestImageView.setRemoteImage(item.team.crestURL, placeholder: UIImage(systemName: "shield"))

        var lines = ["\(item.club.league.displayName) · \(item.club.league.country)"]
        if let venue = item.team.venue {
            lines.append("Stadium: \(venue)")
        }
        if let founded = item.team.founded {
            lines.append("Founded: \(founded)")
        }
        infoLabel.text = lines.joined(separator: "\n")

        ratingLabel.text = isFavorite ? "\(rating.starsText)  ❤️" : rating.starsText
    }
}

// MARK: - MatchCell

final class MatchCell: UITableViewCell, ReusableCell {

    @IBOutlet private weak var resultLabel: UILabel!
    @IBOutlet private weak var teamsLabel: UILabel!
    @IBOutlet private weak var infoLabel: UILabel!
    @IBOutlet private weak var scoreLabel: UILabel!

    func configure(with match: Match, teamId: Int) {
        teamsLabel.text = match.teamsText
        scoreLabel.text = match.scoreText

        let dateText = match.date.map { DateFormatter.matchDate.string(from: $0) } ?? ""
        infoLabel.text = "\(match.competition.name) · \(dateText)"

        if let result = match.result(for: teamId) {
            resultLabel.isHidden = false
            resultLabel.text = result.shortTitle
            resultLabel.backgroundColor = result.color
        } else {
            resultLabel.isHidden = true
        }
    }
}

private extension MatchResult {
    var color: UIColor {
        switch self {
        case .win: return .systemGreen
        case .draw: return .systemGray
        case .loss: return .systemRed
        }
    }
}

// MARK: - PlayerCell

final class PlayerCell: UITableViewCell, ReusableCell {

    @IBOutlet private weak var nameLabel: UILabel!
    @IBOutlet private weak var detailsLabel: UILabel!
    @IBOutlet private weak var overallLabel: UILabel!

    func configure(with player: SquadPlayer, stats: PlayerStats?) {
        nameLabel.text = player.name

        var details: [String] = []
        if let position = player.position {
            details.append(position)
        }
        if let age = player.age {
            details.append("age \(age)")
        }
        if let nationality = player.nationality {
            details.append(nationality)
        }
        detailsLabel.text = details.joined(separator: " · ")

        overallLabel.text = stats.map { "\($0.overall)" } ?? "–"
    }
}
