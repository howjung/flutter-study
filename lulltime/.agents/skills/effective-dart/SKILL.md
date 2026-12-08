---
name: effective-dart
description: Dart 코드를 작성, 수정, 리팩터링, 리뷰할 때 Effective Dart(스타일, 문서화, 사용법, 설계) 가이드를 적용한다. .dart 파일을 만들거나 고치는 모든 작업, Flutter 위젯·모델·서비스 코드 작성에 사용한다.
---

# Effective Dart 적용 스킬

## 0. 발동 알림 (가장 먼저, 반드시)

이 스킬이 로드되면 **다른 작업을 하기 전에** 채팅에 아래 한 줄을 그대로 출력한다.

> 🎯 **effective-dart 스킬이 발동되었습니다.** Effective Dart 규칙에 맞춰 Dart 코드를 작성합니다.

작업을 마친 뒤 최종 답변에서는 어긴 규칙이 있었는지, 의도적으로 예외를 둔 곳이 있는지 한 줄로 알린다.

## 1. 적용 절차

1. 대상 `.dart` 파일과 주변 코드의 기존 관례를 먼저 읽는다. 프로젝트 관례가 있으면 그것이 우선이다.
2. 아래 규칙에 맞춰 코드를 쓴다.
3. 작성 후 `dart format .`과 `dart analyze`(또는 `flutter analyze`)를 실행해 결과를 확인한다.
4. 규칙 때문에 기존 코드를 크게 바꿔야 하면, 요청 범위 밖의 코드는 건드리지 말고 알리기만 한다.

## 2. 스타일 (Style)

- **이름**
  - 타입, 확장, enum, typedef, 타입 매개변수: `UpperCamelCase`
  - 패키지, 디렉터리, 소스 파일: `lowercase_with_underscores`
  - import 접두사: `lowercase_with_underscores`
  - 변수, 함수, 매개변수, 멤버, 상수: `lowerCamelCase` (상수도 `lowerCamelCase`)
  - 두문자어는 단어처럼 쓴다: `HttpConnection`, `userId` (`HTTPConnection` 금지). 두 글자짜리만 예외 (`ID`, `IO`).
  - 사용하지 않는 콜백 매개변수는 `_`, `__`로 쓴다. 변수 이름 앞에 `_`를 붙이는 것은 private 용도로만 쓴다.
  - 라이브러리 이름 지정(`library foo;`)은 필요할 때만 한다.
- **순서**
  - `dart:` import → `package:` import → 상대 경로 import → export 순서로, 각 묶음은 알파벳순으로 정렬한다.
  - 상대 경로와 `package:`를 한 파일에서 섞어 쓰지 않는다. `lib/` 안에서는 `package:`로 통일한다.
- **서식**
  - `dart format`을 항상 적용한다. 손으로 맞추지 않는다.
  - 제어 흐름 `if`, `for`, `while`에는 중괄호를 쓴다. 한 줄에 들어가는 `if`(else 없음)만 예외로 허용한다.
  - 한 줄은 80자 이내를 권장한다.

## 3. 문서화 (Documentation)

- 문서 주석은 `///`를 쓴다. `/** */`는 쓰지 않는다.
- 공개 API(public 클래스, 메서드, 필드)에는 문서 주석을 단다.
- 첫 문장은 요약 한 문장으로, 마침표로 끝낸다. 한 문단으로 분리한다.
- 메서드 설명은 3인칭 동사로 시작한다(예: "Returns ...").
- 주석 안에서 코드 식별자는 `[identifier]`로 참조한다.
- 일반 주석(`//`)은 코드가 말해 주지 못하는 이유(why)만 쓴다. 코드를 그대로 설명하는 주석은 쓰지 않는다.
- 문서 주석에 `@param`, `@return` 같은 태그 문법은 쓰지 않는다.

## 4. 사용법 (Usage)

- **변수, 컬렉션**
  - 컬렉션은 리터럴로 만든다: `<int>[]`, `<String, int>{}` (`List()` 생성자 금지).
  - 로컬 변수는 타입이 분명하면 `var`/`final`을 쓴다. 재할당하지 않는 변수는 `final`.
  - 컬렉션 `isEmpty`/`isNotEmpty`를 쓴다 (`.length == 0` 금지).
  - 변환은 `map().toList()`보다 collection `for`/`if`/spread 리터럴이 읽기 쉬우면 그것을 쓴다.
  - `whereType<T>()`로 타입 필터링한다 (`where((e) => e is T)` 금지).
  - 이미 `List`인 것에 `toList()`를 불필요하게 호출하지 않는다.
- **문자열**
  - 문자열 연결은 인접 리터럴이나 보간(`'$name'`, `'${a.b}'`)을 쓴다. `+` 연결은 피한다.
  - 보간에서 중괄호가 필요 없으면 쓰지 않는다 (`'$id'`).
  - 따옴표는 프로젝트 관례를 따르고, 없다면 작은따옴표를 쓴다.
- **함수, 매개변수**
  - 함수 이름을 바인딩할 때 `=>` 람다 대신 함수 선언을 쓴다.
  - 이미 있는 함수와 시그니처가 같으면 tear-off를 쓴다 (`list.forEach(print)`).
  - 선택 매개변수의 기본값은 `=`로 쓴다 (`:` 금지).
  - 한 줄짜리 본문이 멤버 하나를 반환하거나 할당하는 경우에는 `=>`를 쓴다. 여러 문장이면 블록 본문을 쓴다.
