import 'dart:math';

import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../services/scene_ai_service.dart';
import '../services/voice_ai_service.dart';
import 'mic_endpoint.dart';
import 'poll_endpoint.dart';

/// Endpoint for creating, joining, and live-syncing Sync rooms and scenes.
class RoomEndpoint extends Endpoint {
  static final Random _secureRandom = Random.secure();

  static String _roomChannel(int roomId) => 'room_$roomId';

  /// Creates a new Sync room in the `waiting` state, seeds default scenes,
  /// and returns a [RoomJoinResult] containing both `sessionToken` and
  /// `hostToken`. Optionally links to a Main Event room via [parentRoomCode].
  Future<RoomJoinResult> createRoom(
    Session session,
    String title,
    String hostNickname, {
    String? parentRoomCode,
  }) async {
    final cleanTitle = title.trim();
    final cleanNickname = hostNickname.trim();
    final cleanParentCode = parentRoomCode?.trim();
    if (cleanTitle.isEmpty) {
      throw RoomException(
        message: 'Room title cannot be empty.',
        code: 'invalid_input',
      );
    }
    if (cleanNickname.isEmpty) {
      throw RoomException(
        message: 'Host nickname cannot be empty.',
        code: 'invalid_input',
      );
    }

    String? validatedParentCode;
    String? parentTitle;
    if (cleanParentCode != null && cleanParentCode.isNotEmpty) {
      if (!RegExp(r'^\d{4}$').hasMatch(cleanParentCode)) {
        throw RoomException(
          message: 'Main Room code must be 4 digits.',
          code: 'invalid_input',
        );
      }
      final parentRoom = await Room.db.findFirstRow(
        session,
        where: (t) =>
            t.joinCode.equals(cleanParentCode) & t.state.notEquals('ended'),
        orderBy: (t) => t.id.desc(),
      );
      if (parentRoom == null) {
        throw RoomException(
          message: 'No active Main Room found for code $cleanParentCode.',
          code: 'not_found',
        );
      }
      validatedParentCode = parentRoom.joinCode;
      parentTitle = parentRoom.title;
    }

    final joinCode = await _generateUniqueJoinCode(session);
    final hostToken = _generateToken();
    final sessionToken = _generateToken();

    late Room createdRoom;
    late Participant hostParticipant;
    await session.db.transaction((tx) async {
      createdRoom = await Room.db.insertRow(
        session,
        Room(
          joinCode: joinCode,
          title: cleanTitle,
          state: 'waiting',
          hostToken: hostToken,
          parentRoomCode: validatedParentCode,
        ),
        transaction: tx,
      );

      hostParticipant = await Participant.db.insertRow(
        session,
        Participant(
          roomId: createdRoom.id!,
          nickname: cleanNickname,
          sessionToken: sessionToken,
          role: 'host',
        ),
        transaction: tx,
      );

      final insertedScene = await Scene.db.insertRow(
        session,
        Scene(
          roomId: createdRoom.id!,
          type: 'welcome',
          title: cleanTitle,
          body: 'Status: Starting shortly',
          sortOrder: 0,
        ),
        transaction: tx,
      );

      createdRoom = await Room.db.updateRow(
        session,
        createdRoom.copyWith(activeSceneId: insertedScene.id),
        transaction: tx,
      );
    });

    return RoomJoinResult(
      roomId: createdRoom.id!,
      participantId: hostParticipant.id,
      joinCode: createdRoom.joinCode,
      title: createdRoom.title,
      state: createdRoom.state,
      sessionToken: sessionToken,
      hostToken: hostToken,
      role: 'host',
      nickname: cleanNickname,
      participantCount: 1,
      parentRoomCode: createdRoom.parentRoomCode,
      parentRoomTitle: parentTitle,
    );
  }

  Future<String?> _resolveParentTitle(
    Session session,
    String? parentRoomCode,
  ) async {
    if (parentRoomCode == null || parentRoomCode.isEmpty) return null;
    final parent = await Room.db.findFirstRow(
      session,
      where: (t) => t.joinCode.equals(parentRoomCode),
      orderBy: (t) => t.id.desc(),
    );
    return parent?.title;
  }

