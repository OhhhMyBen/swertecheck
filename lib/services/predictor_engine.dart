import 'dart:math';
import '../models/lotto_models.dart';
import '../predictor/lotto_prediction_algorithm.dart';

class PredictorEngine {
  static int maxNumberForGame(String gameCode) =>
      LottoPredictionAlgorithm.maxNumberForGame(gameCode);

  static HotColdInsights computeHotCold(List<LottoDraw> history, String gameCode) =>
      LottoPredictionAlgorithm.computeHotCold(
        recentDraws: history,
        gameCode: gameCode,
      );

  static List<LuckyPickSet> generateLuckySets(
    List<LottoDraw> history,
    String gameCode, {
    Random? random,
  }) =>
      LottoPredictionAlgorithm.predictNextSets(
        recentDraws: history,
        gameCode: gameCode,
        random: random,
      );
}
