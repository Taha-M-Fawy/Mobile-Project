import 'package:flutter/material.dart';

import 'models/match_record.dart';
import 'screens/game_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'services/match_storage_service.dart';
import 'theme/app_theme.dart';

enum _AppRoute { home, solo, duo, history }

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
  _AppRoute _route = _AppRoute.home;
  late List<MatchRecord> _matches;
  late int _bestScore;
  late bool _soundEnabled;

  @override
  void initState() {
    super.initState();
    _matches = widget.storage.loadMatches();
    _bestScore = widget.storage.loadBestScore();
    _soundEnabled = widget.storage.loadSoundEnabled();
  }

  Future<void> _toggleSound() async {
    final bool next = !_soundEnabled;
    setState(() => _soundEnabled = next);
    await widget.storage.setSoundEnabled(next);
  }

  Future<void> _recordMatch(MatchRecord match) async {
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
        body: switch (_route) {
          _AppRoute.home => HomeScreen(
              bestScore: _bestScore,
              soundEnabled: _soundEnabled,
              onToggleSound: _toggleSound,
              onOpenHistory: () => setState(() => _route = _AppRoute.history),
              onPlay: (mode) => setState(
                () => _route =
                    mode == GameMode.solo ? _AppRoute.solo : _AppRoute.duo,
              ),
            ),
          _AppRoute.solo || _AppRoute.duo => GameScreen(
              mode: _route == _AppRoute.solo ? GameMode.solo : GameMode.duo,
              soundEnabled: _soundEnabled,
              onExit: () => setState(() => _route = _AppRoute.home),
              onComplete: _recordMatch,
            ),
          _AppRoute.history => HistoryScreen(
              matches: _matches,
              onBack: () => setState(() => _route = _AppRoute.home),
              onClearHistory: _clearHistory,
            ),
        },
      ),
    );
  }
}
