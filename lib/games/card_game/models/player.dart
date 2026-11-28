import 'challenge.dart';
import 'game_card.dart';

class CardGamePlayer {
  final String id;
  final String name;
  bool isLeader;
  int totalScore;
  int points;
  List<CardGameCard> hand = [];
  List<CardChallenge> challenges = [];
  CardGamePlayer({
    required this.id,
    required this.name,
    this.isLeader = false,
    this.totalScore = 0,
    this.points = 0,
  });
}
