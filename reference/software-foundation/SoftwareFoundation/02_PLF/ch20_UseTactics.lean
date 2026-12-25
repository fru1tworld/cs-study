import SoftwareFoundation.«02_PLF».ch01_Equiv
import SoftwareFoundation.«02_PLF».ch08_StlcProp
import SoftwareFoundation.«02_PLF».ch10_Sub
import SoftwareFoundation.«02_PLF».ch19_LibTactics

/-!
# UseTactics: 예제로 익히는 Lean 전술 라이브러리

이 장의 원문은 Arthur Chargueraud가 집필하고 관리한다.

Lean에는 `rfl`, `intro`, `cases` 등의 내장 전술이 있다. 그중 가장 단순한 것만으로도 증명할 수 있지만 좀 더
다양한 전술을 함께 쓰면 생산성을 크게 높일 수 있다. 이 장은 그런 전술을 익히는 입문서다. 일부는 Lean에 내장되어
있고, 나머지는 `LibTactics` 장에서 정의한 작은 전술들이다.

이 입문서는 저자가 만든, 역시 LibTactics라는 이름의 라이브러리를 따라간다. 강력한 전술을 제공하는 패키지로
SSReflect도 있다. 저자는 둘의 차이를 두 가지로 설명한다.

  - SSReflect는 주로 수학 정리를 증명하기 위해, LibTactics는 주로 프로그래밍 언어에 관한 정리를 증명하기 위해
    개발되었다. 특히 LibTactics에는 SSReflect에 대응하는 것이 없는 유용한 전술이 여럿 있다.
  - SSReflect는 전술을 표현하는 방식 전체를 새로 설계했고, LibTactics는 대체로 전통적인 방식을 유지하면서 전술을
    추가한다. 이 때문에 처음 접하기에는 LibTactics가 아마 더 수월할 것이다.

여기서는 가장 유용한 기능에 집중하며 모든 기능을 다루지는 않는다. 우리가 쓰는 전술의 정의는 `LibTactics` 장에
있고, 원래 라이브러리의 문서와 시연은 <https://www.chargueraud.org/softs/tlc/>에서 볼 수 있다.

그 장의 전술은 `scoped`로 정의했으므로 파일을 불러오는 것에 더해 네임스페이스도 연다.
-/

namespace PLF.UseTactics

open PLF.LibTactics

/-!
예제는 "Software Foundations"의 핵심 장에서 가져왔다. 같은 일을 하는 여러 방법을 비교하려고 목표를 복제하는
전술을 쓴다. `dup n`은 현재 목표의 사본 `n`개를 만든다.

## 가정에 이름 붙이기와 역전

이 절에서는 두 가지를 다룬다.

  - `introv`: 가정에 효율적으로 이름을 붙인다.
  - `cases`와 `inversion`: 가정을 역전하고 그 결과에 이름을 붙인다.

### `introv` 전술

`introv`는 정리의 변수를 자동으로 도입하고 가정에는 직접 이름을 붙이게 해 준다. 아래 결정성 명제의 변수 `c`,
`s`, `t`, `u`는 명제에서 이미 이름을 정했으므로 다시 지정할 필요가 없다. 반면 두 가정에는 `e₁`과 `e₂`처럼 이름을
붙이는 것이 유용하다.
-/

example : ∀ (c : Com) (s t u : State), Com.EvalR c s t → Com.EvalR c s u → t = u := by
  introv e₁ e₂  -- `intro c s t u e₁ e₂` 대신 쓴다
  exact _root_.ceval_deterministic e₁ e₂

/-!
Lean에서는 대개 이 문제를 처음부터 피한다. 정리의 콜론 앞에 적은 것은 거기 적힌 이름 그대로 처음부터 문맥에
들어 있기 때문이다. 이 장의 다른 정리도 이런 형태로 서술한다.
-/

theorem IntrovExamples.ceval_deterministic {c : Com} {s t u : State}
    (e₁ : Com.EvalR c s t) (e₂ : Com.EvalR c s u) : t = u := _root_.ceval_deterministic e₁ e₂

/-!
이름 붙일 가정이 없으면 `introv`를 인자 없이 호출한다.
-/

theorem dist_exists_or {α : Type} (P Q : α → Prop) :
    (∃ x, P x ∨ Q x) ↔ (∃ x, P x) ∨ (∃ x, Q x) := by
  constructor
  · rintro ⟨x, hx | hx⟩
    · exact Or.inl ⟨x, hx⟩
    · exact Or.inr ⟨x, hx⟩
  · rintro (⟨x, hx⟩ | ⟨x, hx⟩)
    · exact ⟨x, Or.inl hx⟩
    · exact ⟨x, Or.inr hx⟩

example : ∀ (α : Type) (P Q : α → Prop),
    (∃ x, P x ∨ Q x) ↔ (∃ x, P x) ∨ (∃ x, Q x) := by
  introv  -- `intro α P Q` 대신 쓴다
  exact dist_exists_or P Q

/-!
`introv`는 `∀`와 `→`가 번갈아 나오는 명제에도 적용할 수 있다.
-/

theorem IntrovExamples.ceval_deterministic' {c : Com} {s t : State} (e₁ : Com.EvalR c s t) :
    ∀ u, Com.EvalR c s u → t = u := by
  introv e₂  -- `intro u e₂` 대신 쓴다
  exact _root_.ceval_deterministic e₁ e₂

