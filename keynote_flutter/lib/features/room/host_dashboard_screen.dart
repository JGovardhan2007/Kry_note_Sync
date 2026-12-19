import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/sync_theme.dart';
import '../../providers/room_provider.dart';
import '../../widgets/animated_sync_background.dart';

class HostDashboardScreen extends ConsumerStatefulWidget {
  const HostDashboardScreen({super.key});

  @override
  ConsumerState<HostDashboardScreen> createState() =>
      _HostDashboardScreenState();
}

class _HostDashboardScreenState extends ConsumerState<HostDashboardScreen> {
  final _titleCtrl = TextEditingController();
  final _nameCtrl = TextEditingController(text: 'Host');
  final _parentCodeCtrl = TextEditingController();

  @override
  void dispose() {
    _titleCtrl.dispose();
    _nameCtrl.dispose();
    _parentCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _showCreateRoomSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14111A),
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
              'New Room / Draft',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Created in Draft mode so you can set up scenes, 3D models, and polls before starting.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 16),
            _DashInput(
              controller: _titleCtrl,
              label: 'Event / Room Title',
              hint: 'e.g. Campus AI Hack',
            ),
            const SizedBox(height: 12),
            _DashInput(
              controller: _nameCtrl,
              label: 'Your Name',
              hint: 'e.g. Aarav',
            ),
            const SizedBox(height: 12),
            _DashInput(
              controller: _parentCodeCtrl,
              label: 'Main Room Code (optional, for Sub-Rooms)',
              hint: '4-digit code',
              keyboardType: TextInputType.number,
              maxLength: 4,
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () {
                final title = _titleCtrl.text.trim();
                final name = _nameCtrl.text.trim();
                final parent = _parentCodeCtrl.text.trim();
                if (title.isEmpty || name.isEmpty) return;
                Navigator.pop(sheetContext);
                _titleCtrl.clear();
                _parentCodeCtrl.clear();
                ref
                    .read(roomSessionProvider.notifier)
                    .createRoom(
                      title: title,
                      hostNickname: name,
                      parentRoomCode: parent.isEmpty ? null : parent,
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
                'Create Draft Room',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roomsAsync = ref.watch(hostedRoomsProvider);
    final rooms = roomsAsync.valueOrNull ?? const <HostedRoomEntry>[];

    final activeRooms = rooms.where((r) => r.state != 'ended').toList();
    final draftCount = rooms.where((r) => r.state == 'waiting').length;
    final endedRooms = rooms.where((r) => r.state == 'ended').toList();
    final featured = activeRooms.isNotEmpty ? activeRooms.first : null;

    return Scaffold(
      backgroundColor: SyncTheme.obsidian,
      body: AnimatedSyncBackground(
        baseColor: SyncTheme.obsidian,
        primaryGlow: const Color(0xFF5B21B6),
        secondaryGlow: const Color(0xFF8B16C9),
        showHairlines: false,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Back to Home',
                          onPressed: () {
                            ref.read(hostDashboardOpenProvider.notifier).state =
                                false;
                          },
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const Text(
                          'SYNC',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const SyncStatusPill(label: 'Host'),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Refresh Rooms',
                          onPressed: () {
                            ref.read(hostedRoomsProvider.notifier).refreshAll();
                          },
                          icon: Icon(
                            Icons.refresh_rounded,
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Welcome back.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ListView(
                        children: [
                          if (featured != null) ...[
                            _FeaturedRoomCard(
                              room: featured,
                              onOpen: () => ref
                                  .read(roomSessionProvider.notifier)
                                  .openHostedRoom(featured),
                            ),
                            const SizedBox(height: 14),
                          ] else ...[
                            SyncGlassCard(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'No rooms yet',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Create a Draft room now to set up scenes, themes, 3D models, and polls before your event.',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.72,
                                      ),
                                      fontSize: 13,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          Row(
                            children: [
                              Expanded(
                                child: _StatTile(
                                  value: '${rooms.length}',
                                  label: 'Rooms',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _StatTile(
                                  value: '$draftCount',
                                  label: 'Drafts',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _StatTile(
                                  value: '${endedRooms.length}',
                                  label: 'Ended',
                                ),
                              ),
                            ],
                          ),
                          if (activeRooms.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            const Text(
                              'Drafts & Live Rooms',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ...activeRooms.map(
                              (r) => _HostedRoomRow(
                                room: r,
                                onOpen: () => ref
                                    .read(roomSessionProvider.notifier)
                                    .openHostedRoom(r),
                                onRemove: () => ref
                                    .read(hostedRoomsProvider.notifier)
                                    .removeRoom(r.roomId),
                              ),
                            ),
                          ],
                          if (endedRooms.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            const Text(
                              'Recent Ended Rooms',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ...endedRooms.map(
                              (r) => _HostedRoomRow(
                                room: r,
                                onOpen: null,
                                onRemove: () => ref
                                    .read(hostedRoomsProvider.notifier)
                                    .removeRoom(r.roomId),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _showCreateRoomSheet,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text(
                        'Create New Room',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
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
}

class _FeaturedRoomCard extends StatelessWidget {
  const _FeaturedRoomCard({required this.room, required this.onOpen});

  final HostedRoomEntry room;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final isLive = room.state == 'live';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF531396), Color(0xFF8B16C9)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SyncStatusPill(
                label: isLive ? 'LIVE' : 'DRAFT',
                showDot: true,
                dotColor: isLive ? const Color(0xFF4ADE80) : Colors.amberAccent,
              ),
              const SizedBox(width: 10),
              Text(
                room.joinCode,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            room.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${room.participantCount} synced${room.parentRoomCode != null ? ' • Sub-Room of #${room.parentRoomCode}' : ''}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onOpen,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                isLive ? 'Open Control' : 'Edit & Start Draft',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SyncGlassCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      borderRadius: 16,
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _HostedRoomRow extends StatelessWidget {
  const _HostedRoomRow({
    required this.room,
    required this.onOpen,
    required this.onRemove,
  });

  final HostedRoomEntry room;
  final VoidCallback? onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isEnded = room.state == 'ended';
    final isLive = room.state == 'live';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SyncGlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        borderRadius: 16,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Code ${room.joinCode} • ${room.participantCount} synced',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (isEnded)
              const SyncStatusPill(label: 'Ended')
            else if (onOpen != null)
              FilledButton(
                onPressed: onOpen,
                style: FilledButton.styleFrom(
                  backgroundColor: isLive
                      ? const Color(0xFF4ADE80)
                      : Colors.white,
                  foregroundColor: Colors.black,
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(
                  isLive ? 'Live' : 'Open',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            IconButton(
              tooltip: 'Remove from list',
              onPressed: onRemove,
              icon: Icon(
                Icons.close_rounded,
                size: 18,
                color: Colors.white.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashInput extends StatelessWidget {
  const _DashInput({
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType,
    this.maxLength,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLength: maxLength,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        counterText: '',
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.35)),
        labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF8B16C9)),
        ),
      ),
    );
  }
}
