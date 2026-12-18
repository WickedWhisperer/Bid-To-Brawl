# ROADMAP.md — Bid to Brawl

Complete feature specification and 16 atomic prompts optimized for **free coding agents** (small context limits, low timeout tolerance, zero wasted tokens).

---

## Feature Specification Reference

### A. Screens (Only 6 Core Screens + 4 Overlays)

1. **Loading Screen:** Classic _Monster Legends_ key-art backdrop (fallback painted ruins), bold outlined **Bid to Brawl** logo, golden progress bar tied to real init steps (JSON → SettingsStore → Flame Images → Audio → Fonts), rotating 1-line combat/auction tips.
2. **Title Screen:** Live animated Flame arena background (monsters breathing idly), bold logo, 4 glossy beveled buttons: `PLAY LADDER`, `LOCAL PVP`, `BESTIARIUM`, `SETTINGS`.
3. **Auction Screen (Dual Purpose — ML Shop/Vault Aesthetic):**
   - **Header:** Gold purses (`YOU` / `P1` left vs `RIVAL` / `P2` / `THE BROKER` right), remaining monster slots (3 pips each) or owned Sanctum Key badges (3 key slots), lot counter (`LOT 2 OF 6`), mute/pause icons.
   - **Center Stage:** Pedestal with live idling monster sprite (or glowing Rune/Key/Potion badge), rarity/role pill, stat strip / effect text, current high bid plaque + circular brass `GavelTimer` (10s ring), dramatic `"GOING ONCE!"` → `"GOING TWICE!"` → `"SOLD!"` overlay banner.
   - **Bottom Bid Bar:** Current bidder indicator, beveled buttons `+25G`, `+50G`, `+100G`, and red `PASS` (disabled cleanly whenever bid exceeds `maxAllowedBid` reserve rule), plus compact 1-line scrolling auction log (`"You bid 150G"`, `"Rival passed"`).
   - **Modes:** (a) Monster Draft Auction (6 lots), (b) Local PvP Bonus Rune Lot (1 lot with leftover Gold), (c) Intermission Sanctum Auction (3 lots: Key + Rune + Consumable).
4. **Ladder Map Screen:** Horizontal 4-node floating stone island path (Stage 1: Meadow Ruins, Stage 2: Twin Spires, Stage 3: Rival Squad / Amber Dusk, Stage 4: Dreadmonarch Sanctum / Storm Peak). Shows current squad portraits, active team Runes strip, Gold purse, **3 Sanctum Key lock slots** above Stage 4, `FIGHT STAGE` button, and yellow `BOUNTY SKIRMISH (+200G)` button if any Key from a cleared stage is still missing.
5. **Battle Screen:** Full `GameWidget` behind interactive Flutter overlays mirroring classic _Monster Legends_ (top-left `1x/2x` + `AUTO/MANUAL` or `P1/P2`, top-center 6-slot turn queue, top-right Settings + red `X`, under-foot HP/Shield/Stamina + status icons, active move plaque, bottom horizontal row of 4 element-colored `SkillCard`s + tall sky-blue `CHARGE (+50)` button).
6. **Bestiarium (Codex) Screen:** Two tabs—`MONSTERS` (left list of 7 units with `dreadmonarch` locked silhouette until encountered; right panel with live idling preview, bio, 4 stat bars, matchup strip, 4 moves) and `LEDGER` (recent Auction summaries, highest bid paid, keys collected, Ladder wins, PvP matches played).

### B. Roster & Items Summary

- **6 Playable Monsters:**
  - `pyroclaw` (Fire · Striker) — 300 HP / 120 ATK / 98 SPD
  - `tideguard` (Water · Tank/Support) — 420 HP / 82 ATK / 74 SPD
  - `briarhide` (Nature · Bruiser) — 360 HP / 102 ATK / 88 SPD
  - `luxwing` (Light · Controller) — 270 HP / 92 ATK / 115 SPD
  - `vexshade` (Dark · Debuffer/AoE) — 280 HP / 108 ATK / 104 SPD
  - `cinderdart` (Fire · Glass Cannon) — 245 HP / 132 ATK / 108 SPD
