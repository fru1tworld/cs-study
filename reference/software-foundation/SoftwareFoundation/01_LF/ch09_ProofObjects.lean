import Std

/-!
# 커리-하워드 대응
-/

namespace LF.ProofObjects

/-!
“알고리즘은 증명에 담긴 계산적 내용이다.” (Robert Harper)

Lean에서는 `Nat`이나 `List` 같은 귀납적 자료형과 그 위의 함수를 정의해 프로그래밍을 할 수 있다. 또 `Ev` 같은 귀납적 명제, 함의,
전칭 양화 등을 사용해 프로그램의 성질을 증명할 수 있다. 지금까지는 이 두 작업이 별개인 것처럼 다뤘고, 많은 경우 그렇게 생각해도
좋다. 하지만 둘 사이에 밀접한 관계가 있다는 단서도 이미 보았다. 자료형과 명제를 선언할 때 모두 `inductive`를 쓰고, 데이터를 다루는
함수의 타입과 논리적 함의를 나타낼 때 모두 `→`를 쓴다. 단순히 같은 기호를 우연히 공유하는 것이 아니다. 실제로 Lean에서 프로그램과
증명은 거의 같은 것이다. 이 장에서는 그 관계를 자세히 살펴본다.

기본 생각은 이미 보았다. Lean에서 어떤 명제가 증명 가능하다는 것은 항상 그 명제를 뒷받침하는 근거가 있다는 뜻이다. 기본 명제를
증명할 때 실제로 만드는 것은 근거들을 쌓아 올린 트리다. 이 트리는 구체적인 자료구조로 볼 수 있다.

`A → B`와 같은 함의의 증명은 근거를 변환하는 것이다. `A`의 근거를 받으면 `B`의 근거를 만드는 방법을 알려 준다. 이런 관점에서
증명은 근거를 다루는 프로그램이다.

질문: 근거가 데이터라면 명제 자체는 무엇일까?

답: 타입이다!

`Ev`의 형식적 정의를 다시 살펴보자.
-/

inductive Ev : Nat → Prop where
  | zero : Ev 0
  | step : Ev n → Ev (n + 2)

/-!
여기서 `:`은 ‘다음 타입을 갖는다’로도, ‘다음 명제의 증명이다’로도 읽을 수 있다. 예를 들어 `Ev` 정의의 둘째 줄은
`Ev.zero : Ev 0`을 선언한다. “`Ev.zero`의 타입은 `Ev 0`이다”라고 해도 되고, “`Ev.zero`는 `Ev 0`의 증명이다”라고 해도 된다.

타입과 명제의 이중 해석, 곧 `:`을 ‘이 타입을 갖는다’와 ‘이 명제의 증명 또는 근거다’로 읽을 수 있다는 대응을 커리-하워드 대응이라
한다. 논리와 계산은 다음과 같이 깊이 연결되어 있다.

```
propositions  ~  types
proofs        ~  programs
```

이 대응의 간략한 역사와 현대적 설명은 [Wadler 2015](`Bib` 장 참조)에서 볼 수 있다.

이 연결을 이해하면 여러 성질이 자연스럽게 드러난다. 먼저 생성자 `Ev.step`의 타입을 다음과 같이 읽을 수 있다.
-/

#check (@Ev.step : ∀ {n : Nat}, Ev n → Ev (n + 2))

/-!
“`Ev.step`은 수 `n`과 명제 `Ev n`의 근거라는 두 인수를 받아, 명제 `Ev (n + 2)`의 근거를 만드는 생성자다.” 중괄호로 묶인 `n`은
암시적 인수다. Lean이 근거를 보고 알아내므로 보통은 `Ev.step h`라고만 쓴다. 이름 앞에 `@`를 붙이면 암시적 인수까지 모두 드러난다.

앞에서 `Ev`를 사용해 작성한 증명을 다시 보자.
-/

theorem ev_4 : Ev 4 := by
  apply Ev.step
  apply Ev.step
  exact Ev.zero

/-!
일반적인 데이터 값이나 함수와 마찬가지로 `#print` 명령을 사용하면 이 증명 스크립트가 만들어 낸 증명 객체를 볼 수 있다.
-/

#print ev_4
-- ==> theorem LF.ProofObjects.ev_4 : Ev 4 :=
--     Ev.step (Ev.step Ev.zero)

/-!
증명 스크립트 없이도 다음처럼 증명 객체를 직접 작성할 수 있다. 여기서는 암시적 인수도 이름을 붙여 적었다.
-/

#check (Ev.step (n := 2) (Ev.step (n := 0) Ev.zero) : Ev 4)

/-!
식 `Ev.step (n := 2) (Ev.step (n := 0) Ev.zero)`는 매개변수가 있는 생성자 `Ev.step`에 구체적인 수 `2`와 `0`, 그리고 각 전제
`Ev 2`와 `Ev 0`의 증명 객체를 적용한다. `Ev.step`을 기본 ‘근거 생성자’로 보아도 된다. 특정한 수를 적용하면 다음 인수로 그 수가
짝수라는 근거를 받는다. 바로 그 동작을 다음 타입이 나타낸다.

```
∀ {n : Nat}, Ev n → Ev (n + 2)
```

이는 다형적 타입 `{α : Type} → List α`가 생성자 `List.nil`의 동작을 나타내는 방식과 같다. `List.nil`도 타입을 인수로 받아 그
타입의 원소를 담는 빈 리스트를 돌려주는 함수로 볼 수 있다.

`Logic` 장에서는 함수 적용 문법으로 보조정리의 전칭 변수에 값을 대입하거나 그 보조정리가 요구하는 가정의 근거를 전달할 수 있다는
것을 배웠다. 예를 보자.
-/

theorem ev_4' : Ev 4 := by
  exact Ev.step (Ev.step Ev.zero)

/-!
## 증명 스크립트

지금까지 살펴본 증명 객체는 Lean의 작동 원리에서 핵심을 차지한다. Lean이 증명 스크립트를 실행할 때는 내부에서 증명 객체, 즉 증명
중인 명제를 타입으로 갖는 항을 조금씩 만든다. `by` 뒤에 적는 전술은 해당 타입의 항을 만드는 방법을 지시한다. 다음 증명에서 각 전술
앞에 `show_term`을 붙여 이 과정을 살펴보자. `show_term`은 전술을 실행하고 그 전술이 보탠 항을 알려 준다.
-/

