import SoftwareFoundation.«01_LF».ch13_Imp
import SoftwareFoundation.«01_LF».ch07_IndProp
import Std

/-!
# 증명 자동화 더 알아보기
-/

namespace LF.Auto

/-!
지금까지는 Lean의 전술을 주로 직접 적용했다. 이 장에서는 `solve_by_elim`의 증명 탐색, 가설을 그 형태로
찾아내는 매크로를 이용한 자동 전방 추론, _메타변수_를 이용해 양화된 변수의 값을 나중에 정하는 방법을
배운다. 이 기능들을 결합하면 꽤 긴 증명도 놀랄 만큼 짧아진다. 잘 활용하면 유지보수가 쉬워지고 기반
정의가 바뀌어도 증명이 잘 깨지지 않는다. 증명 탐색은 _Programming Language Foundations_의 `UseAuto`
장에서 더 깊이 다룬다.

아직 자세히 다루지 않은 또 하나의 주요 자동화 기법은 특정 종류의 문제를 위한 내장 해결기다. `omega`가 한
예이며, 이 장 끝에서는 `grind`도 소개한다.

먼저 증명 탐색부터 살펴보자. 예로 사용할 증명은 `Imp` 장의 다음 증명을 조금 바꾼 것이다. 이 증명을
단계적으로 단순화하겠다.
-/

open LF.Imp LF.IndProp

theorem ceval_deterministic {c : Com} {s t u : State}
    (h : CEval c s t) (k : CEval c s u) : t = u := by
  induction h generalizing u with
  | skip => cases k; rfl
  | assign => cases k; rfl
  | seq _ _ ih₁ ih₂ =>
    cases k with
    | seq k₁ k₂ =>
      rw [← ih₁ k₁] at k₂
      apply ih₂
      exact k₂
  | ifTrue hb _ ih =>
    cases k with
    | ifTrue _ k' =>          -- `b`가 참인 경우
      apply ih
      exact k'
    | ifFalse hb' _ =>        -- `b`가 거짓인 경우(모순)
      rw [hb] at hb'
      contradiction
  | ifFalse hb _ ih =>
    cases k with
    | ifTrue hb' _ =>         -- `b`가 참인 경우(모순)
      rw [hb] at hb'
      contradiction
    | ifFalse _ k' =>         -- `b`가 거짓인 경우
      apply ih
      exact k'
  | whileFalse hb =>
    cases k with
    | whileFalse _ => rfl     -- `b`가 거짓인 경우
    | whileTrue hb' _ _ =>    -- `b`가 참인 경우(모순)
      rw [hb] at hb'
      contradiction
  | whileTrue hb _ _ ih₁ ih₂ =>
    cases k with
    | whileFalse hb' =>       -- `b`가 거짓인 경우(모순)
      rw [hb] at hb'
      contradiction
    | whileTrue _ k₁ k₂ =>    -- `b`가 참인 경우
      rw [← ih₁ k₁] at k₂
      apply ih₂
      exact k₂

/-!
## 증명 탐색과 `solve_by_elim` 전술

지금까지는 보통 목표에서 거꾸로 출발해 관련 가설이나 보조정리를 이름으로 지정하고 하나씩 적용했다.
-/

theorem auto_example_1 {P Q R : Prop} (pq : P → Q) (qr : Q → R) (p : P) : R := by
  apply qr
  apply pq
  exact p

/-!
`solve_by_elim`은 어떤 순서로 적용하면 목표를 증명할 수 있는지 _탐색_해 이 수고를 덜어 준다.
-/

theorem auto_example_1' {P Q R : Prop} : (P → Q) → (Q → R) → P → R := by
  intros
  solve_by_elim

/-!
`solve_by_elim`은 `intro`와 `apply`를 조합해 해결할 수 있는 목표를 다룬다. 다만 잠시 뒤에 보듯이 탐색
길이에 제한이 있다. 탐색 도중에 생긴 하위 목표의 가설은 스스로 도입하지만 처음 목표의 가설은 도입하지
않는다. 위 증명이 `intros`로 시작하는 이유다.

`solve_by_elim`은 목표를 풀다 만 상태로 남기지 않는다. 현재 목표를 완전히 해결하거나 실패한다. `try
solve_by_elim`이라고 쓰면 실패하지도 않으므로 항상 ‘안전하다’. 목표를 해결하거나 원래대로 둔다.
-/

example {P Q : Prop} (h : P ∧ Q) : Q := by
  try solve_by_elim     -- 아무 일도 하지 않는다
  exact h.2

/-!
좀 더 큰 예에서 `solve_by_elim`의 능력을 살펴보자.
-/

theorem auto_example_2 {P Q R S T U : Prop} :
    (P → Q) → (P → R) → (T → R) → (S → T → U) → ((P → Q) → P → S) → T → P → U := by
  intros
  solve_by_elim

/-!
`solve_by_elim`은 직관적으로 다음 단계를 재귀적으로 수행하는 후방 탐색으로 이해할 수 있다.

  - 목표와 똑같은 가설이 있으면 끝낸다.
  - 그 외에는 결론이 목표와 단일화되는 가설을 적용하고 새 하위 목표들을 재귀적으로 탐색한다. 어떤 하위
    목표를 해결하지 못하면 되돌아가 목표와 단일화되는 다른 가설을 시도한다.
  - 하위 목표에 적용할 것이 없고 그 목표가 함의(`→`)나 전칭 양화(`∀`)이면 `intro`를 호출하고 새 목표로
    계속한다.

어떤 경로에서도 완전한 증명을 찾지 못하면 `solve_by_elim`은 실패한다.

`solve_by_elim`이 예상대로 목표를 해결하지 못하면 옵션을 켜서 탐색 과정을 볼 수 있다. _성공할 때도_ 전체
탐색 기록을 출력하므로 백트래킹 과정을 관찰하는 데도 쓸 수 있다. 아래에서 `solve_by_elim`에 커서를 놓고
메시지를 펼쳐 보자. 먼저 `qr`을 적용했다가 `Q`에서 막히고, 되돌아가 `ppr`을 적용한다.
-/

set_option linter.unusedVariables false in
set_option trace.Meta.Tactic.solveByElim true in
example {P Q R : Prop}
    (qr : Q → R)            -- `Q`가 필요해 막힌다
    (ppr : (P → P) → R)     -- `P → P`는 `intro`로 증명한다
    : R := by
  solve_by_elim

/-!
증명 탐색에는 원칙적으로 얼마든지 긴 시간이 걸릴 수 있으므로 `solve_by_elim`은 탐색 깊이를 제한한다. 그
한도가 옵션 `maxDepth`이고 기본값은 6이다. 다음 목표는 풀 수 있어 보이지만 탐색이 한
단계 모자란다.
-/

