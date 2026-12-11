import 'dart:math';
import '../models/lotto_models.dart';
import 'lotto_prediction_algorithm.dart';

/// ============================================================================
/// GROK LOTTO PREDICTION ALGORITHM
/// ============================================================================
/// Paste or customize Grok's prediction logic in this file.
/// `recentDraws` is ordered NEWEST FIRST (`recentDraws[0]` is latest).
/// ============================================================================
class GrokLottoPredictionAlgorithm {
  static const double baseWeight = 1.0;
  static const double frequencyWeight = 1.2;
  static const double recencyWeight = 3.2;
  static const double overdueGapWeight = 1.5;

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
