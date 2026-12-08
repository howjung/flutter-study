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

/// "잘 시간까지 N분 남았어요" 또는 "잘 시간이 N분 지났어요"
String untilBedText(int untilBed) => untilBed >= 0
    ? '잘 시간까지 ${formatDuration(untilBed)} 남았어요'
    : '잘 시간이 ${formatDuration(-untilBed)} 지났어요';

/// 선택지 아래 문구. 끝나는 시각이 취침과 같으면 초과가 아니다. (5-2)
String afterTimerText(int untilBed, int minutes) {
  final left = untilBed - minutes;
  if (left == 0) return '보고 나면 딱 잘 시간이에요';
  return left > 0
      ? '보고 나도 ${formatDuration(left)} 남아요'
      : '${formatDuration(-left)} 늦게 자게 돼요';
}

/// 선택지가 취침을 넘기는가 (빨간색 표시용)
bool exceedsBed(int untilBed, int minutes) => untilBed - minutes < 0;

/// 지금([nowMin])부터 [extra]분 더 본 뒤 잠들면 일어날 시각([wakeMin])까지 잘 수 있는 분.
/// 하루(1440분) 안에서 계산한다. 예: 지금 00:43, 기상 07:30 → 6시간 47분
int sleepMinutes(int nowMin, int wakeMin, [int extra = 0]) =>
    (wakeMin - nowMin - extra) % 1440;

/// "잠 6시간 47분"
String sleepText(int minutes) => '잠 ${formatDuration(minutes)}';

/// 앱이 권하는 수면 시간: 7시간 반 (PRD 가정, 의학적 근거로 내세우지 않음)
const int sleepGoalMin = 450;

/// 일어날 시각에서 7시간 반을 뺀 권장 잘 시각(분)
int recommendedBedMin(int wakeMin) => (wakeMin - sleepGoalMin) % 1440;

/// 잘 시각을 넘지 않는 가장 긴 선택지. 하나도 없으면 null("오늘은 더 보지 말고 자요")
int? recommendedChoice(int untilBed) {
  int? best;
  for (final m in timerChoices) {
    if (!exceedsBed(untilBed, m)) best = m;
  }
  return best;
}
