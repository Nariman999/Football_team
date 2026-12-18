//
//  PlayersViewController.swift
//  Football_team
//
//  Screen 4: the squad of a club, grouped by position.
//

import UIKit

final class PlayersViewController: UIViewController {

    // MARK: - Outlets

    @IBOutlet private weak var filterControl: UISegmentedControl!
    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var stateView: StateView!

    // MARK: - Properties

    /// Set by the club screen before the push.
    var teamName = ""
    var fullTeamName = ""
    var squad: [SquadPlayer] = []

    private let statsStore = PlayerStatsStore.shared
    private typealias PositionSection = (position: Position, players: [SquadPlayer])
    private var sections: [PositionSection] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = teamName
        navigationItem.largeTitleDisplayMode = .never
        rebuildSections()
    }

    // MARK: - Actions

    @IBAction private func filterChanged(_ sender: UISegmentedControl) {
        rebuildSections()
    }

    // MARK: - Data

    /// Segment 0 shows every position; segments 1...4 show one position each.
    private func rebuildSections() {
        let selectedPosition = Position(rawValue: filterControl.selectedSegmentIndex - 1)
        let positions = selectedPosition.map { [$0] } ?? Position.allCases

        sections = positions.compactMap { position -> PositionSection? in
            let players = squad
                .filter { $0.positionGroup == position }
                .sorted { $0.name < $1.name }
            return players.isEmpty ? nil : (position, players)
        }

        stateView.apply(sections.isEmpty ? .empty("No players found") : .loaded)
        tableView.reloadData()
    }

    // MARK: - Navigation

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard segue.identifier == "showPlayerDetail",
              let detailViewController = segue.destination as? PlayerDetailViewController,
              let cell = sender as? UITableViewCell,
              let indexPath = tableView.indexPath(for: cell) else {
            return
        }
        detailViewController.player = sections[indexPath.section].players[indexPath.row]
        detailViewController.teamName = teamName
        detailViewController.fullTeamName = fullTeamName
    }
}

// MARK: - UITableViewDataSource

extension PlayersViewController: UITableViewDataSource {

    func numberOfSections(in tableView: UITableView) -> Int {
        sections.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        sections[section].position.title
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].players.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeue(PlayerCell.self, for: indexPath)
        let player = sections[indexPath.section].players[indexPath.row]
        cell.configure(with: player, stats: statsStore.stats(forPlayerNamed: player.name))
        return cell
    }
}

// MARK: - UITableViewDelegate

extension PlayersViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}
