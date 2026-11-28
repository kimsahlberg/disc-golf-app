import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/card_catalog.dart';
import '../models/card_effects.dart';
import '../models/challenge.dart';
import '../models/chicken_race.dart';
import '../models/custom_card_store.dart';
import '../models/game_card.dart';
import '../models/hole_rules.dart';
import '../models/play_log_entry.dart';
import 'package:disc_golf_app/games/card_game/models/player.dart';
import 'card_room_sync.dart';

enum CardHoleStage { preHole, playing, scoring }

class CardGameState extends ChangeNotifier {
  final List<CardGamePlayer> _players = [];
  List<CardGamePlayer> get players => _players;

  int currentHole = 1;
  int totalHoles = 18;
  bool finished = false;
  CardHoleStage stage = CardHoleStage.preHole;
  final Map<String, bool> _ready = {};
  final List<CardPlayLogEntry> _playLog = [];
  final Map<String, String> _holeThrows = {};
  final Map<int, Map<String, int>> _holeResults = {};
  int? reviewHole;

  List<CardPlayLogEntry> get playLog => _playLog;
  bool get isLastHole => currentHole >= totalHoles;
  Set<int> _eventHoles = pickEventHoles(18, Random());
  Set<int> get eventHoles => _eventHoles;
  bool get isEventHole => _eventHoles.contains(currentHole);
  int get displayHole => reviewHole ?? currentHole;
  bool get showsEventPage => reviewHole == null && isEventHole;
  Map<String, int>? holeResultFor(int hole) => _holeResults[hole];
  bool isReady(String playerId) => _ready[playerId] ?? false;
  int get readyCount => _players.where((p) => isReady(p.id)).length;
  String? throwResultFor(String playerId) => _holeThrows[playerId];

  final Map<String, Set<String>> _claims = {};

  final List<ChickenRace> _chickenRaces = [];
  final List<String> _pendingPicks = [];

  List<ChickenRace> get chickenRaces => List.unmodifiable(_chickenRaces);

  String? get cardPickPlayerId {
    if (_pendingPicks.isEmpty) return null;
    if (isOnline) return _pendingPicks.contains(myUid) ? myUid : null;
    return _pendingPicks.first;
  }

  int get cardPicksWaiting => isOnline
      ? _pendingPicks.where((id) => id == myUid).length
      : _pendingPicks.length;

  final Map<String, int> _uncuffedAt = {};
  final Set<String> _uncuffRequests = {};

  bool isCuffed(String? playerId) {
    if (playerId == null) return false;
    for (var i = _uncuffedAt[playerId] ?? 0; i < _playLog.length; i++) {
      final e = _playLog[i];
      if (cuffCardIds.contains(e.cardId) &&
          e.effectiveTargetId == playerId &&
          !e.cancelled) {
        return true;
      }
    }
    return false;
  }

  bool hasUncuffRequest(String playerId) => _uncuffRequests.contains(playerId);

  List<CardGamePlayer> get uncuffRequesters => [
        for (var p in _players)
          if (_uncuffRequests.contains(p.id) && isCuffed(p.id)) p,
      ];

  List<(int, CardPlayLogEntry)> get cancellablePlays => [
        for (var (i, e) in _playLog.indexed)
          if (e.hole == currentHole && !e.cancelled && e.cardId != nuUhCardId)
            (i, e),
      ];

  List<(int, CardPlayLogEntry)> reversiblePlaysFor(String? playerId) => [
        for (var (i, e) in _playLog.indexed)
          if (e.hole == currentHole &&
              !e.cancelled &&
              e.redirectedTo == null &&
              e.targetId == playerId &&
              e.playerId != playerId &&
              !notReversibleCardIds.contains(e.cardId))
            (i, e),
      ];

  int challengesPerPlayer = defaultChallengesPerPlayer;
  Random _challengeRandom = Random();

  int get halfwayHole => (totalHoles / 2).round();

  void _dealChallenges() {
    for (var p in _players) {
      p.challenges = dealChallenges(challengesPerPlayer, _challengeRandom);
    }
  }

  bool hasClaimed(String playerId, String challengeId) =>
      _claims[playerId]?.contains(challengeId) ?? false;

