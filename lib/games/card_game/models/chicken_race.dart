const chickenRaceCardId = 'chicken_race';

class ChickenRace {
  final String id;
  final String playerId;
  final String targetId;

  const ChickenRace({
    required this.id,
    required this.playerId,
    required this.targetId,
  });

  Map<String, dynamic> toJson() =>
      {'id': id, 'playerId': playerId, 'targetId': targetId};

  factory ChickenRace.fromJson(Map<String, dynamic> json) => ChickenRace(
        id: json['id'] as String,
        playerId: json['playerId'] as String,
        targetId: json['targetId'] as String,
      );
}
