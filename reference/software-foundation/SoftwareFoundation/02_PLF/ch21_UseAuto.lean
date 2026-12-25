import SoftwareFoundation.«02_PLF».ch01_Equiv
import SoftwareFoundation.«02_PLF».ch08_StlcProp
import SoftwareFoundation.«02_PLF».ch13_References
import SoftwareFoundation.«02_PLF».ch10_Sub
import SoftwareFoundation.«02_PLF».ch19_LibTactics

/-!
# UseAuto: Lean 증명 자동화의 이론과 실제

이 장의 원문은 Arthur Chargueraud가 집필하고 관리한다.

기계로 증명을 검사하려면 아무리 작은 단계라도 정당화해야 하므로 증명 스크립트가 매우 길어질 수 있다. 다행히
Lean에는 증명 탐색 전술과 여러 판정 절차가 있어 간단한 증명 조각은 자동으로 만들 수 있다. 자동화는 알맞게
설정하면 매우 강력하다. 이 장의 목적은 Lean에서 자동화가 어떻게 동작하는지 그 기초를 설명하는 것이다.

이 장은 두 부분으로 이루어진다. 전반부에서는 증명 탐색을 다룬다. 증명 탐색이란 간단히 말해 보조정리와 가정을
가능한 모든 방식으로 하나씩 적용해 보는 것이다. 후반부에서는 판정 절차를 다룬다. 특정한 꼴의 목표를 아주 잘
해결하는 전술이다.

예제 대부분은 자동화의 한 가지 성질을 보여 주려고 만든 작은 보조정리로, 다른 장에 의존하지 않는다. 실제 규모의
증명에서 자동화를 어떻게 쓰는지는 다른 장, 주로 STLC에서 가져온 몇 가지 큰 예제로 설명한다. 이런 예제에서는
`UseTactics` 장에서 소개한 `LibTactics` 장의 전술도 사용한다.
-/

namespace PLF.UseAuto

open PLF.LibTactics

/-!
## 증명 탐색의 기본 기능

증명 탐색의 발상은 보조정리와 가정을 차례로 적용하는 여러 전술을 `solve_by_elim` 같은 전술 하나로 바꾸는 것이다.
그러면 수고가 많이 준다. 스크립트가 훨씬 짧아지고 변경에도 더 잘 견딘다. 정의를 조금 바꾸더라도 자동화를 활용한
증명은 손볼 필요가 없을 때가 많다. 물론 자동화를 지나치게 쓰는 것은 좋지 않다. 증명의 주요 논거가 스크립트에 더
이상 남아 있지 않으면 증명이 깨졌을 때 고치기 어렵다. 적당히 활용하면 증명을 작성할 때와 유지할 때 모두 큰 이득을
본다.

### 증명 탐색 전술의 능력

세 가지 범용 전술을 살펴본다. 모두 Lean에 내장되어 있다.

  - `solve_by_elim`은 목표에서 거꾸로 탐색한다. 가정과 보조정리를 하나씩 적용해 보고 막히면 되돌아간다.
    `apply_rules`는 되돌아가지 않고, 풀지 못한 목표를 남기는 변형이다.
  - `simp_all`은 목표와 모든 가정을 서로, 그리고 단순화 보조정리로 다시 쓰는 일을 더 바뀌지 않을 때까지 반복한다.
  - `grind`는 앞으로 나아가며 추론한다. 알려진 사실을 모두 모아 결과를 유도하고, 어떤 항들이 서로 같은지 기록하고,
    경우를 나누며, 부정한 목표와 모순을 찾으면 멈춘다.

복잡한 목표를 해결하는 능력과 탐색에 걸리는 시간 사이에는 절충이 필요하다. `solve_by_elim`은 동작을 예측하기 쉽다.
다만 문맥에 있는 논리곱, 논리합, 존재 명제를 분해하지는 않는다. `grind`는 분해까지 하고 훨씬 강하지만, 실패했을 때
이유를 알아내기가 더 어렵다.

이 전술들은 어느 것도 귀납법을 쓰지 않는다. 자동화의 목적은 여러 증명 갈래의 마지막 단계를 처리하는 것이며, 증명의
전체 구조까지 스스로 찾아내지는 못한다.

### 기초

`solve_by_elim`은 `intro`, `apply`, `rfl`을 이어서 증명할 수 있는 목표를 해결한다. 첫 번째 예제는 `rfl`도 시도한다는
것을 보여 준다.
-/

theorem solving_by_reflexivity : 2 + 3 = 5 := by solve_by_elim

/-!
두 번째 예제에서는 적용을 두 번 이어서 해야 한다. 모든 `n`에 대해 `Q n`이면 `P n`이고 모든 `n`에 대해 `Q n`이
성립하면 `P 2`가 성립한다.
-/

theorem solving_by_apply (P Q : Nat → Prop)
    (h : ∀ n, Q n → P n) (q : ∀ n, Q n) : P 2 := by solve_by_elim

/-!
어떤 증명을 찾았는지 보려면 증명 항을 출력한다.
-/

#print solving_by_apply
-- ==> theorem PLF.UseAuto.solving_by_apply : ∀ (P Q : Nat → Prop), (∀ (n : Nat), Q n → P n) → (∀ (n : Nat), Q n) → P 2 :=
--     fun P Q h q => h 2 (q 2)

/-!
탐색은 `h`를 먼저 적용하고 이어서 `q`를 적용했다. 실제로는 `show_term`을 쓰는 편이 편하다. 전술을 실행하고 그
전술이 만든 항을 대신 쓸 수 있는 코드로 제안한다. 다른 전술에는 이런 용도로 물음표를 붙인 변형이 있다. `simp?`,
`simp_all?`, `grind?`는 실제로 사용한 보조정리를 알려 준다. `solve_by_elim`에는 그런 변형이 없다.
-/

/--
info: Try this:
  [apply] exact h 2 (q 2)
-/
#guard_msgs in
example (P Q : Nat → Prop) (h : ∀ n, Q n → P n) (q : ∀ n, Q n) : P 2 := by
  show_term solve_by_elim

/--
info: Try this:
  [apply] simp only [List.append_nil, Nat.add_zero]
-/
#guard_msgs in
example (l : List Nat) (n : Nat) : (l ++ []).length + 0 = l.length + (n - n) + 0 := by
  rw [Nat.sub_self]
  simp?

/-!
어떤 전술을 써야 할지조차 모를 때는 `exact?`로 라이브러리에서 보조정리 하나를 검색하거나, `try?`로 여러 자동화
전술을 실행해 성공한 것의 목록을 얻는다.

보조정리에는 목표만 보고 값을 정할 수 없는 변수가 있을 수 있다. 다음 예제의 `h`는 어떤 `m`에 대해 `Q m`이 참이면
`P n`도 참이라는 뜻이다. 탐색은 `h`를 적용할 때 `m`을 메타변수 `?m`으로 열어 둔다. 그 뒤 목표 `Q ?m`을 `q`로
해결하면서 `?m`이 `1`로 정해진다.
-/

theorem solving_by_eapply (P Q : Nat → Prop)
    (h : ∀ n m, Q m → P n) (q : Q 1) : P 2 := by solve_by_elim

/-!
### 논리곱

목표 `F ∧ G`는 현재 문맥에서 `F`와 `G`를 각각 증명할 수 있으면 해결된다.
-/

theorem solving_conj_goal (P : Nat → Prop) (F : Prop)
    (p : ∀ n, P n) (f : F) : F ∧ P 2 := by solve_by_elim

/-!
반면 가정이 논리곱이면 `solve_by_elim`은 이를 활용하지 못한다. 복잡한 목표를 푸는 전술이 `F ∧ G`에서 `F`가
따라온다는 것을 증명하지 못한다는 점이 처음에는 꽤 뜻밖일 수 있다. `simp_all`과 `grind`는 문맥의 논리곱을 분해한다.
-/

theorem solving_conj_hyp {F G : Prop} (h : F ∧ G) : F := by
  fail_if_success solve_by_elim
  dup 2
  · simp_all
  · grind

/-!
먼저 논리곱을 분해한 다음 탐색할 수도 있다. `LibTactics` 장에서 만든 전술 `unpack`은 문맥의 논리곱과 존재 명제를
모두 분해한다.
-/

theorem solving_conj_hyp' {F G : Prop} (h : F ∧ G) : F := by
  unpack
  solve_by_elim

/-!
다음은 조금 더 복잡한 목표다. `grind`는 이를 바로 해결한다. 가정을 분해하면 `solve_by_elim`도 풀 수 있지만 기본
설정보다 긴 탐색이 필요하다. 옵션 `maxDepth`는 아래에서 다시 설명한다.
-/

theorem solving_conj_more (P Q R : Nat → Prop) (F : Prop)
    (h : F ∧ ∀ n m, Q m ∧ R n → P n) (r : F → R 2) (q : Q 1) : P 2 ∧ F := by
  dup 2
  · grind
  · obtain ⟨f, step⟩ := h
    fail_if_success solve_by_elim
    solve_by_elim (maxDepth := 8)