- **1 Final Boss:** `dreadmonarch` (Dark · Boss) — 760 HP / 118 ATK / 82 SPD, `permanentStunImmune: true`, accompanied in Stage 4 by 2 scaled-down tinted minion clones (`scale: 0.72`, `180 HP`, zero extra sprites needed).
- **9 Auction Items (`assets/data/items.json`):**
  - 3 Required Sanctum Keys: `ember_key` (120G start), `tide_key` (160G start), `dawn_key` (200G start).
  - 4 Team-Wide Runes: `strength_rune` (+18% ATK), `speed_rune` (+15 SPD), `life_rune` (+22% Max HP), `aegis_rune` (start battle with 20% Max HP Shield).
  - 2 Consumables (applied immediately): `heal_tonic` (restore/revive team to +50% Max HP), `war_banner` (full heal + permanent +10% ATK for run).

### C. Asset Checklist (Zero Blockers — Fallbacks Built First)

- **Sprites (`assets/images/monsters/`):** 7 PNGs (`512x512` transparent, thick `#151B28` outline, 2-tone cel shading, facing right, feet at `y = 480`). Right team flips horizontally.
- **Backgrounds (`assets/images/backgrounds/`):** `dawn_meadow.png`, `dusk_canyon.png`, `storm_sanctum.png` (`1280x720`). _Fallback: 1 arena + tinted overlays._
- **Loading Key Art (`assets/images/loading/`):** `key_art.png` (`1280x720`).
- **Icons (`assets/images/icons/`):** 5 element SVGs (`fire`, `water`, `nature`, `light`, `dark`), 4 status SVGs (`stun`, `burn`, `shield`, `empower`), plus `gavel.svg`, `key.svg`, `coin.svg`.
- **Fonts (`assets/fonts/`):** `LilitaOne-Regular.ttf`, `Nunito-SemiBold.ttf`, `Nunito-Bold.ttf`, `Nunito-ExtraBold.ttf` (OFL licensed).
- **Audio (`assets/audio/`):** 3 loops (`menu.mp3`, `battle.mp3`, `boss.mp3`), 2 stingers (`victory.mp3`, `defeat.mp3`), ~15 tiny SFX (`ui_hover`, `ui_click`, `ui_locked`, `bid_place`, `bid_pass`, `gavel_slam`, `turn_ping`, `hit_normal`, `hit_weak`, `hit_resist`, `aoe_whoosh`, `recharge`, `status_stun`, `status_burn`, `status_shield`, `monster_ko`).

---

## Build Phases & 16 Atomic Agent Prompts

> **Rule:** Commit to Git after EVERY green prompt (`git commit -am "p01: ..."`). Start a **fresh chat every 1–2 prompts** and attach `@AGENT.md` (plus only the files being modified).

### Phase 0 — Foundation

#### Prompt 01 — Project Scaffold, Dependencies, Theme & SettingsStore

```text
Read @AGENT.md. Set up the project foundation ONLY (no game logic or screens yet):
1. Create the empty folder layout under lib/ and assets/ matching AGENT.md.
2. Update pubspec.yaml with ONLY the approved packages from AGENT.md (flame, flame_audio, google_fonts, flutter_animate, flutter_svg, shared_preferences, flutter_native_splash, flame_lint dev) and register assets/data/, assets/images/*, assets/audio/*, assets/fonts/ (mark missing dirs gracefully or create .gitkeep files). Configure flutter_native_splash color "#121826".
3. Update lib/main.dart to lock landscape orientation and immersiveSticky, initialize WidgetsFlutterBinding, and mount BidToBrawlApp.
4. Create lib/core/constants.dart (1280x720 virtual size, palette hexes, element color map, economy/timing constants), lib/core/theme.dart (Lilita One + Nunito via google_fonts_lite with graceful fallback), and lib/core/settings_store.dart using SharedPreferencesWithCache (musicVol=0.5, sfxVol=0.85, auctionTimerEnabled=true, bossUnlocked=false, ladderWins=0, pvpPlayed=0, highestBidPaid=0, recentAuctionLogs List<String> max 10).
5. Create minimal lib/app.dart showing a dark navy placeholder screen with themed title "Bid to Brawl".
Run dart analyze and confirm zero errors/warnings.
```

---

### Phase 1 — Data Layer

#### Prompt 02 — Immutable Data Models & Core JSON Datasets

