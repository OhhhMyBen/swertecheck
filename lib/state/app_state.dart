import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/lotto_models.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/pcso_service.dart';
import '../services/predictor_engine.dart';
import '../services/prize_matcher.dart';
import '../services/tts_service.dart';
import '../theme/swerte_theme.dart';

class _PinnedBetEntry {
  final SavedTicket ticket;
  final String? baselineDrawId;
  final bool revealed;

  const _PinnedBetEntry({
    required this.ticket,
    required this.baselineDrawId,
    required this.revealed,
  });

  Map<String, dynamic> toJson() => {
        'ticket': ticket.toMap(),
        'baseline_draw_id': baselineDrawId,
        'revealed': revealed,
      };

  factory _PinnedBetEntry.fromJson(Map<String, dynamic> json) {
    return _PinnedBetEntry(
      ticket: SavedTicket.fromMap(Map<String, Object?>.from(json['ticket'] as Map)),
      baselineDrawId: json['baseline_draw_id'] as String?,
      revealed: json['revealed'] as bool? ?? false,
    );
  }
}

class SwerteAppState extends ChangeNotifier {
  final DatabaseService _db;
  final PcsoService _pcso;
  final TtsService _tts;
  final NotificationService _notifications;

  SwerteAppState({
    DatabaseService? db,
    PcsoService? pcso,
    TtsService? tts,
    NotificationService? notifications,
  })  : _db = db ?? DatabaseService(),
        _pcso = pcso ?? PcsoService(),
        _tts = tts ?? TtsService(),
        _notifications = notifications ?? NotificationService();

  int _currentTabIndex = 0;
  double _uiScale = 1.15; // 1.00 (100%) to 1.50 (150%)
  SwerteColorMode _colorMode = SwerteColorMode.daylightCrisp;
  String _language = 'en'; // 'en' or 'tl'
  bool _notifyOnNewResults = true;

  String _todayFilter = 'all'; // 'all', 'jackpot', 'daily'
  String _selectedBetGame = 'all'; // 'all', '6/58', '6/55', etc.
  String _pastGameFilter = 'all';
  DateTime _pastStartDate = DateTime(2026, 11, 1);
  DateTime _pastEndDate = DateTime(2026, 12, 9);
  String _predictorGame = '6/55';
  PredictionAlgorithmType _selectedAlgorithm = PredictionAlgorithmType.gemini;
  String _lastUpdatedLabel = 'Tue, Dec 8, 2026 • Updated 9:10 PM';
  bool _isFetchingToday = false;
  bool _isSearchingPast = false;
  bool _isSyncingHistory = false;
  bool _isSpeaking = false;
  String? _historySyncStatus;
  int _cachedDrawCount = 0;
  int _predictorSampleCount = 0;
  String? _fetchStatusMessage;
  List<_PinnedBetEntry> _pinnedTodayBets = [];

  static const List<String> defaultGameOrder = [
    '6/58',
    '6/55',
    '6/49',
    '6/45',
    '6/42',
    '6D',
    '4D',
    '3D',
    '2D',
  ];
  List<String> _gameOrder = List<String>.from(defaultGameOrder);

  List<LottoDraw> _todaysDraws = [];
  List<SavedTicket> _savedTickets = [];
  List<LottoDraw> _pastDraws = [];
  List<LuckyPickSet> _luckySets = [];
  HotColdInsights _hotCold = const HotColdInsights(hotNumbers: [19, 27, 38], coldNumbers: [4, 46, 53]);
  final Map<String, List<LuckyPickSet>> _allLuckySets = {};
  final Map<String, HotColdInsights> _allHotCold = {};
  final Map<String, int> _sampleCountsByGame = {};
  bool _initialized = false;

