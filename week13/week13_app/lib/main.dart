import 'package:flutter/material.dart';
import 'package:week13_app/gomoku.dart';

void main() {
  runApp(const GomokuApp());
}

class GomokuApp extends StatelessWidget {
  const GomokuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '오목',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.brown),
      ),
      home: const GomokuPage(),
    );
  }
}

class GomokuPage extends StatefulWidget {
  const GomokuPage({super.key});

  @override
  State<GomokuPage> createState() => _GomokuPageState();
}

class _GomokuPageState extends State<GomokuPage> {
  var _game = Gomoku();

  String get _status {
    final winner = _game.winner;
    if (winner != null) {
      return '${_name(winner)} 승리!';
    }
    return _game.isDraw ? '무승부' : '${_name(_game.turn)} 차례';
  }

  static String _name(Stone stone) => stone == Stone.black ? '흑' : '백';

  void _restart() => setState(() => _game = Gomoku());

  void _place(int row, int column) {
    setState(() => _game.place(row, column));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('오목'),
        actions: [
          IconButton(
            onPressed: _restart,
            tooltip: '다시 시작',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              _status,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          // The board is square, so it takes the largest square that fits.
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Center(
                child: _Board(game: _game, onPlace: _place),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.game, required this.onPlace});

  final Gomoku game;
  final void Function(int row, int column) onPlace;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cell = constraints.maxWidth / boardSize;
          return GestureDetector(
            onTapUp: (details) => onPlace(
              (details.localPosition.dy ~/ cell).clamp(0, boardSize - 1),
              (details.localPosition.dx ~/ cell).clamp(0, boardSize - 1),
            ),
            child: CustomPaint(painter: _BoardPainter(game)),
          );
        },
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  const _BoardPainter(this.game);

  final Gomoku game;

  // Dots on the 3rd, 8th and 12th lines, like a real board.
  static const _starPoints = [3, 7, 11];

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / boardSize;
    Offset point(int row, int column) =>
        Offset((column + 0.5) * cell, (row + 0.5) * cell);

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFDEB887),
    );

    final line = Paint()..color = Colors.black87;
    for (var i = 0; i < boardSize; i++) {
      canvas.drawLine(point(i, 0), point(i, boardSize - 1), line);
      canvas.drawLine(point(0, i), point(boardSize - 1, i), line);
    }
    for (final row in _starPoints) {
      for (final column in _starPoints) {
        canvas.drawCircle(point(row, column), cell * 0.1, line);
      }
    }

    for (var row = 0; row < boardSize; row++) {
      for (var column = 0; column < boardSize; column++) {
        final stone = game.stoneAt(row, column);
        if (stone == null) {
          continue;
        }
        final center = point(row, column);
        canvas.drawCircle(
          center,
          cell * 0.42,
          Paint()..color = stone == Stone.black ? Colors.black : Colors.white,
        );
        canvas.drawCircle(
          center,
          cell * 0.42,
          Paint()
            ..color = Colors.black54
            ..style = PaintingStyle.stroke,
        );
      }
    }
  }

  // The game object is mutated in place, so it cannot be compared.
  @override
  bool shouldRepaint(_BoardPainter oldDelegate) => true;
}
