/-!
# 01. Basics: Lean에서 배우는 함수형 프로그래밍
-/

namespace LF.Basics

/-!
## 들어가며

함수형 프로그래밍은 익숙한 수학적 직관에서 출발한다. 프로시저나 메서드에 부수 효과가 없다면,
효율을 잠시 제쳐 두고 볼 때 입력을 어떤 출력으로 바꾸는지만 알아도 그 동작을 이해할 수 있다.
수학적 함수를 계산하는 구체적인 방법으로 프로그램을 보는 것이다. 이것이 ‘함수형 프로그래밍’에서
‘함수형’이 갖는 첫 번째 뜻이다. 프로그램을 단순한 수학적 대상과 직접 연결하면 프로그램이
올바르다는 사실을 형식적으로 증명할 수도 있고, 형식적인 증명 없이 그 동작을 타당하게 추론할 수도
있다.

함수형 프로그래밍에서 ‘함수형’이 갖는 두 번째 뜻은 함수를 일급 값으로 다룬다는 것이다. 다른
함수의 인수로 넘기거나 결과로 반환할 수 있고, 자료구조 안에 넣을 수도 있다. 함수를 데이터처럼
다룰 수 있다는 점에서 여러 유용한 프로그래밍 기법이 나온다.

함수형 언어에는 복잡한 자료구조를 쉽게 만들고 다룰 수 있는 대수적 데이터 타입과 패턴 매칭이 흔히
쓰인다. 추상화와 코드 재사용을 돕는 다형 타입 체계도 공통적인 특징이다. Lean은 이 기능을 모두
제공한다.

이 장의 전반부에서는 함수형 프로그래밍 언어로서 Lean이 갖춘 주요 요소를 배운다. 후반부에서는 Lean
프로그램의 성질을 증명할 때 쓰는 기본 전술을 살펴본다.
-/

/-!
## 연습문제 풀이 안내

  - 연습문제의 이름을 바꾸거나 연습문제를 삭제하지 않는다. 뒤의 장에서 참조할 수 있다.
  - 완성하지 않은 정의와 증명은 `sorry`로 표시되어 있다. 연습문제를 건너뛴다면 `sorry`를 그대로 두어
    파일의 나머지 부분이 계속 컴파일되게 한다.
  - 풀이에 필요한 도우미 함수나 보조정리를 추가로 정의해도 된다. 증명할 정리 앞에 두면 된다.
  - 보조정리에 `sorry`가 남아 있으면 그 보조정리를 사용하는 정리도 모두 미완성이다. 정리 자체의 증명에
    `sorry`가 없어도 마찬가지다. 이를 확인하는 방법은 이 장의 끝에서 설명한다.
-/

/-!
## 데이터와 함수

### 열거형

Lean의 내장 기능은 많지 않다. 불리언, 자연수, 리스트 같은 기본 데이터 타입을 미리 갖추는 대신 새 데이터
타입을 처음부터 정의할 수 있는 강력한 기능을 제공한다. 익숙한 타입들도 모두 이 기능으로 정의할 수 있다.

물론 Lean 배포판에는 불리언과 수, 리스트나 해시 테이블처럼 자주 쓰이는 자료구조를 정의한 표준
라이브러리가 들어 있다. 컴파일러가 `Nat` 같은 일부 타입을 특별히 최적화된 방식으로 표현하기는 하지만,
논리적으로는 모두 평범한 정의다. 이 점을 살펴보기 위해 필요한 정의를 대부분 라이브러리에서 가져오지
않고 직접 작성한다.

### 요일

간단한 예로 데이터 타입을 정의하는 방법을 살펴보자. 다음 선언은 데이터 값들의 모임, 즉 하나의
타입을 새로 정의한다고 Lean에 알려 준다.
-/

inductive Day where
  | monday | tuesday | wednesday | thursday | friday | saturday | sunday
  deriving Repr, DecidableEq

open Day

/-!
새 타입의 이름은 `Day`이고 `monday`, `tuesday` 등이 그 값이다. 전체 이름은 `Day.monday`,
`Day.tuesday`와 같지만 `open Day`를 쓰면 접두사를 생략할 수 있다.

`deriving` 절은 Lean에 필요한 코드를 자동으로 만들어 달라고 요청한다. `Repr`가 있으면 Lean이 값을
출력할 수 있고, `DecidableEq`가 있으면 두 값이 같은지 판정할 수 있다.

`Day`를 정의했으니 요일을 다루는 함수를 작성할 수 있다.
-/

def nextWorkingDay : Day → Day
  | monday => tuesday
  | tuesday => wednesday
  | wednesday => thursday
  | thursday => friday
  | friday => monday
  | saturday => monday
  | sunday => monday


/-!
이 함수의 첫 줄에는 인수 타입과 반환 타입을 명시했다. 대부분의 함수형 언어처럼 Lean도 타입을 적지
않으면 스스로 알아낼 때가 많다. 이를 타입 추론이라고 한다. 그래도 읽기 쉽도록 대체로 타입을 적어 둔다.

함수를 정의했으니 몇 가지 예로 제대로 동작하는지 확인해 보자. Lean에서는 여러 방법으로 확인할 수
있다. 첫째, `#eval` 명령으로 `nextWorkingDay`가 들어간 식을 계산할 수 있다.
-/

#eval nextWorkingDay friday
-- ==> LF.Basics.Day.monday

#eval nextWorkingDay (nextWorkingDay saturday)
-- ==> LF.Basics.Day.tuesday

/-!
Lean의 응답은 주석으로 적어 두었다. 컴퓨터가 있다면 Lean 확장을 설치한 에디터로 이 파일을 열고 `#eval`
줄에 커서를 놓아 Infoview에 나타나는 결과를 확인해 보자.

둘째, 기대하는 결과를 `example`로 적어 둘 수 있다.
-/

example : nextWorkingDay (nextWorkingDay saturday) = tuesday := rfl
example : nextWorkingDay (nextWorkingDay wednesday) = friday := rfl

/-!
셋째, Lean의 정의는 그 자체로 평범한 프로그램이다. Lean 컴파일러는 정의를 C를 거쳐 효율적인 기계어로
바꾼다. 그래서 Lean으로 정확성을 증명한 알고리즘을 다른 언어로 다시 쓰지 않고도 효율적인 실행 파일로
만들 수 있다.

물론 Lean 컴파일러와 C 컴파일러는 올바르게 동작한다고 믿어야 한다. 그래도 오늘날 대부분의 소프트웨어
개발 방식과 비교하면 큰 진전이다.
-/

/-!
### 불리언

앞에서 요일을 정의한 방식대로 `true`와 `false`를 값으로 갖는 불리언 타입을 정의할 수 있다. Lean 내장
`Bool`과 겹치지 않게 이름은 `MyBool`로 한다.
-/

inductive MyBool where
  | true | false
  deriving Repr, DecidableEq

/-!
불리언을 다루는 함수도 같은 방식으로 정의한다. 접두사 없는 `true`는 이미 Lean 내장 `Bool.true`를
가리키므로 `open MyBool`은 하지 않고 `.true`라고 쓴다. 그 자리에 올 타입이 `MyBool`임을 알 수 있으면
맨 앞의 점은 `MyBool.`의 줄임말이 된다.
-/

def negb : MyBool → MyBool
  | .true => .false
  | .false => .true

def andb : MyBool → MyBool → MyBool
  | .true, b => b
  | .false, _ => .false

def orb : MyBool → MyBool → MyBool
  | .true, _ => .true
  | .false, b => b

/-!
처음부터 만들어 보기 위해 여기서는 불리언도 새로 정의했다. 물론 Lean에는 기본 불리언 구현과 유용한
함수 및 보조정리가 이미 많다. 위 세 함수에 해당하는 것은 `Bool.not`, `Bool.and`, `Bool.or`이고 각각
`!b`, `b && c`, `b || c`로 쓴다.

마지막 두 함수에서는 인수가 여러 개인 함수를 어떻게 정의하는지 볼 수 있다. 다음 단위 테스트는 그런
함수를 여러 인수에 적용하는 문법을 보여 준다. 네 테스트를 모으면 `orb`의 동작을 빠짐없이 기술하는
진리표가 된다.
-/

example : orb .true .false = .true := rfl
example : orb .false .false = .false := rfl
example : orb .false .true = .true := rfl
example : orb .true .true = .true := rfl

/-!
방금 정의한 불리언 연산에는 더 익숙하고 읽기 쉬운 중위 표기법을 붙일 수 있다. `infixl` 명령은 이미
있는 정의에 왼쪽으로 결합하는 새 표기를 붙인다. `local`을 쓰면 표기의 효력이 이를 둘러싼 `section`
안으로 한정된다.
-/

section
local infixl:35 " && " => andb
local infixl:30 " || " => orb

example : (MyBool.false || MyBool.false || MyBool.true) = MyBool.true := rfl
end

/-!
표기법에 관해 한 가지 짚고 넘어가자. 주석에서는 Lean 코드를 백틱으로 감싸 주변 설명과 구분한다.

이 예제들로 Lean의 또 다른 기능인 조건식을 살펴보자.
-/

def negb' (b : MyBool) : MyBool := if b = .true then .false else .true

def andb' (b c : MyBool) : MyBool := if b = .true then c else .false

