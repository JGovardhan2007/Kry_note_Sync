import 'package:keynote_server/src/generated/protocol.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given RoomEndpoint', rollbackDatabase: RollbackDatabase.disabled, (
    sessionBuilder,
    endpoints,
  ) {
    test(
      'when creating a room then returns 4-digit code and hostToken',
      () async {
        final created = await endpoints.room.createRoom(
          sessionBuilder,
          'Yugmora Keynote',
          'Govardhan',
        );

        expect(created.title, 'Yugmora Keynote');
        expect(created.state, 'waiting');
        expect(created.role, 'host');
        expect(created.hostToken, isNotNull);
        expect(created.sessionToken, isNotEmpty);
        expect(created.participantCount, 1);
        expect(RegExp(r'^\d{4}$').hasMatch(created.joinCode), isTrue);
      },
    );

    test(
      'when attendee joins valid room then increments count without exposing hostToken',
      () async {
        final created = await endpoints.room.createRoom(
          sessionBuilder,
          'Town Hall',
          'Host',
        );

        final preview = await endpoints.room.getRoomPreview(
          sessionBuilder,
          created.joinCode,
        );
        expect(preview.title, 'Town Hall');
        expect(preview.hostName, 'Host');
        expect(preview.participantCount, 1);

        final joined = await endpoints.room.joinRoom(
          sessionBuilder,
          created.joinCode,
          'Alex',
        );

        expect(joined.roomId, created.roomId);
        expect(joined.role, 'attendee');
        expect(joined.hostToken, isNull);
        expect(joined.participantCount, 2);
        expect(joined.nickname, 'Alex');
      },
    );

    test(
      'when joining unknown code then throws RoomException not_found',
      () async {
        await expectLater(
          endpoints.room.joinRoom(sessionBuilder, '9999', 'Alex'),
          throwsA(
            isA<RoomException>().having((e) => e.code, 'code', 'not_found'),
          ),
        );
      },
    );

    test(
      'when calling getRoomState with invalid token then throws RoomException unauthorized',
      () async {
        final created = await endpoints.room.createRoom(
          sessionBuilder,
          'Workshop',
          'Host',
        );

        await expectLater(
          endpoints.room.getRoomState(
            sessionBuilder,
            created.roomId,
            'invalid-token',
          ),
          throwsA(
            isA<RoomException>().having((e) => e.code, 'code', 'unauthorized'),
          ),
        );
      },
    );

    test(
      'when host switches scene then watchRoom streams snapshot and sceneChanged',
      () async {
        final created = await endpoints.room.createRoom(
          sessionBuilder,
          'Sync Live',
          'Host',
        );
        final attendee = await endpoints.room.joinRoom(
          sessionBuilder,
          created.joinCode,
          'LateJoiner',
        );

        final scenes = await endpoints.room.getScenes(
          sessionBuilder,
          created.roomId,
          attendee.sessionToken,
        );
        expect(scenes.length, 1);

        final secondScene = await endpoints.room.upsertScene(
          sessionBuilder,
          created.roomId,
          created.hostToken!,
          Scene(
            roomId: created.roomId,
            type: 'schedule',
            title: 'Schedule',
            body: '2:00 PM — Keynote',
            sortOrder: 1,
          ),
        );

        final stream = endpoints.room.watchRoom(
          sessionBuilder,
          created.roomId,
          attendee.sessionToken,
        );

        final events = <RoomEvent>[];
        final sub = stream.listen(events.add);

        for (var i = 0; i < 40 && events.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        expect(events, isNotEmpty);
        expect(events.first.type, 'snapshot');
        expect(events.first.roomState, 'waiting');

        await endpoints.room.switchScene(
          sessionBuilder,
          created.roomId,
          created.hostToken!,
          secondScene.id!,
        );

        for (
          var i = 0;
          i < 40 && !events.any((e) => e.type == 'sceneChanged');
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        expect(
          events.any(
            (e) =>
                e.type == 'sceneChanged' &&
                e.roomState == 'live' &&
                e.activeScene?.id == secondScene.id,
          ),
          isTrue,
        );

        await sub.cancel();
      },
    );

    test(
      'when non-host calls switchScene then throws RoomException unauthorized',
      () async {
        final created = await endpoints.room.createRoom(
          sessionBuilder,
          'Auth Test',
          'Host',
        );
        final scenes = await endpoints.room.getScenes(
          sessionBuilder,
          created.roomId,
          created.sessionToken,
        );

        await expectLater(
          endpoints.room.switchScene(
            sessionBuilder,
            created.roomId,
            'wrong-host-token',
            scenes.first.id!,
          ),
          throwsA(
            isA<RoomException>().having((e) => e.code, 'code', 'unauthorized'),
          ),
        );
      },
    );

    test(
      'when host ends room then state becomes ended, summary is returned, and new joins fail',
      () async {
        final created = await endpoints.room.createRoom(
          sessionBuilder,
          'Closing Keynote',
          'Host',
        );
        final attendee = await endpoints.room.joinRoom(
          sessionBuilder,
          created.joinCode,
          'Taylor',
        );
        final poll = await endpoints.poll.createPoll(
          sessionBuilder,
          created.roomId,
          created.hostToken!,
          'Rate the talk',
          ['Great', 'Awesome'],
        );
        await endpoints.poll.submitVote(
          sessionBuilder,
          poll.pollId,
          attendee.sessionToken,
          1,
        );

        final summary = await endpoints.room.endRoom(
          sessionBuilder,
          created.roomId,
          created.hostToken!,
        );

        expect(summary.roomTitle, 'Closing Keynote');
        expect(summary.totalParticipants, 2);
        expect(summary.polls, hasLength(1));
        expect(summary.polls.first.totalVotes, 1);
        expect(summary.polls.first.isOpen, isFalse);

        await expectLater(
          endpoints.room.joinRoom(
            sessionBuilder,
            created.joinCode,
            'TooLate',
          ),
          throwsA(
            isA<RoomException>().having((e) => e.code, 'code', 'ended'),
          ),
        );
      },
    );

    test(
      'when host rotates check-in token then attendee can verify presence and invalid code fails',
      () async {
        final created = await endpoints.room.createRoom(
          sessionBuilder,
          'Presence Room',
          'Host',
        );
        final attendee = await endpoints.room.joinRoom(
          sessionBuilder,
          created.joinCode,
          'Jordan',
        );

        await endpoints.room.setPreferredLanguage(
          sessionBuilder,
          created.roomId,
          attendee.sessionToken,
          'te',
        );

        final rotated = await endpoints.room.rotateCheckInToken(
          sessionBuilder,
          created.roomId,
          created.hostToken!,
        );
        expect(rotated.checkInToken, isNotNull);
        expect(rotated.checkInToken!.length, 4);

        final ok = await endpoints.room.submitCheckIn(
          sessionBuilder,
          created.roomId,
          attendee.sessionToken,
          rotated.checkInToken!,
        );
        expect(ok, isTrue);

        await expectLater(
          endpoints.room.submitCheckIn(
            sessionBuilder,
            created.roomId,
            attendee.sessionToken,
            'ZZZZ',
          ),
          throwsA(
            isA<RoomException>().having((e) => e.code, 'code', 'invalid_input'),
          ),
        );
      },
    );
  });
}
