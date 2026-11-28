enum GameMode {
  solo,
  duo,
  vsAi;

  String get label => switch (this) {
        GameMode.solo => 'Solo',
        GameMode.duo => 'Duo',
        GameMode.vsAi => 'VS AI',
      };

  static GameMode fromString(String? value) {
    final lower = value?.toLowerCase() ?? '';
    if (lower.contains('ai') || lower.contains('bot')) return GameMode.vsAi;
    if (lower.contains('duo')) return GameMode.duo;
    return GameMode.solo;
  }
}

enum AiDifficulty {
  easy,
  medium,
  hard;

  String get label => switch (this) {
        AiDifficulty.easy => 'Easy',
        AiDifficulty.medium => 'Medium',
        AiDifficulty.hard => 'Hard',
      };

  static AiDifficulty fromString(String? value) {
    return switch (value?.toLowerCase()) {
      'easy' => AiDifficulty.easy,
      'hard' => AiDifficulty.hard,
      _ => AiDifficulty.medium,
    };
  }
}

class MatchRecord {
  final GameMode mode;
  final String score;
  final String date;
  final AiDifficulty? difficulty;
  final String? customModeLabel;
  final String? duration;
  final int? maxRally;
  final int? timestamp;

  const MatchRecord({
    required this.mode,
    required this.score,
    required this.date,
    this.difficulty,
    this.customModeLabel,
    this.duration,
    this.maxRally,
    this.timestamp,
  });

  String get displayModeLabel {
    if (customModeLabel != null && customModeLabel!.isNotEmpty) {
      return customModeLabel!;
    }
    if (mode == GameMode.vsAi) {
      final String diff = (difficulty ?? AiDifficulty.medium).label;
      return 'VS AI • $diff';
    }
    return mode.label;
  }

  String get metadataSubtitle {
    final List<String> parts = [date];
    if (duration != null && duration!.isNotEmpty) {
      parts.add(duration!);
    }
    if (maxRally != null && maxRally! > 0) {
      parts.add('$maxRally RALLY');
    }
    return parts.join(' · ');
  }

  int? get soloNumericScore =>
      mode == GameMode.solo ? int.tryParse(score) : null;

  factory MatchRecord.fromJson(Map<String, Object?> json) {
    final String rawMode = (json['mode'] ?? 'Solo').toString();
    final GameMode parsedMode = GameMode.fromString(rawMode);
    AiDifficulty? parsedDiff;
    if (json['difficulty'] != null) {
      parsedDiff = AiDifficulty.fromString(json['difficulty'] as String?);
    } else if (rawMode.contains('Easy')) {
      parsedDiff = AiDifficulty.easy;
    } else if (rawMode.contains('Hard')) {
      parsedDiff = AiDifficulty.hard;
    } else if (rawMode.contains('Medium')) {
      parsedDiff = AiDifficulty.medium;
    } else if (parsedMode == GameMode.vsAi) {
      parsedDiff = AiDifficulty.medium;
    }

    final int? parsedTimestamp = json['timestamp'] is int
        ? json['timestamp'] as int
        : (json['timestamp'] != null
            ? int.tryParse(json['timestamp'].toString())
            : null);

    final int? parsedMaxRally = json['maxRally'] is int
        ? json['maxRally'] as int
        : (json['maxRally'] != null
            ? int.tryParse(json['maxRally'].toString())
            : null);

    return MatchRecord(
      mode: parsedMode,
      score: (json['score'] ?? '0').toString(),
      date: (json['date'] ?? '').toString(),
      difficulty: parsedDiff,
      customModeLabel: rawMode.contains('•') ? rawMode : null,
      duration: json['duration'] as String?,
      maxRally: parsedMaxRally,
      timestamp: parsedTimestamp,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'mode': displayModeLabel,
      'score': score,
      'date': date,
      if (difficulty != null) 'difficulty': difficulty!.label,
      if (duration != null) 'duration': duration,
      if (maxRally != null) 'maxRally': maxRally,
      if (timestamp != null) 'timestamp': timestamp,
    };
  }

  static String formatShortDate(DateTime dateTime) {
    const List<String> months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    return '${months[dateTime.month - 1]} ${dateTime.day}';
  }

  static String formatDuration(Duration duration) {
    final int minutes = duration.inMinutes;
    final int seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}
