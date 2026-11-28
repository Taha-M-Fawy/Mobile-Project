import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:simple_pong/main.dart';
import 'package:simple_pong/models/match_record.dart';
import 'package:simple_pong/services/match_storage_service.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('MatchRecord & MatchStorageService', () {
    test('serializes and deserializes MatchRecord cleanly with metadata', () {
      const MatchRecord original = MatchRecord(
        mode: GameMode.duo,
        score: '4–2',
        date: 'NOV 27',
        duration: '01:24',
        maxRally: 18,
        timestamp: 1700000000000,
      );
      final MatchRecord parsed = MatchRecord.fromJson(original.toJson());
      expect(parsed.mode, GameMode.duo);
      expect(parsed.score, '4–2');
      expect(parsed.date, 'NOV 27');
      expect(parsed.duration, '01:24');
      expect(parsed.maxRally, 18);
      expect(parsed.timestamp, 1700000000000);
      expect(parsed.metadataSubtitle, 'NOV 27 · 01:24 · 18 RALLY');
      expect(parsed.soloNumericScore, isNull);
    });

    test('serializes and deserializes VS AI MatchRecord with difficulty', () {
      const MatchRecord aiRecord = MatchRecord(
        mode: GameMode.vsAi,
        difficulty: AiDifficulty.hard,
        score: '5–3',
        date: 'NOV 28',
      );
      expect(aiRecord.displayModeLabel, 'VS AI • Hard');
      final Map<String, Object?> json = aiRecord.toJson();
      final MatchRecord parsed = MatchRecord.fromJson(json);
      expect(parsed.mode, GameMode.vsAi);
      expect(parsed.difficulty, AiDifficulty.hard);
      expect(parsed.displayModeLabel, 'VS AI • Hard');
      expect(parsed.score, '5–3');
    });

    test('persists matches, strictly sorts newest to oldest, tracks best score and sound', () async {
      SharedPreferences.setMockInitialValues({});
      final MatchStorageService storage = await MatchStorageService.create();

      expect(storage.loadMatches(), isEmpty);
      expect(storage.loadBestScore(), 0);
      expect(storage.loadSoundEnabled(), isTrue);

      await storage.setSoundEnabled(false);
      expect(storage.loadSoundEnabled(), isFalse);

      await storage.addMatch(
        const MatchRecord(
          mode: GameMode.solo,
          score: '15',
          date: 'NOV 27',
          timestamp: 1000,
        ),
      );
      await storage.addMatch(
        const MatchRecord(
          mode: GameMode.duo,
          score: '3–1',
          date: 'NOV 27',
          timestamp: 2000,
        ),
      );
      await storage.addMatch(
        const MatchRecord(
          mode: GameMode.vsAi,
          difficulty: AiDifficulty.medium,
          score: '5–2',
          date: 'NOV 27',
          timestamp: 3000,
        ),
      );
      expect(storage.loadBestScore(), 15);
      final List<MatchRecord> matches = storage.loadMatches();
      expect(matches.length, 3);
      // Verify strictly sorted newest to oldest
      expect(matches[0].mode, GameMode.vsAi);
      expect(matches[0].timestamp, 3000);
      expect(matches[1].mode, GameMode.duo);
      expect(matches[1].timestamp, 2000);
      expect(matches[2].mode, GameMode.solo);
      expect(matches[2].timestamp, 1000);

      for (int i = 0; i < 25; i++) {
        await storage.addMatch(
          MatchRecord(
            mode: GameMode.solo,
            score: '$i',
            date: 'NOV 27',
            timestamp: 4000 + i,
          ),
        );
      }
      expect(storage.loadMatches().length, MatchStorageService.maxStoredMatches);
      expect(storage.loadBestScore(), 24);
      expect(storage.loadMatches().first.score, '24');
    });
  });

  group('DuelBounceApp UI', () {
    testWidgets(
        'renders Home screen, selects difficulty, navigates to Solo, Duo, VS AI, and History',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final MatchStorageService storage = await MatchStorageService.create();
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(DuelBounceApp(storage: storage));
      await tester.pump();

      expect(find.text('DUEL'), findsOneWidget);
      expect(find.text('BOUNCE'), findsOneWidget);
      expect(find.text('PLAY SOLO'), findsOneWidget);
      expect(find.text('PLAY DUO'), findsOneWidget);
      expect(find.text('PLAY VS AI'), findsOneWidget);
      expect(find.text('EASY'), findsOneWidget);
      expect(find.text('MEDIUM'), findsOneWidget);
      expect(find.text('HARD'), findsOneWidget);
      expect(find.text('BEST SCORE'), findsOneWidget);

      // Select HARD difficulty
      await tester.ensureVisible(find.text('HARD'));
      await tester.tap(find.text('HARD'));
      await tester.pump();
      expect(find.text('VS Smart Bot · Hard'), findsOneWidget);

      // Navigate to History (empty state)
      await tester.tap(find.byTooltip('Open match history'));
      await tester.pump();
      expect(find.text('Score History'), findsOneWidget);
      expect(find.text('NO SCORES YET'), findsOneWidget);

      // Return Home
      await tester.tap(find.byTooltip('Back home'));
      await tester.pump();
      expect(find.text('PLAY SOLO'), findsOneWidget);

      // Toggle sound and verify persisted
      await tester.tap(find.byTooltip('Toggle sound'));
      await tester.pump();
      expect(storage.loadSoundEnabled(), isFalse);

      // Start Solo mode
      await tester.tap(find.text('PLAY SOLO'));
      await tester.pump();
      expect(find.text('SOLO RUN'), findsOneWidget);
      expect(find.text('TOUCH TO SERVE'), findsOneWidget);
      expect(find.text('SLIDE TO MOVE'), findsOneWidget);

      // Verify in-game quick mute toggle works and persists
      await tester.tap(find.byTooltip('Toggle sound'));
      await tester.pump();
      expect(storage.loadSoundEnabled(), isTrue);

      // Back to Home
      await tester.tap(find.byTooltip('Back home'));
      await tester.pump();

      // Start Duo mode
      await tester.tap(find.text('PLAY DUO'));
      await tester.pump();
      expect(find.text('LOCAL DUEL'), findsOneWidget);
      expect(find.text('FIRST TO DOMINATE'), findsOneWidget);
      expect(find.text('TOP HALF: P1 · BOTTOM HALF: P2'), findsOneWidget);
      expect(find.text('P1 ZONE · SLIDE TO MOVE'), findsOneWidget);
      expect(find.text('P2 ZONE · SLIDE TO MOVE'), findsOneWidget);

      // Back to Home
      await tester.tap(find.byTooltip('Back home'));
      await tester.pump();

      // Start VS AI mode
      await tester.ensureVisible(find.text('PLAY VS AI'));
      await tester.tap(find.text('PLAY VS AI'));
      await tester.pump();
      expect(find.text('VS AI · HARD'), findsOneWidget);
      expect(find.text('BEAT THE BOT (HARD)'), findsOneWidget);
      expect(find.text('SLIDE TO DEFEND · FIRST TO 5 WINS'), findsOneWidget);

      // Back to Home
      await tester.tap(find.byTooltip('Back home'));
      await tester.pump();
      expect(find.text('PLAY VS AI'), findsOneWidget);
    });
  });
}