  bool get canClaimNow =>
      stage == CardHoleStage.playing && !finished && reviewHole == null;

  List<ChallengeClaim> get claims => [
        for (var p in _players)
          for (var c in p.challenges)
            if (hasClaimed(p.id, c.id)) ChallengeClaim(p, c),
      ];

  final CustomCardStore _customCardStore = CustomCardStore();
  List<CardCatalogEntry> _customCatalog = [];

  final DeckEditsStore _deckEditsStore = DeckEditsStore();
  final Set<String> _removedIds = {};
  final Map<String, CardRarity> _rarityOverrides = {};

  List<CardCatalogEntry> get effectiveCatalog => [
        for (final c in bundledCardCatalog)
          if (!_removedIds.contains(c.id))
            _rarityOverrides.containsKey(c.id)
                ? c.withRarity(_rarityOverrides[c.id]!)
                : c,
        ..._customCatalog,
      ];

  int get removedCardCount => _removedIds.length;

  final List<CardGameCard> _discardPile = [];
  List<CardGameCard> get discardPile => _discardPile;

  bool canPlayCard(CardGameCard card) {
    if (finished) return false;
    return switch (stage) {
      CardHoleStage.preHole => card.playTime == CardPlayTime.beforeHoleStarts,
      CardHoleStage.playing => card.playTime == CardPlayTime.duringHole,
      CardHoleStage.scoring => false,
    };
  }

  CardRoomSync? _sync;
  StreamSubscription? _memberSub;
  StreamSubscription? _intentSub;
  StreamSubscription? _gameStateSub;

  Map<String, CardCatalogEntry> _remoteCustomCatalog = {};

  bool get isOnline => _sync != null;
  bool get isHostOnline => _sync?.isHost ?? false;
  String? get myUid => _sync?.myUid;

  bool get isAdmin => !isOnline || isHostOnline;

  String? _selectedViewerId;

  CardGamePlayer? get viewer {
    if (isOnline) return _players.where((p) => p.id == myUid).firstOrNull;
    return _players.where((p) => p.id == _selectedViewerId).firstOrNull ??
        _players.firstOrNull;
  }

  void selectViewer(CardGamePlayer player) {
    if (isOnline) return;
    _selectedViewerId = player.id;
    notifyListeners();
  }

  bool canUseNow(CardGameCard card) =>
      reviewHole == null && canPlayCard(card) && !isCuffed(viewer?.id);

  String nameOf(String? playerId) =>
      _players.where((p) => p.id == playerId).firstOrNull?.name ?? 'Someone';

  CardGameState() {
    _loadCustomCards();
  }

  Future<void> _loadCustomCards() async {
    _customCatalog = await _customCardStore.load();
    final edits = await _deckEditsStore.load();
    _removedIds
      ..clear()
      ..addAll(edits.removedIds);
    _rarityOverrides
      ..clear()
      ..addAll(edits.rarityOverrides);
    notifyListeners();
  }

  Future<void> _saveDeckEdits() => _deckEditsStore.save(DeckEdits(
      removedIds: {..._removedIds}, rarityOverrides: {..._rarityOverrides}));

  Future<void> removeCardFromDeck(CardCatalogEntry card) async {
    if (card.isCustom) return removeCustomCard(card.id);
    _removedIds.add(card.id);
    notifyListeners();
    await _saveDeckEdits();
  }

  Future<void> restoreCard(CardCatalogEntry card) async {
    if (card.isCustom) return addCustomCard(card);
    _removedIds.remove(card.id);
    notifyListeners();
    await _saveDeckEdits();
  }

  Future<void> restoreRemovedCards() async {
    _removedIds.clear();
    notifyListeners();
    await _saveDeckEdits();
  }

  Future<void> setCardRarity(CardCatalogEntry card, CardRarity rarity) async {
    if (card.isCustom) {
      final i = _customCatalog.indexWhere((c) => c.id == card.id);
      if (i == -1) return;
      _customCatalog[i] = _customCatalog[i].withRarity(rarity);
      notifyListeners();
      await _customCardStore.save(_customCatalog);
      return;
    }
    _rarityOverrides[card.id] = rarity;
    notifyListeners();
    await _saveDeckEdits();
  }

