import 'package:flutter/material.dart';
import 'package:keynote_client/keynote_client.dart';

import '../core/sync_theme.dart';

/// Attendee-facing live poll card matching `06_Scene_Live_Poll`.
class AttendeePollView extends StatefulWidget {
  const AttendeePollView({
    super.key,
    required this.poll,
    required this.myVoteIndex,
    required this.onVote,
  });

  final PollSummary poll;
  final int? myVoteIndex;
  final Future<void> Function(int optionIndex) onVote;

  @override
  State<AttendeePollView> createState() => _AttendeePollViewState();
}

class _AttendeePollViewState extends State<AttendeePollView> {
  int? _submittingIndex;

  Future<void> _handleVote(int index) async {
    if (!widget.poll.isOpen || _submittingIndex != null) return;
    setState(() => _submittingIndex = index);
    try {
      await widget.onVote(index);
    } finally {
      if (mounted) setState(() => _submittingIndex = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final poll = widget.poll;
    final showResults = widget.myVoteIndex != null || !poll.isOpen;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: SyncStatusPill(
            label: poll.isOpen
                ? 'LIVE POLL • ${poll.totalVotes} votes'
                : 'POLL CLOSED • ${poll.totalVotes} votes',
            showDot: poll.isOpen,
            dotColor: const Color(0xFF4ADE80),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          poll.question,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            height: 1.18,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 24),
        ...List.generate(poll.options.length, (index) {
          final label = poll.options[index];
          final count = index < poll.counts.length ? poll.counts[index] : 0;
          final fraction = poll.totalVotes > 0 ? count / poll.totalVotes : 0.0;
          final pct = (fraction * 100).round();
          final isSelected = widget.myVoteIndex == index;
          final isBusy = _submittingIndex == index;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: poll.isOpen ? () => _handleVote(index) : null,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    width: isSelected ? 1.8 : 1,
                    color: isSelected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    if (showResults)
                      Positioned.fill(
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: fraction,
                          child: Container(
                            color: Colors.white.withValues(
                              alpha: isSelected ? 0.22 : 0.1,
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          if (isBusy)
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          else
                            Icon(
                              isSelected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 20,
                              color: isSelected
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.55),
                            ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              label,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          if (showResults)
                            Text(
                              '$pct%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        if (widget.myVoteIndex != null) ...[
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.check_rounded,
                size: 16,
                color: Colors.white.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 6),
              Text(
                'Vote saved',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Host-facing live poll results card matching `04_Host_Mobile_Polls`.
class HostPollCard extends StatelessWidget {
  const HostPollCard({
    super.key,
    required this.poll,
    required this.isBusy,
    required this.onLaunchPoll,
    required this.onClosePoll,
  });

  final PollSummary? poll;
  final bool isBusy;
  final VoidCallback onLaunchPoll;
  final Future<void> Function(int pollId) onClosePoll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Text(
              'Live Polls',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: isBusy ? null : onLaunchPoll,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'New',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (poll == null)
          SyncGlassCard(
            child: Text(
              'No poll launched yet. Tap + New to push a live poll to every phone.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 13,
              ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: SyncTheme.sceneGradient('poll'),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: SyncStatusPill(
                    label: poll!.isOpen
                        ? 'ACTIVE • ${poll!.totalVotes} votes'
                        : 'CLOSED • ${poll!.totalVotes} votes',
                    showDot: poll!.isOpen,
                    dotColor: const Color(0xFF4ADE80),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  poll!.question,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                ...List.generate(poll!.options.length, (i) {
                  final count = i < poll!.counts.length ? poll!.counts[i] : 0;
                  final fraction = poll!.totalVotes > 0
                      ? count / poll!.totalVotes
                      : 0.0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                poll!.options[i],
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              '${(fraction * 100).round()}%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: fraction,
                            minHeight: 6,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.16,
                            ),
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                if (poll!.isOpen) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton(
                      onPressed: isBusy
                          ? null
                          : () => onClosePoll(poll!.pollId),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('Close Poll'),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
