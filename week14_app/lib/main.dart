import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'game.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'Flappy Bird', home: GamePage());
  }
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with SingleTickerProviderStateMixin {
  final _game = FlappyGame();
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      // 앱이 멈췄다 돌아와도 새가 파이프를 뚫고 지나가지 않도록 dt를 제한한다.
      final dt = min((elapsed - _last).inMicroseconds / 1e6, 1 / 30);
      _last = elapsed;
      setState(() => _game.update(dt));
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tap() => setState(_game.tap);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final isFlapKey =
        event.logicalKey == LogicalKeyboardKey.space ||
        event.logicalKey == LogicalKeyboardKey.arrowUp;
    if (!isFlapKey) return KeyEventResult.ignored;
    if (event is KeyDownEvent) _tap();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final message = switch (_game.status) {
      GameStatus.ready => '탭하거나 스페이스바를 눌러 시작',
      GameStatus.playing => '',
      GameStatus.over => '게임 오버\n최고 점수: ${_game.best}\n\n탭해서 다시 하기',
    };

    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        autofocus: true,
        onKeyEvent: _onKey,
        child: Semantics(
          button: true,
          label: '새 날기',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _tap(),
            child: SafeArea(
              child: Center(
                child: FittedBox(
                  child: SizedBox(
                    width: worldWidth,
                    height: worldHeight,
                    child: ClipRect(
                      child: CustomPaint(
                        painter: GamePainter(_game),
                        child: Column(
                          children: [
                            const SizedBox(height: 40),
                            Text('${_game.score}', style: _textStyle(56)),
                            const SizedBox(height: 80),
                            Text(
                              message,
                              textAlign: TextAlign.center,
                              style: _textStyle(22),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  TextStyle _textStyle(double size) => TextStyle(
    fontSize: size,
    fontWeight: FontWeight.bold,
    color: Colors.white,
    shadows: const [Shadow(blurRadius: 4, offset: Offset(2, 2))],
  );
}

class GamePainter extends CustomPainter {
  GamePainter(this.game);

  final FlappyGame game;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.lightBlue);

    final pipePaint = Paint()..color = Colors.green.shade700;
    for (final pipe in game.pipes) {
      canvas.drawRect(
        Rect.fromLTWH(pipe.x, 0, pipeWidth, pipe.gapTop),
        pipePaint,
      );
      final bottom = pipe.gapTop + pipeGap;
      canvas.drawRect(
        Rect.fromLTWH(pipe.x, bottom, pipeWidth, size.height - bottom),
        pipePaint,
      );
    }

    final bird = Offset(birdX, game.birdY);
    canvas.drawCircle(bird, birdRadius, Paint()..color = Colors.amber);
    canvas.drawCircle(
      bird + const Offset(5, -5),
      3,
      Paint()..color = Colors.black,
    );
  }

  // 게임 객체를 그대로 수정해서 쓰므로 매 프레임 다시 그린다.
  @override
  bool shouldRepaint(GamePainter oldDelegate) => true;
}