  Future<void> addCustomCard(CardCatalogEntry card) async {
    _customCatalog.add(card);
    await _customCardStore.save(_customCatalog);
    notifyListeners();
  }

  Future<void> removeCustomCard(String id) async {
    _customCatalog.removeWhere((c) => c.id == id);
    await _customCardStore.save(_customCatalog);
    notifyListeners();
  }

  void addPlayer(String name, {String? id}) {
    _players
        .add(CardGamePlayer(id: id ?? 'local-${_players.length}', name: name));
    notifyListeners();
  }

  void removePlayer(CardGamePlayer player) {
    _players.remove(player);
    notifyListeners();
  }

  void setLeader(CardGamePlayer leader) {
    for (var p in _players) {
      p.isLeader = false;
    }
    leader.isLeader = true;
    notifyListeners();
  }

  void configureGame(int holes, {Random? random, int? challengesPerPlayer}) {
    totalHoles = holes;
    _challengeRandom = random ?? Random();
    _eventHoles = pickEventHoles(holes, _challengeRandom);
    this.challengesPerPlayer =
        (challengesPerPlayer ?? defaultChallengesPerPlayer)
            .clamp(0, maxChallengesPerPlayer);
    currentHole = 1;
    finished = false;
    stage = CardHoleStage.preHole;
    _ready.clear();
    _playLog.clear();
    _holeThrows.clear();
    _claims.clear();
    _chickenRaces.clear();
    _pendingPicks.clear();
    _uncuffedAt.clear();
    _uncuffRequests.clear();
    _dealChallenges();
    _holeResults.clear();
    reviewHole = null;
    _selectedViewerId = null;
    if (isHostOnline) _publishState();
    notifyListeners();
  }

  void toggleReady() {
    final me = viewer;
    if (me == null || stage != CardHoleStage.preHole || reviewHole != null) {
      return;
    }
    final value = !isReady(me.id);
    if (isOnline && !isHostOnline) {
      _sync!.sendReadyIntent(value);
      return;
    }
    _setReady(me.id, value);
  }

  void _setReady(String playerId, bool ready) {
    if (stage != CardHoleStage.preHole || finished) return;
    _ready[playerId] = ready;
    if (_players.isNotEmpty && _players.every((p) => isReady(p.id))) {
      stage = CardHoleStage.playing;
    }
    _publishState();
    notifyListeners();
  }

  void requestFinishHole() {
    if (stage != CardHoleStage.playing) return;
    if (isOnline && !isHostOnline) {
      _sync!.sendFinishHoleIntent();
      return;
    }
    _beginScoring();
  }

  void _beginScoring() {
    if (stage != CardHoleStage.playing) return;
    stage = CardHoleStage.scoring;
    _publishState();
    notifyListeners();
  }

  void cancelScoring() {
    if (stage != CardHoleStage.scoring) return;
    stage = CardHoleStage.playing;
    _publishState();
    notifyListeners();
  }

  void endHole(Map<String, int> holeScoresByPlayerId,
      {Set<String> acceptedClaims = const {},
      Map<String, String> raceWinners = const {},
      Set<String> acceptedUncuffs = const {}}) {
    if (stage != CardHoleStage.scoring) return;

    int? minScore;
    int? maxScore;

    for (var p in _players) {
      final score = holeScoresByPlayerId[p.id] ?? 0;
      p.totalScore += score;
      if (minScore == null || score < minScore) {
        minScore = score;
      }
      if (maxScore == null || score > maxScore) {
        maxScore = score;
      }
    }

    if (!isLastHole) {
      for (var p in _players) {
        final s = holeScoresByPlayerId[p.id] ?? 9999;
        if (s != minScore) {
          giveCardsToPlayer(p, s == maxScore ? 2 : 1);
        }
      }
    }

    _holeResults[currentHole] = {
      for (var p in _players) p.id: holeScoresByPlayerId[p.id] ?? 0,
    };

    for (var claim in claims) {
      if (!acceptedClaims.contains(claim.key)) continue;
      claim.player.challenges.removeWhere((c) => c.id == claim.challenge.id);
      claim.player.totalScore += claim.challenge.rewardStrokes;
    }
    _claims.clear();

    for (var e in _playLog) {
      if (e.hole != currentHole || e.cardId != chickenDinnerCardId) continue;
      if (e.cancelled) continue;
      for (var p in _players.where((p) => p.id == e.playerId)) {
        p.totalScore += chickenDinnerStrokes;
      }
    }

    for (var p in uncuffRequesters) {
      if (acceptedUncuffs.contains(p.id)) _uncuffedAt[p.id] = _playLog.length;
    }
    _uncuffRequests.clear();

    for (var race in [..._chickenRaces]) {
      final winner = raceWinners[race.id];
      if (winner != race.playerId && winner != race.targetId) continue;
      _chickenRaces.remove(race);
      if (!isLastHole) _pendingPicks.add(winner!);
    }

    if (currentHole == halfwayHole && !isLastHole) _dealChallenges();

    _ready.clear();
    _holeThrows.clear();
    if (isLastHole) {
      finished = true;
    } else {
      currentHole++;
    }
    stage = CardHoleStage.preHole;
    _publishState();
    notifyListeners();
  }