  /// Lists active Sub-Rooms linked to [mainJoinCode].
  Future<List<RoomPreview>> listSubRooms(
    Session session,
    String mainJoinCode,
  ) async {
    final cleanCode = mainJoinCode.trim();
    if (cleanCode.isEmpty) return const [];
    final rooms = await Room.db.find(
      session,
      where: (t) =>
          t.parentRoomCode.equals(cleanCode) & t.state.notEquals('ended'),
      orderBy: (t) => t.id.desc(),
    );
    final previews = <RoomPreview>[];
    for (final room in rooms) {
      final host = await Participant.db.findFirstRow(
        session,
        where: (t) => t.roomId.equals(room.id!) & t.role.equals('host'),
      );
      final count = await Participant.db.count(
        session,
        where: (t) => t.roomId.equals(room.id!),
      );
      previews.add(
        RoomPreview(
          roomId: room.id!,
          joinCode: room.joinCode,
          title: room.title,
          state: room.state,
          hostName: host?.nickname ?? 'Host',
          participantCount: count,
          parentRoomCode: room.parentRoomCode,
        ),
      );
    }
    return previews;
  }

  /// Returns a public invitation preview for a non-ended room by [joinCode]
  /// without adding a participant yet (used for Accept / Decline invitation).
  Future<RoomPreview> getRoomPreview(
    Session session,
    String joinCode,
  ) async {
    final cleanCode = joinCode.trim();
    if (!RegExp(r'^\d{4}$').hasMatch(cleanCode)) {
      throw RoomException(
        message: 'Enter a valid 4-digit room code.',
        code: 'invalid_input',
      );
    }

    final room = await Room.db.findFirstRow(
      session,
      where: (t) => t.joinCode.equals(cleanCode) & t.state.notEquals('ended'),
      orderBy: (t) => t.id.desc(),
    );
    if (room == null) {
      final endedRoom = await Room.db.findFirstRow(
        session,
        where: (t) => t.joinCode.equals(cleanCode) & t.state.equals('ended'),
        orderBy: (t) => t.id.desc(),
      );
      if (endedRoom != null) {
        throw RoomException(
          message: 'This room session has already ended.',
          code: 'ended',
        );
      }
      throw RoomException(
        message: 'No active room found for code $cleanCode.',
        code: 'not_found',
      );
    }

    final host = await Participant.db.findFirstRow(
      session,
      where: (t) => t.roomId.equals(room.id!) & t.role.equals('host'),
    );
    final count = await Participant.db.count(
      session,
      where: (t) => t.roomId.equals(room.id!),
    );

    final parentTitle = await _resolveParentTitle(session, room.parentRoomCode);

    return RoomPreview(
      roomId: room.id!,
      joinCode: room.joinCode,
      title: room.title,
      state: room.state,
      hostName: host?.nickname ?? 'Host',
      participantCount: count,
      parentRoomCode: room.parentRoomCode,
      parentRoomTitle: parentTitle,
    );
  }

