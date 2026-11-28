import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/challenge.dart';
import '../state/state.dart';
import '../widgets/hole_count_picker.dart';
import 'card_game_board.dart';
import 'manage_cards_screen.dart';

class PlayerSetupScreen extends StatefulWidget {
  const PlayerSetupScreen({super.key});

  @override
  State<PlayerSetupScreen> createState() => _PlayerSetupScreenState();
}

class _PlayerSetupScreenState extends State<PlayerSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final List<TextEditingController> _controllers = [TextEditingController()];
  int _startingCards = 1;
  int _holes = defaultHoleCount;
  int _challenges = defaultChallengesPerPlayer;

  @override
  void dispose() {
    for (var c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _addPlayerField() {
    if (_controllers.length < 6) {
      setState(() {
        _controllers.add(TextEditingController());
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Maximum of 6 players allowed.")),
      );
    }
  }

  void _removePlayerField(int index) {
    setState(() {
      _controllers.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cardGameState = context.watch<CardGameState>();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Card Game Setup"),
        actions: [
          IconButton(
            icon: const Icon(Icons.style),
            tooltip: "Manage Cards",
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChangeNotifierProvider.value(
                  value: cardGameState,
                  child: const ManageCardsScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: _controllers.length,
                  itemBuilder: (context, index) {
                    return Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _controllers[index],
                            decoration: InputDecoration(
                              labelText: "Player ${index + 1}",
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return "Enter a name";
                              }
                              return null;
                            },
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.remove_circle,
                              color: Colors.red),
                          onPressed: () {
                            if (_controllers.length > 1) {
                              _removePlayerField(index);
                            }
                          },
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Text("Starting Cards: ",
                      style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 16),
                  DropdownButton<int>(
                    value: _startingCards,
                    items: List.generate(5, (index) => index + 1)
                        .map((num) => DropdownMenuItem<int>(
                              value: num,
                              child: Text(num.toString()),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _startingCards = value;
                        });
                      }
                    },
                  ),
                ],
              ),
              HoleCountPicker(
                value: _holes,
                onChanged: (v) => setState(() => _holes = v),
              ),
              ChallengeCountPicker(
                value: _challenges,
                onChanged: (v) => setState(() => _challenges = v),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _controllers.length >= 6 ? null : _addPlayerField,
                child: const Text("Add Another Player"),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    cardGameState.players.clear();

                    for (var c in _controllers) {
                      cardGameState.addPlayer(c.text.trim());
                    }

                    for (var p in cardGameState.players) {
                      p.hand.clear();
                      for (int i = 0; i < _startingCards; i++) {
                        final card = cardGameState.drawRandomCard();
                        if (card != null) {
                          p.hand.add(card);
                        }
                      }
                    }
                    if (cardGameState.players.isNotEmpty) {
                      cardGameState.setLeader(cardGameState.players.first);
                    }
                    cardGameState.configureGame(_holes,
                        challengesPerPlayer: _challenges);

                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: cardGameState,
                          child: const CardGameBoard(),
                        ),
                      ),
                    );
                  }
                },
                child: const Text("Start Game"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
