import 'package:flutter_test/flutter_test.dart';
import 'package:promise_time/bedtime.dart';
import 'package:promise_time/time_gap.dart';

int m(String hhmm) {
  final p = hhmm.split(':');
  return toMinutes(int.parse(p[0]), int.parse(p[1]));
}

void main() {
  test('AC8 취침 01:23, 지금 00:43: 취침까지 40분, 선택지 문구', () {
    final until = minutesUntilBed(m('01:23'), m('00:43'));
    expect(until, 40);
    expect(untilBedText(until), '잘 시간까지 40분 남았어요');
    expect(afterTimerText(until, 15), '보고 나도 25분 남아요');
    expect(afterTimerText(until, 30), '보고 나도 10분 남아요');
    expect(afterTimerText(until, 45), '5분 늦게 자게 돼요');
    expect(afterTimerText(until, 60), '20분 늦게 자게 돼요');
    expect(exceedsBed(until, 30), isFalse);
    expect(exceedsBed(until, 45), isTrue);
  });

  test('끝나는 시각이 취침과 같으면 초과가 아니다', () {
    expect(afterTimerText(15, 15), '보고 나면 딱 잘 시간이에요');
    expect(exceedsBed(15, 15), isFalse);
  });

  test('취침 시각이 지나면 "N분 지났어요", 선택지는 모두 초과', () {
    final until = minutesUntilBed(m('01:23'), m('01:38'));
    expect(until, -15);
    expect(untilBedText(until), '잘 시간이 15분 지났어요');
    expect(afterTimerText(until, 15), '30분 늦게 자게 돼요');
  });

  test('자정 전: 23:50에 취침 00:10이면 20분 남음', () {
    expect(minutesUntilBed(m('00:10'), m('23:50')), 20);
  });

  test('이유 이름표', () {
    expect([for (final r in ExtraReason.values) r.label], ['연락', '할 일', '그냥']);
  });

  test('잘 수 있는 시간: 00:43 → 07:30은 6시간 47분, 15분 더 보면 6시간 32분', () {
    final now = toMinutes(0, 43), wake = toMinutes(7, 30);
    expect(sleepMinutes(now, wake), 407);
    expect(sleepText(sleepMinutes(now, wake)), '잠 6시간 47분');
    expect(sleepText(sleepMinutes(now, wake, 15)), '잠 6시간 32분');
    // 자정 전: 23:00 → 07:00은 8시간
    expect(sleepMinutes(toMinutes(23, 0), toMinutes(7, 0)), 480);
  });

  test('권장: 07:30 기상이면 00:00, 남은 40분이면 30분 추천, 10분이면 추천 없음', () {
    expect(recommendedBedMin(toMinutes(7, 30)), 0);
    expect(recommendedBedMin(toMinutes(6, 0)), toMinutes(22, 30));
    expect(recommendedChoice(40), 30);
    expect(recommendedChoice(60), 60);
    expect(recommendedChoice(10), isNull);
    expect(recommendedChoice(-5), isNull);
  });
}