  int get currentTabIndex => _currentTabIndex;
  double get uiScale => _uiScale;
  SwerteColorMode get colorMode => _colorMode;
  SwertePalette get palette => SwertePalette.of(_colorMode);
  String get language => _language;
  bool get isTagalog => _language == 'tl';
  bool get notifyOnNewResults => _notifyOnNewResults;
  String get todayFilter => _todayFilter;
  String get selectedBetGame => _selectedBetGame;
  String get pastGameFilter => _pastGameFilter;
  DateTime get pastStartDate => _pastStartDate;
  DateTime get pastEndDate => _pastEndDate;
  String get predictorGame => _predictorGame;
  PredictionAlgorithmType get selectedAlgorithm => _selectedAlgorithm;
  String get lastUpdatedLabel => _lastUpdatedLabel;
  bool get isFetchingToday => _isFetchingToday;
  bool get isSearchingPast => _isSearchingPast;
  bool get isSyncingHistory => _isSyncingHistory;
  bool get isSpeaking => _isSpeaking;
  String? get historySyncStatus => _historySyncStatus;
  int get cachedDrawCount => _cachedDrawCount;
  int get predictorSampleCount => _predictorSampleCount;
  String? get fetchStatusMessage => _fetchStatusMessage;
  List<TicketMatchResult> get pinnedTodayBetResults {
    return _pinnedTodayBets.map((entry) {
      if (!entry.revealed) {
        return TicketMatchResult(
          ticket: entry.ticket,
          matchedNumbers: const [],
          matchCount: 0,
          estimatedPrize: 0,
          prizeFormatted: '₱0',
          claimLocation: '',
          statusText: 'Pinned • Waiting for ${entry.ticket.gameCode} result...',
          statusTextTagalog:
              'Naka-pin • Naghihintay ng resulta ng ${entry.ticket.gameCode}...',
          isWinner: false,
          betStatus: BetStatus.waiting,
        );
      }
      return PrizeMatcher.evaluate(entry.ticket, _todaysDraws);
    }).toList();
  }
  bool get initialized => _initialized;

  double get textScaleFactor => _uiScale;

  int get uiScalePercent => (_uiScale * 100).round();

  int get textScaleStepIndex {
    if (_uiScale <= 1.07) return 0; // Normal (100%)
    if (_uiScale <= 1.25) return 1; // Large (115%)
    if (_uiScale <= 1.42) return 2; // Extra Large (135%)
    return 3; // Max (150%)
  }

  String get textScaleBadgeLabel {
    final pct = uiScalePercent;
    return switch (textScaleStepIndex) {
      0 => 'Normal ($pct%)',
      1 => 'Large ($pct%)',
      2 => 'Extra Large ($pct%)',
      _ => 'Max ($pct%)',
    };
  }

  String get pastDateRangeLabel {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final s = '${months[_pastStartDate.month - 1]} ${_pastStartDate.day}';
    final e = '${months[_pastEndDate.month - 1]} ${_pastEndDate.day}, ${_pastEndDate.year}';
    return '$s to $e';
  }

  List<LottoDraw> get filteredTodaysDraws {
    final raw = switch (_todayFilter) {
      'jackpot' => _todaysDraws.where((d) => d.category == DrawCategory.jackpot).toList(),
      'daily' => _todaysDraws.where((d) => d.category == DrawCategory.daily).toList(),
      _ => List<LottoDraw>.from(_todaysDraws),
    };
    raw.sort((a, b) {
      final idxA = _orderIndex(a.gameCode);
      final idxB = _orderIndex(b.gameCode);
      if (idxA != idxB) return idxA.compareTo(idxB);
      return b.drawDate.compareTo(a.drawDate);
    });

    // Deduplicate so each game (or 3D/2D draw time) displays only once on TodayScreen
    final seenKeys = <String>{};
    final deduped = <LottoDraw>[];
    for (final d in raw) {
      final code = d.gameCode.toUpperCase();
      final key = (code == '3D' || code == '2D') ? '$code-${d.drawTimeLabel.toUpperCase()}' : code;
      if (seenKeys.add(key)) {
        deduped.add(d);
      }
    }
    return deduped;
  }

