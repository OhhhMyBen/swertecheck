enum DrawCategory { jackpot, daily }

enum BetStatus { waiting, won, missed }

class LottoDraw {
  final String id;
  final String gameName;
  final String gameCode;
  final String drawTimeLabel;
  final DateTime drawDate;
  final String dateLabel;
  final DrawCategory category;
  final List<int> numbers;
  final double jackpotAmount;
  final String prizeLabel;
  final int winnersCount;
  final String? winnersLabel;
  final bool isToday;

  const LottoDraw({
    required this.id,
    required this.gameName,
    required this.gameCode,
    required this.drawTimeLabel,
    required this.drawDate,
    required this.dateLabel,
    required this.category,
    required this.numbers,
    required this.jackpotAmount,
    required this.prizeLabel,
    this.winnersCount = 0,
    this.winnersLabel,
    this.isToday = false,
  });

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'game_name': gameName,
      'game_code': gameCode,
      'draw_time_label': drawTimeLabel,
      'draw_date': drawDate.toIso8601String(),
      'date_label': dateLabel,
      'category': category.name,
      'numbers': numbers.join(','),
      'jackpot_amount': jackpotAmount,
      'prize_label': prizeLabel,
      'winners_count': winnersCount,
      'winners_label': winnersLabel,
      'is_today': isToday ? 1 : 0,
    };
  }

  factory LottoDraw.fromMap(Map<String, Object?> map) {
    final numsRaw = (map['numbers'] as String? ?? '').split(',');
    final nums = numsRaw.map((e) => int.tryParse(e.trim())).whereType<int>().toList();
    return LottoDraw(
      id: map['id'] as String,
      gameName: map['game_name'] as String,
      gameCode: map['game_code'] as String,
      drawTimeLabel: map['draw_time_label'] as String,
      drawDate: DateTime.tryParse(map['draw_date'] as String? ?? '') ?? DateTime.now(),
      dateLabel: map['date_label'] as String,
      category: (map['category'] as String?) == 'daily'
          ? DrawCategory.daily
          : DrawCategory.jackpot,
      numbers: nums,
      jackpotAmount: (map['jackpot_amount'] as num?)?.toDouble() ?? 0.0,
      prizeLabel: map['prize_label'] as String,
      winnersCount: (map['winners_count'] as int?) ?? 0,
      winnersLabel: map['winners_label'] as String?,
      isToday: (map['is_today'] as int?) == 1,
    );
  }
}

class SavedTicket {
  final String id;
  final String title;
  final String gameName;
  final String gameCode;
  final DrawCategory category;
  final List<int> numbers;
  final DateTime createdAt;

  const SavedTicket({
    required this.id,
    required this.title,
    required this.gameName,
    required this.gameCode,
    required this.category,
    required this.numbers,
    required this.createdAt,
  });

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'game_name': gameName,
      'game_code': gameCode,
      'category': category.name,
      'numbers': numbers.join(','),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory SavedTicket.fromMap(Map<String, Object?> map) {
    final numsRaw = (map['numbers'] as String? ?? '').split(',');
    final nums = numsRaw.map((e) => int.tryParse(e.trim())).whereType<int>().toList();
    return SavedTicket(
      id: map['id'] as String,
      title: map['title'] as String,
      gameName: map['game_name'] as String,
      gameCode: map['game_code'] as String,
      category: (map['category'] as String?) == 'daily'
          ? DrawCategory.daily
          : DrawCategory.jackpot,
      numbers: nums,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

class TicketMatchResult {
  final SavedTicket ticket;
  final List<int> matchedNumbers;
  final int matchCount;
  final double estimatedPrize;
  final String prizeFormatted;
  final String claimLocation;
  final String statusText;
  final String statusTextTagalog;
  final bool isWinner;
  final BetStatus betStatus;
  final LottoDraw? checkedDraw;

  const TicketMatchResult({
    required this.ticket,
    required this.matchedNumbers,
    required this.matchCount,
    required this.estimatedPrize,
    required this.prizeFormatted,
    required this.claimLocation,
    required this.statusText,
    required this.statusTextTagalog,
    required this.isWinner,
    required this.betStatus,
    this.checkedDraw,
  });
}

class LuckyPickSet {
  final String label;
  final List<int> numbers;
  final bool isSaved;

  const LuckyPickSet({
    required this.label,
    required this.numbers,
    this.isSaved = false,
  });

  LuckyPickSet copyWith({List<int>? numbers, bool? isSaved}) {
    return LuckyPickSet(
      label: label,
      numbers: numbers ?? this.numbers,
      isSaved: isSaved ?? this.isSaved,
    );
  }
}

class HotColdInsights {
  final List<int> hotNumbers;
  final List<int> coldNumbers;

  const HotColdInsights({
    required this.hotNumbers,
    required this.coldNumbers,
  });
}
