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

abstract class MicRequest
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MicRequest._({
    this.id,
    required this.roomId,
    required this.participantId,
    required this.nickname,
    this.topic,
    required this.status,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory MicRequest({
    int? id,
    required int roomId,
    required int participantId,
    required String nickname,
    String? topic,
    required String status,
    DateTime? createdAt,
  }) = _MicRequestImpl;

  factory MicRequest.fromJson(Map<String, dynamic> jsonSerialization) {
    return MicRequest(
      id: jsonSerialization['id'] as int?,
      roomId: jsonSerialization['roomId'] as int,
      participantId: jsonSerialization['participantId'] as int,
      nickname: jsonSerialization['nickname'] as String,
      topic: jsonSerialization['topic'] as String?,
      status: jsonSerialization['status'] as String,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int roomId;

  int participantId;

  String nickname;

  String? topic;

  String status;

  DateTime createdAt;

  /// Returns a shallow copy of this [MicRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MicRequest copyWith({
    int? id,
    int? roomId,
    int? participantId,
    String? nickname,
    String? topic,
    String? status,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MicRequest',
      if (id != null) 'id': id,
      'roomId': roomId,
      'participantId': participantId,
      'nickname': nickname,
      if (topic != null) 'topic': topic,
      'status': status,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MicRequest',
      if (id != null) 'id': id,
      'roomId': roomId,
      'participantId': participantId,
      'nickname': nickname,
      if (topic != null) 'topic': topic,
      'status': status,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MicRequestImpl extends MicRequest {
  _MicRequestImpl({
    int? id,
    required int roomId,
    required int participantId,
    required String nickname,
    String? topic,
    required String status,
    DateTime? createdAt,
  }) : super._(
         id: id,
         roomId: roomId,
         participantId: participantId,
         nickname: nickname,
         topic: topic,
         status: status,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [MicRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MicRequest copyWith({
    Object? id = _Undefined,
    int? roomId,
    int? participantId,
    String? nickname,
    Object? topic = _Undefined,
    String? status,
    DateTime? createdAt,
  }) {
    return MicRequest(
      id: id is int? ? id : this.id,
      roomId: roomId ?? this.roomId,
      participantId: participantId ?? this.participantId,
      nickname: nickname ?? this.nickname,
      topic: topic is String? ? topic : this.topic,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
