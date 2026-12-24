# AGENT.md — Bid to Brawl

## Project Identity

**Bid to Brawl** (`package:bid_to_brawl`) is a short, crisp 2D 3v3 turn-based monster battler built with **Flutter + Flame**, modeled closely on classic pre-2020 _Monster Legends_ with one signature required mechanic: a **live Bidding / Auction House** for drafting monsters, buying Runes/Potions, and winning 3 required **Sanctum Keys** to unlock the Final Boss.

## 7 Distinct Core Functionalities (Do NOT drop any)

1. **Live Bidding & Auction Engine** (`lib/auction/` — Draft Auction + Intermission Sanctum Auction + AI bidder personalities + anti-softlock reserve rules)
2. **Tactical 3v3 Turn-Based Combat Engine** (`lib/battle/` — Speed queue, 5 elements, stamina/cooldown/`CHARGE`, 4 statuses + Stun Immunity, Boss traits, tactical AI)
3. **Local 2-Player Hot-Seat Multiplayer** (P1 vs P2 Monster Auction Draft + leftover-Gold Bonus Relic Lot + shared-screen 3v3 PvP)
4. **Arcade Ladder, Economy & Key-Gate Progression** (4 stages, Gold payouts/bonuses, 3 required Sanctum Keys gating Boss stage, Bounty Skirmish if a key is lost, team-wide Runes)
5. **Bestiarium (Codex) & Auction Ledger** (live idling monster sprites, bios, relative stat bars, matchup strips, move kits, Boss silhouette unlock, persisted auction summary stats)
6. **Flame 2D Visuals, Animations & FX** (layered arenas, 6 universal tween animations, `1x`/`2x` speed toggle, hit-stop, screen shake, particles, floating damage numbers)
7. **Audio Engine, Settings & Persistence** (BGM + AudioPool SFX with ±6% pitch jitter & ducking, Music/SFX sliders, timer toggle, `SharedPreferencesWithCache` persistence)

## Tech Stack & Strict Package Rules

- Flutter **3.50.x** / Dart **3.14.x**, Landscape-only (`1280x720` virtual layout, `immersiveSticky`).
- Use package:material_ui/material_ui.dart (never mix with package:flutter/material.dart).
- Approved dependencies ONLY (never add Riverpod, Bloc, GetX, freezed, build_runner, or HTTP packages):
  - `flame: ^1.38.2`
  - `flame_audio: ^2.12.2`
  - `flutter_animate: ^4.5.2`
  - `flutter_svg: ^2.3.0`
  - `shared_preferences: ^2.5.6` (use `SharedPreferencesWithCache`, NEVER legacy `SharedPreferences.getInstance()`)
  - `flame_lint: ^1.4.4` (dev)
  - `flutter_native_splash: ^2.4.8` (dev build tool)
- Fonts are bundled offline and registered under `flutter.fonts` in `pubspec.yaml`.
- Prefer Flame `AudioPool` for simple high-frequency SFX; keep specialized pooled `AudioPlayer`s when per-playback pitch jitter is needed.
- State management: Built-in `ChangeNotifier` / `ValueNotifier` ONLY.
- Modern Flutter API rules: Use `.withValues(alpha: x)` (NOT deprecated `.withOpacity()`). Avoid heavy `BackdropFilter` blurs to maintain 60 fps on mid-range Android devices.

## Non-Negotiable Architecture Rules

- Use original creature art, interface artwork, audio, names, and game-specific expression. Genre-level inspiration is acceptable; do not reproduce proprietary Monster Legends assets, branding, or exact screen compositions.
- Keep one source of truth for battle formations, design colors, animation timing, and game-data IDs.
- Fonts are bundled offline and registered under `flutter.fonts` in `pubspec.yaml`; do not fetch fonts at runtime.

1. **Pure Dart Core Logic:**
   - `lib/battle/` and `lib/auction/` MUST have **ZERO imports** from `flutter`, `flame`, `flame_audio`, or `dart:ui`.
   - Both engines mutate internal state and emit sealed event classes (`BattleEvent`, `AuctionEvent`).
   - Controllers use unified interfaces (`ActionController` for Human/AI battle moves; `BidderController` for Human/AI bids).
