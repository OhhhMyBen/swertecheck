import 'dart:math';
import '../models/lotto_models.dart';
import '../predictor/chatgpt_lotto_prediction_algorithm.dart' as chatgpt_algo;
import '../predictor/claude_lotto_prediction_algorithm.dart' as claude_algo;
import '../predictor/gemini_lotto_prediction_algorithm.dart' as gemini_algo;
import '../predictor/grok_lotto_prediction_algorithm.dart' as grok_algo;
import '../predictor/lotto_prediction_algorithm.dart' as base_algo;

enum PredictionAlgorithmType {
  gemini,
  claude,
  chatgpt,
  grok,
}

class PredictorEngine {
  static int maxNumberForGame(String gameCode) =>
      base_algo.LottoPredictionAlgorithm.maxNumberForGame(gameCode);

  static String algorithmDisplayName(PredictionAlgorithmType type) {
    return switch (type) {
      PredictionAlgorithmType.gemini => 'Gemini Lotto Prediction',
      PredictionAlgorithmType.claude => 'Claude Lotto Prediction',
      PredictionAlgorithmType.chatgpt => 'ChatGPT Lotto Prediction',
      PredictionAlgorithmType.grok => 'Grok Lotto Prediction',
    };
  }

  static HotColdInsights computeHotCold(
    List<LottoDraw> history,
    String gameCode, {
    PredictionAlgorithmType algorithm = PredictionAlgorithmType.gemini,
  }) {
    return switch (algorithm) {
      PredictionAlgorithmType.gemini =>
        gemini_algo.GeminiLottoPredictionAlgorithm.computeHotCold(
          recentDraws: history,
          gameCode: gameCode,
        ),
      PredictionAlgorithmType.claude =>
        claude_algo.ClaudeLottoPredictionAlgorithm.computeHotCold(
          recentDraws: history,
          gameCode: gameCode,
        ),
      PredictionAlgorithmType.chatgpt =>
        base_algo.LottoPredictionAlgorithm.computeHotCold(
          recentDraws: history,
          gameCode: gameCode,
        ),
      PredictionAlgorithmType.grok =>
        grok_algo.LottoPredictionAlgorithm.computeHotCold(
          recentDraws: history,
          gameCode: gameCode,
        ),
    };
  }

  static List<LuckyPickSet> generateLuckySets(
    List<LottoDraw> history,
    String gameCode, {
    PredictionAlgorithmType algorithm = PredictionAlgorithmType.gemini,
    Random? random,
  }) {
    return switch (algorithm) {
      PredictionAlgorithmType.gemini =>
        gemini_algo.GeminiLottoPredictionAlgorithm.predictNextSets(
          recentDraws: history,
          gameCode: gameCode,
          random: random,
        ),
      PredictionAlgorithmType.claude =>
        claude_algo.ClaudeLottoPredictionAlgorithm.predictNextSets(
          recentDraws: history,
          gameCode: gameCode,
          random: random,
        ),
      PredictionAlgorithmType.chatgpt =>
        chatgpt_algo.LottoPredictionAlgorithm.predictNextSets(
          recentDraws: history,
          gameCode: gameCode,
          random: random,
        ),
      PredictionAlgorithmType.grok =>
        grok_algo.LottoPredictionAlgorithm.predictNextSets(
          recentDraws: history,
          gameCode: gameCode,
          random: random,
        ),
    };
  }
}
