import 'package:flutter/material.dart';
import '../../../multiplayer/leave_confirmation.dart';
import 'package:provider/provider.dart';
import '../../../multiplayer/firebase_room_service.dart';
import '../../../multiplayer/room_closed_watcher.dart';
import '../../../multiplayer/room_host_guard.dart';
import '../state/card_room_sync.dart';
import '../state/state.dart';
import 'card_game_board.dart';

class CardOnlineGameScreen extends StatefulWidget {
  final String roomCode;
  final bool isHost;

  const CardOnlineGameScreen(
      {super.key, required this.roomCode, required this.isHost});

  @override
  State<CardOnlineGameScreen> createState() => _CardOnlineGameScreenState();
}

class _CardOnlineGameScreenState extends State<CardOnlineGameScreen> {
  final _service = FirebaseRoomService();
  late final RoomHostGuard _hostGuard;
  late final RoomClosedWatcher _closedWatcher;

  @override
  void initState() {
    super.initState();
    if (!widget.isHost) {
      final cardGameState = context.read<CardGameState>();
      cardGameState.attachRoomSync(
          CardRoomSync(roomCode: widget.roomCode, isHost: false));
    }
    _hostGuard = RoomHostGuard(
        service: _service, roomCode: widget.roomCode, isHost: widget.isHost);
    _closedWatcher = RoomClosedWatcher(
      service: _service,
      roomCode: widget.roomCode,
      isHost: widget.isHost,
      onClosed: () {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("The host closed the room.")),
        );
        Navigator.of(context).popUntil((route) => route.isFirst);
      },
    );
  }

  @override
  void dispose() {
    _hostGuard.dispose();
    _closedWatcher.dispose();
    super.dispose();
  }

  Future<void> _confirmAndLeave() async {
    if (!await confirmLeaveRoom(context, isHost: widget.isHost)) return;
    if (!mounted) return;
    _hostGuard.closeIfHost();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmAndLeave();
        },
        child: const CardGameBoard(),
      );
}
