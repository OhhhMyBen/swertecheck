import 'dart:math';
import '../models/lotto_models.dart';

class PredictorEngine {
  static int maxNumberForGame(String gameCode) {
    switch (gameCode.toUpperCase()) {
      case '6/58':
        return 58;
      case '6/55':
        return 55;
      case '6/49':
        return 49;
      case '6/45':
        return 45;
      case '6/42':
        return 42;
      case '3D':
      case '2D':
      case '4D':
      case '6D':
        return 9;
      default:
        return 55;
    }
  }

  static HotColdInsights computeHotCold(List<LottoDraw> history, String gameCode) {
    final is3D = gameCode.toUpperCase() == '3D';
    final minNum = is3D ? 0 : 1;
    final maxNum = maxNumberForGame(gameCode);

    final freq = <int, int>{};
    final lastSeenIdx = <int, int>{};
    for (var n = minNum; n <= maxNum; n++) {
      freq[n] = 0;
      lastSeenIdx[n] = history.length + 10;
    }

    for (var i = 0; i < history.length; i++) {
      for (final n in history[i].numbers) {
        if (n >= minNum && n <= maxNum) {
          freq[n] = (freq[n] ?? 0) + 1;
          if ((lastSeenIdx[n] ?? 999) > i) {
            lastSeenIdx[n] = i;
          }
        }
      }
    }

    final hotSorted = freq.keys.toList()
      ..sort((a, b) {
        final cmp = (freq[b] ?? 0).compareTo(freq[a] ?? 0);
        return cmp != 0 ? cmp : a.compareTo(b);
      });

    final coldSorted = freq.keys.toList()
      ..sort((a, b) {
        final cmp = (lastSeenIdx[b] ?? 0).compareTo(lastSeenIdx[a] ?? 0);
        if (cmp != 0) return cmp;
        return (freq[a] ?? 0).compareTo(freq[b] ?? 0);
      });

    return HotColdInsights(
      hotNumbers: hotSorted.take(3).toList(),
      coldNumbers: coldSorted.take(3).toList(),
    );
  }

  static List<LuckyPickSet> generateLuckySets(
    List<LottoDraw> history,
    String gameCode, {
    Random? random,
  }) {
    final rng = random ?? Random();
    final is3D = gameCode.toUpperCase() == '3D';
    final minNum = is3D ? 0 : 1;
    final maxNum = maxNumberForGame(gameCode);

    // Build weights combining frequency and overdue gap
    final freq = <int, int>{};
    final lastSeen = <int, int>{};
    for (var n = minNum; n <= maxNum; n++) {
      freq[n] = 0;
      lastSeen[n] = history.length + 1;
    }

    for (var i = 0; i < history.length; i++) {
      for (final n in history[i].numbers) {
        if (n >= minNum && n <= maxNum) {
          freq[n] = (freq[n] ?? 0) + 1;
          if ((lastSeen[n] ?? 999) > i) {
            lastSeen[n] = i;
          }
        }
      }
    }

    final weights = <int, double>{};
    for (var n = minNum; n <= maxNum; n++) {
      final f = (freq[n] ?? 0).toDouble();
      final gap = (lastSeen[n] ?? 1).toDouble();
      weights[n] = 1.0 + f * 1.5 + gap * 0.4;
    }

    int weightedPick(Set<int> exclude) {
      var total = 0.0;
      for (var n = minNum; n <= maxNum; n++) {
        if (!exclude.contains(n)) total += weights[n] ?? 1.0;
      }
      var roll = rng.nextDouble() * total;
      for (var n = minNum; n <= maxNum; n++) {
        if (exclude.contains(n)) continue;
        roll -= weights[n] ?? 1.0;
        if (roll <= 0) return n;
      }
      return minNum;
    }

    List<int> buildBalancedSet() {
      if (is3D) {
        return List.generate(3, (_) => weightedPick({}));
      }

      // 6-ball balanced set: 2–4 odd numbers, realistic sum range
      final minSum = (6 * (maxNum + 1) * 0.30).round();
      final maxSum = (6 * (maxNum + 1) * 0.70).round();

      for (var attempt = 0; attempt < 40; attempt++) {
        final picked = <int>{};
        while (picked.length < 6) {
          picked.add(weightedPick(picked));
        }
        final list = picked.toList()..sort();
        final oddCount = list.where((n) => n.isOdd).length;
        final sum = list.fold<int>(0, (a, b) => a + b);
        if (oddCount >= 2 && oddCount <= 4 && sum >= minSum && sum <= maxSum) {
          return list;
        }
      }

      final fallback = <int>{};
      while (fallback.length < 6) {
        fallback.add(weightedPick(fallback));
      }
      return fallback.toList()..sort();
    }

    final seenSignatures = <String>{};
    final labels = ['Set A', 'Set B', 'Set C'];
    final result = <LuckyPickSet>[];

    for (final label in labels) {
      var nums = buildBalancedSet();
      var guard = 0;
      while (seenSignatures.contains(nums.join(',')) && guard < 10) {
        nums = buildBalancedSet();
        guard++;
      }
      seenSignatures.add(nums.join(','));
      result.add(LuckyPickSet(label: label, numbers: nums));
    }

    return result;
  }
}
