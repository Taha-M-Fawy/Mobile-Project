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
    final lower = (value ?? '').toLowerCase();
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

  static AiDifficulty fromString(String? value) => switch (value?.toLowerCase()) {
        'easy' => AiDifficulty.easy,
        'hard' => AiDifficulty.hard,
        _ => AiDifficulty.medium,
      };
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
      return 'VS AI • ${(difficulty ?? AiDifficulty.medium).label}';
    }
    return mode.label;
  }

  String get metadataSubtitle => [
        date,
        if (duration != null && duration!.isNotEmpty) duration!,
        if (maxRally != null && maxRally! > 0) '$maxRally RALLY',
      ].join(' · ');

  int? get soloNumericScore =>
      mode == GameMode.solo ? int.tryParse(score) : null;

  static int? _parseInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  factory MatchRecord.fromJson(Map<String, Object?> json) {
    final rawMode = (json['mode'] ?? 'Solo').toString();
    final mode = GameMode.fromString(rawMode);

    AiDifficulty? difficulty;
    if (json['difficulty'] != null) {
      difficulty = AiDifficulty.fromString(json['difficulty'] as String?);
    } else if (mode == GameMode.vsAi) {
      difficulty = AiDifficulty.fromString(
        rawMode.contains('Easy')
            ? 'easy'
            : (rawMode.contains('Hard') ? 'hard' : 'medium'),
      );
    }

    return MatchRecord(
      mode: mode,
      score: (json['score'] ?? '0').toString(),
      date: (json['date'] ?? '').toString(),
      difficulty: difficulty,
      customModeLabel: rawMode.contains('•') ? rawMode : null,
      duration: json['duration'] as String?,
      maxRally: _parseInt(json['maxRally']),
      timestamp: _parseInt(json['timestamp']),
    );
  }

  Map<String, Object?> toJson() => {
        'mode': displayModeLabel,
        'score': score,
        'date': date,
        if (difficulty != null) 'difficulty': difficulty!.label,
        if (duration != null) 'duration': duration,
        if (maxRally != null) 'maxRally': maxRally,
        if (timestamp != null) 'timestamp': timestamp,
      };

  static String formatShortDate(DateTime dateTime) {
    const months = [
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
    ];
    return '${months[dateTime.month - 1]} ${dateTime.day}';
  }

  static String formatDuration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
