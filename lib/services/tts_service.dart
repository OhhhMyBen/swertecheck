import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  FlutterTts? _tts;
  bool _initialized = false;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    _initialized = true;
    try {
      _tts = FlutterTts();
      await _tts?.setSpeechRate(0.42);
      await _tts?.setPitch(1.0);
      await _tts?.setVolume(1.0);
    } catch (e) {
      debugPrint('TTS init skipped: $e');
      _tts = null;
    }
  }

  Future<void> speak(String text, {required bool isTagalog}) async {
    await _ensureInit();
    try {
      if (_tts == null) return;
      await _tts!.stop();
      await _tts!.setLanguage(isTagalog ? 'fil-PH' : 'en-PH');
      await _tts!.setSpeechRate(0.42);
      await _tts!.speak(text);
    } catch (e) {
      debugPrint('TTS speak error: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _tts?.stop();
    } catch (_) {}
  }
}