def orb' (b c : MyBool) : MyBool := if b = .true then .true else c

/-!
Lean의 조건식은 다른 언어의 조건식과 비슷하지만 한 가지 점에서 더 일반적이다. 조건 자리에 불리언만
오는 것이 아니라 Lean이 참인지 거짓인지 판정할 수 있는 명제라면 무엇이든 올 수 있다. 위의
`b = .true`가 그런 명제다. `MyBool`을 정의할 때 `deriving DecidableEq`를 적었기 때문에 이 등식을 판정할
수 있다. 내장 `Bool`이라면 `if b then ... else ...`라고만 써도 되고, Lean은 조건을 `b = true`로 읽는다.

다만 생성자가 두 개라고 해서 저절로 불리언처럼 쓸 수 있는 것은 아니다. 예를 들어 다음 타입 `BW`에는
검정과 흰색을 나타내는 두 생성자가 있다. 색을 뒤집는 함수 `invert`는 패턴 매칭으로 정의한다.
`x = .black` 같은 조건을 써도 된다.
-/

inductive BW where
  | black | white
  deriving Repr, DecidableEq

def invert : BW → BW
  | .black => .white
  | .white => .black

#eval invert .black
-- ==> LF.Basics.BW.white

#eval invert .white
-- ==> LF.Basics.BW.black

/-!
#### 연습문제: 별 1개, 표준 (nandb)

`sorry`는 아직 완성하지 않은 정의나 증명의 자리를 표시한다. 연습문제에서 `sorry`로 남겨 둔 자리는
독자가 직접 채운다.

다음 함수의 정의를 완성한 뒤, 이어지는 `example`을 Lean이 모두 검증하는지 확인한다. 앞에서 본 `orb`
테스트처럼 각 증명을 작성해 Lean이 받아들이게 하면 된다. 두 입력 중 하나라도 `.false`이면 함수는
`.true`를 반환해야 한다.
-/

def nandb (b1 b2 : MyBool) : MyBool :=
  negb (andb b1 b2)

example : nandb .true .false = .true := rfl
example : nandb .false .false = .true := rfl
example : nandb .false .true = .true := rfl
example : nandb .true .true = .false := rfl

/-!
#### 연습문제: 별 1개, 표준 (andb3)

아래 `andb3`도 같은 방식으로 정의한다. 입력이 모두 `.true`일 때 `.true`를 반환하고, 그 밖에는
`.false`를 반환해야 한다.
-/

def andb3 (b1 b2 b3 : MyBool) : MyBool :=
  andb b1 (andb b2 b3)

example : andb3 .true .true .true = .true := by rfl
example : andb3 .false .true .true = .false := by rfl
example : andb3 .true .false .true = .false := by rfl
example : andb3 .true .true .false = .false := by rfl

/-!
### 타입

Lean의 모든 식에는 계산 결과가 어떤 종류의 값인지를 나타내는 타입이 있다. `#check` 명령은 식의 타입을
출력한다.
-/

#check MyBool.true
-- ==> LF.Basics.MyBool.true : MyBool

/-!
식 뒤에 콜론과 타입을 적고 전체를 괄호로 감싸면 Lean은 식의 타입이 지정한 타입과 일치하는지 확인한다.
일치하지 않으면 오류를 낸다.
-/

#check (MyBool.true : MyBool)
#check (negb .true : MyBool)

/-!
`negb` 같은 함수 자체도 `.true`나 `.false`처럼 데이터 값이다. 함수의 타입은 함수 타입이라고 하며
화살표로 표기한다. 에디터에서 `\to`나 `\r`을 입력하면 `→`가 된다.
-/

#check (negb : MyBool → MyBool)
#check (andb : MyBool → MyBool → MyBool)

/-!
`negb`의 타입은 `MyBool → MyBool`로 쓰고 ‘`MyBool` 화살표 `MyBool`’이라고 읽는다. `MyBool` 타입의
입력을 받아 `MyBool` 타입의 출력을 낸다는 뜻이다. 마찬가지로 `andb`의 타입
`MyBool → MyBool → MyBool`은 `MyBool` 타입의 입력 둘을 받아 `MyBool` 타입의 출력을 낸다는 뜻으로 읽을
수 있다.
-/

/-!
### 기존 타입으로 새 타입 만들기

지금까지 정의한 타입은 단순한 열거형이다. 정의에 유한 개의 원소를 하나씩 나열하며 이 원소들을
생성자라고 한다. 이번에는 생성자 하나가 인수를 받는 타입 `Color`를 정의해 보자.
-/

inductive RGB where
  | red | green | blue
  deriving Repr, DecidableEq

inductive Color where
  | black | white
  | primary (p : RGB)
  deriving Repr, DecidableEq

/-!
이 정의를 조금 더 자세히 살펴보자.

`inductive` 정의는 두 가지 일을 한다.

  - 새 생성자를 도입한다. `RGB.red`, `Color.primary`, `MyBool.true`, `Day.monday` 등이 모두
    생성자다.
  - 생성자들을 `MyBool`, `RGB`, `Color`처럼 이름을 가진 새 타입으로 묶는다.

생성자 식은 생성자에 다른 생성자나 생성자 식을 0개 이상 적용해 만든다. 생성자를 정의할 때 정한 인수
개수와 타입을 지켜야 한다. 예를 들어 다음은 올바른 생성자 식이다.

  - `RGB.red`
  - `MyBool.true`
  - `Color.primary RGB.red`

반면 다음 식들은 올바르지 않다.

  - `RGB.red Color.primary`
  - `MyBool.true RGB.red`
  - `Color.primary (Color.primary RGB.red)`

특히 `RGB`와 `Color`의 정의를 보면 어떤 생성자 식이 각각의 집합 `RGB`와 `Color`에 속하는지 알 수 있다.

  - `red`, `green`, `blue`는 `RGB`에 속한다.
  - `black`과 `white`는 `Color`에 속한다.
  - `p`가 `RGB`에 속하는 생성자 식이면, `primary`를 `p`에 적용한 생성자 식 `primary p`는 `Color`에
    속한다.
  - `RGB`와 `Color`에는 이 방법으로 만든 생성자 식만 속한다.

`Day`와 `MyBool`의 함수를 정의했을 때처럼 색을 다루는 함수도 패턴 매칭으로 정의할 수 있다.
-/

def monochrome : Color → MyBool
  | .black => .true
  | .white => .true
  | .primary _ => .false

/-!
`primary` 생성자는 인수를 하나 받으므로, `primary`와 일치하는 패턴에도 인수 자리가 있어야 한다. 이름을
자유롭게 정한 변수나 방금 쓴 와일드카드 `_`, 또는 아래처럼 타입에 맞는 상수를 적는다. 와일드카드는
무엇과도 일치하며, 쓰지 않을 값에 이름을 붙이지 않아도 되게 해 준다.
-/

def isred : Color → MyBool
  | .primary .red => .true
  | _ => .false

/-!
패턴은 위에서부터 차례로 대조한다. 그래서 마지막 줄의 `_`는 `primary red`를 제외한 모든 색, 곧 `black`,
`white`, 그리고 `red`가 아닌 `RGB` 생성자에 `primary`를 적용한 경우를 가리킨다.
-/

/-!
### 이름 공간

Lean의 이름 공간은 규모가 큰 개발을 체계화하는 데 쓰인다. 여러 선언을 `namespace X`와 `end X` 사이에
넣으면 `end` 뒤에서 해당 선언을 가리킬 때 `foo` 대신 `X.foo`라고 쓴다. 정의의 유효 범위를 이렇게
제한하면 다른 곳에서 같은 이름을 다시 쓸 수 있다.
-/

namespace Playground

def foo : RGB := .blue

end Playground

def foo : Bool := true

#check (Playground.foo : RGB)
#check (foo : Bool)

/-!
### 튜플
-/

namespace TuplePlayground

/-!
인수를 여러 개 받는 생성자 하나로 튜플 타입을 만들 수 있다. 예를 들어 반 바이트에 해당하는
니블(nybble)의 네 비트를 표현해 보자. 먼저 `MyBool`과 비슷한 `Bit` 타입을 정의하고 비트의 두 값에 각각
`B0`와 `B1`이라는 생성자를 붙인다. 그다음 네 비트를 튜플 하나로 묶는 타입 `Nybble`을 정의한다.
-/

inductive Bit where
  | B1 | B0
  deriving Repr, DecidableEq

inductive Nybble where
  | bits (a b c d : Bit)
  deriving Repr, DecidableEq

#check (.bits .B1 .B0 .B1 .B0 : Nybble)

/-!
`bits` 생성자는 그 안에 들어 있는 값을 한데 묶는다. 패턴 매칭으로 묶음을 풀 수 있다. 아래 `allZero`
함수는 이 방법으로 니블의 네 비트가 모두 `B0`인지 확인한다. 결과 타입으로는 Lean 내장 `Bool`을 썼다.
-/

def allZero : Nybble → Bool
  | .bits .B0 .B0 .B0 .B0 => true
  | _ => false

#eval allZero (.bits .B1 .B0 .B1 .B0)
-- ==> false

#eval allZero (.bits .B0 .B0 .B0 .B0)
-- ==> true

end TuplePlayground

/-!
### 수

