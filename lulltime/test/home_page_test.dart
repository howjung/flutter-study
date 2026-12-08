import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// 주의: 프로젝트 이름이 promise_time이 아니면 아래 import의 이름을 바꿔야 한다.
import 'package:promise_time/main.dart';
import 'package:promise_time/time_wheel_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 화면 흐름 테스트 (PRD v22 1·2단계). 시각 선택기, 지금 시각, 기기 저장소는 가짜로 바꿔 끼운다.

const String guide = '오늘 밤, 몇 시에 잘까요?';
const String bedFirst = '잘 시각을 먼저 정해 주세요';
const String timeUp = '30분이 끝났어요.\n이제 자는 게 좋아요';

/// 다음에 시각 선택기가 돌려줄 값. null이면 "취소"한 것과 같다.
TimeOfDay? nextPick;

/// 앱이 읽는 지금 시각
late DateTime now;

Future<TimeOfDay?> fakePicker(
  BuildContext context,
  TimeOfDay? current,
  String title, {
  TimeKind kind = TimeKind.plain,
}) async => nextPick;

DateTime at(int hour, int minute) => DateTime(2026, 12, 7, hour, minute);

/// 12월 [d]일의 시각. 기록 뒤에는 같은 밤에 다시 기록할 수 없으므로(v28) 다음 기록은 다른 밤으로 옮긴다.
DateTime day(int d, int hour, int minute) =>
    DateTime(2026, 12, d, hour, minute);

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

  // 사용법 안내는 따로 시험하므로 본 적 있는 것으로 시작한다
  if (fresh) {
    SharedPreferences.setMockInitialValues({'promise_time_onboarded': true});
  }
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
  await tap(tester, '이대로 기록할게요');
}

