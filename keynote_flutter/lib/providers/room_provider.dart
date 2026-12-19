import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keynote_client/keynote_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../client.dart';

/// Remembers a Sub-Room that the attendee left due to weak Wi-Fi signal
/// so returning into range can fire a re-join invitation notification.
final lastLeftSubRoomProvider =
    StateProvider<({String joinCode, String title})?>((ref) => null);

/// Holds the active Sync room session (`null` when not in a room),
/// automatically resuming from local storage on app startup.
final roomSessionProvider =
    AsyncNotifierProvider<RoomSessionNotifier, RoomJoinResult?>(
      RoomSessionNotifier.new,
    );

class RoomSessionNotifier extends AsyncNotifier<RoomJoinResult?> {
  static const _storageKey = 'sync_active_room_session';

  @override
  Future<RoomJoinResult?> build() async {
    return await _restoreSavedSession();
  }

  Future<RoomJoinResult?> _restoreSavedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return null;

      final map = jsonDecode(raw) as Map<String, dynamic>;
      final roomId = map['roomId'] as int?;
      final sessionToken = map['sessionToken'] as String?;
      final hostToken = map['hostToken'] as String?;
      final participantId = map['participantId'] as int?;

      if (roomId == null || sessionToken == null || sessionToken.isEmpty) {
        await prefs.remove(_storageKey);
        return null;
      }

      final fetched = await client.room.getRoomState(roomId, sessionToken);
      if (fetched.state == 'ended') {
        await prefs.remove(_storageKey);
        return null;
      }

      final resumed = RoomJoinResult(
        roomId: fetched.roomId,
        participantId: fetched.participantId ?? participantId,
        joinCode: fetched.joinCode,
        title: fetched.title,
        state: fetched.state,
        sessionToken: fetched.sessionToken,
        hostToken: hostToken,
        role: fetched.role,
        nickname: fetched.nickname,
        participantCount: fetched.participantCount,
        parentRoomCode: fetched.parentRoomCode,
        parentRoomTitle: fetched.parentRoomTitle,
      );
      await _saveSession(resumed);
      return resumed;
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
      return null;
    }
  }

  Future<void> _saveSession(RoomJoinResult result) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'roomId': result.roomId,
        'participantId': result.participantId,
        'joinCode': result.joinCode,
        'title': result.title,
        'sessionToken': result.sessionToken,
        'hostToken': result.hostToken,
        'role': result.role,
        'nickname': result.nickname,
        'parentRoomCode': result.parentRoomCode,
        'parentRoomTitle': result.parentRoomTitle,
      }),
    );
  }

  Future<void> _clearSavedSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  /// Creates a new Sync room as host, optionally linked to a Main Room.
  Future<void> createRoom({
    required String title,
    required String hostNickname,
    String? parentRoomCode,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final created = await client.room.createRoom(
        title,
        hostNickname,
        parentRoomCode: parentRoomCode,
      );
      await _saveSession(created);
      return created;
    });
  }

  /// Fetches a public room invitation preview without joining yet.
  Future<RoomPreview> fetchRoomPreview(String joinCode) async {
    return await client.room.getRoomPreview(joinCode);
  }

  /// Joins an existing Sync room as an attendee using a 4-digit code.
  Future<void> joinRoom({
    required String joinCode,
    required String nickname,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final joined = await client.room.joinRoom(joinCode, nickname);
      await _saveSession(joined);
      return joined;
    });
  }

  /// Switches the current attendee into another room (e.g. Main Room <->
  /// Sub-Room) using their existing nickname without leaving to the landing page.
  Future<void> switchToRoom(String targetJoinCode) async {
    final current = state.valueOrNull;
    final nickname = current?.nickname.isNotEmpty == true
        ? current!.nickname
        : 'Guest';
    final joined = await client.room.joinRoom(targetJoinCode, nickname);
    await _saveSession(joined);
    state = AsyncData(joined);
  }

  /// Fetches active Sub-Rooms linked to a Main Room.
  Future<List<RoomPreview>> fetchSubRooms(String mainJoinCode) async {
    return await client.room.listSubRooms(mainJoinCode);
  }

  /// Refreshes the current room snapshot from PostgreSQL.
  Future<void> refreshRoomState() async {
    final current = state.valueOrNull;
    if (current == null) return;

    final updated = await AsyncValue.guard(() async {
      final fetched = await client.room.getRoomState(
        current.roomId,
        current.sessionToken,
      );
      return RoomJoinResult(
        roomId: fetched.roomId,
        participantId: fetched.participantId ?? current.participantId,
        joinCode: fetched.joinCode,
        title: fetched.title,
        state: fetched.state,
        sessionToken: fetched.sessionToken,
        hostToken: current.hostToken,
        role: fetched.role,
        nickname: fetched.nickname,
        participantCount: fetched.participantCount,
        parentRoomCode: fetched.parentRoomCode,
        parentRoomTitle: fetched.parentRoomTitle,
      );
    });
    if (updated.hasValue) {
      state = updated;
    }
  }

  /// Clears the local session and returns to the landing screen.
  Future<void> leaveRoom() async {
    ref.read(lastLeftSubRoomProvider.notifier).state = null;
    await _clearSavedSession();
    state = const AsyncData(null);
  }
}

/// Extracts a user-friendly message from [RoomException] or generic errors.
String formatRoomError(Object error) {
  if (error is RoomException) {
    return error.message;
  }
  return error.toString();
}
