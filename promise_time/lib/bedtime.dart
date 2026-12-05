// 취침까지 남은 시간과 폰 타이머 선택지의 문구 (순수 Dart). 기준 문서: docs/PRD.md R1·R5·R7·R8

import 'time_gap.dart';

/// 폰을 더 볼 시간 선택지 (분). R5
const List<int> timerChoices = [15, 30, 45, 60];

/// 더 보는 이유. R8
enum ExtraReason {
  contact('연락'),
  todo('할 일'),
  justBecause('그냥');

  const ExtraReason(this.label);

  final String label;
}

/// 지금부터 취침까지 남은 분. 음수면 취침 시각이 지난 것.
/// 차이 계산과 같은 규칙(−12시간~+12시간)을 쓴다.
int minutesUntilBed(int bedMin, int nowMin) => timeGapMinutes(nowMin, bedMin);

/// "취침까지 N분" 또는 "취침 시각이 N분 지났어요"
String untilBedText(int untilBed) =>
    untilBed >= 0 ? '취침까지 $untilBed분' : '취침 시각이 ${-untilBed}분 지났어요';

/// 선택지 아래 문구. 끝나는 시각이 취침과 같으면 초과가 아니다. (5-2)
String afterTimerText(int untilBed, int minutes) {
  final left = untilBed - minutes;
  return left >= 0 ? '끝나면 취침까지 $left분' : '취침 ${-left}분 초과';
}

/// 선택지가 취침을 넘기는가 (빨간색 표시용)
bool exceedsBed(int untilBed, int minutes) => untilBed - minutes < 0;
