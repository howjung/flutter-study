import 'package:flutter_test/flutter_test.dart';

import 'package:week14_app/game.dart';
import 'package:week14_app/main.dart';

void main() {
  testWidgets('탭하면 시작하고, 떨어지면 게임 오버 후 다시 시작할 수 있다', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('탭하거나 스페이스바를 눌러 시작'), findsOneWidget);

    await tester.tap(find.byType(GamePage));
    // Ticker가 계속 돌기 때문에 pumpAndSettle 대신 프레임을 직접 진행한다.
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.textContaining('게임 오버'), findsOneWidget);

    await tester.tap(find.byType(GamePage));
    await tester.pump();
    expect(find.text('탭하거나 스페이스바를 눌러 시작'), findsOneWidget);
  });

  test('파이프를 지나가면 점수가 오른다', () {
    final game = FlappyGame()..tap();
    game.pipes.add(Pipe(birdX - pipeWidth + 1, game.birdY - pipeGap / 2));
    game.update(0.02);
    expect(game.score, 1);
    expect(game.status, GameStatus.playing);
  });

  test('파이프에 부딪히면 게임 오버', () {
    final game = FlappyGame()..tap();
    game.pipes.add(Pipe(birdX, game.birdY + 50));
    game.update(0.01);
    expect(game.status, GameStatus.over);
  });
}
