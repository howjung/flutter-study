import 'package:flutter_test/flutter_test.dart';
import 'package:promise_time/gap_record.dart';
import 'package:promise_time/stats.dart';
import 'package:promise_time/time_gap.dart';

int m(String hhmm) {
  final p = hhmm.split(':');
  return toMinutes(int.parse(p[0]), int.parse(p[1]));
}

/// 기록한 순서대로 받아 RecordBook처럼 최신이 앞인 목록으로 만든다.
List<GapRecord> recorded(List<String> actuals) => [
  for (final a in actuals.reversed)
    GapRecord(targetMin: m('01:23'), actualMin: m(a)),
];

void main() {
  test('AC15 02:40·23:40·01:38: 33%, 늦은 2번, 평균 46분, 최근 3건 중 2건', () {
    final s = RecordStats(recorded(['02:40', '23:40', '01:38']));
    expect(s.keptPercent, 33);
    expect(s.lateCount, 2);
    expect(s.averageLate, 46);
    expect(s.recent.length, 3);
    expect(s.recentLate, 2);
  });

  test('AC20·AC22 최근 기록은 오래된 것부터: +77, -103, +15, 기준은 103', () {
    final s = RecordStats(recorded(['02:40', '23:40', '01:38']));
    expect([for (final r in s.recent) r.gapMin], [77, -103, 15]);
    expect(s.recentKept, 1);
    expect(s.maxRecentGap, 103);
  });

  test('기록이 없으면 비율·평균 없음 (0으로 나누지 않음)', () {
    final s = RecordStats(const []);
    expect(s.keptPercent, isNull);
    expect(s.averageLate, isNull);
    expect(s.maxRecentGap, 0);
  });

  test('늦은 기록이 없으면 평균 지각 없음, 0분은 지킴', () {
    final s = RecordStats(recorded(['01:23', '01:00']));
    expect(s.keptPercent, 100);
    expect(s.averageLate, isNull);
  });

  test('최근은 7건까지, 비율은 전체 기준', () {
    // 늦음 1건 뒤 지킴 8건: 최근 7건은 모두 지킴, 전체 9건 중 늦음 1건
    final s = RecordStats(
      recorded(['02:40', for (var i = 0; i < 8; i++) '01:00']),
    );
    expect(s.recent.length, 7);
    expect(s.recentLate, 0);
    expect(s.keptPercent, 89); // 8/9 = 88.9
  });

  test('한마디와 지난번 대비', () {
    GapRecord r(int t, int a) => GapRecord(targetMin: t, actualMin: a);
    final late20 = r(1380, 1400), late5 = r(1380, 1385), early3 = r(1380, 1377);
    expect(encouragement(early3), '약속을 지켰어요. 잘했어요');
    expect(encouragement(late5), '괜찮아요, 조금씩 당기면 돼요');
    // 내일 목표: 늦으면 최대 15분 앞당김, 지키면 같은 시각
    expect(tomorrowGoal(late20), '내일은 23:05까지 누워 봐요');
    expect(tomorrowGoal(late5), '내일은 23:00까지 누워 봐요');
    expect(tomorrowGoal(early3), '내일도 23:00까지 누워 봐요');
    expect(tomorrowGoal(r(1430, 20)), '내일은 00:05까지 누워 봐요'); // 자정 넘김
    expect(compareWithPrevious(late5, null), isNull);
    expect(compareWithPrevious(late5, late20), '지난번보다 15분 일찍 누웠어요');
    expect(compareWithPrevious(late20, early3), '지난번보다 23분 늦게 누웠어요');
    expect(compareWithPrevious(late5, late5), '지난번과 같아요');
  });
}
