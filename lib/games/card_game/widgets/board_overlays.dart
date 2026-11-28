import 'package:flutter/material.dart';
import '../models/play_log_entry.dart';
import '../state/state.dart';
import 'board_theme.dart';

const _popDuration = Duration(milliseconds: 180);

String toastTitle(CardGameState state, CardPlayLogEntry e) =>
    "${state.nameOf(e.playerId)} played ${state.resolveCardById(e.cardId).displayTitle}";

(String, String)? playReference(CardGameState state, CardPlayLogEntry e) {
  final cancels = e.cancels;
  final index = cancels ?? e.reverses;
  if (index == null || index < 0 || index >= state.playLog.length) return null;
  final other = state.playLog[index];
  return (
    cancels != null ? 'cancels' : 'reverses',
    "${state.nameOf(other.playerId)}'s "
        "${state.resolveCardById(other.cardId).displayTitle}",
  );
}

String toastDetail(CardGameState state, CardPlayLogEntry e) {
  final ref = playReference(state, e);
  if (ref != null) {
    return "${ref.$1[0].toUpperCase()}${ref.$1.substring(1)}: ${ref.$2}";
  }
  return e.effectiveTargetId == null
      ? "No target"
      : "Affects: ${state.nameOf(e.effectiveTargetId)}";
}

class PlayToast extends StatelessWidget {
  final bool visible;
  final List<CardPlayLogEntry> entries;
  final CardGameState state;

  const PlayToast({
    super.key,
    required this.visible,
    required this.entries,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedScale(
        scale: visible ? 1 : 0,
        alignment: Alignment.bottomLeft,
        duration: _popDuration,
        curve: Curves.easeOutBack,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: _popDuration,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 300),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < entries.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  Text(toastTitle(state, entries[i]),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold)),
                  Text(toastDetail(state, entries[i]),
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 14)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HistoryPanel extends StatefulWidget {
  final bool open;
  final CardGameState state;

  const HistoryPanel({super.key, required this.open, required this.state});

  @override
  State<HistoryPanel> createState() => _HistoryPanelState();
}

class _HistoryPanelState extends State<HistoryPanel> {
  final Set<int> _expanded = {};

  bool get open => widget.open;
  CardGameState get state => widget.state;

  @override
  void didUpdateWidget(HistoryPanel old) {
    super.didUpdateWidget(old);
    if (widget.open && !old.open) _expanded.clear();
  }

  @override
  Widget build(BuildContext context) {
    final byHole = <int, List<(int, CardPlayLogEntry)>>{};
    for (var (i, e) in state.playLog.indexed) {
      byHole.putIfAbsent(e.hole, () => []).add((i, e));
    }
    final holes = byHole.keys.toList()..sort((a, b) => b.compareTo(a));
    final maxHeight = MediaQuery.of(context).size.height * 0.5;

    return IgnorePointer(
      ignoring: !open,
      child: AnimatedScale(
        scale: open ? 1 : 0,
        alignment: Alignment.bottomLeft,
        duration: _popDuration,
        curve: Curves.easeOut,
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 320, maxHeight: maxHeight),
            child: holes.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text("No powers played yet.",
                        style: TextStyle(fontSize: 16)),
                  )
                : ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(14),
                    children: [
                      for (var hole in holes) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 6, bottom: 4),
                          child: Text("Hole $hole",
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: boardGreen)),
                        ),
                        for (var (i, e) in byHole[hole]!) _row(i, e),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  String _playSubtitle(CardPlayLogEntry e) {
    final name = state.nameOf(e.playerId);
    final ref = playReference(state, e);
    if (ref != null) return "$name → ${ref.$1} ${ref.$2}";
    if (e.targetId == null) return "$name (no target)";
    final reversed = e.redirectedTo != null ? " (sent back)" : "";
    return "$name → ${state.nameOf(e.targetId)}$reversed";
  }

  Widget _row(int index, CardPlayLogEntry e) {
    final card = state.resolveCardById(e.cardId);
    final unfolded = _expanded.contains(index);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(
          () => unfolded ? _expanded.remove(index) : _expanded.add(index)),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      e.cancelled
                          ? "${card.displayTitle} (cancelled)"
                          : card.displayTitle,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          decoration:
                              e.cancelled ? TextDecoration.lineThrough : null)),
                  Text(_playSubtitle(e),
                      style:
                          TextStyle(fontSize: 14, color: Colors.grey.shade700)),
                  if (unfolded)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                          card.descriptionFor(e.effectiveTargetId == null
                              ? null
                              : state.nameOf(e.effectiveTargetId)),
                          style: const TextStyle(fontSize: 14)),
                    ),
                ],
              ),
            ),
            Icon(unfolded ? Icons.expand_less : Icons.expand_more,
                size: 20, color: Colors.grey.shade600),
          ],
        ),
      ),
    );
  }
}
