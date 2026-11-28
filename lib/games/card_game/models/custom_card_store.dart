import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'card_catalog.dart';

class CustomCardStore {
  static const _prefsKey = 'card_game_custom_cards_v1';

  Future<List<CardCatalogEntry>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) =>
            CardCatalogEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> save(List<CardCatalogEntry> cards) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _prefsKey, jsonEncode(cards.map((c) => c.toJson()).toList()));
  }
}

class DeckEdits {
  final Set<String> removedIds;
  final Map<String, CardRarity> rarityOverrides;

  const DeckEdits(
      {this.removedIds = const {}, this.rarityOverrides = const {}});
}

class DeckEditsStore {
  static const _removedKey = 'card_game_removed_cards_v1';
  static const _raritiesKey = 'card_game_rarity_overrides_v1';

  Future<DeckEdits> load() async {
    final prefs = await SharedPreferences.getInstance();
    final removed = prefs.getStringList(_removedKey) ?? const [];
    final raw = prefs.getString(_raritiesKey);
    final overrides = <String, CardRarity>{};
    if (raw != null) {
      for (final e in (jsonDecode(raw) as Map).entries) {
        final rarity = CardRarity.values.asNameMap()[e.value];
        if (rarity != null) overrides[e.key as String] = rarity;
      }
    }
    return DeckEdits(removedIds: removed.toSet(), rarityOverrides: overrides);
  }

  Future<void> save(DeckEdits edits) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_removedKey, edits.removedIds.toList());
    await prefs.setString(_raritiesKey,
        jsonEncode(edits.rarityOverrides.map((id, r) => MapEntry(id, r.name))));
  }
}
