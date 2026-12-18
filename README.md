# Football Clubs

An iOS app (Swift + UIKit) to browse 20 top European football clubs: league position, next and last matches, the squad, and each player's ratings and transfer history.

**Team:** Bakitbekov Nariman, Nussipkozha Temirlan

## APIs

| API | What the app takes from it | Documentation |
|---|---|---|
| football-data.org (v4, free plan) | Clubs, crests, squads, league tables, matches | [football-data.org/documentation](https://www.football-data.org/documentation/quickstart) |
| TheSportsDB (v1, free test key) | Player photos, height, transfer fee, former clubs | [thesportsdb.com/documentation](https://www.thesportsdb.com/documentation) |

Player ratings (pace, shooting, passing, dribbling, defending, physical; diving, handling, kicking, reflexes, speed, positioning for goalkeepers) are not available in any free API. They are our own estimates, stored in `Football_team/Resources/players_stats.json`.

## How to run

1. Open `Football_team.xcodeproj` in Xcode 16 or later. Xcode downloads Kingfisher through Swift Package Manager.
2. Get a free API key at [football-data.org/client/register](https://www.football-data.org/client/register).
3. Copy `Secrets.example.xcconfig` to `Secrets.xcconfig` and put the key in `FOOTBALL_DATA_API_KEY`.
4. Choose an iPhone simulator and press Run.

The API keys are not in the code or in git: `Secrets.xcconfig` is listed in `.gitignore`. `Config.xcconfig` includes it, Xcode copies the values into `Info.plist`, and `APIConfig` (in `Endpoint.swift`) reads them.

## Screens

1. **Clubs** — the 20 clubs with crest, league and a 1–5 star rating.
2. **Club** — crest, stadium, founding year, league position, next match, last 5 matches, link to the squad.
3. **Rate** (modal) — the user gives 1–5 stars and marks the club as a favourite. The result goes back to the club screen through a delegate, and from there to the list through a closure.
4. **Players** — the squad grouped by position, with a position filter.
5. **Player** — photo, age, nationality, overall rating, six ratings with bars, transfer history.

Every screen that loads data shows a loading state and an error state with a Retry button.

## Screenshots

| Clubs | Club | Rate (modal) |
|---|---|---|
| <img src="Screenshots/clubs.jpg" width="220"> | <img src="Screenshots/club.jpg" width="220"> | <img src="Screenshots/rate.jpg" width="220"> |

| Players | Player | Goalkeeper |
|---|---|---|
| <img src="Screenshots/players.jpg" width="220"> | <img src="Screenshots/player.jpg" width="220"> | <img src="Screenshots/goalkeeper.jpg" width="220"> |

| Loading | Error | Launch screen |
|---|---|---|
| <img src="Screenshots/loading.jpg" width="220"> | <img src="Screenshots/error.jpg" width="220"> | <img src="Screenshots/launch.jpg" width="220"> |

## Swift packages

| Package | Why we chose it |
|---|---|
| [Kingfisher](https://github.com/onevcat/Kingfisher) | Downloads and caches crests and player photos, and cancels a download when a cell is reused, so a fast scroll never shows the wrong image. It is used in one place only (`Extensions.swift`), so the rest of the app does not depend on it. |

`Package.resolved` is committed, so everyone builds with the same version.

## How it works

- **Architecture:** MVC. View controllers never build URLs: they ask `FootballService`, which uses `APIClient`, the only type that talks to the network.
- **Networking:** `URLSession` + `Codable`, with `CodingKeys` where the API names differ (`playedGames` → `played`, `strPlayer` → `name`). Results are delivered on the main thread.
- **Rate limits:** the free plans allow about 10 requests per minute (football-data.org). `RateLimiter` delays a request when the limit is reached, and `APIClient` caches answers for 10 minutes.
- **Players with the same name:** a TheSportsDB result is accepted only when its date of birth or club matches; otherwise the app searches again by full name, and shows nothing rather than another player's photo.
- **Layout:** built in `Main.storyboard` with Auto Layout and `UIStackView`; there are no constraints in code. Portrait only.

## Project structure

```
Football_team/
  Controllers/   One view controller per screen (5 files)
  Models/        FootballDataModels (Team, Match, Standing, SquadPlayer),
                 SportsDBModels (player photo and transfers),
                 AppModels (League, Club catalog, Position, PlayerStats)
  Networking/    APIClient (URLSession + Codable, cache, RateLimiter, APIError),
                 Endpoint (all requests, API keys), FootballService
  Storage/       RatingStore (UserDefaults), PlayerStatsStore (local JSON)
  Views/         Cells (all table cells), CustomViews (StateView, StatRowView)
  Extensions/    Kingfisher wrapper, star rating text, date formatters
  Resources/     players_stats.json
  Base.lproj/    Main.storyboard, LaunchScreen.storyboard
```

## Topics by partner

Both partners can explain every part of the app.

| Bakitbekov Nariman — interface | Nussipkozha Temirlan — data |
|---|---|
| Storyboard, Auto Layout, UIStackView | Networking: URLSession, Endpoint, APIClient, FootballService |
| Custom cells and cell reuse | Codable models, CodingKeys |
| Navigation: push, modal, data passed forward and back | Enums, structs vs classes, computed properties |
| Custom delegate (`RatingViewControllerDelegate`) and closure | RateLimiter and caching |
| Loading and error states (`StateView`) | Storage: UserDefaults and `players_stats.json` |
| Swift Package Manager (Kingfisher), app icon, launch screen | API keys kept out of git (`Secrets.xcconfig`) |

## Known limitations

- Player ratings are approximate estimates, not official data.
- About 20 young academy players have no TheSportsDB profile, so their screen shows no photo or transfers.
- The free API plans are slow and rate-limited.
