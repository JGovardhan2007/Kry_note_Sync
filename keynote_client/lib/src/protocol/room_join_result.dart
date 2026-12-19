/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _isc;

abstract class RoomJoinResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RoomJoinResult._({
    required this.roomId,
    this.participantId,
    required this.joinCode,
    required this.title,
    required this.state,
    required this.sessionToken,
    this.hostToken,
    required this.role,
    required this.nickname,
    required this.participantCount,
    this.parentRoomCode,
    this.parentRoomTitle,
  });

  factory RoomJoinResult({
    required int roomId,
    int? participantId,
    required String joinCode,
    required String title,
    required String state,
    required String sessionToken,
    String? hostToken,
    required String role,
    required String nickname,
    required int participantCount,
    String? parentRoomCode,
    String? parentRoomTitle,
  }) = _RoomJoinResultImpl;

  factory RoomJoinResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return RoomJoinResult(
      roomId: jsonSerialization['roomId'] as int,
      participantId: jsonSerialization['participantId'] as int?,
      joinCode: jsonSerialization['joinCode'] as String,
      title: jsonSerialization['title'] as String,
      state: jsonSerialization['state'] as String,
      sessionToken: jsonSerialization['sessionToken'] as String,
      hostToken: jsonSerialization['hostToken'] as String?,
      role: jsonSerialization['role'] as String,
      nickname: jsonSerialization['nickname'] as String,
      participantCount: jsonSerialization['participantCount'] as int,
      parentRoomCode: jsonSerialization['parentRoomCode'] as String?,
      parentRoomTitle: jsonSerialization['parentRoomTitle'] as String?,
    );
  }

  int roomId;

  int? participantId;

  String joinCode;

  String title;

  String state;

  String sessionToken;

  String? hostToken;

  String role;

  String nickname;

  int participantCount;

  String? parentRoomCode;

  String? parentRoomTitle;

  /// Returns a shallow copy of this [RoomJoinResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RoomJoinResult copyWith({
    int? roomId,
    int? participantId,
    String? joinCode,
    String? title,
    String? state,
    String? sessionToken,
    String? hostToken,
    String? role,
    String? nickname,
    int? participantCount,
    String? parentRoomCode,
    String? parentRoomTitle,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoomJoinResult',
      'roomId': roomId,
      if (participantId != null) 'participantId': participantId,
      'joinCode': joinCode,
      'title': title,
      'state': state,
      'sessionToken': sessionToken,
      if (hostToken != null) 'hostToken': hostToken,
      'role': role,
      'nickname': nickname,
      'participantCount': participantCount,
      if (parentRoomCode != null) 'parentRoomCode': parentRoomCode,
      if (parentRoomTitle != null) 'parentRoomTitle': parentRoomTitle,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RoomJoinResult',
      'roomId': roomId,
      if (participantId != null) 'participantId': participantId,
      'joinCode': joinCode,
      'title': title,
      'state': state,
      'sessionToken': sessionToken,
      if (hostToken != null) 'hostToken': hostToken,
      'role': role,
      'nickname': nickname,
      'participantCount': participantCount,
      if (parentRoomCode != null) 'parentRoomCode': parentRoomCode,
      if (parentRoomTitle != null) 'parentRoomTitle': parentRoomTitle,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RoomJoinResultImpl extends RoomJoinResult {
  _RoomJoinResultImpl({
    required int roomId,
    int? participantId,
    required String joinCode,
    required String title,
    required String state,
    required String sessionToken,
    String? hostToken,
    required String role,
    required String nickname,
    required int participantCount,
    String? parentRoomCode,
    String? parentRoomTitle,
  }) : super._(
         roomId: roomId,
         participantId: participantId,
         joinCode: joinCode,
         title: title,
         state: state,
         sessionToken: sessionToken,
         hostToken: hostToken,
         role: role,
         nickname: nickname,
         participantCount: participantCount,
         parentRoomCode: parentRoomCode,
         parentRoomTitle: parentRoomTitle,
       );

  /// Returns a shallow copy of this [RoomJoinResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RoomJoinResult copyWith({
    int? roomId,
    Object? participantId = _Undefined,
    String? joinCode,
    String? title,
    String? state,
    String? sessionToken,
    Object? hostToken = _Undefined,
    String? role,
    String? nickname,
    int? participantCount,
    Object? parentRoomCode = _Undefined,
    Object? parentRoomTitle = _Undefined,
  }) {
    return RoomJoinResult(
      roomId: roomId ?? this.roomId,
      participantId: participantId is int? ? participantId : this.participantId,
      joinCode: joinCode ?? this.joinCode,
      title: title ?? this.title,
      state: state ?? this.state,
      sessionToken: sessionToken ?? this.sessionToken,
      hostToken: hostToken is String? ? hostToken : this.hostToken,
      role: role ?? this.role,
      nickname: nickname ?? this.nickname,
      participantCount: participantCount ?? this.participantCount,
      parentRoomCode: parentRoomCode is String?
          ? parentRoomCode
          : this.parentRoomCode,
      parentRoomTitle: parentRoomTitle is String?
          ? parentRoomTitle
          : this.parentRoomTitle,
    );
  }
}
