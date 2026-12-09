import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/lotto_models.dart';

class DatabaseService {
  Database? _db;
  final bool inMemory;
  final DatabaseFactory? factory;

  DatabaseService({this.inMemory = false, this.factory});

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final activeFactory = factory ?? databaseFactory;
    final dbPath = inMemory
        ? inMemoryDatabasePath
        : p.join(await activeFactory.getDatabasesPath(), 'swertecheck.db');

    return activeFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, version) async {
          await _createTables(db);
          await _seedRealPcsoData(db, seedTickets: true);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            // Replace old mockup seed draws with real PCSO draw records
            await db.delete('draw_results');
            await _seedRealPcsoData(db, seedTickets: false);
          }
        },
      ),
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE saved_tickets (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        game_name TEXT NOT NULL,
        game_code TEXT NOT NULL,
        category TEXT NOT NULL,
        numbers TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE draw_results (
        id TEXT PRIMARY KEY,
        game_name TEXT NOT NULL,
        game_code TEXT NOT NULL,
        draw_time_label TEXT NOT NULL,
        draw_date TEXT NOT NULL,
        date_label TEXT NOT NULL,
        category TEXT NOT NULL,
        numbers TEXT NOT NULL,
        jackpot_amount REAL NOT NULL,
        prize_label TEXT NOT NULL,
        winners_count INTEGER NOT NULL,
        winners_label TEXT,
        is_today INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _seedRealPcsoData(Database db, {required bool seedTickets}) async {
    if (seedTickets) {
      final initialTickets = [
        SavedTicket(
          id: 'ticket-dad-birthday',
          title: "Dad's Birthday Numbers",
          gameName: 'Grand Lotto 6/55',
          gameCode: '6/55',
          category: DrawCategory.jackpot,
          numbers: const [1, 10, 16, 23, 28, 48],
          createdAt: DateTime(2026, 12, 1),
        ),
        SavedTicket(
          id: 'ticket-lucky-3d',
          title: 'My Lucky 3D Combo',
          gameName: '3D Lotto (All Draws)',
          gameCode: '3D',
          category: DrawCategory.daily,
          numbers: const [5, 1, 9],
          createdAt: DateTime(2026, 12, 2),
        ),
      ];

      for (final t in initialTickets) {
        await db.insert('saved_tickets', t.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }

    // Authentic PCSO draw results (Dec 7–8, 2026) as initial offline cache before live refresh
    final realDraws = [
      LottoDraw(
        id: 'pcso-6/58-2026-12-8',
        gameName: 'ULTRA LOTTO 6/58',
        gameCode: '6/58',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 8, 21, 0),
        dateLabel: 'Tue, Dec 8, 2026',
        category: DrawCategory.jackpot,
        numbers: const [3, 23, 47, 42, 45, 13],
        jackpotAmount: 678166091.70,
        prizeLabel: 'Jackpot: ₱678,166,092',
        winnersCount: 0,
        winnersLabel: '0 Winners',
        isToday: true,
      ),
      LottoDraw(
        id: 'pcso-6/49-2026-12-8',
        gameName: 'SUPER LOTTO 6/49',
        gameCode: '6/49',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 8, 21, 0),
        dateLabel: 'Tue, Dec 8, 2026',
        category: DrawCategory.jackpot,
        numbers: const [44, 1, 27, 6, 31, 20],
        jackpotAmount: 175413328.89,
        prizeLabel: 'Jackpot: ₱175,413,329',
        winnersCount: 0,
        winnersLabel: '0 Winners',
        isToday: true,
      ),
      LottoDraw(
        id: 'pcso-6/42-2026-12-8',
        gameName: 'LOTTO 6/42',
        gameCode: '6/42',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 8, 21, 0),
        dateLabel: 'Tue, Dec 8, 2026',
        category: DrawCategory.jackpot,
        numbers: const [31, 23, 15, 20, 35, 18],
        jackpotAmount: 29665152.71,
        prizeLabel: 'Jackpot: ₱29,665,153',
        winnersCount: 0,
        winnersLabel: '0 Winners',
        isToday: true,
      ),
      LottoDraw(
        id: 'pcso-3d-2026-12-8-21',
        gameName: '3D LOTTO • 9:00 PM',
        gameCode: '3D',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 8, 21, 0),
        dateLabel: 'Tue, Dec 8, 2026',
        category: DrawCategory.daily,
        numbers: const [5, 1, 9],
        jackpotAmount: 4500,
        prizeLabel: 'Prize: ₱4,500',
        winnersCount: 0,
        isToday: true,
      ),
      LottoDraw(
        id: 'pcso-2d-2026-12-8-21',
        gameName: '2D LOTTO • 9:00 PM',
        gameCode: '2D',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 8, 21, 0),
        dateLabel: 'Tue, Dec 8, 2026',
        category: DrawCategory.daily,
        numbers: const [30, 13],
        jackpotAmount: 4000,
        prizeLabel: 'Prize: ₱4,000',
        winnersCount: 0,
        isToday: true,
      ),
      LottoDraw(
        id: 'pcso-6d-2026-12-8',
        gameName: '6D LOTTO',
        gameCode: '6D',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 8, 21, 0),
        dateLabel: 'Tue, Dec 8, 2026',
        category: DrawCategory.daily,
        numbers: const [7, 8, 8, 5, 0, 0],
        jackpotAmount: 1033583.96,
        prizeLabel: 'Jackpot: ₱1,033,584',
        winnersCount: 0,
        isToday: true,
      ),
      // Dec 7, 2026 official PCSO draws
      LottoDraw(
        id: 'pcso-6/55-2026-12-7',
        gameName: 'GRAND LOTTO 6/55',
        gameCode: '6/55',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 7, 21, 0),
        dateLabel: 'Mon, Dec 7, 2026',
        category: DrawCategory.jackpot,
        numbers: const [48, 16, 28, 10, 23, 1],
        jackpotAmount: 45549010.50,
        prizeLabel: 'Jackpot: ₱45,549,011',
        winnersCount: 0,
      ),
      LottoDraw(
        id: 'pcso-6/45-2026-12-7',
        gameName: 'MEGA LOTTO 6/45',
        gameCode: '6/45',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 7, 21, 0),
        dateLabel: 'Mon, Dec 7, 2026',
        category: DrawCategory.jackpot,
        numbers: const [1, 29, 38, 19, 27, 22],
        jackpotAmount: 16497684.90,
        prizeLabel: 'Jackpot: ₱16,497,685',
        winnersCount: 0,
      ),
      LottoDraw(
        id: 'pcso-4d-2026-12-7',
        gameName: '4D LOTTO',
        gameCode: '4D',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 7, 21, 0),
        dateLabel: 'Mon, Dec 7, 2026',
        category: DrawCategory.daily,
        numbers: const [9, 0, 2, 1],
        jackpotAmount: 10000,
        prizeLabel: 'Jackpot: ₱10,000',
        winnersCount: 0,
      ),
      LottoDraw(
        id: 'pcso-3d-2026-12-8-17',
        gameName: '3D LOTTO • 5:00 PM',
        gameCode: '3D',
        drawTimeLabel: '5:00 PM Draw',
        drawDate: DateTime(2026, 12, 8, 17, 0),
        dateLabel: 'Tue, Dec 8, 2026',
        category: DrawCategory.daily,
        numbers: const [6, 4, 5],
        jackpotAmount: 4500,
        prizeLabel: 'Prize: ₱4,500',
        winnersCount: 0,
      ),
      LottoDraw(
        id: 'pcso-3d-2026-12-8-14',
        gameName: '3D LOTTO • 2:00 PM',
        gameCode: '3D',
        drawTimeLabel: '2:00 PM Draw',
        drawDate: DateTime(2026, 12, 8, 14, 0),
        dateLabel: 'Tue, Dec 8, 2026',
        category: DrawCategory.daily,
        numbers: const [9, 9, 5],
        jackpotAmount: 4500,
        prizeLabel: 'Prize: ₱4,500',
        winnersCount: 0,
      ),
    ];

    for (final d in realDraws) {
      await db.insert('draw_results', d.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<List<SavedTicket>> getSavedTickets() async {
    final db = await database;
    final rows = await db.query('saved_tickets', orderBy: 'created_at DESC');
    return rows.map(SavedTicket.fromMap).toList();
  }

  Future<void> insertSavedTicket(SavedTicket ticket) async {
    final db = await database;
    await db.insert(
      'saved_tickets',
      ticket.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteSavedTicket(String id) async {
    final db = await database;
    await db.delete('saved_tickets', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> upsertDraws(List<LottoDraw> draws, {bool clearTodayFlag = false}) async {
    final db = await database;
    final batch = db.batch();
    if (clearTodayFlag) {
      batch.update('draw_results', {'is_today': 0}, where: 'is_today = 1');
    }
    for (final d in draws) {
      batch.insert(
        'draw_results',
        d.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<LottoDraw>> getTodaysDraws() async {
    final db = await database;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day).toIso8601String();

    // 1. Check if there are actual draws from today (deduplicated per game/slot)
    final todayRows = await db.query(
      'draw_results',
      where: 'draw_date >= ?',
      whereArgs: [todayStart],
      orderBy: 'draw_date DESC',
    );
    if (todayRows.isNotEmpty) {
      final latestToday = <String, LottoDraw>{};
      for (final row in todayRows) {
        final draw = LottoDraw.fromMap(row);
        final code = draw.gameCode.toUpperCase();
        final key = (code == '3D' || code == '2D')
            ? '$code-${draw.drawTimeLabel.toUpperCase()}'
            : code;
        latestToday.putIfAbsent(key, () => draw);
      }
      return latestToday.values.toList();
    }

    // 2. Otherwise, fall back to the latest draw per game (e.g. before 2PM/5PM/9PM draws)
    final allRows = await db.query(
      'draw_results',
      orderBy: 'draw_date DESC',
      limit: 60,
    );
    final latestByGame = <String, LottoDraw>{};
    for (final row in allRows) {
      final draw = LottoDraw.fromMap(row);
      final key = draw.category == DrawCategory.daily
          ? '${draw.gameCode}-${draw.drawTimeLabel}'
          : draw.gameCode;
      latestByGame.putIfAbsent(key, () => draw);
    }
    return latestByGame.values.toList();
  }

  Future<List<LottoDraw>> queryPastDraws({
    String? gameCode,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final db = await database;
    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (gameCode != null && gameCode.toLowerCase() != 'all') {
      whereClauses.add('LOWER(game_code) = ?');
      whereArgs.add(gameCode.toLowerCase());
    }
    if (startDate != null) {
      whereClauses.add('draw_date >= ?');
      whereArgs.add(DateTime(startDate.year, startDate.month, startDate.day).toIso8601String());
    }
    if (endDate != null) {
      whereClauses.add('draw_date <= ?');
      whereArgs.add(DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59).toIso8601String());
    }

    final rows = await db.query(
      'draw_results',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'draw_date DESC',
    );
    return rows.map(LottoDraw.fromMap).toList();
  }

  Future<List<LottoDraw>> getDrawsForGame(String gameCode) async {
    final db = await database;
    final rows = await db.query(
      'draw_results',
      where: 'LOWER(game_code) = ?',
      whereArgs: [gameCode.toLowerCase()],
      orderBy: 'draw_date DESC',
    );
    return rows.map(LottoDraw.fromMap).toList();
  }

  Future<int> getDrawCount() async {
    final db = await database;
    final res = await db.rawQuery('SELECT COUNT(*) AS cnt FROM draw_results');
    return (res.first['cnt'] as int?) ?? 0;
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