```text
Read @AGENT.md. Create immutable Dart models in lib/data/models/:
- element_type.dart (enum ElementType: fire, water, nature, light, dark + colors/labels)
- status_type.dart (enum StatusType: stun, burn, shield, empower + enum TargetType: singleEnemy, allEnemies, self, singleAlly, allAllies)
- move_def.dart (id, name, element, targetType, powerMult, staminaCost, cooldown, statusType?, statusChance, statusDuration, description)
- monster_def.dart (id, name, element, role, flavorTitle, bio, hp, atk, spd, stam, moveIds, isBoss, permanentStunImmune, spritePath, isPlayable)
- item_def.dart (enum ItemKind: sanctumKey, rune, consumable; id, name, kind, description, startBid, aiMaxCap, statTag, value, iconPath)
- stage_def.dart (index, name, backgroundId, enemyMonsterIds, enemyHpScale, enemyAtkScale, enemyTintHex?, goldReward, bonusGold, intermissionKeyId?, isBossStage)
All with clean fromJson factories.

Create complete, balanced JSON files in assets/data/:
- elements.json (5-element multiplier matrix per AGENT.md)
- moves.json (28 moves: 4 per monster matching slot rhythm: Basic 0CD/10-15 stam, Tactical/AoE, Signature control/utility, Heavy finisher)
- monsters.json (pyroclaw, tideguard, briarhide, luxwing, vexshade, cinderdart, dreadmonarch with exact stats/identities from ROADMAP.md)
- items.json (ember_key, tide_key, dawn_key, strength_rune, speed_rune, life_rune, aegis_rune, heal_tonic, war_banner)
- ladder.json (4 stages: Stage 1=2 weak enemies dawn_meadow +300G ember_key; Stage 2=3 mixed dusk_canyon +350G tide_key; Stage 3=rival squad placeholder dusk_canyon +400G dawn_key; Stage 4=dreadmonarch + 2 scaled minion clones storm_sanctum).
Run dart analyze and verify valid JSON syntax.
```

#### Prompt 03 — GameData Repository & Shared RunState

```text
Read @AGENT.md. Create:
1. lib/data/repositories/game_data.dart — loads all 5 JSON files from assets/data/ via rootBundle asynchronously, parses into typed lookup maps/lists (elementChart, movesById, monstersById, playableMonsters, itemsById, stages), and exposes helper methods (getMovesForMonster, getElementMultiplier, getStage).
2. lib/core/run_state.dart — ChangeNotifier holding current game session state: mode (ladder or localPvp), p1Gold, p2Gold, p1TeamIds, p2TeamIds, rivalDraftedIds (monsters AI bought in Draft for Stage 3), ownedKeyIds, missedKeyIds, activeRunes, stageIndex, clearedStages, monsterCurrentHp map (persisted across Ladder fights), permAtkBonus, lastAuctionLog, and helper methods (applyRune, applyConsumable, resetForNewRun, unlockBossIfReady).
Do NOT create UI screens yet. Run dart analyze and verify zero errors.
```

---

### Phase 2 — Pure Dart Engines & Tests

#### Prompt 04 — Pure Dart Battle Models, Damage Calc & Sealed Events

```text
Read @AGENT.md. Build the data half of lib/battle/ with ZERO Flutter/Flame/dart:ui imports:
1. lib/battle/battle_unit.dart — mutable runtime fighter (instanceId, monsterDef, team 0/1, slotIndex, maxHp, hp, atk, spd, stamina=100, shield=0, shieldTurns=0, burnTurns=0, stunTurns=0, stunImmuneTurns=0, permanentStunImmune, empowerTurns=0, cooldowns Map<String,int>, isBoss, scale=1.0, tintHex?, isAlive getter).
2. lib/battle/damage_calc.dart — pure helper implementing AGENT.md damage formula: max(1, round(atk * powerMult * elemMult * buffMult * rand(0.95..1.05))), shield cap (50% maxHp), shield absorption calculator returning (absorbed, hpDamage).
3. lib/battle/battle_event.dart — sealed class BattleEvent covering RoundStarted, TurnStarted, BurnTicked, UnitStunned, MoveUsed, DamageDealt(isWeak, isResist, absorbed, hpDamage), HealApplied, StatusApplied, UnitRecharged, UnitKO, BattleEnded(winnerTeam, turnsTaken, totalPlayerDamage, survivingP1Count).
Also define BattleAction(int? skillIndex, bool isRecharge, List<String> targetIds) and abstract class ActionController.
Run dart analyze and verify zero Flutter imports in lib/battle/.
```

#### Prompt 05 — Pure Dart Battle Engine, Tactical AI & Unit Tests

