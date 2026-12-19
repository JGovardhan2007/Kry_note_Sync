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
}
