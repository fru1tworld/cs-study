import SoftwareFoundation.«06_SLF».ch06_Rules

/-!
# Basic: 분리 논리의 기본 증명
-/

namespace SLF.Basic

/-!
## 첫 예제

이 장에서는 예제를 통해 분리 논리의 기본 기능을 살펴본다. 예제 프로그램의 명세를 작성하고 검증하는
데 사용할 분리 논리 프레임워크는 이 책을 따라가면서 직접 구성한다.

프레임워크의 정의는 뒤의 장에 있다. 힙 술어는 `ch03_Hprop`, 함의는 `ch04_Himpl`, 언어와 그 의미론은
`ch05_Triples`, 추론 규칙은 이 파일이 불러오는 `ch06_Rules`에서 정의한다. 처음 읽을 때는 여기에 나오는
정의와 규칙을 일단 받아들이고, 그것들을 어떻게 조합하는지에 집중하면 된다.

### 프로그램의 표현

이 책에서 다루는 프로그램은 평범한 Lean 데이터 타입의 값이다. 프로그램 식의 타입은 `Term`이고 프로그램
값의 타입은 `Val`이다. 예를 들어 정수가 들어 있는 가변 셀의 값을 1 늘리는 함수 `incr`를 OCaml로
정의하면 다음과 같다.

```ocaml
let incr =
  fun p ->
    let n = !p in
    let m = n + 1 in
    p := m
```

Lean에서는 같은 프로그램을 `Term`과 `Val`의 생성자로 만든다. `Term.letE "n" a b`는 `let n = a in b`를,
`Term.seq a b`는 `a; b`를, `Term.app f x`는 함수 호출을, `Val.fn "p" body`는 `fun p -> body`를 나타낸다.
`!`나 `+` 같은 기본 연산은 `Val.prim op`라는 값이고, 이를 적용한 식은 `unary op x`와 `binary op x y`로
줄여 쓴다. 이 언어를 위한 전용 구문은 따로 두지 않았으므로 코드가 OCaml보다 길다. 대신 아래에 짧은
이름을 몇 개 정의해 읽기 쉽게 한다. 프로그램 변수는 문자열이어서 Lean 변수와 섞일 일이 없다.
-/

open SLF.Triples SLF.Hprop SLF.Rules

private abbrev variableTerm := Term.var
private def num (n : Int) := Term.val (.int n)
private abbrev bind := Term.letE
private abbrev seq := Term.seq
private def call (f : Val) (x : Term) := Term.app (.val f) x
private def get (p : Term) := unary .get p
private def setCell (p x : Term) := binary .set p x
private def unit := Term.val .unit

def incr : Val := .fn "p" <|
  bind "n" (get (variableTerm "p")) <|
  bind "m" (binary .add (variableTerm "n") (num 1)) <|
  setCell (variableTerm "p") (variableTerm "m")

/-!
이런 형태로 프로그램을 직접 작성하는 방법까지 익힐 필요는 없다. 이 책에서 다루는 프로그램은 모두 소스
코드가 제공된다.

프레임워크를 구현하고 프로그램에 관해 추론하는 일을 단순하게 하기 위해, 이 책에서는 모든 프로그램이
A-정규형(A-normal form)으로 작성되어 있다고 가정한다. 즉, 모든 중간 식에는 let 바인딩으로 이름을
붙인다.

### 증가 함수의 명세

`incr` 호출의 명세는 `triple t H Q` 형태의 술어인 ‘분리 논리 트리플’로 표현한다. 여기서 항 `t`는 함수
`incr`에 인자 `p`를 적용한 식이며, `call incr (.val (.loc p))`로 쓴다.

`H`와 `Q`는 각각 사전조건과 사후조건을 나타낸다. 이 트리플은 `H`를 만족하는 어떤 상태에서 시작하더라도
프로그램 `t`가 오류 없이 종료하고, 그 결과값과 최종 상태가 `Q`를 만족한다는 뜻이다. `ch05_Triples`에
있는 정의에서 이를 확인할 수 있다.

```lean
def triple (t : Term) (H : HProp Val) (Q : Post) := ∀ s, H s → Eval s t Q
```

판단 `Eval s t Q`는 “상태 `s`에서 `t`를 실행하면 언제나 종료하며, 그 결과값과 최종 상태가 `Q`를
만족한다”로 읽는다. 이 판단에는 언어의 구문마다 생성자가 하나씩 있다. 이 생성자들이 우리가 쓸 수 있는
가장 기본적인 추론 단계다.

`incr`의 명세는 다음 명제다.
-/

#check ∀ (p : Nat) (n : Int), triple (call incr (.val (.loc p)))
  (hsingle p (.int n))
  (fun _ => hsingle p (.int (n + 1)))

/-!
위 명세에서 `p`는 ‘위치’, 즉 증가 함수에 인자로 넘긴 참조 셀의 메모리 주소를 가리킨다. 위치는 자연수이고,
위치 `p`를 나타내는 프로그램 값은 `Val.loc p`다.

사전조건은 `hsingle p (.int n)`으로 쓴다. 이 분리 논리 술어는 위치 `p`에 값 `.int n`이 저장된 셀 하나로
이루어진 메모리 상태를 나타낸다. 교과서에서는 보통 `p ↦ n`으로 적는다. 이 예제에서 `n`은 정수이고
`Val.int n`은 그 정수에 대응하는 프로그램 값이다.

`incr`를 호출하면 위치 `p`에 있는 셀의 값이 1 늘어난다. 따라서 증가 연산을 마친 뒤의 메모리 상태는
술어 `hsingle p (.int (n + 1))`로 표현한다.

`incr`가 반환하는 단위값(unit)은 유용한 정보를 담고 있지 않다. 그래서 `incr` 명세의 사후조건은
`fun _ => ...` 형태로 쓴다. 반환된 단위값에 이름을 붙일 필요가 없다는 뜻이다.

명세는 보통 다음과 같은 순서로 작성한다.

  - 먼저 함수 인자를 양화한다. 이 예에서는 변수 `p`에 해당한다.
  - 입력 상태를 기술하는 데 쓰는 ‘유령 변수(ghost variable)’를 양화한다. 여기서는 `n`이다.
  - 함수 적용식에 술어 `triple`을 적용한다. 여기서 트리플이 동작을 명세하는 항은
    `call incr (.val (.loc p))`이다.
  - 사전조건으로 입력 상태를 기술한다. 여기서는 술어 `hsingle p (.int n)`이다.
  - 사후조건으로 반환값과 출력 상태를 함께 기술한다. 일반적인 형태는 `fun r => H'`이며, `r`은 반환값의
    이름이고 `H'`는 최종 상태를 나타낸다. 이 예에서는 `r` 자리에 밑줄을 쓰고 최종 상태를
    `hsingle p (.int (n + 1))`로 표현한다.

### 증가 함수의 검증

이제 `incr`가 명세를 만족함을 증명한다. 증명은 사실상 코드를 기호적으로 실행하는 과정이다. 프로그램의 첫
연산부터 마지막 연산까지 따라가며, 매 단계에서 다음 연산을 기술하는 규칙을 적용한다. `incr`에 필요한
규칙은 `ch06_Rules`에 있다.

| Rule | 의미 |
| --- | --- |
| `triple_app_fun` | 함수 본문으로 들어간다 |
| `triple_let` | 바인딩한 항을 먼저, 본문을 그다음에 다룬다 |
| `triple_get` | 셀의 값을 읽는다 |
| `triple_set` | 셀에 값을 쓴다 |

덧셈 같은 순수한 연산은 상태를 바꾸지 않는다. 다음 보조정리는 그런 연산의 결과를 묶는 `let`을 처리한다.
계산 결과가 어떤 값 `v`인지만 밝히면 된다.
-/

theorem eval_let_pure {s : State} {x : String} {t body : Term} {Q : Post} (v : Val)
    (first : Eval s t (fun w h => w = v ∧ h = s)) (next : Eval s (subst x v body) Q) :
    Eval s (.letE x t body) Q := by
  apply Eval.letE first
  rintro w h ⟨hw, hh⟩
  subst w
  subst h
  exact next

/-!
증명은 다음과 같다. 커서를 각 줄 뒤에 놓고 목표가 어떻게 바뀌는지 살펴보자.
-/

theorem triple_incr (p : Nat) (n : Int) : triple (call incr (.val (.loc p)))
    (hsingle p (.int n)) (fun _ => hsingle p (.int (n + 1))) := by
  -- `incr`의 본문으로 들어간다.
  apply triple_app_fun
  -- 읽기 `!p`는 `p`에 저장된 값을 반환한다.
  apply triple_let (triple_get p (.int n))
  rintro v s ⟨rfl, hs⟩
  -- 덧셈은 `n + 1`을 계산한다.
  apply eval_let_pure (.int (n + 1)) (Eval.add ⟨rfl, rfl⟩)
  -- 쓰기는 셀의 값을 `n + 1`로 바꾼다.
  exact triple_set p (.int n) (.int (n + 1)) s hs

/-!
`apply triple_let (triple_get p (.int n))` 뒤에는 프로그램의 나머지 부분에 대한 목표가 하나 남는다. 그
사전조건은 읽기 연산의 사후조건이다. 즉 어떤 값 `v`가 반환되었고, `v`는 `.int n`과 같으며, 셀은 그대로
있다. `rintro v s ⟨rfl, hs⟩`는 트리플을 펼쳐 반환값과 현재 상태 `s`를 도입하고, `v`를 `.int n`으로 바꾼
뒤 `hs : hsingle p (Val.int n) s`를 남긴다. 여기부터 목표는 `Eval s _ _` 형태이고, 현재 상태는 가정
`hs`가 기술한다.

매 단계마다 남은 프로그램이 통째로 들어 있는 목표를 전부 읽을 필요는 없다. 현재 상태를 기술하는 가정과
다음에 실행할 연산만 보면 된다. 남은 프로그램에는 `subst "p" (Val.loc p) ...` 같은 치환이나 변수 이름을
비교하는 `if "n" = "p" then ... else ...`가 계산되지 않은 채 붙어 있을 때가 많다. Lean은 이를 그대로 보여
주지만, 규칙을 적용할 수 있는지 검사할 때는 모두 계산한다.

