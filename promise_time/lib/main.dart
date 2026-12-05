import 'dart:async';
import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bedtime.dart';
import 'gap_record.dart';
import 'time_gap.dart';
import 'time_wheel_sheet.dart';

// 약속 시각 기록 — PRD v22
// 1단계: 취침 시각, 남은 시간, 15·30·45·60분 타이머(R5·R6), 시간 종료(R7), 더 보기 이유(R8),
//        "이제 잘게요" → 기록 확인(R2)
// 2단계: 하단 탭(오늘·내역·통계), 기록·취침 시각·진행 중인 타이머 저장, 내역과 한 건 삭제(R3)
// 아직 하지 않는 것: 요약·통계·시간선(3단계), 알림(4단계)

const Color _seed = Color(0xFF4338CA);
const Color _background = Color(0xFFF3F4FA);

/// 지금 시각을 주는 함수. 테스트에서는 정해 둔 시각으로 바꿔 끼운다.
typedef Clock = DateTime Function();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(PromiseTimeApp(prefs: prefs));
}

/// 마우스로도 휠을 끌어서 돌릴 수 있게 한다. (웹·데스크톱의 기본값은 마우스 끌기가 꺼져 있음)
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };
}

class PromiseTimeApp extends StatelessWidget {
  const PromiseTimeApp({
    super.key,
    required this.prefs,
    this.timePicker,
    this.clock,
  });

