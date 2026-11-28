import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_room_service.dart';
import 'leave_confirmation.dart';
import 'room_host_guard.dart';
import 'room_models.dart';

enum _LobbyStage { choose, inRoom }

class _RoomCodeDialog extends StatefulWidget {
  const _RoomCodeDialog();

  @override
  State<_RoomCodeDialog> createState() => _RoomCodeDialogState();
}

class _RoomCodeDialogState extends State<_RoomCodeDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final code = _controller.text.trim().toUpperCase();
    if (code.isNotEmpty) Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Join a Room"),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: const InputDecoration(labelText: "Room Code"),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text("Join"),
        ),
      ],
    );
  }
}

class RoomLobbyScreen extends StatefulWidget {
  final String gameType;
  final String title;
  final WidgetBuilder offlineBuilder;
  final Widget Function(BuildContext context, String roomCode, bool isHost)
      gameScreenBuilder;
  final Future<void> Function(BuildContext context, String roomCode)?
      onHostStart;

  const RoomLobbyScreen({
    super.key,
    required this.gameType,
    required this.title,
    required this.offlineBuilder,
    required this.gameScreenBuilder,
    this.onHostStart,
  });

  @override
  State<RoomLobbyScreen> createState() => _RoomLobbyScreenState();
}

class _RoomLobbyScreenState extends State<RoomLobbyScreen> {
  final _service = FirebaseRoomService();
  final _nameController = TextEditingController();

  _LobbyStage _stage = _LobbyStage.choose;
  String? _roomCode;
  bool _isHost = false;
  bool _busy = false;
  String? _error;
  bool _navigated = false;
  RoomHostGuard? _hostGuard;

  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  static final _buttonStyle = ElevatedButton.styleFrom(
    padding: const EdgeInsets.symmetric(vertical: 14),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  );

  @override
  void dispose() {
    _hostGuard?.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _hostGame() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = "Enter your name");
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final code = await _service.createRoom(
        gameType: widget.gameType,
        hostUid: _uid,
        hostDisplayName: _nameController.text.trim(),
      );
      _hostGuard =
          RoomHostGuard(service: _service, roomCode: code, isHost: true);
      setState(() {
        _roomCode = code;
        _isHost = true;
        _stage = _LobbyStage.inRoom;
      });
    } catch (e) {
      setState(() => _error = "Couldn't create room: $e");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _askRoomCode() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = "Enter your name");
      return;
    }
    setState(() => _error = null);
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _RoomCodeDialog(),
    );
    if (code == null || !mounted) return;
    await _joinGame(code);
  }

  Future<void> _joinGame(String code) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _service.joinRoom(
          code: code, uid: _uid, displayName: _nameController.text.trim());
      setState(() {
        _roomCode = code;
        _isHost = false;
        _stage = _LobbyStage.inRoom;
      });
    } catch (e) {
      setState(() => _error = "Couldn't join room: $e");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmAndLeave() async {
    if (!await confirmLeaveRoom(context, isHost: _isHost)) return;
    if (!mounted) return;
    _hostGuard?.closeIfHost();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_stage == _LobbyStage.choose) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: "Your name",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: _buttonStyle,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: widget.offlineBuilder),
                      ),
                      child: const Text("Play"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: _buttonStyle,
                      onPressed: _busy ? null : _askRoomCode,
                      child: const Text("Join"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: _buttonStyle,
                      onPressed: _busy ? null : _hostGame,
                      child: const Text("Host"),
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _service.roomStream(_roomCode!),
      builder: (context, roomSnap) {
        final status = roomSnap.data?.data()?['status'] as String?;
        if (!_isHost && status == 'started' && !_navigated) {
          _navigated = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    widget.gameScreenBuilder(context, _roomCode!, _isHost),
              ),
            );
          });
        }
        if (!_isHost && status == 'closed' && !_navigated) {
          _navigated = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("The host closed the room.")),
            );
            Navigator.of(context).popUntil((route) => route.isFirst);
          });
        }

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _confirmAndLeave();
          },
          child: Scaffold(
            appBar: AppBar(title: Text("Room $_roomCode")),
            body: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Text(
                    _roomCode!,
                    style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 4),
                  ),
                  const SizedBox(height: 20),
                  const Text("Players", style: TextStyle(fontSize: 16)),
                  Expanded(
                    child: StreamBuilder<List<RoomMember>>(
                      stream: _service.membersStream(_roomCode!),
                      builder: (context, memberSnap) {
                        final members = memberSnap.data ?? [];
                        return ListView.builder(
                          itemCount: members.length,
                          itemBuilder: (context, i) {
                            final m = members[i];
                            return ListTile(
                              title: Text(m.displayName),
                              trailing:
                                  m.isHost ? const Icon(Icons.star) : null,
                            );
                          },
                        );
                      },
                    ),
                  ),
                  if (_isHost)
                    ElevatedButton(
                      onPressed: () async {
                        if (widget.onHostStart != null) {
                          await widget.onHostStart!(context, _roomCode!);
                        } else {
                          await _service.startGame(_roomCode!);
                        }
                        final roomDoc = await _service.getRoom(_roomCode!);
                        final status = roomDoc.data()?['status'] as String?;
                        if (status == 'started' && !_navigated) {
                          _navigated = true;
                          if (mounted) {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => widget.gameScreenBuilder(
                                    context, _roomCode!, _isHost),
                              ),
                            );
                          }
                        }
                      },
                      child: const Text("Start Game"),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12.0),
                      child: Text("Waiting for the host to start..."),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
