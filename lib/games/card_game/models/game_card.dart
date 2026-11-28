import 'card_catalog.dart';

enum CardPlayTime {
  beforeHoleStarts,
  duringHole,
}

class CardGameCard {
  final String id;
  final String title;
  final String descriptionTemplate;
  final CardPlayTime playTime;
  final CardRarity rarity;
  final bool requiresTarget;

  CardGameCard({
    required this.id,
    required this.title,
    required this.descriptionTemplate,
    required this.playTime,
    required this.rarity,
    required this.requiresTarget,
  });

  factory CardGameCard.fromCatalog(CardCatalogEntry e) => CardGameCard(
        id: e.id,
        title: e.title,
        descriptionTemplate: e.descriptionTemplate,
        playTime: e.playTime,
        rarity: e.rarity,
        requiresTarget: e.requiresTarget,
      );

  String get displayTitle => title.replaceAll('\n', ' ');

  String descriptionFor(String? targetName) =>
      descriptionTemplate.replaceAll('{target}', targetName ?? 'an opponent');
}
