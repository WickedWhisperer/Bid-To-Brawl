# Integrated refactor notes

## Included changes

- Corrected bundled font registration under `flutter.fonts` and removed the unused `google_fonts` dependency.
- Added a shared, framework-independent `GamePalette` and aligned the app theme with the royal-indigo / gold combat palette.
- Removed unused duplicate constants and made `core/constants.dart` framework-independent.
- Added `BattleFormation` as the single source for battle slot positions and depth scaling; the boss formation keeps Dreadmonarch and its minions on the enemy side.
- Fixed interrupted monster animations by resetting the actor to its home position and clearing transient pose values before a new animation.
- Fixed the attack impact callback being cleared during animation startup.
- Updated monster visual anchors for hover, squash/stretch and rotation; publish anchors during movement and on the final settled frame.
- Animated HP and stamina bars and separated shield into its own resource bar.
- Re-enabled the existing bid-place and bid-pass audio assets.
- Removed duplicate Strength Rune application and made rune bonuses use the item definitions rather than repeated numeric literals.
- Added load-time validation for duplicate game-data IDs and broken monster/stage references.
- Added regression tests for rune stacking, boss formation, and invalid game data.
- Enabled the existing Android checks for pull requests.

## Verification

The asset manifest, bundled font paths, JSON datasets, and internal package imports were checked against the supplied full project archive. This environment does not include Flutter or Dart, so `dart format`, `dart analyze`, `flutter test`, and Android builds have not been executed locally. The pull-request workflow runs analysis, tests, and an Android build in GitHub Actions.