theorem auto_example_3 {P Q R S T U : Prop} :
    (P → Q) → (Q → R) → (R → S) → (S → T) → (T → U) → P → U := by
  intro pq qr rs st tu p
  fail_if_success solve_by_elim
  solve_by_elim (maxDepth := 7)

/-!
(`fail_if_success t`는 전술 `t`가 실패할 때만 성공하므로 첫 줄이 위의 말을 확인해 준다.) 탐색이 깊이 한도에
걸리는 모습을 보려면 `fail_if_success`를 지우고 위에서처럼 추적 옵션을 켜 보자. `tu`, `st`, `rs`, `qr`,
`pq`를 차례로 적용하고 가설 `p : P`까지 찾아내지만, 그때는 한도를 다 써서 증명할 것이 남지 않았다는 사실을
확인하지 못하고 포기한다.

### 힌트 주기

현재 목표의 증명을 탐색할 때 `solve_by_elim`은 문맥에 있는 가설과 함께 `rfl`, `trivial` 같은 몇 가지
사실만 살펴본다. 다른 명제의 생성자는 `∧`와 `∨`의 생성자라도 이 목록에 없다. 추가할 사실은 대괄호 안에
적는다.
-/

theorem auto_example_4 {P Q R : Prop} (q : Q) (qr : Q → R) : P ∨ (Q ∧ R) := by
  fail_if_success solve_by_elim
  solve_by_elim [Or.inl, Or.inr, And.intro]

/-!
성공한 탐색이 어떤 사실을 사용했는지 확인하려면 앞에 `show_term`을 붙인다. 실패한 경로까지 출력하는
추적과 달리 `show_term`은 찾아낸 증명만 보여 준다.
-/

example {P Q R : Prop} (q : Q) (qr : Q → R) : P ∨ (Q ∧ R) := by
  show_term solve_by_elim [Or.inl, Or.inr, And.intro]
-- ==> Try this: exact Or.inr ⟨q, qr q⟩

#check @Or.inr
-- ==> @Or.inr : ∀ {a b : Prop}, b → a ∨ b

#check @And.intro
-- ==> @And.intro : ∀ {a b : Prop}, a → b → a ∧ b

/-!
이 메시지는 제안이다. 클릭하면 탐색이 찾아낸 증명으로 바뀌고, 그만큼 검사도 빨라진다.

`rfl`은 항상 시도하는 사실에 들어 있으므로 `solve_by_elim`은 `rfl`이 하는 일도 할 수 있다.
-/

example : 2 = 2 := by
  show_term solve_by_elim
-- ==> Try this: exact rfl

/-!
대괄호 안에는 생성자뿐 아니라 보조정리도 쓸 수 있다. 이 사실들은 해당 호출에서만 쓰인다.
-/

theorem le_antisym (n m : Nat) (h : n ≤ m ∧ m ≤ n) : n = m := by
  omega

theorem auto_example_6 (n m p q : Nat) (h : p = q → n ≤ m ∧ m ≤ n) (hpq : p = q) : n = m := by
  solve_by_elim [le_antisym]

/-!
특정 주제를 형식화하다 보면 증명에서 자주 사용하는 생성자나 보조정리가 생긴다. 이를 매번 반복해 적지
않는 방법은 두 가지다.

첫 번째는 호출 전체에 이름을 붙이는 것이다. 다음 명령을 쓰면 된다.

```
      macro "name" : tactic => `(tactic| ...)
```

이 명령은 세로줄 뒤에 적은 전술을 대신하는 새 전술 `name`을 정의한다. 앞에 `local`을 붙이면 현재 파일이나
이름 공간, 섹션 안에서만 쓸 수 있다.
-/

local macro "le_search" : tactic => `(tactic| solve_by_elim [le_antisym])

example (n m p q : Nat) (h : p = q → n ≤ m ∧ m ≤ n) (hpq : p = q) : n = m := by
  le_search     -- 매크로에 적어 둔 `le_antisym`을 쓴다

/-!
두 번째는 보조정리와 정의에 _속성_을 표시하는 것이다. Lean의 더 강력한 자동화 전술 두 가지가 이 방식으로
힌트를 모은다. `simp`는 `@[simp]`가 붙은 모든 정리로 다시 쓴다. 이 장 끝에서 다룰 범용 전술 `grind`는
`@[grind]`가 붙은 정리와 정의를 사용한다. (`solve_by_elim using my_hints`라고 쓰면 `solve_by_elim`도 속성을
쓸 수 있다. 다만 먼저 다른 파일에서 `register_label_attr`로 `my_hints`를 만들고 그 파일을 가져와야 한다.)

정의가 대표적인 예다. 식의 형태를 비교하며 탐색하는 전술은 따로 알려 주지 않으면 정의 안을 들여다보지
않는다.
-/

def is_fortytwo (x : Nat) := x = 42

example (x : Nat) (h : x ≤ 42 ∧ 42 ≤ x) : is_fortytwo x := by
  fail_if_success grind     -- `is_fortytwo`의 뜻을 모른다
  grind [is_fortytwo]

section
attribute [local grind =] is_fortytwo

theorem auto_example_7' (x : Nat) (h : x ≤ 42 ∧ 42 ≤ x) : is_fortytwo x := by
  grind     -- `grind?`도 실행해 보라

end

/-!
첫 예에서는 대괄호 안에 정의를 적어 그 호출에만 알려 주었다. `attribute` 명령은 이후의 모든 호출에 알려
준다. 기호 `=`는 힌트의 사용법을 나타낸다. 왼쪽에서 오른쪽으로 펼치는 등식으로 쓰라는 뜻이다. `grind` 대신
`grind?`를 쓰면 실제로 필요했던 힌트를 출력한다.

여기서처럼 `local`을 쓰고 속성을 `section` 안에 두는 편이 좋다. `local`이 없으면 이 파일을 가져오는 모든
파일에도 영향을 준다. 힌트가 갑자기 늘어난 자동화는 느려지거나 다르게 동작할 수 있다.

(`solve_by_elim`은 `apply`와 같은 방식으로 목표와 보조정리를 대조하는데, `apply`는 일반적인 정의를 펼쳐 볼 수
있다. 그래서 `solve_by_elim [le_antisym]`에는 `is_fortytwo`에 관한 힌트가 필요 없다.)
-/

example (x : Nat) (h : x ≤ 42 ∧ 42 ≤ x) : is_fortytwo x := by
  solve_by_elim [le_antisym]

