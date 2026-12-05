import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:week12_app/main.dart';

void main() {
  testWidgets('흑이 먼저 두고 다음은 백 차례가 된다', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('흑 차례'), findsOneWidget);

    final topLeft = tester.getTopLeft(find.byKey(const Key('board')));
    final cell =
        tester.getSize(find.byKey(const Key('board'))).width / boardSize;
    await tester.tapAt(topLeft + Offset(cell * 7.5, cell * 7.5));
    await tester.pump();

    expect(find.text('백 차례'), findsOneWidget);
  });

  testWidgets('흑이 가로로 5개를 놓으면 승리한다', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    final finder = find.byKey(const Key('board'));
    final topLeft = tester.getTopLeft(finder);
    final cell = tester.getSize(finder).width / boardSize;

    Future<void> tap(int r, int c) async {
      await tester.tapAt(topLeft + Offset(cell * (c + 0.5), cell * (r + 0.5)));
      await tester.pump();
    }

    for (var i = 0; i < 4; i++) {
      await tap(0, i); // 흑
      await tap(1, i); // 백
    }
    await tap(0, 4); // 흑 5번째

    expect(find.text('흑 승리!'), findsOneWidget);
  });
}
