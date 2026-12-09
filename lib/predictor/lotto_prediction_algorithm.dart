import 'dart:math' as math;

import '../models/lotto_models.dart';

/// ============================================================================
/// SWERTECHECK - IMPROVED LOTTO PREDICTION ENGINE
/// ============================================================================
///
/// Method:
/// 1. Bayesian-smoothed historical frequency
/// 2. Exponential recency weighting
/// 3. Weighted random sampling
/// 4. Optional combination balance filters
/// 5. Hot and cold historical insights
/// 6. Historical draw validation
///
/// IMPORTANT:
/// This is a statistical number-selection heuristic.
/// It cannot predict independent, fair PCSO lottery draws.
/// Historical frequencies do not change the true probability of a number.
///
/// recentDraws MUST be ordered NEWEST FIRST.
///
/// Supports:
/// 6/58, 6/55, 6/49, 6/45, 6/42
/// 2D, 3D, 4D, 6D
///
/// ============================================================================

class LottoPredictionAlgorithm {
  // ==========================================================================
  // CONFIGURATION
  // ==========================================================================

  /// Bayesian prior strength.
  ///
  /// Higher = historical frequencies have less influence.
  /// Lower = historical frequencies have more influence.
  static const double priorStrength = 30.0;

  /// Number of draws after which recency influence is halved.
  static const double recencyHalfLife = 20.0;

  /// Prevent historical patterns from excessively changing weights.
  static const double minimumWeightMultiplier = 0.65;
  static const double maximumWeightMultiplier = 1.50;

  /// Optional combination filters.
  ///
  /// Disabled by default because these filters do not improve
  /// the actual probability of winning.
  static const bool enableBalanceFilters = false;

  /// Odd/even balance for 6-number games.
  static const int minOddCount = 2;
  static const int maxOddCount = 4;

  /// Maximum number of attempts to generate an acceptable combination.
  static const int maxGenerationAttempts = 200;

  /// Number of generated combinations.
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

  static bool isDigitGame(String gameCode) {
    return const ['2D', '3D', '4D', '6D'].contains(gameCode.toUpperCase());
  }

  static int digitCountForGame(String gameCode) {
    switch (gameCode.toUpperCase()) {
      case '2D':
        return 2;
      case '3D':
        return 3;
      case '4D':
        return 4;
      case '6D':
        return 6;
      default:
        return 6;
    }
  }

  static int numberCountForGame(String gameCode) {
    if (isDigitGame(gameCode)) {
      return digitCountForGame(gameCode);
    }
    return 6;
  }

  static int minimumNumberForGame(String gameCode) {
    return isDigitGame(gameCode) ? 0 : 1;
  }

  // ==========================================================================
  // DRAW VALIDATION
  // ==========================================================================

