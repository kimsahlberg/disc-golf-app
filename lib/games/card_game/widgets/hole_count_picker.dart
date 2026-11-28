import 'package:flutter/material.dart';
import '../models/challenge.dart';

const defaultHoleCount = 18;
const _minHoles = 1;
const _maxHoles = 36;

class HoleCountPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const HoleCountPicker(
      {super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => _CountStepper(
      label: "Holes: ",
      value: value,
      min: _minHoles,
      max: _maxHoles,
      onChanged: onChanged);
}

class ChallengeCountPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const ChallengeCountPicker(
      {super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => _CountStepper(
      label: "Challenges: ",
      value: value,
      min: 0,
      max: maxChallengesPerPlayer,
      onChanged: onChanged);
}

class _CountStepper extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const _CountStepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: value > min ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 36,
          child: Text('$value',
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          onPressed: value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}
