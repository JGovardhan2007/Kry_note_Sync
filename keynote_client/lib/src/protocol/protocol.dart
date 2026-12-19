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
import 'package:keynote_client/src/protocol/participant.dart' as _ijolsohe;
import 'package:keynote_client/src/protocol/room_preview.dart' as _iyn7r0k1;
import 'package:keynote_client/src/protocol/scene.dart' as _i6lcwwlq;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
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
export 'client.dart';

class Protocol extends _isc.SerializationManager
    implements _isc.ProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _isc.ProtocolDeserialization get deserializationMetadata =>
      _isc.ProtocolDeserialization.cached(
        this,
        types: const [
          _isc.getType<_izw8z7ou.Greeting>,
          _isc.getType<_iu02lb2b.MicRequest>,
          _isc.getType<_ih83ei55.Participant>,
          _isc.getType<_i51ut19l.Poll>,
          _isc.getType<_ibdmqsn3.PollSummary>,
          _isc.getType<_iuz11b9q.PollVote>,
          _isc.getType<_ieflxecy.Room>,
          _isc.getType<_iruib8ha.RoomEvent>,
          _isc.getType<_izjkwir9.RoomException>,
          _isc.getType<_ijef8gpw.RoomJoinResult>,
          _isc.getType<_i8adpxw9.RoomPreview>,
          _isc.getType<_ia6v0hy3.RoomSummary>,
          _isc.getType<_i9oj1yow.Scene>,
          _isc.getType<_i2a1tmck.VoiceChunk>,
          _isc.getType<_izw8z7ou.Greeting?>,
          _isc.getType<_iu02lb2b.MicRequest?>,
          _isc.getType<_ih83ei55.Participant?>,
          _isc.getType<_i51ut19l.Poll?>,
          _isc.getType<_ibdmqsn3.PollSummary?>,
          _isc.getType<_iuz11b9q.PollVote?>,
          _isc.getType<_ieflxecy.Room?>,
          _isc.getType<_iruib8ha.RoomEvent?>,
          _isc.getType<_izjkwir9.RoomException?>,
          _isc.getType<_ijef8gpw.RoomJoinResult?>,
          _isc.getType<_i8adpxw9.RoomPreview?>,
          _isc.getType<_ia6v0hy3.RoomSummary?>,
          _isc.getType<_i9oj1yow.Scene?>,
          _isc.getType<_i2a1tmck.VoiceChunk?>,
          _isc.getType<List<String>>,
          _isc.getType<List<int>>,
          _isc.getType<List<_i9oj1yow.Scene>>,
          _isc.getType<List<_i9oj1yow.Scene>?>,
          _isc.getType<Map<String, String>>,
          _isc.getType<Map<String, String>?>,
          _isc.getType<List<_iu02lb2b.MicRequest>>,
          _isc.getType<List<_iu02lb2b.MicRequest>?>,
          _isc.getType<List<_ibdmqsn3.PollSummary>>,
          _isc.getType<List<String>>,
          _isc.getType<List<_iyn7r0k1.RoomPreview>>,
          _isc.getType<List<_i6lcwwlq.Scene>>,
          _isc.getType<List<int>>,
          _isc.getType<List<_ijolsohe.Participant>>,
        ],
        modules: const [
          _iaic.Protocol.new,
          _iacc.Protocol.new,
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

  static String? getClassNameFromObjectJson(dynamic data) =>
      _isc.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _isc.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _isc.DeserializationClassNameNotFoundException catch (_) {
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
    if (t == _isc.getType<_izw8z7ou.Greeting?>()) {
      return (data != null ? _izw8z7ou.Greeting.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iu02lb2b.MicRequest?>()) {
      return (data != null ? _iu02lb2b.MicRequest.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ih83ei55.Participant?>()) {
      return (data != null ? _ih83ei55.Participant.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i51ut19l.Poll?>()) {
      return (data != null ? _i51ut19l.Poll.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ibdmqsn3.PollSummary?>()) {
      return (data != null ? _ibdmqsn3.PollSummary.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iuz11b9q.PollVote?>()) {
      return (data != null ? _iuz11b9q.PollVote.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ieflxecy.Room?>()) {
      return (data != null ? _ieflxecy.Room.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iruib8ha.RoomEvent?>()) {
      return (data != null ? _iruib8ha.RoomEvent.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_izjkwir9.RoomException?>()) {
      return (data != null ? _izjkwir9.RoomException.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ijef8gpw.RoomJoinResult?>()) {
      return (data != null ? _ijef8gpw.RoomJoinResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i8adpxw9.RoomPreview?>()) {
      return (data != null ? _i8adpxw9.RoomPreview.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ia6v0hy3.RoomSummary?>()) {
      return (data != null ? _ia6v0hy3.RoomSummary.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i9oj1yow.Scene?>()) {
      return (data != null ? _i9oj1yow.Scene.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i2a1tmck.VoiceChunk?>()) {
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
    if (t == _isc.getType<List<_i9oj1yow.Scene>?>()) {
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
    if (t == _isc.getType<Map<String, String>?>()) {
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
    if (t == _isc.getType<List<_iu02lb2b.MicRequest>?>()) {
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
    if (t == List<_iyn7r0k1.RoomPreview>) {
      return (data as List)
              .map((e) => deserialize<_iyn7r0k1.RoomPreview>(e))
              .toList()
          as T;
    }
    if (t == List<_i6lcwwlq.Scene>) {
      return (data as List).map((e) => deserialize<_i6lcwwlq.Scene>(e)).toList()
          as T;
    }
    if (t == List<int>) {
      return (data as List).map((e) => deserialize<int>(e)).toList() as T;
    }
    if (t == List<_ijolsohe.Participant>) {
      return (data as List)
              .map((e) => deserialize<_ijolsohe.Participant>(e))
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
      } on _isc.DeserializationTypeNotFoundException catch (_) {}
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
    className = _iaic.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _iacc.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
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
      return _iaic.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacc.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _iaic.Protocol().registerHostProtocol('keynote', this);
    _iacc.Protocol().registerHostProtocol('keynote', this);
  }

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
      return _iaic.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacc.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