example : ∀ (c : Com) (s t : State), Com.EvalR c s t → ∀ u, Com.EvalR c s u → t = u := by
  introv e₁ e₂  -- `intro c s t e₁ u e₂` 대신 쓴다
  exact _root_.ceval_deterministic e₁ e₂

/-!
우리가 만든 `introv`는 단순한 이름만 받는다. 가정을 도입하면서 바로 분해하려면 인자로 구조화된 패턴을 받는
`rintro`를 쓴다. 아래의 패턴 `⟨x, hx⟩`는 존재 명제를 어떤 이름으로 도입한 뒤 `obtain ⟨x, hx⟩`로 분해하는 것과
같다.
-/

theorem exists_impl {α : Type} (P : α → Prop) (Q : Prop)
    (h : ∀ x, P x → Q) : (∃ x, P x) → Q := by
  rintro ⟨x, hx⟩
  exact h x hx

/-!
가정을 드러내기 위해 정의를 펼쳐야 하는 경우에도 `introv`는 동작한다.
-/

def Monotone (f : Nat → Nat) : Prop := ∀ x y, x ≤ y → f x ≤ f y

example : Monotone (fun n => n + 1) := by
  introv h
  exact Nat.succ_le_succ h

/-!
### 역전: `cases`와 `inversion`

역전 전술은 세 가지 이유로 불편할 수 있다. 첫째, 대개 곧바로 치환해 없앨 등식을 여럿 만든다. 둘째, 가정에 뜻을
알아보기 어려운 이름을 붙인다. 셋째, 역전한 가정은 대개 다시 필요하지 않은데도 문맥에 그대로 남긴다.

Lean의 `cases`는 세 문제를 모두 해결한다. 인덱스 사이의 등식을 치환으로 풀고, 역전한 가정을 지우며, `with`를 쓰면
새 가정에 이름을 붙일 수 있다. `with`가 없으면 새 이름은 접근할 수 없는 이름이 된다. `h₁✝`처럼 단검표가 붙어
표시되고, `rename_i`로 이름을 붙이기 전에는 직접 적을 수 없다.
-/

theorem InvertsExamples.skip_left (c : Com) : Equiv.equiv (.seq .skip c) c := by
  intro s t
  constructor
  · intro h
    dup 2
    · -- 이름을 붙이지 않는 경우
      cases h
      rename_i h₁ h₂
      cases h₁
      assumption
    · -- 이름을 붙이는 경우
      cases h with
      | seq h₁ h₂ =>
        cases h₁
        exact h₂
  · intro h
    exact .seq .skip h

/-!
`cases`에는 한계가 있다. 인덱스 사이의 등식을 풀지 못하면 "Dependent elimination failed"라는 오류를 내며 실패한다.
이 강의에서 첫 권부터 쓴 `inversion`은 그런 등식을 가정으로 남겨 둔다. 다음 예제에서 `cases`는 `n + n = n + 1`을
풀어야 한다.
-/

example (n : Nat) (h : n.succ ≤ n + n) : 1 ≤ n := by
  fail_if_success cases h
  inversion h with
  | refl => omega
  | step => omega

/-!
다음은 조금 더 흥미로운 예제다. 순차 실행의 경우만 살펴본다. `induction` 뒤의 가정 `k`는 `c₁; c₂`가 `s`를 `u`로도
보낸다는 뜻이다. `cases`는 이를 두 부분의 평가와 새로운 중간 상태로 나눈다. 나머지 경우는 다음 장의 주제인
자동화에 맡긴다.
-/

theorem InvertsExamples.ceval_deterministic {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := by
  induction h generalizing u with
  | seq h₁ h₂ ih₁ ih₂ =>
    dup 2
    · cases k
      rename_i s' k₁ k₂  -- 목표를 보고 이름을 추측해야 했다
      cases ih₁ k₁
      exact ih₂ k₂
    · cases k with
      | seq k₁ k₂ =>
        cases ih₁ k₁
        exact ih₂ k₂
  | _ => cases k <;> grind

/-!
이 방식으로 쓴 증명 전체는 다음과 같다.
-/

theorem InvertsExamples.ceval_deterministic' {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := by
  induction h generalizing u with
  | skip => cases k with | skip => rfl
  | asgn ha =>
    -- 역전하기 전부터 있던 등식 `ha`는 `cases`가 치환하지 않는다. 그래서 직접 다시 쓴다.
    cases k with | asgn ha' => rw [← ha, ← ha']
  | seq h₁ h₂ ih₁ ih₂ =>
    -- `@`를 붙이면 생성자의 암묵적 인자에도 이름을 줄 수 있다. 여기서는 새 상태를 `s'`이라고 부른다.
    cases k with
    | @seq _ _ _ s' _ k₁ k₂ =>
      have same : _ = s' := ih₁ k₁
      subst same
      exact ih₂ k₂
  | ifTrue hb h ih =>
    cases k with
    | ifTrue _ k => exact ih k
    | ifFalse hb' _ =>
      -- `b`가 `true`와 `false`로 모두 평가되므로 모순이다.
      rw [hb] at hb'
      contradiction
  | ifFalse hb h ih =>
    cases k with
    | ifTrue hb' _ => rw [hb] at hb'; contradiction
    | ifFalse _ k => exact ih k
  | whileFalse hb =>
    cases k with
    | whileFalse _ => rfl
    | whileTrue hb' _ _ => rw [hb] at hb'; contradiction
  | whileTrue hb h₁ h₂ ih₁ ih₂ =>
    cases k with
    | whileFalse hb' => rw [hb] at hb'; contradiction
    | whileTrue _ k₁ k₂ =>
      cases ih₁ k₁
      exact ih₂ k₂

