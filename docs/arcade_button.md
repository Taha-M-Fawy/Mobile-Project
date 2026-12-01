# `ArcadeButton` (`lib/widgets/arcade_button.dart`)

`ArcadeButton` is a reusable stateless Flutter widget that renders a mode-selection button for the Duel Bounce home screen (`PLAY SOLO`, `PLAY DUO`, and `PLAY VS AI`).

## Constructor Parameters

- `mode` (`GameMode`, required): Determines the default color, title, subtitle, and icon via a `switch` expression:
  - `GameMode.solo`: `AppColors.red`, `'PLAY SOLO'`, `'Endless high-score run'`, `Icons.play_arrow_rounded`
  - `GameMode.duo`: `AppColors.blue`, `'PLAY DUO'`, `'2P local split-screen'`, `Icons.group_rounded`
  - `GameMode.vsAi`: `AppColors.purple`, `'PLAY VS AI'`, `'Single-player vs bot'`, `Icons.smart_toy_rounded`
- `onPressed` (`VoidCallback`, required): Callback invoked when the button is tapped.
- `title` (`String?`, optional): Overrides the default mode title when provided.
- `subtitle` (`String?`, optional): Overrides the default mode subtitle when provided.
- `icon` (`IconData?`, optional): Overrides the default mode icon when provided.

## Layout & Styling

- Uses `Material` with the resolved `color` and a `14`px `BorderRadius`.
- Wraps an `InkWell` (matching the `14`px `BorderRadius` for ripple clipping) wired to `onPressed`.
- Inside, a `Container` of height `64` and horizontal padding `18` arranges a `Row` (`MainAxisAlignment.spaceBetween`):
  - Left: A `Column` (vertically centered, left-aligned) with:
    - Title text using `AppTheme.display` (`fontSize: 17`, `FontWeight.w700`, `Colors.white`).
    - Subtitle text using `AppTheme.sans` (`fontSize: 11`, `Colors.white70`).
  - Right: An `Icon` (`Colors.white`, `size: 26`).
