import 'dart:typed_data';

import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../services/voice_ai_service.dart';

/// Endpoint for the moderated 1-to-1 "Throw the Mic" voice queue.
class MicEndpoint extends Endpoint {
  static const int _maxBurstBytes = 2 * 1024 * 1024; // 2 MB cap per burst

  static String _roomChannel(int roomId) => 'room_$roomId';
  static String _audioChannel(int roomId) => 'room_audio_$roomId';

  /// Returns active (`pending` or `approved`) mic requests for [roomId].
  static Future<List<MicRequest>> getQueueForRoom(
    Session session,
    int roomId,
  ) async {
    return await MicRequest.db.find(
      session,
      where: (t) =>
          t.roomId.equals(roomId) &
          (t.status.equals('pending') | t.status.equals('approved')),
      orderBy: (t) => t.createdAt.asc(),
    );
  }

  /// Requests the floor for an attendee in [roomId].
  Future<MicRequest> requestMic(
    Session session,
    int roomId,
    String sessionToken,
    String? topic,
  ) async {
    final participant = await _requireParticipant(
      session,
      roomId,
      sessionToken,
    );
    final room = await _requireActiveRoom(session, roomId);

    final existing = await MicRequest.db.findFirstRow(
      session,
      where: (t) =>
          t.roomId.equals(roomId) &
          t.participantId.equals(participant.id!) &
          (t.status.equals('pending') | t.status.equals('approved')),
    );
    if (existing != null) {
      return existing;
    }

    final cleanTopic = topic?.trim();
    final created = await MicRequest.db.insertRow(
      session,
      MicRequest(
        roomId: roomId,
        participantId: participant.id!,
        nickname: participant.nickname,
        topic: (cleanTopic == null || cleanTopic.isEmpty) ? null : cleanTopic,
        status: 'pending',
      ),
    );

    await _broadcastQueue(session, room);
    return created;
  }

  /// Cancels the caller's active mic request in [roomId].
  Future<void> cancelMicRequest(
    Session session,
    int roomId,
    String sessionToken,
  ) async {
    final participant = await _requireParticipant(
      session,
      roomId,
      sessionToken,
    );
    final room = await _requireActiveRoom(session, roomId);

    final active = await MicRequest.db.find(
      session,
      where: (t) =>
          t.roomId.equals(roomId) &
          t.participantId.equals(participant.id!) &
          (t.status.equals('pending') | t.status.equals('approved')),
    );
    for (final req in active) {
      await MicRequest.db.updateRow(
        session,
        req.copyWith(status: 'dismissed'),
      );
    }

    await _broadcastQueue(session, room);
  }

  /// Approves [micRequestId] as the sole active speaker in [roomId] (host-only).
  /// Any previously approved speaker is automatically marked `done`.
  Future<void> approveSpeaker(
    Session session,
    int roomId,
    String hostToken,
    int micRequestId,
  ) async {
    final room = await _requireHost(session, roomId, hostToken);

    await session.db.transaction((tx) async {
      final currentApproved = await MicRequest.db.find(
        session,
        where: (t) => t.roomId.equals(roomId) & t.status.equals('approved'),
        transaction: tx,
      );
      for (final prev in currentApproved) {
        await MicRequest.db.updateRow(
          session,
          prev.copyWith(status: 'done'),
          transaction: tx,
        );
      }

      final target = await MicRequest.db.findById(
        session,
        micRequestId,
        transaction: tx,
      );
      if (target == null || target.roomId != roomId) {
        throw RoomException(
          message: 'Mic request not found.',
          code: 'not_found',
        );
      }
      await MicRequest.db.updateRow(
        session,
        target.copyWith(status: 'approved'),
        transaction: tx,
      );
    });

    await _broadcastQueue(session, room);
  }

  /// Ends [micRequestId]'s turn on the mic (host-only).
  Future<void> endSpeaker(
    Session session,
    int roomId,
    String hostToken,
    int micRequestId,
  ) async {
    final room = await _requireHost(session, roomId, hostToken);
    final target = await MicRequest.db.findById(session, micRequestId);
    if (target == null || target.roomId != roomId) {
      throw RoomException(message: 'Mic request not found.', code: 'not_found');
    }

    await MicRequest.db.updateRow(session, target.copyWith(status: 'done'));
    await _broadcastQueue(session, room);
  }

  /// Sends a push-to-talk audio burst from the currently `approved` attendee
  /// to the host's laptop audio stream.
  Future<void> sendVoiceBurst(
    Session session,
    int roomId,
    String sessionToken,
    ByteData audioBytes,
    String mimeType,
  ) async {
    final participant = await _requireParticipant(
      session,
      roomId,
      sessionToken,
    );
    final room = await _requireActiveRoom(session, roomId);

    if (audioBytes.lengthInBytes == 0 ||
        audioBytes.lengthInBytes > _maxBurstBytes) {
      throw RoomException(
        message: 'Audio clip must be between 1 byte and 2 MB.',
        code: 'invalid_input',
      );
    }

    final approved = await MicRequest.db.findFirstRow(
      session,
      where: (t) =>
          t.roomId.equals(roomId) &
          t.participantId.equals(participant.id!) &
          t.status.equals('approved'),
    );
    if (approved == null) {
      throw RoomException(
        message: 'You do not have the mic right now.',
        code: 'unauthorized',
      );
    }

    await session.messages.postMessage(
      _audioChannel(roomId),
      VoiceChunk(
        roomId: roomId,
        micRequestId: approved.id!,
        senderNickname: participant.nickname,
        audioBytes: audioBytes,
        mimeType: mimeType,
      ),
    );

    final transcript = await VoiceAiService.transcribeIfConfigured(
      session,
      audioBytes,
      mimeType,
    );
    if (transcript != null) {
      await session.messages.postMessage(
        _roomChannel(roomId),
        RoomEvent(
          type: 'captionPushed',
          roomState: room.state,
          captionSpeaker: participant.nickname,
          captionText: transcript,
        ),
      );
    }
  }

  /// Streams incoming [VoiceChunk] audio bursts to the host laptop (host-only).
  Stream<VoiceChunk> watchHostAudio(
    Session session,
    int roomId,
    String hostToken,
  ) async* {
    await _requireHost(session, roomId, hostToken);
    final audioStream = session.messages.createStream<VoiceChunk>(
      _audioChannel(roomId),
    );
    await for (final chunk in audioStream) {
      yield chunk;
    }
  }

  Future<void> _broadcastQueue(Session session, Room room) async {
    final queue = await getQueueForRoom(session, room.id!);
    await session.messages.postMessage(
      _roomChannel(room.id!),
      RoomEvent(
        type: 'micQueueUpdated',
        roomState: room.state,
        micQueue: queue,
      ),
    );
  }

  Future<Room> _requireActiveRoom(Session session, int roomId) async {
    final room = await Room.db.findById(session, roomId);
    if (room == null) {
      throw RoomException(message: 'Room not found.', code: 'not_found');
    }
    if (room.state == 'ended') {
      throw RoomException(
        message: 'This room session has already ended.',
        code: 'ended',
      );
    }
    return room;
  }

  Future<Room> _requireHost(
    Session session,
    int roomId,
    String hostToken,
  ) async {
    final room = await _requireActiveRoom(session, roomId);
    if (room.hostToken != hostToken) {
      throw RoomException(
        message: 'Host authorization required.',
        code: 'unauthorized',
      );
    }
    return room;
  }

  Future<Participant> _requireParticipant(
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
    return participant;
  }
}