  /// Joins an existing non-ended room by its 4-digit [joinCode] and [nickname].
  /// Never exposes `hostToken`. Broadcasts updated participant count.
  Future<RoomJoinResult> joinRoom(
    Session session,
    String joinCode,
    String nickname,
  ) async {
    final cleanCode = joinCode.trim();
    final cleanNickname = nickname.trim();

    if (!RegExp(r'^\d{4}$').hasMatch(cleanCode)) {
      throw RoomException(
        message: 'Enter a valid 4-digit room code.',
        code: 'invalid_input',
      );
    }
    if (cleanNickname.isEmpty) {
      throw RoomException(
        message: 'Nickname cannot be empty.',
        code: 'invalid_input',
      );
    }

    final room = await Room.db.findFirstRow(
      session,
      where: (t) => t.joinCode.equals(cleanCode) & t.state.notEquals('ended'),
      orderBy: (t) => t.id.desc(),
    );

    if (room == null) {
      final endedRoom = await Room.db.findFirstRow(
        session,
        where: (t) => t.joinCode.equals(cleanCode) & t.state.equals('ended'),
        orderBy: (t) => t.id.desc(),
      );
      if (endedRoom != null) {
        throw RoomException(
          message: 'This room session has already ended.',
          code: 'ended',
        );
      }
      throw RoomException(
        message: 'No active room found for code $cleanCode.',
        code: 'not_found',
      );
    }

    final sessionToken = _generateToken();
    final participant = await Participant.db.insertRow(
      session,
      Participant(
        roomId: room.id!,
        nickname: cleanNickname,
        sessionToken: sessionToken,
        role: 'attendee',
      ),
    );

    final count = await Participant.db.count(
      session,
      where: (t) => t.roomId.equals(room.id!),
    );

    await session.messages.postMessage(
      _roomChannel(room.id!),
      RoomEvent(
        type: 'participantCount',
        roomState: room.state,
        participantCount: count,
      ),
    );

    final parentTitle = await _resolveParentTitle(session, room.parentRoomCode);

    return RoomJoinResult(
      roomId: room.id!,
      participantId: participant.id,
      joinCode: room.joinCode,
      title: room.title,
      state: room.state,
      sessionToken: sessionToken,
      hostToken: null,
      role: 'attendee',
      nickname: cleanNickname,
      participantCount: count,
      parentRoomCode: room.parentRoomCode,
      parentRoomTitle: parentTitle,
    );
  }

  /// Returns the current room state and participant count for an authorized
  /// [sessionToken] belonging to [roomId].
  Future<RoomJoinResult> getRoomState(
    Session session,
    int roomId,
    String sessionToken,
  ) async {
    final participant = await _requireParticipant(
      session,
      roomId,
      sessionToken,
    );

    final room = await Room.db.findById(session, roomId);
    if (room == null) {
      throw RoomException(
        message: 'Room not found.',
        code: 'not_found',
      );
    }

    final count = await Participant.db.count(
      session,
      where: (t) => t.roomId.equals(roomId),
    );

    final parentTitle = await _resolveParentTitle(session, room.parentRoomCode);

    return RoomJoinResult(
      roomId: room.id!,
      participantId: participant.id,
      joinCode: room.joinCode,
      title: room.title,
      state: room.state,
      sessionToken: sessionToken,
      hostToken: null,
      role: participant.role,
      nickname: participant.nickname,
      participantCount: count,
      parentRoomCode: room.parentRoomCode,
      parentRoomTitle: parentTitle,
    );
  }

  /// Returns all scenes for [roomId] ordered by `sortOrder`.
  Future<List<Scene>> getScenes(
    Session session,
    int roomId,
    String sessionToken,
  ) async {
    await _requireParticipant(session, roomId, sessionToken);
    return await Scene.db.find(
      session,
      where: (t) => t.roomId.equals(roomId),
      orderBy: (t) => t.sortOrder.asc(),
    );
  }

  /// Creates or updates a scene for [roomId] (host-only).
  Future<Scene> upsertScene(
    Session session,
    int roomId,
    String hostToken,
    Scene scene,
  ) async {
    final room = await _requireHost(session, roomId, hostToken);
    final cleanTitle = scene.title.trim();
    final cleanBody = scene.body.trim();
    if (cleanTitle.isEmpty) {
      throw RoomException(
        message: 'Scene title cannot be empty.',
        code: 'invalid_input',
      );
    }

    late Scene saved;
    if (scene.id != null) {
      final existing = await Scene.db.findById(session, scene.id!);
      if (existing == null || existing.roomId != roomId) {
        throw RoomException(
          message: 'Scene not found in this room.',
          code: 'not_found',
        );
      }
      saved = await Scene.db.updateRow(
        session,
        existing.copyWith(
          type: scene.type,
          title: cleanTitle,
          body: cleanBody,
          sortOrder: scene.sortOrder,
        ),
      );
    } else {
      saved = await Scene.db.insertRow(
        session,
        Scene(
          roomId: roomId,
          type: scene.type,
          title: cleanTitle,
          body: cleanBody,
          sortOrder: scene.sortOrder,
        ),
      );
    }

    final allScenes = await Scene.db.find(
      session,
      where: (t) => t.roomId.equals(roomId),
      orderBy: (t) => t.sortOrder.asc(),
    );

    if (room.activeSceneId == saved.id) {
      await session.messages.postMessage(
        _roomChannel(roomId),
        RoomEvent(
          type: 'sceneChanged',
          roomState: room.state,
          activeScene: saved,
          scenes: allScenes,
        ),
      );
    } else {
      await session.messages.postMessage(
        _roomChannel(roomId),
        RoomEvent(
          type: 'scenesUpdated',
          roomState: room.state,
          scenes: allScenes,
        ),
      );
    }

    return saved;
  }

