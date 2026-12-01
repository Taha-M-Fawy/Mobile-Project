import 'package:flutter/material.dart';

import 'models/match_record.dart';
import 'screens/game_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'services/match_storage_service.dart';
import 'theme/app_theme.dart';

enum _Screen { home, game, history }

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final MatchStorageService storage = await MatchStorageService.create();
  runApp(DuelBounceApp(storage: storage));
}

class DuelBounceApp extends StatefulWidget {
  final MatchStorageService storage;

  const DuelBounceApp({super.key, required this.storage});

  @override
  State<DuelBounceApp> createState() => _DuelBounceAppState();
}

class _DuelBounceAppState extends State<DuelBounceApp> {
  _Screen _screen = _Screen.home;
  GameMode _activeMode = GameMode.solo;
  AiDifficulty _aiDifficulty = AiDifficulty.medium;
  late List<MatchRecord> _matches;
  late int _bestScore;

  @override
  void initState() {
    super.initState();
    _matches = widget.storage.loadMatches();
    _bestScore = widget.storage.loadBestScore();
  }


  Future<void> _recordMatch(MatchRecord match) async {
    if (match.soloNumericScore != null &&
        match.soloNumericScore! > _bestScore) {
      setState(() => _bestScore = match.soloNumericScore!);
    }
    final List<MatchRecord> updated = await widget.storage.addMatch(match);
    if (!mounted) return;
    setState(() {
      _matches = updated;
      _bestScore = widget.storage.loadBestScore();
    });
  }

  Future<void> _clearHistory() async {
    await widget.storage.clearHistory();
    if (!mounted) return;
    setState(() {
      _matches = const [];
      _bestScore = widget.storage.loadBestScore();
    });
  }

  void _startGame(GameMode mode, {AiDifficulty? difficulty}) {
    setState(() {
      if (difficulty != null) _aiDifficulty = difficulty;
      _activeMode = mode;
      _screen = _Screen.game;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Duel Bounce',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: Scaffold(
        backgroundColor: AppColors.bg,
        body: switch (_screen) {
          _Screen.home => HomeScreen(
              bestScore: _bestScore,
              aiDifficulty: _aiDifficulty,
              onDifficultyChanged: (diff) =>
                  setState(() => _aiDifficulty = diff),
              onOpenHistory: () => setState(() => _screen = _Screen.history),
              onPlay: _startGame,
            ),
          _Screen.game => GameScreen(
              mode: _activeMode,
              aiDifficulty: _aiDifficulty,
              onExit: () => setState(() {
                _bestScore = widget.storage.loadBestScore();
                _screen = _Screen.home;
              }),
              onComplete: _recordMatch,
            ),
          _Screen.history => HistoryScreen(
              matches: _matches,
              onBack: () => setState(() => _screen = _Screen.home),
              onClearHistory: _clearHistory,
            ),
        },
      ),
    );
  }
}
