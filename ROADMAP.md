# Bid-To-Brawl — Current Roadmap

**Last updated:** 23 December 2026  
**Repository:** https://github.com/WickedWhisperer/Bid-To-Brawl  
**Purpose:** The single current implementation roadmap. This replaces the old 16-prompt build plan, which described an earlier project state and should no longer be used as the task list.

---

## 1. Product direction and scope freeze

Bid-To-Brawl is a compact, offline-first, landscape 2D monster battler built with Flutter + Flame. Its identity is the combination of a live monster/item auction, tactical 3v3 turn-based combat, and a short progression ladder. The presentation takes broad inspiration from classic Monster Legends, but all characters, artwork, sounds, names, and interface expression must remain original or properly licensed.

### The complete first-release loop

1. Start a run and draft a three-monster squad through the auction.
2. Progress through the four-stage Arcade Ladder, fighting the rival squad and earning gold.
3. Bid for the three Sanctum Keys, optional team runes, and consumables between stages.
4. Recover a missed key through the Bounty Skirmish rather than becoming soft-locked.
5. Defeat Dreadmonarch and receive a clear run result.
6. Alternatively, play Local PvP: two players draft on one device, bid on the bonus Rune lot, and battle head-to-head.
7. Browse the Bestiarium and Auction Ledger; retain the supported local statistics/settings.

### Frozen content and mechanics

Keep the existing game design; do not expand it while polishing:

- 6 playable monsters: Pyroclaw, Tideguard, Briarhide, Luxwing, Vexshade and Cinderdart.
- Dreadmonarch as the final boss.
- Three monsters per team; six combatants in a normal 3v3 battle.
- Existing five-element matchup system and current four status effects.
- Existing move, stamina, cooldown, CHARGE, turn-order and battle-resolution rules.
- Existing live auction, AI bidder, reserve/auto-assignment protection and auction timer.
- Existing four-stage ladder, three Sanctum Keys, Bounty Skirmish, runes and consumables.
- Existing two-player local hot-seat mode.
- Existing Bestiarium (monster codex + auction ledger), local persistence, settings and music.

Treat the current JSON data and pure-Dart engines as the rules source of truth. Do not redesign game rules or introduce a new economy without a demonstrated bug and an explicit decision.

### Explicitly out of scope for this release

Do **not** add:
- Online multiplayer, matchmaking, accounts, cloud saves, servers or social systems.
- Ranked seasons, leaderboards, clans, guilds, chat or live-service features.
- Gacha, breeding, monetisation, real-money purchases or a premium currency.
- Farms, habitats, city-building, energy timers or a Monster Legends-style live-service grind.
- More monsters, more team slots, extra elements/status systems, extra stages, new modes or a large content catalogue.
- 3D rendering, physics-heavy gameplay, a new game engine or unnecessary state-management packages.
- A wholesale rewrite of working systems or architecture for hypothetical future scale.

A proposed improvement is in scope only when it fixes a real defect, improves clarity/game feel in the existing loop, or completes an already specified feature.

---

## 2. Current implementation baseline

The project is no longer at the original scaffold/16-prompt stage. The repository already contains the main playable game loop and should be improved incrementally.

### Completed and merged

