//
//  ClubsViewController.swift
//  Football_team
//
//  Screen 1: the list of 20 clubs, loaded from football-data.org.
//

import UIKit

final class ClubsViewController: UIViewController {

    // MARK: - Outlets

    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var stateView: StateView!

    // MARK: - Properties

    private let service = FootballService.shared
    private let ratingStore = RatingStore()
    private var items: [ClubItem] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        stateView.onRetry = { [weak self] in
            self?.loadClubs()
        }
        loadClubs()
    }

    // MARK: - Data

    private func loadClubs() {
        stateView.apply(.loading)
        service.fetchClubs { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let items):
                self.items = items
                self.stateView.apply(items.isEmpty ? .empty("No clubs found") : .loaded)
                self.tableView.reloadData()
            case .failure(let error):
                self.stateView.apply(.failed(error.localizedDescription))
            }
        }
    }

    // MARK: - Navigation

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard segue.identifier == "showClubDetail",
              let detailViewController = segue.destination as? ClubDetailViewController,
              let cell = sender as? UITableViewCell,
              let indexPath = tableView.indexPath(for: cell) else {
            return
        }
        // Data forward: the selected club.
        detailViewController.item = items[indexPath.row]
        // Data back: the club screen calls this closure after the user rates the club.
        detailViewController.onRatingChanged = { [weak self] in
            self?.tableView.reloadRows(at: [indexPath], with: .none)
        }
    }
}

// MARK: - UITableViewDataSource

extension ClubsViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeue(ClubCell.self, for: indexPath)
        let item = items[indexPath.row]
        cell.configure(with: item,
                       rating: ratingStore.rating(for: item.club),
                       isFavorite: ratingStore.isFavorite(item.club))
        return cell
    }
}

// MARK: - UITableViewDelegate

extension ClubsViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}
