import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keynote_client/keynote_client.dart';

import '../../core/notification_service.dart';
import '../../core/scene_theme_spec.dart';
import '../../core/sync_theme.dart';
import '../../core/wifi_connect_service.dart';
import '../../providers/room_provider.dart';
import '../../providers/room_stream_provider.dart';
import '../../widgets/animated_sync_background.dart';
import '../../widgets/mic_panel.dart';
import '../../widgets/permission_dialog.dart';
import '../../widgets/poll_panel.dart';
import '../../widgets/scene_view.dart';
import 'session_recap_screen.dart';

bool _isFullPageScene(Scene scene) {
  if (scene.type == 'wayfinding') return true;
  if (scene.type == 'dynamic') {
    try {
      final decoded = jsonDecode(scene.body);
      if (decoded is Map<String, dynamic>) {
        final html = (decoded['html'] ?? '').toString().trim();
        final model3d = (decoded['model3dUrl'] ?? '').toString().trim();
        if (html.isNotEmpty && model3d.isEmpty) return true;
      }
    } catch (_) {}
  }
  return false;
}

class AttendeeLobbyScreen extends ConsumerStatefulWidget {
  const AttendeeLobbyScreen({super.key, required this.room});

  final RoomJoinResult room;

  @override
  ConsumerState<AttendeeLobbyScreen> createState() =>
      _AttendeeLobbyScreenState();
}

class _AttendeeLobbyScreenState extends ConsumerState<AttendeeLobbyScreen> {
  final _checkInController = TextEditingController();
  bool _checkingIn = false;
  bool _notificationsEnabled = false;
  bool _showMicDrawer = false;
  Timer? _rssiTimer;
  WifiSignalReading _signalReading = const WifiSignalReading(
    rssi: -58,
    isSimulated: true,
  );
  bool _leaveDialogOpen = false;
  bool _returnNotifiedForCurrentLeave = false;
  List<RoomPreview> _linkedSubRooms = const [];

  @override
  void initState() {
    super.initState();
    _loadLinkedSubRooms();
    _startRssiMonitor();
  }

