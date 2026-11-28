import 'package:disc_golf_app/games/card_game/models/challenge.dart';
import 'package:disc_golf_app/games/card_game/screens/card_game_board.dart';
import 'package:disc_golf_app/games/card_game/state/state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_helpers.dart';

CardGameState _game({bool allChallenges = false}) {
  final state = CardGameState()
    ..addPlayer('Kim')
    ..addPlayer('Alice');
  configureWithoutEventOnHoleOne(state, 18,
      challengesPerPlayer: allChallenges ? 99 : null);
  if (!allChallenges) {
    for (var p in state.players) {
      p.challenges = [resolveChallenge('win_a_hole')];
    }
  }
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

Future<void> _startHole(WidgetTester tester, CardGameState state) async {
  for (var p in state.players) {
    state.selectViewer(p);
    state.toggleReady();
  }
  state.selectViewer(state.players[0]);
  await tester.pumpAndSettle();
  expect(state.stage, CardHoleStage.playing);
}

Future<void> _openSettleDialog(WidgetTester tester) async {
  await tester.tap(find.widgetWithIcon(InkWell, Icons.arrow_forward));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('every player starts with "Win a hole", shown with a checkmark',
      (tester) async {
    final state = _game();
    expect(state.players[0].challenges.first.title, 'Win a hole');
    await _pump(tester, state);

    await tester.tap(find.text('Challenges'));
    await tester.pumpAndSettle();
    expect(find.text('Win a hole'), findsOneWidget);
    expect(find.text('-1'), findsOneWidget);
    expect(find.textContaining('Reward'), findsNothing);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
  });

  test('asking for more challenges than exist gives the maximum', () {
    final state = _game(allChallenges: true);
    expect(state.challengesPerPlayer, maxChallengesPerPlayer);
    const expected = {
      'Win a hole': -1,
      'Wrong leg': -2,
      'Speed run': -4,
      'Shotgun': -2,
      'Call your shot': -2,
    };
    for (var p in state.players) {
      expect({for (var c in p.challenges) c.title: c.rewardStrokes}, expected);
    }
  });

  test('the host picks how many challenges everyone gets', () {
    for (final count in [0, 1, 2, 4]) {
      final state = CardGameState()
        ..addPlayer('Kim')
        ..addPlayer('Alice');
      configureWithoutEventOnHoleOne(state, 18, challengesPerPlayer: count);
      for (var p in state.players) {
        expect(p.challenges, hasLength(count));
        expect(p.challenges.map((c) => c.id).toSet(), hasLength(count));
      }
    }
    final standard = CardGameState()..addPlayer('Kim');
    configureWithoutEventOnHoleOne(standard, 18);
    expect(
        standard.players[0].challenges, hasLength(defaultChallengesPerPlayer));
  });

  test('challenges are reshuffled after the halfway hole', () {
    final state = CardGameState()
      ..addPlayer('Kim')
      ..addPlayer('Alice');
    configureWithoutEventOnHoleOne(state, 4, challengesPerPlayer: 3);
    expect(state.halfwayHole, 2);

    void playHole({bool accept = false}) {
      for (var p in state.players) {
        state.selectViewer(p);
        state.toggleReady();
      }
      state.selectViewer(state.players[0]);
      state.toggleChallengeClaim(state.players[0].challenges.first.id);
      state.requestFinishHole();
      final claim = state.claims.single;
      state.endHole({for (var p in state.players) p.id: 0},
          acceptedClaims: accept ? {claim.key} : const {});
    }

    List<String> ids(int player) =>
        state.players[player].challenges.map((c) => c.id).toList();

    playHole(accept: true);
    expect(state.players[0].challenges, hasLength(2));
    final alice = ids(1);

    playHole();
    expect(state.currentHole, 3);
    expect(state.players[0].challenges, hasLength(3));
    expect(state.players[1].challenges, hasLength(3));

    final kimAfter = ids(0);
    final aliceAfter = ids(1);
    expect(alice, hasLength(3));
    playHole();
    expect(ids(0), kimAfter);
    expect(ids(1), aliceAfter);
  });

  test('a one-hole round is never reshuffled', () {
    final state = CardGameState()..addPlayer('Kim');
    configureWithoutEventOnHoleOne(state, 1);
    expect(state.halfwayHole, 1);
    expect(state.isLastHole, isTrue);
  });

  test('an accepted challenge pays its reward, others are untouched', () {
    final state = _game(allChallenges: true);
    for (var p in state.players) {
      state.selectViewer(p);
      state.toggleReady();
    }
    state.selectViewer(state.players[0]);
    state.toggleChallengeClaim('speed_run');
    state.toggleChallengeClaim('shotgun');
    state.requestFinishHole();
    final speedRun =
        state.claims.firstWhere((c) => c.challenge.id == 'speed_run');
    state.endHole({'local-0': 0, 'local-1': 0}, acceptedClaims: {speedRun.key});

    expect(state.players[0].totalScore, -4);
    expect(state.players[0].challenges.map((c) => c.id).toSet(),
        {'win_a_hole', 'wrong_leg', 'shotgun', 'call_your_shot'});
  });

  testWidgets(
      'the rules box shows when the round starts and closes with Let\'s Go!',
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

    expect(find.text('Challenges'), findsWidgets);
    expect(
        find.textContaining('Every player has 3 challenges'), findsOneWidget);
    expect(find.textContaining('After hole 9'), findsOneWidget);
    expect(find.textContaining('host accepts or denies'), findsOneWidget);

    await tester.tap(find.text("Let's Go!"));
    await tester.pumpAndSettle();
    expect(find.text("Let's Go!"), findsNothing);

    state.selectViewer(state.players[1]);
    await tester.pumpAndSettle();
    expect(find.text("Let's Go!"), findsNothing);
  });

  testWidgets('no rules box when nobody has challenges', (tester) async {
    final state = CardGameState()
      ..addPlayer('Kim')
      ..addPlayer('Alice');
    configureWithoutEventOnHoleOne(state, 18, challengesPerPlayer: 0);
    tester.view.physicalSize = const Size(540, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: ChangeNotifierProvider.value(
          value: state, child: const CardGameBoard()),
    ));
    await tester.pumpAndSettle();
    expect(find.text("Let's Go!"), findsNothing);
  });

  testWidgets('can only be ticked once the hole is underway, and unticked',
      (tester) async {
    final state = _game();
    await _pump(tester, state);
    await tester.tap(find.text('Challenges'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.check_circle_outline));
    await tester.pumpAndSettle();
    expect(state.claims, isEmpty);

    await _startHole(tester, state);
    await tester.tap(find.byIcon(Icons.check_circle_outline));
    await tester.pumpAndSettle();
    expect(state.claims.map((c) => c.player.name), ['Kim']);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text("Waiting for the host's verdict"), findsOneWidget);

    await tester.tap(find.byIcon(Icons.check_circle));
    await tester.pumpAndSettle();
    expect(state.claims, isEmpty);
  });

  testWidgets('host accepts: -1 stroke and the challenge is used up',
      (tester) async {
    final state = _game();
    await _pump(tester, state);
    await tester.tap(find.text('Challenges'));
    await tester.pumpAndSettle();
    await _startHole(tester, state);
    await tester.tap(find.byIcon(Icons.check_circle_outline));
    await tester.pumpAndSettle();

    await _openSettleDialog(tester);
    expect(find.text('Challenges completed?'), findsOneWidget);
    expect(find.text('Win a hole (-1 stroke)'), findsOneWidget);

    final confirm = find.widgetWithText(ElevatedButton, 'Confirm');
    expect(tester.widget<ElevatedButton>(confirm).onPressed, isNull);
    await tester.tap(find.byTooltip('Accept'));
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(state.currentHole, 2);
    expect(state.players[0].totalScore, -1);
    expect(state.players[0].challenges, isEmpty);
    expect(state.players[1].totalScore, 0);
    expect(state.players[1].challenges, hasLength(1));
    expect(state.claims, isEmpty);
  });

  testWidgets('host denies: no reward and the challenge stays', (tester) async {
    final state = _game();
    await _pump(tester, state);
    await tester.tap(find.text('Challenges'));
    await tester.pumpAndSettle();
    await _startHole(tester, state);
    await tester.tap(find.byIcon(Icons.check_circle_outline));
    await tester.pumpAndSettle();

    await _openSettleDialog(tester);
    await tester.tap(find.byTooltip('Deny'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm'));
    await tester.pumpAndSettle();

    expect(state.players[0].totalScore, 0);
    expect(state.players[0].challenges, hasLength(1));
    expect(state.claims, isEmpty);
  });

  testWidgets('no ticks means no challenge section in the score dialog',
      (tester) async {
    final state = _game();
    await _pump(tester, state);
    await _startHole(tester, state);
    await _openSettleDialog(tester);
    expect(find.text('Challenges completed?'), findsNothing);
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Confirm'))
            .onPressed,
        isNotNull);
  });
}
