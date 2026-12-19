import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keynote_client/keynote_client.dart';

import '../../core/notification_service.dart';
import '../../core/sync_theme.dart';
import '../../providers/room_provider.dart';
import '../../providers/room_stream_provider.dart';
import '../../widgets/mic_panel.dart';
import '../../widgets/permission_dialog.dart';
import '../../widgets/poll_panel.dart';
import '../../widgets/scene_view.dart';
import 'session_recap_screen.dart';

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

  @override
  void dispose() {
    _checkInController.dispose();
    super.dispose();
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

    return Scaffold(
      backgroundColor: SyncTheme.obsidian,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 450),
        decoration: BoxDecoration(
          gradient: SyncTheme.sceneGradient(gradientType),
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
                                    color: Colors.white.withValues(alpha: 0.55),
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
                      child: alertText != null
                          ? _buildUrgentAlertTakeover(alertText)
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
                                            .read(roomLiveProvider.notifier)
                                            .requestMic(topic),
                                        onCancelRequest: () => ref
                                            .read(roomLiveProvider.notifier)
                                            .cancelMicRequest(),
                                        onSendVoiceBurst: (wavBytes) => ref
                                            .read(roomLiveProvider.notifier)
                                            .sendVoiceBurst(wavBytes),
                                      )
                                    else if (live.activeScene!.type == 'poll' &&
                                        live.activePoll != null)
                                      AttendeePollView(
                                        poll: live.activePoll!,
                                        myVoteIndex: live.myVoteIndex,
                                        onVote: (optionIndex) => ref
                                            .read(roomLiveProvider.notifier)
                                            .submitVote(
                                              live.activePoll!.pollId,
                                              optionIndex,
                                            ),
                                      )
                                    else
                                      SceneView(scene: live.activeScene!),
                                    if (live.captions.isNotEmpty) ...[
                                      const SizedBox(height: 16),
                                      LiveCaptionsCard(captions: live.captions),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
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
