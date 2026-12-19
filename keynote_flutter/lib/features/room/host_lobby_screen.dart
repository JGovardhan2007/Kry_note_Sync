import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keynote_client/keynote_client.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/acoustic_chime.dart';
import '../../core/sync_theme.dart';
import '../../core/wifi_connect_service.dart';
import '../../providers/room_provider.dart';
import '../../providers/room_stream_provider.dart';
import '../../widgets/mic_panel.dart';
import '../../widgets/poll_panel.dart';
import '../../widgets/scene_view.dart';
import 'session_recap_screen.dart';

class HostLobbyScreen extends ConsumerStatefulWidget {
  const HostLobbyScreen({super.key, required this.room});

  final RoomJoinResult room;

  @override
  ConsumerState<HostLobbyScreen> createState() => _HostLobbyScreenState();
}

class _HostLobbyScreenState extends ConsumerState<HostLobbyScreen> {
  final _alertController = TextEditingController();
  final _chimePlayer = AudioPlayer();
  bool _isBusy = false;

  @override
  void dispose() {
    _chimePlayer.dispose();
    _alertController.dispose();
    super.dispose();
  }

  Future<void> _playRoomChime() async {
    final wav = AcousticChime.buildRoomChimeWav();
    await _chimePlayer.play(BytesSource(wav, mimeType: 'audio/wav'));
  }

  String _buildJoinUrl() {
    final base = Uri.base;
    if (base.hasScheme && (base.scheme == 'http' || base.scheme == 'https')) {
      return base
          .replace(queryParameters: {'code': widget.room.joinCode})
          .toString();
    }
    return widget.room.joinCode;
  }

