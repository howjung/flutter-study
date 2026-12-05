import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week13_app/gomoku.dart';
import 'package:week13_app/main.dart';

void main() {
  group('Gomoku', () {
    test('alternates turns and rejects a taken point', () {
      final game = Gomoku();
      expect(game.place(7, 7), isTrue);
      expect(game.turn, Stone.white);
      expect(game.place(7, 7), isFalse);
      expect(game.turn, Stone.white);
    });

    test('five in a row wins and ends the game', () {
      final game = Gomoku();
      for (var i = 0; i < 4; i++) {
        game.place(0, i); // black
        game.place(1, i); // white
      }
      expect(game.winner, isNull);
      game.place(0, 4);
      expect(game.winner, Stone.black);
      expect(game.place(5, 5), isFalse);
    });

    test('wins on a diagonal ending at the board edge', () {
      final game = Gomoku();
      for (var i = 0; i < 4; i++) {
        game.place(10 + i, 10 + i); // black
        game.place(0, i); // white
      }
      game.place(14, 14);
      expect(game.winner, Stone.black);
    });

    test('four in a row does not win', () {
      final game = Gomoku();
      for (var i = 0; i < 4; i++) {
        game.place(0, i);
        game.place(1, i);
      }
      expect(game.winner, isNull);
    });
  });

  testWidgets('tapping the board places a stone', (tester) async {
    await tester.pumpWidget(const GomokuApp());
    expect(find.text('흑 차례'), findsOneWidget);

    final board = find.descendant(
      of: find.byType(AspectRatio),
      matching: find.byType(CustomPaint),
    );
    await tester.tap(board);
    await tester.pump();
    expect(find.text('백 차례'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pump();
    expect(find.text('흑 차례'), findsOneWidget);
  });
}