  List<String> get gameOrder => List.unmodifiable(_gameOrder);

  int _orderIndex(String gameCode) {
    final idx = _gameOrder.indexWhere((g) => g.toLowerCase() == gameCode.toLowerCase());
    return idx == -1 ? _gameOrder.length : idx;
  }

  List<SavedTicket> get savedTickets => List.unmodifiable(_savedTickets);

  List<TicketMatchResult> get ticketMatches {
    return _savedTickets.map((t) => PrizeMatcher.evaluate(t, _todaysDraws)).toList();
  }

  List<TicketMatchResult> get filteredTicketMatches {
    if (_selectedBetGame == 'all') return ticketMatches;
    return ticketMatches
        .where((m) => m.ticket.gameCode.toLowerCase() == _selectedBetGame.toLowerCase())
        .toList();
  }

  void setSelectedBetGame(String gameCode) {
    if (_selectedBetGame == gameCode) return;
    _selectedBetGame = gameCode;
    notifyListeners();
  }

  Future<void> addPinnedTodayBet({
    required String gameCode,
    required List<int> numbers,
  }) async {
    final isDaily = !gameCode.startsWith('6/');
    final gameName = switch (gameCode) {
      '6/58' => 'Ultra Lotto 6/58',
      '6/55' => 'Grand Lotto 6/55',
      '6/49' => 'Super Lotto 6/49',
      '6/45' => 'Mega Lotto 6/45',
      '6/42' => 'Lotto 6/42',
      '6D' => '6D Lotto',
      '4D' => '4D Lotto',
      '2D' => '2D Lotto (All Draws)',
      _ => '3D Lotto (All Draws)',
    };
    final latestForGame = _todaysDraws.where(
      (d) => d.gameCode.toLowerCase() == gameCode.toLowerCase(),
    );
    final baselineId = latestForGame.isNotEmpty ? latestForGame.first.id : null;
    final countForGame =
        _pinnedTodayBets.where((b) => b.ticket.gameCode.toLowerCase() == gameCode.toLowerCase()).length +
            1;
    final ticket = SavedTicket(
      id: 'pinned-${DateTime.now().microsecondsSinceEpoch}',
      title: isTagalog ? 'Taya #$countForGame ($gameCode)' : "Bet #$countForGame ($gameCode)",
      gameName: gameName,
      gameCode: gameCode,
      category: isDaily ? DrawCategory.daily : DrawCategory.jackpot,
      numbers: numbers,
      createdAt: DateTime.now(),
    );
    _pinnedTodayBets.add(
      _PinnedBetEntry(
        ticket: ticket,
        baselineDrawId: baselineId,
        revealed: false,
      ),
    );
    notifyListeners();
    await _savePrefs();
  }

  Future<void> removePinnedTodayBet(String ticketId) async {
    _pinnedTodayBets.removeWhere((b) => b.ticket.id == ticketId);
    notifyListeners();
    await _savePrefs();
  }

  TicketMatchResult? get topWinningMatch {
    final winners = ticketMatches.where((m) => m.isWinner).toList();
    if (winners.isEmpty) return null;
    winners.sort((a, b) => b.estimatedPrize.compareTo(a.estimatedPrize));
    return winners.first;
  }

  List<LottoDraw> get filteredPastDraws => List.unmodifiable(_pastDraws);

  List<LuckyPickSet> get luckySets => List.unmodifiable(_luckySets);

  HotColdInsights get hotCold => _hotCold;

  static const List<String> predictorGames = ['6/58', '6/55', '6/49', '6/45', '6/42', '6D', '3D'];

  List<String> get orderedPredictorGames {
    final list = _gameOrder.where((g) => predictorGames.contains(g)).toList();
    for (final g in predictorGames) {
      if (!list.contains(g)) list.add(g);
    }
    return list;
  }