  /// Reject invalid historical results before statistical analysis.
  ///
  /// Lotto games:
  /// - Exactly six numbers.
  /// - Numbers must be within the game's range.
  /// - No duplicate numbers.
  ///
  /// Digit games:
  /// - Correct number of digits.
  /// - Every digit must be between 0 and 9.
  /// - Repeated digits are allowed.
  ///
  /// NOTE:
  /// This expects digit games to be represented as individual digits
  /// in LottoDraw.numbers, not as one combined integer.
  static bool isValidDraw({required LottoDraw draw, required String gameCode}) {
    final upper = gameCode.toUpperCase();
    final numbers = draw.numbers;

    final minNum = minimumNumberForGame(upper);
    final maxNum = maxNumberForGame(upper);

    if (isDigitGame(upper)) {
      if (numbers.length != digitCountForGame(upper)) {
        return false;
      }

      return numbers.every((n) => n >= 0 && n <= 9);
    }

    if (numbers.length != 6) {
      return false;
    }

    if (numbers.any((n) => n < minNum || n > maxNum)) {
      return false;
    }

    return numbers.toSet().length == 6;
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
  // STEP 1: EXPONENTIAL RECENCY WEIGHT
  // ==========================================================================

  /// Newer draws have more influence.
  ///
  /// Example with a half-life of 20:
  ///
  /// Draw 0  = 1.000
  /// Draw 20 = 0.500
  /// Draw 40 = 0.250
  /// Draw 60 = 0.125
  ///
  /// This reduces the influence of very old results.
  static double recencyFactor(int drawIndex) {
    return math.pow(0.5, drawIndex / recencyHalfLife).toDouble();
  }

  // ==========================================================================
  // STEP 2: COMPUTE NUMBER WEIGHTS
  // ==========================================================================

  /// Calculate smoothed historical number weights.
  ///
  /// This does NOT return the actual probability of winning.
  ///
  /// Instead, it returns relative sampling weights.
  ///
  /// Formula:
  ///
  /// Posterior Rate =
  /// (Prior Strength * Theoretical Rate + Weighted Hits)
  /// /
  /// (Prior Strength + Weighted Exposure)
  ///
  /// Relative Weight = Posterior Rate / Theoretical Rate
  ///
  /// Weights are capped to prevent extreme historical bias.
  static Map<int, double> computeNumberWeights({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    final upper = gameCode.toUpperCase();

    final minNum = minimumNumberForGame(upper);
    final maxNum = maxNumberForGame(upper);

    final isDigit = isDigitGame(upper);

    final valid = validDraws(recentDraws: recentDraws, gameCode: upper);

    final weightedHits = <int, double>{};

    for (var n = minNum; n <= maxNum; n++) {
      weightedHits[n] = 0.0;
    }

    var weightedExposure = 0.0;

    final theoreticalRate = isDigit ? 0.1 : 6.0 / (maxNum - minNum + 1);

    for (var i = 0; i < valid.length; i++) {
      final draw = valid[i];
      final recency = recencyFactor(i);

      if (isDigit) {
        // Each digit position is an independent observation.
        weightedExposure += recency * digitCountForGame(upper);
      } else {
        weightedExposure += recency;
      }

      for (final number in draw.numbers) {
        weightedHits[number] = (weightedHits[number] ?? 0.0) + recency;
      }
    }

    final weights = <int, double>{};

    for (var n = minNum; n <= maxNum; n++) {
      final hits = weightedHits[n] ?? 0.0;

      final posteriorRate =
          (priorStrength * theoreticalRate + hits) /
          (priorStrength + weightedExposure);

      final relativeWeight = posteriorRate / theoreticalRate;

      weights[n] = relativeWeight
          .clamp(minimumWeightMultiplier, maximumWeightMultiplier)
          .toDouble();
    }

    return weights;
  }

  // ==========================================================================
  // STEP 3: HISTORICAL FREQUENCY ANALYSIS
  // ==========================================================================

  /// Counts how often each number appeared.
  ///
  /// This is a descriptive statistic, not a winning probability.
  static Map<int, int> computeFrequency({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    final minNum = minimumNumberForGame(gameCode);
    final maxNum = maxNumberForGame(gameCode);

    final valid = validDraws(recentDraws: recentDraws, gameCode: gameCode);

    final frequency = <int, int>{};

    for (var n = minNum; n <= maxNum; n++) {
      frequency[n] = 0;
    }

    for (final draw in valid) {
      for (final n in draw.numbers) {
        frequency[n] = (frequency[n] ?? 0) + 1;
      }
    }

    return frequency;
  }

  // ==========================================================================
  // STEP 4: HOT AND COLD NUMBERS
  // ==========================================================================

  /// Hot = most frequently observed.
  ///
  /// Cold = longest time since last appearance.
  ///
  /// These are historical labels only.
  /// Cold numbers are NOT necessarily due to appear.
  static HotColdInsights computeHotCold({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    final minNum = minimumNumberForGame(gameCode);
    final maxNum = maxNumberForGame(gameCode);

    final valid = validDraws(recentDraws: recentDraws, gameCode: gameCode);

    final frequency = <int, int>{};
    final lastSeenIndex = <int, int>{};

    for (var n = minNum; n <= maxNum; n++) {
      frequency[n] = 0;
      lastSeenIndex[n] = valid.length;
    }

    for (var i = 0; i < valid.length; i++) {
      for (final n in valid[i].numbers) {
        frequency[n] = (frequency[n] ?? 0) + 1;

        if (lastSeenIndex[n] == valid.length) {
          lastSeenIndex[n] = i;
        }
      }
    }

    // Most frequently observed numbers.
    final hotSorted = frequency.keys.toList()
      ..sort((a, b) {
        final comparison = frequency[b]!.compareTo(frequency[a]!);

        if (comparison != 0) {
          return comparison;
        }

        return a.compareTo(b);
      });

    // Numbers with the longest absence.
    final coldSorted = frequency.keys.toList()
      ..sort((a, b) {
        final comparison = lastSeenIndex[b]!.compareTo(lastSeenIndex[a]!);

        if (comparison != 0) {
          return comparison;
        }

        final frequencyComparison = frequency[a]!.compareTo(frequency[b]!);

        if (frequencyComparison != 0) {
          return frequencyComparison;
        }

        return a.compareTo(b);
      });

    return HotColdInsights(
      hotNumbers: hotSorted.take(3).toList(),
      coldNumbers: coldSorted.take(3).toList(),
    );
  }

  // ==========================================================================
  // STEP 5: WEIGHTED RANDOM PICKING
  // ==========================================================================

  /// Select one number according to relative historical weights.
  ///
  /// For lotto games, previously selected numbers are excluded.
  /// For digit games, each position is selected independently.
  static int weightedPick({
    required Map<int, double> weights,
    required int minNum,
    required int maxNum,
    required Set<int> excluded,
    required math.Random random,
  }) {
    var totalWeight = 0.0;

    for (var n = minNum; n <= maxNum; n++) {
      if (!excluded.contains(n)) {
        totalWeight += weights[n] ?? 1.0;
      }
    }

    if (totalWeight <= 0 || !totalWeight.isFinite) {
      throw StateError('Invalid number weights.');
    }

    var roll = random.nextDouble() * totalWeight;

    for (var n = minNum; n <= maxNum; n++) {
      if (excluded.contains(n)) continue;

      roll -= weights[n] ?? 1.0;

      if (roll <= 0) {
        return n;
      }
    }

    // Floating-point safety fallback.
    for (var n = maxNum; n >= minNum; n--) {
      if (!excluded.contains(n)) {
        return n;
      }
    }

    throw StateError('No available numbers to select.');
  }

  // ==========================================================================
  // STEP 6: COMBINATION VALIDATION
  // ==========================================================================

  /// Calculate the theoretical sum range for six unique numbers.
  ///
  /// Uses the expected sum +/- 1.5 standard deviations.
  ///
  /// This is an optional aesthetic filter, not a probability improvement.
  static bool isBalancedCombination(List<int> numbers, int maxNum) {
    if (numbers.length != 6) return false;

    final oddCount = numbers.where((n) => n.isOdd).length;

    if (oddCount < minOddCount || oddCount > maxOddCount) {
      return false;
    }

    final n = maxNum.toDouble();

    // Population is 1 through maxNum.
    // Six numbers are selected without replacement.
    final mean = 6.0 * (n + 1.0) / 2.0;

    final variance = 6.0 * (n - 6.0) * (n + 1.0) / 12.0;

    final standardDeviation = math.sqrt(variance);

    final minPossibleSum = 1 + 2 + 3 + 4 + 5 + 6;

    final maxPossibleSum =
        maxNum +
        (maxNum - 1) +
        (maxNum - 2) +
        (maxNum - 3) +
        (maxNum - 4) +
        (maxNum - 5);

    final minSum = math.max(
      minPossibleSum,
      (mean - 1.5 * standardDeviation).floor(),
    );

    final maxSum = math.min(
      maxPossibleSum,
      (mean + 1.5 * standardDeviation).ceil(),
    );

    final sum = numbers.fold<int>(0, (total, number) => total + number);

    return sum >= minSum && sum <= maxSum;
  }

  // ==========================================================================
  // STEP 7: GENERATE ONE COMBINATION
  // ==========================================================================

  static List<int> generateOneSet({
    required String gameCode,
    required Map<int, double> weights,
    required math.Random random,
  }) {
    final upper = gameCode.toUpperCase();

    final minNum = minimumNumberForGame(upper);
    final maxNum = maxNumberForGame(upper);

    // ------------------------------------------------------------------------
    // DIGIT GAMES
    // ------------------------------------------------------------------------
    //
    // Repetition is allowed.
    //
    // Example:
    // 2D:  07
    // 3D:  777
    // 4D:  1201
    // 6D:  123123
    //
    // Every digit position is generated independently.
    // ------------------------------------------------------------------------

    if (isDigitGame(upper)) {
      final count = digitCountForGame(upper);

      return List.generate(
        count,
        (_) => weightedPick(
          weights: weights,
          minNum: minNum,
          maxNum: maxNum,
          excluded: <int>{},
          random: random,
        ),
      );
    }

    // ------------------------------------------------------------------------
    // SIX-NUMBER LOTTO GAMES
    // ------------------------------------------------------------------------

    for (var attempt = 0; attempt < maxGenerationAttempts; attempt++) {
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

      final numbers = selected.toList()..sort();

      if (!enableBalanceFilters || isBalancedCombination(numbers, maxNum)) {
        return numbers;
      }
    }

    // Fallback: always return a valid six-number combination.
    final fallback = <int>{};

    while (fallback.length < 6) {
      fallback.add(
        weightedPick(
          weights: weights,
          minNum: minNum,
          maxNum: maxNum,
          excluded: fallback,
          random: random,
        ),
      );
    }

    return fallback.toList()..sort();
  }

  // ==========================================================================
  // STEP 8: GENERATE PREDICTION SETS
  // ==========================================================================

  /// Generate three different number combinations.
  ///
  /// Pass Random(seed) for reproducible results.
  ///
  /// Example:
  ///
  /// random: Random(12345)
  ///
  /// The same historical data and seed produce the same results.
  static List<LuckyPickSet> predictNextSets({
    required List<LottoDraw> recentDraws,
    required String gameCode,
    math.Random? random,
  }) {
    final upper = gameCode.toUpperCase();

    // Validate the game before generating combinations.
    maxNumberForGame(upper);

    final rng = random ?? math.Random();

    final weights = computeNumberWeights(
      recentDraws: recentDraws,
      gameCode: upper,
    );

    const labels = ['Set A', 'Set B', 'Set C'];

    final results = <LuckyPickSet>[];
    final seen = <String>{};

    for (final label in labels) {
      List<int> numbers = [];

      // Try to avoid duplicate combinations.
      for (var attempt = 0; attempt < 100; attempt++) {
        numbers = generateOneSet(
          gameCode: upper,
          weights: weights,
          random: rng,
        );

        final signature = numbers.join(',');

        if (!seen.contains(signature)) {
          seen.add(signature);
          break;
        }
      }

      results.add(LuckyPickSet(label: label, numbers: numbers));
    }

    return results;
  }

  // ==========================================================================
  // STEP 9: ANALYSIS SUMMARY
  // ==========================================================================

  /// Returns the number weights sorted from highest to lowest.
  ///
  /// Useful for displaying number rankings in your application.
  static List<MapEntry<int, double>> getRankedNumbers({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    final weights = computeNumberWeights(
      recentDraws: recentDraws,
      gameCode: gameCode,
    );

    final ranked = weights.entries.toList()
      ..sort((a, b) {
        final comparison = b.value.compareTo(a.value);

        if (comparison != 0) {
          return comparison;
        }

        return a.key.compareTo(b.key);
      });

    return ranked;
  }
}
