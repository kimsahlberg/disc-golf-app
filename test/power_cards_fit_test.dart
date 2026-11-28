import 'package:disc_golf_app/games/card_game/models/card_catalog.dart';
import 'package:disc_golf_app/games/card_game/models/game_card.dart';
import 'package:disc_golf_app/games/card_game/screens/card_game_board.dart';
import 'package:disc_golf_app/games/card_game/state/state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_helpers.dart';

CardGameCard _card(String id) =>
    CardGameCard.fromCatalog(bundledCardCatalog.firstWhere((c) => c.id == id));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final size in [const Size(360, 640), const Size(412, 890)]) {
    testWidgets(
        'three long-text cards fit on ${size.width.toInt()}x'
        '${size.height.toInt()}', (tester) async {
      final state = CardGameState();
      state.addPlayer('Kim');
      state.addPlayer('Alice');
      state.players[0].hand
          .addAll([_card('shush'), _card('relocate_tee'), _card('two_cards')]);
      configureWithoutEventOnHoleOne(state, 18);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: ChangeNotifierProvider.value(
            value: state, child: const CardGameBoard()),
      ));
      await tester.pumpAndSettle();
      await dismissIntro(tester);

      final panel = tester.getRect(find.byType(PageView));
      final use = find.widgetWithText(ElevatedButton, 'USE');
      expect(use, findsNWidgets(3));
      for (var i = 0; i < 3; i++) {
        expect(panel.contains(tester.getCenter(use.at(i))), isTrue,
            reason: 'USE button $i is inside the panel');
      }
    });
  }

  testWidgets('a fourth card scrolls into view', (tester) async {
    final state = CardGameState();
    state.addPlayer('Kim');
    state.players[0].hand.addAll([
      _card('shush'),
      _card('relocate_tee'),
      _card('two_cards'),
      _card('caddie'),
    ]);
    configureWithoutEventOnHoleOne(state, 18);
    tester.view.physicalSize = const Size(412, 890);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: ChangeNotifierProvider.value(
          value: state, child: const CardGameBoard()),
    ));
    await tester.pumpAndSettle();
    await dismissIntro(tester);

    await tester.drag(find.text('Before All Tee Shush'), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Before All Tee Caddie'), findsOneWidget);
  });
}
