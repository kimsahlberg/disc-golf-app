import 'package:flutter/material.dart';

Future<bool> confirmLeaveRoom(BuildContext context,
    {required bool isHost}) async {
  final leave = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(isHost ? "Close the room?" : "Leave the room?"),
      content: Text(isHost
          ? "This ends the game for everyone in the room."
          : "You'll leave the game and the room."),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text("Stay"),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(isHost ? "Close room" : "Leave"),
        ),
      ],
    ),
  );
  return leave ?? false;
}