  @override
  void didUpdateWidget(covariant AttendeeLobbyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.room.roomId != widget.room.roomId) {
      _leaveDialogOpen = false;
      _returnNotifiedForCurrentLeave = false;
      _signalReading = const WifiSignalReading(rssi: -58, isSimulated: true);
      _loadLinkedSubRooms();
    }
  }

  @override
  void dispose() {
    _rssiTimer?.cancel();
    _checkInController.dispose();
    super.dispose();
  }

  Future<void> _loadLinkedSubRooms() async {
    if (widget.room.parentRoomCode != null) {
      if (mounted) setState(() => _linkedSubRooms = const []);
      return;
    }
    try {
      final subs = await ref
          .read(roomSessionProvider.notifier)
          .fetchSubRooms(widget.room.joinCode);
      if (mounted) setState(() => _linkedSubRooms = subs);
    } catch (_) {}
  }

  void _startRssiMonitor() {
    _rssiTimer?.cancel();
    if (!WifiConnectService.supportsNativeAutoPrompt) return;
    _rssiTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      final reading = await WifiConnectService.getNativeSignalInfo();
      if (reading != null && mounted) {
        _applySignalReading(reading);
      }
    });
  }

  String? _resolveMainRoomCode(RoomLiveState live) {
    if (widget.room.parentRoomCode != null &&
        widget.room.parentRoomCode!.isNotEmpty) {
      return widget.room.parentRoomCode;
    }
    final scene = live.activeScene;
    if (scene != null && scene.type == 'schedule') {
      return RoomWifiConfig.parseSceneBody(scene.body).wifi?.nextRoomCode;
    }
    return null;
  }

  void _applySignalReading(WifiSignalReading reading) {
    setState(() => _signalReading = reading);
    final live = ref.read(roomLiveProvider);
    final mainCode = _resolveMainRoomCode(live);
    final leftSub = ref.read(lastLeftSubRoomProvider);

    if (reading.status == WifiRangeStatus.outOfRange &&
        mainCode != null &&
        !_leaveDialogOpen) {
      _handleOutOfRange(mainCode);
    } else if (reading.status == WifiRangeStatus.inRange &&
        leftSub != null &&
        widget.room.joinCode != leftSub.joinCode &&
        !_returnNotifiedForCurrentLeave) {
      _handleReturnedInRange(leftSub);
    }
  }

  Future<void> _handleOutOfRange(String mainRoomCode) async {
    _leaveDialogOpen = true;
    final mainTitle = widget.room.parentRoomTitle ?? 'Main Room';
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF141122),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        title: const Row(
          children: [
            Icon(Icons.wifi_off_rounded, color: Colors.orangeAccent),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'You have left the room',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Wi-Fi range for ${widget.room.title} dropped. Tap OK to switch back to $mainTitle (#$mainRoomCode).',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    _leaveDialogOpen = false;
    if (confirmed != true || !mounted) return;

    ref.read(lastLeftSubRoomProvider.notifier).state = (
      joinCode: widget.room.joinCode,
      title: widget.room.title,
    );
    _returnNotifiedForCurrentLeave = false;
    try {
      await ref.read(roomSessionProvider.notifier).switchToRoom(mainRoomCode);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(formatRoomError(e))),
        );
      }
    }
  }

  void _handleReturnedInRange(({String joinCode, String title}) leftSub) {
    _returnNotifiedForCurrentLeave = true;
    NotificationService.notify(
      context: context,
      title: 'Back in range: ${leftSub.title}',
      body: 'Tap to open the invitation and rejoin #${leftSub.joinCode}.',
      actionLabel: 'Accept',
      onTap: () => _showReturnInvitationDialog(leftSub),
    );
  }

  Future<void> _showReturnInvitationDialog(
    ({String joinCode, String title}) leftSub,
  ) async {
    if (!mounted) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF141122),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
        ),
        title: const Text(
          'Room Invitation',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'You are back in Wi-Fi range of ${leftSub.title} (#${leftSub.joinCode}). Accept to rejoin this room?',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.82)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Decline',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
            ),
            child: const Text('Accept'),
          ),
        ],
      ),
    );
    if (accepted == true && mounted) {
      ref.read(lastLeftSubRoomProvider.notifier).state = null;
      await ref
          .read(roomSessionProvider.notifier)
          .switchToRoom(leftSub.joinCode);
    }
  }

  void _showSubRoomsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF141122),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Linked Sub-Rooms',
              style: TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            if (_linkedSubRooms.isEmpty)
              Text(
                'No Sub-Rooms linked to this Main Room yet.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              )
            else
              ..._linkedSubRooms.map(
                (sub) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    sub.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    'Code #${sub.joinCode} • ${sub.participantCount} in room',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                    ),
                  ),
                  trailing: FilledButton(
                    onPressed: () async {
                      Navigator.pop(sheetContext);
                      await ref
                          .read(roomSessionProvider.notifier)
                          .switchToRoom(sub.joinCode);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                    ),
                    child: const Text('Join'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _enableNotifications() async {
    final approved = await showPermissionApprovalDialog(
      context,
      icon: Icons.notifications_active_rounded,
      title: 'Enable Room Notifications?',
      reason:
          'Get notified immediately when the host pushes urgent alerts, launches a live poll, or throws you the mic.',
      allowLabel: 'Enable',
    );
    if (!approved || !mounted) return;

    final granted = await NotificationService.requestPermission();
    if (mounted) {
      setState(() => _notificationsEnabled = granted);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            granted
                ? 'Room notifications enabled!'
                : 'In-app alerts are active (browser notifications blocked).',
          ),
        ),
      );
    }
  }

  Future<void> _submitCheckIn() async {
    final token = _checkInController.text.trim();
    if (token.isEmpty) return;
    setState(() => _checkingIn = true);
    try {
      await ref.read(roomLiveProvider.notifier).submitCheckIn(token);
      _checkInController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Presence verified!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(formatRoomError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _checkingIn = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<RoomLiveState>(roomLiveProvider, (prev, next) {
      if (next.localizedAlert != null &&
          next.localizedAlert != prev?.localizedAlert) {
        NotificationService.notify(
          title: '${widget.room.title} • Alert',
          body: next.localizedAlert!,
        );
      }
      if (next.activePoll != null &&
          next.activePoll?.pollId != prev?.activePoll?.pollId) {
        NotificationService.notify(
          context: context,
          title: 'Live Poll',
          body: next.activePoll!.question,
        );
      }
      final wasMic =
          prev?.micQueue.any(
            (r) =>
                r.status == 'approved' &&
                r.participantId == widget.room.participantId,
          ) ??
          false;
      final hasMic = next.micQueue.any(
        (r) =>
            r.status == 'approved' &&
            r.participantId == widget.room.participantId,
      );
      if (hasMic && !wasMic) {
        NotificationService.notify(
          context: context,
          title: 'You Have the Mic!',
          body: 'Tap Speak to ask your question through the room speaker.',
        );
      }
    });

    final live = ref.watch(roomLiveProvider);
    if (live.roomState == 'ended') {
      return SessionRecapScreen(
        roomTitle: widget.room.title,
        joinCode: widget.room.joinCode,
        summary: live.roomSummary,
      );
    }

    final alertText = live.localizedAlert;
    final hasApprovedMic = live.micQueue.any(
      (r) =>
          r.status == 'approved' &&
          r.participantId == widget.room.participantId,
    );

    final gradientType = alertText != null
        ? 'alert'
        : (live.activeScene?.type == 'qa' && hasApprovedMic)
        ? 'alert'
        : live.roomState == 'waiting'
        ? 'welcome'
        : live.activeScene?.type;

    final customTheme = live.activeScene != null
        ? SceneThemeSpec.tryParseFromSceneBody(live.activeScene!.body)
        : null;

    return Scaffold(
      backgroundColor: SyncTheme.obsidian,
      body: AnimatedSyncBackground(
        baseColor: Colors.transparent,
        primaryGlow:
            (alertText == null && customTheme != null
                    ? customTheme.accent
                    : const Color(0xFF7B61FF))
                .withValues(alpha: 0.35),
        secondaryGlow:
            (alertText == null && customTheme != null
                    ? customTheme.accent
                    : const Color(0xFFE85A1B))
                .withValues(alpha: 0.25),
        showHairlines: false,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 450),
          decoration: BoxDecoration(
            gradient: alertText == null && customTheme != null
                ? customTheme.gradient
                : SyncTheme.sceneGradient(gradientType),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 16,
                  ),
                  child: Column(
                    children: [
                      SyncRoomHeader(
                        title: widget.room.title,
                        joinCode: widget.room.joinCode,
                        isLive: live.roomState == 'live',
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PopupMenuButton<String>(
                              tooltip: 'Display Language',
                              initialValue: live.preferredLanguage,
                              onSelected: (lang) {
                                ref
                                    .read(roomLiveProvider.notifier)
                                    .setLanguage(lang);
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'en',
                                  child: Text('English (EN)'),
                                ),
                                PopupMenuItem(
                                  value: 'te',
                                  child: Text('తెలుగు (TE)'),
                                ),
                                PopupMenuItem(
                                  value: 'hi',
                                  child: Text('हिन्दी (HI)'),
                                ),
                              ],
                              child: SyncStatusPill(
                                label: live.preferredLanguage.toUpperCase(),
                              ),
                            ),
                            const SizedBox(width: 4),
                            if (live.roomState == 'live')
                              IconButton(
                                tooltip: 'Ask / Request Mic',
                                onPressed: () {
                                  setState(
                                    () => _showMicDrawer = !_showMicDrawer,
                                  );
                                },
                                icon: Icon(
                                  _showMicDrawer || hasApprovedMic
                                      ? Icons.mic_rounded
                                      : Icons.mic_none_rounded,
                                  color: Colors.white.withValues(alpha: 0.9),
                                  size: 20,
                                ),
                              ),
                            IconButton(
                              tooltip: 'Notifications',
                              onPressed: _enableNotifications,
                              icon: Icon(
                                _notificationsEnabled
                                    ? Icons.notifications_active_rounded
                                    : Icons.notifications_none_rounded,
                                color: Colors.white.withValues(alpha: 0.85),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: 'Leave Room',
                              onPressed: () {
                                ref
                                    .read(roomSessionProvider.notifier)
                                    .leaveRoom();
                              },
                              icon: Icon(
                                Icons.close_rounded,
                                color: Colors.white.withValues(alpha: 0.8),
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (live.checkInToken != null && !live.isCheckedIn) ...[
                        const SizedBox(height: 12),
                        SyncGlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _checkInController,
                                  enabled: !_checkingIn,
                                  style: const TextStyle(color: Colors.white),
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  decoration: InputDecoration(
                                    hintText: 'Enter 4-char Check-In Code',
                                    hintStyle: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.55,
                                      ),
                                    ),
                                    isDense: true,
                                    border: InputBorder.none,
                                  ),
                                ),
                              ),
                              FilledButton(
                                onPressed: _checkingIn ? null : _submitCheckIn,
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: Colors.black,
                                ),
                                child: const Text('Check In'),
                              ),
                            ],
                          ),
                        ),
                      ],
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 380),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            final slide = Tween<Offset>(
                              begin: const Offset(0, 0.05),
                              end: Offset.zero,
                            ).animate(animation);
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: slide,
                                child: child,
                              ),
                            );
                          },
                          child: KeyedSubtree(
                            key: ValueKey(
                              '${live.roomState}_${live.activeScene?.id}_${alertText != null}_${hasApprovedMic}_$_showMicDrawer',
                            ),
                            child: alertText != null
                                ? _buildUrgentAlertTakeover(alertText)
                                : (live.roomState != 'waiting' &&
                                      live.activeScene != null &&
                                      !hasApprovedMic &&
                                      !_showMicDrawer &&
                                      _isFullPageScene(live.activeScene!))
                                ? SceneView(
                                    scene: live.activeScene!,
                                    onSwitchRoom: (code) => ref
                                        .read(roomSessionProvider.notifier)
                                        .switchToRoom(code),
                                  )
                                : Center(
                                    child: SingleChildScrollView(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (live.roomState == 'waiting' ||
                                              live.activeScene == null)
                                            _buildWaitingLobby(live)
                                          else if (hasApprovedMic ||
                                              _showMicDrawer ||
                                              live.activeScene!.type == 'qa')
                                            AttendeeMicView(
                                              participantId:
                                                  widget.room.participantId,
                                              micQueue: live.micQueue,
                                              onRequestMic: (topic) => ref
                                                  .read(
                                                    roomLiveProvider.notifier,
                                                  )
                                                  .requestMic(topic),
                                              onCancelRequest: () => ref
                                                  .read(
                                                    roomLiveProvider.notifier,
                                                  )
                                                  .cancelMicRequest(),
                                              onSendVoiceBurst: (wavBytes) =>
                                                  ref
                                                      .read(
                                                        roomLiveProvider
                                                            .notifier,
                                                      )
                                                      .sendVoiceBurst(wavBytes),
                                            )
                                          else if (live.activeScene!.type ==
                                                  'poll' &&
                                              live.activePoll != null)
                                            AttendeePollView(
                                              poll: live.activePoll!,
                                              myVoteIndex: live.myVoteIndex,
                                              onVote: (optionIndex) => ref
                                                  .read(
                                                    roomLiveProvider.notifier,
                                                  )
                                                  .submitVote(
                                                    live.activePoll!.pollId,
                                                    optionIndex,
                                                  ),
                                            )
                                          else
                                            SceneView(
                                              scene: live.activeScene!,
                                              onSwitchRoom: (code) => ref
                                                  .read(
                                                    roomSessionProvider
                                                        .notifier,
                                                  )
                                                  .switchToRoom(code),
                                            ),
                                          if (live.captions.isNotEmpty) ...[
                                            const SizedBox(height: 16),
                                            LiveCaptionsCard(
                                              captions: live.captions,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      _buildWifiRangeBar(live),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWifiRangeBar(RoomLiveState live) {
    final mainCode = _resolveMainRoomCode(live);
    final leftSub = ref.watch(lastLeftSubRoomProvider);
    final hasHandoffContext =
        widget.room.parentRoomCode != null ||
        _linkedSubRooms.isNotEmpty ||
        mainCode != null ||
        (leftSub != null && widget.room.joinCode != leftSub.joinCode);
    if (!hasHandoffContext) {
      return const SizedBox.shrink();
    }
    final isStrong = _signalReading.status == WifiRangeStatus.inRange;
    final isWeak = _signalReading.status == WifiRangeStatus.weakSignal;
    final signalColor = isStrong
        ? const Color(0xFF4ADE80)
        : isWeak
        ? Colors.orangeAccent
        : Colors.redAccent;

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SyncGlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.wifi_rounded, color: signalColor, size: 16),
                const SizedBox(width: 6),
                Text(
                  '${_signalReading.rssi} dBm • ${widget.room.parentRoomCode != null ? 'Sub-Room' : 'Main Room'}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              children: [
                if (_linkedSubRooms.isNotEmpty)
                  TextButton(
                    onPressed: _showSubRoomsSheet,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text('Sub-Rooms (${_linkedSubRooms.length})'),
                  ),
                if (mainCode != null)
                  TextButton(
                    onPressed: () => _applySignalReading(
                      const WifiSignalReading(rssi: -88, isSimulated: true),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.orangeAccent,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Simulate Leave'),
                  ),
                if (leftSub != null && widget.room.joinCode != leftSub.joinCode)
                  FilledButton(
                    onPressed: () {
                      _returnNotifiedForCurrentLeave = false;
                      _applySignalReading(
                        const WifiSignalReading(rssi: -56, isSimulated: true),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text('Return to ${leftSub.title}'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaitingLobby(RoomLiveState live) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SyncStatusPill(
          label: 'Starting soon',
          showDot: true,
          dotColor: Colors.white,
        ),
        const SizedBox(height: 22),
        Text(
          "You're in, ${widget.room.nickname}.",
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 36),
        Text(
          '${live.participantCount}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 72,
            fontWeight: FontWeight.w900,
            height: 1.0,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          live.participantCount == 1 ? 'person in the room' : 'in the room',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.72),
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 56),
        Text(
          'Your screen updates automatically.',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.65),
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildUrgentAlertTakeover(String message) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: SyncStatusPill(label: 'FROM HOST'),
        ),
        const SizedBox(height: 20),
        Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            height: 1.2,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Just now',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 28),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: () {
              ref.read(roomLiveProvider.notifier).dismissAlert();
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
              shape: const StadiumBorder(),
            ),
            child: const Text('Dismiss'),
          ),
        ),
      ],
    );
  }
}
