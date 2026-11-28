import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'wheel_room_sync.dart';

enum WheelMode { classic, sharedElimination, perUserPools }

class MyAppState extends ChangeNotifier {
  List<String> items = [];
  WheelMode mode = WheelMode.classic;
  List<String> users = [];

  List<String> _sharedPool = [];
  final Map<String, List<String>> _userPools = {};
  int _turnIndex = 0;

  final StreamController<int> _controller = StreamController<int>.broadcast();

  bool isSpinning = false;
  bool hasSpun = false;
  int? lockedResult;
  String? lockedResultLabel;

  WheelRoomSync? _sync;
  StreamSubscription? _memberSub;
  StreamSubscription? _intentSub;
  StreamSubscription? _gameStateSub;
  List<String> _remoteTurnOrder = [];
  Map<String, String> _remoteTurnNames = {};
  int _spinSeq = 0;
  int _lastAppliedSpinSeq = -1;

  Stream<int> get selectedStream => _controller.stream;

  bool get isOnline => _sync != null;
  bool get isHostOnline => _sync?.isHost ?? false;
  String? get myUid => _sync?.myUid;

  String? get currentTurnUid => (isOnline && _remoteTurnOrder.isNotEmpty)
      ? _remoteTurnOrder[_turnIndex % _remoteTurnOrder.length]
      : null;
  String? get currentTurnName =>
      currentTurnUid != null ? _remoteTurnNames[currentTurnUid] : null;
  bool get isMyTurn =>
      !isOnline || currentTurnUid == null || currentTurnUid == myUid;

  String? get currentUser => mode == WheelMode.perUserPools && users.isNotEmpty
      ? users[_turnIndex % users.length]
      : null;

  List<String> get displayedItems {
    switch (mode) {
      case WheelMode.classic:
        return items;
      case WheelMode.sharedElimination:
        return _sharedPool;
      case WheelMode.perUserPools:
        final user = currentUser;
        return user != null ? (_userPools[user] ?? items) : items;
    }
  }

  void updateItems(
    List<String> newItems, {
    WheelMode mode = WheelMode.classic,
    List<String> users = const [],
  }) {
    items = newItems;
    this.mode = mode;
    this.users = users;
    _sharedPool = List.from(newItems);
    _userPools.clear();
    for (var user in users) {
      _userPools[user] = List.from(newItems);
    }
    _turnIndex = 0;
    hasSpun = false;
    lockedResult = null;
    lockedResultLabel = null;
    notifyListeners();
  }

