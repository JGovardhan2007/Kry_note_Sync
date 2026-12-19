import 'package:keynote_server/src/generated/protocol.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given PollEndpoint', (sessionBuilder, endpoints) {
    test(
      'when host creates poll and attendee votes then counts update without duplicates',
      () async {
        final room = await endpoints.room.createRoom(
          sessionBuilder,
          'Poll Room',
          'Host',
        );
        final attendee = await endpoints.room.joinRoom(
          sessionBuilder,
          room.joinCode,
          'Alex',
        );

        final created = await endpoints.poll.createPoll(
          sessionBuilder,
          room.roomId,
          room.hostToken!,
          'Ready for Q&A?',
          ['Yes', 'No'],
        );

        expect(created.isOpen, isTrue);
        expect(created.totalVotes, 0);
        expect(created.counts, [0, 0]);

        final voted = await endpoints.poll.submitVote(
          sessionBuilder,
          created.pollId,
          attendee.sessionToken,
          0,
        );
        expect(voted.totalVotes, 1);
        expect(voted.counts, [1, 0]);
        expect(voted.myVoteIndex, 0);

        // Changing vote updates existing row instead of double-counting.
        final changed = await endpoints.poll.submitVote(
          sessionBuilder,
          created.pollId,
          attendee.sessionToken,
          1,
        );
        expect(changed.totalVotes, 1);
        expect(changed.counts, [0, 1]);
        expect(changed.myVoteIndex, 1);
      },
    );

    test(
      'when poll is closed then subsequent vote throws RoomException closed',
      () async {
        final room = await endpoints.room.createRoom(
          sessionBuilder,
          'Close Poll Room',
          'Host',
        );
        final attendee = await endpoints.room.joinRoom(
          sessionBuilder,
          room.joinCode,
          'Sam',
        );
        final poll = await endpoints.poll.createPoll(
          sessionBuilder,
          room.roomId,
          room.hostToken!,
          'Enjoying Sync?',
          ['Yes', 'Definitely'],
        );

        final closed = await endpoints.poll.closePoll(
          sessionBuilder,
          poll.pollId,
          room.hostToken!,
        );
        expect(closed.isOpen, isFalse);

        await expectLater(
          endpoints.poll.submitVote(
            sessionBuilder,
            poll.pollId,
            attendee.sessionToken,
            0,
          ),
          throwsA(
            isA<RoomException>().having((e) => e.code, 'code', 'closed'),
          ),
        );
      },
    );

    test(
      'when non-host creates poll then throws RoomException unauthorized',
      () async {
        final room = await endpoints.room.createRoom(
          sessionBuilder,
          'Auth Poll Room',
          'Host',
        );

        await expectLater(
          endpoints.poll.createPoll(
            sessionBuilder,
            room.roomId,
            'fake-host-token',
            'Question?',
            ['A', 'B'],
          ),
          throwsA(
            isA<RoomException>().having((e) => e.code, 'code', 'unauthorized'),
          ),
        );
      },
    );
  });
}
