import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../models/match_record.dart';

class MatchStorageService {
  static const String _matchesKey = 'duel_bounce_matches';
  static const String _bestScoreKey = 'duel_bounce_best_score';
  static const String _soundEnabledKey = 'duel_bounce_sound';
  static const int maxStoredMatches = 20;

  final SharedPreferences _prefs;

  const MatchStorageService(this._prefs);

  static Future<MatchStorageService> create() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return MatchStorageService(prefs);
  }

  List<MatchRecord> loadMatches() {
    final String? raw = _prefs.getString(_matchesKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final List<MatchRecord> list = decoded
          .whereType<Map>()
          .map((item) => MatchRecord.fromJson(Map<String, Object?>.from(item)))
          .toList(growable: true);

      // Ensure strictly sorted from newest to oldest
      list.sort((a, b) {
        if (a.timestamp != null && b.timestamp != null) {
          return b.timestamp!.compareTo(a.timestamp!);
        }
        return 0; // preserve insertion order if timestamps are missing
      });

      return list;
    } catch (_) {
      return const [];
    }
  }

  int loadBestScore() {
    final int storedBest = _prefs.getInt(_bestScoreKey) ?? 0;
    int maxFromMatches = 0;
    for (final MatchRecord match in loadMatches()) {
      final int? s = match.soloNumericScore;
      if (s != null && s > maxFromMatches) {
        maxFromMatches = s;
      }
    }
    return math.max(storedBest, maxFromMatches);
  }

  Future<int> recordSoloScoreIfHigher(int score) async {
    final int currentBest = loadBestScore();
    if (score > currentBest) {
      await _prefs.setInt(_bestScoreKey, score);
      return score;
    }
    return currentBest;
  }

  Future<List<MatchRecord>> addMatch(MatchRecord match) async {
    final int previousBest = loadBestScore();
    final List<MatchRecord> current = loadMatches();
    final List<MatchRecord> updated = [
      match,
      ...current,
    ];

    // Ensure strictly sorted from newest to oldest
    updated.sort((a, b) {
      if (a.timestamp != null && b.timestamp != null) {
        return b.timestamp!.compareTo(a.timestamp!);
      }
      return 0;
    });

    final List<MatchRecord> capped =
        updated.take(maxStoredMatches).toList(growable: false);

    await _prefs.setString(
      _matchesKey,
      jsonEncode(capped.map((m) => m.toJson()).toList()),
    );

    final int? soloScore = match.soloNumericScore;
    if (soloScore != null && soloScore > previousBest) {
      await _prefs.setInt(_bestScoreKey, soloScore);
    }
    return capped;
  }

  bool loadSoundEnabled() => _prefs.getBool(_soundEnabledKey) ?? true;

  Future<void> setSoundEnabled(bool enabled) async {
    await _prefs.setBool(_soundEnabledKey, enabled);
  }

  Future<void> clearHistory() async {
    await _prefs.remove(_matchesKey);
  }
}
