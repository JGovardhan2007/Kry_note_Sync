import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:keynote_client/keynote_client.dart';
import 'package:record/record.dart';

import '../client.dart';
import '../core/sync_theme.dart';
import '../providers/room_stream_provider.dart';

/// Builds a standard 44-byte RIFF/WAVE header for 16-bit mono PCM at [sampleRate].
Uint8List buildWavFromPcm16(
  Uint8List pcmBytes, {
  int sampleRate = 16000,
  int channels = 1,
}) {
  final byteRate = sampleRate * channels * 2;
  final blockAlign = channels * 2;
  final dataSize = pcmBytes.length;
  final header = ByteData(44);

  header.setUint8(0, 0x52);
  header.setUint8(1, 0x49);
  header.setUint8(2, 0x46);
  header.setUint8(3, 0x46);
  header.setUint32(4, 36 + dataSize, Endian.little);
  header.setUint8(8, 0x57);
  header.setUint8(9, 0x41);
  header.setUint8(10, 0x56);
  header.setUint8(11, 0x45);
  header.setUint8(12, 0x66);
  header.setUint8(13, 0x6D);
  header.setUint8(14, 0x74);
  header.setUint8(15, 0x20);
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, channels, Endian.little);
  header.setUint32(24, sampleRate, Endian.little);
  header.setUint32(28, byteRate, Endian.little);
  header.setUint16(32, blockAlign, Endian.little);
  header.setUint16(34, 16, Endian.little);
  header.setUint8(36, 0x64);
  header.setUint8(37, 0x61);
  header.setUint8(38, 0x74);
  header.setUint8(39, 0x61);
  header.setUint32(40, dataSize, Endian.little);

  final out = Uint8List(44 + dataSize);
  out.setRange(0, 44, header.buffer.asUint8List());
  out.setRange(44, 44 + dataSize, pcmBytes);
  return out;
}

/// Attendee Q&A view matching `07_Scene_QA_Request` and `08_Scene_QA_Hold_To_Talk`.
class AttendeeMicView extends StatefulWidget {
  const AttendeeMicView({
    super.key,
    required this.participantId,
    required this.micQueue,
    required this.onRequestMic,
    required this.onCancelRequest,
    required this.onSendVoiceBurst,
  });

  final int? participantId;
  final List<MicRequest> micQueue;
  final Future<void> Function(String? topic) onRequestMic;
  final Future<void> Function() onCancelRequest;
  final Future<void> Function(Uint8List wavBytes) onSendVoiceBurst;

  @override
  State<AttendeeMicView> createState() => _AttendeeMicViewState();
}

class _AttendeeMicViewState extends State<AttendeeMicView> {
  final _topicController = TextEditingController();
  final _recorder = AudioRecorder();
  final List<int> _pcmBuffer = [];
  StreamSubscription<Uint8List>? _recordSub;
  Timer? _chunkTimer;
  Timer? _clockTimer;

  bool _isBusy = false;
  bool _isRecording = false;
  bool _lowLatencyStreamMode = false;
  int _elapsedSeconds = 0;
  String? _statusMessage;

  @override
  void dispose() {
    _chunkTimer?.cancel();
    _clockTimer?.cancel();
    _recordSub?.cancel();
    _recorder.dispose();
    _topicController.dispose();
    super.dispose();
  }

