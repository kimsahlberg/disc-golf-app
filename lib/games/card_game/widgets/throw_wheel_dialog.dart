import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_fortune_wheel/flutter_fortune_wheel.dart';
import '../../spinning_wheel_game/screens/wheel_game.dart' show OutlinedText;
import '../models/hole_rules.dart';

const _sliceColors = <Color>[
  Colors.redAccent,
  Colors.blueAccent,
  Colors.greenAccent,
  Colors.orangeAccent,
  Colors.purpleAccent,
  Colors.pinkAccent,
];

Future<void> showThrowWheelDialog(
  BuildContext context, {
  required void Function(String result) onResult,
}) {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ThrowWheelDialog(onResult: onResult),
  );
}

class _ThrowWheelDialog extends StatefulWidget {
  final void Function(String result) onResult;

  const _ThrowWheelDialog({required this.onResult});

  @override
  State<_ThrowWheelDialog> createState() => _ThrowWheelDialogState();
}

class _ThrowWheelDialogState extends State<_ThrowWheelDialog> {
  final _controller = StreamController<int>.broadcast();
  int? _landedIndex;
  int? _pendingIndex;
  bool _spinning = false;

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  void _spin() {
    final index = Random().nextInt(throwTechniques.length);
    setState(() {
      _spinning = true;
      _pendingIndex = index;
    });
    _controller.add(index);
  }

  void _onSpinEnd() {
    final index = _pendingIndex;
    if (index == null) return;
    setState(() {
      _spinning = false;
      _landedIndex = index;
    });
    widget.onResult(throwTechniques[index]);
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      for (var i = 0; i < throwTechniques.length; i++)
        FortuneItem(
          child: OutlinedText(
            text: throwTechniques[i],
            textStyle: const TextStyle(
              fontSize: 16,
              fontFamily: 'YangBagus',
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            strokeWidth: 3,
          ),
          style: FortuneItemStyle(
            color: _sliceColors[i % _sliceColors.length],
            borderColor: Colors.white,
            borderWidth: 4,
          ),
        ),
    ];
    final landed = _landedIndex;

    return PopScope(
        canPop: landed != null,
        child: AlertDialog(
          title: const Text("THROW-wheel", textAlign: TextAlign.center),
          content: SizedBox(
            width: 300,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 280,
                  child: FortuneWheel(
                    animateFirst: false,
                    selected: _controller.stream,
                    items: items,
                    onAnimationEnd: _onSpinEnd,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 32,
                  child: landed == null
                      ? null
                      : Text("You throw: ${throwTechniques[landed]}!",
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            if (landed != null)
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("OK"),
              )
            else
              ElevatedButton(
                onPressed: _spinning ? null : _spin,
                child: const Text("Spin!"),
              ),
          ],
        ));
  }
}
