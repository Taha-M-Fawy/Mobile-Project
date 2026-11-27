import 'dart:convert';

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
      return decoded
          .whereType<Map>()
          .map((item) => MatchRecord.fromJson(Map<String, Object?>.from(item)))
          .toList(growable: false);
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
    return storedBest > maxFromMatches ? storedBest : maxFromMatches;
  }

  Future<List<MatchRecord>> addMatch(MatchRecord match) async {
    final List<MatchRecord> updated = [
      match,
      ...loadMatches(),
    ].take(maxStoredMatches).toList(growable: false);

    await _prefs.setString(
      _matchesKey,
      jsonEncode(updated.map((m) => m.toJson()).toList()),
    );

    final int? soloScore = match.soloNumericScore;
    if (soloScore != null && soloScore > loadBestScore()) {
      await _prefs.setInt(_bestScoreKey, soloScore);
    }
    return updated;
  }

  bool loadSoundEnabled() => _prefs.getBool(_soundEnabledKey) ?? true;

  Future<void> setSoundEnabled(bool enabled) async {
    await _prefs.setBool(_soundEnabledKey, enabled);
  }

  Future<void> clearHistory() async {
    await _prefs.remove(_matchesKey);
  }
}
