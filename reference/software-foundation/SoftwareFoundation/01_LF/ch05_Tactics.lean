import SoftwareFoundation.«01_LF».ch02_Induction
import SoftwareFoundation.«01_LF».ch04_Poly

/-!
# 기본 전술 더 살펴보기

이 장에서는 함수형 프로그램의 성질을 더 폭넓게 증명할 수 있도록 몇 가지 증명 전략과 전술을 익힌다.

다음 내용을 살펴본다.

  - 전방 추론과 후방 추론에서 보조정리를 사용하는 방법
  - 데이터 생성자의 성질, 특히 각 생성자가 단사이고 서로 다른 생성자가 만든 값은 겹치지 않는다는
    사실을 이용하는 방법
  - 귀납 가설을 강화하는 방법과 강화가 필요한 경우
  - 경우 분석을 이용한 추론을 더 자세히 다루는 방법
-/

namespace LF.Tactics

open LF.Basics (even odd eqb leb)
open LF.Poly (rev app map filter combine split nthError length)

/-!
## `apply` 전술

증명할 목표가 문맥에 있는 가정이나 앞서 증명한 보조정리와 정확히 일치할 때가 자주 있다.

다음 정리는 앞에서 여러 번 했듯이 `rw [h]`로 마쳐도 된다. `apply`를 쓰면 가정을 그대로 건네 한
단계로 끝낼 수 있다.
-/

theorem silly1 (n m : Nat) (h : n = m) : n = m := by
  apply h

/-!
여기처럼 가정 자체가 증명의 전부라면 `exact h`도 같은 일을 한다. 다만 `exact`는 반드시 목표를 끝내야
하고, `apply`는 증명할 것을 남길 수 있다.

`apply`는 조건이 붙은 가정이나 보조정리에도 쓸 수 있다. 적용할 명제가 함의라면 그 전제들이 새로 증명할
하위 목표가 된다.
-/

theorem silly2 (n m o p : Nat) (h : n = m) (f : n = m → [n, o] = [m, p]) :
    [n, o] = [m, p] := by
  apply f
  -- ⊢ n = m
  apply h

/-!
함의의 증명은 증명을 받아 증명을 내놓는 함수다. 그래서 `exact f h`처럼 함수를 적용해 이 정리의 증명을
바로 만들 수도 있다. 위의 전술 증명은 같은 항을 바깥쪽부터 만들어 간다.

보통 `apply h`에서 명제 `h`는 `∀`로 시작하며, 여기에 전칭 양화된 변수가 도입된다.

Lean은 현재 목표를 `h`의 결론에 맞추면서 이 변수들에 알맞은 값을 찾는다. 다음 증명에서 `apply f`를
실행하면 `f`의 전칭 변수 `q`에는 `n`이, `r`에는 `m`이 들어간다.
-/

theorem silly2a (n m : Nat) (h : (n, n) = (m, m))
    (f : ∀ q r : Nat, (q, q) = (r, r) → [q] = [r]) : [n] = [m] := by
  apply f
  -- ⊢ (n, n) = (m, m)
  apply h

/-!
#### 연습문제: 별 2개, 표준, 선택 (silly_ex)

`apply`만 사용해 다음 증명을 완성한다.
-/

theorem silly_ex (p : Nat)
    (h1 : ∀ n, even n = true → even (n + 1) = false)
    (h2 : ∀ n, even n = false → odd n = true)
    (h3 : even p = true) : odd (p + 1) = true := by
  sorry

/-!
`apply`를 쓰려면 적용할 명제의 결론이 목표와 일치해야 한다. 계산한 뒤 일치해도 된다. 예를 들어 등식의
좌변과 우변이 뒤바뀌어 있으면 `apply`가 실패한다.

다음 증명에서는 `apply`를 바로 쓸 수 없다. `fail_if_success apply h`가 이를 확인해 준다. 먼저 `symm`으로
목표에 있는 등식의 좌변과 우변을 맞바꾸면 된다.
-/

theorem silly3 (n m : Nat) (h : n = m) : m = n := by
  fail_if_success apply h
  symm
  -- ⊢ n = m
  apply h

/-!
목표를 바꾸는 대신 가정을 뒤집어도 된다. `Eq.symm h`를 줄여 쓴 `h.symm`은 `m = n`의 증명이므로
`exact h.symm`으로도 끝난다.

#### 연습문제: 별 2개, 표준 (apply_exercise1)

`apply`로 문맥의 가정뿐 아니라 앞서 정의한 정리도 적용할 수 있다. `Poly` 장에서 `rev`에 관한 정리를
찾아 활용하면 비교적 짧게 풀 수 있다. `induction`은 필요하지 않다.

힌트: 정리를 찾으려면 필요한 사실을 `example`로 적고 증명 자리에 전술 `exact?`를 써 본다. 그 사실을
증명하는 정리를 찾으면 Lean이 `Try this:`라는 말과 함께 `exact ...` 꼴의 증명을 제안한다. `Poly`의 정리는
`LF.Poly.app_assoc`처럼 전체 이름으로 쓴다.
-/

theorem rev_exercise1 (l l' : List Nat) (h : l = rev l') : l' = rev l := by
  sorry

/-!
다음 문제를 풀기 전에 두 전술을 나란히 놓고 보자. `rw [h]`는 목표 안에서 `h`의 왼쪽을 오른쪽으로 바꾼다.
`apply f`는 `f`의 결론을 목표와 맞춘 뒤 그 전제를 새 목표로 만든다.
-/

example {α : Type} (x y : α) (h : x = y) (P : α → Prop) (hy : P y) : P x := by
  rw [h]
  exact hy

example (P Q : Prop) (f : P → Q) (hp : P) : Q := by
  apply f
  exact hp

/-!
#### 연습문제: 별 1개, 표준, 선택 (apply_rewrite)

`apply`와 `rw`의 차이를 간략히 설명한다. 두 전술을 모두 유용하게 쓸 수 있는 상황은 언제인가?
-/

-- 여기에 작성한다.

/-!
## 인수를 지정해 적용하기

다음 간단한 예에서는 등식 두 개를 연달아 써서 `[a, b]`에서 `[e, f]`로 간다.
-/

theorem trans_eq_example (a b c d e f : Nat) (h : [a, b] = [c, d]) (k : [c, d] = [e, f]) :
    [a, b] = [e, f] := by
  rw [h]
  apply k

/-!
자주 쓰는 패턴이므로 등식의 추이성을 보조정리로 한 번 증명해 두면 편하다.
-/

theorem trans_eq {α : Type} (x y z : α) (h : x = y) (k : y = z) : x = z := by
  rw [h, k]

/-!
이제 `trans_eq`를 이용해 위 예를 증명할 수 있을 것이다. 여기서 `apply trans_eq`만 실행하면 Lean은
보조정리의 결론과 목표를 맞추어 `α`에는 `List Nat`, `x`에는 `[a, b]`, `z`에는 `[e, f]`를 넣어야 한다는
것을 알아낸다. 그러나 `y`에 넣을 값은 이 과정에서 정해지지 않는다. 이때 Lean은 실패하지 않고 새 목표에
빈자리 `?y`를 남기며, `y`를 고르는 일도 별도의 목표로 내놓는다.

```
case h  ⊢ [a, b] = ?y
case k  ⊢ ?y = [e, f]
case y  ⊢ List Nat
```

처음으로 들어맞는 `exact`가 빈자리를 채운다. 하지만 이런 목표는 읽기 어렵고, 엉뚱한 가정을 쓰면 엉뚱한
값이 들어갈 수도 있다. 이름 붙인 인수 `(y := [c, d])`를 덧붙여 값을 직접 지정하는 편이 분명하다.
-/