  void selectHoleForReview(int hole) {
    if (!isAdmin || stage == CardHoleStage.scoring) return;
    reviewHole =
        (hole != reviewHole && _holeResults.containsKey(hole)) ? hole : null;
    notifyListeners();
  }

  void correctHole(int hole, Map<String, int> scores) {
    final old = _holeResults[hole];
    if (!isAdmin || old == null) return;
    for (var p in _players) {
      p.totalScore += (scores[p.id] ?? 0) - (old[p.id] ?? 0);
    }
    _holeResults[hole] = {for (var p in _players) p.id: scores[p.id] ?? 0};
    reviewHole = null;
    _publishState();
    notifyListeners();
  }

  void usePower(CardGameCard card, {CardGamePlayer? target, int? playIndex}) {
    final me = viewer;
    if (me == null) return;
    if (isOnline && !isHostOnline) {
      _sync!.sendPlayCardIntent(
          cardId: card.id, targetId: target?.id, playIndex: playIndex);
      return;
    }
    _applyPlayCard(me.id, card.id, target?.id, playIndex: playIndex);
  }

  void _applyPlayCard(String playerId, String cardId, String? targetId,
      {int? playIndex}) {
    final player = _players.where((p) => p.id == playerId).firstOrNull;
    final idx = player?.hand.indexWhere((c) => c.id == cardId) ?? -1;
    if (player == null || idx == -1) return;
    if (!canPlayCard(player.hand[idx]) || isCuffed(playerId)) return;
    final isNuUh = cardId == nuUhCardId;
    final isReverseUno = cardId == reverseUnoCardId;
    if (isNuUh && !cancellablePlays.any((p) => p.$1 == playIndex)) return;
    if (isReverseUno &&
        !reversiblePlaysFor(playerId).any((p) => p.$1 == playIndex)) {
      return;
    }

    player.hand.removeAt(idx);
    final entry = CardPlayLogEntry(
      hole: currentHole,
      playerId: playerId,
      cardId: cardId,
      targetId: targetId,
      cancels: isNuUh ? playIndex : null,
      reverses: isReverseUno ? playIndex : null,
    );
    _playLog.add(entry);
    final entryIndex = _playLog.length - 1;

    if (isNuUh) _cancelPlay(playIndex!);
    if (isReverseUno) _reversePlay(playIndex!);
    final target = _players.where((p) => p.id == targetId).firstOrNull;
    if (target != null) {
      switch (cardId) {
        case chickenRaceCardId:
          _chickenRaces.add(ChickenRace(
              id: 'race-$entryIndex', playerId: playerId, targetId: target.id));
        case swapCardsCardId:
          _swapHands(player, target);
        case twoCardsCardId:
          _applyTargetEffect(entry);
        case newHandCardId:
          _applyTargetEffect(entry, drawCount: player.hand.length);
      }
    }
    _publishState();
    notifyListeners();
  }

  void _swapHands(CardGamePlayer a, CardGamePlayer b) {
    final hand = a.hand;
    a.hand = b.hand;
    b.hand = hand;
  }