- [x] Pure-Dart battle and auction rules separated from Flutter/Flame presentation.
- [x] Data-driven monster, move, item, element and ladder definitions.
- [x] 3v3 battle engine, turn queue, targeting, damage, stamina, cooldowns, statuses, AI and battle results.
- [x] Live monster draft auction, AI bidding, local hot-seat bidding, reserve protection and auto-assignment.
- [x] Arcade Ladder, intermission auctions, Sanctum Key gate, Bounty Skirmish recovery, runes and consumables.
- [x] Local two-player hot-seat mode and bonus Rune auction.
- [x] Bestiarium monster information and Auction Ledger.
- [x] Local settings/run persistence and offline asset loading/fallbacks.
- [x] Main game screens, battle HUD, unit bars, auction UI, ladder UI, results and settings.
- [x] Initial Flame arena, monster actors, damage popups, particles and procedural animation.
- [x] Core architecture, regression tests and Android GitHub Actions workflow.
- [x] Auction interaction audio/playback fixes and compact auction controls (PR #2).
- [x] Sprite alpha-bound grounding, arena-aware formation transforms, HUD/status anchor improvements and Bestiarium layout fixes (PR #3).
- [x] Compact battle dock, clearer attack anticipation/lunge/impact/return, KO sequencing and auction gavel cadence (PR #4).
- [x] Front-row HUD clearance and status-application audio routing (PR #5).
- [x] Triangular 3v3 formation spacing, dynamic actor render depth, cast-hover drift fix, subtle idle/shadow breathing and winner victory hop (PR #6).

**Recent verification:** PR #6 passed the repository GitHub Actions checks, including analysis/tests and Android APK build, and was merged into `main` on 23 December 2026. PR #2–#6 are merged. This verifies CI, not final visual approval on physical devices.

### Known presentation/audio limitations to resolve

- [x] The new SFX library is now pushed under `assets/audio/sfx/`; the six music tracks are under `assets/audio/music/`. The old placeholder files were removed.
- [x] Initial event-driven mapping is implemented in the audio integration branch: UI, bidding, gavel, attack variations, normal/weak/resisted impacts, fire/water spell impacts, AoE whoosh, recharge, burn, stun, shield and KO. The Empower event intentionally has no sound rather than reusing the shield cue.
- [ ] The new files still need an in-game listening/mix review and source/licence confirmation. Do not mark Phase A complete until these checks and playback/lifecycle tests pass.
- [ ] Static monster PNGs are still single poses. Current procedural movement improves weight and timing but cannot provide expressive frame-by-frame animation.
- [ ] Formation and HUD geometry have regression coverage, but final visual checks on real 16:9 and 20:9 landscape devices are still required.
- [ ] Existing VFX/audio may still feel generic or weak in context; judge them in the actual battle sequence, not only by filename.

---

## 3. Remaining work — ordered implementation phases

Do these phases in order. Finish and verify each phase before starting unrelated polish. Avoid splitting work into tiny cosmetic PRs when several related fixes can be delivered cleanly together.

### Phase A — Integrate and finish the new combat SFX

**Status:** New files are pushed; initial semantic routing is implemented in PR preparation. Listening, licence confirmation, mix review and playback regression remain.

- [x] Inspect the pushed `assets/audio/` tree and identify file formats and naming. A mix of MP3, OGG and WAV files is present; detailed duration/sample-rate and duplicate review remains.
- [ ] Check each asset's source and licence; retain a small attribution/licence note for anything that requires it. Do not ship unclear or unlicensed recordings.
- [ ] Listen to the actual files (or generate a preview/contact sheet where supported) and select only sounds that fit the game's stylised monster-battler tone. Do not select by filename alone.
- [x] Create the initial semantic SFX map for the existing events: UI feedback, bid/pass/SOLD, attack/cast whoosh, normal/weak/resist impact, fire/water impacts, burn, stun, shield, recharge and KO. Empower is intentionally silent until a suitable cue exists; heal/hurt remain under review.
- [x] Replace the previous attack/AoE and empower/shield aliases. Do not force a dedicated sound where the chosen pack has no suitable recording.
- [x] Route the selected sounds from the existing battle/auction events; keep game rules independent of audio.
- [ ] Verify whooshes against anticipation/launch and impacts against contact in-game. AoE uses one shared impact cue rather than stacking identical loud sounds on every target.
- [ ] Use only modest pitch/volume variation for repeated impacts; preserve recognisable sound identity.
- [ ] Balance music, UI, auction and combat SFX independently. Avoid clipping, excessive overlap and sounds that obscure important cues.
- [ ] Remove stale asset references and unused files; missing optional audio must still fail gracefully.
- [ ] Test every sound trigger, event ordering, volume settings, mute/pause/background lifecycle and repeated playback.

**Exit criteria:** every existing combat/auction event has an intentional sound choice or an intentional silence; no accidental placeholder alias remains; playback is correctly timed and mixed; analysis, tests and Android build pass.

### Phase B — Finish combat feel and visual feedback

**Status:** Partially complete; build on PRs #3–#6 rather than replacing them.

- [ ] Review the new triangular formation in the running game: two rear flankers remain visible, foreground centre monster is clearly in front, both teams are mirrored correctly, and no sprites collide or hide one another.
- [ ] Verify all six monsters and the boss/minion formation on Meadow, Canyon and Sanctum arenas.
- [ ] Check feet/ground anchors, shadow positions, health/shield/stamina/status indicators and turn-order portraits while actors move and after viewport resize.
- [ ] Ensure the bottom skill dock never covers the foreground monsters; preserve the compact single-row controls.
- [ ] Review the full attack beat: anticipation, whoosh, lunge, contact, impact hold, target reaction, damage popup and return to home anchor.
- [ ] Review cast, recharge, stun, burn, shield, empower, hurt, lethal-hit/KO and victory event sequences. Ensure animations do not interrupt or overwrite one another incorrectly.
- [ ] Improve only the most valuable missing VFX: elemental impact accents, shield/status application feedback, hit flash/impact response and restrained KO feedback. Reuse Flame primitives and existing VFX architecture.
- [ ] Keep particles short and readable; avoid screen clutter and expensive effects.
- [ ] Preserve the current procedural PNG animation fallback. If proper original/licensed sprite sheets become available, add a small state-based Flame animation pipeline for the existing six monsters and boss; do not make sprite sheets a blocker for completing this release.
- [ ] Check battle pacing at 1x and 2x, including SFX timing and AI pauses.

**Exit criteria:** a complete battle is readable without HUD obstruction; each major action has clear visual feedback; event order is correct; the game remains smooth; analysis/tests/build pass.

### Phase C — Screen, layout and interaction audit

**Status:** Partially complete; targeted visual QA remains.

Audit only the existing screens: Loading, Title, Auction, Ladder, Battle, Bestiarium/Ledger, overlays and results.

- [ ] Check 16:9 and wide 20:9 landscape layouts plus a compact landscape viewport.
- [ ] Check safe areas, text clipping, button hit areas, scroll behaviour, overlays, dialogs and back/exit/forfeit flows.
- [ ] Confirm auction bid/pass controls, countdown, SOLD/auto-assign states, guide dialog pause/resume and local PvP handoff are understandable.
- [ ] Confirm the Ladder communicates current stage, squad, gold, key ownership, missing keys and Bounty Skirmish recovery.
- [ ] Confirm battle turn order, active fighter, targets, status durations, HP/shield/stamina, skill availability and results are readable.
- [ ] Confirm Bestiarium monster details and Ledger panels remain readable and independently scrollable on narrow layouts.
- [ ] Check title/menu navigation, music transitions, settings persistence, restart and returning to the menu.
- [ ] Fix only observed layout/interaction defects. Do not redesign screens that already work simply for novelty.

**Exit criteria:** no overflow/clipping or blocked controls on the supported landscape sizes; all existing navigation and overlay flows work; analysis/tests/build pass.

### Phase D — Full game-loop and rules regression

**Status:** Core systems exist; perform an end-to-end audit and fix only discovered defects.

- [ ] Play a complete single-player run from fresh start: draft, all ladder stages, intermission auctions, missed-key recovery, boss unlock and final result.
- [ ] Verify the AI draft squad is correctly reused as the Stage 3 rival squad.
- [ ] Verify gold accounting, bid increments, bidder turn changes, AI caps, reserve math, auto-assignment and no-softlock guarantees.
- [ ] Verify key ownership/missed-key tracking, Bounty Skirmish reward and re-auction, and that the boss gate opens only with all required keys.
- [ ] Verify runes/consumables apply once and to the intended team; confirm healing/revival and persistent HP behaviour across stages.
- [ ] Play a complete Local PvP run: P1/P2 draft, bonus Rune lot, battle handoff, result, rematch and return to menu.
- [ ] Verify battle edge cases: simultaneous/near-simultaneous KOs, stun immunity, burn KO, shield absorption, cooldowns, stamina recharge, target validity, boss immunity and victory/defeat detection.
- [ ] Verify saved settings/statistics survive app restart and a new run resets only run-scoped state.
- [ ] Expand regression tests for any bug found. Keep deterministic tests for random/AI behaviour by injecting seeded randomness where appropriate.
- [ ] Check event logs/results explain the outcome sufficiently; do not add a new tutorial or analytics system unless playtesting exposes a real comprehension problem.

**Exit criteria:** a fresh user can complete both existing modes without a soft-lock, incorrect reward, broken save or battle-rule defect; all regression tests pass.

### Phase E — Simplification, cleanup and release

**Status:** Final phase after A–D.

- [ ] Remove obsolete SFX/image files, unused imports, dead code and stale asset-manifest entries.
- [ ] Keep modules focused and straightforward. Avoid speculative abstractions, duplicated state, unnecessary dependencies and broad rewrites.
- [ ] Confirm pure-Dart battle and auction rules have no Flutter/Flame/UI imports.
- [ ] Confirm JSON/data references, asset paths, fonts and audio manifest entries are valid.
- [ ] Confirm missing optional assets still have safe fallbacks and the game remains fully offline.
- [ ] Run `dart format`, `dart analyze`, all `flutter test` tests and the Android release build from a clean checkout.
- [ ] Install and smoke-test the resulting APK on a real Android device, including app pause/resume and audio lifecycle.
- [ ] Update README/setup notes and this roadmap so they describe the shipped game, not the old prompt-by-prompt implementation plan.

**Exit criteria:** clean CI, clean Android build, no known release-blocking gameplay/presentation/audio defects, and a complete offline game that can be built from a fresh checkout.

---

## 4. Architecture and implementation rules

- **Flutter:** menus, screens, auction controls, Bestiarium, settings, results and HUD overlays.
- **Flame:** arena, monster actors, battle animation, particles, camera/scene feedback and battlefield staging.
- **Pure Dart:** battle rules, auction rules, AI decisions, damage, status handling, economy and progression state transitions.
- **Data-driven content:** keep monster/move/item/stage definitions in the existing JSON data files.
- **Local persistence:** retain the current offline persistence approach. Do not introduce a backend for this release.
- **Simple state flow:** use the repository's existing controllers/ChangeNotifier/ValueNotifier patterns. Do not add Riverpod, Bloc, GetX or another state-management framework.
- **No duplicate sources of truth:** formation geometry, audio IDs/manifest, game rules, element colours and timing values should each have one clear owner.
- **Animation is presentation only:** never mutate battle rules from Flame animation callbacks.
- **Audio is event-driven:** semantic game events select SFX; the domain layer must not depend on audio packages.
- **Asset licences:** every external sound/image/font must have a known redistribution licence and required attribution recorded.
- **Test every meaningful change:** at minimum run the analyzer and relevant tests; run the full test suite and Android build before merging a phase.

---

## 5. Definition of done

Bid-To-Brawl is ready when:

1. The existing offline Ladder and Local PvP modes both complete reliably.
2. Auction decisions, team composition and the 3v3 battle are understandable and function correctly.
3. The battle presentation clearly shows all six combatants and communicates attacks, statuses, damage, knockouts and victory.
4. Audio is coherent, correctly timed, properly licensed and balanced.
5. Existing screens work across the supported landscape aspect ratios.
6. Local progress/settings behave correctly and the app works without network access.
7. Tests, analysis and Android release build pass from a clean checkout.

**Do not expand the feature list after this point. Finish, test and polish the game that is already in the repository.**
