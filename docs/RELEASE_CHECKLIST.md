# Android release checklist

This project currently builds Android APKs through GitHub Actions. The Gradle release build still uses the debug signing configuration, so the generated APK is suitable for development/testing and direct project review, but it is **not a production Play Store release**.

## Before distributing a public release

- [ ] Confirm the final package identity: `com.wickedwhisperer.bid_to_brawl`.
- [ ] Choose and create a private Android upload/release keystore.
- [ ] Store the keystore and passwords as GitHub Actions secrets; never commit the keystore or credentials.
- [ ] Replace the debug signing configuration in `android/app/build.gradle.kts` with a release signing configuration backed by those secrets.
- [ ] Verify the signing certificate and package identity on the generated APK/AAB.
- [ ] Increment `version` in `pubspec.yaml` for each release.
- [ ] Run the Android CI workflow and inspect the release artifacts.
- [ ] Install the arm64 APK on a physical device and verify first launch, audio, orientation, auction flow, all ladder stages, boss battle, PvP, and relaunch behavior.
- [ ] Confirm the Kenney audio attribution file remains bundled with the source distribution and retain original pack license files if recovered.

## Existing-install note

The Android application ID was changed from Flutter's template identity to `com.wickedwhisperer.bid_to_brawl`. Android treats this as a different app identity: an APK built with the new ID installs separately from an older template-ID build, and the old app's local data is not migrated automatically.

## Current persistence boundary

Settings, statistics, and auction history persist locally. An active ladder run is session-only and is not restored after the Android process is closed. Do not describe the current build as having save/resume support for an in-progress run.
