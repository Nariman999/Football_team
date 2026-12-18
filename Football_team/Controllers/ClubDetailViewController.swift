//
//  ClubDetailViewController.swift
//  Football_team
//
//  Screen 2: one club. League place, next match, last matches and a link to the squad.
//

import UIKit

final class ClubDetailViewController: UIViewController {

    // MARK: - Types

    private enum Section: Int, CaseIterable {
        case header
        case standing
        case nextMatch
        case lastMatches
        case players

        var title: String? {
            switch self {
            case .header: return nil
            case .standing: return "League position"
            case .nextMatch: return "Next match"
            case .lastMatches: return "Last matches"
            case .players: return "Squad"
            }
        }
    }

    private enum CellID {
        static let info = "InfoCell"
        static let link = "LinkCell"
    }

    // MARK: - Outlets

    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var stateView: StateView!

    // MARK: - Properties

    /// Set by the clubs screen before the push.
    var item: ClubItem?
    /// Called after the user saves a new rating.
    var onRatingChanged: (() -> Void)?

    private let service = FootballService.shared
    private let ratingStore = RatingStore()
    private var details: ClubDetails?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = item?.team.displayName
        navigationItem.largeTitleDisplayMode = .never
        stateView.onRetry = { [weak self] in
            self?.loadDetails()
        }
        loadDetails()
    }

    // MARK: - Data

    private func loadDetails() {
        guard let item else { return }
        stateView.apply(.loading)
        service.fetchDetails(for: item.club) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let details):
                self.details = details
                self.stateView.apply(.loaded)
                self.tableView.reloadData()
            case .failure(let error):
                self.stateView.apply(.failed(error.localizedDescription))
            }
        }
    }

    // MARK: - Navigation

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard let item else { return }
        switch segue.identifier {
        case "showRating":
            guard let ratingViewController = segue.destination as? RatingViewController else { return }
            ratingViewController.delegate = self
            ratingViewController.configure(clubName: item.team.displayName,
                                           rating: ratingStore.rating(for: item.club),
                                           isFavorite: ratingStore.isFavorite(item.club))
        case "showPlayers":
            guard let playersViewController = segue.destination as? PlayersViewController else { return }
            playersViewController.teamName = item.team.displayName
            playersViewController.fullTeamName = item.team.name
            playersViewController.squad = item.team.squad ?? []
        default:
            break
        }
    }

    // MARK: - Cells

    private func infoCell(for indexPath: IndexPath, title: String, detail: String?) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: CellID.info, for: indexPath)
        var content = UIListContentConfiguration.subtitleCell()
        content.text = title
        content.secondaryText = detail
        content.secondaryTextProperties.color = .secondaryLabel
        cell.contentConfiguration = content
        return cell
    }

    private func matchCell(for indexPath: IndexPath, match: Match, teamId: Int) -> UITableViewCell {
        let cell = tableView.dequeue(MatchCell.self, for: indexPath)
        cell.configure(with: match, teamId: teamId)
        return cell
    }
}

// MARK: - UITableViewDataSource

extension ClubDetailViewController: UITableViewDataSource {

    func numberOfSections(in tableView: UITableView) -> Int {
        details == nil ? 0 : Section.allCases.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        Section(rawValue: section)?.title
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        guard Section(rawValue: section) == .lastMatches else { return 1 }
        return max(details?.lastMatches.count ?? 0, 1)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let item, let details, let section = Section(rawValue: indexPath.section) else {
            return UITableViewCell()
        }

        switch section {
        case .header:
            let cell = tableView.dequeue(ClubHeaderCell.self, for: indexPath)
            cell.configure(with: item,
                           rating: ratingStore.rating(for: item.club),
                           isFavorite: ratingStore.isFavorite(item.club))
            return cell

        case .standing:
            guard let standing = details.standing else {
                return infoCell(for: indexPath, title: "No league table data", detail: nil)
            }
            return infoCell(for: indexPath, title: standing.titleText, detail: standing.detailText)

        case .nextMatch:
            guard let match = details.nextMatch else {
                return infoCell(for: indexPath, title: "No scheduled match", detail: nil)
            }
            return matchCell(for: indexPath, match: match, teamId: item.club.id)

        case .lastMatches:
            guard indexPath.row < details.lastMatches.count else {
                return infoCell(for: indexPath, title: "No finished matches", detail: nil)
            }
            return matchCell(for: indexPath, match: details.lastMatches[indexPath.row], teamId: item.club.id)

        case .players:
            let cell = tableView.dequeueReusableCell(withIdentifier: CellID.link, for: indexPath)
            var content = UIListContentConfiguration.cell()
            content.text = "Players (\(item.team.squad?.count ?? 0))"
            cell.contentConfiguration = content
            return cell
        }
    }
}

// MARK: - UITableViewDelegate

extension ClubDetailViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}

// MARK: - RatingViewControllerDelegate

extension ClubDetailViewController: RatingViewControllerDelegate {

    func ratingViewController(_ controller: RatingViewController, didSaveRating rating: Int, isFavorite: Bool) {
        guard let item else { return }
        ratingStore.setRating(rating, for: item.club)
        ratingStore.setFavorite(isFavorite, for: item.club)
        tableView.reloadSections(IndexSet(integer: Section.header.rawValue), with: .automatic)
        onRatingChanged?()
    }
}
