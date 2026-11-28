import 'package:flutter/material.dart';
import '../models/challenge.dart';
import '../models/chicken_race.dart';
import '../models/hole_rules.dart';
import '../models/player.dart';
import '../state/state.dart';
import 'board_theme.dart';

Future<void> showScoreSettleDialog(BuildContext context, CardGameState state,
    {int? reviewHole}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ScoreSettleDialog(state: state, reviewHole: reviewHole),
  );
  if (confirmed != true && reviewHole == null) state.cancelScoring();
}

class _ScoreSettleDialog extends StatefulWidget {
  final CardGameState state;
  final int? reviewHole;

  const _ScoreSettleDialog({required this.state, this.reviewHole});

  @override
  State<_ScoreSettleDialog> createState() => _ScoreSettleDialogState();
}

class _ScoreSettleDialogState extends State<_ScoreSettleDialog> {
  late final Map<String, int> _picks = {
    for (var p in widget.state.players) p.id: _startIndex(p.id),
  };

  int _startIndex(String playerId) {
    final saved = widget.reviewHole == null
        ? null
        : widget.state.holeResultFor(widget.reviewHole!)?[playerId];
    final index = scoreOptions.indexWhere((o) => o.delta == saved);
    return index == -1 ? parScoreIndex : index;
  }

  late final List<ChallengeClaim> _claims =
      widget.reviewHole == null ? widget.state.claims : const [];
  final Map<String, bool> _verdicts = {};

  late final List<ChickenRace> _races =
      widget.reviewHole == null && !widget.state.isLastHole
          ? widget.state.chickenRaces
          : const [];
  final Map<String, String> _raceWinners = {};

  late final List<CardGamePlayer> _uncuffers =
      widget.reviewHole == null ? widget.state.uncuffRequesters : const [];
  final Map<String, bool> _uncuffVerdicts = {};

  bool get _allDecided =>
      _claims.every((c) => _verdicts.containsKey(c.key)) &&
      _uncuffers.every((p) => _uncuffVerdicts.containsKey(p.id));

  void _step(String playerId, int by) {
    setState(() {
      _picks[playerId] =
          (_picks[playerId]! + by).clamp(0, scoreOptions.length - 1);
    });
  }

  Widget _uncuffRow(CardGamePlayer player) {
    final verdict = _uncuffVerdicts[player.id];
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(player.name,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
          IconButton(
            tooltip: "Keep cuffed",
            icon: Icon(verdict == false ? Icons.cancel : Icons.cancel_outlined),
            color: verdict == false ? Colors.red : Colors.grey,
            onPressed: () => setState(() => _uncuffVerdicts[player.id] = false),
          ),
          IconButton(
            tooltip: "Let them go",
            icon: Icon(verdict == true
                ? Icons.check_circle
                : Icons.check_circle_outline),
            color: verdict == true ? boardGreen : Colors.grey,
            onPressed: () => setState(() => _uncuffVerdicts[player.id] = true),
          ),
        ],
      ),
    );
  }

  Widget _raceRow(ChickenRace race) {
    final state = widget.state;
    final chosen = _raceWinners[race.id];
    Widget chip(String label, String? winnerId) => ChoiceChip(
          label: Text(label),
          selected: chosen == winnerId,
          selectedColor: boardGreen.withValues(alpha: 0.3),
          onSelected: (_) => setState(() {
            if (winnerId == null) {
              _raceWinners.remove(race.id);
            } else {
              _raceWinners[race.id] = winnerId;
            }
          }),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              "${state.nameOf(race.playerId)} vs ${state.nameOf(race.targetId)}",
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          Wrap(
            spacing: 8,
            children: [
              chip(state.nameOf(race.playerId), race.playerId),
              chip(state.nameOf(race.targetId), race.targetId),
              chip("Nobody won", null),
            ],
          ),
        ],
      ),
    );
  }

  Widget _claimRow(ChallengeClaim claim) {
    final verdict = _verdicts[claim.key];
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(claim.player.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
                Text(
                    "${claim.challenge.title} (${claim.challenge.rewardLabel})",
                    style:
                        TextStyle(fontSize: 14, color: Colors.grey.shade700)),
              ],
            ),
          ),
          IconButton(
            tooltip: "Deny",
            icon: Icon(verdict == false ? Icons.cancel : Icons.cancel_outlined),
            color: verdict == false ? Colors.red : Colors.grey,
            onPressed: () => setState(() => _verdicts[claim.key] = false),
          ),
          IconButton(
            tooltip: "Accept",
            icon: Icon(verdict == true
                ? Icons.check_circle
                : Icons.check_circle_outline),
            color: verdict == true ? boardGreen : Colors.grey,
            onPressed: () => setState(() => _verdicts[claim.key] = true),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
          widget.reviewHole == null
              ? "Settle Hole ${widget.state.currentHole}"
              : "Correct Hole ${widget.reviewHole}",
          textAlign: TextAlign.center),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var p in widget.state.players)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(p.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        color: boardGreen,
                        onPressed:
                            _picks[p.id]! > 0 ? () => _step(p.id, -1) : null,
                      ),
                      SizedBox(
                        width: 84,
                        child: Text(scoreOptions[_picks[p.id]!].label,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        color: boardGreen,
                        onPressed: _picks[p.id]! < scoreOptions.length - 1
                            ? () => _step(p.id, 1)
                            : null,
                      ),
                    ],
                  ),
                ),
              if (_claims.isNotEmpty) ...[
                const Divider(height: 24),
                const Text("Challenges completed?",
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                for (var claim in _claims) _claimRow(claim),
              ],
              if (_uncuffers.isNotEmpty) ...[
                const Divider(height: 24),
                const Text("Uncuffed?",
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                    "They say they hit a putt without touching the chains. "
                    "If you deny it, they stay cuffed.",
                    style:
                        TextStyle(fontSize: 14, color: Colors.grey.shade700)),
                for (var p in _uncuffers) _uncuffRow(p),
              ],
              if (_races.isNotEmpty) ...[
                const Divider(height: 24),
                const Text("Chicken Race",
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                    "Who won this hole against the other? The winner picks a "
                    "card from the deck. If nobody did, the race carries on "
                    "to the next hole.",
                    style:
                        TextStyle(fontSize: 14, color: Colors.grey.shade700)),
                for (var race in _races) _raceRow(race),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: boardGreen, foregroundColor: Colors.white),
          onPressed: !_allDecided
              ? null
              : () {
                  final scores = {
                    for (var e in _picks.entries)
                      e.key: scoreOptions[e.value].delta,
                  };
                  final review = widget.reviewHole;
                  if (review == null) {
                    widget.state.endHole(scores,
                        raceWinners: Map.of(_raceWinners),
                        acceptedUncuffs: {
                          for (var e in _uncuffVerdicts.entries)
                            if (e.value) e.key,
                        },
                        acceptedClaims: {
                          for (var e in _verdicts.entries)
                            if (e.value) e.key,
                        });
                  } else {
                    widget.state.correctHole(review, scores);
                  }
                  Navigator.pop(context, true);
                },
          child: const Text("Confirm"),
        ),
      ],
    );
  }
}
