import 'dart:math';

import '../models/lotto_models.dart';
import 'lotto_prediction_algorithm.dart';

/// ============================================================================
/// CLAUDE LOTTO PREDICTION ALGORITHM
/// ============================================================================
/// `recentDraws` is ordered NEWEST FIRST (`recentDraws[0]` is latest).
///
/// Honest design:
/// - No model can raise the odds of a fair, independent draw. "Overdue",
///   "hot" and "due" numbers are the gambler's fallacy, so they are NOT used.
/// - Historical weighting is applied only if a chi-square test shows the
///   draw is statistically biased (see LottoPredictionAlgorithm.testForBias).
///
/// What this version does that genuinely helps:
/// 1. Avoids combinations many players pick (birthdays, runs, patterns,
///    last draw), so a winning set is less likely to share the jackpot.
/// 2. Spreads the three sets apart (no shared numbers when possible), which
///    slightly raises the chance that at least one set lands a 3+ match
///    on any given draw. Expected hits per set do not change.
/// 3. Provides scoreModel(), a walk-forward scoreboard to compare any
///    model's predictor fairly against your own draw history.
/// ============================================================================

/// Signature shared by every model's predictNextSets, so they can be scored
/// with the same harness. Static methods can be passed as tear-offs, e.g.
/// `ClaudeLottoPredictionAlgorithm.predictNextSets`.
typedef SetPredictor = List<LuckyPickSet> Function({
  required List<LottoDraw> recentDraws,
  required String gameCode,
  Random? random,
});

class ModelScore {
  final String modelName;
  final int drawsTested;
  final int setsTested;

  /// Average matching numbers (lotto) or same-position digits (digit games).
  final double averageHitsPerSet;

  /// What pure random picks would average.
  final double expectedHitsIfRandom;

  /// Share of draws where at least one set hit the "prize" threshold:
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
  static const int setCount = 3;
  static const int maxAttemptsPerSet = 600;

  // ==========================================================================
  // INSIGHTS (display only)
  // ==========================================================================

  static HotColdInsights computeHotCold({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    return LottoPredictionAlgorithm.computeHotCold(
      recentDraws: recentDraws,
      gameCode: gameCode,
    );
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
    LottoPredictionAlgorithm.maxNumberForGame(upper); // validates game code

    final rng = random ?? Random.secure();
    final isDigit = LottoPredictionAlgorithm.isDigitGame(upper);

    final valid = LottoPredictionAlgorithm.validDraws(
      recentDraws: recentDraws,
      gameCode: upper,
    );

    // Uniform weights unless the draw is shown to be biased.
    final weights = LottoPredictionAlgorithm.computeNumberWeights(
      recentDraws: valid,
      gameCode: upper,
    );

    final lastDraw = valid.isEmpty ? null : valid.first.numbers;
    final chosen = <List<int>>[];

    for (var s = 0; s < setCount; s++) {
      List<int>? best;
      var bestOverlap = 1 << 30;

      for (var attempt = 0; attempt < maxAttemptsPerSet; attempt++) {
        // Already filtered against popular combinations.
        final candidate = LottoPredictionAlgorithm.generateOneSet(
          gameCode: upper,
          weights: weights,
          random: rng,
          lastDraw: lastDraw,
        );

        final overlap = _overlapWithChosen(candidate, chosen, isDigit);

        if (overlap < bestOverlap &&
            !chosen.any((c) => _sameSet(c, candidate))) {
          bestOverlap = overlap;
          best = candidate;
          if (overlap == 0) break;
        }
      }

      chosen.add(
        best ??
            LottoPredictionAlgorithm.generateOneSet(
              gameCode: upper,
              weights: weights,
              random: rng,
              lastDraw: lastDraw,
            ),
      );
    }

    return [
      for (var i = 0; i < chosen.length; i++)
        LuckyPickSet(
          label: 'Set ${String.fromCharCode(65 + i)}',
          numbers: chosen[i],
        ),
    ];
  }

  /// Lotto: how many numbers already appear in earlier sets.
  /// Digit games: how many positions repeat a digit an earlier set has there.
  static int _overlapWithChosen(
    List<int> candidate,
    List<List<int>> chosen,
    bool isDigit,
  ) {
    if (chosen.isEmpty) return 0;

    if (isDigit) {
      var overlap = 0;
      for (var p = 0; p < candidate.length; p++) {
        if (chosen.any((c) => c[p] == candidate[p])) overlap++;
      }
      return overlap;
    }

    final used = chosen.expand((c) => c).toSet();
    return candidate.where(used.contains).length;
  }

  static bool _sameSet(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  // ==========================================================================
  // FAIR SCOREBOARD - compare any model against your history
  // ==========================================================================

  /// Walk-forward test: for each of the newest [testDraws] draws, the
  /// predictor sees ONLY the draws before it, then its sets are scored.
  ///
  /// Example:
  /// ```dart
  /// final claude = ClaudeLottoPredictionAlgorithm.scoreModel(
  ///   modelName: 'Claude',
  ///   predictor: ClaudeLottoPredictionAlgorithm.predictNextSets,
  ///   recentDraws: draws,
  ///   gameCode: '6/58',
  /// );
  /// final other = ClaudeLottoPredictionAlgorithm.scoreModel(
  ///   modelName: 'Other AI',
  ///   predictor: OtherLottoPredictionAlgorithm.predictNextSets,
  ///   recentDraws: draws,
  ///   gameCode: '6/58',
  /// );
  /// ```
  ///
  /// Use the same [seed] for every model. Heavy on long histories, so run
  /// it inside Flutter's compute().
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
    final isDigit = LottoPredictionAlgorithm.isDigitGame(upper);
    final valid = LottoPredictionAlgorithm.validDraws(
      recentDraws: recentDraws,
      gameCode: upper,
    );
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

    final maxNum = LottoPredictionAlgorithm.maxNumberForGame(upper);
    final minNum = LottoPredictionAlgorithm.minimumNumberForGame(upper);
    final expected = isDigit
        ? LottoPredictionAlgorithm.digitCountForGame(upper) * 0.1
        : 36.0 / (maxNum - minNum + 1);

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
