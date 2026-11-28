import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'firebase_room_service.dart';

class RoomClosedWatcher {
  final FirebaseRoomService service;
  final String roomCode;
  final bool isHost;
  final VoidCallback onClosed;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;
  bool _handled = false;

  RoomClosedWatcher({
    required this.service,
    required this.roomCode,
    required this.isHost,
    required this.onClosed,
  }) {
    if (!isHost) {
      _sub = service.roomStream(roomCode).listen((snap) {
        final status = snap.data()?['status'] as String?;
        if (status == 'closed' && !_handled) {
          _handled = true;
          onClosed();
        }
      });
    }
  }

  void dispose() {
    _sub?.cancel();
  }
}
