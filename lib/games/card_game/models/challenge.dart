import 'dart:math';

import 'player.dart';

class CardChallenge {
  final String id;
  final String title;
  final String description;
  final int rewardStrokes;

  const CardChallenge({
    required this.id,
    required this.title,
    required this.description,
    required this.rewardStrokes,
  });

  String get rewardNumber =>
      rewardStrokes > 0 ? '+$rewardStrokes' : '$rewardStrokes';

  String get rewardLabel {
    final sign = rewardStrokes > 0 ? '+' : '';
    final unit = rewardStrokes.abs() == 1 ? 'stroke' : 'strokes';
    return '$sign$rewardStrokes $unit';
  }
}

const List<CardChallenge> challengeCatalog = [
  CardChallenge(
    id: 'win_a_hole',
    title: 'Win a hole',
    description: 'Finish a hole with the best score of all players.',
    rewardStrokes: -1,
  ),
  CardChallenge(
    id: 'wrong_leg',
    title: 'Wrong leg',
    description: 'Play a whole hole only on your wrong leg.',
    rewardStrokes: -2,
  ),
  CardChallenge(
    id: 'speed_run',
    title: 'Speed run',
    description:
        "Run up and throw each shot before any other player gets to the green, all the way until you're in the basket.",
    rewardStrokes: -4,
  ),
  CardChallenge(
    id: 'shotgun',
    title: 'Shotgun',
    description: 'Shotgun your drink.',
    rewardStrokes: -2,
  ),
  CardChallenge(
    id: 'call_your_shot',
    title: 'Call your shot',
    description:
        'Say out loud where the disc will land before you throw, then hit it.',
    rewardStrokes: -2,
  ),
];

const defaultChallengesPerPlayer = 3;

int get maxChallengesPerPlayer => challengeCatalog.length;

List<CardChallenge> dealChallenges(int count, Random random) =>
    ([...challengeCatalog]..shuffle(random))
        .take(count.clamp(0, maxChallengesPerPlayer))
        .toList();

CardChallenge resolveChallenge(String id) =>
    challengeCatalog.where((c) => c.id == id).firstOrNull ??
    CardChallenge(
      id: id,
      title: 'Unknown challenge',
      description: 'This challenge could not be resolved.',
      rewardStrokes: 0,
    );

class ChallengeClaim {
  final CardGamePlayer player;
  final CardChallenge challenge;

  const ChallengeClaim(this.player, this.challenge);

  String get key => claimKey(player.id, challenge.id);
}

String claimKey(String playerId, String challengeId) =>
    '$playerId|$challengeId';
