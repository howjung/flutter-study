import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// 주의: 프로젝트 이름이 promise_time이 아니면 아래 import의 이름을 바꿔야 한다.
import 'package:promise_time/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 화면 흐름 테스트 (PRD v22 1·2단계). 시각 선택기, 지금 시각, 기기 저장소는 가짜로 바꿔 끼운다.

const String guide = '약속한 취침 시각을 지키고 있는지 확인해요';
const String bedFirst = '약속한 취침 시각을 먼저 골라 주세요';
const String timeUp = '약속한 시간이 지났어요.\n정말 더 필요한가요?';

/// 다음에 시각 선택기가 돌려줄 값. null이면 "취소"한 것과 같다.
TimeOfDay? nextPick;

/// 앱이 읽는 지금 시각
late DateTime now;

Future<TimeOfDay?> fakePicker(
  BuildContext context,
  TimeOfDay? current,
  String title,
) async =>
    nextPick;

DateTime at(int hour, int minute) => DateTime(2026, 12, 7, hour, minute);

/// 앱을 띄운다. [fresh]가 true면 저장소를 비우고, false면 앞에서 저장한 값으로 다시 연다.
Future<void> startApp(
  WidgetTester tester, {
  required DateTime time,
  bool fresh = true,
}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  if (fresh) SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  now = time;
  nextPick = null;
  // 매번 새 key를 줘서 "앱을 다시 실행"한 것처럼 상태를 처음부터 만든다.
  await tester.pumpWidget(
    PromiseTimeApp(
      key: UniqueKey(),
      prefs: prefs,
      timePicker: fakePicker,
      clock: () => now,
    ),
  );
  await tester.pumpAndSettle();
}

/// 오늘 화면에서 지금 시각 그대로 기록한다.
Future<void> recordNow(WidgetTester tester) async {
  await tap(tester, '이제 잘게요');
  await tap(tester, '기록하기');
}

Future<void> tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> setBedtime(WidgetTester tester, int hour, int minute) async {
  nextPick = TimeOfDay(hour: hour, minute: minute);
  await tap(tester, '선택 안 함');
}

