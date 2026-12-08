# 13주차 · 교재 읽기와 적용 과제

- 앱: 약속 시각 기록 (`promise_time`, 현재 이름 럴타임·폴더 `lulltime`)
- 검사 사례: **AC5 — 시각을 비운 채 "기록"을 누르면 기록되지 않는다**
- 판정: **통과**

## 1. 테스트 범위와 AAA 순서

> 교재 《플러터 엔지니어링》이 없어 16.2~16.3절은 읽지 못했습니다.
> 이 절은 13주차 수업 장표 설명과 [Flutter 공식 문서 · 테스트 개요](https://docs.flutter.dev/testing/overview)를 바탕으로 정리했습니다.

### 테스트 범위

| 구분 | 확인하는 범위 | 신뢰도 | 유지 비용 | 속도 |
| --- | --- | --- | --- | --- |
| 단위 테스트 | 함수·메서드·클래스 하나 | 낮음 | 낮음 | 빠름 |
| 위젯 테스트 | 위젯의 화면 표시와 입력에 대한 반응 | 더 높음 | 더 높음 | 빠름 |
| 통합 테스트 | 앱 전체 또는 큰 부분이 함께 동작하는지 | 가장 높음 | 가장 높음 | 느림 |

통과를 기록할 때는 확인한 범위도 함께 적어야 합니다. 화면의 목록을 확인한 결과만으로는 앱을 종료한 뒤에도 자료가 남는지 알 수 없습니다.

### AAA 순서

1. **Arrange (준비)**: 검사를 시작할 상태를 만듭니다. 앞선 검사의 결과가 남지 않게 합니다.
2. **Act (실행)**: 정한 행동을 합니다.
3. **Assert (검증)**: 기대한 결과를 항목별로 비교합니다.

시작 상태나 기대 결과가 다르면 별도의 사례로 나눕니다.

## 2. 내 앱의 사례

### 관련 PRD 문장 ([`promise_time/docs/PRD.md`](https://github.com/howjung/flutter-study/blob/0c94849968ca0efb22f1dfabc16d993bccfb195a/promise_time/docs/PRD.md), v16)

- 5절 규칙: "목표 또는 실제 시각이 하나라도 비어 있으면 결과를 만들지 않고 목록에 추가하지 않음"
- R4: 비어 있으면 "목표 시각과 실제 시각을 모두 입력해 주세요" 표시, 목록 수 유지
- 6절 AC5: 목표 또는 실제 시각을 비운 채 기록 시도 → "목표 시각과 실제 시각을 모두 입력해 주세요", 목록 수 유지

### 준비·실행·검증

| 단계 | 내용 |
| --- | --- |
| 준비 | 앱을 새로 실행. 종류 "취침" 기본 선택, 시각 두 칸 "선택 안 함", "이번 실행 중 기록 목록 · 0건" |
| 실행 ① | 두 칸을 비운 채 "기록" |
| 실행 ② | 앱을 새로 열고 목표 시각 01:23만 선택한 뒤 "기록" |
| 검증 | 안내 문구가 보이고, 목록은 0건이며 "아직 기록이 없어요"가 유지됨 |

### 테스트 코드에서 본 AAA

[`promise_time/test/home_page_test.dart`](https://github.com/howjung/flutter-study/blob/0c94849968ca0efb22f1dfabc16d993bccfb195a/promise_time/test/home_page_test.dart)의 테스트 하나입니다. AAA 주석은 보고서에서 표시한 것이며 원본 파일에는 없습니다.

```dart
testWidgets('AC5 실제만 비운 경우도 0건 유지', (tester) async {
  // Arrange: 앱을 띄우고 목표 시각만 선택
  await startApp(tester);
  await pickTime(tester, targetLabel, 3, 0);

  // Act: "기록" 누르기
  await record(tester);

  // Assert: 안내 문구 표시, 0건 유지
  expect(find.text(missing), findsOneWidget);
  expect(find.text('이번 실행 중 기록 목록 · 0건'), findsOneWidget);
});
```

## 3. 검사 방식 선택 이유

**위젯 테스트**를 골랐습니다.

- AC5의 기대 결과는 "기록"을 누른 뒤 **화면에** 안내 문구가 보이고 목록 수가 그대로인 것입니다.
- 빈 값 검증은 화면 코드(`lib/main.dart`의 `_record`)가 맡습니다. 목록 클래스 `RecordBook`은 완성된 기록만 받으므로, 그 단위 테스트로는 이 규칙을 확인할 수 없습니다.
- 화면이 하나이고 저장·외부 연동이 없어 통합 테스트까지는 필요하지 않다고 판단했습니다.

한계: 이 위젯 테스트는 시각 선택기를 가짜로 바꿔 끼웁니다. 실제 휠 선택기의 동작은 이 테스트로 확인되지 않습니다.

## 4. 실행 근거

### 자동 테스트 (2026-12-01)

환경: Flutter 3.47.2, 앱 코드 커밋 `0c94849`

```console
$ flutter test test/home_page_test.dart --plain-name "AC5" -r expanded
00:00 +0: loading .../promise_time/test/home_page_test.dart
00:00 +0: AC5 한쪽이라도 비면 안내만 보이고 0건 유지
00:02 +1: AC5 실제만 비운 경우도 0건 유지
00:02 +2: All tests passed!
```

두 테스트는 두 칸 비움, 목표만 비움, 실제만 비움의 세 경우를 확인합니다.

### 화면 확인 (2026-12-01)

자동 테스트와 구분되는 실제 화면 확인입니다. **AI 도구(Claude Code)가 headless Chrome을 자동으로 조작해 캡처했습니다.** (웹 디버그 서버, 600×800, 실제 휠 선택기 사용)

| 단계 | 기대 결과 | 실제 결과 | 판정 |
| --- | --- | --- | --- |
| 준비 | 두 칸 미선택, 0건, 안내 문구 없음 | 기대와 같음 | 일치 |
| 실행 ① 두 칸 비움 | 안내 문구, 0건 유지 | 기대와 같음 | 통과 |
| 실행 ② 누르기 전 (목표 01:23만 선택) | 안내 문구 없음, 0건 | 기대와 같음 | 일치 |
| 실행 ② "기록" 누른 뒤 | 안내 문구, 0건 유지 | 기대와 같음 | 통과 |

| 준비 | 실행 ① |
| --- | --- |
| <img src="evidence/ac5-1-initial.png" width="300" alt="첫 화면. 두 칸 선택 안 함, 0건"> | <img src="evidence/ac5-2-both-empty.png" width="300" alt="두 칸 비움. 안내 문구, 0건"> |

| 실행 ② 누르기 전 | 실행 ② 누른 뒤 |
| --- | --- |
| <img src="evidence/ac5-3-target-selected.png" width="300" alt="목표 01:23만 선택. 안내 문구 없음, 0건"> | <img src="evidence/ac5-4-target-only.png" width="300" alt="기록 누른 뒤. 안내 문구, 0건"> |

2026-11-24에도 같은 사례를 Chrome에서 손으로 확인했습니다. 다만 목표만 선택한 화면은 "기록"을 다시 누른 것인지 캡처만으로 구분되지 않아, 이번에는 누르기 전과 후를 나눠 남겼습니다.

### 확인하지 않은 것

- 화면 확인에서 "실제 시각만 선택" 경우는 캡처하지 않았습니다 (위젯 테스트로만 확인).
- 아이폰에서는 이번에 확인하지 않았습니다.

### 관찰

안내 문구가 한 번 나오면 시각을 선택해도 바로 사라지지 않습니다. PRD에 정해진 기준이 없어 실패로 판정하지 않았고, 코드는 수정하지 않았습니다.

## 5. 스킬 경로

[`promise_time/.agents/skills/check-my-feature/SKILL.md`](https://github.com/howjung/flutter-study/blob/78cc4c3e988208d534e1ac182b78d74b69ff956a/promise_time/.agents/skills/check-my-feature/SKILL.md)

PRD 확인 → 방법 선택 → 실행 → 비교 → 기록 순서이며, 사례의 값은 실행할 때마다 입력받습니다.

다른 사례로 스킬을 다시 실행하는 단계는 **미실행**입니다. 재개 조건: `promise_time`(현재 `lulltime`)에서 새 대화를 열고 `/check-my-feature`에 AC7의 시작 상태, 입력, 기대 결과를 전달합니다.

## 6. 변경 커밋

앱 코드는 바꾸지 않았습니다. 스킬 파일, 캡처, 보고서를 추가한 커밋: [`78cc4c3`](https://github.com/howjung/flutter-study/commit/78cc4c3e988208d534e1ac182b78d74b69ff956a)
