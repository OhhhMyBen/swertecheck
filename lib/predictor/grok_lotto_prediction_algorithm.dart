import 'dart:math' as math;

import '../models/lotto_models.dart';

/// ============================================================================
/// SWERTECHECK - LOTTO NUMBER ENGINE (prediction edition)
/// ============================================================================
///
/// What this engine CAN do:
/// 1. Build one prediction slip from the last 50 draws. Newer draws count
///    more. Crowd patterns (birthdays, runs, copies of the last result) are
///    rejected.
/// 2. Build three slips together so they barely share numbers.
/// 3. Detect a physically biased draw with a chi-square test, and backtest
///    the picker against older draws. On a fair game, lift stays near 1.0.
///
/// What it CANNOT do:
/// Know the next winning combination. Weighting recent numbers does not
/// raise the chance of a fair, independent draw. For PCSO 6/58 any one
/// combination is 1 in 40,475,358, including the one labeled Prediction.
/// A long gap does not make a number due.
///
/// recentDraws MUST be ordered NEWEST FIRST.
///
/// Supports: 6/58, 6/55, 6/49, 6/45, 6/42, 2D, 3D, 4D, 6D
/// Digit games: LottoDraw.numbers must hold individual digits, in order.
/// ============================================================================

class BiasTestResult {
  final double chiSquare;
  final int degreesOfFreedom;
  final double pValue;
  final int drawsAnalyzed;
  final bool biasDetected;

  const BiasTestResult({
    required this.chiSquare,
    required this.degreesOfFreedom,
    required this.pValue,
    required this.drawsAnalyzed,
    required this.biasDetected,
  });
}

class BacktestResult {
  final int drawsTested;
  final int setsTested;
  final double averageHitsPerSet;
  final double expectedHitsIfRandom;

  /// hits -> number of sets that got that many hits
  final Map<int, int> hitDistribution;

  const BacktestResult({
    required this.drawsTested,
    required this.setsTested,
    required this.averageHitsPerSet,
    required this.expectedHitsIfRandom,
    required this.hitDistribution,
  });

  /// 1.0 = exactly as good as random. Anything near 1.0 is noise.
  double get lift =>
      expectedHitsIfRandom == 0 ? 0 : averageHitsPerSet / expectedHitsIfRandom;
}

class LottoPredictionAlgorithm {
  // ==========================================================================
  // CONFIGURATION
  // ==========================================================================

  static const double priorStrength = 30.0;
  static const double recencyHalfLife = 20.0;
  static const double minimumWeightMultiplier = 0.65;
  static const double maximumWeightMultiplier = 1.50;

  /// Prediction window. Newest draws count more. Always applied.
  static const int predictionWindow = 50;
  static const double predictionHalfLife = 15.0;
  static const int predictionCandidatePool = 120;

  /// Only trust a bias claim at this level.
  static const double biasSignificanceLevel = 0.01;

  /// Fewer draws than this cannot support a meaningful bias test.
  static const int minDrawsForBiasTest = 100;

  /// Avoid combinations commonly chosen by other players.
  static const bool enableAntiPopularFilter = true;

  /// Highest popularity score accepted by [generateOneSet].
  static const int maxPopularityScore = 1;

  static const int maxGenerationAttempts = 300;
  static const int predictionSetCount = 3;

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
  // DRAW VALIDATION
  // ==========================================================================

  static bool isValidDraw({required LottoDraw draw, required String gameCode}) {
    final upper = gameCode.toUpperCase();
    final numbers = draw.numbers;
    final minNum = minimumNumberForGame(upper);
    final maxNum = maxNumberForGame(upper);

    if (isDigitGame(upper)) {
      return numbers.length == digitCountForGame(upper) &&
          numbers.every((n) => n >= 0 && n <= 9);
    }

    return numbers.length == 6 &&
        numbers.every((n) => n >= minNum && n <= maxNum) &&
        numbers.toSet().length == 6;
  }

