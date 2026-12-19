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
}