```text
Read @AGENT.md. Finish lib/battle/ with ZERO Flutter/Flame imports:
1. lib/battle/ai_controller.dart — implements ActionController using priority scoring: KO finisher bonus, elemental 1.5x weakness bonus, 0.5x resist penalty, never stun already-stunned or stunImmune/permanentStunImmune units, prefer shield/heal when ally below 50% HP, prefer empower at high HP, recharge if no affordable skill, ±10% jitter (accept injectable Random for deterministic tests).
2. lib/battle/battle_engine.dart — manages round-based Speed queue (descending spd, random tie-break), previewNextTurns(6), startBattle(), currentUnit, getValidTargets(skillIndex), isSkillUsable(skillIndex), submitAction(BattleAction) returning List<BattleEvent>, turn-start Burn tick (10% maxHp ignoring element), Stun skip -> grant stunImmune (1t), cooldown ticking, Recharge (+50 capped at 100), win/loss detection, and team-wide Rune application helper on init.
3. test/battle_engine_test.dart — write thorough unit tests covering: 5-element multipliers, damage floor=1, stun -> 1t immunity, Boss permanentStunImmune, Burn tick & KO, Shield cap & absorption, Recharge +50 cap, cooldown ticking, round queue order & KO removal, and victory/defeat detection.
Run flutter test test/battle_engine_test.dart and dart analyze until 100% green.
```

#### Prompt 06 — Pure Dart Auction Engine, AI Bidder & Unit Tests

```text
Read @AGENT.md. Create lib/auction/ with ZERO Flutter/Flame imports:
1. lib/auction/auction_models.dart — enum AuctionMode (monsterDraft, pvpBonusLot, intermission), AuctionLot (id, monsterDef?, itemDef?, startingBid, aiMaxCap, isRequiredKey), BidderState (id, name, gold, isHuman, slotsNeeded, wonLotIds), AuctionBidResult (lot, winnerId, winningBid, wasAutoAssigned), AuctionLogEntry.
2. lib/auction/auction_event.dart — sealed class AuctionEvent covering LotOpened, BidPlaced, BidderPassed, GoingWarning(step 1 or 2), LotSold, LotAutoAssigned, AuctionFinished.
3. lib/auction/ai_bidder.dart — personality-based AI bidder (aggressive, bargain, broker) calculating max valuation per monster (stat-weighted + jitter) or honoring item.aiMaxCap, never exceeding reserve rule maxAllowedBid, respecting pass threshold.
4. lib/auction/auction_engine.dart — manages 2-bidder ascending auction state machine: startAuction(), currentLot, currentHighBid, currentHighBidderId, activeBidderId, maxAllowedBid(bidderId), canBid(bidderId, amount), placeBid(bidderId, amount), pass(bidderId), handleTimeout(), auto-assign safety rule when remainingMonsters == slotsRemaining so both teams ALWAYS end with 3 monsters, and record summary stats.
5. test/auction_engine_test.dart — test reserve anti-softlock math, auto-assign 3-monster guarantee, pass -> sold flow, AI cap respected, Boss key missed detection, and Local PvP leftover-Gold bonus lot.
Run flutter test and dart analyze until 100% green.
```

---

### Phase 3 — Core Audio, Loading & Flame Visual Layer

#### Prompt 07 — AudioService & Classic ML Loading Screen

```text
Read @AGENT.md. Build:
1. lib/core/audio_service.dart — wraps flame_audio (FlameAudio.bgm looping menu/battle/boss tracks, AudioPool caching for short SFX, ±6% playback-rate randomizer on hit/UI SFX, musicVol/sfxVol synced with SettingsStore, duckMusic() dipping -4dB for 0.25s on KO/gavel/victory, safe try/catch silent fallback whenever audio files are missing).
2. lib/ui/screens/loading_screen.dart — classic Monster Legends style: full-bleed backdrop (assets/images/loading/key_art.png OR painted sunlit floating-island fallback), bold outlined "BID TO BRAWL" logo at top-center, glossy golden progress bar animated across real sequential startup steps (SettingsStore -> GameData JSON -> Flame image pre-cache -> AudioService init -> fonts), and rotating 1-line tips (mentioning Recharge, Stun Immunity, and Sanctum Key bidding). Smooth 250ms fade callback when ready.
Run dart analyze.
```

#### Prompt 08 — Reusable Monster Legends Glossy Widgets

