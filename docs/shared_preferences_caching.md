# SharedPreferences Caching in Duel Bounce

Duel Bounce persists local app data on-device using the `shared_preferences` package, wrapped by `MatchStorageService` in [`lib/services/match_storage_service.dart`](../lib/services/match_storage_service.dart).

## Storage Keys

`MatchStorageService` stores three keys in `SharedPreferences`:

| Key | Type | Purpose | Default |
| --- | --- | --- | --- |
| `duel_bounce_matches` | `String` (JSON array) | Recent match history, capped at `20` entries (`maxStoredMatches`) | `[]` |
| `duel_bounce_best_score` | `int` | All-time best Solo score | `0` |
| `duel_bounce_sound` | `bool` | Sound toggle preference | `true` |

## Initialization & App State

In [`lib/main.dart`](../lib/main.dart):

1. `main()` calls `WidgetsFlutterBinding.ensureInitialized()` and awaits `MatchStorageService.create()`, which obtains `SharedPreferences.getInstance()`.
2. The service is passed into `DuelBounceApp(storage: storage)`.
3. `_DuelBounceAppState.initState()` synchronously loads initial state from `SharedPreferences`:
   - `_matches = widget.storage.loadMatches()`
   - `_bestScore = widget.storage.loadBestScore()`
   - `_soundEnabled = widget.storage.loadSoundEnabled()`

## How Each Data Type Is Cached

### 1. Match History (`duel_bounce_matches`)

- **Serialization**: Each `MatchRecord` ([`lib/models/match_record.dart`](../lib/models/match_record.dart)) is serialized to a `Map<String, Object?>` via `toJson()` and encoded as a JSON string with `jsonEncode(...)`.
- **Resilient Deserialization**: `loadMatches()` reads the raw string, decodes it with `jsonDecode`, filters for `Map` items, and parses each with `MatchRecord.fromJson(...)` (which falls back to safe defaults for missing or malformed fields). Any decode error returns `const []`.
- **Ordering & Cap**: Both `loadMatches()` and `addMatch()` sort records newest-to-oldest using `timestamp` (preserving insertion order if timestamps are missing), and `addMatch()` caps the stored list to `maxStoredMatches` (`20`) before writing back to `SharedPreferences`.
- **Clearing**: `clearHistory()` removes only `_matchesKey` (`duel_bounce_matches`), leaving `_bestScoreKey` and `_soundEnabledKey` intact.

### 2. Best Solo Score (`duel_bounce_best_score`)

- `loadBestScore()` returns `math.max(storedBest, maxFromMatches)`, comparing the cached `duel_bounce_best_score` integer against the highest `soloNumericScore` found in `loadMatches()`.
- When a match completes (`addMatch()`), if the match has a `soloNumericScore` higher than `previousBest`, `duel_bounce_best_score` is updated.
- `recordSoloScoreIfHigher(int score)` also updates `duel_bounce_best_score` if `score` exceeds the current best.

### 3. Sound Preference (`duel_bounce_sound`)

- `loadSoundEnabled()` reads `_prefs.getBool(_soundEnabledKey) ?? true`.
- `setSoundEnabled(bool enabled)` persists the boolean via `_prefs.setBool(_soundEnabledKey, enabled)` whenever `_toggleSound()` is triggered in `_DuelBounceAppState`.
