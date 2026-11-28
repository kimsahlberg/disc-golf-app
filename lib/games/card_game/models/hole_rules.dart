import 'dart:math';

const List<String> throwTechniques = [
  'Forehand',
  'Backhand',
  'Grenade',
  'Force Flex',
  'Thumber',
  'Roller',
  'Tomahawk',
  'Spike Hyzer',
  'Sky Annie',
];

List<(int, int)> holeEventRanges(int totalHoles) {
  final ranges = <(int, int)>[];
  var first = 1;
  for (var k = 1; k <= 3; k++) {
    final last = (totalHoles * k / 3).round();
    if (last >= first) ranges.add((first, last));
    first = max(first, last + 1);
  }
  return ranges;
}

Set<int> pickEventHoles(int totalHoles, Random random) => {
      for (var (first, last) in holeEventRanges(totalHoles))
        first + random.nextInt(last - first + 1),
    };

class ScoreOption {
  final String label;
  final int delta;
  const ScoreOption(this.label, this.delta);
}

final List<ScoreOption> scoreOptions = [
  const ScoreOption('Ace', -4),
  const ScoreOption('Albatross', -3),
  const ScoreOption('Eagle', -2),
  const ScoreOption('Birdie', -1),
  const ScoreOption('Par', 0),
  const ScoreOption('Bogey', 1),
  for (var n = 2; n <= 30; n++) ScoreOption('+$n', n),
];

final int parScoreIndex = scoreOptions.indexWhere((o) => o.delta == 0);

String formatRelativeScore(int score) => score > 0 ? '+$score' : '$score';
