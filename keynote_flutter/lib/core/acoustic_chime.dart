import 'dart:math';
import 'dart:typed_data';

import '../widgets/mic_panel.dart';

/// Pure-Dart dual-tone acoustic chime synthesizer and Goertzel detector
/// with multi-sample-rate support (16 kHz, 44.1 kHz, 48 kHz) and optional
/// 4-digit room code encoding/decoding.
class AcousticChime {
  static const int sampleRate = 16000;
  static const List<int> _candidateRates = [16000, 48000, 44100];
  static const double freqA = 1850.0;
  static const double freqB = 2250.0;
  static const double noiseFreq = 1500.0;

  static const int _preambleMs = 350;
  static const int _digitMs = 180;
  static const int _gapMs = 40;

  static double _digitFreq(int digit) => 1650.0 + digit * 130.0;

  /// Generates a dual-tone chime WAV for the host speaker.
  /// When [joinCode] (4 digits) is provided, appends 4 distinct digit tones
  /// after the sync preamble so nearby phones can decode the room code.
  static Uint8List buildRoomChimeWav({String? joinCode}) {
    final cleanCode =
        joinCode != null && RegExp(r'^\d{4}$').hasMatch(joinCode.trim())
        ? joinCode.trim()
        : null;

    final preambleSamples = (sampleRate * _preambleMs) ~/ 1000;
    final digitSamples = (sampleRate * _digitMs) ~/ 1000;
    final gapSamples = (sampleRate * _gapMs) ~/ 1000;
    final totalSamples = cleanCode == null
        ? preambleSamples * 2
        : preambleSamples + 5 * (gapSamples + digitSamples);

    final pcm = ByteData(totalSamples * 2);
    var offset = 0;

    // 1. Dual-tone preamble (used by detectRoomChime).
    final pCount = cleanCode == null ? preambleSamples * 2 : preambleSamples;
    for (var i = 0; i < pCount; i++) {
      final t = i / sampleRate;
      final env = i < 320
          ? i / 320.0
          : (i > pCount - 400 ? (pCount - i) / 400.0 : 1.0);
      final sample =
          0.45 * env * (sin(2 * pi * freqA * t) + sin(2 * pi * freqB * t));
      pcm.setInt16(
        offset * 2,
        (sample * 32767).clamp(-32768, 32767).round(),
        Endian.little,
      );
      offset++;
    }

    // 2. Optional 4-digit encoded tones + 5th checksum digit.
    if (cleanCode != null) {
      final rawDigits = [
        for (var i = 0; i < 4; i++) int.parse(cleanCode[i]),
      ];
      final checksum = rawDigits.reduce((a, b) => a + b) % 10;
      final allDigits = [...rawDigits, checksum];
      for (final digitVal in allDigits) {
        for (var g = 0; g < gapSamples; g++) {
          pcm.setInt16(offset * 2, 0, Endian.little);
          offset++;
        }
        final freq = _digitFreq(digitVal);
        for (var i = 0; i < digitSamples; i++) {
          final t = i / sampleRate;
          final env = i < 200
              ? i / 200.0
              : (i > digitSamples - 200 ? (digitSamples - i) / 200.0 : 1.0);
          final sample = 0.7 * env * sin(2 * pi * freq * t);
          pcm.setInt16(
            offset * 2,
            (sample * 32767).clamp(-32768, 32767).round(),
            Endian.little,
          );
          offset++;
        }
      }
    }

    return buildWavFromPcm16(
      pcm.buffer.asUint8List(),
      sampleRate: sampleRate,
      channels: 1,
    );
  }

  /// Returns `true` if any sliding window contains the dual-tone chime above
  /// the nearby noise floor (auto-detecting 16 kHz / 44.1 kHz / 48 kHz).
  static bool detectRoomChime(Uint8List pcm16Bytes) {
    return _findBestPreamble(pcm16Bytes) != null;
  }

