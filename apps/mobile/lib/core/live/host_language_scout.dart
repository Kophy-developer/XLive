import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/api_config.dart';
import 'live_languages.dart';

class HostLanguageScout {
  HostLanguageScout({
    required this.getCurrentLang,
    required this.onLanguageDetected,
  });

  final String Function() getCurrentLang;
  final void Function(String detectedLang) onLanguageDetected;

  static const int _sampleRate = 16000;
  static const int _bytesPerSample = 2;
  static const int _probeWindowBytes = _sampleRate * _bytesPerSample * 4;
  static const int _initialSpeechBytes = _sampleRate * _bytesPerSample * 5;
  static const Duration _recheckInterval = Duration(seconds: 60);
  static const int _maxProbesPerStream = 30;
  static const double _speechRmsThreshold = 450.0;
  static const int _minTranscriptLength = 4;

  final BytesBuilder _window = BytesBuilder(copy: false);
  final http.Client _http = http.Client();

  bool _disposed = false;
  bool _capturing = false;
  bool _probing = false;
  int _probeCount = 0;
  int _speechBytes = 0;
  DateTime? _lastProbeAt;
  String? _pendingLang;

  void feedPcm(Uint8List pcm) {
    if (_disposed || _probing || _probeCount >= _maxProbesPerStream || pcm.length < 2) {
      return;
    }

    if (_capturing) {
      _window.add(pcm);
      if (_window.length >= _probeWindowBytes) {
        final sample = _window.takeBytes();
        _capturing = false;
        unawaited(_probe(sample, isInitial: _probeCount == 0));
      }
      return;
    }

    final voiced = _rms(pcm) >= _speechRmsThreshold;

    if (_probeCount == 0) {
      if (voiced) _speechBytes += pcm.length;
      if (_speechBytes >= _initialSpeechBytes) {
        _startCapture(pcm);
      }
      return;
    }

    if (!voiced) return;
    final now = DateTime.now();
    if (_lastProbeAt != null && now.difference(_lastProbeAt!) < _recheckInterval) return;
    _startCapture(pcm);
  }

  void _startCapture(Uint8List firstPcm) {
    _capturing = true;
    _lastProbeAt = DateTime.now();
    _window.add(firstPcm);
  }

  Future<void> _probe(Uint8List pcm, {required bool isInitial}) async {
    if (_disposed) return;
    final base = const ApiConfig().webAppBaseUrl.trim();
    if (base.isEmpty) return;

    _probing = true;
    _probeCount++;

    try {
      final wav = _buildWav(pcm);
      final req = http.MultipartRequest('POST', Uri.parse('$base/api/live/transcribe'))
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            wav,
            filename: 'scout_${DateTime.now().millisecondsSinceEpoch}.wav',
            contentType: MediaType('audio', 'wav'),
          ),
        );
      final streamed = await _http.send(req).timeout(const Duration(seconds: 15));
      if (_disposed || streamed.statusCode < 200 || streamed.statusCode >= 300) return;

      final decoded = jsonDecode(await streamed.stream.bytesToString());
      if (_disposed || decoded is! Map) return;

      final text = (decoded['text'] ?? '').toString().trim();
      final detected = normalizeLiveLang(decoded['language']?.toString());
      if (text.length < _minTranscriptLength || detected.isEmpty) {
        _pendingLang = null;
        return;
      }

      final current = normalizeLiveLang(getCurrentLang());
      if (detected == current) {
        _pendingLang = null;
        return;
      }

      if (isInitial || _pendingLang == detected) {
        _pendingLang = null;
        onLanguageDetected(detected);
      } else {
        _pendingLang = detected;
      }
    } catch (_) {
    } finally {
      _probing = false;
    }
  }

  double _rms(Uint8List pcm) {
    final sampleCount = pcm.length ~/ _bytesPerSample;
    if (sampleCount == 0) return 0;
    final bd = ByteData.sublistView(pcm, 0, sampleCount * _bytesPerSample);
    double sumSquares = 0;
    final step = math.max(1, sampleCount ~/ 128);
    int counted = 0;
    for (int i = 0; i < sampleCount; i += step) {
      final sample = bd.getInt16(i * _bytesPerSample, Endian.little).toDouble();
      sumSquares += sample * sample;
      counted++;
    }
    return math.sqrt(sumSquares / counted);
  }

  Uint8List _buildWav(Uint8List pcm) {
    const channels = 1;
    const bitsPerSample = 16;
    const byteRate = _sampleRate * channels * (bitsPerSample ~/ 8);
    const blockAlign = channels * (bitsPerSample ~/ 8);
    final dataSize = pcm.length;
    final header = ByteData(44)
      ..setUint32(0, 0x52494646, Endian.big)
      ..setUint32(4, 36 + dataSize, Endian.little)
      ..setUint32(8, 0x57415645, Endian.big)
      ..setUint32(12, 0x666d7420, Endian.big)
      ..setUint32(16, 16, Endian.little)
      ..setUint16(20, 1, Endian.little)
      ..setUint16(22, channels, Endian.little)
      ..setUint32(24, _sampleRate, Endian.little)
      ..setUint32(28, byteRate, Endian.little)
      ..setUint16(32, blockAlign, Endian.little)
      ..setUint16(34, bitsPerSample, Endian.little)
      ..setUint32(36, 0x64617461, Endian.big)
      ..setUint32(40, dataSize, Endian.little);

    final out = Uint8List(44 + dataSize)
      ..setRange(0, 44, header.buffer.asUint8List())
      ..setRange(44, 44 + dataSize, pcm);
    return out;
  }

  void dispose() {
    _disposed = true;
    _window.clear();
    _http.close();
  }
}
