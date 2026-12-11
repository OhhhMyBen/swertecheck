import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  FlutterTts? _tts;
  bool _initialized = false;
  VoidCallback? _onFinished;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final tts = FlutterTts();
      _tts = tts;
      await tts.setSpeechRate(0.45);
      await tts.setPitch(1.0);
      await tts.setVolume(1.0);
      tts.setCompletionHandler(() => _onFinished?.call());
      tts.setCancelHandler(() => _onFinished?.call());
      tts.setErrorHandler((_) => _onFinished?.call());
    } catch (e) {
      debugPrint('TTS init skipped: $e');
      _tts = null;
    }
  }

  Future<bool> speak(
    String text, {
    required bool isTagalog,
    VoidCallback? onFinished,
  }) async {
    _onFinished = onFinished;
    await _ensureInit();
    try {
      final tts = _tts;
      if (tts == null) {
        onFinished?.call();
        return false;
      }
      await tts.stop();

      final candidates = isTagalog
          ? const ['fil-PH', 'tl-PH', 'en-US']
          : const ['en-PH', 'en-US', 'en-GB'];

      for (final lang in candidates) {
        final avail = await tts.isLanguageAvailable(lang);
        if (avail == true || avail == 1) {
          await tts.setLanguage(lang);
          break;
        }
      }

      await tts.setSpeechRate(0.45);
      await tts.setVolume(1.0);
      final res = await tts.speak(text);
      return res == 1;
    } catch (e) {
      debugPrint('TTS speak error: $e');
      onFinished?.call();
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts?.stop();
    } catch (_) {}
    _onFinished?.call();
  }
}
