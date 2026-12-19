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

abstract class RoomPreview
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RoomPreview._({
    required this.roomId,
    required this.joinCode,
    required this.title,
    required this.state,
    required this.hostName,
    required this.participantCount,
    this.parentRoomCode,
    this.parentRoomTitle,
  });

  factory RoomPreview({
    required int roomId,
    required String joinCode,
    required String title,
    required String state,
    required String hostName,
    required int participantCount,
    String? parentRoomCode,
    String? parentRoomTitle,
  }) = _RoomPreviewImpl;

  factory RoomPreview.fromJson(Map<String, dynamic> jsonSerialization) {
    return RoomPreview(
      roomId: jsonSerialization['roomId'] as int,
      joinCode: jsonSerialization['joinCode'] as String,
      title: jsonSerialization['title'] as String,
      state: jsonSerialization['state'] as String,
      hostName: jsonSerialization['hostName'] as String,
      participantCount: jsonSerialization['participantCount'] as int,
      parentRoomCode: jsonSerialization['parentRoomCode'] as String?,
      parentRoomTitle: jsonSerialization['parentRoomTitle'] as String?,
    );
  }

  int roomId;

  String joinCode;

  String title;

  String state;

  String hostName;

  int participantCount;

  String? parentRoomCode;

  String? parentRoomTitle;

  /// Returns a shallow copy of this [RoomPreview]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RoomPreview copyWith({
    int? roomId,
    String? joinCode,
    String? title,
    String? state,
    String? hostName,
    int? participantCount,
    String? parentRoomCode,
    String? parentRoomTitle,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoomPreview',
      'roomId': roomId,
      'joinCode': joinCode,
      'title': title,
      'state': state,
      'hostName': hostName,
      'participantCount': participantCount,
      if (parentRoomCode != null) 'parentRoomCode': parentRoomCode,
      if (parentRoomTitle != null) 'parentRoomTitle': parentRoomTitle,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RoomPreview',
      'roomId': roomId,
      'joinCode': joinCode,
      'title': title,
      'state': state,
      'hostName': hostName,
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

class _RoomPreviewImpl extends RoomPreview {
  _RoomPreviewImpl({
    required int roomId,
    required String joinCode,
    required String title,
    required String state,
    required String hostName,
    required int participantCount,
    String? parentRoomCode,
    String? parentRoomTitle,
  }) : super._(
         roomId: roomId,
         joinCode: joinCode,
         title: title,
         state: state,
         hostName: hostName,
         participantCount: participantCount,
         parentRoomCode: parentRoomCode,
         parentRoomTitle: parentRoomTitle,
       );

  /// Returns a shallow copy of this [RoomPreview]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RoomPreview copyWith({
    int? roomId,
    String? joinCode,
    String? title,
    String? state,
    String? hostName,
    int? participantCount,
    Object? parentRoomCode = _Undefined,
    Object? parentRoomTitle = _Undefined,
  }) {
    return RoomPreview(
      roomId: roomId ?? this.roomId,
      joinCode: joinCode ?? this.joinCode,
      title: title ?? this.title,
      state: state ?? this.state,
      hostName: hostName ?? this.hostName,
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
