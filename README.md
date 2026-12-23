# Bid-To-Brawl

An offline-first **2D monster auction and turn-based battler** built with **Flutter** and **Flame**. Draft a three-monster squad, compete in auctions, and battle through a four-stage Arcade Ladder—or challenge another player in local hot-seat PvP.

Bid-To-Brawl is a compact mobile game project: no accounts, servers, online matchmaking, energy timers, or city-building systems.

## Gameplay

- **Monster auction and drafting:** Compete against The Broker or another local player to draft a team of three from six playable monsters.
- **3v3 turn-based combat:** Five elements, stamina, move cooldowns, Charge, and the Stun, Burn, Shield, and Empower status effects.
- **Rare special attacks:** Each monster has a unique special move. Availability is rolled per turn at 3% for ordinary monsters and 12% for Dreadmonarch; a special can only be used on the turn it appears.
- **Arcade Ladder:** Four stages, including the final Dreadmonarch boss encounter.
- **Sanctum Keys and Bounty Skirmish:** Win three keys through intermission auctions; recover a missed key through a bounty battle and retry auction.
- **Runes and consumables:** Prepare the team between stages.
- **Local hot-seat PvP:** Two players draft on one device and take turns controlling their teams in the same battle.
- **Bestiarium and Auction Ledger:** Review monster information, move kits, boss details, and recent auction activity.
- **Local persistence:** Settings, statistics, and auction history are saved on the device; the active ladder run remains in memory and is not restored after the app process is closed.

**Dreadmonarch is a non-playable final boss.** Defeating him does not add him to the playable roster.

## Screenshots and release builds

See the [GitHub Releases](https://github.com/WickedWhisperer/Bid-To-Brawl/releases) page for downloadable Android builds.

For most modern Android phones, download the **arm64-v8a APK**. The **armeabi-v7a APK** is for older 32-bit devices. Install the downloaded APK, allow installation from that source if Android asks, and launch the game in landscape orientation.

Pushing a version tag in the format `vX.Y.Z` triggers the GitHub Actions release workflow. The workflow runs analysis and tests, builds split Android APKs, and attaches the release APKs to the GitHub Release.

**Signing status:** the current Android release build still uses the debug signing configuration. It is suitable for development and project testing, not a production Play Store release. Configure a private release keystore and CI secrets before public distribution. See [the Android release checklist](docs/RELEASE_CHECKLIST.md).

## Technology and architecture

- **Flutter / Dart:** Application UI, screens, overlays, settings, and pure-Dart game rules.
- **Flame:** Arena rendering, whole-sprite monster motion, turn highlights, hit reactions, particles, and damage popups.
- **Combat and auction engines:** Kept separate from Flutter and Flame so core rules can be tested independently.
- **Local data:** Bundled JSON definitions for monsters, moves, elements, items, and stages.
- **Persistence:** Shared Preferences for settings, statistics, and auction history; active run state is session-only.
- **Audio:** Flame Audio for music, sound effects, and reusable combat audio playback.

### Project structure

```text
lib/
├── auction/     # Auction rules, AI bidder, and auction events
├── battle/      # Combat rules, damage calculation, AI, and battle events
├── core/        # Theme, constants, settings, persistence, and audio
├── data/        # Data models and JSON-backed game data
├── game/        # Flame game, formations, monster actors, and effects
└── ui/          # Screens, battle HUD, overlays, and reusable widgets
assets/
├── audio/       # Music and sound effects
├── data/        # Monster, move, element, item, and stage JSON
├── fonts/       # Bundled Lilita One and Nunito font files
└── images/      # Monster sprites, arenas, icons, and loading artwork
test/            # Combat, auction, formation, data, and motion tests
```

## Development

Requirements:
- Flutter SDK on the stable channel
- Android toolchain for Android builds

From the repository root:

```bash
flutter pub get
dart analyze
flutter test
flutter build apk --release --split-per-abi
```

The CI workflow runs `dart analyze` and `flutter test` before building Android APKs.

## Attributions and licenses

- **Lilita One** and **Nunito** font families are distributed under the [SIL Open Font License 1.1](https://openfontlicense.org/). Font files are bundled in `assets/fonts/`; see the [Lilita One](https://fonts.google.com/specimen/Lilita+One) and [Nunito](https://fonts.google.com/specimen/Nunito) font pages.
- **Flutter** is distributed under the [BSD 3-Clause license](https://github.com/flutter/flutter/blob/master/LICENSE); **Flame** and the other Dart/Flutter dependencies retain their respective upstream licenses. See `pubspec.yaml` and each package's license.
- Monster sprites, arena artwork, UI artwork, and game content are project assets created or assembled for Bid-To-Brawl.
- **Audio:** Sound effects in `assets/audio/` are sourced from [Kenney](https://kenney.nl/). Kenney's asset packs are distributed under [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/); attribution is not required, but credit is included in [`assets/audio/ATTRIBUTION.md`](assets/audio/ATTRIBUTION.md). Keep any original pack-level license files with the source downloads.

## Project status

Bid-To-Brawl is an academic Mobile Computing project. The core gameplay scope is intentionally frozen; current work focuses on correctness, combat presentation, device testing, documentation, and release quality.
