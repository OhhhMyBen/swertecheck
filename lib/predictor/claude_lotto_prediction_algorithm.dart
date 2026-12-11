import 'dart:math';
import '../models/lotto_models.dart';
import 'lotto_prediction_algorithm.dart';

/// ============================================================================
/// CLAUDE LOTTO PREDICTION ALGORITHM
/// ============================================================================
/// Paste or customize Claude's prediction logic in this file.
/// `recentDraws` is ordered NEWEST FIRST (`recentDraws[0]` is latest).
/// ============================================================================
class ClaudeLottoPredictionAlgorithm {
  static const double baseWeight = 0.8;
  static const double frequencyWeight = 1.6;
  static const double recencyWeight = 2.4;
  static const double overdueGapWeight = 1.2;

  static HotColdInsights computeHotCold({
    required List<LottoDraw> recentDraws,
    required String gameCode,
  }) {
    return LottoPredictionAlgorithm.computeHotCold(
      recentDraws: recentDraws,
      gameCode: gameCode,
    );
  }

  static List<LuckyPickSet> predictNextSets({
    required List<LottoDraw> recentDraws,
    required String gameCode,
    Random? random,
  }) {
    return LottoPredictionAlgorithm.predictNextSets(
      recentDraws: recentDraws,
      gameCode: gameCode,
      random: random,
    );
  }
}
