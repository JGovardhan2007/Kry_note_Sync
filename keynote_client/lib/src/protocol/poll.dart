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

abstract class Poll
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Poll._({
    this.id,
    required this.roomId,
    required this.question,
    required this.optionsJson,
    bool? isOpen,
    DateTime? createdAt,
  }) : isOpen = isOpen ?? true,
       createdAt = createdAt ?? DateTime.now();

  factory Poll({
    int? id,
    required int roomId,
    required String question,
    required String optionsJson,
    bool? isOpen,
    DateTime? createdAt,
  }) = _PollImpl;

  factory Poll.fromJson(Map<String, dynamic> jsonSerialization) {
    return Poll(
      id: jsonSerialization['id'] as int?,
      roomId: jsonSerialization['roomId'] as int,
      question: jsonSerialization['question'] as String,
      optionsJson: jsonSerialization['optionsJson'] as String,
      isOpen: jsonSerialization['isOpen'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['isOpen']),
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

  String question;

  String optionsJson;

  bool isOpen;

  DateTime createdAt;

  /// Returns a shallow copy of this [Poll]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Poll copyWith({
    int? id,
    int? roomId,
    String? question,
    String? optionsJson,
    bool? isOpen,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Poll',
      if (id != null) 'id': id,
      'roomId': roomId,
      'question': question,
      'optionsJson': optionsJson,
      'isOpen': isOpen,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Poll',
      if (id != null) 'id': id,
      'roomId': roomId,
      'question': question,
      'optionsJson': optionsJson,
      'isOpen': isOpen,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PollImpl extends Poll {
  _PollImpl({
    int? id,
    required int roomId,
    required String question,
    required String optionsJson,
    bool? isOpen,
    DateTime? createdAt,
  }) : super._(
         id: id,
         roomId: roomId,
         question: question,
         optionsJson: optionsJson,
         isOpen: isOpen,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [Poll]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Poll copyWith({
    Object? id = _Undefined,
    int? roomId,
    String? question,
    String? optionsJson,
    bool? isOpen,
    DateTime? createdAt,
  }) {
    return Poll(
      id: id is int? ? id : this.id,
      roomId: roomId ?? this.roomId,
      question: question ?? this.question,
      optionsJson: optionsJson ?? this.optionsJson,
      isOpen: isOpen ?? this.isOpen,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
