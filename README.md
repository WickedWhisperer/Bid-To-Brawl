# Bid-To-Brawl

An offline-first, landscape 2D monster auction and turn-based battler built with **Flutter**, **Dart**, and **Flame**.

## Gameplay

- Draft a three-monster team from six playable monsters through live auctions.
- Battle through a four-stage Arcade Ladder, earn three Sanctum Keys, and face Dreadmonarch.
- Use five elemental matchups, tactical moves, status effects, special attacks, runes, and consumables.
- Play local two-player hot-seat PvP on one device.
- Browse the Bestiarium and Auction Ledger.

The game runs locally without accounts, servers, or online matchmaking. Dreadmonarch is the final boss, not a playable monster. Settings, statistics, and auction history are saved on-device; an active ladder run is kept in memory and is lost when the app process closes.

## Combat rules

- Every move adds 25% charge; a full meter unlocks the monster's special attack.
- Stamina recovers by 8 at the start of each turn, and **Rest** restores 30.
- A monster knocked out in an earlier stage returns with 25% HP.

## Development

**Requirements:** Flutter stable with Dart SDK 3.14.2 or later.

```bash
flutter pub get
dart analyze
flutter test
flutter build apk --release --split-per-abi
```

## Android releases

Push a version tag such as `v1.0.0` to run the release workflow. It builds separate **arm64-v8a** and **armeabi-v7a** APKs and attaches them to the [GitHub Releases](https://github.com/WickedWhisperer/Bid-To-Brawl/releases) page.

**Signing:** Release APKs currently use the Android debug signing configuration. They are suitable for development and project testing, not Play Store distribution. Configure a private release keystore and CI secrets before publishing to an app store. See [the release checklist](docs/RELEASE_CHECKLIST.md).

## Credits

Audio credits are documented in [assets/audio/ATTRIBUTION.md](assets/audio/ATTRIBUTION.md). Bundled fonts and dependencies retain their respective upstream licenses.