  CardGamePlayer? _landingPlayer(CardPlayLogEntry e) =>
      _players.where((p) => p.id == e.effectiveTargetId).firstOrNull;

  void _applyTargetEffect(CardPlayLogEntry e, {int? drawCount}) {
    final target = _landingPlayer(e);
    if (target == null) return;
    switch (e.cardId) {
      case twoCardsCardId:
        final random = Random();
        for (var i = 0; i < 2 && target.hand.isNotEmpty; i++) {
          final gone = target.hand.removeAt(random.nextInt(target.hand.length));
          e.discardedIds.add(gone.id);
        }
      case newHandCardId:
        e.discardedIds.addAll(target.hand.map((c) => c.id));
        target.hand.clear();
        for (var i = 0; i < (drawCount ?? 0); i++) {
          final card = drawRandomCard();
          if (card == null) break;
          target.hand.add(card);
          e.drawnIds.add(card.id);
        }
    }
  }

  void _removeTargetEffect(CardPlayLogEntry e) {
    final target = _landingPlayer(e);
    if (target == null || (e.discardedIds.isEmpty && e.drawnIds.isEmpty)) {
      return;
    }
    for (var id in e.drawnIds) {
      final i = target.hand.indexWhere((c) => c.id == id);
      if (i != -1) target.hand.removeAt(i);
    }
    target.hand.addAll(e.discardedIds.map(resolveCardById));
    e.discardedIds.clear();
    e.drawnIds.clear();
  }

  void _reversePlay(int index) {
    final e = _playLog[index];
    final drawCount = e.drawnIds.length;
    _removeTargetEffect(e);
    e.redirectedTo = e.playerId;
    _applyTargetEffect(e, drawCount: drawCount);
  }

  void _unreversePlay(int index) {
    final e = _playLog[index];
    final drawCount = e.drawnIds.length;
    if (!e.cancelled) _removeTargetEffect(e);
    e.redirectedTo = null;
    if (!e.cancelled) _applyTargetEffect(e, drawCount: drawCount);
  }

  void _cancelPlay(int index) {
    final entry = _playLog[index];
    final reversed = entry.reverses;
    if (reversed != null) _unreversePlay(reversed);
    _removeTargetEffect(entry);
    entry.cancelled = true;
    _chickenRaces.removeWhere((r) => r.id == 'race-$index');
    if (entry.cardId == swapCardsCardId) {
      final player = _players.where((p) => p.id == entry.playerId).firstOrNull;
      final target = _players.where((p) => p.id == entry.targetId).firstOrNull;
      if (player != null && target != null) _swapHands(player, target);
    }
  }

  void recordThrowSpin(String result) {
    final me = viewer;
    if (me == null) return;
    if (isOnline && !isHostOnline) {
      _sync!.sendThrowSpinIntent(result);
      return;
    }
    _applyThrowSpin(me.id, result);
  }

  void _applyThrowSpin(String playerId, String result) {
    if (!isEventHole || finished || _holeThrows.containsKey(playerId)) return;
    _holeThrows[playerId] = result;
    _publishState();
    notifyListeners();
  }

  void toggleChallengeClaim(String challengeId) {
    final me = viewer;
    if (me == null || !canClaimNow) return;
    if (isOnline && !isHostOnline) {
      _sync!.sendChallengeClaimIntent(challengeId);
      return;
    }
    _applyClaimToggle(me.id, challengeId);
  }

  void _applyClaimToggle(String playerId, String challengeId) {
    if (!canClaimNow) return;
    final player = _players.where((p) => p.id == playerId).firstOrNull;
    if (player == null || !player.challenges.any((c) => c.id == challengeId)) {
      return;
    }
    final ticked = _claims.putIfAbsent(playerId, () => {});
    if (!ticked.remove(challengeId)) ticked.add(challengeId);
    _publishState();
    notifyListeners();
  }

  void toggleUncuffRequest() {
    final me = viewer;
    if (me == null || !canClaimNow || !isCuffed(me.id)) return;
    if (isOnline && !isHostOnline) {
      _sync!.sendUncuffRequestIntent();
      return;
    }
    _applyUncuffToggle(me.id);
  }

