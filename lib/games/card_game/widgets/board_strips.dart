import 'dart:math';
import 'package:flutter/material.dart';
import '../models/hole_rules.dart';
import '../models/player.dart';
import '../state/state.dart';
import 'board_theme.dart';

class PlayersStrip extends StatelessWidget {
  final CardGameState state;

  const PlayersStrip({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final viewerId = state.viewer?.id;
    final ranked = [...state.players.indexed]..sort((a, b) {
        final byScore = a.$2.totalScore.compareTo(b.$2.totalScore);
        return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
      });
    return LayoutBuilder(builder: (context, constraints) {
      final tileWidth = constraints.maxWidth / 4;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var (_, p) in ranked)
                SizedBox(
                  width: tileWidth,
                  child: _PlayerTile(
                    player: p,
                    diameter: min(tileWidth - 16, 64),
                    selected: p.id == viewerId,
                    showReady: state.stage == CardHoleStage.preHole &&
                        !state.finished &&
                        state.isReady(p.id),
                    onTap: state.isOnline ? null : () => state.selectViewer(p),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }
}

class _PlayerTile extends StatelessWidget {
  final CardGamePlayer player;
  final double diameter;
  final bool selected;
  final bool showReady;
  final VoidCallback? onTap;

  const _PlayerTile({
    required this.player,
    required this.diameter,
    required this.selected,
    required this.showReady,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: diameter,
                height: diameter,
                padding: const EdgeInsets.all(4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? boardGreen : boardGrey,
                ),
                child: Text(
                  player.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
              if (showReady)
                const Positioned(
                  right: 0,
                  top: 0,
                  child: CircleAvatar(
                    radius: 9,
                    backgroundColor: Colors.white,
                    child:
                        Icon(Icons.check_circle, color: boardGreen, size: 18),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(formatRelativeScore(player.totalScore),
              style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }
}

class HoleStrip extends StatelessWidget {
  static const chipSize = 64.0;
  static const chipGap = 8.0;

  final int totalHoles;
  final int currentHole;
  final int? reviewHole;
  final ScrollController controller;
  final void Function(int hole)? onHoleTap;

  const HoleStrip({
    super.key,
    required this.totalHoles,
    required this.currentHole,
    required this.controller,
    this.reviewHole,
    this.onHoleTap,
  });

  static void scrollTo(ScrollController controller, int hole) {
    if (!controller.hasClients) return;
    final position = controller.position;
    final target = (hole - 1) * (chipSize + chipGap) -
        (position.viewportDimension - chipSize) / 2;
    controller.animateTo(target.clamp(0.0, position.maxScrollExtent),
        duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: chipSize,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => const LinearGradient(
          colors: [
            Colors.transparent,
            Colors.black,
            Colors.black,
            Colors.transparent,
          ],
          stops: [0, 0.05, 0.95, 1],
        ).createShader(rect),
        child: ListView.builder(
          controller: controller,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          itemCount: totalHoles,
          itemExtent: chipSize + chipGap,
          itemBuilder: (context, i) {
            final hole = i + 1;
            return Padding(
              padding: const EdgeInsets.only(right: chipGap),
              child: GestureDetector(
                onTap: onHoleTap == null ? null : () => onHoleTap!(hole),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: hole == reviewHole
                        ? boardOrange
                        : hole == currentHole
                            ? boardGreen
                            : boardGrey,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text('$hole',
                      style:
                          const TextStyle(color: Colors.white, fontSize: 28)),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