  /// Reorders scenes in [roomId] according to [sceneIds] (host-only).
  Future<List<Scene>> reorderScenes(
    Session session,
    int roomId,
    String hostToken,
    List<int> sceneIds,
  ) async {
    final room = await _requireHost(session, roomId, hostToken);
    final existing = await Scene.db.find(
      session,
      where: (t) => t.roomId.equals(roomId),
      orderBy: (t) => t.sortOrder.asc(),
    );

    final byId = {for (final s in existing) s.id!: s};
    var order = 0;
    await session.db.transaction((tx) async {
      for (final id in sceneIds) {
        final s = byId.remove(id);
        if (s != null) {
          await Scene.db.updateRow(
            session,
            s.copyWith(sortOrder: order++),
            transaction: tx,
          );
        }
      }
      for (final remaining in byId.values) {
        await Scene.db.updateRow(
          session,
          remaining.copyWith(sortOrder: order++),
          transaction: tx,
        );
      }
    });

    final allScenes = await Scene.db.find(
      session,
      where: (t) => t.roomId.equals(roomId),
      orderBy: (t) => t.sortOrder.asc(),
    );

    await session.messages.postMessage(
      _roomChannel(roomId),
      RoomEvent(
        type: 'sceneUpdated',
        roomState: room.state,
        scenes: allScenes,
      ),
    );
    return allScenes;
  }

  /// Returns all participants in [roomId] for the host dashboard, masking
  /// `sessionToken` so private tokens are never exposed.
  Future<List<Participant>> getParticipants(
    Session session,
    int roomId,
    String hostToken,
  ) async {
    await _requireHost(session, roomId, hostToken);
    final rows = await Participant.db.find(
      session,
      where: (t) => t.roomId.equals(roomId),
      orderBy: (t) => t.joinedAt.asc(),
    );
    return rows.map((p) => p.copyWith(sessionToken: '')).toList();
  }

  /// Uses Gemini AI (with a deterministic fallback) to generate and save a
  /// validated interactive SYNC scene from a natural-language [prompt].
  Future<Scene> generateSceneWithAi(
    Session session,
    int roomId,
    String hostToken,
    String prompt,
  ) async {
    final room = await _requireHost(session, roomId, hostToken);
    final cleanPrompt = prompt.trim();
    if (cleanPrompt.isEmpty) {
      throw RoomException(
        message: 'Prompt cannot be empty.',
        code: 'invalid_input',
      );
    }

    final existing = await Scene.db.find(
      session,
      where: (t) => t.roomId.equals(roomId),
      orderBy: (t) => t.sortOrder.asc(),
    );
    final nextSortOrder = existing.isEmpty
        ? 0
        : existing.map((s) => s.sortOrder).reduce(max) + 1;

    final apiKey = session.passwords['geminiApiKey'];
    final generated = await SceneAiService.generateScene(
      prompt: cleanPrompt,
      apiKey: apiKey,
    );

    final saved = await Scene.db.insertRow(
      session,
      Scene(
        roomId: roomId,
        type: generated.type,
        title: generated.title,
        body: generated.body,
        sortOrder: nextSortOrder,
      ),
    );

    final allScenes = await Scene.db.find(
      session,
      where: (t) => t.roomId.equals(roomId),
      orderBy: (t) => t.sortOrder.asc(),
    );

    await session.messages.postMessage(
      _roomChannel(roomId),
      RoomEvent(
        type: 'sceneUpdated',
        roomState: room.state,
        scenes: allScenes,
      ),
    );
    return saved;
  }

