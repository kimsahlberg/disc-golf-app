import 'dart:math';

import 'package:disc_golf_app/games/card_game/models/hole_rules.dart';
import 'package:disc_golf_app/games/card_game/state/state.dart';
import 'package:flutter_test/flutter_test.dart';

void configureWithoutEventOnHoleOne(CardGameState state, int holes,
    {int? challengesPerPlayer}) {
  final seed = Iterable<int>.generate(100).firstWhere(
      (s) => !pickEventHoles(holes, Random(s)).contains(1),
      orElse: () => 0);
  state.configureGame(holes,
      random: Random(seed), challengesPerPlayer: challengesPerPlayer);
}

Future<void> dismissIntro(WidgetTester tester) async {
  final letsGo = find.text("Let's Go!");
  if (letsGo.evaluate().isEmpty) return;
  await tester.tap(letsGo);
  await tester.pumpAndSettle();
}
