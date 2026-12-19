import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keynote_client/keynote_client.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../client.dart';
import '../../core/acoustic_chime.dart';
import '../../core/notification_service.dart';
import '../../core/scene_theme_spec.dart';
import '../../core/sync_theme.dart';
import '../../core/wifi_connect_service.dart';
import '../../providers/room_provider.dart';
import '../../providers/room_stream_provider.dart';
import '../../widgets/mic_panel.dart';
import '../../widgets/permission_dialog.dart';
import '../../widgets/poll_panel.dart';
import '../../widgets/scene_builder_sheet.dart';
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
  int _selectedTab = 0;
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
                      ? (wifiConfig?.password ??
                            wifiConfig?.ssid ??
                            widget.room.joinCode)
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
    final scene = await showSceneBuilderSheet(
      context,
      roomId: widget.room.roomId,
      roomTitle: widget.room.title,
      hostToken: widget.room.hostToken,
      existing: existing,
      nextSortOrder: nextSortOrder,
    );
    if (scene != null) {
      // AI-generated scenes already return with a DB id assigned.
      if (existing == null && scene.id != null) {
        return;
      }
      await _runAction(
        () => ref.read(roomLiveProvider.notifier).upsertScene(scene),
      );
    }
  }

  Future<void> _moveScene(List<Scene> scenes, int index, int delta) async {
    final target = index + delta;
    if (target < 0 || target >= scenes.length) return;
    final token = widget.room.hostToken;
    if (token == null) return;
    final reordered = [...scenes];
    final item = reordered.removeAt(index);
    reordered.insert(target, item);
    final ids = reordered.map((s) => s.id).whereType<int>().toList();
    if (ids.length != reordered.length) return;
    await _runAction(
      () => client.room.reorderScenes(widget.room.roomId, token, ids),
    );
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
    ref.listen<RoomLiveState>(roomLiveProvider, (prev, next) {
      final prevPending =
          prev?.micQueue.where((r) => r.status == 'pending').length ?? 0;
      final nextPending = next.micQueue
          .where((r) => r.status == 'pending')
          .length;
      if (nextPending > prevPending) {
        NotificationService.notify(
          context: context,
          title: 'New Mic Request',
          body: '${next.micQueue.last.nickname} wants to speak in Q&A.',
        );
      }
    });

    final live = ref.watch(roomLiveProvider);
    if (live.roomState == 'ended') {
      return SessionRecapScreen(
        roomTitle: widget.room.title,
        joinCode: widget.room.joinCode,
        summary: live.roomSummary,
        isHost: true,
      );
    }

    if (live.roomState == 'waiting') {
      return _buildWaitingRoomView(live);
    }

    final pendingMicCount = live.micQueue
        .where((r) => r.status == 'pending')
        .length;

    return Scaffold(
      backgroundColor: SyncTheme.obsidian,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                // Top Bar (`03_Host_Live_Scenes`)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 14, 20, 10),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Back to Dashboard',
                        onPressed: () {
                          ref
                              .read(roomSessionProvider.notifier)
                              .exitToHostDashboard();
                        },
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          widget.room.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      SyncStatusPill(
                        label: 'LIVE • ${live.participantCount}',
                        showDot: true,
                        dotColor: const Color(0xFF4ADE80),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: _isBusy ? null : _confirmEndRoom,
                        child: const Text(
                          'End',
                          style: TextStyle(
                            color: Color(0xFFFB7185),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index: _selectedTab,
                    children: [
                      _buildScenesTab(live),
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: HostPollCard(
                          poll: live.activePoll,
                          isBusy: _isBusy,
                          onLaunchPoll: _showLaunchPollDialog,
                          onClosePoll: (pollId) => _runAction(
                            () => ref
                                .read(roomLiveProvider.notifier)
                                .closePoll(pollId),
                          ),
                        ),
                      ),
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: HostMicQueueCard(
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
                            () => ref
                                .read(roomLiveProvider.notifier)
                                .endSpeaker(id),
                          ),
                        ),
                      ),
                      _buildMoreTab(live),
                    ],
                  ),
                ),
                // Custom Sleek Bottom Bar (`Scenes | Polls | Mic | Tools`)
                _HostBottomBar(
                  selectedIndex: _selectedTab,
                  pendingMicCount: pendingMicCount,
                  onSelect: (i) => setState(() => _selectedTab = i),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// `02_Host_Create_And_Waiting`
  Widget _buildWaitingRoomView(RoomLiveState live) {
    final joinUrl = _buildJoinUrl();

    return Scaffold(
      backgroundColor: SyncTheme.obsidian,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Back to Dashboard',
                      onPressed: () {
                        ref
                            .read(roomSessionProvider.notifier)
                            .exitToHostDashboard();
                      },
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      widget.room.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: SyncTheme.sceneGradient('welcome'),
                  ),
                  child: Column(
                    children: [
                      SyncStatusPill(
                        label: 'WAITING • ${live.participantCount} here',
                        showDot: true,
                        dotColor: Colors.white,
                      ),
                      const SizedBox(height: 16),
                      SelectableText(
                        widget.room.joinCode,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 44,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 6,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: SizedBox.square(
                          dimension: 170,
                          child: QrImageView(
                            data: joinUrl,
                            version: QrVersions.auto,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: widget.room.joinCode),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Room code copied!'),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.35),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.copy_rounded, size: 16),
                              label: const Text('Copy Code'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: joinUrl));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Join link copied!'),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.35),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.ios_share_rounded,
                                size: 16,
                              ),
                              label: const Text('Share'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SyncGlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: Column(
                    children: [
                      _InfoRow(label: 'Event Name', value: widget.room.title),
                      const Divider(color: Colors.white12, height: 20),
                      _InfoRow(label: 'Host', value: widget.room.nickname),
                      const Divider(color: Colors.white12, height: 20),
                      _InfoRow(
                        label: 'Scenes Ready',
                        value: '${live.scenes.length} scenes',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _isBusy
                      ? null
                      : () => _runAction(
                          () => ref
                              .read(roomLiveProvider.notifier)
                              .startRoom(sceneId: live.activeScene?.id),
                        ),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Start Event',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// `03_Host_Live_Scenes`
  Widget _buildScenesTab(RoomLiveState live) {
    final activeScene = live.activeScene;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
      children: [
        // Quick Banner Bar
        SyncGlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          borderRadius: 14,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _alertController,
                  enabled: !_isBusy,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Send a quick banner...',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              FilledButton(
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
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
                child: const Text(
                  'Send',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        if (activeScene != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: SyncTheme.sceneGradient(activeScene.type),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ATTENDEE PREVIEW',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        activeScene.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        activeScene.body.replaceAll('\n', ' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  sceneMeta(activeScene.type).icon,
                  color: Colors.white.withValues(alpha: 0.85),
                  size: 26,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Scenes',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            TextButton.icon(
              onPressed: _isBusy
                  ? null
                  : () => _showSceneEditor(nextSortOrder: live.scenes.length),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...List.generate(live.scenes.length, (i) {
          final scene = live.scenes[i];
          final isActive = activeScene?.id == scene.id;
          final customTheme = SceneThemeSpec.tryParseFromSceneBody(scene.body);
          final accent = customTheme?.accent ?? _sceneAccent(scene.type);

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
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: isActive
                      ? (customTheme?.gradient ??
                            SyncTheme.sceneGradient(scene.type))
                      : null,
                  color: isActive ? null : Colors.white.withValues(alpha: 0.06),
                  border: Border.all(
                    color: isActive
                        ? Colors.white.withValues(alpha: 0.28)
                        : Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        scene.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (isActive) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'LIVE NOW',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (i > 0)
                      IconButton(
                        tooltip: 'Move Up',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          Icons.arrow_upward_rounded,
                          size: 17,
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                        onPressed: _isBusy
                            ? null
                            : () => _moveScene(live.scenes, i, -1),
                      ),
                    if (i < live.scenes.length - 1) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Move Down',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          Icons.arrow_downward_rounded,
                          size: 17,
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                        onPressed: _isBusy
                            ? null
                            : () => _moveScene(live.scenes, i, 1),
                      ),
                    ],
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Edit Scene',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: Colors.white.withValues(alpha: 0.7),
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
      ],
    );
  }

  Widget _buildMoreTab(RoomLiveState live) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Room Tools',
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        SyncGlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.hub_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    widget.room.parentRoomCode != null
                        ? 'Sub-Room Hierarchy'
                        : 'Main Room & Sub-Rooms',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (widget.room.parentRoomCode != null)
                Text(
                  'Linked to Main Room: ${widget.room.parentRoomTitle ?? 'Main Room'} (#${widget.room.parentRoomCode})',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 13,
                  ),
                )
              else
                FutureBuilder<List<RoomPreview>>(
                  future: ref
                      .read(roomSessionProvider.notifier)
                      .fetchSubRooms(widget.room.joinCode),
                  builder: (context, snapshot) {
                    final subs = snapshot.data ?? const [];
                    if (subs.isEmpty) {
                      return Text(
                        'No Sub-Rooms linked yet. Create a new room and enter #${widget.room.joinCode} as its Main Room Code.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 12.5,
                        ),
                      );
                    }
                    return Column(
                      children: subs
                          .map(
                            (sub) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                sub.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                'Code #${sub.joinCode} • ${sub.participantCount} joined',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.65),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SyncGlassCard(
          child: Row(
            children: [
              const Icon(Icons.qr_code_2_rounded, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Join Code: #${widget.room.joinCode}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Show QR code or play acoustic chime',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Play Room Chime',
                onPressed: _playRoomChime,
                icon: const Icon(Icons.graphic_eq_rounded, color: Colors.white),
              ),
              FilledButton(
                onPressed: _showQrDialog,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                ),
                child: const Text('Show QR'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SyncGlassCard(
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
                label: const Text('Rotate 30s'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SyncGlassCard(
          child: Row(
            children: [
              const Icon(
                Icons.notifications_active_rounded,
                size: 22,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Host Notifications',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Alert me when attendees request the mic',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: () async {
                  final approved = await showPermissionApprovalDialog(
                    context,
                    icon: Icons.notifications_active_rounded,
                    title: 'Enable Host Notifications?',
                    reason:
                        'Get notified whenever an attendee requests the mic in Q&A.',
                    allowLabel: 'Enable',
                  );
                  if (!approved || !mounted) return;
                  final granted = await NotificationService.requestPermission();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          granted
                              ? 'Host notifications enabled!'
                              : 'In-app alerts are active.',
                        ),
                      ),
                    );
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                ),
                child: const Text('Enable'),
              ),
            ],
          ),
        ),
        if (live.captions.isNotEmpty) ...[
          const SizedBox(height: 12),
          LiveCaptionsCard(captions: live.captions),
        ],
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.65),
            fontSize: 13,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

class _HostBottomBar extends StatelessWidget {
  const _HostBottomBar({
    required this.selectedIndex,
    required this.pendingMicCount,
    required this.onSelect,
  });

  final int selectedIndex;
  final int pendingMicCount;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.layers_rounded, Icons.layers_outlined, 'Scenes'),
      (Icons.equalizer_rounded, Icons.equalizer_outlined, 'Polls'),
      (Icons.mic_rounded, Icons.mic_none_rounded, 'Mic'),
      (Icons.tune_rounded, Icons.tune_outlined, 'Tools'),
    ];

    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: const Color(0xFF0B0A10),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      child: Row(
        children: List.generate(items.length, (i) {
          final isSelected = i == selectedIndex;
          final item = items[i];
          final iconWidget = Icon(
            isSelected ? item.$1 : item.$2,
            size: 22,
            color: isSelected
                ? Colors.white
                : Colors.white.withValues(alpha: 0.42),
          );

          return Expanded(
            child: InkWell(
              onTap: () => onSelect(i),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (i == 2 && pendingMicCount > 0)
                    Badge(
                      label: Text('$pendingMicCount'),
                      child: iconWidget,
                    )
                  else
                    iconWidget,
                  const SizedBox(height: 4),
                  Text(
                    item.$3,
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.42),
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
