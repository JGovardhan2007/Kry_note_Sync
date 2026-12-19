/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:keynote_server/src/generated/participant.dart' as _i17uo2of;
import 'package:keynote_server/src/generated/room_preview.dart' as _igy1n8m0;
import 'package:keynote_server/src/generated/scene.dart' as _i09at1lx;
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import 'greetings/greeting.dart' as _izw8z7ou;
import 'mic_request.dart' as _iu02lb2b;
import 'participant.dart' as _ih83ei55;
import 'poll.dart' as _i51ut19l;
import 'poll_summary.dart' as _ibdmqsn3;
import 'poll_vote.dart' as _iuz11b9q;
import 'room.dart' as _ieflxecy;
import 'room_event.dart' as _iruib8ha;
import 'room_exception.dart' as _izjkwir9;
import 'room_join_result.dart' as _ijef8gpw;
import 'room_preview.dart' as _i8adpxw9;
import 'room_summary.dart' as _ia6v0hy3;
import 'scene.dart' as _i9oj1yow;
import 'voice_chunk.dart' as _i2a1tmck;
export 'greetings/greeting.dart';
export 'mic_request.dart';
export 'participant.dart';
export 'poll.dart';
export 'poll_summary.dart';
export 'poll_vote.dart';
export 'room.dart';
export 'room_event.dart';
export 'room_exception.dart';
export 'room_join_result.dart';
export 'room_preview.dart';
export 'room_summary.dart';
export 'scene.dart';
export 'voice_chunk.dart';

