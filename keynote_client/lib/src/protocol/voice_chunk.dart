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
import 'dart:typed_data' as _idt;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

abstract class VoiceChunk
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  VoiceChunk._({
    required this.roomId,
    required this.micRequestId,
    required this.senderNickname,
    required this.audioBytes,
    required this.mimeType,
  });

  factory VoiceChunk({
    required int roomId,
    required int micRequestId,
    required String senderNickname,
    required _idt.ByteData audioBytes,
    required String mimeType,
  }) = _VoiceChunkImpl;

  factory VoiceChunk.fromJson(Map<String, dynamic> jsonSerialization) {
    return VoiceChunk(
      roomId: jsonSerialization['roomId'] as int,
      micRequestId: jsonSerialization['micRequestId'] as int,
      senderNickname: jsonSerialization['senderNickname'] as String,
      audioBytes: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['audioBytes'],
      ),
      mimeType: jsonSerialization['mimeType'] as String,
    );
  }

  int roomId;

  int micRequestId;

  String senderNickname;

  _idt.ByteData audioBytes;

  String mimeType;

  /// Returns a shallow copy of this [VoiceChunk]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  VoiceChunk copyWith({
    int? roomId,
    int? micRequestId,
    String? senderNickname,
    _idt.ByteData? audioBytes,
    String? mimeType,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'VoiceChunk',
      'roomId': roomId,
      'micRequestId': micRequestId,
      'senderNickname': senderNickname,
      'audioBytes': audioBytes.toJson(),
      'mimeType': mimeType,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'VoiceChunk',
      'roomId': roomId,
      'micRequestId': micRequestId,
      'senderNickname': senderNickname,
      'audioBytes': audioBytes.toJson(),
      'mimeType': mimeType,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _VoiceChunkImpl extends VoiceChunk {
  _VoiceChunkImpl({
    required int roomId,
    required int micRequestId,
    required String senderNickname,
    required _idt.ByteData audioBytes,
    required String mimeType,
  }) : super._(
         roomId: roomId,
         micRequestId: micRequestId,
         senderNickname: senderNickname,
         audioBytes: audioBytes,
         mimeType: mimeType,
       );

  /// Returns a shallow copy of this [VoiceChunk]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  VoiceChunk copyWith({
    int? roomId,
    int? micRequestId,
    String? senderNickname,
    _idt.ByteData? audioBytes,
    String? mimeType,
  }) {
    return VoiceChunk(
      roomId: roomId ?? this.roomId,
      micRequestId: micRequestId ?? this.micRequestId,
      senderNickname: senderNickname ?? this.senderNickname,
      audioBytes: audioBytes ?? this.audioBytes.clone(),
      mimeType: mimeType ?? this.mimeType,
    );
  }
}