- **클래스, 생성자**
  - 생성자 매개변수는 initializing formal(`this.x`)을 쓴다.
  - 필드 초기화에 `new`를 쓰지 않는다. 불필요한 `const`도 쓰지 않는다 (`const` 컨텍스트 안에서 중복 금지).
  - 가능한 생성자는 `const`로 만든다. Flutter 위젯은 특히 그렇다.
  - 가능하면 필드는 `final`로 둔다. 불변 객체를 우선한다.
  - 메서드 체이닝이 자연스러울 때만 cascade(`..`)를 쓴다.
- **null 안전**
  - `null`로 초기화하지 않는다 (`var x = null;` 금지, `int? x;`로 충분).
  - `late`는 꼭 필요할 때만 쓴다. 초기화 시점을 보장할 수 없는 곳에 남용하지 않는다.
  - `!`(강제 unwrap) 대신 `?.`, `??`, 지역 변수 승격을 우선한다.
  - bool 비교는 `== true`/`== false`를 쓰지 않는다. nullable bool일 때만 예외.
- **비동기**
  - `Future.then` 체인 대신 `async`/`await`를 쓴다.
  - 쓸모없는 `async`를 붙이지 않는다. `await` 없이 값을 그대로 반환하면 `async`가 필요 없다.
  - `Stream`을 다룰 때는 `await for`를 쓴다.
- **오류 처리**
  - `on SomeException catch (e)`처럼 특정 예외만 잡는다. 이유 없이 `catch (e)`로 전부 잡지 않는다.
  - `Error`의 하위 타입(프로그래머 실수)은 잡지 않는다. 고쳐야 할 대상이다.
  - 다시 던질 때는 `throw e` 대신 `rethrow`를 쓴다.
  - 빈 `catch` 블록으로 오류를 삼키지 않는다.
- **타입**
  - 타입 어노테이션이 필요한 곳에는 달고, 로컬 변수에서 불필요한 타입은 생략한다.
  - 공개 API(필드, 반환 타입, 매개변수)에는 타입을 명시한다.
  - `dynamic`은 의도가 있을 때만 쓴다. 모르면 `Object?`를 쓴다.
  - `FutureOr<T>`는 매개변수나 반환 타입이 둘 다 가능할 때 신중히 쓴다.

## 5. 설계 (Design)

- **이름 짓기**
  - 같은 개념에는 같은 단어를 일관되게 쓴다.
  - 약어는 피한다. 모호하면 풀어서 쓴다.
  - 가장 설명적인 단어를 앞이나 뒤에 둔다 (`pageCount`, `ConversionSink`).
  - bool 속성/변수는 비명령형 서술로 쓴다: `isEmpty`, `hasElements`, `canClose`.
  - 부작용이 있는 동작은 동사, 값을 얻는 접근자는 명사로 쓴다.
  - 변환 메서드는 `toX()`(새 객체 복사), `asX()`(뷰)를 구분한다.
- **라이브러리**
  - 기본은 public으로 만들지 말고, 꼭 필요한 것만 노출한다. 구현 세부는 `_`로 가린다.
  - 한 파일에 서로 관련된 선언만 모은다. 클래스 하나당 파일 하나를 강제하지는 않는다.
- **클래스, 믹스인**
  - 필드와 단순 접근자만 있는 getter/setter 쌍은 public 필드 하나로 대체한다.
  - 필요 없으면 클래스 대신 최상위 함수를 쓴다. 메서드만 가진 정적 전용 클래스를 만들지 않는다.
  - 상속보다 조합을 우선한다. `extends`는 정말 "is-a"일 때만 쓴다.
  - 상태 없는 변환은 `static`/최상위 함수로 둔다.
  - 연산자 오버로드는 `==`와 `hashCode`를 함께 정의하고, 의미가 분명할 때만 한다.
- **멤버**
  - getter는 계산이 가볍고 부작용이 없을 때만 쓴다. 무겁거나 부작용이 있으면 메서드로 만든다.
  - 값을 설정하는 setter는 대응하는 getter를 함께 둔다.
  - 매개변수가 많으면 named parameter를 쓰고 필수는 `required`로 표시한다.
  - bool 위치 매개변수는 피하고 named parameter로 바꾼다 (`foo(true)` 금지).
  - nullable이 아닌 반환 타입이 가능한 곳에서는 `null`을 반환하지 않는다. 빈 컬렉션이나 예외를 쓴다.
  - 컬렉션/Future/Stream을 반환할 때 `null`이 아닌 빈 값을 쓴다.

## 6. Flutter 추가 메모

- 위젯 생성자에는 `const`와 `{super.key}`를 쓴다.
- `build` 안에서 무거운 계산이나 부작용을 두지 않는다.
- 위젯이 커지면 메서드(`_buildX`)보다 별도 위젯 클래스로 나눈다.
- `BuildContext`를 `await` 뒤에서 쓰기 전에 `mounted` 확인을 한다.
- 이 규칙들은 `flutter_lints`(`analysis_options.yaml`)와 대부분 겹친다. 린트가 지적하면 그에 따른다.

## 7. 참고

- 원문: https://dart.dev/effective-dart (Style / Documentation / Usage / Design)
- 이 스킬의 규칙과 프로젝트 `analysis_options.yaml`이 충돌하면 `analysis_options.yaml`이 우선한다.
