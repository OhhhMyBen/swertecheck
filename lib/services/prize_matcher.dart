import '../models/lotto_models.dart';

class PrizeMatcher {
  static TicketMatchResult evaluate(SavedTicket ticket, List<LottoDraw> todaysDraws) {
    final matchingDraws = todaysDraws
        .where((d) => d.gameCode.toLowerCase() == ticket.gameCode.toLowerCase())
        .toList();

    if (matchingDraws.isEmpty) {
      return TicketMatchResult(
        ticket: ticket,
        matchedNumbers: const [],
        matchCount: 0,
        estimatedPrize: 0,
        prizeFormatted: '₱0',
        claimLocation: '',
        statusText: 'Auto-checked • Waiting for next ${ticket.gameCode} draw',
        statusTextTagalog: 'Sinuri • Naghihintay ng susunod na ${ticket.gameCode} draw',
        isWinner: false,
        betStatus: BetStatus.waiting,
      );
    }

    if (ticket.category == DrawCategory.jackpot) {
      LottoDraw bestDraw = matchingDraws.first;
      List<int> bestMatches = [];
      for (final draw in matchingDraws) {
        final matched = ticket.numbers.where((n) => draw.numbers.contains(n)).toList();
        if (matched.length > bestMatches.length) {
          bestMatches = matched;
          bestDraw = draw;
        }
      }

      final count = bestMatches.length;
      if (count >= 3) {
        final prize = switch (count) {
          6 => bestDraw.jackpotAmount > 0 ? bestDraw.jackpotAmount : 50000000.0,
          5 => 100000.0,
          4 => 3000.0,
          _ => 2000.0,
        };
        final prizeStr = '₱${_formatPeso(prize)}';
        final claim = prize > 10000 ? 'PCSO Branch' : 'Lotto Outlet';
        final claimTl = prize > 10000 ? 'PCSO Branch' : 'kahit anong Lotto Outlet';
        return TicketMatchResult(
          ticket: ticket,
          matchedNumbers: bestMatches,
          matchCount: count,
          estimatedPrize: prize,
          prizeFormatted: prizeStr,
          claimLocation: claim,
          statusText: '$count Numbers Matched! ($prizeStr) • Claim at $claim',
          statusTextTagalog: 'Tumama ng $count Numero! ($prizeStr) • Kunin sa $claimTl',
          isWinner: true,
          betStatus: BetStatus.won,
          checkedDraw: bestDraw,
        );
      }

      return TicketMatchResult(
        ticket: ticket,
        matchedNumbers: bestMatches,
        matchCount: count,
        estimatedPrize: 0,
        prizeFormatted: '₱0',
        claimLocation: '',
        statusText: count == 0
            ? 'Missed • Checked ${bestDraw.drawTimeLabel}'
            : 'Missed • $count matched (need 3+)',
        statusTextTagalog: count == 0
            ? 'Hindi Tumama • Sinuri ${bestDraw.drawTimeLabel}'
            : 'Hindi Tumama • $count lang ang tama (kailangan 3+)',
        isWinner: false,
        betStatus: BetStatus.missed,
        checkedDraw: bestDraw,
      );
    } else {
      // Digit games (3D, 2D, 4D, 6D)
      for (final draw in matchingDraws) {
        if (draw.numbers.length == ticket.numbers.length) {
          var exact = true;
          for (var i = 0; i < draw.numbers.length; i++) {
            if (draw.numbers[i] != ticket.numbers[i]) {
              exact = false;
              break;
            }
          }
          if (exact) {
            final prize = draw.jackpotAmount > 0 ? draw.jackpotAmount : 4500.0;
            final prizeStr = '₱${_formatPeso(prize)}';
            final claim = prize > 10000 ? 'PCSO Branch' : 'Lotto Outlet';
            return TicketMatchResult(
              ticket: ticket,
              matchedNumbers: ticket.numbers,
              matchCount: ticket.numbers.length,
              estimatedPrize: prize,
              prizeFormatted: prizeStr,
              claimLocation: claim,
            statusText: 'Exact Match! ($prizeStr) • Claim at $claim',
            statusTextTagalog: 'Eksaktong Tama! ($prizeStr) • Kunin sa $claim',
            isWinner: true,
            betStatus: BetStatus.won,
            checkedDraw: draw,
          );
          }
        }
      }

      return TicketMatchResult(
        ticket: ticket,
        matchedNumbers: const [],
        matchCount: 0,
        estimatedPrize: 0,
        prizeFormatted: '₱0',
        claimLocation: '',
        statusText: 'Missed • Checked ${matchingDraws.first.drawTimeLabel}',
        statusTextTagalog: 'Hindi Tumama • Sinuri ang ${matchingDraws.first.drawTimeLabel}',
        isWinner: false,
        betStatus: BetStatus.missed,
        checkedDraw: matchingDraws.first,
      );
    }
  }

  static String _formatPeso(double amount) {
    final intPart = amount.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) buf.write(',');
      buf.write(intPart[i]);
    }
    return buf.toString();
  }
}
