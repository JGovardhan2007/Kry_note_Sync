import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keynote_client/keynote_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../client.dart';

/// Remembers a Sub-Room that the attendee left due to weak Wi-Fi signal
/// so returning into range can fire a re-join invitation notification.
final lastLeftSubRoomProvider =
    StateProvider<({String joinCode, String title})?>((ref) => null);

/// Controls whether the Host Home Dashboard is currently open when no room
/// control screen is active.
final hostDashboardOpenProvider = StateProvider<bool>((ref) => false);

/// Locally persisted host room entry so hosts can create multiple draft/live
/// rooms ahead of time and manage them from the Host Dashboard without login.
class HostedRoomEntry {
  const HostedRoomEntry({
    required this.roomId,
    required this.joinCode,
    required this.title,
    required this.state,
    required this.hostToken,
    required this.sessionToken,
    required this.nickname,
    this.participantId,
    this.participantCount = 1,
    this.parentRoomCode,
    this.parentRoomTitle,
    required this.createdAtIso,
  });

  final int roomId;
  final String joinCode;
  final String title;
  final String state;
  final String hostToken;
  final String sessionToken;
  final String nickname;
  final int? participantId;
  final int participantCount;
  final String? parentRoomCode;
  final String? parentRoomTitle;
  final String createdAtIso;

  HostedRoomEntry copyWith({
    String? title,
    String? state,
    int? participantCount,
  }) {
    return HostedRoomEntry(
      roomId: roomId,
      joinCode: joinCode,
      title: title ?? this.title,
      state: state ?? this.state,
      hostToken: hostToken,
      sessionToken: sessionToken,
      nickname: nickname,
      participantId: participantId,
      participantCount: participantCount ?? this.participantCount,
      parentRoomCode: parentRoomCode,
      parentRoomTitle: parentRoomTitle,
      createdAtIso: createdAtIso,
    );
  }

  RoomJoinResult toJoinResult() => RoomJoinResult(
    roomId: roomId,
    participantId: participantId,
    joinCode: joinCode,
    title: title,
    state: state,
    sessionToken: sessionToken,
    hostToken: hostToken,
    role: 'host',
    nickname: nickname,
    participantCount: participantCount,
    parentRoomCode: parentRoomCode,
    parentRoomTitle: parentRoomTitle,
  );

  Map<String, dynamic> toJson() => {
    'roomId': roomId,
    'joinCode': joinCode,
    'title': title,
    'state': state,
    'hostToken': hostToken,
    'sessionToken': sessionToken,
    'nickname': nickname,
    'participantId': participantId,
    'participantCount': participantCount,
    'parentRoomCode': parentRoomCode,
    'parentRoomTitle': parentRoomTitle,
    'createdAtIso': createdAtIso,
  };

  factory HostedRoomEntry.fromJson(Map<String, dynamic> map) {
    return HostedRoomEntry(
      roomId: map['roomId'] as int,
      joinCode: map['joinCode'] as String,
      title: map['title'] as String,
      state: (map['state'] as String?) ?? 'waiting',
      hostToken: map['hostToken'] as String,
      sessionToken: map['sessionToken'] as String,
      nickname: (map['nickname'] as String?) ?? 'Host',
      participantId: map['participantId'] as int?,
      participantCount: (map['participantCount'] as int?) ?? 1,
      parentRoomCode: map['parentRoomCode'] as String?,
      parentRoomTitle: map['parentRoomTitle'] as String?,
      createdAtIso:
          (map['createdAtIso'] as String?) ?? DateTime.now().toIso8601String(),
    );
  }
}

final hostedRoomsProvider =
    AsyncNotifierProvider<HostedRoomsNotifier, List<HostedRoomEntry>>(
      HostedRoomsNotifier.new,
    );

class HostedRoomsNotifier extends AsyncNotifier<List<HostedRoomEntry>> {
  static const _storageKey = 'sync_hosted_rooms';

  @override
  Future<List<HostedRoomEntry>> build() async {
    final local = await _loadLocal();
    return await _syncStatuses(local);
  }

  Future<List<HostedRoomEntry>> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map>()
          .map((e) => HostedRoomEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveLocal(List<HostedRoomEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<HostedRoomEntry>> _syncStatuses(
    List<HostedRoomEntry> entries,
  ) async {
    final synced = <HostedRoomEntry>[];
    for (final entry in entries) {
      try {
        final live = await client.room.getRoomState(
          entry.roomId,
          entry.sessionToken,
        );
        synced.add(
          entry.copyWith(
            title: live.title,
            state: live.state,
            participantCount: live.participantCount,
          ),
        );
      } catch (_) {
        synced.add(entry);
      }
    }
    await _saveLocal(synced);
    return synced;
  }

  Future<void> saveRoom(RoomJoinResult result) async {
    if (result.hostToken == null || result.hostToken!.isEmpty) return;
    final current = state.valueOrNull ?? await _loadLocal();
    final entry = HostedRoomEntry(
      roomId: result.roomId,
      joinCode: result.joinCode,
      title: result.title,
      state: result.state,
      hostToken: result.hostToken!,
      sessionToken: result.sessionToken,
      nickname: result.nickname,
      participantId: result.participantId,
      participantCount: result.participantCount,
      parentRoomCode: result.parentRoomCode,
      parentRoomTitle: result.parentRoomTitle,
      createdAtIso: DateTime.now().toIso8601String(),
    );
    final updated = [
      entry,
      ...current.where((e) => e.roomId != result.roomId),
    ];
    await _saveLocal(updated);
    state = AsyncData(updated);
  }

  Future<void> refreshAll() async {
    final current = state.valueOrNull ?? await _loadLocal();
    state = AsyncData(await _syncStatuses(current));
  }

  Future<void> removeRoom(int roomId) async {
    final current = state.valueOrNull ?? await _loadLocal();
    final updated = current.where((e) => e.roomId != roomId).toList();
    await _saveLocal(updated);
    state = AsyncData(updated);
  }
}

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
      await ref.read(hostedRoomsProvider.notifier).saveRoom(created);
      return created;
    });
  }

  /// Opens a previously hosted Draft or Live room from the Host Dashboard.
  Future<void> openHostedRoom(HostedRoomEntry entry) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final fetched = await client.room.getRoomState(
        entry.roomId,
        entry.sessionToken,
      );
      final resumed = RoomJoinResult(
        roomId: fetched.roomId,
        participantId: fetched.participantId ?? entry.participantId,
        joinCode: fetched.joinCode,
        title: fetched.title,
        state: fetched.state,
        sessionToken: fetched.sessionToken,
        hostToken: entry.hostToken,
        role: 'host',
        nickname: fetched.nickname,
        participantCount: fetched.participantCount,
        parentRoomCode: fetched.parentRoomCode,
        parentRoomTitle: fetched.parentRoomTitle,
      );
      await _saveSession(resumed);
      await ref.read(hostedRoomsProvider.notifier).saveRoom(resumed);
      return resumed;
    });
  }

  /// Returns the host to the Host Home Dashboard without ending the room.
  Future<void> exitToHostDashboard() async {
    await _clearSavedSession();
    ref.read(hostDashboardOpenProvider.notifier).state = true;
    state = const AsyncData(null);
    await ref.read(hostedRoomsProvider.notifier).refreshAll();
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
      ref.read(hostDashboardOpenProvider.notifier).state = false;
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
