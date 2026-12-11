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
    required this.getLastSttResultAt,
    required this.onLanguageDetected,
  });

  final String Function() getCurrentLang;
  final DateTime? Function() getLastSttResultAt;
  final void Function(String detectedLang) onLanguageDetected;

  static const int _sampleRate = 16000;
  static const int _channels = 1;
  static const int _bitsPerSample = 16;
  static const int _targetPcmBytes = _sampleRate * (_bitsPerSample ~/ 8) * 4;
  static const int _maxProbesPerSession = 5;
  static const Duration _cooldown = Duration(seconds: 60);
  static const Duration _sttSilentThreshold = Duration(seconds: 10);
  static const double _speechRmsThreshold = 450.0;

  final BytesBuilder _pcmBuffer = BytesBuilder(copy: false);
  final http.Client _http = http.Client();

  bool _disposed = false;
  bool _probing = false;
  int _probeCount = 0;
  DateTime? _lastProbeAt;
  DateTime? _voicedSince;
  int _voicedFrames = 0;

  void feedPcm(Uint8List pcm) {
    if (_disposed || _probing || _probeCount >= _maxProbesPerSession || pcm.length < 4) {
      return;
    }

    final rms = _computeRms(pcm);
    final now = DateTime.now();
    if (rms < _speechRmsThreshold) {
      if (_voicedSince != null && now.difference(_voicedSince!) > const Duration(seconds: 3) && _pcmBuffer.length == 0) {
        _voicedSince = null;
        _voicedFrames = 0;
      }
      return;
    }

    _voicedSince ??= now;
    _voicedFrames++;

    final isInitialProbe = _probeCount == 0;
    if (!isInitialProbe) {
      if (_lastProbeAt != null && now.difference(_lastProbeAt!) < _cooldown) {
        return;
      }
      final lastStt = getLastSttResultAt();
      if (lastStt != null && now.difference(lastStt) < _sttSilentThreshold) {
        return;
      }
      if (now.difference(_voicedSince!) < const Duration(seconds: 6)) {
        return;
      }
    } else if (_voicedFrames < 10) {
      return;
    }

    _pcmBuffer.add(pcm);
    if (_pcmBuffer.length >= _targetPcmBytes) {
      final sample = _pcmBuffer.takeBytes();
      _voicedSince = null;
      _voicedFrames = 0;
      unawaited(_probe(sample));
    }
  }

  Future<void> _probe(Uint8List pcm) async {
    if (_disposed || _probing) return;
    final base = const ApiConfig().webAppBaseUrl.trim();
    if (base.isEmpty) return;

    _probing = true;
    _probeCount++;
    _lastProbeAt = DateTime.now();

    try {
      final wav = _buildWav(pcm);
      final uri = Uri.parse('$base/api/live/transcribe');
      final req = http.MultipartRequest('POST', uri)
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            wav,
            filename: 'scout_${DateTime.now().millisecondsSinceEpoch}.wav',
            contentType: MediaType('audio', 'wav'),
          ),
        );
      final streamed = await _http.send(req).timeout(const Duration(seconds: 15));
      if (_disposed || streamed.statusCode < 200 || streamed.statusCode >= 300) {
        return;
      }
      final bodyStr = await streamed.stream.bytesToString();
      final decoded = jsonDecode(bodyStr);
      if (decoded is! Map) return;
      final text = (decoded['text'] ?? '').toString().trim();
      final detected = normalizeLiveLang(decoded['language']?.toString());
      if (text.length < 4 || detected.isEmpty) return;

      final current = normalizeLiveLang(getCurrentLang());
      if (detected != current && !_disposed) {
        onLanguageDetected(detected);
      }
    } catch (_) {
    } finally {
      _probing = false;
    }
  }

  double _computeRms(Uint8List pcm) {
    final sampleCount = pcm.length ~/ 2;
    if (sampleCount == 0) return 0;
    final bd = ByteData.sublistView(pcm);
    double sumSquares = 0;
    final step = math.max(1, sampleCount ~/ 128);
    int counted = 0;
    for (int i = 0; i < sampleCount; i += step) {
      final sample = bd.getInt16(i * 2, Endian.little).toDouble();
      sumSquares += sample * sample;
      counted++;
    }
    if (counted == 0) return 0;
    return math.sqrt(sumSquares / counted);
  }

  Uint8List _buildWav(Uint8List pcm) {
    final byteRate = _sampleRate * _channels * (_bitsPerSample ~/ 8);
    final blockAlign = _channels * (_bitsPerSample ~/ 8);
    final dataSize = pcm.length;
    final header = ByteData(44);
    header.setUint32(0, 0x52494646, Endian.big);
    header.setUint32(4, 36 + dataSize, Endian.little);
    header.setUint32(8, 0x57415645, Endian.big);
    header.setUint32(12, 0x666d7420, Endian.big);
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, _channels, Endian.little);
    header.setUint32(24, _sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, _bitsPerSample, Endian.little);
    header.setUint32(36, 0x64617461, Endian.big);
    header.setUint32(40, dataSize, Endian.little);

    final out = Uint8List(44 + dataSize);
    out.setRange(0, 44, header.buffer.asUint8List());
    out.setRange(44, 44 + dataSize, pcm);
    return out;
  }

  void dispose() {
    _disposed = true;
    _pcmBuffer.clear();
    _http.close();
  }
}
