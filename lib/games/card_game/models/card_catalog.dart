import 'game_card.dart';

enum CardRarity { common, uncommon, rare, legendary }

class CardCatalogEntry {
  final String id;
  final String title;
  final String descriptionTemplate;
  final CardPlayTime playTime;
  final CardRarity rarity;
  final bool requiresTarget;
  final bool isCustom;

  const CardCatalogEntry({
    required this.id,
    required this.title,
    required this.descriptionTemplate,
    required this.playTime,
    required this.rarity,
    required this.requiresTarget,
    this.isCustom = false,
  });

  CardCatalogEntry withRarity(CardRarity newRarity) => CardCatalogEntry(
        id: id,
        title: title,
        descriptionTemplate: descriptionTemplate,
        playTime: playTime,
        rarity: newRarity,
        requiresTarget: requiresTarget,
        isCustom: isCustom,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'descriptionTemplate': descriptionTemplate,
        'playTime': playTime.name,
        'rarity': rarity.name,
        'requiresTarget': requiresTarget,
        'isCustom': isCustom,
      };

  factory CardCatalogEntry.fromJson(Map<String, dynamic> json) =>
      CardCatalogEntry(
        id: json['id'] as String,
        title: json['title'] as String,
        descriptionTemplate: json['descriptionTemplate'] as String,
        playTime: CardPlayTime.values.asNameMap()[json['playTime']] ??
            CardPlayTime.duringHole,
        rarity: CardRarity.values.byName(json['rarity'] as String),
        requiresTarget: json['requiresTarget'] as bool,
        isCustom: json['isCustom'] as bool? ?? false,
      );

  factory CardCatalogEntry.unknown(String id) => CardCatalogEntry(
        id: id,
        title: 'Unknown\nCard',
        descriptionTemplate: 'This card could not be resolved.',
        playTime: CardPlayTime.duringHole,
        rarity: CardRarity.common,
        requiresTarget: false,
      );
}

CardRarity rollRarity(double r) {
  if (r < 0.40) return CardRarity.common;
  if (r < 0.70) return CardRarity.uncommon;
  if (r < 0.90) return CardRarity.rare;
  return CardRarity.legendary;
}