  List<LuckyPickSet> luckySetsFor(String gameCode) =>
      List.unmodifiable(_allLuckySets[gameCode] ?? const []);

  HotColdInsights hotColdFor(String gameCode) =>
      _allHotCold[gameCode] ?? const HotColdInsights(hotNumbers: [], coldNumbers: []);

  int sampleCountFor(String gameCode) => _sampleCountsByGame[gameCode] ?? 0;

  Future<void> initialize({bool fetchRemoteOnStart = true}) async {
    if (_initialized) return;
    try {
      await _loadPrefs();
      await _reloadFromDb();
      await _recomputePredictor();
    } catch (e) {
      debugPrint('SwerteAppState initialize fallback: $e');
      _loadFallbackInMemory();
    } finally {
      _initialized = true;
      notifyListeners();
    }

    if (fetchRemoteOnStart) {
      try {
        await refreshTodaysResults(silent: true);
      } catch (e) {
        debugPrint('Remote fetch on start skipped: $e');
      }
    }
    if (_notifyOnNewResults) {
      try {
        await _notifications.scheduleDailyDrawAlerts(enabled: true, isTagalog: isTagalog);
      } catch (e) {
        debugPrint('Notification schedule skipped: $e');
      }
    }
  }

  void _loadFallbackInMemory() {
    if (_todaysDraws.isEmpty) {
      _todaysDraws = [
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
      ];
    }
    if (_allLuckySets.isEmpty) {
      for (final g in predictorGames) {
        final subset = _todaysDraws.where((d) => d.gameCode == g).toList();
        _sampleCountsByGame[g] = subset.length;
        _allHotCold[g] = PredictorEngine.computeHotCold(subset, g);
        _allLuckySets[g] = PredictorEngine.generateLuckySets(subset, g);
      }
      _luckySets = _allLuckySets[_predictorGame] ?? const [];
      _hotCold = _allHotCold[_predictorGame] ?? _hotCold;
    }
  }

  Future<void> _loadPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _uiScale = (prefs.getDouble('ui_scale') ?? 1.15).clamp(1.0, 1.5);
      final modeIdx = prefs.getInt('color_mode') ?? 0;
      if (modeIdx >= 0 && modeIdx < SwerteColorMode.values.length) {
        _colorMode = SwerteColorMode.values[modeIdx];
      }
      _language = prefs.getString('language') ?? 'en';
      _notifyOnNewResults = prefs.getBool('notify_results') ?? true;
      _lastUpdatedLabel = prefs.getString('last_updated') ?? _lastUpdatedLabel;
      final savedOrder = prefs.getStringList('game_order');
      if (savedOrder != null && savedOrder.isNotEmpty) {
        final valid = savedOrder.where((g) => defaultGameOrder.contains(g)).toList();
        for (final g in defaultGameOrder) {
          if (!valid.contains(g)) valid.add(g);
        }
        _gameOrder = valid;
      }
      final algoIdx = prefs.getInt('prediction_algorithm') ?? 0;
      if (algoIdx >= 0 && algoIdx < PredictionAlgorithmType.values.length) {
        _selectedAlgorithm = PredictionAlgorithmType.values[algoIdx];
      }
      final pinnedListJson = prefs.getString('pinned_today_bets');
      if (pinnedListJson != null && pinnedListJson.isNotEmpty) {
        final decoded = jsonDecode(pinnedListJson) as List<dynamic>;
        _pinnedTodayBets = decoded
            .map((e) => _PinnedBetEntry.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
    } catch (_) {
      // Fallback to defaults if SharedPreferences isn't available
    }
  }

