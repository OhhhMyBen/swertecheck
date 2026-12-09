import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/lotto_models.dart';

class DatabaseService {
  Database? _db;
  final bool inMemory;

  DatabaseService({this.inMemory = false});

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = inMemory
        ? inMemoryDatabasePath
        : p.join(await getDatabasesPath(), 'swertecheck.db');

    return openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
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

        await _seedInitialData(db);
      },
    );
  }

  Future<void> _seedInitialData(Database db) async {
    final seedTickets = [
      SavedTicket(
        id: 'ticket-dad-birthday',
        title: "Dad's Birthday Numbers",
        gameName: 'Grand Lotto 6/55',
        gameCode: '6/55',
        category: DrawCategory.jackpot,
        numbers: const [5, 11, 19, 28, 42, 50],
        createdAt: DateTime(2026, 12, 1),
      ),
      SavedTicket(
        id: 'ticket-lucky-3d',
        title: 'My Lucky 3D Combo',
        gameName: '3D Lotto (All Draws)',
        gameCode: '3D',
        category: DrawCategory.daily,
        numbers: const [7, 2, 9],
        createdAt: DateTime(2026, 12, 2),
      ),
    ];

    for (final t in seedTickets) {
      await db.insert('saved_tickets', t.toMap());
    }

    final seedDraws = [
      // Today's draws
      LottoDraw(
        id: 'today-658-2026-12-08',
        gameName: 'ULTRA LOTTO 6/58',
        gameCode: '6/58',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 8, 21, 0),
        dateLabel: 'Tue, Dec 8, 2026',
        category: DrawCategory.jackpot,
        numbers: const [8, 14, 23, 37, 49, 56],
        jackpotAmount: 142500000,
        prizeLabel: 'Jackpot: ₱142,500,000',
        winnersCount: 0,
        winnersLabel: '0 Winners',
        isToday: true,
      ),
      LottoDraw(
        id: 'today-655-2026-12-08',
        gameName: 'GRAND LOTTO 6/55',
        gameCode: '6/55',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 8, 21, 0),
        dateLabel: 'Tue, Dec 8, 2026',
        category: DrawCategory.jackpot,
        numbers: const [5, 19, 24, 33, 42, 54],
        jackpotAmount: 51200000,
        prizeLabel: 'Jackpot: ₱51,200,000',
        winnersCount: 0,
        winnersLabel: '0 Winners',
        isToday: true,
      ),
      LottoDraw(
        id: 'today-3d-2026-12-08-9pm',
        gameName: '3D LOTTO • 9:00 PM',
        gameCode: '3D',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 8, 21, 0),
        dateLabel: 'Dec 8, 2026',
        category: DrawCategory.daily,
        numbers: const [4, 9, 2],
        jackpotAmount: 4500,
        prizeLabel: 'Prize: ₱4,500 • 312 Winners',
        winnersCount: 312,
        isToday: true,
      ),
      LottoDraw(
        id: 'today-2d-2026-12-08-9pm',
        gameName: '2D LOTTO • 9:00 PM',
        gameCode: '2D',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 8, 21, 0),
        dateLabel: 'Dec 8, 2026',
        category: DrawCategory.daily,
        numbers: const [12, 27],
        jackpotAmount: 4000,
        prizeLabel: 'Prize: ₱4,000 • 418 Winners',
        winnersCount: 418,
        isToday: true,
      ),

      // Past draws (also feed Lucky Picks statistical engine)
      LottoDraw(
        id: 'past-655-2026-12-07',
        gameName: 'Grand Lotto 6/55',
        gameCode: '6/55',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 7, 21, 0),
        dateLabel: 'Mon, Dec 7, 2026',
        category: DrawCategory.jackpot,
        numbers: const [1, 19, 22, 27, 29, 38],
        jackpotAmount: 45549010,
        prizeLabel: 'Jackpot: ₱45,549,010',
        winnersCount: 0,
      ),
      LottoDraw(
        id: 'past-642-2026-12-05',
        gameName: 'Lotto 6/42',
        gameCode: '6/42',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 5, 21, 0),
        dateLabel: 'Sat, Dec 5, 2026',
        category: DrawCategory.jackpot,
        numbers: const [2, 19, 24, 25, 27, 29],
        jackpotAmount: 25852900,
        prizeLabel: 'Jackpot: ₱25,852,900',
        winnersCount: 0,
      ),
      LottoDraw(
        id: 'past-3d-2026-12-07-5pm',
        gameName: '3D Lotto 5:00 PM',
        gameCode: '3D',
        drawTimeLabel: '5:00 PM Draw',
        drawDate: DateTime(2026, 12, 7, 17, 0),
        dateLabel: 'Mon, Dec 7, 2026',
        category: DrawCategory.daily,
        numbers: const [8, 1, 5],
        jackpotAmount: 4500,
        prizeLabel: '184 Winners',
        winnersCount: 184,
      ),
      LottoDraw(
        id: 'past-658-2026-12-06',
        gameName: 'Ultra Lotto 6/58',
        gameCode: '6/58',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 6, 21, 0),
        dateLabel: 'Sun, Dec 6, 2026',
        category: DrawCategory.jackpot,
        numbers: const [6, 15, 27, 34, 47, 55],
        jackpotAmount: 138200000,
        prizeLabel: 'Jackpot: ₱138,200,000',
        winnersCount: 0,
      ),
      LottoDraw(
        id: 'past-655-2026-12-04',
        gameName: 'Grand Lotto 6/55',
        gameCode: '6/55',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 4, 21, 0),
        dateLabel: 'Fri, Dec 4, 2026',
        category: DrawCategory.jackpot,
        numbers: const [7, 19, 27, 38, 41, 52],
        jackpotAmount: 42100000,
        prizeLabel: 'Jackpot: ₱42,100,000',
        winnersCount: 0,
      ),
      LottoDraw(
        id: 'past-649-2026-12-03',
        gameName: 'Super Lotto 6/49',
        gameCode: '6/49',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 3, 21, 0),
        dateLabel: 'Thu, Dec 3, 2026',
        category: DrawCategory.jackpot,
        numbers: const [4, 12, 18, 31, 40, 48],
        jackpotAmount: 62110400,
        prizeLabel: 'Jackpot: ₱62,110,400',
        winnersCount: 0,
      ),
      LottoDraw(
        id: 'past-645-2026-12-02',
        gameName: 'Mega Lotto 6/45',
        gameCode: '6/45',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 2, 21, 0),
        dateLabel: 'Wed, Dec 2, 2026',
        category: DrawCategory.jackpot,
        numbers: const [3, 11, 20, 29, 36, 44],
        jackpotAmount: 31400000,
        prizeLabel: 'Jackpot: ₱31,400,000',
        winnersCount: 0,
      ),
      LottoDraw(
        id: 'past-6d-2026-12-03',
        gameName: '6D Lotto',
        gameCode: '6D',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 3, 21, 0),
        dateLabel: 'Thu, Dec 3, 2026',
        category: DrawCategory.daily,
        numbers: const [3, 8, 1, 9, 4, 2],
        jackpotAmount: 150000,
        prizeLabel: 'Prize: ₱150,000 • 2 Winners',
        winnersCount: 2,
      ),
      LottoDraw(
        id: 'past-4d-2026-12-04',
        gameName: '4D Lotto',
        gameCode: '4D',
        drawTimeLabel: '9:00 PM Draw',
        drawDate: DateTime(2026, 12, 4, 21, 0),
        dateLabel: 'Fri, Dec 4, 2026',
        category: DrawCategory.daily,
        numbers: const [5, 2, 9, 7],
        jackpotAmount: 10000,
        prizeLabel: 'Prize: ₱10,000 • 18 Winners',
        winnersCount: 18,
      ),
    ];

    for (final d in seedDraws) {
      await db.insert('draw_results', d.toMap());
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
    final rows = await db.query(
      'draw_results',
      where: 'is_today = 1',
      orderBy: 'draw_date DESC',
    );
    return rows.map(LottoDraw.fromMap).toList();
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

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