/-!
### 결정성 증명 단순화하기

우선 `ceval_deterministic`의 증명 스크립트를 `solve_by_elim`으로 한 차례 단순화하자.
-/

theorem ceval_deterministic' {c : Com} {s t u : State} (h : CEval c s t) (k : CEval c s u) : t = u := by
  induction h generalizing u <;> cases k <;>
    try solve_by_elim             -- 여기서 시도해 보는 것도 좋다
  case seq.seq ih₁ ih₂ _ k₁ k₂ =>
    rw [← ih₁ k₁] at k₂
    solve_by_elim                 -- 여기도 쓸 수 있다
  case ifTrue.ifFalse hb _ _ hb' _ =>
    rw [hb] at hb'; contradiction
  case ifFalse.ifTrue hb _ _ hb' _ =>
    rw [hb] at hb'; contradiction
  case whileFalse.whileTrue hb _ hb' _ _ =>
    rw [hb] at hb'; contradiction
  case whileTrue.whileFalse hb _ _ _ _ hb' =>
    rw [hb] at hb'; contradiction
  case whileTrue.whileTrue ih₁ ih₂ _ _ k₁ k₂ =>
    rw [← ih₁ k₁] at k₂
    solve_by_elim                 -- 여기도 마찬가지다

/-!
`induction ... <;> cases k`를 실행하면 남은 목표마다 관련된 두 생성자의 이름을 이은 이름이 붙고, 가설에는
직접 쓸 수 없는 이름만 붙는다. `case seq.seq ih₁ ih₂ _ k₁ k₂ =>`는 이름으로 목표를 고르고, 이름을 쓸 수 없는
변수 가운데 마지막 것들에 차례로 이름을 붙인다.

어떤 전술을 한 증명에서 여러 번 사용한다면 조합에 짧은 이름을 붙일 수 있다. 다음은 전술 `t`를 실행한 뒤
남은 모든 목표에 `solve_by_elim`을 시도하는 매크로 `then_search t`로 앞의 증명을 다시 쓴 예다.
-/

