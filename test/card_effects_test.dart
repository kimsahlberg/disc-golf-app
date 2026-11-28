import 'package:disc_golf_app/games/card_game/models/card_catalog.dart';
import 'package:disc_golf_app/games/card_game/models/card_effects.dart';
import 'package:disc_golf_app/games/card_game/models/game_card.dart';
import 'package:disc_golf_app/games/card_game/models/play_log_entry.dart';
import 'package:disc_golf_app/games/card_game/models/player.dart';
import 'package:disc_golf_app/games/card_game/screens/card_game_board.dart';
import 'package:disc_golf_app/games/card_game/state/state.dart';
import 'package:disc_golf_app/multiplayer/leave_confirmation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_helpers.dart';

CardGameCard _card(String id) =>
    CardGameCard.fromCatalog(bundledCardCatalog.firstWhere((c) => c.id == id));

CardGameState _game(List<List<String>> hands, {int holes = 18}) {
  const names = ['Kim', 'Alice', 'Bob'];
  final state = CardGameState();
  for (var i = 0; i < hands.length; i++) {
    state.addPlayer(names[i]);
    state.players[i].hand.addAll(hands[i].map(_card));
  }
  configureWithoutEventOnHoleOne(state, holes, challengesPerPlayer: 0);
  return state;
}

void _play(CardGameState state, int player, String cardId,
    {int? target, int? playIndex}) {
  state.selectViewer(state.players[player]);
  final card = state.players[player].hand.firstWhere((c) => c.id == cardId);
  state.usePower(card,
      target: target == null ? null : state.players[target],
      playIndex: playIndex);
}

void _readyAll(CardGameState state) {
  for (var p in state.players) {
    state.selectViewer(p);
    state.toggleReady();
  }
  state.selectViewer(state.players[0]);
}

void _endHole(CardGameState state, {Set<String> acceptedUncuffs = const {}}) {
  state.requestFinishHole();
  state.endHole({for (var p in state.players) p.id: 0},
      acceptedUncuffs: acceptedUncuffs);
}

