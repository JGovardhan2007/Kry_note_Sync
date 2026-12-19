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
}
