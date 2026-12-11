import 'dart:math';
import '../models/lotto_models.dart';
import 'lotto_prediction_algorithm.dart';

/// ============================================================================
/// CHATGPT LOTTO PREDICTION ALGORITHM
/// ============================================================================
/// Paste or customize ChatGPT's prediction logic in this file.
/// `recentDraws` is ordered NEWEST FIRST (`recentDraws[0]` is latest).
/// ============================================================================
class ChatGptLottoPredictionAlgorithm {
  static const double baseWeight = 0.6;
  static const double frequencyWeight = 2.5;
  static const double recencyWeight = 1.8;
  static const double overdueGapWeight = 0.9;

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