local macro "then_search " t:tactic : tactic => `(tactic| ($t <;> try solve_by_elim))

theorem ceval_deterministic'_alt {c : Com} {s t u : State} (h : CEval c s t) (k : CEval c s u) : t = u := by
  induction h generalizing u <;> then_search cases k
  case seq.seq ih₁ ih₂ _ k₁ k₂ =>
    then_search rw [← ih₁ k₁] at k₂
  case ifTrue.ifFalse hb _ _ hb' _ =>
    rw [hb] at hb'; contradiction
  case ifFalse.ifTrue hb _ _ hb' _ =>
    rw [hb] at hb'; contradiction
  case whileFalse.whileTrue hb _ hb' _ _ =>
    rw [hb] at hb'; contradiction
  case whileTrue.whileFalse hb _ _ _ _ hb' =>
    rw [hb] at hb'; contradiction
  case whileTrue.whileTrue ih₁ ih₂ _ _ k₁ k₂ =>
    then_search rw [← ih₁ k₁] at k₂

/-!
이 매크로는 매개변수를 받는다. `t:tactic`은 `then_search` 뒤에 전술이 온다는 뜻이고, `$t`는 그 전술이 들어갈
자리다.

### 연습문제

#### 연습문제: 별 1개, 표준 (pumping_constant_ge_1_redux)

`simp only [pumping_constant]`, `omega`, `<;>`를 사용해 `induction`으로 시작하는 ‘한’ 줄로 이 보조정리를 다시
증명하라. `IndProp`에 있는 같은 이름의 보조정리는 쓰지 않는다.
-/

theorem pumping_constant_ge_1 (r : RegExp α) : 1 ≤ pumping_constant r := by sorry

/-!
### 정규식 최적화 연습문제

#### 연습문제: 별 3개, 표준 (re_opt_match_auto)

자동화의 장점을 간단한 예로 살펴보자. `IndProp`에서 형식화한 정규식으로 돌아가 보자. 서로 다른 정규식들이
같은 문자열 집합을 나타낼 수 있다. 예를 들어 `.app .eps r`이 인식하는 문자열은 정확히 `r`이 인식하는
문자열이다. 이 사실을 정규식 전체에 적용해 원래 식보다 간단한 식을 얻는 ‘최적화’ 함수를 작성할 수 있다.
편의상 한 번 최적화한 결과에 새로 나타난 식을 다시 최적화하지는 않는다.

아래의 보조 함수 세 개가 `.app`, `.union`, `.star`에 대한 패턴 매칭을 맡는다. 인수 `l`과 `r`은 원래의 하위
식으로, 그 형태에 따라 할 일이 정해진다. `a`와 `b`는 각각 `l`과 `r`을 최적화한 식이다.
-/

private def optApp (l r a b : RegExp α) : RegExp α :=
  match l, r with
  | _, .emptySet => .emptySet
  | .eps, _ => b
  | _, .eps => a
  | _, _ => .app a b

private def optUnion (l r a b : RegExp α) : RegExp α :=
  match l, r with
  | .emptySet, _ => b
  | _, .emptySet => a
  | _, _ => .union a b

private def optStar (r a : RegExp α) : RegExp α :=
  match r with
  | .emptySet | .eps => .eps
  | _ => .star a

def re_opt : RegExp α → RegExp α
  | .app l r => optApp l r (re_opt l) (re_opt r)
  | .union l r => optUnion l r (re_opt l) (re_opt r)
  | .star r => optStar r (re_opt r)
  | .emptySet => .emptySet
  | .eps => .eps
  | .char x => .char x

/-!
정규식과 이를 ‘최적화한’ 식이 동치임을 보이고 싶다. 다음은 정확성의 한 방향을 수작업으로 증명한 것으로,
같은 과정을 많이 반복한다. 보조 함수가 쓰이는 경우마다 보조정리가 하나씩 있고, 정리 `re_opt_match`가 이들을
모은다.
-/

private theorem optApp_sound {s t : List α} {l r a b : RegExp α}
    (hl : Matches s l) (hr : Matches t r) (ha : Matches s a) (hb : Matches t b) :
    Matches (s ++ t) (optApp l r a b) := by
  cases l with
  | emptySet => cases hl
  | eps =>
    cases hl
    cases r with
    | emptySet => cases hr
    | eps => exact hb
    | char y => exact hb
    | app r₁ r₂ => exact hb
    | union r₁ r₂ => exact hb
    | star r₁ => exact hb
  | char x =>
    cases r with
    | emptySet => cases hr
    | eps => cases hr; rw [List.append_nil]; exact ha
    | char y =>
      apply Matches.app
      · exact ha
      · exact hb
    | app r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | union r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | star r₁ =>
      apply Matches.app
      · exact ha
      · exact hb
  | app l₁ l₂ =>
    cases r with
    | emptySet => cases hr
    | eps => cases hr; rw [List.append_nil]; exact ha
    | char y =>
      apply Matches.app
      · exact ha
      · exact hb
    | app r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | union r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | star r₁ =>
      apply Matches.app
      · exact ha
      · exact hb
  | union l₁ l₂ =>
    cases r with
    | emptySet => cases hr
    | eps => cases hr; rw [List.append_nil]; exact ha
    | char y =>
      apply Matches.app
      · exact ha
      · exact hb
    | app r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | union r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | star r₁ =>
      apply Matches.app
      · exact ha
      · exact hb
  | star l₁ =>
    cases r with
    | emptySet => cases hr
    | eps => cases hr; rw [List.append_nil]; exact ha
    | char y =>
      apply Matches.app
      · exact ha
      · exact hb
    | app r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | union r₁ r₂ =>
      apply Matches.app
      · exact ha
      · exact hb
    | star r₁ =>
      apply Matches.app
      · exact ha
      · exact hb

private theorem optUnion_left {s : List α} {l a : RegExp α} (r b : RegExp α)
    (hl : Matches s l) (ha : Matches s a) : Matches s (optUnion l r a b) := by
  cases l with
  | emptySet => cases hl
  | eps =>
    cases r with
    | emptySet => exact ha
    | eps => apply Matches.unionL; exact ha
    | char y => apply Matches.unionL; exact ha
    | app r₁ r₂ => apply Matches.unionL; exact ha
    | union r₁ r₂ => apply Matches.unionL; exact ha
    | star r₁ => apply Matches.unionL; exact ha
  | char x =>
    cases r with
    | emptySet => exact ha
    | eps => apply Matches.unionL; exact ha
    | char y => apply Matches.unionL; exact ha
    | app r₁ r₂ => apply Matches.unionL; exact ha
    | union r₁ r₂ => apply Matches.unionL; exact ha
    | star r₁ => apply Matches.unionL; exact ha
  | app l₁ l₂ =>
    cases r with
    | emptySet => exact ha
    | eps => apply Matches.unionL; exact ha
    | char y => apply Matches.unionL; exact ha
    | app r₁ r₂ => apply Matches.unionL; exact ha
    | union r₁ r₂ => apply Matches.unionL; exact ha
    | star r₁ => apply Matches.unionL; exact ha
  | union l₁ l₂ =>
    cases r with
    | emptySet => exact ha
    | eps => apply Matches.unionL; exact ha
    | char y => apply Matches.unionL; exact ha
    | app r₁ r₂ => apply Matches.unionL; exact ha
    | union r₁ r₂ => apply Matches.unionL; exact ha
    | star r₁ => apply Matches.unionL; exact ha
  | star l₁ =>
    cases r with
    | emptySet => exact ha
    | eps => apply Matches.unionL; exact ha
    | char y => apply Matches.unionL; exact ha
    | app r₁ r₂ => apply Matches.unionL; exact ha
    | union r₁ r₂ => apply Matches.unionL; exact ha
    | star r₁ => apply Matches.unionL; exact ha

private theorem optUnion_right {s : List α} {r b : RegExp α} (l a : RegExp α)
    (hr : Matches s r) (hb : Matches s b) : Matches s (optUnion l r a b) := by
  cases l with
  | emptySet => exact hb
  | eps =>
    cases r with
    | emptySet => cases hr
    | eps => apply Matches.unionR; exact hb
    | char y => apply Matches.unionR; exact hb
    | app r₁ r₂ => apply Matches.unionR; exact hb
    | union r₁ r₂ => apply Matches.unionR; exact hb
    | star r₁ => apply Matches.unionR; exact hb
  | char x =>
    cases r with
    | emptySet => cases hr
    | eps => apply Matches.unionR; exact hb
    | char y => apply Matches.unionR; exact hb
    | app r₁ r₂ => apply Matches.unionR; exact hb
    | union r₁ r₂ => apply Matches.unionR; exact hb
    | star r₁ => apply Matches.unionR; exact hb
  | app l₁ l₂ =>
    cases r with
    | emptySet => cases hr
    | eps => apply Matches.unionR; exact hb
    | char y => apply Matches.unionR; exact hb
    | app r₁ r₂ => apply Matches.unionR; exact hb
    | union r₁ r₂ => apply Matches.unionR; exact hb
    | star r₁ => apply Matches.unionR; exact hb
  | union l₁ l₂ =>
    cases r with
    | emptySet => cases hr
    | eps => apply Matches.unionR; exact hb
    | char y => apply Matches.unionR; exact hb
    | app r₁ r₂ => apply Matches.unionR; exact hb
    | union r₁ r₂ => apply Matches.unionR; exact hb
    | star r₁ => apply Matches.unionR; exact hb
  | star l₁ =>
    cases r with
    | emptySet => cases hr
    | eps => apply Matches.unionR; exact hb
    | char y => apply Matches.unionR; exact hb
    | app r₁ r₂ => apply Matches.unionR; exact hb
    | union r₁ r₂ => apply Matches.unionR; exact hb
    | star r₁ => apply Matches.unionR; exact hb

private theorem optStar_zero (r a : RegExp α) : Matches [] (optStar r a) := by
  cases r with
  | emptySet => apply Matches.eps
  | eps => apply Matches.eps
  | char x => apply Matches.star0
  | app r₁ r₂ => apply Matches.star0
  | union r₁ r₂ => apply Matches.star0
  | star r₁ => apply Matches.star0

private theorem optStar_step {s t : List α} {r a : RegExp α} (hr : Matches s r)
    (ha : Matches s a) (ht : Matches t (optStar r a)) : Matches (s ++ t) (optStar r a) := by
  cases r with
  | emptySet => cases hr
  | eps => cases hr; exact ht
  | char x =>
    apply Matches.starApp
    · exact ha
    · exact ht
  | app r₁ r₂ =>
    apply Matches.starApp
    · exact ha
    · exact ht
  | union r₁ r₂ =>
    apply Matches.starApp
    · exact ha
    · exact ht
  | star r₁ =>
    apply Matches.starApp
    · exact ha
    · exact ht

theorem re_opt_match {s : List α} {r : RegExp α} (h : Matches s r) : Matches s (re_opt r) := by
  induction h with
  | eps => apply Matches.eps
  | char x => apply Matches.char
  | app hl hr il ir =>
    apply optApp_sound
    · exact hl
    · exact hr
    · exact il
    · exact ir
  | unionL hl il =>
    apply optUnion_left
    · exact hl
    · exact il
  | unionR hr ir =>
    apply optUnion_right
    · exact hr
    · exact ir
  | star0 r => apply optStar_zero
  | starApp hr _ ir it =>
    apply optStar_step
    · exact hr
    · exact ir
    · exact it

/-!
자동화로 증명을 줄여라. 위의 보조정리와 정리는 모두 합해 200줄이 넘는다. 한 줄에 담는 내용의 양은
비슷하게 유지하면서 `re_opt_match''`를 50줄 이하로 증명하라. `re_opt_match`와 그 앞의 보조정리는 쓰지 않는다.
모든 `apply`를 `constructor`, `assumption`, `contradiction`, `solve_by_elim`, `first` 같은 전술로 바꾸어
정규식의 특정 생성자나 보조정리 이름을 지정할 필요를 거의 없애라. (함수의 등식과 귀납적 명제의 모든 생성자를
사용할 수 있는 `grind [optApp, Matches]`로도 일부 경우를 해결할 수 있다.)

힌트: 안에서 밖으로 작업할 수 있다. 먼저 `induction`을 쓰고 각 경우에 보조정리의 증명을 복사한다. 함수는
`simp only [re_opt, optApp]`로 펼친다. 가장 안쪽의 경우부터 자동화한 뒤 바깥으로 나아가라. 전체 증명이
컴파일되는지 자주 확인하고, 실패하면 마지막으로 컴파일되던 지점까지 최근 변경을 되돌려라.
-/

theorem re_opt_match'' {s : List α} {r : RegExp α} : Matches s r → Matches s (re_opt r) := by sorry

/-!
### 선택 연습문제: 펌핑 보조정리

#### 연습문제: 별 3개, 심화, 선택 (pumping_redux_strong)

`solve_by_elim`, `omega`, `repeat`, `<;>`, `try` 등을 사용해 `IndProp`의 선택 문제였던 더 강한 펌핑
보조정리를 짧게 증명하라.
-/

theorem pumping {s : List α} {r : RegExp α} (h : Matches s r) (len : pumping_constant r ≤ s.length) :
    ∃ s₁ s₂ s₃, s = s₁ ++ s₂ ++ s₃ ∧ s₂ ≠ [] ∧ s₁.length + s₂.length ≤ pumping_constant r ∧
      ∀ m, Matches (s₁ ++ napp m s₂ ++ s₃) r := by sorry

/-!
## 가설 탐색

증명이 간결해졌지만 여전히 반복이 많다. 먼저 모순인 경우들을 처리해 보자. 이 경우에는 공통으로 다음 두
가설이 있다.

```
      h₁ : beval s b = true