/-!
역전의 결과로 목표가 하나만 생기면 한 줄로 적는 편이 읽기 좋다. 그러면 증명의 나머지를 더 들여 쓰지 않고 이어 갈
수 있다.
-/

theorem InvertsExamples.skip_left' (c : Com) : Equiv.equiv (.seq .skip c) c := by
  intro s t
  constructor
  · intro h
    cases h with | seq u v =>  -- 새 가정의 이름은 `u`와 `v`다
    cases u
    exact v
  · exact fun h => .seq .skip h

/-!
아래는 조금 더 복잡한 예제다. 역전할 가정의 이름을 새 가정에 다시 쓸 수 있다는 점도 확인할 수 있다. 첫 번째
증명은 `inversion`과 새 이름들을, 두 번째 증명은 `cases`와 이름 `h` 하나만을 쓴다. 마지막의 `h`는 문맥에서 `X`를
찾으면 화살표 타입이 나온다고 주장하지만 실제로는 `Bool`이 나오므로 남는 경우가 없다.
-/

theorem InvertsExamples1.typing_nonexample_1 :
    ¬ ∃ τ, Stlc.HasType ∅ (.abs "X" .bool (.abs "Y" .bool (.app (.var "X") (.var "Y")))) τ := by
  dup 2
  · intro ⟨τ, hc⟩
    inversion hc with
    | abs h₁ =>
      inversion h₁ with
      | abs h₂ =>
        inversion h₂ with
        | app _ hf =>
          inversion hf with
          | var hx => injections
  · intro ⟨τ, h⟩
    cases h with | abs _ _ _ _ _ h =>
    cases h with | abs _ _ _ _ _ h =>
    cases h with | app _ _ _ _ _ h _ =>
    cases h with | var _ _ _ h =>
    cases h

/-!
가정 `h`를 역전한 뒤에도 `h`를 문맥에 남겨야 하는 드문 경우에는 사본을 역전한다.
-/

example (n : Nat) (P : n + 1 ≤ 1 → Prop) (all : ∀ h, P h) (h : n + 1 ≤ 1) : n = 0 ∧ P h := by
  have h' := h
  cases h' with
  | refl => exact ⟨rfl, all h⟩
  | step h' => exact absurd h' (Nat.not_succ_le_zero n)

/-!
## 여러 항의 논리 연결사를 다루는 전술

`∧`와 `∨`는 이항 연결사이므로 사실 `n`개를 묶은 논리곱이나 논리합은 다루기가 번거로울 수 있다. 이 절에서는 이를
`n`항으로 다루는 두 전술을 소개한다.

  - `splits`: `n`항 논리곱을 분해한다.
  - `branch`: `n`항 논리합에서 항 하나를 고른다.

### `splits` 전술

`splits`는 명제 `n`개의 논리곱인 목표를 목표 `n`개로 나눈다. 예를 들어 `P ∧ Q ∧ R`을 `P`, `Q`, `R` 세 목표로
나눈다. 내장 전술로는 항마다 `?_`를 하나씩 적은 `refine`이 같은 일을 하며, 이때는 항의 수를 바르게 세었는지도
확인된다.
-/

theorem NaryExamples.demo_splits (n m : Nat)
    (hn : 0 < n) (hnm : n < m) (hm : m < n + 10) (hne : m ≠ 3) :
    0 < n ∧ n < m ∧ m < n + 10 ∧ m ≠ 3 := by
  dup 2
  · splits
    · exact hn
    · exact hnm
    · exact hm
    · exact hne
  · refine ⟨?_, ?_, ?_, ?_⟩
    · exact hn
    · exact hnm
    · exact hm
    · exact hne

/-!
`splits`는 `repeat' constructor`보다 적용 범위가 좁다. 후자는 `∧`의 생성자뿐 아니라 쓸 수 있는 생성자를 모두
적용하므로 각 항의 증명까지 시작한다. 아래에서는 `1 ≤ 1`과 `2 ≤ 2`를 만나 증명을 끝내 버린다. `m < n + 10` 같은 목표라면
오히려 읽기 어려운 `m.succ.le n`을 남긴다.
-/

example : 1 ≤ 1 ∧ 2 ≤ 2 := by
  dup 2
  · splits
    · exact Nat.le_refl 1
    · exact Nat.le_refl 2
  · repeat' constructor!

/-!
### `branch` 전술

`branch k of n`으로 `n`항 논리합을 증명할 수 있다. 목표가 `P ∨ Q ∨ R` 꼴이면 `branch 2 of 3`을 실행한 뒤 증명할
목표로 `Q`만 남는다.
-/

theorem demo_branch (n m : Nat) : n < m ∨ n = m ∨ m < n := by
  rcases Nat.lt_trichotomy n m with h | h | h
  · branch 1 of 3
    exact h
  · branch 2 of 3
    exact h
  · branch 3 of 3
    exact h

/-!
## 등식을 다루는 전술

