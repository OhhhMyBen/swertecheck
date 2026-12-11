import 'dart:math';

import '../models/lotto_models.dart';
import 'lotto_prediction_algorithm.dart';

/// ============================================================================
/// GEMINI LOTTO PREDICTION ALGORITHM
/// ============================================================================
/// Multi-strategy ensemble engine:
///   - Set A (Momentum): Frequency + exponential recency + overdue gap,
///     filtered for structural balance (odd/even, low/high, bell-curve sum).
///   - Set B (Pair Affinity): Co-occurrence graph (numbers that hit together)
///     for 6-ball games; positional digit weights for 2D/3D/4D/6D.
///   - Set C (Contrarian): Overdue/cold bias + anti-popular filter.
///
/// `recentDraws` is ordered NEWEST FIRST (`recentDraws[0]` is latest).
/// ============================================================================
class GeminiLottoPredictionAlgorithm {
  static const double baseWeight = 0.5;
  static const double frequencyWeight = 2.0;
  static const double recencyWeight = 3.0;
  static const double overdueGapWeight = 0.6;

  static const double recencyDecay = 0.92;
  static const double pairAffinityBoost = 1.8;
  static const int maxBalanceAttempts = 250;

  // ==========================================================================
  // PUBLIC API
  // ==========================================================================