/// 지금 시각을 옮기고 1초 흘려 화면을 다시 그린다.
Future<void> moveTo(WidgetTester tester, DateTime time) async {
  now = time;
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

/// 취침 01:23, 00:43에 30분을 시작하고 01:13으로 옮겨 시간 종료 화면까지 간다.
Future<void> reachTimeUp(WidgetTester tester) async {
  await startApp(tester, time: at(0, 43));
  await setBedtime(tester, 1, 23);
  await tap(tester, '30분');
  await moveTo(tester, at(1, 13));
}

void main() {
  testWidgets('AC1 첫 실행: 안내, 취침 시각 미선택, 선택지, 이제 잘게요, 0건', (tester) async {
    await startApp(tester, time: at(0, 43));

    expect(find.text(guide), findsOneWidget);
    expect(find.text('선택 안 함'), findsOneWidget);
    for (final m in ['15분', '30분', '45분', '60분']) {
      expect(find.text(m), findsOneWidget);
    }
    expect(find.text('이제 잘게요'), findsOneWidget);
    expect(find.text('출근'), findsNothing);
    for (final t in ['오늘', '내역', '통계']) {
      expect(find.text(t), findsWidgets);
    }

    await tap(tester, '내역');
    expect(find.text('기록 목록 · 0건'), findsOneWidget);
    expect(find.text('아직 기록이 없어요'), findsOneWidget);
  });

  testWidgets('AC5 취침 시각 없이 15분이나 이제 잘게요: 안내만, 타이머·기록 없음',
      (tester) async {
    await startApp(tester, time: at(0, 43));

    await tap(tester, '15분');
    expect(find.text(bedFirst), findsOneWidget);
    expect(find.text('폰 보는 중'), findsNothing);

    await tap(tester, '이제 잘게요');
    expect(find.text(bedFirst), findsOneWidget);
    expect(find.text('오늘 기록'), findsNothing);
    await tap(tester, '내역');
    expect(find.text('기록 목록 · 0건'), findsOneWidget);
  });

  testWidgets('AC8 취침 01:23, 지금 00:43: 남은 시간과 선택지별 영향', (tester) async {
    await startApp(tester, time: at(0, 43));
    await setBedtime(tester, 1, 23);

    expect(find.text('01:23'), findsOneWidget);
    expect(find.text('지금 00:43 · 취침까지 40분'), findsOneWidget);
    expect(find.text('끝나면 취침까지 25분'), findsOneWidget);
    expect(find.text('끝나면 취침까지 10분'), findsOneWidget);
    expect(find.text('취침 5분 초과'), findsOneWidget);
    expect(find.text('취침 20분 초과'), findsOneWidget);
  });

  testWidgets('AC9 30분 선택 후 01:13: 시간 종료 화면, 취침까지 10분', (tester) async {
    await startApp(tester, time: at(0, 43));
    await setBedtime(tester, 1, 23);
    await tap(tester, '30분');

    expect(find.text('폰 보는 중'), findsOneWidget);
    expect(find.text('30분 선택 · 01:13에 끝나요'), findsOneWidget);
    expect(find.text('30:00'), findsOneWidget);
    expect(find.text('끝나면 취침까지 10분'), findsOneWidget);

    await moveTo(tester, at(0, 53));
    expect(find.text('20:00'), findsOneWidget);
    expect(find.text('끝나면 취침까지 10분'), findsOneWidget); // 끝나는 시각 기준이라 그대로

    await moveTo(tester, at(1, 13));
    expect(find.text(timeUp), findsOneWidget);
    expect(find.text('취침까지 10분'), findsOneWidget);
    expect(find.text('종료 후 0분 지남'), findsOneWidget);
  });

  testWidgets('그만 보기는 오늘 화면으로 돌아간다', (tester) async {
    await startApp(tester, time: at(0, 43));
    await setBedtime(tester, 1, 23);
    await tap(tester, '15분');
    await tap(tester, '그만 보기');

    expect(find.text(guide), findsOneWidget);
    expect(find.text('폰 보는 중'), findsNothing);
  });

  testWidgets('AC10 01:38에 이제 잘게요: 01:38과 15분 늦었어요, 취소면 기록 없음',
      (tester) async {
    await reachTimeUp(tester);
    await moveTo(tester, at(1, 38));

    await tap(tester, '이제 잘게요');
    expect(find.text('오늘 기록'), findsOneWidget);
    expect(find.text('01:38'), findsOneWidget);
    expect(find.text('15분 늦었어요'), findsOneWidget);

    await tap(tester, '취소');
    expect(find.text(timeUp), findsOneWidget); // 타이머도 그대로

    await tap(tester, '이제 잘게요');
    await tap(tester, '기록하기');
    expect(find.text(guide), findsOneWidget); // 타이머가 끝나 오늘 화면
    expect(find.text('15분 늦었어요'), findsOneWidget); // 마지막 기록 결과

    await tap(tester, '내역');
    expect(find.text('기록 목록 · 1건'), findsOneWidget);
    expect(find.text('12/7 · 목표 01:23 · 실제 01:38'), findsOneWidget);
    expect(find.text('15분 늦었어요'), findsOneWidget);
  });

  testWidgets('AC14 확인 화면에서 01:30으로 고쳐 기록: 7분 늦었어요, 타이머 종료',
      (tester) async {
    await startApp(tester, time: at(0, 43));
    await setBedtime(tester, 1, 23);
    await tap(tester, '15분');
    await moveTo(tester, at(1, 38));

    await tap(tester, '이제 잘게요');
    nextPick = const TimeOfDay(hour: 1, minute: 30);
    await tap(tester, '01:38');
    expect(find.text('01:30'), findsOneWidget);
    expect(find.text('7분 늦었어요'), findsOneWidget);

    await tap(tester, '기록하기');
    expect(find.text('폰 보는 중'), findsNothing);
    expect(find.text(timeUp), findsNothing);
    await tap(tester, '내역');
    expect(find.text('기록 목록 · 1건'), findsOneWidget);
    expect(find.text('12/7 · 목표 01:23 · 실제 01:30'), findsOneWidget);
    expect(find.text('7분 늦었어요'), findsOneWidget);
  });

  testWidgets('AC11 필요해요: 이유 없이는 시작하지 않고, 그냥 고른 뒤 15분 시작',
      (tester) async {
    await reachTimeUp(tester);

    await tap(tester, '필요해요');
    expect(find.text('더 필요한 이유'), findsOneWidget);

    await tap(tester, '15분');
    expect(find.text('이유를 먼저 골라 주세요'), findsOneWidget);
    expect(find.text('폰 보는 중'), findsNothing);

    await tap(tester, '그냥');
    await tap(tester, '15분');
    expect(find.text('폰 보는 중'), findsOneWidget);
    expect(find.text('15분 선택 · 01:28에 끝나요'), findsOneWidget);
  });

  testWidgets('이유 화면의 뒤로는 저장 없이 시간 종료 화면으로', (tester) async {
    await reachTimeUp(tester);
    await tap(tester, '필요해요');
    await tap(tester, '연락');
    await tap(tester, '뒤로');

    expect(find.text(timeUp), findsOneWidget);
    expect(find.text('더 필요한 이유'), findsNothing);
  });

  testWidgets('AC2·AC7 같은 값을 두 번 기록하면 2건, 같은 줄 2개', (tester) async {
    await startApp(tester, time: at(2, 40));
    await setBedtime(tester, 1, 23);
    await recordNow(tester);
    await recordNow(tester);

    await tap(tester, '내역');
    expect(find.text('기록 목록 · 2건'), findsOneWidget);
    expect(find.text('12/7 · 목표 01:23 · 실제 02:40'), findsNWidgets(2));
    expect(find.text('77분 늦었어요'), findsNWidgets(2));
  });

  testWidgets('내역 요약: 지킴·늦음 건수', (tester) async {
    await startApp(tester, time: at(2, 40));
    await setBedtime(tester, 1, 23);
    await recordNow(tester); // 77분 늦음
    await moveTo(tester, at(23, 40));
    await recordNow(tester); // 103분 일찍 = 지킴

    await tap(tester, '내역');
    expect(find.text('1건'), findsNWidgets(2)); // 지킴 1건, 늦음 1건
    expect(find.text('지킴'), findsOneWidget);
    expect(find.text('늦음'), findsOneWidget);
    expect(find.text('103분 일찍 했어요'), findsOneWidget);
  });

  testWidgets('AC12 타이머 시작 후 앱 종료, 끝나는 시각 뒤 실행: 시간 종료 화면',
      (tester) async {
    await startApp(tester, time: at(0, 43));
    await setBedtime(tester, 1, 23);
    await tap(tester, '30분');

    await startApp(tester, time: at(1, 20), fresh: false);
    expect(find.text(timeUp), findsOneWidget);
    expect(find.text('종료 후 7분 지남'), findsOneWidget);
  });

  testWidgets('타이머 중에 다시 실행하면 남은 시간 그대로', (tester) async {
    await startApp(tester, time: at(0, 43));
    await setBedtime(tester, 1, 23);
    await tap(tester, '30분');

    await startApp(tester, time: at(0, 53), fresh: false);
    expect(find.text('폰 보는 중'), findsOneWidget);
    expect(find.text('20:00'), findsOneWidget);
  });

  testWidgets('AC13 기록 1건과 취침 시각 저장 후 다시 실행: 둘 다 그대로', (tester) async {
    await startApp(tester, time: at(2, 40));
    await setBedtime(tester, 1, 23);
    await recordNow(tester);

    await startApp(tester, time: at(2, 41), fresh: false);
    expect(find.text('01:23'), findsOneWidget);
    expect(find.text('77분 늦었어요'), findsOneWidget); // 마지막 기록 결과
    await tap(tester, '내역');
    expect(find.text('기록 목록 · 1건'), findsOneWidget);
  });

  testWidgets('AC21 같은 내용 2건: 취소 뒤 2건, 지운 뒤 1건, 다시 실행해도 1건',
      (tester) async {
    await startApp(tester, time: at(2, 40));
    await setBedtime(tester, 1, 23);
    await recordNow(tester);
    await recordNow(tester);
    await tap(tester, '내역');

    await tester.tap(find.text('삭제').first);
    await tester.pumpAndSettle();
    expect(find.text('이 기록을 지울까요?'), findsOneWidget);
    await tap(tester, '취소');
    expect(find.text('기록 목록 · 2건'), findsOneWidget);

    await tester.tap(find.text('삭제').first);
    await tester.pumpAndSettle();
    await tap(tester, '지우기');
    expect(find.text('기록 목록 · 1건'), findsOneWidget);
    expect(find.text('77분 늦었어요'), findsOneWidget);

    await startApp(tester, time: at(2, 41), fresh: false);
    await tap(tester, '내역');
    expect(find.text('기록 목록 · 1건'), findsOneWidget);
  });

  testWidgets('지운 뒤 기록이 없으면 "아직 기록이 없어요"', (tester) async {
    await startApp(tester, time: at(2, 40));
    await setBedtime(tester, 1, 23);
    await recordNow(tester);
    await tap(tester, '내역');
    await tap(tester, '삭제');
    await tap(tester, '지우기');

    expect(find.text('기록 목록 · 0건'), findsOneWidget);
    expect(find.text('아직 기록이 없어요'), findsOneWidget);
  });
}