/-!
전칭 양화된 가정의 결론에 논리곱이 놓일 수도 있다. 이때는 문맥을 분해해도 소용없다. `h`는 논리곱이 아니라 논리곱을
돌려주는 함수이기 때문이다. `solve_by_elim`에는 사영 `And.left`를 보조정리로 주거나 일부 단계를 직접 수행해야 한다.
`simp_all`과 `grind`는 필요한 사례를 스스로 찾는다.
-/

theorem solving_conj_hyp_forall (P Q : Nat → Prop)
    (h : ∀ n, P n ∧ Q n) : P 2 := by
  dup 5
  · fail_if_success solve_by_elim
    solve_by_elim [And.left]
  · obtain ⟨p, _⟩ := h 2
    exact p
  · exact (h 2).1
  · simp_all
  · grind

/-!
다음 목표도 아주 비슷하다. 전칭 양화를 논리곱의 각 성분에 분배했다는 점만 다르며, 그래서 `unpack`을 쓸 수 있다.
-/

theorem solved_by_jauto (P Q : Nat → Prop) (_F : Prop)
    (h : (∀ n, P n) ∧ (∀ n, Q n)) : P 2 := by
  dup 2
  · unpack
    solve_by_elim
  · grind

/-!
### 논리합

`solve_by_elim`은 목표의 논리합을 절반만 처리한다. 적용할 가정이 없으면 들어맞는 첫 생성자를 시도하는데, `∨`에서는
왼쪽 생성자다. 실패해도 되돌아와 오른쪽을 시도하지 않는다. 해결책은 두 생성자를 모두 보조정리로 주는 것이다.
보조정리에 대해서는 되추적하기 때문이다.
-/

theorem solving_disj_goal {F G : Prop} (h : F) : F ∨ G := by solve_by_elim

example {F G : Prop} (h : G) : F ∨ G := by
  fail_if_success solve_by_elim
  dup 2
  · solve_by_elim [Or.inl, Or.inr]
  · grind

/-!
문맥에 있는 논리합은 경우 분석을 해야 한다. `solve_by_elim`은 경우 분석을 하지 않고 `grind`는 스스로 한다.
-/

example {F G H : Prop} (h : F ∨ G) (fh : F → H) (gh : G → H) : H := by
  fail_if_success solve_by_elim
  dup 2
  · cases h <;> solve_by_elim
  · grind

/-!
`F ∨ G`에서 `G ∨ F`가 따라온다는 증명은 운 좋은 예외다. `solve_by_elim`은 가정을 뒤집은 것도 시도하는데, `=`가
대칭 관계이듯 `∨`도 대칭인 연결사로 등록되어 있기 때문이다. 이 옵션을 끄면 실패한다.
-/

theorem solving_disj_hyp {F G : Prop} (h : F ∨ G) : G ∨ F := by
  fail_if_success solve_by_elim -symm
  dup 3
  · solve_by_elim
  · cases h <;> solve_by_elim [Or.inl, Or.inr]
  · grind

/-!
더 일반적으로 `grind`는 논리곱, 논리합, 부정이 복잡하게 얽힌 식도 처리한다.
-/

theorem solving_tauto (A B C : Prop) (h : (¬ A ∧ C) ∨ (B ∧ ¬ C))
    (ba : B → A) (bc : B → C) : ¬ B := by grind

/-!
경우 분석 능력에는 대가가 따른다. 문맥에 논리합이 여럿 있으면 경우의 수가 지수적으로 늘 수 있다. 그래서 `grind`는
경우를 나누지 않고 얻을 수 있는 결과를 먼저 사용하며, 한 갈래에서 나누는 횟수를 옵션 `splits`로 제한한다. 다음
예제는 경우를 나누지 않으면 진전이 없지만 한 번만 나누면 충분하다. `A`나 `B`를 가정하는 순간 나머지가 따라온다.
-/

example (A B C D : Prop) (h : A ∨ B) (k : C ∨ D) (ac : ¬ (A ∧ C)) (ad : ¬ (A ∧ D))
    (bc : ¬ (B ∧ C)) (bd : ¬ (B ∧ D)) : False := by
  fail_if_success grind (splits := 0)
  grind (splits := 1)

/-!
### 존재 명제

`∃ x, f x`를 증명하려면 `x` 자리에 메타변수 `?x`를 도입하고 `f ?x`를 해결해 본다. 가정 `f 2`가 있으면 `?x`가 `2`로
정해진다.

`Exists.intro`를 보조정리로 주면 `solve_by_elim`이 이 일을 한다. 주지 않으면 생성자를 적용하면서 먼저 자연수를
요구하고, `0`을 고른 다음 `f 0`에서 막힌다.
-/

theorem solving_exists_goal (f : Nat → Prop) (h : f 2) : ∃ x, f x := by
  fail_if_success solve_by_elim
  dup 3
  · solve_by_elim [Exists.intro]
  · constructor
    solve_by_elim
  · grind

/-!
존재 양화된 가정은 먼저 열어야 한다. `grind`는 스스로 열고, `solve_by_elim`을 쓸 때는 `unpack`으로 연다.
-/

theorem solving_exists_hyp (f g : Nat → Prop) (h : ∀ x, f x → g x)
    (w : ∃ x, f x) : ∃ x, g x := by
  fail_if_success solve_by_elim [Exists.intro]
  dup 2
  · unpack
    solve_by_elim [Exists.intro]
  · grind

/-!
### 부정

부정 `¬ P`의 정의는 `P → False`다. 탐색은 이 정의를 꿰뚫어 보므로 목표가 `False`일 때 가정 `¬ P x`를 적용할 수 있다.
-/

theorem negation_study_1 (P : Nat → Prop) (h : P 0) (n : ∀ x, ¬ P x) : False := by solve_by_elim

theorem negation_study_2 (P : Nat → Prop) (p : P 0) (h : ∀ x, ¬ P x) : False := by grind

/-!
목표가 꼭 `False`일 필요도 없다. `solve_by_elim`은 목표의 증명을 찾지 못하면 `False`를 목표로 다시 시작한다. `False`에서는
무엇이든 따라오기 때문이다. 옵션 `-exfalso`로 이 기능을 끌 수 있다.
-/

example (P : Nat → Prop) (p : P 0) (h : ∀ x, ¬ P x) : 1 = 2 := by
  fail_if_success solve_by_elim -exfalso
  solve_by_elim

/-!
증명 탐색이 정의를 펼치는 방식은 뒤에서 다시 살펴본다.

### 등식

`solve_by_elim`은 등식을 잘 활용하지 못한다. 다시 쓰기를 하지 않으며 반사성과 대칭성을 쓰는 정도다. 다음 첫 예제에서는
뒤집힌 등식으로 목표를 증명한다. 등식이 양화사 안에 있는 두 번째 예제는 해내지 못한다. `grind`는 둘 다 증명한다.
-/

example (n : Nat) (h : 5 = n) : n = 5 := by solve_by_elim

theorem equality_by_auto (f g : Nat → Prop) (h : ∀ x, f x = g x) : g 2 = f 2 := by
  fail_if_success solve_by_elim
  dup 2
  · symm
    solve_by_elim
  · grind

/-!
등식에 관한 더 복잡한 추론을 자동화하려면 `grind`나 `simp_all`을 쓴다. 이 장 끝의 판정 절차 절에서 예를 보인다.
-/

/-!
## 증명 탐색의 동작 원리

### 탐색 깊이

`solve_by_elim`은 다음과 같이 동작한다. 열려 있는 첫 목표에 다음을 순서대로 적용해 본다.

  1. 문맥의 가정. 오래된 것부터 시도하고, 등식처럼 뒤집을 수 있는 것은 뒤집은 것도 이어서 시도한다.
  2. 대괄호 안에 준 보조정리와 `using`으로 고른 보조정리.
  3. `rfl`과 `trivial`을 비롯한 몇 가지 기본 보조정리.

적용에 성공하면 새 목표가 생길 수 있고 탐색은 그 목표들로 이어진다. 그 목표를 모두 풀지 못하면 되추적한다. 적용을
취소하고 이전 목표에 다음 후보를 시도하는 것이다. 모든 후보가 실패했을 때에만 `constructor`와 `intro`를 시도한다.
증명을 찾거나 더 시도할 것이 없으면 탐색이 끝난다.

이 과정을 분명히 이해하는 것이 매우 중요하다. 그러지 않으면 전술의 동작이 이해하기 어려울 수 있다. 가령
`solve_by_elim`은 다음처럼 자명한 명제도 해결하지 못한다.
-/

theorem search_depth_0 : True ∧ True ∧ True ∧ True ∧ True ∧ True := by
  fail_if_success solve_by_elim
  fail_if_success solve_by_elim (maxDepth := 11) only [And.intro, True.intro]
  solve_by_elim (maxDepth := 12) only [And.intro, True.intro]

/-!
논리곱이 너무 많기 때문이다. 탐색은 반드시 끝나도록 한 갈래에서 적용하는 횟수를 제한한다. 옵션 `maxDepth`가 그
한도를 정한다. 기본값은 `6`이고, `k`번 적용하는 증명에는 `maxDepth := k + 1`이 필요하다. 따라서 기본 설정에서는
적용 횟수가 다섯 번 이하인 증명을 찾는다. 위의 증명은 `And.intro` 다섯 번과 `True.intro` 여섯 번으로 모두 열한 번
적용한다. (`only`를 붙이면 대괄호 안의 보조정리만 사용한다.)