```text
Read @AGENT.md. Build crisp, reusable UI widgets in lib/ui/widgets/ (using .withValues(alpha:), zero heavy blurs):
1. outlined_text.dart — stacked stroke + fill Lilita One text helper for crisp ML-style headings and numbers.
2. glossy_button.dart — beveled rounded button with #0E1320 ink border, vertical gradient, top glossy sheen, hard drop shadow, 0.96x press squash, 1.04x hover bump, disabled desaturated state.
3. element_badge.dart — circular SVG element/status/item icon (flutter_svg loading assets/images/icons/.svg) with crisp CustomPainter geometric fallback icons so it always looks finished.
4. skill_card.dart — horizontal ML-style battle skill card colored by move element, metallic white/gold rim, top glossy arc, centered element glyph, bold outlined Lilita One move name, top-right stamina cost chip, target dots icon (1 dot single, 3 dots AoE, plus ally), compact effect tag (e.g., "BURN 2T"), dark scrim showing "CD: N" or red low-stamina badge when unusable, selected gold glow ring.
5. gavel_timer.dart — circular brass countdown ring turning amber -> red under 3s with gavel icon center and smooth pulse.
Run dart analyze.
```

#### Prompt 09 — Flame Arena Background, MonsterActor (6 Animations) & FX

```text
Read @AGENT.md. Build the Flame components in lib/game/components/:
1. arena_background.dart — loads dawn_meadow / dusk_canyon / storm_sanctum PNGs if present, otherwise paints a crisp layered storybook arena (sky gradient, distant pillars/clouds, mossy/stone floating platform, foreground rock silhouettes) + slow ambient drifting particles matched to biome.
2. monster_actor.dart — PositionComponent anchored at bottomCenter; loads monster sprite PNG facing right (flips scale.x = -1 for right team) OR draws a bold outlined cel-shaded procedural monster silhouette distinct per MonsterDef (unique horn/wing/body shape + element colors + expressive eyes + soft ground shadow). Implements all 6 universal code-driven animations obeying animSpeed (1.0/2.0): breathing idle squash-and-stretch with random phase offset, attack lunge with anticipation + 60ms hit-stop, cast/recharge float + ground aura ring, white hit-flash + horizontal shake, stunned sway + orbiting gold stars, KO pop-tilt-fade.
3. damage_popup.dart — arcing bold outlined Lilita One floating popups (white normal, larger gold "WEAK!", grey "RESIST", green heal, orange burn, yellow "STUNNED!").
4. vfx_burst.dart — lightweight ParticleSystemComponent bursts colored to match element (embers, water drops, leaves, sparks, void motes, gold shield rings).
Run dart analyze.
```

#### Prompt 10 — BidToBrawlGame Flame Orchestrator

```text
Read @AGENT.md. Create lib/game/bid_to_brawl_game.dart extending FlameGame (with TapCallbacks or tap handling):
- Manages ArenaBackground, staggered 3v3 diagonal MonsterActor formations on 1280x720 virtual coordinates (scaled cleanly to any landscape aspect ratio), camera micro-shake on WEAK!/heavy hits, and a sequential async queue that animates List<BattleEvent> from BattleEngine while obeying animSpeed (1.0 or 2.0).
- Exposes screen-space foot anchors (ValueNotifier>) so Flutter's UnitBarsOverlay renders crisp HP/Stamina/status bars right under each living monster's feet without overlapping tall sprites.
- Exposes targeting highlight API (highlightValidTargets, clearHighlights) with bouncing target chevron indicators and onUnitTapped(String instanceId) callback.
- Also supports an idleBackdropMode=true constructor flag to reuse the live animated arena behind TitleScreen with zero extra code.
- Fires SFX callbacks to AudioService and active-skill banner callbacks to BattleHudOverlay.
Run dart analyze.
```

---

### Phase 4 — All Core Screens & Full Game Loop

#### Prompt 11 — Battle Screen, ML-Style HUD Overlay, Unit Bars & Pause Menu

