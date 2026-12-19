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
import 'package:keynote_server/src/generated/protocol.dart' as _ibyictqa;
import 'package:serverpod/serverpod.dart' as _is;
import 'mic_request.dart' as _iu02lb2b;
import 'poll_summary.dart' as _ibdmqsn3;
import 'room_summary.dart' as _ia6v0hy3;
import 'scene.dart' as _i9oj1yow;

abstract class RoomEvent
    implements _is.SerializableModel, _is.ProtocolSerialization {
  RoomEvent._({
    required this.type,
    required this.roomState,
    this.activeScene,
    this.scenes,
    this.participantCount,
    this.alertMessage,
    this.alertTranslations,
    this.activePoll,
    this.micQueue,
    this.roomSummary,
    this.captionSpeaker,
    this.captionText,
    this.checkInToken,
    this.checkInExpiresAt,
    this.checkedInCount,
  });

  factory RoomEvent({
    required String type,
    required String roomState,
    _i9oj1yow.Scene? activeScene,
    List<_i9oj1yow.Scene>? scenes,
    int? participantCount,
    String? alertMessage,
    Map<String, String>? alertTranslations,
    _ibdmqsn3.PollSummary? activePoll,
    List<_iu02lb2b.MicRequest>? micQueue,
    _ia6v0hy3.RoomSummary? roomSummary,
    String? captionSpeaker,
    String? captionText,
    String? checkInToken,
    DateTime? checkInExpiresAt,
    int? checkedInCount,
  }) = _RoomEventImpl;

  factory RoomEvent.fromJson(Map<String, dynamic> jsonSerialization) {
    return RoomEvent(
      type: jsonSerialization['type'] as String,
      roomState: jsonSerialization['roomState'] as String,
      activeScene: jsonSerialization['activeScene'] == null
          ? null
          : _ibyictqa.Protocol().deserialize<_i9oj1yow.Scene>(
              jsonSerialization['activeScene'],
            ),
      scenes: jsonSerialization['scenes'] == null
          ? null
          : _ibyictqa.Protocol().deserialize<List<_i9oj1yow.Scene>>(
              jsonSerialization['scenes'],
            ),
      participantCount: jsonSerialization['participantCount'] as int?,
      alertMessage: jsonSerialization['alertMessage'] as String?,
      alertTranslations: jsonSerialization['alertTranslations'] == null
          ? null
          : _ibyictqa.Protocol().deserialize<Map<String, String>>(
              jsonSerialization['alertTranslations'],
            ),
      activePoll: jsonSerialization['activePoll'] == null
          ? null
          : _ibyictqa.Protocol().deserialize<_ibdmqsn3.PollSummary>(
              jsonSerialization['activePoll'],
            ),
      micQueue: jsonSerialization['micQueue'] == null
          ? null
          : _ibyictqa.Protocol().deserialize<List<_iu02lb2b.MicRequest>>(
              jsonSerialization['micQueue'],
            ),
      roomSummary: jsonSerialization['roomSummary'] == null
          ? null
          : _ibyictqa.Protocol().deserialize<_ia6v0hy3.RoomSummary>(
              jsonSerialization['roomSummary'],
            ),
      captionSpeaker: jsonSerialization['captionSpeaker'] as String?,
      captionText: jsonSerialization['captionText'] as String?,
      checkInToken: jsonSerialization['checkInToken'] as String?,
      checkInExpiresAt: jsonSerialization['checkInExpiresAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['checkInExpiresAt'],
            ),
      checkedInCount: jsonSerialization['checkedInCount'] as int?,
    );
  }

  String type;

  String roomState;

  _i9oj1yow.Scene? activeScene;

  List<_i9oj1yow.Scene>? scenes;

  int? participantCount;

  String? alertMessage;

  Map<String, String>? alertTranslations;

  _ibdmqsn3.PollSummary? activePoll;

  List<_iu02lb2b.MicRequest>? micQueue;

  _ia6v0hy3.RoomSummary? roomSummary;

  String? captionSpeaker;

  String? captionText;

  String? checkInToken;

  DateTime? checkInExpiresAt;

  int? checkedInCount;

  /// Returns a shallow copy of this [RoomEvent]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  RoomEvent copyWith({
    String? type,
    String? roomState,
    _i9oj1yow.Scene? activeScene = const _UndefinedRoomEvent$activeScene(),
    List<_i9oj1yow.Scene>? scenes = const _is.$UndefinedList<_i9oj1yow.Scene>(),
    int? participantCount,
    String? alertMessage,
    Map<String, String>? alertTranslations =
        const _is.$UndefinedMap<String, String>(),
    _ibdmqsn3.PollSummary? activePoll = const _UndefinedRoomEvent$activePoll(),
    List<_iu02lb2b.MicRequest>? micQueue =
        const _is.$UndefinedList<_iu02lb2b.MicRequest>(),
    _ia6v0hy3.RoomSummary? roomSummary =
        const _UndefinedRoomEvent$roomSummary(),
    String? captionSpeaker,
    String? captionText,
    String? checkInToken,
    DateTime? checkInExpiresAt = const _is.$UndefinedDateTime(),
    int? checkedInCount,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoomEvent',
      'type': type,
      'roomState': roomState,
      if (activeScene != null) 'activeScene': activeScene?.toJson(),
      if (scenes != null)
        'scenes': scenes?.toJson(valueToJson: (v) => v.toJson()),
      if (participantCount != null) 'participantCount': participantCount,
      if (alertMessage != null) 'alertMessage': alertMessage,
      if (alertTranslations != null)
        'alertTranslations': alertTranslations?.toJson(),
      if (activePoll != null) 'activePoll': activePoll?.toJson(),
      if (micQueue != null)
        'micQueue': micQueue?.toJson(valueToJson: (v) => v.toJson()),
      if (roomSummary != null) 'roomSummary': roomSummary?.toJson(),
      if (captionSpeaker != null) 'captionSpeaker': captionSpeaker,
      if (captionText != null) 'captionText': captionText,
      if (checkInToken != null) 'checkInToken': checkInToken,
      if (checkInExpiresAt != null)
        'checkInExpiresAt': checkInExpiresAt?.toJson(),
      if (checkedInCount != null) 'checkedInCount': checkedInCount,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RoomEvent',
      'type': type,
      'roomState': roomState,
      if (activeScene != null) 'activeScene': activeScene?.toJsonForProtocol(),
      if (scenes != null)
        'scenes': scenes?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (participantCount != null) 'participantCount': participantCount,
      if (alertMessage != null) 'alertMessage': alertMessage,
      if (alertTranslations != null)
        'alertTranslations': alertTranslations?.toJson(),
      if (activePoll != null) 'activePoll': activePoll?.toJsonForProtocol(),
      if (micQueue != null)
        'micQueue': micQueue?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (roomSummary != null) 'roomSummary': roomSummary?.toJsonForProtocol(),
      if (captionSpeaker != null) 'captionSpeaker': captionSpeaker,
      if (captionText != null) 'captionText': captionText,
      if (checkInToken != null) 'checkInToken': checkInToken,
      if (checkInExpiresAt != null)
        'checkInExpiresAt': checkInExpiresAt?.toJson(),
      if (checkedInCount != null) 'checkedInCount': checkedInCount,
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedRoomEvent$activeScene extends _is.UndefinedSentinel
    implements _i9oj1yow.Scene {
  const _UndefinedRoomEvent$activeScene();
}

class _UndefinedRoomEvent$activePoll extends _is.UndefinedSentinel
    implements _ibdmqsn3.PollSummary {
  const _UndefinedRoomEvent$activePoll();
}

class _UndefinedRoomEvent$roomSummary extends _is.UndefinedSentinel
    implements _ia6v0hy3.RoomSummary {
  const _UndefinedRoomEvent$roomSummary();
}

class _RoomEventImpl extends RoomEvent {
  _RoomEventImpl({
    required String type,
    required String roomState,
    _i9oj1yow.Scene? activeScene,
    List<_i9oj1yow.Scene>? scenes,
    int? participantCount,
    String? alertMessage,
    Map<String, String>? alertTranslations,
    _ibdmqsn3.PollSummary? activePoll,
    List<_iu02lb2b.MicRequest>? micQueue,
    _ia6v0hy3.RoomSummary? roomSummary,
    String? captionSpeaker,
    String? captionText,
    String? checkInToken,
    DateTime? checkInExpiresAt,
    int? checkedInCount,
  }) : super._(
         type: type,
         roomState: roomState,
         activeScene: activeScene,
         scenes: scenes,
         participantCount: participantCount,
         alertMessage: alertMessage,
         alertTranslations: alertTranslations,
         activePoll: activePoll,
         micQueue: micQueue,
         roomSummary: roomSummary,
         captionSpeaker: captionSpeaker,
         captionText: captionText,
         checkInToken: checkInToken,
         checkInExpiresAt: checkInExpiresAt,
         checkedInCount: checkedInCount,
       );

  /// Returns a shallow copy of this [RoomEvent]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  RoomEvent copyWith({
    String? type,
    String? roomState,
    _i9oj1yow.Scene? activeScene = const _UndefinedRoomEvent$activeScene(),
    List<_i9oj1yow.Scene>? scenes = const _is.$UndefinedList<_i9oj1yow.Scene>(),
    Object? participantCount = _Undefined,
    Object? alertMessage = _Undefined,
    Map<String, String>? alertTranslations =
        const _is.$UndefinedMap<String, String>(),
    _ibdmqsn3.PollSummary? activePoll = const _UndefinedRoomEvent$activePoll(),
    List<_iu02lb2b.MicRequest>? micQueue =
        const _is.$UndefinedList<_iu02lb2b.MicRequest>(),
    _ia6v0hy3.RoomSummary? roomSummary =
        const _UndefinedRoomEvent$roomSummary(),
    Object? captionSpeaker = _Undefined,
    Object? captionText = _Undefined,
    Object? checkInToken = _Undefined,
    DateTime? checkInExpiresAt = const _is.$UndefinedDateTime(),
    Object? checkedInCount = _Undefined,
  }) {
    return RoomEvent(
      type: type ?? this.type,
      roomState: roomState ?? this.roomState,
      activeScene: activeScene is _is.UndefinedSentinel
          ? this.activeScene?.copyWith()
          : activeScene,
      scenes: scenes is _is.UndefinedSentinel
          ? this.scenes?.map((e0) => e0.copyWith()).toList()
          : scenes,
      participantCount: participantCount is int?
          ? participantCount
          : this.participantCount,
      alertMessage: alertMessage is String? ? alertMessage : this.alertMessage,
      alertTranslations: alertTranslations is _is.UndefinedSentinel
          ? this.alertTranslations?.map(
              (
                key0,
                value0,
              ) => MapEntry(
                key0,
                value0,
              ),
            )
          : alertTranslations,
      activePoll: activePoll is _is.UndefinedSentinel
          ? this.activePoll?.copyWith()
          : activePoll,
      micQueue: micQueue is _is.UndefinedSentinel
          ? this.micQueue?.map((e0) => e0.copyWith()).toList()
          : micQueue,
      roomSummary: roomSummary is _is.UndefinedSentinel
          ? this.roomSummary?.copyWith()
          : roomSummary,
      captionSpeaker: captionSpeaker is String?
          ? captionSpeaker
          : this.captionSpeaker,
      captionText: captionText is String? ? captionText : this.captionText,
      checkInToken: checkInToken is String? ? checkInToken : this.checkInToken,
      checkInExpiresAt: checkInExpiresAt is _is.UndefinedSentinel
          ? this.checkInExpiresAt
          : checkInExpiresAt,
      checkedInCount: checkedInCount is int?
          ? checkedInCount
          : this.checkedInCount,
    );
  }
}