  /// Hot = highest blended recency + frequency score.
  /// Cold = longest drought (most draws since last appearance).
  static HotColdInsights computeHotCold({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    final upper = gameCode.toUpperCase();
    final minNum = LottoPredictionAlgorithm.minimumNumberForGame(upper);
    final maxNum = LottoPredictionAlgorithm.maxNumberForGame(upper);
    final valid = LottoPredictionAlgorithm.validDraws(
      recentDraws: recentDraws,
      gameCode: upper,
    );

    if (valid.isEmpty) {
      return LottoPredictionAlgorithm.computeHotCold(
        recentDraws: recentDraws,
        gameCode: upper,
      );
    }

    final stats = _analyzeHistory(
      validDraws: valid,
      minNum: minNum,
      maxNum: maxNum,
    );

    final hotSorted = stats.numbers.toList()
      ..sort((a, b) {
        final scoreA = stats.freqNorm[a]! + stats.recencyNorm[a]! * 1.5;
        final scoreB = stats.freqNorm[b]! + stats.recencyNorm[b]! * 1.5;
        final cmp = scoreB.compareTo(scoreA);
        return cmp != 0 ? cmp : a.compareTo(b);
      });

    final coldSorted = stats.numbers.toList()
      ..sort((a, b) {
        final gapCmp = stats.gap[b]!.compareTo(stats.gap[a]!);
        if (gapCmp != 0) return gapCmp;
        final freqCmp = stats.freq[a]!.compareTo(stats.freq[b]!);
        return freqCmp != 0 ? freqCmp : a.compareTo(b);
      });

    return HotColdInsights(
      hotNumbers: hotSorted.take(3).toList(),
      coldNumbers: coldSorted.take(3).toList(),
    );
  }

  /// Generates 3 distinct sets using 3 complementary strategies.
  static List<LuckyPickSet> predictNextSets({
    required List<LottoDraw> recentDraws,
    required String gameCode,
    Random? random,
  }) {
    final upper = gameCode.toUpperCase();
    final minNum = LottoPredictionAlgorithm.minimumNumberForGame(upper);
    final maxNum = LottoPredictionAlgorithm.maxNumberForGame(upper);
    final isDigit = LottoPredictionAlgorithm.isDigitGame(upper);
    final rng = random ?? Random();

    final valid = LottoPredictionAlgorithm.validDraws(
      recentDraws: recentDraws,
      gameCode: upper,
    );

    final stats = _analyzeHistory(
      validDraws: valid,
      minNum: minNum,
      maxNum: maxNum,
    );
    final lastDraw = valid.isEmpty ? null : valid.first.numbers;

    final seen = <String>{};

    // Set A: Balanced Momentum
    final setA = _uniqueGenerate(
      seen: seen,
      generator: () => isDigit
          ? _generateDigitMomentum(
              stats: stats,
              gameCode: upper,
              random: rng,
              lastDraw: lastDraw,
            )
          : _generateBalancedMomentum(
              stats: stats,
              minNum: minNum,
              maxNum: maxNum,
              random: rng,
              lastDraw: lastDraw,
            ),
    );

    // Set B: Pair Affinity (6-ball) or Positional Frequency (Digit)
    final setB = _uniqueGenerate(
      seen: seen,
      generator: () => isDigit
          ? _generateDigitPositional(
              validDraws: valid,
              gameCode: upper,
              random: rng,
              lastDraw: lastDraw,
            )
          : _generatePairAffinity(
              validDraws: valid,
              stats: stats,
              minNum: minNum,
              maxNum: maxNum,
              random: rng,
            ),
    );

    // Set C: Contrarian / Cold-Mix + Anti-Popular
    final setC = _uniqueGenerate(
      seen: seen,
      generator: () => isDigit
          ? _generateDigitContrarian(
              stats: stats,
              gameCode: upper,
              random: rng,
              lastDraw: lastDraw,
            )
          : _generateContrarian(
              stats: stats,
              gameCode: upper,
              minNum: minNum,
              maxNum: maxNum,
              random: rng,
              lastDraw: lastDraw,
            ),
    );

    return [
      LuckyPickSet(label: 'Set A (Momentum)', numbers: setA),
      LuckyPickSet(label: 'Set B (Pair Affinity)', numbers: setB),
      LuckyPickSet(label: 'Set C (Contrarian)', numbers: setC),
    ];
  }

  // ==========================================================================
  // STRATEGY A: BALANCED MOMENTUM
  // ==========================================================================

  static List<int> _generateBalancedMomentum({
    required _HistoryStats stats,
    required int minNum,
    required int maxNum,
    required Random random,
    List<int>? lastDraw,
  }) {
    final weights = <int, double>{};
    for (final n in stats.numbers) {
      weights[n] =
          baseWeight +
          frequencyWeight * stats.freqNorm[n]! +
          recencyWeight * stats.recencyNorm[n]! +
          overdueGapWeight * stats.gapNorm[n]!;
    }

    List<int>? fallback;
    var bestPenalty = 1 << 30;

    for (var i = 0; i < maxBalanceAttempts; i++) {
      final candidate = _pickSixUnique(
        weights: weights,
        minNum: minNum,
        maxNum: maxNum,
        random: random,
      );

      final penalty = _structuralPenalty(
        candidate: candidate,
        minNum: minNum,
        maxNum: maxNum,
        lastDraw: lastDraw,
      );

      if (penalty == 0) return candidate;
      if (penalty < bestPenalty) {
        bestPenalty = penalty;
        fallback = candidate;
      }
    }
    return fallback!;
  }

  static List<int> _generateDigitMomentum({
    required _HistoryStats stats,
    required String gameCode,
    required Random random,
    List<int>? lastDraw,
  }) {
    final count = LottoPredictionAlgorithm.digitCountForGame(gameCode);
    final weights = <int, double>{};
    for (final n in stats.numbers) {
      weights[n] =
          baseWeight +
          frequencyWeight * stats.freqNorm[n]! +
          recencyWeight * stats.recencyNorm[n]! +
          overdueGapWeight * stats.gapNorm[n]!;
    }

    return _pickDigitsWithFilter(
      count: count,
      gameCode: gameCode,
      lastDraw: lastDraw,
      picker: (_) => _weightedPick(
        weights: weights,
        minNum: 0,
        maxNum: 9,
        excluded: const <int>{},
        random: random,
      ),
    );
  }

  // ==========================================================================
  // STRATEGY B: PAIR AFFINITY (6-BALL) & POSITIONAL (DIGIT)
  // ==========================================================================

  static List<int> _generatePairAffinity({
    required List<LottoDraw> validDraws,
    required _HistoryStats stats,
    required int minNum,
    required int maxNum,
    required Random random,
  }) {
    // Build co-occurrence matrix weighted by recency.
    final coOccurrence = <int, Map<int, double>>{
      for (final n in stats.numbers) n: <int, double>{},
    };

    for (var i = 0; i < validDraws.length; i++) {
      final decay = pow(recencyDecay, i).toDouble();
      final nums = validDraws[i].numbers;
      for (var a = 0; a < nums.length; a++) {
        for (var b = a + 1; b < nums.length; b++) {
          final x = nums[a];
          final y = nums[b];
          coOccurrence[x]![y] = (coOccurrence[x]![y] ?? 0.0) + decay;
          coOccurrence[y]![x] = (coOccurrence[y]![x] ?? 0.0) + decay;
        }
      }
    }

    // Start with a strong anchor number.
    final baseWeights = <int, double>{
      for (final n in stats.numbers)
        n: baseWeight +
            frequencyWeight * stats.freqNorm[n]! +
            recencyWeight * stats.recencyNorm[n]!,
    };

    final selected = <int>{};
    selected.add(
      _weightedPick(
        weights: baseWeights,
        minNum: minNum,
        maxNum: maxNum,
        excluded: selected,
        random: random,
      ),
    );

    // Iteratively pick numbers that co-occur with the already selected set.
    while (selected.length < 6) {
      final dynamicWeights = <int, double>{};
      for (final n in stats.numbers) {
        if (selected.contains(n)) continue;
        var affinity = 0.0;
        for (final picked in selected) {
          affinity += coOccurrence[picked]![n] ?? 0.0;
        }
        dynamicWeights[n] = baseWeights[n]! + (affinity * pairAffinityBoost);
      }

      selected.add(
        _weightedPick(
          weights: dynamicWeights,
          minNum: minNum,
          maxNum: maxNum,
          excluded: selected,
          random: random,
        ),
      );
    }

    return selected.toList()..sort();
  }

  static List<int> _generateDigitPositional({
    required List<LottoDraw> validDraws,
    required String gameCode,
    required Random random,
    List<int>? lastDraw,
  }) {
    final count = LottoPredictionAlgorithm.digitCountForGame(gameCode);
    final posWeights = List.generate(
      count,
      (_) => {for (var d = 0; d <= 9; d++) d: baseWeight},
    );

    for (var i = 0; i < validDraws.length; i++) {
      final decay = pow(recencyDecay, i).toDouble();
      final digits = validDraws[i].numbers;
      for (var pos = 0; pos < count && pos < digits.length; pos++) {
        final d = digits[pos];
        posWeights[pos][d] = posWeights[pos][d]! + (recencyWeight * decay);
      }
    }

    return _pickDigitsWithFilter(
      count: count,
      gameCode: gameCode,
      lastDraw: lastDraw,
      picker: (pos) => _weightedPick(
        weights: posWeights[pos],
        minNum: 0,
        maxNum: 9,
        excluded: const <int>{},
        random: random,
      ),
    );
  }

  // ==========================================================================
  // STRATEGY C: CONTRARIAN / COLD-MIX + ANTI-POPULAR
  // ==========================================================================

  static List<int> _generateContrarian({
    required _HistoryStats stats,
    required String gameCode,
    required int minNum,
    required int maxNum,
    required Random random,
    List<int>? lastDraw,
  }) {
    // Emphasize overdue numbers and slightly favor numbers > 31 (non-birthdays).
    final weights = <int, double>{};
    for (final n in stats.numbers) {
      final nonBirthdayBonus = n > 31 ? 0.35 : 0.0;
      final inverseFreq = 1.0 - stats.freqNorm[n]!;
      weights[n] =
          baseWeight +
          (overdueGapWeight * 3.0 * stats.gapNorm[n]!) +
          (inverseFreq * 1.2) +
          nonBirthdayBonus;
    }

    List<int>? best;
    var bestScore = 1 << 30;

    for (var i = 0; i < maxBalanceAttempts; i++) {
      final candidate = _pickSixUnique(
        weights: weights,
        minNum: minNum,
        maxNum: maxNum,
        random: random,
      );

      final popScore = LottoPredictionAlgorithm.popularityScore(
        candidate,
        gameCode,
        lastDraw: lastDraw,
      );

      if (popScore == 0) return candidate;
      if (popScore < bestScore) {
        bestScore = popScore;
        best = candidate;
      }
    }
    return best!;
  }

  static List<int> _generateDigitContrarian({
    required _HistoryStats stats,
    required String gameCode,
    required Random random,
    List<int>? lastDraw,
  }) {
    final count = LottoPredictionAlgorithm.digitCountForGame(gameCode);
    final weights = <int, double>{};
    for (final n in stats.numbers) {
      weights[n] =
          baseWeight +
          (overdueGapWeight * 3.0 * stats.gapNorm[n]!) +
          (1.0 - stats.freqNorm[n]!);
    }

    return _pickDigitsWithFilter(
      count: count,
      gameCode: gameCode,
      lastDraw: lastDraw,
      picker: (_) => _weightedPick(
        weights: weights,
        minNum: 0,
        maxNum: 9,
        excluded: const <int>{},
        random: random,
      ),
    );
  }

  // ==========================================================================
  // STRUCTURAL BALANCE & HELPERS
  // ==========================================================================

  /// Scores how far a 6-number set deviates from typical balanced distributions:
  /// - Odd/Even split: 2:4, 3:3, or 4:2
  /// - Low/High split: 2:4, 3:3, or 4:2
  /// - Sum within the middle bell-curve band (~65% of expected range)
  /// - No more than 2 numbers repeated from the immediately preceding draw
  static int _structuralPenalty({
    required List<int> candidate,
    required int minNum,
    required int maxNum,
    List<int>? lastDraw,
  }) {
    var penalty = 0;
    final mid = (minNum + maxNum) / 2.0;

    final oddCount = candidate.where((n) => n.isOdd).length;
    if (oddCount < 2 || oddCount > 4) penalty += 2;

    final lowCount = candidate.where((n) => n <= mid).length;
    if (lowCount < 2 || lowCount > 4) penalty += 2;

    final sum = candidate.fold<int>(0, (a, b) => a + b);
    final expectedMean = 6 * mid;
    final tolerance = (maxNum - minNum) * 1.15;
    if ((sum - expectedMean).abs() > tolerance) penalty += 2;

    if (lastDraw != null) {
      final overlap = candidate.where(lastDraw.contains).length;
      if (overlap >= 3) penalty += 3;
    }

    return penalty;
  }

  static List<int> _pickSixUnique({
    required Map<int, double> weights,
    required int minNum,
    required int maxNum,
    required Random random,
  }) {
    final selected = <int>{};
    while (selected.length < 6) {
      selected.add(
        _weightedPick(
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

  static List<int> _pickDigitsWithFilter({
    required int count,
    required String gameCode,
    required int Function(int position) picker,
    List<int>? lastDraw,
  }) {
    List<int>? best;
    var bestScore = 1 << 30;

    for (var i = 0; i < 60; i++) {
      final candidate = List.generate(count, picker);
      final score = LottoPredictionAlgorithm.popularityScore(
        candidate,
        gameCode,
        lastDraw: lastDraw,
      );
      if (score == 0) return candidate;
      if (score < bestScore) {
        bestScore = score;
        best = candidate;
      }
    }
    return best!;
  }

  static int _weightedPick({
    required Map<int, double> weights,
    required int minNum,
    required int maxNum,
    required Set<int> excluded,
    required Random random,
  }) {
    var total = 0.0;
    for (var n = minNum; n <= maxNum; n++) {
      if (!excluded.contains(n)) total += max(weights[n] ?? baseWeight, 0.0001);
    }

    var roll = random.nextDouble() * total;
    for (var n = minNum; n <= maxNum; n++) {
      if (excluded.contains(n)) continue;
      roll -= max(weights[n] ?? baseWeight, 0.0001);
      if (roll <= 0) return n;
    }

    for (var n = maxNum; n >= minNum; n--) {
      if (!excluded.contains(n)) return n;
    }
    throw StateError('No available numbers to pick.');
  }

  static List<int> _uniqueGenerate({
    required Set<String> seen,
    required List<int> Function() generator,
  }) {
    var candidate = <int>[];
    for (var i = 0; i < 50; i++) {
      candidate = generator();
      if (seen.add(candidate.join(','))) return candidate;
    }
    return candidate;
  }

  static _HistoryStats _analyzeHistory({
    required List<LottoDraw> validDraws,
    required int minNum,
    required int maxNum,
  }) {
    final numbers = [for (var n = minNum; n <= maxNum; n++) n];
    final freq = {for (final n in numbers) n: 0};
    final recency = {for (final n in numbers) n: 0.0};
    final gap = {for (final n in numbers) n: validDraws.length};

    for (var i = 0; i < validDraws.length; i++) {
      final decay = pow(recencyDecay, i).toDouble();
      for (final n in validDraws[i].numbers) {
        if (n < minNum || n > maxNum) continue;
        freq[n] = freq[n]! + 1;
        recency[n] = recency[n]! + decay;
        if (gap[n] == validDraws.length) gap[n] = i;
      }
    }

    return _HistoryStats(
      numbers: numbers,
      freq: freq,
      gap: gap,
      freqNorm: _normalizeIntMap(freq),
      recencyNorm: _normalizeDoubleMap(recency),
      gapNorm: _normalizeIntMap(gap),
    );
  }

  static Map<int, double> _normalizeIntMap(Map<int, int> source) {
    if (source.isEmpty) return const {};
    final maxVal = source.values.reduce(max);
    if (maxVal <= 0) return {for (final k in source.keys) k: 0.0};
    return {for (final e in source.entries) e.key: e.value / maxVal};
  }

  static Map<int, double> _normalizeDoubleMap(Map<int, double> source) {
    if (source.isEmpty) return const {};
    final maxVal = source.values.reduce(max);
    if (maxVal <= 0) return {for (final k in source.keys) k: 0.0};
    return {for (final e in source.entries) e.key: e.value / maxVal};
  }
}

class _HistoryStats {
  final List<int> numbers;
  final Map<int, int> freq;
  final Map<int, int> gap;
  final Map<int, double> freqNorm;
  final Map<int, double> recencyNorm;
  final Map<int, double> gapNorm;

  const _HistoryStats({
    required this.numbers,
    required this.freq,
    required this.gap,
    required this.freqNorm,
    required this.recencyNorm,
    required this.gapNorm,
  });
}