2. **Data-Driven Everything:** Never hardcode stats, moves, elements, items, or ladder stages in UI or logic files. Load strictly from `assets/data/*.json`.
3. **Graceful Procedural Fallbacks:** Before final PNG/SVG/MP3 assets are added, the app MUST run cleanly with bold outlined cel-shaded procedural monster silhouettes, painted layered arena fallbacks, custom-painted element/status icon fallbacks, and silent audio fallback if a file is missing.
4. **Global Speed Toggle:** All battle animations and AI pauses divide duration by `animSpeed` (`1.0` or `2.0`).
5. **No Soft-Locks:** Every auction reserve check and boss-key retry path must strictly follow the math below.

## Exact Game Rules (Source of Truth)

### Elements (5 single-element types)

- `fire` beats `nature` (`1.5x`), resisted by `water` (`0.5x`)
- `nature` beats `water` (`1.5x`), resisted by `fire` (`0.5x`)
- `water` beats `fire` (`1.5x`), resisted by `nature` (`0.5x`)
- `light` and `dark` mutually deal `1.5x` to each other, neutral (`1.0x`) vs triangle
- Same element = `1.0x`

### Combat Rules

- Stats: `hp`, `atk`, `spd`, `stam` (always `100`). No `def` stat.
- Damage: `max(1, round(atk * move.powerMult * elemMult * buffMult * rand(0.95..1.05)))`.
- Statuses (4 + immunity flag):
  - `stun` (1t): skip turn, remove `stun`, apply `stunImmune` (1t). Boss (`dreadmonarch`) has `permanentStunImmune: true`.
  - `burn` (2t): `10%` of `maxHp` damage at turn start (ignores element).
  - `shield` (3t or until broken): absorbs damage first, capped at `50%` of `maxHp`.
  - `empower` (2t): `+25%` outgoing damage (`buffMult = 1.25`).
- Turn Queue: Round-based descending sort by `spd` (random tie-break). Preview next 6 living actors. Remove KO'd units immediately.
- Actions: 1 of 4 moves (`stamina >= cost && cooldown == 0`) OR `CHARGE` (free, `+50` stamina, capped at `100`).

### Auction & Economy Rules

- **Starting Gold:** `1000G` (both Single-Player and each Local PvP player).
- **Monster Draft Auction (2 bidders max: Human vs AI Rival OR P1 vs P2):**
  - 6 playable monsters (`pyroclaw`, `tideguard`, `briarhide`, `luxwing`, `vexshade`, `cinderdart`).
  - Each bidder needs **exact 3 monsters**. Opening bid `100G`. Increments: `+25`, `+50`, `+100`, or `PASS`.
  - Reserve anti-softlock: `maxAllowedBid = gold - (slotsRemaining - 1) * 50`. Never allow a bid exceeding `maxAllowedBid`.
  - If `remainingMonsters == bidder.slotsRemaining`, auto-assign to that bidder at `min(50, bidder.gold)` so both teams ALWAYS have 3 monsters.
  - Optional shot clock: `10s` per bidder turn (auto-pass on expiry; toggleable in Settings as `auctionTimerEnabled`).
  - Single-Player tie-in: the 3 monsters bought by the AI Rival become the **Stage 3 Rival Squad**.
  - Local PvP bonus: after 6 monsters are sold, auction **1 random Rune** between P1 and P2 using remaining Gold.
- **Ladder Gold Payouts:** Stage 1 `+300G`, Stage 2 `+350G`, Stage 3 `+400G`, Bounty Skirmish `+200G`. Performance bonus: `+50G` if all 3 monsters survive.
- **Intermission Sanctum Auction (Human vs AI `The Broker`, 3 lots per intermission):**
  - Lot 1: Required **Sanctum Key** (`ember_key` after S1, `tide_key` after S2, `dawn_key` after S3). Starting bid: `120G` / `160G` / `200G`. AI max caps: `210G` / `270G` / `340G`.
  - Lot 2: Optional team-wide **Rune** (`strength_rune`, `speed_rune`, `life_rune`, `aegis_rune`).
  - Lot 3: Optional **Consumable** (`heal_tonic` or `war_banner`).
  - If player loses a Key bid, mark Key missed and enable **Bounty Skirmish** on Ladder Map (`+200G` + immediate re-auction of the missed Key). Stage 4 Boss unlocks once all 3 Keys are owned.
- **In-Game Auction Guide (`?` button):** Circular `?` button in `AuctionScreen` header (and optional badge on `LadderScreen` Boss Gate) opens `auction_guide_dialog.dart` displaying rules for bidding, reserve math, Stage 3 Rival tie-in, PvP bonus lot, Sanctum Keys, and Bounty Skirmish. Opening the dialog MUST pause `GavelTimer` and resume on close.