  /// Extracts 3D extruded buildings/rooms and a walkable route from an uploaded
  /// map/floor-plan image using Gemini Vision.
  Future<String> generate3dMapFromImage(
    Session session,
    int roomId,
    String hostToken,
    String imageBase64,
    String startLabel,
    String endLabel,
  ) async {
    await _requireHost(session, roomId, hostToken);
    final apiKey = session.passwords['geminiApiKey'];
    return await SceneAiService.extract3dMapFromImage(
      imageBase64: imageBase64,
      startLabel: startLabel.trim(),
      endLabel: endLabel.trim(),
      apiKey: apiKey,
    );
  }

  /// Transitions the room from `waiting` to `live` and activates [sceneId]
  /// (or the first scene if omitted).
  Future<void> startRoom(
    Session session,
    int roomId,
    String hostToken,
    int? sceneId,
  ) async {
    final room = await _requireHost(session, roomId, hostToken);
    final scenes = await Scene.db.find(
      session,
      where: (t) => t.roomId.equals(roomId),
      orderBy: (t) => t.sortOrder.asc(),
    );
    if (scenes.isEmpty) {
      throw RoomException(
        message: 'Add at least one scene before going live.',
        code: 'invalid_input',
      );
    }

    final targetScene = sceneId != null
        ? scenes.firstWhere(
            (s) => s.id == sceneId,
            orElse: () => throw RoomException(
              message: 'Scene not found in this room.',
              code: 'not_found',
            ),
          )
        : scenes.first;

    await Room.db.updateRow(
      session,
      room.copyWith(state: 'live', activeSceneId: targetScene.id),
    );

    await session.messages.postMessage(
      _roomChannel(roomId),
      RoomEvent(
        type: 'stateChanged',
        roomState: 'live',
        activeScene: targetScene,
        scenes: scenes,
      ),
    );
  }

  /// Switches the active scene for all connected devices in [roomId] (host-only).
  /// Automatically promotes a `waiting` room to `live`.
  Future<void> switchScene(
    Session session,
    int roomId,
    String hostToken,
    int sceneId,
  ) async {
    final room = await _requireHost(session, roomId, hostToken);
    final scene = await Scene.db.findById(session, sceneId);
    if (scene == null || scene.roomId != roomId) {
      throw RoomException(
        message: 'Scene not found in this room.',
        code: 'not_found',
      );
    }

    final nextState = room.state == 'waiting' ? 'live' : room.state;
    await Room.db.updateRow(
      session,
      room.copyWith(state: nextState, activeSceneId: scene.id),
    );

    await session.messages.postMessage(
      _roomChannel(roomId),
      RoomEvent(
        type: 'sceneChanged',
        roomState: nextState,
        activeScene: scene,
      ),
    );
  }

  /// Broadcasts an urgent alert banner to all connected devices in [roomId].
  Future<void> pushUrgentAlert(
    Session session,
    int roomId,
    String hostToken,
    String message,
  ) async {
    final room = await _requireHost(session, roomId, hostToken);
    final cleanMessage = message.trim();
    if (cleanMessage.isEmpty) {
      throw RoomException(
        message: 'Alert message cannot be empty.',
        code: 'invalid_input',
      );
    }

    await session.messages.postMessage(
      _roomChannel(roomId),
      RoomEvent(
        type: 'alertPushed',
        roomState: room.state,
        alertMessage: cleanMessage,
        alertTranslations: VoiceAiService.translateAlertMap(cleanMessage),
      ),
    );
  }

  /// Updates an attendee's preferred display language (`en`, `te`, `hi`).
  Future<void> setPreferredLanguage(
    Session session,
    int roomId,
    String sessionToken,
    String language,
  ) async {
    final participant = await _requireParticipant(
      session,
      roomId,
      sessionToken,
    );
    const allowed = {'en', 'te', 'hi'};
    final normalized = allowed.contains(language) ? language : 'en';
    await Participant.db.updateRow(
      session,
      participant.copyWith(preferredLanguage: normalized),
    );
  }