  void _applyUncuffToggle(String playerId) {
    if (!canClaimNow || !isCuffed(playerId)) return;
    if (!_uncuffRequests.remove(playerId)) _uncuffRequests.add(playerId);
    _publishState();
    notifyListeners();
  }

  void pickCard(String cardId) {
    final playerId = cardPickPlayerId;
    if (playerId == null) return;
    if (isOnline && !isHostOnline) {
      _sync!.sendPickCardIntent(cardId);
      return;
    }
    _applyPickCard(playerId, cardId);
  }

  void _applyPickCard(String playerId, String cardId) {
    final player = _players.where((p) => p.id == playerId).firstOrNull;
    final entry = effectiveCatalog.where((e) => e.id == cardId).firstOrNull;
    if (player == null || entry == null || !_pendingPicks.contains(playerId)) {
      return;
    }
    _pendingPicks.remove(playerId);
    player.hand.add(CardGameCard.fromCatalog(entry));
    _publishState();
    notifyListeners();
  }

  CardGameCard? drawRandomCard() {
    final pool = effectiveCatalog;
    if (pool.isEmpty) return null;

    final tier = rollRarity(Random().nextDouble());
    var candidates = pool.where((e) => e.rarity == tier).toList();
    if (candidates.isEmpty) candidates = pool;

    final entry = candidates[Random().nextInt(candidates.length)];
    return CardGameCard.fromCatalog(entry);
  }

  void giveCardsToPlayer(CardGamePlayer player, int count) {
    for (int i = 0; i < count; i++) {
      final card = drawRandomCard();
      if (card == null) break;
      player.hand.add(card);
      _discardPile.add(card);
    }
  }

  Future<void> attachRoomSync(CardRoomSync sync) async {
    await detachRoomSync();
    _sync = sync;

    if (sync.isHost) {
      _memberSub = sync.members.listen((_) => notifyListeners());
      _intentSub = sync.intents.listen(_handleIntent);
      notifyListeners();
    } else {
      _gameStateSub = sync.gameStateUpdates.listen(_applyRemoteState);
      notifyListeners();
    }
  }

  Future<void> detachRoomSync() async {
    await _memberSub?.cancel();
    await _intentSub?.cancel();
    await _gameStateSub?.cancel();
    _memberSub = null;
    _intentSub = null;
    _gameStateSub = null;
    _sync = null;
  }

  void _publishState() {
    _sync?.publish({
      'currentHole': currentHole,
      'totalHoles': totalHoles,
      'eventHoles': _eventHoles.toList(),
      'challengesPerPlayer': challengesPerPlayer,
      'finished': finished,
      'stage': stage.name,
      'players': _players
          .map(
            (p) => {
              'id': p.id,
              'name': p.name,
              'isLeader': p.isLeader,
              'totalScore': p.totalScore,
              'points': p.points,
              'hand': p.hand.map((c) => c.id).toList(),
              'challenges': p.challenges.map((c) => c.id).toList(),
            },
          )
          .toList(),
      'ready': _ready,
      'playLog': _playLog.map((e) => e.toJson()).toList(),
      'holeThrows': _holeThrows,
      'claims': _claims.map((id, ids) => MapEntry(id, ids.toList())),
      'chickenRaces': _chickenRaces.map((r) => r.toJson()).toList(),
      'pendingPicks': _pendingPicks,
      'uncuffedAt': _uncuffedAt,
      'uncuffRequests': _uncuffRequests.toList(),
      'discardPile': _discardPile.map((c) => c.id).toList(),
      'customCatalog': _customCatalog.map((c) => c.toJson()).toList(),
    });
  }

  CardGameCard resolveCardById(String id) {
    final entry = effectiveCatalog.where((e) => e.id == id).firstOrNull ??
        _remoteCustomCatalog[id] ??
        bundledCardCatalog.where((e) => e.id == id).firstOrNull ??
        CardCatalogEntry.unknown(id);
    return CardGameCard.fromCatalog(entry);
  }

  CardGameCard _resolveCard(String id) => resolveCardById(id);