이로써 `incr`의 검증이 끝났다. 나중에 `incr`를 호출하는 함수를 검증할 때는 `incr`의 코드를 다시 볼 필요
없이 정리 `triple_incr`를 그 호출에 대한 규칙으로 사용하면 된다.

`call`은 표기를 줄이는 정의일 뿐이다. 함수 호출은 함수 값과 인자에 생성자 `Term.app`을 적용한 것이다.
-/

example (p : Nat) :
    call incr (.val (.loc p)) = Term.app (.val incr) (.val (.loc p)) := rfl

theorem triple_incr' (p : Nat) (n : Int) : triple (call incr (.val (.loc p)))
    (hsingle p (.int n)) (fun _ => hsingle p (.int (n + 1))) := triple_incr p n

/-!
### 자주 쓰는 단계의 짧은 이름

아래 네 매크로는 `Eval` 수준의 증명에 자주 나오는 단계에 짧은 이름을 붙인 것이다. 탐색을 수행하거나 힙
술어를 단순화하지는 않는다.
-/

/-- 함수 호출의 본문으로 들어가거나 재귀 호출을 한 번 펼친다. -/
scoped macro "xwp" : tactic => `(tactic| first | apply Eval.appFn | apply Eval.appFix)

/-- 값으로 계산이 끝나면 반환값과 힙이 사후조건을 만족하는지 증명한다. -/
scoped macro "xval" : tactic => `(tactic| apply Eval.val)

/-- 지정한 규칙이나 명세를 현재 목표에 적용한다. -/
scoped macro "xapp " rule:term : tactic => `(tactic| apply $rule)

/-- 불리언 조건의 값을 기준으로 두 분기를 나눈다. -/
scoped macro "xif " cond:term : tactic =>
  `(tactic| (apply Eval.ite; by_cases h : $cond = true <;> simp [h]))

/-!
`xapp`에는 언제나 사용할 명세를 직접 적어 주어야 한다. 다음 예에서는 위치 `p`의 셀 외에 `F`로 기술되는
다른 메모리도 있는 상태에 읽기 연산의 명세를 적용한다. 규칙 `triple_frame`은 양쪽에 `F`를 덧붙인다. 이
규칙은 이 장의 뒤에서 설명한다.
-/

example (p : Nat) (v : Val) (F : HProp Val) :
    triple (unary .get (.val (.loc p))) (hstar (hsingle p v) F)
      (fun r => hstar (fun h => r = v ∧ hsingle p v h) F) := by
  xapp (triple_frame F (triple_get p v))

/-!
### 값을 반환하는 함수

두 번째 예제로 간단한 산술 계산을 수행하는 함수의 명세를 작성해 보자. 아래 함수는 정수 인자 `n`을 받아
`a`를 `n + 1`로, `b`를 `n - 1`로 계산한 다음 합 `a + b`를 반환한다. 따라서 반환값은 언제나 `2 * n`이다.
-/

def example_let : Val := .fn "n" <|
  bind "a" (binary .add (variableTerm "n") (num 1)) <|
  bind "b" (binary .sub (variableTerm "n") (num 1)) <|
  binary .add (variableTerm "a") (variableTerm "b")

/-!
명세의 형태는 `triple (call example_let (num n)) H (fun r => H')`이다. 여기서 `r`은 `Val` 타입의
반환값이다.

사전조건 `H`는 입력 상태에 대해 무엇을 가정해야 하는지 나타낸다. 이 함수가 요구하는 것이 없으므로 빈
사전조건을 뜻하는 `hempty`를 쓴다. 프로그램이 `example_let`을 호출하기 전에 이미 데이터를 할당했을 수도
있지만, 함수는 그 데이터에 아무 영향도 주지 않는다.

사후조건은 함수가 무엇을 산출하는지 기술한다. 구체적으로는 함수가 반환하는 값과 메모리에서 할당하거나
접근하거나 갱신한 데이터를 함께 명세한다. `example_let`은 메모리를 건드리지 않으므로 메모리에 관한
사후조건은 빈 술어 `hempty`로 표현할 수 있다.

다만 사후조건을 `fun _ => hempty`로만 쓰면 호출이 반환하는 값에 대해서는 아무것도 알 수 없다. 반환값
`r`이 `2 * n`과 같다는 사실까지 명세하려면 사후조건을 `fun r => hpure (r = .int (2 * n))`이라고 쓴다.
술어 `hpure P`는 `Prop` 타입의 ‘순수 명제’ `P`를 사전조건이나 사후조건에 넣는다. 상태가 비어 있고 `P`가
성립한다는 뜻이다. 생성자 `Val.int`는 Lean의 정수 `2 * n`을 그에 대응하는 프로그램 값으로 바꾼다.

증명은 앞선 예제와 비슷하다. 본문으로 들어간 뒤 산술 연산 세 개를 차례로 처리한다. 마지막에는 계산된 식
`n + 1 + (n - 1)`이 명세에 적힌 `2 * n`과 같음을 보여야 한다. `congr 1`로 양변에서 생성자 `Val.int`를
벗기면 정수 등식이 남고, 이는 `omega`가 증명한다.
-/

theorem triple_example_let (n : Int) : triple (call example_let (num n)) hempty
    (fun v => hpure (v = .int (2 * n))) := by
  intro s hs
  xwp
  apply eval_let_pure (.int (n + 1)) (Eval.add ⟨rfl, rfl⟩)
  apply eval_let_pure (.int (n - 1)) (Eval.sub ⟨rfl, rfl⟩)
  apply Eval.add
  refine ⟨hs, ?_⟩
  congr 1
  omega

/-!
#### 연습문제: 별 1개, 표준, 특히 유용 (triple_quadruple)

함수 `quadruple`은 정수 `n`을 받아 그 네 배인 `4 * n`을 반환한다.
-/

def quadruple : Val := .fn "n" <|
  bind "m" (binary .add (variableTerm "n") (variableTerm "n")) <|
  binary .add (variableTerm "m") (variableTerm "m")

/-!
`quadruple`이 `4 * n`을 반환한다는 다음 명세를 앞선 증명과 같은 방식으로 검증하라.
-/

theorem triple_quadruple (n : Int) : triple (call quadruple (num n)) hempty
    (fun r => hpure (r = .int (4 * n))) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (triple_inplace_double)

함수 `inplace_double`은 정수에 대한 참조를 인자로 받아 값을 읽고, 원래 값의 두 배를 같은 셀에 저장한다.
-/

def inplace_double : Val := .fn "p" <|
  bind "n" (get (variableTerm "p")) <|
  bind "m" (binary .add (variableTerm "n") (variableTerm "n")) <|
  setCell (variableTerm "p") (variableTerm "m")

/-!
첫 번째 예제인 `triple_incr`의 방식을 따라 `inplace_double`을 검증하라.
-/

theorem triple_inplace_double (p : Nat) (n : Int) : triple (call inplace_double (.val (.loc p)))
    (hsingle p (.int n)) (fun _ => hsingle p (.int (n + n))) := by
  sorry

/-!
## 분리 논리의 연산자

### 두 참조 셀의 값 증가시키기

다음 함수는 참조 셀 두 개의 주소를 받아 두 셀의 값을 각각 1씩 늘린다. 인자가 두 개인 함수는 함수를
반환하는 함수로 나타낸다.
-/

def incr_two : Val := .fn "p" <| .fn "q" <|
  seq (call incr (variableTerm "p")) (call incr (variableTerm "q"))

/-!
이 함수의 명세는 `triple (call₂ incr_two (.loc p) (.loc q)) H (fun _ => H')` 형태다. `call₂`는 함수를 두
값에 적용한 식이며, 앞에서처럼 밑줄은 반환된 단위값을 나타낸다.

사전조건에는 두 참조 셀 `hsingle p (.int n)`과 `hsingle q (.int m)`을 기술한다. 두 셀이 서로 다름을
명시하려면 각 셀의 기술을 연산자 `hstar`로 연결한다. 분리 논리에서 `hstar`는 ‘분리 논리곱(separating
conjunction)’ 또는 ‘별표(star) 연산자’라고 부르며, 교과서에서는 `hstar H₁ H₂`를 `H₁ ∗ H₂`로 적는다.

사후조건도 같은 방식으로 최종 상태를 기술한다. 두 참조 셀의 값이 각각 1씩 증가했다는 뜻이다.

증명하기 전에 인자가 두 개인 호출에 대한 규칙이 필요하다. 이런 함수의 본문에 들어가려면 두 단계를 거친다.
첫 번째 적용이 중간 함수를 만들고, 그 함수를 두 번째 인자에 적용한다. 보조정리 `eval_curried`는 두
단계를 한 번에 처리한다. 가정 `y ≠ x`는 두 매개변수의 이름이 다르다는 뜻이며, 구체적인 문자열이면
`by decide`로 증명할 수 있다.
-/

private def call₂ (f : Val) (a b : Val) := Term.app (call f (.val a)) (.val b)
private def call₃ (f : Val) (a b c : Val) := Term.app (call₂ f a b) (.val c)

private theorem eval_curried {s : State} {x y : String} {a b : Val} {body : Term} {Q : Post}
    (hne : y ≠ x) (bodyEval : Eval s (subst y b (subst x a body)) Q) :
    Eval s (call₂ (.fn x (.fn y body)) a b) Q := by
  apply Eval.appLeft (R := fun v h => v = .fn y (subst x a body) ∧ h = s)
  · intro v e
    cases e
  · apply Eval.appFn
    simpa [subst, hne] using
      (Eval.fn ⟨rfl, rfl⟩ : Eval s (.fn y (subst x a body))
        (fun v h => v = .fn y (subst x a body) ∧ h = s))
  · rintro v h ⟨hv, hh⟩
    subst v
    subst h
    exact Eval.appFn bodyEval