  /// Attempts to detect the preamble and decode the 4-digit join code from
  /// [pcm16Bytes], compensating for browser/hardware sample rate (16/44.1/48 kHz).
  static String? decodeRoomChime(Uint8List pcm16Bytes) {
    final match = _findBestPreamble(pcm16Bytes);
    if (match == null) return null;

    final rate = match.rate;
    final evenLen = pcm16Bytes.length - (pcm16Bytes.length % 2);
    final totalSamples = evenLen ~/ 2;
    final data = ByteData.sublistView(pcm16Bytes, 0, evenLen);

    final preambleSamples = (rate * _preambleMs) ~/ 1000;
    final digitSamples = (rate * _digitMs) ~/ 1000;
    final gapSamples = (rate * _gapMs) ~/ 1000;

    // Refine true preamble start within +-15ms using a 30ms sliding window.
    final fineWin = (rate * 30) ~/ 1000;
    final fineStep = (rate * 10) ~/ 1000;
    final searchStart = max(0, match.startSample - (rate * 150) ~/ 1000);
    final searchLimit = min(
      totalSamples - fineWin,
      match.startSample + (rate * 300) ~/ 1000,
    );
    var truePreambleStart = match.startSample;
    for (var s = searchStart; s <= searchLimit; s += fineStep) {
      final eA = _goertzelMagnitudeRange(data, s, fineWin, freqA, rate: rate);
      final eB = _goertzelMagnitudeRange(data, s, fineWin, freqB, rate: rate);
      final eN = _goertzelMagnitudeRange(
        data,
        s,
        fineWin,
        noiseFreq,
        rate: rate,
      );
      if (min(eA, eB) > 2e3 && min(eA, eB) > eN * 1.8) {
        truePreambleStart = s;
        break;
      }
    }

    final preambleEnd = truePreambleStart + preambleSamples;
    final trim = (rate * 10) ~/ 1000;
    final evalLen = digitSamples - trim * 2;
    if (evalLen < 100) return null;

    final digits = <int>[];
    for (var d = 0; d < 5; d++) {
      final winStart =
          preambleEnd + d * (gapSamples + digitSamples) + gapSamples + trim;
      if (winStart + evalLen > totalSamples) return null;

      var bestDigit = -1;
      var bestEnergy = 0.0;
      var secondBest = 0.0;
      for (var candidate = 0; candidate <= 9; candidate++) {
        final e = _goertzelMagnitudeRange(
          data,
          winStart,
          evalLen,
          _digitFreq(candidate),
          rate: rate,
        );
        if (e > bestEnergy) {
          secondBest = bestEnergy;
          bestEnergy = e;
          bestDigit = candidate;
        } else if (e > secondBest) {
          secondBest = e;
        }
      }
      if (bestDigit < 0 || bestEnergy < 1e4 || bestEnergy < secondBest * 1.4) {
        return null;
      }
      digits.add(bestDigit);
    }
    final expectedChecksum =
        (digits[0] + digits[1] + digits[2] + digits[3]) % 10;
    if (digits[4] != expectedChecksum) {
      return null;
    }
    return digits.take(4).join();
  }

  static ({int startSample, int rate, double score})? _findBestPreamble(
    Uint8List pcm16Bytes,
  ) {
    final evenLen = pcm16Bytes.length - (pcm16Bytes.length % 2);
    final totalSamples = evenLen ~/ 2;
    if (totalSamples < 400) return null;

    final data = ByteData.sublistView(pcm16Bytes, 0, evenLen);
    ({int startSample, int rate, double score})? best;

    for (final rate in _candidateRates) {
      final windowSize = min(totalSamples, (rate * 250) ~/ 1000);
      if (windowSize < 400) continue;
      final step = max(400, windowSize ~/ 2);
      final normFactor = windowSize.toDouble() * windowSize.toDouble();

      for (var start = 0; start + windowSize <= totalSamples; start += step) {
        final eA = _goertzelMagnitudeRange(
          data,
          start,
          windowSize,
          freqA,
          rate: rate,
        );
        final eB = _goertzelMagnitudeRange(
          data,
          start,
          windowSize,
          freqB,
          rate: rate,
        );
        final eNoise = _goertzelMagnitudeRange(
          data,
          start,
          windowSize,
          noiseFreq,
          rate: rate,
        );
        final minSignal = min(eA, eB);
        if (minSignal > 2e4 && minSignal > eNoise * 2.5) {
          final normSignal = minSignal / normFactor;
          final snr = minSignal / max(1.0, eNoise);
          // Favor true sample rate where both 1850 Hz and 2250 Hz peak cleanly.
          final score = normSignal * min(snr, 50.0);
          if (best == null || score > best.score) {
            best = (startSample: start, rate: rate, score: score);
          }
        }
      }
    }
    return best;
  }

  static double _goertzelMagnitudeRange(
    ByteData data,
    int startSample,
    int sampleCount,
    double targetFreq, {
    int rate = sampleRate,
  }) {
    final k = (0.5 + (sampleCount * targetFreq) / rate).floor();
    final omega = (2 * pi * k) / sampleCount;
    final coeff = 2 * cos(omega);
    var q0 = 0.0;
    var q1 = 0.0;
    var q2 = 0.0;

    for (var i = 0; i < sampleCount; i++) {
      final sample = data
          .getInt16((startSample + i) * 2, Endian.little)
          .toDouble();
      q0 = coeff * q1 - q2 + sample;
      q2 = q1;
      q1 = q0;
    }

    return q1 * q1 + q2 * q2 - q1 * q2 * coeff;
  }
}
