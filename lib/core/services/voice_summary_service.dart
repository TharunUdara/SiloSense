import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Text-to-speech service using `flutter_tts` to announce live silo status in English.
class VoiceSummaryService {
  VoiceSummaryService({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  bool _initialized = false;

  Future<void> _ensureInitialized({
    VoidCallback? onComplete,
  }) async {
    if (_initialized) return;
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.48);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      if (onComplete != null) {
        _tts.setCompletionHandler(onComplete);
        _tts.setCancelHandler(onComplete);
        _tts.setErrorHandler((_) => onComplete());
      }
      _initialized = true;
    } catch (error) {
      debugPrint('VoiceSummaryService initialization warning: $error');
    }
  }

  /// Speaks the provided telemetry report aloud, or stops if requested.
  Future<void> speakSummary(
    String message, {
    VoidCallback? onComplete,
  }) async {
    try {
      await _ensureInitialized(onComplete: onComplete);
      await _tts.stop();
      await _tts.speak(message);
    } catch (error) {
      debugPrint('VoiceSummaryService speak warning: $error');
      onComplete?.call();
    }
  }

  /// Immediately stops ongoing speech synthesis.
  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (error) {
      debugPrint('VoiceSummaryService stop warning: $error');
    }
  }
}
