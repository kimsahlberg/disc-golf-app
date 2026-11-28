import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/game_card.dart';
import '../models/hole_rules.dart';
import '../models/play_log_entry.dart';
import '../models/player.dart';
import '../state/state.dart';
import '../models/card_effects.dart';
import '../widgets/board_overlays.dart';
import '../widgets/board_strips.dart';
import '../widgets/board_theme.dart';
import '../widgets/card_picker_dialog.dart';
import '../widgets/challenge_intro_dialog.dart';
import '../widgets/challenges_page.dart';
import '../widgets/panel_pages.dart';
import '../widgets/score_settle_dialog.dart';
import '../widgets/throw_wheel_dialog.dart';

const _barHeight = 100.0;
const _toastDuration = Duration(seconds: 3);

class CardGameBoard extends StatefulWidget {
  const CardGameBoard({super.key});

  @override
  State<CardGameBoard> createState() => _CardGameBoardState();
}

class _CardGameBoardState extends State<CardGameBoard> {
  final _pages = PageController();
  final _holeScroll = ScrollController();
  int _page = 0;

  int _closedEventHole = -1;

  Timer? _toastTimer;
  List<CardPlayLogEntry> _toastEntries = [];
  bool _toastVisible = false;
  bool _historyOpen = false;

  int _seenLogLength = -1;
  int _lastHole = -1;
  bool _settling = false;
  bool _finalShown = false;
  bool _introShown = false;
  bool _pickOpen = false;
  int? _pickShownFor;

  @override
  void dispose() {
    _toastTimer?.cancel();
    _pages.dispose();
    _holeScroll.dispose();
    super.dispose();
  }

  bool _showsEvent(CardGameState state) =>
      state.showsEventPage && _closedEventHole != state.currentHole;

  void _react(CardGameState state) {
    if (!mounted || state.players.isEmpty) return;

    final waiting = state.cardPicksWaiting;
    if (state.cardPickPlayerId == null) {
      _pickShownFor = null;
    } else if (!_pickOpen && _pickShownFor != waiting) {
      _pickOpen = true;
      _pickShownFor = waiting;
      showCardPickerDialog(context, state)
          .whenComplete(() => _pickOpen = false);
    }

    if (!_introShown &&
        state.currentHole == 1 &&
        state.stage == CardHoleStage.preHole &&
        !state.finished) {
      _introShown = true;
      if (state.challengesPerPlayer > 0) {
        showChallengeIntroDialog(
          context,
          perPlayer: state.challengesPerPlayer,
          reshuffleAfterHole:
              state.halfwayHole < state.totalHoles ? state.halfwayHole : null,
        );
      }
    }

    if (state.displayHole != _lastHole) {
      _lastHole = state.displayHole;
      if (_pages.hasClients) _pages.jumpToPage(_showsEvent(state) ? 1 : 0);
      HoleStrip.scrollTo(_holeScroll, state.displayHole);
    }

    final log = state.playLog;
    if (_seenLogLength == -1 || log.length < _seenLogLength) {
      _seenLogLength = log.length;
    } else if (log.length > _seenLogLength) {
      final fresh = log.sublist(_seenLogLength);
      _seenLogLength = log.length;
      _showToast(fresh.length > 3 ? fresh.sublist(fresh.length - 3) : fresh);
    }

    if (state.stage == CardHoleStage.scoring &&
        state.isAdmin &&
        !state.finished &&
        !_settling) {
      _settling = true;
      showScoreSettleDialog(context, state)
          .whenComplete(() => _settling = false);
    }

    if (state.finished) {
      if (state.reviewHole != null) {
        _finalShown = false;
      } else if (!_finalShown) {
        _finalShown = true;
        _showFinalStandings(state);
      }
    }
  }

  void _showToast(List<CardPlayLogEntry> entries) {
    _toastTimer?.cancel();
    setState(() {
      _toastEntries = entries;
      _toastVisible = true;
      _historyOpen = false;
    });
    _toastTimer = Timer(_toastDuration, _dismissToast);
  }

  void _dismissToast() {
    if (!_toastVisible) return;
    _toastTimer?.cancel();
    setState(() => _toastVisible = false);
  }

  void _goToPage(int page) => _pages.animateToPage(page,
      duration: const Duration(milliseconds: 250), curve: Curves.easeOut);

