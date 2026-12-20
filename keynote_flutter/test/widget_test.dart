import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:keynote/core/acoustic_chime.dart';

void main() {
  test(
    'AcousticChime detects generated dual-tone chime and rejects silence',
    () {
      final wav = AcousticChime.buildRoomChimeWav();
      final pcmOnly = wav.sublist(44);
      expect(AcousticChime.detectRoomChime(pcmOnly), isTrue);

      final silence = Uint8List(pcmOnly.length);
      expect(AcousticChime.detectRoomChime(silence), isFalse);
    },
  );

  test(
    'AcousticChime encodes and decodes 4-digit join code even with leading silence',
    () {
      final wav = AcousticChime.buildRoomChimeWav(joinCode: '4829');
      final pcmOnly = wav.sublist(44);
      final padded = Uint8List(8000 + pcmOnly.length + 4000);
      padded.setRange(8000, 8000 + pcmOnly.length, pcmOnly);

      expect(AcousticChime.detectRoomChime(padded), isTrue);
      expect(AcousticChime.decodeRoomChime(padded), equals('4829'));
    },
  );

  test(
    'AcousticChime decodes 8888 even when stream is 48 kHz (3x browser rate)',
    () {
      final wav = AcousticChime.buildRoomChimeWav(joinCode: '8888');
      final pcm16k = ByteData.sublistView(wav, 44);
      final count16k = pcm16k.lengthInBytes ~/ 2;
      final pcm48k = ByteData(count16k * 3 * 2);
      for (var i = 0; i < count16k; i++) {
        final s = pcm16k.getInt16(i * 2, Endian.little);
        pcm48k.setInt16((i * 3) * 2, s, Endian.little);
        pcm48k.setInt16((i * 3 + 1) * 2, s, Endian.little);
        pcm48k.setInt16((i * 3 + 2) * 2, s, Endian.little);
      }

      expect(
        AcousticChime.decodeRoomChime(pcm48k.buffer.asUint8List()),
        equals('8888'),
      );
    },
  );

  test(
    'AcousticChime decodes 4332 accurately at 44.1 kHz without shifting to 5433',
    () {
      final wav = AcousticChime.buildRoomChimeWav(joinCode: '4332');
      final pcm16k = ByteData.sublistView(wav, 44);
      final count16k = pcm16k.lengthInBytes ~/ 2;
      final count44k = (count16k * 44100) ~/ 16000;
      final pcm44k = ByteData(count44k * 2);
      for (var i = 0; i < count44k; i++) {
        final srcPos = (i * 16000) / 44100;
        final idx0 = srcPos.floor().clamp(0, count16k - 1);
        final idx1 = (idx0 + 1).clamp(0, count16k - 1);
        final frac = srcPos - idx0;
        final s0 = pcm16k.getInt16(idx0 * 2, Endian.little);
        final s1 = pcm16k.getInt16(idx1 * 2, Endian.little);
        final interp = (s0 + (s1 - s0) * frac).round();
        pcm44k.setInt16(i * 2, interp, Endian.little);
      }

      expect(
        AcousticChime.decodeRoomChime(pcm44k.buffer.asUint8List()),
        equals('4332'),
      );
    },
  );
}
