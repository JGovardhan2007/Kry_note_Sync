import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keynote_client/keynote_client.dart';

import '../../core/sync_theme.dart';
import '../../providers/room_provider.dart';
import '../../widgets/animated_sync_background.dart';

/// Session recap screen matching `09_Session_Wrapped`.
class SessionRecapScreen extends ConsumerWidget {
  const SessionRecapScreen({
    super.key,
    required this.roomTitle,
    required this.joinCode,
    required this.summary,
    this.isHost = false,
  });

  final String roomTitle;
  final String joinCode;
  final RoomSummary? summary;
  final bool isHost;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totalParticipants = summary?.totalParticipants ?? 0;
    final polls = summary?.polls ?? const <PollSummary>[];
    final speakers = summary?.questionsAnswered ?? const <MicRequest>[];

    final totalVotes = polls.fold<int>(0, (acc, p) => acc + p.totalVotes);

    return Scaffold(
      backgroundColor: SyncTheme.obsidian,
      body: AnimatedSyncBackground(
        baseColor: SyncTheme.obsidian,
        primaryGlow: const Color(0xFF531396),
        secondaryGlow: const Color(0xFF8B16C9),
        showHairlines: false,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                children: [
                  // Story progress bar + Close button
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: List.generate(
                            5,
                            (i) => Expanded(
                              child: Container(
                                height: 3,
                                margin: EdgeInsets.only(right: i < 4 ? 5 : 0),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  color: i == 0
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.25),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        tooltip: isHost ? 'Back to Dashboard' : 'Back to Home',
                        onPressed: () {
                          if (isHost) {
                            ref
                                .read(roomSessionProvider.notifier)
                                .exitToHostDashboard();
                          } else {
                            ref.read(roomSessionProvider.notifier).leaveRoom();
                          }
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Side-by-side Wrapped cards
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: SyncTheme.sceneGradient('welcome'),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Spacer(),
                                Text(
                                  '$totalParticipants',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 48,
                                    fontWeight: FontWeight.w900,
                                    height: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'people\nsynced\ntogether.',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    height: 1.2,
                                  ),
                                ),
                                const Spacer(),
                                SyncStatusPill(
                                  label: '$roomTitle • #$joinCode',
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: SyncTheme.sceneGradient('poll'),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SYNC',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.75),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  roomTitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _WrappedStat(
                                  value: '$totalVotes',
                                  label: 'poll votes',
                                ),
                                const SizedBox(height: 14),
                                _WrappedStat(
                                  value: '${speakers.length}',
                                  label: 'voices heard',
                                ),
                                const SizedBox(height: 14),
                                _WrappedStat(
                                  value: '${polls.length}',
                                  label: 'live polls',
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton(
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(
                                          text:
                                              '$roomTitle (#$joinCode) on Sync: $totalParticipants synced, $totalVotes votes, ${speakers.length} voices heard.',
                                        ),
                                      );
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text('Recap copied!'),
                                        ),
                                      );
                                    },
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: Colors.black,
                                      shape: const StadiumBorder(),
                                    ),
                                    child: const Text(
                                      'Share Recap',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Center(
                                  child: TextButton(
                                    onPressed: () {
                                      ref
                                          .read(roomSessionProvider.notifier)
                                          .leaveRoom();
                                    },
                                    child: Text(
                                      'Join another room',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.8,
                                        ),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (polls.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const Text(
                      'Poll Breakdown',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...polls.map(
                      (poll) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: SyncGlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                poll.question,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ...List.generate(poll.options.length, (i) {
                                final count = i < poll.counts.length
                                    ? poll.counts[i]
                                    : 0;
                                final pct = poll.totalVotes > 0
                                    ? ((count / poll.totalVotes) * 100).round()
                                    : 0;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          poll.options[i],
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.85,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '$count ($pct%)',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (speakers.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Voices Heard',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SyncGlassCard(
                      child: Column(
                        children: speakers
                            .map(
                              (s) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(
                                  Icons.mic_rounded,
                                  color: Colors.white,
                                ),
                                title: Text(
                                  s.nickname,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: s.topic != null
                                    ? Text(
                                        s.topic!,
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.7,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WrappedStat extends StatelessWidget {
  const _WrappedStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w900,
            height: 1.0,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