```text
Read @AGENT.md. Build:
1. lib/ui/overlays/unit_bars_overlay.dart — positioned directly under each monster's projected foot anchor: numeric HP bar (green ally / crimson enemy + cyan Shield overlay), thinner blue Stamina bar underneath, tiny ElementBadge at left edge, compact status icons row (with corner turn digits + cracked-shield IMMUNE badge), and floating effectiveness preview tag ("WEAK 1.5x" / "RESIST 0.5x") while a skill is selected.
2. lib/ui/overlays/battle_hud_overlay.dart — faithful classic Monster Legends layout:
   - Top-left: blue beveled "1x/2x" speed toggle + "MANUAL/AUTO" toggle (in Local PvP show "P1"/"P2" badge instead).
   - Top-center: horizontal turn queue of next 6 living unit square portraits (active enlarged + gold rim; blue/red team bottom edge).
   - Top-right: circular Settings gear + red circular "X" exit/forfeit confirmation.
   - Bottom: metallic active-skill nameplate banner above the row while animating, brief PvP handoff tint banner ("PLAYER 1'S TURN" / "PLAYER 2'S TURN"), then 1 horizontal row of 4 SkillCards + tall sky-blue "CHARGE (+50)" button on the far right (keep cards >=72 logical px tall for phone thumbs).
3. lib/ui/overlays/pause_settings_overlay.dart — Music/SFX sliders, Auction Timer toggle, Resume, Forfeit, and debug-only (kDebugMode) "Instant Win" button.
4. lib/ui/screens/battle_screen.dart — hosts GameWidget + overlays, connects BattleEngine + AIController/Human actions + AudioService, triggers victory/defeat transition after 450ms post-KO delay.
Run dart analyze.
```

#### Prompt 12 — Result Overlay & Ladder Economy Integration

```text
Read @AGENT.md. Create lib/ui/overlays/result_overlay.dart and wire completion callbacks into BattleScreen:
- Displays bold outlined VICTORY or DEFEAT banner with match stats (Turns Taken, Total Damage Dealt, Surviving Monsters).
- In Ladder Victory: shows Gold breakdown (+Base stage payout, +50G All-Survived bonus if eligible, or +200G Bounty Skirmish payout), marks stage cleared / bossUnlocked=true on Stage 4 win, updates SettingsStore (ladderWins), and navigates cleanly to either Intermission Auction (Stages 1-3) or Victory Summary (Stage 4).
- In Local PvP: increments pvpPlayed in SettingsStore and offers instant "REMATCH AUCTION" or "MAIN MENU".
- In Defeat: offers "RETRY STAGE" (restoring HP to 100%) or "MAIN MENU".
Run dart analyze.
```

#### Prompt 13 — Auction House Screen (Draft, Intermission & PvP Bonus Lot)

```text
Read @AGENT.md. Build lib/ui/screens/auction_screen.dart styled like a classic Monster Legends Shop/Vault auction stage:
- Top bar: Player 1 / You Gold purse + 3 monster slot pips (or 3 Sanctum Key badges in intermission) on left, Lot counter ("LOT X OF Y") center, Rival / P2 / The Broker Gold purse + pips right, Mute/Pause icon.
- Center pedestal: Live idling monster preview widget (reusing MonsterActor painting style or sprite) for monster lots OR glowing detailed icon card for Sanctum Keys/Runes/Consumables; displays stats/effect text, current high bid plaque, leading bidder badge, circular GavelTimer (10s if settings.auctionTimerEnabled, pauses cleanly when dialog open), and dramatic animated "GOING ONCE!" -> "GOING TWICE!" -> "SOLD!" slam banner with gavel SFX.
- Bottom bar: Beveled bid buttons ("+25G", "+50G", "+100G", red "PASS") enforcing AuctionEngine.canBid() and showing subtle reserve tooltip ("Reserved for empty slots") when capped, plus compact scrolling 3-line auction feed.
- Automatically handles AI bidder think delay (0.6-1.0s), Local PvP turn swap banner ("PLAYER 1 BID" / "PLAYER 2 BID"), transitioning cleanly:
  - Monster Draft (SP): -> Ladder Map (storing Rival's 3 bought monsters as Stage 3 enemies!).
  - Monster Draft (Local PvP): -> 1 Bonus Rune Lot using leftover Gold -> BattleScreen.
  - Intermission (SP): -> saves owned/missed Sanctum Keys, applies won Runes/Consumables to RunState, logs summary to SettingsStore (highestBidPaid, recentAuctionLogs) -> Ladder Map. Also create lib/ui/overlays/auction_guide_dialog.dart: a scrollable ML-styled modal (#1B2236 frame, #D8C79B gold rim, Lilita One headers, Nunito bullets, glossy "GOT IT" button) triggered by a circular "?" GlossyButton in AuctionScreen's top-right header (and accessible beside the Boss Key gate on LadderScreen). Display concise rules covering bidding/pass/timer, 50G per-slot reserve & auto-assign, Stage 3 Rival tie-in, PvP leftover-Gold bonus lot, 3 Sanctum Keys, and Bounty Skirmish (+200G). Opening the dialog MUST pause GavelTimer and closing MUST resume it cleanly. Highlight the currently active auction mode pill at the top.
Run dart analyze.
```

