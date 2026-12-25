import Lean
import Std

namespace PLF.LibTactics

universe u

/-!
# LibTactics: 자주 쓰는 전술과 직접 만드는 방법

이 장은 Arthur Charguéraud가 다른 증명 보조기를 위해 만들고 관리해 온 범용 전술 모음 _LibTactics_를
바탕으로 한다. 이 라이브러리는 기본 전술의 기능을 넓혀서 증명 스크립트를 더 짧게 쓰고, 정의나 명제가
바뀌어도 스크립트가 덜 깨지게 하려고 만들었다.

원저자는 기본 전술이 발전해 언젠가 이 라이브러리가 필요 없어지기를 바랐다. Lean에서는 그 바람이 상당
부분 이루어져, 전술 대부분에 대응하는 기능이 이미 있다. 그래서 이 장에서는 라이브러리를 그대로 옮기지
않는다. 전술을 용도별로 묶어 무엇에 쓰는지 설명하고 같은 일을 Lean에서 해 본다. 내장 전술이 있으면 그것을
쓰고, 없으면 대개 몇 줄 안 되는 전술을 직접 만든다. 그러면서 전술을 작성하는 방법도 익힌다.

이 파일을 처음부터 끝까지 읽을 필요는 없다. 다음 장인 `ch20_UseTactics`에서는 가장 유용한 기법을 이 권의
다른 장에서 가져온 예제로 더 쉽게 소개한다.

주요 주제는 다음과 같다.

  - 가정을 도입하거나 역전할 때 필요한 가정에만 이름 붙이기
  - 내부에서는 이항 명제가 중첩되어 있더라도 여러 항의 논리곱, 논리합, 존재 명제를 한 단계로 다루기
  - 전술이 만든 모든 하위 목표에서 자동화 실행하기
  - 변수나 가정, 또는 둘을 섞어 보조정리를 구체화하는 전방 추론
  - 결론과 목표가 몇몇 등식을 거쳐야 일치하는 보조정리 적용하기
  - 생성된 등식으로 곧바로 치환하는 역전
  - 중간 사실을 세우고, 가정을 지우거나 이름과 순서를 바꾸기

원저자는 `forward` 전술의 아이디어를 준 Xavier Leroy와 `rapply`의 구현 기법을 알려 준 Georges
Gonthier에게 감사를 전한다.
-/

/-!
## Lean에서 전술 작성하기

### 매크로

전술을 정의하는 가장 간단한 방법은 매크로다. 매크로는 이미 있는 전술로 전개되는 새 문법이다. `scoped`를
붙이면 현재 이름공간 안에서, 그리고 이 파일을 불러온 뒤 `open PLF.LibTactics`를 선언한 파일에서 문법을 쓸
수 있다. `local`을 쓰면 문법의 효력은 이를 둘러싼 섹션이나 파일이 끝날 때 사라진다.

다음은 인스턴스 합성으로 목표를 증명하는 전술이다. 라이브러리의 `solve_typeclass`에 해당한다.
-/

scoped macro "solve_typeclass" : tactic => `(tactic| exact inferInstance)

example [Inhabited α] : Inhabited (Option α × α) := by solve_typeclass

/-!
Lean에는 같은 일을 하는 `infer_instance`가 내장되어 있다. 인스턴스 합성은 전술에서만 쓸 수 있는 기능이
아니어서, 항이 올 자리라면 어디든 `inferInstance`를 쓸 수 있다.

매크로는 위생적이다. 매크로가 내부에서 가정 `h`를 도입하더라도 사용자가 쓴 `h`와 섞이지 않으므로, 겹치지
않는 이름을 직접 지어낼 필요가 없다. 다음 매크로로 확인해 보자. 매크로가 도입한 가정은 이후에 이름으로
가리킬 수 없고, 사용자의 `h`는 여전히 원래 가정을 뜻한다.
-/

section
local macro "add_trivial_fact" : tactic => `(tactic| have h : True := trivial)

example {P : Prop} (h : P) : P := by
  add_trivial_fact
  exact h
end

/-!
### 아무것도 하지 않는 전술

전술을 조합하다 보면 목표를 그대로 둔 채 성공하는 전술이 필요하다. 예를 들어 기본 분기에 이런 전술을 쓴다.
Lean에서는 `skip`이 그 역할을 한다. 원래 라이브러리의 `skip`은 목표의 증명을 건너뛰는 전혀 다른 전술이며
이 장의 끝에서 다룬다.
-/

example (p : Prop) (hp : p) : p := by
  skip
  exact hp

/-!
### 엘라보레이터

매크로는 문법만 재배열한다. 무언가를 계산하거나 목표를 들여다봐야 하는 전술은 `elab`으로 작성한다. 본체는
`TacticM` 모나드에서 실행되는 평범한 Lean 프로그램이며 목표 목록을 읽고 바꿀 수 있다. 필요한 이름은 `Lean`,
`Lean.Elab`, `Lean.Elab.Tactic`에 있으므로 섹션 안에서 이 이름공간들을 연다.

첫 예는 현재 목표의 사본을 `n`개 만드는 `dup n`이다. 같은 목표를 증명하는 여러 방법을 나란히 보여 줄 때
편리하다. `P`의 증명 둘에서 `P`를 얻는 보조정리를 바탕으로 한다. 인자의 구문 범주는 `num`이고 `getNat`이
이를 자연수로 바꾼다.
-/

theorem dup_lemma {P : Prop} (h : P) (_ : P) : P := h

section
open Lean Elab Tactic