다음 보조정리에는 정확히 세 번 적용하는 유일한 증명이 있다.
-/

theorem search_depth_1 (P : Nat → Prop) (p : P 0) (h₁ : P 0 → P 1)
    (h₂ : P 1 → P 2) : P 2 := by
  fail_if_success solve_by_elim (maxDepth := 2)
  fail_if_success solve_by_elim (maxDepth := 3)
  solve_by_elim (maxDepth := 4)

/-!
모든 `k`에 대해 `P (k - 1)`에서 `P k`를 얻을 수 있다고 가정해 예제를 일반화해 보자. 기본 설정으로도 탐색은 `step`을
네 번, `p`를 한 번 써서 `P 4`를 유도한다.
-/

theorem search_depth_3 (P : Nat → Prop) (p : P 0) (step : ∀ k, P (k - 1) → P k) :
    P 4 := by solve_by_elim

/-!
`P 5`를 증명하려면 한도를 늘려야 한다.
-/

theorem search_depth_4 (P : Nat → Prop) (p : P 0) (step : ∀ k, P (k - 1) → P k) :
    P 5 := by
  fail_if_success solve_by_elim
  solve_by_elim (maxDepth := 7)

/-!
깊이가 제한되어 있으므로 `F`와 `G`를 각각 증명하면서도 `F ∧ G`는 증명하지 못하는 경우가 있다. 동시에 열려 있는
목표들은 한 예산을 나누어 쓴다. 첫 항에 쓴 적용 횟수가 둘째 항을 풀 때도 계산에 들어간다. 그래서 `P 4 ∧ P 4`는
논리곱에 한 번, 각 항에 다섯 번씩 모두 열한 번을 쓴다. 탐색하기 전에 목표를 나누면 각 부분이 따로 예산을 갖는다.
대개는 숫자를 키우는 것보다 이 방법이 낫다.
-/

theorem search_depth_5 (P : Nat → Prop) (p : P 0) (step : ∀ k, P (k - 1) → P k) :
    P 4 ∧ P 4 := by
  dup 2
  · fail_if_success solve_by_elim (maxDepth := 11)
    solve_by_elim (maxDepth := 12)
  · constructor <;> solve_by_elim

/-!
### 되추적

지금까지는 각 단계에서 적용할 수 있는 가정이 하나뿐이었다. 일반적으로는 여러 선택지가 있고, 탐색은 깊이 우선으로
모두 시도한다. 이를 보기 위해 `P (k + 1)`에서도 `P k`를 얻을 수 있다는 가정을 예제에 추가하자.
-/

theorem working_of_auto_1 (P : Nat → Prop) (p : P 0) (up : ∀ k, P (k - 1) → P k)
    (_down : ∀ k, P (k + 1) → P k) : P 2 := by solve_by_elim

/-!
탐색 과정을 보려면 정리 앞에 `set_option trace.Meta.Tactic.solveByElim true in`을 쓴다. `working_of_auto_1`의 추적
결과에서 문맥을 생략하면 다음과 같다.

```
working on: ⊢ P 2
  💥️ trying to apply: P
  💥️ trying to apply: p
  ✅️ trying to apply: up
  working on: ⊢ P (2 - 1)
    💥️ trying to apply: P
    💥️ trying to apply: p
    ✅️ trying to apply: up
    working on: ⊢ P (2 - 1 - 1)
      💥️ trying to apply: P
      ✅️ trying to apply: p
      ✅️ success!
```

(`P`도 문맥에 있으므로 시도해 본다.) `up`을 적용하면 목표 `P 2`가 `P (2 - 1)`로 바뀐다. `up`을 다시 적용하면 목표는
계산을 거쳐 `p`와 같아진다.

탐색이 `_down`을 한 번도 시도하지 않았으니 운이 좋았던 것처럼 보인다. 이는 문맥에서 `up`이 먼저 나오기 때문이다. 두
가정의 순서를 바꾸면 어떻게 되는지 보자.
-/

theorem working_of_auto_2 (P : Nat → Prop) (p : P 0) (_down : ∀ k, P (k + 1) → P k)
    (up : ∀ k, P (k - 1) → P k) : P 2 := by solve_by_elim

#print working_of_auto_2
-- ==> theorem PLF.UseAuto.working_of_auto_2 : ∀ (P : Nat → Prop),
--       P 0 → (∀ (k : Nat), P (k + 1) → P k) → (∀ (k : Nat), P (k - 1) → P k) → P 2 :=
--     fun P p _down up => _down 2 (up (2 + 1) (up (2 + 1 - 1) (up (2 + 1 - 1 - 1) p)))

/-!
가장 단순한 증명은 아니다. `up`과 `p`만으로 충분한데도 먼저 `P 3`으로 올라간 뒤 `P 0`까지 내려온다. 이유를 이해하기
위해 더 작은 한도 `maxDepth := 4`에서 탐색을 따라가 보자. 이때는 다음 목표들을 거친 뒤 단순한 증명을 찾는다.
`P (2 + 1)`은 `P 3`으로 적는 식으로 줄였으며 들여쓰기가 깊이를 나타낸다.

```
P 2
  _down: P 3
    _down: P 4
      _down: P 5   out of depth
      up:    P 3   out of depth
    up:    P 2
      _down: P 3   out of depth
      up:    P 1   out of depth
  up:    P 1
    _down: P 2
      _down: P 3   out of depth
      up:    P 1   out of depth
    up:    P 0
      p            done
```

`P 2`를 증명하기 위해 탐색은 먼저 `_down`을 적용해 `P 3`을 얻고, 다시 `_down`을 적용해 `P 4`, 이어서 `P 5`를 얻는다.
여기서 한도에 도달한다. 그래서 `P 4`로 돌아와 `up`을 시도해 `P 3`을 얻지만 역시 실패한다. 이런 식으로 `_down`으로
시작하는 증명을 모두 제외한 다음에야 원래 목표에 `up`을 시도한다. 기본 한도에서는 여유가 더 있어서, 그 전에
`_down`으로 시작하는 증명을 찾게 된다.
-/

/--
info: Try this:
  [apply] exact up 2 (up (2 - 1) p)
-/
#guard_msgs in
example (P : Nat → Prop) (p : P 0) (_down : ∀ k, P (k + 1) → P k)
    (up : ∀ k, P (k - 1) → P k) : P 2 := by
  show_term solve_by_elim (maxDepth := 4)

/-!
어떤 가정이 쓸모없다는 것을 알면 빼기 기호를 붙여 탐색에서 제외할 수 있다. `solve_by_elim [-_down]`처럼 쓴다.

### 힌트 추가

기본적으로 `solve_by_elim`은 가정과 몇 가지 기본 보조정리만 시도한다. 앞에서 증명한 보조정리를 활용하게 하는 방법은
세 가지다. 대괄호 안에 이름을 적거나, `have`로 문맥에 추가하거나, 집합에 등록해 두고 `using`으로 그 집합을 고른다.
처음 두 방법은 그 자리에서만 쓸 보조정리에 알맞다.
-/

theorem nat_le_refl (x : Nat) : x ≤ x := Nat.le_refl x

example (n k : Nat) (P : Nat → Prop) (h : ∀ m, n ≤ m → P m) : P (n + k) := by
  fail_if_success solve_by_elim
  dup 2
  · solve_by_elim [Nat.le_add_right]
  · have := Nat.le_add_right
    solve_by_elim

/-!
세 번째 방법은 여러 증명에서 두루 쓰는 보조정리에 유용하다. 보조정리 집합은 다른 파일에서 `register_label_attr`로
선언한 속성이다. 이 강의의 장에도 여러 개가 있다. `StlcTyping`에는 STLC의 타입 규칙이, `StlcEval`에는 축약 규칙이
들어 있다. 이런 집합에 보조정리를 추가할 수 있으며, `local`을 붙이면 섹션이 끝날 때까지만 들어 있다.
-/

section
attribute [local StlcTyping] Nat.le_add_right

example (n k : Nat) (P : Nat → Prop) (h : ∀ m, n ≤ m → P m) : P (n + k) := by
  solve_by_elim using StlcTyping

end

/-!
다른 전술에는 각자의 집합이 있다. `@[simp]`은 `simp`와 `simp_all`이 쓸 보조정리를, `@[grind]`는 `grind`가 쓸
보조정리를 표시한다. 라이브러리에는 이미 많은 보조정리가 표시되어 있다. 한 번의 호출에만 쓸 때는 역시 `simp [lemma]`,
`grind [lemma]`처럼 대괄호를 쓴다. `grind [Com.EvalR]`처럼 귀납 명제를 대괄호 안에 적으면 `grind`가 그 생성자를
보조정리로 사용하고, 그 타입의 가정에 경우 분석도 한다.

앞에서 보았듯 등식의 대칭성에는 힌트가 필요 없다.
-/

theorem solving_by_symmetry (n : Nat) (h : n = 5) : 5 = n := by
  fail_if_success solve_by_elim -symm
  solve_by_elim

/-!
추이성 정리처럼 힌트로 추가하면 탐색 성능을 크게 떨어뜨리는 보조정리도 있다. 그 문제와 일반적인 우회 방법은 뒤에서
설명한다.

