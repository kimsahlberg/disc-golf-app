import 'package:flutter/material.dart';
import 'firebase_room_service.dart';

class RoomHostGuard {
  final FirebaseRoomService service;
  final String roomCode;
  final bool isHost;

  _LifecycleObserver? _observer;

  RoomHostGuard(
      {required this.service, required this.roomCode, required this.isHost}) {
    if (isHost) {
      _observer =
          _LifecycleObserver(onBackgrounded: () => service.closeRoom(roomCode));
      WidgetsBinding.instance.addObserver(_observer!);
    }
  }

  Future<void> closeIfHost() async {
    if (isHost) await service.closeRoom(roomCode);
  }

  void dispose() {
    final observer = _observer;
    if (observer != null) WidgetsBinding.instance.removeObserver(observer);
  }
}

class _LifecycleObserver with WidgetsBindingObserver {
  final VoidCallback onBackgrounded;
  _LifecycleObserver({required this.onBackgrounded});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      onBackgrounded();
    }
  }
}