class Protocol extends _is.DatabaseSerializationManager
    implements _is.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _is.ProtocolDeserialization get deserializationMetadata =>
      _is.ProtocolDeserialization.cached(
        this,
        types: const [
          _is.getType<_izw8z7ou.Greeting>,
          _is.getType<_iu02lb2b.MicRequest>,
          _is.getType<_ih83ei55.Participant>,
          _is.getType<_i51ut19l.Poll>,
          _is.getType<_ibdmqsn3.PollSummary>,
          _is.getType<_iuz11b9q.PollVote>,
          _is.getType<_ieflxecy.Room>,
          _is.getType<_iruib8ha.RoomEvent>,
          _is.getType<_izjkwir9.RoomException>,
          _is.getType<_ijef8gpw.RoomJoinResult>,
          _is.getType<_i8adpxw9.RoomPreview>,
          _is.getType<_ia6v0hy3.RoomSummary>,
          _is.getType<_i9oj1yow.Scene>,
          _is.getType<_i2a1tmck.VoiceChunk>,
          _is.getType<_izw8z7ou.Greeting?>,
          _is.getType<_iu02lb2b.MicRequest?>,
          _is.getType<_ih83ei55.Participant?>,
          _is.getType<_i51ut19l.Poll?>,
          _is.getType<_ibdmqsn3.PollSummary?>,
          _is.getType<_iuz11b9q.PollVote?>,
          _is.getType<_ieflxecy.Room?>,
          _is.getType<_iruib8ha.RoomEvent?>,
          _is.getType<_izjkwir9.RoomException?>,
          _is.getType<_ijef8gpw.RoomJoinResult?>,
          _is.getType<_i8adpxw9.RoomPreview?>,
          _is.getType<_ia6v0hy3.RoomSummary?>,
          _is.getType<_i9oj1yow.Scene?>,
          _is.getType<_i2a1tmck.VoiceChunk?>,
          _is.getType<List<String>>,
          _is.getType<List<int>>,
          _is.getType<List<_i9oj1yow.Scene>>,
          _is.getType<List<_i9oj1yow.Scene>?>,
          _is.getType<Map<String, String>>,
          _is.getType<Map<String, String>?>,
          _is.getType<List<_iu02lb2b.MicRequest>>,
          _is.getType<List<_iu02lb2b.MicRequest>?>,
          _is.getType<List<_ibdmqsn3.PollSummary>>,
          _is.getType<List<String>>,
          _is.getType<List<_igy1n8m0.RoomPreview>>,
          _is.getType<List<_i09at1lx.Scene>>,
          _is.getType<List<int>>,
          _is.getType<List<_i17uo2of.Participant>>,
        ],
        modules: const [
          _iais.Protocol.new,
          _iacs.Protocol.new,
          _isp.Protocol.new,
        ],
        classNames: const [
          'Greeting',
          'MicRequest',
          'Participant',
          'Poll',
          'PollSummary',
          'PollVote',
          'Room',
          'RoomEvent',
          'RoomException',
          'RoomJoinResult',
          'RoomPreview',
          'RoomSummary',
          'Scene',
          'VoiceChunk',
        ],
      );

  static List<_isp.TableDefinition> get targetTableDefinitions => [
    ..._ownTableDefinitions,
    ..._iais.Protocol().getOwnTableDefinitions(),
    ..._iacs.Protocol().getOwnTableDefinitions(),
    ..._isp.Protocol.targetTableDefinitions,
  ];

  static List<_isp.TableDefinition> get _ownTableDefinitions => [
    _isp.TableDefinition(
      name: 'mic_requests',
      dartName: 'MicRequest',
      schema: 'public',
      module: 'keynote',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'roomId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'participantId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'nickname',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'topic',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'mic_requests_fk_0',
          columns: ['roomId'],
          referenceTable: 'rooms',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'mic_requests_fk_1',
          columns: ['participantId'],
          referenceTable: 'participants',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'mic_requests_room_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'roomId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'participants',
      dartName: 'Participant',
      schema: 'public',
      module: 'keynote',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'roomId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'nickname',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'sessionToken',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'role',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'preferredLanguage',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'en\'',
        ),
        _isp.ColumnDefinition(
          name: 'checkedInAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'joinedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'participants_fk_0',
          columns: ['roomId'],
          referenceTable: 'rooms',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'participants_room_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'roomId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'participants_token_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sessionToken',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'poll_votes',
      dartName: 'PollVote',
      schema: 'public',
      module: 'keynote',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'pollId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'participantId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'optionIndex',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'poll_votes_fk_0',
          columns: ['pollId'],
          referenceTable: 'polls',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'poll_votes_fk_1',
          columns: ['participantId'],
          referenceTable: 'participants',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'poll_votes_unique_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'pollId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'participantId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'polls',
      dartName: 'Poll',
      schema: 'public',
      module: 'keynote',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'roomId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'question',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'optionsJson',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'isOpen',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'true',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'polls_fk_0',
          columns: ['roomId'],
          referenceTable: 'rooms',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'polls_room_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'roomId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'rooms',
      dartName: 'Room',
      schema: 'public',
      module: 'keynote',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'joinCode',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'title',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'state',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'waiting\'',
        ),
        _isp.ColumnDefinition(
          name: 'hostToken',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'activeSceneId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'parentRoomCode',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'checkInToken',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'checkInExpiresAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'endedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'rooms_join_code_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'joinCode',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'scenes',
      dartName: 'Scene',
      schema: 'public',
      module: 'keynote',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'roomId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'type',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'title',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'body',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'sortOrder',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'scenes_fk_0',
          columns: ['roomId'],
          referenceTable: 'rooms',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'scenes_room_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'roomId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
  ];

  static String? getClassNameFromObjectJson(dynamic data) =>
      _is.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _is.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _is.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _izw8z7ou.Greeting) {
      return _izw8z7ou.Greeting.fromJson(data) as T;
    }
    if (t == _iu02lb2b.MicRequest) {
      return _iu02lb2b.MicRequest.fromJson(data) as T;
    }
    if (t == _ih83ei55.Participant) {
      return _ih83ei55.Participant.fromJson(data) as T;
    }
    if (t == _i51ut19l.Poll) {
      return _i51ut19l.Poll.fromJson(data) as T;
    }
    if (t == _ibdmqsn3.PollSummary) {
      return _ibdmqsn3.PollSummary.fromJson(data) as T;
    }
    if (t == _iuz11b9q.PollVote) {
      return _iuz11b9q.PollVote.fromJson(data) as T;
    }
    if (t == _ieflxecy.Room) {
      return _ieflxecy.Room.fromJson(data) as T;
    }
    if (t == _iruib8ha.RoomEvent) {
      return _iruib8ha.RoomEvent.fromJson(data) as T;
    }
    if (t == _izjkwir9.RoomException) {
      return _izjkwir9.RoomException.fromJson(data) as T;
    }
    if (t == _ijef8gpw.RoomJoinResult) {
      return _ijef8gpw.RoomJoinResult.fromJson(data) as T;
    }
    if (t == _i8adpxw9.RoomPreview) {
      return _i8adpxw9.RoomPreview.fromJson(data) as T;
    }
    if (t == _ia6v0hy3.RoomSummary) {
      return _ia6v0hy3.RoomSummary.fromJson(data) as T;
    }
    if (t == _i9oj1yow.Scene) {
      return _i9oj1yow.Scene.fromJson(data) as T;
    }
    if (t == _i2a1tmck.VoiceChunk) {
      return _i2a1tmck.VoiceChunk.fromJson(data) as T;
    }
    if (t == _is.getType<_izw8z7ou.Greeting?>()) {
      return (data != null ? _izw8z7ou.Greeting.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iu02lb2b.MicRequest?>()) {
      return (data != null ? _iu02lb2b.MicRequest.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ih83ei55.Participant?>()) {
      return (data != null ? _ih83ei55.Participant.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i51ut19l.Poll?>()) {
      return (data != null ? _i51ut19l.Poll.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ibdmqsn3.PollSummary?>()) {
      return (data != null ? _ibdmqsn3.PollSummary.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iuz11b9q.PollVote?>()) {
      return (data != null ? _iuz11b9q.PollVote.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ieflxecy.Room?>()) {
      return (data != null ? _ieflxecy.Room.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iruib8ha.RoomEvent?>()) {
      return (data != null ? _iruib8ha.RoomEvent.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_izjkwir9.RoomException?>()) {
      return (data != null ? _izjkwir9.RoomException.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ijef8gpw.RoomJoinResult?>()) {
      return (data != null ? _ijef8gpw.RoomJoinResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i8adpxw9.RoomPreview?>()) {
      return (data != null ? _i8adpxw9.RoomPreview.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ia6v0hy3.RoomSummary?>()) {
      return (data != null ? _ia6v0hy3.RoomSummary.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i9oj1yow.Scene?>()) {
      return (data != null ? _i9oj1yow.Scene.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i2a1tmck.VoiceChunk?>()) {
      return (data != null ? _i2a1tmck.VoiceChunk.fromJson(data) : null) as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == List<int>) {
      return (data as List).map((e) => deserialize<int>(e)).toList() as T;
    }
    if (t == List<_i9oj1yow.Scene>) {
      return (data as List).map((e) => deserialize<_i9oj1yow.Scene>(e)).toList()
          as T;
    }
    if (t == _is.getType<List<_i9oj1yow.Scene>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_i9oj1yow.Scene>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == Map<String, String>) {
      return (data as Map).map(
            (k, v) => MapEntry(deserialize<String>(k), deserialize<String>(v)),
          )
          as T;
    }
    if (t == _is.getType<Map<String, String>?>()) {
      return (data != null
              ? (data as Map).map(
                  (k, v) =>
                      MapEntry(deserialize<String>(k), deserialize<String>(v)),
                )
              : null)
          as T;
    }
    if (t == List<_iu02lb2b.MicRequest>) {
      return (data as List)
              .map((e) => deserialize<_iu02lb2b.MicRequest>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_iu02lb2b.MicRequest>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_iu02lb2b.MicRequest>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_ibdmqsn3.PollSummary>) {
      return (data as List)
              .map((e) => deserialize<_ibdmqsn3.PollSummary>(e))
              .toList()
          as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == List<_igy1n8m0.RoomPreview>) {
      return (data as List)
              .map((e) => deserialize<_igy1n8m0.RoomPreview>(e))
              .toList()
          as T;
    }
    if (t == List<_i09at1lx.Scene>) {
      return (data as List).map((e) => deserialize<_i09at1lx.Scene>(e)).toList()
          as T;
    }
    if (t == List<int>) {
      return (data as List).map((e) => deserialize<int>(e)).toList() as T;
    }
    if (t == List<_i17uo2of.Participant>) {
      return (data as List)
              .map((e) => deserialize<_i17uo2of.Participant>(e))
              .toList()
          as T;
    }
    final modules = deserializationMetadata.modulesForDeserialization(
      t,
      className: rawDataClassName,
    );
    for (final module in modules) {
      try {
        return module.deserialize<T>(data, t);
      } on _is.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _izw8z7ou.Greeting => 'Greeting',
      _iu02lb2b.MicRequest => 'MicRequest',
      _ih83ei55.Participant => 'Participant',
      _i51ut19l.Poll => 'Poll',
      _ibdmqsn3.PollSummary => 'PollSummary',
      _iuz11b9q.PollVote => 'PollVote',
      _ieflxecy.Room => 'Room',
      _iruib8ha.RoomEvent => 'RoomEvent',
      _izjkwir9.RoomException => 'RoomException',
      _ijef8gpw.RoomJoinResult => 'RoomJoinResult',
      _i8adpxw9.RoomPreview => 'RoomPreview',
      _ia6v0hy3.RoomSummary => 'RoomSummary',
      _i9oj1yow.Scene => 'Scene',
      _i2a1tmck.VoiceChunk => 'VoiceChunk',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst('keynote.', '');
    }

    switch (data) {
      case _izw8z7ou.Greeting():
        return 'Greeting';
      case _iu02lb2b.MicRequest():
        return 'MicRequest';
      case _ih83ei55.Participant():
        return 'Participant';
      case _i51ut19l.Poll():
        return 'Poll';
      case _ibdmqsn3.PollSummary():
        return 'PollSummary';
      case _iuz11b9q.PollVote():
        return 'PollVote';
      case _ieflxecy.Room():
        return 'Room';
      case _iruib8ha.RoomEvent():
        return 'RoomEvent';
      case _izjkwir9.RoomException():
        return 'RoomException';
      case _ijef8gpw.RoomJoinResult():
        return 'RoomJoinResult';
      case _i8adpxw9.RoomPreview():
        return 'RoomPreview';
      case _ia6v0hy3.RoomSummary():
        return 'RoomSummary';
      case _i9oj1yow.Scene():
        return 'Scene';
      case _i2a1tmck.VoiceChunk():
        return 'VoiceChunk';
    }
    className = _iais.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _iacs.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
    }
    className = _isp.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod.$className';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'Greeting') {
      return deserialize<_izw8z7ou.Greeting>(data['data']);
    }
    if (dataClassName == 'MicRequest') {
      return deserialize<_iu02lb2b.MicRequest>(data['data']);
    }
    if (dataClassName == 'Participant') {
      return deserialize<_ih83ei55.Participant>(data['data']);
    }
    if (dataClassName == 'Poll') {
      return deserialize<_i51ut19l.Poll>(data['data']);
    }
    if (dataClassName == 'PollSummary') {
      return deserialize<_ibdmqsn3.PollSummary>(data['data']);
    }
    if (dataClassName == 'PollVote') {
      return deserialize<_iuz11b9q.PollVote>(data['data']);
    }
    if (dataClassName == 'Room') {
      return deserialize<_ieflxecy.Room>(data['data']);
    }
    if (dataClassName == 'RoomEvent') {
      return deserialize<_iruib8ha.RoomEvent>(data['data']);
    }
    if (dataClassName == 'RoomException') {
      return deserialize<_izjkwir9.RoomException>(data['data']);
    }
    if (dataClassName == 'RoomJoinResult') {
      return deserialize<_ijef8gpw.RoomJoinResult>(data['data']);
    }
    if (dataClassName == 'RoomPreview') {
      return deserialize<_i8adpxw9.RoomPreview>(data['data']);
    }
    if (dataClassName == 'RoomSummary') {
      return deserialize<_ia6v0hy3.RoomSummary>(data['data']);
    }
    if (dataClassName == 'Scene') {
      return deserialize<_i9oj1yow.Scene>(data['data']);
    }
    if (dataClassName == 'VoiceChunk') {
      return deserialize<_i2a1tmck.VoiceChunk>(data['data']);
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      return _iais.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacs.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    if (dataClassName.startsWith('serverpod.')) {
      return _isp.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(10),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _iais.Protocol().registerHostProtocol('keynote', this);
    _iacs.Protocol().registerHostProtocol('keynote', this);
  }

  @override
  _is.Table? getTableForType(Type t) {
    {
      var table = _iais.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _iacs.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _isp.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    switch (t) {
      case _iu02lb2b.MicRequest:
        return _iu02lb2b.MicRequest.t;
      case _ih83ei55.Participant:
        return _ih83ei55.Participant.t;
      case _i51ut19l.Poll:
        return _i51ut19l.Poll.t;
      case _iuz11b9q.PollVote:
        return _iuz11b9q.PollVote.t;
      case _ieflxecy.Room:
        return _ieflxecy.Room.t;
      case _i9oj1yow.Scene:
        return _i9oj1yow.Scene.t;
    }
    return null;
  }

  @override
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isp.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

  @override
  String getModuleName() => 'keynote';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    try {
      return _iais.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacs.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
