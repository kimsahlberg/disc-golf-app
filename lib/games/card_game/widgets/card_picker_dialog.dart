import 'package:flutter/material.dart';
import '../models/card_catalog.dart';
import '../models/game_card.dart';
import '../state/state.dart';
import 'board_theme.dart';

const _rarityColors = {
  CardRarity.common: Color(0xFF757575),
  CardRarity.uncommon: Color(0xFF26A69A),
  CardRarity.rare: Color(0xFF2A4FC1),
  CardRarity.legendary: Color(0xFFF29B1D),
};

Future<void> showCardPickerDialog(BuildContext context, CardGameState state) {
  final playerName = state.nameOf(state.cardPickPlayerId);
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => Dialog.fullscreen(
      child: _CardPickerScreen(state: state, playerName: playerName),
    ),
  );
}

class _CardPickerScreen extends StatefulWidget {
  final CardGameState state;
  final String playerName;

  const _CardPickerScreen({required this.state, required this.playerName});

  @override
  State<_CardPickerScreen> createState() => _CardPickerScreenState();
}

class _CardPickerScreenState extends State<_CardPickerScreen> {
  String? _selectedId;

  late final List<CardCatalogEntry> _deck = [...widget.state.effectiveCatalog]
    ..sort((a, b) {
      final byRarity = b.rarity.index.compareTo(a.rarity.index);
      return byRarity != 0 ? byRarity : a.title.compareTo(b.title);
    });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text("${widget.playerName}: pick a card"),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                "Chicken Race won! Search the deck and choose one card for "
                "your hand.",
                style: TextStyle(fontSize: 16),
              ),
            ),
            for (var entry in _deck) _cardTile(entry),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: boardGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _selectedId == null
                  ? null
                  : () {
                      widget.state.pickCard(_selectedId!);
                      Navigator.pop(context);
                    },
              child: const Text("Take card", style: TextStyle(fontSize: 18)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cardTile(CardCatalogEntry entry) {
    final selected = entry.id == _selectedId;
    final card = CardGameCard.fromCatalog(entry);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
            color: selected ? boardGreen : Colors.transparent, width: 3),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _selectedId = entry.id),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.workspace_premium,
                  color: _rarityColors[entry.rarity], size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(card.displayTitle,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(card.descriptionFor(null),
                        style: TextStyle(
                            fontSize: 14, color: Colors.grey.shade800)),
                  ],
                ),
              ),
              if (selected)
                const Icon(Icons.check_circle, color: boardGreen, size: 28),
            ],
          ),
        ),
      ),
    );
  }
}