이 절에서는 등식을 다루는 증명 스크립트를 간결하게 만드는 전술을 소개한다.

  - `rw [show a = b from ?_]`와 `replaces`: 다시 쓰기에 이용할 등식을 도입한다.
  - `congr`: 등식을 인자별로 나누어 증명한다.
  - `applys_eq`: 가정 `P x z`로 `P x y`를 증명하면서 등식 `y = z`를 목표로 만든다.

### 등식을 적어서 다시 쓰기

`rw [show a = b from ?_]`는 목표의 `a`를 `b`로 바꾼 다음 `a = b`의 증명을 요구한다. 매크로 `replaces a with b`는
같은 내용을 짧게 쓴 것이다. 등식이 이미 있는 보조정리라면 그 이름을 적으면 된다.
-/

theorem mult_0_plus (n m : Nat) : (0 + n) * m = n * m := by
  dup 4
  · have h : 0 + n = n := Nat.zero_add n
    rw [h]
  · rw [show 0 + n = n from ?_]
    exact Nat.zero_add n
  · replaces 0 + n with n
    exact Nat.zero_add n
  · rw [Nat.zero_add]

/-!
`show` 뒤에는 `∀ a b, a * (b + 1) = a * b + a`처럼 일반적인 명제를 쓸 수도 있다. `a`와 `b`가 큰 항이면 그 내용을
반복해서 적지 않아도 되므로 유용하다. 다시 쓴 목표가 먼저 나오고 일반적인 명제가 그다음에 나온다. 등식을 먼저
처리하고 싶으면 `have`를 쓴다.
-/

theorem EqualityExamples.mult_0_plus'' (u v w x y z : Nat)
    (residual : (u + v) * (w * x + y) + (u + v) = z) :
    (u + v) * (w * x + y).succ = z := by
  dup 2
  · rw [show ∀ a b : Nat, a * b.succ = a * b + a from ?_]
    · -- 첫 번째 목표: `(u + v) * (w * x + y) + (u + v) = z`
      exact residual
    · -- 두 번째 목표: `∀ (a b : Nat), a * b.succ = a * b + a`
      exact Nat.mul_succ
  · have expand (a b : Nat) : a * b.succ = a * b + a := Nat.mul_succ a b
    rw [expand]
    exact residual

/-!
언제나처럼 `at h`를 붙이면 목표 대신 가정 `h` 안에서 다시 쓴다.
-/

example (n m k : Nat) (h : (0 + n) * m = k) : n * m = k := by
  rw [show 0 + n = n from Nat.zero_add n] at h
  exact h

/-!
### `congr` 전술

`f a b = f a' b'`을 증명할 때 `congr`은 목표를 `a = a'`과 `b = b'`으로 줄인다. 그중 `rfl`이나 가정으로 증명되는
등식은 바로 닫는다. 예제에서는 `a = 1`, `c = c`, `d = 4`를 스스로 증명하고, 가정 두 개가 필요한 `b = 2`만 남긴다.
`grind`는 등식을 이어 붙이는 데 능하므로 전부 처리한다.
-/

theorem EqualityExamples.demo_fequals (a b c d e : Nat)
    (f : Nat → Nat → Nat → Nat → Nat) (ha : a = 1) (hb : b = e)
    (he : e = 2) (hd : d = 4) : f a b c d = f 1 2 c 4 := by
  dup 2
  · congr
    rw [hb, he]
  · grind

/-!
튜플도 생성자로 만들어지므로 `congr`을 똑같이 쓸 수 있다.
-/

example (a b c d : Nat) (h : a = c) (k : d = b) : (a, b) = (c, d) := by
  congr
  exact k.symm

/-!
### `applys_eq` 전술

`applys_eq`는 `apply`의 변형으로, 서로 맞지 않는 부분항 사이의 등식을 도입한다. 가령 목표가 명제 `P x y`이고 가정
`h`는 `P x z`라고 하자. `y`와 `z`가 같음을 안다면 `y = z`로 다시 써서 목표를 `P x z`로 바꿔도 되지만 `y`와 `z`의
값을 옮겨 적어야 한다. `applys_eq h`를 실행하면 원래 목표는 증명되고 등식 `y = z`만 남는다.
-/

example (P : Nat → Nat → Prop) (x y : Nat) (h : P x (2 * y)) : P x (y + y) := by
  applys_eq h
  -- 목표는 `y + y = 2 * y`다.
  omega

/-!
다음 예제에서는 등식이 가정에 있으므로 `applys_eq`가 이를 찾아내고 남는 목표가 없다.
-/

theorem EqualityExamples.demo_applys_eq_1 (f : Nat → Nat) (P : Nat → Nat → Prop)
    (x y z : Nat) (hz : P x (f z)) (hyz : f y = f z) : P x (f y) := by
  dup 2
  · rw [hyz]
    exact hz
  · applys_eq hz

/-!
인자 두 곳이 맞지 않으면 `applys_eq`는 등식 두 개를 만든다.
-/

theorem EqualityExamples.demo_applys_eq_2 (f : Nat → Nat) (P : Nat → Nat → Prop)
    (x₁ x₂ y₁ y₂ : Nat) (h : P (f x₂) (f y₂))
    (hx : f x₁ = f x₂) (hy : f y₁ = f y₂) : P (f x₁) (f y₁) := by
  dup 2
  · rw [hx, hy]
    exact h
  · -- `f x₁ = f x₂`와 `f y₁ = f y₂`를 모두 문맥에서 찾는다.
    applys_eq h

