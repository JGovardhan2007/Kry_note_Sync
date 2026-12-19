import 'dart:convert';

import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

/// Endpoint for creating live polls, submitting votes, and broadcasting tallies.
class PollEndpoint extends Endpoint {
  static String _roomChannel(int roomId) => 'room_$roomId';

  /// Builds a [PollSummary] for the latest poll in [roomId], or `null` if none.
  static Future<PollSummary?> getLatestPollSummary(
    Session session,
    int roomId, {
    int? participantId,
  }) async {
    final poll = await Poll.db.findFirstRow(
      session,
      where: (t) => t.roomId.equals(roomId),
      orderBy: (t) => t.id.desc(),
    );
    if (poll == null) return null;
    return buildSummary(session, poll, participantId: participantId);
  }

  /// Computes vote counts for [poll] and optionally the vote for [participantId].
  static Future<PollSummary> buildSummary(
    Session session,
    Poll poll, {
    int? participantId,
  }) async {
    final options = (jsonDecode(poll.optionsJson) as List<dynamic>)
        .map((e) => e.toString())
        .toList();
    final counts = List<int>.filled(options.length, 0);

    final votes = await PollVote.db.find(
      session,
      where: (t) => t.pollId.equals(poll.id!),
    );

    int? myVoteIndex;
    for (final vote in votes) {
      if (vote.optionIndex >= 0 && vote.optionIndex < counts.length) {
        counts[vote.optionIndex]++;
      }
      if (participantId != null && vote.participantId == participantId) {
        myVoteIndex = vote.optionIndex;
      }
    }

    return PollSummary(
      pollId: poll.id!,
      roomId: poll.roomId,
      question: poll.question,
      options: options,
      counts: counts,
      totalVotes: votes.length,
      isOpen: poll.isOpen,
      myVoteIndex: myVoteIndex,
    );
  }

  /// Creates a new open poll in [roomId] (host-only), closes any prior open
  /// polls, switches the room to the `poll` scene if present, and broadcasts
  /// `pollUpdated`.
  Future<PollSummary> createPoll(
    Session session,
    int roomId,
    String hostToken,
    String question,
    List<String> options,
  ) async {
    final room = await _requireHost(session, roomId, hostToken);
    final cleanQuestion = question.trim();
    final cleanOptions = options
        .map((o) => o.trim())
        .where((o) => o.isNotEmpty)
        .toList();

    if (cleanQuestion.isEmpty) {
      throw RoomException(
        message: 'Poll question cannot be empty.',
        code: 'invalid_input',
      );
    }
    if (cleanOptions.length < 2 || cleanOptions.length > 6) {
      throw RoomException(
        message: 'Provide between 2 and 6 poll options.',
        code: 'invalid_input',
      );
    }

    late Poll createdPoll;
    Scene? pollScene;
    late String nextRoomState;

    await session.db.transaction((tx) async {
      final openPolls = await Poll.db.find(
        session,
        where: (t) => t.roomId.equals(roomId) & t.isOpen.equals(true),
        transaction: tx,
      );
      for (final existing in openPolls) {
        await Poll.db.updateRow(
          session,
          existing.copyWith(isOpen: false),
          transaction: tx,
        );
      }

      createdPoll = await Poll.db.insertRow(
        session,
        Poll(
          roomId: roomId,
          question: cleanQuestion,
          optionsJson: jsonEncode(cleanOptions),
          isOpen: true,
        ),
        transaction: tx,
      );

      pollScene = await Scene.db.findFirstRow(
        session,
        where: (t) => t.roomId.equals(roomId) & t.type.equals('poll'),
        orderBy: (t) => t.sortOrder.asc(),
        transaction: tx,
      );

      nextRoomState = room.state == 'waiting' ? 'live' : room.state;
      if (pollScene != null) {
        await Room.db.updateRow(
          session,
          room.copyWith(state: nextRoomState, activeSceneId: pollScene!.id),
          transaction: tx,
        );
      }
    });

    final summary = await buildSummary(session, createdPoll);
    await session.messages.postMessage(
      _roomChannel(roomId),
      RoomEvent(
        type: 'pollUpdated',
        roomState: nextRoomState,
        activeScene: pollScene,
        activePoll: summary,
      ),
    );

    return summary;
  }