이 절을 이름 공간 속에 두면 직접 만드는 정의와 표준 라이브러리의 정의가 충돌하지 않는다. 이 절이
끝나면 표준 라이브러리의 타입을 사용한다.
-/

namespace NatPlayground

/-!
지금까지 정의한 `Day`, `MyBool`, `Bit` 같은 열거형과 이들로 만든 `Nybble` 같은 튜플 타입은 모두
유한하다. 자연수는 무한한 집합이므로 조금 더 표현력 있는 타입 선언이 필요하다.

수를 표기하는 방법은 여러 가지다. 익숙한 십진법은 0부터 9까지의 숫자로 123 같은 수를 쓴다. 같은 수도
십육진법에서는 7B, 팔진법에서는 173, 이진법에서는 1111011이다. 자릿값에 쓰는 숫자들을 열거형으로
정의하면 어느 진법으로든 자연수를 표현할 수 있다. 각각의 방식이 유용한 상황도 있다.

컴퓨터 하드웨어는 두 가지 전압만으로 이진법의 각 자릿값을 구분할 수 있어 회로를 단순하게 만들 수 있다.
여기서는 마찬가지로 증명을 단순하게 만드는 표현을 선택하려 한다.

이진법보다 더 단순한 표기도 있다. 단항 표기법(일진법)은 기호 하나를 반복한다. 옛사람이 동굴 벽에 금을
하나씩 그어 날짜를 세던 방식과 비슷하다. 이를 Lean의 데이터 타입으로 나타낼 때는 두 생성자를 쓴다.
대문자 `O`는 0을 나타낸다. 자연수 `n`의 표현에 `S`를 적용하면 `n + 1`의 표현을 얻는다. `S`는 ‘다음
수(successor)’의 첫 글자다. 벽에 그은 금(scratch)을 떠올려도 좋다. 전체 정의는 다음과 같다.
-/

inductive MyNat where
  | O
  | S (n : MyNat)
  deriving Repr, DecidableEq

open MyNat

/-!
이 정의에서 0은 `O`, 1은 `S O`, 2는 `S (S O)`로 표현한다. 그 뒤의 수도 같은 방식으로 쓴다.

정의의 각 절은 다음과 같이 읽을 수 있다.

  - `O`는 자연수다. 숫자 `0`과 글자 `O`를 구별하자.
  - 자연수 앞에 `S`를 붙이면 또 다른 자연수가 된다. 곧 `n`이 자연수이면 `S n`도 자연수다.

좀 더 자세히 보면 `MyNat`의 정의는 집합 `MyNat`에 속하는 식을 만드는 방법을 정한다.

  - 생성자 식 `O`는 `MyNat`에 속한다.
  - `n`이 `MyNat`에 속하는 생성자 식이면 `S n`도 `MyNat`에 속하는 생성자 식이다.
  - `MyNat`에는 이 두 가지 방법으로 만든 생성자 식만 속한다.

이 조건들이 방금 작성한 `inductive` 선언의 정확한 의미다. `O`, `S O`, `S (S O)`, `S (S (S O))` 등은
모두 `MyNat`에 속한다. 반면 `MyBool.true`, `andb .true .false`, `S (S MyBool.false)`, `O (O (O S))`
같은 식은 `MyNat`에 속하지 않는다.

지금까지 정의한 것은 수를 적는 방법, 즉 수의 표현이다. `O`와 `S`라는 이름은 임의로 정했으며 아직
특별한 의미가 없다. 두 기호와 규칙 하나가 있을 뿐이다. `MyNat` 값은 `S`를 0개 이상 쓰고 마지막에 `O`를
붙여 적는다. 이름을 바꾸어 다음처럼 써도 본질은 같다.
-/

inductive OtherNat where
  | stop
  | tick (foo : OtherNat)

/-!
이 기호에 의미를 부여하는 것은 기호를 사용해 계산하는 방식이다.

앞에서 불리언과 요일을 다뤘듯 자연수의 표현에 패턴 매칭하는 함수를 작성해 보자. 예를 들어 다음 함수는
바로 앞 수를 구한다.
-/

def pred : MyNat → MyNat
  | O => O
  | S n => n

/-!
두 번째 분기는 “인수가 어떤 `n`에 대해 `S n` 꼴이면 `n`을 반환한다”라고 읽는다.

생성자 `S`의 타입은 함수 `pred`와 마찬가지로 `MyNat → MyNat`이다.
-/

#check (S : MyNat → MyNat)
#check (pred : MyNat → MyNat)

/-!
둘 다 수에 적용하면 수를 얻는다. 하지만 근본적인 차이가 있다. `pred`를 정의할 때는 계산 규칙을 준다. 그
정의에 따라 `pred (S (S O))`는 `S O`로 줄어든다. `S`에는 그런 동작이 따로 없다. 인수를 받는다는
점에서는 함수와 비슷하지만 그 자체로 수행하는 계산은 없다. 수를 적는 방법일 뿐이다.

일반적인 십진 표기를 생각해 보자. 숫자 `1`은 계산이 아니라 데이터다. 백십일을 뜻하는 `111`을 쓸 때는
`1`을 세 번 적어 한 수의 구체적인 표현을 만든다.

이제 수를 다루는 함수를 몇 가지 더 정의해 보자. 수에 관한 계산은 대개 단순한 패턴 매칭만으로는 부족해
재귀를 함께 써야 한다. Lean에서는 재귀 함수도 똑같이 `def`로 정의하고, 우변에서 자기 자신을 호출하면
된다. 예를 들어 덧셈은 다음과 같다.
-/

def plus : MyNat → MyNat → MyNat
  | O, m => m
  | S n, m => S (plus n m)

/-!
3에 2를 더하면 다행히도 5가 나온다.
-/

example : plus (S (S (S O))) (S (S O)) = S (S (S (S (S O)))) := rfl

/-!
Lean이 여기서 식을 단순화하는 과정을 한 단계씩 펼쳐 보면 다음과 같다.

```
      plus (S (S (S O))) (S (S O))
  ==> S (plus (S (S O)) (S (S O)))      -- by the second clause / 두 번째 절
  ==> S (S (plus (S O) (S (S O))))      -- by the second clause / 두 번째 절
  ==> S (S (S (plus O (S (S O)))))      -- by the second clause / 두 번째 절
  ==> S (S (S (S (S O))))               -- by the first clause  / 첫 번째 절
```

같은 방법으로 곱셈과 뺄셈도 정의한다. 각 절에 인수마다 패턴을 하나씩 쉼표로 구분해 적으면 두 인수를 한
번에 패턴 매칭할 수 있다.
-/

def mult : MyNat → MyNat → MyNat
  | O, _ => O
  | S n, m => plus m (mult n m)

def minus : MyNat → MyNat → MyNat
  | O, _ => O
  | n, O => n
  | S n, S m => minus n m

example : plus (S (S O)) (S O) = S (S (S O)) := rfl
example : mult (S (S O)) (S (S O)) = S (S (S (S O))) := rfl
example : minus (S (S O)) (S O) = S O := rfl

/-!
수에 이름을 붙여 사용할 수도 있다. `mult`의 절에 따르면 3 곱하기 3은 3을 세 번 더한 것이다.
-/

private def three : MyNat := S (S (S O))

example : mult three three = plus three (plus three three) := rfl

/-!
표기법을 도입하면 수식을 읽고 쓰기 쉬워진다. `+`, `-`, `*`는 Lean에 이미 있고 여러 타입이 함께 쓰는
기호다. 새 타입에서도 쓰려면 표기를 새로 선언하는 대신 인스턴스를 선언해, 그 타입에서 기호가 어떤
함수를 뜻하는지 알려 준다.
-/

instance : Add MyNat := ⟨plus⟩
instance : Sub MyNat := ⟨minus⟩
instance : Mul MyNat := ⟨mult⟩

example : S O + S O * S O = S (S O) := rfl

/-!
이 선언들로 이미 작성한 정의가 바뀌지는 않는다. `x + y`는 `plus x y`를 달리 적은 것일 뿐이다.

다음 `end` 명령은 현재 이름 공간을 닫는다.
-/

end NatPlayground

/-!
여기부터는 Lean 내장 `Nat`과 `Bool`을 쓴다. `Nat`의 정의는 `MyNat`과 같은 모양이고 생성자의 이름은
`Nat.zero`와 `Nat.succ`다.

자연수는 아주 흔히 쓰이므로 Lean은 자연수를 읽고 출력할 때 편의를 제공한다. 단항 표기 대신 보통의 십진
숫자를 쓸 수 있고, `Nat.succ n` 대신 `n + 1`이라고 쓸 수 있다. 패턴에서도 마찬가지다.
-/

#eval Nat.succ (Nat.succ (Nat.succ (Nat.succ Nat.zero)))
-- ==> 4

def minustwo : Nat → Nat
  | 0 => 0
  | 1 => 0
  | n + 2 => n

#eval minustwo 4
-- ==> 2

#check minustwo
-- ==> LF.Basics.minustwo : Nat → Nat

/-!
어떤 수 `n`이 짝수인지 확인하려면 `n - 2`가 짝수인지 재귀적으로 확인하면 된다.
-/

def even : Nat → Bool
  | 0 => true
  | 1 => false
  | n + 2 => even n

/-!
`odd`도 비슷한 재귀 함수로 정의할 수 있지만 더 간단한 방법이 있다.
-/