  String _formatElapsed(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      await _stopAndSend();
    } else {
      await _startRecording();
    }
  }

  Future<void> _flushChunk() async {
    if (_pcmBuffer.isEmpty) return;
    final wav = buildWavFromPcm16(Uint8List.fromList(_pcmBuffer));
    _pcmBuffer.clear();
    try {
      await widget.onSendVoiceBurst(wav);
    } catch (_) {}
  }

  Future<void> _startRecording() async {
    try {
      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        setState(() {
          _statusMessage = 'Microphone permission is required to speak.';
        });
        return;
      }

      _pcmBuffer.clear();
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      _recordSub = stream.listen((chunk) => _pcmBuffer.addAll(chunk));

      _chunkTimer?.cancel();
      if (_lowLatencyStreamMode) {
        _chunkTimer = Timer.periodic(
          const Duration(milliseconds: 450),
          (_) => _flushChunk(),
        );
      }

      _clockTimer?.cancel();
      _elapsedSeconds = 0;
      _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _elapsedSeconds++);
      });

      setState(() {
        _isRecording = true;
        _statusMessage = 'Tap again or press Send Question when finished';
      });
    } catch (e) {
      setState(() => _statusMessage = 'Could not start microphone: $e');
    }
  }

  Future<void> _stopAndSend() async {
    _chunkTimer?.cancel();
    _chunkTimer = null;
    _clockTimer?.cancel();
    _clockTimer = null;

    setState(() {
      _isRecording = false;
      _isBusy = true;
      _statusMessage = 'Sending audio to room speaker...';
    });
    try {
      await _recordSub?.cancel();
      _recordSub = null;
      await _recorder.stop();

      if (_pcmBuffer.isEmpty) {
        setState(
          () => _statusMessage = _lowLatencyStreamMode
              ? 'Live stream ended.'
              : 'Tap the mic button to record first.',
        );
        return;
      }

      final wav = buildWavFromPcm16(Uint8List.fromList(_pcmBuffer));
      _pcmBuffer.clear();
      await widget.onSendVoiceBurst(wav);
      if (mounted) setState(() => _statusMessage = 'Sent to room speaker!');
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Failed to send audio: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    MicRequest? myRequest;
    int pendingAhead = 0;
    MicRequest? currentSpeaker;

    for (final req in widget.micQueue) {
      if (req.status == 'approved') currentSpeaker = req;
      if (widget.participantId != null &&
          req.participantId == widget.participantId) {
        myRequest = req;
      } else if (myRequest == null && req.status == 'pending') {
        pendingAhead++;
      }
    }

    final isApproved = myRequest?.status == 'approved';
    final isPending = myRequest?.status == 'pending';

    if (isApproved) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SyncStatusPill(
            label: 'ON AIR — YOUR TURN',
            showDot: true,
            dotColor: Colors.white,
          ),
          const SizedBox(height: 36),
          GestureDetector(
            onTap: _isBusy ? null : _toggleRecording,
            child: Container(
              width: 124,
              height: 124,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withValues(
                      alpha: _isRecording ? 0.45 : 0.18,
                    ),
                    blurRadius: _isRecording ? 32 : 16,
                    spreadRadius: _isRecording ? 8 : 2,
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                    size: 36,
                    color: Colors.black,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isRecording ? 'STOP' : 'SPEAK',
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            _formatElapsed(_elapsedSeconds),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 38,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _statusMessage ?? 'Tap mic to speak to the room',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          SwitchListTile.adaptive(
            dense: true,
            title: Text(
              'Low-Latency Live Stream (~450ms)',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 13,
              ),
            ),
            value: _lowLatencyStreamMode,
            onChanged: _isRecording
                ? null
                : (v) => setState(() => _lowLatencyStreamMode = v),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isBusy ? null : widget.onCancelRequest,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: _isBusy || !_isRecording ? null : _stopAndSend,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Send Question',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: SyncStatusPill(
            label: 'Q&A OPEN',
            showDot: true,
            dotColor: Colors.white,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Ask the speaker.',
          style: TextStyle(
            color: Colors.white,
            fontSize: 32,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Talk straight from your phone.\nNo passing mics.',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: 15,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 24),
        if (isPending) ...[
          SyncGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'You are #${pendingAhead + 1} in the queue',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Your screen will turn red when the host throws you the mic.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: _isBusy
                ? null
                : () async {
                    setState(() => _isBusy = true);
                    try {
                      await widget.onCancelRequest();
                    } finally {
                      if (mounted) setState(() => _isBusy = false);
                    }
                  },
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Leave Queue'),
          ),
        ] else ...[
          TextField(
            controller: _topicController,
            enabled: !_isBusy,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Topic (optional)',
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.55)),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.1),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _isBusy
                ? null
                : () async {
                    setState(() => _isBusy = true);
                    try {
                      await widget.onRequestMic(_topicController.text);
                      _topicController.clear();
                    } finally {
                      if (mounted) setState(() => _isBusy = false);
                    }
                  },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.mic_rounded),
            label: const Text(
              'Request Mic',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
        ],
        if (currentSpeaker != null || widget.micQueue.isNotEmpty) ...[
          const SizedBox(height: 28),
          Text(
            currentSpeaker != null
                ? '${widget.micQueue.where((r) => r.status == 'pending').length} in queue • ${currentSpeaker.nickname} is speaking'
                : '${widget.micQueue.length} waiting in Q&A queue',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 13,
            ),
          ),
        ],
      ],
    );
  }
}

