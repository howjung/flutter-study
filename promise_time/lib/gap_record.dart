// 약속 시각 기록: 기록 한 건(GapRecord)과 기록 목록(RecordBook)
// 순수 Dart (Flutter에 의존하지 않음). 기준 문서: docs/PRD.md
// v19부터 약속은 취침 하나라서 종류(취침/출근)를 두지 않는다.

import 'time_gap.dart';

/// 취침 기록 한 건. 모든 필드가 final이라 기록한 뒤 값이 바뀌지 않는다.
/// 차이(분)와 문구는 저장하지 않고 필요할 때 계산하므로 값이 서로 어긋날 수 없다.
class GapRecord {
  const GapRecord({
    this.id = 0,
    required this.targetMin,
    required this.actualMin,
    this.recordedAt,
  })  : assert(targetMin >= 0 && targetMin < 1440),
        assert(actualMin >= 0 && actualMin < 1440);

  /// 고른 한 건만 지우기 위한 번호. RecordBook이 붙인다.
  final int id;

  /// 약속한 취침 시각 (하루 기준 분, 0~1439)
  final int targetMin;

  /// 잠자리에 든 시각 (하루 기준 분, 0~1439)
  final int actualMin;

  /// 기록한 날. 잠든 날과 다를 수 있다 (5-2). 미리보기에는 없다.
  final DateTime? recordedAt;

  /// 차이(분). 양수 = 늦음, 음수 = 일찍
  int get gapMin => timeGapMinutes(targetMin, actualMin);

  /// 차이 ≤ 0분이면 지킴 (v7 확정)
  bool get kept => gapMin <= 0;

  /// 결과 문구. 예: "77분 늦었어요"
  String get message => gapMessage(gapMin);

  String get targetText => formatHm(targetMin ~/ 60, targetMin % 60);

  String get actualText => formatHm(actualMin ~/ 60, actualMin % 60);

  /// 예: "12/7". 날짜가 없으면 빈 문자열
  String get dateText {
    final d = recordedAt;
    return d == null ? '' : '${d.month}/${d.day}';
  }

  /// 목록에 보여 줄 한 줄. 예: "목표 01:23 · 실제 02:40 · 77분 늦었어요"
  String get summary => '목표 $targetText · 실제 $actualText · $message';

  GapRecord withId(int newId) => GapRecord(
        id: newId,
        targetMin: targetMin,
        actualMin: actualMin,
        recordedAt: recordedAt,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'target': targetMin,
        'actual': actualMin,
        'at': recordedAt?.toIso8601String(),
      };

  factory GapRecord.fromJson(Map<String, dynamic> json) {
    final at = json['at'] as String?;
    return GapRecord(
      id: json['id'] as int,
      targetMin: json['target'] as int,
      actualMin: json['actual'] as int,
      recordedAt: at == null ? null : DateTime.parse(at),
    );
  }
}

/// 기록 목록. 목록에 관한 규칙만 맡고, 입력 검증은 화면이 한 뒤 완성된 GapRecord만 넘긴다.
class RecordBook {
  RecordBook([Iterable<GapRecord> saved = const []]) {
    _items.addAll(saved);
  }

  final List<GapRecord> _items = [];

  /// 기록 건수. 화면의 "N건"은 별도 값을 두지 않고 반드시 이 값에서 바로 만든다.
  int get count => _items.length;

  /// 읽기 전용 목록. 최신 기록이 index 0.
  List<GapRecord> get items => List.unmodifiable(_items);

  /// 새 기록을 맨 앞에 넣는다. 같은 내용이어도 한 건으로 합치지 않는다.
  /// 지금까지 쓴 가장 큰 번호 + 1을 붙여, 같은 시각에 두 번 기록해도 번호가 겹치지 않는다.
  void add(GapRecord record) {
    final maxId = _items.fold(0, (m, r) => r.id > m ? r.id : m);
    _items.insert(0, record.withId(maxId + 1));
  }

  /// 번호가 [id]인 한 건만 지운다.
  void remove(int id) => _items.removeWhere((r) => r.id == id);
}