theorem trans_eq_example' (a b c d e f : Nat) (h : [a, b] = [c, d]) (k : [c, d] = [e, f]) :
    [a, b] = [e, f] := by
  apply trans_eq (y := [c, d])
  · apply h
  · apply k

/-!
이름 `y`를 꼭 써야 하는 것은 아니다. `x`, `y`, `z`는 평범한 명시적 인수이므로 순서대로 주어도 된다.
Lean이 알아낼 수 있는 인수는 `_`로 비워 `apply trans_eq _ [c, d]`라고 쓴다.

Lean 라이브러리에도 추이성이 `Eq.trans`로 들어 있고, 보통 `h.trans k`로 쓴다. 등식을 여러 개 이어 갈
때는 `trans_eq`를 적용하는 것과 같은 역할을 하는 전용 문법 `calc`가 있다. 이름 붙인 인수처럼 중간에 둘
값을 직접 적고, 단계마다 뒤에 그 증명을 쓴다. `_`는 바로 앞 단계의 우변을 가리킨다.
-/

theorem trans_eq_example'' (a b c d e f : Nat) (h : [a, b] = [c, d]) (k : [c, d] = [e, f]) :
    [a, b] = [e, f] := by
  calc
    [a, b] = [c, d] := h
    _ = [e, f] := k

/-!
#### 연습문제: 별 3개, 표준, 선택 (trans_eq_exercise)
-/

def minustwo (n : Nat) : Nat := n - 2

theorem trans_eq_exercise (n m o p : Nat) (h1 : m = minustwo o) (h2 : n + p = m) :
    n + p = minustwo o := by
  sorry

/-!
## `injection`과 `contradiction` 전술

자연수의 정의를 떠올려 보자.

```
inductive Nat where
  | zero
  | succ (n : Nat)
```

정의를 보면 모든 자연수는 생성자 `zero`이거나 다른 자연수에 생성자 `succ`를 적용한 꼴이다. 이 정의에는
두 가지 사실이 더 들어 있다.

  - 생성자 `succ`는 단사 함수, 즉 일대일 함수다. 따라서 `n + 1 = m + 1`이면 `n = m`이다.
  - 생성자 `zero`와 `succ`가 만드는 값은 겹치지 않는다. 어떤 `n`에 대해서도 `0`과 `n + 1`은 같지 않다.

귀납적으로 정의한 데이터 타입에는 모두 비슷한 원리가 적용된다. 각 생성자는 단사이고 서로 다른 생성자로
만든 값은 결코 같지 않다. 리스트에서는 `cons`가 단사이며 빈 리스트 `nil`은 어떤 비어 있지 않은
리스트와도 다르다. 불리언에서도 `true`와 `false`는 다르다. (둘은 인수를 받지 않으므로 단사성은 따질
것이 없다.) 다른 귀납 타입도 마찬가지다.

`n + 1`을 `n`으로, `0`을 `0`으로 보내는 라이브러리 함수 `Nat.pred`를 사용하면 `succ`의 단사성을 증명할
수 있다.
-/

theorem S_injective (n m : Nat) (h : n + 1 = m + 1) : n = m := by
  have h2 : n = Nat.pred (n + 1) := rfl
  rw [h2, h]
  -- ⊢ (m + 1).pred = m
  rfl

/-!
앞에서 보았듯 `have`는 주어진 명제를 가정으로 문맥에 추가한다. 단, 그 명제의 증명을 함께 주어야 한다.

생성자를 한 번 적용한 결과를 되돌리는 함수, 즉 `pred`에 해당하는 함수를 작성하면 어느 생성자에나 이
증명 방법을 적용할 수 있다.

더 간편하게는 생성자의 단사성을 이용하는 전술 `injection`을 쓰면 된다. 위 정리를 `injection`으로 다시
증명해 보자.
-/

theorem S_injective' (n m : Nat) : Nat.succ n = Nat.succ m → n = m := by
  intro h
  injection h

/-!
`h`가 같은 생성자를 적용한 두 값의 등식일 때 `injection h`는 생성자의 인수마다 등식을 하나씩 만들고
문맥에서 `h`를 없앤다. 이 예에서는 `n = m`이 생긴다. 그런 다음 목표가 가정 중에 있는지 확인하므로
여기서는 더 할 일이 남지 않는다. 새 등식을 뒤에서 써야 한다면 `injection h with h1 h2`처럼 이름을 붙인다.

Lean은 생성자마다 단사성을 나타내는 정리도 만들어 둔다. `Nat.succ.inj`, `List.cons.inj` 등이 그것이다.
따라서 `Nat.succ.inj h`도 같은 사실의 증명이다.

다음 예에서는 `injection`으로 여러 등식을 이끌어 낸다. `injection`은 한 번에 생성자를 한 겹만 벗긴다.
`[n, m] = [o, o]`는 `n :: [m] = o :: [o]`이므로 첫 번째에서 `n = o`와 `[m] = [o]`를 얻고, 한 번 더 써야
`m = o`를 얻는다. 두 번째에는 쓸모없는 등식 `[] = []`도 생기므로 이름을 붙이지 않았다.
-/

theorem injection_ex1 (n m o : Nat) (h : [n,m] = [o,o]) : n = m := by
  injection h with h1 h2
  -- h1 : n = o
  -- h2 : [m] = [o]
  injection h2 with h3
  -- h3 : m = o
  rw [h1, h3]

/-!
전술 `injections`는 할 수 있는 데까지 모든 가정에 이 과정을 되풀이한다. `simp at h`를 쓰면 `h`가 한 번에
`n = o ∧ m = o`로 바뀐다.

#### 연습문제: 별 3개, 표준 (injection_ex3)
-/

theorem injection_ex3 {α : Type} (x y z : α) (l j : List α)
    (h1 : x :: y :: l = z :: j) (h2 : j = z :: l) : x = y := by
  sorry

/-!
생성자의 단사성을 살펴보았다. 서로 다른 생성자가 만든 값이 겹치지 않는다는 성질은 어떻게 쓸까?

첫 생성자가 서로 다른 두 항은 같을 수 없다. `zero`와 `succ`, `true`와 `false`가 그 예다. 따라서 그런 두
항이 같다고 가정한 문맥에서는 가정 자체가 말이 되지 않으므로 어떤 결론이든 이끌어 낼 수 있다.

`Basics`에서 만난 `contradiction`이 이 원리를 이용한다. 서로 다른 생성자로 만든 두 값이 같다는
가정(예를 들어 `false = true`)이 문맥에 있으면 현재 목표를 곧바로 해결한다. 어느 가정을 쓸지 알려 줄
필요도 없다. 몇 가지 예를 보자.
-/

theorem discriminate_ex1 (n m : Nat) (h : false = true) : n = m := by contradiction

theorem discriminate_ex2 (n : Nat) (h : Nat.succ n = 0) : 2 + 2 = 5 := by contradiction

/-!
불가능한 가정을 직접 가리키고 싶으면 `cases h`라고 쓴다. 성립할 수 없는 등식의 증명 `h`에 대해 경우를
나누면 살펴볼 경우가 하나도 없기 때문이다. 항으로는 `nomatch h`라고 쓴다.
-/

example (n m : Nat) (h : false = true) : n = m := by cases h
example (n : Nat) (h : Nat.succ n = 0) : 2 + 2 = 5 := nomatch h

