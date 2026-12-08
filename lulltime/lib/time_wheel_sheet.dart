import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'theme.dart';

// 시각 선택기: 아래에서 올라오는 휠(돌려서 고르는) 방식, 24시간제.
// iOS 날짜 선택기처럼 시와 분을 손가락으로 돌려 고른다.
// 추가 패키지 없이 Flutter 기본 위젯(CupertinoDatePicker)만 쓴다.
// 버튼 문구를 직접 한글로 쓰므로 별도 지역화 설정이 필요 없다.

/// 시각을 고르는 방법. 취소하면 null을 돌려준다.
/// 화면(main.dart)은 이 형태만 알면 되므로, 테스트에서는 정해진 값을 돌려주는 가짜로 바꿀 수 있다.
/// [title]은 시트 맨 위에 보여 줄 제목이다. [kind]에 따라 시작 시각·단위·빠른 선택이 달라진다.
typedef TimePicker = Future<TimeOfDay?> Function(
  BuildContext context,
  TimeOfDay? current,
  String title, {
  TimeKind kind,
});

/// 무엇을 고르는가. 잘 시각·일어날 시각은 5분 단위와 빠른 선택을 쓴다.
enum TimeKind { plain, bedtime, wake }

/// 잘 시각을 고를 때 한 번에 누르는 시각들
const List<TimeOfDay> bedtimeQuickPicks = [
  TimeOfDay(hour: 22, minute: 30),
  TimeOfDay(hour: 23, minute: 0),
  TimeOfDay(hour: 23, minute: 30),
  TimeOfDay(hour: 0, minute: 0),
];

/// 일어날 시각을 고를 때 한 번에 누르는 시각들
const List<TimeOfDay> wakeQuickPicks = [
  TimeOfDay(hour: 7, minute: 0),
  TimeOfDay(hour: 7, minute: 30),
  TimeOfDay(hour: 8, minute: 0),
  TimeOfDay(hour: 9, minute: 0),
];

/// 앱의 기본 시각 선택기. 이미 고른 시각이 있으면 그 시각에서 시작한다.
/// 없으면 잘 시각은 23:00, 일어날 시각은 07:30, 그 밖에는 지금 시각에서 시작한다.
Future<TimeOfDay?> pickTimeWithWheel(
  BuildContext context,
  TimeOfDay? current,
  String title, {
  TimeKind kind = TimeKind.plain,
}) {
  final start = switch (kind) {
    TimeKind.bedtime => const TimeOfDay(hour: 23, minute: 0),
    TimeKind.wake => const TimeOfDay(hour: 7, minute: 30),
    TimeKind.plain => TimeOfDay.now(),
  };
  return showTimeWheelSheet(
    context,
    current ?? start,
    title: title,
    minuteInterval: kind == TimeKind.plain ? 1 : 5,
    quickPicks: switch (kind) {
      TimeKind.bedtime => bedtimeQuickPicks,
      TimeKind.wake => wakeQuickPicks,
      TimeKind.plain => const [],
    },
  );
}

/// 아래에서 올라오는 시각 선택 시트를 열고, "확인"을 누르면 고른 시각을, "취소"나 바깥을 누르면 null을 돌려준다.
Future<TimeOfDay?> showTimeWheelSheet(
  BuildContext context,
  TimeOfDay initial, {
  String title = '시각을 골라 주세요',
  int minuteInterval = 1,
  List<TimeOfDay> quickPicks = const [],
}) {
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    // 기본값은 화면 높이의 9/16까지만 올라와서 낮은 창에서는 내용이 넘친다.
    // 화면 높이를 쓸 수 있게 하고, 넓은 창에서는 폭을 480으로 제한한다.
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 480),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _TimeWheelSheet(
      initial: initial,
      title: title,
      minuteInterval: minuteInterval,
      quickPicks: quickPicks,
    ),
  );
}

class _TimeWheelSheet extends StatefulWidget {
  const _TimeWheelSheet({
    required this.initial,
    required this.title,
    required this.minuteInterval,
    required this.quickPicks,
  });

  final TimeOfDay initial;
  final String title;
  final int minuteInterval;
  final List<TimeOfDay> quickPicks;

  @override
  State<_TimeWheelSheet> createState() => _TimeWheelSheetState();
}

class _TimeWheelSheetState extends State<_TimeWheelSheet> {
  static const double itemExtent = 32;

  int get _step => widget.minuteInterval;
  late int _hour = widget.initial.hour;
  // 5분 단위면 처음 분을 그 단위로 내림한다 (예: 23:43 → 23:40)
  late int _minute = widget.initial.minute ~/ _step * _step;
  late final _hourCtrl = FixedExtentScrollController(initialItem: _hour);
  late final _minuteCtrl = FixedExtentScrollController(
    initialItem: _minute ~/ _step,
  );

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minuteCtrl.dispose();
    super.dispose();
  }

  void _jumpTo(TimeOfDay t) {
    const d = Duration(milliseconds: 250);
    _hourCtrl.animateToItem(t.hour, duration: d, curve: Curves.easeOut);
    _minuteCtrl.animateToItem(
      t.minute ~/ _step,
      duration: d,
      curve: Curves.easeOut,
    );
    setState(() {
      _hour = t.hour;
      _minute = t.minute ~/ _step * _step;
    });
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int count,
    required String Function(int) label,
    required String unit,
    required ValueChanged<int> onChanged,
  }) {
    final style = Theme.of(context).textTheme.titleLarge;
    return SizedBox(
      width: 110,
      child: Row(
        children: [
          Expanded(
            child: CupertinoPicker(
              scrollController: controller,
              itemExtent: itemExtent,
              looping: true, // 23시 다음이 0시
              selectionOverlay: const SizedBox.shrink(),
              onSelectedItemChanged: onChanged,
              children: [
                for (var i = 0; i < count; i++)
                  Center(child: Text(label(i), style: style)),
              ],
            ),
          ),
          Text(unit, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    String two(int n) => n.toString().padLeft(2, '0');
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (widget.quickPicks.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                children: [
                  for (final t in widget.quickPicks)
                    ChoiceChip(
                      label: Text('${two(t.hour)}:${two(t.minute)}'),
                      selected: t.hour == _hour && t.minute == _minute,
                      showCheckmark: false,
                      onSelected: (_) => _jumpTo(t),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // 가운데 선택 줄
                  Container(
                    height: itemExtent + 4,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _wheel(
                        controller: _hourCtrl,
                        count: 24,
                        label: two,
                        unit: '시',
                        onChanged: (i) => setState(() => _hour = i),
                      ),
                      const SizedBox(width: 24),
                      _wheel(
                        controller: _minuteCtrl,
                        count: 60 ~/ _step,
                        label: (i) => two(i * _step),
                        unit: '분',
                        onChanged: (i) => setState(() => _minute = i * _step),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('취소'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(
                      context,
                      TimeOfDay(hour: _hour, minute: _minute),
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('확인'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
