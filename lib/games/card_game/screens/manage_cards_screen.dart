import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/card_catalog.dart';
import '../models/game_card.dart';
import '../state/state.dart';
import '../widgets/swipe_action_tile.dart';

const _rarityLabels = {
  CardRarity.common: 'Common (40%)',
  CardRarity.uncommon: 'Uncommon (30%)',
  CardRarity.rare: 'Rare (20%)',
  CardRarity.legendary: 'Legendary (10%)',
};

class ManageCardsScreen extends StatefulWidget {
  const ManageCardsScreen({super.key});

  @override
  State<ManageCardsScreen> createState() => _ManageCardsScreenState();
}

class _ManageCardsScreenState extends State<ManageCardsScreen> {
  final ValueNotifier<String?> _openCardId = ValueNotifier(null);

  @override
  void dispose() {
    _openCardId.dispose();
    super.dispose();
  }

  void _remove(CardGameState state, CardCatalogEntry card) {
    state.removeCardFromDeck(card);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text("Removed ${card.title.replaceAll('\n', ' - ')}"),
        action: SnackBarAction(
            label: "Undo", onPressed: () => state.restoreCard(card)),
      ));
  }

  Future<void> _changeTier(CardGameState state, CardCatalogEntry card) async {
    final picked = await showDialog<CardRarity>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text("Move to tier"),
        children: [
          for (final r in CardRarity.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, r),
              child: Row(
                children: [
                  Expanded(child: Text(_rarityLabels[r]!)),
                  if (r == card.rarity) const Icon(Icons.check, size: 20),
                ],
              ),
            ),
        ],
      ),
    );
    _openCardId.value = null;
    if (picked != null && picked != card.rarity) {
      state.setCardRarity(card, picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cardGameState = context.watch<CardGameState>();
    final catalog = cardGameState.effectiveCatalog;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Manage Cards"),
        actions: [
          if (cardGameState.removedCardCount > 0)
            IconButton(
              tooltip: "Restore removed cards",
              icon: const Icon(Icons.restore),
              onPressed: cardGameState.restoreRemovedCards,
            ),
        ],
      ),
      body: ListView(
        children: CardRarity.values.map((rarity) {
          final cards = catalog.where((c) => c.rarity == rarity).toList();
          return ExpansionTile(
            title: Text(_rarityLabels[rarity]!),
            initiallyExpanded: true,
            children: cards.map((c) {
              return SwipeActionTile(
                key: ValueKey(c.id),
                id: c.id,
                openId: _openCardId,
                onRemove: () => _remove(cardGameState, c),
                onChangeTier: () => _changeTier(cardGameState, c),
                child: ListTile(
                  title: Row(
                    children: [
                      Expanded(child: Text(c.title.replaceAll('\n', ' - '))),
                      if (c.isCustom)
                        const Padding(
                          padding: EdgeInsets.only(left: 8.0),
                          child: Chip(
                              label: Text("Custom"),
                              visualDensity: VisualDensity.compact),
                        ),
                    ],
                  ),
                  subtitle: Text(c.descriptionTemplate),
                ),
              );
            }).toList(),
          );
        }).toList(),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddCardDialog(context, cardGameState),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddCardDialog(BuildContext context, CardGameState cardGameState) {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    CardPlayTime playTime = CardPlayTime.beforeHoleStarts;
    CardRarity rarity = CardRarity.common;
    bool requiresTarget = true;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: const Text("Add a Custom Card"),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: "Title",
                      hintText: "Before Shot\\nMy Card",
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? "Required" : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: "Description",
                      hintText: "Use {target} for the opponent's name",
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? "Required" : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<CardPlayTime>(
                    initialValue: playTime,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: "Play time"),
                    items: const [
                      DropdownMenuItem(
                          value: CardPlayTime.beforeHoleStarts,
                          child: Text("Before All Tee")),
                      DropdownMenuItem(
                          value: CardPlayTime.duringHole,
                          child: Text("During the hole")),
                    ],
                    onChanged: (v) => setState(() => playTime = v ?? playTime),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<CardRarity>(
                    initialValue: rarity,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: "Rarity"),
                    items: CardRarity.values
                        .map((r) => DropdownMenuItem(
                            value: r, child: Text(_rarityLabels[r]!)))
                        .toList(),
                    onChanged: (v) => setState(() => rarity = v ?? rarity),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text("Targets an opponent"),
                    value: requiresTarget,
                    onChanged: (v) => setState(() => requiresTarget = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final id = 'custom-${DateTime.now().microsecondsSinceEpoch}';
                cardGameState.addCustomCard(CardCatalogEntry(
                  id: id,
                  title: titleController.text.trim(),
                  descriptionTemplate: descriptionController.text.trim(),
                  playTime: playTime,
                  rarity: rarity,
                  requiresTarget: requiresTarget,
                  isCustom: true,
                ));
                Navigator.pop(dialogContext);
              },
              child: const Text("Add"),
            ),
          ],
        ),
      ),
    );
  }
}
