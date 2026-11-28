import 'dart:math';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import '../models/card_catalog.dart';
import '../models/game_card.dart';
import '../state/state.dart';
import 'board_theme.dart';

class PanelTabs extends StatelessWidget {
  final bool powersActive;
  final VoidCallback onPowers;
  final VoidCallback onChallenges;

  const PanelTabs({
    super.key,
    required this.powersActive,
    required this.onPowers,
    required this.onChallenges,
  });

  Widget _tab(String label, bool active, Color color, VoidCallback onTap,
      BorderRadius inactiveRadius) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? color : boardGrey,
            borderRadius: active ? BorderRadius.zero : inactiveRadius,
          ),
          child: Text(label,
              style: const TextStyle(color: Colors.white, fontSize: 22)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _tab('Powers', powersActive, boardBlue, onPowers,
            const BorderRadius.only(bottomRight: Radius.circular(18))),
        _tab('Challenges', !powersActive, boardOrange, onChallenges,
            const BorderRadius.only(bottomLeft: Radius.circular(18))),
      ],
    );
  }
}

class PowersPage extends StatelessWidget {
  final CardGameState state;
  final Widget tabs;
  final void Function(CardGameCard card) onUse;

  const PowersPage({
    super.key,
    required this.state,
    required this.tabs,
    required this.onUse,
  });

  @override
  Widget build(BuildContext context) {
    final hand = state.viewer?.hand ?? const <CardGameCard>[];
    final cuffed = state.isCuffed(state.viewer?.id);
    return Container(
      color: boardBlue,
      child: Column(
        children: [
          tabs,
          if (cuffed) _CuffedBanner(state: state),
          Expanded(
            child: hand.isEmpty
                ? const Center(
                    child: Text("No powers in hand",
                        style: TextStyle(color: Colors.white, fontSize: 18)),
                  )
                : LayoutBuilder(builder: (context, constraints) {
                    final cardHeight =
                        max(60.0, (constraints.maxHeight - 40) / 3);
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                      itemCount: hand.length,
                      itemExtent: cardHeight + 10,
                      itemBuilder: (context, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _PowerCard(
                          card: hand[i],
                          playable: state.canUseNow(hand[i]),
                          cuffed: cuffed,
                          onUse: () => onUse(hand[i]),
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

class _PowerCard extends StatelessWidget {
  final CardGameCard card;
  final bool playable;
  final bool cuffed;
  final VoidCallback onUse;

  const _PowerCard({
    required this.card,
    required this.playable,
    required this.cuffed,
    required this.onUse,
  });

  static const _rarityColors = {
    CardRarity.uncommon: Color(0xFF26A69A),
    CardRarity.rare: Color(0xFF2A4FC1),
    CardRarity.legendary: Color(0xFFF29B1D),
  };

  @override
  Widget build(BuildContext context) {
    final rarityColor = _rarityColors[card.rarity];
    final lockedHint = cuffed
        ? "You're cuffed"
        : card.playTime == CardPlayTime.beforeHoleStarts
            ? "Playable before the hole starts"
            : "Playable once the hole is underway";

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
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
                AutoSizeText(card.displayTitle,
                    maxLines: 2,
                    minFontSize: 12,
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6)),
                const SizedBox(height: 2),
                Expanded(
                  child: FitText(card.descriptionFor(null),
                      maxFontSize: 15, minFontSize: 9),
                ),
                if (!playable)
                  Text(lockedHint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: Colors.grey.shade600)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 84,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (rarityColor != null)
                    Icon(Icons.workspace_premium, color: rarityColor, size: 32),
                  const SizedBox(height: 6),
                  ElevatedButton(
                    onPressed: playable ? onUse : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: boardGreen,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          boardGreen.withValues(alpha: 0.35),
                      disabledForegroundColor: Colors.white70,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text("USE", style: TextStyle(fontSize: 18)),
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

class _CuffedBanner extends StatelessWidget {
  final CardGameState state;

  const _CuffedBanner({required this.state});

  @override
  Widget build(BuildContext context) {
    final me = state.viewer;
    final requested = me != null && state.hasUncuffRequest(me.id);
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 10, 10, 0),
      padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock, color: boardRed),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("You're cuffed",
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                Text(
                    requested
                        ? "Waiting for the host's verdict"
                        : state.canClaimNow
                            ? "No cards until you hit a putt without the chains"
                            : "You can ask once the hole is underway",
                    style:
                        TextStyle(fontSize: 12, color: Colors.grey.shade700)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: state.canClaimNow ? state.toggleUncuffRequest : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: requested ? boardGrey : boardGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(requested ? "Requested" : "Uncuffed"),
          ),
        ],
      ),
    );
  }
}

class FitText extends StatelessWidget {
  final String text;
  final double maxFontSize;
  final double minFontSize;

  const FitText(this.text,
      {required this.maxFontSize, required this.minFontSize});

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style;
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(builder: (context, constraints) {
      TextPainter layout(double size) => TextPainter(
            text: TextSpan(text: text, style: base.copyWith(fontSize: size)),
            textDirection: Directionality.of(context),
            textScaler: scaler,
          )..layout(maxWidth: constraints.maxWidth);

      var size = maxFontSize;
      while (
          size > minFontSize && layout(size).height > constraints.maxHeight) {
        size -= 0.5;
      }
      final lineHeight = layout(size).preferredLineHeight;
      return Text(
        text,
        maxLines: max(1, (constraints.maxHeight / lineHeight).floor()),
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: size),
      );
    });
  }
}

class HoleEventPage extends StatelessWidget {
  final CardGameState state;
  final VoidCallback onSpin;
  final VoidCallback onClose;

  const HoleEventPage({
    super.key,
    required this.state,
    required this.onSpin,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final me = state.viewer;
    final myResult = me == null ? null : state.throwResultFor(me.id);
    final allSpun =
        state.players.every((p) => state.throwResultFor(p.id) != null);
    const white = TextStyle(color: Colors.white);

    return Container(
      color: boardRed,
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      child: Column(
        children: [
          Text("HOLE EVENT!", style: white.copyWith(fontSize: 36)),
          const SizedBox(height: 14),
          Text("Spin the THROW-wheel!",
              style: white.copyWith(
                  fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: 1)),
          const SizedBox(height: 14),
          Text(
            "Each player spins the THROW-wheel to decide what type of throw "
            "they're throwing for their tee-shot",
            textAlign: TextAlign.center,
            style: white.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView(
              children: [
                for (var p in state.players)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(p.name,
                              overflow: TextOverflow.ellipsis,
                              style: white.copyWith(fontSize: 16)),
                        ),
                        Text(state.throwResultFor(p.id) ?? "-",
                            style: white.copyWith(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: allSpun
                ? onClose
                : (me == null ||
                        myResult != null ||
                        state.stage == CardHoleStage.scoring)
                    ? null
                    : onSpin,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(
                allSpun
                    ? "CLOSE"
                    : myResult == null
                        ? "SPIN!"
                        : "You: $myResult",
                style: const TextStyle(fontSize: 20)),
          ),
        ],
      ),
    );
  }
}
