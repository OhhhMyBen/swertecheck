import 'dart:math';

import '../models/lotto_models.dart';

/// ============================================================================
/// CLAUDE LOTTO PREDICTION ALGORITHM (self-contained, final)
/// ============================================================================
/// `recentDraws` is ordered NEWEST FIRST (`recentDraws[0]` is latest).
///
/// Honest design:
/// - No model can raise the odds of a fair, independent draw. Every
///   combination has the same chance. "Hot", "cold", "overdue" and "due"
///   numbers are the gambler's fallacy and are NOT used for picking.
/// - Historical weighting is applied ONLY if a chi-square test shows the
///   draw machine is statistically biased.
///
/// What this version does that genuinely helps:
/// 1. Leans toward numbers above 31 and rejects popular patterns
///    (birthdays, runs, arithmetic sequences, last draw), so a winning set
///    is less likely to share the jackpot with other players.
/// 2. Gives the three sets no shared numbers (when the game allows), which
///    slightly raises the chance at least one set gets a 3+ match.
/// 3. scoreModel(): a fair walk-forward scoreboard for comparing any
///    model's predictor against your own draw history.
///
/// Supports: 6/58, 6/55, 6/49, 6/45, 6/42, 2D, 3D, 4D, 6D
/// Digit games: LottoDraw.numbers must hold individual digits, in order.
/// ============================================================================

/// Shared signature so every model can be scored with the same harness.
/// Pass static methods as tear-offs, e.g.
/// `ClaudeLottoPredictionAlgorithm.predictNextSets`.
typedef SetPredictor = List<LuckyPickSet> Function({
  required List<LottoDraw> recentDraws,
  required String gameCode,
  Random? random,
});

class ClaudeBiasTestResult {
  final double chiSquare;
  final int degreesOfFreedom;
  final double pValue;
  final int drawsAnalyzed;
  final bool biasDetected;

  const ClaudeBiasTestResult({
    required this.chiSquare,
    required this.degreesOfFreedom,
    required this.pValue,
    required this.drawsAnalyzed,
    required this.biasDetected,
  });
}

class ModelScore {
  final String modelName;
  final int drawsTested;
  final int setsTested;

  /// Average matching numbers (lotto) or same-position digits (digit games).
  final double averageHitsPerSet;

  /// What pure random picks would average.
  final double expectedHitsIfRandom;

  /// Share of draws where at least one set hit the prize threshold:
  /// 3+ numbers for 6-number games, all digits in order for digit games.
  final double drawsWithPrizeRate;

  /// hits -> number of sets with that many hits.
  final Map<int, int> hitDistribution;

  const ModelScore({
    required this.modelName,
    required this.drawsTested,
    required this.setsTested,
    required this.averageHitsPerSet,
    required this.expectedHitsIfRandom,
    required this.drawsWithPrizeRate,
    required this.hitDistribution,
  });

  /// 1.0 = exactly random. Differences between models near 1.0 are noise.
  double get lift =>
      expectedHitsIfRandom == 0 ? 0 : averageHitsPerSet / expectedHitsIfRandom;

  @override
  String toString() =>
      '$modelName: ${averageHitsPerSet.toStringAsFixed(3)} '
      'hits/set (random ${expectedHitsIfRandom.toStringAsFixed(3)}), '
      'lift ${lift.toStringAsFixed(2)}, '
      'prize draws ${(drawsWithPrizeRate * 100).toStringAsFixed(1)}% '
      'over $drawsTested draws';
}

class ClaudeLottoPredictionAlgorithm {
  // ==========================================================================
  // CONFIGURATION
  // ==========================================================================

  static const int setCount = 3;

  /// Bias test: trust history only below this p-value, with enough data.
  static const double biasSignificanceLevel = 0.01;
  static const int minDrawsForBiasTest = 100;

  /// Bayesian smoothing used only when bias is detected.
  static const double priorStrength = 30.0;
  static const double recencyHalfLife = 20.0;
  static const double minWeight = 0.65;
  static const double maxWeight = 1.50;