### 전술에 자동화 연결하기

자동화는 다른 전술이 남긴 모든 목표에서 실행할 때 가장 편리하다. 조합자 `t₁ <;> t₂`는 `t₁`이 만든 모든 목표에서
`t₂`를 실행하고, `first | t₁ | t₂`는 처음으로 성공하는 갈래를 실행한다. 뒤에 오는 전술이 더 강하더라도 빠른 전술을
앞에 두는 편이 좋다. 성공하면 시간을 아끼고, 실패하더라도 금방 실패하기 때문이다.
-/

example (P Q R : Prop) (hp : P) (pq : P → Q) (qr : Q → R) : P ∧ R := by
  constructor <;> first | assumption | solve_by_elim | grind

/-!
`try`를 붙이면 자동화가 풀지 못한 목표가 남으므로 직접 처리할 수 있다. `LibTactics` 장의 전술 `autos`와 `with_autos`는
이 패턴을 묶은 것이다. `autos`는 `grind`를 먼저, `solve_by_elim`을 그다음에 시도한다.
-/

example (P Q R : Prop) (hp : P) (pq : P → Q) (qr : Q → R) : P ∧ R := by
  with_autos constructor

/-!
## 자동화를 사용한 증명 예제

이제 이 강의의 주요 정리인 결정성, 타입 보존, 진행성을 증명하면서 증명 탐색을 실제로 어떻게 쓰는지 보자.

### 결정성

Imp 언어의 결정성 보조정리를 떠올려 보자. 상태 `s`에서 시작한 명령 `c`가 `t`에서 끝날 수도 있고 `u`에서 끝날 수도
있으면 `t = u`다. 다음은 모든 단계를 풀어 쓴 증명이다. 순차 실행과 반복문의 경우에는 첫 번째 귀납 가정으로 두 실행이
같은 중간 상태를 거친다는 것을 먼저 보인다. 그래야 두 번째 귀납 가정을 적용할 수 있다.
-/

