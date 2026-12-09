import 'dart:math';
import '../models/lotto_models.dart';

/// ============================================================================
/// CUSTOMIZABLE LOTTO PREDICTION ALGORITHM
/// ============================================================================
/// Edit this file to customize how SwerteCheck predicts the next lotto numbers
/// based on recent PCSO draw outputs.
///
/// The `recentDraws` list is ordered NEWEST FIRST:
///   - `recentDraws[0]` is the most recent draw
///   - `recentDraws[1]` is the draw before that, etc.
/// ============================================================================
class LottoPredictionAlgorithm {
  // --------------------------------------------------------------------------
  // TUNABLE WEIGHTS (Adjust these numbers to change prediction behavior!)
  // --------------------------------------------------------------------------

  /// Base weight so every valid number still has a small chance.
  static const double baseWeight = 0.5;

  /// How strongly total appearance frequency boosts a number's score.
  static const double frequencyWeight = 2.0;

  /// How strongly RECENT draws (recentDraws[0], [1], [2]...) boost a number.
  static const double recencyWeight = 3.0;

  /// How strongly "overdue" numbers (absent for many draws) are boosted.
  static const double overdueGapWeight = 0.6;

  /// Odd / Even balance rules for 6-ball games (e.g. 2 to 4 odd numbers out of 6).
  static const int minOddCount = 2;
  static const int maxOddCount = 4;

  /// Realistic sum range as a fraction of the maximum possible 6-ball sum.
  static const double minSumRatio = 0.30;
  static const double maxSumRatio = 0.70;

  /// Returns the highest valid ball/digit for a given PCSO game code.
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

  /// Step 1: Score every number using recent PCSO draw outputs.
  /// Edit this method to change the mathematical formula!
  static Map<int, double> computeNumberWeights({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    final isDigitGame = gameCode.toUpperCase() == '3D' ||
        gameCode.toUpperCase() == '2D' ||
        gameCode.toUpperCase() == '4D' ||
        gameCode.toUpperCase() == '6D';
    final minNum = isDigitGame ? 0 : 1;
    final maxNum = maxNumberForGame(gameCode);

    final freq = <int, int>{};
    final recencyScore = <int, double>{};
    final lastSeenIndex = <int, int>{};

    for (var n = minNum; n <= maxNum; n++) {
      freq[n] = 0;
      recencyScore[n] = 0.0;
      lastSeenIndex[n] = recentDraws.length + 1;
    }

    final totalDraws = recentDraws.length;
    for (var i = 0; i < totalDraws; i++) {
      // Newer draws (smaller `i`) get a higher recency multiplier (1.0 -> 0.1)
      final recencyFactor = (totalDraws - i) / totalDraws;
      for (final n in recentDraws[i].numbers) {
        if (n >= minNum && n <= maxNum) {
          freq[n] = (freq[n] ?? 0) + 1;
          recencyScore[n] = (recencyScore[n] ?? 0.0) + recencyFactor;
          if ((lastSeenIndex[n] ?? totalDraws + 1) > i) {
            lastSeenIndex[n] = i;
          }
        }
      }
    }

    final weights = <int, double>{};
    for (var n = minNum; n <= maxNum; n++) {
      final f = (freq[n] ?? 0).toDouble();
      final r = recencyScore[n] ?? 0.0;
      final gap = (lastSeenIndex[n] ?? 1).toDouble();

      weights[n] = baseWeight +
          (f * frequencyWeight) +
          (r * recencyWeight) +
          (gap * overdueGapWeight);
    }
    return weights;
  }

  /// Step 2: Find Top 3 Hot (Often Drawn) and Top 3 Cold (Due Soon) numbers.
  static HotColdInsights computeHotCold({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    final isDigitGame = gameCode.toUpperCase() == '3D' ||
        gameCode.toUpperCase() == '2D' ||
        gameCode.toUpperCase() == '4D' ||
        gameCode.toUpperCase() == '6D';
    final minNum = isDigitGame ? 0 : 1;
    final maxNum = maxNumberForGame(gameCode);

    final freq = <int, int>{};
    final lastSeenIdx = <int, int>{};
    for (var n = minNum; n <= maxNum; n++) {
      freq[n] = 0;
      lastSeenIdx[n] = recentDraws.length + 10;
    }

    for (var i = 0; i < recentDraws.length; i++) {
      for (final n in recentDraws[i].numbers) {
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

  /// Step 3: Generate 3 distinct predicted sets (Set A, Set B, Set C)
  /// using the computed weights and balance rules.
  static List<LuckyPickSet> predictNextSets({
    required List<LottoDraw> recentDraws,
    required String gameCode,
    Random? random,
  }) {
    final rng = random ?? Random();
    final upper = gameCode.toUpperCase();
    final isDigitGame = upper == '3D' || upper == '2D' || upper == '4D' || upper == '6D';
    final digitCount = switch (upper) {
      '6D' => 6,
      '4D' => 4,
      '3D' => 3,
      '2D' => 2,
      _ => 6,
    };
    final minNum = isDigitGame ? 0 : 1;
    final maxNum = maxNumberForGame(gameCode);
    final weights = computeNumberWeights(
      recentDraws: recentDraws,
      gameCode: gameCode,
    );

    int weightedPick(Set<int> exclude) {
      var total = 0.0;
      for (var n = minNum; n <= maxNum; n++) {
        if (!exclude.contains(n)) total += weights[n] ?? baseWeight;
      }
      var roll = rng.nextDouble() * total;
      for (var n = minNum; n <= maxNum; n++) {
        if (exclude.contains(n)) continue;
        roll -= weights[n] ?? baseWeight;
        if (roll <= 0) return n;
      }
      return minNum;
    }

    List<int> buildBalancedSet() {
      if (isDigitGame) {
        return List.generate(digitCount, (_) => weightedPick({}));
      }

      final minSum = (6 * (maxNum + 1) * minSumRatio).round();
      final maxSum = (6 * (maxNum + 1) * maxSumRatio).round();

      for (var attempt = 0; attempt < 40; attempt++) {
        final picked = <int>{};
        while (picked.length < 6) {
          picked.add(weightedPick(picked));
        }
        final list = picked.toList()..sort();
        final oddCount = list.where((n) => n.isOdd).length;
        final sum = list.fold<int>(0, (a, b) => a + b);
        if (oddCount >= minOddCount &&
            oddCount <= maxOddCount &&
            sum >= minSum &&
            sum <= maxSum) {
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
    const labels = ['Set A', 'Set B', 'Set C'];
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