## Monster Legends Visual & HUD Conventions

- Palette: Frame `#1B2236`, Ink `#0E1320`, Gold Rim `#D8C79B`, Active Gold `#FFD54F`/`#F57F17`, Primary Blue `#29B6F6`/`#0277BD`, Danger `#EF5350`/`#B71C1C`.
- Element card colors: Fire `#E65100`, Water `#0277BD`, Nature `#2E7D32`, Light `#F9A825`, Dark `#4A148C`.
- Fonts: `Lilita One` (display, headers, skill names, floating numbers) + `Nunito` (body, stats, bios, auction log).
- Battle HUD:
  - Top-left: `1x/2x` speed toggle + `MANUAL/AUTO` (or `P1/P2` badge in PvP).
  - Top-center: Horizontal turn-queue strip of 6 square portraits (active enlarged + gold rim).
  - Top-right: Settings gear + red `X` exit/forfeit confirmation button.
  - Center: Staggered 3v3 diagonal teams (left faces right, right flipped `scale.x = -1`), **under-foot** HP/Shield + Stamina bars + status icons.
  - Bottom: Metallic active-skill nameplate plaque while animating, then **1 horizontal row of 4 element-colored beveled skill cards** + tall sky-blue **`CHARGE (+50)`** button on the far right.

## Folder Map

lib/main.dart, lib/app.dart
lib/core/ (constants.dart, theme.dart, settings_store.dart, audio_service.dart, run_state.dart)
lib/data/models/ (element_type.dart, status_type.dart, move_def.dart, monster_def.dart, item_def.dart, stage_def.dart)
lib/data/repositories/game_data.dart
lib/battle/ (battle_unit.dart, battle_event.dart, damage_calc.dart, action_controller.dart, ai_controller.dart, battle_engine.dart)
lib/auction/ (auction_models.dart, auction_event.dart, auction_controller.dart, ai_bidder.dart, auction_engine.dart)
lib/game/ (bid_to_brawl_game.dart, bid_to_brawl_game_playback.dart, battle_formation.dart, monster_motion_profile.dart, components/: arena_background.dart, monster_actor.dart, combat_attack_effect.dart, monster_actor_rendering.dart, damage_popup.dart, vfx_burst.dart)
lib/ui/widgets/ (glossy_button.dart, element_badge.dart, skill_card.dart, gavel_timer.dart, outlined_text.dart)
lib/ui/overlays/ (battle_hud_overlay.dart, unit_bars_overlay.dart, pause_settings_overlay.dart, result_overlay.dart)
lib/ui/screens/ (loading_screen.dart, title_screen.dart, auction_screen.dart, ladder_screen.dart, battle_screen.dart, codex_screen.dart)
assets/data/ (elements.json, moves.json, monsters.json, items.json, ladder.json)
assets/images/ (monsters/, backgrounds/, loading/, icons/)
assets/audio/ (music/, sfx/)
assets/fonts/ (LilitaOne-Regular.ttf, Nunito-\*.ttf)
test/ (battle_engine_test.dart, auction_engine_test.dart, battle_formation_test.dart, combat_audio_profile_test.dart, game_data_test.dart, monster_motion_profile_test.dart, run_state_test.dart, widget_test.dart, test_data.dart)

## Free-Agent Execution & Verification Rules

- **Minimal edits only:** Touch ONLY files explicitly requested in the current prompt. Keep files modular and under ~300–350 lines where possible.
- **No placeholders left broken:** Never leave `TODO` crashes, unused imports, or broken references.
- **Verify every task:** Run `dart analyze` and fix all errors/warnings introduced. When touching `lib/battle/` or `lib/auction/`, run `flutter test`.
- Summarize strictly: (1) files changed, (2) verify output, (3) any manual step left for the user.


## 18. Combat presentation and audio regression rules (December 2026)

