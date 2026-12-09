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
    return searchDraws(
      gameCode: 'all',
      startDate: now.subtract(const Duration(days: 1)),
      endDate: now,
      markAsToday: true,
    );
  }

  Future<PcsoFetchResult> searchDraws({
    required String gameCode,
    required DateTime startDate,
    required DateTime endDate,
    bool markAsToday = false,
  }) async {
    final fetchedAt = DateTime.now();
    try {
      final getResp = await _client
          .get(Uri.parse(endpointUrl), headers: _headers)
          .timeout(const Duration(seconds: 10));

      if (getResp.statusCode != 200) {
        return PcsoFetchResult(
          draws: const [],
          fromNetwork: false,
          fetchedAt: fetchedAt,
          errorMessage: 'PCSO server returned HTTP ${getResp.statusCode}. Showing cached results.',
        );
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
          .timeout(const Duration(seconds: 12));

      if (postResp.statusCode != 200) {
        return PcsoFetchResult(
          draws: const [],
          fromNetwork: false,
          fetchedAt: fetchedAt,
          errorMessage: 'PCSO query returned HTTP ${postResp.statusCode}. Showing cached results.',
        );
      }

      final parsed = parseResultsHtml(postResp.body, markAsToday: markAsToday);
      return PcsoFetchResult(
        draws: parsed,
        fromNetwork: true,
        fetchedAt: fetchedAt,
      );
    } catch (e) {
      return PcsoFetchResult(
        draws: const [],
        fromNetwork: false,
        fetchedAt: fetchedAt,
        errorMessage: 'Offline or unable to reach pcso.gov.ph. Showing cached results.',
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
