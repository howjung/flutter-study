import 'dart:async';
import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bedtime.dart';
import 'gap_record.dart';
import 'stats.dart';
import 'theme.dart';
import 'time_gap.dart';
import 'time_wheel_sheet.dart';

// 럴타임(LullTime, 이전 가칭 약속 시각 기록) — PRD v22
// 1단계: 취침 시각, 남은 시간, 15·30·45·60분 타이머(R5·R6), 시간 종료(R7), 더 보기 이유(R8),
//        "이제 잘게요" → 기록 확인(R2)
// 2단계: 하단 탭(오늘·내역·통계), 기록·취침 시각·진행 중인 타이머 저장, 내역과 한 건 삭제(R3)
// 3단계: 오늘 탭 최근 기록 요약(R1), 통계와 막대그래프(R9)
// 하지 않는 것: 시간선(시안의 가로 막대), 알림(v23 후속)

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
      title: '럴타임',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _AppScrollBehavior(),
      theme: buildAppTheme(),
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
  static const String guide = '오늘 밤, 몇 시에 잘까요?';
  static const String bedFirst = '잘 시각을 먼저 정해 주세요';
  static const String reasonFirst = '이유를 먼저 골라 주세요';
  static const String storeKey = 'promise_time_state';
  static const String onboardedKey = 'promise_time_onboarded';

  int tab = 0; // 0 오늘, 1 내역, 2 통계
  TimeOfDay? bedtime;
  TimeOfDay? wake; // 일어날 시각. 한 번 정하면 남고, 바뀌는 날만 고친다
  late bool onboarding = !widget.prefs.containsKey(onboardedKey);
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
    final w = json['wake'] as int?;
    bedtime = bed == null ? null : TimeOfDay(hour: bed ~/ 60, minute: bed % 60);
    wake = w == null ? null : TimeOfDay(hour: w ~/ 60, minute: w % 60);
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
        'wake': wake == null ? null : toMinutes(wake!.hour, wake!.minute),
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

  /// 지금 자면 잘 수 있는 분. 일어날 시각이 없으면 null.
  int? get _sleepNow {
    final w = wake;
    return w == null
        ? null
        : sleepMinutes(_nowMin, toMinutes(w.hour, w.minute));
  }

  Future<void> _selectWake() async {
    final picked = await widget.timePicker(
      context,
      wake,
      '내일 일어날 시각',
      kind: TimeKind.wake,
    );
    if (picked == null || !mounted) return;
    setState(() => wake = picked);
    _save();
  }

  void _finishOnboarding() {
    widget.prefs.setBool(onboardedKey, true);
    setState(() => onboarding = false);
  }

  /// 지금부터 취침까지 남은 분. 취침 시각이 없으면 null.
  int? get _untilBed {
    final bed = _bedMin;
    return bed == null ? null : minutesUntilBed(bed, _nowMin);
  }

  Future<void> _selectBedtime() async {
    final w = wake;
    final rec = w == null
        ? null
        : recommendedBedMin(toMinutes(w.hour, w.minute));
    final picked = await widget.timePicker(
      context,
      // 아직 안 정했으면 7시간 반 잘 수 있는 시각에서 시작한다
      bedtime ??
          (rec == null ? null : TimeOfDay(hour: rec ~/ 60, minute: rec % 60)),
      '오늘 잘 시각',
      kind: TimeKind.bedtime,
    );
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
        fullscreenDialog: true, // 아래에서 올라오는 확인 화면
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

  /// 오늘 밤 이미 기록했는가.
  /// shortcut: 날짜 대신 "마지막 기록이 12시간 안"으로 판단함, 날짜 입력을 넣으면 날짜로 바꿀 것
  bool get _recordedTonight {
    if (recordBook.count == 0) return false;
    final at = recordBook.items.first.recordedAt;
    return at != null && _now.difference(at) < const Duration(hours: 12);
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
    final String view; // 화면이 바뀔 때만 전환 애니메이션을 하려는 이름
    var showTabs = true;
    if (onboarding) {
      body = _OnboardingView(onStart: _finishOnboarding);
      view = 'onboarding';
      showTabs = false;
    } else if (tab == 1) {
      body = _historyView();
      view = 'history';
    } else if (tab == 2) {
      body = _statsView();
      view = 'stats';
    } else if (end == null) {
      body = _todayView();
      view = 'today';
    } else if (_now.isBefore(end)) {
      body = _timerView(end);
      view = 'timer';
    } else {
      // 시간 종료와 이유 화면은 탭 없이 전체 화면으로 (시안 3·4)
      showTabs = false;
      body = choosingReason ? _reasonView() : _timeUpView(end);
      view = choosingReason ? 'reason' : 'timeup';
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
            child: AnimatedSwitcher(
              duration: AppMotion.of(context, AppMotion.page),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, 0.02),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: KeyedSubtree(key: ValueKey(view), child: body),
            ),
          ),
        ),
      ),
    );
  }

  // ----- R1·R5 오늘 -----
  Widget _todayView() {
    final text = Theme.of(context).textTheme;
    final b = bedtime;
    final untilBed = _untilBed;
    final latest = recordBook.count == 0 ? null : recordBook.items.first;
    final rec = untilBed == null ? null : recommendedChoice(untilBed);
    // 오늘 밤 이미 잠자리에 들었으면 더 볼 시간 고르기와 "이제 잘게요"를 숨긴다 (v28)
    final done = _recordedTonight;

    // "이제 잘게요"는 스크롤과 상관없이 늘 아래에 보이게 고정한다.
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            children: [
              _Header(title: '오늘', subtitle: guide),
              if (b == null || untilBed == null)
                _SetBedtimeCard(onTap: _selectBedtime)
              else if (_recordedTonight && latest != null)
                _DoneHero(
                  record: latest,
                  previous: recordBook.count > 1 ? recordBook.items[1] : null,
                )
              else
                _BedtimeHero(
                  bedText: formatHm(b.hour, b.minute),
                  nowText: formatHm(_now.hour, _now.minute),
                  untilBed: untilBed,
                  onTap: _selectBedtime,
                ),
              if (!_recordedTonight) ...[
                const SizedBox(height: AppSpace.sm),
                _WakeRow(wake: wake, sleepNow: _sleepNow, onTap: _selectWake),
              ],
              if (done) ...[
                const SizedBox(height: AppSpace.md),
                Text(
                  '다시 기록하려면 내역에서 지우고 다시 해요',
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
              ] else ...[
                const SizedBox(height: AppSpace.xl),
                Text('조금만 더 볼까요?', style: text.titleMedium),
                const SizedBox(height: AppSpace.xs),
                _ChoiceAdvice(hasBed: b != null, recommended: rec),
                const SizedBox(height: AppSpace.md),
                // 잘 시각을 정하기 전에는 흐리게 (눌러도 안내만 나온다, R4)
                _Dimmed(
                  dimmed: b == null,
                  child: _ChoiceGrid(
                    untilBed: untilBed,
                    sleepNow: _sleepNow,
                    recommended: rec,
                    onPick: _start,
                  ),
                ),
              ],
              if (latest != null) ...[
                const SizedBox(height: 16),
                _RecentSummary(
                  stats: RecordStats(recordBook.items),
                  // 오늘 밤 기록했으면 맨 위 카드에 이미 보이므로 겹쳐 보여 주지 않는다
                  latest: done ? null : latest,
                ),
              ],
            ],
          ),
        ),
        if (!done)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              children: [
                _NoticeText(notice),
                _Dimmed(
                  dimmed: b == null,
                  child: _PrimaryButton(label: '이제 잘게요', onPressed: _goToSleep),
                ),
              ],
            ),
          ),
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
              Expanded(
                child: _CountCell(value: '$keptCount건', label: '지킴'),
              ),
              Expanded(
                child: _CountCell(
                  value: '${items.length - keptCount}건',
                  label: '늦음',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          '기록 목록 · ${recordBook.count}건',
          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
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

  // ----- R9 통계 -----
  Widget _statsView() {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final stats = RecordStats(recordBook.items);
    const header = _Header(title: '통계', subtitle: '기록이 쌓이면 나아지는지 보여 줘요');

    if (stats.total == 0) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          header,
          const _Panel(child: Center(child: Text('아직 기록이 없어요'))),
          const SizedBox(height: 12),
          _PrimaryButton(
            label: '오늘 기록하러 가기',
            onPressed: () => setState(() => tab = 0),
          ),
        ],
      );
    }

    final extraTotal = extraCounts.values.fold(0, (a, b) => a + b);
    final avg = stats.averageLate;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        header,
        _HighlightCard(
          caption: '최근 ${stats.recent.length}건 중',
          headline: '${stats.recentLate}건이 늦었어요',
        ),
        const SizedBox(height: 12),
        _Panel(
          child: Row(
            children: [
              Expanded(
                child: _CountCell(
                  value: '${stats.keptPercent}%',
                  label: '지킨 비율',
                ),
              ),
              Expanded(
                child: _CountCell(value: '${stats.lateCount}번', label: '늦은 횟수'),
              ),
              Expanded(
                child: _CountCell(
                  value: avg == null ? '없음' : formatDuration(avg),
                  label: '늦을 때 평균',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('최근 $recentCount건 · 숫자는 분 · 선 위는 늦음, 아래는 일찍', style: text.bodySmall),
              const SizedBox(height: 12),
              _GapBars(stats: stats),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Panel(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '시간이 끝난 뒤 더 본 횟수',
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '$extraTotal번',
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // 0번인 이유도 보여 준다 (PRD v21)
              for (final r in ExtraReason.values)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(width: 48, child: Text(r.label)),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: extraTotal == 0
                              ? 0
                              : extraCounts[r]! / extraTotal,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(4),
                          backgroundColor: scheme.surfaceContainerHighest,
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text(
                          '${extraCounts[r]}번',
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '12시간 넘게 늦으면 정확하지 않아요',
          textAlign: TextAlign.center,
          style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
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
            '${formatDuration(timerMinutes)} · ${formatHm(end.hour, end.minute)}에 끝나요',
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),
          SizedBox.square(
            dimension: 240,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: seconds / (timerMinutes * 60),
                  strokeWidth: 16,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                      style: text.displayMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text('남은 시간', style: text.bodyMedium),
                  ],
                ),
              ],
            ),
          ),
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
          const SizedBox(height: 16),
          // 웹에는 알림이 없으므로 솔직하게 알린다 (v23 알림은 후속 작업)
          Text(
            '끝나도 알림은 없어요. 다 보면 앱을 다시 열어 주세요.\n앱을 열면 끝났는지 알려 드려요',
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
      buttons: Row(
        children: [
          Expanded(
            child: _SecondaryButton(label: '타이머 끄기', onPressed: _stopWatching),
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
            '${formatDuration(timerMinutes)}이 끝났어요.\n이제 자는 게 좋아요',
            textAlign: TextAlign.center,
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 24),
          _Panel(
            child: Column(
              children: [
                Text(
                  '종료 후 ${formatDuration(_now.difference(end).inMinutes)} 지남',
                  style: text.bodySmall,
                ),
                const SizedBox(height: 12),
                _UntilBed(untilBed: untilBed, center: true),
              ],
            ),
          ),
        ],
      ),
      buttons: Column(
        children: [
          _PrimaryButton(label: '이제 잘게요', onPressed: _goToSleep),
          const SizedBox(height: AppSpace.xs),
          // 앱은 자는 쪽을 권하므로 더 보기는 글자 버튼으로 작게
          TextButton(
            child: const Text('조금만 더 볼게요'),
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
    final untilBed = _untilBed!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        const _Header(title: '왜 더 보고 싶나요?', subtitle: '이유를 고르면 시간을 정할 수 있어요'),
        Row(
          children: [
            for (final r in ExtraReason.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _SelectChip(
                    label: r.label,
                    selected: r == reason,
                    onTap: () => setState(() {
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
              Text(
                '지금 ${formatHm(_now.hour, _now.minute)}',
                style: text.bodySmall,
              ),
              const SizedBox(height: 8),
              _UntilBed(untilBed: untilBed),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          '얼마나 더 볼까요?',
          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        _ChoiceAdvice(hasBed: true, recommended: recommendedChoice(untilBed)),
        const SizedBox(height: AppSpace.md),
        _ChoiceGrid(
          untilBed: untilBed,
          sleepNow: _sleepNow,
          recommended: recommendedChoice(untilBed),
          onPick: _start,
        ),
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
      '잠자리에 든 시각',
    );
    if (picked == null || !mounted) return;
    setState(() => actualMin = toMinutes(picked.hour, picked.minute));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final preview = GapRecord(targetMin: widget.bedMin, actualMin: actualMin);
    final valueStyle = text.headlineSmall?.copyWith(
      fontWeight: FontWeight.w700,
      color: scheme.primary,
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: _FixedLayout(
              header: const _Header(
                title: '오늘 밤 기록',
                subtitle: '잠자리에 든 시각이 맞는지 확인해 주세요',
              ),
              body: Column(
                children: [
                  _Panel(
                    child: Row(
                      children: [
                        Expanded(child: Text('오늘 잘 시각', style: text.bodyLarge)),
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
                          child: Text('잠자리에 든 시각', style: text.bodyLarge),
                        ),
                        Text(preview.actualText, style: valueStyle),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('지금 시각으로 채웠어요. 누르면 고칠 수 있어요', style: text.bodySmall),
                  const SizedBox(height: 16),
                  _ResultBanner(record: preview),
                  const SizedBox(height: AppSpace.md),
                  Text("아래 '이대로 기록할게요'를 눌러야 저장돼요", style: text.bodySmall),
                ],
              ),
              buttons: Column(
                children: [
                  _PrimaryButton(
                    label: '이대로 기록할게요',
                    onPressed: () => Navigator.pop(context, actualMin),
                  ),
                  const SizedBox(height: 10),
                  _SecondaryButton(
                    label: '아직 안 잘래요',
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
      padding: const EdgeInsets.only(bottom: AppSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.headlineMedium),
          const SizedBox(height: AppSpace.xs),
          Text(
            subtitle,
            style: text.bodyMedium?.copyWith(color: AppColors.muted),
          ),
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
    // 그림자 대신 1px 테두리로 바탕과 구분한다 (MASTER.md)
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity, // 가운데 정렬된 화면에서도 카드는 폭을 채운다
          padding: const EdgeInsets.all(AppSpace.page),
          child: child,
        ),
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
        color: isLate
            ? scheme.errorContainer
            : scheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.card),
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
  const _ChoiceGrid({
    required this.untilBed,
    required this.sleepNow,
    required this.recommended,
    required this.onPick,
  });

  final int? recommended; // "추천" 표시할 선택지
  final int? untilBed;
  final int? sleepNow; // 지금 자면 잘 수 있는 분 (일어날 시각이 없으면 null)
  final void Function(int minutes) onPick;

  @override
  Widget build(BuildContext context) {
    final bed = untilBed;
    final sleep = sleepNow;
    return Column(
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: sleep == null ? 2.2 : 1.8,
          children: [
            for (final m in timerChoices)
              _ChoiceCard(
                minutes: m,
                detail: bed == null ? null : afterTimerText(bed, m),
                exceeds: bed != null && exceedsBed(bed, m),
                sleep: sleep == null ? null : sleepText((sleep - m) % 1440),
                recommended: m == recommended,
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

class _ChoiceCard extends StatefulWidget {
  const _ChoiceCard({
    required this.minutes,
    required this.detail,
    required this.exceeds,
    required this.sleep,
    required this.recommended,
    required this.onTap,
  });

  final bool recommended;

  final int minutes;
  final String? detail;
  final bool exceeds;
  final String? sleep;
  final VoidCallback onTap;

  @override
  State<_ChoiceCard> createState() => _ChoiceCardState();
}

class _ChoiceCardState extends State<_ChoiceCard> {
  bool pressed = false; // 누르는 동안 살짝 작아지는 피드백

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final exceeds = widget.exceeds;
    final minutes = widget.minutes;
    final color = exceeds ? scheme.error : scheme.primary;
    final d = widget.detail;
    return AnimatedScale(
      scale: pressed ? 0.96 : 1,
      duration: AppMotion.of(context, AppMotion.press),
      child: Material(
        color: exceeds ? AppColors.lateContainer : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(
            color: exceeds ? AppColors.lateBorder : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (v) => setState(() => pressed = v),
          child: Stack(
            children: [
              if (widget.recommended)
                const Positioned(top: 8, right: 8, child: _Badge('추천')),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$minutes분',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800, color: color),
                    ),
                    if (d != null)
                      Text(
                        d,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: exceeds ? scheme.error : null,
                          fontWeight: exceeds ? FontWeight.w700 : null,
                        ),
                      ),
                    if (widget.sleep != null)
                      Text(
                        '보고 나면 ${widget.sleep}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 남색 바탕의 강조 카드 (오늘 탭 요약, 통계 결론)
class _HighlightCard extends StatelessWidget {
  const _HighlightCard({required this.caption, required this.headline});

  final String caption;
  final String headline;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.night,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            caption,
            style: text.bodySmall?.copyWith(color: AppColors.onNight),
          ),
          const SizedBox(height: 4),
          Text(
            headline,
            style: text.headlineSmall?.copyWith(
              color: AppColors.onNight,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// 오늘 탭 맨 위: 잘 시간까지 남은 시간을 가장 크게 보여 준다. 누르면 잘 시각을 고친다 (R1)
class _BedtimeHero extends StatelessWidget {
  const _BedtimeHero({
    required this.bedText,
    required this.nowText,
    required this.untilBed,
    required this.onTap,
  });

  final String bedText;
  final String nowText;
  final int untilBed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final passed = untilBed < 0;
    // 지났으면 빨강 바탕 + "지났어요" 글자로도 구분한다
    final bg = passed ? AppColors.lateContainer : AppColors.night;
    final fg = passed ? AppColors.foreground : AppColors.onNight;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(AppRadius.hero),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.bedtime_outlined, size: 18, color: fg),
                  const SizedBox(width: AppSpace.xs + 2),
                  Text(
                    passed ? '잘 시간이' : '잘 시간까지',
                    style: text.titleSmall?.copyWith(color: fg),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${formatDuration(untilBed.abs())} ${passed ? '지났어요' : '남았어요'}',
                style: text.displaySmall?.copyWith(
                  color: passed ? scheme.error : fg,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 16),
              Container(height: 1, color: fg.withValues(alpha: 0.2)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('오늘 잘 시각 ', style: text.bodyMedium?.copyWith(color: fg)),
                  Text(
                    bedText,
                    style: text.titleMedium?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '지금 $nowText · 바꾸기',
                    style: text.bodySmall?.copyWith(
                      color: fg.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 오늘 밤 기록을 마친 뒤 오늘 탭 맨 위 카드 (R1). 남은 시간 대신 방금 기록한 결과를 보여 준다.
class _DoneHero extends StatelessWidget {
  const _DoneHero({required this.record, required this.previous});

  final GapRecord record;
  final GapRecord? previous;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final late = record.gapMin > 0;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.hero),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: null, // 기록 뒤에는 잘 시각을 바꾸지 않는다 (v28)
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('오늘 밤 기록을 마쳤어요', style: text.titleSmall),
              const SizedBox(height: 2),
              Text(
                record.message,
                style: text.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: late ? scheme.error : scheme.primary,
                ),
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                [
                  encouragement(record),
                  ?compareWithPrevious(record, previous),
                ].join(' · '),
                style: text.bodyMedium?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                tomorrowGoal(record),
                style: text.titleSmall?.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              Container(height: 1, color: scheme.outlineVariant),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '잘 시각 ${record.targetText} · 잠자리에 든 시각 ${record.actualText}',
                      style: text.bodyMedium,
                    ),
                  ),
                  Text(
                    '잘 자요',
                    style: text.titleSmall?.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 아직 쓸 수 없는 부분을 흐리게 보여 준다 (누르면 안내가 나오도록 터치는 막지 않는다)
class _Dimmed extends StatelessWidget {
  const _Dimmed({required this.dimmed, required this.child});

  final bool dimmed;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: dimmed ? 0.35 : 1,
    duration: AppMotion.of(context, AppMotion.indicator),
    child: child,
  );
}

/// 하나를 고르는 칩. 고르면 남색으로 채워지고 글자가 굵어진다 (R8 이유)
class _SelectChip extends StatelessWidget {
  const _SelectChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? scheme.primary : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 48,
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: selected ? scheme.onPrimary : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "잘 시간까지" + 크게 "N 남았어요" (지났으면 "잘 시간이" + 빨간 "N 지났어요"). R7·R8
class _UntilBed extends StatelessWidget {
  const _UntilBed({required this.untilBed, this.center = false});

  final int untilBed;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final passed = untilBed < 0;
    return Column(
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(passed ? '잘 시간이' : '잘 시간까지', style: text.bodyMedium),
        Text(
          '${formatDuration(untilBed.abs())} ${passed ? '지났어요' : '남았어요'}',
          style: text.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: passed ? Theme.of(context).colorScheme.error : null,
          ),
        ),
      ],
    );
  }
}

/// 잘 시각을 아직 정하지 않았을 때 오늘 탭 맨 위에 크게 보여 주는 안내
class _SetBedtimeCard extends StatelessWidget {
  const _SetBedtimeCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.hero),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '먼저 잘 시각을\n정해 주세요',
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '정해 두면 남은 시간과 더 볼 때의 영향을 보여 드려요',
                style: text.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.button),
                ),
                child: Text(
                  '잘 시각 정하기',
                  style: text.titleSmall?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 오늘 탭의 최근 기록 요약 + 마지막 기록 결과를 한 카드로 (R1, AC22)
/// 최근 7건의 지킴·늦음을 왼쪽(오래된 것)부터 보여 준다.
class _RecentSummary extends StatelessWidget {
  const _RecentSummary({required this.stats, required this.latest});

  final RecordStats stats;
  final GapRecord? latest;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final last = latest;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '최근 ${stats.recent.length}번 중 ${stats.recentKept}번 지켰어요',
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < recentCount; i++)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: i >= stats.recent.length
                          ? scheme.surfaceContainerHighest
                          : stats.recent[i].kept
                          ? scheme.primary
                          : scheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      i < stats.recent.length
                          ? (stats.recent[i].kept ? '지킴' : '늦음')
                          : '-',
                      key: ValueKey('summary-chip-$i'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: i >= stats.recent.length
                            ? scheme.outline
                            : stats.recent[i].kept
                            ? scheme.onPrimary
                            : scheme.error,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (last != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Text('지난 기록  ', style: text.bodySmall),
                Text(
                  last.message,
                  style: text.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: last.gapMin > 0 ? scheme.error : scheme.primary,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 최근 7건 막대그래프. 선 위는 늦음(빨강), 아래는 일찍(파랑), 0분은 선 위의 작은 표시.
/// 길이는 보이는 기록 중 가장 큰 차이에 비례한다 (5-2, AC20)
class _GapBars extends StatelessWidget {
  const _GapBars({required this.stats});

  static const double half = 90; // 선 위·아래 각각의 높이
  static const double maxBar = 66; // 숫자 표시 자리를 뺀 막대 최대 길이

  final RecordStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final max = stats.maxRecentGap;
    // 일찍 잔 기록의 막대 길이만큼만 선 아래 자리를 잡는다 (빈 여백 줄이기)
    final minGap = stats.recent.fold(0, (m, r) => r.gapMin < m ? r.gapMin : m);
    final below = minGap == 0 ? 8.0 : minGap.abs() / max * maxBar + 24;
    return SizedBox(
      height: half + below,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: half,
            child: Container(height: 1, color: scheme.outlineVariant),
          ),
          Row(
            children: [
              for (var i = 0; i < stats.recent.length; i++)
                Expanded(
                  child: _bar(stats.recent[i].gapMin, max, i, scheme, below),
                ),
              // 7건이 안 되면 빈 자리를 남겨 막대 폭을 일정하게 한다
              for (var i = stats.recent.length; i < recentCount; i++)
                const Expanded(child: SizedBox()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bar(int gap, int max, int index, ColorScheme scheme, double below) {
    final length = gap == 0 || max == 0 ? 3.0 : gap.abs() / max * maxBar;
    final bar = Container(
      key: ValueKey('bar-$index'),
      width: 22,
      height: length,
      decoration: BoxDecoration(
        color: gap > 0
            ? scheme.error
            : gap < 0
            ? scheme.primary
            : scheme.outline,
        borderRadius: BorderRadius.circular(4),
      ),
    );
    final label = Text(
      gap > 0 ? '+$gap' : '$gap',
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: gap > 0 ? scheme.error : scheme.primary,
      ),
    );
    return Column(
      children: [
        SizedBox(
          height: half,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: gap >= 0 ? [label, bar] : const [],
          ),
        ),
        SizedBox(
          height: below,
          child: Column(children: gap < 0 ? [bar, label] : const []),
        ),
      ],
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
        Text(
          value,
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        Text(label, style: text.bodySmall),
      ],
    );
  }
}

/// 하단 탭. 아이콘 없이 글자와 위쪽 막대로 고른 탭을 표시한다 (5-2)
class _TabBar extends StatelessWidget {
  const _TabBar({required this.selected, required this.onSelect});

  static const labels = ['오늘', '내역', '통계'];
  // 선 아이콘은 글자와 함께만 쓴다. 고른 탭은 채운 모양 (v29)
  static const icons = [
    (Icons.bedtime_outlined, Icons.bedtime),
    (Icons.list_alt_outlined, Icons.list_alt),
    (Icons.bar_chart_outlined, Icons.bar_chart),
  ];

  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant, width: 0.5),
        ),
      ),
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
                    hoverColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    child: SizedBox(
                      height: 64,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            i == selected ? icons[i].$2 : icons[i].$1,
                            size: 22,
                            color: i == selected
                                ? scheme.primary
                                : scheme.outline,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            labels[i],
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: i == selected
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: i == selected
                                  ? scheme.primary
                                  : scheme.outline,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // 고른 탭 아래의 짧은 막대 (색만이 아니라 도형으로도 표시)
                          AnimatedContainer(
                            duration: AppMotion.of(
                              context,
                              AppMotion.indicator,
                            ),
                            width: i == selected ? 20 : 0,
                            height: 3,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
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
      child: Text(
        n,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Theme.of(context).colorScheme.error,
          fontWeight: FontWeight.w600,
        ),
      ),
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
      child: Text(label), // 크기·모양은 테마(filledButtonTheme)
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
      child: Text(label), // 크기·모양은 테마(outlinedButtonTheme)
    );
  }
}

/// 일어날 시각과 "지금 자면 잘 수 있는 시간". 누르면 일어날 시각을 고친다.
class _WakeRow extends StatelessWidget {
  const _WakeRow({
    required this.wake,
    required this.sleepNow,
    required this.onTap,
  });

  final TimeOfDay? wake;
  final int? sleepNow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final w = wake;
    final sleep = sleepNow;
    return _Panel(
      onTap: onTap,
      child: w == null || sleep == null
          ? Row(
              children: [
                const Icon(
                  Icons.wb_sunny_outlined,
                  size: 20,
                  color: AppColors.muted,
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Text(
                    '일어날 시각을 정하면 잘 수 있는 시간을 알려 드려요',
                    style: text.bodyMedium?.copyWith(color: AppColors.muted),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Text(
                  '정하기',
                  style: text.titleSmall?.copyWith(color: AppColors.primary),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.wb_sunny_outlined,
                                size: 16,
                                color: AppColors.muted,
                              ),
                              const SizedBox(width: AppSpace.xs + 2),
                              Text('지금 자면', style: text.bodySmall),
                            ],
                          ),
                          Text(
                            sleepText(sleep),
                            style: text.titleMedium?.copyWith(
                              color: AppColors.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${formatHm(w.hour, w.minute)}에 일어나요 · 바꾸기',
                      style: text.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  '7시간 반 자려면 ${_hm(recommendedBedMin(toMinutes(w.hour, w.minute)))}에 자야 해요',
                  style: text.titleSmall?.copyWith(color: AppColors.primary),
                ),
              ],
            ),
    );
  }
}

/// 처음 한 번만 보는 사용법 (터닝의 STEP처럼 3단계)
class _OnboardingView extends StatelessWidget {
  const _OnboardingView({required this.onStart});

  final VoidCallback onStart;

  static const steps = [
    ('잘 시각을 정해요', '오늘 몇 시에 잘지 정하면 남은 시간을 계속 보여 드려요'),
    ('더 보고 싶으면 시간을 골라요', '15분, 30분처럼 고르기 전에 잘 시간에 주는 영향을 먼저 보여 드려요. 안 골라도 돼요'),
    ("잘 때 '이제 잘게요'를 눌러요", '잠자리에 든 시각을 기록하면 내역과 통계에서 나아지는지 볼 수 있어요'),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return _FixedLayout(
      header: const _Header(
        title: '이렇게 써요',
        subtitle: '잠들기 전 폰을 더 볼지, 영향을 보고 정하는 앱이에요',
      ),
      body: Column(
        children: [
          for (final (i, (title, body)) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.md),
              child: _Panel(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 단계 번호는 글자 + 동그라미 (아이콘 대신)
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.primaryContainer,
                      child: Text(
                        '${i + 1}',
                        style: text.titleSmall?.copyWith(
                          color: AppColors.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: text.titleMedium),
                          const SizedBox(height: AppSpace.xs),
                          Text(
                            body,
                            style: text.bodyMedium?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      buttons: _PrimaryButton(label: '시작하기', onPressed: onStart),
    );
  }
}

String _hm(int min) => formatHm(min ~/ 60, min % 60);

/// "조금만 더 볼까요?" 아래 앱의 권유. 추천 선택지가 없으면 자라고 권한다.
class _ChoiceAdvice extends StatelessWidget {
  const _ChoiceAdvice({required this.hasBed, required this.recommended});

  final bool hasBed;
  final int? recommended;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final rec = recommended;
    if (!hasBed) {
      return Text(
        "더 볼 때만 골라요. 바로 잘 거면 아래 '이제 잘게요'를 눌러요",
        style: text.bodySmall,
      );
    }
    if (rec == null) {
      return Text(
        "오늘은 더 보지 말고 자요. 지금 '이제 잘게요'를 눌러요",
        style: text.titleSmall?.copyWith(color: AppColors.late),
      );
    }
    return Text('더 본다면 $rec분까지 추천해요. 그보다 길면 늦게 자게 돼요', style: text.bodySmall);
  }
}

/// 작은 글자 표시 (예: "추천"). 색만이 아니라 글자로 구분한다.
class _Badge extends StatelessWidget {
  const _Badge(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: const ShapeDecoration(
      color: AppColors.primary,
      shape: StadiumBorder(),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: AppColors.onPrimary, fontWeight: FontWeight.w700),
    ),
  );
}