scoped elab "dup" count:num : tactic => do
  for _ in [1:count.getNat] do
    evalTactic (← `(tactic| apply PLF.LibTactics.dup_lemma))
end

example {P : Prop} (hp : P) : P := by
  dup 3
  · exact hp
  · assumption
  · solve_by_elim

/-!
엘라보레이터는 정보를 출력할 수도 있다. `check_term e`는 증명 도중에 항 `e`와 그 타입을 출력하며, 그 지점의
가정도 사용할 수 있다. 가정이 보이는 것은 `withMainContext` 덕분이다. `#guard_msgs` 명령은 출력이 적어 둔
메시지와 같은지 검사한다.
-/

section
open Lean Elab Tactic

scoped elab "check_term" t:term : tactic => withMainContext do
  let value ← elabTerm t none
  let ty ← Meta.inferType value
  logInfo m!"{value} : {ty}"
end

/-- info: f n : Bool -/
#guard_msgs in
example (f : Nat → Bool) (n : Nat) : f n = f n := by
  check_term (f n)
  rfl

/-!
### 메타변수

증명을 만드는 동안 아직 정해지지 않은 부분은 메타변수로 나타낸다. 추이성 보조정리를 적용한 뒤 보이는
`?b`가 그런 예다. 전술에서 메타변수가 남지 않았는지 확인해야 할 때가 있다. `check_noevar_goal`은 목표에
메타변수가 남아 있으면 실패한다. 이미 값이 정해진 메타변수는 먼저 그 값으로 바꾸어야 하며 이 일을
`instantiateMVars`가 한다.
-/

section
open Lean Elab Tactic

scoped elab "check_noevar_goal" : tactic => do
  let target ← instantiateMVars (← getMainTarget)
  if target.hasExprMVar then
    throwError "목표에 아직 값이 정해지지 않은 메타변수가 있습니다."
end

example : ∃ n : Nat, n = 3 := by
  refine ⟨3, ?_⟩
  check_noevar_goal
  rfl

example : ∃ n : Nat, n = 3 := by
  apply Exists.intro
  fail_if_success check_noevar_goal
  rfl

/-!
### 항 분해하기

엘라보레이터 안에서 항은 `Lean.Expr` 타입의 값이다. 여기서 함수 적용은 언제나 이항 노드이므로 `f a b`는
`(f a) b`로 표현된다. `get_head`는 중첩된 적용의 맨 앞에 있는 함수를 반환한다. `get_fun_arg`는 마지막 인자를
떼어 내며, 남은 식에는 앞선 인자들이 그대로 붙어 있다.
-/

def get_head (e : Lean.Expr) : Lean.Expr := e.getAppFn

def get_fun_arg : Lean.Expr → Option (Lean.Expr × Lean.Expr)
  | .app fn arg => some (fn, arg)
  | _ => none

/-!
이런 함수에는 인자 개수가 중요하지 않으므로 정의 하나로 모든 경우를 처리한다. 뒤에서 `get_head`를 이용해
목표의 머리 상수를 펼치는 전술을 만든다.

### 전술의 인자

원래 라이브러리는 전술에 인자를 넘기는 방법에 많은 공을 들인다. 타입이 서로 다른 값의 목록, 생략할 수 있는
인자, 와일드카드, 정수로 들어올 수도 있는 수를 모두 처리해야 하기 때문이다. Lean의 `syntax` 언어에는 이런
기능이 갖추어져 있다. `term,*`는 쉼표로 구분한 목록, `(...)?`는 생략할 수 있는 부분, `num`은 숫자이며 항
안의 `_`와 `?_`가 곧 와일드카드다. 아래의 `renames`는 이름 쌍을 몇 개든 받는다. `&`를 붙이면 `to`가 예약어가
되지 않는다.
-/

section
open Lean Elab Tactic

syntax renamePair := ident &" to " ident

scoped elab "renames " ps:renamePair,+ : tactic => do
  for p in ps.getElems do
    match p with
    | `(renamePair| $x:ident to $y:ident) => withMainContext do
      replaceMainGoal [← (← getMainGoal).rename (← getFVarId x) y.getId]
    | _ => throwUnsupportedSyntax
end

example {P Q : Prop} (h1 : P) (h2 : Q) : Q ∧ P := by
  renames h1 to hp, h2 to hq
  exact ⟨hq, hp⟩

/-!
내장 기능으로 이름을 붙일 때는 `rename_i`와 `rename P => h`를 쓴다. `rename_i`는 이름으로 가리킬 수 없는
가정에 이름을 붙이고, `rename P => h`는 타입으로 가정을 찾아 이름을 바꾼다. 이름은 증명하는 명제에 영향을
주지 않는다.
-/

example (p : Prop) : p → p := by
  intro
  rename_i hp
  exact hp

example (p q : Prop) (h1 : p) (_h2 : q) : p := by
  rename p => hp
  exact hp

/-!
비교를 위해 인자를 문법이 아닌 데이터로 넘기는 방식도 살펴보자. `Boxer`는 값과 그 타입을 함께 담으므로
타입이 다른 값들을 한 목록에 넣을 수 있다. `NoArg`는 생략한 인자, `Wild`는 와일드카드 하나, `Wilds`는 필요한
만큼의 와일드카드를 나타낸다. `intToNat`은 정수를 자연수로 바꾸며 음수는 `0`으로 보낸다. 이 장의 전술에는
이 정의들이 필요하지 않다.
-/

structure Boxer where
  Carrier : Type u
  value : Carrier

inductive NoArg where | noArg

inductive Wild where | wild

inductive Wilds where | wilds

def intToNat (x : Int) : Nat := x.toNat

example : List Boxer := [⟨Nat, 3⟩, ⟨String, "abc"⟩, ⟨Bool, true⟩]

example : intToNat 3 = 3 ∧ intToNat (-3) = 0 := by decide

/-!
### 가정에 표지 달기

어느 시스템에서나 통하는 또 다른 기법은 문맥에 표지를 남기는 것이다. `Mark`나 `GoalToDiscard` 같은 형식적인
타입의 가정을 두면 전술이 멈출 자리를 알 수 있다. 타입을 항등함수(`ltac_tag_subst`, `ltac_to_generalize`)로
감싸면 내용은 바꾸지 않고 나중에 처리할 가정에 이름표를 붙일 수 있다. ‘사용한 뒤 이 가정을 지우라’는 뜻의
`rm`도 이런 표지다. Lean의 엘라보레이터는 가정 식별자의 목록을 변수에 담아 둘 수 있어 표지가 필요한 일이
드물다.
-/

inductive Mark where | mark

inductive GoalToDiscard where
  | mark

def ltac_tag_subst {α : Sort u} (x : α) := x

def ltac_to_generalize {α : Sort u} (x : α) := x

def rm {α : Sort u} (x : α) := x

/-!
표지는 정의를 펼치면 사라지므로 표지가 붙은 가정도 그대로 쓸 수 있다.
-/

example {P : Prop} (h : ltac_to_generalize P) : P := h

/-!
### 보조정리 표

라이브러리는 키에 보조정리를 대응시키는 표를 두고, 전술이 어떤 보조정리를 쓸지 표에서 찾게 한다. 다음 명제는
표의 항목 하나를 모형으로 나타낸다. `Database database tag entry`는 언제나 증명할 수 있으며 대응 관계를
기록하는 역할만 한다.
-/

inductive DatabaseToken : Prop where
  | token

def Database (_ _ _ : Boxer) : Prop := DatabaseToken

theorem database_provide (database tag entry : Boxer) :
    Database database tag entry := DatabaseToken.token

/-!
Lean에서는 속성이 이런 표의 역할을 한다. 정리에 `@[simp]`, `@[ext]`, `@[grind]`를 붙이면 같은 이름의 전술이
참조하는 표에 등록된다. 속성을 지역적으로만 등록해 다른 파일에 영향을 주지 않게 할 수도 있다.
-/

section
attribute [local simp] rm

example {α : Type} (x : α) : rm (rm x) = x := by simp
end

/-!
### 확장할 수 있는 전술

나중에 정의를 바꿀 수 있어야 하는 전술도 있다. 예를 들어 자동화를 더 강하게 만들고 싶을 수 있다. Lean에서는
문법을 한 번 선언하고 의미는 `macro_rules`로 정한다. 같은 문법에 `macro_rules`를 여러 개 둘 수 있으며, Lean은
가장 최근 규칙부터 시도하고 실패하면 이전 규칙으로 넘어간다. 자동화를 다루는 절의 `autos`에서 이 기능을 쓴다.
-/

/-!
## 역방향 추론과 전방 추론

### 적용

`apply`는 결론에서 거꾸로 나아가고 `have`는 가정에서 앞으로 나아간다. `have`를 쓰면 이미 가진 사실에
보조정리를 적용하고 그 결과에 이름을 붙인다.
-/

example {P Q R : Prop} (hp : P) (pq : P → Q) (qr : Q → R) : R := by
  have hq : Q := pq hp
  apply qr
  exact hq

/-!
라이브러리의 `rapply`는 `refine`을 토대로 만든 적용 전술이다. Lean에서는 `refine`을 바로 쓴다. 인자 안의
`_`는 Lean이 추론해야 할 부분이고 `?_`는 새 목표가 될 부분이다. `_`를 추론하지 못하면 `refine`은 문제를
조용히 미루지 않고 실패한다.
-/

example {α : Type} (P Q : α → Prop) (f : ∀ x, P x → Q x) (a : α) (ha : P a) :
    ∃ x, Q x := by
  refine ⟨_, f a ?_⟩
  exact ha

/-!
`apply`는 더 너그럽다. 필요한 만큼 인자를 채우고 추론하지 못한 것은 별도의 목표로 남긴다. 아래에서 중간값
`b`는 목표만 보고 추론할 수 없다. `apply le_tr`은 이를 `?b`로 남기고 첫 `exact`에서 값이 정해진다. 이름을
지정해 값을 직접 줄 수도 있다.
-/

example (le_tr : ∀ a b c : Nat, a ≤ b → b ≤ c → a ≤ c) (h1 : 1 ≤ 2) (h2 : 2 ≤ 3) :
    1 ≤ 3 := by
  dup 2
  · fail_if_success refine le_tr _ _ _ ?_ ?_
    apply le_tr
    · exact h1
    · exact h2
  · apply le_tr (b := 2)
    · exact h1
    · exact h2

/-!
함의를 찾아야 할 때는 항 언어와 `apply` 모두 정의를 펼친다. 다음 예에서 `h`의 타입은 정의된 이름이라 겉으로는
`∀`가 보이지 않는다.
-/

def Included (P Q : Nat → Prop) : Prop := ∀ n, P n → Q n

example (P Q : Nat → Prop) (h : Included P Q) (p : P 1) : Q 1 := by
  dup 2
  · apply h
    exact p
  · exact h _ p

/-!
라이브러리의 `constructors`는 목표인 귀납 타입의 생성자를 골라 적용하고 그 인자들을 목표로 남긴다. Lean의
`constructor`가 이에 해당하며 적용할 수 있는 첫 생성자를 쓴다. 가정 `h`에 함수를 적용해 바꾸는 일
(`applys_to`)은 `replace h := f h`로 한다.

### 중간 명제 세우기

`have h : T := proof`는 중간 사실을 진술하고 증명한다. 증명이 길면 `have h : T := by` 아래에 들여 쓴 블록을
두어 본래 흐름과 구분한다. `have ⟨h1, h2⟩ := ...`처럼 패턴을 쓰면 얻은 사실을 바로 분해한다. 라이브러리의
`asserts`가 하는 일을 모두 이것으로 할 수 있다.

`suffices h : T by ...`는 라이브러리의 `cuts`처럼 두 부분의 순서를 바꾼다. 먼저 `T`이면 충분함을 보이고, `T`의
증명이 남은 목표가 된다.
-/

example {P Q : Prop} (hp : P) (pq : P → Q) : Q ∧ P := by
  suffices hq : Q by
    exact ⟨hq, hp⟩
  exact pq hp

/-!
`suffices`로 항진식을 이용해 목표의 모양을 바꿀 수도 있다. 라이브러리의 `logic` 전술이 하는 일이다. 다음에서는
`A`를 증명한 다음 `A`를 가정하고 `B`를 증명한다.
-/

example {P Q : Prop} (hp : P) (pq : P → Q) : P ∧ Q := by
  suffices split_with : ∀ A B : Prop, A → (A → B) → A ∧ B by
    apply split_with
    · exact hp
    · exact pq
  grind

/-!
### 구체화

`∀ x, P x → ∀ y z, Q x y z → R z` 꼴의 보조정리가 있다고 하자. 전방 추론에 쓰려면 먼저 `x`, 그다음 `P x`의
증명, 그다음 `y`처럼 인자를 순서대로 주어야 한다. 라이브러리의 `lets`에서는 뒤에 오는 인자로 알아낼 수 있는
인자 자리에 와일드카드를 쓴다. Lean에서는 `_`를 넣은 평범한 함수 적용으로 충분하다.
-/

example (P : Nat → Prop) (Q : Nat → Nat → Nat → Prop) (R : Nat → Prop)
    (lem : ∀ x, P x → ∀ y z, Q x y z → R z) (hp : P 1) (hq : Q 1 2 3) : R 3 := by
  have h := lem _ hp _ _ hq
  exact h

/-!
따로 증명할 인자는 `?_`로 쓴다. 새 가정을 사용하는 목표가 먼저 나오고 미뤄 둔 인자가 그 뒤에 온다.
-/

example (P Q : Nat → Prop) (lem : ∀ x, P x → Q x) (hp : P 1) : Q 1 := by
  have h := lem 1 ?_
  · exact h
  · exact hp

/-!
라이브러리의 `forwards`는 한 걸음 더 나아가 남은 인자를 모두 구체화한다. 변수는 메타변수가 되고 전제는 목표가
된다. `have`에 이런 일을 해 주는 내장 전술은 없으므로 직접 만든다. `elabTermWithHoles`는 사용자가 준 항을
엘라보레이션하고 빈자리를 모은다. `forallMetaTelescopeReducing`은 남은 인자마다 메타변수를 만들며 필요하면
정의도 펼친다. 마지막으로 결과를 문맥에 넣고, 아직 증명하지 않은 전제를 목표 목록에 덧붙인다.
-/

section
open Lean Meta Elab Tactic

scoped elab "forwards " h:ident " : " t:term : tactic => withMainContext do
  let (e, holes) ← elabTermWithHoles t none `forwards (allowNaturalHoles := true)
  let (args, _, _) ← forallMetaTelescopeReducing (← inferType e)
  let proof ← instantiateMVars (mkAppN e args)
  let type ← instantiateMVars (← inferType proof)
  let (_, main) ← (← (← getMainGoal).assert h.getId type proof).intro1P
  let mut premises := #[]
  for arg in args do
    let m := arg.mvarId!
    unless ← m.isAssigned do
      if ← isProp (← m.getType) then premises := premises.push m
  replaceMainGoal (main :: holes ++ premises.toList)
end

example (P Q : Nat → Prop) (lem : ∀ x y, P x → Q y → Q (x + y)) (hp : P 1) (hq : Q 2) :
    Q 3 := by
  forwards h : lem 1 2
  · exact h
  · exact hp
  · exact hq

/-!
`specialize h a b`는 라이브러리의 `specializes`처럼 가정을 구체화해 그 결과로 바꾼다. 여기에도 `_`를 쓸 수
있다.
-/

example (P Q : Nat → Prop) (h : ∀ x, P x → Q x) (hp : P 1) : Q 1 := by
  specialize h _ hp
  exact h

/-!
가정을 사용하는 동시에 없애려면 `replace`를 쓴다. 같은 이름의 이전 가정이 사라진다. 다른 가정을 지우려면 이어서
`clear`를 쓴다.
-/

example (P Q : Nat → Prop) (lem : ∀ x, P x → Q x) (h : P 1) : Q 1 := by
  replace h := lem _ h
  exact h

/-!
`lets`의 두 변형은 새 가정을 단순화하는 일까지 한다. Lean에서는 `have h := ...` 다음에 `simp at h`나
`dsimp only at h`를 이어 쓴다.

어떤 보조정리를 적용해야 할지 기억나지 않으면 `exact?`와 `apply?`로 불러온 라이브러리를 검색한다.
`solve_by_elim [lem]`은 주어진 보조정리와 가정을 반복해서 적용해 본다. 보조정리를 적용하는 방법을 차례로
시도하는 라이브러리의 "super apply"(`sapply`)는 `first | tac1 | tac2`로 표현할 수 있다. 이 조합자는 처음으로
성공하는 갈래를 실행한다.
-/

/-!
### 등식을 고려한 적용

목표가 `P (b + a) c`이고 `P (a + b) c`의 증명이 있다고 하자. `b + a`와 `a + b`는 같지만 정의만으로 같지는
않으므로 `exact`로는 끝나지 않는다. 라이브러리의 `equates`는 목표에서 지정한 인자를 미지수로 바꾸고, 그것이
원래 인자와 같다는 증명을 요구한다. 바탕이 되는 다음 보조정리들은 인자가 하나에서 여섯 개인 술어의 맨 왼쪽
인자를 바꾸고, `equates_0`은 명제 전체를 바꾼다.
-/

theorem equates_0 {P Q : Prop} (p : P) (h : P = Q) : Q := h ▸ p

theorem equates_1 {α : Sort u} {P : α → Prop} {x y : α}
    (py : P y) (h : x = y) : P x := h.symm ▸ py

section
variable {A B : Type} {C : B → Type} {D : (b : B) → C b → Type}
variable {E : (b : B) → (c : C b) → D b c → Type}
variable {F : (b : B) → (c : C b) → (d : D b c) → E b c d → Type}

theorem equates_2 (P : A → B → Prop) {x y : A} (b : B)
    (hy : P y b) (h : x = y) : P x b := h.symm ▸ hy

theorem equates_3 (P : A → (b : B) → C b → Prop) {x y : A} (b : B) (c : C b)
    (hy : P y b c) (h : x = y) : P x b c := h.symm ▸ hy

theorem equates_4 (P : A → (b : B) → (c : C b) → D b c → Prop)
    {x y : A} (b : B) (c : C b) (d : D b c)
    (hy : P y b c d) (h : x = y) : P x b c d := h.symm ▸ hy

theorem equates_5 (P : A → (b : B) → (c : C b) → (d : D b c) → E b c d → Prop)
    {x y : A} (b : B) (c : C b) (d : D b c) (e : E b c d)
    (hy : P y b c d e) (h : x = y) : P x b c d e := h.symm ▸ hy

theorem equates_6
    (P : A → (b : B) → (c : C b) → (d : D b c) → (e : E b c d) → F b c d e → Prop)
    {x y : A} (b : B) (c : C b) (d : D b c) (e : E b c d) (f : F b c d e)
    (hy : P y b c d e f) (h : x = y) : P x b c d e f := h.symm ▸ hy
end

example (P : Nat → Nat → Prop) (a b c : Nat) (h : P (a + b) c) : P (b + a) c := by
  fail_if_success exact h
  apply equates_2 P c h
  omega

/-!
어느 인자가 다른지 말하지 않아도 되면 더 편하다. 두 명제가 같음을 보이면 한쪽에서 다른 쪽으로 옮겨 갈 수 있다.
`f x = g y`는 `f = g`와 `x = y`에서 나오므로 이 단계를 반복하면 인자들의 등식으로 돌아간다.
-/

theorem applys_eq_init {P Q : Prop} (h : P = Q) (q : Q) : P := h.symm ▸ q

theorem applys_eq_step {α β : Sort u} {f g : α → β} {x y : α}
    (hf : f = g) (hx : x = y) : f x = g y := by
  cases hf
  cases hx
  rfl

/-!
인자가 타입이어도 함수 적용의 합동성으로 똑같이 처리한다.
-/

theorem applys_eq_step_dep {B : Type u} {P Q : (A : Type u) → A → B}
    (T : Type u) (h : P = Q) : P T = Q T := congrFun h T

/-!
이 반복은 Lean의 `congr`이 해 주므로 전술은 두 단계짜리 매크로가 된다. `congr 1`은 술어의 인자까지 한 단계만
내려가며, `rfl`이나 가정으로 증명되는 등식은 바로 닫는다.
-/

scoped macro "applys_eq " e:term : tactic =>
  `(tactic| (refine PLF.LibTactics.applys_eq_init ?_ $e; congr 1))

example (P : Nat → Nat → Prop) (a b c d : Nat) (h : P (a + b) (c + d)) :
    P (b + a) (d + c) := by
  applys_eq h
  · omega
  · omega

/-!
등식이 간단하면 이런 과정이 필요 없을 때도 많다. 적용하기 전에 다시 쓰거나, `simpa`로 양쪽을 단순화하거나, 목표
전체를 `grind`에 맡길 수 있다.
-/

example (P : Nat → Nat → Prop) (a b c : Nat) (h : P (a + b) c) : P (b + a) c := by
  dup 3
  · rw [Nat.add_comm]
    exact h
  · simpa [Nat.add_comm] using h
  · grind

/-!
### 모순으로 목표 증명하기

`exfalso`는 어떤 목표든 `False`로 바꾼다. `P`의 증명과 `¬ P`의 증명이 있으면 `False.elim`이나 `absurd`로 무엇이든
증명할 수 있다.
-/

example {P Q : Prop} (hp : P) (hn : ¬ P) : Q := False.elim (hn hp)

example {P Q : Prop} (hp : P) (hn : ¬ P) : Q := absurd hp hn

/-!
`contradiction`은 모순을 스스로 찾으며 목표가 무엇인지는 상관없다. `False`인 가정, `h : P`와 `h' : ¬ P`의 쌍,
`x ≠ x`인 가정, 서로 다른 생성자의 등식, 맞는 생성자가 없는 귀납 타입의 가정 등을 찾아낸다.
-/

example {Q : Prop} (h : False) : Q := by contradiction
example {P Q : Prop} (_hp : P) (_hn : ¬ P) : Q := by contradiction
example {Q : Prop} (n : Nat) (_h : n ≠ n) : Q := by contradiction
example {Q : Prop} (n : Nat) (_h : some n = none) : Q := by contradiction
example {Q : Prop} (n : Nat) (_h : n < 0) : Q := by contradiction

/-!
`contradiction`은 등식을 이어 붙여 추론하지는 않는다. 그런 경우에는 `grind`를 쓰고, 선형 산술의 모순에는 `omega`를
쓴다.
-/

example {Q : Prop} (a b c : Nat) (h1 : a = b) (h2 : b = c) (h3 : a ≠ c) : Q := by
  fail_if_success contradiction
  grind

/-!
어떤 가정이 불가능한지 알고 있다면 `nomatch h`라는 항으로 밝힐 수 있다. `nofun`은 가정이 아직 목표에 있을 때
같은 일을 한다. 라이브러리의 `false_invert`에 해당한다.
-/

example {Q : Prop} (n : Nat) (h : some n = none) : Q := nomatch h

example {Q : Prop} (n : Nat) : some n = none → Q := nofun

/-!
이 부류의 마지막 전술은 가정의 모순을 찾아 보고, 찾지 못하면 목표를 그대로 둔다. 경우 분석 뒤에 `<;> tryfalse`를
붙이면 불가능한 경우만 없애고 나머지는 남긴다.
-/

scoped macro "tryfalse" : tactic =>
  `(tactic| try (exfalso; first | contradiction | omega | grind))

example (n : Nat) (h : 0 < n) : ∃ k, n = k + 1 := by
  cases n <;> tryfalse
  rename_i k
  exact ⟨k, rfl⟩

/-!
## 도입과 일반화

### 도입

`intro x h`는 목표 맨 앞의 변수와 전제를 문맥으로 옮기고 이름을 붙인다. `rintro`는 여기에 패턴을 쓸 수 있다.
`⟨a, b⟩`는 논리곱이나 존재 명제를 분해하고, `(h1 | h2)`는 논리합을 나누며, `rfl`은 등식으로 바로 치환한다.
-/

example {P Q R : Prop} : P ∧ Q → R → Q := by
  rintro ⟨_, hq⟩ _
  exact hq

example : ∀ a b : Nat, a = b → b = a := by
  rintro a _ rfl
  rfl

/-!
정리의 명제에서 변수에는 대개 이미 좋은 이름이 있고 이름이 필요한 것은 가정뿐이다. 그래서 라이브러리의
`introv h1 h2`는 변수를 모두 명제에 쓰인 이름 그대로 도입하고, 우리가 준 이름은 가정에만 붙인다. 이름을 하나도
주지 않으면 맨 앞의 변수들을 도입하고 첫 가정 앞에서 멈춘다.

Lean의 `intros`도 모두 도입하지만 남는 이름은 직접 가리킬 수 없다. 아래 엘라보레이터는 목표를 반복해서 살핀다.
`whnf`는 필요하면 정의를 펼쳐 목표의 맨 앞을 드러낸다. 목표가 `∀`이고 본체에 그 변수가 나오며 변수가 증명이 아니면 `intro1P`가
원래 이름을 보존하면서 도입한다. 그 밖에는 주어진 이름을 차례로 쓴다.
-/

section
open Lean Meta Elab Tactic

scoped elab "introv" hs:(ppSpace colGt ident)* : tactic => do
  let mut names := hs.toList.map (·.getId)
  repeat
    let goal ← getMainGoal
    let target ← goal.withContext do whnf (← goal.getType)
    let .forallE _ type body _ := target | break
    let isVariable ← goal.withContext do return body.hasLooseBVars && !(← isProp type)
    if isVariable then
      replaceMainGoal [(← goal.intro1P).2]
    else
      let name :: rest := names | break
      replaceMainGoal [(← goal.intro name).2]
      names := rest
  unless names.isEmpty do
    throwError "introv: no hypothesis is left for the name {names.head!}"
end

example : ∀ x y : Nat, x = y → ∀ z : Nat, y = z → x = z := by
  introv h1 h2
  exact h1.trans h2

example : ∀ x y : Nat, x = y → y = x := by
  dup 2
  · introv
    exact fun h => h.symm
  · fail_if_success introv h1 h2
    introv h
    exact h.symm

example (P Q : Nat → Prop) (h : ∀ n, P n → Q n) : Included P Q := by
  introv hn
  exact h n hn

/-!
`intros`는 `∀`나 `→`가 더 보이지 않으면 멈춘다. `intro`는 정의를 펼쳐서라도 찾는다. 따라서 `repeat intro`는
라이브러리의 `intros_all`처럼 갈 수 있는 데까지 간다. `¬ Q`는 `Q → False`를 뜻하므로 부정도 목표 `False`로
바뀐다.
-/

example (P Q : Nat → Prop) (h : ∀ x, P x → ¬ Q x) : ∀ x, P x → ¬ Q x := by
  dup 2
  · intros
    show ¬ _
    exact h _ ‹_›
  · repeat intro
    show False
    exact h _ ‹_› ‹_›

/-!
### 일반화

`revert h`는 `intro`의 반대로 가정을 목표로 되돌린다. 그 가정에 의존하는 다른 가정이 있으면 함께 옮기므로
라이브러리의 `gen`이 하는 일도 이것으로 된다.
-/

example {P Q : Prop} (hp : P) (hq : Q) : Q ∧ P := by
  revert hp
  intro p
  exact ⟨hq, p⟩

example (n m : Nat) (h : n = m) : m = n := by
  revert n
  intro n h
  exact h.symm

/-!
`generalize e = x`는 항을 새 변수로 바꾼다. 이때 `x`가 `e`를 나타낸다는 정보는 사라진다. 정보를 남기려면
`generalize h : e = x`로 등식을 요청한다.
-/

example (f : Nat → Nat) (n : Nat) : ∃ m, m = f n := by
  generalize f n = k
  exact ⟨k, rfl⟩

/-!
### 항에 이름 붙이기

라이브러리에는 항에 이름을 붙이는 전술이 여럿 있다. 목표에서만(`set_eq`), 모든 곳에서(`sets_eq`), 등식의 방향을
골라서, 또는 등식을 목표의 전제로 두면서(`gen_eq`) 이름을 붙인다. Lean에서는 모두 `generalize h : e = x` 뒤에
위치를 적어 처리한다. 특정 위치는 `at h1 h2 ⊢`, 모든 곳은 `at *`로 지정한다. 등식은 언제나 `h : e = x` 꼴이므로
반대 방향이 필요하면 `h.symm`을 쓴다.
-/

example (f : Nat → Nat) (n : Nat) (h : f n = 3) : f n + 1 = 4 := by
  dup 2
  · generalize f n = k at h ⊢
    rw [h]
  · generalize hk : f n = k at *
    rw [h]

/-!
목표에 `let`이 있으면 `extract_lets x`로 이를 문맥의 지역 정의로 옮긴다. 이때 본체는 그대로 알려져 있다.
이어서 `clear_value x`를 쓰면 본체를 잊는다.
-/

example (n : Nat) : (let m := n + 1; m * m) = (n + 1) * (n + 1) := by
  extract_lets m
  rfl

/-!
## 등식으로 다시 쓰기

### 등식 이용하기

`rw [h]`는 목표에서 `h`의 좌변을 우변으로 바꾼 다음 `rfl`을 시도한다. `rw [← h]`는 등식을 오른쪽에서 왼쪽으로
쓰고, `at`은 다시 쓸 가정을 지정한다.
-/

example {α : Type} (P : α → Prop) {x y : α} (h : x = y) (hp : P x) : P y := by
  rw [h] at hp
  exact hp

/-!
`rw [h] at *`는 모든 곳에서 다시 쓴다. `h` 자신도 포함되어 쓸모없는 `y = y`가 된다. `h`가 변수에 관한 등식이라면
대개 `subst`가 알맞다.

가능한 만큼 반복하려면 `repeat rw [h]`나 `simp only [h]`를 쓴다. `∀ n, f n = f (n + 1)`처럼 우변을
계속 다시 쓸 수 있으면 둘 다 끝에 이르지 못하고, Lean은 자원 한도에 걸려 오류를 내며 멈춘다.
-/

example (f : Nat → Nat) (h : ∀ n, f (n + 1) = f n) : f 3 = f 0 := by
  dup 2
  · repeat rw [h]
  · simp only [h]

/-!
한 번만 쓸 등식에는 이름을 붙일 필요가 없다. `rw [show e1 = e2 from ?eq]`는 등식으로 바로 다시 쓰고 그 증명을
`eq`라는 이름의 목표로 남긴다. `from` 대신 `by`를 쓰면 그 자리에서 증명한다. 라이브러리의 `asserts_rewrite`와
`cuts_rewrite`가 하는 일이다.
-/

example (P : Nat → Prop) (n m : Nat) (h : P (m + n)) : P (n + 0 + m) := by
  dup 2
  · rw [show n + 0 + m = m + n by omega]
    exact h
  · rw [show n + 0 + m = m + n from ?eq]
    · exact h
    case eq => omega

/-!
이를 매크로로 감싸면 라이브러리의 `replaces`가 된다. 원래 전술은 등식을 먼저 증명하게 하지만 여기서는 본래 목표
다음에 등식이 온다.
-/

scoped macro "replaces " a:term " with " b:term : tactic =>
  `(tactic| rw [show $a = $b from ?_])

example (P : Nat → Prop) (n m : Nat) (h : P (m + n)) : P (n + 0 + m) := by
  replaces n + 0 + m with m + n
  · exact h
  · omega

/-!
### 위치 고르기

`rw`는 찾아낸 패턴이 나오는 곳을 모두 바꾼다. `k`번째만 바꾸려면 `rw (occs := .pos [k])`를 쓴다. `conv`로 원하는
자리까지 찾아가 그곳에서만 다시 쓸 수도 있다.
-/

example (a b : Nat) (h : a = b) : (a + a) * a = (a + b) * a := by
  rw (occs := .pos [2]) [h]

example {α : Type} (x y : α) (h : x = y) : (x, x) = (y, x) := by
  conv =>
    lhs
    arg 1
    rw [h]

/-!
전술이 실행되는 동안 어떤 부분항을 보호하려면(라이브러리의 `protects`) 먼저 그 항을 일반화하거나, `conv`로
나머지 부분만 다룬다.

### 정의적으로 같은 항

`change T`는 목표와 `T`가 정의적으로 같을 때 목표를 `T`로 바꾸고, 같지 않으면 실패한다. 가정에는 `change T at h`를
쓴다. `unfold f`는 `f`의 정의를 펼친다.
-/

example {α : Type} (x : α) : rm (rm x) = x := by
  change rm x = x
  unfold rm
  rfl

/-!
반대로 펼친 식을 정의로 되돌리려면 접힌 형태를 `change`로 적거나, 정의 등식을 오른쪽에서 왼쪽으로 쓰는 `rw`를
사용한다. 지나치게 단순화된 식을 되돌릴 때(`unsimpl`)도 같은 방법을 쓴다.
-/

def double (n : Nat) : Nat := n + n

example (n : Nat) (h : n + n = 4) : double n = 4 := by
  dup 2
  · change double n = 4 at h
    exact h
  · rw [← double] at h
    exact h

/-!
`unfold`에는 정의 이름을 적어야 한다. 라이브러리의 `unfolds`는 이름을 스스로 찾아 목표의 머리 상수를 펼친다.
목표가 등식이면 좌변의 머리를 펼치고, 안 되면 우변의 머리를 펼친다. `get_head`를 쓰면 몇 줄로 만들 수 있다.
펼칠 것이 없으면 오류를 낸다.
-/

section
open Lean Meta Elab Tactic

scoped elab "unfolds" : tactic => withMainContext do
  let target ← instantiateMVars (← getMainTarget)
  let candidates := match target.eq? with
    | some (_, lhs, rhs) => [lhs, rhs]
    | none => [target]
  for e in candidates do
    if let .const name _ := get_head e then
      let saved ← saveState
      try
        evalTactic (← `(tactic| unfold $(mkCIdent name):ident))
        return
      catch _ => saved.restore
  throwError "unfolds: the goal has no head constant to unfold"
end

example (P Q : Nat → Prop) (h : ∀ n, P n → Q n) : Included P Q := by
  unfolds
  exact h

example (n : Nat) : n + n = double n := by
  unfolds
  rfl

example (P : Nat → Prop) (n : Nat) (h : P n) : P n := by
  fail_if_success unfolds
  exact h

/-!
### 단순화

`simp at *`는 목표와 모든 가정을 단순화한다. `dsimp at *`는 정의적 등식만 쓰고, `simp [f, g]`는 `f`와 `g`도
펼친다. 어떤 정의를 펼치지 못하게 하려면 `@[irreducible]`을 붙인다. 그러면 `rfl`도 정의 안을 들여다보지 않지만,
직접 지정한 `unfold`는 여전히 정의를 펼친다.
-/

@[irreducible] def secret (n : Nat) : Nat := n + 1

example : secret 1 = 2 := by
  fail_if_success rfl
  unfold secret
  rfl

/-!
### 치환

변수 `x`에 대해 `h : x = e` 또는 `h : e = x`가 있으면 `subst h`는 모든 곳에서 `x`를 `e`로 바꾸고 `x`와 `h`를
없앤다. 가정 대신 변수의 이름을 적어도 된다.
-/

example {α : Type} (x y : α) (P : α → Prop) (h : y = x) (hy : P y) : P x := by
  subst y
  exact hy

/-!
`subst_vars`는 그런 가정을 모두 사용한다. 라이브러리의 `substs`처럼 `x = x + 1` 같은 순환 등식이 있어도 실패하지
않고 그 등식만 그대로 둔다.
-/

example (P : Nat → Prop) (x y z : Nat) (h1 : x = y) (h2 : y = z) (hx : P x) : P z := by
  subst_vars
  exact hx

example (x : Nat) (h : x = x + 1) : False := by
  fail_if_success subst h
  subst_vars
  omega

/-!
### 증명 무관성

Lean에서 같은 명제의 두 증명은 정의적으로 같다. 라이브러리에서는 공리와 전용 전술(`pi_rewrite`)이 필요하지만
여기서는 `rfl`이면 된다.
-/

example (P : Prop) (p q : P) (f : P → Nat) : f p = f q := rfl

/-!
특히 부분타입의 두 원소는 값만 같으면 같다.
-/

example {α : Type} {P : α → Prop} {x y : Subtype P} (h : x.val = y.val) : x = y :=
  Subtype.ext h

/-!
### 등식 증명하기

`f x1 ... xn = f y1 ... yn`을 증명하려면 인자들의 등식만 증명하면 된다. 다음 보조정리들은 인자가 하나에서 일곱
개인 경우를 진술하며, 라이브러리의 `fequal`이 어떤 형식을 바탕으로 하는지 보여 준다.
-/

theorem args_eq_1 {α β : Type} (f : α → β) {x y : α} (h : x = y) :
    f x = f y := congrArg f h

theorem args_eq_2 {A1 : Type} {A2 : Type} {B : Type}
    (f : A1 → A2 → B)
    {x1 y1 : A1} (h1 : x1 = y1)
    {x2 y2 : A2} (h2 : x2 = y2) :
    f x1 x2 = f y1 y2 := by
  cases h1
  cases h2
  rfl

theorem args_eq_3 {A1 : Type} {A2 : Type} {A3 : Type} {B : Type}
    (f : A1 → A2 → A3 → B)
    {x1 y1 : A1} (h1 : x1 = y1)
    {x2 y2 : A2} (h2 : x2 = y2)
    {x3 y3 : A3} (h3 : x3 = y3) :
    f x1 x2 x3 = f y1 y2 y3 := by
  cases h1
  cases h2
  cases h3
  rfl

theorem args_eq_4 {A1 : Type} {A2 : Type} {A3 : Type} {A4 : Type} {B : Type}
    (f : A1 → A2 → A3 → A4 → B)
    {x1 y1 : A1} (h1 : x1 = y1)
    {x2 y2 : A2} (h2 : x2 = y2)
    {x3 y3 : A3} (h3 : x3 = y3)
    {x4 y4 : A4} (h4 : x4 = y4) :
    f x1 x2 x3 x4 = f y1 y2 y3 y4 := by
  cases h1
  cases h2
  cases h3
  cases h4
  rfl

theorem args_eq_5 {A1 : Type} {A2 : Type} {A3 : Type} {A4 : Type} {A5 : Type} {B : Type}
    (f : A1 → A2 → A3 → A4 → A5 → B)
    {x1 y1 : A1} (h1 : x1 = y1)
    {x2 y2 : A2} (h2 : x2 = y2)
    {x3 y3 : A3} (h3 : x3 = y3)
    {x4 y4 : A4} (h4 : x4 = y4)
    {x5 y5 : A5} (h5 : x5 = y5) :
    f x1 x2 x3 x4 x5 = f y1 y2 y3 y4 y5 := by
  cases h1
  cases h2
  cases h3
  cases h4
  cases h5
  rfl

theorem args_eq_6 {A1 : Type} {A2 : Type} {A3 : Type} {A4 : Type} {A5 : Type} {A6 : Type} {B : Type}
    (f : A1 → A2 → A3 → A4 → A5 → A6 → B)
    {x1 y1 : A1} (h1 : x1 = y1)
    {x2 y2 : A2} (h2 : x2 = y2)
    {x3 y3 : A3} (h3 : x3 = y3)
    {x4 y4 : A4} (h4 : x4 = y4)
    {x5 y5 : A5} (h5 : x5 = y5)
    {x6 y6 : A6} (h6 : x6 = y6) :
    f x1 x2 x3 x4 x5 x6 = f y1 y2 y3 y4 y5 y6 := by
  cases h1
  cases h2
  cases h3
  cases h4
  cases h5
  cases h6
  rfl

theorem args_eq_7 {A1 : Type} {A2 : Type} {A3 : Type} {A4 : Type} {A5 : Type} {A6 : Type} {A7 : Type} {B : Type}
    (f : A1 → A2 → A3 → A4 → A5 → A6 → A7 → B)
    {x1 y1 : A1} (h1 : x1 = y1)
    {x2 y2 : A2} (h2 : x2 = y2)
    {x3 y3 : A3} (h3 : x3 = y3)
    {x4 y4 : A4} (h4 : x4 = y4)
    {x5 y5 : A5} (h5 : x5 = y5)
    {x6 y6 : A6} (h6 : x6 = y6)
    {x7 y7 : A7} (h7 : x7 = y7) :
    f x1 x2 x3 x4 x5 x6 x7 = f y1 y2 y3 y4 y5 y6 y7 := by
  cases h1
  cases h2
  cases h3
  cases h4
  cases h5
  cases h6
  cases h7
  rfl

/-!
`congr`은 인자가 몇 개든 이 원리를 적용하고 튜플 안까지 재귀적으로 들어간다. `rfl`이나 가정으로 증명되는 것은
바로 닫는다. `congr 1`처럼 깊이를 주면 필요 이상으로 분해하지 않는다.
-/

example (a b c d : Nat) (h1 : a = b) (h2 : c = d) : (a, c, 1) = (b, d, 1) := by
  congr

example (f : Nat → Nat → Nat) (a b c d : Nat) (h : c = d) : f (a + b) c = f (b + a) d := by
  congr 1
  omega

/-!
성분이 겉으로 드러나지 않은 쌍, 구조체, 함수의 등식에는 `ext`를 써서 성분별 등식으로 바꾼다.
-/

example (x y : Nat × Nat) (h1 : x.1 = y.1) (h2 : x.2 = y.2) : x = y := by
  ext
  · exact h1
  · exact h2

/-!
### 등식의 별칭

역전한 뒤 등식이 남는 시스템에서는 정의에 직접 쓴 등식을 다르게 표기해 생성된 등식과 구분하면 편하다.
라이브러리는 이를 위해 별칭 `eq'`를 쓴다. `abbrev`이므로 사용할 때 걸림돌이 되지 않는다.
-/

abbrev eq' {α : Sort u} (x y : α) := x = y

example {α : Type} {x y : α} (h : eq' x y) : y = x := h.symm

/-!
## 역전

### 기본 역전

역전은 어떤 가정이 어떻게 증명될 수 있었는지를 묻는다. 어떤 생성자가 맞고 그때의 전제는 무엇인지 살피는 것이다.
다음의 작은 술어를 예로 쓴다.
-/

inductive Even : Nat → Prop where
  | zero : Even 0
  | add_two (n : Nat) (h : Even n) : Even (n + 2)

/-!
Lean에서는 `cases`가 역전을 맡는다. 맞지 않는 생성자를 제외하고, 생성된 등식으로 치환하고, 원래 가정을 없앤다.
라이브러리에서는 더 원시적인 역전 전술을 개선한 `inverts`가 이 일을 한다. 다음 예에는 `add_two`만 남으며 그
전제는 이미 `n`에 관한 것이다.
-/

example (n : Nat) (h : Even (n + 2)) : Even n := by
  cases h with
  | add_two _ h' => exact h'

/-!
필요한 것에만 이름을 붙이는 방법은 여러 가지다. `cases h`만 쓰면 새 가정을 이름으로 가리킬 수 없지만
`assumption`이나 `‹Even n›`으로는 찾을 수 있고, `rename_i h'`로 마지막 가정에 이름을 붙일 수 있다. `rcases`나
`obtain`의 패턴에서는 `_`로 이름 없이 넘어간다.
-/

example (n : Nat) (h : Even (n + 2)) : Even n := by
  dup 3
  · cases h
    assumption
  · cases h
    rename_i h'
    exact h'
  · obtain _ | ⟨_, h'⟩ := h
    exact h'

/-!
원래 가정을 남기려면(`inverts keep`) `cases id h`로 사본을 역전한다. `cases`는 보조정리를 인자에 적용한 식처럼
어떤 항이든 받으므로 라이브러리의 `lets_inverts`가 따로 필요하지 않다.
-/

example (n : Nat) (h : Even (n + 2)) : Even n ∧ Even (n + 2) := by
  cases id h with
  | add_two _ h' => exact ⟨h', h⟩

/-!
맞는 생성자가 없으면 `cases`가 목표를 닫는다. 경우가 하나도 없는 함수 `nofun`으로 나타내도 된다.
-/

example : ¬ Even 1 := by
  dup 2
  · intro h
    cases h
  · nofun

/-!
`cases`는 인덱스 사이의 등식을 풀 수 있어야 한다. 인덱스가 `f n` 같은 함수 적용이면 `f n`이 언제 `0`인지 알 수
없어 의존 제거에 관한 오류를 내며 실패한다. 이때는 등식을 남기면서 인덱스를 먼저 일반화하면 된다.
-/

example (f : Nat → Nat) (n : Nat) (h : Even (f n)) : f n ≠ 1 := by
  fail_if_success cases h
  generalize hk : f n = k at h
  cases h <;> omega

/-!
### 의존 등식

의존 타입에 관한 가정을 역전하면 의존쌍의 등식이 생길 수 있고, 여기서 둘째 성분이 같다는 결론을 얻고 싶다. 원래
환경에서는 공리가 필요하다. Lean에서는 `a = a`의 두 증명이 정의적으로 같으므로 공리 없이 정리로 증명된다.
-/

theorem inj_pair2 {α : Type u} {β : α → Type u} {a : α} {x y : β a}
    (h : Sigma.mk a x = Sigma.mk a y) : x = y := by
  cases h
  rfl

/-- info: 'PLF.LibTactics.inj_pair2' does not depend on any axioms -/
#guard_msgs in
#print axioms inj_pair2

/-!
### 단사성

생성자는 단사다. `injection h with h1 h2`는 `C a1 a2 = C b1 b2`에서 `h1 : a1 = b1`과 `h2 : a2 = b2`를 얻는다.
-/

example {α : Type} {x y : α} (P : α → Prop) (h : some x = some y) (hx : P x) : P y := by
  injection h with he
  exact he ▸ hx

/-!
얻은 등식으로 치환까지 하려면(`injects`) `cases h`를 쓴다. `injections`는 원소가 여럿인 리스트처럼 생성자가 중첩된
경우를 처리하고 등식들을 문맥에 남긴다.
-/

example {α : Type} (P : α → Prop) (x y : α) (h : some x = some y) (hx : P x) : P y := by
  cases h
  exact hx

example (a b c d : Nat) (h : [a, b] = [c, d]) : a = c ∧ b = d := by
  injections
  constructor <;> assumption

/-!
## 경우 분석

`cases`로 자료형의 값을 생성자별로 나눌 수도 있다.
-/

example {α : Type} (xs : List α) : xs.isEmpty = true ∨ ∃ a as', xs = a :: as' := by
  cases xs with
  | nil => exact Or.inl rfl
  | cons a as' => exact Or.inr ⟨a, as', rfl⟩

/-!
나누는 대상이 변수가 아니면 그것이 무엇이었는지 기억해 두어야 할 때가 많다. `cases h : e`는 경우마다
`h : e = ...`라는 등식을 추가한다.
-/

example (f : Nat → Option Nat) (n : Nat) (hf : ∀ k, f n ≠ some k) : f n = none := by
  cases h : f n with
  | none => rfl
  | some k => exact absurd h (hf k)

/-!
### 조건식

`split`은 목표에서 `if`나 `match`를 찾아 갈래마다 목표를 하나씩 만들고 조건을 가정으로 넣는다. 가정에는
`split at h`를 쓴다. `by_cases h : p`는 우리가 직접 적은 조건으로 나눈다. 라이브러리의 `case_if`와 달리 `split`은
목표에 조건식이 없다고 해서 가정을 뒤지지 않으므로 위치를 적어야 한다.
-/

example (n m : Nat) (h : (if n = m then 1 else 2) = 1) : n = m := by
  fail_if_success split
  split at h
  · assumption
  · contradiction

example (n m : Nat) : (if n = m then n else m) = m := by
  by_cases h : n = m
  · simp [h]
  · simp [h]

/-!
라이브러리의 `case_ifs`는 목표의 조건식을 모두 나누고 모순인 갈래를 버린다. `repeat'`는 전술이 만든 모든 목표에
그 전술을 다시 적용한다.
-/

scoped macro "case_ifs" : tactic =>
  `(tactic| ((repeat' split) <;> try contradiction))

example (n m k : Nat) (h : n = m) :
    (if n = m then (if m = k then 1 else 2) else 0) ≠ 0 := by
  case_ifs
  · decide
  · decide

/-!
## 귀납법

### 명제 일반화하기

귀납 가정이 변해야 할 변수의 고정된 값 하나만 다루어 너무 약할 때가 많다. `induction h generalizing x y`를 쓰면
귀납 가정이 모든 `x`와 `y`에 대해 성립한다.

가정에 대한 `induction`에는 요구 조건이 하나 더 있다. 각 인덱스가 변수여야 한다. 그렇지 않으면 정보를 조용히
잃는 대신 오류를 낸다. 해결책은 `cases`에서와 같다. 등식을 남기며 인덱스를 일반화한 다음 귀납한다. 라이브러리의
`inductions`는 이 과정을 한 번에 수행한다.
-/

example (n : Nat) (h : Even (n + n + 1)) : False := by
  fail_if_success induction h
  generalize hm : n + n + 1 = m at h
  induction h generalizing n with
  | zero => omega
  | add_two k _ ih => exact ih (n - 1) (by omega)

/-!
### 정초 귀납법

`induction x using p`는 기본 귀납 원리 대신 `p`를 쓴다. 정초 관계 `r`에 대해서는 `r`의 의미로 `x`보다 작은 모든
것에 귀납 가정이 성립한다. 이 원리는 `WellFounded r`의 증명에서 얻는다.
-/

example {α : Type} (r : α → α → Prop) (wf : WellFounded r) (P : α → Prop)
    (step : ∀ x, (∀ y, r y x → P y) → P x) (x : α) : P x := by
  induction x using wf.induction with
  | _ x ih => exact step x ih

/-!
특히 자주 쓰는 경우가 둘 있다. 하나는 자연수에 대한 강한 귀납법이고, 다른 하나는 측도, 즉 `Nat`으로 가는 함수의
값에 대한 귀납법이다.
-/

example (P : Nat → Prop) (step : ∀ n, (∀ m, m < n → P m) → P n) (n : Nat) : P n := by
  induction n using Nat.strongRecOn with
  | ind n ih => exact step n ih

example {α : Type} (size : α → Nat) (P : α → Prop)
    (step : ∀ x, (∀ y, size y < size x → P y) → P x) (x : α) : P x := by
  induction x using (measure size).wf.induction with
  | _ x ih => exact step x ih

/-!
### 유도의 높이

판단에 유도의 높이를 제한하는 카운터를 추가하고 새 판단이 원래 판단과 동치임을 증명할 때가 있다. 전제가 둘인
규칙에서는 두 높이보다 큰 높이가 필요하다.
-/

theorem induct_height_max2 (n m : Nat) : ∃ k, n < k ∧ m < k := by
  exact ⟨n + m + 1, by omega, by omega⟩

/-!
## 공귀납법

라이브러리는 공귀납 가정에 항등함수 `COIND`로 표지를 단다. 자동화가 이 가정을 너무 일찍 사용하면 증명이 순환하게
되므로 이를 막기 위해서다.
-/

abbrev COIND (p : Prop) := p

/-!
Lean에도 `coinductive` 술어가 있지만 증명이 이런 식으로 자기 자신을 참조하지 않으므로 표지가 필요 없다. 이런
술어에는 `coinduct`라는 정리가 함께 생긴다. 불변식을 하나 고른 다음, 지금 불변식이 성립하고 한 단계를 진행해도
보존됨을 보이면 된다. 예를 들어 어떤 상태에서 한 단계 나아가 다시 발산하는 상태에 이를 수 있으면 그 상태는
발산한다.
-/

coinductive Diverges {α : Type} (step : α → α → Prop) : α → Prop where
  | more (x y : α) (h : step x y) (rest : Diverges step y) : Diverges step x

example (n : Nat) : Diverges (fun x y => y = x + 1) n := by
  apply Diverges.coinduct (pred := fun _ => True)
  · intro x _
    exact ⟨x + 1, rfl, trivial⟩
  · trivial

/-!
## 동등성 판정

새 자료형에 `deriving DecidableEq`를 붙이면 두 값이 같은지 판정하는 함수가 만들어진다. 이 인스턴스는 함수로
쓰거나, `if`의 조건에서 쓰거나, `decide`를 통해 쓸 수 있다.
-/

def decidesEquality {α : Type} [DecidableEq α] (x y : α) : Decidable (x = y) :=
  inferInstance

inductive Light where
  | red | green
  deriving DecidableEq

example : Light.red ≠ Light.green := by decide

/-!
## 동치

`constructor`는 `P ↔ Q`를 두 방향으로 나누며 `P → Q`가 먼저 나온다. 익명 생성자 `⟨f, g⟩`로 둘을 한 번에 줄 수도
있다. 반대 방향부터 증명하려면 다음 보조정리를 적용한다.
-/

theorem iff_intro_swap {P Q : Prop} (backward : Q → P) (forward : P → Q) :
    P ↔ Q := ⟨forward, backward⟩

example {P Q : Prop} (pq : P → Q) (qp : Q → P) : P ↔ Q := by
  apply iff_intro_swap <;> intro h
  · exact qp h
  · exact pq h

/-!
## 여러 항의 논리곱, 논리합, 존재 명제

`P ∧ Q ∧ R`은 실제로는 `P ∧ (Q ∧ R)`이지만 증명할 때마다 중첩을 의식하고 싶지는 않다. 이 절의 전술은 이런 명제를
항이 셋인 명제처럼 다룬다.

### 논리곱 증명하기

`splits`는 명제 `n`개의 논리곱을 목표 `n`개로 나눈다.
-/

scoped macro "splits" : tactic => `(tactic| repeat' apply And.intro)

example {p q r : Prop} (hp : p) (hq : q) (hr : r) : p ∧ q ∧ r := by
  splits <;> assumption

/-!
같은 일을 하는 `and_intros`가 Lean에 내장되어 있다. 둘 다 정의를 펼쳐 보므로, 정의 뒤에 숨은 논리곱인 항도 함께
나뉜다. 이를 원하지 않으면 `refine ⟨?_, ?_, ?_⟩`로 항의 개수를 정확히 지정한다.
-/

def Both (P Q : Prop) : Prop := P ∧ Q

example {P Q R : Prop} (hp : P) (hq : Q) (hr : R) : Both P Q ∧ R := by
  dup 3
  · splits
    · exact hp
    · exact hq
    · exact hr
  · and_intros
    · exact hp
    · exact hq
    · exact hr
  · refine ⟨?_, ?_⟩
    · exact ⟨hp, hq⟩
    · exact hr

/-!
### 논리합 증명하기

`left`와 `right`는 논리합의 한쪽을 고른다. `branch k of n`은 `1`부터 세어 `n`개 중 `k`번째 항을 고른다. 오른쪽으로
`k - 1`번 간 다음 왼쪽을 고르되, `k`가 마지막 항이면 더 나눌 논리합이 없으므로 왼쪽을 고르지 않는다. 범위를 벗어난
번호에는 오류를 낸다.
-/

section
open Lean Elab Tactic

scoped elab "branch" k:num &"of" n:num : tactic => do
  let pos := k.getNat
  let width := n.getNat
  if pos == 0 || pos > width then
    throwError "branch의 위치는 1 이상이고 전체 갈래 수 이하여야 합니다."
  for _ in [1:pos] do
    evalTactic (← `(tactic| apply Or.inr))
  if pos < width then
    evalTactic (← `(tactic| apply Or.inl))
end

example {P Q R : Prop} (hq : Q) : P ∨ Q ∨ R := by
  branch 2 of 3
  exact hq

example {P Q R : Prop} (hr : R) : P ∨ Q ∨ R := by
  fail_if_success branch 4 of 3
  branch 3 of 3
  exact hr

/-!
### 존재 명제 증명하기

`exists a, b`는 증거를 여러 개 한꺼번에 주고 남은 목표를 닫아 본다. 항으로는 `⟨a, b, proof⟩`라고 쓴다. 나머지에서
정해지는 증거는 `_`로 쓴다. `constructor`를 쓰면 증거가 메타변수가 되어 이후 단계에서 채워진다.
-/

example : ∃ x y : Nat, x + y = 3 := by
  exists 1, 2

example : ∃ x y : Nat, x + y = 3 := ⟨1, 2, rfl⟩

example (P : Nat → Prop) (h : P 3) : ∃ x, P x := by
  dup 2
  · exact ⟨_, h⟩
  · constructor
    exact h

/-!
존재 명제가 정의 뒤에 숨어 있을 수도 있다. 위의 방법은 모두 정의를 펼쳐서 찾는다.
-/

def def_with_exists (n : Nat) : Prop := ∃ x : Nat, x = n

example (n : Nat) : def_with_exists n := by
  dup 3
  · exists n
  · exact ⟨n, rfl⟩
  · constructor
    rfl

/-!
### 가정에서 분해하기

`rcases`와 `obtain`은 깊이에 제한이 없는 패턴을 받는다. 존재 명제와 논리곱에는 `⟨x, h1, h2⟩`를, 논리합에는
`h1 | h2 | h3`를 쓴다. 오른쪽으로 중첩된 패턴에는 괄호를 더 쓰지 않아도 된다. 라이브러리의 `destructs`와
`branches`는 정해진 개수의 항에 대해 이 일을 한다.
-/

example {α : Type} {P Q : α → Prop} (h : ∃ x, P x ∧ Q x) : ∃ x, Q x ∧ P x := by
  rcases h with ⟨x, hp, hq⟩
  exact ⟨x, hq, hp⟩

example (n : Nat) (h : n = 1 ∨ n = 2 ∨ n = 3) : n ≤ 3 := by
  rcases h with h | h | h
  · omega
  · omega
  · omega

/-!
분해할 것은 많고 이름 붙일 것은 없을 때 `unpack`은 문맥에 있는 논리곱과 존재 명제를 모두 연다. 그런 꼴의 가정을
찾아 분해하고 처음부터 다시 찾는다. 존재 명제에 묶인 변수는 원래 이름을 유지하고, 얻은 사실은 `assumption`이나
`‹P›`로 사용한다.
-/

section
open Lean Meta Elab Tactic

scoped elab "unpack" : tactic => do
  let step : TacticM Bool := withMainContext do
    for decl in ← getLCtx do
      if decl.isImplementationDetail then continue
      let type ← instantiateMVars decl.type
      unless type.isAppOf ``And || type.isAppOf ``Exists do continue
      let names := match type.getAppArgs with
        | #[_, .lam x _ _ _] => [x]
        | _ => []
      let subgoals ← (← getMainGoal).cases decl.fvarId #[{ varNames := names }]
      replaceMainGoal (subgoals.toList.map (·.mvarId))
      return true
    return false
  while ← step do
    pure ()
end

example (P Q : Nat → Nat → Prop) (h : ∃ x y, P x y ∧ Q x y ∧ x = 1) :
    ∃ y, P 1 y ∧ Q 1 y := by
  unpack
  subst x
  exact ⟨y, ‹_›, ‹_›⟩

/-!
## 자동화

### 모든 하위 목표에서 실행하기

라이브러리에서는 어떤 전술에든 `~`나 `*`를 붙여, 그 전술이 만든 모든 목표에서 가벼운 자동화나 강한 자동화를
실행한다. Lean에서는 조합자 `t1 <;> t2`가 임의의 두 전술에 대해 이 일을 한다. `t1`이 만든 모든 목표에서 `t2`를
실행한다.
-/

example {P Q R : Prop} (p : P) (pq : P → Q) (qr : Q → R) : Q ∧ R := by
  constructor <;> solve_by_elim

/-!
`t2`가 어느 한 목표에서라도 실패하면 전체가 실패한다. 자동화가 풀지 못한 목표를 남겨 두려면 `t1 <;> try t2`로 쓴다.

### 어떤 자동화를 쓸까

라이브러리에서는 자동화의 세기를 세 가지로 구분한다. 가벼운 자동화는 가정과 힌트를 거꾸로 적용한다. `iauto`는
여기에 명제 논리 추론을 결합한다. `jauto`는 먼저 문맥과 목표의 존재 명제와 논리곱을 열고, 논리합은 나누지 않은 채
탐색한다. Lean에서 가장 가까운 도구는 다음과 같다. 서로 다른 절차이므로 풀 수 있는 목표가 정확히 같지는 않다.

  - `solve_by_elim`은 가정과 대괄호 안의 보조정리를 정해진 깊이까지 거꾸로 적용한다. 가정을 분해하지는 않는다.
  - `simp_all`은 목표와 모든 가정을 서로 이용해 단순화한다.
  - `grind`는 경우 분석, 합동 폐포, 보조정리 구체화, 산술을 결합한다.
  - `omega`는 `Nat`과 `Int`의 선형 산술 목표를 증명하고, `decide`는 판정 가능한 명제를 계산한다.
-/

example (P : Nat → Prop) (step : ∀ n, P n → P (n + 1)) (h : P 0) : P 2 := by
  solve_by_elim

example (P Q : Nat → Prop) (h : ∃ x, P x ∧ Q x) : ∃ x, Q x ∧ P x := by
  fail_if_success solve_by_elim
  grind

/-!
증명에 더 많은 단계가 필요하면 `solve_by_elim`의 탐색 깊이를 늘릴 수 있다.
-/

example (P : Nat → Prop) (step : ∀ n, P n → P (n + 1)) (h : P 0) : P 9 := by
  fail_if_success solve_by_elim
  solve_by_elim (maxDepth := 12)

/-!
### 한 증명에만 쓰는 힌트

라이브러리의 `hint E`는 자동화가 찾을 수 있도록 보조정리 `E`를 문맥에 추가한다. Lean에서는 `have := E`로 할 수
있지만, `solve_by_elim [E]`, `simp [E]`, `grind [E]`처럼 보조정리를 인자로 넘기는 편이 대개 더 분명하다.
-/

theorem even_add_four {n : Nat} (h : Even n) : Even (n + 4) := .add_two _ (.add_two _ h)

example (n : Nat) (h : Even n) : Even (n + 4 + 4) := by
  dup 2
  · have := @even_add_four
    solve_by_elim
  · solve_by_elim [even_add_four]

/-!
### 직접 만드는 축약 전술

같은 자동화를 계속 쓴다면 짧은 이름을 붙일 만하다. `autos`는 처음에 `solve_by_elim`을 호출하며 보조정리를 함께 줄
수도 있다.
-/

open Lean.Parser.Tactic.SolveByElim in
scoped syntax "autos" (" [" arg,* "]")? : tactic

macro_rules
  | `(tactic| autos) => `(tactic| solve_by_elim)
  | `(tactic| autos [$lemmas,*]) => `(tactic| solve_by_elim [$lemmas,*])

example (P Q : Nat → Prop) (h : P 0 ∧ Q 0) : Q 0 := by
  fail_if_success autos
  exact h.2

/-!
나중에 더 강하게 만들고 싶어질 수 있다. 규칙을 하나 더해 `grind`를 추가하면 첫 규칙은 대비책으로 남는다. 앞에서
`autos`가 실패했던 목표도 이제는 풀린다.
-/

macro_rules
  | `(tactic| autos) => `(tactic| grind)

example (P Q : Nat → Prop) (h : P 0 ∧ Q 0) : Q 0 := by autos

example (n : Nat) (h : Even n) : Even (n + 4) := by autos [even_add_four]

/-!
그러면 라이브러리의 `tac*`에 해당하는 것은 전술을 인자로 받는 매크로가 된다. `autos`가 풀지 못한 목표는 남긴다.
-/

scoped macro "with_autos " t:tactic : tactic => `(tactic| ($t:tactic) <;> try autos)

example {P Q : Prop} (p : P) (pq : P → Q) : Q ∧ ∃ n : Nat, n * n = 49 := by
  with_autos constructor
  exact ⟨7, rfl⟩

/-!
어떤 전술이 만들었든 완성된 증명 항은 Lean이 검사한다. 직접 만든 전술이든 내장 전술이든 실패하거나 느릴 수는
있어도, 전술에 있는 실수 때문에 거짓 정리가 통과되지는 않는다.
-/

/-!
## 문맥 정리하기

### 가정 숨기기

당분간 필요 없는 긴 가정은 화면을 어지럽힌다. 라이브러리는 그 내용을 항등함수 뒤에 숨긴다. 숨긴 타입도 실제 타입과
정의적으로 같으므로 증명할 수 있는 것은 달라지지 않는다.
-/

def something {α : Sort u} (x : α) := x

theorem something_eq (α : Type u) : α = something α := rfl

def something_hide {α : Type u} (x : α) : something α := x

def something_show {α : Type u} (x : something α) : α := x

scoped macro "hide_hyp " h:ident : tactic =>
  `(tactic| change PLF.LibTactics.something _ at $h:ident)

scoped macro "show_hyp " h:ident : tactic =>
  `(tactic| unfold PLF.LibTactics.something at $h:ident)

example {P Q : Prop} (h : P ∧ Q) : P := by
  hide_hyp h
  dup 2
  · exact h.1
  · show_hyp h
    exact h.1

/-!
### 가정 정렬하기

`sort_hyps`는 명제를 문맥 아래쪽, 데이터 다음으로 옮긴다. 명제를 순서대로 모두 되돌린 뒤 원래 이름으로 다시
도입한다.
-/

section
open Lean Meta Elab Tactic

scoped elab "sort_hyps" : tactic => withMainContext do
  let mut props := #[]
  for decl in ← getLCtx do
    if !decl.isImplementationDetail && (← isProp decl.type) then
      props := props.push decl.fvarId
  let (moved, goal) ← (← getMainGoal).revert props (preserveOrder := true)
  replaceMainGoal [(← goal.introNP moved.size).2]
end

/--
trace: n m : Nat
h1 : 0 < n
h2 : n < m
⊢ 0 < m
-/
#guard_msgs in
example (n : Nat) (h1 : 0 < n) (m : Nat) (h2 : n < m) : 0 < m := by
  sort_hyps
  trace_state
  omega

/-!
### 가정 지우기

`clear h1 h2`는 가정을 지우며 다른 것이 그 가정에 의존하면 실패한다. 패턴에서는 `obtain ⟨hp, -⟩ := h`처럼 `-`로
성분을 지운다.

`clears x`는 변수와 함께 그에 의존하는 가정을 모두 지운다. 목표가 의존하는 것은 남긴다. `clears_but h1 h2`는
나열한 가정을 제외하고 지울 수 있는 것을 모두 지운다. 나열한 가정에 나오는 변수는 남아야 한다. 인자 없이 쓰면
라이브러리의 `clears_all`과 같다.
-/

section
open Lean Meta Elab Tactic

scoped elab "clears" xs:(ppSpace colGt ident)+ : tactic => do
  for x in xs do
    let fvarId ← withMainContext do getFVarId x
    let (moved, goal) ← (← getMainGoal).revert #[fvarId]
    let (fvarIds, goal) ← goal.introNP moved.size
    replaceMainGoal [← goal.tryClearMany fvarIds]

scoped elab "clears_but" xs:(ppSpace colGt ident)* : tactic => withMainContext do
  let keep ← xs.mapM (getFVarId ·)
  let others := (← getLCtx).getFVarIds.filter (!keep.contains ·)
  replaceMainGoal [← (← getMainGoal).tryClearMany others]
end

theorem demo_clears_all_and_clears_but (x y : Nat)
    (hy : y < 2) (hx : x = x) (hlo : x ≥ 2) (hhi : x < 3) : True := by
  clear hy hx hlo hhi
  trivial

section
set_option linter.unusedVariables false

/--
trace: x : Nat
hhi : x < 3
⊢ True
-/
#guard_msgs in
example (x y : Nat) (hy : y < 2) (hlo : x ≥ 2) (hhi : x < 3) : True := by
  clears_but hhi
  trace_state
  trivial

/-- trace: ⊢ True -/
#guard_msgs in
example (x y : Nat) (hy : y < 2) (hlo : x ≥ 2) (hhi : x < 3) : True := by
  clears_but
  trace_state
  trivial

/--
trace: y : Nat
hy : y < 2
⊢ True
-/
#guard_msgs in
example (x y : Nat) (hy : y < 2) (hlo : x ≥ 2) (hhi : x < 3) : True := by
  fail_if_success clear x
  clears x
  trace_state
  trivial
end

/-!
## 증명을 개발하며 쓰는 전술

### 목표 건너뛰기

큰 증명을 작성하는 동안에는 일부 목표를 뒤로 미루고 싶다. Lean에서 `sorry`는 전술로도 항으로도 어떤 목표든 닫고,
`admit`은 이 전술의 다른 이름이다. Lean은 선언을 받아들이되 `sorry`를 사용했다고 경고한다. `#print axioms`를
실행하면 그 선언과 그에 의존하는 모든 정리에서 `sorryAx`가 보인다. 그래서 끝나지 않은 증명을 끝난 증명으로
착각할 일이 없다.

`admits h : T`는 `T`가 도움이 되는지 알아보려고 증명 없이 가정한다. 예상대로 경고가 나온다.
-/

scoped macro "admits " h:ident " : " t:term : tactic => `(tactic| have $h : $t := by admit)

/-- warning: declaration uses `sorry` -/
#guard_msgs in
example (f : Nat → Nat) (n : Nat) : f (f n) = n := by
  admits h : ∀ k, f k = k
  rw [h, h]

/-!
라이브러리의 `skip`은 `False`를 주장하는 공리로 목표를 닫는다. 그러면 모든 정리가 증명 가능해지는데도 아무
경고가 없으므로 위험하다. 무언가를 건너뛰었다는 사실을 명제에서 드러내고 싶다면 공리 대신 전제로 두면 된다.
-/

theorem skip_with_axiom (skip_axiom : False) (P : Prop) : P := False.elim skip_axiom

example {P Q : Prop} (skip_axiom : False) (hq : Q) : P ∧ Q := by
  constructor
  · exact skip_with_axiom skip_axiom _
  · exact hq

/-!
Lean의 `skip`은 목표를 그대로 두는 전혀 다른 전술이라는 점을 기억하자. 불가능한 경우는 건너뛰는 것이 아니라
가정에서 얻은 `False`의 증명으로 닫는다.
-/

example {P : Prop} (h : False) : P := False.elim h

/-!
## 다른 파일에서 사용하기

여기서 정의한 전술에는 `scoped`가 붙어 있다. 다른 파일에서 쓰려면 이 파일을 불러온 뒤 이름공간을 연다.

```
import SoftwareFoundation.«02_PLF».ch19_LibTactics
open PLF.LibTactics
```

이름공간을 열지 않고 불러오기만 한 파일에는 새 문법이 생기지 않으므로, 다른 곳에서 정의한 같은 이름의 전술과
충돌하지 않는다.
-/

end PLF.LibTactics
