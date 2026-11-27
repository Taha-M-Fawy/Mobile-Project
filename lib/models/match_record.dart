enum GameMode {
  solo,
  duo;

  String get label => this == GameMode.solo ? 'Solo' : 'Duo';

  static GameMode fromString(String? value) {
    return value?.toLowerCase() == 'duo' ? GameMode.duo : GameMode.solo;
  }
}

class MatchRecord {
  final GameMode mode;
  final String score;
  final String date;

  const MatchRecord({
    required this.mode,
    required this.score,
    required this.date,
  });

  int? get soloNumericScore =>
      mode == GameMode.solo ? int.tryParse(score) : null;

  factory MatchRecord.fromJson(Map<String, Object?> json) {
    return MatchRecord(
      mode: GameMode.fromString(json['mode'] as String?),
      score: (json['score'] ?? '0').toString(),
      date: (json['date'] ?? '').toString(),
    );
  }

  Map<String, Object?> toJson() {
    return {
      'mode': mode.label,
      'score': score,
      'date': date,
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
}
