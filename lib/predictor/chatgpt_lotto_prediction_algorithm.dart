import 'dart:math' as math;

import '../models/lotto_models.dart';

/// ============================================================================
/// SWERTECHECK V2 - MONTE CARLO COMBINATION ENGINE
/// ============================================================================
///
/// APPROACH:
/// 1. Uniform random combination generation.
/// 2. Statistical pattern analysis.
/// 3. Anti-popularity heuristics.
/// 4. Combination diversity.
/// 5. Candidate pool selection.
///
/// IMPORTANT:
/// This engine does not predict future winning numbers.
/// It generates mathematically valid, diversified combinations.
///
/// Historical draws are validated but are not used to assign predictive
/// weights. A fair independent lottery has no memory of previous draws.
///
/// recentDraws MUST be ordered NEWEST FIRST.
///
/// Supports: 6/58, 6/55, 6/49, 6/45, 6/42, 2D, 3D, 4D, 6D
/// ============================================================================

class CombinationAnalysis {
  final int oddCount;
  final int evenCount;
  final int lowCount;
  final int highCount;
  final int sum;
  final int longestConsecutiveRun;
  final int popularityScore;
  final int patternScore;
  final int totalScore;

  const CombinationAnalysis({
    required this.oddCount,
    required this.evenCount,
    required this.lowCount,
    required this.highCount,
    required this.sum,
    required this.longestConsecutiveRun,
    required this.popularityScore,
    required this.patternScore,
    required this.totalScore,
  });
}

class LottoPredictionAlgorithm {
  // ==========================================================================
  // CONFIGURATION
  // ==========================================================================

  static const int predictionSetCount = 3;

  /// Number of random combinations to examine.
  static const int candidatePoolSize = 5000;

  /// Maximum accepted pattern score.
  static const int maximumPatternScore = 5;

  /// Maximum accepted popularity score.
  static const int maximumPopularityScore = 3;

  /// Maximum shared numbers between two 6-number combinations.
  static const int maximumSharedNumbers = 3;

