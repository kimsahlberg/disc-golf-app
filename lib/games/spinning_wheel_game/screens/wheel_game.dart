import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_fortune_wheel/flutter_fortune_wheel.dart';
import '../state/app_state.dart';

class OutlinedText extends StatelessWidget {
  final String text;
  final TextStyle textStyle;
  final double strokeWidth;
  final Color strokeColor;

  const OutlinedText({
    Key? key,
    required this.text,
    required this.textStyle,
    this.strokeWidth = 2,
    this.strokeColor = Colors.black,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Text(
          text,
          style: textStyle.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..color = strokeColor,
            color: null,
          ),
        ),
        Text(
          text,
          style: textStyle,
        ),
      ],
    );
  }
}

class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    var appState = context.watch<MyAppState>();

    final sliceColors = <Color>[
      Colors.redAccent,
      Colors.blueAccent,
      Colors.greenAccent,
      Colors.orangeAccent,
      Colors.purpleAccent,
      Colors.pinkAccent,
      Colors.yellowAccent,
    ];

    final wheelItems = appState.displayedItems;
    final fortuneItems = List<FortuneItem>.generate(
      wheelItems.length,
      (index) {
        final color = sliceColors[index % sliceColors.length];
        return FortuneItem(
          child: OutlinedText(
            text: wheelItems[index],
            textStyle: const TextStyle(
              fontSize: 24,
              fontFamily: 'YangBagus',
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            strokeWidth: 3,
            strokeColor: Colors.black,
          ),
          style: FortuneItemStyle(
            color: color,
            borderColor: Colors.white,
            borderWidth: 4,
          ),
        );
      },
    );

    Color finalResultColor = Colors.deepPurple;
    if (appState.lockedResult != null) {
      finalResultColor =
          sliceColors[appState.lockedResult! % sliceColors.length];
    }

    return Scaffold(
      backgroundColor: Colors.lightBlue.shade50,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: OutlinedText(
          text: "Spin the Wheel!",
          textStyle: const TextStyle(
            fontFamily: 'YangBagus',
            color: Colors.cyan,
            fontSize: 24,
          ),
          strokeWidth: 2,
          strokeColor: Colors.black,
        ),
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 40,
            child: Center(
              child: appState.hasSpun && appState.lockedResultLabel != null
                  ? OutlinedText(
                      text: appState.lockedResultLabel!,
                      textStyle: TextStyle(
                        fontSize: 24,
                        fontFamily: 'YangBagus',
                        fontWeight: FontWeight.bold,
                        color: finalResultColor,
                      ),
                      strokeWidth: 2,
                      strokeColor: Colors.black,
                    )
                  : Container(),
            ),
          ),
          Builder(builder: (context) {
            final turnLabel = appState.isOnline
                ? appState.currentTurnName
                : (appState.mode == WheelMode.perUserPools
                    ? appState.currentUser
                    : null);
            if (turnLabel == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: OutlinedText(
                text: appState.isOnline && appState.isMyTurn
                    ? "Your turn"
                    : "$turnLabel's turn",
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontFamily: 'YangBagus',
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
                strokeWidth: 1.5,
                strokeColor: Colors.black,
              ),
            );
          }),
          const SizedBox(height: 20),
          SizedBox(
            height: 300,
            child: FortuneWheel(
              animateFirst: false,
              selected: appState.selectedStream,
              items: fortuneItems,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: (appState.isSpinning ||
                    (appState.isOnline && !appState.isMyTurn))
                ? null
                : appState.spinWheel,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurpleAccent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
            ),
            child: OutlinedText(
              text: "Spin!",
              textStyle: const TextStyle(
                fontSize: 20,
                fontFamily: 'YangBagus',
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              strokeWidth: 2,
              strokeColor: Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}
