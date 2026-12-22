# Bid to Brawl

A fast, offline-first **3v3 monster-battling & live-auction** game built with **Flutter** and **Flame** — inspired by classic cel-shaded turn-based battlers, without timers, energy caps, or city-building grind.

Draft your squad under the gavel, outbid **The Broker** for Sanctum Keys and Team Runes, and brawl through a 4-stage Arcade Ladder or hot-seat Local PvP.

---

## Key Features

- **Live Auction Engine:** Open every run with a 6-monster ascending draft (`1,000G` each, `+25G / +50G / +100G` bids, `50G`/slot anti-softlock reserve, auto-assign guarantee, and a toggleable 10s shot clock).
- **3v3 Turn-Based Combat:** 5-element triangle (**Fire → Nature → Water → Fire**, **Light ↔ Dark** at `1.5x`), Stamina management, move cooldowns, `CHARGE (+50 STAM)`, **Stun** (with 1-turn recovery immunity), **Burn** (10% max HP, bypasses shields), **Shield** (50% cap), and **Empower** (`+25%` DMG).
- **Arcade Ladder & 3-Key Boss Gate:** Clear Stages 1–3 (_Meadow Ruins_, _Twin Spires_, _Amber Arena_ — where the AI Rival's drafted squad returns to fight you!), win the **Ember**, **Tide**, and **Dawn** Sanctum Keys in intermission auctions, and unseal **Dreadmonarch** on Stage 4.
- **Bounty Skirmish Recovery:** Lost a Sanctum Key bid? Beat a fast **Bounty Skirmish (`+200G`)** to trigger a retry auction—no dead-end runs.
- **Local PvP (Hot-Seat):** Two players draft on one device, spend leftover Gold on a **Bonus Rune Lot**, and battle head-to-head.
- **Bestiarium & Auction Ledger:** Browse monster stats, elemental matchups, move kits, unlockable Boss entry, persistent wins/highest bid stats, and recent auction logs.
- **100% Offline:** Bundled JSON datasets, offline fonts, local SVG icons, and `SharedPreferencesWithCache` persistence. No backend or accounts required.

---

## Download & Install (Android)

1. Open this repository's **Releases** page and download **`app-arm64-v8a-release.apk`** _(use `armeabi-v7a` only for older 32-bit Android phones)_.
2. Tap the downloaded APK on your phone and allow **Install unknown apps** when prompted.
3. If Play Protect displays an _"Unrecognized app"_ prompt for an indie sideloaded build, select **More details → Install anyway**.
4. Play in landscape mode—even in Airplane Mode.

_(Automated cloud builds run via GitHub Actions on every push to `main` and publish APKs automatically on `v_._._` tag pushes.)\*

---

## Tech Stack & Architecture

- **Framework:** Flutter `3.50.x` (landscape `1280×720` virtual canvas, edge-to-edge scaling for `16:9` and `20:9` screens)
- **Game Engine:** Flame (arena rendering, 6 procedural animations per unit, particles, damage popups, tap hit-testing)
- **Audio & UI:** `flame_audio`, `flutter_svg`, `flutter_animate`, `shared_preferences`; fonts and assets are bundled for offline use.
- **Pure-Dart Simulation Core:** Zero Flutter/Flame imports inside `lib/battle/` and `lib/auction/`—both engines run standalone in `flutter test`.

```text
lib/
├── auction/     # Pure-Dart AuctionEngine, AIBidder personalities, events
├── battle/      # Pure-Dart BattleEngine, DamageCalc, AIController, events
├── core/        # Shared palette, constants, theme, RunState, settings and audio
├── data/        # Immutable models + GameData JSON repository
├── game/        # Flame orchestrator, battle formations, actors, VFX and painters
└── ui/          # Screens, overlays (HUD, Guide, Result, Pause), glossy widgets
assets/
├── audio/       # Music loops, stingers, and SFX (silent fallback if absent)
├── data/        # 5 JSON datasets (elements, moves, monsters, items, ladder)
├── fonts/       # Offline Lilita One & Nunito TTFs
└── images/      # 12 SVG icons, 7 monster sprites, 3 arenas, loading key art
```
