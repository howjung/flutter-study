import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: '오목',
      debugShowCheckedModeBanner: false,
      home: GomokuPage(),
    );
  }
}

const int boardSize = 15;

enum Stone { none, black, white }

class GomokuPage extends StatefulWidget {
  const GomokuPage({super.key});

  @override
  State<GomokuPage> createState() => _GomokuPageState();
}

class _GomokuPageState extends State<GomokuPage> {
  late List<List<Stone>> board;
  Stone turn = Stone.black;
  Stone? winner;
  ({int r, int c})? lastMove;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    setState(() {
      board = List.generate(
        boardSize,
        (_) => List.filled(boardSize, Stone.none),
      );
      turn = Stone.black;
      winner = null;
      lastMove = null;
    });
  }

  void _place(int r, int c) {
    if (winner != null || board[r][c] != Stone.none) return;
    setState(() {
      board[r][c] = turn;
      lastMove = (r: r, c: c);
      if (_isWin(r, c)) {
        winner = turn;
      } else {
        turn = turn == Stone.black ? Stone.white : Stone.black;
      }
    });
  }

  bool _isWin(int r, int c) {
    final color = board[r][c];
    for (final (dr, dc) in [(0, 1), (1, 0), (1, 1), (1, -1)]) {
      var count = 1;
      for (final sign in [1, -1]) {
        var nr = r + dr * sign;
        var nc = c + dc * sign;
        while (nr >= 0 &&
            nr < boardSize &&
            nc >= 0 &&
            nc < boardSize &&
            board[nr][nc] == color) {
          count++;
          nr += dr * sign;
          nc += dc * sign;
        }
      }
      if (count >= 5) return true;
    }
    return false;
  }

  String get _status {
    String name(Stone s) => s == Stone.black ? '흑' : '백';
    if (winner != null) return '${name(winner!)} 승리!';
    return '${name(turn)} 차례';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('오목')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _status,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final cell = constraints.maxWidth / boardSize;
                        return GestureDetector(
                          onTapUp: (d) {
                            final c = (d.localPosition.dx / cell).floor();
                            final r = (d.localPosition.dy / cell).floor();
                            if (r >= 0 &&
                                r < boardSize &&
                                c >= 0 &&
                                c < boardSize) {
                              _place(r, c);
                            }
                          },
                          child: CustomPaint(
                            key: const Key('board'),
                            painter: BoardPainter(board, lastMove),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _reset,
              icon: const Icon(Icons.refresh),
              label: const Text('다시 시작'),
            ),
          ],
        ),
      ),
    );
  }
}

class BoardPainter extends CustomPainter {
  BoardPainter(this.board, this.lastMove);

  final List<List<Stone>> board;
  final ({int r, int c})? lastMove;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / boardSize;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFDEB35A),
    );

    final line = Paint()
      ..color = Colors.black87
      ..strokeWidth = 1;
    for (var i = 0; i < boardSize; i++) {
      final p = cell * (i + 0.5);
      canvas.drawLine(
        Offset(cell * 0.5, p),
        Offset(size.width - cell * 0.5, p),
        line,
      );
      canvas.drawLine(
        Offset(p, cell * 0.5),
        Offset(p, size.height - cell * 0.5),
        line,
      );
    }

    // 화점
    for (final i in [3, 7, 11]) {
      for (final j in [3, 7, 11]) {
        canvas.drawCircle(
          Offset(cell * (j + 0.5), cell * (i + 0.5)),
          cell * 0.1,
          Paint()..color = Colors.black87,
        );
      }
    }

    for (var r = 0; r < boardSize; r++) {
      for (var c = 0; c < boardSize; c++) {
        final s = board[r][c];
        if (s == Stone.none) continue;
        final center = Offset(cell * (c + 0.5), cell * (r + 0.5));
        canvas.drawCircle(
          center,
          cell * 0.42,
          Paint()..color = s == Stone.black ? Colors.black : Colors.white,
        );
        canvas.drawCircle(
          center,
          cell * 0.42,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = Colors.black54,
        );
      }
    }

    if (lastMove != null) {
      final s = board[lastMove!.r][lastMove!.c];
      canvas.drawCircle(
        Offset(cell * (lastMove!.c + 0.5), cell * (lastMove!.r + 0.5)),
        cell * 0.12,
        Paint()..color = s == Stone.black ? Colors.white : Colors.red,
      );
    }
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) => true;
}
