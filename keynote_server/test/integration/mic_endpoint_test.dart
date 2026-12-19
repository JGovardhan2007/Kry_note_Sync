import 'dart:typed_data';

import 'package:keynote_server/src/generated/protocol.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given MicEndpoint',
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, endpoints) {
      test(
        'when host approves one speaker then only that speaker can stream voice bursts',
        () async {
          final room = await endpoints.room.createRoom(
            sessionBuilder,
            'Q&A Room',
            'Host',
          );
          final a1 = await endpoints.room.joinRoom(
            sessionBuilder,
            room.joinCode,
            'SpeakerOne',
          );
          final a2 = await endpoints.room.joinRoom(
            sessionBuilder,
            room.joinCode,
            'SpeakerTwo',
          );

          final req1 = await endpoints.mic.requestMic(
            sessionBuilder,
            room.roomId,
            a1.sessionToken,
            'Cloud deployment',
          );
          final req2 = await endpoints.mic.requestMic(
            sessionBuilder,
            room.roomId,
            a2.sessionToken,
            'Pricing',
          );

          final chunks = <VoiceChunk>[];
          final audioSub = endpoints.mic
              .watchHostAudio(sessionBuilder, room.roomId, room.hostToken!)
              .listen(chunks.add);

          await Future<void>.delayed(const Duration(milliseconds: 100));

          await endpoints.mic.approveSpeaker(
            sessionBuilder,
            room.roomId,
            room.hostToken!,
            req1.id!,
          );

          final dummyAudio = ByteData.sublistView(
            Uint8List.fromList([1, 2, 3, 4]),
          );
          await endpoints.mic.sendVoiceBurst(
            sessionBuilder,
            room.roomId,
            a1.sessionToken,
            dummyAudio,
            'audio/wav',
          );

          // Unapproved speaker is blocked by server-side floor lock.
          await expectLater(
            endpoints.mic.sendVoiceBurst(
              sessionBuilder,
              room.roomId,
              a2.sessionToken,
              dummyAudio,
              'audio/wav',
            ),
            throwsA(
              isA<RoomException>().having(
                (e) => e.code,
                'code',
                'unauthorized',
              ),
            ),
          );

          await Future<void>.delayed(const Duration(milliseconds: 100));
          expect(chunks, hasLength(1));
          expect(chunks.first.senderNickname, 'SpeakerOne');

          // Approving speaker 2 revokes speaker 1 automatically.
          await endpoints.mic.approveSpeaker(
            sessionBuilder,
            room.roomId,
            room.hostToken!,
            req2.id!,
          );

          await expectLater(
            endpoints.mic.sendVoiceBurst(
              sessionBuilder,
              room.roomId,
              a1.sessionToken,
              dummyAudio,
              'audio/wav',
            ),
            throwsA(
              isA<RoomException>().having(
                (e) => e.code,
                'code',
                'unauthorized',
              ),
            ),
          );

          await audioSub.cancel();
        },
      );
    },
  );
}