```

그리고

```
      h₂ : beval s b = false
```

두 가설이 모순인 것은 분명하지만 증명 과정은 조금 복잡하다. `h₁`과 `h₂`를 찾아 `rw`한 뒤 `contradiction`을
실행해야 한다. 이 과정을 자동화해 보자.

(사실 이 경우 Lean의 내장 전술 `grind`를 쓰면 된다. 여기서는 전방 탐색 전술을 직접 만드는 법을 보이기 위해
당분간 사용하지 않겠다.)

먼저 해당 스크립트 조각을 두 가설의 이름을 받는 짧은 매크로로 분리하자.
-/

local macro "rwd " h₁:ident h₂:ident : tactic =>
  `(tactic| (rw [$h₁:ident] at $h₂:ident; contradiction))

theorem ceval_deterministic'' {c : Com} {s t u : State} (h : CEval c s t) (k : CEval c s u) : t = u := by
  induction h generalizing u <;> cases k <;> try solve_by_elim
  case seq.seq ih₁ ih₂ _ k₁ k₂ =>
    rw [← ih₁ k₁] at k₂
    solve_by_elim
  case ifTrue.ifFalse hb _ _ hb' _ => rwd hb hb'            -- <-----
  case ifFalse.ifTrue hb _ _ hb' _ => rwd hb hb'            -- <-----
  case whileFalse.whileTrue hb _ hb' _ _ => rwd hb hb'      -- <-----
  case whileTrue.whileFalse hb _ _ _ _ hb' => rwd hb hb'    -- <-----
  case whileTrue.whileTrue ih₁ ih₂ _ _ k₁ k₂ =>
    rw [← ih₁ k₁] at k₂
    solve_by_elim

/-!
조금 나아졌지만 원하는 것은 Lean이 적절한 가설까지 찾아 주는 것이다. 이름 대신 _형태_로 가설을 찾는 전술
`rename`을 사용하면 된다. `rename p => h`는 타입이 패턴 `p`와 일치하는 가장 최근 가설을 찾아 `h`라고 부른다.
패턴의 `_`에는 무엇이든 올 수 있다.
-/