  /// 기기 저장소. 앱을 다시 열어도 기록·취침 시각·타이머가 남는다.
  final SharedPreferences prefs;
  final TimePicker? timePicker;
  final Clock? clock;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '약속 시각 기록',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _AppScrollBehavior(),
      theme: ThemeData(
        colorSchemeSeed: _seed,
        useMaterial3: true,
        scaffoldBackgroundColor: _background,
      ),
      home: HomePage(
        prefs: prefs,
        timePicker: timePicker ?? pickTimeWithWheel,
        clock: clock ?? DateTime.now,
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.prefs,
    required this.timePicker,
    required this.clock,
  });

  final SharedPreferences prefs;
  final TimePicker timePicker;
  final Clock clock;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const String guide = '약속한 취침 시각을 지키고 있는지 확인해요';
  static const String bedFirst = '약속한 취침 시각을 먼저 골라 주세요';
  static const String reasonFirst = '이유를 먼저 골라 주세요';
  static const String storeKey = 'promise_time_state';

  int tab = 0; // 0 오늘, 1 내역, 2 통계
  TimeOfDay? bedtime;
  DateTime? timerEnd; // 타이머는 끝나는 시각으로 계산한다 (5-2)
  int timerMinutes = 0;
  bool choosingReason = false; // 시간 종료 뒤 "필요해요"를 누른 상태 (R8)
  ExtraReason? reason;
  String? notice;
  RecordBook recordBook = RecordBook();
  final Map<ExtraReason, int> extraCounts = {
    for (final r in ExtraReason.values) r: 0,
  };
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _load();
    // 남은 시간과 시간 종료를 화면에 반영하려고 1초마다 다시 그린다.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  void _load() {
    final raw = widget.prefs.getString(storeKey);
    if (raw == null) return;
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final bed = json['bed'] as int?;
    final end = json['timerEnd'] as String?;
    bedtime = bed == null ? null : TimeOfDay(hour: bed ~/ 60, minute: bed % 60);
    timerEnd = end == null ? null : DateTime.parse(end);
    timerMinutes = json['timerMinutes'] as int? ?? 0;
    recordBook = RecordBook([
      for (final r in json['records'] as List) GapRecord.fromJson(r),
    ]);
    final extra = json['extra'] as Map<String, dynamic>? ?? {};
    for (final r in ExtraReason.values) {
      extraCounts[r] = extra[r.name] as int? ?? 0;
    }
  }

  /// 바뀐 상태를 통째로 저장한다. 상태를 바꾸는 곳마다 setState 뒤에 부른다.
  void _save() {
    widget.prefs.setString(
      storeKey,
      jsonEncode({
        'bed': _bedMin,
        'timerEnd': timerEnd?.toIso8601String(),
        'timerMinutes': timerMinutes,
        'records': [for (final r in recordBook.items) r.toJson()],
        'extra': {for (final e in extraCounts.entries) e.key.name: e.value},
      }),
    );
  }

  DateTime get _now => widget.clock();

  int get _nowMin => toMinutes(_now.hour, _now.minute);

  int? get _bedMin {
    final b = bedtime;
    return b == null ? null : toMinutes(b.hour, b.minute);
  }

  /// 지금부터 취침까지 남은 분. 취침 시각이 없으면 null.
  int? get _untilBed {
    final bed = _bedMin;
    return bed == null ? null : minutesUntilBed(bed, _nowMin);
  }

  Future<void> _selectBedtime() async {
    final picked =
        await widget.timePicker(context, bedtime, '약속한 취침 시각 선택');
    if (picked == null || !mounted) return;
    setState(() {
      bedtime = picked;
      notice = null;
    });
    _save();
  }

  // 15·30·45·60분 (R5), 이유 화면의 시간 선택 (R8)
  void _start(int minutes) {
    if (bedtime == null) {
      setState(() => notice = bedFirst); // R4
      return;
    }
    final r = reason;
    if (choosingReason && r == null) {
      setState(() => notice = reasonFirst);
      return;
    }
    setState(() {
      if (choosingReason) extraCounts[r!] = extraCounts[r]! + 1; // 더 본 기록
      timerEnd = _now.add(Duration(minutes: minutes));
      timerMinutes = minutes;
      choosingReason = false;
      reason = null;
      notice = null;
    });
    _save();
  }

  void _stopWatching() {
    setState(() => timerEnd = null);
    _save();
  }

  // "이제 잘게요" → 기록 확인 (R2)
  Future<void> _goToSleep() async {
    final bed = _bedMin;
    if (bed == null) {
      setState(() => notice = bedFirst); // R4
      return;
    }
    final now = _now;
    final actualMin = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => RecordConfirmPage(
          bedMin: bed,
          initialActualMin: toMinutes(now.hour, now.minute),
          timePicker: widget.timePicker,
        ),
      ),
    );
    if (actualMin == null || !mounted) return; // 취소는 아무것도 바꾸지 않는다
    setState(() {
      recordBook.add(
        GapRecord(targetMin: bed, actualMin: actualMin, recordedAt: _now),
      );
      timerEnd = null; // 진행 중인 타이머를 끝낸다
      choosingReason = false;
      reason = null;
      notice = null;
    });
    _save();
  }

  // 내역의 "삭제" → 확인 창에서 "지우기"만 고른 한 건을 지운다 (R3)
  Future<void> _confirmDelete(GapRecord record) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: const Text('이 기록을 지울까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('지우기'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => recordBook.remove(record.id));
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final end = timerEnd;
    final Widget body;
    var showTabs = true;
    if (tab == 1) {
      body = _historyView();
    } else if (tab == 2) {
      body = _statsView();
    } else if (end == null) {
      body = _todayView();
    } else if (_now.isBefore(end)) {
      body = _timerView(end);
    } else {
      // 시간 종료와 이유 화면은 탭 없이 전체 화면으로 (시안 3·4)
      showTabs = false;
      body = choosingReason ? _reasonView() : _timeUpView(end);
    }

    return Scaffold(
      bottomNavigationBar: showTabs
          ? _TabBar(
              selected: tab,
              onSelect: (i) => setState(() {
                tab = i;
                notice = null;
              }),
            )
          : null,
      body: SafeArea(
        child: Center(
          // 넓은 화면(Chrome)에서도 휴대폰처럼 한 줄 폭으로 보이게 한다.
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: body,
          ),
        ),
      ),
    );
  }

  // ----- R1·R5 오늘 -----
  Widget _todayView() {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final b = bedtime;
    final untilBed = _untilBed;
    final latest = recordBook.count == 0 ? null : recordBook.items.first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        _Header(title: '오늘', subtitle: guide),
        if (latest != null) ...[
          _ResultBanner(record: latest),
          const SizedBox(height: 12),
        ],
        _Panel(
          onTap: _selectBedtime,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('약속한 취침 시각', style: text.bodyLarge)),
                  Text(
                    b == null ? '선택 안 함' : formatHm(b.hour, b.minute),
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: b == null ? scheme.outline : scheme.primary,
                    ),
                  ),
                ],
              ),
              if (untilBed != null) ...[
                const SizedBox(height: 8),
                Text(
                  '지금 ${formatHm(_now.hour, _now.minute)} · ${untilBedText(untilBed)}',
                  style: text.bodyMedium?.copyWith(
                    color: untilBed < 0 ? scheme.error : null,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('폰을 더 본다면',
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        _ChoiceGrid(untilBed: untilBed, onPick: _start),
        const SizedBox(height: 12),
        _NoticeText(notice),
        _PrimaryButton(label: '이제 잘게요', onPressed: _goToSleep),
      ],
    );
  }

  // ----- R3 내역 -----
  Widget _historyView() {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final items = recordBook.items;
    final keptCount = items.where((r) => r.kept).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        const _Header(title: '내역', subtitle: '잠자리에 든 기록을 모아 봐요'),
        _Panel(
          child: Row(
            children: [
              Expanded(child: _CountCell(value: '$keptCount건', label: '지킴')),
              Expanded(
                child: _CountCell(
                    value: '${items.length - keptCount}건', label: '늦음'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('기록 목록 · ${recordBook.count}건',
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        if (items.isEmpty)
          const _Panel(child: Center(child: Text('아직 기록이 없어요')))
        else
          for (final r in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _Panel(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${r.dateText} · 목표 ${r.targetText} · 실제 ${r.actualText}',
                            style: text.bodySmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            r.message,
                            style: text.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: r.kept ? scheme.primary : scheme.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _confirmDelete(r),
                      child: const Text('삭제'),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  // ----- R9 통계 (3단계에서 채움) -----
  Widget _statsView() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: const [
        _Header(title: '통계', subtitle: '기록이 쌓이면 나아지는지 보여 줘요'),
        _Panel(child: Center(child: Text('통계는 준비 중이에요'))),
      ],
    );
  }

  // ----- R6 타이머 진행 -----
  Widget _timerView(DateTime end) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final left = end.difference(_now);
    final seconds = (left.inMilliseconds / 1000).ceil();
    // 끝나는 시각 기준의 취침까지 (초 단위로 줄어드는 남은 시간과 무관하게 고정)
    final atEnd = minutesUntilBed(_bedMin!, toMinutes(end.hour, end.minute));

    return _FixedLayout(
      header: _Header(
        title: '폰 보는 중',
        subtitle:
            '$timerMinutes분 선택 · ${formatHm(end.hour, end.minute)}에 끝나요',
      ),
      body: Column(
        children: [
          const SizedBox(height: 24),
          Text(
            '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
            style: text.displayLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text('남은 시간', style: text.bodyMedium),
          const SizedBox(height: 24),
          _Panel(
            child: Text(
              afterTimerText(atEnd, 0),
              style: text.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: atEnd < 0 ? scheme.error : null,
              ),
            ),
          ),
        ],
      ),
      buttons: Row(
        children: [
          Expanded(
            child: _SecondaryButton(label: '그만 보기', onPressed: _stopWatching),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _PrimaryButton(label: '이제 잘게요', onPressed: _goToSleep),
          ),
        ],
      ),
    );
  }

  // ----- R7 시간 종료 -----
  Widget _timeUpView(DateTime end) {
    final text = Theme.of(context).textTheme;
    final untilBed = _untilBed!;

    return _FixedLayout(
      header: const SizedBox(height: 24),
      body: Column(
        children: [
          Text(
            '약속한 시간이 지났어요.\n정말 더 필요한가요?',
            textAlign: TextAlign.center,
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 24),
          _Panel(
            child: Column(
              children: [
                Text('종료 후 ${_now.difference(end).inMinutes}분 지남',
                    style: text.bodySmall),
                const SizedBox(height: 4),
                Text(
                  untilBedText(untilBed),
                  style: text.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color:
                        untilBed < 0 ? Theme.of(context).colorScheme.error : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      buttons: Column(
        children: [
          _PrimaryButton(label: '이제 잘게요', onPressed: _goToSleep),
          const SizedBox(height: 10),
          _SecondaryButton(
            label: '필요해요',
            onPressed: () => setState(() {
              choosingReason = true;
              reason = null;
              notice = null;
            }),
          ),
        ],
      ),
    );
  }

  // ----- R8 더 필요한 이유 -----
  Widget _reasonView() {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final untilBed = _untilBed!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        const _Header(title: '더 필요한 이유', subtitle: '이유를 골라야 시작할 수 있어요'),
        Row(
          children: [
            for (final r in ExtraReason.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: r == reason
                      ? _PrimaryButton(
                          label: r.label,
                          onPressed: () => setState(() => reason = r),
                        )
                      : _SecondaryButton(
                          label: r.label,
                          onPressed: () => setState(() {
                            reason = r;
                            notice = null;
                          }),
                        ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('지금 ${formatHm(_now.hour, _now.minute)}',
                  style: text.bodySmall),
              Text(
                untilBedText(untilBed),
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: untilBed < 0 ? scheme.error : null,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('얼마나 더 볼까요?',
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        _ChoiceGrid(untilBed: untilBed, onPick: _start),
        const SizedBox(height: 12),
        _NoticeText(notice),
        _PrimaryButton(label: '이제 잘게요', onPressed: _goToSleep),
        const SizedBox(height: 10),
        _SecondaryButton(
          label: '뒤로',
          // 아무것도 저장하지 않고 시간 종료 화면으로 (PRD v21)
          onPressed: () => setState(() {
            choosingReason = false;
            reason = null;
            notice = null;
          }),
        ),
      ],
    );
  }
}

/// 취침 기록 확인 (R2). "기록하기"는 잠자리에 드는 시각(분)을, "취소"는 null을 돌려준다.
class RecordConfirmPage extends StatefulWidget {
  const RecordConfirmPage({
    super.key,
    required this.bedMin,
    required this.initialActualMin,
    required this.timePicker,
  });

  final int bedMin;
  final int initialActualMin;
  final TimePicker timePicker;

  @override
  State<RecordConfirmPage> createState() => _RecordConfirmPageState();
}

class _RecordConfirmPageState extends State<RecordConfirmPage> {
  late int actualMin = widget.initialActualMin;

  Future<void> _edit() async {
    final picked = await widget.timePicker(
      context,
      TimeOfDay(hour: actualMin ~/ 60, minute: actualMin % 60),
      '잠자리에 드는 시각 선택',
    );
    if (picked == null || !mounted) return;
    setState(() => actualMin = toMinutes(picked.hour, picked.minute));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final preview = GapRecord(targetMin: widget.bedMin, actualMin: actualMin);
    final valueStyle = text.headlineSmall
        ?.copyWith(fontWeight: FontWeight.w700, color: scheme.primary);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: _FixedLayout(
              header: const _Header(
                title: '오늘 기록',
                subtitle: '잠자리에 드는 시각을 확인해 주세요',
              ),
              body: Column(
                children: [
                  _Panel(
                    child: Row(
                      children: [
                        Expanded(
                            child: Text('약속한 취침 시각', style: text.bodyLarge)),
                        Text(preview.targetText, style: valueStyle),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  _Panel(
                    onTap: _edit,
                    child: Row(
                      children: [
                        Expanded(
                            child: Text('잠자리에 드는 시각', style: text.bodyLarge)),
                        Text(preview.actualText, style: valueStyle),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('지금 시각을 채웠어요. 눌러서 고칠 수 있어요',
                      style: text.bodySmall),
                  const SizedBox(height: 16),
                  _ResultBanner(record: preview),
                ],
              ),
              buttons: Column(
                children: [
                  _PrimaryButton(
                    label: '기록하기',
                    onPressed: () => Navigator.pop(context, actualMin),
                  ),
                  const SizedBox(height: 10),
                  _SecondaryButton(
                    label: '취소',
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ----- 화면 조각 -----

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(subtitle,
              style: text.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// 위에 제목, 가운데 내용, 아래에 버튼을 두는 고정 배치 (R2·R6·R7)
class _FixedLayout extends StatelessWidget {
  const _FixedLayout({
    required this.header,
    required this.body,
    required this.buttons,
  });

  final Widget header;
  final Widget body;
  final Widget buttons;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          Expanded(child: SingleChildScrollView(child: body)),
          const SizedBox(height: 12),
          buttons,
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(18), child: child),
      ),
    );
  }
}

/// 마지막 기록 결과. 늦으면 빨강 계열, 지켰으면 남색 계열 (글자로도 구분)
class _ResultBanner extends StatelessWidget {
  const _ResultBanner({required this.record});

  final GapRecord record;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLate = record.gapMin > 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: isLate ? scheme.errorContainer : scheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        record.message,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: isLate ? scheme.error : scheme.primary,
            ),
      ),
    );
  }
}

/// 15·30·45·60분 선택지. 취침 시각이 있으면 선택지마다 취침 영향을 보여 준다 (R5)
class _ChoiceGrid extends StatelessWidget {
  const _ChoiceGrid({required this.untilBed, required this.onPick});

  final int? untilBed;
  final void Function(int minutes) onPick;

  @override
  Widget build(BuildContext context) {
    final bed = untilBed;
    return Column(
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.2,
          children: [
            for (final m in timerChoices)
              _ChoiceCard(
                minutes: m,
                detail: bed == null ? null : afterTimerText(bed, m),
                exceeds: bed != null && exceedsBed(bed, m),
                onTap: () => onPick(m),
              ),
          ],
        ),
        // 시연·확인용. 개발용 빌드에만 보인다 (5-2)
        if (kDebugMode)
          TextButton(onPressed: () => onPick(1), child: const Text('시험용 1분')),
      ],
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.minutes,
    required this.detail,
    required this.exceeds,
    required this.onTap,
  });

  final int minutes;
  final String? detail;
  final bool exceeds;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = exceeds ? scheme.error : scheme.primary;
    final d = detail;
    return Material(
      color: exceeds ? scheme.errorContainer.withValues(alpha: 0.5) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$minutes분',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800, color: color)),
              if (d != null)
                Text(d,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: exceeds ? scheme.error : null,
                        fontWeight: exceeds ? FontWeight.w700 : null)),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountCell extends StatelessWidget {
  const _CountCell({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(value,
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        Text(label, style: text.bodySmall),
      ],
    );
  }
}

/// 하단 탭. 아이콘 없이 글자와 위쪽 막대로 고른 탭을 표시한다 (5-2)
class _TabBar extends StatelessWidget {
  const _TabBar({required this.selected, required this.onSelect});

  static const labels = ['오늘', '내역', '통계'];

  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Semantics(
                  selected: i == selected,
                  button: true,
                  child: InkWell(
                    onTap: () => onSelect(i),
                    child: Container(
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            width: 3,
                            color: i == selected
                                ? scheme.primary
                                : Colors.transparent,
                          ),
                        ),
                      ),
                      child: Text(
                        labels[i],
                        style: TextStyle(
                          fontWeight:
                              i == selected ? FontWeight.w800 : FontWeight.w400,
                          color: i == selected
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NoticeText extends StatelessWidget {
  const _NoticeText(this.notice);

  final String? notice;

  @override
  Widget build(BuildContext context) {
    final n = notice;
    if (n == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(n,
          textAlign: TextAlign.center,
          style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontWeight: FontWeight.w600)),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(label),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(label),
    );
  }
}