example (P : Nat → Nat → Prop) (x y : Nat) (h : P (2 * x) (2 * y)) : P (x + x) (y + y) := by
  applys_eq h
  · omega  -- `x + x = 2 * x`
  · omega  -- `y + y = 2 * y`

/-!
## 자주 쓰는 축약 표기

이 절에서는 증명 스크립트를 짧고 읽기 쉽게 만드는 전술을 몇 가지 소개한다.

  - `unfolds`: 목표의 머리 정의를 펼친다.
  - `exfalso`, `contradiction`, `nomatch`: 불가능한 경우를 처리한다. `tryfalse`는 이런 방법 몇 가지를 묶은 것이다.
  - `revert`와 `generalizing`: 귀납법을 쓸 준비를 한다.
  - `admits`와 `sorry`: 증명을 뒤로 미룬다.
  - 증명 중인 정리를 재귀 호출하기: 세부 사항을 맞추기 전에 귀납 증명의 구조부터 쓴다.
  - `sort_hyps`: 모든 명제를 문맥 아래쪽으로 모은다.

### `unfolds` 전술

`unfolds`는 목표의 머리 상수를 펼치므로 상수 이름을 직접 적을 필요가 없다. 한 단계만 펼친다. 사실 그마저 필요 없을
때가 많다. `exact`는 스스로 정의를 펼쳐 보기 때문이다.
-/

def bassertion (b : Bexp) (st : State) : Prop := b.eval st = true

theorem bexp_eval_true (b : Bexp) (st : State) (h : b.eval st = true) : bassertion b st := by
  dup 3
  · unfold bassertion
    assumption
  · unfolds
    assumption
  · exact h

/-!
가정 `h` 안의 정의를 펼칠 때는 정의의 이름을 적어 `unfold ... at h`를 쓴다.
-/

example (b : Bexp) (st : State) (h : bassertion b st) : b.eval st = true := by
  unfold bassertion at h
  exact h

/-!
### 불가능한 경우와 `tryfalse`

`exfalso`는 임의의 목표를 `False`로 바꾼다. 가정의 형태만으로 모순이 드러나면 `nomatch h`가 목표를 바로 닫는다.
아래의 `n + 1` 경우에 `h`는 후속자의 후속자가 `1`과 같다고 말한다.
-/

theorem demo_false (n : Nat) (h : n.succ = 1) : n = 0 := by
  cases n with
  | zero => rfl
  | succ n => nomatch h

/-!
특정한 사실에서 모순을 얻으려면 `exfalso` 뒤에 그 사실을 적용한다.
-/

theorem demo_false_arg (h : ∀ n : Nat, n < 0 → False) (hn : 3 < (0 : Nat)) :
    4 < (0 : Nat) := by
  exfalso
  exact h 3 hn

/-!
`tryfalse`는 `contradiction`, `omega`, `grind`로 가정에서 모순을 찾아보고, 없으면 목표를 그대로 둔다. 대개 경우
분석 뒤에 호출해 불가능한 경우를 없앤다.
-/

theorem demo_tryfalse (n : Nat) (h : n.succ = 1) : n = 0 := by
  cases n <;> tryfalse
  rfl

/-!
`b = true`와 `b = false`처럼 서로 모순되는 가정은 흔히 나온다. `contradiction`만으로는 두 등식을 결합하지 못하지만
`tryfalse`는 해낸다.
-/

example (b : Bool) (h : b = true) (k : b = false) : 1 = 2 := by
  fail_if_success contradiction
  tryfalse

/-!
### 귀납법 전에 일반화하기

귀납법을 쓰기 전에는 변수와 가정을 목표로 되돌려 귀납 가정이 그 모든 값에 대해 성립하게 해야 할 때가 많다.
`revert`가 이 일을 하며 여러 이름을 한꺼번에 받는다. `induction ... generalizing ...`을 쓰면 각 경우에서 이름이
다시 도입되므로 더 간단하다.

단순 타입 람다 계산의 치환 보조정리에서는 `Γ`와 `τ`를 일반화해야 한다. 여기서는 적용의 경우만 보인다. 적용을 이루는
두 부분의 타입은 `τ`와 다르다. 나머지 경우는 `StlcProp`에서 증명했다.
-/

theorem GenExample.substitution_preserves_typing (Γ : Stlc.Context) (x : String)
    (σ : Stlc.Ty) (t v : Stlc.Tm) (τ : Stlc.Ty)
    (ht : Stlc.HasType (PartialMap.update Γ x σ) t τ) (hv : Stlc.HasType ∅ v σ) :
    Stlc.HasType Γ (Stlc.subst x v t) τ := by
  dup 2
  · revert Γ τ  -- `ht`가 `Γ`와 `τ`를 언급하므로 함께 되돌린다
    induction t with
    | app t₁ t₂ ih₁ ih₂ =>
      intro Γ τ ht
      cases ht with | app _ _ _ _ _ h₁ h₂ =>
      exact .app _ _ _ _ _ (ih₁ _ _ h₁) (ih₂ _ _ h₂)
    | _ =>
      intro Γ τ ht
      exact Stlc.substitution_preserves_typing _ _ _ _ _ _ ht hv
  · induction t generalizing Γ τ with
    | app t₁ t₂ ih₁ ih₂ =>
      cases ht with | app _ _ _ _ _ h₁ h₂ =>
      exact .app _ _ _ _ _ (ih₁ _ _ h₁) (ih₂ _ _ h₂)
    | _ => exact Stlc.substitution_preserves_typing _ _ _ _ _ _ ht hv