- Keep Flame actor anchors in `worldContainer`-local coordinates. Convert them to screen coordinates exactly once when publishing HUD projections; never mix `absolutePosition` with a second manual viewport transform.
- Attack targets must be expressed in the same local coordinate space as the attacker. Use foot anchors for grounded lunges so a creature does not jump toward a target's floating center.
- Keep monster formations centered at the 1280×720 reference size, then expand the virtual battlefield horizontally on wider landscape screens. Preserve uniform sprite scaling; do not stretch creature artwork to fill a wide aspect ratio.
- Position floating HP, shield, stamina, and status indicators from the projected head anchor, not from the feet anchor. Keep their layout above the creature silhouette and within safe screen bounds.
- Reuse Flutter/Flame easing and animation primitives before adding another animation package. Keep idle motion subtle and attack beats readable; animation must never mutate battle rules.
- For `audioplayers`, `resume()` is for a paused player, not a reliable way to start playback after `stop()`. A pooled SFX player must explicitly `play(AssetSource(...))` for each trigger. Keep independent music/SFX volume and use semantic SFX IDs.
- Do not mark an interactive button `silent` unless the action itself is guaranteed to emit a meaningful semantic sound (for example, bid placed/pass). Skill cards need explicit click feedback because they are not `GlossyButton` instances.
- Keep auction bid/pass controls compact (roughly 42 px face height) so the action dock does not crowd the auction content.
- Use a dark, explicit backing for the battle turn-order strip; avoid default/light material surfaces behind monster portraits.
- Any presentation refactor must be checked at 16:9 and a wider phone landscape aspect ratio, including HUD anchor alignment during movement and after a resize.


## 19. Grounded arena staging, compact combat HUD and ledger readability

- Monster PNGs use a transparent 512×512 canvas. Do not align the canvas bottom to the ground: align the last opaque alpha row for each monster. The known vertical alpha bounds are encoded in `MonsterActor`; update them only when the source art changes.
- Keep the Flame world and the arena background on the same cover/contain transform. For wide landscape screens, map formation points through the background's cover scale and vertical crop before converting them into world-local coordinates. Do not scale only X and leave Y in the old 16:9 coordinate space.
- Each supplied arena has a slightly different painted floor/horizon. Keep its ground-plane correction centralized in `BattleFormation`, not scattered through screens or actor constructors.
- Derive health/status overlay placement from the visible sprite head anchor (alpha bounds), not from the transparent sprite canvas or a guessed 195px height. Keep the HP/shield/stamina/status stack compact and readable.
- Preserve a large battlefield. The bottom action dock should normally stay around 70–84 logical pixels, with skill cards and CHARGE controls around 60–66px; do not let the action panel consume a fifth of the screen on landscape phones.
- On narrow Bestiarium layouts, show the Auction Log and Vault Reference as separate full-height selectable panels instead of stacking both into half-height cards. On wide layouts, keep them side by side. Use generous row spacing, readable text, and independent scrolling.
- Static PNGs cannot produce true frame animation. Use restrained procedural breathing, weight shift, anticipation, lunge arc, impact hold, and recoil as an interim presentation layer. When real animation sheets are supplied, use Flame sprite animations rather than adding more hand-authored motion offsets.
- Verify the formation transform for 16:9 and 20:9, plus all three supplied arenas (`dawn_meadow`, `dusk_canyon`, `storm_sanctum`). Run `dart analyze` and `flutter test` before merging.

## Battle presentation polish — attack, impact, defeat and audio cadence

- Keep the battlefield dominant. The bottom skill dock should target roughly 54–62 logical pixels on landscape phones; cards and CHARGE must remain readable but must not cover monster bodies. Avoid adding a second permanent control row.
- A single-target physical attack should have a readable wind-up, a decisive forward lunge toward (but not through) the target, a short impact hold, a target hit reaction, and a clean return to the exact home anchor. Trigger the attack whoosh at the start of the strike and the impact sound at contact.
- Area attacks should use one shared cast/whoosh cue and one restrained impact cue, not one loud hit sound per target. Target damage popups and hit reactions can still appear per target.
- Defeat must be a distinct beat after damage: show the hit/KO reaction, collapse or fall, then fade out. Do not let the ordinary hurt animation overwrite the KO animation when a hit is lethal.
- Auction countdown warnings are visual pacing beats, not repeated gavel strikes. Reserve the gavel for the final SOLD confirmation; auto-assignment and unsold outcomes should not replay it.
- Current creature PNGs are single static poses. Procedural transforms can improve timing and weight, but they are not a substitute for real idle/attack/hit/defeat sprite frames. When original licensed frame sheets are available, load them as Flame SpriteAnimation states and keep the procedural motion as a fallback.
- Verify attack timing, damage/KO event ordering, sound count for single-target and AoE moves, auction sound count, and HUD sizing at 16:9 and 20:9. Run dart analyze, flutter test, and the Android build before merging.
