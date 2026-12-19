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
import 'package:keynote_client/src/protocol/protocol.dart' as _i5l1sp4x;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'mic_request.dart' as _iu02lb2b;
import 'poll_summary.dart' as _ibdmqsn3;

abstract class RoomSummary
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RoomSummary._({
    required this.roomTitle,
    required this.joinCode,
    required this.totalParticipants,
    required this.polls,
    required this.questionsAnswered,
    required this.endedAt,
  });

  factory RoomSummary({
    required String roomTitle,
    required String joinCode,
    required int totalParticipants,
    required List<_ibdmqsn3.PollSummary> polls,
    required List<_iu02lb2b.MicRequest> questionsAnswered,
    required DateTime endedAt,
  }) = _RoomSummaryImpl;

  factory RoomSummary.fromJson(Map<String, dynamic> jsonSerialization) {
    return RoomSummary(
      roomTitle: jsonSerialization['roomTitle'] as String,
      joinCode: jsonSerialization['joinCode'] as String,
      totalParticipants: jsonSerialization['totalParticipants'] as int,
      polls: _i5l1sp4x.Protocol().deserialize<List<_ibdmqsn3.PollSummary>>(
        jsonSerialization['polls'],
      ),
      questionsAnswered: _i5l1sp4x.Protocol()
          .deserialize<List<_iu02lb2b.MicRequest>>(
            jsonSerialization['questionsAnswered'],
          ),
      endedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['endedAt'],
      ),
    );
  }

  String roomTitle;

  String joinCode;

  int totalParticipants;

  List<_ibdmqsn3.PollSummary> polls;

  List<_iu02lb2b.MicRequest> questionsAnswered;

  DateTime endedAt;

  /// Returns a shallow copy of this [RoomSummary]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RoomSummary copyWith({
    String? roomTitle,
    String? joinCode,
    int? totalParticipants,
    List<_ibdmqsn3.PollSummary>? polls,
    List<_iu02lb2b.MicRequest>? questionsAnswered,
    DateTime? endedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoomSummary',
      'roomTitle': roomTitle,
      'joinCode': joinCode,
      'totalParticipants': totalParticipants,
      'polls': polls.toJson(valueToJson: (v) => v.toJson()),
      'questionsAnswered': questionsAnswered.toJson(
        valueToJson: (v) => v.toJson(),
      ),
      'endedAt': endedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RoomSummary',
      'roomTitle': roomTitle,
      'joinCode': joinCode,
      'totalParticipants': totalParticipants,
      'polls': polls.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'questionsAnswered': questionsAnswered.toJson(
        valueToJson: (v) => v.toJsonForProtocol(),
      ),
      'endedAt': endedAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _RoomSummaryImpl extends RoomSummary {
  _RoomSummaryImpl({
    required String roomTitle,
    required String joinCode,
    required int totalParticipants,
    required List<_ibdmqsn3.PollSummary> polls,
    required List<_iu02lb2b.MicRequest> questionsAnswered,
    required DateTime endedAt,
  }) : super._(
         roomTitle: roomTitle,
         joinCode: joinCode,
         totalParticipants: totalParticipants,
         polls: polls,
         questionsAnswered: questionsAnswered,
         endedAt: endedAt,
       );

  /// Returns a shallow copy of this [RoomSummary]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RoomSummary copyWith({
    String? roomTitle,
    String? joinCode,
    int? totalParticipants,
    List<_ibdmqsn3.PollSummary>? polls,
    List<_iu02lb2b.MicRequest>? questionsAnswered,
    DateTime? endedAt,
  }) {
    return RoomSummary(
      roomTitle: roomTitle ?? this.roomTitle,
      joinCode: joinCode ?? this.joinCode,
      totalParticipants: totalParticipants ?? this.totalParticipants,
      polls: polls ?? this.polls.map((e0) => e0.copyWith()).toList(),
      questionsAnswered:
          questionsAnswered ??
          this.questionsAnswered.map((e0) => e0.copyWith()).toList(),
      endedAt: endedAt ?? this.endedAt,
    );
  }
}