/-!
### 증명을 뒤로 미루기

증명을 구성할 때 목표를 잠시 증명 없이 인정해 두면 매우 유용하다. `admits h : P`는 증명 없이 가정 `h : P`를
문맥에 추가한다. 어떤 사실을 먼저 활용하고 증명은 나중으로 미룰 수 있다. Lean은 빈틈이 남아 있음을 경고로 알려
준다.
-/

/-- warning: declaration uses `sorry` -/
#guard_msgs in
example : True := by
  admits h : ∀ n m : Nat, (0 + n) * m = n * m
  trivial

theorem SkipExample.demo_admits : True := by
  have h : ∀ n m : Nat, (0 + n) * m = n * m := mult_0_plus  -- 완성한 증명
  trivial

/-!
다시 쓰기에 이용할 등식도 같은 방법으로 미룰 수 있다. 증명이 들어갈 자리에 `by sorry`를 적는다. 여기서도 등식은
일반적인 명제여도 된다.
-/

/-- warning: declaration uses `sorry` -/
#guard_msgs in
example (n m : Nat) : (n + 0) * m = n * m := by
  dup 2
  · rw [show n + 0 = n from by sorry]
  · rw [show ∀ a : Nat, a + 0 = a from by sorry]

/-!
증명의 나머지가 통하면 돌아와서 빈자리를 채운다.
-/

theorem mult_plus_0 (n m : Nat) : (n + 0) * m = n * m := by
  rw [show ∀ a : Nat, a + 0 = a from Nat.add_zero]

/-!
### 귀납 증명을 두 단계로 쓰기

더 대담한 편법은 현재 목표 자체를 가정 `IH`로 인정하는 것이다. 그러면 귀납 가정을 더 작은 인자에만 적용해야 한다는
조건을 잠시 잊고 귀납 증명의 구조부터 세울 수 있다. 증명은 두 단계로 진행한다. 먼저 핵심 논거가 통하는지
확인하고, 그다음 귀납 가정을 쓰는 부분을 바르게 고친다. 물론 `exact IH h k`라고 쓰면 목표가 바로 닫히지만, 귀납
가정이 필요한 곳에서만 `IH`를 쓰는 것이 핵심이다.
-/

