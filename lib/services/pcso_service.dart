import 'dart:convert';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;
import '../models/lotto_models.dart';

class PcsoFetchResult {
  final List<LottoDraw> draws;
  final bool fromNetwork;
  final DateTime fetchedAt;
  final String? errorMessage;

  const PcsoFetchResult({
    required this.draws,
    required this.fromNetwork,
    required this.fetchedAt,
    this.errorMessage,
  });
}

class PcsoService {
  static const String endpointUrl = 'https://www.pcso.gov.ph/SearchLottoResult.aspx';
  static const String philNewsApiBase = 'https://philnews.ph/wp-json/wp/v2/posts';
  static const int philNewsPcsoCategoryId = 89143;

  final http.Client _client;

  PcsoService({http.Client? client}) : _client = client ?? http.Client();

  static const _headers = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36',
    'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
    'Accept-Language': 'en-US,en;q=0.9',
  };

  Future<PcsoFetchResult> fetchTodaysResults() async {
    final now = DateTime.now();
    // 1. Try direct PCSO portal first
    final direct = await _tryDirectPcso(
      gameCode: 'all',
      startDate: now.subtract(const Duration(days: 7)),
      endDate: now,
      markAsToday: true,
    );
    if (direct.fromNetwork && direct.draws.isNotEmpty) {
      return direct;
    }

    // 2. Fallback to live PCSO results feed via PhilNews WP JSON API (fast 25-post fetch)
    return _fetchFromPhilNews(
      startDate: now.subtract(const Duration(days: 7)),
      endDate: now,
      gameCode: 'all',
      markLatestAsToday: true,
      perPage: 25,
    );
  }

  Future<PcsoFetchResult> searchDraws({
    required String gameCode,
    required DateTime startDate,
    required DateTime endDate,
    bool markAsToday = false,
  }) async {
    final direct = await _tryDirectPcso(
      gameCode: gameCode,
      startDate: startDate,
      endDate: endDate,
      markAsToday: markAsToday,
    );
    if (direct.fromNetwork && direct.draws.isNotEmpty) {
      return direct;
    }

    return _fetchFromPhilNews(
      startDate: startDate,
      endDate: endDate,
      gameCode: gameCode,
      markLatestAsToday: markAsToday,
    );
  }

  /// Fetches full historical draw results for 6/58, 6/55, 6/49, 6/45, 6/42, and 6D Lotto.
  Future<PcsoFetchResult> fetchAllGamesHistory({
    int maxPagesPerGame = 3,
    void Function(String gameCode, int totalFetched)? onProgress,
  }) async {
    final fetchedAt = DateTime.now();
    const targets = [
      ('6/58', '6/58 LOTTO RESULT'),
      ('6/55', '6/55 LOTTO RESULT'),
      ('6/49', '6/49 LOTTO RESULT'),
      ('6/45', '6/45 LOTTO RESULT'),
      ('6/42', '6/42 LOTTO RESULT'),
      ('6D', '6D LOTTO RESULT'),
    ];

    final allDraws = <String, LottoDraw>{};
    var anySuccess = false;

    for (final (gameCode, searchQuery) in targets) {
      for (var page = 1; page <= maxPagesPerGame; page++) {
        try {
          final uri = Uri.parse(philNewsApiBase).replace(
            queryParameters: {
              'categories': philNewsPcsoCategoryId.toString(),
              'search': searchQuery,
              'per_page': '100',
              'page': page.toString(),
              '_fields': 'date,title,content',
            },
          );
          final resp = await _client
              .get(uri, headers: {'Accept': 'application/json', 'User-Agent': _headers['User-Agent']!})
              .timeout(const Duration(seconds: 15));

          if (resp.statusCode != 200) break;

          final list = jsonDecode(resp.body) as List<dynamic>;
          if (list.isEmpty) break;
          anySuccess = true;

          for (final item in list) {
            final map = item as Map<String, dynamic>;
            final contentHtml =
                (map['content'] as Map<String, dynamic>?)?['rendered'] as String? ?? '';
            final postDateStr = map['date'] as String? ?? '';
            final fallbackDate = DateTime.tryParse(postDateStr) ?? fetchedAt;

            final parsed = parsePhilNewsHtml(contentHtml, fallbackDate: fallbackDate);
            for (final d in parsed) {
              allDraws.putIfAbsent(d.id, () => d);
            }
          }

          onProgress?.call(gameCode, allDraws.length);

          if (list.length < 100) break;
        } catch (_) {
          break;
        }
      }
    }

    final sorted = allDraws.values.toList()..sort((a, b) => b.drawDate.compareTo(a.drawDate));
    return PcsoFetchResult(
      draws: sorted,
      fromNetwork: anySuccess && sorted.isNotEmpty,
      fetchedAt: fetchedAt,
      errorMessage: anySuccess ? null : 'Unable to reach PCSO history feed.',
    );
  }

  Future<PcsoFetchResult> _tryDirectPcso({
    required String gameCode,
    required DateTime startDate,
    required DateTime endDate,
    required bool markAsToday,
  }) async {
    final fetchedAt = DateTime.now();
    try {
      final getResp = await _client
          .get(Uri.parse(endpointUrl), headers: _headers)
          .timeout(const Duration(seconds: 5));

      if (getResp.statusCode != 200) {
        return PcsoFetchResult(draws: const [], fromNetwork: false, fetchedAt: fetchedAt);
      }

      final doc = html_parser.parse(getResp.body);
      final viewState = doc.querySelector('input[name="__VIEWSTATE"]')?.attributes['value'] ?? '';
      final viewStateGen =
          doc.querySelector('input[name="__VIEWSTATEGENERATOR"]')?.attributes['value'] ?? '';
      final eventValidation =
          doc.querySelector('input[name="__EVENTVALIDATION"]')?.attributes['value'] ?? '';

      if (viewState.isEmpty) {
        final directParsed = parseResultsHtml(getResp.body, markAsToday: markAsToday);
        return PcsoFetchResult(
          draws: directParsed,
          fromNetwork: directParsed.isNotEmpty,
          fetchedAt: fetchedAt,
        );
      }

      final formBody = <String, String>{
        '__VIEWSTATE': viewState,
        '__VIEWSTATEGENERATOR': viewStateGen,
        '__EVENTVALIDATION': eventValidation,
        r'ctl00$ctl00$cphContainer$cpContent$ddlStartMonth': _monthName(startDate.month),
        r'ctl00$ctl00$cphContainer$cpContent$ddlStartDate': startDate.day.toString(),
        r'ctl00$ctl00$cphContainer$cpContent$ddlStartYear': startDate.year.toString(),
        r'ctl00$ctl00$cphContainer$cpContent$ddlEndMonth': _monthName(endDate.month),
        r'ctl00$ctl00$cphContainer$cpContent$ddlEndDay': endDate.day.toString(),
        r'ctl00$ctl00$cphContainer$cpContent$ddlEndYear': endDate.year.toString(),
        r'ctl00$ctl00$cphContainer$cpContent$ddlSelectGame': _pcsoGameValue(gameCode),
        r'ctl00$ctl00$cphContainer$cpContent$btnSearch': 'Search Lotto',
      };

      final postResp = await _client
          .post(
            Uri.parse(endpointUrl),
            headers: {
              ..._headers,
              'Content-Type': 'application/x-www-form-urlencoded',
              'Referer': endpointUrl,
            },
            body: formBody,
          )
          .timeout(const Duration(seconds: 8));

      if (postResp.statusCode != 200) {
        return PcsoFetchResult(draws: const [], fromNetwork: false, fetchedAt: fetchedAt);
      }

      final parsed = parseResultsHtml(postResp.body, markAsToday: markAsToday);
      return PcsoFetchResult(
        draws: parsed,
        fromNetwork: parsed.isNotEmpty,
        fetchedAt: fetchedAt,
      );
    } catch (_) {
      return PcsoFetchResult(draws: const [], fromNetwork: false, fetchedAt: fetchedAt);
    }
  }

  Future<PcsoFetchResult> _fetchFromPhilNews({
    required DateTime startDate,
    required DateTime endDate,
    required String gameCode,
    required bool markLatestAsToday,
    int perPage = 100,
  }) async {
    final fetchedAt = DateTime.now();
    try {
      final afterIso = DateTime(startDate.year, startDate.month, startDate.day).toIso8601String();
      final beforeIso =
          DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59).toIso8601String();

      final queryParams = <String, String>{
        'categories': philNewsPcsoCategoryId.toString(),
        'per_page': perPage.toString(),
        '_fields': 'date,title,content',
      };

      if (gameCode.toLowerCase() != 'all') {
        queryParams['search'] = '$gameCode LOTTO RESULT';
      }
      if (!markLatestAsToday) {
        queryParams['after'] = afterIso;
        queryParams['before'] = beforeIso;
      }

      final uri = Uri.parse(philNewsApiBase).replace(queryParameters: queryParams);
      final resp = await _client
          .get(uri, headers: {'Accept': 'application/json', 'User-Agent': _headers['User-Agent']!})
          .timeout(const Duration(seconds: 15));

      if (resp.statusCode != 200) {
        return PcsoFetchResult(
          draws: const [],
          fromNetwork: false,
          fetchedAt: fetchedAt,
          errorMessage: 'Unable to fetch live PCSO results (HTTP ${resp.statusCode}).',
        );
      }

      final list = jsonDecode(resp.body) as List<dynamic>;
      final allParsed = <LottoDraw>[];
      final seenIds = <String>{};

      for (final item in list) {
        final map = item as Map<String, dynamic>;
        final contentHtml = (map['content'] as Map<String, dynamic>?)?['rendered'] as String? ?? '';
        final postDateStr = map['date'] as String? ?? '';
        final fallbackDate = DateTime.tryParse(postDateStr) ?? fetchedAt;

        final parsed = parsePhilNewsHtml(contentHtml, fallbackDate: fallbackDate);
        for (final d in parsed) {
          if (seenIds.add(d.id)) {
            allParsed.add(d);
          }
        }
      }

      final filtered = allParsed.where((d) {
        final day = DateTime(d.drawDate.year, d.drawDate.month, d.drawDate.day);
        final startDay = DateTime(startDate.year, startDate.month, startDate.day);
        final endDay = DateTime(endDate.year, endDate.month, endDate.day);
        final inRange = !day.isBefore(startDay) && !day.isAfter(endDay);
        final matchesGame =
            gameCode.toLowerCase() == 'all' || d.gameCode.toLowerCase() == gameCode.toLowerCase();
        return inRange && matchesGame;
      }).toList();

      filtered.sort((a, b) => b.drawDate.compareTo(a.drawDate));

      final resultList = <LottoDraw>[];
      if (markLatestAsToday && filtered.isNotEmpty) {
        final latestDay = DateTime(
          filtered.first.drawDate.year,
          filtered.first.drawDate.month,
          filtered.first.drawDate.day,
        );
        for (final d in filtered) {
          final dDay = DateTime(d.drawDate.year, d.drawDate.month, d.drawDate.day);
          resultList.add(
            LottoDraw(
              id: d.id,
              gameName: d.gameName,
              gameCode: d.gameCode,
              drawTimeLabel: d.drawTimeLabel,
              drawDate: d.drawDate,
              dateLabel: d.dateLabel,
              category: d.category,
              numbers: d.numbers,
              jackpotAmount: d.jackpotAmount,
              prizeLabel: d.prizeLabel,
              winnersCount: d.winnersCount,
              winnersLabel: d.winnersLabel,
              isToday: dDay == latestDay,
            ),
          );
        }
      } else {
        resultList.addAll(filtered);
      }

      return PcsoFetchResult(
        draws: resultList,
        fromNetwork: resultList.isNotEmpty,
        fetchedAt: fetchedAt,
      );
    } catch (_) {
      return PcsoFetchResult(
        draws: const [],
        fromNetwork: false,
        fetchedAt: fetchedAt,
        errorMessage: 'Offline or unable to reach PCSO results feed. Showing cached results.',
      );
    }
  }

  /// Parses PhilNews daily PCSO summary/game HTML into structured [LottoDraw] items.
  List<LottoDraw> parsePhilNewsHtml(String htmlContent, {required DateTime fallbackDate}) {
    final doc = html_parser.parse(htmlContent);
    final rawText = (doc.body?.text ?? htmlContent).replaceAll(RegExp(r'\s+'), ' ').trim();
    final draws = <LottoDraw>[];

    // 1. Parse 6-ball & 6D/4D patterns (handles both main and "Previous" blocks)
    final pattern6Ball = RegExp(
      r'(6/58|6/55|6/49|6/45|6/42|6-Digit|6\s*Digit|6D|4-Digit|4\s*Digit|4D)\s+(?:Ultra\s+|Grand\s+|Super\s+|Mega\s+)?(?:LOTTO\s+RESULT|Lotto\s+Result|Lotto\s+Winning\s+Numbers|Winning\s+Numbers).*?((?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\s+\d{1,2},\s+\d{4}).*?(?:Winning\s+Number[s]?\s*)?(\d{1,2}(?:-\d{1,2}){3,5})(?:\s+Jackpot\s+Prize\s+₱([\d,]+\.\d{2}))?',
      caseSensitive: false,
    );

    for (final m in pattern6Ball.allMatches(rawText)) {
      final rawGame = m.group(1)!.toUpperCase();
      final dateStr = m.group(2)!;
      final comboStr = m.group(3)!;
      final jackpotStr = m.group(4);

      final nums = comboStr.split('-').map((s) => int.tryParse(s)).whereType<int>().toList();
      if (nums.isEmpty) continue;

      final gameCode = rawGame.contains('6') && rawGame.contains('DIGIT') || rawGame == '6D'
          ? '6D'
          : rawGame.contains('4') && rawGame.contains('DIGIT') || rawGame == '4D'
              ? '4D'
              : rawGame;
      final parsedDate = _parseTextDate(dateStr) ?? fallbackDate;
      final jackpot =
          double.tryParse((jackpotStr ?? '').replaceAll(',', '')) ?? (gameCode == '4D' ? 10000.0 : 0.0);

      final officialName = switch (gameCode) {
        '6/58' => 'ULTRA LOTTO 6/58',
        '6/55' => 'GRAND LOTTO 6/55',
        '6/49' => 'SUPER LOTTO 6/49',
        '6/45' => 'MEGA LOTTO 6/45',
        '6/42' => 'LOTTO 6/42',
        '6D' => '6D LOTTO',
        '4D' => '4D LOTTO',
        _ => gameCode,
      };

      final isJackpot = gameCode.startsWith('6/');
      final id =
          'pcso-${gameCode.toLowerCase()}-${parsedDate.year}-${parsedDate.month}-${parsedDate.day}';

      draws.add(
        LottoDraw(
          id: id,
          gameName: officialName,
          gameCode: gameCode,
          drawTimeLabel: '9:00 PM Draw',
          drawDate: DateTime(parsedDate.year, parsedDate.month, parsedDate.day, 21, 0),
          dateLabel: _formatDateLabel(parsedDate),
          category: isJackpot ? DrawCategory.jackpot : DrawCategory.daily,
          numbers: nums,
          jackpotAmount: jackpot,
          prizeLabel: jackpot > 0 ? 'Jackpot: ₱${_formatCurrency(jackpot)}' : 'Official PCSO Draw',
          winnersCount: 0,
          winnersLabel: 'Official PCSO',
        ),
      );
    }

    // 2. Parse Swertres (3D) & EZ2 (2D) draws
    _parseDailyDigitSection(
      rawText: rawText,
      sectionRegex: RegExp(
        r'(?:Swertres|3D)\s+(?:Lotto\s+)?Result[^0-9]*((?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\s+\d{1,2},\s+\d{4}).*?2:00\s*PM\s+(\d-\d-\d)\s+5:00\s*PM\s+(\d-\d-\d)\s+9:00\s*PM\s+(\d-\d-\d)',
        caseSensitive: false,
      ),
      gameCode: '3D',
      baseName: '3D LOTTO',
      prizeAmount: 4500,
      fallbackDate: fallbackDate,
      out: draws,
    );

    _parseDailyDigitSection(
      rawText: rawText,
      sectionRegex: RegExp(
        r'(?:EZ2|2D)\s+(?:Lotto\s+)?Result[^0-9]*((?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\s+\d{1,2},\s+\d{4}).*?2:00\s*PM\s+(\d{1,2}-\d{1,2})\s+5:00\s*PM\s+(\d{1,2}-\d{1,2})\s+9:00\s*PM\s+(\d{1,2}-\d{1,2})',
        caseSensitive: false,
      ),
      gameCode: '2D',
      baseName: '2D LOTTO',
      prizeAmount: 4000,
      fallbackDate: fallbackDate,
      out: draws,
    );

    return draws;
  }

  void _parseDailyDigitSection({
    required String rawText,
    required RegExp sectionRegex,
    required String gameCode,
    required String baseName,
    required double prizeAmount,
    required DateTime fallbackDate,
    required List<LottoDraw> out,
  }) {
    final m = sectionRegex.firstMatch(rawText);
    if (m == null) return;
    final parsedDate = _parseTextDate(m.group(1)!) ?? fallbackDate;
    final slots = [
      ('9:00 PM', 21, m.group(4)!),
      ('5:00 PM', 17, m.group(3)!),
      ('2:00 PM', 14, m.group(2)!),
    ];

    for (final (timeLabel, hour, combo) in slots) {
      final nums = combo.split('-').map((s) => int.tryParse(s)).whereType<int>().toList();
      if (nums.isEmpty) continue;
      final id =
          'pcso-${gameCode.toLowerCase()}-${parsedDate.year}-${parsedDate.month}-${parsedDate.day}-$hour';
      out.add(
        LottoDraw(
          id: id,
          gameName: '$baseName • $timeLabel',
          gameCode: gameCode,
          drawTimeLabel: '$timeLabel Draw',
          drawDate: DateTime(parsedDate.year, parsedDate.month, parsedDate.day, hour, 0),
          dateLabel: _formatDateLabel(parsedDate),
          category: DrawCategory.daily,
          numbers: nums,
          jackpotAmount: prizeAmount,
          prizeLabel: 'Prize: ₱${_formatCurrency(prizeAmount)}',
          winnersCount: 0,
        ),
      );
    }
  }

  List<LottoDraw> parseResultsHtml(String htmlContent, {bool markAsToday = false}) {
    final doc = html_parser.parse(htmlContent);
    final rows = doc.querySelectorAll('table#cphContainer_cpContent_GridView1 tr');
    if (rows.length <= 1) return const [];

    final draws = <LottoDraw>[];
    for (var i = 1; i < rows.length; i++) {
      final cells = rows[i].querySelectorAll('td');
      if (cells.length < 5) continue;

      final gameRaw = cells[0].text.trim();
      final comboRaw = cells[1].text.trim();
      final dateRaw = cells[2].text.trim();
      final jackpotRaw = cells[3].text.trim();
      final winnersRaw = cells[4].text.trim();

      final numbers = comboRaw
          .split(RegExp(r'[-\s]+'))
          .map((s) => int.tryParse(s.trim()))
          .whereType<int>()
          .toList();
      if (numbers.isEmpty) continue;

      final gameCode = _inferGameCode(gameRaw);
      final category = _inferCategory(gameCode);
      final parsedDate = _parsePcsoDate(dateRaw) ?? DateTime.now();
      final jackpotAmount =
          double.tryParse(jackpotRaw.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;
      final winnersCount = int.tryParse(winnersRaw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

      final id =
          'pcso-${gameCode.toLowerCase()}-${parsedDate.year}-${parsedDate.month}-${parsedDate.day}-$i';

      draws.add(
        LottoDraw(
          id: id,
          gameName: gameRaw,
          gameCode: gameCode,
          drawTimeLabel: _inferDrawTime(gameRaw),
          drawDate: parsedDate,
          dateLabel: dateRaw,
          category: category,
          numbers: numbers,
          jackpotAmount: jackpotAmount,
          prizeLabel: jackpotAmount > 0
              ? 'Jackpot: ₱${_formatCurrency(jackpotAmount)}'
              : '$winnersCount Winners',
          winnersCount: winnersCount,
          winnersLabel: '$winnersCount Winners',
          isToday: markAsToday,
        ),
      );
    }
    return draws;
  }

  DateTime? _parseTextDate(String raw) {
    final m = RegExp(r'([A-Za-z]+)\s+(\d{1,2}),\s+(\d{4})').firstMatch(raw);
    if (m == null) return null;
    final mon = m.group(1)!.toLowerCase();
    final day = int.tryParse(m.group(2)!);
    final year = int.tryParse(m.group(3)!);
    if (day == null || year == null) return null;
    const map = {
      'jan': 1, 'january': 1,
      'feb': 2, 'february': 2,
      'mar': 3, 'march': 3,
      'apr': 4, 'april': 4,
      'may': 5,
      'jun': 6, 'june': 6,
      'jul': 7, 'july': 7,
      'aug': 8, 'august': 8,
      'sep': 9, 'september': 9,
      'oct': 10, 'october': 10,
      'nov': 11, 'november': 11,
      'dec': 12, 'december': 12,
    };
    final month = map[mon];
    if (month == null) return null;
    return DateTime(year, month, day);
  }

  String _formatDateLabel(DateTime dt) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${weekdays[dt.weekday - 1]}, ${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  String _inferGameCode(String gameName) {
    final upper = gameName.toUpperCase();
    if (upper.contains('6/58')) return '6/58';
    if (upper.contains('6/55')) return '6/55';
    if (upper.contains('6/49')) return '6/49';
    if (upper.contains('6/45')) return '6/45';
    if (upper.contains('6/42')) return '6/42';
    if (upper.contains('6D')) return '6D';
    if (upper.contains('4D')) return '4D';
    if (upper.contains('3D') || upper.contains('SWERTRES')) return '3D';
    if (upper.contains('2D') || upper.contains('EZ2')) return '2D';
    return gameName;
  }

  DrawCategory _inferCategory(String gameCode) {
    if (gameCode.startsWith('6/')) return DrawCategory.jackpot;
    return DrawCategory.daily;
  }

  String _inferDrawTime(String gameName) {
    final upper = gameName.toUpperCase();
    if (upper.contains('2PM') || upper.contains('2:00')) return '2:00 PM Draw';
    if (upper.contains('5PM') || upper.contains('5:00')) return '5:00 PM Draw';
    return '9:00 PM Draw';
  }

  DateTime? _parsePcsoDate(String raw) {
    final parts = raw.split('/');
    if (parts.length == 3) {
      final m = int.tryParse(parts[0]);
      final d = int.tryParse(parts[1]);
      final y = int.tryParse(parts[2]);
      if (m != null && d != null && y != null) {
        return DateTime(y, m, d, 21, 0);
      }
    }
    return DateTime.tryParse(raw);
  }

  String _pcsoGameValue(String gameCode) {
    switch (gameCode.toUpperCase()) {
      case '6/58':
        return '18';
      case '6/55':
        return '17';
      case '6/49':
        return '1';
      case '6/45':
        return '2';
      case '6/42':
        return '13';
      case '6D':
        return '5';
      case '4D':
        return '6';
      case '3D':
        return '8';
      case '2D':
        return '9';
      default:
        return '0';
    }
  }

  String _monthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[(month - 1).clamp(0, 11)];
  }

  String _formatCurrency(double amount) {
    final intPart = amount.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) buf.write(',');
      buf.write(intPart[i]);
    }
    return buf.toString();
  }
}
