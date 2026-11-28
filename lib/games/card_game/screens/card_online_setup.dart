import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../multiplayer/firebase_room_service.dart';
import '../models/challenge.dart';
import '../state/card_room_sync.dart';
import '../state/state.dart';
import '../widgets/hole_count_picker.dart';
import 'manage_cards_screen.dart';

Future<void> showCardOnlineSetupDialog(
    BuildContext context, String roomCode) async {
  final cardGameState = context.read<CardGameState>();
  final service = FirebaseRoomService();

  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => ChangeNotifierProvider.value(
      value: cardGameState,
      child: _CardOnlineSetupDialog(
          roomCode: roomCode, cardGameState: cardGameState, service: service),
    ),
  );
}

class _CardOnlineSetupDialog extends StatefulWidget {
  final String roomCode;
  final CardGameState cardGameState;
  final FirebaseRoomService service;

  const _CardOnlineSetupDialog({
    required this.roomCode,
    required this.cardGameState,
    required this.service,
  });

  @override
  State<_CardOnlineSetupDialog> createState() => _CardOnlineSetupDialogState();
}

class _CardOnlineSetupDialogState extends State<_CardOnlineSetupDialog> {
  int _startingCards = 1;
  int _holes = defaultHoleCount;
  int _challenges = defaultChallengesPerPlayer;
  bool _starting = false;
  String? _error;

  Future<void> _start() async {
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      final members = await widget.service.membersStream(widget.roomCode).first;
      widget.cardGameState.players.clear();
      for (var member in members) {
        widget.cardGameState.addPlayer(member.displayName, id: member.uid);
      }
      if (widget.cardGameState.players.isNotEmpty) {
        widget.cardGameState.setLeader(widget.cardGameState.players.first);
      }

      for (var player in widget.cardGameState.players) {
        player.hand.clear();
        for (int i = 0; i < _startingCards; i++) {
          final card = widget.cardGameState.drawRandomCard();
          if (card != null) player.hand.add(card);
        }
      }

      final sync = CardRoomSync(roomCode: widget.roomCode, isHost: true);
      await widget.cardGameState.attachRoomSync(sync);
      widget.cardGameState
          .configureGame(_holes, challengesPerPlayer: _challenges);
      await widget.service.startGame(widget.roomCode);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _error = "Couldn't start: $e");
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Set Up the Card Game"),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Text("Starting cards: "),
                  const SizedBox(width: 12),
                  DropdownButton<int>(
                    value: _startingCards,
                    items: List.generate(5, (i) => i + 1)
                        .map((n) => DropdownMenuItem(
                            value: n, child: Text(n.toString())))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _startingCards = v);
                    },
                  ),
                ],
              ),
              HoleCountPicker(
                value: _holes,
                onChanged: (v) => setState(() => _holes = v),
              ),
              ChallengeCountPicker(
                value: _challenges,
                onChanged: (v) => setState(() => _challenges = v),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.style),
                label: const Text("Manage Cards"),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: widget.cardGameState,
                      child: const ManageCardsScreen(),
                    ),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _starting ? null : () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          onPressed: _starting ? null : _start,
          child: Text(_starting ? "Starting..." : "Start Game"),
        ),
      ],
    );
  }
}