  Future<void> attachRoomSync(WheelRoomSync sync) async {
    await detachRoomSync();
    _sync = sync;
    _lastAppliedSpinSeq = -1;

    if (sync.isHost) {
      final completer = Completer<void>();
      bool firstPublishDone = false;
      _memberSub = sync.members.listen((members) {
        _remoteTurnOrder = members.map((m) => m.uid).toList();
        _remoteTurnNames = {for (var m in members) m.uid: m.displayName};
        if (mode == WheelMode.perUserPools) {
          users = members.map((m) => m.displayName).toList();
          for (var name in users) {
            _userPools.putIfAbsent(name, () => List.from(items));
          }
        }
        if (_remoteTurnOrder.isNotEmpty) {
          _syncPublish();
          if (!firstPublishDone) {
            firstPublishDone = true;
            if (!completer.isCompleted) completer.complete();
          }
        }
        notifyListeners();
      });
      _intentSub = sync.spinIntents.listen(_handleSpinIntent);
      notifyListeners();
      return completer.future;
    } else {
      _gameStateSub = sync.gameStateUpdates.listen(_applyRemoteState);
      notifyListeners();
      return;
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

  void _syncPublish({bool spinning = false, int? pendingIndex}) {
    _sync?.publish({
      'items': items,
      'mode': mode.name,
      'users': users,
      'sharedPool': _sharedPool,
      'userPools': _userPools,
      'turnOrder': _remoteTurnOrder,
      'turnNames': _remoteTurnNames,
      'turnIndex': _turnIndex,
      'isSpinning': spinning,
      'pendingResultIndex': pendingIndex,
      'lastResultLabel': lockedResultLabel,
      'spinSeq': _spinSeq,
    });
  }

  void _applyRemoteState(Map<String, dynamic> data) {
    items = List<String>.from(data['items'] as List? ?? const []);
    mode = WheelMode.values.byName(data['mode'] as String? ?? 'classic');
    users = List<String>.from(data['users'] as List? ?? const []);
    _sharedPool = List<String>.from(data['sharedPool'] as List? ?? items);
    final rawPools =
        Map<String, dynamic>.from(data['userPools'] as Map? ?? const {});
    _userPools
      ..clear()
      ..addAll(
          rawPools.map((k, v) => MapEntry(k, List<String>.from(v as List))));
    _remoteTurnOrder =
        List<String>.from(data['turnOrder'] as List? ?? const []);
    _remoteTurnNames =
        Map<String, String>.from(data['turnNames'] as Map? ?? const {});
    _turnIndex = data['turnIndex'] as int? ?? 0;

    final remoteSpinSeq = data['spinSeq'] as int? ?? 0;
    final remoteIsSpinning = data['isSpinning'] as bool? ?? false;
    final pendingIndex = data['pendingResultIndex'] as int?;

    if (remoteIsSpinning &&
        remoteSpinSeq != _lastAppliedSpinSeq &&
        pendingIndex != null) {
      _lastAppliedSpinSeq = remoteSpinSeq;
      isSpinning = true;
      hasSpun = false;
      _controller.add(pendingIndex);
    } else if (!remoteIsSpinning) {
      isSpinning = false;
      final label = data['lastResultLabel'] as String?;
      if (label != null) {
        hasSpun = true;
        lockedResultLabel = label;
      }
    }

    notifyListeners();
  }

  void _handleSpinIntent(String byUid) {
    if (!isHostOnline || isSpinning) return;
    if (currentTurnUid != null && currentTurnUid != byUid) return;
    _performSpin();
  }

  void spinWheel() {
    if (isOnline) {
      if (!isMyTurn || isSpinning) return;
      if (isHostOnline) {
        _performSpin();
      } else {
        _sync!.requestSpin();
      }
      return;
    }
    _performSpin();
  }

  void _performSpin() {
    final pool = displayedItems;
    if (isSpinning || pool.isEmpty) return;
    isSpinning = true;
    notifyListeners();

    final newResult = Random().nextInt(pool.length);
    _controller.add(newResult);

    if (isHostOnline) {
      _spinSeq++;
      _syncPublish(spinning: true, pendingIndex: newResult);
    }

    Future.delayed(const Duration(seconds: 4), () async {
      await Future.delayed(const Duration(seconds: 2));
      lockedResult = newResult;
      lockedResultLabel = pool[newResult];
      hasSpun = true;
      _resolvePoolAfterSpin(pool[newResult]);
      if (mode == WheelMode.perUserPools || isOnline) {
        _turnIndex++;
      }
      stopSpinning();
      if (isHostOnline) {
        _syncPublish();
      }
    });
  }

  void _resolvePoolAfterSpin(String landedItem) {
    switch (mode) {
      case WheelMode.classic:
        break;
      case WheelMode.sharedElimination:
        _sharedPool.remove(landedItem);
        if (_sharedPool.length <= 1) {
          _sharedPool = List.from(items);
        }
        break;
      case WheelMode.perUserPools:
        final user = currentUser;
        if (user != null) {
          final pool = _userPools[user];
          if (pool != null) {
            pool.remove(landedItem);
            if (pool.length <= 1) {
              _userPools[user] = List.from(items);
            }
          }
        }
        break;
    }
  }

  void stopSpinning() {
    isSpinning = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _memberSub?.cancel();
    _intentSub?.cancel();
    _gameStateSub?.cancel();
    _controller.close();
    super.dispose();
  }
}
