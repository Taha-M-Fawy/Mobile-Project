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
    test('serializes and deserializes MatchRecord cleanly', () {
      const MatchRecord original = MatchRecord(
        mode: GameMode.duo,
        score: '4–2',
        date: 'NOV 27',
      );
      final MatchRecord parsed = MatchRecord.fromJson(original.toJson());
      expect(parsed.mode, GameMode.duo);
      expect(parsed.score, '4–2');
      expect(parsed.date, 'NOV 27');
      expect(parsed.soloNumericScore, isNull);
    });

    test('persists matches, caps at 20, tracks best score and sound', () async {
      SharedPreferences.setMockInitialValues({});
      final MatchStorageService storage = await MatchStorageService.create();

      expect(storage.loadMatches(), isEmpty);
      expect(storage.loadBestScore(), 0);
      expect(storage.loadSoundEnabled(), isTrue);

      await storage.setSoundEnabled(false);
      expect(storage.loadSoundEnabled(), isFalse);

      await storage.addMatch(
        const MatchRecord(mode: GameMode.solo, score: '15', date: 'NOV 27'),
      );
      await storage.addMatch(
        const MatchRecord(mode: GameMode.duo, score: '3–1', date: 'NOV 27'),
      );
      expect(storage.loadBestScore(), 15);
      expect(storage.loadMatches().length, 2);
      expect(storage.loadMatches().first.mode, GameMode.duo);

      for (int i = 0; i < 25; i++) {
        await storage.addMatch(
          MatchRecord(mode: GameMode.solo, score: '$i', date: 'NOV 27'),
        );
      }
      expect(storage.loadMatches().length, MatchStorageService.maxStoredMatches);
      expect(storage.loadBestScore(), 24);
    });
  });

  group('DuelBounceApp UI', () {
    testWidgets('renders Home screen and navigates to Solo, Duo, and History',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final MatchStorageService storage = await MatchStorageService.create();

      await tester.pumpWidget(DuelBounceApp(storage: storage));
      await tester.pump();

      expect(find.text('DUEL'), findsOneWidget);
      expect(find.text('BOUNCE'), findsOneWidget);
      expect(find.text('PLAY SOLO'), findsOneWidget);
      expect(find.text('PLAY DUO'), findsOneWidget);
      expect(find.text('BEST SCORE'), findsOneWidget);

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

      // Back to Home
      await tester.tap(find.byTooltip('Back home'));
      await tester.pump();

      // Start Duo mode
      await tester.tap(find.text('PLAY DUO'));
      await tester.pump();
      expect(find.text('LOCAL DUEL'), findsOneWidget);
      expect(find.text('FIRST TO DOMINATE'), findsOneWidget);
    });
  });
}