  Future<void> _savePrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('ui_scale', _uiScale);
      await prefs.setInt('color_mode', _colorMode.index);
      await prefs.setString('language', _language);
      await prefs.setBool('notify_results', _notifyOnNewResults);
      await prefs.setString('last_updated', _lastUpdatedLabel);
      await prefs.setStringList('game_order', _gameOrder);
      await prefs.setInt('prediction_algorithm', _selectedAlgorithm.index);
      if (_pinnedTodayBets.isNotEmpty) {
        await prefs.setString(
          'pinned_today_bets',
          jsonEncode(_pinnedTodayBets.map((e) => e.toJson()).toList()),
        );
      } else {
        await prefs.remove('pinned_today_bets');
      }
    } catch (_) {}
  }

  Future<void> _reloadFromDb() async {
    _todaysDraws = await _db.getTodaysDraws();
    _savedTickets = await _db.getSavedTickets();
    _pastDraws = await _db.queryPastDraws(
      gameCode: _pastGameFilter,
      startDate: _pastStartDate,
      endDate: _pastEndDate,
    );
    _cachedDrawCount = await _db.getDrawCount();
  }

  Future<void> _recomputePredictor() async {
    for (final game in predictorGames) {
      var history = await _db.getDrawsForGame(game);
      if (history.isEmpty) {
        history = _todaysDraws
            .where((d) => d.gameCode.toLowerCase() == game.toLowerCase())
            .toList();
      }
      _sampleCountsByGame[game] = history.length;
      _allHotCold[game] = PredictorEngine.computeHotCold(
        history,
        game,
        algorithm: _selectedAlgorithm,
      );
      _allLuckySets[game] = PredictorEngine.generateLuckySets(
        history,
        game,
        algorithm: _selectedAlgorithm,
      );
    }

    _predictorSampleCount = _sampleCountsByGame[_predictorGame] ?? 0;
    _hotCold = _allHotCold[_predictorGame] ?? _hotCold;
    _luckySets = _allLuckySets[_predictorGame] ?? _luckySets;
  }

  void setTabIndex(int index) {
    if (_currentTabIndex == index) return;
    _currentTabIndex = index;
    notifyListeners();
  }

  Future<void> reorderGame(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _gameOrder.length || newIndex < 0 || newIndex >= _gameOrder.length) {
      return;
    }
    final item = _gameOrder.removeAt(oldIndex);
    _gameOrder.insert(newIndex, item);
    notifyListeners();
    await _savePrefs();
  }

  Future<void> resetGameOrder() async {
    _gameOrder = List<String>.from(defaultGameOrder);
    notifyListeners();
    await _savePrefs();
  }

  Future<void> setUiScale(double scale) async {
    _uiScale = scale.clamp(1.0, 1.5);
    notifyListeners();
    await _savePrefs();
  }

  Future<void> setTextScaleStep(int step) async {
    final clamped = step.clamp(0, 3);
    final value = switch (clamped) {
      0 => 1.00,
      1 => 1.15,
      2 => 1.35,
      _ => 1.50,
    };
    await setUiScale(value);
  }

  Future<void> setColorMode(SwerteColorMode mode) async {
    if (_colorMode == mode) return;
    _colorMode = mode;
    notifyListeners();
    await _savePrefs();
  }

  Future<void> setLanguage(String lang) async {
    if (_language == lang) return;
    _language = lang;
    notifyListeners();
    await _savePrefs();
    if (_notifyOnNewResults) {
      await _notifications.scheduleDailyDrawAlerts(enabled: true, isTagalog: isTagalog);
    }
  }

  Future<void> toggleNotify() async {
    _notifyOnNewResults = !_notifyOnNewResults;
    notifyListeners();
    await _savePrefs();
    await _notifications.scheduleDailyDrawAlerts(
      enabled: _notifyOnNewResults,
      isTagalog: isTagalog,
    );
  }

  void setTodayFilter(String filter) {
    _todayFilter = filter;
    notifyListeners();
  }

  Future<void> refreshTodaysResults({bool silent = false}) async {
    _isFetchingToday = true;
    _fetchStatusMessage = null;
    notifyListeners();

    try {
      final result = await _pcso.fetchTodaysResults();
      if (result.fromNetwork && result.draws.isNotEmpty) {
        try {
          await _db.upsertDraws(result.draws, clearTodayFlag: true);
          _todaysDraws = await _db.getTodaysDraws();
        } catch (_) {
          _todaysDraws = result.draws;
        }
        _fetchStatusMessage = isTagalog
            ? 'Nakuha ang pinakabagong resulta mula sa PCSO!'
            : 'Updated from pcso.gov.ph!';
      } else {
        try {
          _todaysDraws = await _db.getTodaysDraws();
        } catch (_) {}
        if (!silent) {
          _fetchStatusMessage = result.errorMessage ??
              (isTagalog
                  ? 'Ipinapakita ang naka-cache na resulta.'
                  : 'Showing latest cached PCSO results.');
        }
      }
      _lastUpdatedLabel = _formatTimestamp(result.fetchedAt);

      // Update each pinned bet when a new result comes out for its game
      if (_pinnedTodayBets.isNotEmpty) {
        final updatedBets = <_PinnedBetEntry>[];
        for (final entry in _pinnedTodayBets) {
          final latestForGame = _todaysDraws.where(
            (d) => d.gameCode.toLowerCase() == entry.ticket.gameCode.toLowerCase(),
          );
          if (latestForGame.isEmpty) {
            updatedBets.add(entry);
            continue;
          }
          final latestId = latestForGame.first.id;
          if (entry.revealed && latestId != entry.baselineDrawId) {
            // A subsequent new result came out after it was already revealed -> remove it
            continue;
          } else if (!entry.revealed && latestId != entry.baselineDrawId) {
            updatedBets.add(
              _PinnedBetEntry(
                ticket: entry.ticket,
                baselineDrawId: latestId,
                revealed: true,
              ),
            );
          } else {
            updatedBets.add(entry);
          }
        }
        _pinnedTodayBets = updatedBets;
      }
    } catch (e) {
      debugPrint('refreshTodaysResults error: $e');
    } finally {
      _isFetchingToday = false;
      try {
        await _recomputePredictor();
      } catch (_) {}
      await _savePrefs();
      notifyListeners();
    }

    final win = topWinningMatch;
    if (win != null && _notifyOnNewResults && !silent) {
      await _notifications.showMatchAlert(
        title: isTagalog ? 'Nanalo ang Tiket Mo!' : 'Ticket Match Found!',
        body: isTagalog ? win.statusTextTagalog : win.statusText,
      );
    }
  }

  Future<void> toggleSpeakTodaysResults() async {
    if (_isSpeaking) {
      await stopSpeaking();
      return;
    }
    await speakTodaysResults();
  }

  Future<void> speakTodaysResults() async {
    final draws = filteredTodaysDraws;
    if (draws.isEmpty) return;

    final buf = StringBuffer();
    if (isTagalog) {
      buf.write('Narito ang mga panalong numero sa PCSO Lotto. ');
    } else {
      buf.write("Here are the latest PCSO Lotto winning numbers. ");
    }

    for (final d in draws) {
      final spokenGame = d.gameName.replaceAll('/', ' ').replaceAll('•', '');
      final spokenNums = d.numbers.map((n) => n.toString()).join(', ');
      buf.write('$spokenGame: $spokenNums. ');
    }

    _isSpeaking = true;
    notifyListeners();

    final started = await _tts.speak(
      buf.toString(),
      isTagalog: isTagalog,
      onFinished: () {
        if (_isSpeaking) {
          _isSpeaking = false;
          notifyListeners();
        }
      },
    );

    if (!started && _isSpeaking) {
      _isSpeaking = false;
      notifyListeners();
    }
  }

  Future<void> stopSpeaking() async {
    _isSpeaking = false;
    notifyListeners();
    await _tts.stop();
  }

  Future<void> searchPastDraws({
    required String gameCode,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    _pastGameFilter = gameCode;
    _pastStartDate = startDate;
    _pastEndDate = endDate;

    // 1. Show cached SQLite results immediately
    try {
      _pastDraws = await _db.queryPastDraws(
        gameCode: gameCode,
        startDate: startDate,
        endDate: endDate,
      );
    } catch (_) {}

    _isSearchingPast = true;
    notifyListeners();

    // 2. Refresh from network in background and update list
    try {
      final remote = await _pcso.searchDraws(
        gameCode: gameCode,
        startDate: startDate,
        endDate: endDate,
      );
      if (remote.fromNetwork && remote.draws.isNotEmpty) {
        try {
          await _db.upsertDraws(remote.draws);
          _pastDraws = await _db.queryPastDraws(
            gameCode: gameCode,
            startDate: startDate,
            endDate: endDate,
          );
          _cachedDrawCount = await _db.getDrawCount();
        } catch (_) {
          _pastDraws = remote.draws;
        }
      }
    } catch (e) {
      debugPrint('searchPastDraws network error: $e');
    } finally {
      _isSearchingPast = false;
      notifyListeners();
    }
  }

  Future<void> syncAllGamesHistory({int pagesPerGame = 1}) async {
    if (_isSyncingHistory) return;
    _isSyncingHistory = true;
    _historySyncStatus = isTagalog
        ? 'Kinukuha ang kasaysayan ng 6/58–6D...'
        : 'Syncing history (6/58–6D)...';
    notifyListeners();

    try {
      final result = await _pcso
          .fetchAllGamesHistory(
            maxPagesPerGame: pagesPerGame,
            onProgress: (game, total) {
              _historySyncStatus = isTagalog
                  ? 'Kinukuha ang $game ($total na resulta)...'
                  : 'Syncing $game ($total draws fetched)...';
              notifyListeners();
            },
          )
          .timeout(
            const Duration(seconds: 12),
            onTimeout: () => PcsoFetchResult(
              draws: const [],
              fromNetwork: false,
              fetchedAt: DateTime.now(),
              errorMessage: isTagalog
                  ? 'Nag-timeout ang pag-sync. Subukan ulit.'
                  : 'Sync timed out. Showing cached results.',
            ),
          );

      if (result.fromNetwork && result.draws.isNotEmpty) {
        await _db.upsertDraws(result.draws);
        await _reloadFromDb();
        await _recomputePredictor();
        _historySyncStatus = isTagalog
            ? 'Na-save ang $_cachedDrawCount na opisyal na resulta!'
            : 'Synced! $_cachedDrawCount official draws cached offline.';
      } else {
        _historySyncStatus = result.errorMessage ??
            (isTagalog ? 'Hindi maabot ang server.' : 'Could not reach history feed.');
      }
    } catch (e) {
      _historySyncStatus = isTagalog
          ? 'May error sa pag-sync. Gamit ang cache.'
          : 'Sync error. Using cached draws.';
    } finally {
      _isSyncingHistory = false;
      notifyListeners();
    }
  }

  Future<void> setPredictionAlgorithm(PredictionAlgorithmType type) async {
    if (_selectedAlgorithm == type) return;
    _selectedAlgorithm = type;
    await _recomputePredictor();
    notifyListeners();
    await _savePrefs();
  }

  Future<void> setPredictorGame(String game) async {
    if (_predictorGame == game) return;
    _predictorGame = game;
    await _recomputePredictor();
    notifyListeners();

    if (_predictorSampleCount < 3) {
      try {
        final now = DateTime.now();
        final remote = await _pcso.searchDraws(
          gameCode: game,
          startDate: now.subtract(const Duration(days: 30)),
          endDate: now,
        );
        if (remote.fromNetwork && remote.draws.isNotEmpty) {
          await _db.upsertDraws(remote.draws);
          _cachedDrawCount = await _db.getDrawCount();
          await _recomputePredictor();
          notifyListeners();
        }
      } catch (_) {}
    }
  }

  Future<void> generateLuckySets() async {
    if (_predictorSampleCount < 3) {
      try {
        final now = DateTime.now();
        final remote = await _pcso.searchDraws(
          gameCode: _predictorGame,
          startDate: now.subtract(const Duration(days: 30)),
          endDate: now,
        );
        if (remote.fromNetwork && remote.draws.isNotEmpty) {
          await _db.upsertDraws(remote.draws);
          _cachedDrawCount = await _db.getDrawCount();
        }
      } catch (_) {}
    }
    await _recomputePredictor();
    notifyListeners();
  }

  Future<void> toggleSaveLuckySetForGame(String gameCode, int index) async {
    final sets = _allLuckySets[gameCode];
    if (sets == null || index < 0 || index >= sets.length) return;
    final current = sets[index];
    final nextSaved = !current.isSaved;
    sets[index] = current.copyWith(isSaved: nextSaved);
    if (gameCode == _predictorGame) {
      _luckySets = List<LuckyPickSet>.from(sets);
    }

    final ticketId = 'lucky-$gameCode-${current.label}';
    if (nextSaved) {
      final isDigit = gameCode == '3D' || gameCode == '6D';
      final gameName = switch (gameCode) {
        '6/58' => 'Ultra Lotto 6/58',
        '6/55' => 'Grand Lotto 6/55',
        '6/49' => 'Super Lotto 6/49',
        '6/45' => 'Mega Lotto 6/45',
        '6/42' => 'Lotto 6/42',
        '6D' => '6D Lotto',
        _ => '3D Lotto (All Draws)',
      };
      final ticket = SavedTicket(
        id: ticketId,
        title: 'Lucky Pick ${current.label} ($gameCode)',
        gameName: gameName,
        gameCode: gameCode,
        category: isDigit ? DrawCategory.daily : DrawCategory.jackpot,
        numbers: current.numbers,
        createdAt: DateTime.now(),
      );
      await _db.insertSavedTicket(ticket);
    } else {
      await _db.deleteSavedTicket(ticketId);
    }

    _savedTickets = await _db.getSavedTickets();
    notifyListeners();
  }

  Future<void> toggleSaveLuckySet(int index) =>
      toggleSaveLuckySetForGame(_predictorGame, index);

  Future<void> addSavedTicket({
    required String title,
    required String gameCode,
    required List<int> numbers,
  }) async {
    final isDaily = !gameCode.startsWith('6/');
    final gameName = switch (gameCode) {
      '6/58' => 'Ultra Lotto 6/58',
      '6/55' => 'Grand Lotto 6/55',
      '6/49' => 'Super Lotto 6/49',
      '6/45' => 'Mega Lotto 6/45',
      '6/42' => 'Lotto 6/42',
      '6D' => '6D Lotto',
      '4D' => '4D Lotto',
      '2D' => '2D Lotto (All Draws)',
      _ => '3D Lotto (All Draws)',
    };
    final ticket = SavedTicket(
      id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      gameName: gameName,
      gameCode: gameCode,
      category: isDaily ? DrawCategory.daily : DrawCategory.jackpot,
      numbers: numbers,
      createdAt: DateTime.now(),
    );
    await _db.insertSavedTicket(ticket);
    _savedTickets = await _db.getSavedTickets();
    notifyListeners();
  }

  Future<void> deleteSavedTicket(String id) async {
    await _db.deleteSavedTicket(id);
    _savedTickets = await _db.getSavedTickets();
    notifyListeners();
  }

  String _formatTimestamp(DateTime dt) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final wd = weekdays[dt.weekday - 1];
    final mo = months[dt.month - 1];
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$wd, $mo ${dt.day}, ${dt.year} • Updated $hour12:$min $ampm';
  }
}
