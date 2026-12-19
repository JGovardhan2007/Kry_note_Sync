import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keynote_client/keynote_client.dart';
import 'package:record/record.dart';

import '../../core/acoustic_chime.dart';
import '../../providers/room_provider.dart';
import '../../widgets/animated_sync_background.dart';
import '../../widgets/permission_dialog.dart';
import '../../widgets/sync_logo.dart';

class LandingScreen extends ConsumerStatefulWidget {
  const LandingScreen({super.key});

  @override
  ConsumerState<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends ConsumerState<LandingScreen> {
  final _joinCodeController = TextEditingController();
  final _attendeeNicknameController = TextEditingController();
  final _roomTitleController = TextEditingController();
  final _hostNicknameController = TextEditingController();
  final _parentRoomCodeController = TextEditingController();

  RoomPreview? _invitation;
  String? _localError;
  bool _isCheckingCode = false;
  bool _isListeningChime = false;
  String? _chimeStatus;

  @override
  void initState() {
    super.initState();
    final prefilledCode = Uri.base.queryParameters['code'];
    if (prefilledCode != null && RegExp(r'^\d{4}$').hasMatch(prefilledCode)) {
      _joinCodeController.text = prefilledCode;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadInvitation(prefilledCode);
      });
    }
  }

  @override
  void dispose() {
    _joinCodeController.dispose();
    _attendeeNicknameController.dispose();
    _roomTitleController.dispose();
    _hostNicknameController.dispose();
    _parentRoomCodeController.dispose();
    super.dispose();
  }

  Future<void> _loadInvitation(String code) async {
    setState(() {
      _isCheckingCode = true;
      _localError = null;
    });
    try {
      final preview = await ref
          .read(roomSessionProvider.notifier)
          .fetchRoomPreview(code);
      if (mounted) {
        setState(() {
          _invitation = preview;
          _localError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _localError = formatRoomError(e);
        });
      }
    } finally {
      if (mounted) setState(() => _isCheckingCode = false);
    }
  }

  Future<void> _acceptInvitation() async {
    final invite = _invitation;
    if (invite == null) return;
    await ref
        .read(roomSessionProvider.notifier)
        .joinRoom(
          joinCode: invite.joinCode,
          nickname: _attendeeNicknameController.text,
        );
  }

  void _declineInvitation() {
    setState(() {
      _invitation = null;
      _localError = null;
      _chimeStatus = null;
    });
  }

  Future<void> _listenForChime() async {
    if (_isListeningChime) return;
    final approved = await showPermissionApprovalDialog(
      context,
      icon: Icons.graphic_eq_rounded,
      title: 'Allow Microphone Access?',
      reason:
          'Sync listens for 1.5 seconds to detect the room chime nearby. Audio stays on your device and is never saved.',
      allowLabel: 'Allow Mic',
    );
    if (!approved || !mounted) return;

    final recorder = AudioRecorder();
    final pcm = <int>[];
    StreamSubscription<Uint8List>? sub;

    setState(() {
      _isListeningChime = true;
      _chimeStatus = 'Listening for room chime...';
      _localError = null;
    });

    try {
      final ok = await recorder.hasPermission();
      if (!ok) {
        if (mounted) {
          setState(
            () => _chimeStatus = 'Mic permission needed to hear room chime.',
          );
        }
        return;
      }

      final stream = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: AcousticChime.sampleRate,
          numChannels: 1,
        ),
      );
      sub = stream.listen(pcm.addAll);
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      await sub.cancel();
      await recorder.stop();

      final detected = AcousticChime.detectRoomChime(Uint8List.fromList(pcm));
      if (mounted) {
        if (detected) {
          setState(() => _chimeStatus = 'Chime heard! Enter the 4-digit code.');
          _showConnectSheet();
        } else {
          setState(() {
            _chimeStatus = 'No chime detected. Tap Connect to enter code.';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _chimeStatus = 'Chime unavailable: $e');
      }
    } finally {
      await sub?.cancel();
      await recorder.dispose();
      if (mounted) setState(() => _isListeningChime = false);
    }
  }

  Future<void> _showConnectSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF141110),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Connect to a Room',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Enter the 4-digit code shown on the host screen.',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.65)),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _joinCodeController,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: 12,
              ),
              decoration: InputDecoration(
                hintText: '1234',
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.25),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE85A1B)),
                ),
              ),
              onSubmitted: (code) {
                Navigator.pop(sheetContext);
                _loadInvitation(code);
              },
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                final code = _joinCodeController.text;
                Navigator.pop(sheetContext);
                _loadInvitation(code);
              },
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFE85A1B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Connect',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showHostSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF141110),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Host a Room',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _roomTitleController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Session Title',
                labelStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE85A1B)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _hostNicknameController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Your Name',
                labelStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE85A1B)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _parentRoomCodeController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                counterText: '',
                labelText: 'Main Room Code (optional, for Sub-Rooms)',
                labelStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE85A1B)),
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () {
                final parentCode = _parentRoomCodeController.text.trim();
                Navigator.pop(sheetContext);
                ref
                    .read(roomSessionProvider.notifier)
                    .createRoom(
                      title: _roomTitleController.text,
                      hostNickname: _hostNicknameController.text,
                      parentRoomCode: parentCode.isEmpty ? null : parentCode,
                    );
              },
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Create Room',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roomAsync = ref.watch(roomSessionProvider);
    final isLoading = roomAsync.isLoading || _isCheckingCode;
    final errorMessage =
        _localError ??
        (roomAsync.hasError ? formatRoomError(roomAsync.error!) : null);

    return Scaffold(
      backgroundColor: const Color(0xFF070606),
      body: AnimatedSyncBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: _invitation != null
                ? _buildInvitationView(
                    context,
                    _invitation!,
                    isLoading: isLoading,
                    errorMessage: errorMessage,
                  )
                : _buildMinimalSplashView(
                    context,
                    isLoading: isLoading,
                    errorMessage: errorMessage,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildMinimalSplashView(
    BuildContext context, {
    required bool isLoading,
    required String? errorMessage,
  }) {
    return Column(
      children: [
        const Spacer(flex: 3),
        // Center Logo & Name
        const SyncLogo(width: 156, height: 80),
        const SizedBox(height: 16),
        const Text(
          'Sync',
          style: TextStyle(
            color: Colors.white,
            fontSize: 42,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
          ),
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.redAccent.withValues(alpha: 0.5),
              ),
            ),
            child: Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        ],
        if (_chimeStatus != null) ...[
          const SizedBox(height: 12),
          Text(
            _chimeStatus!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 13,
            ),
          ),
        ],
        const Spacer(flex: 3),
        // Bottom Tagline & Minimal Controls (inspired by attached reference)
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'One shared layer for your physical room.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            _GlassCircleButton(
              tooltip: 'Listen for Room Chime',
              icon: _isListeningChime
                  ? Icons.hearing_rounded
                  : Icons.graphic_eq_rounded,
              onPressed: isLoading ? null : _listenForChime,
            ),
            const SizedBox(width: 10),
            _GlassCircleButton(
              tooltip: 'Host a Room',
              icon: Icons.hub_rounded,
              onPressed: isLoading ? null : _showHostSheet,
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: isLoading ? null : _showConnectSheet,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 16,
                ),
                shape: const StadiumBorder(),
              ),
              icon: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.arrow_forward_rounded),
              label: const Text(
                'Connect',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInvitationView(
    BuildContext context,
    RoomPreview invite, {
    required bool isLoading,
    required String? errorMessage,
  }) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.18),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFFE85A1B,
                          ).withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: const Color(0xFFE85A1B),
                          ),
                        ),
                        child: Text(
                          'ROOM INVITATION • #${invite.joinCode}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        invite.state.toUpperCase(),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    invite.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Hosted by ${invite.hostName} • ${invite.participantCount} in room',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 14,
                    ),
                  ),
                  if (invite.parentRoomCode != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Sub-Room of ${invite.parentRoomTitle ?? 'Main Room'} (#${invite.parentRoomCode})',
                      style: const TextStyle(
                        color: Color(0xFF9E8CFF),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (errorMessage != null) ...[
                    Text(
                      errorMessage,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _attendeeNicknameController,
                    enabled: !isLoading,
                    style: const TextStyle(color: Colors.white),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => isLoading ? null : _acceptInvitation(),
                    decoration: InputDecoration(
                      labelText: 'Your Nickname',
                      labelStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                      prefixIcon: const Icon(
                        Icons.person_outline_rounded,
                        color: Colors.white70,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFE85A1B)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: isLoading ? null : _declineInvitation,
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
                          child: const Text('Decline'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: isLoading ? null : _acceptInvitation,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Accept & Join',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                        ),
                      ),
                    ],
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

class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.14),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
            ),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}
