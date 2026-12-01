// Records a feature's progress in .workflow/state.md and verifies it from
// the file alone, so a new process or session can prove the flow ran.
//
//   dart run tool/workflow.dart start "<feature>"
//   dart run tool/workflow.dart implemented
//   dart run tool/workflow.dart test
//   dart run tool/workflow.dart verify
import 'dart:io';

final _stateFile = File('.workflow/state.md');

/// Which step may come right before each step.
const _allowedPrevious = {
  'implemented': {'requested', 'implemented', 'tested'},
  'tested': {'implemented', 'tested'},
};

const _titlePrefix = '# 워크플로우 상태: ';

/// One saved step: its name plus `- key: value` fields.
typedef _Step = ({String name, Map<String, String> fields});

typedef _State = ({String feature, List<_Step> steps});

Future<void> main(List<String> args) async {
  try {
    await _run(args);
  } on StateError catch (e) {
    stderr.writeln(e.message);
    exitCode = 1;
  }
}

Future<void> _run(List<String> args) async {
  switch (args.isEmpty ? '' : args.first) {
    case 'start':
      _save((feature: args.skip(1).join(' '), steps: [_step('requested')]));
      stdout.writeln('요청 상태를 저장했습니다.');
    case 'implemented':
      _append('implemented', {'sourcesModifiedAt': _latestSourceChange()});
    case 'test':
      exitCode = await _runTests();
    case 'verify':
      exitCode = _verify();
    default:
      stderr.writeln(
        'usage: dart run tool/workflow.dart '
        'start <feature> | implemented | test | verify',
      );
      exitCode = 64;
  }
}

_Step _step(String name, [Map<String, String> extra = const {}]) =>
    (name: name, fields: {'at': DateTime.now().toIso8601String(), ...extra});

/// Reads the md file: a title line with the feature name, then per step a
/// `## <name>` heading followed by `- key: value` lines.
_State _load() {
  if (!_stateFile.existsSync()) {
    throw StateError('상태 파일이 없습니다. 먼저 start를 실행하세요.');
  }
  var feature = '';
  final steps = <_Step>[];
  for (final line in _stateFile.readAsLinesSync()) {
    if (line.startsWith(_titlePrefix)) {
      feature = line.substring(_titlePrefix.length);
    } else if (line.startsWith('## ')) {
      steps.add((name: line.substring(3), fields: {}));
    } else if (line.startsWith('- ') && steps.isNotEmpty) {
      final colon = line.indexOf(': ');
      steps.last.fields[line.substring(2, colon)] = line.substring(colon + 2);
    }
  }
  if (steps.isEmpty) {
    throw StateError('상태 파일에 기록된 단계가 없습니다. start를 다시 실행하세요.');
  }
  return (feature: feature, steps: steps);
}

void _save(_State state) {
  final out = StringBuffer('$_titlePrefix${state.feature}\n');
  for (final step in state.steps) {
    out.write('\n## ${step.name}\n');
    step.fields.forEach((key, value) => out.write('- $key: $value\n'));
  }
  _stateFile.parent.createSync(recursive: true);
  _stateFile.writeAsStringSync(out.toString());
}

/// Appends a step only if the saved previous step allows it.
void _append(String name, [Map<String, String> extra = const {}]) {
  final state = _load();
  final previous = state.steps.last.name;
  if (!_allowedPrevious[name]!.contains(previous)) {
    throw StateError("'$previous' 다음에는 '$name'을(를) 기록할 수 없습니다.");
  }
  state.steps.add(_step(name, extra));
  _save(state);
  stdout.writeln("'$name' 상태를 저장했습니다.");
}

/// The newest modification time of any Dart file under lib/ and test/.
String _latestSourceChange() {
  final times = [
    for (final dir in ['lib', 'test'])
      for (final entity in Directory(dir).listSync(recursive: true))
        if (entity is File && entity.path.endsWith('.dart'))
          entity.lastModifiedSync(),
  ]..sort();
  return times.last.toIso8601String();
}

Future<int> _runTests() async {
  _append('tested'); // Fails early if the previous step is wrong.
  final state = _load();
  final result = await Process.run('flutter', ['test']);
  stdout.write(result.stdout);
  stderr.write(result.stderr);

  // The last progress line looks like `00:01 +5 -1: Some tests failed.`
  final line = RegExp(
    r'\+(\d+)(?: -(\d+))?: (?:All tests passed|Some tests failed)',
  ).allMatches(result.stdout as String).lastOrNull;
  state.steps.last.fields
    ..['exitCode'] = '${result.exitCode}'
    ..['passed'] = line?.group(1) ?? '0'
    ..['failed'] = line?.group(2) ?? '0'
    ..['sourcesModifiedAt'] = _latestSourceChange();
  _save(state);
  stdout.writeln('테스트 결과를 저장했습니다.');
  return result.exitCode;
}

/// Checks the saved state only; nothing from earlier runs is kept in memory.
int _verify() {
  final state = _load();
  final names = [for (final step in state.steps) step.name];
  final last = state.steps.last;
  final problems = <String>[];

  if (names.first != 'requested' || !names.contains('implemented')) {
    problems.add('requested → implemented 순서가 기록되지 않았습니다.');
  }
  if (last.name != 'tested') {
    problems.add("마지막 상태가 'tested'가 아닙니다 (${last.name}).");
  } else {
    final fields = last.fields;
    if (fields['exitCode'] != '0' || fields['failed'] != '0') {
      problems.add('저장된 테스트 결과가 실패입니다.');
    }
    if (fields['passed'] == '0') {
      problems.add('통과한 테스트가 하나도 없습니다.');
    }
    if (fields['sourcesModifiedAt'] != _latestSourceChange()) {
      problems.add('테스트 이후 코드가 바뀌었습니다. test를 다시 실행하세요.');
    }
  }

  if (problems.isEmpty) {
    stdout.writeln(
      "검증 통과: '${state.feature}' 처리됨 (통과 ${last.fields['passed']}개).",
    );
    return 0;
  }
  problems.forEach(stderr.writeln);
  return 1;
}