/-!
명세 `triple_incr`는 값을 늘릴 셀 하나만 있는 상태를 기술하는데, 여기서는 셀이 두 개다. 규칙
`triple_frame F`는 트리플의 양쪽에 술어 `F`를 덧붙여 건드리지 않는 셀을 처리한다. 첫 번째 호출에서는
`q`의 기술이 `F`이고, 두 번째 호출에서는 `p`의 기술이 `F`다. 프레임은 `hstar`의 오른쪽에 붙으므로 필요한
셀을 왼쪽으로 옮길 때 교환 법칙 `hstar_comm`을 사용한다.
-/

theorem triple_incr_two (p q : Nat) (n m : Int) :
    triple (call₂ incr_two (.loc p) (.loc q)) (hstar (hsingle p (.int n)) (hsingle q (.int m)))
      (fun _ => hstar (hsingle p (.int (n + 1))) (hsingle q (.int (m + 1)))) := by
  intro s hs
  apply eval_curried (by decide)
  -- 첫 번째 호출. 프레임은 셀 `q`다.
  apply Eval.seq (triple_frame _ (triple_incr p n) s hs)
  intro _ h hh
  -- 두 번째 호출. 프레임은 셀 `p`다.
  rw [hstar_comm] at hh
  rw [hstar_comm (hsingle p _)]
  exact triple_frame _ (triple_incr q m) h hh

/-!
`hsingle p v`, `hempty`, `hstar H₁ H₂`와 같은 분리 논리 식을 ‘힙 술어’라고 부른다. 힙, 즉 메모리 상태에
관한 술어이기 때문이다.

### 같은 셀을 가리키는 인자

명세 `triple_incr_two`는 두 인자가 서로 다른 참조 셀을 가리킬 _때에만_ `incr_two` 호출의 동작을 기술한다.
같은 인자를 두 번 넘긴 호출에 대해서는 쓸모 있는 정보를 주지 않는다. 별표 연산자는 양쪽 피연산자가 서로
겹치지 않는 상태의 일부를 나타내도록 요구한다. 따라서 `hsingle p v`가 나타내는 상태는
`hstar (hsingle p v) (hsingle p w)`가 나타내는 상태와 일치할 수 없다.

그래도 두 인자가 같은 셀을 가리키는 호출에 `triple_incr_two`를 쓰려 하면 어떻게 될까? 실제로 이렇게
호출하는 연산 `aliased_call`을 살펴보자.
-/

def aliased_call : Val := .fn "p" <| .app (call incr_two (variableTerm "p")) (variableTerm "p")

/-!
`aliased_call`을 호출하면 `p`에 저장된 값은 `2`만큼 증가한다. 자연스러운 명세의 사전조건은
`hsingle p (.int n)`이고 사후조건은 `fun _ => hsingle p (.int (n + 2))`이다.

`triple_incr_two`에서 `q = p`로 두고 증명을 시도하면, 어떤 `m`에 대해 사전조건
`hstar (hsingle p (.int n)) (hsingle p (.int m))`을 제공해야 한다. 그런데 현재 상태는
`hsingle p (.int n)`이고, `m`이 무엇이든 이로부터 그 사전조건을 이끌어 낼 수 없다.
-/

theorem incr_two_aliased_stuck (p : Nat) (n m : Int) :
    ¬ SLF.Himpl.himpl (hsingle p (.int n))
      (hstar (hsingle p (.int n)) (hsingle p (.int m)) : HProp Val) := by
  intro entails
  have both := entails (Heap.single p (.int n)) rfl
  exact (SLF.Himpl.hstar_hsingle_same_loc p _ _ _ both).2

/-!
핵심은 `ch04_Himpl`의 `hstar_hsingle_same_loc`이다. 같은 위치에 분리된 셀이 두 개 있다는 것은 모순이다.
`triple_incr_two`가 두 참조가 서로 다른 셀을 가리키는 경우에만 맞는 명세라는 점이 문제다.

두 인자가 같은 셀을 가리키는 경우에는 `incr_two`에 대한 명세를 하나 더 작성하고 증명할 수 있다. 이
명세의 사전조건에서는 참조 셀 하나만 나타내고, 사후조건에서는 그 셀의 값이 2만큼 증가했다고 명시한다.
이번에는 두 호출이 같은 셀을 사용하므로 프레임이 필요 없다.
-/

theorem triple_incr_two_aliased (p : Nat) (n : Int) :
    triple (call₂ incr_two (.loc p) (.loc p)) (hsingle p (.int n)) (fun _ => hsingle p (.int (n + 2))) := by
  intro s hs
  apply eval_curried (by decide)
  apply Eval.seq (triple_incr p n s hs)
  intro _ h hh
  have hadd : n + 2 = n + 1 + 1 := by omega
  rw [hadd]
  exact triple_incr p (n + 1) h hh

/-!
이제 `incr_two`의 두 번째 명세를 이용해 `aliased_call`의 명세를 증명할 수 있다. 사용할 명세는 이름을
적어 고른다.
-/

theorem triple_aliased_call (p : Nat) (n : Int) : triple (call aliased_call (.val (.loc p)))
    (hsingle p (.int n)) (fun _ => hsingle p (.int (n + 2))) := by
  intro s hs
  xwp
  xapp (triple_incr_two_aliased p n)
  exact hs

/-!
같은 함수인데 두 인자가 같은 셀을 가리키는지에 따라 명세를 둘이나 써야 한다니 조금 아쉬울 수 있다. 분리
논리의 고급 기능을 이용하면 한 명세로 두 경우를 모두 다룰 수 있다. 다만 이렇게 간단한 함수에서는 명세를
따로 작성하고 각각 증명하는 편이 가장 쉽다.

### 참조 셀 두 개를 받아 하나의 값만 증가시키는 함수

다음 함수는 참조 셀 두 개의 주소를 받아 첫 번째 셀의 값만 1 늘린다. 여기서 흥미로운 점은 두 번째
인자로는 아무것도 하지 않는다는 사실이다.
-/

def incr_first : Val := .fn "p" <| .fn "q" <| call incr (variableTerm "p")

/-!
입력 상태와 출력 상태에 두 셀을 모두 적고, 셀 `q`는 바뀌지 않는다고 기술하면 이 함수의 명세를 작성할 수
있다. 증명은 `triple_incr_two`와 같은 방식이며 호출이 한 번뿐이다.
-/

theorem triple_incr_first (p q : Nat) (n m : Int) : triple (call₂ incr_first (.loc p) (.loc q))
    (hstar (hsingle p (.int n)) (hsingle q (.int m)))
    (fun _ => hstar (hsingle p (.int (n + 1))) (hsingle q (.int m))) := by
  intro s hs
  apply eval_curried (by decide)
  exact triple_frame _ (triple_incr p n) s hs

/-!
두 번째 참조는 함수를 실행할 때 전혀 쓰이지 않는다. 따라서 첫 번째 참조만 언급하는 명세도 성립한다.
-/

theorem triple_incr_first' (p q : Nat) (n : Int) : triple (call₂ incr_first (.loc p) (.loc q))
    (hsingle p (.int n)) (fun _ => hsingle p (.int (n + 1))) := by
  intro s hs
  apply eval_curried (by decide)
  exact triple_incr p n s hs

/-!
흥미롭게도 두 참조를 모두 언급하는 명세 `triple_incr_first`는 첫 번째 참조만 언급하는 명세
`triple_incr_first'`에서 유도할 수 있다. `triple_incr_first'`에 프레임 규칙을 적용하기만 하면 되며, 함수의
코드는 볼 필요가 없다.
-/