/-- warning: declaration uses `sorry` -/
#guard_msgs in
example {c : Com} {s t u : State} (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := by
  admits IH : ∀ {c : Com} {s t u : State}, Com.EvalR c s t → Com.EvalR c s u → t = u
  cases h with
  | seq h₁ h₂ =>
    cases k with | seq k₁ k₂ =>
    cases IH h₁ k₁
    exact IH h₂ k₂
  | _ => sorry  -- 나머지 경우도 비슷하다

/-!
Lean에서는 두 번째 단계를 시스템에 맡길 수 있을 때가 많다. 정리는 자기 자신을 호출해도 되며 이는 편법이 아니다.
증명을 다 쓰고 나면 Lean이 모든 재귀 호출의 인자가 더 작은지 검사한다. 같은 `h`와 `k`로 자신을 호출해 목표 전체를
해결하려 하면 Lean은 "fail to show termination"이라는 메시지와 함께 정리를 거부한다. 여기서는 유도 `h`의 일부인
`h₁`, `h₂`, `h'`에 재귀 호출을 한다. Lean이 이를 알아볼 수 있도록 `match`로 `h`와 `k`를 분석한다.
-/

theorem SkipExample.ceval_deterministic {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := by
  match h, k with
  | .skip, .skip => rfl
  | .asgn ha, .asgn ha' => rw [← ha, ← ha']
  | .seq h₁ h₂, .seq k₁ k₂ =>
    cases SkipExample.ceval_deterministic h₁ k₁
    exact SkipExample.ceval_deterministic h₂ k₂
  | .ifTrue _ h', .ifTrue _ k' => exact SkipExample.ceval_deterministic h' k'
  | .ifFalse _ h', .ifFalse _ k' => exact SkipExample.ceval_deterministic h' k'
  | .whileFalse _, .whileFalse _ => rfl
  | .whileTrue _ h₁ h₂, .whileTrue _ k₁ k₂ =>
    cases SkipExample.ceval_deterministic h₁ k₁
    exact SkipExample.ceval_deterministic h₂ k₂
  | .ifTrue hb _, .ifFalse hb' _ | .ifFalse hb _, .ifTrue hb' _
  | .whileTrue hb _ _, .whileFalse hb' | .whileFalse hb, .whileTrue hb' _ _ =>
    rw [hb] at hb'
    contradiction

/-!
### `sort_hyps` 전술

`sort_hyps`는 변수를 위쪽에, 가정을 아래쪽에 모아 문맥을 읽기 좋게 정리한다. 아래의 순차 실행 경우에서 변수 `u`와
`s''`은 귀납법의 가정들보다 늦게 들어왔다. `sort_hyps`를 실행하면 다른 상태들 옆으로 모인다.
-/

/--
trace: case seq.seq
c : Com
s✝ t✝ : State
c₁ c₂ : Com
s s' t u s'' : State
h₁ : c₁.EvalR s s'
h₂ : c₂.EvalR s' t
ih₁ : ∀ {u : State}, c₁.EvalR s u → s' = u
ih₂ : ∀ {u : State}, c₂.EvalR s' u → t = u
k₁ : c₁.EvalR s s''
k₂ : c₂.EvalR s'' u
⊢ t = u
-/
#guard_msgs in
theorem SortExamples.ceval_deterministic {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := by
  induction h generalizing u with
  | @seq c₁ c₂ s s' t h₁ h₂ ih₁ ih₂ =>
    cases k with | @seq _ _ _ s'' _ k₁ k₂ =>
    sort_hyps
    trace_state
    cases ih₁ k₁
    exact ih₂ k₂
  | _ => cases k <;> grind

/-!
## 보조정리의 인자를 구체화하는 심화 전술

마지막 절에서는 보조정리의 인자 일부만 주고 나머지는 열어 둔 채 구체화하는 방법을 알아본다. 값을 주지 않은 변수는
메타변수가 되고, 증명을 주지 않은 사실은 목표가 된다. 밑줄을 몇 개 적어야 하는지 세느라 시간을 쓰지 않는 것이
목적이다.

논리곱과 존재 명제는 패턴 `⟨σ, binding, subtype⟩`으로 한 번에 분해한다. 이는 중첩 패턴
`⟨σ, ⟨binding, subtype⟩⟩`의 약자다.

### `have`와 `obtain`으로 구체화하기

`Sub` 장의 보조정리 `typing_inversion_var`를 사용하려 한다고 하자(증명은 그 장의 연습문제다). 문맥 `Γ`에서 변수
`x`의 타입이 `τ`이면, `Γ`는 `x`에 `τ`의 하위 타입인 어떤 타입 `σ`를 부여한다.
-/

#check @StlcSub.typing_inversion_var
-- ==> @StlcSub.typing_inversion_var : ∀ {Γ : StlcSub.Context} {x : String} {τ : StlcSub.Ty},
--       <{ Γ ⊢ ~(StlcSub.Tm.var x) ⦂ τ }> → ∃ σ, Γ[x] = some σ ∧ StlcSub.Subtype σ τ

/-!
먼저 변수 `x`의 타입 유도인 가정 `h`가 있다고 하자. 이 보조정리에서 `Γ`, `x`, `τ`는 암묵적 인자이므로 `h`만 주면
된다. Lean은 `h`의 타입에서 세 값을 읽어 낸다. 결과에 이름을 붙인 뒤 분해해도 되고 한 번에 해도 된다.
-/

theorem ExamplesLets.demo_lets_1 (Γ : StlcSub.Context) (x : String) (τ : StlcSub.Ty)
    (h : StlcSub.HasType Γ (.var x) τ) : True := by
  dup 2
  · -- 단계별로 실행
    have k := StlcSub.typing_inversion_var h
    obtain ⟨σ, binding, subtype⟩ := k
    trivial
  · -- 한 번에 실행
    obtain ⟨σ, binding, subtype⟩ := StlcSub.typing_inversion_var h
    trivial

/-!
이제 `Γ`, `x`, `τ`의 값을 알고 있고, 타입 유도는 목표로 남겨 둔 채 `σ`를 얻고 싶다고 하자. 목표로 만들 인자 자리에
`?_`를 쓴다. 기호 `@`를 붙이면 암묵적 인자가 명시적 인자로 바뀌므로 순서대로 줄 수 있다. 여기서는 `have`를 쓰고
결과는 나중에 분해한다. `obtain`은 `?_`를 목표로 만들지 않고 오류를 내기 때문이다.
-/

example (Γ : StlcSub.Context) (x : String) (τ : StlcSub.Ty)
    (h : StlcSub.HasType Γ (.var x) τ) : ∃ σ, StlcSub.Subtype σ τ := by
  have k := @StlcSub.typing_inversion_var Γ x τ ?_
  · obtain ⟨σ, binding, subtype⟩ := k
    exact ⟨σ, subtype⟩
  · -- 목표는 타입 유도다.
    exact h

/-!
마지막 인자를 아예 생략하면 결과는 아직 결론이 아니라 타입 유도를 기다리는 함의다.
-/

theorem ExamplesLets.demo_lets_2 (Γ : StlcSub.Context) (x : String) (τ : StlcSub.Ty) : True := by
  have inversion := @StlcSub.typing_inversion_var Γ x τ
  -- inversion : HasType Γ (.var x) τ → ∃ σ, ...
  trivial

/-!
대개 알맞은 문맥 `Γ`와 타입 `τ`는 하나씩뿐이므로 직접 줄 필요가 없다. 인자는 `(x := x)`처럼 이름으로 줄 수도 있고,
다른 자리를 `_`로 적을 수도 있다. `Γ`와 `τ`에 대해서는 보조정리를 일반적인 상태로 두고 싶다면 `fun`으로 추상화한다.
-/

example (Γ : StlcSub.Context) (x : String) (τ : StlcSub.Ty)
    (h : StlcSub.HasType Γ (.var x) τ) : ∃ σ, StlcSub.Subtype σ τ := by
  dup 2
  · obtain ⟨σ, _, subtype⟩ := StlcSub.typing_inversion_var (x := x) h
    exact ⟨σ, subtype⟩
  · obtain ⟨σ, _, subtype⟩ := @StlcSub.typing_inversion_var _ x _ h
    exact ⟨σ, subtype⟩

theorem ExamplesLets.demo_lets_3 (x : String) : True := by
  have inversion := fun (Γ : StlcSub.Context) (τ : StlcSub.Ty) => @StlcSub.typing_inversion_var Γ x τ
  trivial

/-!
한 걸음 더 나아가 인자를 하나도 주지 않을 수도 있다. 이때는 두 가지 방법이 있다. `@`를 붙인 `have k := @lemma`는
보조정리를 일반적인 형태 그대로 문맥에 추가한다.
-/

theorem ExamplesLets.demo_lets_4 : True := by have inversion := @StlcSub.typing_inversion_var; trivial

/-!
`@`가 없으면 Lean은 암묵적 인자의 값을 찾으려 하는데, 여기에는 그 값을 정해 줄 단서가 없다.
-/

theorem ExamplesLets.demo_lets_5 : True := by
  fail_if_success have h := StlcSub.typing_inversion_var
  have h := @StlcSub.typing_inversion_var
  trivial

/-!
다른 하나는 아래에서 설명할 `forwards`다. 이 전술은 빠진 인자를 메타변수로 바꾼다.

같은 타입의 인자가 여러 개일 때도 자리를 정확히 지정해야 한다. 다음 예제의 가정은 타입이 모두 `Nat`인 두 변수 `n`과
`m`에 대해 전칭 양화되어 있다. 수를 하나만 주면 `n`의 값이 된다. `n`은 정하지 않고 `m`만 `3`으로 구체화하려면 인자의
이름을 적거나 `n`에 대해 추상화한다.
-/

theorem ExamplesLets.demo_lets_underscore (h : ∀ n m : Nat, n ≤ m → n < m + 1) : True := by
  have firstFixed : ∀ m : Nat, 3 ≤ m → 3 < m + 1 := h 3
  have secondFixed : ∀ n : Nat, n ≤ 3 → n < 3 + 1 := fun n => h n 3
  have byName : ∀ n : Nat, n ≤ 3 → n < 3 + 1 := h (m := 3)
  have both : 2 < 3 + 1 := h _ 3 (by decide : 2 ≤ 3)  -- `_`의 값은 마지막 인수에서 알아낸다
  trivial

/-!
### `forwards`, `apply`, `specialize`

이런 종류의 특정한 일을 하는 전술이 세 가지 더 있다.

  - `forwards h : e`는 `e`에 아직 빠져 있는 인자를 모두 구체화한다. 변수는 메타변수가 되고 전제는 목표가 되어 원래
    목표 뒤에 놓인다.
  - `apply`와 `refine`은 일부만 구체화한 보조정리를 목표에 바로 적용한다.
  - `specialize h a b`는 가정을 그 자리에서 구체화한다. 이전의 `h`는 `h a b`로 바뀐다.
-/

example (Γ : StlcSub.Context) (x : String) (τ : StlcSub.Ty)
    (h : StlcSub.HasType Γ (.var x) τ) : ∃ σ, StlcSub.Subtype σ τ := by
  forwards k : @StlcSub.typing_inversion_var Γ x τ
  · obtain ⟨σ, binding, subtype⟩ := k
    exact ⟨σ, subtype⟩
  · exact h

/-!
다음 예제에서는 `have`로 가정에서 목표 쪽으로 나아가고, `apply`로 목표에서 거꾸로 거슬러 간다.
-/

example (P Q R : Nat → Prop) (pq : ∀ n, P n → Q n) (qr : ∀ n, Q n → R n)
    (hp : P 3) : R 3 := by
  have hq := pq 3 hp
  apply qr 3
  exact hq

example (P : Nat → Prop) (h : ∀ n, P n) : P 3 := by
  specialize h 3
  exact h

/-!
다음 장 `UseAuto`에서는 자동화가 이런 구체화를 찾아내게 한다.

## 요약

이 장에서는 증명 스크립트를 짧게 만들고 변경에도 잘 견디게 하는 전술들을 살펴보았다.

  - `introv`와 `cases ... with`는 이름 붙이기와 역전을 개선한다.
  - `nomatch`, `contradiction`, `tryfalse`는 모순이 있는 목표를 없애는 데 유용하다.
  - `unfolds`는 머리 정의를 펼친다.
  - `revert`와 `generalizing`은 귀납 증명의 목표를 준비하는 데 유용하다.
  - `splits`와 `branch`는 여러 항을 묶은 논리식을 다룬다.
  - `rw [show ... from ...]`, `replaces`, `congr`은 등식 추론에 쓰인다.
  - `have`, `obtain`, `forwards`, `specialize`, `apply`에 `_`, `?_`, 이름 있는 인자를 함께 쓰면 보조정리의 인자를
    편리하게 구체화할 수 있다.
  - `applys_eq`는 보조정리를 적용하기 전에 일일이 식을 다시 쓰는 일을 줄인다.
  - `admits`, `sorry`, 재귀 호출을 사용하면 어떤 목표를 먼저 해결할지 선택할 수 있다.

원래 라이브러리에 관심이 있다면 <https://www.chargueraud.org/softs/tlc/>에서 최신 버전을 받을 수 있다.
-/

end PLF.UseTactics
