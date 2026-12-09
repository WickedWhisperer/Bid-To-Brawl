# Bid To Brawl

Bid To Brawl is a local two-player monster auction and turn-based battle game built with Flutter and Flame.

Players take turns bidding for characters, build their teams, and battle using character roles, team synergies, and special abilities. The game is designed for pass-the-phone play on one device.

## Current gameplay

- **Character auction:** players secretly submit bids during alternating turns. The auction reveals the winner and assigns the character to that player's team.
- **Team building:** collect characters with Tank, Damage, Support, and Controller roles.
- **Team synergies:** role combinations provide small team bonuses.
- **Turn-based battles:** fighters act according to their speed and use attacks, abilities, healing, shields, and status effects.
- **Battle presentation:** the arena is rendered with Flame, including character sprites, idle movement, hit feedback, floating combat text, and sound effects.
- **Match history:** completed matches can be saved locally on the device.

## Tech stack

- Flutter and Dart
- Riverpod for application state
- Flame for the battle arena and effects
- shared_preferences for local match history

## Run the project

1. Install Flutter and set up a supported device or emulator.
2. From the project directory, run:

       flutter pub get
       flutter run

## Run tests

    flutter test

## Project direction

The goal is a polished, approachable 2D monster-battling game. The current focus is improving the existing roster, auction, team-building, and battle experience while keeping local multiplayer and the rules easy to understand. Online matchmaking and large progression systems are outside the current scope.