def odd (n : Nat) : Bool := !(even n)

example : odd 1 = true := rfl
example : odd 4 = false := rfl

/-!
인수가 여러 개인 함수도 재귀로 정의할 수 있다. 아래의 `base`처럼 재귀 호출에서 바뀌지 않는 인수는 콜론
앞에 둘 수 있다. 타입이 같은 인수 둘 이상은 묶어서 표기한다. `(n m : Nat)`은 `(n : Nat) (m : Nat)`과
같은 뜻이다.
-/

def exp (base : Nat) : Nat → Nat
  | 0 => 1
  | p + 1 => base * exp base p

/-!
#### 연습문제: 별 1개, 표준 (factorial)

수학에서 쓰는 팩토리얼 함수의 정의를 떠올려 보자.

```
factorial(0)  =  1
factorial(n)  =  n * factorial(n-1)     (if n>0)
```

이 정의를 Lean으로 옮긴다.

힌트: `0`과 `n + 1`로 패턴 매칭해 정의하면 테스트를 `rfl`로 증명할 수 있다. `if n = 0 then ... else ...`를
쓰고 `factorial (n - 1)`을 호출해도 Lean은 정의를 받아들인다. 다만 이때는 `rfl`로 계산되지 않으므로
`by simp [factorial]`로 정의를 펼쳐 증명한다.
-/

def factorial (n : Nat) : Nat :=
  if n = 0 then 1
  else n * (factorial (n - 1))

example : factorial 3 = 6 := by simp [factorial]
example : factorial 5 = 10 * 12 := by simp [factorial]

/-!
두 수가 같은지 확인하는 연산도 직접 정의할 수 있다. 아래 `eqb`는 자연수가 같은지(`eq`uality) 판정해
불리언(`b`oolean)을 반환한다.
-/

def eqb : Nat → Nat → Bool
  | 0, 0 => true
  | 0, _ + 1 => false
  | _ + 1, 0 => false
  | n + 1, m + 1 => eqb n m

/-!
마찬가지로 `leb`는 첫 번째 인수가 두 번째 인수보다 작거나 같은지를 불리언으로 반환한다.
-/

def leb : Nat → Nat → Bool
  | 0, _ => true
  | _ + 1, 0 => false
  | n + 1, m + 1 => leb n m

example : leb 2 2 = true := rfl
example : leb 2 4 = true := rfl
example : leb 4 2 = false := rfl

/-!
앞으로 이 함수들, 특히 `eqb`를 자주 쓰므로 중위 표기를 붙여 두자.
-/

local infix:50 " =? " => eqb
local infix:50 " <=? " => leb

example : (4 <=? 2) = false := rfl

/-!
등호처럼 보이는 기호가 이제 `=`와 `=?` 두 개다. 둘의 공통점과 차이는 나중에 자세히 다룬다. 지금은
`x = y`가 증명을 시도할 수 있는 논리적 주장, 즉 명제라는 점을 기억하자. `x =? y`는 계산하면 `true` 또는
`false`가 나오는 불리언 식이다. Lean 라이브러리에도 불리언으로 답하는 상등 비교가 있으며 `x == y`로
쓴다.

#### 연습문제: 별 1개, 표준 (ltb)

자연수 하나가 다른 자연수보다 작은지(`l`ess-`t`han) 확인해 불리언(`b`oolean)을 반환하는 함수 `ltb`의
정의를 완성한다.

힌트: 새 재귀 함수를 작성하는 대신 앞에서 정의한 함수를 사용한다. 함수 하나면 충분하지만 두 개를 써도
된다.
-/

def ltb (n m : Nat) : Bool :=
    if eqb n m then false
    else leb n m

local infix:50 " <? " => ltb

example : ltb 2 2 = false := rfl
example : ltb 2 4 = true := rfl
example : ltb 4 2 = false := rfl

/-!
## 단순화로 증명하기

데이터 타입과 함수를 몇 가지 살펴보았으니, 이제 이들이 어떻게 동작하는지 명제로 표현하고 증명해 보자.

사실 앞에서 이미 시작했다. 앞 절의 `example`은 모두 특정 입력에서 함수가 어떻게 동작하는지 정확한
주장을 담고 있다. 증명 방법도 거의 같았다. `rfl`로 등식의 양변을 계산하면 같은 값이 되는지 확인했다.
-/

example : 1 + 1 = 2 := rfl

/-!
이런 방식으로 좀 더 흥미로운 성질도 증명할 수 있다. 예를 들어 `0`이 `+`의 오른쪽 항등원이라는 사실은
`n`이 무엇이든 `n + 0`이 `n`으로 줄어든다는 점에서 바로 따른다. 이는 `Nat` 덧셈의 정의만 봐도 알 수
있다.
-/

example (n : Nat) : n + 0 = n := rfl

/-!
그렇다면 `0`이 왼쪽에 있을 때는 어떨까? 여기서는 조심해야 한다. 앞에서 `MyNat`에 직접 정의한 `plus`는
첫 번째 인수로 재귀했지만, Lean의 `Nat.add`는 두 번째 인수로 재귀한다.

```
n + 0       ==> n
n + (m + 1) ==> (n + m) + 1
```

그래서 `0 + n`에서는 계산이 막힌다. 두 번째 인수 `n`의 값을 모르므로 어느 규칙도 적용할 수 없다. 명제는
여전히 참이지만 `rfl`만으로는 증명되지 않는다. 대신 전술 `simp`를 쓴다. `simp`는
`Nat.zero_add : 0 + n = n`을 비롯한 많은 라이브러리 보조정리로 목표를 다시 써서 단순하게 만든다.
-/

theorem plus_O_n (n : Nat) : 0 + n = n := by
  simp

/-!
라이브러리 보조정리를 그대로 증명으로 제시해도 된다. 이런 사실을 귀납법으로 직접 증명하는 방법은 다음
장에서 배운다.
-/

theorem plus_O_n' (n : Nat) : 0 + n = n := Nat.zero_add n

/-!
`rfl`과 `simp`의 차이를 기억해 두면 좋다. `rfl`은 계산만 한다. 정의를 펼쳐 양변이 같은 식이 되는지
확인한다. `simp`는 이미 증명된 보조정리로 식을 다시 쓰므로 계산이 막힌 곳에서도 나아갈 수 있다.
증명이 끝나지 않으면 `simp`는 단순해진 목표를 남기지만, `rfl`은 목표를 끝내거나 실패하거나 둘 중
하나다.

방금 적은 정리는 앞의 간단한 예제들과 형태가 거의 같다. 몇 가지 달라진 점을 살펴보자.

첫째, `example` 대신 `theorem`을 썼다. `theorem`에는 이름이 있어서 뒤의 증명에서 사용할 수 있다.

둘째, 매개변수 `(n : Nat)`을 넣어 모든 자연수 `n`에 대해 성립하는 정리를 만들었다. 이런 정리를 말로
증명할 때는 보통 “`n`을 임의의 자연수라고 하자”로 시작한다. 콜론 앞에 적은 `(n : Nat)`이 이 역할을
맡는다. 증명을 시작할 때부터 `n`이 가정들의 모임인 문맥에 들어 있다.

같은 정리를 양화사 `∀`(‘모든’, `\forall`로 입력)로 직접 표현할 수도 있다. 이때는 `n`이 목표에 묶여
있으므로 전술 `intro`로 문맥에 옮긴다. 옮기면서 다른 이름을 붙여도 된다. 다만 증명을 읽는 사람은
헷갈릴 수 있다.
-/

theorem plus_O_n'' : ∀ n : Nat, 0 + n = n := by
  intro m
  exact Nat.zero_add m

/-!
`intro`, `simp`, `rfl`, `exact` 같은 명령을 전술이라고 한다. 전술은 `by` 뒤에서 우리가 내놓은 주장을
어떻게 검증할지 지시한다. `exact`는 목표의 완전한 증명을 건네 목표를 끝낸다. 이 장의 나머지 부분과 뒤의
장들에서 더 많은 전술을 만난다.

비슷한 정리들은 같은 방식으로 증명한다. `omega`는 덧셈, 뺄셈, 상수 곱셈으로 이루어진 자연수와 정수의
등식과 부등식을 자동으로 증명하는 전술이다.
-/

theorem plus_1_l (n : Nat) : 1 + n = Nat.succ n := by omega

theorem mult_0_l (n : Nat) : 0 * n = 0 := Nat.zero_mul n

/-!
이 정리들의 이름 끝에 붙은 `_l`은 ‘왼쪽에서(on the left)’라는 뜻이다.

각 증명에서 커서를 한 줄씩 옮기면서 Infoview의 문맥과 목표가 어떻게 달라지는지 살펴보자.
-/

/-!
## 다시 쓰기로 증명하기

다음 정리는 앞에서 본 것보다 조금 더 흥미롭다.
-/

theorem plus_id_example (n m : Nat) (h : n = m) : n + n = m + m := by
  rw [h]

/-!
모든 수 `n`과 `m`에 대해 무조건 성립한다고 말하는 대신 `n = m`일 때만 성립하는 성질을 다룬다. 이 가정이
매개변수 `(h : n = m)`이다. 가정을 문맥에 넣고 `h`라는 이름을 붙인다.