List<String> _ids(CardGamePlayer p) => p.hand.map((c) => c.id).toList()..sort();

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Winner Winner Chicken Dinner', () {
    test('is renamed and says what it does', () {
      final entry =
          bundledCardCatalog.firstWhere((c) => c.id == chickenDinnerCardId);
      expect(entry.title, 'Winner Winner\nChicken Dinner');
      expect(entry.descriptionTemplate, contains('2 strokes'));
    });

    test('takes 2 strokes off directly after the hole', () {
      final state = _game([
        ['chicken_dinner'],
        [],
      ]);
      _readyAll(state);
      _play(state, 0, chickenDinnerCardId);
      expect(state.players[0].totalScore, 0);
      state.requestFinishHole();
      state.endHole({'local-0': 1, 'local-1': 0});
      expect(state.players[0].totalScore, -1);
      expect(state.players[1].totalScore, 0);
    });

    test('a Nu-uh on it means no strokes come off', () {
      final state = _game([
        ['chicken_dinner'],
        ['nu_uh'],
      ]);
      _readyAll(state);
      _play(state, 0, chickenDinnerCardId);
      _play(state, 1, nuUhCardId, playIndex: 0);
      expect(state.playLog[0].cancelled, isTrue);
      _endHole(state);
      expect(state.players[0].totalScore, 0);
    });
  });

  group('Nu-uh', () {
    test('has to name a card played this hole', () {
      final state = _game([
        ['nu_uh'],
        [],
      ]);
      _readyAll(state);
      expect(state.cancellablePlays, isEmpty);
      _play(state, 0, nuUhCardId, playIndex: 0);
      expect(state.players[0].hand, hasLength(1));
      expect(state.playLog, isEmpty);
    });

    test('cannot cancel a Nu-uh, a cancelled card, or last hole\'s card', () {
      final state = _game([
        ['nu_uh', 'nu_uh', 'nu_uh'],
        ['chicken_dinner'],
      ]);
      _readyAll(state);
      _play(state, 1, chickenDinnerCardId);
      expect(state.cancellablePlays.map((p) => p.$1), [0]);
      _play(state, 0, nuUhCardId, playIndex: 0);
      expect(state.playLog[1].cancels, 0);
      expect(state.cancellablePlays, isEmpty);

      _play(state, 0, nuUhCardId, playIndex: 1);
      _play(state, 0, nuUhCardId, playIndex: 0);
      expect(state.playLog, hasLength(2));
      expect(state.players[0].hand, hasLength(2));

      _endHole(state);
      expect(state.cancellablePlays, isEmpty);
    });

    test('cancels a Chicken Race', () {
      final state = _game([
        ['chicken_race'],
        ['nu_uh'],
      ]);
      _play(state, 0, 'chicken_race', target: 1);
      expect(state.chickenRaces, hasLength(1));
      _readyAll(state);
      _play(state, 1, nuUhCardId, playIndex: 0);
      expect(state.chickenRaces, isEmpty);
    });

    test('goes in the play log with what it cancelled, and survives sync', () {
      final entry = CardPlayLogEntry(
          hole: 2,
          playerId: 'a',
          cardId: nuUhCardId,
          cancels: 3,
          cancelled: true,
          discardedIds: ['x', 'y']);
      final back = CardPlayLogEntry.fromJson(entry.toJson());
      expect([
        back.cancels,
        back.cancelled,
        back.discardedIds
      ], [
        3,
        true,
        ['x', 'y']
      ]);
    });
  });

  group('Cuffed', () {
    for (final cuffId in cuffCardIds) {
      test('$cuffId: the cuffed player cannot play cards', () {
        final state = _game([
          [cuffId],
          ['caddie'],
        ]);
        _play(state, 0, cuffId, target: 1);
        expect(state.isCuffed('local-1'), isTrue);
        expect(state.isCuffed('local-0'), isFalse);

        state.selectViewer(state.players[1]);
        final caddie = state.players[1].hand.single;
        expect(state.canUseNow(caddie), isFalse);
        _play(state, 1, 'caddie', target: 0);
        expect(state.players[1].hand, hasLength(1));
        expect(state.playLog, hasLength(1));
      });
    }

    test('the host decides on the Uncuffed request at the end of the hole', () {
      final state = _game([
        ['cuffed'],
        ['caddie'],
      ]);
      _play(state, 0, 'cuffed', target: 1);

      state.selectViewer(state.players[1]);
      state.toggleUncuffRequest();
      expect(state.uncuffRequesters, isEmpty);

      _readyAll(state);
      state.selectViewer(state.players[1]);
      state.toggleUncuffRequest();
      expect(state.uncuffRequesters.map((p) => p.name), ['Alice']);
      state.toggleUncuffRequest();
      expect(state.uncuffRequesters, isEmpty);
      state.toggleUncuffRequest();

      _endHole(state);
      expect(state.isCuffed('local-1'), isTrue);
      expect(state.uncuffRequesters, isEmpty);

      _readyAll(state);
      state.selectViewer(state.players[1]);
      state.toggleUncuffRequest();
      _endHole(state, acceptedUncuffs: {'local-1'});
      expect(state.isCuffed('local-1'), isFalse);

      state.selectViewer(state.players[1]);
      final caddie = state.players[1].hand.firstWhere((c) => c.id == 'caddie');
      expect(state.canUseNow(caddie), isTrue);
      final before = state.playLog.length;
      state.usePower(caddie, target: state.players[0]);
      expect(state.playLog, hasLength(before + 1));
    });

    test('a Nu-uh on the Cuffed card lets them play again', () {
      final state = _game([
        ['cuffed'],
        ['caddie'],
        ['nu_uh'],
      ]);
      _play(state, 0, 'cuffed', target: 1);
      expect(state.isCuffed('local-1'), isTrue);
      _readyAll(state);
      _play(state, 2, nuUhCardId, playIndex: 0);
      expect(state.isCuffed('local-1'), isFalse);
    });
  });

  group('Two Cards', () {
    test('the target really discards two cards at random', () {
      final state = _game([
        ['two_cards'],
        ['caddie', 'roller', 'grenade', 'forehand'],
      ]);
      _play(state, 0, twoCardsCardId, target: 1);
      expect(state.players[1].hand, hasLength(2));
      final entry = state.playLog.single;
      expect(entry.discardedIds, hasLength(2));
      expect([..._ids(state.players[1]), ...entry.discardedIds]..sort(),
          ['caddie', 'forehand', 'grenade', 'roller']);
    });

    test('with fewer than two cards they lose what they have', () {
      final state = _game([
        ['two_cards'],
        ['caddie'],
      ]);
      _play(state, 0, twoCardsCardId, target: 1);
      expect(state.players[1].hand, isEmpty);
    });

    test('a Nu-uh gives the cards back', () {
      final state = _game([
        ['two_cards'],
        ['caddie', 'roller', 'grenade'],
        ['nu_uh'],
      ]);
      _play(state, 0, twoCardsCardId, target: 1);
      expect(state.players[1].hand, hasLength(1));
      _readyAll(state);
      _play(state, 2, nuUhCardId, playIndex: 0);
      expect(_ids(state.players[1]), ['caddie', 'grenade', 'roller']);
    });
  });

  group('Swap Cards', () {
    test('the two players trade hands, and the card itself is discarded', () {
      final state = _game([
        ['swap_cards', 'roller'],
        ['caddie', 'grenade', 'forehand'],
      ]);
      _play(state, 0, swapCardsCardId, target: 1);
      expect(_ids(state.players[0]), ['caddie', 'forehand', 'grenade']);
      expect(_ids(state.players[1]), ['roller']);
    });

    test('a Nu-uh swaps them back', () {
      final state = _game([
        ['swap_cards', 'roller'],
        ['caddie', 'grenade', 'forehand'],
        ['nu_uh'],
      ]);
      _play(state, 0, swapCardsCardId, target: 1);
      _readyAll(state);
      _play(state, 2, nuUhCardId, playIndex: 0);
      expect(_ids(state.players[0]), ['roller']);
      expect(_ids(state.players[1]), ['caddie', 'forehand', 'grenade']);
    });
  });

  group('New Hand', () {
    test('the target swaps their hand for as many new cards as you have left',
        () {
      final state = _game([
        ['new_hand', 'roller', 'caddie'],
        ['grenade', 'forehand', 'mini', 'thumber'],
      ]);
      _play(state, 0, newHandCardId, target: 1);
      final entry = state.playLog.single;
      expect([...entry.discardedIds]..sort(),
          ['forehand', 'grenade', 'mini', 'thumber']);
      expect(state.players[1].hand, hasLength(2));
      expect(entry.drawnIds, hasLength(2));
      expect(_ids(state.players[1]), [...entry.drawnIds]..sort());
    });

    test('with nothing left in hand the target ends up empty-handed', () {
      final state = _game([
        ['new_hand'],
        ['grenade', 'forehand'],
      ]);
      _play(state, 0, newHandCardId, target: 1);
      expect(state.players[1].hand, isEmpty);
    });

    test('a Nu-uh puts their old hand back', () {
      final state = _game([
        ['new_hand', 'roller'],
        ['grenade', 'forehand', 'mini'],
        ['nu_uh'],
      ]);
      _play(state, 0, newHandCardId, target: 1);
      _readyAll(state);
      _play(state, 2, nuUhCardId, playIndex: 0);
      expect(_ids(state.players[1]), ['forehand', 'grenade', 'mini']);
    });
  });

  group('Reverse Uno', () {
    test('sends a card back: whoever played it carries it out instead', () {
      final state = _game([
        List.filled(6, 'reverse_uno'),
        ['two_cards', 'caddie', 'roller', 'grenade'],
        ['nu_uh'],
      ]);
      _play(state, 1, twoCardsCardId, target: 0);
      expect(state.players[0].hand, hasLength(4));
      _readyAll(state);
      expect(state.reversiblePlaysFor('local-0').map((p) => p.$1), [0]);

      _play(state, 0, reverseUnoCardId, playIndex: 0);
      expect(state.players[0].hand, hasLength(5));
      expect(state.players[1].hand, hasLength(1));
      expect(state.playLog[0].targetId, 'local-0');
      expect(state.playLog[0].effectiveTargetId, 'local-1');
      expect(state.playLog[1].reverses, 0);
      expect(state.reversiblePlaysFor('local-0'), isEmpty);

      _play(state, 2, nuUhCardId, playIndex: 1);
      expect(state.playLog[0].redirectedTo, isNull);
      expect(state.players[1].hand, hasLength(3));
      expect(state.players[0].hand, hasLength(3));
    });

    test('a text-only card just changes who has to do it', () {
      final state = _game([
        ['reverse_uno'],
        ['roller'],
      ]);
      _readyAll(state);
      _play(state, 1, 'roller', target: 0);
      _play(state, 0, reverseUnoCardId, playIndex: 0);
      expect(state.playLog[0].targetId, 'local-0');
      expect(state.playLog[0].effectiveTargetId, 'local-1');
    });

    test('only cards played at you alone this hole can be sent back', () {
      final state = _game([
        ['reverse_uno', 'reverse_uno', 'reverse_uno'],
        ['chicken_race', 'roller'],
        ['caddie'],
      ]);
      _play(state, 1, 'chicken_race', target: 0);
      _play(state, 2, 'caddie', target: 1);
      _readyAll(state);
      _play(state, 1, 'roller', target: 0);
      expect(state.reversiblePlaysFor('local-0').map((p) => p.$1), [2]);

      _play(state, 0, reverseUnoCardId, playIndex: 0);
      _play(state, 0, reverseUnoCardId, playIndex: 1);
      expect(state.playLog, hasLength(3));
      expect(state.players[0].hand, hasLength(3));
    });
  });

  Future<void> pumpBoard(WidgetTester tester, CardGameState state) async {
    tester.view.physicalSize = const Size(540, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: ChangeNotifierProvider.value(
          value: state, child: const CardGameBoard()),
    ));
    await tester.pumpAndSettle();
  }

  group('on the board', () {
    testWidgets('Nu-uh asks which card to cancel', (tester) async {
      final state = _game([
        ['nu_uh'],
        ['roller'],
      ]);
      _readyAll(state);
      await pumpBoard(tester, state);

      await tester.tap(find.widgetWithText(ElevatedButton, 'USE'));
      await tester.pumpAndSettle();
      expect(find.text('No card has been played this hole to cancel.'),
          findsOneWidget);
      expect(state.playLog, isEmpty);

      _play(state, 1, 'roller', target: 0);
      state.selectViewer(state.players[0]);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'USE'));
      await tester.pumpAndSettle();
      expect(find.text('Nu-uh - cancel which card?'), findsOneWidget);
      await tester.tap(find.descendant(
          of: find.byType(SimpleDialog),
          matching: find.text('Before Shot Roller')));
      await tester.pumpAndSettle();

      expect(state.playLog, hasLength(2));
      expect(state.playLog[0].cancelled, isTrue);
      expect(state.playLog[1].cancels, 0);

      await tester.tap(find.byIcon(Icons.history));
      await tester.pumpAndSettle();
      expect(find.text('Before Shot Roller (cancelled)'), findsOneWidget);
      expect(find.text("Kim → cancels Alice's Before Shot Roller"),
          findsOneWidget);
    });

    testWidgets('Reverse Uno asks which card to send back', (tester) async {
      final state = _game([
        ['reverse_uno'],
        ['roller'],
      ]);
      _readyAll(state);
      await pumpBoard(tester, state);

      await tester.tap(find.widgetWithText(ElevatedButton, 'USE'));
      await tester.pumpAndSettle();
      expect(find.text('No card played this hole targets only you.'),
          findsOneWidget);

      _play(state, 1, 'roller', target: 0);
      state.selectViewer(state.players[0]);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'USE'));
      await tester.pumpAndSettle();
      expect(find.text('Reverse Uno - send back which card?'), findsOneWidget);
      await tester.tap(find.descendant(
          of: find.byType(SimpleDialog),
          matching: find.text('Before Shot Roller')));
      await tester.pumpAndSettle();
      expect(state.playLog[0].effectiveTargetId, 'local-1');

      await tester.tap(find.byIcon(Icons.history));
      await tester.pumpAndSettle();
      expect(find.text('Alice → Kim (sent back)'), findsOneWidget);
      expect(find.text("Kim → reverses Alice's Before Shot Roller"),
          findsOneWidget);
    });

    testWidgets('a cuffed player gets an Uncuffed button, the host rules on it',
        (tester) async {
      final state = _game([
        ['cuffed'],
        ['caddie'],
      ]);
      _play(state, 0, 'cuffed', target: 1);
      state.selectViewer(state.players[1]);
      await pumpBoard(tester, state);

      expect(find.text("You're cuffed"), findsNWidgets(2));
      expect(
          tester
              .widget<ElevatedButton>(
                  find.widgetWithText(ElevatedButton, 'USE'))
              .onPressed,
          isNull);
      expect(
          tester
              .widget<ElevatedButton>(
                  find.widgetWithText(ElevatedButton, 'Uncuffed'))
              .onPressed,
          isNull);

      _readyAll(state);
      state.selectViewer(state.players[1]);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Uncuffed'));
      await tester.pumpAndSettle();
      expect(find.text('Requested'), findsOneWidget);

      await tester.tap(find.widgetWithIcon(InkWell, Icons.arrow_forward));
      await tester.pumpAndSettle();
      expect(find.text('Uncuffed?'), findsOneWidget);
      final confirm = find.widgetWithText(ElevatedButton, 'Confirm');
      expect(tester.widget<ElevatedButton>(confirm).onPressed, isNull);
      await tester.tap(find.byTooltip('Let them go'));
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      expect(state.isCuffed('local-1'), isFalse);
      expect(find.text("You're cuffed"), findsNothing);
    });

    testWidgets(
        'the hole event wheel has no Cancel and the page cannot be '
        'swiped away', (tester) async {
      final state = _game([[], []], holes: 3);
      await pumpBoard(tester, state);
      expect(find.text('HOLE EVENT!'), findsOneWidget);

      for (final dx in [400.0, -400.0]) {
        await tester.drag(find.text('HOLE EVENT!'), Offset(dx, 0));
        await tester.pumpAndSettle();
        expect(find.text('HOLE EVENT!'), findsOneWidget);
      }

      await tester.tap(find.text('SPIN!'));
      await tester.pumpAndSettle();
      expect(find.text('THROW-wheel'), findsOneWidget);
      expect(find.text('Spin!'), findsOneWidget);
      expect(find.text('Cancel'), findsNothing);
    });
  });

  testWidgets('leaving a room asks first', (tester) async {
    bool? answer;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Column(children: [
            ElevatedButton(
                onPressed: () async =>
                    answer = await confirmLeaveRoom(context, isHost: true),
                child: const Text('host back')),
            ElevatedButton(
                onPressed: () async =>
                    answer = await confirmLeaveRoom(context, isHost: false),
                child: const Text('guest back')),
          ]),
        ),
      ),
    ));

    await tester.tap(find.text('host back'));
    await tester.pumpAndSettle();
    expect(find.text('Close the room?'), findsOneWidget);
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(answer, isFalse);

    await tester.tap(find.text('guest back'));
    await tester.pumpAndSettle();
    expect(find.text('Leave the room?'), findsOneWidget);
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(answer, isTrue);
  });
}