theorem DeterministicImp.ceval_deterministic {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := by
  induction h generalizing u with
  | skip =>
    cases k with
    | skip => rfl
  | asgn h =>
    cases k with
    | asgn h' =>
      subst h
      subst h'
      rfl
  | @seq _ _ _ s' _ _ _ ih₁ ih₂ =>
    cases k with
    | @seq _ _ _ s'' _ k₁ k₂ =>
      have same : s' = s'' := by
        apply ih₁
        exact k₁
      subst same
      apply ih₂
      exact k₂
  | ifTrue hb _ ih =>
    cases k with
    | ifTrue _ k =>
      apply ih
      exact k
    | ifFalse hb' _ =>
      rw [hb] at hb'
      contradiction
  | ifFalse hb _ ih =>
    cases k with
    | ifTrue hb' _ =>
      rw [hb] at hb'
      contradiction
    | ifFalse _ k =>
      apply ih
      exact k
  | whileFalse hb =>
    cases k with
    | whileFalse _ => rfl
    | whileTrue hb' _ _ =>
      rw [hb] at hb'
      contradiction
  | @whileTrue _ s' _ _ _ hb _ _ ih₁ ih₂ =>
    cases k with
    | whileFalse hb' =>
      rw [hb] at hb'
      contradiction
    | @whileTrue _ s'' _ _ _ _ k₁ k₂ =>
      have same : s' = s'' := by
        apply ih₁
        exact k₁
      subst same
      apply ih₂
      exact k₂

/-!
#### 연습문제: `ceval_deterministic'`

가능한 곳마다 `solve_by_elim`을 사용해 이 증명을 다시 써 보자. 증명의 구조는 유지하고, `apply`와 `exact`가 이어지는
부분을 바꾼다.
-/

theorem DeterministicImp.ceval_deterministic' {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := by sorry

/-!
자동화는 단지 전술 한두 개를 `solve_by_elim`으로 바꾸는 작업이 아니다. 증명을 작성하고 유지하는 데 드는 수고를
줄이려면 전술의 배열 자체를 다시 생각해야 한다. 자동화 호출을 최적화하기에 앞서 결정성 증명의 구조부터 다시 짜 보자.

  - 경우마다 `cases k`를 반복하지 않고 `<;>`로 모든 경우에서 한꺼번에 실행한다.
  - `subst_vars`로 남은 등식을 없앤다.
  - `tryfalse`로 모순을 처리해 조건이 참이면서 거짓인 경우를 없앤다.
-/

theorem DeterministicImp.ceval_deterministic'' {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := by
  induction h generalizing u <;> cases k <;> subst_vars <;> tryfalse
  · rfl
  · rfl
  · rename_i ih₁ ih₂ s' _ _
    have same : _ = s' := ih₁ (by solve_by_elim)
    subst same
    solve_by_elim
  · solve_by_elim
  · solve_by_elim
  · rfl
  · rename_i ih₁ ih₂ s' _ _ _
    have same : _ = s' := ih₁ (by solve_by_elim)
    subst same
    solve_by_elim

/-!
스크립트를 정돈하려면 자동으로 생성된 변수를 가리키는 `rename_i` 호출을 없애야 한다. 이런 전술은 깨지기 쉽다. 이름
`s'`은 귀납 가정에서 얻고 싶은 등식을 적는 데만 필요했다. 그러니 결론을 직접 적는 대신 귀납 가정을 구체화하되 그
방법은 자동화가 찾게 하자. 다음 증명은 순차 실행의 경우에 쓸 수 있는 몇 가지 방법을 비교한다. 표기 `‹_›`는 가정 중에서
찾은 증명을 뜻하고, 변수 사이의 등식에 `cases`를 적용하면 한 변수를 다른 변수로 바꾼다.
-/

theorem DeterministicImp.ceval_deterministic''' {c : Com} {st st1 st2 : State}
    (e₁ : Com.EvalR c st st1) (e₂ : Com.EvalR c st st2) : st1 = st2 := by
  induction e₁ generalizing st2 <;> cases e₂ <;> subst_vars <;> tryfalse
  case skip.skip | asgn.asgn | whileFalse.whileFalse => rfl
  case ifTrue.ifTrue | ifFalse.ifFalse => solve_by_elim
  case seq.seq s' _ _ _ ih₁ ih₂ s'' k₁ k₂ =>
    dup 4
    -- 기존 증명
    · have same : s' = s'' := by
        apply ih₁
        exact k₁
      subst same
      exact ih₂ k₂
    -- 자동화 없이 쓴 새 증명
    · cases ih₁ k₁
      exact ih₂ k₂
    -- 자동화를 사용한 새 증명
    · cases ih₁ ‹_›
      solve_by_elim
    -- `grind`는 필요한 사례를 찾고 다시 쓰기까지 스스로 한다.
    · grind
  case whileTrue.whileTrue ih₁ ih₂ _ _ _ _ =>
    cases ih₁ ‹_›
    solve_by_elim

/-!
`grind`는 모순인 경우를 포함해 나머지 경우도 처리한다. 이제 자동화 호출을 하나로 모으면 스크립트가 정돈된다. 귀납법과 두
번째 실행에 대한 경우 분석은 스크립트에 남긴다. 그것이 증명의 핵심이며 `grind`는 귀납법을 쓰지 않는다.
-/

theorem DeterministicImp.ceval_deterministic'''' {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := by
  fail_if_success grind [Com.EvalR]
  induction h generalizing u <;> cases k <;> grind

/-!
### STLC의 타입 보존

다음은 STLC의 타입 보존 정리다. 늘 하듯이 귀납법을 쓰기 전에 타입 유도의 문맥을 일반화한다.
`solve_by_elim using StlcTyping`은 가정과 타입 규칙을 사용해 탐색한다.

마지막 경우는 깊이 한도가 실제 증명에서도 문제가 된다는 것을 보여 준다. 조건식에는 전제가 세 개 있고, 첫 번째 전제에
쓰는 귀납 가정에도 전제가 두 개 있다. 모두 여섯 번 적용해야 하므로 기본 한도로는 한 번이 모자란다.
-/

theorem PreservationProgressStlc.preservation (t t' : Stlc.Tm) (τ : Stlc.Ty)
    (h : Stlc.HasType ∅ t τ) (hs : Stlc.Step t t') : Stlc.HasType ∅ t' τ := by
  generalize hΓ : (∅ : Stlc.Context) = Γ at h
  induction h generalizing t' with
  | var | abs | tru | fls => cases hs
  | app _ _ _ _ _ h₁ h₂ ih₁ ih₂ =>
    subst hΓ
    cases hs with
    | appAbs _ _ _ _ hv =>
      cases h₁ with
      | abs _ _ _ _ _ h₁ =>
        exact Stlc.substitution_preserves_typing _ _ _ _ _ _ h₁ h₂
    | app1 _ _ _ hs => solve_by_elim using StlcTyping
    | app2 _ _ _ hv hs => solve_by_elim using StlcTyping
  | ite _ _ _ _ _ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
    subst hΓ
    cases hs with
    | ifTrue | ifFalse => assumption
    | ifStep _ _ _ _ hs =>
      fail_if_success solve_by_elim using StlcTyping
      solve_by_elim (maxDepth := 7) using StlcTyping

/-!
#### 연습문제: `preservation'`

경우 분석 바로 뒤에 `<;>`를 써서 모든 경우에 자동화를 한꺼번에 호출하도록 이 증명을 다시 쓰자. 다른 처리가 필요한 것은
치환 보조정리를 쓰는 경우뿐이어야 한다. `solve_by_elim`과 `grind` 중 어느 것을 써도 좋다.
-/

theorem PreservationProgressStlc.preservation' (t t' : Stlc.Tm) (τ : Stlc.Ty)
    (h : Stlc.HasType ∅ t τ) (hs : Stlc.Step t t') : Stlc.HasType ∅ t' τ := by sorry

/-!
### STLC의 진행성

진행성 정리의 증명을 보자. 각 경우에 어떤 단계를 밟는지 모두 적은 것이다.
-/

theorem PreservationProgressStlc.progress (t : Stlc.Tm) (τ : Stlc.Ty) (h : Stlc.HasType ∅ t τ) :
    t.IsValue ∨ ∃ t', Stlc.Step t t' := by
  generalize hΓ : (∅ : Stlc.Context) = Γ at h
  induction h with
  | var _ _ _ h =>
    subst hΓ
    cases h
  | abs | tru | fls =>
    left
    constructor
  | app _ _ _ t₁ t₂ h₁ h₂ ih₁ ih₂ =>
    subst hΓ
    right
    cases ih₁ rfl with
    | inl v₁ =>
      cases ih₂ rfl with
      | inl v₂ =>
        obtain ⟨x, u, rfl⟩ := Stlc.canonical_forms_fun _ h₁ v₁
        exact ⟨_, .appAbs _ _ _ _ v₂⟩
      | inr s₂ =>
        obtain ⟨t₂', s₂⟩ := s₂
        exact ⟨_, .app2 _ _ _ v₁ s₂⟩
    | inr s₁ =>
      obtain ⟨t₁', s₁⟩ := s₁
      exact ⟨_, .app1 _ _ _ s₁⟩
  | ite _ t₁ t₂ t₃ _ h₁ _ _ ih₁ _ _ =>
    subst hΓ
    right
    cases ih₁ rfl with
    | inl v₁ =>
      obtain rfl | rfl := Stlc.canonical_forms_bool _ h₁ v₁
      · exact ⟨_, .ifTrue _ _⟩
      · exact ⟨_, .ifFalse _ _⟩
    | inr s₁ =>
      obtain ⟨t₁', s₁⟩ := s₁
      exact ⟨_, .ifStep _ _ _ _ s₁⟩

/-!
#### 연습문제: `progress'`

위 증명을 더 간결하게 써 보자. 힌트: 귀납 가정에서 얻은 결과를 `obtain`이나 `rcases`로 분해하고, `<;> try`로
`StlcEval`을 사용하는 탐색을 이어 붙인다. 탐색이 단계를 고르게 하려면 먼저 `Or.inr`와 `Exists.intro`를 적용한다.
풀이는 짧은 줄로 열두 줄쯤 된다.
-/

theorem PreservationProgressStlc.progress' (t : Stlc.Tm) (τ : Stlc.Ty) (h : Stlc.HasType ∅ t τ) :
    t.IsValue ∨ ∃ t', Stlc.Step t t' := by sorry

/-!
### 큰 단계와 작은 단계 의미론

작은 단계 축약 판단과 큰 단계 축약 판단의 관계를 보이는 증명을 살펴보자. `Smallstep` 장의 연습문제인 보조정리
`eval_of_step`을 사용한다.
-/

theorem Semantics.multistep__eval (t v : Tm) (h : IsNormalFormOf Step t v) :
    ∃ n, v = .c n ∧ Eval t n := by
  obtain ⟨hs, hnf⟩ := h
  rw [nf_same_as_value] at hnf
  cases hnf with
  | const n =>
    refine ⟨n, rfl, ?_⟩
    generalize hv : Tm.c n = v at hs
    induction hs with
    | refl =>
      subst hv
      exact Eval.const n
    | step x y z h₁ _ ih =>
      apply eval_of_step x y n h₁
      apply ih
      exact hv

/-!
이 증명을 다듬어 보자. 귀납법을 별개의 보조정리로 분리하면 대개 증명하기 더 쉽다. 그래서 귀납법을 적용할 판단에 관한 중간
결과를 먼저 증명한다.

#### 연습문제: `multistep_eval_ind`

`induction`과 `subst`, 그리고 알맞은 보조정리를 준 `solve_by_elim`으로 다음 결과를 증명하자. 풀이를 짧은 세 줄로 쓸 수
있다.
-/

theorem Semantics.multistep_eval_ind {t v : Tm} (h : Multi Step t v) (n : Nat)
    (hv : Tm.c n = v) : Eval t n := by sorry

/-!
#### 연습문제: `multistep__eval'`

위 보조정리를 이용해 `multistep__eval`의 증명을 간단히 하자. `obtain`, `cases`, 익명 생성자를 사용한다. 풀이를 세 줄로
쓸 수 있다.
-/

theorem Semantics.multistep__eval' (t v : Tm) (h : IsNormalFormOf Step t v) :
    ∃ n, v = .c n ∧ Eval t n := by sorry

/-!
두 증명을 하나로 합치려면 `induction`을 조심해서 써야 한다. 이 전술은 가정의 인덱스가 변수일 것을 요구하며
`Multi Step t (.c n)` 같은 가정은 거부한다.

```
Invalid target: Index in target's type is not a variable (consider using the `cases` tactic instead)
```

해결책은 `multistep__eval`처럼 먼저 `generalize`로 인덱스를 일반화하고 등식을 남겨 두는 것이다.

#### 연습문제: `multistep__eval''`

`multistep_eval_ind`를 호출하지 말고 그 안의 귀납 증명을 직접 넣어 `multistep__eval`을 증명하자. 각 경우에는 자동화를
사용한다. 풀이를 일곱 줄로 쓸 수 있다.
-/

theorem Semantics.multistep__eval'' (t v : Tm) (h : IsNormalFormOf Step t v) :
    ∃ n, v = .c n ∧ Eval t n := by sorry

/-!
### STLCRef의 타입 보존

`References` 장에서는 참조가 있는 STLC의 타입 보존 정리를 증명한다. 그 결과에서 출발하자.
-/

theorem PreservationProgressReferences.preservation {δ : STLCRef.StoreTy} {t t' : STLCRef.Tm}
    {τ : STLCRef.Ty} {ρ ρ' : STLCRef.Store} :
    @STLCRef.preservation_theorem δ t t' τ ρ ρ' := @STLCRef.preservation δ t t' τ ρ ρ'

/-!
이제 더 짧은 증명을 만들어 보자. 대부분의 경우는 두 가지 패턴 중 하나를 따르므로 패턴마다 자동화를 한 번 호출하면 될
것이다. 최적화하기 어려운 것은 `ref`의 경우다. 어려움은 `STLCRef.nth_eq_last`의 명제에서 비롯된다. 이 보조정리는 리스트
`l ++ [x]`의 `l.length` 위치를 조회한다. 위치에 나오는 리스트가 뒤에 원소를 덧붙이는 리스트와 정확히 일치해야 해서
활용하기 어렵다. 실제로는 위치가 `l.length`와 같다고 증명할 수는 있지만 구문적으로 일치하지 않는 수 `n`일 때가 많다.
여기서는 저장소 타입의 길이가 아니라 저장소의 길이가 위치로 나온다.

간단한 해결책이 있다. 변수 `n`을 명시적으로 도입하고 `n = l.length`를 전제로 두는 것이다.
-/

theorem PreservationProgressReferences.nth_eq_last' {α : Type} (l : List α) (x d : α)
    (n : Nat) (h : n = l.length) : (l ++ [x]).getD n d = x := by
  subst n
  induction l with
  | nil => rfl
  | cons a l ih => exact ih

/-!
그러면 이제 `rw`가 성공하므로 `ref`의 경우에 필요한 등식을 쉽게 증명할 수 있다. `grind`가 보조정리를 사용하게 해도 된다.
-/

theorem PreservationProgressReferences.preservation_ref (st : STLCRef.Store)
    (δ : STLCRef.StoreTy) (τ : STLCRef.Ty) (h : δ.length = st.length) :
    STLCRef.Ty.ref τ = .ref ((δ ++ [τ]).getD st.length .unit) := by
  dup 2
  · fail_if_success rw [STLCRef.nth_eq_last]
    rw [PreservationProgressReferences.nth_eq_last' δ τ .unit st.length h.symm]
  · grind [PreservationProgressReferences.nth_eq_last']

/-!
최적화한 타입 보존 증명은 다음과 같다. 저마다 다른 논증이 필요한 네 경우, 곧 함수 호출과 저장소를 다루는 세 연산이 먼저
나온다. 나머지 경우는 한꺼번에 처리한다. 부분항이 한 단계 진행하면 탐색으로 귀납 가정을 구체화한 다음 타입 규칙을
적용하고, 바뀌지 않은 부분항에는 보조정리 `store_weakening`을 쓴다. 그렇지 않으면 저장소 타입이 그대로이므로 타입
규칙만으로 충분하다.

위치의 타입 가정에는 저장소 타입을 조회하는 식이 들어 있어서 `cases`로 분석할 수 없다. 이때는 인덱스를 등식으로 바꾸는 이
강의의 전술 `inversion`을 쓴다.
-/

theorem PreservationProgressReferences.preservation' {δ : STLCRef.StoreTy} {t t' : STLCRef.Tm}
    {τ : STLCRef.Ty} {ρ ρ' : STLCRef.Store} :
    @STLCRef.preservation_theorem δ t t' τ ρ ρ' := by
  intro hTy hSt hEval
  generalize hΓ : (∅ : STLCRef.Context) = Γ at hTy
  induction hTy generalizing t' <;> subst hΓ <;> cases hEval
  case app.appAbs h₁ _ _ _ =>
    cases h₁
    exact ⟨δ, STLCRef.extends_refl δ,
      by solve_by_elim [STLCRef.substitution_preserves_typing], hSt⟩
  case ref_.refValue τ₁ h _ _ =>
    refine ⟨δ.concat τ₁, ?_, ?_, STLCRef.store_well_typed_app hSt h⟩
    · simp [STLCRef.extends_app]
    · rw [List.concat_eq_append,
        PreservationProgressReferences.preservation_ref ρ δ τ₁ hSt.1]
      apply STLCRef.HasType.loc_
      simp [hSt.1]
  case deref.derefLoc l h hl _ =>
    refine ⟨δ, STLCRef.extends_refl δ, ?_, hSt⟩
    inversion h
    exact hSt.2 l hl
  case assign.assign h₂ l h₁ hv hl _ _ =>
    refine ⟨δ, STLCRef.extends_refl δ, .unit, ?_⟩
    inversion h₁
    exact STLCRef.assign_pres_store_typing hl hSt h₂
  all_goals first
    | obtain ⟨δ', hExt, hTy', hSt'⟩ :
          ∃ δ', STLCRef.Extends δ' δ ∧ _ ∧ STLCRef.StoreWellTyped δ' ρ' := by solve_by_elim
      exact ⟨δ', hExt, by constructor <;> solve_by_elim [STLCRef.store_weakening], hSt'⟩
    | exact ⟨δ, STLCRef.extends_refl δ, by (solve_by_elim using StlcRefTyping), hSt⟩

/-!
### STLCRef의 진행성

STLCRef의 진행성 정리에는 경우가 많지만 모두 같은 틀을 따른다. 부분항에 귀납 가정을 쓴다. 부분항이 한 단계 진행하면 전체
항도 진행하고, 부분항이 값이면 타입이 그 형태를 정한다. 전술 묶음이 이렇게 자주 반복되면 전술로 정의할 만하다.
`take_step`은 논리합의 오른쪽을 고르고, 단계의 결과를 비워 둔 채 주어진 축약 규칙 집합으로 탐색한다.
-/

local macro "take_step" " using " rules:ident : tactic =>
  `(tactic| (apply Or.inr; apply Exists.intro; apply Exists.intro; solve_by_elim using $rules))

theorem PreservationProgressReferences.progress : ∀ (δ : STLCRef.StoreTy) (t : STLCRef.Tm)
    (τ : STLCRef.Ty) (ρ : STLCRef.Store), STLCRef.HasType δ ∅ t τ → STLCRef.StoreWellTyped δ ρ →
    t.IsValue ∨ ∃ t' ρ', STLCRef.Step (t, ρ) (t', ρ') := by
  intro δ t τ ρ hTy hSt
  have hLen := hSt.1
  generalize hΓ : (∅ : STLCRef.Context) = Γ at hTy
  induction hTy <;> subst hΓ <;> try solve_by_elim using StlcRefEval
  case var h => cases h
  case app h₁ _ ih₁ ih₂ =>
    obtain v₁ | ⟨_, _, _⟩ := ih₁ rfl <;> try take_step using StlcRefEval
    obtain v₂ | ⟨_, _, _⟩ := ih₂ rfl <;> try take_step using StlcRefEval
    cases v₁ <;> cases h₁
    take_step using StlcRefEval
  case succ h ih | pred h ih =>
    obtain v | ⟨_, _, _⟩ := ih rfl <;> try take_step using StlcRefEval
    cases v <;> cases h
    take_step using StlcRefEval
  case mult h₁ h₂ ih₁ ih₂ =>
    obtain v₁ | ⟨_, _, _⟩ := ih₁ rfl <;> try take_step using StlcRefEval
    obtain v₂ | ⟨_, _, _⟩ := ih₂ rfl <;> try take_step using StlcRefEval
    cases v₁ <;> cases h₁
    cases v₂ <;> cases h₂
    take_step using StlcRefEval
  case ite0 h₁ _ _ ih₁ _ _ =>
    obtain v₁ | ⟨_, _, _⟩ := ih₁ rfl <;> try take_step using StlcRefEval
    cases v₁ <;> cases h₁
    case nat.const n => cases n <;> take_step using StlcRefEval
  case ref_ ih =>
    obtain v | ⟨_, _, _⟩ := ih rfl <;> take_step using StlcRefEval
  case deref h ih =>
    obtain v | ⟨_, _, _⟩ := ih rfl <;> try take_step using StlcRefEval
    cases v <;> inversion h
    exact .inr ⟨_, _, .derefLoc (by omega)⟩
  case assign h₁ _ ih₁ ih₂ =>
    obtain v₁ | ⟨_, _, _⟩ := ih₁ rfl <;> try take_step using StlcRefEval
    obtain v₂ | ⟨_, _, _⟩ := ih₂ rfl <;> try take_step using StlcRefEval
    cases v₁ <;> inversion h₁
    exact .inr ⟨_, _, .assign v₂ (by omega)⟩

/-!
### 부분 타입

부분 타입이 있는 타입 체계에서 추상화의 타입 판단에 관한 역전 보조정리를 보자. 각 단계는 보조정리를 적용하고 결과의 각
부분에 이름을 붙인다.
-/

theorem SubtypingInversion.abs_arrow {x : String} {t : StlcSub.Tm} {σ τ₁ τ₂ : StlcSub.Ty}
    (h : StlcSub.HasType ∅ (.abs x σ t) (.arrow τ₁ τ₂)) :
    StlcSub.Subtype τ₁ σ ∧ StlcSub.HasType (PartialMap.update ∅ x σ) t τ₂ := by
  have k := StlcSub.typing_inversion_abs h
  obtain ⟨σ₂, hs, ht⟩ := k
  have i := StlcSub.sub_inversion_arrow hs
  obtain ⟨υ₁, υ₂, heq, h₁, h₂⟩ := i
  cases heq
  constructor
  · exact h₁
  · exact StlcSub.HasType.sub _ _ _ _ ht h₂

/-!
#### 연습문제: `abs_arrow'`

증명 스크립트를 최적화하자. 특히 `have`와 `obtain`의 쌍을 각각 `obtain` 하나로 바꾸고, 등식을 패턴 안에서 없애면 유용하다.
풀이를 세 줄로 쓸 수 있다.
-/

theorem SubtypingInversion.abs_arrow' {x : String} {t : StlcSub.Tm} {σ τ₁ τ₂ : StlcSub.Ty}
    (h : StlcSub.HasType ∅ (.abs x σ t) (.arrow τ₁ τ₂)) :
    StlcSub.Subtype τ₁ σ ∧ StlcSub.HasType (PartialMap.update ∅ x σ) t τ₂ := by sorry

/-!
## 증명 탐색 심화

### 탐색에 알맞은 보조정리 작성하기

`solve_by_elim`은 깊이 우선으로 탐색하므로 짧은 증명이 있어도 깊이를 늘리면 지수적으로 느려질 수 있다. 실용적인 속도를
내려면 대개 기본값보다 훨씬 큰 깊이는 피하는 편이 좋다. 적용 가능한 보조정리의 수도 줄이고, 메타변수를 알맞게 정해 주는
가정을 앞에 두자.

마지막 사항을 다음 예제로 살펴보자. 0이 아닌 어떤 `m`에 대해 `P m`이 성립하면 모든 `n`에 대해 `P n`이 성립한다. 목표는
`P 5`에서 `P 1`이 따라옴을 보이는 것이다. 두 명제는 `step`의 전제 순서만 다르다. 후속자는 0이 아니라는 사실을 보조정리로
준다.
-/

theorem order_matters_1 (P : Nat → Prop) (step : ∀ n m, P m → m ≠ 0 → P n) (h : P 5) :
    P 1 := by
  fail_if_success solve_by_elim
  solve_by_elim [Nat.succ_ne_zero]

theorem order_matters_2 (P : Nat → Prop) (step : ∀ n m, m ≠ 0 → P m → P n) (h : P 5) :
    P 1 := by
  fail_if_success solve_by_elim
  solve_by_elim [Nat.succ_ne_zero]

/-!
되추적 덕분에 둘 다 성공하지만 드는 노력은 다르다. 차이를 보기 위해 문맥에 `1 ≠ 0`, `2 ≠ 0`, `3 ≠ 0`, `5 ≠ 0`이 있다고
하고, 다음 탐색의 추적 결과에서 `trying to apply` 줄을 세어 보자. 전제가 `order_matters_1`의 순서이면 깊이가 4든 5든
9줄이다. 여기 보인 `order_matters_2`의 순서이면 깊이 4에서 45줄, 깊이 5에서 135줄이다.
-/

set_option linter.unusedVariables false in
example (P : Nat → Prop) (step : ∀ n m, m ≠ 0 → P m → P n)
    (n1 : 1 ≠ 0) (n2 : 2 ≠ 0) (n3 : 3 ≠ 0) (n5 : 5 ≠ 0) (h : P 5) : P 1 := by
  solve_by_elim (maxDepth := 4) -exfalso -constructor only [h, step, n1, n2, n3, n5]

/-!
`P m`이 성립하는 `m`을 추측한 뒤 `m ≠ 0`을 확인하는 방식은 잘 작동한다. `P m`을 만족하는 `m`이 적기 때문이다. 반대로
`m ≠ 0`인 `m`을 추측한 뒤 `P m`을 확인하는 방식은 잘 되지 않는다. `m ≠ 0`은 만족하지만 `P m`은 만족하지 않는 값이 많기
때문이다. 그런 값마다 하위 트리 전체를 탐색한 다음에야 되돌아온다.

### 증명 탐색 중 정의 펼치기

형식화에서 중간 정의는 명제를 간결하고 읽기 쉽게 만들므로 권장된다. 하지만 증명 자동화를 조금 어렵게 만들 수도 있다. 탐색
전술은 언제 정의를 펼쳐야 하는지 쉽게 알 수 없기 때문이다. 탐색 전에 모든 정의를 펼치는 단순한 전략은 큰 증명에 적합하지
않다.

정의를 다루는 방식을 보기 위해 `P`를 자연수의 성질로 두고, 3 이하인 모든 `x`에 대해 `P x`가 성립한다는 명제를
`myFact P`로 정의하자.
-/

def myFact (P : Nat → Prop) := ∀ x, x ≤ 3 → P x

/-!
모든 `x`에 대해 `P x`라는 가정으로부터 `myFact P`를 증명하는 일은 자명해 보인다. `solve_by_elim`은 이를 해낸다. `apply`와
`intro`는 계산하면서 타입을 비교하므로 필요하면 보통의 정의를 펼치기 때문이다. 반면 `simp_all`과 `grind`는 `myFact`를
모르는 기호로 취급하므로 이름을 알려 주어야 한다.
-/

theorem demo_hint_unfold_goal_1 (P : Nat → Prop) (h : ∀ x, P x) : myFact P := by
  dup 3
  · solve_by_elim
  · fail_if_success simp_all
    simp_all [myFact]
  · fail_if_success grind
    grind [myFact]

/-!
정의를 자동으로 펼치게 하려면 속성을 붙인다. `simp`와 `simp_all`에는 `@[simp]`, `grind`에는 `@[grind]`다. `local`을 쓰면
속성은 섹션이 끝날 때까지만 유효하다.
-/

section
attribute [local simp, local grind] myFact

theorem demo_hint_unfold_goal_2 (P : Nat → Prop) (h : ∀ x, P x) : myFact P := by
  dup 2
  · simp_all
  · grind

end

/-!
문맥에 있는 정의도 마찬가지다. 예를 들어 `True → myFact P`라는 가정에서 `P 3`을 증명한다고 하자.
-/

theorem demo_hint_unfold_context_1 (P : Nat → Prop) (h : True → myFact P) : P 3 := by
  dup 2
  · solve_by_elim
  · fail_if_success grind
    grind [myFact]

/-!
`solve_by_elim`이 정의를 어디까지 펼칠지는 옵션 `transparency`로 정한다. `.reducible`이면 `abbrev`로 선언한 것처럼
`@[reducible]`이 붙은 정의만 펼치므로 `myFact P`가 함수라는 것을 더 이상 알지 못한다.
-/

theorem demo_hint_unfold_context_2 (P : Nat → Prop) (h : myFact P) : P 3 := by
  fail_if_success solve_by_elim (transparency := .reducible)
  solve_by_elim

/-!
### 모순을 이용하는 증명의 자동화

모순은 여러 방식으로 쓸 수 있다. 아래 보조정리는 차례로 3 이하인 수는 3보다 크지 않다는 것, 3보다 큰 수는 3 이하가
아니라는 것, 두 사실이 함께 성립하면 `False`가 따라온다는 것을 말한다. 셋은 모두 동치다. `¬ P`의 정의가 `P → False`이므로
앞의 두 명제는 전제의 순서를 빼면 세 번째 명제와 같다.
-/

theorem le_not_gt (x : Nat) (h : x ≤ 3) : ¬ x > 3 := by omega

theorem gt_not_le (x : Nat) (h : x > 3) : ¬ x ≤ 3 := by omega

theorem le_gt_false (x : Nat) (h : x ≤ 3) (j : x > 3) : False := by omega

/-!
이들을 이용해 `∃ x, x ≤ 3 ∧ x > 3`이 모순임을 증명할 수 있는지 보자. 탐색은 가정을 열지 않으므로 먼저 직접 열어야 한다.
그다음에는 세 보조정리 모두 힌트로 쓸 수 있다. `solve_by_elim`이 부정의 정의를 꿰뚫어 보기 때문이다.
-/

theorem demo_auto_absurd_1 (h : ∃ x : Nat, x ≤ 3 ∧ x > 3) : False := by
  fail_if_success solve_by_elim [le_not_gt]
  unpack
  dup 3
  · solve_by_elim [le_not_gt]
  · solve_by_elim [gt_not_le]
  · solve_by_elim [le_gt_false]

/-!
이 예제의 모순은 산술에 관한 것이므로 판정 절차를 쓰면 보조정리가 전혀 필요 없다.
-/

theorem demo_auto_absurd_2 (h : ∃ x : Nat, x ≤ 3 ∧ x > 3) : False := by
  dup 2
  · omega
  · grind

/-!
결론이 `False`인 보조정리를 힌트 집합에 추가할 때는 주의해야 한다. 탐색이 목표 `False`에 도달할 때마다 알맞은 것을 적용하기
전까지 그런 보조정리를 모두 시도할 수 있기 때문이다. 더구나 `solve_by_elim`은 원래 목표를 증명하지 못하면 `False`로
넘어가므로 이 목표에 자주 도달한다. 지역적으로는 매우 유용하지만 전역 집합으로 늘려 가기에는 적합하지 않다. 실제로는 모순을
얻는 데 쓸 보조정리의 이름을 지정하는 것이 합리적이다.

보조정리를 직접 적용할 때는 전제를 푸는 방법이 중요하다. 아래의 첫 시도에서는 `?x ≤ 3`을 반사성으로 풀어 `?x`가 `3`이 되고
만다. 그러면 남는 목표 `3 > 3`은 증명할 수 없다. 두 번째 증명은 전제를 가정으로 푼다. 세 번째는 모두 탐색에 맡긴다.
-/

theorem demo_false (x : Nat) (le : x ≤ 3) (gt : x > 3) : (4 : Nat) = 5 := by
  -- 실패하는 시도
  fail_if_success
    exfalso
    apply le_gt_false
    · apply Nat.le_refl
    · assumption
  dup 3
  -- 올바른 증명
  · exfalso
    apply le_gt_false <;> assumption
  -- 보조정리 `le_not_gt`를 써도 된다.
  · exfalso
    apply le_not_gt <;> assumption
  -- 탐색은 스스로 `False`로 넘어간다.
  · solve_by_elim [le_gt_false]

/-!
### 추이성 보조정리의 자동화

탐색을 크게 늦추므로 힌트로 추가하면 안 되는 보조정리도 있다. 추이성 정리가 대표적이다. 부분 타입 관계처럼 반사적이고
추이적인 관계 `sub`를 생각하자. 반사성은 일반적으로 좋은 힌트지만 추이성은 보통 그렇지 않다. 이유를 알아보기 위해 임의의
`a`와 `b`에 대한 목표 `sub a b`를 보자. 이 두 보조정리만으로는 도저히 증명할 수 없는 목표다.
-/

set_option linter.unusedVariables false in
-- 가정 `given`은 탐색이 실패한 뒤 마지막에 목표를 닫는 데만 쓴다.
theorem transitivity_bad_hint_1 {α : Type} (sub : α → α → Prop)
    (refl : ∀ x, sub x x) (trans : ∀ {a b c}, sub a b → sub b c → sub a c)
    (a b : α) (given : sub a b) : sub a b := by
  fail_if_success solve_by_elim (maxDepth := 3) -exfalso only [refl, trans]
  fail_if_success solve_by_elim (maxDepth := 7) -exfalso only [refl, trans]
  exact given

/-!
탐색은 실패하지만, 두 보조정리의 모든 조합을 시도한 다음에야 실패한다. 추적 결과에서 `trying to apply` 줄을 세면 다음과
같다.

| `maxDepth` | 2 | 3 | 4 | 5 | 6 | 7 |
| --- | --- | --- | --- | --- | --- | --- |
| 시도 | 4 | 8 | 14 | 26 | 46 | 86 |

과정은 이렇다. `sub a b`에 반사성이 적용되지 않으므로 탐색은 추이성을 적용하고, 하위 목표 `sub a ?m`과 `sub ?m b`가 생긴다.
첫 번째는 반사성으로 쉽게 풀리며 이때 `?m`은 `a`가 된다. 결국 둘째 하위 목표는 출발점과 똑같은 `sub a b`다. 추이성은 `sub`에
관한 모든 목표에 적용할 수 있으므로 대부분 도움이 되지 않는데도 탐색은 계속 적용하려고 한다.

일반적인 우회 방법이 있다. 도움이 될 단서가 있을 때만 추이성을 적용하는 것이다. 목표가 `sub a c`이면 `sub a b` 꼴의 가정이
있을 것을 요구한다. `refine trans (by assumption) ?_`에서는 첫 번째 전제를 문맥에서 찾아야 하므로, 그런 가정이 없으면 이
단계는 실패한다. 목표 자체가 가정이 될 때까지 이 단계를 반복한다.

`grind`도 비슷하게 동작한다. 중간점을 추측하지 않고, 서로 이어지는 두 사실 `sub a b`와 `sub b c`를 알 때만 추이성
보조정리를 구체화한다.
-/

theorem transitivity_workaround_1 {α : Type} (sub : α → α → Prop)
    (trans : ∀ {a b c}, sub a b → sub b c → sub a c) {a b c d : α}
    (ab : sub a b) (bc : sub b c) (cd : sub c d) : sub a d := by
  dup 2
  · repeat first | assumption | refine trans (by assumption) ?_
  · grind

/-!
우회 방법에서는 복잡도가 폭발하지 않는지도 확인해야 한다. 출발점이 될 사실이 없으면 단서를 요구하는 단계는 즉시 실패한다.
-/

set_option linter.unusedVariables false in
example {α : Type} (sub : α → α → Prop)
    (trans : ∀ {a b c}, sub a b → sub b c → sub a c) (a b c d : α) (cd : sub c d) :
    sub a b ∨ sub c d := by
  fail_if_success
    left
    refine trans (by assumption) ?_
  right
  exact cd

/-!
물론 이런 가정에서는 어떤 전술로도 `sub a b`를 증명할 수 없다. 임의의 두 원소가 관계에 있다는 것은 일반적으로 따라 나오지 않는다. 반사적이고
추이적인 관계인 자연수의 등호가 반례다.
-/

theorem transitivity_workaround_2 : ¬ (∀ a b : Nat, a = b) := by
  intro allEqual
  have impossible : (0 : Nat) = 1 := allEqual 0 1
  cases impossible

/-!
## 판정 절차

판정 절차는 특정한 꼴의 명제를 해결한다. 이 절에서는 부등식이 있는 선형 산술을 다루는 `omega`와, `grind` 안에 있는 두 가지
기능, 곧 다항식 사이의 등식을 다루는 기능과 등식으로 추론하는 기능을 설명한다. 가장 단순한 판정 절차는 계산할 수 있는
명제를 직접 계산하는 `decide`다.
-/

example : ∀ n < 5, n * n < 20 := by decide

/-!
### omega 전술

`omega`는 자연수와 정수를 다루며 덧셈, 뺄셈, 상수를 곱하거나 상수로 나누는 연산, 등식, 부등식을 지원한다. 예를 보자. 두
자연수 `x`와 `y`에 대해 `y`가 4 이하이고 `x + x + 1`이 `y` 이하이며 `x`가 0이 아니라고 하자. 그러면 `x`는 1이어야 한다.
-/

theorem lia_demo_1 (x y : Nat) (h : y ≤ 4) (i : x+x+1 ≤ y) (j : x ≠ 0) :
    x = 1 := by omega

/-!
또 다른 예로 `z`가 `x`와 `y`의 평균이고 `x`와 `y`의 차이가 4 이하이면 `x`와 `z`의 차이는 2 이하이다.
-/

theorem lia_demo_2 (x y z : Nat) (h : x+y = z+z) (i : x-y ≤ 4) :
    x-z ≤ 2 := by omega

/-!
문맥의 산술적 사실들이 모순이면 `omega`로 `False`를 증명할 수 있다. 아래에서는 `x`와 `y`에 대한 두 조건을 동시에 만족시킬 수
없다.
-/

theorem lia_demo_3 (x y : Nat) (h : x+5 ≤ y) (i : y-x < 3) : False := by omega

/-!
목표가 산술식이 아니어도 된다. 다른 명제이면 `omega`는 목표를 무시하고 문맥에서 모순을 찾는다.
-/

theorem lia_demo_4 (x y : Nat) (P : Prop) (h : x+5 ≤ y) (i : y-x < 3) : P := by omega

/-!
일반적인 곱셈은 지원하지 않는다. `omega`는 두 변수의 곱을 하나의 미지수로 취급하고 그 이상은 알지 못한다.
-/

example (x : Nat) (h : x * x < 10) : x * x < 11 := by omega

example (x y : Nat) : x * y = y * x := by
  fail_if_success omega
  exact Nat.mul_comm x y

/-!
### 환의 등식

`grind`의 환 풀이기는 `omega`와 달리 곱셈을 지원한다. 정수처럼 가환환의 법칙에서 따라오는 등식을 증명한다.
-/

theorem ring_demo (x y z : Int) : x * (y + z) - z * 3 * x = x * y - 2 * x * z := by
  fail_if_success omega
  grind

/-!
곱 사이의 부등식에는 별로 도움이 되지 않는다. 그럴 때는 `exact?` 등으로 보조정리를 찾는다.
-/

example (x y : Nat) (h : 0 < x) (i : 0 < y) : 0 < x * y := by
  fail_if_success omega
  fail_if_success grind
  exact Nat.mul_pos h i

/-!
### 합동성

`grind`는 문맥의 등식을 활용해 목표를 증명하는 데 필요한 다시 쓰기를 자동으로 수행한다. 어떤 항들이 같은지 기록하고, 인자가
같으면 결과도 같다는 것을 안다. `x`가 변수인 `x = e` 꼴의 등식만 처리하는 `subst`보다 강하다.
-/

theorem congruence_demo_1 (f : Nat → Nat → Nat) (g h : Nat → Nat) (x y z : Nat)
    (hz : f (g x) (g y) = z) (hx : 2 = g x) (hy : g y = h z) : f 2 (h z) = z := by
  grind

/-!
게다가 `∀ a, g a = h a` 같은 전칭 양화된 등식도 활용할 수 있다.
-/

theorem congruence_demo_2 (f : Nat → Nat → Nat) (g h : Nat → Nat) (x y z : Nat)
    (hg : ∀ a, g a = h a) (hz : f (g x) (g y) = z) (hx : g x = 2) : f 2 (h y) = z := by
  grind

/-!
다음은 이 기능이 특히 유용한 예다.
-/

theorem congruence_demo_4 (f g : Nat → Nat) (h : ∀ a, f a = g a) :
    f (g (g 2)) = g (f (f 2)) := by grind

/-!
문맥에서 따라오는 등식이 문맥에 있는 비동등 가정과 충돌하면 모순도 증명한다.
-/

theorem congruence_demo_3 (f g h : Nat → Nat) (x : Nat) (hf : ∀ a, f a = h a)
    (he : g x = f x) (hne : g x ≠ h x) : False := by grind

/-!
## 요약

사용할 수 있는 주요 자동화 전술을 정리해 보자.

  - `solve_by_elim`은 가정, 보조정리, `rfl`을 되추적하면서 자동으로 적용한다. 메타변수는 정하지만 문맥을 분해하거나 다시
    쓰지는 않는다. `apply_rules`는 같은 일을 되추적 없이 한다.
  - `show_term`과 `set_option trace.Meta.Tactic.solveByElim true`로 증명 탐색 과정을 자세히 볼 수 있고, `simp?`,
    `simp_all?`, `grind?`는 사용한 보조정리를 알려 준다.
  - `simp_all`은 목표와 문맥을 서로 이용해 단순화한다.
  - `grind`는 논리곱, 논리합, 존재 명제를 분해하고, 등식으로 추론하고, 보조정리를 구체화한다. 논리합을 많이 나누면 느려질
    수 있다.
  - `omega`는 등식과 부등식이 있는 산술 목표를 증명하지만 일반적인 곱셈은 지원하지 않는다.
  - `grind`는 곱셈이 있는 등식도 증명한다.
  - `decide`는 계산할 수 있는 명제를 계산한다.

자동화를 설정할 때는 다음 원칙을 참고하자.

  - 자동화에는 균형이 필요하다. 너무 적으면 수정에 쉽게 깨지는 증명이 되고, 너무 많으면 일단 깨진 증명을 고치기가 매우
    어렵다.
  - 보조정리가 목표 지향적이지 않으면, 곧 일부 변수가 결론에 나오지 않으면, 앞쪽 전제를 증명하는 과정에서 그 변수들의 값이
    올바르게 정해질 가능성이 커지도록 전제 순서를 잡는다.
  - 결론이 `False`인 보조정리는 지역 힌트로만 추가한다.
  - 추이성 보조정리는 단서 없이 거꾸로 탐색하는 전술에 주지 않는다. 문맥에 전제가 있을 때만 적용하거나 `grind`에 맡긴다.
  - 정의는 대개 이름을 적거나 속성을 붙여 `simp_all`과 `grind`에 알려 주어야 한다.

증명 자동화의 묘미를 익히려면 시간과 노력이 들지만 그 효과도 금세 체감할 수 있다.
-/

end PLF.UseAuto