`n`과 `m`은 임의의 수이므로 계산만으로는 이 정리를 증명할 수 없다. 대신 `n = m`을 가정했으므로 목표에서
`n`을 `m`으로 바꾸면 양변이 같은 식이 된다. 이런 치환을 지시하는 전술이 ‘다시 쓰기(rewrite)’의 줄임말인
`rw`다. `rw [h]`는 목표 `n + n = m + m`을 `m + m = m + m`으로 바꾼다. `rw`는 다시 쓴 뒤 스스로 `rfl`을
시도하므로 더 할 일이 남지 않는다.

`rw [h]`는 등식 `h`의 왼쪽을 오른쪽으로 바꾼다. 반대 방향으로 바꾸려면 `rw [← h]`를 쓴다. `←`는 `\l`로
입력한다. 위 증명에서 바꿔 보고 무엇이 달라지는지 살펴보자.

같은 가정을 `n = m → n + n = m + m`처럼 화살표 왼쪽에 적을 수도 있다. 명제 사이의 화살표는 ‘이면’이라고
읽는다. 이때는 `intro h`로 가정을 문맥에 옮긴다.

#### 연습문제: 별 1개, 표준 (plus_id_exercise)

증명을 완성한다. 이 정리에는 `n = m`과 `m = o`라는 가정이 두 개 있고, 각 가정은 함의 화살표 왼쪽에
있다. `intros h1 h2`를 쓰면 둘을 한 번에 문맥으로 옮길 수 있다.
-/

theorem plus_id_exercise (n m o : Nat) : n = m → m = o → n + m = m + o := by
  sorry

/-!
증명 자리에 `sorry`를 쓰면 이 정리를 증명하는 일은 건너뛰고 일단 주어진 사실로 받아들인다. 긴 증명을
작성할 때 유용하다. 큰 논증에 필요해 보이는 보조정리를 먼저 적고 `sorry`로 잠시 받아들인 뒤 본 증명을
계속 진행한다. 전체 논증이 맞는다는 확신이 들면 돌아와 생략한 증명을 채울 수 있다.

다만 `sorry`를 쓸 때마다 Lean이 형식적으로 검증하는 영역에 터무니없는 주장도 들어올 여지를 남긴다. Lean이
`sorry`마다 경고를 출력하는 이유다.

`rw`에는 문맥의 가정 대신 이미 증명한 정리도 쓸 수 있다. 다음은 곱셈에 관한 두 가지 사실이다. `Nat`의
곱셈도 덧셈처럼 두 번째 인수로 재귀하므로 둘 다 계산만으로 증명된다.
-/

theorem mult_n_O (n : Nat) : 0 = n * 0 := rfl
theorem mult_n_Sm (n m : Nat) : n * m + n = n * (m + 1) := rfl

/-!
`#check`로 앞에서 선언한 정리의 명제도 확인할 수 있다.
-/

#check mult_n_O
-- ==> LF.Basics.mult_n_O (n : Nat) : 0 = n * 0

#check mult_n_Sm
-- ==> LF.Basics.mult_n_Sm (n m : Nat) : n * m + n = n * (m + 1)

/-!
같은 두 사실이 라이브러리에도 양변을 바꾼 형태로 들어 있다.
-/

#check Nat.mul_zero
-- ==> Nat.mul_zero (n : Nat) : n * 0 = 0

#check Nat.mul_succ
-- ==> Nat.mul_succ (n m : Nat) : n * m.succ = n * m + n

/-!
아래처럼 정리에 양화된 변수가 있으면 Lean은 정리의 명제를 현재 목표와 대조해 그 변수에 들어갈 값을
찾는다.
-/

theorem mult_n_0_m_0 (p q : Nat) : p*0 + q*0 = 0 := by
  rw [← mult_n_O]
  rw [← mult_n_O]

/-!
#### 연습문제: 별 1개, 표준 (mult_n_1)

`mult_n_Sm`과 `mult_n_O`를 이용해 다음 정리를 증명한다. `1`은 `0 + 1`임을 떠올리자.
-/

theorem mult_n_1 (p : Nat) : p * 1 = p := by
  sorry

/-!
## 경우를 나누어 증명하기

단순한 계산과 다시 쓰기만으로 모든 명제를 증명할 수 있는 것은 아니다. 임의의 수나 불리언, 리스트처럼
값이 정해지지 않은 대상은 계산을 가로막을 수 있다. 다음 두 사실을 비교해 보자. 첫 번째는 쉽다.
-/

theorem plus_1_neq_0 (n : Nat) : eqb (n + 1) 0 = false := by
  rfl

/-!
`n`이 어떤 수인지는 몰라도 `n + 1`이 어떤 수의 다음 수라는 것은 바로 보인다. 그것만으로 `eqb`는 세 번째
절을 골라 `false`를 반환할 수 있다.

그런데 `+`의 두 인수를 맞바꾸면 막힌다. 덧셈은 두 번째 인수로 재귀하므로 `n`을 모르는 동안에는 `1 + n`을
더 계산할 수 없고, `eqb`는 첫 번째 인수가 0인지 어떤 수의 다음 수인지 알 수 없다. 계속하려면 `n`이 취할
수 있는 형태를 나누어 생각해야 한다. `n`이 `0`이면 `(1 + n) =? 0`을 끝까지 계산해 결과가 `false`임을
확인할 수 있다. 어떤 `n'`에 대해 `n = n' + 1`이면 `1 + n`의 정확한 값은 몰라도 어떤 수의 다음 수라는
사실은 계산할 수 있다. 그것만으로도 `(1 + n) =? 0`이 이번에도 `false`임을 알 수 있다.

경우를 따로 다루라고 지시하는 전술은 `cases`다. 아래 증명 첫 줄의 `fail_if_success rfl`은 여기서 `rfl`만으로는
증명되지 않는다는 것을 확인하는 줄이다.
-/

example (n : Nat) : ((1 + n) =? 0) = false := by
  fail_if_success rfl
  cases n with
  | zero => rfl
  | succ n' => rfl

/-!
`cases`를 적용하면 하위 목표 두 개가 생긴다. Lean이 정리를 받아들이려면 둘을 각각 증명해야 한다.

`with` 뒤에는 `Nat`의 생성자마다 분기가 하나씩 온다. 각 분기는 생성자의 이름으로 시작하고 그 뒤에
인수의 이름을 적는다. `zero`는 인수를 받지 않는다. `succ`는 인수를 하나 받으며 여기서는 `n'`이라고
불렀다. `=>` 뒤에는 해당 하위 목표의 증명 전체가 온다. 이 예에서는 각 목표에 `rfl`을 한 번씩만 적용하면
된다.

각 하위 목표에서 `n`은 그 경우의 형태로 바뀐다. `n = 0`이나 `n = n' + 1`이라는 가정을 등식으로 남기고
싶다면 `cases h : n with`라고 쓴다. 그러면 등식에 `h`라는 이름이 붙는다.

`cases`는 귀납적으로 정의한 모든 데이터 타입에 쓸 수 있다. 다음 예에서는 불리언 부정을 두 번 적용하면
원래 값이 된다는 성질, 곧 부정의 역함수가 자기 자신이라는 성질을 증명한다.
-/

theorem negb_involutive (b : MyBool) : negb (negb b) = b := by
  cases b with
  | true => rfl
  | false => rfl

/-!
여기서는 두 생성자 모두 인수를 받지 않아 새로 붙일 이름이 없다. 이럴 때는 `with`를 생략하고 하위 목표를
불릿 `·`으로 표시해도 된다. 불릿은 `\.`으로 입력하며 생성자를 정의한 순서대로 적는다. 인수가 있는
생성자에서 `with`를 생략하면 Lean이 임의로 붙인 이름을 증명에서 쓸 수 없으므로, 그때는 이름을 직접 적는
편이 좋다.

하위 목표 안에서 다시 `cases`를 적용해 목표를 더 나누는 편이 유용할 때도 있다. 중첩 단계가 다른 불릿은
들여쓰기로 구분한다.
-/

theorem andb_commutative (b c : MyBool) : andb b c = andb c b := by
  cases b
  · cases c
    · rfl
    · rfl
  · cases c
    · rfl
    · rfl

/-!
`rfl` 두 번이 한 쌍을 이룬다. 각 쌍은 바로 위의 `cases c`가 만든 두 하위 목표에 대응한다.

불릿은 생략할 수 있다. 그러면 각 전술은 남아 있는 첫 번째 하위 목표에 적용된다. 그래도 불릿이나 `with`의
분기를 사용하는 습관을 들일 만하다. 증명의 구조가 한눈에 보이고, 불릿이 끝날 때 그 하위 목표가 완전히
끝났는지 Lean이 확인하므로 여러 목표의 증명이 뒤섞이지 않는다. 규모가 커질수록 작은 변경에 깨지는
증명을 디버깅하는 데 오래 걸리므로 이 점이 특히 중요하다.

Lean 증명에서 줄바꿈을 어디에 넣을지에 엄격한 규칙은 없다. 익숙하지 않을 때는 전술 하나마다 줄을 바꾸거나
반대로 증명 전체를 한 줄에 쓰기 쉽다. 그 중간 정도가 읽기 좋다. 한 줄에 100자를 넘기지 않는 것을 기준으로
삼을 만하다.