const List<CardCatalogEntry> bundledCardCatalog = [
  CardCatalogEntry(
    id: 'roller',
    title: 'Before Shot\nRoller',
    descriptionTemplate:
        'Force {target} to throw a roller on the upcoming drive or approach.',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.uncommon,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'caddie',
    title: 'Before All Tee\nCaddie',
    descriptionTemplate:
        'Force {target} to carry your discs for the upcoming hole.',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.common,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'eyes_closed',
    title: 'Before Shot\nEyes Closed',
    descriptionTemplate:
        'Force {target} to take the next putt with their eyes closed.',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.uncommon,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'ridicule',
    title: 'After Shot\nRidicule',
    descriptionTemplate:
        'Heckle {target} during a throw. If they react, add a stroke to their score. Reveal and discard this card after.',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.common,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'dealer',
    title: 'Before All Tee\nDealer',
    descriptionTemplate:
        "Trade one player's bag for any other player's bag. The new discs must be used until either of the players gets a birdie.",
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.legendary,
    requiresTarget: false,
  ),
  CardCatalogEntry(
    id: 'thumber',
    title: 'Before Shot\nThumber',
    descriptionTemplate:
        'Force {target} to throw a thumber on the upcoming drive or approach.',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.uncommon,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'cuffed',
    title: 'Before All Tee\nCuffed',
    descriptionTemplate:
        'Choose {target}. They may not play any more cards until hitting a putt without hitting the chains.',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.rare,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'chicken_dinner',
    title: 'Winner Winner\nChicken Dinner',
    descriptionTemplate:
        'Subtract 2 strokes from your score directly after this hole.',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.legendary,
    requiresTarget: false,
  ),
  CardCatalogEntry(
    id: 'next_shot',
    title: 'Before Shot\nNext Shot',
    descriptionTemplate:
        "Choose one of {target}'s discs. That disc must be used on {target}'s next shot.",
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.rare,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'otp',
    title: 'Before All Tee\nOTP',
    descriptionTemplate:
        'Force {target} to play the upcoming hole with only 1 of their discs that you choose.',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.common,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'stranger',
    title: 'Before All Tee\nStranger',
    descriptionTemplate:
        'Force {target} to take the upcoming drive with their off hand.',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.common,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'switcheroo',
    title: 'Before All Tee\nSwitcheroo',
    descriptionTemplate:
        'Force {target} to drive with a putter and putt with a driver on the upcoming hole.',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.common,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'relocate_tee',
    title: 'Before All Tee\nRelocate Tee',
    descriptionTemplate:
        'Use 2 of your discs to create a new tee for {target} on the upcoming hole. The tee must be within 10 meters of the original one.',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.uncommon,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'mini',
    title: 'Before All Tee\nMini',
    descriptionTemplate:
        'Force {target} to throw a mini on the upcoming drive.',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.common,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'straddle',
    title: 'Before Shot\nStraddle',
    descriptionTemplate:
        'Force {target} to straddle putt on the upcoming putt.',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.uncommon,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'shush',
    title: 'Before All Tee\nShush',
    descriptionTemplate:
        'Force {target} to play the upcoming hole without speaking, or suffer a 1 stroke penalty.',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.common,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'swap_cards',
    title: 'Before All Tee\nSwap Cards',
    descriptionTemplate: 'Trade hands with {target}. Discard this card.',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.rare,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'switch_two',
    title: 'Before All Tee\nSwitch Two',
    descriptionTemplate:
        "Trade one player's bag for any other player's bag. The new discs must be used until either of the players gets a birdie.",
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.rare,
    requiresTarget: false,
  ),
  CardCatalogEntry(
    id: 'bat',
    title: 'Before Shot\nBat',
    descriptionTemplate:
        'Force {target} to take the next putt with their eyes closed. This can only be used within circle 1 (10m). If the putt misses, add a stroke.',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.rare,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'show_skills',
    title: 'Before All Tee\nShow Skills',
    descriptionTemplate:
        'Choose {target}. They may not play any more cards until hitting a putt without hitting the chains.',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.rare,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'kobe',
    title: 'Before Shot\nKobe',
    descriptionTemplate:
        'Force {target} to jump putt on the upcoming putt. This cannot be used if within circle 1 (10m).',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.rare,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'reverse_uno',
    title: 'After Card\nReverse Uno',
    descriptionTemplate:
        'Choose a card played this hole that targets only you. Whoever played it has to carry it out instead.',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.legendary,
    requiresTarget: false,
  ),
  CardCatalogEntry(
    id: 'try_again',
    title: 'After Shot\nTry Again',
    descriptionTemplate:
        "Cancel any shot just taken by {target}. A new disc must be used for the new throw. An extra stroke is counted only if it's a missed putt in circle 1 (10m).",
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.common,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'swap_lie',
    title: 'After Shot\nSwap Lie',
    descriptionTemplate:
        'After all players have taken their tee shots, trade lie with {target}.',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.common,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'two_cards',
    title: 'Before All Tee\nTwo Cards',
    descriptionTemplate:
        'Force {target} to discard 2 cards at random (i.e., you pick without seeing the cards).',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.uncommon,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'new_hand',
    title: 'Before All Tee\nNew Hand',
    descriptionTemplate:
        'Force {target} to discard their hand and draw the same number of cards from the deck as you have, excluding this card.',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.legendary,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'chicken_race',
    title: 'Before All Tee\nChicken Race',
    descriptionTemplate:
        "Challenge {target} - the first player to birdie a hole where the other doesn't gets to search the deck and put one card in their hand. Shuffle the deck after.",
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.legendary,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'tomahawk',
    title: 'Before Shot\nTomahawk',
    descriptionTemplate:
        'Force {target} to throw a tomahawk (finger in rim) on the upcoming drive or approach.',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.uncommon,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'grenade',
    title: 'Before Shot\nGrenade',
    descriptionTemplate:
        'Force {target} to throw a grenade (total spike hyzer) on the upcoming drive or approach.',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.common,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'yoink',
    title: 'Before All Tee\nYoink',
    descriptionTemplate:
        "Choose one of {target}'s discs. That disc can only be used by you for the remainder of the round. (If you lose it, you pay it!)",
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.uncommon,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'relocate',
    title: 'After Shot\nRelocate',
    descriptionTemplate:
        "Reposition {target}'s lie by 10m in any direction, provided it's not becoming OB.",
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.uncommon,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'master',
    title: 'Before Shot\nMaster',
    descriptionTemplate:
        "Choose one of {target}'s discs. That disc must be used on {target}'s next shot.",
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.rare,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'nu_uh',
    title: 'After Card\nNu-uh',
    descriptionTemplate:
        'Choose a card that was played this hole and cancel it. That card goes back into the deck. Shuffle the deck.',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.common,
    requiresTarget: false,
  ),
  CardCatalogEntry(
    id: 'three_sixty',
    title: 'Before Shot\n360',
    descriptionTemplate:
        'Force {target} to take their next shot with a 360 run-up. This cannot be used within circle 1 (10m).',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.rare,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'forehand',
    title: 'Before Shot\nForehand',
    descriptionTemplate:
        'Force {target} to throw a sidearm (forehand) on the upcoming drive or approach.',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.common,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'good_luck',
    title: 'Before Shot\nGood Luck',
    descriptionTemplate:
        'Force {target} to throw the next shot with the type of your choosing.',
    playTime: CardPlayTime.duringHole,
    rarity: CardRarity.common,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'puppet_master',
    title: 'Before All Tee\nPuppet Master',
    descriptionTemplate:
        'You decide the shot, shape and line of every throw {target} makes on the upcoming hole.',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.legendary,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'worst_shot',
    title: 'Before All Tee\nWorst Shot',
    descriptionTemplate:
        'Force {target} to throw 2 discs on every throw of the upcoming hole. You pick the worst one each time.',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.rare,
    requiresTarget: true,
  ),
  CardCatalogEntry(
    id: 'best_shot',
    title: 'Before All Tee\nBest Shot',
    descriptionTemplate:
        'Throw 2 discs on every throw of the upcoming hole and pick the best one each time.',
    playTime: CardPlayTime.beforeHoleStarts,
    rarity: CardRarity.rare,
    requiresTarget: false,
  ),
];