  /// Submits or updates a single vote for [pollId] by an authorized
  /// [sessionToken] and broadcasts updated counts.
  Future<PollSummary> submitVote(
    Session session,
    int pollId,
    String sessionToken,
    int optionIndex,
  ) async {
    final poll = await Poll.db.findById(session, pollId);
    if (poll == null) {
      throw RoomException(message: 'Poll not found.', code: 'not_found');
    }
    if (!poll.isOpen) {
      throw RoomException(
        message: 'This poll is already closed.',
        code: 'closed',
      );
    }

    final options = jsonDecode(poll.optionsJson) as List<dynamic>;
    if (optionIndex < 0 || optionIndex >= options.length) {
      throw RoomException(
        message: 'Invalid poll option.',
        code: 'invalid_input',
      );
    }

    final participant = await Participant.db.findFirstRow(
      session,
      where: (t) =>
          t.roomId.equals(poll.roomId) & t.sessionToken.equals(sessionToken),
    );
    if (participant == null) {
      throw RoomException(
        message: 'Invalid or expired room session.',
        code: 'unauthorized',
      );
    }

    final room = await Room.db.findById(session, poll.roomId);
    if (room == null || room.state == 'ended') {
      throw RoomException(
        message: 'This room session has ended.',
        code: 'ended',
      );
    }

    final existingVote = await PollVote.db.findFirstRow(
      session,
      where: (t) =>
          t.pollId.equals(pollId) & t.participantId.equals(participant.id!),
    );
    if (existingVote != null) {
      await PollVote.db.updateRow(
        session,
        existingVote.copyWith(optionIndex: optionIndex),
      );
    } else {
      await PollVote.db.insertRow(
        session,
        PollVote(
          pollId: pollId,
          participantId: participant.id!,
          optionIndex: optionIndex,
        ),
      );
    }

    final broadcastSummary = await buildSummary(session, poll);
    await session.messages.postMessage(
      _roomChannel(poll.roomId),
      RoomEvent(
        type: 'pollUpdated',
        roomState: room.state,
        activePoll: broadcastSummary,
      ),
    );

    return broadcastSummary.copyWith(myVoteIndex: optionIndex);
  }

  /// Closes [pollId] (host-only) and broadcasts final tally.
  Future<PollSummary> closePoll(
    Session session,
    int pollId,
    String hostToken,
  ) async {
    final poll = await Poll.db.findById(session, pollId);
    if (poll == null) {
      throw RoomException(message: 'Poll not found.', code: 'not_found');
    }

    final room = await _requireHost(session, poll.roomId, hostToken);
    final updated = await Poll.db.updateRow(
      session,
      poll.copyWith(isOpen: false),
    );

    final summary = await buildSummary(session, updated);
    await session.messages.postMessage(
      _roomChannel(poll.roomId),
      RoomEvent(
        type: 'pollUpdated',
        roomState: room.state,
        activePoll: summary,
      ),
    );

    return summary;
  }

  /// Returns the latest [PollSummary] for [roomId] for an authorized attendee/host.
  Future<PollSummary?> getActivePoll(
    Session session,
    int roomId,
    String sessionToken,
  ) async {
    final participant = await Participant.db.findFirstRow(
      session,
      where: (t) =>
          t.roomId.equals(roomId) & t.sessionToken.equals(sessionToken),
    );
    if (participant == null) {
      throw RoomException(
        message: 'Invalid or expired room session.',
        code: 'unauthorized',
      );
    }
    return getLatestPollSummary(
      session,
      roomId,
      participantId: participant.id,
    );
  }

  Future<Room> _requireHost(
    Session session,
    int roomId,
    String hostToken,
  ) async {
    final room = await Room.db.findById(session, roomId);
    if (room == null) {
      throw RoomException(message: 'Room not found.', code: 'not_found');
    }
    if (room.hostToken != hostToken) {
      throw RoomException(
        message: 'Host authorization required.',
        code: 'unauthorized',
      );
    }
    if (room.state == 'ended') {
      throw RoomException(
        message: 'This room session has already ended.',
        code: 'ended',
      );
    }
    return room;
  }
}
