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

abstract class PollSummary
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PollSummary._({
    required this.pollId,
    required this.roomId,
    required this.question,
    required this.options,
    required this.counts,
    required this.totalVotes,
    required this.isOpen,
    this.myVoteIndex,
  });

  factory PollSummary({
    required int pollId,
    required int roomId,
    required String question,
    required List<String> options,
    required List<int> counts,
    required int totalVotes,
    required bool isOpen,
    int? myVoteIndex,
  }) = _PollSummaryImpl;

  factory PollSummary.fromJson(Map<String, dynamic> jsonSerialization) {
    return PollSummary(
      pollId: jsonSerialization['pollId'] as int,
      roomId: jsonSerialization['roomId'] as int,
      question: jsonSerialization['question'] as String,
      options: _i5l1sp4x.Protocol().deserialize<List<String>>(
        jsonSerialization['options'],
      ),
      counts: _i5l1sp4x.Protocol().deserialize<List<int>>(
        jsonSerialization['counts'],
      ),
      totalVotes: jsonSerialization['totalVotes'] as int,
      isOpen: _isc.BoolJsonExtension.fromJson(jsonSerialization['isOpen']),
      myVoteIndex: jsonSerialization['myVoteIndex'] as int?,
    );
  }

  int pollId;

  int roomId;

  String question;

  List<String> options;

  List<int> counts;

  int totalVotes;

  bool isOpen;

  int? myVoteIndex;

  /// Returns a shallow copy of this [PollSummary]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PollSummary copyWith({
    int? pollId,
    int? roomId,
    String? question,
    List<String>? options,
    List<int>? counts,
    int? totalVotes,
    bool? isOpen,
    int? myVoteIndex,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PollSummary',
      'pollId': pollId,
      'roomId': roomId,
      'question': question,
      'options': options.toJson(),
      'counts': counts.toJson(),
      'totalVotes': totalVotes,
      'isOpen': isOpen,
      if (myVoteIndex != null) 'myVoteIndex': myVoteIndex,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PollSummary',
      'pollId': pollId,
      'roomId': roomId,
      'question': question,
      'options': options.toJson(),
      'counts': counts.toJson(),
      'totalVotes': totalVotes,
      'isOpen': isOpen,
      if (myVoteIndex != null) 'myVoteIndex': myVoteIndex,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PollSummaryImpl extends PollSummary {
  _PollSummaryImpl({
    required int pollId,
    required int roomId,
    required String question,
    required List<String> options,
    required List<int> counts,
    required int totalVotes,
    required bool isOpen,
    int? myVoteIndex,
  }) : super._(
         pollId: pollId,
         roomId: roomId,
         question: question,
         options: options,
         counts: counts,
         totalVotes: totalVotes,
         isOpen: isOpen,
         myVoteIndex: myVoteIndex,
       );

  /// Returns a shallow copy of this [PollSummary]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PollSummary copyWith({
    int? pollId,
    int? roomId,
    String? question,
    List<String>? options,
    List<int>? counts,
    int? totalVotes,
    bool? isOpen,
    Object? myVoteIndex = _Undefined,
  }) {
    return PollSummary(
      pollId: pollId ?? this.pollId,
      roomId: roomId ?? this.roomId,
      question: question ?? this.question,
      options: options ?? this.options.map((e0) => e0).toList(),
      counts: counts ?? this.counts.map((e0) => e0).toList(),
      totalVotes: totalVotes ?? this.totalVotes,
      isOpen: isOpen ?? this.isOpen,
      myVoteIndex: myVoteIndex is int? ? myVoteIndex : this.myVoteIndex,
    );
  }
}