local macro "find_rwd" : tactic =>
  `(tactic| (rename _ = true => h₁; rename _ = false => h₂; rwd h₁ h₂))

/-!
이 매크로는 무언가가 `true`와 같다는 가설 하나와 무언가가 `false`와 같다는 가설 하나를 찾는다. 그런 가설을
찾으면 `h₁`과 `h₂`라고 부르고 둘에 `rwd` 전술을 적용한다. 그런 가설이 없거나, 두 등식의 왼쪽이 서로 다른
식이라 `rw`가 바꿀 부분을 찾지 못하면 `find_rwd`는 실패한다.

(매크로 안의 이름 `h₁`과 `h₂`는 이를 사용하는 증명의 이름과 충돌하지 않는다. Lean은 매크로가 도입한 이름을
사용자가 적은 이름과 구별한다. 이 성질을 _위생성_이라고 한다.)

귀납법의 각 경우에 실행하는 전술 목록에 이 전술을 추가하면 모순인 경우가 모두 처리된다.
-/

theorem ceval_deterministic''' {c : Com} {s t u : State} (h : CEval c s t) (k : CEval c s u) : t = u := by
  induction h generalizing u <;> cases k <;>
    (try find_rwd) <;>            -- <------
    try solve_by_elim
  case seq.seq ih₁ ih₂ _ k₁ k₂ =>
    rw [← ih₁ k₁] at k₂
    solve_by_elim
  case whileTrue.whileTrue ih₁ ih₂ _ _ k₁ k₂ =>
    rw [← ih₁ k₁] at k₂
    solve_by_elim

/-!
남은 경우를 보자. 모두 귀납 가설에 필요한 조건을 제공해 등식을 얻고 그 등식으로 다시 쓴다. 이때 사용할
가설을 찾는 과정도 자동화할 수 있다.
-/

local syntax "find_eqn" : tactic

local macro_rules
  | `(tactic| find_eqn) => `(tactic|
      (rename ∀ {_}, _ → _ = _ => ih
       first
         | (have e := ih ‹_›; subst e)
         | (revert ih; find_eqn; intro ih)))

/-!
이 매크로에는 설명이 더 필요하다.

  - 패턴 `∀ {_}, _ → _ = _`은 ‘모든 `x`에 대해 _`x`의 어떤 성질_이 _어떤 등식_을 함의한다’는 형태의 가설과
    일치한다. 이 가설을 `ih`라고 부른다.
  - `‹_›`는 ‘여기에 맞는 어떤 가설’을 뜻하며 `assumption`으로 찾는다. `\f<`와 `\f>`로 입력한다. 따라서
    `ih ‹_›`는 구체적인 `x`에서 그 성질이 성립한다는 증거를 찾고, 그 결과로 얻은 등식이 `e`다.
  - `subst e`는 등식을 이용해 모든 가설과 목표에서 한 변수를 다른 변수로 바꾸고 그 등식을 없앤다. 양변이
    이미 같으면 실패한다.
  - `first | t₁ | t₂`는 `t₁`을 실행하고, 실패하면 그 효과를 되돌린 뒤 `t₂`를 실행한다. 여기서 두 번째 대안은
    맞지 않는 가설 `ih`를 `revert`로 잠시 치우고, `find_eqn`을 다시 호출해 다음 가설을 시도한 뒤, 마지막에
    `ih`를 되돌려 놓는다.

`find_eqn`은 자기 자신을 호출하므로 `macro` 명령 하나로는 정의할 수 없다. 오른쪽에서 쓰려면 그 단어가 먼저
있어야 한다. 그래서 `syntax`로 먼저 선언하고 `macro_rules`로 의미를 정한다.
-/

theorem ceval_deterministic'''' {c : Com} {s t u : State} (h : CEval c s t) (k : CEval c s u) : t = u := by
  induction h generalizing u <;> cases k <;>
    (try find_rwd) <;>
    (try find_eqn) <;>            -- <-------
    solve_by_elim

/-!
이 접근법의 큰 장점은 언어가 바뀌어도 새 증명 스크립트가 잘 견딘다는 것이다. 언어에 `repeat` 명령을 추가해
확인해 보자.
-/

namespace Repeat

inductive Command where
  | skip
  | assign (x : String) (a : AExp)
  | seq (left right : Command)
  | ite (b : BExp) (yes no : Command)
  | whileDo (b : BExp) (body : Command)
  | repeatUntil (body : Command) (b : BExp)

/-!
`repeatUntil c b`는 `whileDo`와 비슷하지만 본문을 실행한 _뒤에_ 가드를 검사하고, 가드가 _거짓_인 동안
반복한다. 따라서 본문을 언제나 적어도 한 번은 실행한다.
-/

inductive Eval : Command → State → State → Prop where
  | skip : Eval .skip s s
  | assign : Eval (.assign x a) s (update s x (aeval s a))
  | seq {c d : Command} : Eval c s t → Eval d t u → Eval (.seq c d) s u
  | ifTrue {c d : Command} : beval s b = true → Eval c s t → Eval (.ite b c d) s t
  | ifFalse {c d : Command} : beval s b = false → Eval d s t → Eval (.ite b c d) s t
  | whileFalse {c : Command} : beval s b = false → Eval (.whileDo b c) s s
  | whileTrue {c : Command} : beval s b = true → Eval c s t → Eval (.whileDo b c) t u → Eval (.whileDo b c) s u
  | repeatEnd {c : Command} : Eval c s t → beval t b = true → Eval (.repeatUntil c b) s t
  | repeatLoop {c : Command} : Eval c s t → beval t b = false → Eval (.repeatUntil c b) t u →
      Eval (.repeatUntil c b) s u

/-!
예를 들어 가드가 참인 루프는 본문을 한 번 실행한 뒤 멈춘다.
-/

example (s : State) : Eval (.repeatUntil .skip .tru) s s := .repeatEnd .skip rfl

/-!
결정성 증명은 첫 시도에 완성되지 않는다. 앞에서 만든 자동화가 `repeatEnd`와 `repeatLoop`가 짝지어진 경우를
처리하지 못한다.
-/

example {c : Command} {s t u : State} (h : Eval c s t) (k : Eval c s u) : t = u := by
  induction h generalizing u <;> cases k <;>
    (try find_rwd) <;> (try find_eqn) <;> try solve_by_elim
  case repeatEnd.repeatLoop =>    -- `b`가 거짓인 경우(모순)
    find_rwd
  case repeatLoop.repeatEnd =>    -- `b`가 참인 경우(모순)
    find_rwd

/-!
왜 `find_rwd`로 이미 해결되지 않았을까? 실행 순서가 잘못되었다. `b`에 관한 두 가설에는 본문을 실행한 뒤의
상태가 서로 다른 변수로 나온다. `find_eqn`이 두 상태가 같다는 것을 밝힌 뒤에야 `find_rwd`가 동작한다. 다행히
`find_eqn`과 `find_rwd`의 호출 순서만 바꾸면 해결된다.
-/

theorem deterministic {c : Command} {s t u : State}
    (h : Eval c s t) (k : Eval c s u) : t = u := by
  induction h generalizing u <;> cases k <;>
    (try find_eqn) <;> (try find_rwd) <;> try solve_by_elim

end Repeat

/-!
이 예들은 Lean의 ‘고도 자동화’로 할 수 있는 일을 조금 보여 준다. 매크로에서 문맥을 탐색하는 세부 동작은
다소 까다롭고, 솔직히 그런 매크로를 디버깅하는 일도 즐겁지만은 않다. 그래도 단순한 용례부터 증명에 도입할
가치는 충분하다. 반복을 덜고 나중에 정의가 바뀌어도 증명을 유지하기 쉬워진다. (매크로로 부족하면 `import
Lean`을 한 뒤 `elab`을 이용해, 목표와 문맥을 살펴보는 전술을 평범한 Lean 프로그램으로 작성할 수도 있다.)

## 메타변수: 값을 나중에 정하기

장을 마치기 전에 Lean의 편의 기능을 더 보자. 먼저, 양화된 변수에 값을 정하는 시점을 늦출 수 있다. 그
이유를 이해하기 위해 `Imp`의 다음 예를 떠올려 보자.

```
      X := 2;
      if (X <= 1)
        then Y := 3
        else Z := 4
      end
