import SoftwareFoundation.«02_PLF».ch01_Equiv

/-!
# 부분 평가

이 장은 Chung-chieh Shan이 집필하고 관리한다.

`Equiv` 장에서는 프로그램 변환의 예로 상수 접기를 소개하고, 상수 접기가 프로그램의 의미를 보존한다는
것을 증명했다. 상수 접기는 `Aexp.num` 식처럼 코드에 명시적으로 나타난 상수를 처리한다. 예를 들어
`Y := 3 + 1`을 `Y := 4`로 단순화한다. 하지만 데이터의 흐름을 따라 이미 아는 상숫값을 전파하지는 않는다.
다음 명령열을 보자.

```
X := 3; Y := X + 1
```

상수 접기만으로는 이 명령열이 다음과 같이 바뀌지 않는다.

```
X := 3; Y := 4
```

`Y`를 처리할 때쯤에는 `X`가 `3`이라는 정보를 잊었기 때문이다.

그렇다면 상수 접기를 확장해 이미 아는 상숫값을 전파하고 그 값으로 프로그램을 단순화하면 어떨까? 이것이
가장 단순한 형태의 _부분 평가_다. 부분 평가는 프로그램을 실행하는 것과 닮았지만, 입력의 일부만 알고
있어 프로그램의 일부만 평가할 수 있다. 다음 프로그램을 예로 보자.

```
X := 3; Y := (X + 1) - Y
```

`Y`의 초깃값을 모르면 다음까지만 단순화할 수 있다.

```
X := 3; Y := 4 - Y
```
-/

namespace PLF.PE

/-!
## 상수 접기의 일반화

부분 평가의 출발점은 상태에 대해 알고 있는 정보를 표현하는 것이다. 예를 들어 앞의 두 대입문 사이에서
부분 평가기가 아는 것은 `X`가 `3`이라는 사실뿐일 수 있다. 다른 변수의 값은 모두 모른다.

### 부분 상태

구체적인 전체 상태는 모든 `Ident`에 `Nat` 값을 정하는 전체 맵이다. 이와 달리 일부 변수의 값만 아는 부분
상태는 `Ident → Option Nat` 타입의 함수로 생각할 수 있다. 부분 상태에서는 변수의 값을 조회하고 갱신할 수
있어야 한다. 조건에 따라 실행 경로가 갈라질 때는 두 부분 상태를 비교해 값이 다른 변수가 있는지, 있다면
어떤 변수인지도 알아야 한다. 임의의 두 함수를 이런 식으로 비교할 수는 없으므로, 부분 상태를
`Ident × Nat` 쌍의 리스트로 표현한다.
-/

abbrev PeState := List (Ident × Nat)

/-!
`Ident` 타입의 변수가 리스트에 들어 있다는 것은 그 변수의 현재 `Nat` 값을 안다는 뜻이고, 그 역도
성립한다. `pe_lookup`은 이 규칙에 따라 리스트에서 값을 읽는다. 같은 변수가 여러 번 나오면 첫 번째 값을
사용하지만, 앞으로 정의할 부분 평가기는 그런 `PeState`를 만들지 않는다.
-/

def pe_lookup : PeState → Ident → Option Nat
  | [], _ => none
  | (x, n) :: tail, y => if x = y then some n else pe_lookup tail y

/-!
예를 들어 `empty_pe_state`는 어떤 변수의 값도 모르는 상태를 나타낸다. 함수로 표현하면 모든 식별자를
`none`에 대응시킨다.
-/

def empty_pe_state : PeState := []

/-!
더 일반적으로, `PeState`를 표현하는 리스트에 어떤 식별자가 없으면 그 식별자를 조회한 결과는 `none`이어야
한다. 여기서는 그 대우를 증명한다. 조회에 성공하면 그 변수는 첫 번째 성분의 리스트에 들어 있다.

앞으로 변수의 동등성은 `by_cases h : x = y`로 다룬다. 이 전술은 증명을 두 경우로 나눈다. `h : x = y`인
경우에는 `subst`로 한 변수를 다른 변수로 모두 치환할 수 있고, 다른 경우에는 `h : ¬x = y`를 얻는다. 목표나
가정에 있는 `if x = y then ... else ...`는 `h`를 `simp`에 넘겨 단순화한다.
-/

theorem pe_domain {p : PeState} {x : Ident} {n : Nat}
    (h : pe_lookup p x = some n) : x ∈ p.map Prod.fst := by
  induction p with
  | nil => simp [pe_lookup] at h
  | cons entry tail ih =>
    obtain ⟨y, m⟩ := entry
    by_cases eq : y = x
    · subst y
      simp
    · exact List.mem_cons_of_mem _ (ih (by simpa [pe_lookup, eq] using h))

/-!
앞으로 표준 라이브러리의 리스트 원소 관계 `x ∈ l`을 자주 사용한다. 이는 `List.Mem x l`을 나타내며 귀납적으로
정의되어 있다. `x`는 리스트의 머리이거나 꼬리의 원소다. `List.mem_cons`는 같은 내용을 동치
`a ∈ b :: l ↔ a = b ∨ a ∈ l`로 나타낸다.
-/

#print List.Mem
-- ==> inductive List.Mem.{u} : {α : Type u} → α → List α → Prop
--     number of parameters: 2
--     constructors:
--     List.Mem.head : ∀ {α : Type u} {a : α} (as : List α), List.Mem a (a :: as)
--     List.Mem.tail : ∀ {α : Type u} {a : α} (b : α) {as : List α},
--       List.Mem a as → List.Mem a (b :: as)

/-!
지금까지 살펴본 `∈`에 관한 보조정리 외에, 표준 라이브러리에서 가져온 다음 보조정리도 쓸모가 있다.
-/

#check List.mem_filter
-- ==> List.mem_filter.{u_1} {α✝ : Type u_1} {p : α✝ → Bool} {as : List α✝} {x : α✝} :
--       x ∈ List.filter p as ↔ x ∈ as ∧ p x = true

/-!
타입 `α`의 두 원소가 같은지 검사하는 연산자 `eqb`가 있으면, 불리언 값 `inb eqb x l`을 계산해 `x ∈ l`이
성립하는지 확인할 수 있다.
-/

def inb {α : Type} (eqb : α → α → Bool) (x : α) : List α → Bool
  | [] => false
  | y :: ys => eqb x y || inb eqb x ys

/-!
`inb`의 계산 결과와 명제 `∈`는 쉽게 연결할 수 있다. `eqb`가 같은 원소에 대해서만 `true`를 반환하면
`inb eqb`는 리스트의 원소에 대해서만 `true`를 반환한다. (`BEq` 인스턴스가 있는 타입에서는 라이브러리 함수
`List.contains`가 같은 일을 한다. 아래에서 변수 리스트를 다룰 때는 이 함수를 사용한다.)
-/

theorem inbP {α : Type} {eqb : α → α → Bool} (reflects : ∀ x y, eqb x y = true ↔ x = y)
    (x : α) (xs : List α) : inb eqb x xs = true ↔ x ∈ xs := by
  induction xs with
  | nil => simp [inb]
  | cons y ys ih => simp [inb, reflects, ih]

/-!
### 산술식

`Aexp`의 부분 평가는 상수 접기 함수 `Aexp.foldConstants`와 거의 같다. 한 가지 차이는 부분 상태에서 변수의
현재 값을 알 수 있을 때 그 변수를 상수식으로 바꾼다는 점이다. 그래서 작업을 두 단계로 나눈다.
`specializeVars`가 값을 아는 변수를 모두 그 값으로 바꾸고, 이어서 `pe_aexp`가 그 결과의 상수를 접는다.
-/

def specializeVars (known : PeState) : Aexp → Aexp
  | .num n => .num n
  | .id x => match pe_lookup known x with
    | some n => .num n
    | none => .id x
  | .plus a b => .plus (specializeVars known a) (specializeVars known b)
  | .minus a b => .minus (specializeVars known a) (specializeVars known b)
  | .mult a b => .mult (specializeVars known a) (specializeVars known b)

def pe_aexp (known : PeState) (a : Aexp) : Aexp := (specializeVars known a).foldConstants

/-!
이 부분 평가기는 상수를 접지만 덧셈의 결합법칙을 적용하지는 않는다.
-/

theorem test_pe_aexp1 : pe_aexp [(X, 3)] (.plus (.plus (.id X) (.num 1)) (.id Y)) =
    .plus (.num 4) (.id Y) := rfl

theorem text_pe_aexp2 : pe_aexp [(Y, 3)] (.plus (.plus (.id X) (.num 1)) (.id Y)) =
    .plus (.plus (.id X) (.num 1)) (.num 3) := rfl

/-!
`pe_aexp`가 정확하다는 것은 어떤 뜻일까? 전체 상태 `s : State`와 부분 상태 `p : PeState`가 _일치한다_고 하자.
즉, `p`가 값을 지정한 모든 변수에 `s`도 같은 값을 지정한다. 그렇다면 `s`에서 `a`를 평가한 결과와
`pe_aexp p a`를 평가한 결과는 같아야 한다. 실제로 이 명제는 성립하며, 아래에서 `pe_aexp_correct_weak`로
증명한다.
-/

def pe_consistent (s : State) (known : PeState) : Prop :=
  ∀ x n, pe_lookup known x = some n → s.get x = n

/-!
이제 부분 평가기가 대입문도 제거하도록 확장하고 싶다. 예를 들어 다음 명령열을 보자.

```
X := 3; Y := X - Y; X := 4
```

이를 다음 두 대입문으로 줄일 수 있다.

```
Y := 3 - Y; X := 4
```

`X`에 대한 대입을 마지막까지 미루면 된다. 이렇게 단순화하려면 부분 상태 `[(X, 3)]`에서 `X - Y`를 부분 평가한
결과가 원래 식 `X - Y`가 아니라 `3 - Y`여야 한다. 다음 프로그램을

```
X := 3; Y := X - Y; X := 4
```

아래와 같이 바꾸면 단순히 비효율적인 정도가 아니라 실행 결과 자체가 달라진다.

```
Y := X - Y; X := 4
```

그런데 `3 - Y`와 `X - Y`는 모두 방금 말한 정확성 기준을 만족한다. 실제로 `pe_aexp p a = a`라고만 정의해도
`pe_aexp_correct_weak`는 자명하게 성립한다.

그래서 `pe_aexp`에 대해 더 강한 성질을 증명하려고 한다. 부분 평가로 얻은 식을 평가할 때
(`(pe_aexp p a).eval s`), 부분 상태 `p`에서 이미 정한 변수에 전체 상태 `s`가 어떤 값을 주는지는 결과에 영향을
주지 않아야 한다. 이를 엄밀히 표현하기 위해 `p`의 내용으로 `s`를 덮어쓰는 함수 `pe_update`를 정의하자. 다시
말해 `pe_update`는 `s`에서 시작해 `p`에 나열된 대입을 수행한다.
-/

def pe_update (s : State) : PeState → State
  | [] => s
  | (x, n) :: tail => (pe_update s tail).update x n

theorem test_pe_update (s : State) : pe_update (s.update Y 1) [(X,3), (Z,2)] =
    ((s.update Y 1).update Z 2).update X 3 := rfl

/-!
`pe_update`는 `PeState`를 표현하는 구체적인 리스트를 처리하지만, 그 동작은 `pe_lookup`으로 이 `PeState`에서
어떤 값을 읽을 수 있는지만으로 완전히 정해진다. 아래의 `pe_update_correct`가 바로 이 내용이다. 변수의 값은
`p`가 알고 있으면 `p`에서, 그렇지 않으면 `s`에서 온다. (`o.getD d`는 `o`가 `some n`이면 `n`이고, `none`이면
기본값 `d`다.)

먼저 간단한 사실 두 가지를 준비한다. `x`와 `y`가 다르면 불리언 검사 `x == y`는 `false`이고, 한 번 갱신한
상태에서 변수를 조회한 결과는 `if`로 쓸 수 있다. 두 번째 증명에서는 조건의 참·거짓을 알 때 `if`를 고쳐 쓰는
`ite_eq_left`와 `ite_eq_right`를 사용한다.
-/

theorem false_eqb_string {x y : String} (h : x ≠ y) : (x == y) = false := by simp [h]

private theorem get_update (s : State) (x : Ident) (n : Nat) (y : Ident) :
    (s.update x n).get y = if x = y then n else s.get y := by
  by_cases h : x = y
  · subst y
    rw [ite_eq_left rfl]
    exact TotalMap.update_eq s x n
  · rw [ite_eq_right h]
    exact TotalMap.update_neq (m := s) h n

