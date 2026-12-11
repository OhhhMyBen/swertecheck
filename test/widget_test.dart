import 'dart:math';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:swertecheck/main.dart';
import 'package:swertecheck/models/lotto_models.dart';
import 'package:swertecheck/screens/display_comfort_screen.dart';
import 'package:swertecheck/screens/lucky_picks_screen.dart';
import 'package:swertecheck/screens/my_numbers_screen.dart';
import 'package:swertecheck/screens/today_screen.dart';
import 'package:swertecheck/services/database_service.dart';
import 'package:swertecheck/services/pcso_service.dart';
import 'package:swertecheck/services/predictor_engine.dart';
import 'package:swertecheck/services/prize_matcher.dart';
import 'package:swertecheck/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('PrizeMatcher detects 3-number match and claim location', () {
    final ticket = SavedTicket(
      id: 't1',
      title: "Dad's Birthday",
      gameName: 'Grand Lotto 6/55',
      gameCode: '6/55',
      category: DrawCategory.jackpot,
      numbers: const [5, 11, 19, 28, 42, 50],
      createdAt: DateTime(2026, 12, 8),
    );
    final draws = [
      LottoDraw(
        id: 'd1',
        gameName: 'GRAND LOTTO 6/55',
        gameCode: '6/55',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 8),
        dateLabel: 'Tue, Dec 8, 2026',
        category: DrawCategory.jackpot,
        numbers: const [5, 19, 24, 33, 42, 54],
        jackpotAmount: 50000000,
        prizeLabel: 'Jackpot: ₱50,000,000',
        isToday: true,
      ),
    ];

    final res = PrizeMatcher.evaluate(ticket, draws);
    expect(res.isWinner, isTrue);
    expect(res.betStatus, BetStatus.won);
    expect(res.matchCount, 3);
    expect(res.matchedNumbers, [5, 19, 42]);
    expect(res.claimLocation, 'Lotto Outlet');

    final missedTicket = SavedTicket(
      id: 't2',
      title: 'Missed Set',
      gameName: 'Grand Lotto 6/55',
      gameCode: '6/55',
      category: DrawCategory.jackpot,
      numbers: const [1, 2, 3, 4, 6, 7],
      createdAt: DateTime(2026, 12, 8),
    );
    final missedRes = PrizeMatcher.evaluate(missedTicket, draws);
    expect(missedRes.isWinner, isFalse);
    expect(missedRes.betStatus, BetStatus.missed);
  });

  test('PredictorEngine generates 3 distinct balanced sets and hot/cold insights', () {
    final history = [
      LottoDraw(
        id: 'h1',
        gameName: 'Grand Lotto 6/55',
        gameCode: '6/55',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 7),
        dateLabel: 'Mon, Dec 7, 2026',
        category: DrawCategory.jackpot,
        numbers: const [1, 19, 22, 27, 29, 38],
        jackpotAmount: 45549010,
        prizeLabel: 'Jackpot: ₱45,549,010',
      ),
      LottoDraw(
        id: 'h2',
        gameName: 'Grand Lotto 6/55',
        gameCode: '6/55',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 4),
        dateLabel: 'Fri, Dec 4, 2026',
        category: DrawCategory.jackpot,
        numbers: const [7, 19, 27, 38, 41, 52],
        jackpotAmount: 42100000,
        prizeLabel: 'Jackpot: ₱42,100,000',
      ),
    ];

    final sets = PredictorEngine.generateLuckySets(history, '6/55', random: Random(42));
    expect(sets.length, 3);
    for (final s in sets) {
      expect(s.numbers.length, 6);
      expect(s.numbers.toSet().length, 6);
    }

    final insights = PredictorEngine.computeHotCold(history, '6/55');
    expect(insights.hotNumbers, [19, 27, 38]);
    expect(insights.coldNumbers.length, 3);

    // Verify all 4 algorithms (Gemini, Claude, ChatGPT, Grok) work for 6-ball & 3D
    for (final algo in PredictionAlgorithmType.values) {
      final sets655 = PredictorEngine.generateLuckySets(
        history,
        '6/55',
        algorithm: algo,
        random: Random(42),
      );
      expect(sets655.length, 3, reason: '${algo.name} should return 3 sets for 6/55');
      for (final s in sets655) {
        expect(s.numbers.length, 6);
        expect(s.numbers.toSet().length, 6);
      }

      final sets3d = PredictorEngine.generateLuckySets(
        const [],
        '3D',
        algorithm: algo,
        random: Random(42),
      );
      expect(sets3d.length, 3, reason: '${algo.name} should return 3 sets for 3D');
      for (final s in sets3d) {
        expect(s.numbers.length, 3);
      }

      final hc = PredictorEngine.computeHotCold(history, '6/55', algorithm: algo);
      expect(hc.hotNumbers.length, 3);
      expect(hc.coldNumbers.length, 3);
    }
  });

  test('PcsoService parses GridView HTML table rows', () {
    const sampleHtml = '''
      <html><body>
        <table id="cphContainer_cpContent_GridView1">
          <tr><th>LOTTO GAME</th><th>COMBINATIONS</th><th>DRAW DATE</th><th>JACKPOT (PHP)</th><th>WINNERS</th></tr>
          <tr><td>Ultra Lotto 6/58</td><td>08-14-23-37-49-56</td><td>12/8/2026</td><td>142,500,000.00</td><td>0</td></tr>
          <tr><td>3D Lotto 9PM</td><td>4-9-2</td><td>12/8/2026</td><td>4,500.00</td><td>312</td></tr>
        </table>
      </body></html>
    ''';

    final service = PcsoService();
    final parsed = service.parseResultsHtml(sampleHtml, markAsToday: true);
    expect(parsed.length, 2);
    expect(parsed[0].gameCode, '6/58');
    expect(parsed[0].numbers, [8, 14, 23, 37, 49, 56]);
    expect(parsed[1].gameCode, '3D');
    expect(parsed[1].numbers, [4, 9, 2]);
  });

  test('PcsoService parses live PhilNews PCSO results HTML accurately', () {
    const samplePhilNewsHtml = '''
      <p>6/58 LOTTO RESULT Dec 08, 2026 (Tue) Winning Number 03-23-47-42-45-13 Jackpot Prize ₱678,166,091.70</p>
      <p>6/49 LOTTO RESULT Dec 08, 2026 (Tue) Winning Number 44-01-27-06-31-20 Jackpot Prize ₱175,413,328.89</p>
      <p>6-Digit Lotto Result Dec 08, 2026 (Tue) Winning Number 7-8-8-5-0-0 Jackpot Prize ₱1,033,583.96</p>
      <p>Swertres Lotto Result Yesterday ( Tuesday , December 8, 2026 ) Draw Winning Numbers 2:00 PM 9-9-5 5:00 PM 6-4-5 9:00 PM 5-1-9</p>
      <p>EZ2 Result Dec 08, 2026 (Tue) 2:00 PM 19-26 5:00 PM 05-29 9:00 PM 30-13</p>
    ''';

    final service = PcsoService();
    final parsed = service.parsePhilNewsHtml(
      samplePhilNewsHtml,
      fallbackDate: DateTime(2026, 12, 9),
    );
    expect(parsed.any((d) => d.gameCode == '6/58' && d.numbers.join('-') == '3-23-47-42-45-13'), isTrue);
    expect(parsed.any((d) => d.gameCode == '6/49' && d.numbers.join('-') == '44-1-27-6-31-20'), isTrue);
    expect(parsed.any((d) => d.gameCode == '6D' && d.numbers.join('-') == '7-8-8-5-0-0'), isTrue);
    expect(parsed.any((d) => d.gameCode == '3D' && d.drawTimeLabel == '9:00 PM Draw' && d.numbers.join('-') == '5-1-9'), isTrue);
    expect(parsed.any((d) => d.gameCode == '2D' && d.drawTimeLabel == '9:00 PM Draw' && d.numbers.join('-') == '30-13'), isTrue);
  });

  test('SwerteAppState reorders lotto hierarchy and sorts Today draws', () async {
    sqfliteFfiInit();
    final db = DatabaseService(inMemory: true, factory: databaseFactoryFfi);
    final state = SwerteAppState(db: db);
    await state.initialize(fetchRemoteOnStart: false);

    // Move 3D (index 7) to the top (index 0)
    final idx3D = state.gameOrder.indexOf('3D');
    await state.reorderGame(idx3D, 0);
    expect(state.gameOrder.first, '3D');
    expect(state.filteredTodaysDraws.first.gameCode, '3D');

    await state.resetGameOrder();
    expect(state.gameOrder.first, '6/58');
    await db.close();
  });

  testWidgets('SwerteCheckApp default constructor renders loading/fallback UI without error', (tester) async {
    await tester.pumpWidget(const SwerteCheckApp(fetchRemoteOnStart: false));
    await tester.pump();
    expect(find.text('PCSO Lotto Today'), findsOneWidget);
  });

  testWidgets('SwerteCheck renders all 5 tabs and switches language to Tagalog', (tester) async {
    sqfliteFfiInit();
    final db = DatabaseService(inMemory: true, factory: databaseFactoryFfi);
    final state = SwerteAppState(db: db);
    await tester.runAsync(() => state.initialize(fetchRemoteOnStart: false));

    await tester.pumpWidget(SwerteCheckApp(state: state, fetchRemoteOnStart: false));
    await tester.pumpAndSettle();

    // Tab 1: Today
    expect(find.text('PCSO Lotto Today'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('ULTRA LOTTO 6/58'),
      200,
      scrollable: find.descendant(
        of: find.byType(TodayScreen),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('ULTRA LOTTO 6/58'), findsOneWidget);

    // Tab 2: My Numbers
    await tester.tap(find.text('My Numbers'));
    await tester.pumpAndSettle();
    expect(find.text('My Saved Numbers'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text("Dad's Birthday Numbers"),
      200,
      scrollable: find.descendant(
        of: find.byType(MyNumbersScreen),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text("Dad's Birthday Numbers"), findsOneWidget);

    // Tab 3: Past Draws
    await tester.tap(find.text('Past Draws'));
    await tester.pumpAndSettle();
    expect(find.text('Past Lotto Draws'), findsOneWidget);
    expect(find.text('Show Past Results'), findsOneWidget);

    // Tab 4: Lucky Picks
    await tester.tap(find.text('Lucky Picks'));
    await tester.pumpAndSettle();
    expect(find.text('Lucky Picks Helper'), findsOneWidget);
    expect(find.text('Prediction Algorithm:'), findsOneWidget);
    expect(find.text('Gemini Lotto Prediction'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Generate New Lucky Picks'),
      200,
      scrollable: find.descendant(
        of: find.byType(LuckyPicksScreen),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Generate New Lucky Picks'), findsOneWidget);

    // Tab 5: Display & switch to Tagalog
    await tester.tap(find.text('Display'));
    await tester.pumpAndSettle();
    expect(find.text('Display & Text Size'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Tagalog'),
      200,
      scrollable: find.descendant(
        of: find.byType(DisplayComfortScreen),
        matching: find.byType(Scrollable),
      ).first,
    );
    await tester.tap(find.text('Tagalog'));
    await tester.pumpAndSettle();
    expect(find.text('Wika'), findsOneWidget);

    await tester.runAsync(() => db.close());
  });
}