#### Prompt 14 — Ladder Map Screen (4 Stages + 3-Key Boss Gate + Bounty Skirmish)

```text
Read @AGENT.md. Build lib/ui/screens/ladder_screen.dart:
- Horizontal floating stone island path connecting Stage 1 -> Stage 2 -> Stage 3 -> Stage 4 (Boss). Shows cleared star badges, glowing current stage pulse, and a bold **3-Key Lock Gate** visual in front of Stage 4 (Ember Key, Tide Key, Dawn Key badges lighting up gold as owned).
- Displays current player 3-monster squad strip (with HP fraction bars), active team-wide Runes badges, Gold purse readout, and stage preview card (enemies, biome tag, Gold reward, Stage 3 note: "Rival Auction Squad").
- Primary glossy button: "FIGHT STAGE" (or "ENTER BOSS SANCTUM" once all 3 Keys owned; disabled with crisp tooltip listing missing Keys if locked).
- Anti-softlock button: Whenever any cleared stage's Sanctum Key is in missedKeyIds, display a glowing amber "BOUNTY SKIRMISH (+200G)" button that launches a fast replay battle rewarding +200G and immediately opens a re-auction for the missed Key!
- Includes subtle debug-only (kDebugMode) "Grant Keys / +500G" quick-test pill inside a tiny dev corner button for fast QA.
Run dart analyze.
```

#### Prompt 15 — Title Screen, Bestiarium (Codex + Ledger) & Full App Routing

```text
Read @AGENT.md. Build:
1. lib/ui/screens/title_screen.dart — reuses BidToBrawlGame(idleBackdropMode: true) behind bold outlined "BID TO BRAWL" logo + 4 beveled buttons (PLAY LADDER, LOCAL PVP, BESTIARIUM, SETTINGS modal) with smooth 180-220ms flutter_animate transitions.
2. lib/ui/screens/codex_screen.dart — Bestiarium with 2 top tabs:
   - MONSTERS: Left scrollable roster of all 7 units (dreadmonarch shown as dark "???" silhouette until settingsStore.bossUnlocked is true). Right panel shows live idling monster preview, element/role pills, flavor title, 2-3 sentence bio, 4 relative stat bars, Strong vs / Weak vs strip, and 4 move kit cards.
   - LEDGER: Displays persistent SettingsStore metrics (Ladder Wins, Local PvP Matches, Highest Bid Paid) and recent Auction House transaction log entries.
3. Update lib/app.dart to wire complete named/enum navigation cleanly across Loading -> Title -> Draft Auction -> Ladder -> Battle -> Intermission Auction -> Codex, passing RunState, GameData, AudioService, and SettingsStore via simple constructor injection/ChangeNotifier. Play menu/battle/boss music appropriately on route switches.
Run dart analyze and flutter test.
```

---

### Phase 5 — Polish, Responsiveness & Android Build

#### Prompt 16 — Responsive Audit, Offline Font/Asset Check & Release Verification

```text
Read @AGENT.md. Perform a focused final polish & verification pass:
1. Audit EVERY screen (Loading, Title, Auction, Ladder, Battle, Codex) across 1280x720 (16:9), wide 20:9 Android landscape (e.g., 2400x1080 logical equivalent), and compact 1000x500 screens. Eliminate any RenderFlex overflow, cramped thumb targets (bottom skill/bid buttons >=70 logical px tall), or clipped badges using FittedBox/LayoutBuilder/SafeArea cleanly.
2. Verify all image/SVG/audio/font loaders handle both present real assets AND missing fallbacks cleanly with zero runtime exceptions and zero HTTP network calls (offline-safe).
3. Double-check zero unused imports, zero deprecated .withOpacity() calls, and zero Flutter imports inside lib/battle/ or lib/auction/.
4. Run dart analyze (0 errors) and flutter test (all pass). List exact checklist of optional PNG/SVG/MP3/TTF asset drop-in filenames remaining and output the exact release build command: flutter build apk --release.
```
