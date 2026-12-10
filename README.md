# Bid To Brawl

Bid To Brawl is a local two-player monster auction and turn-based battle game built with Flutter and Flame.

Players take turns bidding for characters, build their teams, and battle using character roles, team synergies, and special abilities. The game is designed for pass-the-phone play on one device.

## Current gameplay

- **Character auction:** players secretly submit bids during alternating turns using quick-adjust buttons or a bid slider. The auction reveals the winner and assigns the character to that player's team.
- **Team building:** collect characters with Tank, Damage, Support, and Controller roles.
- **Auction team guidance:** during each private bid, see your drafted roles, missing roles, active synergies, and any new team bonus the current monster would unlock. The final team review includes an auction recap with total spend, remaining credits, average cost, roster and role coverage, alongside team stat bonuses.
- **Team synergies:** role combinations provide small team bonuses.
- **Turn-based battles:** fighter panels show icon-based status indicators with clear durations for stun (next turn), guard (current round), and ability cooldowns. Action previews show estimated damage, remaining target HP, and when an attack is predicted to knock out its target. A readable battle log keeps the full action history visible as the fight progresses. Fighters act according to their speed; the upcoming turn queue shows player, monster, position, and speed so both players can plan ahead. Fighters use attacks, abilities, healing, shields, and status effects. After a match, players see the battle length, each team's remaining HP and surviving monsters, team and per-monster damage/healing totals, and the match MVP (highest damage dealer); they can immediately rematch with the same teams.
- **Monster Codex:** all eight monsters, stats, roles, elements, abilities, personalities and signature moves, with name search, role and element filters, plus side-by-side comparison of two monsters.
- **Quick tutorial:** a skippable four-step guide to auctions, team roles, elemental matchups and individual turns.
- **Battle practice:** a solo training match against a dummy where players can try attacks, defending and each monster role's special ability.
- **Battle presentation:** the Flame arena gives each monster a distinct attack motion and elemental trail. A live narration banner announces each action in sync with its animation, while the full action history stays visible below; hit feedback, floating combat text and sound effects reinforce key moments.
- **Screen transitions:** home, auction, and battle navigation use a shared short fade-and-slide transition for a smoother, consistent feel.
- **UI polish:** a shared dark arena theme now unifies typography, layered surfaces, buttons, inputs, chips, dialogs and progress indicators. Monster portraits use illuminated frames, the game hub has a stronger hero treatment, and player handoffs use player-colored presentation cards. Battle team panels adapt to narrow screens, active fighters and health bars animate smoothly, and auction monster cards scale down on compact devices.
- **Audio settings:** toggle battle sound effects, adjust their volume, and preview all six effects; preferences are saved locally.
- **Match history:** completed matches are saved locally, with win/draw totals, player win rates, average match length, result filters, 7-day and 30-day date filters, monster-name search, newest/oldest sorting, and a recent-match list; clearing records requires confirmation.

## Free asset research

See [ASSET_SOURCES.md](ASSET_SOURCES.md) for CC0 character/effect packs, sound-effect libraries and loopable fantasy soundtrack candidates. Third-party audio is not bundled until its exact file and license have been checked.

## Visual direction

The interface follows Flutter Material 3 theming and the layered game-UI approach used in the [Flutter Casual Games Toolkit](https://flutter.dev/games) and [Flame GameWidget overlays](https://docs.flame-engine.org/latest/flame/game_widget.html). The battle arena remains an original Flame-rendered scene; these references inform presentation patterns rather than copied art or layouts.

## Tech stack

- Flutter and Dart
- Riverpod for application state
- Flame for the battle arena and effects
- shared_preferences for local settings and match history

## Run the project

1. Install Flutter and set up a supported device or emulator.
2. From the project directory, run:

       flutter pub get
       flutter run

## Run tests

    flutter test

## Project direction

The goal is a polished, approachable 2D monster-battling game. The current focus is improving the existing roster, auction, team-building, and battle experience while keeping local multiplayer and the rules easy to understand. Online matchmaking and large progression systems are outside the current scope.
