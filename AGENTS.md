# Duel Bounce (`simple_pong`) Agent Guide

## Project Overview

- **App Name**: Duel Bounce (`simple_pong` in `pubspec.yaml`, `com.example.simple_pong` on Android).
- **Platform**: Flutter (Dart 3.x with null safety), targeting Android, Linux desktop, and Web.
- **UI Reference**: [`Duel Bounce Game UI/`](Duel Bounce Game UI/) is the React/Tailwind visual and gameplay reference for the 3-screen arcade paddle game (`Home`, `Game` in Solo/Duo modes, and `History`).
- **Persistence**: Local device storage using `shared_preferences` (no remote backend, no Firebase).

## Architecture & Directory Layout

Keep code modular, clean, and under `lib/`:

- `lib/main.dart`: App entry point, `SharedPreferences` initialization, and top-level screen/state coordination.
- `lib/theme/app_theme.dart`: Design tokens (`#090C14` background, `#121726` surface, `#242E47` border, `#FF3B5C` red, `#2E9BFF` blue), typography (`Chakra Petch` & `Space Grotesk`), and `TechnicalGridPainter`.
- `lib/models/match_record.dart`: Serializable `MatchRecord` (`mode`, `score`, `date`) with `fromJson` / `toJson`.
- `lib/services/match_storage_service.dart`: `SharedPreferences` wrapper for match history (capped at 20 recent matches), all-time best Solo score, and sound toggle state.
- `lib/widgets/`: Reusable visual components (`arena_emblem.dart`, `arcade_button.dart`).
- `lib/screens/`:
  - `home_screen.dart`: `01 · HOME` utility bar, animated emblem, stacked `DUEL / BOUNCE` title, `PLAY SOLO` & `PLAY DUO` buttons, `BEST SCORE` card, and `READY PLAYER?` footer.
  - `game_screen.dart`: `390x844` logical-coordinate physics engine, multi-touch `Listener` for 2-player split-screen, keyboard support (`A`/`D`, `←`/`→`, `Space`), and Ready/Paused/Game Over overlays.
  - `history_screen.dart`: Match log list and empty state.
- `test/widget_test.dart`: Unit and widget tests using `SharedPreferences.setMockInitialValues({})`.

## Product & Gameplay Rules

- **Solo Mode**: Single red bottom paddle, top wall bounce, increasing ball speed on paddle hits, score increments per paddle return, Game Over when ball passes the bottom edge.
- **Duo Mode**: 2-player local split-screen with top red paddle (`P1`) and bottom blue paddle (`P2`). Must support simultaneous multi-touch dragging on top and bottom halves on mobile, plus `A`/`D` and `←`/`→` on desktop/web.
- **Local Storage**:
  - Persist match history (up to 20 recent matches), best Solo score, and sound preference via `shared_preferences`.
  - Keep `MatchRecord` serialization resilient to malformed or missing JSON fields.

## Development & Verification Commands

Run all commands from the repository root (`/home/abdallahalqiran/Flutter-Pong`):

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

To install and run on a connected Android device:

```bash
flutter run -d <device_id>
```