모든 하위 목표의 증명이 같다면 반복을 피할 수 있다. `t₁ <;> t₂`는 `t₁`을 실행한 뒤 거기서 생긴 모든 하위
목표에 `t₂`를 실행한다. 같은 정리를 더 짧게 증명하면 다음과 같다.
-/

theorem andb_commutative' (b c : MyBool) : andb b c = andb c b := by cases b <;> cases c <;> rfl

/-!
변수가 세 개일 때도 마찬가지다. 여덟 가지 경우를 모두 적으려면 번거로웠을 것이다.
-/

theorem andb3_exchange (b c d : MyBool) :
    andb (andb b c) d = andb (andb b d) c := by
  cases b <;> cases c <;> cases d <;> rfl

/-!
#### 연습문제: 별 2개, 표준 (andb_true_elim2)

다음 명제를 증명한다. `cases`로 경우를 나눌 때는 각 경우와 그 안의 세부 경우를 불릿이나 `with` 분기로
구분한다.

힌트 1: 지금까지 `simp`는 목표를 단순화하는 데만 썼다. 가정을 단순화할 수도 있다. `simp [f] at h`는 가정
`h`에서 `f`의 정의를 펼치고 단순화한다. 이번 문제에서 유용할 수 있다.

힌트 2: 위 정리들처럼 두 불리언 모두에 대해 경우를 나눠야 할 수도 있다. 두 번째 불리언을 나누기 전에
가정을 먼저 단순화하면 좋다.

힌트 3: 가정들에서 `MyBool.false = MyBool.true` 같은 모순을 얻었다면 전술 `contradiction`으로 목표를 끝낼 수
있다.
-/

theorem andb_true_elim2 (b c : MyBool) : andb b c = .true → c = .true := by
  sorry

/-!
장을 마치기 전에 편리한 표기를 하나 더 살펴보자. 많은 증명이 변수를 도입하자마자 다음처럼 경우를 나눈다.

```
intro n
cases n with
| zero => ...
| succ n => ...
```

이 패턴은 자주 쓰이므로 Lean은 약식 표기를 제공한다. `rintro` 전술에 이름 대신 패턴을 쓰면 변수를
도입하는 자리에서 바로 경우를 나눈다. 각 경우는 생성자 순서대로 `|`로 구분한다.
-/

example : ∀ n : Nat, ((1 + n) =? 0) = false := by
  rintro (_ | n)
  · rfl
  · rfl

/-!
생성자 인수에 이름을 붙일 필요가 없으면 `⟨⟩`만 써도 경우가 나뉜다.
-/

theorem andb_commutative'' : ∀ b c : MyBool, andb b c = andb c b := by
  rintro ⟨⟩ ⟨⟩ <;> rfl

/-!
다만 경우를 나누기 전에 정말 계산이 막혀 있는지 확인해 볼 만하다. `plus_1_neq_0`에서 보았듯 다음 사실은
경우를 나누지 않아도 증명된다.
-/

theorem plus_1_neq_0' (n : Nat) : eqb (n+1) 0 = false := rfl

/-!
#### 연습문제: 별 1개, 표준 (zero_nbeq_plus_1)
-/

theorem zero_nbeq_plus_1 (n : Nat) : eqb 0 (n + 1) = false := by
  sorry

/-!
### 표기법 더 살펴보기 (선택)

선택이라고 표시한 절은 다른 선택 절을 읽는 경우를 제외하면 책의 나머지를 이해하는 데 꼭 필요하지는 않다.
처음에는 어떤 내용이 있는지 훑어 두었다가 필요할 때 다시 읽어도 된다.

앞에서 `infix:50 " =? " => eqb`를 선언했다. Lean의 덧셈과 곱셈 중위 표기도 같은 방식으로 선언되어 있다.

```
infixl:65 " + " => HAdd.hAdd
infixl:70 " * " => HMul.hMul
```

Lean에서는 각 기호에 우선순위와 결합 방향을 지정할 수 있다. 콜론 뒤의 수가 우선순위이고, 수가 클수록 더
단단히 묶인다. 같은 기호가 여러 번 나오면 결합 방향에 따라 묶는 순서가 결정된다. `infixl`은 왼쪽으로,
`infixr`은 오른쪽으로 결합하고 `infix`는 결합하지 않는다. 위 `+`와 `*`의 설정에 따르면 `1+2*3*4`는
`(1+((2*3)*4))`의 약식이다. 리스트를 다루는 장 등에서 다른 예를 살펴본다.
-/

example : 1 + 2 * 3 * 4 = 1 + ((2 * 3) * 4) := rfl

-- Lean은 꼭 필요한 괄호만 출력한다.
#check ((0 + 1) + 1 : Nat)
-- ==> 0 + 1 + 1 : Nat

/-!
같은 기호라도 타입에 따라 뜻이 다를 수 있다. `x + y`를 만나면 Lean은 `x`와 `y`의 타입을 보고 알맞은
인스턴스를 찾는다. 앞에서 선언한 `Add MyNat`도 그런 인스턴스다. 숫자 표기도 마찬가지다. `0`은 문맥에서 다른
타입을 요구하지 않으면 `Nat`이고, `(0 : Int)`처럼 타입을 적어 뜻을 분명히 할 수 있다.

따로 제한하지 않으면 표기는 그 파일을 가져오는 모든 곳에서 보인다. `local`은 표기를 현재 섹션이나 이름 공간,
파일 안으로 한정하고, `scoped`는 표기를 둘러싼 이름 공간을 `open`했을 때만 쓸 수 있게 한다.
-/

#check (0 : Int)
-- ==> 0 : Int

/-!
### 구조적 재귀 (선택)

첫 번째 인수로 재귀하는 `Nat` 덧셈의 정의를 보자.
-/

