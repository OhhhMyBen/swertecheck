import 'dart:math';
import '../models/lotto_models.dart';
import '../predictor/chatgpt_lotto_prediction_algorithm.dart';
import '../predictor/claude_lotto_prediction_algorithm.dart';
import '../predictor/gemini_lotto_prediction_algorithm.dart';
import '../predictor/grok_lotto_prediction_algorithm.dart';
import '../predictor/lotto_prediction_algorithm.dart';

enum PredictionAlgorithmType {
  gemini,
  claude,
  chatgpt,
  grok,
}

class PredictorEngine {
  static int maxNumberForGame(String gameCode) =>
      LottoPredictionAlgorithm.maxNumberForGame(gameCode);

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
      PredictionAlgorithmType.gemini => GeminiLottoPredictionAlgorithm.computeHotCold(
          recentDraws: history,
          gameCode: gameCode,
        ),
      PredictionAlgorithmType.claude => ClaudeLottoPredictionAlgorithm.computeHotCold(
          recentDraws: history,
          gameCode: gameCode,
        ),
      PredictionAlgorithmType.chatgpt => ChatGptLottoPredictionAlgorithm.computeHotCold(
          recentDraws: history,
          gameCode: gameCode,
        ),
      PredictionAlgorithmType.grok => GrokLottoPredictionAlgorithm.computeHotCold(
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
      PredictionAlgorithmType.gemini => GeminiLottoPredictionAlgorithm.predictNextSets(
          recentDraws: history,
          gameCode: gameCode,
          random: random,
        ),
      PredictionAlgorithmType.claude => ClaudeLottoPredictionAlgorithm.predictNextSets(
          recentDraws: history,
          gameCode: gameCode,
          random: random,
        ),
      PredictionAlgorithmType.chatgpt => ChatGptLottoPredictionAlgorithm.predictNextSets(
          recentDraws: history,
          gameCode: gameCode,
          random: random,
        ),
      PredictionAlgorithmType.grok => GrokLottoPredictionAlgorithm.predictNextSets(
          recentDraws: history,
          gameCode: gameCode,
          random: random,
        ),
    };
  }
}