```
-/

def branchExample : Com :=
  .seq (.assign X (.num 2)) (.ite (.le (.id X) (.num 1)) (.assign Y (.num 3)) (.assign Z (.num 4)))

theorem ceval_example1 : CEval branchExample emptyState (update (update emptyState X 2) Z 4) := by
  -- 중간 상태 `mid`를 지정한다.
  apply CEval.seq (mid := update emptyState X 2)
  · apply CEval.assign
  · apply CEval.ifFalse
    · rfl
    · apply CEval.assign

/-!
증명의 첫 단계에서 생성자 `CEval.seq`의 ‘숨은’ 인수로 제법 긴 식을 명시했다. `CEval.seq`의 타입을 보자.

```
      CEval.seq : CEval c st mid → CEval d mid out → CEval (.seq c d) st out
```

양화된 변수 `mid`는 결론에 나타나지 않으므로 결론과 현재 목표를 단일화해도 Lean은 이 변수의 적당한 값을
찾지 못한다. `_`를 적어 값을 당장 찾으라고 하면 이 단계는 실패한다.
-/

example : CEval branchExample emptyState (update (update emptyState X 2) Z 4) := by
  fail_if_success refine CEval.seq (mid := _) ?_ ?_
  -- ==> don't know how to synthesize placeholder for argument `mid`
  exact ceval_example1

/-!
그런데 바로 다음에 `CEval.assign`을 적용하면 `mid`의 값이 분명해진다. Lean이 이 단계까지 기다릴 수 있다면
값을 직접 적을 필요가 없다. 인수를 생략하면 `apply`가 바로 그 일을 한다.
-/

example : CEval branchExample emptyState (update (update emptyState X 2) Z 4) := by
  apply CEval.seq           -- 메타변수 `?mid`를 도입한다
  · apply CEval.assign      -- `?mid`의 값을 정한다
  · apply CEval.ifFalse     -- 3
    · rfl
    · apply CEval.assign

/-!
`apply`는 정리의 결론과 목표를 단일화한 다음, 그 과정에서 도입한 모든 변수에 구체적인 값이 주어졌는지 따지지
않는다. 값이 없는 변수는 `?mid`처럼 쓰는 _메타변수_가 되고, 그 값은 나중에 정해진다.

위 증명을 한 단계씩 실행하면 위치 1에서 두 하위 목표에 모두 메타변수 `?mid`가 보인다. `State`를 요구하는 세
번째 목표 `case mid`도 있는데, 이것이 메타변수 자신이다. 위치 2에서 `?mid`가 구체적인 값으로 바뀌고, `case
mid`는 따로 처리하지 않아도 사라진다. 두 번째 하위 목표를 시작하는 위치 3에는 `?mid` 대신 첫 번째 하위
목표에서 정한 값 `update emptyState X (aeval emptyState (AExp.num 2))`가 이미 들어 있다.

지금까지 본 여러 전술도 같은 방식으로 메타변수를 도입할 수 있다.

예를 들어 `∃ x, P x` 형태의 목표에서 `exists t`를 사용하려면 구체적인 항 `t`를 주어 목표를 `P t`로 바꿔야
한다. 그런데 `∃`는 생성자 `Exists.intro`가 있는 귀납적 명제이므로 `apply Exists.intro`라고 쓸 수도 있다.
그러면 `t` 자리에 증인(witness)을 뜻하는 새 메타변수 `?w`를 도입해 `P ?w`를 목표로 남긴다. 이후 증명 단계의
단일화 과정에서 `?w`의 값이 정해져야 한다.

```
      if (X <= Y)
        then Z := Y - X
        else Y := X + Z
      end
