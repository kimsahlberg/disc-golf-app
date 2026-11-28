import 'package:disc_golf_app/games/card_game/models/card_catalog.dart';
import 'package:disc_golf_app/games/card_game/models/chicken_race.dart';
import 'package:disc_golf_app/games/card_game/models/game_card.dart';
import 'package:disc_golf_app/games/card_game/screens/card_game_board.dart';
import 'package:disc_golf_app/games/card_game/state/state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_helpers.dart';

CardGameState _game({int holes = 18}) {
  final state = CardGameState()
    ..addPlayer('Kim')
    ..addPlayer('Alice');
  state.players[0].hand.add(CardGameCard.fromCatalog(
      bundledCardCatalog.firstWhere((c) => c.id == chickenRaceCardId)));
  configureWithoutEventOnHoleOne(state, holes, challengesPerPlayer: 0);
  return state;
}

void _playRace(CardGameState state) {
  state.selectViewer(state.players[0]);
  state.usePower(state.players[0].hand.first, target: state.players[1]);
}

void _finishHole(CardGameState state) {
  for (var p in state.players) {
    state.selectViewer(p);
    state.toggleReady();
  }
  state.selectViewer(state.players[0]);
  state.requestFinishHole();
  expect(state.stage, CardHoleStage.scoring);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('playing Chicken Race starts a race between the two players', () {
    final state = _game();
    expect(state.chickenRaces, isEmpty);
    _playRace(state);
    expect(state.chickenRaces, hasLength(1));
    expect(state.chickenRaces.single.playerId, 'local-0');
    expect(state.chickenRaces.single.targetId, 'local-1');
  });

  test('the winner the host names gets to pick a card from the deck', () {
    final state = _game();
    _playRace(state);
    _finishHole(state);
    final race = state.chickenRaces.single;
    state.endHole({'local-0': 0, 'local-1': 0},
        raceWinners: {race.id: 'local-1'});

    expect(state.chickenRaces, isEmpty);
    expect(state.cardPickPlayerId, 'local-1');
    final handBefore = state.players[1].hand.length;

    state.pickCard('forehand');
    expect(state.cardPickPlayerId, isNull);
    expect(state.players[1].hand.map((c) => c.id), contains('forehand'));
    expect(state.players[1].hand.length, handBefore + 1);
    expect(state.players[0].hand.any((c) => c.id == 'forehand'), isFalse);
  });

  test('if nobody wins the hole the race carries on to the next hole', () {
    final state = _game();
    _playRace(state);
    _finishHole(state);
    state.endHole({'local-0': 0, 'local-1': 0});
    expect(state.chickenRaces, hasLength(1));
    expect(state.cardPickPlayerId, isNull);
    expect(state.currentHole, 2);
  });

  test('a race nobody won on hole 1 can still be won on hole 2', () {
    final state = _game();
    _playRace(state);
    _finishHole(state);
    state.endHole({'local-0': 0, 'local-1': 0});
    expect(state.chickenRaces, hasLength(1));
    expect(state.cardPickPlayerId, isNull);

    _finishHole(state);
    state.endHole({'local-0': -1, 'local-1': 0},
        raceWinners: {state.chickenRaces.single.id: 'local-0'});
    expect(state.currentHole, 3);
    expect(state.chickenRaces, isEmpty);
    expect(state.cardPickPlayerId, 'local-0');
    state.pickCard('grenade');
    expect(state.players[0].hand.map((c) => c.id), contains('grenade'));
  });

  test('a winner can only be one of the two players', () {
    final state = _game();
    state.addPlayer('Third');
    _playRace(state);
    _finishHole(state);
    final race = state.chickenRaces.single;
    state.endHole({'local-0': 0, 'local-1': 0, 'local-2': 0},
        raceWinners: {race.id: 'local-2'});
    expect(state.chickenRaces, hasLength(1));
    expect(state.cardPickPlayerId, isNull);
  });

  test('a pick can only be made once per win', () {
    final state = _game();
    _playRace(state);
    _finishHole(state);
    state.endHole({'local-0': 0, 'local-1': 0},
        raceWinners: {state.chickenRaces.single.id: 'local-0'});
    state.pickCard('forehand');
    final hand = state.players[0].hand.length;
    state.pickCard('grenade');
    expect(state.players[0].hand.length, hand);
  });

  test('on the last hole nobody picks a card', () {
    final state = _game(holes: 1);
    _playRace(state);
    _finishHole(state);
    state.endHole({'local-0': 0, 'local-1': 0},
        raceWinners: {state.chickenRaces.single.id: 'local-0'});
    expect(state.finished, isTrue);
    expect(state.cardPickPlayerId, isNull);
  });

  testWidgets('host names the winner, then the winner picks a card',
      (tester) async {
    final state = _game();
    tester.view.physicalSize = const Size(540, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: ChangeNotifierProvider.value(
          value: state, child: const CardGameBoard()),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'USE'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SimpleDialogOption, 'Alice'));
    await tester.pumpAndSettle();
    expect(state.chickenRaces, hasLength(1));

    for (var p in state.players) {
      state.selectViewer(p);
      state.toggleReady();
    }
    state.selectViewer(state.players[0]);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithIcon(InkWell, Icons.arrow_forward));
    await tester.pumpAndSettle();

    expect(find.text('Chicken Race'), findsOneWidget);
    expect(find.text('Kim vs Alice'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Alice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(find.text('Alice: pick a card'), findsOneWidget);
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Take card'))
            .onPressed,
        isNull);
    await tester.scrollUntilVisible(find.text('Before Shot Forehand'), 300,
        scrollable: find.descendant(
            of: find.byType(PopScope).last, matching: find.byType(Scrollable)));
    await tester.tap(find.text('Before Shot Forehand'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take card'));
    await tester.pumpAndSettle();

    expect(find.text('Alice: pick a card'), findsNothing);
    expect(state.players[1].hand.map((c) => c.id), contains('forehand'));
    expect(state.cardPickPlayerId, isNull);
  });
}
