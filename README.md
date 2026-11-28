<p align="center"><img src="docs/banner.jpg" alt="Street Brawl" width="820"></p>

# Street Brawl

A side-scrolling arcade beat-'em-up for **1 or 2 players** on the same screen, made with Godot 4.
Three heroes take back the city from Baron Krone's gang across twelve stages: back alleys,
a moving subway train, a night market, a tower elevator and a car-smashing bonus round.

**Free and open source (Apache-2.0).** Runs natively on Linux; a Windows build is included too.

## Download

Get the latest build from the **[Releases page](https://github.com/quietbytehq/street-brawl/releases/latest)**:

| Platform | File | How to run |
|---|---|---|
| Linux (any distro) | `StreetBrawl-<version>-x86_64.AppImage` | `chmod +x StreetBrawl-*.AppImage` then double-click or `./StreetBrawl-*.AppImage` |
| Ubuntu / Debian | `street-brawl_<version>_amd64.deb` | `sudo apt install ./street-brawl_*_amd64.deb` |
| Snap | `street-brawl_<version>_amd64.snap` | Snap Store: `sudo snap install street-brawl --edge` (or install the file with `--dangerous`) |
| Windows 10/11 | `StreetBrawl-<version>-windows-x86_64.zip` | Unzip and run `StreetBrawl.exe` |

## Screenshots

| | |
|---|---|
| ![Title screen](docs/screenshots/title.jpg) | ![Character select](docs/screenshots/select.jpg) |
| ![Stage 1: Lowside Alley](docs/screenshots/alley.jpg) | ![Two players on the subway train](docs/screenshots/train-coop.jpg) |
| ![Night market](docs/screenshots/night-market.jpg) | ![Tower elevator](docs/screenshots/elevator.jpg) |
| ![Bonus round: smash the car](docs/screenshots/bonus-car.jpg) | ![Final boss](docs/screenshots/final-boss.jpg) |

## Features

- **Three heroes**: Travis (all-rounder), Iron Magnus (power) and Cherry (speed), each with their own voice and moves
- **Nine villains and bosses**, introduced one or two per stage, ending with Baron Krone
- **Twelve stages** plus a timed car-smashing bonus round, a fight inside a moving train and a single-screen elevator fight
- **Punch, kick, jump, grab and throw**, plus a punch+kick special that clears both sides
- **Weapons**: pipes, bats, batons, chains, knives, katanas, axes and more, including ones you knock out of enemies' hands
- **Breakable street furniture** that drops food, cash and weapons
- **Same-screen co-op** with two gamepads or a shared keyboard
- Difficulty settings, high scores, comic hit words, hit-stop impacts and an original soundtrack

## Controls

| | Gamepad | Keyboard (1 player) | Player 1 / Player 2 keys (2 players) |
|---|---|---|---|
| Move | Stick or D-pad | Arrows or WASD | WASD / Arrows |
| Punch | X | J or Z | F / `,` |
| Kick | B or Y | L or C | H / `/` |
| Jump | A | K, X or Space | G / `.` |
| Special | Punch + Kick together | J + L | F + H / `,` + `/` |
| Pause | Start or Select | Esc or P | Esc |

- Punch three times for a combo; the third hit knocks down. Two quick kicks also knock down.
- Punch or kick in the air for a flying kick.
- Walk into an enemy to grab them: punch or kick to knee, direction + punch (or jump) to throw.
- Stand on a weapon and press Punch to pick it up. Food is eaten automatically.
- F11 toggles fullscreen. Gamepad 1 drives player 1, gamepad 2 drives player 2.

## Build from source

1. Install [Godot 4.7.2](https://godotengine.org/download) (standard build) and its export templates.
2. Clone this repo and run it: `godot --path .` (or `./play.sh`).
3. Export: `godot --headless --path . --export-release "Linux" build/linux/street-brawl.x86_64`,
   then `tools/make_appimage.sh <version>` (needs `appimagetool`) or `tools/make_deb.sh <version>`.

Every push to `main` and every `v*` tag is built by GitHub Actions (`.github/workflows/build.yml`),
which produces the AppImage, .deb, snap and Windows zip and attaches them to the release.

The sprite tools in `tools/` work on raw source sheets that are not part of this repository.

## License

Code and assets: [Apache License 2.0](LICENSE). See [NOTICE](NOTICE) for bundled fonts and the engine.

Made by [Quiet Byte](https://github.com/quietbytehq).