```
-/

def compareExample : Com :=
  .ite (.le (.id X) (.id Y)) (.assign Z (.minus (.id Y) (.id X))) (.assign Y (.plus (.id X) (.id Z)))

theorem eexists_example : ∃ s, CEval compareExample (update (update emptyState X 2) Y 1) s := by
  apply Exists.intro
  · apply CEval.ifFalse
    · rfl
    · apply CEval.assign

/-!
`constructor`는 생성자를 알아서 골라 `apply`하는 것과 같다. `ceval_example1`의 증명에서 `apply CEval.seq` 대신
`constructor`를 쓸 수 있었다. 그러면 Lean이 일치하는 생성자 `CEval.seq`를 선택하고 중간 상태를 다음 단계에서
정할 메타변수로 남긴다. `constructor`로 다시 쓴 증명을 보자.
-/

example : CEval branchExample emptyState (update (update emptyState X 2) Z 4) := by
  constructor
  · constructor
  · apply CEval.ifFalse     -- `constructor`는 `ifTrue`를 고른다
    · rfl
    · constructor

/-!
`solve_by_elim`은 사실을 적용하면서 진행하므로 역시 메타변수를 남겨 두고, 정한 값이 틀린 것으로 드러나면
백트래킹한다. 따라서 사용할 수 있는 생성자를 알려 주면 증인과 유도 과정을 모두 찾아낸다.
-/

example : ∃ s, CEval compareExample (update (update emptyState X 2) Y 1) s := by
  show_term solve_by_elim [Exists.intro, CEval.ifTrue, CEval.ifFalse, CEval.assign]

/-!
`show_term`에 커서를 놓으면 찾아낸 상태와 유도 과정을 볼 수 있다.

한 가지 요령이 있다. 힌트를 많이 준 탐색이 `apply` 몇 번보다 강력하니 가진 생성자와 보조정리를 모두 주고
항상 탐색하고 싶을 수 있다. 하지만 탐색은 더 느리고, 쓸 수 있는 사실과 값이 정해지지 않은 메타변수가 많을수록
시도할 조합도 늘어난다. 익숙한 사람들은 힌트 목록을 짧게 유지하고, 느린 탐색은 `show_term`이 출력한 증명으로
바꾸는 경우가 많다.

### 메타변수의 제약

증명이 성공하려면 증명이 끝날 때 모든 메타변수의 값이 정해져 있어야 한다. 그렇지 않으면 Lean은 당연히
증명을 받아들이지 않는다. 전술은 증명 객체를 구성하는데, 메타변수가 남은 증명 객체는 아직 미완성이기
때문이다.
-/

theorem silly1 (P : Nat → Nat → Prop) (Q : Nat → Prop)
    (p : ∀ x y, P x y) (q : ∀ x y, P x y → Q x) : Q 42 := by
  apply q
  · apply p
  · exact 0

/-!
`apply q` 다음의 목표는 `P 42 ?y`와, `case y`로 표시되는 수 하나다. `apply p`는 _모든_ `?y`에 대해 첫 번째
목표를 증명하므로 `?y`의 값을 정하지 않으며, 뒤에도 값을 정할 단계가 없다. 그래서 마지막까지 `case y`가 목표로
남고, 아무 수나 직접 골라야 한다. 마지막 줄이 없으면 `case y`와 목표 `⊢ Nat`를 보여 주는 “unsolved goals”
오류가 난다. 직접 해 보라.

메타변수에는 또 하나의 제약이 있다. 메타변수를 만들 시점에 없던 일반 변수가 들어 있는 항으로는 그 값을
정할 수 없다. 이런 대입을 허용하면 Lean 논리의 일관성이 깨지기 때문이다.
-/

example (P : Nat → Nat → Prop) (Q : Nat → Prop)
    (p : ∃ y, P 42 y) (q : ∀ x y, P x y → Q x) : Q 42 := by
  apply q
  fail_if_success
    obtain ⟨y, hy⟩ := p
    apply hy
  -- ==> Tactic `apply` failed: could not unify the type of `hy`
  exact p.choose_spec

/-!
`apply q`가 `P`의 두 번째 인수 자리에 메타변수를 만들 때 변수 `y`는 아직 문맥에 없었다. 그래서 `y`는 그
메타변수의 값이 될 수 없다. (마지막 줄은 `p`만 언급하는 항으로 이 막다른 길을 빠져나온다. `p.choose`는 ‘`p`가
존재한다고 말하는 어떤 수’이며 선택 공리에 의존한다.)

이 경우 해결책은 간단하다. `apply q` _전에_ `obtain`을 실행한다.
-/

theorem silly2_fixed (P : Nat → Nat → Prop) (Q : Nat → Prop)
    (p : ∃ y, P 42 y) (q : ∀ x y, P x y → Q x) : Q 42 := by
  obtain ⟨y, hy⟩ := p
  apply q
  apply hy

/-!
마지막 단계에서 `apply hy`는 목표에 있는 메타변수를 `y`와 단일화한다. 여기서는 `assumption`도 쓸 수 있다.
메타변수의 값을 정해 어느 가설과 목표를 일치시킬 수 있으면 목표를 해결하기 때문이다.
-/

example (P : Nat → Nat → Prop) (Q : Nat → Prop) (p : ∃ y, P 42 y)
    (q : ∀ x y, P x y → Q x) : Q 42 := by
  obtain ⟨y, hy⟩ := p
  apply q
  assumption

/-!
`solve_by_elim`은 두 단계를 모두 해 주므로 증명을 더 줄일 수 있다. 다만 `p`를 스스로 분해하지는 않으므로
`obtain`은 여전히 필요하다.
-/

example (P : Nat → Nat → Prop) (Q : Nat → Prop) (p : ∃ y, P 42 y)
    (q : ∀ x y, P x y → Q x) : Q 42 := by
  fail_if_success solve_by_elim
  obtain ⟨y, hy⟩ := p
  solve_by_elim

/-!
## 등식 해결기 `grind`

Lean에는 수학이나 논리의 특정 영역을 위한 알고리즘을 사용해 일정한 종류의 목표를 자동으로 해결하는 전용
전술이 있다. `Imp`에서 `omega`를 소개했고, 여기서는 `grind`를 배운다. `grind`는 그런 알고리즘 여러 개를
결합한 전술이다. 그 중심에 있는 등식 추론부터 살펴보자.

`omega`는 덧셈과 상수를 곱하는 곱셈의 성질을 이용해 등식을 증명한다. 더 기초적인 접근법은 식에 나타나는 모든
함수를 동작을 알 수 없는 블랙박스로 보는 것이다. 그래도 등호 자체의 성질만으로 증명할 수 있는 식이 있다.
예를 들어 `f`와 `g`에 대해 아무것도 몰라도 `y = f x → g y = g (f x)`가 성립한다.
-/

theorem eq_example1 (f : α → β) (g : β → γ) (x : α) (y : β) (h : y = f x) : g y = g (f x) := by
  rw [h]

/-!
등호의 핵심 성질은 다음과 같다.

  - 반사성
  - 대칭성
  - 추이성
  - _합동성_. 같은 값은 함수나 술어에
    대입해도 같다.

위 증명에서 `rw`가 이용한 것이 바로 합동성이다. `a = b`이면 `f a = f b`이다. `ProofObjects` 장에서는 이
생각을 ‘라이프니츠 등식’이라는 이름으로 더 자세히 다룬다.

`grind`는 같다고 알려진 것들을 모두 추적하면서 이 네 성질에 대해 닫히도록 확장한다. 이 알고리즘을 _합동
폐포_(congruence closure)라고 한다. 목표를 증명할 때는 목표의 부정을 가정하고 모순을 찾는다.
-/

theorem eq_example1' (f : α → β) (g : β → γ) (x : α) (y : β) : y = f x → g y = g (f x) := by
  grind

/-!
`grind`는 생성자도 처리할 수 있다. 각 생성자가 단사라는 점과 서로 다른 생성자가 구별된다는 점도 이용한다.
-/

theorem eq_example2 (n m o p : Nat) (h : (n,o) = (m,p)) : n = m := by
  grind

theorem eq_example3 (h : α) (t : List α) : [] ≠ h :: t := by
  grind

/-!
`grind`를 쓰면 직접 전술을 정의하지 않고도 결정성 증명을 아주 짧게 만들 수 있다. 앞에서 다시 쓰기와
`contradiction`으로 증명한 모순인 경우들은 같은 식이 서로 다른 생성자 `true`, `false`와 같다는 등식일
뿐이다. 게다가 `grind`는 문맥에 있는 전칭 양화된 가설에도 값을 대입하므로 귀납 가설을 사용할 수 있다. 따라서
`seq`와 `whileTrue`의 경우도 따로 다룰 필요가 없다.
-/

theorem ceval_deterministic_congruence {c : Com} {s t u : State} (h : CEval c s t) (k : CEval c s u) : t = u := by
  induction h generalizing u <;> cases k <;> grind

/-!
#### 연습문제: 별 2개, 표준 (automatic_solvers)

다음 문제들은 비교적 긴 수동 증명으로도 풀 수 있지만, 각각 앞에서 배운 자동 해결기 `grind`나 `omega`를 한 번만
호출해 해결할 수 있다.
-/

theorem cons_equal (n m : α) (l : List α) : n = m → n :: l = m :: l := by sorry

theorem plus_le_cancel_r (n m p : Nat) : n+p ≤ m+p → n ≤ m := by sorry

theorem no_half (n : Nat) : 2*n ≠ 1 := by sorry

theorem pair_equal (a b c d : α) (e : α × α) : (a,(b,c)) = (d,e) → e = (d,c) → b = d := by sorry

end LF.Auto