  static List<LottoDraw> validDraws({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    return recentDraws
        .where((draw) => isValidDraw(draw: draw, gameCode: gameCode))
        .toList();
  }

  // ==========================================================================
  // STEP 1: BIAS DETECTION (chi-square goodness of fit)
  // ==========================================================================

  /// Tests whether the observed number counts are consistent with a fair draw.
  ///
  /// For 6-number games the balls are drawn without replacement, so the raw
  /// statistic is rescaled by (N - 1) / (N - 6) to follow a chi-square
  /// distribution with N - 1 degrees of freedom.
  static BiasTestResult testForBias({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    final upper = gameCode.toUpperCase();
    final valid = validDraws(recentDraws: recentDraws, gameCode: upper);
    final minNum = minimumNumberForGame(upper);
    final maxNum = maxNumberForGame(upper);
    final categories = maxNum - minNum + 1;
    final perDraw = numberCountForGame(upper);
    final df = categories - 1;

    if (valid.length < minDrawsForBiasTest) {
      return BiasTestResult(
        chiSquare: 0,
        degreesOfFreedom: df,
        pValue: 1.0,
        drawsAnalyzed: valid.length,
        biasDetected: false,
      );
    }

    final counts = computeFrequency(recentDraws: valid, gameCode: upper);
    final expected = valid.length * perDraw / categories;

    var chi = 0.0;
    for (var n = minNum; n <= maxNum; n++) {
      final diff = (counts[n] ?? 0) - expected;
      chi += diff * diff / expected;
    }

    if (!isDigitGame(upper)) {
      chi *= (categories - 1) / (categories - perDraw);
    }

    final p = chiSquareUpperTail(chi, df);

    return BiasTestResult(
      chiSquare: chi,
      degreesOfFreedom: df,
      pValue: p,
      drawsAnalyzed: valid.length,
      biasDetected: p < biasSignificanceLevel,
    );
  }

  /// P(X >= x) for a chi-square variable with k degrees of freedom
  /// (Wilson-Hilferty approximation, accurate enough for k >= 9).
  static double chiSquareUpperTail(double x, int k) {
    if (x <= 0) return 1.0;
    final h = 2.0 / (9.0 * k);
    final z = (math.pow(x / k, 1.0 / 3.0) - (1.0 - h)) / math.sqrt(h);
    return (1.0 - _normalCdf(z)).clamp(0.0, 1.0).toDouble();
  }

  static double _normalCdf(double z) => 0.5 * (1.0 + _erf(z / math.sqrt2));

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
            math.exp(-ax * ax);
    return sign * y;
  }

  // ==========================================================================
  // STEP 2: NUMBER WEIGHTS
  // ==========================================================================

  static double recencyFactor(int drawIndex) =>
      math.pow(0.5, drawIndex / recencyHalfLife).toDouble();

  /// Display weights. Flat when no bias is detected, unless [requireBias]
  /// is false.
  static Map<int, double> computeNumberWeights({
    required List<LottoDraw> recentDraws,
    required String gameCode,
    bool requireBias = true,
  }) {
    final upper = gameCode.toUpperCase();
    final minNum = minimumNumberForGame(upper);
    final maxNum = maxNumberForGame(upper);
    final isDigit = isDigitGame(upper);
    final valid = validDraws(recentDraws: recentDraws, gameCode: upper);

    final uniform = {for (var n = minNum; n <= maxNum; n++) n: 1.0};

    if (requireBias &&
        !testForBias(recentDraws: valid, gameCode: upper).biasDetected) {
      return uniform;
    }

    final weightedHits = {for (var n = minNum; n <= maxNum; n++) n: 0.0};
    var weightedExposure = 0.0;
    final theoreticalRate = isDigit ? 0.1 : 6.0 / (maxNum - minNum + 1);

    for (var i = 0; i < valid.length; i++) {
      final recency = recencyFactor(i);
      weightedExposure += isDigit
          ? recency * digitCountForGame(upper)
          : recency;
      for (final number in valid[i].numbers) {
        weightedHits[number] = weightedHits[number]! + recency;
      }
    }

    final weights = <int, double>{};
    for (var n = minNum; n <= maxNum; n++) {
      final posteriorRate =
          (priorStrength * theoreticalRate + weightedHits[n]!) /
          (priorStrength + weightedExposure);
      weights[n] = (posteriorRate / theoreticalRate)
          .clamp(minimumWeightMultiplier, maximumWeightMultiplier)
          .toDouble();
    }
    return weights;
  }

  /// Weights for the prediction slip. Every number starts at 1.0, then each
  /// hit in the last [predictionWindow] draws adds a decaying bonus.
  /// Newer draws (index 0) add the most. This does not change fair-draw odds.
  static Map<int, double> predictionWeights({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    final upper = gameCode.toUpperCase();
    final minNum = minimumNumberForGame(upper);
    final maxNum = maxNumberForGame(upper);
    final valid = validDraws(recentDraws: recentDraws, gameCode: upper);
    final weights = {for (var n = minNum; n <= maxNum; n++) n: 1.0};

    final window = math.min(predictionWindow, valid.length);
    for (var i = 0; i < window; i++) {
      final recency = math.pow(0.5, i / predictionHalfLife).toDouble();
      for (final number in valid[i].numbers) {
        weights[number] = weights[number]! + recency;
      }
    }
    return weights;
  }

  // ==========================================================================
  // STEP 3: DESCRIPTIVE STATISTICS
  // ==========================================================================

  static Map<int, int> computeFrequency({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    final minNum = minimumNumberForGame(gameCode);
    final maxNum = maxNumberForGame(gameCode);
    final frequency = {for (var n = minNum; n <= maxNum; n++) n: 0};

    for (final draw in validDraws(
      recentDraws: recentDraws,
      gameCode: gameCode,
    )) {
      for (final n in draw.numbers) {
        frequency[n] = frequency[n]! + 1;
      }
    }
    return frequency;
  }

  /// Hot = most frequent. Cold = longest absence.
  /// Historical labels only: cold numbers are NOT due.
  static HotColdInsights computeHotCold({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    final minNum = minimumNumberForGame(gameCode);
    final maxNum = maxNumberForGame(gameCode);
    final valid = validDraws(recentDraws: recentDraws, gameCode: gameCode);

    final frequency = {for (var n = minNum; n <= maxNum; n++) n: 0};
    final lastSeen = {for (var n = minNum; n <= maxNum; n++) n: valid.length};

    for (var i = 0; i < valid.length; i++) {
      for (final n in valid[i].numbers) {
        frequency[n] = frequency[n]! + 1;
        if (lastSeen[n] == valid.length) lastSeen[n] = i;
      }
    }

    final hot = frequency.keys.toList()
      ..sort((a, b) {
        final c = frequency[b]!.compareTo(frequency[a]!);
        return c != 0 ? c : a.compareTo(b);
      });

    final cold = frequency.keys.toList()
      ..sort((a, b) {
        final c = lastSeen[b]!.compareTo(lastSeen[a]!);
        if (c != 0) return c;
        final f = frequency[a]!.compareTo(frequency[b]!);
        return f != 0 ? f : a.compareTo(b);
      });

    return HotColdInsights(
      hotNumbers: hot.take(3).toList(),
      coldNumbers: cold.take(3).toList(),
    );
  }

  // ==========================================================================
  // STEP 4: POPULARITY SCORE (avoid sharing the jackpot)
  // ==========================================================================

  /// Higher score = combination is more likely to be played by many people.
  /// This does not change the odds of winning; it changes how many people
  /// you would likely split a jackpot with.
  static int popularityScore(
    List<int> numbers,
    String gameCode, {
    List<int>? lastDraw,
  }) {
    var score = 0;

    if (isDigitGame(gameCode)) {
      if (numbers.toSet().length == 1) score += 3;

      var ascending = true, descending = true;
      for (var i = 1; i < numbers.length; i++) {
        if (numbers[i] != numbers[i - 1] + 1) ascending = false;
        if (numbers[i] != numbers[i - 1] - 1) descending = false;
      }
      if (ascending || descending) score += 3;

      if (lastDraw != null && _listEquals(numbers, lastDraw)) score += 2;
      return score;
    }

    final sorted = [...numbers]..sort();

    final birthday = sorted.where((n) => n <= 31).length;
    if (birthday == 6) {
      score += 3;
    } else if (birthday == 5) {
      score += 1;
    }

    var longestRun = 1, run = 1;
    for (var i = 1; i < sorted.length; i++) {
      run = sorted[i] == sorted[i - 1] + 1 ? run + 1 : 1;
      longestRun = math.max(longestRun, run);
    }
    if (longestRun >= 3) score += 2;

    final step = sorted[1] - sorted[0];
    var arithmetic = true;
    for (var i = 2; i < sorted.length; i++) {
      if (sorted[i] - sorted[i - 1] != step) arithmetic = false;
    }
    if (arithmetic) score += 3;

    if (sorted.where((n) => n % 5 == 0).length >= 4) score += 1;
    final lastDigitCounts = <int, int>{};
    for (final n in sorted) {
      lastDigitCounts[n % 10] = (lastDigitCounts[n % 10] ?? 0) + 1;
    }
    if (lastDigitCounts.values.any((c) => c >= 4)) score += 1;

    if (lastDraw != null &&
        sorted.where((n) => lastDraw.contains(n)).length >= 3) {
      score += 2;
    }

    return score;
  }

  static bool _listEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static double _shapePenalty(List<int> numbers, String gameCode) {
    if (isDigitGame(gameCode)) return 0;

    final sorted = [...numbers]..sort();
    final minNum = minimumNumberForGame(gameCode);
    final maxNum = maxNumberForGame(gameCode);
    const pick = 6;
    final n = maxNum - minNum + 1;
    final expected = pick * (maxNum + minNum) / 2.0;
    final populationVar = (n * n - 1) / 12.0;
    final sumVar = pick * ((n - pick) / (n - 1)) * populationVar;
    final sum = sorted.fold<int>(0, (total, value) => total + value);
    final z = (sum - expected).abs() / math.sqrt(sumVar);

    var penalty = 0.0;
    if (z > 1.6) penalty += (z - 1.6) * 1.5;

    final odds = sorted.where((value) => value.isOdd).length;
    if (odds == 0 || odds == pick) {
      penalty += 2;
    } else if (odds == 1 || odds == pick - 1) {
      penalty += 0.6;
    }

    final mid = (minNum + maxNum) / 2.0;
    final low = sorted.where((value) => value <= mid).length;
    if (low == 0 || low == pick) penalty += 2;
    if (sorted.last - sorted.first < n * 0.35) penalty += 1.5;
    return penalty;
  }

  static double _overlapCost(
    List<int> candidate,
    List<List<int>> chosen,
    String gameCode,
  ) {
    if (chosen.isEmpty) return 0;

    if (isDigitGame(gameCode)) {
      var cost = 0.0;
      for (final previous in chosen) {
        for (var i = 0; i < candidate.length; i++) {
          if (candidate[i] == previous[i]) cost += 1;
        }
      }
      return cost;
    }

    final used = chosen.expand((set) => set).toSet();
    return candidate.where(used.contains).length.toDouble();
  }

  // ==========================================================================
  // STEP 5: WEIGHTED RANDOM PICKING
  // ==========================================================================

  static int weightedPick({
    required Map<int, double> weights,
    required int minNum,
    required int maxNum,
    required Set<int> excluded,
    required math.Random random,
  }) {
    var total = 0.0;
    for (var n = minNum; n <= maxNum; n++) {
      if (!excluded.contains(n)) total += weights[n] ?? 1.0;
    }
    if (total <= 0 || !total.isFinite) {
      throw StateError('Invalid number weights.');
    }

    var roll = random.nextDouble() * total;
    for (var n = minNum; n <= maxNum; n++) {
      if (excluded.contains(n)) continue;
      roll -= weights[n] ?? 1.0;
      if (roll <= 0) return n;
    }
    for (var n = maxNum; n >= minNum; n--) {
      if (!excluded.contains(n)) return n;
    }
    throw StateError('No available numbers to select.');
  }

  // ==========================================================================
  // STEP 6: GENERATE ONE COMBINATION
  // ==========================================================================

  static List<int> _rawCandidate({
    required String gameCode,
    required Map<int, double> weights,
    required math.Random random,
  }) {
    final minNum = minimumNumberForGame(gameCode);
    final maxNum = maxNumberForGame(gameCode);

    if (isDigitGame(gameCode)) {
      return List.generate(
        digitCountForGame(gameCode),
        (_) => weightedPick(
          weights: weights,
          minNum: minNum,
          maxNum: maxNum,
          excluded: const <int>{},
          random: random,
        ),
      );
    }

    final selected = <int>{};
    while (selected.length < 6) {
      selected.add(
        weightedPick(
          weights: weights,
          minNum: minNum,
          maxNum: maxNum,
          excluded: selected,
          random: random,
        ),
      );
    }
    return selected.toList()..sort();
  }

  static List<int> generateOneSet({
    required String gameCode,
    required Map<int, double> weights,
    required math.Random random,
    List<int>? lastDraw,
  }) {
    final upper = gameCode.toUpperCase();

    List<int>? best;
    var bestScore = 1 << 30;

    for (var attempt = 0; attempt < maxGenerationAttempts; attempt++) {
      final candidate = _rawCandidate(
        gameCode: upper,
        weights: weights,
        random: random,
      );

      if (!enableAntiPopularFilter) return candidate;

      final score = popularityScore(candidate, upper, lastDraw: lastDraw);
      if (score <= maxPopularityScore) return candidate;

      if (score < bestScore) {
        bestScore = score;
        best = candidate;
      }
    }
    return best!;
  }

  // ==========================================================================
  // STEP 7: PREDICT
  // ==========================================================================

  /// The one slip to show as the prediction.
  ///
  /// Numbers that appeared in the last 50 draws are more likely to be drawn
  /// into the slip. Newer draws count more. The result is still one ordinary
  /// ticket: it is not the known next winner.
  ///
  /// Pass Random(seed) for a repeatable result.
  static LuckyPickSet predictNextCombination({
    required List<LottoDraw> recentDraws,
    required String gameCode,
    math.Random? random,
  }) {
    final upper = gameCode.toUpperCase();
    maxNumberForGame(upper);

    final rng = random ?? math.Random();
    final valid = validDraws(recentDraws: recentDraws, gameCode: upper);
    final weights = predictionWeights(recentDraws: valid, gameCode: upper);
    final lastDraw = valid.isEmpty ? null : valid.first.numbers;

    return LuckyPickSet(
      label: 'Prediction',
      numbers: generateOneSet(
        gameCode: upper,
        weights: weights,
        random: rng,
        lastDraw: lastDraw,
      ),
    );
  }

  /// Three slips from the same prediction weights.
  ///
  /// The first slip is the single prediction. The next two use the same
  /// history weights, then prefer combinations that do not repeat numbers
  /// already chosen and that are not crowd patterns.
  static List<LuckyPickSet> predictNextSets({
    required List<LottoDraw> recentDraws,
    required String gameCode,
    math.Random? random,
  }) {
    final upper = gameCode.toUpperCase();
    maxNumberForGame(upper);

    final rng = random ?? math.Random();
    final valid = validDraws(recentDraws: recentDraws, gameCode: upper);
    final weights = predictionWeights(recentDraws: valid, gameCode: upper);
    final lastDraw = valid.isEmpty ? null : valid.first.numbers;

    final first = predictNextCombination(
      recentDraws: valid,
      gameCode: upper,
      random: rng,
    );

    final chosen = <List<int>>[first.numbers];
    final seen = <String>{first.numbers.join(',')};
    final results = <LuckyPickSet>[first];

    for (var s = 1; s < predictionSetCount; s++) {
      List<int>? best;
      var bestScore = double.infinity;

      for (var i = 0; i < predictionCandidatePool; i++) {
        final candidate = _rawCandidate(
          gameCode: upper,
          weights: weights,
          random: rng,
        );
        final key = candidate.join(',');
        if (seen.contains(key)) continue;

        final score =
            popularityScore(candidate, upper, lastDraw: lastDraw) * 3 +
            _shapePenalty(candidate, upper) +
            _overlapCost(candidate, chosen, upper) * 1.35;

        if (score < bestScore) {
          bestScore = score;
          best = candidate;
        }
      }

      final numbers =
          best ??
          generateOneSet(
            gameCode: upper,
            weights: weights,
            random: rng,
            lastDraw: lastDraw,
          );
      seen.add(numbers.join(','));
      chosen.add(numbers);
      results.add(
        LuckyPickSet(
          label: 'Set ${String.fromCharCode(65 + s)}',
          numbers: numbers,
        ),
      );
    }
    return results;
  }

  // ==========================================================================
  // STEP 8: BACKTEST (walk-forward, no peeking)
  // ==========================================================================

  /// For each of the newest [testDraws] draws, generate sets using ONLY the
  /// draws that came before it, then count matches.
  ///
  /// Lotto games: hits = numbers in common (order ignored).
  /// Digit games: hits = digits matching in the same position.
  ///
  /// Compare [BacktestResult.lift] to 1.0. On a fair lottery it will stay
  /// close to 1.0 no matter how the engine is tuned.
  ///
  /// This is CPU-heavy for long histories; run it with Flutter's compute()
  /// to keep the UI responsive.
  static BacktestResult backtest({
    required List<LottoDraw> recentDraws,
    required String gameCode,
    int testDraws = 100,
    int minTrainingDraws = 30,
    int seed = 42,
  }) {
    final upper = gameCode.toUpperCase();
    final valid = validDraws(recentDraws: recentDraws, gameCode: upper);
    final isDigit = isDigitGame(upper);
    final rng = math.Random(seed);

    var totalHits = 0, sets = 0, tested = 0;
    final distribution = <int, int>{};

    for (
      var i = 0;
      i < testDraws && i + 1 + minTrainingDraws <= valid.length;
      i++
    ) {
      final target = valid[i].numbers;
      final history = valid.sublist(i + 1);

      final picks = predictNextSets(
        recentDraws: history,
        gameCode: upper,
        random: rng,
      );

      for (final pick in picks) {
        int hits;
        if (isDigit) {
          hits = 0;
          for (var p = 0; p < target.length; p++) {
            if (pick.numbers[p] == target[p]) hits++;
          }
        } else {
          hits = pick.numbers.where(target.contains).length;
        }
        totalHits += hits;
        sets++;
        distribution[hits] = (distribution[hits] ?? 0) + 1;
      }
      tested++;
    }

    final expected = isDigit
        ? digitCountForGame(upper) * 0.1
        : 36.0 / (maxNumberForGame(upper) - minimumNumberForGame(upper) + 1);

    return BacktestResult(
      drawsTested: tested,
      setsTested: sets,
      averageHitsPerSet: sets == 0 ? 0 : totalHits / sets,
      expectedHitsIfRandom: expected,
      hitDistribution: distribution,
    );
  }

  // ==========================================================================
  // STEP 9: RANKING
  // ==========================================================================

  /// Ranked by the same recent-hit weights the prediction uses.
  static List<MapEntry<int, double>> getRankedNumbers({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    final weights = predictionWeights(
      recentDraws: recentDraws,
      gameCode: gameCode,
    );

    return weights.entries.toList()..sort((a, b) {
      final c = b.value.compareTo(a.value);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  }
}