Future<void> tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> setBedtime(WidgetTester tester, int hour, int minute) async {
  nextPick = TimeOfDay(hour: hour, minute: minute);
  await tap(tester, '잘 시각 정하기');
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
    expect(find.text('잘 시각 정하기'), findsOneWidget);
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

  testWidgets('AC5 취침 시각 없이 15분이나 이제 잘게요: 안내만, 타이머·기록 없음', (tester) async {
    await startApp(tester, time: at(0, 43));

    await tap(tester, '15분');
    expect(find.text(bedFirst), findsOneWidget);
    expect(find.text('폰 보는 중'), findsNothing);

    await tap(tester, '이제 잘게요');
    expect(find.text(bedFirst), findsOneWidget);
    expect(find.text('오늘 밤 기록'), findsNothing);
    await tap(tester, '내역');
    expect(find.text('기록 목록 · 0건'), findsOneWidget);
  });

  testWidgets('AC8 취침 01:23, 지금 00:43: 남은 시간과 선택지별 영향', (tester) async {
    await startApp(tester, time: at(0, 43));
    await setBedtime(tester, 1, 23);

    expect(find.text('01:23'), findsOneWidget);
    expect(find.text('40분 남았어요'), findsOneWidget);
    expect(find.text('보고 나도 25분 남아요'), findsOneWidget);
    expect(find.text('보고 나도 10분 남아요'), findsOneWidget);
    expect(find.text('5분 늦게 자게 돼요'), findsOneWidget);
    expect(find.text('20분 늦게 자게 돼요'), findsOneWidget);
  });

  testWidgets('AC9 30분 선택 후 01:13: 시간 종료 화면, 취침까지 10분', (tester) async {
    await startApp(tester, time: at(0, 43));
    await setBedtime(tester, 1, 23);
    await tap(tester, '30분');

    expect(find.text('폰 보는 중'), findsOneWidget);
    expect(find.text('30분 · 01:13에 끝나요'), findsOneWidget);
    expect(find.text('30:00'), findsOneWidget);
    expect(find.text('보고 나도 10분 남아요'), findsOneWidget);

    await moveTo(tester, at(0, 53));
    expect(find.text('20:00'), findsOneWidget);
    expect(find.text('보고 나도 10분 남아요'), findsOneWidget); // 끝나는 시각 기준이라 그대로

    await moveTo(tester, at(1, 13));
    expect(find.text(timeUp), findsOneWidget);
    expect(find.text('10분 남았어요'), findsOneWidget);
    expect(find.text('종료 후 0분 지남'), findsOneWidget);
  });

  testWidgets('그만 보기는 오늘 화면으로 돌아간다', (tester) async {
    await startApp(tester, time: at(0, 43));
    await setBedtime(tester, 1, 23);
    await tap(tester, '15분');
    await tap(tester, '타이머 끄기');

    expect(find.text(guide), findsOneWidget);
    expect(find.text('폰 보는 중'), findsNothing);
  });

  // 발표 대본의 예시 (docs/presentation/final-script.md 목표 달성)
  testWidgets('발표 예시: 잘 시각 01:30, 00:45에 30분 보고 01:45에 기록하면 15분 늦게', (tester) async {
    await startApp(tester, time: at(0, 45));
    await setBedtime(tester, 1, 30);
    await tap(tester, '30분');
    await moveTo(tester, at(1, 45));

    await tap(tester, '이제 잘게요');
    expect(find.text('01:45'), findsOneWidget);
    expect(find.text('15분 늦게 잤어요'), findsOneWidget);
  });

  testWidgets('AC10 01:38에 이제 잘게요: 01:38과 15분 늦었어요, 취소면 기록 없음', (tester) async {
    await reachTimeUp(tester);
    await moveTo(tester, at(1, 38));

    await tap(tester, '이제 잘게요');
    expect(find.text('오늘 밤 기록'), findsOneWidget);
    expect(find.text('01:38'), findsOneWidget);
    expect(find.text('15분 늦게 잤어요'), findsOneWidget);

    await tap(tester, '아직 안 잘래요');
    expect(find.text(timeUp), findsOneWidget); // 타이머도 그대로

    await tap(tester, '이제 잘게요');
    await tap(tester, '이대로 기록할게요');
    expect(find.text(guide), findsOneWidget); // 타이머가 끝나 오늘 화면
    expect(find.text('15분 늦게 잤어요'), findsOneWidget); // 마지막 기록 결과

    await tap(tester, '내역');
    expect(find.text('기록 목록 · 1건'), findsOneWidget);
    expect(find.text('12/7 · 목표 01:23 · 실제 01:38'), findsOneWidget);
    expect(find.text('15분 늦게 잤어요'), findsOneWidget);
  });

  testWidgets('AC14 확인 화면에서 01:30으로 고쳐 기록: 7분 늦었어요, 타이머 종료', (tester) async {
    await startApp(tester, time: at(0, 43));
    await setBedtime(tester, 1, 23);
    await tap(tester, '15분');
    await moveTo(tester, at(1, 38));

    await tap(tester, '이제 잘게요');
    nextPick = const TimeOfDay(hour: 1, minute: 30);
    await tap(tester, '01:38');
    expect(find.text('01:30'), findsOneWidget);
    expect(find.text('7분 늦게 잤어요'), findsOneWidget);

    await tap(tester, '이대로 기록할게요');
    expect(find.text('폰 보는 중'), findsNothing);
    expect(find.text(timeUp), findsNothing);
    await tap(tester, '내역');
    expect(find.text('기록 목록 · 1건'), findsOneWidget);
    expect(find.text('12/7 · 목표 01:23 · 실제 01:30'), findsOneWidget);
    expect(find.text('7분 늦게 잤어요'), findsOneWidget);
  });

  testWidgets('AC11 필요해요: 이유 없이는 시작하지 않고, 그냥 고른 뒤 15분 시작', (tester) async {
    await reachTimeUp(tester);

    await tap(tester, '조금만 더 볼게요');
    expect(find.text('왜 더 보고 싶나요?'), findsOneWidget);

    await tap(tester, '15분');
    expect(find.text('이유를 먼저 골라 주세요'), findsOneWidget);
    expect(find.text('폰 보는 중'), findsNothing);

    await tap(tester, '그냥');
    await tap(tester, '15분');
    expect(find.text('폰 보는 중'), findsOneWidget);
    expect(find.text('15분 · 01:28에 끝나요'), findsOneWidget);
  });

  testWidgets('이유 화면의 뒤로는 저장 없이 시간 종료 화면으로', (tester) async {
    await reachTimeUp(tester);
    await tap(tester, '조금만 더 볼게요');
    await tap(tester, '연락');
    await tap(tester, '뒤로');

    expect(find.text(timeUp), findsOneWidget);
    expect(find.text('왜 더 보고 싶나요?'), findsNothing);
  });

  testWidgets('AC2·AC7 같은 값을 두 번 기록하면 2건, 같은 줄 2개', (tester) async {
    await startApp(tester, time: at(2, 40));
    await setBedtime(tester, 1, 23);
    await recordNow(tester);
    await moveTo(tester, day(8, 2, 40)); // 다음 날 밤 같은 시각
    await recordNow(tester);

    await tap(tester, '내역');
    expect(find.text('기록 목록 · 2건'), findsOneWidget);
    expect(find.text('12/7 · 목표 01:23 · 실제 02:40'), findsOneWidget);
    expect(find.text('12/8 · 목표 01:23 · 실제 02:40'), findsOneWidget);
    expect(find.text('1시간 17분 늦게 잤어요'), findsNWidgets(2));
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
    expect(find.text('1시간 43분 일찍 잤어요'), findsOneWidget);
  });

  testWidgets('AC12 타이머 시작 후 앱 종료, 끝나는 시각 뒤 실행: 시간 종료 화면', (tester) async {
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
    // 오늘 밤 기록을 마친 상태라 맨 위 카드에 잘 시각과 결과가 함께 보인다
    expect(find.textContaining('잘 시각 01:23'), findsOneWidget);
    expect(find.text('1시간 17분 늦게 잤어요'), findsOneWidget); // 마지막 기록 결과
    await tap(tester, '내역');
    expect(find.text('기록 목록 · 1건'), findsOneWidget);
  });

  testWidgets('AC21 같은 내용 2건: 취소 뒤 2건, 지운 뒤 1건, 다시 실행해도 1건', (tester) async {
    await startApp(tester, time: at(2, 40));
    await setBedtime(tester, 1, 23);
    await recordNow(tester);
    await moveTo(tester, day(8, 2, 40));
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
    expect(find.text('1시간 17분 늦게 잤어요'), findsOneWidget);

    await startApp(tester, time: day(8, 2, 41), fresh: false);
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

  /// AC15의 세 건(목표 01:23, 실제 02:40·23:40·01:38)을 차례로 기록한다.
  Future<void> recordThree(WidgetTester tester) async {
    await startApp(tester, time: at(2, 40));
    await setBedtime(tester, 1, 23);
    await recordNow(tester);
    await moveTo(tester, at(23, 40));
    await recordNow(tester);
    await moveTo(tester, day(9, 1, 38)); // 23:40과 같은 밤이 되지 않게 이틀 뒤
    await recordNow(tester);
  }

  testWidgets('AC22 세 건 뒤 오늘 탭: 최근 기록 3건, 1번 지켰어요, 늦음·지킴·늦음', (tester) async {
    await recordThree(tester);

    expect(find.text('최근 3번 중 1번 지켰어요'), findsOneWidget);
    String chip(int i) =>
        tester.widget<Text>(find.byKey(ValueKey('summary-chip-$i'))).data!;
    expect(
      [for (var i = 0; i < 7; i++) chip(i)],
      ['늦음', '지킴', '늦음', '-', '-', '-', '-'],
    );
  });

  testWidgets('기록이 없으면 오늘 탭 요약을 숨긴다', (tester) async {
    await startApp(tester, time: at(0, 43));
    expect(find.textContaining('번 지켰어요'), findsNothing);
  });

  testWidgets('AC15 통계: 33%, 늦은 2번, 평균 46분, 최근 3건 중 2건이 늦었어요', (tester) async {
    await recordThree(tester);
    await tap(tester, '통계');

    expect(find.text('최근 3건 중'), findsOneWidget);
    expect(find.text('2건이 늦었어요'), findsOneWidget);
    expect(find.text('33%'), findsOneWidget);
    expect(find.text('2번'), findsOneWidget);
    expect(find.text('46분'), findsOneWidget);
    expect(find.text('12시간 넘게 늦으면 정확하지 않아요'), findsOneWidget);
  });

  testWidgets('AC20 그래프: 왼쪽부터 위(77)·아래(103)·위(15), 아래 막대가 가장 김', (
    tester,
  ) async {
    await recordThree(tester);
    await tap(tester, '통계');

    final line = tester.getCenter(find.byKey(const ValueKey('bar-1'))).dy;
    Rect bar(int i) => tester.getRect(find.byKey(ValueKey('bar-$i')));
    expect(bar(0).bottom, lessThanOrEqualTo(bar(1).top)); // 0번은 선 위, 1번은 선 아래
    expect(bar(2).bottom, lessThanOrEqualTo(bar(1).top));
    expect(bar(0).center.dx, lessThan(bar(1).center.dx));
    expect(bar(1).center.dx, lessThan(bar(2).center.dx));
    expect(bar(1).height, greaterThan(bar(0).height));
    expect(bar(0).height, greaterThan(bar(2).height));
    expect(line, greaterThan(bar(0).bottom));
    expect(find.text('+77'), findsOneWidget);
    expect(find.text('-103'), findsOneWidget);
    expect(find.text('+15'), findsOneWidget);
  });

  testWidgets('R9 기록이 없으면 빈 화면과 "오늘 기록하러 가기"', (tester) async {
    await startApp(tester, time: at(0, 43));
    await tap(tester, '통계');
    expect(find.text('아직 기록이 없어요'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);

    await tap(tester, '오늘 기록하러 가기');
    expect(find.text(guide), findsOneWidget);
  });

  testWidgets('AC11 더 본 횟수 1 증가, 0번인 이유도 표시, 다시 실행해도 그대로', (tester) async {
    await reachTimeUp(tester);
    await tap(tester, '조금만 더 볼게요');
    await tap(tester, '그냥');
    await tap(tester, '15분');
    await tap(tester, '이제 잘게요');
    await tap(tester, '이대로 기록할게요');

    await startApp(tester, time: at(1, 30), fresh: false);
    await tap(tester, '통계');
    // 01:13에 기록해 10분 일찍(지킴)이므로 늦은 횟수는 0번
    expect(find.text('1번'), findsNWidgets(2)); // 더 본 횟수 1번, 그냥 1번
    expect(find.text('0번'), findsNWidgets(3)); // 늦은 횟수, 연락, 할 일
    expect(find.text('할 일'), findsOneWidget);
  });

  testWidgets('v26 처음 실행하면 사용법 3단계, 시작하기 뒤에는 다시 안 나옴', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await startApp(tester, time: at(22, 0), fresh: false);
    expect(find.text('이렇게 써요'), findsOneWidget);
    expect(find.text('잘 시각을 정해요'), findsOneWidget);
    await tap(tester, '시작하기');
    expect(find.text(guide), findsOneWidget);

    await startApp(tester, time: at(22, 0), fresh: false);
    expect(find.text('이렇게 써요'), findsNothing);
  });

  testWidgets('v26 일어날 시각: 지금 자면 잘 수 있는 시간, 카드에 보고 난 뒤 잠', (tester) async {
    await startApp(tester, time: at(0, 43));
    await setBedtime(tester, 1, 0);
    expect(find.text('일어날 시각을 정하면 잘 수 있는 시간을 알려 드려요'), findsOneWidget);

    nextPick = const TimeOfDay(hour: 7, minute: 30);
    await tap(tester, '정하기');
    expect(find.text('잠 6시간 47분'), findsOneWidget);
    expect(find.text('보고 나면 잠 6시간 32분'), findsOneWidget); // 15분 카드

    // 다시 열어도 일어날 시각이 남는다
    await startApp(tester, time: at(0, 43), fresh: false);
    expect(find.text('잠 6시간 47분'), findsOneWidget);
  });

  testWidgets('v26 기록 뒤 한마디와 지난번 대비', (tester) async {
    await startApp(tester, time: at(23, 20));
    await setBedtime(tester, 23, 0);
    await recordNow(tester); // 20분 늦음
    expect(find.text('괜찮아요, 조금씩 당기면 돼요'), findsOneWidget);
    expect(find.text('내일은 23:05까지 누워 봐요'), findsOneWidget);

    await moveTo(tester, day(8, 23, 5));
    await recordNow(tester); // 다음 날 5분 늦음
    expect(find.text('괜찮아요, 조금씩 당기면 돼요 · 지난번보다 15분 일찍 누웠어요'), findsOneWidget);
    expect(find.text('내일은 23:00까지 누워 봐요'), findsOneWidget);
  });

  testWidgets('v27 앱의 권유: 추천 선택지, 권장 잘 시각, 추천 없으면 자라고', (tester) async {
    await startApp(tester, time: at(22, 20));
    nextPick = const TimeOfDay(hour: 7, minute: 0);
    await tap(tester, '정하기'); // 잘 시각 전에도 일어날 시각을 정할 수 있다
    expect(find.text('7시간 반 자려면 23:30에 자야 해요'), findsOneWidget);

    await setBedtime(tester, 23, 0); // 남은 40분
    expect(find.text('더 본다면 30분까지 추천해요. 그보다 길면 늦게 자게 돼요'), findsOneWidget);
    expect(find.text('추천'), findsOneWidget);

    await moveTo(tester, at(22, 50)); // 남은 10분
    expect(find.text("오늘은 더 보지 말고 자요. 지금 '이제 잘게요'를 눌러요"), findsOneWidget);
    expect(find.text('추천'), findsNothing);
  });

  testWidgets('v28 기록 뒤에는 더 볼 시간 고르기와 이제 잘게요를 숨기고, 카드를 눌러도 잘 시각이 그대로', (
    tester,
  ) async {
    await startApp(tester, time: at(23, 20));
    await setBedtime(tester, 23, 0);
    await recordNow(tester);
    expect(find.text('조금만 더 볼까요?'), findsNothing);
    expect(find.text('이제 잘게요'), findsNothing);
    expect(find.text('다시 기록하려면 내역에서 지우고 다시 해요'), findsOneWidget);

    nextPick = const TimeOfDay(hour: 18, minute: 0);
    await tap(tester, '오늘 밤 기록을 마쳤어요'); // 휠이 열리지 않는다
    await moveTo(tester, day(8, 22, 0)); // 다음 날 밤
    expect(find.text('오늘 잘 시각 '), findsOneWidget);
    expect(find.text('23:00'), findsOneWidget);
  });
}
