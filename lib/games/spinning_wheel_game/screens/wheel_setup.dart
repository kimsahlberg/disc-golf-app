import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import 'wheel_game.dart';

class WheelSetupPage extends StatefulWidget {
  const WheelSetupPage({super.key});

  @override
  State<WheelSetupPage> createState() => _WheelSetupPageState();
}

class _WheelSetupPageState extends State<WheelSetupPage> {
  final _formKey = GlobalKey<FormState>();
  int _numberOfSlots = 3;
  final List<TextEditingController> _controllers = [];

  WheelMode _mode = WheelMode.classic;
  final List<TextEditingController> _userControllers = [
    TextEditingController()
  ];

  @override
  void initState() {
    super.initState();
    _updateControllers();
  }

  void _updateControllers() {
    if (_controllers.length < _numberOfSlots) {
      int toAdd = _numberOfSlots - _controllers.length;
      for (int i = 0; i < toAdd; i++) {
        _controllers.add(TextEditingController());
      }
    } else if (_controllers.length > _numberOfSlots) {
      _controllers.removeRange(_numberOfSlots, _controllers.length);
    }
  }

  void _addUserField() {
    if (_userControllers.length < 6) {
      setState(() {
        _userControllers.add(TextEditingController());
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Maximum of 6 users allowed.")),
      );
    }
  }

  void _removeUserField(int index) {
    setState(() {
      _userControllers.removeAt(index);
    });
  }

  @override
  void dispose() {
    for (var c in _controllers) {
      c.dispose();
    }
    for (var c in _userControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Setup Your Wheel")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Row(
                children: [
                  const Text("Number of slots: "),
                  const SizedBox(width: 16),
                  DropdownButton<int>(
                    value: _numberOfSlots,
                    items: List.generate(10, (index) => index + 1)
                        .map((num) => DropdownMenuItem(
                              value: num,
                              child: Text(num.toString()),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _numberOfSlots = value;
                          _updateControllers();
                        });
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SegmentedButton<WheelMode>(
                segments: const [
                  ButtonSegment(
                    value: WheelMode.classic,
                    label: Text("Classic"),
                  ),
                  ButtonSegment(
                    value: WheelMode.sharedElimination,
                    label: Text("Shared Elimination"),
                  ),
                  ButtonSegment(
                    value: WheelMode.perUserPools,
                    label: Text("Per-User Pools"),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (selected) {
                  setState(() {
                    _mode = selected.first;
                  });
                },
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView.builder(
                  itemCount: _numberOfSlots,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: TextFormField(
                        controller: _controllers[index],
                        decoration: InputDecoration(
                          labelText: "Slot ${index + 1}",
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Please enter a value for slot ${index + 1}";
                          }
                          return null;
                        },
                      ),
                    );
                  },
                ),
              ),
              if (_mode == WheelMode.perUserPools) ...[
                const SizedBox(height: 20),
                const Text("Users", style: TextStyle(fontSize: 16)),
                Expanded(
                  child: ListView.builder(
                    itemCount: _userControllers.length,
                    itemBuilder: (context, index) {
                      return Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _userControllers[index],
                              decoration: InputDecoration(
                                labelText: "User ${index + 1}",
                              ),
                              validator: (value) {
                                if (_mode == WheelMode.perUserPools &&
                                    (value == null || value.isEmpty)) {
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
                              if (_userControllers.length > 1) {
                                _removeUserField(index);
                              }
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ),
                ElevatedButton(
                  onPressed:
                      _userControllers.length >= 6 ? null : _addUserField,
                  child: const Text("Add Another User"),
                ),
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    final slots = _controllers.map((c) => c.text).toList();
                    final users = _mode == WheelMode.perUserPools
                        ? _userControllers.map((c) => c.text.trim()).toList()
                        : <String>[];
                    Provider.of<MyAppState>(context, listen: false)
                        .updateItems(slots, mode: _mode, users: users);

                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const MyHomePage(),
                      ),
                    );
                  }
                },
                child: const Text("Continue"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