/-!
`contradiction`은 계산했을 때 양쪽의 맨 앞에 생성자가 드러나야만 모순을 알아본다. 예를 들어
`h : 1 + n = 0`에서는 값을 모르는 두 번째 인수 `n` 때문에 덧셈이 막힌다. 왼쪽에 생성자가 보이지 않으므로
`contradiction`도 `cases h`도 실패한다. 이럴 때는 `simp at h`나 `omega`를 쓴다.
-/

example (n : Nat) (h : 1 + n = 0) : 2 + 2 = 5 := by
  fail_if_success contradiction
  fail_if_success cases h
  simp at h

/-!
이 예들은 폭발 원리라는 논리 원리의 사례다. 모순되는 가정으로부터는 무엇이든, 심지어 명백히 거짓인
명제도 따라온다.

폭발 원리가 낯설다면 이 증명이 주장하는 바를 살펴보자. 결론 자체가 성립한다고 말하는 것이 아니다. 말이
되지 않는 전제가 만약 성립한다면 그 결론 역시 성립한다는 뜻이다. 그런 모순된 세계에서는 모든 명제가
참이기 때문이다.

폭발 원리는 다음 장에서 더 자세히 다룬다.

#### 연습문제: 별 1개, 표준 (discriminate_ex3)
-/

theorem discriminate_ex3 {α : Type} (x y z : α) (l : List α)
    (h : x :: y :: l = []) : x = z := by
  sorry

/-!
`contradiction`이 더 유용하게 쓰이는 예로, 앞에서 본 두 가지 자연수 동등성(`=`와 `eqb`) 사이의 관계를
밝혀 보자.

`n`의 경우를 나누면 된다. 첫 번째 경우는 간단하다. 두 번째 경우는 덜 명확해 보인다.
`eqb 0 (n' + 1) = true`를 가정하고 `n' + 1 = 0`을 보여야 한다. 여기서는 가정 자체가 모순이라는 점에
주목하자. `eqb 0 (n' + 1)`은 `false`로 계산되므로 `h`는 `false = true`라는 말과 같다. 여기에
`contradiction`을 쓰면 Lean이 이 경우가 불가능함을 확인하고 하위 목표를 닫는다.
-/