  /// Number of attempts to find sufficiently diverse combinations.
  static const int maximumSelectionAttempts = 1000;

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
        throw ArgumentError('Unsupported game: $gameCode');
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
        throw ArgumentError('Not a digit game: $gameCode');
    }
  }

  static int numberCountForGame(String gameCode) {
    return isDigitGame(gameCode) ? digitCountForGame(gameCode) : 6;
  }

  static int minimumNumberForGame(String gameCode) {
    return isDigitGame(gameCode) ? 0 : 1;
  }

  // ==========================================================================
  // STEP 1: VALIDATE HISTORICAL DRAWS
  // ==========================================================================

  static bool isValidDraw({required LottoDraw draw, required String gameCode}) {
    final game = gameCode.toUpperCase();
    final numbers = draw.numbers;

    if (isDigitGame(game)) {
      return numbers.length == digitCountForGame(game) &&
          numbers.every((n) => n >= 0 && n <= 9);
    }

    return numbers.length == 6 &&
        numbers.every((n) => n >= 1 && n <= maxNumberForGame(game)) &&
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
  // STEP 2: UNIFORM RANDOM NUMBER GENERATION
  // ==========================================================================

  /// Generates a uniformly random combination.
  ///
  /// 6-number games:
  /// - No repeated numbers.
  /// - Numbers are sorted.
  ///
  /// Digit games:
  /// - Repeated digits are allowed.
  /// - Original digit positions are preserved.
  static List<int> generateRandomCombination({
    required String gameCode,
    required math.Random random,
  }) {
    final game = gameCode.toUpperCase();
    final min = minimumNumberForGame(game);
    final max = maxNumberForGame(game);

    if (isDigitGame(game)) {
      return List.generate(digitCountForGame(game), (_) => random.nextInt(10));
    }

    final numbers = List<int>.generate(max - min + 1, (i) => min + i);

    // Fisher-Yates shuffle.
    for (var i = numbers.length - 1; i > 0; i--) {
      final j = random.nextInt(i + 1);
      final temp = numbers[i];
      numbers[i] = numbers[j];
      numbers[j] = temp;
    }

    return numbers.take(6).toList()..sort();
  }

  // ==========================================================================
  // STEP 3: COMBINATION ANALYSIS
  // ==========================================================================

  static CombinationAnalysis analyzeCombination({
    required List<int> numbers,
    required String gameCode,
  }) {
    final game = gameCode.toUpperCase();

    if (isDigitGame(game)) {
      return _analyzeDigitCombination(numbers, game);
    }

    return _analyzeLottoCombination(numbers, game);
  }

  // --------------------------------------------------------------------------
  // 3A. 6-NUMBER LOTTO ANALYSIS
  // --------------------------------------------------------------------------

  static CombinationAnalysis _analyzeLottoCombination(
    List<int> numbers,
    String game,
  ) {
    final sorted = [...numbers]..sort();

    final min = minimumNumberForGame(game);
    final max = maxNumberForGame(game);
    final midpoint = (min + max) / 2;

    final odd = sorted.where((n) => n.isOdd).length;
    final even = 6 - odd;

    final low = sorted.where((n) => n <= midpoint).length;
    final high = 6 - low;

    final sum = sorted.fold<int>(0, (a, b) => a + b);

    // Consecutive number analysis.
    var longestRun = 1;
    var currentRun = 1;

    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i] == sorted[i - 1] + 1) {
        currentRun++;
      } else {
        currentRun = 1;
      }

      longestRun = math.max(longestRun, currentRun);
    }

    var patternScore = 0;
    var popularityScore = 0;

    // ----------------------------------------------------------
    // ODD / EVEN DISTRIBUTION
    // ----------------------------------------------------------

    // Prefer a reasonably balanced distribution.
    if (odd < 2 || odd > 4) {
      patternScore += 2;
    }

    // ----------------------------------------------------------
    // LOW / HIGH DISTRIBUTION
    // ----------------------------------------------------------

    if (low < 2 || low > 4) {
      patternScore += 2;
    }

    // ----------------------------------------------------------
    // NUMBER SUM
    // ----------------------------------------------------------

    final expectedSum = 6 * (min + max) / 2;
    final sumTolerance = (max - min) * 1.5;

    if ((sum - expectedSum).abs() > sumTolerance) {
      patternScore += 2;
    }

    // ----------------------------------------------------------
    // CONSECUTIVE NUMBERS
    // ----------------------------------------------------------

    if (longestRun >= 3) {
      patternScore += 2;
      popularityScore += 1;
    }

    // ----------------------------------------------------------
    // DECADE CONCENTRATION
    // ----------------------------------------------------------

    final decades = <int, int>{};

    for (final n in sorted) {
      final decade = n ~/ 10;
      decades[decade] = (decades[decade] ?? 0) + 1;
    }

    if (decades.values.any((count) => count >= 4)) {
      patternScore += 2;
    }

    // ----------------------------------------------------------
    // POPULAR HUMAN NUMBER PATTERNS
    // ----------------------------------------------------------

    // All six numbers fall within typical birthday dates.
    final birthdayNumbers = sorted.where((n) => n <= 31).length;

    if (birthdayNumbers == 6) {
      popularityScore += 3;
    } else if (birthdayNumbers == 5) {
      popularityScore += 1;
    }

    // Arithmetic progression.
    final step = sorted[1] - sorted[0];

    var arithmetic = true;

    for (var i = 2; i < sorted.length; i++) {
      if (sorted[i] - sorted[i - 1] != step) {
        arithmetic = false;
        break;
      }
    }

    if (arithmetic) {
      popularityScore += 3;
    }

    // Too many multiples of five.
    if (sorted.where((n) => n % 5 == 0).length >= 4) {
      popularityScore += 1;
    }

    // Too many numbers sharing the same last digit.
    final lastDigits = <int, int>{};

    for (final n in sorted) {
      lastDigits[n % 10] = (lastDigits[n % 10] ?? 0) + 1;
    }

    if (lastDigits.values.any((count) => count >= 4)) {
      popularityScore += 1;
    }

    return CombinationAnalysis(
      oddCount: odd,
      evenCount: even,
      lowCount: low,
      highCount: high,
      sum: sum,
      longestConsecutiveRun: longestRun,
      popularityScore: popularityScore,
      patternScore: patternScore,
      totalScore: patternScore + popularityScore,
    );
  }

  // --------------------------------------------------------------------------
  // 3B. DIGIT GAME ANALYSIS
  // --------------------------------------------------------------------------

  static CombinationAnalysis _analyzeDigitCombination(
    List<int> numbers,
    String game,
  ) {
    var popularity = 0;
    var pattern = 0;

    final uniqueDigits = numbers.toSet().length;

    // All digits are identical: 1111, 777, 000000.
    if (uniqueDigits == 1) {
      popularity += 4;
    }

    // Sequential digits: 1234, 123456, 9876.
    var ascending = true;
    var descending = true;

    for (var i = 1; i < numbers.length; i++) {
      if (numbers[i] != numbers[i - 1] + 1) {
        ascending = false;
      }

      if (numbers[i] != numbers[i - 1] - 1) {
        descending = false;
      }
    }

    if (ascending || descending) {
      popularity += 3;
    }

    // Repeated alternating patterns: 1212, 3434, 123123.
    if (numbers.length >= 4) {
      var alternating = true;

      for (var i = 2; i < numbers.length; i++) {
        if (numbers[i] != numbers[i - 2]) {
          alternating = false;
          break;
        }
      }

      if (alternating) {
        popularity += 2;
      }
    }

    // Digit concentration.
    if (uniqueDigits <= 2) {
      pattern += 2;
    }

    // Too many repeated digits.
    final counts = <int, int>{};

    for (final n in numbers) {
      counts[n] = (counts[n] ?? 0) + 1;
    }

    if (counts.values.any((count) => count >= 4)) {
      pattern += 2;
    }

    return CombinationAnalysis(
      oddCount: numbers.where((n) => n.isOdd).length,
      evenCount: numbers.where((n) => n.isEven).length,
      lowCount: numbers.where((n) => n <= 4).length,
      highCount: numbers.where((n) => n >= 5).length,
      sum: numbers.fold<int>(0, (a, b) => a + b),
      longestConsecutiveRun: 0,
      popularityScore: popularity,
      patternScore: pattern,
      totalScore: popularity + pattern,
    );
  }

  // ==========================================================================
  // STEP 4: CANDIDATE FILTERING
  // ==========================================================================

  static bool isAcceptableCombination({
    required List<int> numbers,
    required String gameCode,
  }) {
    final analysis = analyzeCombination(numbers: numbers, gameCode: gameCode);

    return analysis.patternScore <= maximumPatternScore &&
        analysis.popularityScore <= maximumPopularityScore;
  }

  // ==========================================================================
  // STEP 5: DIVERSITY CHECK
  // ==========================================================================

  /// Checks whether a new combination is sufficiently different
  /// from combinations that have already been selected.
  static bool isDiverse({
    required List<int> candidate,
    required List<List<int>> selected,
    required String gameCode,
  }) {
    for (final existing in selected) {
      if (isDigitGame(gameCode)) {
        // Digit games: compare matching positions.
        var matchingPositions = 0;

        for (var i = 0; i < candidate.length; i++) {
          if (candidate[i] == existing[i]) {
            matchingPositions++;
          }
        }

        // Require at least two different positions.
        if (matchingPositions >= candidate.length - 1) {
          return false;
        }
      } else {
        // Lotto: compare shared numbers.
        final shared = candidate.where(existing.contains).length;

        if (shared > maximumSharedNumbers) {
          return false;
        }
      }
    }

    return true;
  }

  // ==========================================================================
  // STEP 6: GENERATE CANDIDATE POOL
  // ==========================================================================

  static List<List<int>> generateCandidatePool({
    required String gameCode,
    required math.Random random,
    int poolSize = candidatePoolSize,
  }) {
    final candidates = <List<int>>[];
    final seen = <String>{};

    for (var i = 0; i < poolSize; i++) {
      final numbers = generateRandomCombination(
        gameCode: gameCode,
        random: random,
      );

      final key = numbers.join(',');

      if (!seen.add(key)) continue;

      if (isAcceptableCombination(numbers: numbers, gameCode: gameCode)) {
        candidates.add(numbers);
      }
    }

    return candidates;
  }

  // ==========================================================================
  // STEP 7: SELECT FINAL COMBINATIONS
  // ==========================================================================

  static List<List<int>> selectFinalCombinations({
    required List<List<int>> candidates,
    required String gameCode,
    required math.Random random,
    int count = predictionSetCount,
  }) {
    final remaining = [...candidates];

    final selected = <List<int>>[];

    while (selected.length < count && remaining.isNotEmpty) {
      final available = remaining
          .where(
            (candidate) => isDiverse(
              candidate: candidate,
              selected: selected,
              gameCode: gameCode,
            ),
          )
          .toList();

      if (available.isEmpty) break;

      // Randomly select from all remaining qualifying candidates.
      final index = random.nextInt(available.length);
      final chosen = available[index];

      selected.add(chosen);
      remaining.remove(chosen);
    }

    return selected;
  }

  // ==========================================================================
  // STEP 8: MAIN PREDICTION FUNCTION
  // ==========================================================================

  static List<LuckyPickSet> predictNextSets({
    required List<LottoDraw> recentDraws,
    required String gameCode,
    math.Random? random,
  }) {
    final game = gameCode.toUpperCase();

    // Validate game code.
    maxNumberForGame(game);

    // Validate historical data.
    // History is not used to predict future number frequencies.
    validDraws(recentDraws: recentDraws, gameCode: game);

    final rng = random ?? math.Random();

    // Generate a large candidate pool.
    final candidates = generateCandidatePool(gameCode: game, random: rng);

    // Select diverse combinations.
    var selected = selectFinalCombinations(
      candidates: candidates,
      gameCode: game,
      random: rng,
    );

    // ----------------------------------------------------------
    // FALLBACK
    // ----------------------------------------------------------
    //
    // If filtering produces insufficient candidates, generate
    // additional random combinations without pattern restrictions.
    //
    // Never use a forced null assertion or return fewer sets.

    final seen = <String>{for (final numbers in selected) numbers.join(',')};

    var attempts = 0;

    while (selected.length < predictionSetCount &&
        attempts < maximumSelectionAttempts) {
      attempts++;

      final candidate = generateRandomCombination(gameCode: game, random: rng);

      final key = candidate.join(',');

      if (!seen.add(key)) continue;

      if (!isDiverse(
        candidate: candidate,
        selected: selected,
        gameCode: game,
      )) {
        continue;
      }

      selected.add(candidate);
    }

    if (selected.length != predictionSetCount) {
      throw StateError('Unable to generate enough unique combinations.');
    }

    return List.generate(
      selected.length,
      (index) => LuckyPickSet(
        label: 'Set ${String.fromCharCode(65 + index)}',
        numbers: selected[index],
      ),
    );
  }

  // ==========================================================================
  // STEP 9: ANALYZE GENERATED RESULTS
  // ==========================================================================

  static List<CombinationAnalysis> analyzePredictions({
    required List<LuckyPickSet> predictions,
    required String gameCode,
  }) {
    return predictions.map((pick) {
      return analyzeCombination(numbers: pick.numbers, gameCode: gameCode);
    }).toList();
  }
}