theorem triple_incr_first_derived (p q : Nat) (n m : Int) : triple (call₂ incr_first (.loc p) (.loc q))
    (hstar (hsingle p (.int n)) (hsingle q (.int m)))
    (fun _ => hstar (hsingle p (.int (n + 1))) (hsingle q (.int m))) :=
  triple_frame (hsingle q (.int m)) (triple_incr_first' p q n)

/-!
일반적으로 분리 논리에서 명세 트리플이 성립하면, 사전조건과 사후조건에 똑같은 힙 술어를 덧붙여도 그
트리플은 여전히 성립한다. 이를 ‘프레임’ 원리라고 한다. 모듈식 검증을 가능하게 해 주는 핵심 원리로, 이
책에서 다시 살펴볼 것이다.
-/

#check @triple_frame
-- ==> @triple_frame : ∀ {t : Term} {P : HProp Val} {Q : Post} (F : HProp Val),
--       triple t P Q → triple t (hstar P F) fun v => hstar (Q v) F

/-!
### 한 참조 셀에서 다른 셀로 값 옮기기

아래의 `transfer` 함수를 살펴보자. 이 책에서는 프레임워크의 구현을 단순하게 하기 위해 모든 중간 결과에
이름을 붙이는 A-정규형으로 프로그램을 작성한다는 점을 떠올리자. OCaml 문법으로 쓰면 본문은
`p := !p + !q; q := 0`이다.
-/

def transfer : Val := .fn "p" <| .fn "q" <|
  bind "n" (get (variableTerm "p")) <|
  bind "m" (get (variableTerm "q")) <|
  bind "s" (binary .add (variableTerm "n") (variableTerm "m")) <|
  seq (setCell (variableTerm "p") (variableTerm "s")) (setCell (variableTerm "q") (num 0))

/-!
#### 연습문제: 별 1개, 표준, 특히 유용 (triple_transfer)

`p`와 `q`가 서로 다른 참조를 나타낼 때 `transfer`의 동작을 명세하는 보조정리 `triple_transfer`를
증명하라. `triple_get`을 프레임과 함께 쓰면 사후조건이 `hstar (fun h => r = v ∧ hsingle p v h) F` 형태가
된다. 이를 분해해 등식 `r = v`를 꺼낸 뒤 상태의 기술을 다시 조립하면 된다.
-/

theorem triple_transfer (p q : Nat) (n m : Int) : triple (call₂ transfer (.loc p) (.loc q))
    (hstar (hsingle p (.int n)) (hsingle q (.int m)))
    (fun _ => hstar (hsingle p (.int (n + m))) (hsingle q (.int 0))) := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 특히 유용 (triple_transfer_aliased)

같은 참조를 두 인자에 모두 넘겼을 때 `transfer`의 동작을 명세하는 보조정리 `triple_transfer_aliased`를
증명하라.
-/

theorem triple_transfer_aliased (p : Nat) (n : Int) : triple (call₂ transfer (.loc p) (.loc p))
    (hsingle p (.int n)) (fun _ => hsingle p (.int 0)) := by
  sorry

/-!
### 할당 연산의 명세

값 `v`를 담은 메모리 셀을 할당하는 연산 `unary .alloc (.val v)`를 살펴보자. OCaml의 `ref v`에 해당한다.
이 연산은 트리플로 어떻게 명세할 수 있을까? 빈 상태에서도 할당할 수 있으므로 사전조건은 빈 힙 술어
`hempty`다. 사후조건에서는 반환값이 포인터 `p`이며 최종 상태를 `hsingle p v`로 기술할 수 있다고 명시해야
한다.

사후조건을 `fun p => hsingle p v`라고 쓰고 싶겠지만, 이렇게 하면 트리플의 타입이 맞지 않는다. 사후조건은
`Val` 타입의 프로그램 값을 받아야 하는데, 여기서 `p`는 `Nat` 타입의 주소이기 때문이다. 따라서
`fun (r : Val) => H'` 형태로 반환값 `r`을 받아, `r`이 위치 `p`에 대응하는 값이라는 사실을 표현해야 한다.
이 값은 `Val.loc p`로 쓴다. `Val.loc`는 위치를 프로그램 값의 문법 안에 넣어 주는 생성자다.

변수 `p`를 형식적으로 양화할 때는 힙 술어의 존재 한정사 `hexists`를 사용한다. 따라서 올바른 사후조건은
`fun r => hexists fun p => hstar (hpure (r = .loc p)) (hsingle p v)`이다.

증명에는 의미론의 생성자 `Eval.alloc`을 사용한다. 프로그램은 어떤 주소를 받을지 정할 수 없으므로, 이
생성자는 아직 할당되지 않은 _모든_ 주소 `p`에 대해 사후조건을 증명하라고 요구한다. `ch03_Hprop`의
보조정리 `hstar_hpure_l`에 따르면, 어떤 힙에서 `hstar (hpure P) H`가 성립하는 것은 `P`가 참이고 그 힙에서
`H`가 성립하는 것과 같다.
-/

theorem triple_ref (v : Val) : triple (unary .alloc (.val v)) hempty
    (fun r => hexists fun p => hstar (hpure (r = .loc p)) (hsingle p v)) := by
  intro s hs
  change s = Heap.empty at hs
  subst s
  exact Eval.alloc (fun p _ => ⟨p, (hstar_hpure_l _ _ _).mpr ⟨rfl, rfl⟩⟩)

/-!
함수가 포인터를 반환할 때마다 이런 형태의 사후조건이 나타난다. 자주 쓰는 이 식을 간결하게 적기 위해
`ch06_Rules`에서 함수 `locPost`를 정의한다. `locPost (fun p => H)`는 결과가 위치 `p`이고 상태가 `H`를
만족할 때 성립하는 사후조건이다. 결과값에 대한 패턴 매칭으로 정의했으므로, 결과가 `.loc p`임을 알면 곧바로
`H`로 계산된다.

이를 사용하면 명세 `triple_ref`를 다음처럼 줄여 쓸 수 있다.
-/

theorem triple_ref' (v : Val) : triple (unary .alloc (.val v)) hempty (locPost (fun p => hsingle p v)) :=
  SLF.Rules.triple_ref' v

/-!
`locPost`는 위치를 반환하는 함수에만 쓸 수 있다. 다른 타입에 대해서는 반환값을 명시적으로 양화한다. (이
책에서 설명하는 것과 비슷한 기법을 사용하는 도구 CFML은 타입 클래스를 이용해 이런 표기를 모든 반환
타입으로 일반화한다.)

### 더 큰 값을 담은 참조 셀 할당하기

함수 `ref_greater`는 `n`이 저장된 메모리 셀의 주소 `p`를 인자로 받아, `n + 1`이 들어 있는 새 메모리 셀을
할당하고 그 주소를 반환한다.
-/

def ref_greater : Val := .fn "p" <|
  bind "n" (get (variableTerm "p")) <|
  bind "m" (binary .add (variableTerm "n") (num 1)) <|
  unary .alloc (variableTerm "m")

/-!
`ref_greater`의 사전조건은 셀 `hsingle p (.int n)`이 존재한다고 명시한다. 사후조건은 원래 셀과
`hsingle q (.int (n + 1))`이라는 두 셀이 존재한다고 명시하며, 여기서 `q`는 함수가 반환한 위치다.

증명의 마지막 단계는 셀 `p`가 이미 있는 상태에서 이루어지는 할당이다. 보조정리 `freshCell`은 할당되지
않은 주소에 값을 쓰면 상태에 분리된 셀이 하나 추가된다고 말한다. 새 힙을 이루는 서로소인 두 조각을 직접
제시해 증명한다.
-/

private theorem freshCell {s : State} {p : Nat} (fresh : s.lookup p = none) (v : Val)
    {P : HProp Val} (hold : P s) : hstar (hsingle p v) P (s.write p (some v)) := by
  refine ⟨Heap.single p v, s, rfl, hold, ?_, Heap.ext_lookup ?_⟩
  · intro i
    by_cases e : i = p
    · exact Or.inr (by simpa [e] using fresh)
    · exact Or.inl (by simp [Heap.single, Heap.write, Heap.empty, e])
  · intro i
    by_cases e : i = p <;> simp [Heap.single, Heap.write, Heap.empty, Heap.union, e]

theorem triple_ref_greater (p : Nat) (n : Int) : triple (call ref_greater (.val (.loc p)))
    (hsingle p (.int n)) (locPost (fun q => hstar (hsingle p (.int n)) (hsingle q (.int (n + 1))))) := by
  apply triple_app_fun
  apply triple_let (triple_get p (.int n))
  rintro v s ⟨rfl, hs⟩
  apply eval_let_pure (.int (n + 1)) (Eval.add ⟨rfl, rfl⟩)
  apply Eval.alloc
  intro q fresh
  change hstar _ _ _
  rw [hstar_comm]
  exact freshCell fresh _ hs

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (triple_ref_greater_abstract)

아래는 `ref_greater`의 다른 명세다. 새로 할당한 참조 셀 `q`의 값이 정확히 얼마인지는 밝히지 않고 `p`의
값보다 크다는 사실만 사후조건에 담는다. 이를 위해 사후조건에 존재 한정된 변수 `m`을 도입하고 `m > n`을
명시한다. `triple_incr_first_derived`에서처럼 코드를 다시 살피지 말고 `triple_ref_greater`에서 이 명세를
유도하라.

힌트: `triple_conseq`를 쓰면 사전조건은 더 강한 것으로, 사후조건은 더 약한 것으로 바꿀 수 있다. `hpure P`는
명제를 분리 논리 술어에 넣는 방법이라는 점을 기억하자.
-/

theorem triple_ref_greater_abstract (p : Nat) (n : Int) :
    triple (call ref_greater (.val (.loc p))) (hsingle p (.int n))
      (locPost (fun q => hexists fun m : Int =>
        hstar (hpure (m > n)) (hstar (hsingle p (.int n)) (hsingle q (.int m))))) := by
  sorry

/-!
### 할당을 추론할 때 프레임 규칙이 해 주는 일

명세 `triple_ref'`를 떠올려 보자. 이 명세는 어떤 위치 `p`에 값 `v`가 담긴 메모리 셀을 할당하는 연산의
동작을 기술한다. 프레임 규칙에 따르면 이 명세의 사전조건과 사후조건에 같은 힙 술어를 덧붙여도 명세가
성립한다. 예를 들어 사전조건에 `hsingle q w`를 추가해 보자. 그러면 위치 `q`에 이미 셀이 할당된 상태에서
위치 `p`에 새 셀을 할당하는 동작을 기술하는 보조정리를 얻는다.

프레임 규칙을 적용하면 사후조건은 `fun r => hstar (locPost (fun p => hsingle p v) r) (hsingle q w)`가 된다.
그런 다음 결과 규칙 `triple_conseq`로 프레임을 `locPost` 안으로 옮긴다. 결과 `r`에 따라 경우를 나누면
`r`이 위치일 때는 양쪽 술어가 같아지고, 나머지 경우에는 불가능한 가정이 남는다.
-/

theorem triple_ref_with_frame (q : Nat) (w v : Val) : triple (unary .alloc (.val v))
    (hsingle q w) (locPost (fun p => hstar (hsingle p v) (hsingle q w))) := by
  refine triple_conseq (triple_frame (hsingle q w) (triple_ref' v)) ?_ ?_
  · rw [hstar_hempty_l]
    exact SLF.Himpl.himpl_refl _
  · intro r h hh
    cases r with
    | loc p => exact hh
    | _ =>
      obtain ⟨_, _, impossible, _⟩ := hh
      exact impossible.2.elim

/-!
이 사후조건에서 분리 논리곱은 위치 `p`와 `q`가 서로 다르다는 사실을 나타낸다. 이처럼 프레임 규칙에는
새로 할당한 데이터가 기존 데이터와 겹치지 않는다는 성질이 간접적으로 담겨 있다. 당연해 보일 수 있지만,
분리 논리 이전의 프로그램 검증 연구에서는 이 성질을 표현하기가 쉽지 않았다.

### 분리 논리에서의 메모리 해제

가장 단순한 형태의 분리 논리에서는 할당한 데이터를 언젠가는 모두 해제해야 한다. 그런데 OCaml은 가비지
컬렉터가 있는 언어이므로 프로그램 안에 명시적인 해제 연산이 없다.

따라서 OCaml 프로그램이 참조 셀을 할당했는데 그 셀을 사후조건에 기술하지 않으면 증명이 막힌다. 어디서
막히는지 살펴보고 해결 방법을 생각해 보자.

아래 함수는 참조 셀을 이용해 정수 `n`의 다음 수를 계산한다. 먼저 셀에 `n`을 저장하고, 셀 안의 값을 1
늘린 다음, 새 값을 읽어 반환한다.
-/

def succ_using_incr_attempt : Val := .fn "n" <|
  bind "p" (unary .alloc (variableTerm "n")) <|
  seq (call incr (variableTerm "p")) (get (variableTerm "p"))

/-!
이 함수의 호출은 빈 사전조건과 최종 결과가 `n + 1`이라는 사후조건으로 명세하는 것이 자연스럽다. 함수
안에서만 쓰는 참조 셀을 사후조건에 언급할 이유는 없어 보인다.
-/

/-- 할당한 셀을 반환하거나 해제하지 않아 증명할 수 없는 명세. -/
def triple_succ_using_incr_attempt : Prop :=
  ∀ n : Int, triple (call succ_using_incr_attempt (num n)) hempty (fun r => hpure (r = .int (n + 1)))

/-!
이 명제는 정의만 하고 참이라고 주장하지는 않는다. 증명이 마지막 단계에서 막히기 때문이다. 마지막 읽기를
마친 상태는 `hsingle p (.int (n + 1))`로 기술되지만, 사후조건 `hpure (r = .int (n + 1))`은 빈 상태를
요구한다. 참조 셀이 하나 있는 상태는 비어 있지 않으므로 앞의 술어에서 빈 술어로 가는 함의는 거짓이다.
-/

theorem hsingle_not_himpl_hempty (p : Nat) (v : Val) :
    ¬ SLF.Himpl.himpl (hsingle p v) (hempty : HProp Val) := by
  intro entails
  have same : Heap.single p v = Heap.empty := entails (Heap.single p v) rfl
  have atP := congrArg (fun h => h.lookup p) same
  simp [Heap.single, Heap.write, Heap.empty] at atP

/-!
이 문제를 해결하는 방법은 세 가지다. 첫 번째 방법은 참조 셀 `p`가 존재한다는 사실을 담도록 사후조건을
확장하는 것이다. 그러면 명세를 증명할 수 있다.
-/

theorem triple_succ_using_incr_attempt' (n : Int) :
    triple (call succ_using_incr_attempt (num n)) hempty
      (fun r => hstar (hpure (r = .int (n + 1))) (hexists (fun p => hsingle p (.int (n + 1))))) := by
  intro s hs
  xwp
  -- 할당.
  apply Eval.letE (triple_ref (.int n) s hs)
  rintro _ h ⟨p, cell⟩
  obtain ⟨rfl, hp⟩ := (hstar_hpure_l _ _ _).mp cell
  -- `incr` 호출.
  apply Eval.seq (triple_incr p n h hp)
  intro _ h hp
  -- 마지막 연산인 읽기의 사후조건을 약하게 만든다.
  apply eval_conseq (triple_get p _ h hp)
  rintro _ h ⟨rfl, hp⟩
  exact (hstar_hpure_l _ _ _).mpr ⟨rfl, p, hp⟩

/-!
하지만 이렇게 얻은 명세는 증명할 수 있어도 그다지 만족스럽지 않다. 사후조건에서 `p`를 언급하는 부분은
함수를 호출한 쪽에 아무 쓸모가 없다. 더구나 호출자의 힙 술어에도 이 셀이 따라붙으며, 이 술어를 버릴
방법도 없다.

두 번째 방법은 코드에 `unary .free p`라는 명시적인 해제 연산을 추가해 참조 셀을 해제하는 것이다.
OCaml에는 이 연산이 없지만, 분리 논리로 명시적 해제를 어떻게 추론하는지 보이기 위해 우리 언어에는
포함되어 있다.
-/

def succ_using_incr : Val := .fn "n" <|
  bind "p" (unary .alloc (variableTerm "n")) <|
  seq (call incr (variableTerm "p")) <|
  bind "x" (get (variableTerm "p")) <|
  seq (unary .free (variableTerm "p")) (variableTerm "x")

/-!
이 프로그램은 `p`를 언급하지 않고도 의도한 사후조건에 대해 검증할 수 있다. 아래 증명에서 중요한 부분은
`triple_free`를 쓰는 단계다. 이 명세는 힙 술어 `hsingle p _`를 소비하고 `hempty`를 남긴다. 마지막 단계에서
프로그램에는 반환값만 남으며, `xval`은 목표를 그 값에 대한 사후조건으로 바꾼다. 현재 상태가 비어 있고
반환값이 `.int (n + 1)`임을 보이면 된다.
-/

theorem triple_succ_using_incr (n : Int) : triple (call succ_using_incr (num n)) hempty
    (fun r => hpure (r = .int (n + 1))) := by
  intro s hs
  xwp
  apply Eval.letE (triple_ref (.int n) s hs)
  rintro _ h ⟨p, cell⟩
  obtain ⟨rfl, hp⟩ := (hstar_hpure_l _ _ _).mp cell
  apply Eval.seq (triple_incr p n h hp)
  intro _ h hp
  apply Eval.letE (triple_get p _ h hp)
  rintro _ h ⟨rfl, hp⟩
  -- `free` 호출이 셀을 소비한다.
  apply Eval.seq (triple_free p _ h hp)
  intro _ h empty
  -- 이제 프로그램에는 반환값만 남았다.
  xval
  exact ⟨empty, rfl⟩

/-!
가비지 컬렉션을 다루는 세 번째 방법은 분리 논리를 일반화하는 것이다. 이 변형에서는 특정 부류의 힙
술어를 증명 도중 언제든지 현재 상태에서 버릴 수 있다. 자세한 내용은 `Affine` 장에서 설명한다. 당분간은
`free`가 있는 언어를 가정한다.

### 참조 셀을 읽고 해제하기

함수 `get_and_free`는 참조 셀의 주소 `p`를 인자로 받는다. 셀에 저장된 값을 읽고 셀을 해제한 다음, 읽어 둔
값을 반환한다.
-/

def get_and_free : Val := .fn "p" <|
  bind "v" (get (variableTerm "p")) <|
  seq (unary .free (variableTerm "p")) (variableTerm "v")

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (triple_get_and_free)

함수 `get_and_free`의 정확성을 증명하라. 이 명세는 다음 장에서 사용한다.
-/

theorem triple_get_and_free (p : Nat) (v : Val) : triple (call get_and_free (.val (.loc p)))
    (hsingle p v) (fun r => hpure (r = v)) := by
  sorry

/-!
### 비결정성: 무작위 반환값의 명세

양의 정수 `n`에 대해 기본 연산 `unary .rand (.val (.int n))`은 `0` 이상 `n` 미만의 정수를 반환한다. 다음
트리플은 반환값 `r`이 `0 ≤ m`과 `m < n`을 만족하는 정수 `m`이라고 명시하여 이 연산의 동작을 기술한다.
생성자 `Eval.rand`는 그런 정수 모두에 대해 사후조건을 증명하라고 요구한다.
-/

theorem triple_rand (n : Int) (hn : 0 < n) : triple (unary .rand (.val (.int n))) hempty
    (fun r => hexists fun m : Int => hstar (hpure (r = .int m)) (hpure (0 ≤ m ∧ m < n))) :=
  fun _ hs => Eval.rand hn (fun m lo hi => ⟨m, (hstar_hpure_l _ _ _).mpr ⟨rfl, hs, lo, hi⟩⟩)

/-!
두 주사위를 던지는 과정을 모의 실행하고 두 눈의 합을 반환하는 함수 `two_dice`를 살펴보자.
-/

def two_dice : Val := .fn "u" <|
  bind "n1" (unary .rand (num 6)) <|
  bind "n2" (unary .rand (num 6)) <|
  bind "s" (binary .add (variableTerm "n1") (variableTerm "n2")) <|
  binary .add (variableTerm "s") (num 2)

/-!
#### 연습문제: 별 2개, 표준, 선택 (triple_two_dice)

함수 `two_dice`의 정확성을 증명하라. 힌트: `triple_rand 6 (by decide)`를 사용하라. 여기서 `by decide`는
부수 조건 `0 < 6`을 증명한다. 산술 증명 목표는 `omega`로 처리하라.
-/

theorem triple_two_dice : triple (call two_dice unit) hempty
    (fun r => hpure (∃ n : Int, r = .int n ∧ 2 ≤ n ∧ n ≤ 12)) := by
  sorry

/-!
## 재귀 함수

### 수학적 팩토리얼 함수의 공리화

다음 예제는 팩토리얼을 계산하는 프로그램이다. 프로그램의 동작을 명세하려면 정수에 대한 수학적 팩토리얼
함수가 필요하며, 이를 `facto`라고 하자. `0`과 `1`의 팩토리얼은 `1`이고, `n > 1`이면 `n`의 팩토리얼은
`n * facto (n - 1)`이다. 음수에서의 `facto` 값은 의도적으로 정하지 않아, 어떤 증명도 그 값에 의존할 수
없게 한다.

이를 위해 새 공리를 추가할 필요는 없다. `ch06_Rules`의 구조체 `FactorialSpec`은 함수와 두 등식을 묶은
것이다. `Nat`에 대한 재귀로 정의한 팩토리얼을 이용해 이 구조체의 원소가 존재함을 보인 뒤,
`Classical.choice`로 원소를 하나 고른다. 이렇게 고른 함수에 대해 알 수 있는 것은 두 등식을 만족한다는
사실뿐이다.
-/

private def factorialNat : Nat → Int
  | 0 => 1
  | n + 1 => (n + 1 : Nat) * factorialNat n

private theorem factorialExists : Nonempty FactorialSpec := by
  refine ⟨{ value := fun n => factorialNat n.toNat, init := ?_, step := ?_ }⟩
  · intro n hz ho
    have e : n = 0 ∨ n = 1 := by omega
    rcases e with rfl | rfl <;> rfl
  · intro n hn
    let k := (n - 1).toNat
    have h₁ : n.toNat = k + 1 := by dsimp [k]; omega
    have h₂ : ((k + 1 : Nat) : Int) = n := by dsimp [k]; omega
    rw [h₁, factorialNat, h₂]

/-- 팩토리얼의 두 등식을 만족하는 함수. 음수에서의 함수값은 알 수 없다. -/
private noncomputable def factorialSpec : FactorialSpec := Classical.choice factorialExists

noncomputable def facto (n : Int) : Int := factorialSpec.value n

theorem facto_init (n : Int) (lo : 0 ≤ n) (hi : n ≤ 1) : facto n = 1 :=
  factorialSpec.init n lo hi

theorem facto_step (n : Int) (hn : 1 ≤ n) : facto n = n * facto (n - 1) :=
  factorialSpec.step n hn

/-!
때로는 `facto (n + 1)` 형태의 식을 바로 정리하는 편이 편리하다. 다음 보조정리가 이를 표현한다.
-/

theorem facto_succ (i : Int) (hi : 0 ≤ i) : facto (i + 1) = (i + 1) * facto i := by
  simpa using facto_step (i + 1) (by omega)

/-!
### 가변 상태가 없는 부분 재귀 함수

준비 단계로 가변 상태를 사용하지 않는 재귀 함수부터 살펴보자. 프로그램 함수 `factorec`은 인자의
팩토리얼을 계산한다. 즉, 논리 함수 `facto`를 구현한다.

```ocaml
let rec factorec n =
  if n <= 1
    then 1
    else n * factorec (n-1)
```

같은 코드를 A-정규형으로 작성하면 조금 더 길어진다. 재귀 함수는 `Val.fix f x body`라는 값으로 나타내며,
`f`는 본문에서 함수 자신을 가리키는 이름이다.
-/

def factorec : Val := .fix "f" "n" <|
  bind "b" (binary .le (variableTerm "n") (num 1)) <|
  .ite (variableTerm "b") (num 1) <|
    bind "x" (binary .sub (variableTerm "n") (num 1)) <|
    bind "y" (.app (variableTerm "f") (variableTerm "x")) <|
    binary .mul (variableTerm "n") (variableTerm "y")

/-!
`n`에 대한 `factorec` 호출은 다음과 같이 명세할 수 있다.

  - 초기 상태는 비어 있다.
  - 최종 상태도 비어 있다.
  - `n ≥ 0`이면 반환값 `r`은 `r = .int (facto n)`을 만족한다.

`n < 0`인 경우에는 두 가지 선택지가 있다.

  - 이 경우에는 결과가 `1`이라고 명시한다.
  - 또는 `n ≥ 0`을 요구해 음수인 경우를 배제한다.

부분 함수의 명세를 예시하기 위해 여기서는 두 번째 방법을 택한다. 제약 조건 `n ≥ 0`을 표현하는 방법도 두
가지다.

  - 사전조건으로 `hpure (0 ≤ n)`을 사용한다.
  - 또는 빈 사전조건 `hempty`를 사용하고, `0 ≤ n`을 정리의 가정으로 둔다.

두 표현은 동치다. 여기서는 명세를 읽기 쉽고 증명도 간결하게 만드는 경우가 많은 두 번째 방식을 선호한다.

일반적으로 재귀 함수의 명세를 증명할 때는 정초 귀납법(well-founded induction)을 이용한다. 현재 입력에
대한 명세를 증명하면서, 그보다 ‘작은’ 모든 입력에 대해서는 명세가 이미 성립한다고 가정할 수 있다.
Lean에서는 정리가 증명 안에서 자기 자신을 사용하게 하는 것이 가장 간단하다. `termination_by n.toNat`은
자연수 `n.toNat`으로 입력의 크기를 잰다는 뜻이고, `decreasing_by omega`는 정리를 재귀적으로 사용하는
곳에서 그 크기가 더 작음을 증명한다. 재귀 정의를 정당화하는 것과 같은 방식이다.

증명을 한 단계씩 살펴보자. 재귀 호출을 추론할 때 정리 자신을 어떻게 사용하는지, 또 재귀 호출의 입력이 더
작다는 사실을 어떻게 증명하는지 확인한다. 증명 안의 주석은 프로그램의 순서를 따른다.
-/

theorem triple_factorec (n : Int) (hn : 0 ≤ n) : triple (call factorec (num n)) hempty
    (fun r => hpure (r = .int (facto n))) := by
  intro s hs
  xwp
  -- 불리언 조건 `n <= 1`.
  apply eval_let_pure (.bool (decide (n ≤ 1))) (Eval.le ⟨rfl, rfl⟩)
  apply Eval.ite
  by_cases small : n ≤ 1
  · -- “then” 분기. 반환값은 `1`이다.
    simp only [small, decide_true, ite_true]
    xval
    rw [facto_init n hn small]
    exact ⟨hs, rfl⟩
  · -- “else” 분기. 여기서는 `n > 1`이다.
    simp only [small, decide_false, Bool.false_eq_true, ite_false]
    apply eval_let_pure (.int (n - 1)) (Eval.sub ⟨rfl, rfl⟩)
    -- 재귀 호출. `n - 1`에 대해 이 정리 자신을 사용한다.
    apply Eval.letE (triple_factorec (n - 1) (by omega) s hs)
    rintro _ h ⟨hh, rfl⟩
    -- 곱셈은 `n * facto (n - 1)`을 계산한다.
    apply Eval.mul
    rw [facto_step n (by omega)]
    exact ⟨hh, rfl⟩
termination_by n.toNat
decreasing_by omega

/-!
조건을 검사한 결과는 불리언 값 `decide (n ≤ 1)`이다. 명제 `n ≤ 1`이 성립할 때만 `true`인 Lean의
불리언이다. 이 명제에 대해 경우를 나눈 뒤 `simp only`로 불리언을 계산해 해당하는 분기를 고른다. 재귀
호출에는 두 가지 사실이 필요하다. 명세가 요구하는 대로 `n - 1`이 음이 아니라는 것과, `termination_by`가
요구하는 대로 `(n - 1).toNat < n.toNat`이라는 것이다. 둘 다 “else” 분기의 가정 `¬ n ≤ 1`에서 나온다.

매크로 `xif`는 생성자 `Eval.ite`와 경우 나누기를 묶은 것이다. 조건에 대한 가정에는 이름이 붙지 않으므로
`next`로 이름을 붙인다.
-/

example (s : State) (n : Int) (Q : Post) (yes : 0 < n → Q (.int 1) s) (no : ¬ 0 < n → Q (.int 2) s) :
    Eval s (.ite (.val (.bool (decide (0 < n)))) (num 1) (num 2)) Q := by
  xif (decide (0 < n))
  next h =>
    xval
    exact yes (of_decide_eq_true h)
  next h =>
    xval
    exact no (fun pos => h (decide_eq_true pos))

/-!
이로써 재귀 함수에 대한 첫 증명을 마쳤다. 뒤에서는 팩토리얼의 명령형 구현도 검증해 본다.

### 상태가 있는 재귀 함수

이제 가변 상태를 사용하는 재귀 함수를 살펴보자. `m`이 음이 아니라고 가정할 때, `p`와 `m`에 적용한 함수
`repeat_incr`는 `p`에 대해 `incr`를 `m`번 호출한다.

```ocaml
let rec repeat_incr p m =
  if m > 0 then (
    incr p;
    repeat_incr p (m - 1)
  )
```

우리 언어에는 ‘else’ 분기가 없는 조건문이 없다. 그 분기에는 단위값을 쓴다.
-/

def repeat_incr : Val := .fix "f" "p" <| .fn "m" <|
  bind "b" (binary .gt (variableTerm "m") (num 0)) <|
  .ite (variableTerm "b") (seq (call incr (variableTerm "p")) <|
    bind "x" (binary .sub (variableTerm "m") (num 1)) <|
    .app (.app (variableTerm "f") (variableTerm "p")) (variableTerm "x")) unit

/-!
`repeat_incr`의 명세는 초기 상태에 어떤 정수 `n`을 담은 참조 `p`가 존재할 것을 요구한다. 사후조건은 최종
상태를 `hsingle p (.int (n + m))`로 기술한다. 참조 `p`에 저장된 값을 `m`번 증가시킨 결과다. 이 사후조건은
`m ≥ 0`이라는 가정 아래에서만 성립한다.

다음 보조정리는 인자가 두 개인 재귀 함수에 대해 `eval_curried`와 같은 역할을 한다. 함수 자신과 두 인자를
모두 치환한 본문으로 들어간다.
-/

theorem eval_curried_fix {s : State} {f x y : String} {a b : Val} {body : Term} {Q : Post}
    (hf : y ≠ f) (hx : y ≠ x)
    (bodyEval : Eval s (subst y b (subst x a (subst f (.fix f x (.fn y body)) body))) Q) :
    Eval s (.app (.app (.val (.fix f x (.fn y body))) (.val a)) (.val b)) Q := by
  apply Eval.appLeft (R := fun v h =>
    v = .fn y (subst x a (subst f (.fix f x (.fn y body)) body)) ∧ h = s)
  · intro v e
    cases e
  · apply Eval.appFix
    simp only [subst, ite_eq_right hf, ite_eq_right hx]
    exact Eval.fn ⟨rfl, rfl⟩
  · rintro _ _ ⟨rfl, rfl⟩
    exact Eval.appFn bodyEval

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (triple_repeat_incr)

`triple_factorec`의 증명 방식을 따라 함수 `repeat_incr`의 명세를 증명하라.

힌트: `intro s hs`와 `apply eval_curried_fix (by decide) (by decide)`로 시작하고, 재귀 호출에는
`termination_by m.toNat`과 함께 정리 자신을 사용하라. 재귀 호출이 어떤 `n` 값에서 시작하는지 생각해 보라.
-/

theorem triple_repeat_incr (m n : Int) (p : Nat) (hm : 0 ≤ m) :
    triple (call₂ repeat_incr (.loc p) (.int m)) (hsingle p (.int n))
      (fun _ => hsingle p (.int (n + m))) := by
  sorry

theorem triple_repeat_incr_nonnegative (p : Nat) (n m : Int) (hm : 0 ≤ m) :
    triple (call₂ repeat_incr (.loc p) (.int m)) (hsingle p (.int n))
      (fun _ => hsingle p (.int (n + m))) := triple_repeat_incr m n p hm

/-!
정리가 자기 자신을 사용할 때는 사용할 때마다 모든 변수를 다른 값으로 바꿀 수 있다. 여기서는 이 점이
중요하다. 재귀가 진행되는 동안 셀에 저장된 값 `n`이 달라지기 때문이다. `induction` 전술을 쓰고 싶다면 이를
명시적으로 요청해야 한다. 달라지는 변수들을 일반화하지 않으면 귀납 가설이 너무 약해진다. 이 전술은 자연수
`m.toNat`에 적용하므로 먼저 이름을 붙인다. 다음 예는 그런 귀납법을 설정하고, 여기서 얻는 가설을 꺼내
보인다.
-/

example (P : Int → Int → Prop)
    (base : ∀ n, P n 0)
    (step : ∀ n m, 0 < m → P (n + 1) (m - 1) → P n m) :
    ∀ n m : Int, 0 ≤ m → P n m := by
  intro n m hm
  generalize hk : m.toNat = k
  induction k generalizing n m with
  | zero =>
    have e : m = 0 := by omega
    rw [e]
    exact base n
  | succ k ih =>
    -- ih : ∀ (n m : Int), 0 ≤ m → m.toNat = k → P n m
    exact step n m (by omega) (ih (n + 1) (m - 1) (by omega) (by omega))

/-!
`generalizing n m`이 없으면 귀납 가설은 현재의 `n`과 `m`에 대해서만 말하므로 `n + 1`과 `m - 1`에 사용할
수 없다.

### 잘못된 명세를 증명하려 하면

앞서 `repeat_incr`의 명세에 `m ≥ 0`이라는 가정을 넣었다. 이 가정을 빼면 어떻게 될까? 증명은 어느
단계에서 막히고, 그때 어떤 정보를 얻을 수 있을까?
-/

/-- 잘못된 명세. 반복 횟수가 음수이면 성립하지 않는다. -/
def triple_repeat_incr_incorrect : Prop :=
  ∀ (p : Nat) (n m : Int), triple (call₂ repeat_incr (.loc p) (.int m)) (hsingle p (.int n))
    (fun _ => hsingle p (.int (n + m)))

/-!
`m < 0`이면 증명이 막힐 것으로 예상할 수 있다. 이때 호출은 즉시 종료하므로 최종 상태는 초기 상태와 같은
`hsingle p (.int n)`이다. 명세의 사후조건 `hsingle p (.int (n + m))`과 맞지 않는다.

이 문제가 증명의 어디에서 드러나는지 보자. `m > 0`인 ‘then’ 분기의 증명은 앞에서와 똑같이 진행된다.
`m ≤ 0`인 ‘else’ 분기에서는 프로그램이 단위값을 반환하며, 현재 상태 `hsingle p (.int n)`이 사후조건에
들어맞음을 보여야 한다. 결국 증명할 등식은 `n = n + m`이다. 명세에 `m ≥ 0`이라는 가정이 있으면
`m ≤ 0`과 합쳐 `m = 0`을 얻으므로 이 등식을 증명할 수 있다. 그 가정이 없으면 `m`이 음수일 수도 있으므로
등식을 증명할 수 없다.
-/

example (n m : Int) (hm : 0 ≤ m) (done : ¬ m > 0) : n = n + m := by omega

example : ¬ ∀ n m : Int, ¬ m > 0 → n = n + m := by
  intro all
  have wrong := all 0 (-1) (by decide)
  omega

/-!
사용자 입장에서 `¬ m > 0 → n = n + m` 같은 증명 목표는 코드나 명세가 `m < 0`인 경우를 제대로 처리하지
않았다는 강한 단서다.

`m`에 제약을 두지 않고도 성립하는 `repeat_incr`의 명세가 있다. `m`의 값에 관계없이 최종 상태가
`hsingle p (.int (n + max 0 m))`이라고 명시하면 된다. 이 명세의 증명에는 `max`를 특징짓는 두 성질을
이용한다.
-/

theorem max_l (n m : Int) (h : m ≤ n) : max n m = n := by omega

theorem max_r (n m : Int) (h : n ≤ m) : max n m = m := by omega

/-!
#### 연습문제: 별 2개, 표준, 선택 (triple_repeat_incr')

`m < 0`인 경우까지 포함하는, 함수 `repeat_incr`의 가장 일반적인 명세를 증명하라.
-/

theorem triple_repeat_incr' (p : Nat) (n m : Int) :
    triple (call₂ repeat_incr (.loc p) (.int m)) (hsingle p (.int n))
      (fun _ => hsingle p (.int (n + max 0 m))) := by
  sorry

/-!
### 두 참조 셀을 사용하는 재귀 함수

함수 `step_transfer`는 `q`에 저장된 값이 양수인 동안 참조 셀 `p`의 값을 1씩 늘리고 `q`의 값을 1씩
줄인다.

```ocaml
let rec step_transfer p q =
  if !q > 0 then (
    incr p;
    decr q;
    step_transfer p q
  )
```

Lean 정의는 값을 줄이는 함수를 매개변수로 받는다. `incr`와 같은 방식으로 `decr`를 정의하고, 언제나
`step_transfer decr`를 사용한다.
-/

def step_transfer (decr : Val) : Val := .fix "f" "p" <| .fn "q" <|
  bind "m" (get (variableTerm "q")) <|
  bind "b" (binary .gt (variableTerm "m") (num 0)) <|
  .ite (variableTerm "b") (seq (call incr (variableTerm "p")) <| seq (call decr (variableTerm "q")) <|
    .app (.app (variableTerm "f") (variableTerm "p")) (variableTerm "q")) unit

def decr : Val := .fn "p" <|
  bind "n" (get (variableTerm "p")) <|
  bind "m" (binary .sub (variableTerm "n") (num 1)) <|
  setCell (variableTerm "p") (variableTerm "m")

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (triple_step_transfer)

`step_transfer`의 명세는 앞서 살펴본 `transfer`의 명세와 거의 같다. 다만 이번에는 `q`에 저장된 값이 음이
아니라고 가정한다.

함수 `step_transfer`를 검증하라. 힌트: 먼저 `triple_incr`와 비슷한 `decr`의 명세를 작성하고 증명하라.
증명의 구조는 `triple_repeat_incr`와 같으며, 각 호출에서 쓰지 않는 셀은 프레임으로 처리한다.
-/

theorem triple_step_transfer (p q : Nat) (n m : Int) (hm : 0 ≤ m) :
    triple (call₂ (step_transfer decr) (.loc p) (.loc q))
      (hstar (hsingle p (.int n)) (hsingle q (.int m)))
      (fun _ => hstar (hsingle p (.int (n + m))) (hsingle q (.int 0))) := by
  sorry

/-!
### 상태를 이용한 팩토리얼 계산

이 장의 마지막 예제로 가변 상태를 이용해 팩토리얼을 계산하는 함수를 살펴보자. 일반적인 OCaml 구현은
다음과 같다.

```ocaml
let factoimp n =
  let r = ref 1 in
  for i = 1 to n-1 do
    r := !r * (i+1);
  done;
  !r
```

여기서 for 반복문의 처리 방법까지 설명하는 대신, 보조 재귀 함수로 반복문을 표현해 보자. 보조 함수
`factoimp_aux r i n`은 반복 인덱스 `i`에서 시작해 `n`에 이를 때까지 위 for 반복문의 연산을 수행한다. 주
함수 `factoimp n`은 새로 할당한 참조 셀 `r`에 `n`의 팩토리얼을 계산해 저장한 뒤 `r`의 값을 반환한다.

```ocaml
let rec factoimp_aux r i n =
  if i < n then (
    r := !r * (i+1);
    factoimp_aux r (i+1) n
  )

let factoimp n =
  let r = ref 1 in
  factoimp_aux r 1 n;
  !r
```

우리 언어로 작성한 `factoimp`는 반환하기 전에 셀도 해제한다.
-/

private def factoimpBody : Term :=
  bind "b" (binary .lt (variableTerm "i") (variableTerm "n")) <|
  .ite (variableTerm "b")
    (bind "j" (binary .add (variableTerm "i") (num 1)) <|
     bind "s" (get (variableTerm "r")) <|
     bind "p" (binary .mul (variableTerm "s") (variableTerm "j")) <|
     seq (setCell (variableTerm "r") (variableTerm "p")) <|
     .app (.app (.app (variableTerm "f") (variableTerm "r")) (variableTerm "j")) (variableTerm "n"))
    unit

def factoimp_aux : Val := .fix "f" "r" (.fn "i" (.fn "n" factoimpBody))

def factoimp : Val := .fn "n" <|
  bind "r" (unary .alloc (num 1)) <|
  seq (.app (.app (call factoimp_aux (variableTerm "r")) (num 1)) (variableTerm "n")) <|
  bind "m" (get (variableTerm "r")) <|
  seq (unary .free (variableTerm "r")) (variableTerm "m")

/-!
`factoimp_aux`의 본문에 들어가려면 적용을 세 번 거쳐야 한다. 보조정리 `applyComputed`는 함수 부분이 어떤
함수로 계산되는지 알 때 마지막 적용을 처리하고, `eval_factoimp_aux`는 세 번의 적용을 합친다.
-/

private theorem applyComputed {s : State} {f : Term} {a : Val} {x : String} {t : Term} {Q : Post}
    (nf : ∀ v, f ≠ .val v)
    (fnEval : Eval s f (fun r h => r = .fn x t ∧ h = s)) (body : Eval s (subst x a t) Q) :
    Eval s (.app f (.val a)) Q := by
  apply Eval.appLeft nf fnEval
  rintro r h ⟨hr, hh⟩
  subst r
  subst h
  exact Eval.appFn body

private theorem eval_factoimp_aux {s : State} {r i n : Val} {Q : Post}
    (body : Eval s (subst "n" n (subst "i" i (subst "r" r (subst "f" factoimp_aux factoimpBody)))) Q) :
    Eval s (call₃ factoimp_aux r i n) Q := by
  let afterR := subst "r" r (subst "f" factoimp_aux factoimpBody)
  refine applyComputed (x := "n") (t := subst "i" i afterR) (fun _ h => by cases h) ?_ body
  refine applyComputed (x := "i") (t := .fn "n" afterR) (fun _ h => by cases h) ?_ (Eval.fn ⟨rfl, rfl⟩)
  exact Eval.appFix (Eval.fn ⟨rfl, rfl⟩)

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (triple_factoimp_aux)

함수 `factoimp_aux`를 검증하라. 힌트: `intro s hs`와 `apply eval_factoimp_aux`로 시작하라. 재귀 호출에는
정리 자신을 사용하며, 이때 줄어드는 값은 `(n - i).toNat`이다. 증명에서 `facto_succ`를 사용하라.
-/

theorem triple_factoimp_aux (p : Nat) (i n : Int) (lo : 0 ≤ i) (hi : i ≤ n) :
    triple (call₃ factoimp_aux (.loc p) (.int i) (.int n)) (hsingle p (.int (facto i)))
      (fun _ => hsingle p (.int (facto n))) := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (triple_factoimp)

이제 함수 `factoimp`를 검증하라. 힌트: 보조 함수 `factoimp_aux`의 호출을 다룰 때는
`triple_factoimp_aux`를 사용하고, 셀의 초깃값을 `facto 1`과 연결할 때는 `facto_init`을 사용하라. 단순하게
하기 위해 여기서는 `n ≥ 0` 대신 `n ≥ 1`을 가정한다. 뒤의 선택 학습 부분에서 `n = 0`까지 다루도록 증명을
일반화하는 방법을 설명한다.
-/

theorem triple_factoimp (n : Int) (hn : 1 ≤ n) : triple (call factoimp (num n)) hempty
    (fun r => hpure (r = .int (facto n))) := by
  sorry

/-!
## 요약

이 장에서는 다음 개념을 살펴보았다.

  - ‘힙 술어’는 분리 논리에서 메모리 상태를 기술한다.
  - ‘명세 트리플’은 `triple t H Q` 형태로, 항 `t`와 사전조건 `H`, 사후조건 `Q` 사이의 관계를 나타낸다.
  - 판단 `Eval s t Q`는 초기 상태 `s`를 도입했을 때 트리플에서 남는 목표다. 이 판단의 규칙은 프로그램의
    구조를 따른다.
  - ‘함의’는 `himpl H H'` 또는 `qimpl Q Q'` 형태로, 첫 번째 술어가 기술하는 모든 상태를 두 번째 술어도
    기술한다는 뜻이다.
  - ‘프레임 규칙’ `triple_frame`은 트리플의 사전조건과 사후조건에 똑같은 힙 술어를 덧붙인다.

이 장에서는 메모리 상태를 기술하는 구체적인 힙 술어도 몇 가지 소개했다.

  - `hsingle p v`는 위치 `p`에 값 `v`가 저장된 메모리 셀을 나타낸다.
  - `hempty`는 빈 상태를 나타낸다.
  - `hpure P`도 빈 상태를 나타내며, 명제 `P`가 참임을 함께 명시한다.
  - `hstar H₁ H₂`는 서로 겹치지 않는 두 부분으로 이루어진 상태를 나타낸다. 한쪽은 `H₁`을, 다른 쪽은
    `H₂`를 만족한다.
  - `hexists fun x => H`는 사후조건에서 변수를 존재 양화할 때 쓴다.

이 힙 술어들은 모두 메모리 상태에 대한 술어의 타입인 `HProp Val`을 갖는다. 메모리 상태의 타입은
`Heap Val`이고 줄여서 `State`라고 쓴다. `HProp Val`은 `Heap Val → Prop`로 정의된다.

이 장의 증명은 다음 단계들로 이루어진다.

  - `intro s hs` 뒤에 `xwp`나 `eval_curried`를 써서 함수 본문으로 들어간다.
  - `Eval.letE`와 `Eval.seq`에 다음 연산이나 호출의 명세를 넘긴다.
  - `let`으로 묶은 순수 연산은 `eval_let_pure`로 처리한다.
  - 조건문은 `Eval.ite`나 `xif`로 처리한다.
  - 반환값은 `xval`로 처리한다.
  - `triple_conseq`와 `eval_conseq`로 명세를 현재 목표에 맞춘다.
  - `hstar_comm`과 `hstar_hpure_l`로 상태의 기술을 재배열한다.
  - 정수 산술 목표는 `omega`로 증명한다.
  - 재귀 함수에 필요한 귀납법은 `termination_by`로 정당화한다.

## 선택 학습

`factoimp n`은 `n ≥ 1`일 때뿐 아니라 `n = 0`일 때도 `n`의 팩토리얼을 올바르게 계산한다. 다만 이 사실을
증명하는 과정은 그리 간단하지 않다. 가장 직접적인 방법은 `factoimp 0`이 `1`을 반환한다는 사실을 따로
증명하는 것이다. 그렇게 하면 다음과 같은 증명이 나온다.

먼저 `factoimp_aux`의 명세를 특수화한다. 조건 `1 < 0`은 거짓이므로 반복은 즉시 끝난다. 셀에는 여전히
`facto 1`이 들어 있고, 이 값은 `facto 0`과 같다.
-/

theorem triple_factoimp_aux_zero (p : Nat) (i n : Int) (hi : i = 1) (hn : n = 0) :
    triple (call₃ factoimp_aux (.loc p) (.int i) (.int n)) (hsingle p (.int (facto i)))
      (fun _ => hsingle p (.int (facto n))) := by
  subst i
  subst n
  intro s hs
  apply eval_factoimp_aux
  apply eval_let_pure (.bool false) (Eval.lt ⟨rfl, rfl⟩)
  apply Eval.ite
  xval
  rw [facto_init 0 (by decide) (by decide)]
  rw [facto_init 1 (by decide) (by decide)] at hs
  exact hs

theorem triple_factoimp_zero (n : Int) (hn : n = 0) : triple (call factoimp (num n)) hempty
    (fun r => hpure (r = .int (facto n))) := by
  subst n
  intro s hs
  xwp
  apply Eval.letE (triple_ref (.int 1) s hs)
  rintro _ h ⟨p, cell⟩
  obtain ⟨rfl, hp⟩ := (hstar_hpure_l _ _ _).mp cell
  rw [← facto_init 1 (by decide) (by decide)] at hp
  -- 여기서는 `n = 0`인 경우에 맞춰 특수화한 명세를 사용한다.
  apply Eval.seq (triple_factoimp_aux_zero p 1 0 rfl rfl h hp)
  intro _ h hp
  apply Eval.letE (triple_get p _ h hp)
  rintro _ h ⟨rfl, hp⟩
  apply Eval.seq (triple_free p _ h hp)
  intro _ h empty
  xval
  exact ⟨empty, rfl⟩

/-!
지금까지는 코드 전체를 두 번 살펴보았다. 한 번은 `n ≥ 1`인 경우를, 한 번은 `n = 0`인 경우를 검증했다.
같은 코드를 두 번 검증하는 방식은 일반적으로 바람직하지 않다. 증명이 상당 부분 중복되기 때문이다. 다행히
대부분은 한 번만 살펴보고도 코드를 검증할 수 있다. 이 예에서는 두 경우의 논리합, 즉 `i = 1 ∧ n = 0`이거나
`0 ≤ i ∧ i ≤ n`이라고 가정하면 된다.

#### 연습문제: 별 4개, 표준, 특히 유용 (triple_factoimp_aux')

`n = 0`인 경우까지 포함하도록 가정을 완화하고 `triple_factoimp_aux`의 증명을 고쳐라. 힌트:
`rcases h with ⟨hi, hn⟩ | ⟨lo, hi⟩`로 경우를 나누어라.
-/

theorem triple_factoimp_aux' (p : Nat) (i n : Int) (h : i = 1 ∧ n = 0 ∨ 0 ≤ i ∧ i ≤ n) :
    triple (call₃ factoimp_aux (.loc p) (.int i) (.int n)) (hsingle p (.int (facto i)))
      (fun _ => hsingle p (.int (facto n))) := by
  sorry

/-!
#### 연습문제: 별 4개, 표준, 특히 유용 (triple_factoimp')

`n = 0`인 경우까지 포함하도록 가정을 완화하고 `triple_factoimp`의 증명을 고쳐라. 힌트:
`by_cases zero : n = 0`으로 `n`이 0인지에 따라 경우를 나눌 수 있다. 증명 단계가 중복되지 않도록 가능한 한
뒤에서 나누어라.
-/

theorem triple_factoimp' (n : Int) (hn : 0 ≤ n) : triple (call factoimp (num n)) hempty
    (fun r => hpure (r = .int (facto n))) := by
  sorry

/-!
## 역사적 배경

분리 논리의 핵심 아이디어를 고안한 사람은 John Reynolds다. Burstall의 선행 연구 [Burstall 1972] 등에서
영감을 받았으며, 1999년 가을 강의에서 이 아이디어를 발표했다. 당시 제안한 규칙은 건전하지 않은 것으로
드러났다. 이후 Ishtiaq과 O'Hearn은 [Ishtiaq and O'Hearn 2001]에서 이 규칙과 [O'Hearn and Pym 1999]의 묶음
함의 논리(logic of bunched implications) 사이에 밀접한 관련이 있음을 발견했다. 여기서 건전한 프로그램
논리를 구성할 실마리가 나왔다. 얼마 뒤 CSL 워크숍의 [O'Hearn, Reynolds, and Yang 2001]과 LICS 학회의
[Reynolds 2002]에서 분리 논리의 토대를 놓은 논문들이 발표되었다.

이 파일의 예제 프로그램과 명세는 Arthur Charguéraud가 주로 개발한 CFML 도구(2010~2023)에서 가져와 교재에
맞게 고친 것이다. 그 도구에서 쓰는 분리 논리 술어의 표기법은 Ynot 프로젝트에서 도입한 표기
[Chlipala et al 2009]에서 직접 영감을 받았다. 참고문헌은 `Bib` 장에 있다.
-/

end SLF.Basic
