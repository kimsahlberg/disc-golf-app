import 'package:disc_golf_app/games/card_game/models/card_catalog.dart';
import 'package:disc_golf_app/games/card_game/models/custom_card_store.dart';
import 'package:disc_golf_app/games/card_game/models/game_card.dart';
import 'package:disc_golf_app/games/card_game/screens/manage_cards_screen.dart';
import 'package:disc_golf_app/games/card_game/state/state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<CardGameState> _pump(WidgetTester tester) async {
  final state = CardGameState();
  tester.view.physicalSize = const Size(400, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: ChangeNotifierProvider.value(
        value: state, child: const ManageCardsScreen()),
  ));
  await tester.pumpAndSettle();
  return state;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('swipe left, tap the trash: card leaves the deck, undo restores',
      (tester) async {
    final state = await _pump(tester);
    const title = 'Before Shot - Roller';
    expect(find.text(title), findsOneWidget);

    await tester.drag(find.text(title), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);
    expect(state.effectiveCatalog.any((c) => c.id == 'roller'), isFalse);
    expect(state.removedCardCount, 1);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text(title), findsOneWidget);
    expect(state.removedCardCount, 0);
  });

  testWidgets('swipe right, tap the arrows: card moves to the chosen tier',
      (tester) async {
    final state = await _pump(tester);
    const title = 'Before Shot - Roller';
    await tester.drag(find.text(title), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.keyboard_double_arrow_up), findsOneWidget);

    await tester.tap(find.byIcon(Icons.keyboard_double_arrow_up));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Legendary (10%)').last);
    await tester.pumpAndSettle();

    final roller = state.effectiveCatalog.firstWhere((c) => c.id == 'roller');
    expect(roller.rarity, CardRarity.legendary);
    expect(find.text(title), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_double_arrow_up), findsNothing);
  });

  testWidgets('the add-card dialog fits a narrow phone', (tester) async {
    final state = CardGameState();
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: ChangeNotifierProvider.value(
          value: state, child: const ManageCardsScreen()),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Add a Custom Card'), findsOneWidget);
    expect(find.text('Before All Tee'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a custom card can be re-tiered and removed', (tester) async {
    final state = await _pump(tester);
    await state.addCustomCard(const CardCatalogEntry(
      id: 'custom-1',
      title: 'Mine',
      descriptionTemplate: 'Do a thing',
      playTime: CardPlayTime.duringHole,
      rarity: CardRarity.common,
      requiresTarget: false,
      isCustom: true,
    ));
    await tester.pumpAndSettle();

    await state.setCardRarity(
        state.effectiveCatalog.firstWhere((c) => c.id == 'custom-1'),
        CardRarity.rare);
    expect(state.effectiveCatalog.firstWhere((c) => c.id == 'custom-1').rarity,
        CardRarity.rare);

    await state.removeCardFromDeck(
        state.effectiveCatalog.firstWhere((c) => c.id == 'custom-1'));
    expect(state.effectiveCatalog.any((c) => c.id == 'custom-1'), isFalse);
  });

  testWidgets('removed cards and tier changes survive a restart',
      (tester) async {
    final state = await _pump(tester);
    final roller = state.effectiveCatalog.firstWhere((c) => c.id == 'roller');
    await state.removeCardFromDeck(roller);
    await state.setCardRarity(
        state.effectiveCatalog.firstWhere((c) => c.id == 'caddie'),
        CardRarity.legendary);

    final edits = await DeckEditsStore().load();
    expect(edits.removedIds, {'roller'});
    expect(edits.rarityOverrides, {'caddie': CardRarity.legendary});
  });
}