  /// Relative weight for numbers above 31 (not choosable as birthdays).
  /// Changes jackpot-sharing risk only, never the odds of winning.
  static const double aboveBirthdayTilt = 1.25;

  /// Highest popularity score accepted (0 = strictest).
  static const int maxPopularityScore = 1;
  static const int maxAttemptsPerSet = 400;

  // ==========================================================================
  // GAME CONFIGURATION
  // ==========================================================================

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
      case '2D':
      case '3D':
      case '4D':
      case '6D':
        return 9;
      default:
        throw ArgumentError('Unsupported lotto game: $gameCode');
    }
  }

  static bool isDigitGame(String gameCode) =>
      const ['2D', '3D', '4D', '6D'].contains(gameCode.toUpperCase());

  static int digitCountForGame(String gameCode) {
    switch (gameCode.toUpperCase()) {
      case '2D':
        return 2;
      case '3D':
        return 3;
      case '4D':
        return 4;
      default:
        return 6;
    }
  }

  static int numberCountForGame(String gameCode) =>
      isDigitGame(gameCode) ? digitCountForGame(gameCode) : 6;

  static int minimumNumberForGame(String gameCode) =>
      isDigitGame(gameCode) ? 0 : 1;

  // ==========================================================================
  // VALIDATION
  // ==========================================================================

  static bool isValidDraw(LottoDraw draw, String gameCode) {
    final upper = gameCode.toUpperCase();
    final numbers = draw.numbers;

    if (isDigitGame(upper)) {
      return numbers.length == digitCountForGame(upper) &&
          numbers.every((n) => n >= 0 && n <= 9);
    }

    final maxNum = maxNumberForGame(upper);
    return numbers.length == 6 &&
        numbers.every((n) => n >= 1 && n <= maxNum) &&
        numbers.toSet().length == 6;
  }

  static List<LottoDraw> validDraws(List<LottoDraw> draws, String gameCode) =>
      draws.where((d) => isValidDraw(d, gameCode)).toList();

  // ==========================================================================
  // BIAS TEST (chi-square goodness of fit)
  // ==========================================================================

  static ClaudeBiasTestResult testForBias({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    final upper = gameCode.toUpperCase();
    final valid = validDraws(recentDraws, upper);
    final minNum = minimumNumberForGame(upper);
    final maxNum = maxNumberForGame(upper);
    final categories = maxNum - minNum + 1;
    final perDraw = numberCountForGame(upper);
    final df = categories - 1;

    if (valid.length < minDrawsForBiasTest) {
      return ClaudeBiasTestResult(
        chiSquare: 0,
        degreesOfFreedom: df,
        pValue: 1.0,
        drawsAnalyzed: valid.length,
        biasDetected: false,
      );
    }

    final counts = _frequency(valid, upper);
    final expected = valid.length * perDraw / categories;

    var chi = 0.0;
    for (var n = minNum; n <= maxNum; n++) {
      final diff = counts[n]! - expected;
      chi += diff * diff / expected;
    }

    // Without-replacement correction for 6-number games.
    if (!isDigitGame(upper)) {
      chi *= (categories - 1) / (categories - perDraw);
    }

    final p = _chiSquareUpperTail(chi, df);

    return ClaudeBiasTestResult(
      chiSquare: chi,
      degreesOfFreedom: df,
      pValue: p,
      drawsAnalyzed: valid.length,
      biasDetected: p < biasSignificanceLevel,
    );
  }

  /// Wilson-Hilferty approximation of P(X >= x), X ~ chi-square(k).
  static double _chiSquareUpperTail(double x, int k) {
    if (x <= 0) return 1.0;
    final h = 2.0 / (9.0 * k);
    final z = (pow(x / k, 1.0 / 3.0) - (1.0 - h)) / sqrt(h);
    return (1.0 - _normalCdf(z)).clamp(0.0, 1.0).toDouble();
  }

  static double _normalCdf(double z) => 0.5 * (1.0 + _erf(z / sqrt2));

  /// Abramowitz & Stegun 7.1.26.
  static double _erf(double x) {
    final sign = x < 0 ? -1.0 : 1.0;
    final ax = x.abs();
    final t = 1.0 / (1.0 + 0.3275911 * ax);
    final y =
        1.0 -
        (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t -
                        0.284496736) *
                    t +
                0.254829592) *
            t *
            exp(-ax * ax);
    return sign * y;
  }

  // ==========================================================================
  // WEIGHTS
  // ==========================================================================

  /// Uniform unless the draw is proven biased. For 6-number games, numbers
  /// above 31 then get a small anti-sharing tilt.
  static Map<int, double> _pickWeights(List<LottoDraw> valid, String upper) {
    final minNum = minimumNumberForGame(upper);
    final maxNum = maxNumberForGame(upper);
    final isDigit = isDigitGame(upper);

    final weights = {for (var n = minNum; n <= maxNum; n++) n: 1.0};

    if (testForBias(recentDraws: valid, gameCode: upper).biasDetected) {
      final hits = {for (var n = minNum; n <= maxNum; n++) n: 0.0};
      var exposure = 0.0;
      final rate = isDigit ? 0.1 : 6.0 / (maxNum - minNum + 1);

      for (var i = 0; i < valid.length; i++) {
        final r = pow(0.5, i / recencyHalfLife).toDouble();
        exposure += isDigit ? r * digitCountForGame(upper) : r;
        for (final n in valid[i].numbers) {
          hits[n] = hits[n]! + r;
        }
      }

      for (var n = minNum; n <= maxNum; n++) {
        final posterior =
            (priorStrength * rate + hits[n]!) / (priorStrength + exposure);
        weights[n] = (posterior / rate).clamp(minWeight, maxWeight).toDouble();
      }
    }

    if (!isDigit) {
      for (var n = 32; n <= maxNum; n++) {
        weights[n] = weights[n]! * aboveBirthdayTilt;
      }
    }

    return weights;
  }

  static int _weightedPick(
    List<int> pool,
    Map<int, double> weights,
    Random rng,
  ) {
    var total = 0.0;
    for (final n in pool) {
      total += weights[n] ?? 1.0;
    }

    var roll = rng.nextDouble() * total;
    for (final n in pool) {
      roll -= weights[n] ?? 1.0;
      if (roll <= 0) return n;
    }
    return pool.last; // floating-point safety
  }

  // ==========================================================================
  // POPULARITY SCORE (higher = more players likely chose it)
  // ==========================================================================

  static int popularityScore(
    List<int> numbers,
    String gameCode, {
    List<int>? lastDraw,
  }) {
    var score = 0;

    if (isDigitGame(gameCode)) {
      if (numbers.toSet().length == 1) score += 3; // 777, 0000

      var asc = true, desc = true;
      for (var i = 1; i < numbers.length; i++) {
        if (numbers[i] != numbers[i - 1] + 1) asc = false;
        if (numbers[i] != numbers[i - 1] - 1) desc = false;
      }
      if (asc || desc) score += 3; // 123, 4321

      if (lastDraw != null && _sameList(numbers, lastDraw)) score += 2;
      return score;
    }

    final s = [...numbers]..sort();

    final birthday = s.where((n) => n <= 31).length;
    if (birthday == 6) {
      score += 3;
    } else if (birthday == 5) {
      score += 1;
    }

    var longestRun = 1, run = 1;
    for (var i = 1; i < s.length; i++) {
      run = s[i] == s[i - 1] + 1 ? run + 1 : 1;
      longestRun = max(longestRun, run);
    }
    if (longestRun >= 3) score += 2;

    final step = s[1] - s[0];
    var arithmetic = true;
    for (var i = 2; i < s.length; i++) {
      if (s[i] - s[i - 1] != step) arithmetic = false;
    }
    if (arithmetic) score += 3;

    if (s.where((n) => n % 5 == 0).length >= 4) score += 1;

    final lastDigits = <int, int>{};
    for (final n in s) {
      lastDigits[n % 10] = (lastDigits[n % 10] ?? 0) + 1;
    }
    if (lastDigits.values.any((c) => c >= 4)) score += 1;

    if (lastDraw != null && s.where(lastDraw.contains).length >= 3) {
      score += 2;
    }

    return score;
  }

  static bool _sameList(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  // ==========================================================================
  // CANDIDATE GENERATION
  // ==========================================================================

  /// 6-number games: picks only from numbers unused by earlier sets
  /// (falls back to the full range if too few remain).
  static List<int> _lottoCandidate(
    String upper,
    Map<int, double> weights,
    Set<int> usedByEarlierSets,
    Random rng,
  ) {
    final maxNum = maxNumberForGame(upper);
    final fresh = [
      for (var n = 1; n <= maxNum; n++)
        if (!usedByEarlierSets.contains(n)) n,
    ];
    final available = fresh.length >= 6
        ? fresh
        : [for (var n = 1; n <= maxNum; n++) n];

    final picked = <int>[];
    while (picked.length < 6) {
      final n = _weightedPick(available, weights, rng);
      picked.add(n);
      available.remove(n);
    }
    return picked..sort();
  }

  /// Digit games: each position avoids digits earlier sets used there.
  static List<int> _digitCandidate(
    String upper,
    Map<int, double> weights,
    List<List<int>> earlierSets,
    Random rng,
  ) {
    final count = digitCountForGame(upper);
    return List.generate(count, (p) {
      final usedHere = earlierSets.map((set) => set[p]).toSet();
      final pool = [
        for (var d = 0; d <= 9; d++)
          if (!usedHere.contains(d)) d,
      ];
      return _weightedPick(
        pool.isEmpty ? List.generate(10, (d) => d) : pool,
        weights,
        rng,
      );
    });
  }

  // ==========================================================================
  // PREDICTION
  // ==========================================================================

  static List<LuckyPickSet> predictNextSets({
    required List<LottoDraw> recentDraws,
    required String gameCode,
    Random? random,
  }) {
    final upper = gameCode.toUpperCase();
    maxNumberForGame(upper); // validates game code

    final rng = random ?? Random.secure();
    final isDigit = isDigitGame(upper);
    final valid = validDraws(recentDraws, upper);
    final weights = _pickWeights(valid, upper);
    final lastDraw = valid.isEmpty ? null : valid.first.numbers;

    final chosen = <List<int>>[];
    final used = <int>{};

    for (var s = 0; s < setCount; s++) {
      List<int>? best;
      var bestScore = 1 << 30;

      for (var attempt = 0; attempt < maxAttemptsPerSet; attempt++) {
        final candidate = isDigit
            ? _digitCandidate(upper, weights, chosen, rng)
            : _lottoCandidate(upper, weights, used, rng);

        if (chosen.any((c) => _sameList(c, candidate))) continue;

        final score = popularityScore(candidate, upper, lastDraw: lastDraw);
        if (score < bestScore) {
          bestScore = score;
          best = candidate;
        }
        if (score <= maxPopularityScore) break;
      }

      best ??= isDigit
          ? _digitCandidate(upper, weights, chosen, rng)
          : _lottoCandidate(upper, weights, used, rng);

      chosen.add(best);
      used.addAll(best);
    }

    return [
      for (var i = 0; i < chosen.length; i++)
        LuckyPickSet(
          label: 'Set ${String.fromCharCode(65 + i)}',
          numbers: chosen[i],
        ),
    ];
  }

  // ==========================================================================
  // INSIGHTS (display only - not used for picking)
  // ==========================================================================

  static Map<int, int> _frequency(List<LottoDraw> valid, String upper) {
    final minNum = minimumNumberForGame(upper);
    final maxNum = maxNumberForGame(upper);
    final freq = {for (var n = minNum; n <= maxNum; n++) n: 0};
    for (final d in valid) {
      for (final n in d.numbers) {
        freq[n] = freq[n]! + 1;
      }
    }
    return freq;
  }

  /// Hot = most frequent. Cold = longest absence.
  /// Cold numbers are NOT "due" - each draw is independent.
  static HotColdInsights computeHotCold({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    final upper = gameCode.toUpperCase();
    final valid = validDraws(recentDraws, upper);
    final minNum = minimumNumberForGame(upper);
    final maxNum = maxNumberForGame(upper);

    final freq = _frequency(valid, upper);
    final lastSeen = {for (var n = minNum; n <= maxNum; n++) n: valid.length};

    for (var i = 0; i < valid.length; i++) {
      for (final n in valid[i].numbers) {
        if (lastSeen[n] == valid.length) lastSeen[n] = i;
      }
    }

    final hot = freq.keys.toList()
      ..sort((a, b) {
        final c = freq[b]!.compareTo(freq[a]!);
        return c != 0 ? c : a.compareTo(b);
      });

    final cold = freq.keys.toList()
      ..sort((a, b) {
        final c = lastSeen[b]!.compareTo(lastSeen[a]!);
        if (c != 0) return c;
        final f = freq[a]!.compareTo(freq[b]!);
        return f != 0 ? f : a.compareTo(b);
      });

    return HotColdInsights(
      hotNumbers: hot.take(3).toList(),
      coldNumbers: cold.take(3).toList(),
    );
  }

  // ==========================================================================
  // FAIR SCOREBOARD - compare any model against your history
  // ==========================================================================

  /// Walk-forward test: for each of the newest [testDraws] draws, the
  /// predictor sees ONLY earlier draws, then its sets are scored.
  ///
  /// ```dart
  /// final claude = ClaudeLottoPredictionAlgorithm.scoreModel(
  ///   modelName: 'Claude',
  ///   predictor: ClaudeLottoPredictionAlgorithm.predictNextSets,
  ///   recentDraws: draws,
  ///   gameCode: '6/58',
  /// );
  /// ```
  ///
  /// Use the same [seed] and history for every model. Run inside
  /// Flutter's compute() for long histories.
  static ModelScore scoreModel({
    required String modelName,
    required SetPredictor predictor,
    required List<LottoDraw> recentDraws,
    required String gameCode,
    int testDraws = 200,
    int minTrainingDraws = 30,
    int seed = 2026,
  }) {
    final upper = gameCode.toUpperCase();
    final isDigit = isDigitGame(upper);
    final valid = validDraws(recentDraws, upper);
    final rng = Random(seed);

    var totalHits = 0, sets = 0, tested = 0, prizeDraws = 0;
    final distribution = <int, int>{};

    for (
      var i = 0;
      i < testDraws && i + 1 + minTrainingDraws <= valid.length;
      i++
    ) {
      final target = valid[i].numbers;
      final picks = predictor(
        recentDraws: valid.sublist(i + 1),
        gameCode: upper,
        random: rng,
      );

      var prizeThisDraw = false;

      for (final pick in picks) {
        int hits;
        if (isDigit) {
          hits = 0;
          for (var p = 0; p < target.length && p < pick.numbers.length; p++) {
            if (pick.numbers[p] == target[p]) hits++;
          }
          if (hits == target.length) prizeThisDraw = true;
        } else {
          hits = pick.numbers.where(target.contains).length;
          if (hits >= 3) prizeThisDraw = true;
        }

        totalHits += hits;
        sets++;
        distribution[hits] = (distribution[hits] ?? 0) + 1;
      }

      if (prizeThisDraw) prizeDraws++;
      tested++;
    }

    final expected = isDigit
        ? digitCountForGame(upper) * 0.1
        : 36.0 / maxNumberForGame(upper);

    return ModelScore(
      modelName: modelName,
      drawsTested: tested,
      setsTested: sets,
      averageHitsPerSet: sets == 0 ? 0 : totalHits / sets,
      expectedHitsIfRandom: expected,
      drawsWithPrizeRate: tested == 0 ? 0 : prizeDraws / tested,
      hitDistribution: distribution,
    );
  }
}