/// Live scrolling Q&A captions card fed by server-side STT (e.g. Gnani).
class LiveCaptionsCard extends StatelessWidget {
  const LiveCaptionsCard({super.key, required this.captions});

  final List<LiveCaption> captions;

  @override
  Widget build(BuildContext context) {
    if (captions.isEmpty) return const SizedBox.shrink();
    final recent = captions.length > 5
        ? captions.sublist(captions.length - 5)
        : captions;

    return SyncGlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.closed_caption_rounded,
                size: 18,
                color: Colors.white,
              ),
              const SizedBox(width: 6),
              const Text(
                'Live Captions',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...recent.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: RichText(
                text: TextSpan(
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                  ),
                  children: [
                    TextSpan(
                      text: '${c.speaker}: ',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: c.text),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Host moderation card for the 1-to-1 voice queue and speaker audio playback.
class HostMicQueueCard extends StatefulWidget {
  const HostMicQueueCard({
    super.key,
    required this.roomId,
    required this.hostToken,
    required this.micQueue,
    required this.isBusy,
    required this.onApproveSpeaker,
    required this.onEndSpeaker,
  });

  final int roomId;
  final String hostToken;
  final List<MicRequest> micQueue;
  final bool isBusy;
  final Future<void> Function(int micRequestId) onApproveSpeaker;
  final Future<void> Function(int micRequestId) onEndSpeaker;

  @override
  State<HostMicQueueCard> createState() => _HostMicQueueCardState();
}

class _HostMicQueueCardState extends State<HostMicQueueCard> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<VoiceChunk>? _audioSub;
  bool _isMuted = false;
  String? _lastSpeaker;

  @override
  void initState() {
    super.initState();
    _audioSub = client.mic
        .watchHostAudio(widget.roomId, widget.hostToken)
        .listen(_onVoiceChunk);
  }

  @override
  void dispose() {
    _audioSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _onVoiceChunk(VoiceChunk chunk) async {
    if (mounted) setState(() => _lastSpeaker = chunk.senderNickname);
    if (_isMuted) return;
    final bytes = chunk.audioBytes.buffer.asUint8List(
      chunk.audioBytes.offsetInBytes,
      chunk.audioBytes.lengthInBytes,
    );
    await _player.play(BytesSource(bytes, mimeType: chunk.mimeType));
  }

  @override
  Widget build(BuildContext context) {
    final approved = widget.micQueue
        .where((r) => r.status == 'approved')
        .toList();
    final pending = widget.micQueue
        .where((r) => r.status == 'pending')
        .toList();

    return SyncGlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.mic_rounded,
                size: 20,
                color: Color(0xFFC084FC),
              ),
              const SizedBox(width: 8),
              Text(
                'Q&A Voice Queue (${widget.micQueue.length})',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: _isMuted ? 'Unmute Speaker' : 'Mute Speaker',
                onPressed: () => setState(() => _isMuted = !_isMuted),
                icon: Icon(
                  _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          if (_lastSpeaker != null) ...[
            const SizedBox(height: 6),
            Text(
              'Last audio burst played from: $_lastSpeaker',
              style: const TextStyle(
                color: Color(0xFF4ADE80),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (approved.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...approved.map(
              (speaker) => Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF9E0F38).withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFB7185)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.record_voice_over_rounded,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ON MIC: ${speaker.nickname}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (speaker.topic != null)
                            Text(
                              speaker.topic!,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: widget.isBusy || speaker.id == null
                          ? null
                          : () => widget.onEndSpeaker(speaker.id!),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                      ),
                      child: const Text('Cut Mic'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (pending.isEmpty && approved.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'No one is in the Q&A queue yet.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 13,
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            ...pending.map(
              (req) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  req.nickname,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: req.topic != null
                    ? Text(
                        req.topic!,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      )
                    : null,
                trailing: FilledButton(
                  onPressed: widget.isBusy || req.id == null
                      ? null
                      : () => widget.onApproveSpeaker(req.id!),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                  ),
                  child: const Text('Throw Mic'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