theorem pe_update_correct (s : State) (p : PeState) (x : Ident) :
    (pe_update s p).get x = (pe_lookup p x).getD (s.get x) := by
  induction p with
  | nil => rfl
  | cons entry tail ih =>
    obtain ⟨y, n⟩ := entry
    simp only [pe_update, pe_lookup, get_update, ih]
    by_cases h : y = x <;> simp only [h, ↓reduceIte] <;> rfl

/-!
이 증명들이 무엇에 의존하는지 짚어 두자. `get_update`는 맵 라이브러리가 연습문제로 남겨 둔 보조정리
`TotalMap.update_neq`를 사용한다. 뒤에 나올 불리언 식의 증명은 `Equiv` 장의 정리이고 `le`와 `gt` 경우를
독자에게 맡긴 `Bexp.foldConstants_sound`를 사용한다. 이 장에는 `sorry`가 없지만, 그 증명들을 채우기 전에는
`pe_update_correct`와 이를 바탕으로 한 정확성 정리에 대해 `#print axioms`가 `sorryAx`를 표시한다.
-/

/-!
`pe_consistent`와 `pe_update`는 두 가지 성질로 연결된다. 첫째, 부분 상태로 전체 상태를 덮어쓰면 결과는 항상
그 부분 상태와 일치한다. 둘째, 전체 상태가 이미 부분 상태와 일치하면 덮어써도 상태가 그대로다.
-/

theorem pe_update_consistent (s : State) (p : PeState) : pe_consistent (pe_update s p) p := by
  intro x n h
  rw [pe_update_correct, h]
  rfl

theorem pe_consistent_update {s : State} {p : PeState} (h : pe_consistent s p) (x : Ident) :
    s.get x = (pe_update s p).get x := by
  rw [pe_update_correct]
  cases hx : pe_lookup p x with
  | none => rfl
  | some n => exact h x n hx

/-!
이제 `pe_aexp`의 정확성을 앞서 말한 더 강한 형태로 명시하고 증명할 수 있다. 부분 평가기의 나머지를 정의할
때 이 성질을 사용한다.

부분 평가로 프로그램을 실행하는 과정은 두 단계로 이해할 수 있다. 첫 번째인 _정적_ 단계에서는 주어진 부분
상태를 바탕으로 프로그램을 부분 평가해 _잔여_ 프로그램을 얻는다. 두 번째인 _동적_ 단계에서는 나머지 상태를
사용해 잔여 프로그램을 평가한다. 이 동적 상태가 정적 상태, 즉 부분 상태에서 몰랐던 변수의 값을 제공한다.
따라서 잔여 프로그램은 원래 프로그램 _앞에_ 부분 상태에 나열된 대입문을 붙인 프로그램과 동치여야 한다.

증명은 두 단계를 그대로 따른다. `specializeVars_eval`에서는 `a`에 대한 귀납법으로 값을 아는 변수를 치환하는
단계가 올바르다는 것을 보인다. 상수 접기의 건전성 증명과 비교하면 따로 살펴볼 경우는 `id`뿐이다. 이때
`pe_update_correct`를 사용하고 조회 결과에 따라 경우를 나눈다. 두 번째 단계는 `Equiv` 장의
`Aexp.foldConstants_sound`가 맡고, `Eq.trans`가 두 등식을 잇는다.
-/

private theorem specializeVars_eval (p : PeState) (s : State) (a : Aexp) :
    a.eval (pe_update s p) = (specializeVars p a).eval s := by
  induction a with
  | num n => rfl
  | id x =>
    change (pe_update s p).get x = (specializeVars p (.id x)).eval s
    rw [pe_update_correct]
    cases h : pe_lookup p x <;> simp only [specializeVars, h] <;> rfl
  | plus _ _ h k | minus _ _ h k | mult _ _ h k =>
    simp only [specializeVars, Aexp.eval, h, k]

theorem pe_aexp_correct (p : PeState) (a : Aexp) (s : State) :
    a.eval (pe_update s p) = (pe_aexp p a).eval s :=
  (specializeVars_eval p s a).trans ((Aexp.foldConstants_sound (specializeVars p a) s).symm)

/-!
강한 기준을 쓰면 입력을 그대로 돌려주는 "부분 평가기"는 걸러진다. `X`가 `3`임을 알고 있어도 식 `X`의 값은
여전히 전체 상태에 따라 달라지기 때문이다.
-/

example : (Aexp.id X).eval (pe_update ∅ [(X, 3)]) ≠ (Aexp.id X).eval ∅ := by decide

/-!
약한 기준은 강한 기준에서 따라 나온다. `p`와 일치하는 상태는 그 상태를 `p`로 덮어쓴 것과 같기 때문이다.
`TotalMap.ext`는 변수마다 값이 같다는 `pe_consistent_update`를 두 상태 사이의 등식으로 바꾼다.
-/

theorem pe_aexp_correct_weak {s : State} {p : PeState} (h : pe_consistent s p) (a : Aexp) :
    a.eval s = (pe_aexp p a).eval s := by
  have eq : s = pe_update s p := TotalMap.ext (pe_consistent_update h)
  exact (congrArg (fun st => a.eval st) eq).trans (pe_aexp_correct p a s)

/-!
### 불리언 식

불리언 식도 비슷하게 부분 평가한다. 이 언어에는 불리언 변수가 없으므로 실제 절차는 불리언 식의 상수 접기와
같다. 이번에도 산술 부분식 안의 변수를 특수화하는 단계와 상수를 접는 단계로 나눈다.
-/

def specializeGuard (s : PeState) : Bexp → Bexp
  | .bool b => .bool b
  | .eq a b => .eq (specializeVars s a) (specializeVars s b)
  | .neq a b => .neq (specializeVars s a) (specializeVars s b)
  | .le a b => .le (specializeVars s a) (specializeVars s b)
  | .gt a b => .gt (specializeVars s a) (specializeVars s b)
  | .not b => .not (specializeGuard s b)
  | .and b c => .and (specializeGuard s b) (specializeGuard s c)

def pe_bexp (known : PeState) (b : Bexp) : Bexp := (specializeGuard known b).foldConstants

theorem test_pe_bexp1 : pe_bexp [(X,3)] (.not (.le (.id X) (.num 3))) = .bool false := rfl

theorem test_pe_bexp2 (b : Bexp) (h : b = .not (.le (.id X) (.plus (.id X) (.num 1)))) :
    pe_bexp [] b = b := by subst b; rfl

/-!
`pe_bexp`의 정확성은 앞에서 본 `pe_aexp`의 정확성과 같은 방식으로 표현하고, 증명 방법도 같다.
-/

private theorem specializeGuard_eval (p : PeState) (s : State) (b : Bexp) :
    b.eval (pe_update s p) = (specializeGuard p b).eval s := by
  induction b <;> simp_all only [Bexp.eval, specializeGuard, specializeVars_eval]

theorem pe_bexp_correct (p : PeState) (b : Bexp) (s : State) :
    b.eval (pe_update s p) = (pe_bexp p b).eval s :=
  (specializeGuard_eval p s b).trans ((Bexp.foldConstants_sound (specializeGuard p b) s).symm)

/-!
## 루프가 없는 명령의 부분 평가

명령은 어떻게 부분 평가할까? 명령을 완전히 평가하면 초기 상태가 최종 상태로 바뀌듯, 부분 평가하면 초기 부분
상태가 최종 부분 상태로 바뀐다. 다만 상태의 일부만 알기 때문에 정적 단계에서는 명령의 일부를 실행하지 못할
수 있다. 그래서 앞에서 `pe_aexp`와 `pe_bexp`가 각각 잔여 `Aexp`와 잔여 `Bexp`를 반환한 것처럼, 명령을 부분
평가하면 잔여 명령이 나온다.

부분 평가기는 완전한 평가기와 마찬가지로 모든 명령에서 종료하지는 않는다. 모든 명령에서 종료하는 부분
평가기를 만드는 것 자체는 어렵지 않다. 어려운 일은 종료를 보장하면서도 루프 펼치기처럼 원하는 최적화를
자동으로 수행하는 것이다. 소스 프로그램을 고쳐 정적 정보와 동적 정보의 경계를 더 분명히 하면 부분 평가기가
더 많은 경우에 종료하면서 더 많은 최적화를 수행하기도 한다. 이렇게 프로그램을 다듬는 기법을 _바인딩 시점
개선(binding-time improvement)_이라고 한다. 변수의 바인딩 시점은 그 값을 언제 알게 되는지를 가리키며,
정적이거나 동적이다.

지금은 소스 명령과 초기 부분 상태를 받아 잔여 명령과 최종 부분 상태를 내놓는 부분 평가기가 전함수가 아니라는
점을 받아들이자. 완전한 명령 평가에서 했던 것처럼, 종료하지 않을 수 있다는 사실을 귀납적으로 정의한 관계로
나타낸다. 다음과 같이 쓴다.

```
PeCom c p c' q
```

이는 초기 부분 상태 `p`에서 소스 명령 `c`를 부분 평가하면 잔여 명령 `c'`과 최종 부분 상태 `q`를 얻는다는
뜻이다. 예를 들어 빈 부분 상태 `[]`에서 다음 명령을 부분 평가하면

```
X := 3; Y := Z * (X + X)
```

잔여 명령 `Y := Z * 6`과 최종 부분 상태 `[(X, 3)]` 같은 결과가 나와야 한다. 여기서 `X`에 대한 대입은 잔여
명령에 남지 않고 최종 부분 상태에 반영된다.

### 대입

먼저 대입문을 부분 평가하는 방법을 살펴보자. 앞의 소스 프로그램에 있는 두 대입문은 서로 다르게 처리해야
한다. 첫 번째 대입 `X := 3`은 _정적_이다. 우변이 상수이므로(더 일반적으로는 상수로 단순화되므로) 부분
상태에서 `X`의 값을 `3`으로 갱신하고 잔여 코드에는 대입을 남기지 않는다. 정확히는 잔여 명령으로 `skip`을
만든다. 두 번째 대입 `Y := Z * (X + X)`은 _동적_이다. 우변이 상수로 단순화되지 않으므로 이 대입을 잔여 코드에
남기고, 부분 상태에 `Y`가 있으면 제거한다. 이 두 경우를 처리하기 위해 `pe_add`와 `pe_remove`를 정의한다.
앞의 `pe_update`와 마찬가지로 두 함수는 `PeState`를 표현하는 리스트를 직접 다룬다. 두 함수의 동작은
`pe_add_correct`와 `pe_remove_correct`에서 `pe_lookup`으로 읽은 값을 통해 명시한다.
-/

def pe_remove (known : PeState) (x : Ident) : PeState := known.filter (fun p => p.1 != x)

def pe_add (known : PeState) (x : Ident) (n : Nat) : PeState := (x,n) :: pe_remove known x

/-!
`pe_remove`는 `List.filter`로 정의했으므로 걸러 낸 리스트에서 조회한 결과를 먼저 일반적으로 기술한다. 필터가
변수 `x`의 항목을 남기면 조회 결과는 그대로이고, 그렇지 않으면 `none`이다. 뒤에서 여러 변수를 한꺼번에 제거할
때도 이 보조정리를 사용한다.
-/

private theorem filter_lookup (p : PeState) (f : Ident → Bool) (x : Ident) :
    pe_lookup (p.filter (fun entry => f entry.1)) x =
      if f x then pe_lookup p x else none := by
  induction p with
  | nil => cases f x <;> rfl
  | cons entry tail ih =>
    obtain ⟨y, n⟩ := entry
    by_cases eq : y = x
    · subst y
      cases hx : f x <;> simp [hx, ih, pe_lookup]
    · cases hy : f y <;> cases hx : f x <;> simp [hy, hx, ih, eq, pe_lookup]

theorem pe_remove_correct (p : PeState) (x y : Ident) :
    pe_lookup (pe_remove p x) y = if x = y then none else pe_lookup p y := by
  unfold pe_remove
  rw [filter_lookup p (fun z => z != x) y]
  by_cases h : x = y
  · subst y
    simp
  · simp [h, Ne.symm h]

theorem pe_add_correct (p : PeState) (x : Ident) (n : Nat) (y : Ident) :
    pe_lookup (pe_add p x n) y = if x = y then some n else pe_lookup p y := by
  by_cases h : x = y <;> simp [pe_add, pe_lookup, pe_remove_correct, h]

