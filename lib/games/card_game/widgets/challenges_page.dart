import 'dart:math';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import '../models/challenge.dart';
import '../state/state.dart';
import 'board_theme.dart';
import 'panel_pages.dart' show FitText;

class ChallengesPage extends StatelessWidget {
  final CardGameState state;
  final Widget tabs;
  final void Function(String challengeId) onToggle;

  const ChallengesPage({
    super.key,
    required this.state,
    required this.tabs,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final me = state.viewer;
    final challenges = me?.challenges ?? const <CardChallenge>[];
    return Container(
      color: boardOrange,
      child: Column(
        children: [
          tabs,
          Expanded(
            child: challenges.isEmpty
                ? const Center(
                    child: Text("No challenges left",
                        style: TextStyle(color: Colors.white, fontSize: 18)),
                  )
                : LayoutBuilder(builder: (context, constraints) {
                    final boxHeight =
                        max(60.0, (constraints.maxHeight - 40) / 3);
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                      itemCount: challenges.length,
                      itemExtent: boxHeight + 10,
                      itemBuilder: (context, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ChallengeBox(
                          challenge: challenges[i],
                          claimed: state.hasClaimed(me!.id, challenges[i].id),
                          enabled: state.canClaimNow,
                          onToggle: () => onToggle(challenges[i].id),
                        ),
                      ),
                    );
                  }),
          ),
        ],
      ),
    );
  }
}

class _ChallengeBox extends StatelessWidget {
  final CardChallenge challenge;
  final bool claimed;
  final bool enabled;
  final VoidCallback onToggle;

  const _ChallengeBox({
    required this.challenge,
    required this.claimed,
    required this.enabled,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final hint = claimed
        ? "Waiting for the host's verdict"
        : !enabled
            ? "Tick it once the hole is underway"
            : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AutoSizeText(challenge.title,
                    maxLines: 2,
                    minFontSize: 12,
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6)),
                const SizedBox(height: 2),
                Expanded(
                  child: FitText(challenge.description,
                      maxFontSize: 15, minFontSize: 9),
                ),
                if (hint != null)
                  Text(hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: Colors.grey.shade600)),
              ],
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 64,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(challenge.rewardNumber,
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: boardGreen)),
                  IconButton(
                    tooltip: claimed ? "Untick" : "Mark as completed",
                    iconSize: 44,
                    onPressed: enabled ? onToggle : null,
                    icon: Icon(claimed
                        ? Icons.check_circle
                        : Icons.check_circle_outline),
                    color: boardGreen,
                    disabledColor: claimed
                        ? boardGreen
                        : boardGreen.withValues(alpha: 0.35),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
