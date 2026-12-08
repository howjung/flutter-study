---
name: unit-feature-workflow
description: 사용자가 단위 기능 구현을 요청하면 구현 후 단위 테스트를 돌리고, 진행 상태를 파일(.workflow/state.md)에 저장해 그 파일만으로 처리 여부를 검증한다. 기능 추가, 버그 수정, 로직 구현 요청에 사용한다.
---

# 단위 기능 구현 워크플로우

상태는 **메모리가 아니라 파일**에 저장한다. 대화 기억이나 이전 출력에 의존하지 말고,
매 단계 전후에 `.workflow/state.md`을 기준으로 삼는다. 도구는 `tool/workflow.dart`다.

## 절차

1. **요청 기록**: `dart run tool/workflow.dart start "<기능 이름>"`
2. **구현과 테스트 작성**: 기능 코드와, 그 기능이 동작함을 확인하는 단위 테스트를 함께 쓴다.
   (effective-dart 스킬을 따른다.)
3. **구현 기록**: `dart run tool/workflow.dart implemented`
4. **테스트 실행과 결과 저장**: `dart run tool/workflow.dart test`
   - 실패하면 코드를 고치고 3번부터 다시 한다. 실패한 채 넘어가지 않는다.
5. **파일 기준 검증**: `dart run tool/workflow.dart verify`
   - 파일에 저장된 이전 상태만 읽어서 판정한다. 통과해야 "완료"라고 보고한다.

## 검증이 보는 것

- 순서가 `requested → implemented → tested`로 기록되어 있는가
- 저장된 테스트 결과가 `exitCode 0`, 실패 0개, 통과 1개 이상인가
- 테스트 이후 `lib/`, `test/` 코드가 바뀌지 않았는가 (바뀌었으면 다시 `test`)

## 보고

최종 답변에 `verify` 출력 한 줄과, 건너뛴 단계가 있으면 그 이유를 적는다.
`verify`를 통과하지 못했으면 완료라고 하지 않고 무엇이 막았는지 말한다.