  /// Rotates the 30-second proof-of-presence check-in token (host-only).
  Future<RoomEvent> rotateCheckInToken(
    Session session,
    int roomId,
    String hostToken,
  ) async {
    final room = await _requireHost(session, roomId, hostToken);
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final token = List.generate(
      4,
      (_) => alphabet[_secureRandom.nextInt(alphabet.length)],
    ).join();
    final expiresAt = DateTime.now().toUtc().add(const Duration(seconds: 30));

    await Room.db.updateRow(
      session,
      room.copyWith(checkInToken: token, checkInExpiresAt: expiresAt),
    );

    final checkedInCount = await Participant.db.count(
      session,
      where: (t) => t.roomId.equals(roomId) & t.checkedInAt.notEquals(null),
    );

    final event = RoomEvent(
      type: 'checkInRotated',
      roomState: room.state,
      checkInToken: token,
      checkInExpiresAt: expiresAt,
      checkedInCount: checkedInCount,
    );
    await session.messages.postMessage(_roomChannel(roomId), event);
    return event;
  }

  /// Validates a rotating proof-of-presence check-in [token] for [roomId].
  Future<bool> submitCheckIn(
    Session session,
    int roomId,
    String sessionToken,
    String token,
  ) async {
    final participant = await _requireParticipant(
      session,
      roomId,
      sessionToken,
    );
    final room = await Room.db.findById(session, roomId);
    if (room == null || room.state == 'ended') {
      throw RoomException(
        message: 'This room session has ended.',
        code: 'ended',
      );
    }

    final cleanToken = token.trim().toUpperCase();
    final expiresAt = room.checkInExpiresAt;
    if (room.checkInToken == null ||
        expiresAt == null ||
        room.checkInToken != cleanToken ||
        DateTime.now().toUtc().isAfter(expiresAt)) {
      throw RoomException(
        message: 'Check-in code is invalid or expired.',
        code: 'invalid_input',
      );
    }

    if (participant.checkedInAt == null) {
      await Participant.db.updateRow(
        session,
        participant.copyWith(checkedInAt: DateTime.now().toUtc()),
      );
    }

    final checkedInCount = await Participant.db.count(
      session,
      where: (t) => t.roomId.equals(roomId) & t.checkedInAt.notEquals(null),
    );

    await session.messages.postMessage(
      _roomChannel(roomId),
      RoomEvent(
        type: 'checkInUpdated',
        roomState: room.state,
        checkedInCount: checkedInCount,
      ),
    );
    return true;
  }

  /// Streams real-time [RoomEvent] updates for [roomId].
  /// Immediately yields a full `snapshot` from PostgreSQL so late joiners
  /// land on the exact active scene.
  Stream<RoomEvent> watchRoom(
    Session session,
    int roomId,
    String sessionToken,
  ) async* {
    await _requireParticipant(session, roomId, sessionToken);

    // Subscribe before reading the snapshot so no events are missed in between.
    final updateStream = session.messages.createStream<RoomEvent>(
      _roomChannel(roomId),
    );

    final participant = await _requireParticipant(
      session,
      roomId,
      sessionToken,
    );
    final room = await Room.db.findById(session, roomId);
    if (room == null) {
      throw RoomException(
        message: 'Room not found.',
        code: 'not_found',
      );
    }

    final scenes = await Scene.db.find(
      session,
      where: (t) => t.roomId.equals(roomId),
      orderBy: (t) => t.sortOrder.asc(),
    );
    Scene? activeScene;
    if (room.activeSceneId != null) {
      for (final s in scenes) {
        if (s.id == room.activeSceneId) {
          activeScene = s;
          break;
        }
      }
    }
    activeScene ??= scenes.isNotEmpty ? scenes.first : null;

    final count = await Participant.db.count(
      session,
      where: (t) => t.roomId.equals(roomId),
    );
    final activePoll = await PollEndpoint.getLatestPollSummary(
      session,
      roomId,
      participantId: participant.id,
    );
    final micQueue = await MicEndpoint.getQueueForRoom(session, roomId);
    final checkedInCount = await Participant.db.count(
      session,
      where: (t) => t.roomId.equals(roomId) & t.checkedInAt.notEquals(null),
    );
    final roomSummary = room.state == 'ended'
        ? await _buildRoomSummary(session, room)
        : null;

    yield RoomEvent(
      type: 'snapshot',
      roomState: room.state,
      activeScene: activeScene,
      scenes: scenes,
      participantCount: count,
      activePoll: activePoll,
      micQueue: micQueue,
      roomSummary: roomSummary,
      checkInToken: room.checkInToken,
      checkInExpiresAt: room.checkInExpiresAt,
      checkedInCount: checkedInCount,
    );

    await for (final event in updateStream) {
      yield event;
    }
  }

