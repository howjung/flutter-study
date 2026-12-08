import 'package:flutter_test/flutter_test.dart';
// 주의: 프로젝트 이름이 promise_time이 아니면 아래 import의 이름을 바꿔야 한다.
import 'package:promise_time/gap_record.dart';
import 'package:promise_time/time_gap.dart';

/// "HH:MM" 문자열을 하루 기준 분으로 바꾸는 테스트용 도우미
int m(String hhmm) {
  final parts = hhmm.split(':');
  return toMinutes(int.parse(parts[0]), int.parse(parts[1]));
}

GapRecord bed(String target, String actual) =>
    GapRecord(targetMin: m(target), actualMin: m(actual));

void main() {
  group('GapRecord (기록 한 건)', () {
    test('AC2 01:23 -> 02:40: 77분 늦었어요, 목록 줄', () {
      final r = bed('01:23', '02:40');
      expect(r.gapMin, 77);
      expect(r.message, '1시간 17분 늦게 잤어요');
      expect(r.summary, '목표 01:23 · 실제 02:40 · 1시간 17분 늦게 잤어요');
    });

    test('AC3 자정 경계 01:23 -> 23:40: 103분 일찍 잤어요', () {
      final r = bed('01:23', '23:40');
      expect(r.gapMin, -103);
      expect(r.summary, '목표 01:23 · 실제 23:40 · 1시간 43분 일찍 잤어요');
    });

    test('AC4 01:23 -> 01:26: 3분 늦게 잤어요', () {
      expect(bed('01:23', '01:26').message, '3분 늦게 잤어요');
    });

    test('AC6 01:23 -> 01:23: 목표 시각에 맞췄어요', () {
      expect(bed('01:23', '01:23').message, '딱 맞춰 잤어요');
    });
  });

  group('RecordBook (기록 목록)', () {
    test('처음에는 건수 0, 목록 비어 있음', () {
      final book = RecordBook();
      expect(book.count, 0);
      expect(book.items, isEmpty);
    });

    test('AC7 같은 기록을 두 번 추가하면 2건 (합치지 않음)', () {
      final book = RecordBook();
      final r = bed('01:23', '02:40');
      book.add(r);
      book.add(r);
      expect(book.count, 2);
      expect(book.items[0].summary, book.items[1].summary);
    });

    test('최신 기록이 인덱스 0에 오고 기존 기록은 그대로다', () {
      final book = RecordBook();
      final first = bed('01:23', '02:40');
      final second = bed('01:23', '23:40');
      book.add(first);
      book.add(second);
      // add가 번호를 붙인 새 객체를 넣으므로 내용으로 비교한다.
      expect(book.items[0].summary, second.summary);
      expect(book.items[1].summary, first.summary);
      expect(book.items[1].gapMin, 77);
    });

    test('건수와 목록 길이는 항상 같다 (여러 번 추가)', () {
      final book = RecordBook();
      for (var i = 0; i < 5; i++) {
        book.add(bed('01:23', '02:40'));
        expect(book.count, book.items.length);
      }
      expect(book.count, 5);
    });

    test('번호가 겹치지 않고, remove는 고른 한 건만 지운다', () {
      final book = RecordBook();
      book.add(bed('01:23', '02:40'));
      book.add(bed('01:23', '02:40'));
      final ids = [for (final r in book.items) r.id];
      expect(ids.toSet().length, 2);

      book.remove(ids.first);
      expect(book.count, 1);
      expect(book.items.single.id, ids.last);
    });

    test('JSON으로 저장했다 읽어도 같은 기록', () {
      final r = GapRecord(
        id: 3,
        targetMin: m('01:23'),
        actualMin: m('02:40'),
        recordedAt: DateTime(2026, 12, 7, 2, 40),
      );
      final back = GapRecord.fromJson(r.toJson());
      expect(back.id, 3);
      expect(back.summary, r.summary);
      expect(back.dateText, '12/7');
    });

    test('바깥에서 items로 목록을 직접 바꿀 수 없다', () {
      final book = RecordBook();
      book.add(bed('01:23', '02:40'));
      expect(
        () => book.items.add(bed('01:23', '01:23')),
        throwsUnsupportedError,
      );
      expect(() => book.items.removeLast(), throwsUnsupportedError);
      expect(book.count, 1);
    });
  });
}