theorem ev_4'' : Ev 4 := by
  show_term apply Ev.step
  -- ==> refine Ev.step ?_
  show_term apply Ev.step
  -- ==> refine Ev.step ?_
  show_term exact Ev.zero
  -- ==> exact Ev.zero

/-!
각 단계에서 Lean이 만든 항에는 아직 채우지 않은 자리가 남아 있다. 여기서는 `?_`로 표시된다. Lean은 그 자리를 채우는 데 어떤 타입의
근거가 필요한지 알고 있다. 첫 단계가 끝나면 항은 `Ev.step ?_`이고 빈자리에는 `Ev 2`의 근거가 필요하다. 둘째 단계가 끝나면 항은
`Ev.step (Ev.step ?_)`이고 빈자리에는 `Ev 0`의 근거가 필요하다.

빈자리 하나가 하위 목표 하나에 대응한다. 남은 하위 목표가 없으면 증명이 끝난다. 이때 완성한 근거는 `theorem` 명령에서 지정한
이름으로 전역 환경에 저장된다.

`show_term`은 여러 전술로 이루어진 블록 앞에도 붙일 수 있다. `by` 대신 `by?`라고 쓰면 블록 전체가 만든 항을 보여 준다.

전술 증명은 편리하지만 Lean에서 꼭 필요한 것은 아니다. 원칙적으로는 언제나 필요한 근거를 직접 만들 수 있다. 이 경우 다른 값과
마찬가지로 `def`를 써서 근거에 전역 이름을 붙여도 된다.

Lean의 린터는 타입이 명제인 정의에는 `theorem`을 쓰라고 권한다. 이 장과 다음 장에서는 증명 객체도 평범한 항이라는 점을 강조하려고
일부러 `def`를 쓰므로 이 권고를 꺼 둔다.
-/

set_option linter.defProp false