/-!
다음 두 정리는 부분 평가기가 각각 동적 대입과 정적 대입을 올바르게 처리한다는 것을 보일 때 사용한다. 둘 다
상태 사이의 등식이므로 증명은 `TotalMap.ext`로 시작해 임의의 변수 `y`에서 양변을 비교한다.
-/

theorem pe_update_update_remove (s : State) (p : PeState) (x : Ident) (n : Nat) :
    (pe_update s p).update x n = pe_update (s.update x n) (pe_remove p x) := by
  apply TotalMap.ext
  intro y
  change ((pe_update s p).update x n).get y = (pe_update (s.update x n) (pe_remove p x)).get y
  simp only [get_update, pe_update_correct, pe_remove_correct]
  by_cases h : x = y <;> simp only [h, ↓reduceIte] <;> rfl

theorem pe_update_update_add (s : State) (p : PeState) (x : Ident) (n : Nat) :
    (pe_update s p).update x n = pe_update s (pe_add p x n) := by
  apply TotalMap.ext
  intro y
  change ((pe_update s p).update x n).get y = (pe_update s (pe_add p x n)).get y
  simp only [get_update, pe_update_correct, pe_add_correct]
  by_cases h : x = y <;> simp only [h, ↓reduceIte] <;> rfl

/-!
### 조건문

조건문 `if (b) { c } else { d }`를 부분 평가하는 일은 대입보다 까다롭다. `b`가 `true`나 `false`로 단순화되면
어느 분기를 실행할지 알 수 있으므로 그 분기만 따라가면 된다. `b`가 상수로 단순화되지 않으면 두 분기를 모두
따라가야 하는데, 각 분기의 최종 부분 상태가 서로 다를 수 있다.

다음 프로그램을 보면 어디서 문제가 생기는지 알 수 있다.

```
X := 3;
if (Y ≤ 4) {
  Y := 4;
  if (X = Y) { Y := 999 } else { skip }
} else { skip }
```

초기 부분 상태가 비어 있다고 하자. 정적 단계에서는 `Y`와 `4`의 대소 관계를 모르므로 바깥 조건문의 두 분기를
모두 부분 평가해야 한다. 첫 번째 분기에서는 `Y`에 `4`를 대입한다는 사실을 알고, 이 정보를 이용해 코드를 조금
더 단순화할 수도 있다. 반면 `else` 분기에서는 끝까지 `Y`의 정확한 값을 모른다. 이때 최종 부분 상태와 잔여
프로그램은 어떻게 구성해야 할까?

이런 동적 조건문을 처리하는 한 가지 방법은 두 분기의 최종 부분 상태에서 공통된 부분만 남기는 것이다. 이
예에서 `[(Y, 4), (X, 3)]`과 `[(X, 3)]`의 교집합은 `[(X, 3)]`이므로 이것이 전체 조건문의 최종 부분 상태가 된다.
`Y`가 `4`라는 정보를 버린 만큼 첫 번째 분기의 끝에 `Y := 4`를 추가해야 한다. 그러면 잔여 프로그램은 다음과
같은 형태가 된다.

```
skip;
if (Y ≤ 4) {
  skip;
  skip;
  Y := 4
} else { skip }
```

이 경우를 구현하려면 보조 함수가 몇 개 필요하다. 두 `PeState`의 교집합을 계산하고 두 상태의 차이를 대입문의
열로 바꿔야 한다.

먼저 주어진 변수에서 두 `PeState`가 서로 다른 값을 나타내는지 계산한다. `pe_disagree_domain`에서는 두
`PeState` 중 적어도 하나에 나타나는 변수에서만 차이가 날 수 있다는 것을 증명한다.
-/

def pe_disagree_at (p q : PeState) (x : Ident) := pe_lookup p x != pe_lookup q x

theorem pe_disagree_domain {p q : PeState} {x : Ident} (h : pe_disagree_at p q x = true) :
    x ∈ p.map Prod.fst ++ q.map Prod.fst := by
  apply List.mem_append.mpr
  cases hp : pe_lookup p x with
  | some n => exact Or.inl (pe_domain hp)
  | none =>
    cases hq : pe_lookup q x with
    | some n => exact Or.inr (pe_domain hq)
    | none => simp [pe_disagree_at, hp, hq] at h

/-!
`pe_compare`는 주어진 두 `PeState`가 일치하지 않는 변수를 나열한다. `pe_compare_correct`가 이 목록의 정확성을
보장한다. 변수가 목록에 들어 있을 필요충분조건은 두 `PeState`가 그 변수에서 일치하지 않는다는 것이다. 아울러
`pe_unique`로 목록의 중복을 제거한다.
-/

def pe_unique : List Ident → List Ident
  | [] => []
  | x :: xs => x :: (pe_unique xs).filter (fun y => y != x)

theorem pe_unique_correct (xs : List Ident) (x : Ident) : x ∈ xs ↔ x ∈ pe_unique xs := by
  induction xs with
  | nil => simp [pe_unique]
  | cons y ys ih =>
    by_cases h : x = y <;> simp [pe_unique, h, ih.symm]

def pe_compare (p q : PeState) : List Ident :=
  pe_unique ((p.map Prod.fst ++ q.map Prod.fst).filter (pe_disagree_at p q))

theorem pe_compare_correct (p q : PeState) (x : Ident) :
    pe_lookup p x = pe_lookup q x ↔ x ∉ pe_compare p q := by
  unfold pe_compare
  rw [← pe_unique_correct, List.mem_filter]
  constructor
  · intro eq pair
    simp [pe_disagree_at, eq] at pair
  · intro h
    by_cases eq : pe_lookup p x = pe_lookup q x
    · exact eq
    · have diff : pe_disagree_at p q x = true := by simp [pe_disagree_at, eq]
      exact False.elim (h ⟨pe_disagree_domain diff, diff⟩)

/-!
두 부분 상태의 교집합은 두 상태가 일치하지 않는 변수를 한쪽 상태에서 모두 제거한 결과다. 여러 변수를
한꺼번에 제거하도록 `pe_removes`를 정의한다. 앞의 `pe_remove`처럼 `List.filter`로 정의하므로 그 동작도
`filter_lookup`으로 기술할 수 있다.

`pe_compare_removes`에 따르면 두 부분 상태 중 어느 쪽에서 변수를 제거하든 교집합에서 `pe_lookup`으로 조회한
값은 같다. `pe_update` 역시 부분 상태에서 `pe_lookup`으로 읽을 수 있는 값만 사용하므로 어느 쪽에서 제거했는지는
결과에 영향을 주지 않는다. 이 성질을 나타내는 `pe_compare_update`를 곧 정확성 증명에 사용한다.
-/

def pe_removes (p : PeState) (xs : List Ident) := p.filter (fun pair => !xs.contains pair.1)

theorem pe_removes_correct (p : PeState) (xs : List Ident) (x : Ident) :
    pe_lookup (pe_removes p xs) x = if xs.contains x then none else pe_lookup p x := by
  unfold pe_removes
  rw [filter_lookup p (fun y => !xs.contains y) x]
  cases h : xs.contains x <;> rfl

theorem pe_compare_removes (p q : PeState) (x : Ident) :
    pe_lookup (pe_removes p (pe_compare p q)) x = pe_lookup (pe_removes q (pe_compare p q)) x := by
  by_cases h : x ∈ pe_compare p q
  · simp [pe_removes_correct, h]
  · simp [pe_removes_correct, h, (pe_compare_correct p q x).mpr h]

theorem pe_compare_update (p q : PeState) (s : State) :
    pe_update s (pe_removes p (pe_compare p q)) = pe_update s (pe_removes q (pe_compare p q)) := by
  apply TotalMap.ext
  intro x
  change (pe_update s _).get x = (pe_update s _).get x
  simp only [pe_update_correct]
  rw [pe_compare_removes p q x]

/-!
마지막으로 두 부분 상태의 차이를 대입문들의 열로 바꾸는 `assign`을 정의한다. 구체적으로 `assign p xs`는
`xs`에 나열된 변수 가운데 `p`가 값을 아는 변수마다 대입문을 하나씩 만들고, 나머지 변수에 대해서는 아무것도
만들지 않는다.
-/

def assign (known : PeState) : List Ident → Com
  | [] => .skip
  | x :: xs => match pe_lookup known x with
    | some n => .seq (assign known xs) (.asgn x (.num n))
    | none => assign known xs

/-!
`assign`이 만든 명령은 대입문들을 순서대로 실행할 뿐이므로 항상 종료한다. 아래의 전함수 `assigned`는 그 명령이
동적 상태를 어떻게 바꾸는지 계산한다. `assign_removes`는 부분 상태에서 변수를 제거한 효과를 이렇게 생성한
대입문들이 정확히 보완한다는 것을 보인다.
-/

def assigned (p : PeState) (xs : List Ident) (s : State) : State :=
  ⟨fun x => if xs.contains x then (pe_lookup p x).getD (s.get x) else s.get x⟩

theorem assign_removes (p : PeState) (xs : List Ident) (s : State) :
    pe_update s p = pe_update (assigned p xs s) (pe_removes p xs) := by
  apply TotalMap.ext
  intro x
  change (pe_update s p).get x = (pe_update _ _).get x
  simp only [pe_update_correct, pe_removes_correct]
  change (pe_lookup p x).getD (s.get x) =
    (if xs.contains x then none else pe_lookup p x).getD
      (if xs.contains x then (pe_lookup p x).getD (s.get x) else s.get x)
  cases h : xs.contains x <;> rfl

/-!
`assign p xs`를 실행한 효과가 실제로 `assigned p xs`의 계산 결과와 같은지도 확인해야 한다. 평가 규칙은 갱신을
거듭해 상태를 만들지만 `assigned`는 함수 하나로 상태를 정의하므로, 우선은 변수마다 값이 같다는 것만 보일 수
있다. `ceval_extensionality`를 쓰면 평가의 최종 상태를 모든 변수의 값이 같은 다른 상태로 바꿀 수 있다.
`eval_assign`은 `xs`에 대한 귀납법으로 증명하며, `p`가 첫 번째 변수의 값을 아는지에 따라 경우를 나눈다.
-/

theorem ceval_extensionality {c : Com} {s t u : State}
    (run : Com.EvalR c s t) (eq : ∀ x, t.get x = u.get x) : Com.EvalR c s u :=
  (TotalMap.ext eq) ▸ run

theorem eval_assign (p : PeState) (xs : List Ident) (s : State) :
    Com.EvalR (assign p xs) s (assigned p xs s) := by
  induction xs with
  | nil =>
    apply ceval_extensionality Com.EvalR.skip
    intro x
    rfl
  | cons x xs ih =>
    cases hp : pe_lookup p x with
    | none =>
      rw [assign, hp]
      apply ceval_extensionality ih
      intro y
      by_cases h : x = y
      · subst y
        simp [assigned, TotalMap.get, hp]
      · simp [assigned, TotalMap.get, Ne.symm h]
    | some n =>
      rw [assign, hp]
      apply Com.EvalR.seq ih
      apply ceval_extensionality (Com.EvalR.asgn (n := n) rfl)
      intro y
      rw [get_update]
      by_cases h : x = y
      · subst y
        simp [assigned, TotalMap.get, hp]
      · simp [assigned, TotalMap.get, h, Ne.symm h]

/-!
### 부분 평가 관계

이제 루프가 없는 명령의 부분 평가기를 귀납적 관계로 정의할 수 있다. `dynamicAsgn`과 `dynamicIf`에 들어 있는
부등 조건은 부분 평가의 결과가 하나로 정해지도록 하는 데 필요하다. 정확성을 보이는 데는 이 조건이 필요하지
않다.

`dynamicIf`에서는 두 분기 모두 `q`와 `r`이 일치하지 않는 변수의 값을 저장하는 `assign`으로 끝난다. 최종 부분
상태는 `q`에서 그 변수들을 제거하고 남은 상태다. `whileDo`에 해당하는 생성자가 없으므로 아직 루프와 관계를
맺는 잔여 명령은 없다.
-/

