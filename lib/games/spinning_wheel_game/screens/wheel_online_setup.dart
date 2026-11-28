import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../multiplayer/firebase_room_service.dart';
import '../../../multiplayer/room_models.dart';
import '../state/app_state.dart';
import '../state/wheel_room_sync.dart';

Future<void> showWheelOnlineSetupDialog(
    BuildContext context, String roomCode) async {
  final appState = context.read<MyAppState>();
  final service = FirebaseRoomService();

  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => _WheelOnlineSetupDialog(
      roomCode: roomCode,
      appState: appState,
      service: service,
    ),
  );
}

class _WheelOnlineSetupDialog extends StatefulWidget {
  final String roomCode;
  final MyAppState appState;
  final FirebaseRoomService service;

  const _WheelOnlineSetupDialog({
    required this.roomCode,
    required this.appState,
    required this.service,
  });

  @override
  State<_WheelOnlineSetupDialog> createState() =>
      _WheelOnlineSetupDialogState();
}

class _WheelOnlineSetupDialogState extends State<_WheelOnlineSetupDialog> {
  final _formKey = GlobalKey<FormState>();
  int _numberOfSlots = 3;
  final List<TextEditingController> _controllers = [];
  WheelMode _mode = WheelMode.classic;
  bool _starting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _updateControllers();
  }

  void _updateControllers() {
    if (_controllers.length < _numberOfSlots) {
      for (int i = _controllers.length; i < _numberOfSlots; i++) {
        _controllers.add(TextEditingController());
      }
    } else if (_controllers.length > _numberOfSlots) {
      _controllers.removeRange(_numberOfSlots, _controllers.length);
    }
  }

  @override
  void dispose() {
    for (var c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _start() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      final slots = _controllers.map((c) => c.text).toList();
      widget.appState.updateItems(slots, mode: _mode, users: const []);
      final sync = WheelRoomSync(roomCode: widget.roomCode, isHost: true);
      await widget.appState.attachRoomSync(sync);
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
      title: const Text("Set Up the Wheel"),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Text("Slots: "),
                    const SizedBox(width: 12),
                    DropdownButton<int>(
                      value: _numberOfSlots,
                      items: List.generate(10, (i) => i + 1)
                          .map((n) => DropdownMenuItem(
                              value: n, child: Text(n.toString())))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _numberOfSlots = v;
                            _updateControllers();
                          });
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 200,
                  child: ListView.builder(
                    itemCount: _numberOfSlots,
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: TextFormField(
                        controller: _controllers[i],
                        decoration: InputDecoration(labelText: "Slot ${i + 1}"),
                        validator: (v) =>
                            (v == null || v.isEmpty) ? "Required" : null,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<WheelMode>(
                  segments: const [
                    ButtonSegment(
                        value: WheelMode.classic, label: Text("Classic")),
                    ButtonSegment(
                        value: WheelMode.sharedElimination,
                        label: Text("Shared")),
                    ButtonSegment(
                        value: WheelMode.perUserPools,
                        label: Text("Per-Player")),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) => setState(() => _mode = s.first),
                ),
                if (_mode == WheelMode.perUserPools) ...[
                  const SizedBox(height: 12),
                  StreamBuilder<List<RoomMember>>(
                    stream: widget.service.membersStream(widget.roomCode),
                    builder: (context, snap) {
                      final members = snap.data ?? [];
                      return Text(
                        "Each player in the room gets their own pool: "
                        "${members.map((m) => m.displayName).join(', ')}",
                        style: const TextStyle(fontStyle: FontStyle.italic),
                      );
                    },
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
              ],
            ),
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
