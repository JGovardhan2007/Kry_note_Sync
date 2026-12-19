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

abstract class Room
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Room._({
    this.id,
    required this.joinCode,
    required this.title,
    String? state,
    required this.hostToken,
    this.activeSceneId,
    this.parentRoomCode,
    this.checkInToken,
    this.checkInExpiresAt,
    DateTime? createdAt,
    this.endedAt,
  }) : state = state ?? 'waiting',
       createdAt = createdAt ?? DateTime.now();

  factory Room({
    int? id,
    required String joinCode,
    required String title,
    String? state,
    required String hostToken,
    int? activeSceneId,
    String? parentRoomCode,
    String? checkInToken,
    DateTime? checkInExpiresAt,
    DateTime? createdAt,
    DateTime? endedAt,
  }) = _RoomImpl;

  factory Room.fromJson(Map<String, dynamic> jsonSerialization) {
    return Room(
      id: jsonSerialization['id'] as int?,
      joinCode: jsonSerialization['joinCode'] as String,
      title: jsonSerialization['title'] as String,
      state: jsonSerialization['state'] as String?,
      hostToken: jsonSerialization['hostToken'] as String,
      activeSceneId: jsonSerialization['activeSceneId'] as int?,
      parentRoomCode: jsonSerialization['parentRoomCode'] as String?,
      checkInToken: jsonSerialization['checkInToken'] as String?,
      checkInExpiresAt: jsonSerialization['checkInExpiresAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['checkInExpiresAt'],
            ),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
      endedAt: jsonSerialization['endedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['endedAt']),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  String joinCode;

  String title;

  String state;

  String hostToken;

  int? activeSceneId;

  String? parentRoomCode;

  String? checkInToken;

  DateTime? checkInExpiresAt;

  DateTime createdAt;

  DateTime? endedAt;

  /// Returns a shallow copy of this [Room]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Room copyWith({
    int? id,
    String? joinCode,
    String? title,
    String? state,
    String? hostToken,
    int? activeSceneId,
    String? parentRoomCode,
    String? checkInToken,
    DateTime? checkInExpiresAt = const _isc.$UndefinedDateTime(),
    DateTime? createdAt,
    DateTime? endedAt = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Room',
      if (id != null) 'id': id,
      'joinCode': joinCode,
      'title': title,
      'state': state,
      'hostToken': hostToken,
      if (activeSceneId != null) 'activeSceneId': activeSceneId,
      if (parentRoomCode != null) 'parentRoomCode': parentRoomCode,
      if (checkInToken != null) 'checkInToken': checkInToken,
      if (checkInExpiresAt != null)
        'checkInExpiresAt': checkInExpiresAt?.toJson(),
      'createdAt': createdAt.toJson(),
      if (endedAt != null) 'endedAt': endedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Room',
      if (id != null) 'id': id,
      'joinCode': joinCode,
      'title': title,
      'state': state,
      'hostToken': hostToken,
      if (activeSceneId != null) 'activeSceneId': activeSceneId,
      if (parentRoomCode != null) 'parentRoomCode': parentRoomCode,
      if (checkInToken != null) 'checkInToken': checkInToken,
      if (checkInExpiresAt != null)
        'checkInExpiresAt': checkInExpiresAt?.toJson(),
      'createdAt': createdAt.toJson(),
      if (endedAt != null) 'endedAt': endedAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RoomImpl extends Room {
  _RoomImpl({
    int? id,
    required String joinCode,
    required String title,
    String? state,
    required String hostToken,
    int? activeSceneId,
    String? parentRoomCode,
    String? checkInToken,
    DateTime? checkInExpiresAt,
    DateTime? createdAt,
    DateTime? endedAt,
  }) : super._(
         id: id,
         joinCode: joinCode,
         title: title,
         state: state,
         hostToken: hostToken,
         activeSceneId: activeSceneId,
         parentRoomCode: parentRoomCode,
         checkInToken: checkInToken,
         checkInExpiresAt: checkInExpiresAt,
         createdAt: createdAt,
         endedAt: endedAt,
       );

  /// Returns a shallow copy of this [Room]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Room copyWith({
    Object? id = _Undefined,
    String? joinCode,
    String? title,
    String? state,
    String? hostToken,
    Object? activeSceneId = _Undefined,
    Object? parentRoomCode = _Undefined,
    Object? checkInToken = _Undefined,
    DateTime? checkInExpiresAt = const _isc.$UndefinedDateTime(),
    DateTime? createdAt,
    DateTime? endedAt = const _isc.$UndefinedDateTime(),
  }) {
    return Room(
      id: id is int? ? id : this.id,
      joinCode: joinCode ?? this.joinCode,
      title: title ?? this.title,
      state: state ?? this.state,
      hostToken: hostToken ?? this.hostToken,
      activeSceneId: activeSceneId is int? ? activeSceneId : this.activeSceneId,
      parentRoomCode: parentRoomCode is String?
          ? parentRoomCode
          : this.parentRoomCode,
      checkInToken: checkInToken is String? ? checkInToken : this.checkInToken,
      checkInExpiresAt: checkInExpiresAt is _isc.UndefinedSentinel
          ? this.checkInExpiresAt
          : checkInExpiresAt,
      createdAt: createdAt ?? this.createdAt,
      endedAt: endedAt is _isc.UndefinedSentinel ? this.endedAt : endedAt,
    );
  }
}
