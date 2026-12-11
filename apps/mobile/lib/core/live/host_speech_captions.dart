import 'dart:async';

import 'package:speech_to_text/speech_to_text.dart';

import '../../features/streams/models/stream_transcript_models.dart';
import 'live_languages.dart';

class HostSpeechCaptions {
  HostSpeechCaptions({required this.onChunk});

  final void Function(StreamTranscriptLine line) onChunk;

  final SpeechToText _speech = SpeechToText();
  bool _wanted = false;
  bool _starting = false;
  bool _initialized = false;
  bool _switching = false;
  String _activeLocale = 'en_US';
  String _activeSource = 'en';

  Future<void> start({String? lang}) async {
    _wanted = true;
    final normalized = normalizeLiveLang(lang);
    _activeSource = normalized.isEmpty ? 'en' : normalized;
    _activeLocale = speechLocaleForLang(_activeSource);
    if (_starting) return;
    _starting = true;
    try {
      if (!_initialized) {
        final ready = await _speech.initialize(
          onStatus: (status) {
            if (!_wanted || _switching) return;
            if (status == 'done' || status == 'notListening') {
              unawaited(_listen());
            }
          },
          onError: (_) {
            if (!_wanted || _switching) return;
            unawaited(Future<void>.delayed(const Duration(milliseconds: 600), () {
              if (_wanted) unawaited(_listen());
            }));
          },
        );
        if (!ready || !_wanted) return;
        _initialized = true;
      }
      await _listen();
    } finally {
      _starting = false;
    }
  }

  Future<void> switchLanguage(String? lang) async {
    final normalized = normalizeLiveLang(lang);
    final nextSource = normalized.isEmpty ? 'en' : normalized;
    if (nextSource == _activeSource && _speech.isListening) return;
    _activeSource = nextSource;
    _activeLocale = speechLocaleForLang(_activeSource);
    if (!_wanted) return;
    if (_switching) return;
    _switching = true;
    try {
      try {
        await _speech.stop();
      } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 150));
      if (!_wanted) return;
      if (!_initialized) {
        await start(lang: _activeSource);
        return;
      }
      await _listen();
    } finally {
      _switching = false;
    }
  }

  Future<void> _listen() async {
    if (!_wanted || _speech.isListening) return;
    final locale = _activeLocale;
    final source = _activeSource;
    try {
      await _speech.listen(
        onResult: (result) {
          final text = result.recognizedWords.trim();
          if (text.isEmpty) return;
          onChunk(
            StreamTranscriptLine(
              segmentId: 'speech_${DateTime.now().millisecondsSinceEpoch}',
              text: text,
              mode: 'original',
              lang: source.isEmpty ? locale : source,
              isFinal: result.finalResult,
              timestamp: DateTime.now().millisecondsSinceEpoch,
            ),
          );
        },
        listenOptions: SpeechListenOptions(
          partialResults: true,
          listenMode: ListenMode.dictation,
          localeId: locale,
        ),
      );
    } catch (_) {}
  }

  Future<void> stop() async {
    _wanted = false;
    try {
      await _speech.stop();
    } catch (_) {}
  }
}