def ev_4''' : Ev 4 := Ev.step (Ev.step Ev.zero)

/-!
어떤 방법으로 증명을 작성하든 전역 환경에 저장되는 근거는 정확히 같다.
-/

#print ev_4
-- ==> theorem LF.ProofObjects.ev_4 : Ev 4 := Ev.step (Ev.step Ev.zero)
#print ev_4'
-- ==> theorem LF.ProofObjects.ev_4' : Ev 4 := Ev.step (Ev.step Ev.zero)
#print ev_4''
-- ==> theorem LF.ProofObjects.ev_4'' : Ev 4 := Ev.step (Ev.step Ev.zero)
#print ev_4'''
-- ==> def LF.ProofObjects.ev_4''' : Ev 4 := Ev.step (Ev.step Ev.zero)

/-!
#### 연습문제: 별 2개, 표준 (eight_is_even)

`Ev 8`임을 보이는 전술 증명(`ev_8`)과 증명 객체(`ev_8'`)를 각각 작성한다.

증명 객체를 요구하는 연습문제에서는 `by sorry` 전체를 항으로 바꾼다.
-/

theorem ev_8 : Ev 8 := by sorry
def ev_8' : Ev 8 := by sorry

/-!
## 양화사, 함의, 함수

자료구조와 프로그램을 다루는 Lean의 계산 세계에는 타입에 화살표가 들어가는 값이 두 종류 있다. `inductive`로 정의한 자료형의
생성자와 함수다.

증명을 수행하는 Lean의 논리 세계에서도 함의의 근거를 제시하는 방법이 두 가지다. `inductive`로 정의한 명제의 생성자를 써도 되고,
여기서도 함수를 써도 된다!

예를 들어 다음 명제를 보자.
-/

example : ∀ n, Ev n → Ev (n + 4) := by
  intro n h
  apply Ev.step
  apply Ev.step
  exact h

/-!
이 증명에 대응하는 증명 객체는 무엇일까?

찾으려는 식의 타입은 `∀ n, Ev n → Ev (n + 4)`이다. 즉, 수 하나와 근거 하나를 받아 다른 근거를 반환하는 함수를 찾으면 된다.

다음이 그 함수다.
-/

example : ∀ n, Ev n → Ev (n + 4) :=
  fun (_n : Nat) => fun (h : Ev _n) => Ev.step (Ev.step h)

/-!
`fun n => blah`는 “`n`을 받으면 `blah`를 돌려주는 함수”라는 뜻이다. 또 Lean은 `n + 4`와 `(n + 2) + 2`를 같은 것으로 취급한다. 둘 다
계산하면 `n`에 다음 수를 네 번 취한 것이 되기 때문이다. `_n`이라는 이름이 밑줄로 시작하는 까닭은 함수 본문에 나오지 않아서다.
Lean은 필요한 수를 `h`에서 추론한다.

`4 + n`이라고 쓰면 어떻게 될까? `Nat`의 덧셈은 두 번째 인수로 재귀하므로 `n`을 모르는 동안 `4 + n`은 다음 수 꼴로 계산되지 않는다.
따라서 같은 증명 객체는 받아들여지지 않는다. 먼저 `Nat.add_comm`으로 다시 써야 한다.
-/

theorem ev_plus4 (n : Nat) (h : Ev n) : Ev (4 + n) := by
  fail_if_success exact Ev.step (Ev.step h)
  rw [Nat.add_comm 4 n]
  exact Ev.step (Ev.step h)

/-!
증명 항에서는 `▸`가 `rw`의 역할을 한다(`\t`로 입력). `e : a = b`이면 `e ▸ h`는 `a`에 관한 명제의 증명 `h`를 `b`에 관한 같은 명제의
증명으로 바꾼다. 여기서 `Nat.add_comm n 4`의 타입은 `n + 4 = 4 + n`이다.
-/

def ev_plus4' : ∀ n, Ev n → Ev (4 + n) :=
  fun n => fun h => Nat.add_comm n 4 ▸ Ev.step (Ev.step h)

/-!
이 정의를 다음과 같이 써도 동치다.
-/

def ev_plus4'' (n : Nat) (h : Ev n) : Ev (4 + n) :=
  Nat.add_comm n 4 ▸ Ev.step (Ev.step h)

#check (ev_plus4'' : ∀ n : Nat, Ev n → Ev (4 + n))

/-!
`ev_plus4`가 증명하는 명제를 함수 타입으로 보면 흥미로운 점이 하나 드러난다. 두 번째 인수의 타입 `Ev n` 안에 첫 번째 인수의 값인
`n`이 등장한다.

이런 의존 타입은 대부분의 주류 프로그래밍 언어에는 없지만 프로그래밍에도 유용하다. 지난 수십 년간 함수형 프로그래밍 분야에서 의존
타입을 활발히 연구해 온 데서도 이를 알 수 있다.

함의(`→`)와 전칭 양화(`∀`)는 모두 근거를 다루는 함수에 대응한다. 사실 둘은 같은 원리다. 뒤쪽 타입이 앞쪽 인수에 의존하지 않아
화살표 왼쪽 타입의 인수에 이름을 붙일 필요가 없는 경우, `∀`를 줄여 쓴 표기가 `→`다.

```
  ∀ (x : Nat), Nat
= ∀ (_ : Nat), Nat
= Nat → Nat
```

뒤쪽 타입이 인수에 의존할 때는 `(n : Nat) → ...`처럼 이름을 붙인 화살표로 쓸 수도 있다. 결과가 명제가 아니라 데이터일 때는 보통
이렇게 쓴다.
-/

example : (∀ (_ : Nat), Nat) = (Nat → Nat) := rfl

/-!
예를 들어 다음 명제를 보자.

```
∀ n, ∀ (h : Ev n), Ev (n + 2)
```

이 명제를 타입으로 갖는 증명 항은 두 인수를 받는 함수다. 하나는 수 `n`이고 다른 하나는 `n`이 짝수라는 근거 `h`다. 그런데 명제의
나머지 부분에는 `h`가 등장하지 않으므로 굳이 이름을 지을 필요가 없다. 실제 이름 자리에 익명 식별자 `_`를 써서 다음처럼 적을 수
있다.
-/

def ev_plus2'' : Prop := ∀ n, ∀ (_ : Ev n), Ev (n + 2)

/-!
같은 내용을 더 익숙한 표기로 쓰거나, `∀` 대신 이름 붙인 화살표로 쓰면 다음과 같다.
-/

def ev_plus2 : Prop := ∀ n, Ev n → Ev (n + 2)
def ev_plus2' : Prop := (n : Nat) → Ev n → Ev (n + 2)

example : ev_plus2 = ev_plus2'' := rfl
example : ev_plus2 = ev_plus2' := rfl

/-!
일반적으로 `P → Q`는 `∀ (_ : P), Q`를 간단히 적은 표기다.

## 전술로 프로그래밍하기

전술 스크립트를 실행하지 않고 항을 직접 제시해 증명을 만들 수 있다면, 반대로 항을 직접 쓰지 않고 전술로 프로그램을 만들 수도
있을까?

물론 가능하다!
-/

def add2 : Nat → Nat := by
  intro n
  show_term apply Nat.succ
  -- ==> refine Nat.succ ?_
  show_term apply Nat.succ
  -- ==> refine Nat.succ ?_
  exact n

#print add2
-- ==> def LF.ProofObjects.add2 : Nat → Nat :=
--     fun n => n.succ.succ

#eval add2 2
-- ==> 4

example : add2 2 = 4 := rfl

/-!
`:=` 뒤에 항 대신 `by`를 적었다는 점을 보자. 이렇게 하면 Lean은 전술 모드로 들어가 `Nat → Nat` 타입의 객체를 만든다. 또 `theorem`이
아니라 `def`를 썼다. `def`로 정의한 이름은 펼칠 수 있으므로 보통 함수처럼 계산에 사용할 수 있다. `theorem`은 명제에만 쓴다. 여기에
쓰려고 하면 Lean은 `type of theorem ... is not a proposition`이라는 오류를 낸다. 정리는 증명을 한 번 검사하고 나면 명제가 성립한다는
사실만 중요하므로, Lean은 보통 그 증명의 내부를 다시 들여다보지 않는다.

이 기능은 주로 의존 타입을 가진 함수를 작성할 때 유용하다. 이 책에서는 그런 함수를 더 깊이 다루지는 않지만, 이 예만으로도 Lean의
기본 원리가 서로 독립적으로, 또 일관되게 적용된다는 점을 볼 수 있다.
-/

/-!
## 귀납적 타입으로 정의하는 논리 연결사

지금까지 본 논리 연결사는 대부분 귀납적 정의로 표현할 수 있다. 실제로 Lean에 내장된 것은 전칭 양화뿐이며, 함의는 그 특수한
경우다. 나머지 연결사는 귀납적으로 정의하거나, 그렇게 정의한 것을 이용해 정의한다. 예를 들어 `¬P`는 `P → False`의 줄임말이다.

어떻게 정의하는지 살펴보자. 라이브러리의 이름과 겹치지 않도록 직접 정의하는 연결사에는 `Conj`, `Disj`, `Ex`, `Truth`, `Falsity`라는
이름을 붙인다.

### 논리곱

`P ∧ Q`를 증명하려면 `P`의 근거와 `Q`의 근거를 모두 제시해야 한다. 따라서 `P ∧ Q`의 증명 객체를 `P`의 증명 하나와 `Q`의 증명 하나로
이루어진 순서쌍으로 정의하는 것이 자연스럽다. 이를 정의하면 다음과 같다.
-/

inductive Conj (P Q : Prop) : Prop where
  | intro : P → Q → Conj P Q

/-!
`P ∧ Q`는 라이브러리의 `And`를 나타내는 표기다. `And`는 `structure`로 선언되어 있다. 생성자가 `And.intro` 하나뿐이고 그 인수에
`left`, `right`라는 이름이 붙은 귀납적 타입이라는 뜻이다. 다형성을 다룬 장에서 본 순서쌍 타입 `Prod`의 정의와 비교해 보자. 본질적인
차이는 `Prod`가 `Type`에 속하는 인수를 받아 `Type`을 만드는 데 비해 `And`는 `Prop`에 속하는 인수를 받아 `Prop`을 만든다는 점이다.
-/

#print And
-- ==> structure And (a b : Prop) : Prop
--     number of parameters: 2
--     fields:
--       And.left : a
--       And.right : b
--     constructor:
--       And.intro {a b : Prop} (left : a) (right : b) : a ∧ b

#print Prod
-- ==> structure Prod.{u, v} (α : Type u) (β : Type v) : Type (max u v)
--     number of parameters: 2
--     fields:
--       Prod.fst : α
--       Prod.snd : β
--     constructor:
--       Prod.mk.{u, v} {α : Type u} {β : Type v} (fst : α) (snd : β) : α × β

/-!
이 유사성을 알면 논리곱 가정에 `cases`를 적용하거나 `intro`, `rintro`, `obtain`에 패턴을 쓸 수 있는 이유도 분명해진다. 경우 분석은
`P ∧ Q`의 증명이 만들어질 수 있는 모든 경우를 살피는데, 여기서는 `intro` 생성자를 사용한 경우 하나뿐이다.
-/

theorem proj1' (h : Conj P Q) : P := by
  cases h with
  | intro p _ => exact p

/-!
마찬가지로 `constructor` 전술은 귀납적으로 정의한 명제라면 무엇에든 적용할 수 있다. 목표에 맞는 첫 번째 생성자를 적용하고 그 인수들을
하위 목표로 남긴다. `Conj`처럼 생성자가 정확히 하나인 명제라면 바로 원하는 동작이다. `↔`도 `mp`와 `mpr` 두 필드로 이루어진
구조체이므로 여기에도 쓸 수 있다.
-/

theorem and_comm (P Q : Prop) : Conj P Q ↔ Conj Q P := by
  constructor
  · intro ⟨p, q⟩
    constructor
    · exact q
    · exact p
  · intro ⟨q, p⟩
    constructor
    · exact p
    · exact q

/-!
지금까지 전술로 논리곱을 다룰 수 있었던 이유가 이 귀납적 정의에 있다. 패턴 매칭으로 증명을 직접 만들 수도 있다. 여기부터는
라이브러리의 `∧`를 쓴다. 꺾쇠괄호 `⟨p, q⟩`는 패턴으로 쓰든 식으로 쓰든 `And.intro p q`를 뜻한다.
-/

def proj1'' (h : P ∧ Q) : P :=
  match h with
  | ⟨p, _⟩ => p

def and_comm'_aux (h : P ∧ Q) : Q ∧ P :=
  match h with
  | ⟨p, q⟩ => ⟨q, p⟩

def and_comm' (P Q : Prop) : P ∧ Q ↔ Q ∧ P := ⟨and_comm'_aux, and_comm'_aux⟩

/-!
`And`는 구조체이므로 `h : P ∧ Q`의 두 요소는 `h.left`와 `h.right`, 또는 `h.1`과 `h.2`로 꺼내도 된다.

#### 연습문제: 별 2개, 표준 (conj_fact)

다음 명제의 증명 객체를 작성한다.
-/

def conj_fact (P Q R : Prop) : P ∧ Q → Q ∧ R → P ∧ R := by sorry

/-!
### 논리합

논리합은 두 생성자로 귀납적으로 정의한다. 논리합의 왼쪽을 증명한 경우와 오른쪽을 증명한 경우가 각각 한 생성자에 대응한다.
-/

inductive Disj (P Q : Prop) : Prop where
  | left : P → Disj P Q
  | right : Q → Disj P Q

/-!
라이브러리에서 `P ∨ Q`는 `Or P Q`의 표기이고, `Or`의 생성자 이름은 `Or.inl`과 `Or.inr`이다.

이 선언을 보면 논리합 가정에 `cases`를 적용했을 때 하위 목표가 왜 그렇게 생기는지 알 수 있다. 두 목표의 형태가 두 생성자의 형태에
각각 대응하기 때문이다.

여기서도 전술 없이 논리합이 등장하는 정리의 증명 객체를 직접 작성할 수 있다.
-/

def inj_l : P → Disj P Q := fun p => Disj.left p

/-!
`left`와 `right` 전술은 생성자가 정확히 두 개인 귀납적 타입이면 어디에나 쓸 수 있다. 각각 첫 번째와 두 번째 생성자를 적용할 뿐이다.
-/

def inj_l' (p : P) : Disj P Q := by
  show_term left
  -- ==> refine Disj.left ?_
  exact p

/-!
논리합의 제거 규칙을 먼저 항으로, 다음에는 전술로 써 보자.
-/

def or_elim {P Q R : Prop} (h : Disj P Q) (f : P → R) (g : Q → R) : R :=
  match h with
  | .left p => f p
  | .right q => g q

theorem or_elim' (P Q R : Prop) : Disj P Q → (P → R) → (Q → R) → R := by
  intro h f g
  cases h with
  | left p => exact f p
  | right q => exact g q

/-!
#### 연습문제: 별 2개, 표준 (or_commut')

다음 명제의 증명 객체를 작성한다. 라이브러리에서 `∨`의 생성자는 `Or.inl`과 `Or.inr`임을 기억하자.
-/

def or_commut' (P Q : Prop) : P ∨ Q → Q ∨ P := by sorry

/-!
### 존재 양화

존재 명제의 근거를 제시하려면 증인 `a`와 그 `a`가 성질 `P`를 만족한다는 증명을 한데 묶는다.
-/

inductive Ex {α : Type} (P : α → Prop) : Prop where
  | intro (a : α) : P a → Ex P

/-!
정의를 조금 더 자세히 보자. 핵심은 `Ex P` 꼴의 명제를 만드는 타입 형성자 `Ex`다. 여기서 `P` 자체는 `α` 타입의 증인 값을 명제로
보내는 함수다. 생성자 `Ex.intro`는 증인 `a`와 `P a`의 증명을 받아 `Ex P`의 근거를 만든다.

라이브러리에서는 이를 `Exists`라고 하며, `∃ x, p x`는 `Exists (fun x => p x)`의 표기다. `∃ x y, p x y`처럼 변수 여러 개를 한꺼번에
묶을 수도 있다.

익숙한 표기 `∃ n, Ev n`을 풀어 쓰면 `Exists`가 들어간 다음 식이 된다.
-/

#check Exists (fun n => Ev n)
-- ==> ∃ n, Ev n : Prop

/-!
`Exists`를 사용해 증명 객체를 직접 정의하면 다음과 같다. `Exists.intro 4 (...)` 대신 익명 생성자 `⟨4, ...⟩`를 써도 뜻은 같다.
-/

def some_nat_is_even : ∃ n, Ev n := Exists.intro 4 (Ev.step (Ev.step Ev.zero))

/-!
#### 연습문제: 별 2개, 표준 (ex_ev_Sn)

다음 명제의 증명 객체를 작성한다.
-/

def ex_ev_Sn : ∃ n, Ev (n+1) := by sorry

/-!
증명 항 안에서 존재 명제의 근거를 분해할 때는 패턴 매칭을 쓰면 된다. 패턴은 중첩할 수 있으므로 존재 명제 안에 든 논리합까지 한
번에 나눌 수 있다.
-/

def dist_exists_or_term {α : Type} (P Q : α → Prop) :
    (∃ x, P x ∨ Q x) → (∃ x, P x) ∨ (∃ x, Q x)
  | ⟨x, .inl p⟩ => .inl ⟨x, p⟩
  | ⟨x, .inr q⟩ => .inr ⟨x, q⟩

/-!
#### 연습문제: 별 2개, 표준 (ex_match)

다음 명제의 증명 객체를 작성한다.
-/

def ex_match {α : Type} (P Q : α → Prop) :
    (∀ x, P x → Q x) → (∃ x, P x) → (∃ x, Q x) := by sorry

/-!
### `True`와 `False`

명제 `True`의 귀납적 정의는 간단하다. 여기서는 같은 정의에 `Truth`라는 이름을 붙인다.
-/

inductive Truth : Prop where | intro

/-!
생성자는 하나뿐이다. 따라서 `Truth`의 증명은 모두 같고, 그 증명을 받아도 새로운 정보를 얻지는 못한다.

#### 연습문제: 별 1개, 표준 (p_implies_true)

다음 명제의 증명 객체를 작성한다.
-/

def p_implies_true (P : Prop) : P → Truth := by sorry

/-!
`False`의 정의도 간단하다. 얼핏 보면 문법이 잘못된 것처럼 보일 만큼 간단하다! 여기서는 `Falsity`라고 부른다.
-/

inductive Falsity : Prop

/-!
`Falsity`는 생성자가 하나도 없는 귀납적 타입이다. 따라서 그 근거를 만들 방법도 없다. 예를 들어 `def contra : Falsity := ...`의
빈자리는 무엇으로 채워도 성공하지 못한다. `#check_failure` 명령은 식이 받아들여지지 않는다는 것을 확인하고 오류 메시지를 보여 준다.
-/

#check_failure (42 : Falsity)
-- ==> numerals are data in Lean, but the expected type is a proposition
--       Falsity : Prop

/-!
그렇지만 패턴 매칭으로 `Falsity`를 분해할 수는 있다. 생성자가 없으므로 일치할 패턴도 없다. 그래서 분기가 하나도 없는 패턴 매칭이
되고, Lean에서는 이를 `nomatch h`라고 쓴다.
-/

def false_implies_zero_eq_one (h : Falsity) : 0 = 1 := nomatch h

/-!
평가할 분기가 하나도 없으므로 `nomatch` 식에는 `0 = 1`을 포함해 원하는 타입을 줄 수 있다. 다행히 함수에 전달할 `Falsity` 타입의
값을 만들 수 없으므로 이 식이 실제로 평가될 일은 결코 없다.

#### 연습문제: 별 1개, 표준 (ex_falso_quodlibet')

다음 명제의 증명 객체를 작성한다.
-/

def ex_falso_quodlibet' (P : Prop) : Falsity → P := by sorry

/-!
## 동등성

Lean의 동등성 관계조차 내장된 것이 아니다. `a = b`는 `Eq a b`의 표기이고 `Eq`는 귀납적 명제다. 따라서 직접 정의할 수도 있다. 기호
`==`는 이미 불리언 상등 비교에 쓰이므로 여기서는 `Equal`이라는 이름을 붙인다.
-/

inductive Equal {α : Type} : α → α → Prop where
  | refl (x : α) : Equal x x

/-!
이 정의는 라이브러리 정의를 조금 바꾼 것이다. 타입 `α`가 주어지면 “`x`와 `y`가 같다”라는 명제들의 족을 정의하며, `α`에서 고른 값의
쌍(`x`와 `y`)이 각 명제를 가리키는 인덱스가 된다. 이 명제족에서 근거를 만드는 방법은 하나뿐이다. 생성자 `Equal.refl`에 값 하나
`x : α`를 적용하면 `x`가 `x`와 같다는 근거를 얻는다.

따라서 `Equal x y` 꼴이라도 `x`와 `y`가 같지 않으면 그 타입에는 값이 없다.

`Equal.refl`로 `Equal 2 2`의 근거를 만들 수 있다. 그렇다면 `Equal (1 + 1) 2`의 근거도 만들 수 있을까? 그렇다. 심지어 같은 근거를
그대로 쓰면 된다!
-/

example : Equal 2 2 := Equal.refl 2
example : Equal (1 + 1) 2 := Equal.refl 2

/-!
Lean이 간단한 계산 규칙에 따라 정의상 같은(definitionally equal) 두 항을 ‘같다’고 취급하기 때문이다. 함수 적용을 평가하고, 이름을 그
정의로 펼치고, `match` 식을 단순화하는 규칙 등이 있다.
-/

theorem four : Equal (2+2) (1+3) := by
  apply Equal.refl

/-!
라이브러리의 `=`에서 이 생성자는 `Eq.refl`이다. 지금까지 등식을 증명할 때 쓴 항 `rfl`은 본질적으로 `Eq.refl _`를 줄여 쓴 것이고, 전술
`rfl`은 이를 대신 적용해 준다.

전술로 등식을 증명할 때는 계산 규칙이 보통 `rfl`이나 `exact` 같은 전술 안에 숨어 있다. 이 전술들은 정의상 같기만 하면 서로 맞는
것으로 받아들인다. 다음처럼 증명 객체를 직접 작성하면 계산 규칙이 작동하는 모습을 바로 확인할 수 있다.
-/

def four' : Equal (2+2) (1+3) := Equal.refl 4

def singleton (x : α) : Equal ([] ++ [x]) (x :: []) := Equal.refl [x]

/-!
동등성의 증명에 패턴 매칭을 적용할 수도 있다.
-/

def eq_add {a b : Nat} (h : Equal a b) : Equal (a+1) (b+1) :=
  match h with
  | .refl _ => .refl (a+1)

/-!
`h : Equal a b`에 패턴 매칭하면 생성자가 `Equal.refl`뿐이므로 `a`와 `b`가 같을 수밖에 없다는 것을 안다. Lean은 만들어야 하는 타입에서
`b`를 `a`로 바꾼다. 따라서 원래 목표 `Equal (a+1) (b+1)`이 `Equal (a+1) (a+1)` 타입의 항을 만드는 문제로 바뀐다. 이 항은
`Equal.refl (a+1)`이다.

전술 증명에서는 익숙한 `rw`와 `rfl`을 쓰려고 하면 어려움이 생긴다. `rw`는 `=`와 `↔`에는 작동하지만 직접 정의한 `Equal`에는 작동하지
않는다. `rfl`은 반사적이라고 Lean에 알려 준 관계에만 작동한다. 대신 `cases`와 `exact`를 쓰면 간단하다.
-/

theorem eq_add' {a b : Nat} : Equal a b → Equal (a+1) (b+1) := by
  intro h
  fail_if_success rw [h]     -- 직접 정의한 관계에는 작동하지 않는다
  cases h                    -- 목표에서 `b`가 `a`로 바뀌었다!
  fail_if_success rfl        -- 직접 정의한 관계에는 작동하지 않는다
  exact Equal.refl _

/-!
`Equal.refl`에 `refl` 속성을 붙여 등록하면 `rfl` 전술도 작동한다. 여기서는 `local`을 써서 효력을 섹션 안으로 한정했다.
-/

section
attribute [local refl] Equal.refl

example (a : Nat) : Equal (a+1) (a+1) := by rfl
end

/-!
#### 연습문제: 별 2개, 표준 (eq_cons)

다음 정리의 증명 객체를 작성한다. 동등성을 나타내는 가정에 패턴 매칭을 사용한다.
-/

def eq_cons {x y : α} {xs ys : List α} : Equal x y → Equal xs ys → Equal (x::xs) (y::ys) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (equality__leibniz_equality)

동등성의 귀납적 정의에서 라이프니츠 동등성이 따라온다. 즉, “`x`와 `y`가 같다”면 `x`에 대해 참인 모든 성질 `P`가 `y`에 대해서도
참이다. 이를 증명한다.
-/

theorem equality__leibniz_equality {x y : α} :
    Equal x y → ∀ P : α → Prop, P x → P y := by sorry

/-!
#### 연습문제: 별 2개, 표준 (equality__leibniz_equality_term)

앞 연습문제의 증명 객체를 작성한다. 익명 함수와 패턴 매칭만 있으면 된다. 앞 문제의 전술이 만들어 낸 큰 증명 항은 필요 이상으로
복잡하다. `#print equality__leibniz_equality`로 확인해 보자. 힌트: 가능한 한 일찍 패턴 매칭을 적용한다.
-/

def equality__leibniz_equality_term {x y : α} :
    Equal x y → ∀ P : α → Prop, P x → P y := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (leibniz_equality__equality)

동등성의 귀납적 정의가 실제로 라이프니츠 동등성과 동치임을 보인다. 힌트: 증명은 아주 짧다. 전건에 대입할 성질 `P`를 잘 고르는 것이
거의 전부다.
-/

theorem leibniz_equality__equality {x y : α} :
    (∀ P : α → Prop, P x → P y) → Equal x y := by sorry

/-!
### `cases` 전술 다시 살펴보기

지금까지 등식 가정에도, 귀납적으로 정의한 명제의 가정에도 `cases`를 사용했다. 이제 등식 자체도 귀납적으로 정의한 명제라는 사실을
알았으니 `cases`의 작동 방식을 더 자세히 살펴볼 수 있다.

일반적으로 `cases` 전술은 다음과 같이 작동한다.

  - 귀납적으로 정의된 타입 `P`를 갖는 가정 `h`를 받는다.
  - `P`의 정의에 등장하는 각 생성자 `C`마다 다음 작업을 한다.
      - `h`가 `C`로 만들어졌다고 가정하는 새 하위 목표를 만든다.
      - `C`의 인수(전제)들을 하위 목표의 문맥에 추가 가정으로 넣는다.
      - `C`의 결론(결과 타입)을 `h`의 타입과 맞추어 보고, `C`를 적용할 수 있으려면 어떤 등식들이 성립해야 하는지 구한다.
      - 문맥과 목표 전체에서 변수를 바꾸어 그 등식들을 푼다.
      - `n + 1 = 0` 같은 등식이 나와 등식들을 만족시킬 수 없다면 해당 하위 목표를 즉시 해결한다.

예: `∨`로 만든 가정에 `cases`를 적용하면 생성자가 두 개이므로 하위 목표도 두 개 생긴다. 두 생성자의 결론(결과 타입)인 `P ∨ Q`는
`P`나 `Q`의 형태를 제한하지 않으므로 하위 목표에서 바뀌는 것은 없다.

예: `∧`로 만든 가정은 생성자가 하나뿐이므로 하위 목표도 하나만 생긴다. 이번에도 생성자의 결론(결과 타입)인 `P ∧ Q`가 `P`나 `Q`의
형태를 제한하지 않으므로 바뀌는 것은 없다. 다만 생성자에 인수가 두 개 있으므로 하위 목표의 문맥에서 이 두 인수를 볼 수 있다.

예: `=`로 만든 가정도 생성자가 하나여서 하위 목표가 하나만 생긴다. 그러나 이번에는 `Eq.refl`의 형태에서 새로운 정보를 얻는다. `=`의 두
인수가 같아야 한다는 것이다! 둘 중 하나가 변수라면 `cases`는 이 사실을 이용해 그 변수를 모두 바꾼다.
-/

example (a b : Nat) (h : a = b) : b = a := by
  cases h
  -- ⊢ a = a
  rfl

/-!
예: `h : Ev (n + 2)`에서 생성자 `Ev.zero`를 쓰려면 `n + 2 = 0`이어야 하는데 이는 불가능하므로 해당 경우가 사라진다. `Ev.step`의 경우만
남고, 문맥에 `Ev n`의 근거가 추가된다. `Ev 1`에는 어느 생성자도 맞지 않으므로 남는 경우가 하나도 없다.
-/

example (n : Nat) (h : Ev (n + 2)) : Ev n := by
  cases h with
  | step h' => exact h'

example (h : Ev 1) : False := by
  cases h

/-!
등식을 풀 수도, 모순임을 보일 수도 없을 때가 있다. 예를 들어 `h : Ev (a * b)`에서 생성자 `Ev.zero`를 쓰려면 `a * b = 0`이어야 한다.
이때 `cases h`는 `Dependent elimination failed`라는 메시지를 내며 실패한다. 문제가 되는 식에 먼저 이름을 붙이면 등식이 보통의 가정으로
남아 해결된다.
-/

example (a b : Nat) (h : Ev (a * b)) : a * b ≠ 1 := by
  fail_if_success cases h
  generalize hk : a * b = k at h
  cases h with
  | zero => exact fun h01 => nomatch h01      -- hk : a * b = 0
  | step _ => exact fun h01 => nomatch h01    -- hk : a * b = n + 2

/-!
## Lean에서 신뢰해야 하는 기반

자동화된 증명 보조기를 사용할 때면 “이 도구를 왜 믿어도 될까?”라는 질문이 생긴다. 구현에 버그가 있어 도구가 내놓는 모든 추론을
의심해야 한다면 어떻게 할까?

이런 우려를 완전히 없앨 수는 없지만 Lean에는 커리-하워드 대응이라는 든든한 토대가 있다. 명제는 타입이고 증명은 항이므로, 어떤 항이
특정 명제의 올바른 증명인지 확인하는 일은 그 항의 타입 검사로 귀결된다. Lean에서 이 일을 맡은 부분을 커널이라고 한다. 커널은 시스템의
나머지 부분에 비해 작고 구조가 단순하다. 따라서 Lean이 올바르게 작동한다고 믿기 위해 신뢰해야 하는 코드, 즉 ‘신뢰 컴퓨팅
기반(trusted computing base)’도 작다.

타입 검사기는 무슨 일을 할까? 기본적으로 함수 적용마다 인수가 기대한 타입과 실제로 일치하는지 확인한다. `match` 식의 각 분기가 분석
대상인 귀납적 타입의 생성자 패턴을 사용하는지, `match`의 모든 분기가 같은 타입을 반환하는지도 검사한다.

Lean에서는 이 일을 둘로 나누어 한다. 커널이 다루는 언어에는 `match`도 재귀 정의도 없다. 우리가 쓴 내용을 읽는 부분인 정교화기(elaborator)가
이 둘을 재귀자(recursor)의 적용으로 번역한다. 재귀자는 `Nat.rec`처럼 귀납적 타입마다 Lean이 생성하는 함수이며 다음 장의 주제다. 커널은
번역된 결과를 검사한다.

여기에 고려할 사항이 몇 가지 더 있다.

첫째, Lean에서는 타입 자체가 식일 수 있다. 따라서 검사기는 계산까지 고려해 타입을 비교해야 한다. 예를 들어 `Ev (2 + 2)`와 `Ev 4`는 같은
타입이다.

둘째, `match` 식은 모든 경우를 다루어야 한다. 가능한 생성자마다 분기가 있어야 한다는 뜻이다. 왜 그런지 다음 증명 객체 후보를 보자.
(`#guard_msgs` checks that the command after it produces exactly the message in the comment. `#guard_msgs`는 뒤따르는 명령이 주석에 적힌
메시지를 그대로 내는지 확인한다.)
-/

/--
error: Missing cases:
(Or.inr _)
-/
#guard_msgs in
example : ∀ P Q : Prop, P ∨ Q → P :=
  fun P Q (h : P ∨ Q) =>
    match h with
    | Or.inl p => p

/-!
여기서는 모든 타입이 올바르게 맞아떨어지지만 `match`가 `∨`의 생성자 중 하나만 고려한다. 재귀자 `Or.rec`는 생성자마다 인수를 하나씩
요구하므로, 이 정의를 번역할 수 없는 정교화기는 정의를 거부한다.

셋째, 각 재귀 함수는 종료해야 한다. 이 조건이 왜 꼭 필요한지 다음 증명 후보를 보자.

```
def infinite_loop {α : Sort u} (n : Nat) : α := infinite_loop n     -- rejected! / 거부된다!

theorem falso : False := infinite_loop 0
```

재귀 함수 `infinite_loop`는 원하는 어떤 타입 `α`에 대해서든 값을 반환한다고 주장한다. `Sort u`는 데이터 타입과 명제를 모두 아우른다.
만약 Lean이 `infinite_loop`를 허용하면 `falso`를 정의해 `False`의 근거를 만들 수 있다. 그래서 Lean은 `fail to show termination`이라는
메시지와 함께 `infinite_loop`를 거부한다. 재귀자는 생성자의 인수에 대해서만 재귀 호출하므로, 구조적으로 재귀하는 함수는 번역할 수 있지만
위 함수는 그럴 수 없다. 그 밖의 재귀 함수라면 어떤 양이 감소한다는 증명이 있어야 하고, Lean은 그 증명을 이용해 함수를 번역한다.
-/

/-- fail to show termination -/
#guard_msgs (substring := true) in
example : False :=
  let rec infiniteLoop (n : Nat) : False := infiniteLoop n
  infiniteLoop 0

/-!
Lean의 건전성은 전술이나 정교화기를 구현한 코드가 아니라 커널의 정확성에 달려 있다. 전술 구현에 버그가 있으면(실제로 가끔 있다) 잘못된
증명 항을 만들 수 있다. 하지만 선언이 끝나면 커널이 완성된 항을 처음부터 다시 검사한다. 이 검사를 통과한 증명을 갖는 정리만 환경에
추가되어 후속 증명에 사용할 수 있다.

마지막으로, 증명은 그것이 의존하는 공리만큼만 믿을 수 있다. 커널은 공리를 증명 없이 받아들인다. `#print axioms` 명령을 쓰면 어떤 공리에
의존하는지 볼 수 있다. 끝내지 않은 증명은 여기에 `sorryAx`로 나타난다. Lean 컴파일러로 판정 절차를 실행하는 `native_decide` 전술도 공리를
추가한다. 커널뿐 아니라 컴파일러까지 믿어야 하기 때문이다.
-/

#print axioms ev_4
-- ==> 'LF.ProofObjects.ev_4' does not depend on any axioms

#print axioms ev_8
-- ==> 'LF.ProofObjects.ev_8' depends on axioms: [sorryAx]     (until you solve the exercise / 연습문제를 풀기 전까지)

/-!
## 추가 연습문제

다음 정리들은 대부분 `Logic` 장에서 전술로 증명했다. 이번에는 각각의 증명 객체를 직접 작성한다.

#### 연습문제: 별 2개, 표준 (and_assoc)
-/

def and_assoc (P Q R : Prop) : P ∧ (Q ∧ R) → (P ∧ Q) ∧ R := by sorry

/-!
#### 연습문제: 별 3개, 표준 (or_distributes_over_and)
-/

def or_distributes_over_and (P Q R : Prop) : P ∨ (Q ∧ R) ↔ (P ∨ Q) ∧ (P ∨ R) := by sorry

/-!
#### 연습문제: 별 3개, 표준 (negations)
-/

def double_neg (P : Prop) : P → ¬¬P := by sorry

def contradiction_implies_anything (P Q : Prop) : (P ∧ ¬P) → Q := by sorry

def de_morgan_not_or (P Q : Prop) : ¬(P ∨ Q) → ¬P ∧ ¬Q := by sorry

/-!
#### 연습문제: 별 2개, 표준 (currying)
-/

def curry (P Q R : Prop) : ((P ∧ Q) → R) → P → Q → R := by sorry

def uncurry (P Q R : Prop) : (P → Q → R) → P ∧ Q → R := by sorry

/-!
## 증명 무관성 (심화)

`Logic` 장에서는 모든 입력에서 값이 같은 두 함수는 같다는 함수 외연성을 살펴보았다. 명제에 대해서도 비슷한 개념이 있다.
-/

def propositional_extensionality : Prop := ∀ P Q : Prop, (P ↔ Q) → P = Q

/-!
명제 외연성이란 두 명제가 동치, 즉 서로를 함의한다면 실제로 두 명제가 같다는 주장이다. 두 명제의 증명 객체는 구문적으로 다른 항일 수
있다. 그렇더라도 명제 외연성은 이 차이를 따지지 않는다. 함수 외연성이 함수 사이의 구문적 차이를 따지지 않는 것과 같다.

이는 Lean의 타입 이론 규칙만으로는 증명할 수 없다. 그래서 Lean은 세 표준 공리 가운데 하나인 `propext`로 이를 받아들인다.
-/

example : propositional_extensionality := fun _ _ h => propext h

/-!
다음 연습문제에서는 어디에 이 가정이 필요한지 드러나도록 `propext` 대신 가정으로 주어진 `propositional_extensionality`를 사용한다.

#### 연습문제: 별 1개, 심화 (pe_implies_or_eq)

명제 외연성에서 다음 결론이 따라옴을 증명한다.
-/

theorem pe_implies_or_eq : propositional_extensionality → ∀ P Q : Prop, (P ∨ Q) = (Q ∨ P) := by sorry

/-!
#### 연습문제: 별 1개, 심화 (pe_implies_true_eq)

명제 외연성을 가정할 때, 명제 `P`를 증명할 수 있으면 `P`가 `True`와 같음을 증명한다.
-/

theorem pe_implies_true_eq : propositional_extensionality → ∀ P : Prop, P → True = P := by sorry

/-!
#### 연습문제: 별 3개, 심화 (pe_implies_pi)

(출처: 이 정리와 증명 기법은 Gert Smolka의 2021년 원고 『Modeling and Proving in Computational Type Theory Using the Coq Proof
Assistant』에서 아이디어를 얻었다.)

명제 외연성에서 따라오는 또 하나의, 다소 뜻밖일 수 있는 결과는 증명 무관성이다. 하나의 명제에 대한 모든 증명 객체가 서로 같다는
뜻이다.
-/

def proof_irrelevance : Prop := ∀ (P : Prop) (a b : P), a = b

/-!
Lean에서 증명 무관성은 공리에 의존하지 않는다. 커널이 항을 비교하는 규칙 가운데 하나이기 때문이다. 같은 명제의 두 증명은 정의상 같으므로
`rfl`로 바로 증명된다.
-/

example : proof_irrelevance := fun _ _ _ => rfl

/-!
그래도 이 내장 규칙 없이 명제 외연성만으로 같은 결론이 나온다는 것을 확인해 볼 만하다. 이를 증명한다. `pe_implies_true_eq`로
`proof_irrelevance`의 명제 `P`가 `True`와 같음을 보인 뒤, 그 등식을 이용해 두 증명 객체 `a`와 `b`가 모두 `True.intro`일 수밖에 없음을
보인다. `subst`로 변수 `P`를 모두 `True`로 바꾼 다음 `a`와 `b`에 `cases`를 적용하면 된다. `rfl`로 가는 지름길을 써도 Lean은 막지 않으므로
스스로 주의해야 한다.
-/

theorem pe_implies_pi : propositional_extensionality → proof_irrelevance := by sorry

/-!
증명 무관성에는 대가가 따른다. `∃ n, Ev n`의 증명은 모두 같으므로, 데이터를 반환하는 함수의 결과가 증명에 어떤 증인이 들어 있는지에 따라
달라질 수는 없다. 그래서 Lean에서는 다른 명제를 증명할 때만 `∃`나 `∨`의 근거를 분해할 수 있고, `Nat` 같은 데이터를 계산할 때는 분해할 수
없다.
-/

example : (∃ n, Ev n) → Nat := by
  intro h
  fail_if_success cases h
  exact 0

end LF.ProofObjects
