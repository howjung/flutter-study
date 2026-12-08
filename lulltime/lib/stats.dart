// 최근 기록 요약과 통계 계산 (순수 Dart). 기준 문서: docs/PRD.md R1·R9, 5-2

import 'gap_record.dart';
import 'time_gap.dart';

/// "최근"은 날짜가 아니라 최근 7건 (PRD v21)
const int recentCount = 7;

class RecordStats {
  /// [items]는 RecordBook.items처럼 최신이 맨 앞인 목록이다.
  RecordStats(List<GapRecord> items)
    : total = items.length,
      recent = items.take(recentCount).toList().reversed.toList(),
      lateGaps = [
        for (final r in items)
          if (!r.kept) r.gapMin,
      ];

  final int total;

  /// 최근 7건, 오래된 것이 앞 (그래프·요약 칩은 왼쪽부터 오래된 것)
  final List<GapRecord> recent;

  /// 늦은 기록들의 차이(분)
  final List<int> lateGaps;

  int get lateCount => lateGaps.length;

  int get recentKept => recent.where((r) => r.kept).length;

  int get recentLate => recent.length - recentKept;

  /// 지킨 비율(%) = 지킨 기록 ÷ 전체, 반올림. 기록이 없으면 null (0으로 나누지 않음)
  int? get keptPercent =>
      total == 0 ? null : ((total - lateCount) * 100 / total).round();

  /// 평균 지각(분) = 늦은 기록의 차이 평균, 반올림. 늦은 기록이 없으면 null ("없음")
  int? get averageLate => lateGaps.isEmpty
      ? null
      : (lateGaps.reduce((a, b) => a + b) / lateGaps.length).round();

  /// 막대 길이의 기준: 보이는 기록 중 가장 큰 차이(절댓값). 모두 0이면 0
  int get maxRecentGap =>
      recent.fold(0, (m, r) => r.gapMin.abs() > m ? r.gapMin.abs() : m);
}

/// 기록 결과에 붙이는 한마디 (지킴은 칭찬, 늦음은 짧은 권유)
String encouragement(GapRecord record) =>
    record.kept ? '약속을 지켰어요. 잘했어요' : '괜찮아요, 조금씩 당기면 돼요';

/// 내일의 목표 한 줄. 지켰으면 같은 시각, 늦었으면 오늘보다 최대 15분 앞당긴다(한 번에 무리하지 않게).
String tomorrowGoal(GapRecord record) {
  if (record.kept) return '내일도 ${record.targetText}까지 누워 봐요';
  final step = record.gapMin < 15 ? record.gapMin : 15;
  final goal = (record.actualMin - step) % 1440;
  return '내일은 ${formatHm(goal ~/ 60, goal % 60)}까지 누워 봐요';
}

/// 지난번 기록과 비교한 한 줄. 지난번이 없으면 null.
/// 차이(목표 대비 분)를 비교하므로 잘 시각을 바꿔도 "약속에 얼마나 가까웠나"로 비교된다.
String? compareWithPrevious(GapRecord latest, GapRecord? previous) {
  if (previous == null) return null;
  final d = latest.gapMin - previous.gapMin;
  if (d == 0) return '지난번과 같아요';
  return d < 0
      ? '지난번보다 ${formatDuration(-d)} 일찍 누웠어요'
      : '지난번보다 ${formatDuration(d)} 늦게 누웠어요';
}