inductive PeCom : Com → PeState → Com → PeState → Prop where
  | skip : PeCom .skip p .skip p
  | staticAsgn : pe_aexp p a = .num n → PeCom (.asgn x a) p .skip (pe_add p x n)
  | dynamicAsgn : pe_aexp p a = a' → (∀ n, a' ≠ .num n) →
      PeCom (.asgn x a) p (.asgn x a') (pe_remove p x)
  | seq : PeCom c p c' q → PeCom d q d' r → PeCom (.seq c d) p (.seq c' d') r
  | ifTrue : pe_bexp p b = .bool true → PeCom c p c' q → PeCom (.cond b c d) p c' q
  | ifFalse : pe_bexp p b = .bool false → PeCom d p d' q → PeCom (.cond b c d) p d' q
  | dynamicIf : pe_bexp p b ≠ .bool true → pe_bexp p b ≠ .bool false →
      PeCom c p c' q → PeCom d p d' r →
      PeCom (.cond b c d) p
        (.cond (pe_bexp p b) (.seq c' (assign q (pe_compare q r)))
          (.seq d' (assign r (pe_compare q r)))) (pe_removes q (pe_compare q r))

/-!
### 예제

아래는 부분 평가기를 사용하는 예다. 유도는 `PeCom`의 생성자로 만든 항이다. `pe_aexp`와 `pe_bexp`에 관한 전제는
양변이 같은 식으로 계산되므로 `rfl`로 증명하고, 부등 전제는 서로 다른 생성자가 같을 수 없으므로 `intro`와
`cases`로 증명한다. 여기서는 유도를 손으로 작성한다. `PeCom`을 자동 부분 평가에 사용하려면 생성자를 골라 주는
전술이나 함수가 더 필요하다. 구현하기 어렵지는 않지만 여기서는 필요하지 않다.
-/

theorem pe_example1 :
    PeCom (.seq (.asgn X (.num 3)) (.asgn Y (.mult (.id Z) (.plus (.id X) (.id X))))) []
      (.seq .skip (.asgn Y (.mult (.id Z) (.num 6)))) [(X,3)] := by
  apply PeCom.seq (PeCom.staticAsgn rfl)
  exact PeCom.dynamicAsgn rfl (by intro n h; cases h)

theorem pe_example2 :
    PeCom (.seq (.asgn X (.num 3)) (.cond (.le (.id X) (.num 4)) (.asgn X (.num 4)) .skip)) []
      (.seq .skip .skip) [(X,4)] :=
  .seq (.staticAsgn rfl) (.ifTrue rfl (.staticAsgn rfl))

/-!
마지막 예제는 조건문을 설명할 때 본 프로그램이다. `onTrue`는 첫 번째 분기를 특수화한다. `Y`가 `4`가 되어 안쪽
조건 `X = Y`가 `false`로 접히므로 `skip`만 남는다. 이어서 `dynamicIf`가 대입 `Y := 4`를 추가하고 부분 상태에서
`Y`를 제거한다.
-/

open scoped Com in
theorem pe_example3 :
    PeCom
      (imp { X := 3; if (Y ≤ 4) { Y := 4; if (X = Y) { Y := 999 } else { skip } } else { skip } })
      []
      (.seq .skip (.cond (bexp {Y ≤ 4})
        (.seq (.seq .skip .skip) (.seq .skip (imp {Y := 4}))) (.seq .skip .skip)))
      [(X,3)] := by
  have onTrue : PeCom (imp { Y := 4; if (X = Y) { Y := 999 } else { skip } })
      [(X,3)] (.seq .skip .skip) [(Y,4),(X,3)] :=
    .seq (.staticAsgn rfl) (.ifFalse rfl .skip)
  exact .seq (.staticAsgn rfl) (.dynamicIf
    (by intro h; cases h) (by intro h; cases h) onTrue (.skip (p := [(X,3)])))

/-!
### 부분 평가의 정확성

이제 이 부분 평가기가 정확하다는 것을 증명하자. 잔여 명령 `c`와 최종 부분 상태 `p`를 실행한다는 것은 동적 상태
`s`에서 `c`를 실행한 뒤, 그 결과 상태를 `p`로 덮어쓴다는 뜻이다. 이를 `pe_ceval c p s t`로 나타낸다.
-/

def pe_ceval (c : Com) (p : PeState) (s t : State) : Prop :=
  ∃ mid, Com.EvalR c s mid ∧ pe_update mid p = t

/-!
정확성을 동치로 나타낼 것이므로 평가도 동치로 기술해 두면 편리하다. 처음 네 보조정리는 `skip`, 대입, 그리고
조건의 값을 아는 조건문에 대해 이 일을 한다. 왼쪽에서 오른쪽으로 가는 방향에서는 `cases`로 평가를 분석하거나
`ceval_deterministic`을 사용한다. 다음 두 보조정리는 조건문에 관한 사실을 `pe_ceval`로 옮긴다.
-/

private theorem run_skip_eq (s t : State) : Com.EvalR .skip s t ↔ s = t := by
  constructor
  · intro h
    cases h
    rfl
  · rintro rfl
    exact .skip

private theorem run_asgn_eq (x : Ident) (a : Aexp) (s t : State) :
    Com.EvalR (.asgn x a) s t ↔ s.update x (a.eval s) = t := by
  constructor
  · intro run
    exact ceval_deterministic (.asgn rfl) run
  · rintro rfl
    exact .asgn rfl

private theorem run_if_true {b : Bexp} {c d : Com} {s t : State}
    (hb : b.eval s = true) : Com.EvalR (.cond b c d) s t ↔ Com.EvalR c s t := by
  constructor
  · intro run
    cases run with
    | ifTrue _ h => exact h
    | ifFalse h _ => simp [hb] at h
  · exact .ifTrue hb

private theorem run_if_false {b : Bexp} {c d : Com} {s t : State}
    (hb : b.eval s = false) : Com.EvalR (.cond b c d) s t ↔ Com.EvalR d s t := by
  constructor
  · intro run
    cases run with
    | ifTrue h _ => simp [hb] at h
    | ifFalse _ h => exact h
  · exact .ifFalse hb

private theorem residual_if_true {b : Bexp} {c d : Com} {p : PeState} {s t : State}
    (hb : b.eval s = true) : pe_ceval (.cond b c d) p s t ↔ pe_ceval c p s t := by
  simp only [pe_ceval, run_if_true hb]

private theorem residual_if_false {b : Bexp} {c d : Com} {p : PeState} {s t : State}
    (hb : b.eval s = false) : pe_ceval (.cond b c d) p s t ↔ pe_ceval d p s t := by
  simp only [pe_ceval, run_if_false hb]

/-!
`residual_assign`은 `dynamicIf`에서 각 분기의 끝부분을 처리한다. 잔여 명령에 `assign p xs`를 추가하는 일과 부분
상태에서 `xs`를 제거하는 일은 서로 상쇄된다. 왼쪽에서 오른쪽으로 갈 때는 평가가 결정적이라는 사실로부터
대입문들이 `assigned`가 계산한 상태에서 끝났음을 알 수 있다. 두 방향 모두 `assign_removes`가 두 최종 상태를
이어 준다.
-/

private theorem residual_assign (c : Com) (p : PeState) (xs : List Ident) (s t : State) :
    pe_ceval (.seq c (assign p xs)) (pe_removes p xs) s t ↔ pe_ceval c p s t := by
  constructor
  · rintro ⟨out, run, eq⟩
    cases run with
    | seq hc ha =>
      have hout := ceval_deterministic ha (by apply eval_assign)
      rw [hout] at eq
      exact ⟨_, hc, (by rw [assign_removes p xs]; exact eq)⟩
  · rintro ⟨mid, hc, rfl⟩
    refine ⟨assigned p xs mid, .seq hc ?_, ?_⟩
    · apply eval_assign
    · rw [← assign_removes]

/-!
이 장의 핵심 정리다. 정리를 이 형태로 표현하는 방법을 제안한 David Menendez에게 감사한다.

증명은 `PeCom c p r q`의 유도에 대한 귀납법으로 진행한다. `s`와 `t`를 일반화하고 두 방향을 한꺼번에 증명한다.

- `skip`과 대입에서는 `simp only`가 위의 동치로 양변을 고쳐 쓴다. 그러면 상수나 잔여 우변이 올바르게 저장된다는
  것만 남는데, 이는 `pe_aexp_correct`에 `pe_update_update_add`나 `pe_update_update_remove`를 더하면 된다.
- `seq`에서는 첫 번째 귀납 가설이 중간 전체 상태를 중간 동적 상태에 `q`를 덮어쓴 상태로 바꾼다. 두 번째 귀납
  가설은 바로 그 상태에서 시작한다.
- `ifTrue`와 `ifFalse`에서는 `pe_bexp_correct`에 따라 원래 조건의 값이 정적으로 알아낸 값과 같다. 따라서 원래
  조건문은 선택한 분기처럼 동작한다.
- `dynamicIf`에서는 `s`에서 잔여 조건이 갖는 값 `hg`에 따라 경우를 나눈다. `pe_bexp_correct`에 따라 원래 조건의
  값도 같으므로 두 조건문을 모두 해당 분기로 바꿀 수 있고, 추가한 대입문은 `residual_assign`으로 없앤다. 최종
  부분 상태는 `q`로 표현되어 있다. 그래서 `false`인 경우에는 먼저 `pe_compare_update`로 `r`을 쓰는 형태로 바꾼다.
  이것이 `hmerged` 단계다.
-/

theorem pe_com_correct {c r : Com} {p q : PeState} (spec : PeCom c p r q) (s t : State) :
    Com.EvalR c (pe_update s p) t ↔ pe_ceval r q s t := by
  induction spec generalizing s t with
  | skip =>
    simp only [pe_ceval, run_skip_eq, exists_eq_left']
  | staticAsgn ha =>
    simp only [pe_ceval, run_asgn_eq, run_skip_eq, exists_eq_left', pe_aexp_correct, ha,
      Aexp.eval_num, pe_update_update_add]
  | dynamicAsgn ha _ =>
    simp only [pe_ceval, run_asgn_eq, exists_eq_left', pe_aexp_correct, ha,
      pe_update_update_remove]
  | seq _ _ ih₁ ih₂ =>
    constructor
    · intro run
      cases run with
      | seq left right =>
        obtain ⟨mid, hc, hmid⟩ := (ih₁ _ _).mp left
        subst_vars
        obtain ⟨out, hd, hout⟩ := (ih₂ _ _).mp right
        exact ⟨out, .seq hc hd, hout⟩
    · rintro ⟨out, run, hout⟩
      cases run with
      | seq hc hd =>
        exact .seq ((ih₁ _ _).mpr ⟨_, hc, rfl⟩) ((ih₂ _ _).mpr ⟨_, hd, hout⟩)
  | @ifTrue p b c c' q d hb _ ih =>
    have guard : b.eval (pe_update s p) = true := by rw [pe_bexp_correct, hb] <;> rfl
    exact (run_if_true guard).trans (ih s t)
  | @ifFalse p b d d' q c hb _ ih =>
    have guard : b.eval (pe_update s p) = false := by rw [pe_bexp_correct, hb] <;> rfl
    exact (run_if_false guard).trans (ih s t)
  | @dynamicIf p b c c' q d d' r _ _ _ _ ih₁ ih₂ =>
    cases hg : (pe_bexp p b).eval s with
    | true =>
      have guard := (pe_bexp_correct p b s).trans hg
      rw [run_if_true guard, residual_if_true hg, residual_assign]
      exact ih₁ s t
    | false =>
      have guard := (pe_bexp_correct p b s).trans hg
      rw [run_if_false guard, residual_if_false hg]
      have hmerged : ∀ u, pe_update u (pe_removes q (pe_compare q r)) =
          pe_update u (pe_removes r (pe_compare q r)) := by
        intro u
        apply pe_compare_update
      change _ ↔ ∃ u, _ ∧ pe_update u (pe_removes q (pe_compare q r)) = t
      simp only [hmerged]
      exact (ih₂ s t).trans (residual_assign _ _ _ _ _).symm

/-!
두 방향에는 각각 이름이 있다. _건전성_은 잔여 프로그램이 내는 결과를 원래 프로그램도 낸다는 뜻이고,
_완전성_은 그 역이다.
-/

theorem pe_com_sound {c r : Com} {p q : PeState} (spec : PeCom c p r q) {s t : State}
    (run : pe_ceval r q s t) : Com.EvalR c (pe_update s p) t :=
  (pe_com_correct spec s t).mpr run

theorem pe_com_complete {c r : Com} {p q : PeState} (spec : PeCom c p r q) {s t : State}
    (run : Com.EvalR c (pe_update s p) t) : pe_ceval r q s t :=
  (pe_com_correct spec s t).mp run

/-!
## 루프의 부분 평가

앞에서 정의한 부분 평가 관계 `PeCom`을 루프까지 확장하는 일은 언뜻 간단해 보인다. 실제로 쉽게 처리할 수 있는
루프도 많다. 예를 들어 다음과 같이 제곱을 반복하는 루프를 보자.

```
while (1 ≤ X) {
  Y := Y * Y;
  X := X - 1
}
```

정적 단계에서 `X`와 `Y`의 값을 둘 다 모르면 루프 전체가 동적이므로 잔여 명령도 원래 루프와 같아야 한다. 반면
`X`의 값을 알고 `Y`의 값을 모르면 루프를 끝까지 펼칠 수 있다. 예를 들어 잔여 명령이 다음과 같아진다.

```
Y := Y * Y;
Y := Y * Y;
Y := Y * Y
```

위 코드는 `X`가 처음에 `3`이고 끝에 `0`이 되는 경우다. 일반적으로 루프 본문의 최종 부분 상태가 초기 부분
상태와 같거나 루프의 조건을 정적으로 판정할 수 있으면 부분 평가가 쉽다.

반면 원하는 잔여 프로그램을 Imp로 표현하기 어려운 루프도 있다. 다음은 `Y`가 짝수인지 홀수인지 판별하는
프로그램이다.

```
X := 0;
while (1 ≤ Y) {
  Y := Y - 1;
  X := 1 - X
}
```

루프가 반복될 때마다 `X`의 값은 `0`과 `1` 사이를 오간다. 이때는 루프를 끝까지 펼치기보다 _두 번의 반복을 한
번으로_ 묶어 다음과 같은 코드를 얻고 싶다.

```
while (1 ≤ Y) {
  Y := Y - 1;
  if (1 ≤ Y) {
    Y := Y - 1
  } else {
    X := 1; EXIT
  }
};
X := 0
```

아쉽게도 Imp에는 `EXIT` 명령이 없다. 언어에 제어 구조를 추가하지 않는 한 루프 조건을 여러 번 검사하거나 플래그
변수를 두는 것이 최선이다. 둘 다 썩 만족스럽지는 않다.

그래도 잠시 Imp 명령을 직접 부분 평가하는 방법을 시도해 보자. `PeCom` 관계에 명령 인자 `k`를 하나 더 두어,
나중에 다시 루프로 묶을 명령을 기록한다. 즉 `PeCom c p c' q k`는 `p`에서 `c`를 부분 평가하면 `c'`과 `q`를 얻고,
그 뒤에 명령 `k`를 더 실행해야 한다는 뜻이다. 남은 일이 없으면 `k`는 `skip`이다. 새 관계는 별도의 이름공간
`Loop`에 두므로 같은 이름을 다시 쓸 수 있다.

루프가 없는 명령의 생성자는 앞과 같다. 나머지 생성자는 루프 `while (b) { c }`를 다룬다.

- `whileFalse`: 조건이 정적으로 거짓이므로 루프가 사라진다.
- `whileTrue`: 조건이 정적으로 참이다. 루프를 한 번 펼치고 새 부분 상태에서 루프를 이어서 처리한다.
- `dynamicWhile`: 조건의 값을 모른다. 조건문 안에서 루프를 한 번 펼치고, `dynamicIf`에서처럼 `assign`과
  `pe_removes`로 두 최종 부분 상태를 맞춘다.
- `fixedEnd`: 펼치기를 멈추고 루프 자체를 `k`로 넘긴다.
- `fixed`: 몇 번 펼친 뒤 처음의 부분 상태로 돌아왔고(`pe_compare p r = []`) 루프가 넘어왔다. 펼친 반복들을 잔여
  루프 하나로 다시 묶는다.
- `fixedLoop`: 같은 상황에서 조건이 정적으로 참이다. 이 루프는 종료하지 않으므로 잔여 명령은
  `while (true) { skip }`이다. 무한 루프에 빠지므로 실제로는 프로그램의 나머지 부분을 버려도 된다. 그러려면 잔여
  명령을 `skip`으로 하고 `while (true) { skip }`을 `k`로 내놓으면 된다.

루프가 없는 관계와 달리 이 관계는 결정적이지 않다. `whileTrue`나 `dynamicWhile`로 계속 펼칠 수 있는 곳에서도
`fixedEnd`를 적용할 수 있다. 언제 멈출지는 관계가 정하지 않는다.
-/

namespace Loop

inductive PeCom : Com → PeState → Com → PeState → Com → Prop where
  | skip : PeCom .skip p .skip p .skip
  | staticAsgn : pe_aexp p a = .num n → PeCom (.asgn x a) p .skip (pe_add p x n) .skip
  | dynamicAsgn : pe_aexp p a = a' → (∀ n, a' ≠ .num n) →
      PeCom (.asgn x a) p (.asgn x a') (pe_remove p x) .skip
  | seq : PeCom c p c' q .skip → PeCom d q d' r k → PeCom (.seq c d) p (.seq c' d') r k
  | ifTrue : pe_bexp p b = .bool true → PeCom c p c' q k → PeCom (.cond b c d) p c' q k
  | ifFalse : pe_bexp p b = .bool false → PeCom d p d' q k → PeCom (.cond b c d) p d' q k
  | dynamicIf : pe_bexp p b ≠ .bool true → pe_bexp p b ≠ .bool false →
      PeCom c p c' q k → PeCom d p d' r k →
      PeCom (.cond b c d) p
        (.cond (pe_bexp p b) (.seq c' (assign q (pe_compare q r)))
          (.seq d' (assign r (pe_compare q r)))) (pe_removes q (pe_compare q r)) k
  | whileFalse : pe_bexp p b = .bool false → PeCom (.whileDo b c) p .skip p .skip
  | whileTrue : pe_bexp p b = .bool true → PeCom c p c' q .skip →
      PeCom (.whileDo b c) q d' r k → pe_compare p r ≠ [] →
      PeCom (.whileDo b c) p (.seq c' d') r k
  | dynamicWhile : pe_bexp p b ≠ .bool false → pe_bexp p b ≠ .bool true →
      PeCom c p c' q .skip → PeCom (.whileDo b c) q d' r k → pe_compare p r ≠ [] →
      (k = .skip ∨ k = .whileDo b c) →
      PeCom (.whileDo b c) p (.cond (pe_bexp p b)
        (.seq c' (.seq d' (assign r (pe_compare p r)))) (assign p (pe_compare p r)))
        (pe_removes p (pe_compare p r)) k
  | fixedEnd : pe_bexp p b ≠ .bool false → PeCom (.whileDo b c) p .skip p (.whileDo b c)
  | fixedLoop : pe_bexp p b = .bool true → PeCom c p c' q .skip →
      PeCom (.whileDo b c) q d' r (.whileDo b c) → pe_compare p r = [] →
      PeCom (.whileDo b c) p (.whileDo (.bool true) .skip) p .skip
  | fixed : pe_bexp p b ≠ .bool false → pe_bexp p b ≠ .bool true → PeCom c p c' q .skip →
      PeCom (.whileDo b c) q d' r (.whileDo b c) → pe_compare p r = [] →
      PeCom (.whileDo b c) p (.whileDo (pe_bexp p b) (.seq c' d')) p .skip

/-!
### 예제

첫 번째 루프는 제곱을 반복하는 루프다. 아는 값이 없으면 본문을 한 번 거친 뒤 다시 빈 부분 상태로 돌아온다.
따라서 `fixedEnd`로 바로 멈추고 `fixed`로 루프를 묶는다. 끝에 붙은 `skip`을 빼면 잔여 루프는 원래 루프와 같다.
-/

def square_loop : Com :=
  .whileDo (.le (.num 1) (.id X))
    (.seq (.asgn Y (.mult (.id Y) (.id Y))) (.asgn X (.minus (.id X) (.num 1))))

open scoped Com

private def squareY := imp {Y := Y * Y}
private def decrementX := imp {X := X - 1}

theorem pe_loop_example1 :
    PeCom square_loop [] (.whileDo (bexp {1 ≤ X}) (.seq (.seq squareY decrementX) .skip)) [] .skip := by
  have hy : PeCom squareY [] squareY [] .skip :=
    .dynamicAsgn rfl (by intro n h; cases h)
  have hx : PeCom decrementX [] decrementX [] .skip :=
    .dynamicAsgn rfl (by intro n h; cases h)
  have stop : PeCom square_loop [] .skip [] square_loop :=
    .fixedEnd (by intro h; cases h)
  exact .fixed (by intro h; cases h) (by intro h; cases h) (.seq hy hx) stop rfl

/-!
`X`가 `3`이면 조건이 정적이므로 루프를 끝까지 펼친다. 한 번 펼치면 `X`의 정적 값이 하나 줄고, `Y`의 제곱만 잔여
프로그램에 남는다. `specializeSquareStep`이 이 한 단계를 나타낸다.
-/

private theorem specializeSquareStep (n : Nat) :
    PeCom (.seq squareY decrementX) [(X,n+1)] (.seq squareY .skip) [(X,n)] .skip := by
  have hy : PeCom squareY [(X,n+1)] squareY [(X,n+1)] .skip :=
    .dynamicAsgn rfl (by intro m h; cases h)
  exact .seq hy (.staticAsgn rfl)

theorem pe_loop_example2 :
    PeCom (.seq (imp {X := 3}) square_loop) []
      (.seq .skip (.seq (.seq squareY .skip)
        (.seq (.seq squareY .skip) (.seq (.seq squareY .skip) .skip)))) [(X,0)] .skip := by
  have done : PeCom square_loop [(X,0)] .skip [(X,0)] .skip := .whileFalse rfl
  have once : PeCom square_loop [(X,1)] _ [(X,0)] .skip :=
    .whileTrue rfl (specializeSquareStep 0) done (by decide)
  have twice : PeCom square_loop [(X,2)] _ [(X,0)] .skip :=
    .whileTrue rfl (specializeSquareStep 1) once (by decide)
  exact .seq (.staticAsgn rfl)
    (.whileTrue rfl (specializeSquareStep 2) twice (by decide))

/-!
다음 예에서는 `Z`가 정적이지만 조건 `X ≠ 0`은 동적이다. `Z`의 값을 아는 동안에는 실행 시점에 `Z`에 대입할 필요가
없으므로(`specializeSubtractBody`), 한 번 펼칠 때마다 `X`만 줄이는 조건문이 생긴다. `Z`가 `0`이 되면 `Nat`의
뺄셈은 0에서 멈추므로 본문을 실행해도 `Z`는 그대로 `0`이다. 여기가 고정점이고, 나머지는 잔여 루프가 된다. 분기마다
`Z`의 마지막 값이 다르므로 `dynamicWhile`은 대입문으로 값을 저장하고 `Z`의 정보를 버린다. 최종 부분 상태는 비어
있다. `h₁`과 `h₂`는 `zero`에서 시작해 안쪽부터 바깥쪽으로 유도를 만든다.
-/

private theorem specializeSubtractBody (n : Nat) :
    PeCom subtract_slowly_body [(Z,n)] (.seq .skip decrementX) [(Z,n-1)] .skip := by
  have hx : PeCom decrementX [(Z,n-1)] decrementX [(Z,n-1)] .skip :=
    .dynamicAsgn rfl (by intro m h; cases h)
  exact .seq (.staticAsgn rfl) hx

theorem pe_loop_example3 :
    let guard := bexp {X ≠ 0}
    let body := Com.seq .skip decrementX
    let fixed := Com.whileDo guard (.seq body .skip)
    let writeZ := fun n => Com.seq .skip (.asgn Z (.num n))
    let one := Com.cond guard (.seq body (.seq fixed (writeZ 0))) (writeZ 1)
    let two := Com.cond guard (.seq body (.seq one .skip)) (writeZ 2)
    let three := Com.cond guard (.seq body (.seq two .skip)) (writeZ 3)
    PeCom (.seq (imp {Z := 3}) subtract_slowly) [] (.seq .skip three) [] .skip := by
  let guard := bexp {X ≠ 0}
  let body := Com.seq .skip decrementX
  let fixed := Com.whileDo guard (.seq body .skip)
  let writeZ := fun n => Com.seq .skip (.asgn Z (.num n))
  let one := Com.cond guard (.seq body (.seq fixed (writeZ 0))) (writeZ 1)
  let two := Com.cond guard (.seq body (.seq one .skip)) (writeZ 2)
  have stop : PeCom subtract_slowly [(Z,0)] .skip [(Z,0)] subtract_slowly :=
    .fixedEnd (by intro h; cases h)
  have zero : PeCom subtract_slowly [(Z,0)] fixed [(Z,0)] .skip :=
    .fixed (by intro h; cases h) (by intro h; cases h) (specializeSubtractBody 0) stop rfl
  have h₁ : PeCom subtract_slowly [(Z,1)] one [] .skip :=
    .dynamicWhile (by intro h; cases h) (by intro h; cases h)
      (specializeSubtractBody 1) zero (by decide) (.inl rfl)
  have h₂ : PeCom subtract_slowly [(Z,2)] two [] .skip :=
    .dynamicWhile (by intro h; cases h) (by intro h; cases h)
      (specializeSubtractBody 2) h₁ (by decide) (.inl rfl)
  exact .seq (.staticAsgn rfl) (.dynamicWhile (by intro h; cases h) (by intro h; cases h)
    (specializeSubtractBody 3) h₂ (by decide) (.inl rfl))

/-!
마지막 예에서는 `X`가 `0`과 `1` 사이를 오가고 조건은 정적으로 항상 참이다. 두 번 펼치면 다시 `X = 0`이 되므로
`fixedLoop`가 무한 루프임을 알아낸다.
-/

theorem pe_loop_example4 :
    PeCom (imp {X := 0; while (X ≤ 2) { X := 1 - X }}) []
      (.seq .skip (.whileDo (.bool true) .skip)) [(X,0)] .skip := by
  let body := imp { X := 1 - X }
  let loop := Com.whileDo (bexp {X ≤ 2}) body
  have flip₀ : PeCom body [(X,0)] .skip [(X,1)] .skip := .staticAsgn rfl
  have flip₁ : PeCom body [(X,1)] .skip [(X,0)] .skip := .staticAsgn rfl
  have stop : PeCom loop [(X,0)] .skip [(X,0)] loop := .fixedEnd (by intro h; cases h)
  have second : PeCom loop [(X,1)] (.seq .skip .skip) [(X,0)] loop :=
    .whileTrue rfl flip₁ stop (by decide)
  exact .seq (.staticAsgn rfl) (.fixedLoop rfl flip₀ second rfl)

/-!
### 정확성

이 부분 평가기는 루프를 n회분씩 펼칠 수 있다. 여기서 n은 1보다 큰 유한한 정수다. 따라서 정확성을 증명할 때는
동적 평가의 구조에 대한 귀납법 대신, 동적 평가가 루프 본문에 진입하는 횟수에 대한 귀납법을 사용한다.

`EvalCount c s t n`은 평가 관계에 그 횟수 `n`을 더한 것이다. 횟수에 1을 더하는 생성자는 `whileTrue`뿐이다.
-/

inductive EvalCount : Com → State → State → Nat → Prop where
  | skip : EvalCount .skip s s 0
  | asgn {a : Aexp} {s : State} : EvalCount (.asgn x a) s (s.update x (a.eval s)) 0
  | seq : EvalCount c s t n → EvalCount d t u m → EvalCount (.seq c d) s u (n+m)
  | ifTrue {b : Bexp} : b.eval s = true → EvalCount c s t n → EvalCount (.cond b c d) s t n
  | ifFalse {b : Bexp} : b.eval s = false → EvalCount d s t n → EvalCount (.cond b c d) s t n
  | whileFalse {b : Bexp} : b.eval s = false → EvalCount (.whileDo b c) s s 0
  | whileTrue {b : Bexp} : b.eval s = true → EvalCount c s t n →
      EvalCount (.whileDo b c) t u m → EvalCount (.whileDo b c) s u (n+m+1)

/-!
횟수를 잊으면 보통의 평가가 되고, 모든 평가에는 대응하는 횟수가 있다.
-/

theorem ceval_count_sound {c : Com} {s t : State} {n : Nat} (run : EvalCount c s t n) :
    Com.EvalR c s t := by
  induction run with
  | skip => exact .skip
  | asgn => exact .asgn rfl
  | seq _ _ ih₁ ih₂ => exact .seq ih₁ ih₂
  | ifTrue hb _ ih => exact .ifTrue hb ih
  | ifFalse hb _ ih => exact .ifFalse hb ih
  | whileFalse hb => exact .whileFalse hb
  | whileTrue hb _ _ ih₁ ih₂ => exact .whileTrue hb ih₁ ih₂

theorem ceval_count_complete {c : Com} {s t : State} (run : Com.EvalR c s t) :
    ∃ n, EvalCount c s t n := by
  induction run with
  | skip => exact ⟨_, .skip⟩
  | asgn h => cases h; exact ⟨_, .asgn⟩
  | seq _ _ ih₁ ih₂ =>
    obtain ⟨_, h⟩ := ih₁
    obtain ⟨_, k⟩ := ih₂
    exact ⟨_, .seq h k⟩
  | ifTrue hb _ ih =>
    obtain ⟨_, h⟩ := ih
    exact ⟨_, .ifTrue hb h⟩
  | ifFalse hb _ ih =>
    obtain ⟨_, h⟩ := ih
    exact ⟨_, .ifFalse hb h⟩
  | whileFalse hb => exact ⟨_, .whileFalse hb⟩
  | whileTrue hb _ _ ih₁ ih₂ =>
    obtain ⟨_, h⟩ := ih₁
    obtain ⟨_, k⟩ := ih₂
    exact ⟨_, .whileTrue hb h k⟩

/-!
`pe_compare`가 두 부분 상태의 차이를 찾지 못하면 두 상태는 모든 변수에서 일치하고, 어느 쪽으로 상태를 덮어써도
결과가 같다. 고정점에서 이 사실을 사용한다.
-/

theorem pe_compare_nil_lookup {p q : PeState} (h : pe_compare p q = []) (x : Ident) :
    pe_lookup p x = pe_lookup q x :=
  (pe_compare_correct p q x).mpr (by simp [h])

theorem pe_compare_nil_update {p q : PeState} (h : pe_compare p q = []) (s : State) :
    pe_update s p = pe_update s q := by
  apply TotalMap.ext
  intro x
  change (pe_update s p).get x = (pe_update s q).get x
  rw [pe_update_correct, pe_update_correct, pe_compare_nil_lookup h]

/-!
이제 남은 명령 `k`와 횟수의 상한을 더해 `pe_ceval`을 확장한다. `pe_ceval_count c p k s t n`은 잔여 명령 `c`가
`s`를 어떤 상태 `u`로 바꾸고, 이어서 `k`가 `u`에 `p`를 덮어쓴 상태를 `t`로 바꾸며, 이때 루프 본문에 들어가는
횟수가 `n` 이하라는 뜻이다. `pe_ceval_count_le`에 따르면 상한은 언제든 높일 수 있다.
-/

def pe_ceval_count (c : Com) (p : PeState) (k : Com) (s t : State) (n : Nat) : Prop :=
  ∃ u m, Com.EvalR c s u ∧ EvalCount k (pe_update u p) t m ∧ m ≤ n

theorem pe_ceval_count_le {c k : Com} {p : PeState} {s t : State} {n m : Nat}
    (h : pe_ceval_count c p k s t n) (nm : n ≤ m) : pe_ceval_count c p k s t m := by
  obtain ⟨u, count, run, tail, le⟩ := h
  exact ⟨u, count, run, tail, Nat.le_trans le nm⟩

/-!
#### 완전성

완전성을 보이려면 원래 명령을 횟수와 함께 실행한 결과로부터, 잔여 명령에 이어 `k`를 실행한 결과를 더 크지 않은
횟수로 얻어야 한다. 이 성질을 `CountComplete`로 줄여 쓰고, 까다로운 생성자에 대해서는 따로 증명한다.

`complete_chain`은 이어서 실행하는 두 명령을 다룬다. 첫 번째 특수화가 나중에 실행할 명령을 남기지 않으면(`k`가
`skip`이면) 두 번째 특수화는 첫 번째가 만들어 낸 바로 그 부분 상태에서 시작한다.
-/

private abbrev CountComplete (c : Com) (p : PeState) (c' : Com) (q : PeState) (k : Com) :=
  ∀ (s t : State) (n : Nat), EvalCount c (pe_update s p) t n → pe_ceval_count c' q k s t n

private theorem complete_chain {c d c' d' k : Com} {p q r : PeState}
    (leftIH : CountComplete c p c' q .skip) (rightIH : CountComplete d q d' r k)
    {s mid t : State} {n₁ n₂ : Nat} (left : EvalCount c (pe_update s p) mid n₁)
    (right : EvalCount d mid t n₂) :
    ∃ u v m, Com.EvalR c' s u ∧ Com.EvalR d' u v ∧ EvalCount k (pe_update v r) t m ∧ m ≤ n₂ := by
  obtain ⟨u, _, left', skipped, _⟩ := leftIH _ _ _ left
  cases skipped
  obtain ⟨v, m, right', tail, bound⟩ := rightIH u _ _ right
  exact ⟨u, v, m, left', right', tail, bound⟩

/-!
`dynamicIf`와 `dynamicWhile`에서는 원래 프로그램이 실행하는 분기를 따라간다. 생성한 대입문은 `eval_assign`으로
덧붙이고 부분 상태는 `assign_removes`로 되돌린다. 분기가 `r`에서 끝났다면 먼저 `pe_compare_update`로 기준을
바꾼다. `dynamicWhile`의 가정 `rest`는 `k`가 `skip`이거나 루프 자체라는 뜻이다. 조건이 처음부터 거짓이면 어느
쪽이든 루프 본문에 들어가지 않고 같은 상태에서 끝난다.
-/

private theorem complete_dynamic_if {b : Bexp} {c d c' d' k : Com} {p q r : PeState}
    (yes : CountComplete c p c' q k) (no : CountComplete d p d' r k) :
    CountComplete (.cond b c d) p
      (.cond (pe_bexp p b) (.seq c' (assign q (pe_compare q r)))
        (.seq d' (assign r (pe_compare q r)))) (pe_removes q (pe_compare q r)) k := by
  intro s t n run
  cases run with
  | ifTrue hb run =>
    obtain ⟨u, m, hc, tail, bound⟩ := yes s _ _ run
    refine ⟨assigned q (pe_compare q r) u, m,
      .ifTrue ((pe_bexp_correct p b s).symm.trans hb) (.seq hc (eval_assign _ _ _)), ?_, bound⟩
    rwa [← assign_removes]
  | ifFalse hb run =>
    obtain ⟨u, m, hd, tail, bound⟩ := no s _ _ run
    refine ⟨assigned r (pe_compare q r) u, m,
      .ifFalse ((pe_bexp_correct p b s).symm.trans hb) (.seq hd (eval_assign _ _ _)), ?_, bound⟩
    rwa [pe_compare_update q r, ← assign_removes]

private theorem complete_dynamic_while {b : Bexp} {c c' d' k : Com} {p q r : PeState}
    (body : CountComplete c p c' q .skip) (loop : CountComplete (.whileDo b c) q d' r k)
    (rest : k = .skip ∨ k = .whileDo b c) :
    CountComplete (.whileDo b c) p
      (.cond (pe_bexp p b) (.seq c' (.seq d' (assign r (pe_compare p r))))
        (assign p (pe_compare p r))) (pe_removes p (pe_compare p r)) k := by
  intro s t n run
  cases run with
  | whileFalse hb =>
    refine ⟨assigned p (pe_compare p r) s, 0,
      .ifFalse ((pe_bexp_correct p b s).symm.trans hb) (eval_assign _ _ _), ?_, Nat.le_refl 0⟩
    rw [← assign_removes]
    rcases rest with rfl | rfl
    · exact .skip
    · exact .whileFalse hb
  | whileTrue hb step iters =>
    obtain ⟨u, v, m, hc, hd, tail, bound⟩ := complete_chain body loop step iters
    refine ⟨assigned r (pe_compare p r) v, m,
      .ifTrue ((pe_bexp_correct p b s).symm.trans hb) (.seq hc (.seq hd (eval_assign _ _ _))),
      ?_, by omega⟩
    rwa [pe_compare_update p r, ← assign_removes]

/-!
고정점에서는 잔여 루프가 같은 부분 상태에서 다시 실행될 수 있다. 이때 남은 반복 횟수는 원래 반복 횟수보다
작다. 횟수를 센 보람이 여기서 드러난다. 남은 반복의 유도는 원래 유도의 일부가 아니지만, `Nat.strongRecOn`은 더
작은 모든 횟수에 대한 귀납 가설을 준다. 횟수가 실제로 작다는 것은 `omega`가 확인한다.
-/

private theorem complete_fixed {b : Bexp} {c c' d' : Com} {p q r : PeState}
    (body : CountComplete c p c' q .skip)
    (loop : CountComplete (.whileDo b c) q d' r (.whileDo b c))
    (agree : pe_compare p r = []) :
    CountComplete (.whileDo b c) p (.whileDo (pe_bexp p b) (.seq c' d')) p .skip := by
  intro s t n
  induction n using Nat.strongRecOn generalizing s t with
  | ind n smaller =>
    intro run
    cases run with
    | whileFalse hb =>
      exact ⟨s, 0, .whileFalse ((pe_bexp_correct p b s).symm.trans hb), .skip, Nat.le_refl 0⟩
    | whileTrue hb step iters =>
      obtain ⟨u, v, m, hc, hd, tail, bound⟩ := complete_chain body loop step iters
      rw [← pe_compare_nil_update agree v] at tail
      obtain ⟨out, j, more, finalStep, hj⟩ := smaller m (by omega) v _ tail
      exact ⟨out, j, .whileTrue ((pe_bexp_correct p b s).symm.trans hb) (.seq hc hd) more,
        finalStep, by omega⟩

/-!
전체 증명은 `PeCom`의 유도에 대한 귀납법이다. 조건이 정적이면 다른 분기로 가는 평가는 `pe_bexp_correct`로
배제한다. `fixedLoop`에서는 `fixed`와 마찬가지로 `complete_fixed`를 사용해 `while (true) { ... }`가 종료하는 실행을
얻는데, 이는 `Com.while_true_nonterm`과 모순이다. 따라서 원래 루프도 종료하지 않으며 더 보일 것이 없다.
-/

private theorem complete_specialization {c r k : Com} {p q : PeState} (spec : PeCom c p r q k) :
    CountComplete c p r q k := by
  induction spec with
  | skip =>
    intro s t n run
    cases run
    exact ⟨s, 0, .skip, .skip, Nat.le_refl 0⟩
  | staticAsgn ha =>
    intro s t n run
    cases run
    refine ⟨s, 0, .skip, ?_, Nat.le_refl 0⟩
    rw [pe_aexp_correct, ha, Aexp.eval_num, pe_update_update_add]
    exact .skip
  | dynamicAsgn ha _ =>
    intro s t n run
    cases run
    refine ⟨_, 0, .asgn rfl, ?_, Nat.le_refl 0⟩
    rw [pe_aexp_correct, ha, pe_update_update_remove]
    exact .skip
  | seq _ _ leftIH rightIH =>
    intro s t n run
    cases run with
    | seq left right =>
      obtain ⟨_, v, m, hc, hd, tail, bound⟩ := complete_chain leftIH rightIH left right
      exact ⟨v, m, .seq hc hd, tail, by omega⟩
  | ifTrue hb _ yes =>
    intro s t n run
    cases run with
    | ifTrue _ branch => exact yes s _ _ branch
    | ifFalse wrong _ => rw [pe_bexp_correct, hb] at wrong <;> cases wrong
  | ifFalse hb _ no =>
    intro s t n run
    cases run with
    | ifFalse _ branch => exact no s _ _ branch
    | ifTrue wrong _ => rw [pe_bexp_correct, hb] at wrong <;> cases wrong
  | dynamicIf _ _ _ _ yes no => exact complete_dynamic_if yes no
  | whileFalse hb =>
    intro s t n run
    cases run with
    | whileFalse _ => exact ⟨s, 0, .skip, .skip, Nat.le_refl 0⟩
    | whileTrue wrong _ _ => rw [pe_bexp_correct, hb] at wrong <;> cases wrong
  | whileTrue hb _ _ _ body loop =>
    intro s t n run
    cases run with
    | whileFalse wrong => rw [pe_bexp_correct, hb] at wrong <;> cases wrong
    | whileTrue _ step iters =>
      obtain ⟨_, v, m, hc, hd, tail, bound⟩ := complete_chain body loop step iters
      exact ⟨v, m, .seq hc hd, tail, by omega⟩
  | dynamicWhile _ _ _ _ _ rest body loop => exact complete_dynamic_while body loop rest
  | fixedEnd _ =>
    intro s t n run
    exact ⟨s, n, .skip, run, Nat.le_refl n⟩
  | fixedLoop hb _ _ agree body loop =>
    intro s t n run
    obtain ⟨out, _, infiniteLoop, _, _⟩ := complete_fixed body loop agree s t n run
    rw [hb] at infiniteLoop
    exact False.elim (Com.while_true_nonterm Bexp.equiv_refl infiniteLoop)
  | fixed _ _ _ _ agree body loop => exact complete_fixed body loop agree

theorem pe_com_complete {c r k : Com} {p q : PeState} (spec : PeCom c p r q k) {s t : State}
    {n : Nat} (run : EvalCount c (pe_update s p) t n) : pe_ceval_count r q k s t n :=
  complete_specialization spec s t n run

/-!
#### 건전성

반대 방향에서는 횟수가 필요하지 않다. `assigned_state_restored`는 `residual_assign`에 대응하는 보조정리다. 생성한
대입문을 실행한 뒤 변수를 제거한 부분 상태로 덮어쓰면 이전 상태를 되찾는다.

`fixed_loop_sound`는 `fixed`가 만든 잔여 루프를 다룬다. 여기서는 잔여 루프의 평가에 대한 귀납법으로 충분하다. 잔여
루프는 반복할 때마다 본문을 한 번 실행하고(`body`) 이어서 펼친 반복들을 실행하며(`unrolled`), 루프의 나머지는 귀납
가설이 맡는다. `generalize`가 도입한 등식 `hcmd`는 어떤 루프를 평가하고 있는지 기억한다.
-/

private theorem assigned_state_restored {p : PeState} {xs : List Ident} {s t : State}
    (written : Com.EvalR (assign p xs) s t) :
    pe_update t (pe_removes p xs) = pe_update s p := by
  rw [ceval_deterministic written (eval_assign p xs s), ← assign_removes]

private theorem fixed_loop_sound {b : Bexp} {c firstCmd rest : Com} {p q : PeState}
    (body : ∀ {s t}, Com.EvalR firstCmd s t → Com.EvalR c (pe_update s p) (pe_update t q))
    (unrolled : ∀ {s u t}, Com.EvalR rest s u →
      Com.EvalR (.whileDo b c) (pe_update u p) t → Com.EvalR (.whileDo b c) (pe_update s q) t)
    {s t : State} (run : Com.EvalR (.whileDo (pe_bexp p b) (.seq firstCmd rest)) s t) :
    Com.EvalR (.whileDo b c) (pe_update s p) (pe_update t p) := by
  generalize hcmd : Com.whileDo (pe_bexp p b) (.seq firstCmd rest) = cmd at run
  induction run with
  | whileFalse hg =>
    cases hcmd
    exact .whileFalse ((pe_bexp_correct p b _).trans hg)
  | whileTrue hg hbody _ _ ih =>
    cases hcmd
    cases hbody with
    | seq hfirst hrest =>
      exact .whileTrue ((pe_bexp_correct p b _).trans hg) (body hfirst) (unrolled hrest (ih rfl))
  | _ => cases hcmd

/-!
건전성도 `PeCom`의 유도에 대한 귀납법으로 증명한다. 잔여 명령의 실행과 `k`의 실행으로부터 원래 명령의 실행을 다시
만든다. 대입의 두 경우에는 루프가 없는 명령의 건전성 정리를 다시 사용한다. `fixedLoop`에서는 잔여 명령이 종료하지
않으므로 그 실행이 있다는 가정에서 모순이 나온다.
-/

private theorem residual_sound {c rc k : Com} {p q : PeState} (spec : PeCom c p rc q k) :
    ∀ {s u t}, Com.EvalR rc s u → Com.EvalR k (pe_update u q) t →
      Com.EvalR c (pe_update s p) t := by
  induction spec with
  | skip =>
    intro s u t run tail
    cases run
    exact tail
  | staticAsgn ha =>
    intro s u t run tail
    cases tail
    exact PLF.PE.pe_com_sound (.staticAsgn ha) ⟨u, run, rfl⟩
  | dynamicAsgn ha hn =>
    intro s u t run tail
    cases tail
    exact PLF.PE.pe_com_sound (.dynamicAsgn ha hn) ⟨u, run, rfl⟩
  | seq _ _ ih₁ ih₂ =>
    intro s u t run tail
    cases run with
    | seq h₁ h₂ => exact .seq (ih₁ h₁ .skip) (ih₂ h₂ tail)
  | ifTrue hb _ ih =>
    intro s u t run tail
    refine .ifTrue ?_ (ih run tail)
    rw [pe_bexp_correct, hb] <;> rfl
  | ifFalse hb _ ih =>
    intro s u t run tail
    refine .ifFalse ?_ (ih run tail)
    rw [pe_bexp_correct, hb] <;> rfl
  | dynamicIf _ _ _ _ ih₁ ih₂ =>
    intro s u t run tail
    cases run with
    | ifTrue hg branch =>
      cases branch with
      | seq hc written =>
        rw [assigned_state_restored written] at tail
        exact .ifTrue ((pe_bexp_correct _ _ s).trans hg) (ih₁ hc tail)
    | ifFalse hg branch =>
      cases branch with
      | seq hd written =>
        rw [pe_compare_update, assigned_state_restored written] at tail
        exact .ifFalse ((pe_bexp_correct _ _ s).trans hg) (ih₂ hd tail)
  | whileFalse hb =>
    intro s u t run tail
    cases run
    cases tail
    apply Com.EvalR.whileFalse
    rw [pe_bexp_correct, hb] <;> rfl
  | whileTrue hb _ _ _ ih₁ ih₂ =>
    intro s u t run tail
    cases run with
    | seq hbody hrest =>
      refine .whileTrue ?_ (ih₁ hbody .skip) (ih₂ hrest tail)
      rw [pe_bexp_correct, hb] <;> rfl
  | dynamicWhile _ _ _ _ _ alternatives ih₁ ih₂ =>
    intro s u t run tail
    cases run with
    | ifTrue hg branch =>
      cases branch with
      | seq body rest =>
        cases rest with
        | seq rolled written =>
          rw [pe_compare_update, assigned_state_restored written] at tail
          exact .whileTrue ((pe_bexp_correct _ _ s).trans hg)
            (ih₁ body .skip) (ih₂ rolled tail)
    | ifFalse hg written =>
      rw [assigned_state_restored written] at tail
      rcases alternatives with rfl | rfl
      · cases tail
        exact .whileFalse ((pe_bexp_correct _ _ s).trans hg)
      · exact tail
  | fixedEnd _ =>
    intro s u t run tail
    cases run
    exact tail
  | fixedLoop _ _ _ _ _ _ =>
    intro s u t run _
    exact False.elim (Com.while_true_nonterm (fun _ => rfl) run)
  | fixed _ _ _ _ agree ih₁ ih₂ =>
    intro s u t run tail
    cases tail
    apply fixed_loop_sound (run := run)
    · intro s t body
      exact ih₁ body .skip
    · intro s u t rolled loop
      apply ih₂ rolled
      rwa [← pe_compare_nil_update agree]

theorem pe_com_sound {c rc k : Com} {p q : PeState} (spec : PeCom c p rc q k)
    {s t : State} {n : Nat} (run : pe_ceval_count rc q k s t n) :
    Com.EvalR c (pe_update s p) t := by
  obtain ⟨_, _, residual, tail, _⟩ := run
  exact residual_sound spec residual (ceval_count_sound tail)

/-!
나중에 실행할 명령이 없으면(`k`가 `skip`이면) 두 방향을 합쳐 루프가 없는 명령에서와 같은 형태의 정리를 얻는다.
-/

theorem pe_com_correct {c r : Com} {p q : PeState} (spec : PeCom c p r q .skip)
    (s t : State) : Com.EvalR c (pe_update s p) t ↔ PLF.PE.pe_ceval r q s t := by
  constructor
  · intro run
    obtain ⟨n, counted⟩ := ceval_count_complete run
    obtain ⟨u, m, first, rest, _⟩ := pe_com_complete spec counted
    cases rest
    exact ⟨u, first, rfl⟩
  · rintro ⟨u, first, rfl⟩
    exact pe_com_sound (n := 0) spec ⟨u, 0, first, .skip, Nat.le_refl 0⟩

end Loop

/-!
## 흐름도 프로그램의 부분 평가

명령형 프로그램을 부분 평가할 때는 보통 `while` 루프를 직접 다루는 대신 프로그램을 _흐름도_로 변환한다. 언어에
레이블과 점프를 추가하면 부분 평가가 훨씬 쉬워지기 때문이다. 흐름도를 부분 평가하면 잔여 흐름도가 나온다. 운이
좋으면 잔여 흐름도의 점프를 다시 `while` 루프로 표현할 수 있지만 항상 가능한 것은 아니다. 여기서는 이 변환까지
다루지는 않는다.

### 기본 블록

흐름도는 _기본 블록_으로 이루어지며, 이를 귀납적 타입 `Block`으로 표현한다. 기본 블록은 대입문(생성자 `assign`)을
차례로 실행한 뒤 조건부 점프(생성자 `branch`)나 무조건 점프(생성자 `goto`)로 끝난다. 점프할 위치를 지정하는
_레이블_에는 어떤 타입이든 사용할 수 있다. 따라서 `Block`은 레이블의 타입을 매개변수로 받는다.
-/

inductive Block (Label : Type) where
  | goto (dest : Label)
  | branch (b : Bexp) (yes no : Label)
  | assign (x : Ident) (a : Aexp) (rest : Block Label)

/-!
앞에서 Imp로 작성한 짝수·홀수 판별 프로그램을 계속 예로 사용하자. 이 프로그램을 흐름도로 옮기려면 레이블이 네 개
필요하므로 다음 타입을 정의한다.
-/

inductive ParityLabel where
  | entry | loop | body | done

/-!
다음 `Block`은 예제 프로그램의 `body` 레이블에 있는 기본 블록이다.
-/

def parity_body : Block ParityLabel :=
  .assign Y (.minus (.id Y) (.num 1)) (.assign X (.minus (.num 1) (.id X)) (.goto .loop))

/-!
기본 블록을 평가한다는 것은 주어진 초기 상태에서 블록이 끝났을 때의 상태와 다음에 점프할 레이블을 계산한다는
뜻이다. 기본 블록 _안에는_ 루프나 다른 제어 구조가 없으므로 기본 블록의 평가는 전함수다. 종료하지 않을 경우는
고려할 필요가 없다.
-/

def keval {L : Type} (s : State) : Block L → State × L
  | .goto l => (s, l)
  | .branch b l r => (s, if b.eval s then l else r)
  | .assign x a k => keval (s.update x (a.eval s)) k

theorem keval_example : keval (∅ : State) parity_body =
    (((∅ : State).update Y 0).update X 1, ParityLabel.loop) := rfl

/-!
### 흐름도 프로그램

흐름도 프로그램은 레이블로 기본 블록을 조회하는 함수다. 다만 _정지 상태_를 나타내는 레이블에는 대응하는 기본 블록이
없다. 따라서 정확히 말하면 레이블 타입이 `L`인 흐름도 `Program`은 `L`에서 `Option (Block L)`로 가는 함수다. 프로그램
`parity`에서는 레이블 `done`에서 정지한다.
-/

abbrev Program (L : Type) := L → Option (Block L)

def parity : Program ParityLabel
  | .entry => some (.assign X (.num 0) (.goto .loop))
  | .loop => some (.branch (.le (.num 1) (.id Y)) .body .done)
  | .body => some parity_body
  | .done => none

/-!
기본 블록 하나의 평가와 달리 프로그램 전체의 평가는 종료하지 않을 수 있다. 그래서 프로그램의 평가는 재귀 함수
대신 귀납적 관계 `ProgramEval`로 나타낸다.
-/

inductive ProgramEval {L : Type} (p : Program L) : State → L → State → L → Prop where
  | halt : p l = none → ProgramEval p s l s l
  | step : p l = some k → keval s k = (t,m) → ProgramEval p t m u n → ProgramEval p s l u n

/-!
모든 변수가 `0`인 빈 상태에서 시작하면 `parity`는 `Y`가 짝수임을 확인하고 같은 상태에서 정지한다. 첫 블록은 이미
`0`인 `X`에 `0`을 저장하므로, `TotalMap.update_same`에 따라 상태가 바뀌지 않는다. (이 보조정리도 맵 라이브러리의
연습문제다.)
-/

theorem parity_eval : ProgramEval parity (∅ : State) .entry ∅ .done := by
  have initial : (∅ : State).update X 0 = ∅ := TotalMap.update_same (∅ : State) X
  apply ProgramEval.step (k := .assign X (.num 0) (.goto .loop)) rfl
    (t := (∅ : State).update X 0) (m := .loop) rfl
  rw [initial]
  exact .step (k := .branch (.le (.num 1) (.id Y)) .body .done) rfl
    (t := ∅) (m := .done) rfl (.halt rfl)

/-!
### 기본 블록과 흐름도 프로그램의 부분 평가

부분 평가를 거치면 레이블의 타입이 일정한 규칙에 따라 바뀐다. 원래 타입이 `L`이었다면 새 타입은 `PeState × L`이다.
따라서 원래 프로그램의 레이블 하나가 서로 다른 부분 상태와 짝을 이루면서 여러 레이블로 펼쳐질 수 있다. 예를 들어
`parity` 프로그램의 `loop` 레이블은 `([(X, 0)], .loop)`와 `([(X, 1)], .loop)` 두 개로 나뉜다. 이 변화는 아래에서
정의하는 `pe_block`과 `pe_program`의 타입에도 드러난다.
-/

def pe_block {L : Type} (p : PeState) : Block L → Block (PeState × L)
  | .goto l => .goto (p,l)
  | .branch b l r => match pe_bexp p b with
    | .bool true => .goto (p,l)
    | .bool false => .goto (p,r)
    | b' => .branch b' (p,l) (p,r)
  | .assign x a k => match pe_aexp p a with
    | .num n => pe_block (pe_add p x n) k
    | a' => .assign x a' (pe_block (pe_remove p x) k)

theorem pe_block_example : pe_block [(X,0)] parity_body =
    .assign Y (.minus (.id Y) (.num 1)) (.goto ([(X,1)],.loop)) := rfl

/-!
프로그램 전체를 특수화할 때는 각 레이블에 있는 블록을 특수화한다. 블록이 없는 레이블에는 여전히 블록이 없다.
-/

def pe_program {L : Type} (p : Program L) : Program (PeState × L) :=
  fun (s,l) => (p l).map (pe_block s)

/-!
아무 값도 모르는 상태로 `entry`에서 시작해 `pe_program parity`의 점프를 따라가면 앞에서 말한 두 가지 `loop`를 만난다.
`X`에 대한 대입은 사라졌고, 본문은 두 버전 사이를 오가며 점프한다. `while` 루프로는 표현하지 못했던, 두 번의 반복을
한 번으로 묶는 펼치기가 바로 이것이다.
-/

example : pe_program parity ([], .entry) = some (.goto ([(X, 0)], .loop)) := rfl

example : pe_program parity ([(X, 0)], .loop) =
    some (.branch (.le (.num 1) (.id Y)) ([(X, 0)], .body) ([(X, 0)], .done)) := rfl

example : pe_program parity ([(X, 0)], .body) =
    some (.assign Y (.minus (.id Y) (.num 1)) (.goto ([(X, 1)], .loop))) := rfl

example : pe_program parity ([(X, 1)], .body) =
    some (.assign Y (.minus (.id Y) (.num 1)) (.goto ([(X, 0)], .loop))) := rfl

/-!
잔여 블록을 실행한 뒤 마지막 레이블에 있는 부분 상태로 결과 상태를 덮어쓴 것이, 덮어쓴 초기 상태에서 원래 블록을
실행한 결과와 같으면 블록을 올바르게 특수화한 것이다. 비공개 함수 `restoreLabel`이 이 마지막 단계를 수행한다. 덕분에
성질을 등식 하나로 쓰고 블록에 대한 귀납법으로 증명할 수 있다. `branch`에서는 조건이 상수가 되었는지에 따라, `assign`에서는
우변이 상수가 되었는지에 따라 경우를 나눈다. `assign`에서는 명령에서처럼 `pe_update_update_add`나
`pe_update_update_remove`를 사용한다. `pe_block_correct`는 잔여 블록의 실행이 주어졌을 때의 형태로 이 결과를 다시 쓴
것이다.
-/

private def restoreLabel {L : Type} (res : State × (PeState × L)) : State × L :=
  (pe_update res.1 res.2.1, res.2.2)

private theorem specialize_block_eval {L : Type} (k : Block L) (p : PeState) (s : State) :
    restoreLabel (keval s (pe_block p k)) = keval (pe_update s p) k := by
  induction k generalizing s p with
  | goto l => rfl
  | branch b yes no =>
    cases hb : pe_bexp p b with
    | bool v =>
      cases v <;> simp [pe_block, keval, pe_bexp_correct, hb, restoreLabel]
    | _ =>
      simp only [pe_block, keval, pe_bexp_correct, hb, restoreLabel]
      split <;> rfl
  | assign x a k ih =>
    cases ha : pe_aexp p a with
    | num n =>
      simp only [pe_block, keval, pe_aexp_correct, ha, Aexp.eval_num, pe_update_update_add]
      apply ih
    | _ =>
      simp only [pe_block, keval, pe_aexp_correct, ha, pe_update_update_remove]
      apply ih

theorem pe_block_correct {L : Type} {k : Block L} {p q : PeState} {s t : State} {dest : L}
    (run : keval s (pe_block p k) = (t, (q, dest))) :
    keval (pe_update s p) k = (pe_update t q, dest) := by
  simpa only [run, restoreLabel] using (specialize_block_eval k p s).symm

/-!
프로그램에서는 `pe_peval`이 명령에서 `pe_ceval`이 하던 역할을 한다. 잔여 프로그램을 실행한 뒤 최종 상태를 최종 부분
상태로 덮어쓴다.
-/

def pe_peval {L : Type} (p : Program L) (s : State) (q : PeState)
    (l : L) (out : State) (dest : L) : Prop :=
  ∃ t r, ProgramEval (pe_program p) s (q,l) t (r,dest) ∧ pe_update t r = out

/-!
정확성 정리의 두 방향은 모두 평가에 대한 귀납법으로 증명한다. `program_complete`에서는 원래 프로그램의 평가에,
`program_sound`에서는 잔여 프로그램의 평가에 귀납법을 쓴다. `pe_block_correct`에 따라 한 프로그램의 `step` 하나는 다른
프로그램의 `step` 하나에 정확히 대응한다. 잔여 블록은 모두 원래 블록 하나에서 나오므로 여기서는 횟수를 셀 필요가 없다.
-/

private theorem program_complete {L : Type} {prog : Program L} {start out : State} {l dest : L}
    (run : ProgramEval prog start l out dest) :
    ∀ s p, pe_update s p = start → pe_peval prog s p l out dest := by
  induction run with
  | halt lookup =>
    intro s p eq
    exact ⟨s, p, .halt (by simp [pe_program, lookup]), eq⟩
  | @step l k start mid label out dest lookup exec _ ih =>
    rintro s p rfl
    obtain ⟨⟨t,q,j⟩, extracted⟩ : ∃ r, keval s (pe_block p k) = r := ⟨_, rfl⟩
    have paired := (pe_block_correct extracted).symm.trans exec
    have equalState := congrArg Prod.fst paired
    have equalLabel := congrArg Prod.snd paired
    change j = label at equalLabel
    subst label
    obtain ⟨u,r,tail,restored⟩ := ih t q equalState
    exact ⟨u, r, .step (by simp [pe_program, lookup]) extracted tail, restored⟩

private theorem program_sound {L : Type} (prog : Program L) {s t : State} {a z : PeState × L}
    (run : ProgramEval (pe_program prog) s a t z) :
    ProgramEval prog (pe_update s a.1) a.2 (pe_update t z.1) z.2 := by
  induction run with
  | @halt a s lookup =>
    apply ProgramEval.halt
    cases a with
    | mk p l =>
      cases h : prog l with
      | none => first | rfl | exact h
      | some k => simp [pe_program, h] at lookup
  | @step a k s t b u z lookup exec _ ih =>
    rcases a with ⟨p,l⟩
    rcases b with ⟨q,j⟩
    cases h : prog l with
    | none => simp [pe_program, h] at lookup
    | some source =>
      have eq : pe_block p source = k := by simpa [pe_program, h] using lookup
      subst k
      exact .step h (pe_block_correct exec) ih

theorem pe_program_correct {L : Type} (prog : Program L) (s : State) (p : PeState)
    (l : L) (out : State) (dest : L) :
    ProgramEval prog (pe_update s p) l out dest ↔ pe_peval prog s p l out dest := by
  constructor
  · intro run
    exact program_complete run s p rfl
  · rintro ⟨t,q,run,rfl⟩
    exact program_sound prog run

end PLF.PE
