import 'package:flutter/material.dart';
import 'games/spinning_wheel_game/screens/wheel_setup.dart';
import 'games/spinning_wheel_game/screens/wheel_online_game_screen.dart';
import 'games/spinning_wheel_game/screens/wheel_online_setup.dart';
import 'multiplayer/lobby_screen.dart';
import 'package:provider/provider.dart';

import 'games/card_game/screens/set_participating_players.dart';
import 'games/card_game/screens/card_online_game_screen.dart';
import 'games/card_game/screens/card_online_setup.dart';
import 'games/card_game/state/state.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => RoomLobbyScreen(
                      gameType: "spinning_wheel",
                      title: "Wheel Game",
                      offlineBuilder: (context) => const WheelSetupPage(),
                      gameScreenBuilder: (context, roomCode, isHost) =>
                          WheelOnlineGameScreen(
                              roomCode: roomCode, isHost: isHost),
                      onHostStart: (context, roomCode) =>
                          showWheelOnlineSetupDialog(context, roomCode),
                    ),
                  ),
                );
              },
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    "Wheel Game",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            InkWell(
              onTap: () {
                final cardGameState = CardGameState();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChangeNotifierProvider.value(
                      value: cardGameState,
                      child: RoomLobbyScreen(
                        gameType: "card_game",
                        title: "Card Game",
                        offlineBuilder: (context) =>
                            ChangeNotifierProvider.value(
                          value: CardGameState(),
                          child: const PlayerSetupScreen(),
                        ),
                        gameScreenBuilder: (context, roomCode, isHost) =>
                            ChangeNotifierProvider.value(
                          value: cardGameState,
                          child: CardOnlineGameScreen(
                              roomCode: roomCode, isHost: isHost),
                        ),
                        onHostStart: (context, roomCode) =>
                            showCardOnlineSetupDialog(context, roomCode),
                      ),
                    ),
                  ),
                );
              },
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    "Card Game",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