  Future<void> _use(CardGameState state, CardGameCard card) async {
    final me = state.viewer;
    if (me == null) return;

    int? playIndex;
    if (card.id == nuUhCardId || card.id == reverseUnoCardId) {
      final cancelling = card.id == nuUhCardId;
      final plays =
          cancelling ? state.cancellablePlays : state.reversiblePlaysFor(me.id);
      if (plays.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(cancelling
                  ? "No card has been played this hole to cancel."
                  : "No card played this hole targets only you.")),
        );
        return;
      }
      playIndex = await showDialog<int>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: Text(cancelling
              ? "Nu-uh - cancel which card?"
              : "Reverse Uno - send back which card?"),
          children: [
            for (var (i, e) in plays)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, i),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(state.resolveCardById(e.cardId).displayTitle,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w600)),
                    Text(
                        e.targetId == null
                            ? "${state.nameOf(e.playerId)} (no target)"
                            : "${state.nameOf(e.playerId)} → ${state.nameOf(e.targetId)}",
                        style: TextStyle(
                            fontSize: 14, color: Colors.grey.shade700)),
                  ],
                ),
              ),
          ],
        ),
      );
      if (playIndex == null || !mounted || !state.canPlayCard(card)) return;
    }

    CardGamePlayer? target;
    if (card.requiresTarget) {
      final opponents = state.players.where((p) => p.id != me.id).toList();
      if (opponents.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("There's no opponent to target.")),
        );
        return;
      }
      target = await showDialog<CardGamePlayer>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: Text("${card.displayTitle} - who's it for?"),
          children: [
            for (var opp in opponents)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, opp),
                child: Text(opp.name, style: const TextStyle(fontSize: 18)),
              ),
          ],
        ),
      );
      if (target == null || !mounted || !state.canPlayCard(card)) return;
    }
    state.usePower(card, target: target, playIndex: playIndex);
  }

  void _showFinalStandings(CardGameState state) {
    final ranked = [...state.players]
      ..sort((a, b) => a.totalScore.compareTo(b.totalScore));
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Game over", textAlign: TextAlign.center),
        content: SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < ranked.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      SizedBox(
                          width: 28,
                          child: Text('${i + 1}.',
                              style: const TextStyle(fontSize: 18))),
                      Expanded(
                        child: Text(ranked[i].name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 18)),
                      ),
                      Text(formatRelativeScore(ranked[i].totalScore),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          if (state.isAdmin)
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Review holes"),
            ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: boardGreen, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text("Back to menu"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CardGameState>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _react(state));

    if (state.players.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: Text("Waiting for the host to start...")),
      );
    }

    final hasEvent = _showsEvent(state);
    final pageCount = hasEvent ? 3 : 2;
    final challengesPage = pageCount - 1;
    Widget tabs(bool powersActive) => PanelTabs(
          powersActive: powersActive,
          onPowers: () => _goToPage(0),
          onChallenges: () => _goToPage(challengesPage),
        );

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => _dismissToast(),
          child: Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child: PageView(
                      controller: _pages,
                      physics: hasEvent
                          ? const NeverScrollableScrollPhysics()
                          : null,
                      onPageChanged: (i) => setState(() => _page = i),
                      children: [
                        PowersPage(
                          state: state,
                          tabs: tabs(true),
                          onUse: (card) => _use(state, card),
                        ),
                        if (hasEvent)
                          HoleEventPage(
                            state: state,
                            onSpin: () => showThrowWheelDialog(context,
                                onResult: state.recordThrowSpin),
                            onClose: () {
                              _pages.jumpToPage(0);
                              setState(
                                  () => _closedEventHole = state.currentHole);
                            },
                          ),
                        ChallengesPage(
                          state: state,
                          tabs: tabs(false),
                          onToggle: state.toggleChallengeClaim,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  PlayersStrip(state: state),
                  const SizedBox(height: 10),
                  HoleStrip(
                    totalHoles: state.totalHoles,
                    currentHole: state.currentHole,
                    reviewHole: state.reviewHole,
                    controller: _holeScroll,
                    onHoleTap: state.isAdmin ? state.selectHoleForReview : null,
                  ),
                  const SizedBox(height: 8),
                  _buildBottomBar(state, pageCount),
                ],
              ),
              if (_historyOpen)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _historyOpen = false),
                  ),
                ),
              Positioned(
                left: 12,
                bottom: _barHeight - 8,
                child: HistoryPanel(open: _historyOpen, state: state),
              ),
              Positioned(
                left: 12,
                bottom: _barHeight - 8,
                child: PlayToast(
                    visible: _toastVisible,
                    entries: _toastEntries,
                    state: state),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(CardGameState state, int pageCount) {
    final review = state.reviewHole;
    return SizedBox(
      height: _barHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            _RoundButton(
              icon: Icons.history,
              onPressed: () => setState(() => _historyOpen = !_historyOpen),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildReadyButton(state),
                  const SizedBox(height: 10),
                  _PageDots(
                      count: pageCount, active: _page.clamp(0, pageCount - 1)),
                ],
              ),
            ),
            _RoundButton(
              icon: Icons.arrow_forward,
              onPressed: review != null
                  ? () =>
                      showScoreSettleDialog(context, state, reviewHole: review)
                  : state.stage == CardHoleStage.playing
                      ? state.requestFinishHole
                      : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReadyButton(CardGameState state) {
    final me = state.viewer;
    final review = state.reviewHole;
    final iAmReady = review == null && me != null && state.isReady(me.id);
    final String label;
    VoidCallback? onPressed;
    if (review != null) {
      label = "Editing hole $review";
    } else {
      switch (state.stage) {
        case CardHoleStage.preHole:
          label = iAmReady
              ? "Ready ${state.readyCount}/${state.players.length}"
              : "Ready";
          onPressed = state.finished ? null : state.toggleReady;
        case CardHoleStage.playing:
          label = "Hole underway";
        case CardHoleStage.scoring:
          label = "Scoring...";
      }
    }
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: iAmReady ? Colors.white : boardGreen,
        foregroundColor: iAmReady ? boardGreen : Colors.white,
        disabledBackgroundColor: Colors.grey.shade200,
        side: iAmReady ? const BorderSide(color: boardGreen, width: 2) : null,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 16)),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;

  const _RoundButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: boardGreen.withValues(alpha: onPressed == null ? 0.4 : 1),
      shape: const CircleBorder(),
      elevation: onPressed == null ? 0 : 4,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: 68,
          height: 68,
          child: Icon(icon, color: Colors.white, size: 38),
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  final int count;
  final int active;

  const _PageDots({required this.count, required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.grey.shade700,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == active ? Colors.white : Colors.grey.shade500,
              ),
            ),
        ],
      ),
    );
  }
}