  void _applyRemoteState(Map<String, dynamic> data) {
    currentHole = data['currentHole'] as int? ?? 1;
    totalHoles = data['totalHoles'] as int? ?? 18;
    challengesPerPlayer =
        data['challengesPerPlayer'] as int? ?? defaultChallengesPerPlayer;
    _eventHoles = {
      for (var h in data['eventHoles'] as List? ?? const []) h as int,
    };
    finished = data['finished'] as bool? ?? false;
    stage = CardHoleStage.values.asNameMap()[data['stage']] ??
        CardHoleStage.preHole;

    final remoteCustom = (data['customCatalog'] as List? ?? const [])
        .map((e) =>
            CardCatalogEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    _remoteCustomCatalog = {for (var c in remoteCustom) c.id: c};

    final remotePlayers = data['players'] as List? ?? const [];
    _players
      ..clear()
      ..addAll(
        remotePlayers.map((raw) {
          final m = Map<String, dynamic>.from(raw as Map);
          final player = CardGamePlayer(
            id: m['id'] as String,
            name: m['name'] as String,
            isLeader: m['isLeader'] as bool? ?? false,
            totalScore: m['totalScore'] as int? ?? 0,
            points: m['points'] as int? ?? 0,
          );
          player.hand = (m['hand'] as List? ?? const [])
              .map((id) => _resolveCard(id as String))
              .toList();
          player.challenges = (m['challenges'] as List? ?? const [])
              .map((id) => resolveChallenge(id as String))
              .toList();
          return player;
        }),
      );

    _ready
      ..clear()
      ..addAll(Map<String, bool>.from(data['ready'] as Map? ?? const {}));
    _holeThrows
      ..clear()
      ..addAll(
          Map<String, String>.from(data['holeThrows'] as Map? ?? const {}));
    _chickenRaces
      ..clear()
      ..addAll((data['chickenRaces'] as List? ?? const []).map(
          (e) => ChickenRace.fromJson(Map<String, dynamic>.from(e as Map))));
    _pendingPicks
      ..clear()
      ..addAll((data['pendingPicks'] as List? ?? const []).cast<String>());
    _uncuffedAt
      ..clear()
      ..addAll(Map<String, int>.from(data['uncuffedAt'] as Map? ?? const {}));
    _uncuffRequests
      ..clear()
      ..addAll((data['uncuffRequests'] as List? ?? const []).cast<String>());
    _claims
      ..clear()
      ..addAll({
        for (var e in (data['claims'] as Map? ?? const {}).entries)
          e.key as String: {for (var id in e.value as List) id as String},
      });
    _playLog
      ..clear()
      ..addAll((data['playLog'] as List? ?? const []).map((e) =>
          CardPlayLogEntry.fromJson(Map<String, dynamic>.from(e as Map))));

    _discardPile
      ..clear()
      ..addAll((data['discardPile'] as List? ?? const [])
          .map((id) => _resolveCard(id as String)));

    notifyListeners();
  }

  void _handleIntent(Map<String, dynamic> data) {
    final byUid = data['byUid'] as String?;
    if (byUid == null) return;
    switch (data['type']) {
      case 'card_play':
        final cardId = data['cardId'] as String?;
        if (cardId != null) {
          _applyPlayCard(byUid, cardId, data['targetId'] as String?,
              playIndex: data['playIndex'] as int?);
        }
      case 'card_ready':
        _setReady(byUid, data['ready'] as bool? ?? true);
      case 'card_finish_hole':
        _beginScoring();
      case 'card_uncuff_request':
        _applyUncuffToggle(byUid);
      case 'card_pick_card':
        final cardId = data['cardId'] as String?;
        if (cardId != null) _applyPickCard(byUid, cardId);
      case 'card_challenge_claim':
        final challengeId = data['challengeId'] as String?;
        if (challengeId != null) _applyClaimToggle(byUid, challengeId);
      case 'card_throw_spin':
        final result = data['result'] as String?;
        if (result != null && throwTechniques.contains(result)) {
          _applyThrowSpin(byUid, result);
        }
    }
  }

  @override
  void dispose() {
    _memberSub?.cancel();
    _intentSub?.cancel();
    _gameStateSub?.cancel();
    super.dispose();
  }
}
