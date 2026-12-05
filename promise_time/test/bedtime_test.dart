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
    expect(untilBedText(until), '취침까지 40분');
    expect(afterTimerText(until, 15), '끝나면 취침까지 25분');
    expect(afterTimerText(until, 30), '끝나면 취침까지 10분');
    expect(afterTimerText(until, 45), '취침 5분 초과');
    expect(afterTimerText(until, 60), '취침 20분 초과');
    expect(exceedsBed(until, 30), isFalse);
    expect(exceedsBed(until, 45), isTrue);
  });

  test('끝나는 시각이 취침과 같으면 초과가 아니다', () {
    expect(afterTimerText(15, 15), '끝나면 취침까지 0분');
    expect(exceedsBed(15, 15), isFalse);
  });

  test('취침 시각이 지나면 "N분 지났어요", 선택지는 모두 초과', () {
    final until = minutesUntilBed(m('01:23'), m('01:38'));
    expect(until, -15);
    expect(untilBedText(until), '취침 시각이 15분 지났어요');
    expect(afterTimerText(until, 15), '취침 30분 초과');
  });

  test('자정 전: 23:50에 취침 00:10이면 20분 남음', () {
    expect(minutesUntilBed(m('00:10'), m('23:50')), 20);
  });

  test('이유 이름표', () {
    expect([for (final r in ExtraReason.values) r.label], ['연락', '할 일', '그냥']);
  });
}
