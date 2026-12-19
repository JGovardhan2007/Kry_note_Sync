import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keynote_client/keynote_client.dart';

import '../client.dart';

/// Holds the active Sync room session (`null` when not in a room),
/// exposing loading, data, and error states for create/join/refresh flows.
final roomSessionProvider =
    AsyncNotifierProvider<RoomSessionNotifier, RoomJoinResult?>(
      RoomSessionNotifier.new,
    );

class RoomSessionNotifier extends AsyncNotifier<RoomJoinResult?> {
  @override
  Future<RoomJoinResult?> build() async => null;

  /// Creates a new Sync room as host.
  Future<void> createRoom({
    required String title,
    required String hostNickname,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      return await client.room.createRoom(title, hostNickname);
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
      return await client.room.joinRoom(joinCode, nickname);
    });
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
        joinCode: fetched.joinCode,
        title: fetched.title,
        state: fetched.state,
        sessionToken: fetched.sessionToken,
        hostToken: current.hostToken,
        role: fetched.role,
        nickname: fetched.nickname,
        participantCount: fetched.participantCount,
      );
    });
    if (updated.hasValue) {
      state = updated;
    }
  }

  /// Clears the local session and returns to the landing screen.
  void leaveRoom() {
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