  Future<void> _runAction(Future<void> Function() action) async {
    setState(() => _isBusy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(formatRoomError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _showQrDialog() {
    final joinUrl = _buildJoinUrl();
    final scenes = ref.read(roomLiveProvider).scenes;
    RoomWifiConfig? wifiConfig;
    for (final s in scenes) {
      if (s.type == 'schedule') {
        wifiConfig = RoomWifiConfig.parseSceneBody(s.body).wifi;
        if (wifiConfig != null) break;
      }
    }

    var showWifiQr = false;

    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final hasWifi = wifiConfig != null;
          final showingWifi = hasWifi && showWifiQr;
          final qrData = showingWifi ? wifiConfig.qrPayload : joinUrl;

          return AlertDialog(
            backgroundColor: const Color(0xFF14121A),
            title: Text(
              showingWifi
                  ? 'Room Wi-Fi: ${wifiConfig.ssid}'
                  : 'Join Code: ${widget.room.joinCode}',
              style: const TextStyle(color: Colors.white),
            ),
            content: SizedBox(
              width: 280,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasWifi) ...[
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Join Room'),
                            selected: !showingWifi,
                            onSelected: (_) =>
                                setDialogState(() => showWifiQr = false),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Room Wi-Fi'),
                            selected: showingWifi,
                            onSelected: (_) =>
                                setDialogState(() => showWifiQr = true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: SizedBox.square(
                      dimension: 200,
                      child: QrImageView(
                        data: qrData,
                        version: QrVersions.auto,
                        backgroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    showingWifi
                        ? (wifiConfig.password != null &&
                                wifiConfig.password!.isNotEmpty
                            ? 'Scan to join ${wifiConfig.ssid}\nPassword: ${wifiConfig.password}'
                            : 'Scan to join ${wifiConfig.ssid} (Open network)')
                        : joinUrl,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton.icon(
                onPressed: () {
                  final textToCopy = showingWifi
                      ? (wifiConfig.password ?? wifiConfig.ssid)
                      : widget.room.joinCode;
                  Clipboard.setData(ClipboardData(text: textToCopy));
                  Navigator.pop(context);
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text(
                        showingWifi
                            ? 'Wi-Fi password copied!'
                            : 'Room code copied!',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: Text(showingWifi ? 'Copy Pass' : 'Copy Code'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showSceneEditor({
    Scene? existing,
    int nextSortOrder = 0,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final bodyCtrl = TextEditingController(text: existing?.body ?? '');
    var selectedType = existing?.type ?? 'welcome';

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF14121A),
          title: Text(
            existing == null ? 'Add Scene' : 'Edit Scene',
            style: const TextStyle(color: Colors.white),
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  dropdownColor: const Color(0xFF1E1B26),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Scene Type',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'welcome', child: Text('Welcome')),
                    DropdownMenuItem(
                      value: 'schedule',
                      child: Text('Schedule & Wi-Fi'),
                    ),
                    DropdownMenuItem(value: 'alert', child: Text('Info Card')),
                    DropdownMenuItem(value: 'poll', child: Text('Live Poll')),
                    DropdownMenuItem(value: 'qa', child: Text('Q&A Floor')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedType = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Scene Title',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: bodyCtrl,
                  maxLines: 4,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Lines (e.g. Wi-Fi: ... / Pass: ...)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final scene = Scene(
        id: existing?.id,
        roomId: widget.room.roomId,
        type: selectedType,
        title: titleCtrl.text,
        body: bodyCtrl.text,
        sortOrder: existing?.sortOrder ?? nextSortOrder,
      );
      await _runAction(
        () => ref.read(roomLiveProvider.notifier).upsertScene(scene),
      );
    }

    titleCtrl.dispose();
    bodyCtrl.dispose();
  }

  Future<void> _showLaunchPollDialog() async {
    final questionCtrl = TextEditingController();
    final optionsCtrl = TextEditingController(text: 'Yes\nNo');

    final launched = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF14121A),
        title: const Text(
          'Launch Live Poll',
          style: TextStyle(color: Colors.white),
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Yes / No'),
                    onPressed: () => optionsCtrl.text = 'Yes\nNo',
                  ),
                  ActionChip(
                    label: const Text('1–5 Rating'),
                    onPressed: () => optionsCtrl.text = '5\n4\n3\n2\n1',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: questionCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Poll Question',
                  hintText: 'e.g. Which track are you building for?',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: optionsCtrl,
                maxLines: 4,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Options (one per line, 2–6)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Launch'),
          ),
        ],
      ),
    );

    if (launched == true) {
      final options = optionsCtrl.text
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      await _runAction(
        () => ref
            .read(roomLiveProvider.notifier)
            .createPoll(questionCtrl.text, options),
      );
    }

    questionCtrl.dispose();
    optionsCtrl.dispose();
  }

  Future<void> _confirmEndRoom() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF14121A),
        title: const Text(
          'End Session?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'This will close the room for all attendees and show the Session Wrapped recap.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('End Session'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _runAction(() => ref.read(roomLiveProvider.notifier).endRoom());
    }
  }

  Color _sceneAccent(String type) {
    switch (type) {
      case 'schedule':
        return const Color(0xFF3B82F6);
      case 'poll':
        return const Color(0xFF22C55E);
      case 'alert':
        return const Color(0xFFF43F5E);
      case 'welcome':
      case 'qa':
      default:
        return const Color(0xFFA855F7);
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(roomLiveProvider);
    if (live.roomState == 'ended') {
      return SessionRecapScreen(
        roomTitle: widget.room.title,
        joinCode: widget.room.joinCode,
        summary: live.roomSummary,
      );
    }

    final isLive = live.roomState == 'live';

    return Scaffold(
      backgroundColor: SyncTheme.obsidian,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF140B24), SyncTheme.obsidian, Color(0xFF0A1410)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Admin Top Bar
                  SyncGlassCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SyncStatusPill(
                              label: isLive ? 'LIVE' : 'WAITING',
                              showDot: true,
                              dotColor: isLive
                                  ? const Color(0xFF4ADE80)
                                  : Colors.amberAccent,
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.room.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Host: ${widget.room.nickname} • ${live.participantCount} in room',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.65),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _playRoomChime,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.25),
                                ),
                              ),
                              icon: const Icon(
                                Icons.graphic_eq_rounded,
                                size: 17,
                              ),
                              label: const Text('Chime'),
                            ),
                            FilledButton.icon(
                              onPressed: _showQrDialog,
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.black,
                              ),
                              icon: const Icon(
                                Icons.qr_code_2_rounded,
                                size: 17,
                              ),
                              label: Text('#${widget.room.joinCode}'),
                            ),
                            OutlinedButton(
                              onPressed: _isBusy ? null : _confirmEndRoom,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFFB7185),
                                side: const BorderSide(
                                  color: Color(0xFFFB7185),
                                ),
                              ),
                              child: const Text('End Session'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!isLive) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: SyncTheme.sceneGradient('welcome'),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.play_circle_fill_rounded,
                            size: 34,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Room is in Waiting Lobby',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Tap Go Live (or any scene below) to sync every connected screen.',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton(
                            onPressed: _isBusy
                                ? null
                                : () => _runAction(
                                    () => ref
                                        .read(roomLiveProvider.notifier)
                                        .startRoom(
                                          sceneId: live.activeScene?.id,
                                        ),
                                  ),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                            ),
                            child: const Text(
                              'Go Live',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  // Urgent Alert Bar
                  SyncGlassCard(
                    padding: const EdgeInsets.all(14),
                    borderColor: const Color(0xFF9E0F38).withValues(alpha: 0.7),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.campaign_rounded,
                          color: Color(0xFFFB7185),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _alertController,
                            enabled: !_isBusy,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText:
                                  'Push an urgent full-screen alert to all phones...',
                              hintStyle: TextStyle(
                                color: Colors.white.withValues(alpha: 0.55),
                              ),
                              isDense: true,
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.icon(
                          onPressed: _isBusy
                              ? null
                              : () async {
                                  final msg = _alertController.text.trim();
                                  if (msg.isEmpty) return;
                                  await _runAction(
                                    () => ref
                                        .read(roomLiveProvider.notifier)
                                        .pushUrgentAlert(msg),
                                  );
                                  _alertController.clear();
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF9E0F38),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.send_rounded, size: 16),
                          label: const Text('Alert'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Scene Switcher Deck
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Scenes (Tap to Switch Live)',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isBusy
                            ? null
                            : () => _showSceneEditor(
                                nextSortOrder: live.scenes.length,
                              ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add Scene'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...live.scenes.map((scene) {
                    final isActive = live.activeScene?.id == scene.id;
                    final meta = sceneMeta(scene.type);
                    final accent = _sceneAccent(scene.type);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _isBusy || scene.id == null
                            ? null
                            : () => _runAction(
                                () => ref
                                    .read(roomLiveProvider.notifier)
                                    .switchScene(scene.id!),
                              ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: isActive
                                ? accent.withValues(alpha: 0.22)
                                : Colors.white.withValues(alpha: 0.06),
                            border: Border.all(
                              width: isActive ? 1.8 : 1,
                              color: isActive
                                  ? accent
                                  : Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: accent.withValues(alpha: 0.25),
                                foregroundColor: Colors.white,
                                child: Icon(meta.icon, size: 20),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            scene.title,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (isActive && isLive) ...[
                                          const SizedBox(width: 8),
                                          SyncStatusPill(
                                            label: 'LIVE',
                                            showDot: true,
                                            dotColor: const Color(0xFF4ADE80),
                                            backgroundColor: accent.withValues(
                                              alpha: 0.45,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      scene.body.replaceAll('\n', ' • '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.65,
                                        ),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit Scene',
                                icon: Icon(
                                  Icons.edit_outlined,
                                  color: Colors.white.withValues(alpha: 0.75),
                                ),
                                onPressed: _isBusy
                                    ? null
                                    : () => _showSceneEditor(existing: scene),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  HostPollCard(
                    poll: live.activePoll,
                    isBusy: _isBusy,
                    onLaunchPoll: _showLaunchPollDialog,
                    onClosePoll: (pollId) => _runAction(
                      () =>
                          ref.read(roomLiveProvider.notifier).closePoll(pollId),
                    ),
                  ),
                  const SizedBox(height: 12),
                  HostMicQueueCard(
                    roomId: widget.room.roomId,
                    hostToken: widget.room.hostToken!,
                    micQueue: live.micQueue,
                    isBusy: _isBusy,
                    onApproveSpeaker: (id) => _runAction(
                      () => ref
                          .read(roomLiveProvider.notifier)
                          .approveSpeaker(id),
                    ),
                    onEndSpeaker: (id) => _runAction(
                      () => ref.read(roomLiveProvider.notifier).endSpeaker(id),
                    ),
                  ),
                  if (live.captions.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    LiveCaptionsCard(captions: live.captions),
                  ],
                  const SizedBox(height: 12),
                  SyncGlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.verified_user_rounded,
                          size: 22,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                live.checkInToken != null
                                    ? 'Check-In Code (30s): ${live.checkInToken}'
                                    : 'Proof-of-Presence Check-In',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${live.checkedInCount} verified in room',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.65),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: _isBusy
                              ? null
                              : () => _runAction(
                                  () => ref
                                      .read(roomLiveProvider.notifier)
                                      .rotateCheckInToken(),
                                ),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                          ),
                          icon: const Icon(Icons.sync_rounded, size: 17),
                          label: const Text('Rotate 30s Code'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
