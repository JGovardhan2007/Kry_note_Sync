import 'dart:math';
import 'dart:typed_data';

import '../widgets/mic_panel.dart';

/// Pure-Dart dual-tone acoustic chime synthesizer and Goertzel detector
/// for quiet-room proximity feedback (with 4-digit code / QR as fallback).
class AcousticChime {
  static const int sampleRate = 16000;
  static const double freqA = 1850.0;
  static const double freqB = 2250.0;
  static const double noiseFreq = 1500.0;

  /// Generates a 0.7s dual-tone chime WAV for the host laptop speaker.
  static Uint8List buildRoomChimeWav() {
    const durationMs = 700;
    const totalSamples = (sampleRate * durationMs) ~/ 1000;
    final pcm = ByteData(totalSamples * 2);

    for (var i = 0; i < totalSamples; i++) {
      final t = i / sampleRate;
      final env = i < 400
          ? i / 400.0
          : (i > totalSamples - 800 ? (totalSamples - i) / 800.0 : 1.0);
      final sample =
          0.45 * env * (sin(2 * pi * freqA * t) + sin(2 * pi * freqB * t));
      final int16 = (sample * 32767).clamp(-32768, 32767).round();
      pcm.setInt16(i * 2, int16, Endian.little);
    }

    return buildWavFromPcm16(
      pcm.buffer.asUint8List(),
      sampleRate: sampleRate,
      channels: 1,
    );
  }

  /// Returns `true` if the dual-tone chime energy exceeds the nearby noise floor.
  static bool detectRoomChime(Uint8List pcm16Bytes) {
    final sampleCount = pcm16Bytes.length ~/ 2;
    if (sampleCount < 400) return false;

    final data = ByteData.sublistView(pcm16Bytes);
    final eA = _goertzelMagnitude(data, sampleCount, freqA);
    final eB = _goertzelMagnitude(data, sampleCount, freqB);
    final eNoise = _goertzelMagnitude(data, sampleCount, noiseFreq);

    final minSignal = min(eA, eB);
    return minSignal > 1e6 && minSignal > eNoise * 2.5;
  }

  static double _goertzelMagnitude(
    ByteData data,
    int sampleCount,
    double targetFreq,
  ) {
    final k = (0.5 + (sampleCount * targetFreq) / sampleRate).floor();
    final omega = (2 * pi * k) / sampleCount;
    final coeff = 2 * cos(omega);
    var q0 = 0.0;
    var q1 = 0.0;
    var q2 = 0.0;

    for (var i = 0; i < sampleCount; i++) {
      final sample = data.getInt16(i * 2, Endian.little).toDouble();
      q0 = coeff * q1 - q2 + sample;
      q2 = q1;
      q1 = q0;
    }

    return q1 * q1 + q2 * q2 - q1 * q2 * coeff;
  }
}