theorem eqb_0_l (n : Nat) (h : eqb 0 n = true) : n = 0 := by
  cases n with
  | zero => rfl
  | succ n' =>
    -- h : eqb 0 (n' + 1) = true
    -- ⊢ n' + 1 = 0
    contradiction

/-!
생성자의 단사성으로 `∀ n m : Nat, n + 1 = m + 1 → n = m`을 이끌어 낼 수 있다. 이 함의의 역은 생성자와
일반 함수에 두루 성립하는 다음 성질의 한 사례다. 이 성질은 아래에서 쓰인다.
-/

theorem f_equal {α β : Type} (f : α → β) (x y : α) (h : x = y) : f x = f y := by
  rw [h]

theorem eq_implies_succ_equal (n m : Nat) (h : n = m) : Nat.succ n = Nat.succ m := by
  apply f_equal
  apply h

/-!
이 정리는 Lean 라이브러리에 `congrArg`라는 이름으로 있다. `congrArg Nat.succ h`라고만 써도
`eq_implies_succ_equal`이 증명된다.

이런 정리를 직접 증명하는 전술 `congr`도 있다. 목표가 `f a₁ ... aₙ = f b₁ ... bₙ` 꼴이면 `congr`는
`a₁ = b₁`, …, `aₙ = bₙ`을 하위 목표로 만든다. 이 중 `rfl`이나 문맥의 가정으로 바로 증명할 수 있는 간단한
것은 자동으로 해결한다.
-/

theorem eq_implies_succ_equal' (n m : Nat) (h : n = m) : Nat.succ n = Nat.succ m := by
  congr

/-!
`congr`는 인수 안쪽으로 갈 수 있는 데까지 들어간다. 지나치게 들어가면 `congr 1`로 한 겹만 벗긴다.
-/

example (n m k l : Nat) (h : m = n) (g : [l] = [k]) : (n, [k]) = (m, [l]) := by
  congr 1
  · -- ⊢ n = m
    exact h.symm
  · -- ⊢ [k] = [l]
    exact g.symm

/-!
## 가정에 전술 적용하기

대부분의 전술은 기본적으로 목표에 작용하며 문맥은 그대로 둔다. 다만 `at h`를 덧붙여 문맥에 있는 명제에
비슷한 연산을 수행할 수 있는 전술이 많다.

예를 들어 `simp only [eqb] at h`는 `eqb`를 정의하는 등식만 써서 문맥에 있는 가정 `h`를 단순화한다.
`only`를 빼면 Lean이 모아 둔 단순화 보조정리까지 모두 쓴다.
-/

theorem S_inj (n m : Nat) (b : Bool) (h : eqb (n+1) (m+1) = b) : eqb n m = b := by
  simp only [eqb] at h
  -- h : eqb n m = b
  exact h

/-!
단순화하기 전과 후의 `h`는 계산하면 같으므로 첫 단계 없이 `exact h`만 써도 받아들여진다. 그래도
단순화하면 `h`가 무슨 말을 하는지 우리가 읽기 쉽다.

`rw [e] at h`, `unfold f at h`, `symm at h`도 같은 방식으로 동작한다.

`apply`는 어떨까? 조건이 붙은 명제 `f : X → Y`와 가정 `h : X`가 있다고 하자. 함의의 증명은 함수이므로
`f h`는 `Y`의 증명이다. 전술 `replace h := f h`는 이것을 옛 `h` 자리에 넣는다. 옛 가정도 남겨 두려면
`have h' := f h`라고 쓴다.

다시 말해 `replace h := f h`로 ‘전방 추론’을 할 수 있다. `X → Y`와 `X`에 들어맞는 가정이 주어지면
`Y`에 들어맞는 가정을 얻는다.

한편 `apply f`는 ‘후방 추론’이다. `X → Y`를 알고 `Y`를 증명하려 할 때 `X`를 증명하면 충분하다는 뜻이다.

아래 증명은 후방 추론 대신 처음부터 끝까지 전방 추론을 쓴다.
-/

theorem silly4 (n m p q : Nat) (f : n = m → p = q) (h : m = n) : q = p := by
  symm at h
  -- h : n = m
  replace h := f h
  -- h : p = q
  symm at h
  -- h : q = p
  exact h

/-!
전방 추론은 전제나 이미 증명한 정리처럼 주어진 것에서 출발해 결론을 하나씩 이끌어 내며 목표에
도달한다. 후방 추론은 목표에서 출발해 무엇이 성립하면 그 목표가 따라오는지를 거슬러 올라가 전제나 이미
증명한 정리에 도달한다.

수학이나 컴퓨터 과학 수업의 비형식적 증명은 대체로 전방 추론을 따른다. Lean에서 `apply`와 `induction`은
목표에서 거꾸로 거슬러 올라가고, `have`, `calc`, `(f h.symm).symm` 같은 함수 적용은 가정에서 앞으로
나아간다. 두 방식 모두 흔히 쓰이며, 긴 증명에서는 대개 섞어 쓴다.

## 가정을 특정 값에 적용하기

가정을 다루는 또 다른 유용한 전술은 `specialize`다. 본질적으로 `have`와 함수 적용을 조합한 것이지만
지나치게 일반적인 가정을 필요한 경우로 간단히 좁힐 수 있다. 동작 방식은 다음과 같다.

문맥에 양화된 변수를 가진 가정 `h`, 즉 `h : ∀ x : T, P`가 있을 때 `specialize h e`를 쓰면 `h`의 내용이
`P`에서 `x`를 `e`로 바꾼 명제가 된다. `specialize h (x := e)`처럼 변수 이름을 적어도 된다.

예를 들면 다음과 같다.
-/

theorem specialize_example (n : Nat) (h : ∀ m : Nat, m*n = 0) : n = 0 := by
  specialize h 1
  -- h : 1 * n = 0
  rw [Nat.one_mul] at h
  exact h

/-!
#### 연습문제: 별 3개, 표준 (nth_error_always_none)

위의 `specialize_example`을 참고해 `specialize`로 다음 보조정리를 증명한다. `induction`은 사용하지
않는다.
-/

theorem nth_error_always_none (l : List Nat) : (∀ i, LF.Poly.nthError l i = none) → l = [] := by
  sorry

/-!
`specialize`는 지역 문맥에 있는 가정에만 쓸 수 있다. 옛 명제를 새 명제로 바꾸는 전술이므로
`specialize trans_eq ...`는 오류다. 이미 증명한 정리를 특정 값에 적용하려면 `have`를 써서 결과에 새
이름을 붙인다. `apply` 전에 이렇게 해 두면 `apply`가 어떻게 동작할지 조절할 수도 있다.
-/

theorem trans_eq_example''' (a b c d e f : Nat) (h : [a, b] = [c, d]) (k : [c, d] = [e, f]) :
    [a, b] = [e, f] := by
  have t := trans_eq (y := [c, d])
  -- t : ∀ (x z : List Nat), x = [c, d] → [c, d] = z → x = z
  apply t
  · apply h
  · apply k

/-!
`y`만 이름으로 지정하면 나머지 인수 `x`와 `z`는 정해지지 않고 남는다. 그래서 `t`의 명제는 여전히 둘에
대해 양화되어 있다.

## 귀납 가설에서 변수를 일반화하기

Lean으로 귀납 증명을 할 때는 귀납 가설이 정확히 어떤 꼴인지가 중요할 때가 있다. 특히 `induction`을
호출하는 시점에 어떤 변수가 이미 문맥에 있고 어떤 변수가 아직 목표 안에 양화되어 있는지 주의해야 한다.

예를 들어 `Induction` 장의 `double`이 단사라는 것, 즉 서로 다른 인수에 서로 다른 결과를 준다는 것을
보이고 싶다고 하자.

```
∀ n m : Nat, double n = double m → n = m
```

이 증명은 시작할 때 조금 주의해야 한다. 다음처럼 시작하면

```
intro n
induction n with
```

증명이 잘 진행된다. 하지만 변수 두 개를 모두 도입하고 시작하면

```
intro n m
induction n with
```

귀납 단계 도중에 막힌다. 콜론 앞에 `(n m : Nat)`을 적어 정리를 서술해도 마찬가지다.

```
example (n m : Nat) : double n = double m → n = m := by
  induction n with
  | zero =>
    intro h
    cases m with
    | zero => rfl
    | succ m' => contradiction
  | succ n' ih =>
    intro h
    cases m with
    | zero => contradiction
    | succ m' =>
      congr
      -- ih : double n' = double (m' + 1) → n' = m' + 1
      -- h : double (n' + 1) = double (m' + 1)
      -- ⊢ n' = m'
```

이때 귀납 가설 `ih`에서는 `n' = m'`를 얻을 수 없다. `+ 1`이 하나 더 끼어 있어 이 가설로는 목표를 증명할
수 없다.

어디에서 문제가 생겼을까?

`induction`을 호출할 때 `m`은 이미 문맥에 있다. 직관적으로는 Lean에 “특정한 `n`과 `m`을 생각하자”라고
말한 셈이다. 이제 그 특정한 `n`과 `m`에 대해 `double n = double m`이면 `n = m`임을 보여야 한다.

이어지는 `induction n`은 목표를 `n`에 대한 귀납법으로 보이라는 뜻이다. 즉 모든 `n`에 대해 다음 명제가

  - `P n` = "if `double n = double m`, then `n = m`"
  - `P n` = “`double n = double m`이면 `n = m`이다.”

성립한다는 사실을 다음 두 단계로 보인다.

  - `P 0`, 즉 “`double 0 = double m`이면 `0 = m`이다”를 보인다.
  - `P n → P (n + 1)`, 즉 “`double n = double m`이면 `n = m`이다”에서 “`double (n + 1) = double m`이면
    `n + 1 = m`이다”가 따라옴을 보인다.

두 번째 명제를 자세히 보면 묘한 점이 있다. 특정한 `m`에 대해 다음을 안다면

  - "if `double n = double m` then `n = m`"
  - “`double n = double m`이면 `n = m`이다.”

다음을 증명할 수 있어야 한다는 뜻이다.

  - "if `double (n + 1) = double m` then `n + 1 = m`".
  - “`double (n + 1) = double m`이면 `n + 1 = m`이다.”

어디가 이상한지 보려고 `m`을 하나 골라 보자. 예를 들어 `5`로 잡으면, 다음 명제를 알고 있을 때

  - `Q` = "if `double n = 10` then `n = 5`"
  - `Q` = “`double n = 10`이면 `n = 5`이다.”

다음을 증명할 수 있어야 한다는 뜻이다.

  - `R` = "if `double (n + 1) = 10` then `n + 1 = 5`".
  - `R` = “`double (n + 1) = 10`이면 `n + 1 = 5`이다.”

그런데 `Q`는 `R`의 증명에 전혀 도움이 되지 않는다. `Q`로 `R`을 증명하려면 “`double (n + 1) = 10`이라고
하자”로 시작하겠지만 거기서 막힌다. `double (n + 1)`이 `10`이라는 사실은 `double n`이 `10`이라는 근거가
되지 않는다. 오히려 `double n`이 `10`이 아니라는 쪽에 가깝다. 따라서 `Q`를 쓸 수 없다.

`m`이 문맥에 있는 채로 `n`에 대한 귀납법을 쓰면 모든 `n`에 대해 증명하려 하면서도 `m`은 특정한 하나로
고정해 놓은 셈이라 증명이 진행되지 않는다.

`double`이 단사임을 증명하려면 `n`에 `induction`을 적용하는 시점까지 `m`을 목표 안에서 전칭 양화된
변수로 남겨 둔다.
-/

example (n : Nat) : ∀ m : Nat, LF.Induction.double n = LF.Induction.double m → n = m := by
  induction n with
  | zero =>
    intro m h
    cases m with
    | zero => rfl
    | succ m' => contradiction
  | succ n' ih =>
    -- (1)
    intro m h
    -- (2)
    cases m with
    | zero => contradiction
    | succ m' =>
      -- (3)
      congr
      apply ih
      unfold LF.Induction.double at h
      -- h : double n' + 2 = double m' + 2
      injection h with h
      injection h

/-!
귀납 단계를 차례로 살펴보자.

(1)에서는 목표와 귀납 가설이 모두 앞의 시도와 다르다. 목표는 더 일반적이어서 모든 `m`에 대해 명제를
증명해야 한다. 그만큼 귀납 가설 `ih`도 유연해져, 적용할 때 원하는 `m`을 골라 쓸 수 있다.

```
ih : ∀ (m : Nat), double n' = double m → n' = m
⊢ ∀ (m : Nat), double (n' + 1) = double m → n' + 1 = m
```

(2)에서는 특정한 `m`을 고르고 `double (n' + 1) = double m`이라는 가정을 도입했다. `n`에 대해 경우를
나누었으므로 양쪽을 맞추려면 `m`에 대해서도 경우를 나누어야 한다. 0인 경우는 간단하다. `h`가 0과 0이
아닌 수를 같다고 하기 때문이다.

(3)은 `cases m`의 두 번째 경우이므로 문맥의 `m'`은 처음에 고른 `m`의 바로 앞 자연수다. 귀납에서도
`succ`인 경우를 다루고 있어 정확히 맞아떨어진다. 귀납 가설의 일반적인 `m` 자리에 지금의 `m'`을 넣으면
`ih`가 증명을 마무리하는 데 필요한 명제를 준다. 이 대입은 `apply ih`가 자동으로 수행한다. 남는 목표
`double n' = double m'`는 `h`에 `injection`을 두 번 써서 양쪽의 `succ`를 두 겹 벗기면 나온다.

귀납법을 쓸 때는 증명하려는 명제가 지나치게 특수해지지 않도록 주의하자. `n`과 `m`에 대해 양화된 성질을
`n`에 대한 귀납법으로 증명할 때, `m`을 임의의 값으로 남겨 두는 것이 결정적일 수 있다.

Lean에서는 보통 정리의 변수를 모두 콜론 앞에 적으므로 처음부터 문맥에 들어 있다. 귀납 가설을 일반적으로
만들려고 정리를 고쳐 쓸 필요는 없다. `generalizing m`을 덧붙이면 `induction`이 `m`을 아직 목표에 양화되어
있는 것처럼 다룬다. 즉 다음처럼 쓰면

```
induction n generalizing m with
| zero => ...
| succ n' ih => ...
```

위의 성공한 증명과 똑같이 귀납 가설 `ih`가 `∀ m`으로 시작한다. 각 경우의 문맥에는 `m`이 그대로 있으므로
다시 도입하지 않아도 된다. `m`이 나오는 가정도 함께 일반화되어 `ih`의 전제가 된다.

다음 연습문제도 같은 방식으로 풀 수 있다. `eqb`와 `=` 사이의 관계를 한 단계 더 밝혀 주는 문제다.

#### 연습문제: 별 2개, 표준 (eqb_true)
-/

theorem eqb_true (n m : Nat) : eqb n m = true → n = m := by
  sorry

/-!
#### 연습문제: 별 2개, 심화, 선택 (eqb_true_informal)

`eqb_true`의 비형식적 증명을 꼼꼼히 작성한다. 귀납 가설을 명시하고, 모든 단계에서 양화사의 범위가 최대한
분명하게 드러나도록 한다.
-/

-- 여기에 작성한다.

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (plus_n_n_injective)

이번 증명에서는 어떤 변수를 일반화할지 주의하면서 전술의 `at h` 변형도 연습해 보자. `omega` 하나로도
증명되지만 여기서는 귀납법으로 증명하는 것이 목적이다.

힌트: 귀납 단계의 `n + 1 + (n + 1)`에는 `+`의 첫 번째 인수 안에 `+ 1` 하나가 숨어 있다. 라이브러리
보조정리 `Nat.add_right_comm : n + m + k = n + k + m`으로 바깥에 꺼낼 수 있다. 첫 번째 인수를 직접
지정하면 등식의 어느 변을 다시 쓸지 고를 수 있다. 두 수 중 하나만 0인 경우에는 `contradiction`이 덧셈
속의 모순을 알아보지 못할 수 있으니 `simp at h`를 쓴다.
-/

theorem plus_n_n_injective (n m : Nat) : n + n = m + m → n = m := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (double_injective)

앞에서는 `m`이 목표 안에 양화된 형태로 `double`이 단사임을 증명했다. 이번에는 두 변수를 모두 콜론 앞에
둔 다음 명제를 `generalizing`을 써서 증명한다.
-/

theorem double_injective (n m : Nat) : LF.Induction.double n = LF.Induction.double m → n = m := by
  induction n generalizing m with
  | zero =>
    cases m with
    | zero => intro _; rfl
    | succ m => intro h; simp [LF.Induction.double] at h
  | succ n ih =>
    cases m with
    | zero => intro h; simp [LF.Induction.double] at h
    | succ m =>
      intro h
      exact congrArg Nat.succ (ih m (Nat.succ.inj (Nat.succ.inj h)))

/-!
`induction` 전에 도입하는 변수를 줄여 귀납 가설을 더 일반적으로 만드는 전략이 항상 통하는 것은 아니다.
가끔은 양화된 변수의 순서를 바꿔야 한다. 예를 들어 `∀ n m : Nat, double n = double m → n = m`을 `n` 대신
`m`에 대한 귀납법으로 증명한다고 하자.

```
example : ∀ n m : Nat, double n = double m → n = m := by
  intro n m
  induction m with
  | zero =>
    intro h
    cases n with
    | zero => rfl
    | succ n' => contradiction
  | succ m' ih =>
    intro h
    cases n with
    | zero => contradiction
    | succ n' =>
      congr
      -- ih : double (n' + 1) = double m' → n' + 1 = m'
      -- ⊢ n' = m'
      -- We are stuck here, just like before. / 이번에도 앞에서처럼 막힌다.
```

`m`에 귀납법을 적용하려면 먼저 `n`을 도입해야 하기 때문이다.

어떻게 해결할까? 보조정리의 명제에서 `m`이 `n`보다 먼저 양화되도록 고쳐 써도 된다. 하지만 특정 증명
전략에 맞추려고 보조정리의 서술을 바꾸는 것은 바람직하지 않다. 정리는 가장 분명하고 자연스러운 형태로
서술하고 싶다.

그 대신 양화된 변수를 모두 도입한 다음, 필요한 변수만 문맥에서 빼내 목표 맨 앞으로 돌려보내 다시
일반화할 수 있다. `intro`와 반대로 움직이는 전술 `revert`가 바로 이 일을 한다. 문맥의 다른 가정에 그
변수가 나오면 그 가정도 함께 목표로 돌려보낸다.
-/

theorem double_injective_take2 (n m : Nat) : LF.Induction.double n = LF.Induction.double m → n = m := by
  -- `n`과 `m`이 모두 문맥에 있다
  revert n
  -- ⊢ ∀ (n : Nat), double n = double m → n = m
  -- 이제 `n`이 다시 목표 안에 있으므로 `m`에 귀납법을 적용해 충분히 일반적인 귀납 가설을 얻는다.
  induction m with
  | zero =>
    intro n h
    cases n with
    | zero => rfl
    | succ n' => contradiction
  | succ m' ih =>
    intro n h
    cases n with
    | zero => contradiction
    | succ n' =>
      congr
      apply ih
      unfold LF.Induction.double at h
      injection h with h
      injection h

/-!
`induction m generalizing n with`라고 쓰면 귀납법 전의 `revert`와 각 경우의 `intro`를 한꺼번에 처리해
준다. 실제로는 이 형태를 가장 자주 쓴다.

이 정리의 비형식적 증명을 살펴보자. 형식적 증명에서 `revert`를 쓴 것과 마찬가지로, 귀납법으로 증명할
명제 안에서 `n`을 양화된 채로 남겨 둔다.

정리: 임의의 자연수 `n`, `m`에 대해 `double n = double m`이면 `n = m`이다.

증명: `m`을 자연수라 하자. 임의의 `n`에 대해 `double n = double m`이면 `n = m`임을 `m`에 대한 귀납법으로
증명한다.

  - 먼저 `m = 0`이고 `n`이 `double n = double m`을 만족하는 수라고 하자. `n = 0`임을 보여야 한다.

    `m = 0`이므로 `double`의 정의에 따라 `double n = 0`이다. `n`에 대해 두 경우가 있다. `n = 0`이면
    원하는 대로 `m = 0 = n`이므로 끝난다. 어떤 `n'`에 대해 `n = n' + 1`이면 모순이다. `double`의 정의에
    따라 `double n = double n' + 2`이므로 `double n = 0`이라는 가정에 어긋난다.

  - 다음으로 `m = m' + 1`이고 `n`이 `double n = double m`을 만족하는 수라고 하자. 목표는
    `n = m' + 1`이다. 귀납 가설은 모든 수 `s`에 대해 `double s = double m'`이면 `s = m'`이라는 것이다.

    `m = m' + 1`이고 `double`의 정의에 따라 `double n = double m' + 2`이다. `n`에 대해 두 경우를
    살펴보자.

    `n = 0`이면 정의에 따라 `double n = 0`이므로 모순이다.

    따라서 어떤 `n'`에 대해 `n = n' + 1`이라고 가정할 수 있다. 다시 `double`의 정의를 쓰면
    `double n' + 2 = double m' + 2`이고, 단사성에 따라 `double n' = double m'`이다. 귀납 가설에 `n'`을
    대입하면 `n' = m'`을 얻고, 곧바로 `n' + 1 = m' + 1`이 따라온다. `n' + 1 = n`이고 `m' + 1 = m`이므로
    원하는 결론이다. ∎

## 전제가 있는 명제로 다시 쓰기

`n`을 뺀 뒤 다시 `n`을 더하면 원래대로 돌아온다는 것을 보이려 한다고 하자. 자연수에서는 뺄셈의 결과가
0으로 잘리지 않는다는 가정이 필요하다. 이를 추가하면 귀납 가설은
`∀ m, leb n' m = true → m - n' + n' = m`이 된다. 증명은 이미 배운 기법으로 시작한다. 특히 `n`에 귀납법을
적용하면서 `m`을 일반화해 충분히 일반적인 귀납 가설을 얻는 점에 주목하자.
-/

theorem sub_add_leb (n m : Nat) (h : leb n m = true) : m - n + n = m := by
  induction n generalizing m with
  | zero => rfl
  | succ n' ih =>
    cases m with
    | zero => contradiction
    | succ m' =>
      rw [Nat.add_sub_add_right, ← Nat.add_assoc]
      -- ⊢ m' - n' + n' + 1 = m' + 1
      rw [ih]
      -- ⊢ leb n' m' = true
      exact h

/-!
마지막 경우에서 첫 번째 `rw`를 마치면 가정 `h`에서 `m' - n' + n' + 1 = m' + 1`을 보여야 한다. `h`는
계산하면 `leb n' m' = true`다. `have`를 사용해 귀납 가설로부터 `m' - n' + n' = m'`을 먼저 증명할 수
있다. 또는 `rw`를 바로 써도 된다. `P → a = b` 형태의 조건부 명제로 다시 쓰면 Lean은 `a = b`로 식을 바꾸고
새 하위 목표에서 `P`를 증명하라고 한다. 가정이 여러 개라면 가정마다 하위 목표가 하나씩 생긴다. 여기서는
다시 쓴 목표를 `rw`가 마지막에 시도하는 `rfl`이 닫아 주므로 새 하위 목표만 남는다. `rw [ih m' h]`처럼
전제의 증명을 곧바로 건네도 된다.

#### 연습문제: 별 3개, 표준, 특히 유용 (gen_dep_practice)

`l`에 대한 귀납법으로 증명한다.
-/

theorem nth_error_after_last {α : Type} (n : Nat) (l : List α) :
    length l = n → nthError l n = none := by
  sorry

/-!
## 정의 펼치기

때로는 `def`로 도입한 이름을 직접 펼쳐야 그 이름이 나타내는 식을 다룰 수 있다.

예를 들어 다음과 같이 정의하고
-/

def square (n : Nat) : Nat := n * n

/-!
`square`에 관한 간단한 사실 `square (n * m) = square n * square m`을 증명해 보면 막힌 것처럼 보인다.
`rfl`은 실패한다. `simp`는 따로 지시하지 않으면 평범한 정의를 펼치지 않으므로 아무것도 줄여 주지 않는다.
`square`에 관한 다른 사실을 아직 증명하지 않았으므로 `apply`나 `rw`에 쓸 만한 정리도 없다.

이럴 때는 `unfold`로 `square`의 정의를 직접 펼쳐 보자. 그러면 양변이 곱셈을 사용한 식이 되므로 이미
알고 있는 곱셈의 여러 성질을 이용할 수 있다. 특히 곱셈의 교환법칙과 결합법칙만으로 어렵지 않게 증명을
마칠 수 있다.
-/

theorem square_mult (n m : Nat) : square (n * m) = square n * square m := by
  fail_if_success rfl
  fail_if_success simp
  unfold square
  -- ⊢ n * m * (n * m) = n * n * (m * m)
  rw [LF.Induction.mult_assoc]
  have h : n * m * n = n * n * m := by
    rw [Nat.mul_comm, LF.Induction.mult_assoc]
  rw [h]
  -- ⊢ n * n * m * m = n * n * (m * m)
  rw [LF.Induction.mult_assoc]

/-!
이렇게 교환법칙과 결합법칙만으로 항을 재배열하는 일은 아주 흔해서 전용 전술이 있다. `unfold square`
다음에 `ac_rfl` 하나만 써도 증명이 끝난다.

정의를 펼치는 방법은 더 있다. `rw [square]`는 처음 찾은 형태 하나를 펼치고, `simp only [square]`는 모든
곳에서 펼친다.

여기서 정의 펼치기와 계산의 관계를 조금 더 자세히 살펴보자.

`rfl`, `exact`, `apply` 같은 전술은 함수 정의를 펼치면 증명을 진행할 수 있을 때 종종 자동으로 펼친다.
예를 들어 `foo m`을 상수 `5`로 정의하면
-/

def foo (_x : Nat) : Nat := 5

/-!
아래 증명에서 `rfl`은 `foo m`을 `(fun _x => 5) m`으로 펼치고 다시 `5`로 줄인다.
-/

theorem silly_fact_1 (m : Nat) : foo m + 1 = foo (m+1) + 1 := by
  rfl

/-!
하지만 자동으로 정의를 펼치는 데는 한계가 있다. 예를 들어 패턴 매칭을 포함한 조금 더 복잡한 함수를
정의하면
-/

def bar : Nat → Nat
  | 0 => 5
  | _+1 => 5

/-!
같은 방식의 증명이 막힌다. `bar m + 1 = bar (m + 1) + 1`에서는 `rfl`이 실패한다.

우변은 문제가 아니다. `m + 1`이 어떤 수의 다음 수라는 것이 바로 보이므로 `bar (m + 1)`은 `5`로 계산된다.
그런데 `bar m`을 펼치면 패턴 매칭의 대상 `m`이 변수여서 `match`를 더 줄일 수 없다. 계산만으로는 두
분기의 본문이 같다는 점까지 알아내지 못한다. 그래서 `bar m`과 `5`는 모든 `m`에서 같은데도 계산만으로는
같아지지 않는다.

여기서 증명을 진행하는 방법은 두 가지다. 하나는 `cases m`으로 증명을 둘로 나누어 `m`의 구체적인 두
형태인 `0`과 `m' + 1`을 각각 다루는 것이다. 두 경우 모두 `bar` 안의 `match`를 줄일 수 있으므로 증명을
쉽게 마칠 수 있다.
-/

theorem silly_fact_2 (m : Nat) : bar m + 1 = bar (m+1) + 1 := by
  fail_if_success rfl
  cases m with
  | zero => rfl
  | succ m' => rfl

/-!
이 방법은 통하지만, 증명이 막힌 이유가 `bar` 안에 숨어 있는 `match`라는 것을 먼저 알아차려야 한다.

좀 더 직접적인 방법은 `bar`를 펼치라고 명시적으로 지시하는 것이다. 이제 `match` 식 때문에 막혔음을
눈으로 확인할 수 있으므로 어렵게 원인을 추측할 필요 없이 증명을 마치면 된다.

```
⊢ (match m with
      | 0 => 5
      | n.succ => 5) + 1 =
    (match m + 1 with
      | 0 => 5
      | n.succ => 5) + 1
```

여기서 다시 `cases m`을 써도 된다. 또는 목표에서 `match`나 `if ... then ... else ...`를 스스로 찾아
분기마다 하위 목표를 하나씩 만드는 전술 `split`을 쓴다.
-/

theorem silly_fact_2' (m : Nat) : bar m + 1 = bar (m+1) + 1 := by
  unfold bar
  split
  · rfl
  · rfl

/-!
## 복합식에 `cases` 적용하기

변수의 값에 따라 경우를 나눌 때 `cases`를 쓰는 예를 많이 살펴보았다. 때로는 변수 대신 어떤 식의 결과에
따라 경우를 나누어야 한다. 그때도 `cases`를 쓸 수 있다.

몇 가지 예를 보자.
-/

def sillyfun (n : Nat) : Bool :=
  if eqb n 3 then false else if eqb n 5 then false else false

theorem sillyfun_false (n : Nat) : sillyfun n = false := by
  unfold sillyfun
  cases eqb n 3 with
  | true => rfl
  | false =>
    cases eqb n 5 with
    | true => rfl
    | false => rfl

/-!
위 증명에서 `sillyfun`을 펼치면 `if eqb n 3 = true then ... else ...`에서 막힌다. 하지만 `n`은 `3`과
같거나 다르므로 `cases eqb n 3`으로 두 경우를 나누어 추론할 수 있다.

일반적으로 `cases`는 임의의 계산 결과에 따라 경우를 나누는 데 쓸 수 있다. 식 `e`의 타입이 귀납적으로
정의된 `T`라면 `cases e`는 `T`의 생성자 `c`마다 하위 목표를 하나씩 만든다. 각 하위 목표에서는 목표에
나타나는 모든 `e`가 해당 생성자 `c`로 만든 값으로 바뀐다. 가정에 나타나는 `e`는 바뀌지 않는다. 이를
어떻게 다루는지는 곧 살펴본다.

#### 연습문제: 별 3개, 표준 (combine_split)

이 문제는 `Poly` 장의 함수 `split`에 관한 것이다. 그 장에서 `split`은 연습문제였으므로 먼저 완성해야
한다. 정의가 아직 `sorry`인 함수에 대해서는 쓸모 있는 사실을 증명할 수 없다. 비교해 볼 수 있도록 정의를 하나
적어 둔다.
-/

def splitPairs {α β : Type} : List (α × β) → List α × List β
  | [] => ([], [])
  | (x, y) :: t =>
    match splitPairs t with
    | (lx, ly) => (x :: lx, y :: ly)

/-!
직접 작성한 `split`과 구분하려고 이름을 `splitPairs`로 했다.

다음 의미에서 `split`과 `combine`이 서로 역함수임을 증명한다.
-/

theorem combine_split {α β : Type} (l : List (α × β)) (l1 : List α) (l2 : List β) :
    split l = (l1, l2) → combine l1 l2 = l := by
  sorry

/-!
복합식에 `cases`를 적용할 때 `cases h : e with`라고 쓰면 지금 어느 경우를 다루는지도 기록할 수 있다. 각
하위 목표의 문맥에 `e`가 해당 생성자와 같다는 등식 `h`가 추가된다. `sillyfun_false`의 증명에서는
필요하지 않았지만, 이 정보가 결정적일 때가 많다. 그럴 때 등식을 빼면 증명을 마치는 데 필요한 정보를
잃는다.

예를 들어 `sillyfun1`이라는 함수를 다음과 같이 정의했다고 하자.
-/

def sillyfun1 (n : Nat) : Bool :=
  if eqb n 3 then true else if eqb n 5 then true else false

/-!
이제 `sillyfun1 n`이 `true`가 되려면 `n`이 홀수여야 함을 증명하려 한다. 등식에 이름을 붙이지 않고
다음처럼 시작하면

```
example (n : Nat) (h : sillyfun1 n = true) : odd n = true := by
  unfold sillyfun1 at h
  cases eqb n 3 with
  | true =>
    -- h : (if eqb n 3 = true then true else if eqb n 5 = true then true else false) = true
    -- ⊢ odd n = true
```

문맥에 목표를 증명할 정보가 부족해 여기서 막힌다. 지금이 `eqb n 3`이 `true`인 경우라는 말이 문맥 어디에도
없기 때문이다. 목표에 `eqb n 3`이 나오지 않으므로 두 하위 목표는 처음 상태와 똑같아 보인다. 하지만 이
분기에서는 `eqb n 3 = true`를 가정했으므로 `n = 3`이고, 따라서 `n`이 홀수라고 추론해야 한다. 그러려면
어떤 식을 어느 경우로 나눴는지 기억할 정보가 필요하다.

콜론 앞의 이름이 바로 그 정보를 준다. `cases h₃ : eqb n 3 with`라고 쓰면 앞에서 막혔던 시점과 같은
상태이지만 문맥에 등식 `h₃ : eqb n 3 = true`가 하나 더 있다. 이 등식이 증명을 계속하는 데 필요한
정보다. 다른 분기에는 `h₃ : eqb n 3 = false`가 있고, `rw [h₃] at h`를 쓰면 이 정보가 가정 `h`에
반영된다. 함수 본문의 두 번째 등식 검사에 이르렀을 때도 같은 방법을 쓰면 증명을 마칠 수 있다.
-/

theorem sillyfun1_odd (n : Nat) (h : sillyfun1 n = true) : odd n = true := by
  unfold sillyfun1 at h
  cases h₃ : eqb n 3 with
  | true =>
    replace h₃ := eqb_true n 3 h₃
    -- h₃ : n = 3
    rw [h₃]
    rfl
  | false =>
    rw [h₃] at h
    -- h : (if false = true then true else if eqb n 5 = true then true else false) = true
    cases h₅ : eqb n 5 with
    | true =>
      replace h₅ := eqb_true n 5 h₅
      rw [h₅]
      rfl
    | false =>
      rw [h₅] at h
      contradiction

/-!
비슷한 방법 두 가지도 알아 두면 좋다. `by_cases h : P`는 임의의 명제 `P`가 성립하는지에 따라 경우를
나누어 한쪽에는 `h : P`를, 다른 쪽에는 `h : ¬P`를 준다. `split at h`는 가정 `h` 안의 `if`나 `match`를
나누면서 `h`를 단순하게 만들고 조건도 함께 기록한다.

#### 연습문제: 별 2개, 표준 (destruct_eqn_practice)
-/

theorem bool_fn_applied_thrice (f : Bool → Bool) (b : Bool) : f (f (f b)) = f b := by
  sorry

/-!
## 복습

지금까지 Lean의 기본 전술을 상당수 살펴보았다. 다음 장들에서 몇 가지를 더 소개하고, 뒤에서는 Lean이
증명의 세부 단계를 처리해 주는 더 강력한 자동화 전술도 살펴본다. 그래도 실질적인 작업을 시작할 도구는
이미 갖췄다.

지금까지 배운 전술은 다음과 같다.

  - `intro`, `intros`: 목표에 있는 가정이나 변수를 문맥으로 옮긴다.
  - `revert x`: 변수 `x`와 `x`에 의존하는 가정을 문맥에서 빼내 다시 목표로 옮긴다.
  - `rfl`: 등식의 양변이 계산하면 같아질 때 증명을 끝낸다.
  - `exact e`: 목표의 완전한 증명 `e`를 건네 증명을 끝낸다.
  - `apply`: 가정, 보조정리 또는 생성자를 사용해 목표를 증명한다. 그 전제들은 하위 목표로 남는다.
  - `apply f (x := e)`: 대조만으로 정할 수 없는 변수의 값을 명시한다.
  - `have h : P := ...`: `P`를 ‘지역 보조정리’로 도입하고 `h`라고 이름 짓는다. 특히 `have h' := f h`는 문맥의 가정에 다른
    가정이나 보조정리 `f`를 적용한다(전방 추론).
  - `replace h := ...`: `have`와 같지만 새 `h`가 옛 `h`를 대신한다.
  - `specialize h e`: 가정의 변수 일부에 특정 값을 대입해 가정을 구체화한다.
  - `simp`, `simp [f]`, `simp only [f]`: 목표를 라이브러리 보조정리로, 거기에 `f`의 정의까지 더해, 또는 `f`만으로 단순화한다.
  - `simp at h`: 같은 방식으로 가정을 단순화한다.
  - `rw [e]`: 등식 가정이나 보조정리를 사용해 목표를 다시 쓰고 `rfl`을 시도한다.
  - `rw [e] at h`: 같은 방식으로 가정을 다시 쓴다.
  - `rw [show x = y from ...]`: `x = y`의 증명을 그 자리에서 주고 현재 목표의 `x`를 `y`로 바꾼다.
  - `symm`: `t = u` 꼴의 목표를 `u = t`로 바꾼다.
  - `symm at h`: `t = u` 꼴의 가정을 `u = t`로 바꾼다.
  - `calc`: `x = y`, `y = z`처럼 이어지는 단계로 `x = z`를 증명한다.
  - `unfold f`: 목표에서 정의된 상수를 그 정의의 우변으로 바꾼다.
  - `unfold f at h`: 가정에서 정의된 상수를 그 정의의 우변으로 바꾼다.
  - `cases x with`: 귀납적으로 정의된 타입의 값을 생성자별로 나누어 살펴본다.
  - `cases h : e with`: 위와 같되, 경우를 나눈 결과를 문맥에 등식 `h`로 기록한다.
  - `split`, `split at h`: 목표나 가정에 있는 `match`나 `if`의 분기에 따라 경우를 나눈다.
  - `induction x with`: 귀납적으로 정의된 타입의 값에 귀납법을 적용한다.
  - `induction x generalizing y with`: 위와 같되, 귀납 가설이 모든 `y`에 대해 성립한다.
  - `injection h with ...`: 귀납적으로 정의된 타입의 두 값이 같을 때 생성자의 단사성으로부터 인수 사이의 등식을 얻는다.
  - `contradiction`: 가정이 모순일 때, 특히 서로 다른 생성자로 만든 값이 같다는 가정이 있을 때 목표를 끝낸다.
  - `congr`: `f x = f y` 꼴의 목표를 `x = y`로 바꾼다.
  - `omega`: 자연수와 정수의 일차 등식과 부등식을 증명한다.
  - `t₁ <;> t₂`: `t₁`이 만든 모든 하위 목표에 `t₂`를 실행한다.

## 추가 연습문제

#### 연습문제: 별 3개, 표준 (eqb_sym)
-/

theorem eqb_sym (n m : Nat) : eqb n m = eqb m n := by
  sorry

/-!
#### 연습문제: 별 3개, 심화, 선택 (eqb_sym_informal)

위에서 작성한 형식적 증명에 대응하는 이 보조정리의 비형식적 증명을 작성한다.

정리: 임의의 자연수 `n`, `m`에 대해 `eqb n m = eqb m n`이다.

증명:
-/

-- 여기에 작성한다.

/-!
#### 연습문제: 별 3개, 표준, 선택 (eqb_trans)
-/

theorem eqb_trans (n m p : Nat) : eqb n m = true → eqb m p = true → eqb n p = true := by
  sorry

/-!
#### 연습문제: 별 3개, 심화 (split_combine)

앞의 연습문제에서는 `combine`이 `split`의 역함수임을 증명했다. 이번에는 `split`이 `combine`의 역함수라는
성질을 나타내도록 아래 `splitCombineStatement`의 정의를 완성하고, 그 성질이 성립함을 증명한다.

타입 `Prop`은 여기서 논리 명제에 이름을 붙인다는 뜻이다. 증명할 때는 `unfold splitCombineStatement`로
시작하면 명제의 내용이 다시 보인다.

힌트: `Poly`에서 `combine`의 정의를 다시 살펴본다. 서술할 성질은 기저 경우에 `combine`이 리스트 원소
일부를 버릴 수 있다는 점까지 반영해야 한다.
-/

def splitCombineStatement : Prop := sorry

theorem split_combine : splitCombineStatement := by
  sorry

/-!
#### 연습문제: 별 3개, 심화 (filter_exercise)
-/

theorem filter_exercise {α : Type} (test : α → Bool) (x : α) (l lf : List α) :
    filter test l = x :: lf → test x = true := by
  sorry

/-!
#### 연습문제: 별 4개, 심화, 특히 유용 (forall_exists_challenge)

재귀 함수 `forallb`와 `existsb`를 정의한다. 첫 번째 함수는 리스트의 모든 원소가 주어진 술어를
만족하는지 검사한다.

```
forallb odd [1, 3, 5, 7, 9] = true
forallb not [false, false] = true
forallb even [0, 2, 4, 5] = false
forallb (eqb 5) [] = true
```

패턴 매칭으로 정의하려면 `Poly`의 `filter`처럼 리스트를 콜론 오른쪽으로 옮겨
`def forallb {α : Type} (test : α → Bool) : List α → Bool`로 써도 된다.
-/

def forallb {α : Type} (test : α → Bool) (l : List α) : Bool := sorry

example : forallb odd [1, 3, 5, 7, 9] = true := by sorry
example : forallb not [false, false] = true := by sorry
example : forallb even [0, 2, 4, 5] = false := by sorry
example : forallb (eqb 5) [] = true := by sorry

/-!
두 번째 함수는 주어진 술어를 만족하는 원소가 리스트에 하나라도 있는지 검사한다.

```
existsb (eqb 5) [0, 2, 3, 6] = false
existsb (fun b => b && true) [true, true, false] = true
existsb odd [1, 0, 0, 0, 0, 3] = true
existsb even [] = false
```
-/

def existsb {α : Type} (test : α → Bool) (l : List α) : Bool := sorry

example : existsb (eqb 5) [0, 2, 3, 6] = false := by sorry
example : existsb (fun b => b && true) [true, true, false] = true := by sorry
example : existsb odd [1, 0, 0, 0, 0, 3] = true := by sorry
example : existsb even [] = false := by sorry

/-!
다음은 `forallb`와 불리언 부정(`!`)을 사용한 `existsb`의 비재귀 버전 `existsb'`이다.
-/

def existsb' {α : Type} (test : α → Bool) (l : List α) : Bool :=
  !(forallb (fun x => !(test x)) l)

/-!
마지막으로 `existsb'`와 `existsb`가 같은 동작을 한다는 정리 `existsb_existsb'`를 증명한다.
-/

theorem existsb_existsb' {α : Type} (test : α → Bool) (l : List α) :
    existsb test l = existsb' test l := by
  sorry

end LF.Tactics
