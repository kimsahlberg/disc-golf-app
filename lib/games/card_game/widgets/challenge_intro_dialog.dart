import 'package:flutter/material.dart';
import 'board_theme.dart';

Future<void> showChallengeIntroDialog(
  BuildContext context, {
  required int perPlayer,
  required int? reshuffleAfterHole,
}) {
  const body = TextStyle(fontSize: 16);

  Widget point(String text) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("•  ", style: body),
            Expanded(child: Text(text, style: body)),
          ],
        ),
      );

  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      title: const Text("Challenges", textAlign: TextAlign.center),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  perPlayer == 1
                      ? "Every player has 1 challenge on the Challenges tab."
                      : "Every player has $perPlayer challenges on the "
                          "Challenges tab.",
                  style: body),
              point("Complete one during a hole and tick its checkmark."),
              point("When the hole ends, the host accepts or denies it."),
              point("An accepted challenge gives its reward (strokes off your "
                  "score) and is used up."),
              if (reshuffleAfterHole != null)
                point("After hole $reshuffleAfterHole everyone gets a fresh, "
                    "reshuffled set - so complete what you can before then!"),
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: boardGreen, foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text("Let's Go!"),
        ),
      ],
    ),
  );
}