  /// Ends the room session (host-only), closes any open polls and active mic
  /// requests, and broadcasts `roomEnded` with a [RoomSummary] to all clients.
  Future<RoomSummary> endRoom(
    Session session,
    int roomId,
    String hostToken,
  ) async {
    final room = await _requireHost(session, roomId, hostToken);
    final endedAt = DateTime.now().toUtc();

    late Room updatedRoom;
    await session.db.transaction((tx) async {
      updatedRoom = await Room.db.updateRow(
        session,
        room.copyWith(state: 'ended', endedAt: endedAt),
        transaction: tx,
      );

      final openPolls = await Poll.db.find(
        session,
        where: (t) => t.roomId.equals(roomId) & t.isOpen.equals(true),
        transaction: tx,
      );
      for (final poll in openPolls) {
        await Poll.db.updateRow(
          session,
          poll.copyWith(isOpen: false),
          transaction: tx,
        );
      }

      final activeMics = await MicRequest.db.find(
        session,
        where: (t) =>
            t.roomId.equals(roomId) &
            (t.status.equals('pending') | t.status.equals('approved')),
        transaction: tx,
      );
      for (final req in activeMics) {
        await MicRequest.db.updateRow(
          session,
          req.copyWith(status: req.status == 'approved' ? 'done' : 'dismissed'),
          transaction: tx,
        );
      }
    });

    final summary = await _buildRoomSummary(session, updatedRoom);
    await session.messages.postMessage(
      _roomChannel(roomId),
      RoomEvent(
        type: 'roomEnded',
        roomState: 'ended',
        roomSummary: summary,
      ),
    );
    return summary;
  }

  /// Returns the [RoomSummary] for [roomId] for any authorized participant.
  Future<RoomSummary> getRoomSummary(
    Session session,
    int roomId,
    String sessionToken,
  ) async {
    await _requireParticipant(session, roomId, sessionToken);
    final room = await Room.db.findById(session, roomId);
    if (room == null) {
      throw RoomException(message: 'Room not found.', code: 'not_found');
    }
    return _buildRoomSummary(session, room);
  }

  Future<RoomSummary> _buildRoomSummary(Session session, Room room) async {
    final roomId = room.id!;
    final totalParticipants = await Participant.db.count(
      session,
      where: (t) => t.roomId.equals(roomId),
    );

    final polls = await Poll.db.find(
      session,
      where: (t) => t.roomId.equals(roomId),
      orderBy: (t) => t.id.asc(),
    );
    final pollSummaries = <PollSummary>[];
    for (final poll in polls) {
      pollSummaries.add(await PollEndpoint.buildSummary(session, poll));
    }

    final answered = await MicRequest.db.find(
      session,
      where: (t) => t.roomId.equals(roomId) & t.status.equals('done'),
      orderBy: (t) => t.createdAt.asc(),
    );

    return RoomSummary(
      roomTitle: room.title,
      joinCode: room.joinCode,
      totalParticipants: totalParticipants,
      polls: pollSummaries,
      questionsAnswered: answered,
      endedAt: room.endedAt ?? DateTime.now().toUtc(),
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

  Future<String> _generateUniqueJoinCode(Session session) async {
    for (var attempt = 0; attempt < 25; attempt++) {
      final candidate = (1000 + _secureRandom.nextInt(9000)).toString();
      final existing = await Room.db.findFirstRow(
        session,
        where: (t) => t.joinCode.equals(candidate) & t.state.notEquals('ended'),
      );
      if (existing == null) {
        return candidate;
      }
    }
    throw RoomException(
      message: 'Could not allocate a unique 4-digit code. Try again.',
      code: 'unavailable',
    );
  }

  String _generateToken() {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(
      32,
      (_) => chars[_secureRandom.nextInt(chars.length)],
    ).join();
  }
}
