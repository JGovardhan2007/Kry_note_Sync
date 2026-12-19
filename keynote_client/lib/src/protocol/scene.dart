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

abstract class Scene
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Scene._({
    this.id,
    required this.roomId,
    required this.type,
    required this.title,
    required this.body,
    required this.sortOrder,
  });

  factory Scene({
    int? id,
    required int roomId,
    required String type,
    required String title,
    required String body,
    required int sortOrder,
  }) = _SceneImpl;

  factory Scene.fromJson(Map<String, dynamic> jsonSerialization) {
    return Scene(
      id: jsonSerialization['id'] as int?,
      roomId: jsonSerialization['roomId'] as int,
      type: jsonSerialization['type'] as String,
      title: jsonSerialization['title'] as String,
      body: jsonSerialization['body'] as String,
      sortOrder: jsonSerialization['sortOrder'] as int,
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int roomId;

  String type;

  String title;

  String body;

  int sortOrder;

  /// Returns a shallow copy of this [Scene]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Scene copyWith({
    int? id,
    int? roomId,
    String? type,
    String? title,
    String? body,
    int? sortOrder,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Scene',
      if (id != null) 'id': id,
      'roomId': roomId,
      'type': type,
      'title': title,
      'body': body,
      'sortOrder': sortOrder,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Scene',
      if (id != null) 'id': id,
      'roomId': roomId,
      'type': type,
      'title': title,
      'body': body,
      'sortOrder': sortOrder,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SceneImpl extends Scene {
  _SceneImpl({
    int? id,
    required int roomId,
    required String type,
    required String title,
    required String body,
    required int sortOrder,
  }) : super._(
         id: id,
         roomId: roomId,
         type: type,
         title: title,
         body: body,
         sortOrder: sortOrder,
       );

  /// Returns a shallow copy of this [Scene]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Scene copyWith({
    Object? id = _Undefined,
    int? roomId,
    String? type,
    String? title,
    String? body,
    int? sortOrder,
  }) {
    return Scene(
      id: id is int? ? id : this.id,
      roomId: roomId ?? this.roomId,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}