def plus' : Nat → Nat → Nat
  | 0, m => m
  | n+1, m => Nat.succ (plus' n m)

/-!
Lean은 이 정의를 검사할 때 `plus'`의 첫 번째 인수가 감소한다는 것을 알아낸다. 이 인수에 대해 구조적 재귀를
하고 있다는 뜻이다. 재귀 호출에는 항상 생성자를 하나 벗겨 낸, 처음보다 엄격히 작은 값을 넘긴다. 따라서
`plus'`의 모든 호출은 결국 종료한다.

Lean은 증명에 쓰이는 모든 재귀 정의가 모든 입력에서 종료할 것을 요구한다. 이는 Lean 설계의 기본 요건이다. 끝나지
않는 함수를 허용하면 무엇이든 증명할 수 있게 되기 때문이다.

재귀가 구조적이지 않으면 Lean은 감소하는 다른 양을 찾고, 그 양이 정말 감소하는지 자동으로 증명해 본다. `n ≠ 0`일
때 `factorial (n - 1)`을 호출하는 앞의 `factorial`이 이렇게 받아들여진다. 자동으로 찾지 못하면
`termination_by`로 감소하는 양을, `decreasing_by`로 그 증명을 직접 적는다. `partial`을 붙인 함수는 이 검사를
받지 않지만, 대신 그 함수가 어떻게 계산되는지는 증명할 수 없다.

#### 연습문제: 별 2개, 표준, 선택 (decreasing)

이 제약을 직접 경험해 보자. 예를 들어 수를 다루는 간단한 함수로, 모든 입력에서 실제로 종료하지만
`termination_by`나 `decreasing_by`를 덧붙이지 않으면 Lean이 거부하는 자연스러운 재귀 정의를 작성해 본다.

거부되는 정의는 주석으로 감싸 파일에 오류가 남지 않게 한다.
-/

-- 여기에 작성한다.

/-!
## 추가 연습문제

### 준비 문제

#### 연습문제: 별 1개, 표준 (identity_fn_applied_twice)

지금까지 배운 전술로 불리언 함수에 관한 다음 정리를 증명한다.
-/

theorem identity_fn_applied_twice (f : MyBool → MyBool) (h : ∀ x, f x = x) (b : MyBool) :
    f (f b) = b := by
  sorry

/-!
#### 연습문제: 별 1개, 표준 (negation_fn_applied_twice)

이번에는 앞 문제와 비슷한 정리 `negation_fn_applied_twice`를 증명한다. 단, 가정은 함수 `f`가 `f x = negb x`를
만족한다는 것으로 바뀐다.
-/

theorem negation_fn_applied_twice (f : MyBool → MyBool) (h : ∀ x, f x = negb x) (b : MyBool) :
    f (f b) = b := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (andb_eq_orb)

다음 정리를 증명한다. 접근 방법에 따라 까다로울 수 있다. 되도록 적은 변수만 나누고, 각 경우에 가정이 무엇으로
계산되는지 살펴보자.
-/

theorem andb_eq_orb (b c : MyBool) : andb b c = orb b c → b = c := by
  sorry

/-!
### 과제 지각 제출 규칙을 형식화하기

한 과목에서 과제의 지각 일수를 성적에 반영한다고 하자. 늦게 낸 과제가 너무 많으면 최종 문자 등급을 낮춘다.

이어지는 문제에서는 지금까지 배운 Lean 기능으로 이 상황을 모델링하고, 성적 산정 규칙의 간단한 성질을 증명한다.
-/

namespace LateDays

/-!
먼저 성적에서 문자에 해당하는 부분을 나타낼 데이터 타입을 도입한다.
-/

inductive Letter where
  | A | B | C | D | F
  deriving DecidableEq, Repr, Ord

/-!
그다음 등급에 붙는 기호를 정의한다. `Natural`이 붙은 `A`는 기호가 없는 보통 `A`를 뜻한다.
-/

inductive Modifier where
  | Plus | Natural | Minus
  deriving DecidableEq, Repr, Ord

/-!
따라서 성적 `Grade` 하나는 `Letter`와 `Modifier` 하나씩으로 구성된다. 생성자가 하나뿐인 타입에는 `structure`를 쓸 수
있다. 구성 요소마다 이름도 붙으므로 `g`가 성적이면 `g.letter`와 `g.modifier`로 두 요소를 꺼낸다.
-/

structure Grade where
  letter : Letter
  modifier : Modifier
  deriving DecidableEq, Repr

/-!
일상적인 표기인 A-는 Lean 값 `⟨.A, .Minus⟩`에, C는 `⟨.C, .Natural⟩`에 해당한다. 꺾쇠괄호는 생성자 `Grade.mk`를 줄여
쓴 것으로 `\<`와 `\>`로 입력한다.
-/

#check (⟨.A, .Minus⟩ : Grade)

/-!
어느 성적이 다른 성적보다 좋은지 말하려면 두 성적을 비교할 방법이 있어야 한다. 자연수에서처럼 `Bool` 값을 내는
`gradeEqb`, `gradeLtb` 등을 정의해도 충분하다. 하지만 비교 결과에 정보를 조금 더 담은 타입을 쓸 수도 있다. Lean 표준
라이브러리에는 다음 데이터 타입이 있다. 세 생성자는 각각 첫째 값이 둘째 값보다 작은지, 같은지, 큰지를 나타낸다.

```
inductive Ordering where
  | lt | eq | gt
```

아래와 같이 패턴 매칭으로 두 문자 등급을 비교하기는 어렵지 않다. 이 정의에서는 패턴의 두 가지 기능을 사용한다. 첫째,
앞서 본 것처럼 패턴을 쉼표로 구분해 두 값을 한꺼번에 대조할 수 있다. 이는 중첩된 패턴 매칭을 간결하게 쓰는 방법이다.
아래 왼쪽의 식을 풀어서 쓰면 오른쪽과 같다.

```
match l₁, l₂ with          match l₁ with
| .A, .A => .eq            | .A => match l₂ with
| .A, _ => .gt                     | .A => .eq
...                                | _ => .gt
                           ...
```

둘째, 여러 패턴이 우변 하나를 함께 쓸 수 있다. `| .C, .A | .C, .B => .lt`는 `.C, .A`와 `.C, .B` 두 경우를 함께
나타낸다.
-/

def letterComparison : Letter → Letter → Ordering
  | .A, .A => .eq
  | .A, _ => .gt
  | .B, .A => .lt
  | .B, .B => .eq
  | .B, _ => .gt
  | .C, .A | .C, .B => .lt
  | .C, .C => .eq
  | .C, _ => .gt
  | .D, .D => .eq
  | .D, .F => .gt
  | .D, _ => .lt
  | .F, .F => .eq
  | .F, _ => .lt

/-!
몇 가지 예에 `letterComparison`을 적용해 비교 연산이 제대로 동작하는지 살펴보자.
-/

#eval letterComparison .B .A
-- ==> Ordering.lt

#eval letterComparison .D .D
-- ==> Ordering.eq

#eval letterComparison .B .F
-- ==> Ordering.gt

/-!
더 확인해 보려면 어떤 문자 `l`을 자기 자신과 비교하더라도 `letterComparison`이 `.eq`를 반환한다는 사실을 증명할 수 있다.

#### 연습문제: 별 1개, 표준 (letter_comparison)
-/

theorem letter_comparison_Eq (l : Letter) : letterComparison l l = .eq := by
  sorry

/-!
등급에 붙은 기호 둘을 비교하는 연산도 같은 방법으로 정의한다. 기호의 순서는 `Plus > Natural > Minus`로 정한다.
-/

def modifierComparison : Modifier → Modifier → Ordering
  | .Plus, .Plus => .eq
  | .Plus, _ => .gt
  | .Natural, .Plus => .lt
  | .Natural, .Natural => .eq
  | .Natural, .Minus => .gt
  | .Minus, .Minus => .eq
  | .Minus, _ => .lt

/-!
#### 연습문제: 별 2개, 표준 (grade_comparison)

패턴 매칭을 사용해 다음 정의를 완성한다.

이 등급 순서는 ‘사전식 순서’라고도 한다. 먼저 문자를 비교하고 문자가 같을 때만 기호를 비교하기 때문이다. 따라서 `A`에
어떤 기호가 붙어도 `B` 계열의 모든 등급보다 높다.

힌트: `g₁`과 `g₂`의 조합을 모두 나열하지 않는다. 대신 `letterComparison`을 적절히 호출한 뒤 그 결과에 따라 경우를 나누면
가능한 결과는 3가지뿐이다.

함수를 올바르게 정의했다면 아래 단위 테스트가 모두 통과해야 한다.
-/

def gradeComparison (g₁ g₂ : Grade) : Ordering := sorry

example : gradeComparison ⟨.A, .Minus⟩ ⟨.B, .Plus⟩ = .gt := by sorry
example : gradeComparison ⟨.A, .Minus⟩ ⟨.A, .Plus⟩ = .lt := by sorry
example : gradeComparison ⟨.F, .Plus⟩ ⟨.F, .Plus⟩ = .eq := by sorry
example : gradeComparison ⟨.B, .Minus⟩ ⟨.C, .Plus⟩ = .gt := by sorry

/-!
등급과 등급 사이의 비교를 정의했으니 이제 지각에 따른 감점 함수를 구현해 보자.

먼저 성적의 `letter` 부분을 내린다는 것이 무엇인지 정의한다. `F`는 이미 가장 낮은 등급이므로 그대로 둔다.
-/

def lowerLetter : Letter → Letter
  | .A => .B
  | .B => .C
  | .C => .D
  | .D | .F => .F

/-!
형식화한 정의만으로도 성적 규칙의 경계 사례를 찾을 수 있다. 예를 들어 `lowerLetter`를 적용하면 결과가 항상 더 낮을 것,
곧 모든 문자 `l`에 대해 `letterComparison (lowerLetter l) l = .lt`일 것으로 예상할 수 있다. 그런데 이 주장은 증명할 수
없다. 오히려 거짓임을 증명할 수 있다. 이유가 무엇일까?
-/

example : ¬ ∀ l : Letter, letterComparison (lowerLetter l) l = .lt := by
  intro h
  have hF := h .F
  contradiction

/-!
부정 `¬`은 뒤 장에서 다룬다. 지금은 증명을 이렇게 읽으면 된다. 모든 문자에서 주장이 성립한다고 하자. 그러면 `.F`에서도
성립해야 한다. 하지만 거기서 비교 결과는 `.lt`가 아니라 `.eq`다.

문제는 다음처럼 `F`를 더 낮추려는 경계 사례에서 생긴다.
-/

theorem lower_letter_F_is_F : lowerLetter .F = .F := rfl

/-!
이를 반영하면 실제로 증명할 수 있는 명제를 만들 수 있다. 새 명제는 `F`가 `l`보다 엄격하게 낮다고 가정해서 문제가 된 경우를
제외한다. 다시 말해 `l`이 `F`보다 높다면 반드시 등급이 내려간다.

#### 연습문제: 별 2개, 표준 (lower_letter_lowers)

다음 정리를 증명한다.
-/

theorem lower_letter_lowers (l : Letter) (h : letterComparison .F l = .lt) :
    letterComparison (lowerLetter l) l = .lt := by
  cases l <;> first | rfl | contradiction

/-!
`first | t₁ | t₂`는 먼저 `t₁`을 시도하고 실패하면 `t₂`를 실행한다.

#### 연습문제: 별 2개, 표준 (lower_grade)

이제 `lowerLetter`를 이용해 성적을 한 단계 내리는 함수를 정의할 수 있다. 아래 정의를 완성해 등급 `g`를 한 단계 낮춘다. 단,
이미 `⟨.F, .Minus⟩`이면 그대로 둔다. 올바르게 구현했다면 이어지는 단위 테스트 예제는 간단히 증명된다.

힌트: 정의를 짧게 유지하면서 성질도 쉽게 증명하려면 패턴 매칭을 중첩하는 방법이 좋다. 바깥쪽 `match`에서는 등급의 문자를
구체적으로 나누지 말고 기호만 구분한다. 가능한 경우를 모두 나열하지 않는다.

책의 풀이에 쓰인 코드는 모두 합해 10줄이 채 되지 않는다.
-/

def lowerGrade (g : Grade) : Grade := sorry

example : lowerGrade ⟨.A, .Plus⟩ = ⟨.A, .Natural⟩ := by sorry
example : lowerGrade ⟨.A, .Natural⟩ = ⟨.A, .Minus⟩ := by sorry
example : lowerGrade ⟨.A, .Minus⟩ = ⟨.B, .Plus⟩ := by sorry
example : lowerGrade ⟨.B, .Plus⟩ = ⟨.B, .Natural⟩ := by sorry
example : lowerGrade ⟨.F, .Natural⟩ = ⟨.F, .Minus⟩ := by sorry
example : lowerGrade (lowerGrade ⟨.B, .Minus⟩) = ⟨.C, .Natural⟩ := by sorry
example : lowerGrade (lowerGrade (lowerGrade ⟨.B, .Minus⟩)) = ⟨.C, .Minus⟩ := by sorry

/-!
다음 명제는 뒤의 증명에서 이름으로 다시 가리킬 것이므로 `example`이 아니라 `theorem`으로 적는다.
-/

theorem lower_grade_F_Minus : lowerGrade ⟨.F, .Minus⟩ = ⟨.F, .Minus⟩ := by sorry

/-!
#### 연습문제: 별 3개, 표준 (lower_grade_lowers)

처음 성적이 F-보다 높으면 `lowerGrade`를 적용했을 때 실제로 성적이 내려간다는 다음 정리를 증명한다. 여기서도 눈에 보이는 값을
전부 나누기보다는 필요한 곳에만 `cases`를 적용하고 등식을 이용해 다시 쓰는 편이 낫다.

힌트: 앞에서 제안한 대로 `gradeComparison`을 정의했다면 한 경우에만 `Letter`를 나누면 된다. `F`인 경우에는
`lower_grade_F_Minus`가 도움이 될 수 있다. 성적 `g`를 두 구성 요소로 나누려면 `cases g with | mk l m => ...`라고 쓴다.
-/

theorem lower_grade_lowers (g : Grade) (h : gradeComparison ⟨.F, .Minus⟩ g = .lt) :
    gradeComparison (lowerGrade g) g = .lt := by sorry

/-!
성적을 한 단계 내리는 함수를 구현하고 테스트했으니 구체적인 지각 규칙을 구현해 보자. `applyLatePolicy`는 지각 일수
`lateDays`와 최초 등급 `g`로부터 최종 등급을 계산한다.

이 함수에 담긴 규칙은 다음과 같다.

| 지각 일수 | 감점 |
| --- | --- |
| 0 - 8 | 감점 없음 |
| 9 - 16 | 한 단계 낮춤 |
| 17 - 20 | 두 단계 낮춤 |
| >= 21 | 세 단계, 곧 문자 등급 하나만큼 낮춤 |
-/

def applyLatePolicy (lateDays : Nat) (g : Grade) : Grade :=
  if lateDays < 9 then g
  else if lateDays < 17 then lowerGrade g
  else if lateDays < 21 then lowerGrade (lowerGrade g)
  else lowerGrade (lowerGrade (lowerGrade g))

/-!
증명을 진행하려면 정의를 펼쳐야 할 때가 있다. `unfold applyLatePolicy`나 `rw [applyLatePolicy]`를 쓰면 자동으로 펼쳐진다.
`applyLatePolicy` 같은 정의를 적용한 식과 그 정의의 우변이 같다는 사실을 `rfl`로 직접 증명해 둘 수도 있다.

이 결과를 `rw`에 사용하면 해당 정의의 내부 식이 드러난다.
-/

theorem apply_late_policy_unfold (d : Nat) (g : Grade) :
    applyLatePolicy d g = (if d < 9 then g else if d < 17 then lowerGrade g
      else if d < 21 then lowerGrade (lowerGrade g)
      else lowerGrade (lowerGrade (lowerGrade g))) := rfl

/-!
이제 이 규칙의 성질을 몇 가지 증명해 보자.

여기서 조건은 `d < 9` 같은 명제이므로, 분기를 고르려면 조건이 참이거나 거짓이라는 증명이 필요하다. 라이브러리 보조정리
`ite_eq_left`와 `ite_eq_right`를 쓰면 된다. `h`가 조건의 증명이면 `rw [ite_eq_left h]`로 `then` 분기를, `h`가 조건을 부정한 명제의 증명이면
`rw [ite_eq_right h]`로 `else` 분기를 고른다.

#### 연습문제: 별 2개, 표준 (no_penalty_for_mostly_on_time)

다음 정리는 한 학기 동안 지각 일수가 8일을 넘지 않으면 성적이 그대로라는 내용이다. `apply_late_policy_unfold`를 적용한 뒤
가정을 이용해 다시 쓰면 쉽게 증명된다.
-/

theorem no_penalty_for_mostly_on_time (d : Nat) (g : Grade) (h : d < 9) :
    applyLatePolicy d g = g := by sorry

/-!
#### 연습문제: 별 2개, 표준 (graded_lowered_once)

다음 정리는 지각 일수가 9일 이상 16일 이하이면 최종 성적이 한 단계 낮아진다는 내용이다.
-/

theorem grade_lowered_once (d : Nat) (g : Grade) (h₁ : ¬d < 9) (h₂ : d < 17) :
    applyLatePolicy d g = lowerGrade g := by sorry

end LateDays

/-!
### 이진수

#### 연습문제: 별 3개, 표준 (binary)

자연수를 단항 표기보다 효율적인 이진 표기로 일반화할 수 있다. 이진수는 0과 1을 뜻하는 생성자 `B0`와 `B1`을 늘어놓고 마지막에
`Z`를 붙인다. 단항 표기에서는 `S`를 늘어놓고 마지막에 `O`를 붙였던 것과 비교해 보자.

예를 들면 다음과 같다.

```
decimal               binary                          unary
   0                       Z                              O
   1                    B1 Z                            S O
   2                B0 (B1 Z)                        S (S O)
   3                B1 (B1 Z)                     S (S (S O))
   4            B0 (B0 (B1 Z))                 S (S (S (S O)))
   5            B1 (B0 (B1 Z))              S (S (S (S (S O))))
   6            B0 (B1 (B1 Z))           S (S (S (S (S (S O)))))
   7            B1 (B1 (B1 Z))        S (S (S (S (S (S (S O))))))
   8        B0 (B0 (B0 (B1 Z)))    S (S (S (S (S (S (S (S O)))))))
```

가장 낮은 자리의 비트가 왼쪽, 가장 높은 자리의 비트가 오른쪽에 있다. 보통 이진수를 쓰는 순서와 반대지만 이쪽이 연산하기 쉽다.

이해했는지 확인해 보자. `B0 Z`를 단항 표기로 쓰면 어떤 수인가?
-/

inductive Bin where
  | Z
  | B0 (n : Bin)
  | B1 (n : Bin)
  deriving Repr, DecidableEq

/-!
이진수를 1 증가시키는 함수 `incr`와 이진수를 자연수로 바꾸는 함수 `binToNat`의 정의를 완성한다.
-/

def incr (m : Bin) : Bin := sorry

def binToNat (m : Bin) : Nat := sorry

/-!
두 함수를 올바르게 정의했다면 다음 단위 테스트들이 통과해야 한다. 물론 단위 테스트만으로 함수의 정확성을 모두 보인 것은 아니다.
다음 장의 끝에서 다시 살펴보자.
-/

example : incr (.B1 .Z) = .B0 (.B1 .Z) := by sorry
example : incr (.B0 (.B1 .Z)) = .B1 (.B1 .Z) := by sorry
example : incr (.B1 (.B1 .Z)) = .B0 (.B0 (.B1 .Z)) := by sorry
example : binToNat (.B0 (.B1 .Z)) = 2 := by sorry
example : binToNat (incr (.B1 .Z)) = 1 + binToNat (.B1 .Z) := by sorry
example : binToNat (incr (incr (.B1 .Z))) = 2 + binToNat (.B1 .Z) := by sorry
example : binToNat (.B0 (.B0 (.B0 (.B1 .Z)))) = 8 := by sorry

/-!
## 선택: 풀이를 확인하는 방법

필수 문제를 모두 풀었고 Lean이 오류 없이 답을 받아들였다면 이미 필요한 작업은 잘 마친 셈이다. 터미널에서 이 파일을 확인하려면
`lakefile.toml`이 있는 디렉터리에서 다음 명령을 실행한다.

```
lake env lean SoftwareFoundation/01_LF/ch01_Basics.lean
```

출력에서 확인할 것은 세 가지다.

  - 오류가 나오면 받아들여지지 않은 정의나 증명이 있다.
  - ``declaration uses `sorry` `` 경고가 나오면 아직 끝내지 않은 문제가 있다. 줄 번호로 어느 문제인지 알 수 있다.
  - 증명하다가 정리의 명제를 실수로 바꾸면 Lean은 알아채지 못한다. 엉뚱한 명제의 증명이라도 맞으면 그대로 통과시킨다.
    `git diff` 등으로 원래 명제와 비교해 본다.

정리가 증명되지 않은 가정에 의존하는지 보려면 `#print axioms`를 쓴다. 자체 증명은 완성했지만 미완성 보조정리를 사용한 정리도
이 방법으로 찾을 수 있다.
-/

#print axioms plus_id_exercise
-- ==> 'LF.Basics.plus_id_exercise' depends on axioms: [sorryAx]

#print axioms mult_n_1
-- ==> 'LF.Basics.mult_n_1' depends on axioms: [sorryAx]

/-!
목록에 `sorryAx`가 있으면 그 정리는 아직 다 증명되지 않았다. 반면 `propext`, `Quot.sound`, `Classical.choice`는 Lean 논리의 표준
공리다. `simp`나 `omega` 같은 전술이 자주 사용하며, 여기에 의존하는 것은 괜찮다.
-/

end LF.Basics
