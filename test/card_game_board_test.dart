import 'dart:math';

import 'package:disc_golf_app/games/card_game/models/card_catalog.dart';
import 'package:disc_golf_app/games/card_game/models/game_card.dart';
import 'package:disc_golf_app/games/card_game/models/hole_rules.dart';
import 'package:disc_golf_app/games/card_game/screens/card_game_board.dart';
import 'package:disc_golf_app/games/card_game/state/state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_helpers.dart';

CardGameCard _card(String id) =>
    CardGameCard.fromCatalog(bundledCardCatalog.firstWhere((c) => c.id == id));

CardGameState _game({int players = 5, int holes = 18}) {
  final state = CardGameState();
  for (var i = 1; i <= players; i++) {
    state.addPlayer('Player $i');
  }
  for (var p in state.players) {
    p.hand
      ..add(_card('caddie'))
      ..add(_card('roller'));
  }
  configureWithoutEventOnHoleOne(state, holes);
  return state;
}

Future<void> _pump(WidgetTester tester, CardGameState state) async {
  tester.view.physicalSize = const Size(540, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: ChangeNotifierProvider.value(
        value: state, child: const CardGameBoard()),
  ));
  await tester.pumpAndSettle();
  await dismissIntro(tester);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('hole events', () {
    test('the round is split into thirds', () {
      expect(holeEventRanges(18), [(1, 6), (7, 12), (13, 18)]);
      expect(holeEventRanges(10), [(1, 3), (4, 7), (8, 10)]);
      expect(holeEventRanges(4), [(1, 1), (2, 3), (4, 4)]);
    });
    test('one random hole is picked in each third', () {
      for (var seed = 0; seed < 50; seed++) {
        final holes = pickEventHoles(18, Random(seed)).toList()..sort();
        expect(holes.length, 3);
        expect(holes[0], inInclusiveRange(1, 6));
        expect(holes[1], inInclusiveRange(7, 12));
        expect(holes[2], inInclusiveRange(13, 18));
      }
      expect(
          {
            for (var s = 0; s < 50; s++)
              pickEventHoles(18, Random(s)).toString()
          }.length,
          greaterThan(1));
    });
    test('tiny rounds never produce hole 0', () {
      expect(pickEventHoles(1, Random()), {1});
      expect(pickEventHoles(2, Random()), {1, 2});
      expect(pickEventHoles(3, Random()), {1, 2, 3});
    });
    test('configureGame picks the holes for the round', () {
      final state = CardGameState()..addPlayer('A');
      state.configureGame(12, random: Random(1));
      expect(state.eventHoles.length, 3);
      expect(state.eventHoles.every((h) => h >= 1 && h <= 12), isTrue);
    });
  });

  test('score options run Ace .. Par .. Bogey .. +30', () {
    expect(scoreOptions.first.label, 'Ace');
    expect(scoreOptions[parScoreIndex].label, 'Par');
    expect(scoreOptions[parScoreIndex + 1].label, 'Bogey');
    expect(scoreOptions.last.label, '+30');
    expect(scoreOptions.map((o) => o.delta).toList(),
        [...List.generate(scoreOptions.length, (i) => i - 4)]);
  });

  testWidgets('shows players, holes and powers; players strip scrolls',
      (tester) async {
    await _pump(tester, _game(players: 5));
    expect(find.text('Powers'), findsOneWidget);
    expect(find.text('Player 1'), findsOneWidget);
    await tester.drag(find.text('Player 1'), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Player 5'), findsOneWidget);
    expect(find.text('Before All Tee Caddie'), findsOneWidget);
  });

  testWidgets('before-tee cards are playable pre-hole, others after Ready',
      (tester) async {
    final state = _game(players: 2);
    await _pump(tester, state);

    ElevatedButton use(int i) => tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'USE').at(i));
    expect(use(0).onPressed, isNotNull);
    expect(use(1).onPressed, isNull);

    Finder arrow() => find.widgetWithIcon(InkWell, Icons.arrow_forward);
    expect(tester.widget<InkWell>(arrow()).onTap, isNull);

    await tester.tap(find.text('Ready'));
    await tester.pump();
    expect(state.stage, CardHoleStage.preHole);
    await tester.tap(find.text('Player 2'));
    await tester.pump();
    await tester.tap(find.text('Ready'));
    await tester.pumpAndSettle();
    expect(state.stage, CardHoleStage.playing);
    expect(use(0).onPressed, isNull);
    expect(use(1).onPressed, isNotNull);
    expect(tester.widget<InkWell>(arrow()).onTap, isNotNull);
  });

  testWidgets('using a power toasts for 3s, dismisses on tap, logs history',
      (tester) async {
    final state = _game(players: 3);
    await _pump(tester, state);

    await tester.tap(find.widgetWithText(ElevatedButton, 'USE').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SimpleDialogOption, 'Player 2'));
    await tester.pumpAndSettle();

    expect(find.text('Player 1 played Before All Tee Caddie'), findsOneWidget);
    expect(find.text('Affects: Player 2'), findsOneWidget);
    expect(state.viewer!.hand.length, 1);

    Matcher shown(bool v) => v ? equals(1.0) : equals(0.0);
    double toastOpacity(String detail) => tester
        .widget<AnimatedOpacity>(find
            .ancestor(
                of: find.text(detail), matching: find.byType(AnimatedOpacity))
            .first)
        .opacity;
    expect(toastOpacity('Affects: Player 2'), shown(true));
    await tester.pump(const Duration(seconds: 3, milliseconds: 100));
    expect(toastOpacity('Affects: Player 2'), shown(false));

    await tester.tap(find.text('Player 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'USE').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SimpleDialogOption, 'Player 3'));
    await tester.pumpAndSettle();
    expect(toastOpacity('Affects: Player 3'), shown(true));
    await tester.tapAt(const Offset(270, 500));
    await tester.pumpAndSettle();
    expect(toastOpacity('Affects: Player 3'), shown(false));

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(find.text('Hole 1'), findsWidgets);
    expect(find.text('Player 1 → Player 2'), findsOneWidget);
    expect(find.text('Player 2 → Player 3'), findsOneWidget);

    final caddie = _card('caddie').descriptionFor('Player 2');
    expect(find.text(caddie), findsNothing);
    await tester.tap(find.text('Player 1 → Player 2'));
    await tester.pumpAndSettle();
    expect(find.text(caddie), findsOneWidget);
    await tester.tap(find.text('Player 1 → Player 2'));
    await tester.pumpAndSettle();
    expect(find.text(caddie), findsNothing);
  });

  testWidgets('finishing a hole: score dialog, next hole, event hole page',
      (tester) async {
    final state = _game(players: 2, holes: 3);
    await _pump(tester, state);
    expect(find.text('HOLE EVENT!'), findsOneWidget);

    state.toggleReady();
    state.selectViewer(state.players[1]);
    state.toggleReady();
    await tester.pumpAndSettle();
    expect(state.stage, CardHoleStage.playing);

    await tester.tap(find.widgetWithIcon(InkWell, Icons.arrow_forward));
    await tester.pumpAndSettle();
    expect(find.text('Settle Hole 1'), findsOneWidget);
    expect(find.text('Par'), findsNWidgets(2));
    final left = find.byIcon(Icons.chevron_left);
    final right = find.byIcon(Icons.chevron_right);
    await tester.tap(left.at(0));
    await tester.tap(left.at(0));
    await tester.tap(right.at(1));
    await tester.tap(right.at(1));
    await tester.pumpAndSettle();
    expect(find.text('Eagle'), findsOneWidget);
    expect(find.text('+2'), findsOneWidget);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(state.currentHole, 2);
    expect(state.stage, CardHoleStage.preHole);
    expect(state.players[0].totalScore, -2);
    expect(state.players[1].totalScore, 2);
    expect(state.players[0].hand.length, 2);
    expect(state.players[1].hand.length, 4);
    expect(state.currentHole, 2);
  });

  testWidgets('cancelling the score dialog resumes the hole', (tester) async {
    final state = _game(players: 1, holes: 5);
    await _pump(tester, state);
    state.toggleReady();
    await tester.pumpAndSettle();
    expect(state.stage, CardHoleStage.playing);
    await tester.tap(find.widgetWithIcon(InkWell, Icons.arrow_forward));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(state.stage, CardHoleStage.playing);
    expect(state.currentHole, 1);
  });

  testWidgets('last hole ends the game with standings', (tester) async {
    final state = _game(players: 2, holes: 1);
    await _pump(tester, state);
    state.toggleReady();
    state.selectViewer(state.players[1]);
    state.toggleReady();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithIcon(InkWell, Icons.arrow_forward));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_right).at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(state.finished, isTrue);
    expect(find.text('Game over'), findsOneWidget);
    expect(find.text('Back to menu'), findsOneWidget);
  });

  testWidgets('holes strip scrolls when there are many holes', (tester) async {
    await _pump(tester, _game(players: 2, holes: 18));
    expect(find.text('18'), findsNothing);
    await tester.drag(find.text('3'), const Offset(-3000, 0));
    await tester.pumpAndSettle();
    expect(find.text('18'), findsOneWidget);
  });

  testWidgets('hole event: spinning the THROW-wheel records a technique',
      (tester) async {
    final state = _game(players: 2, holes: 3);
    await _pump(tester, state);
    expect(state.throwResultFor('local-0'), isNull);

    await tester.tap(find.text('SPIN!'));
    await tester.pumpAndSettle();
    expect(find.text('THROW-wheel'), findsOneWidget);
    await tester.tap(find.text('Spin!'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    expect(throwTechniques, contains(state.throwResultFor('local-0')));
    expect(find.textContaining('You throw:'), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final result = state.throwResultFor('local-0')!;
    expect(find.text('You: $result'), findsOneWidget);
    expect(state.throwResultFor('local-1'), isNull);
  });

  testWidgets('hole event page can be closed once everyone has spun',
      (tester) async {
    final state = _game(players: 2, holes: 3);
    await _pump(tester, state);
    expect(find.text('HOLE EVENT!'), findsOneWidget);

    state.recordThrowSpin('Roller');
    await tester.pumpAndSettle();
    expect(find.text('CLOSE'), findsNothing);

    state.selectViewer(state.players[1]);
    state.recordThrowSpin('Sky Annie');
    await tester.pumpAndSettle();
    expect(find.text('CLOSE'), findsOneWidget);

    await tester.tap(find.text('CLOSE'));
    await tester.pumpAndSettle();
    expect(find.text('HOLE EVENT!'), findsNothing);
    expect(find.text('Powers'), findsOneWidget);
    expect(find.text('Challenges'), findsOneWidget);
  });

  test('the wheel has the extra throws', () {
    expect(
        throwTechniques,
        containsAll([
          'Forehand',
          'Backhand',
          'Grenade',
          'Force Flex',
          'Thumber',
          'Roller',
          'Tomahawk',
          'Spike Hyzer',
          'Sky Annie',
        ]));
  });

  testWidgets('players are sorted lowest score first, no points label',
      (tester) async {
    final state = _game(players: 3);
    state.players[0].totalScore = 5;
    state.players[1].totalScore = -2;
    state.players[2].totalScore = 5;
    await _pump(tester, state);
    expect(find.text('0p'), findsNothing);
    double x(String name) => tester.getCenter(find.text(name)).dx;
    expect(x('Player 2'), lessThan(x('Player 1')));
    expect(x('Player 1'), lessThan(x('Player 3')));
  });

  testWidgets('host can go back to a finished hole and correct its scores',
      (tester) async {
    final state = _game(players: 2, holes: 5);
    await _pump(tester, state);

    Future<void> playHole(int p1, int p2) async {
      state.selectViewer(state.players[0]);
      state.toggleReady();
      state.selectViewer(state.players[1]);
      state.toggleReady();
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithIcon(InkWell, Icons.arrow_forward));
      await tester.pumpAndSettle();
      for (var i = 0; i < p1.abs(); i++) {
        await tester.tap(find
            .byIcon(p1 < 0 ? Icons.chevron_left : Icons.chevron_right)
            .at(0));
      }
      for (var i = 0; i < p2.abs(); i++) {
        await tester.tap(find
            .byIcon(p2 < 0 ? Icons.chevron_left : Icons.chevron_right)
            .at(1));
      }
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
    }

    await playHole(-1, 2);
    await playHole(0, 1);
    expect(state.currentHole, 3);
    expect([state.players[0].totalScore, state.players[1].totalScore], [-1, 3]);

    await tester.tap(find.text('1').first);
    await tester.pumpAndSettle();
    expect(state.reviewHole, 1);
    expect(state.currentHole, 3);
    expect(find.text('Editing hole 1'), findsOneWidget);
    expect(find.text('Ready'), findsNothing);

    await tester.tap(find.widgetWithIcon(InkWell, Icons.arrow_forward));
    await tester.pumpAndSettle();
    expect(find.text('Correct Hole 1'), findsOneWidget);
    expect(find.text('Birdie'), findsOneWidget);
    expect(find.text('+2'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_right).at(0));
    await tester.tap(find.byIcon(Icons.chevron_left).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(state.reviewHole, isNull);
    expect(state.currentHole, 3);
    expect([state.players[0].totalScore, state.players[1].totalScore], [0, 2]);
    expect(state.holeResultFor(1), {'local-0': 0, 'local-1': 1});
    expect(find.text('Ready'), findsOneWidget);
  });

  testWidgets('unplayed holes cannot be opened for review', (tester) async {
    final state = _game(players: 1, holes: 5);
    await _pump(tester, state);
    await tester.tap(find.text('3').first);
    await tester.pumpAndSettle();
    expect(state.reviewHole, isNull);
  });
}
