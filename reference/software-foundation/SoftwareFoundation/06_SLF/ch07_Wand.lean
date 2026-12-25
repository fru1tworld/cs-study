import SoftwareFoundation.«06_SLF».ch16_LibSepReference

/-!
# 분리 함의와 그 밖의 연산자
-/

namespace SLF.Wand

open SLF.LibSepReference SLF.LibSepFmap

/-!
## 기본 내용

이 장에서는 분리 논리에서 사용할 연산자를 몇 가지 더 소개한다.

  - 논리합 `hor H1 H2`
  - 비분리 논리곱 `hand H1 H2`
  - 전칭 한정사 `hforall J`
  - 분리 함의(magic wand) `hwand H1 H2`. 이 장에서는 `H1 -⋆ H2`로 쓴다.
  - 사후 조건에 대한 분리 함의 `qwand Q1 Q2`. `Q1 -⋆ₚ Q2`로 쓴다.

분리 함의 연산자는 여러 곳에서 쓰인다.

  - 프레임 성질과 귀결 성질을 함께 활용하기 편한 '분기 프레임 규칙(ramified frame rule)'을 표현하는 데 핵심이
    된다.
  - `WPgen` 장에서는 최약 사전 조건 생성기를 정의할 때 사용한다.
  - 일부 자료구조의 명세를 작성할 때도 유용하다.

이 장의 순서는 다음과 같다.

  - `hforall`, `hor`, `hand`의 정의와 성질
  - 분리 함의 연산자의 정의와 성질
  - 사후 조건으로 분리 함의 일반화하기
  - 분리 함의가 든 힙 함의 단순화하기
  - 분기 프레임 규칙의 내용과 장점

선택 절에서는 분리 함의를 정의하는 여러 방법이 서로 동치임을 증명한다.
-/

/-!
### 표기

기본 파일 `LibSepReference`에서는 연산자를 `hstar P Q`, `himpl P Q` 같은 보통 함수로 정의한다. 아래 명제 중에도 이
이름을 그대로 쓴 것이 많다. 식이 길어지면 읽기 어려우므로 표기법도 함께 도입한다. `local`로 선언해 이 파일
밖에는 영향을 주지 않는다. 분리 논리곱이 분리 함의보다 강하게 결합하고, 분리 함의는 힙 함의보다 강하게 결합한다.
분리 논리곱과 분리 함의는 모두 오른쪽으로 결합한다.
-/

local infixr:65 " ⋆ " => hstar
local infix:50 " ⊢ₕ " => himpl
local infix:50 " ⊢ₚ " => qimpl
local infix:70 " ↦ₕ " => hsingle

/-!
### `hforall` 연산자의 정의

힙 `h`가 `hforall (fun x => H)`를 만족한다는 것은 `x`에 어떤 값을 주어도 그 힙에서 `H`가 성립한다는 뜻이다.
처음에는 힙에 이런 전칭 한정이 왜 필요한가 싶을 수 있다. 이 장에서 비분리 논리곱(`hand`)과 사후 조건에 대한 분리
함의(`qwand`)를 다루며 쓰임새를 살펴본다.

`LibSepReference`에 있는 `hforall`의 정의 방식은 `hexists`와 같다.
-/

example (J : α → Hprop) : hexists J = fun h => ∃ x, J x h := rfl
example (J : α → Hprop) : hforall J = fun h => ∀ x, J x h := rfl

/-!
이후 내용을 따라가려면 `hforall`의 도입 규칙과 제거 규칙을 기억하면 된다. 둘 다 정의에서 바로 나오므로 가설
자체가 증명이 된다.
-/

theorem hforall_intro {J : α → Hprop} {h : Heap} (p : ∀ x, J x h) : hforall J h := p

theorem hforall_inv {J : α → Hprop} {h : Heap} (hh : hforall J h) (x : α) : J x h := hh x

/-!
힙 함의에서 `hforall`의 도입 규칙은 다음과 같다. 힙이 `hforall J`를 만족함을 증명하려면 임의의 `x`에 대해 같은
힙이 `J x`를 만족함을 보인다.
-/

theorem himpl_hforall_r {P : Hprop} {J : α → Hprop} (h : ∀ x, himpl P (J x)) :
    himpl P (hforall J) := fun s hs x => h x s hs

/-!
힙 함의에서 `hforall`의 제거 규칙은 다음과 같다. 힙이 `hforall J`를 만족한다면 원하는 값 `x`를 골라 같은 힙이
`J x`를 만족한다고 결론 내릴 수 있다.
-/

theorem hforall_specialize (J : α → Hprop) (x : α) : himpl (hforall J) (J x) :=
  fun _ p => p x

/-!
`hforall_specialize`는 다음과 같은 동치인 형태로도 쓸 수 있다. 경우에 따라 이 형태가 더 적용하기 쉽다.
-/

theorem himpl_hforall_l (x : α) {J : α → Hprop} {P : Hprop} (h : himpl (J x) P) :
    himpl (hforall J) P := himpl_trans (hforall_specialize J x) h

/-!
트리플의 사전 조건에 나오는 전칭 한정사도 힙 함의의 왼쪽에 있을 때처럼 특정 값으로 구체화할 수 있다.
-/

theorem triple_hforall (x : α) (J : α → Hprop) (t : Trm) (Q : Post)
    (r : triple t (J x) Q) : triple t (hforall J) Q := fun h p => r h (p x)

/-!
### `hor` 연산자의 정의

`hor H1 H2`는 `H1`이나 `H2` 중 적어도 하나를 만족하는 힙을 나타낸다. 둘 다 만족해도 된다. 즉 `hor`는 `Prop`의
논리합 `∨`를 `Hprop` 수준으로 옮긴 것이다.

논리합은 Lean의 조건식이나 패턴 매칭으로 대신 표현할 수 있는 경우가 많아 실무에서 꼭 필요한 연산자는 아니다. 그래도
직접 쓰면 편리한 상황이 있다.

여기서는 힙을 받는 함수로 직접 정의한다.
-/

def hor (P Q : Hprop) : Hprop := fun h => P h ∨ Q h

/-!
`hexists`로도 정의할 수 있다. 아래 `hor'`는 "어떤 불리언 `b`가 존재해 `b`가 참이면 `P`가 성립하고, 거짓이면 `Q`가
성립한다"라고 읽는다.

이 정의를 쓰면 힙을 명시적으로 조작하지 않고 `hexists`의 성질에서 연산자의 성질을 얻을 수 있다.
-/

def hor' (P Q : Hprop) : Hprop := hexists fun b : Bool => if b then P else Q

/-!
#### 연습문제: 별 3개, 표준, 선택 (hor_eq_hor')

두 정의 `hor`와 `hor'`가 동치임을 증명하라.
-/

theorem hor_eq_hor' : hor = hor' := by
  sorry

/-!
`hor`의 두 도입 규칙은 `P`가 성립하면 `hor P Q`가 성립하고, 마찬가지로 `Q`가 성립해도 `hor P Q`가 성립한다는
뜻이다. `hor P Q h`를 펼치면 `P h ∨ Q h`이므로 `Or`의 두 생성자가 곧 증명이다.
-/

theorem himpl_hor_r_l (P Q : Hprop) : himpl P (hor P Q) := fun _ => Or.inl
theorem himpl_hor_r_r (P Q : Hprop) : himpl Q (hor P Q) := fun _ => Or.inr

/-!
실제 증명에서는 이 규칙들을 함의의 추이성과 결합하면 더 쓰기 쉽다.
-/

theorem himpl_hor_r_l_trans {P Q R : Hprop} (w : R ⊢ₕ P) : R ⊢ₕ hor P Q :=
  himpl_trans w (himpl_hor_r_l P Q)

theorem himpl_hor_r_r_trans {P Q R : Hprop} (w : R ⊢ₕ Q) : R ⊢ₕ hor P Q :=
  himpl_trans w (himpl_hor_r_r P Q)

/-!
제거 규칙에 따르면 `hor P Q`가 성립할 때 `P`가 성립하는 경우와 `Q`가 성립하는 경우로 나눌 수 있다. 구체적으로
`hor P Q`가 `R`을 함의함을 보이려면 `P`가 `R`을 함의하고 `Q`도 `R`을 함의함을 보인다.
-/

theorem himpl_hor_l {P Q R : Hprop} (p : himpl P R) (q : himpl Q R) : himpl (hor P Q) R :=
  fun h e => e.elim (p h) (q h)

/-!
비교를 위해 `hor'`에 대한 같은 규칙도 보자. 증명에 힙이 나오지 않는다. `hexists`의 제거 규칙으로 `b`를 꺼낸 뒤 `b`의
두 값에 따라 경우를 나눈다.
-/

theorem himpl_hor'_l {P Q R : Hprop} (p : P ⊢ₕ R) (q : Q ⊢ₕ R) : hor' P Q ⊢ₕ R := by
  apply himpl_hexists_l
  intro b
  cases b with
  | true => exact p
  | false => exact q

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (hor_comm)

`hor`의 두 인자를 바꿔도 결과가 같음을 증명하라. 힙 술어는 힙을 명제로 보내는 함수다. 따라서 함수
외연성(`funext`)과 명제 외연성(`propext`)을 쓰면 등식 증명이 두 논리합의 동치 증명으로 바뀐다.
-/

theorem hor_comm (P Q : Hprop) : hor P Q = hor Q P :=
  funext fun _ => propext or_comm

/-!
`hor'`를 정의로 택했다면 증명 방식이 달라진다. 힙 술어의 연산자에서 두 인자를 바꿀 수 있음을 보이려면 함의 하나만
증명하면 된다. 반대쪽 함의는 두 인자의 이름만 서로 바꾼 같은 명제이기 때문이다. 또한 조건식의 두 분기는 불리언
조건을 부정하면서 맞바꿀 수 있다. 다음 두 보조정리가 이 사실들을 나타낸다.
-/

theorem hprop_op_comm (op : Hprop → Hprop → Hprop) (h : ∀ P Q, op P Q ⊢ₕ op Q P) (P Q : Hprop) :
    op P Q = op Q P := himpl_antisymm (h P Q) (h Q P)

theorem ite_not_swap (b : Bool) (X Y : α) : (if b then X else Y) = (if !b then Y else X) := by
  cases b <;> rfl

theorem hor'_comm (P Q : Hprop) : hor' P Q = hor' Q P := by
  apply hprop_op_comm
  intro P Q
  apply himpl_hexists_l
  intro b
  rw [ite_not_swap]
  exact himpl_hexists_r (!b) (himpl_refl _)

/-!
논리합을 쓰면 자료구조를 경우별로 기술할 수 있다. 가변 연결 리스트는 비어 있거나 셀 하나로 시작한다. `Repr` 장의
리스트는 별도로 개발한 레코드 위에 정의되어 있으므로, 여기서는 `LibSepReference`에 맞춘 버전을 쓴다. 위치 `p`에 있는
셀의 머리 값은 `p`에, 꼬리를 가리키는 포인터는 `p + 1`에 저장한다. 위치 `0`은 널 포인터 역할을 한다.
-/

namespace HorExample

def MList : List Val → Loc → Hprop
  | [], p => hpure (p = 0)
  | x :: xs, p => hexists fun q => p ↦ₕ x ⋆ (p + 1) ↦ₕ .loc q ⋆ MList xs q

theorem MList_nil (p : Loc) : MList [] p = hpure (p = 0) := rfl

theorem MList_cons (x : Val) (xs : List Val) (p : Loc) :
    MList (x :: xs) p = hexists fun q => p ↦ₕ x ⋆ (p + 1) ↦ₕ .loc q ⋆ MList xs q := rfl

/-!
#### 연습문제: 별 4개, 표준, 특히 유용 (MList_using_hor)

표현 술어 `MList`를 다음처럼 `hor`로도 나타낼 수 있음을 증명하라. 힌트: 귀납법을 쓰거나 `MList`를 펼치려 하지 말고
`MList_nil`과 `MList_cons` 등식을 사용하라. 먼저 `himpl_antisymm`을 적용한 뒤 `L`에 `cases`를 적용하면 좋다.
-/

theorem MList_using_hor (L : List Val) (p : Loc) :
    MList L p = hor (hpure (L = [] ∧ p = 0))
      (hexists fun x => hexists fun q => hexists fun L' =>
        hpure (L = x :: L') ⋆ p ↦ₕ x ⋆ (p + 1) ↦ₕ .loc q ⋆ MList L' q) := by
  sorry

end HorExample

/-!
### `hand` 연산자의 정의

`hand H1 H2`는 같은 힙 하나가 `H1`과 `H2`를 동시에 만족한다는 뜻이다. 즉 `hand`는 `Prop`의 논리곱 `∧`를 `Hprop`
수준으로 옮긴 것이다. 힙을 서로소인 두 부분으로 나누는 `H1 ⋆ H2`와 비교해 보라. 이번에도 힙을 받는 함수로 직접
정의한다.
-/

def hand (P Q : Hprop) : Hprop := fun h => P h ∧ Q h

/-!
`hforall`을 써도 된다. "어떤 불리언 `b`를 주어도, `b`가 참이면 `P`가 성립하고 `b`가 거짓이면 `Q`가 성립해야 한다"라는
뜻이다.
-/

def hand' (P Q : Hprop) : Hprop := hforall fun b : Bool => if b then P else Q

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (hand_eq_hand')

함수 외연성을 적용하는 것으로 시작해 `hand`와 `hand'`의 정의가 동치임을 증명하라.
-/

theorem hand_eq_hand' : hand = hand' := by
  sorry

/-!
`hand`의 도입 규칙과 제거 규칙은 다음과 같다.

  - "`P` 그리고 `Q`"가 성립하면 `P`가 성립한다.
  - 마찬가지로 "`P` 그리고 `Q`"가 성립하면 `Q`도 성립한다.
  - 반대로 힙 술어 `R`이 "`P` 그리고 `Q`"를 함의함을 보이려면 `R`이 `P`를 함의하고 `R`이 `Q`도 함의함을 각각
    증명해야 한다.
-/

theorem himpl_hand_l_l (P Q : Hprop) : himpl (hand P Q) P := fun _ h => h.1
theorem himpl_hand_l_r (P Q : Hprop) : himpl (hand P Q) Q := fun _ h => h.2

theorem himpl_hand_r {P Q R : Hprop} (p : himpl R P) (q : himpl R Q) : himpl R (hand P Q) :=
  fun h e => ⟨p h e, q h e⟩

/-!
#### 연습문제: 별 1개, 표준, 특히 유용 (hand_comm)

`hand`의 두 인자를 바꿔도 결과가 같음을 증명하라. 힌트: `hor_comm`과 같은 방식으로 진행하라.
-/

theorem hand_comm (P Q : Hprop) : hand P Q = hand Q P :=
  funext fun _ => propext and_comm

/-!
### 분리 함의 연산자 `hwand`의 정의

#### `hwand` 정의하기

    H1 ⋆ (H1 -⋆ H2) ⊢ₕ H2

"H1 wand H2"라고 읽는 `H1 -⋆ H2`는 여기에 `H1`을 분리 결합하면 `H2`를 얻는다는 뜻의 힙 술어다. 형식적으로는 위
함의가 성립한다.

분리 논리곱 `H1 ⋆ H2`를 일종의 덧셈 `H1 + H2`로 생각하면 `H1 -⋆ H2`는 뺄셈 `-H1 + H2`에 해당한다. 위 함의는
`(-H1 + H2) + H1`을 정리하면 `H2`가 된다는 직관을 담고 있다.

다만 `H1 -⋆ H2`를 뺄셈으로 읽으려면 `H1`이 `H2`에서 '빼낼 수 있는' 힙 조각을 나타내야 한다. 비형식적으로는 `H1`이
어떤 의미에서 `H2`의 일부여야 `-H1 + H2`라는 뺄셈을 생각할 수 있다. 이 비유에는 한계가 있다. 예를 들어 `H1`을
만족하는 힙이 없으면 모든 힙이 `H1 -⋆ H2`를 만족한다. 이 경우는 장 뒤에서 살펴본다.

논리 연산에 빗댈 수도 있다. `P1`과 `P2`가 명제라면 `P1 ⋆ P2`는 `P1 ∧ P2`에, `P1 -⋆ P2`는 `P1 → P2`에 대응한다.
그러면 `P1 ⋆ (P1 -⋆ P2) ⊢ₕ P2`는 항진식 `P1 ∧ (P1 → P2) → P2`에 해당한다.

정확히 말하면, 힙 `frame`이 `P -⋆ Q`를 만족할 조건은 `frame`과 서로소이고 `P`를 만족하는 어떤 힙 `h`를 골라도 `h`와
`frame`의 합집합이 `Q`를 만족하는 것이다. `hwand`의 정의는 이 문장을 그대로 옮긴 것이다.
-/

def hwand (P Q : Hprop) : Hprop :=
  fun frame => ∀ h, disjoint h frame → P h → Q (union h frame)

local infixr:60 " -⋆ " => hwand

/-!
    hexists fun H0 => H0 ⋆ hpure (H1 ⋆ H0 ⊢ₕ H2)

이 강의의 원래 버전은 이미 도입한 연산자로 `H1 -⋆ H2`를 정의한다. `H1 -⋆ H2`에 해당하는 힙 술어 `H0`가 존재하며,
`H0`를 `H1`과 분리 결합하면 `H2`를 얻는다고 말하는 위의 식이 그 정의다.

두 정의는 같으며, 선택 절에서 `hwand_eq_hexists`로 증명한다. 어느 쪽을 고르더라도 핵심은 정의에서 다음 정리를 얻는
일이다. 그 뒤로는 구체적인 힙을 거의 다루지 않고 `Hprop` 수준에서 추론할 수 있다.

#### `hwand`를 특징짓는 동치

분리 함의는 처음에는 뜻을 파악하기 쉽지 않다. 무엇으로 이 연산자를 도입하고 무엇을 이끌어 낼 수 있는지 규칙을 보면
이해에 도움이 된다.

분리 함의에는 다음 동치가 성립한다. `F = -P + Q`와 `P + F = Q`가 같은 뜻이라는 비유를 떠올려 보라.
-/

theorem hwand_equiv {P F Q : Hprop} : himpl F (hwand P Q) ↔ himpl (hstar P F) Q := by
  constructor
  · rintro wand _ ⟨a, b, hab, pa, fb, rfl⟩
    exact wand b fb a hab pa
  · intro combined b fb a hab pa
    exact combined _ ⟨a, b, hab, pa, fb, rfl⟩

/-!
아래에서 보겠지만 이 동치는 분리 함의 연산자를 유일하게 결정한다. 이 동치를 만족하는 연산자는 무엇이든 `hwand`와
같음을 증명할 수 있다.

동치의 오른쪽에서 왼쪽으로 가는 방향은 도입 규칙이다. 상태 `F`에서 분리 함의 `P -⋆ Q`를 구성하려면 무엇을 증명해야
하는지 말해 준다. `F`가 `P -⋆ Q`를 함의한다는 것을 보이려면 `P`와 `F`의 분리 논리곱이 `Q`를 함의함을 보인다.
-/

theorem himpl_hwand_r {F P Q : Hprop} : himpl (hstar P F) Q → himpl F (hwand P Q) :=
  hwand_equiv.mpr

/-!
왼쪽에서 오른쪽으로 가는 방향은 제거 규칙이다. `F ⊢ₕ (P -⋆ Q)`에서 무엇을 이끌어 낼 수 있는지 알려 준다. `F`를 `P`와
분리 결합하면 `Q`를 복원할 수 있다.
-/

theorem himpl_hwand_r_inv {F P Q : Hprop} : himpl F (hwand P Q) → himpl (hstar P F) Q :=
  hwand_equiv.mp

/-!
제거 규칙은 다음과 같이 쓰면 편리하다. `P -⋆ Q`에 `P`를 분리 결합하면 `Q`를 얻는다.
-/

theorem hwand_cancel (P Q : Hprop) : himpl (hstar P (hwand P Q)) Q :=
  hwand_equiv.mp (himpl_refl _)

/-!
#### 작은 전술 두 가지

이 장의 증명에서는 두 단계가 되풀이된다. 첫째는 분리 논리곱의 피연산자 순서를 바꾸는 일이다. `hstar`에 결합법칙과
교환법칙이 성립하고 `hempty`가 항등원임을 Lean에 알려 주면 `ac_rfl` 전술이 이런 등식을 증명한다. 전술 `star_ac`는
양쪽이 이 차이뿐인 힙 함의를 증명한다.
-/

local instance : Std.Associative (α := Hprop) hstar := ⟨hstar_assoc⟩
local instance : Std.Commutative (α := Hprop) hstar := ⟨hstar_comm⟩
local instance : Std.LawfulIdentity (α := Hprop) hstar hempty where
  left_id := hstar_hempty_l
  right_id := hstar_hempty_r

private theorem himpl_of_eq {P Q : Hprop} (h : P = Q) : P ⊢ₕ Q := h ▸ himpl_refl P

local macro "star_ac" : tactic => `(tactic| exact himpl_of_eq (by ac_rfl))

example (P Q R : Hprop) : P ⋆ (Q ⋆ hempty) ⋆ R ⊢ₕ R ⋆ Q ⋆ P := by star_ac

/-!
둘째는 이미 아는 함의로 왼쪽 식의 일부를 바꾸는 일이다. 목표가 `H ⊢ₕ H'`이고 `P ⊢ₕ P'`를 안다고 하자. `H`가
`P ⋆ F`의 순서를 바꾼 식이라면 `P' ⋆ F ⊢ₕ H'`만 증명하면 된다. 이것이 `LibSepReference`의 `xchange_lemma`다. 전술
`exchange e keeping F`는 아는 함의 `e`와 그대로 둘 부분 `F`를 받아 이 보조정리를 적용하고, 순서를 바꾸는 부분은
`star_ac`로 증명한다.
-/

local macro "exchange " e:term " keeping " F:term : tactic =>
  `(tactic| refine xchange_lemma (F := $F) $e (by star_ac) ?_)

/-!
이 강의의 원래 버전은 그대로 둘 부분까지 스스로 찾아내는 훨씬 강력한 단순화 전술을 쓴다. 여기 전술에는 `F`를 직접
알려 주어야 하지만, 힙을 언급하지 않고 아래 증명을 진행하기에는 충분하다.

#### `hwand`의 다른 성질

이제 분리 함의 연산자의 주요 성질을 살펴본다.

함의 연산자 `→`와 마찬가지로 `P -⋆ Q`는 `P`에 대해서는 반변이고 `Q`에 대해서는 공변이다.
-/

theorem hwand_himpl {P P' Q Q' : Hprop} (contra : himpl P' P) (cov : himpl Q Q') :
    himpl (hwand P Q) (hwand P' Q') := by
  apply himpl_hwand_r
  exchange contra keeping (P -⋆ Q)
  exact himpl_trans (hwand_cancel P Q) cov

/-!
`P -⋆ Q`와 `Q -⋆ R`을 분리 결합하면 `P -⋆ R`로 단순화할 수 있다. 산술 항등식 `(-P + Q) + (-Q + R) = (-P + R)`이나 일반
함의의 추이성을 떠올려 보라.
-/

theorem hwand_trans_elim (P Q R : Hprop) :
    himpl (hstar (hwand P Q) (hwand Q R)) (hwand P R) := by
  apply himpl_hwand_r
  exchange hwand_cancel P Q keeping (Q -⋆ R)
  exact hwand_cancel Q R

/-!
빈 힙은 `P -⋆ P`를 만족한다. 직관적으로는 `0`을 `-P + P`로 다시 쓰는 것과 같다.
-/

theorem himpl_hempty_hwand_same (P : Hprop) : himpl hempty (hwand P P) := by
  apply himpl_hwand_r
  star_ac

/-!
이제 `hwand`가 `hempty`, `hpure`와 어떤 관계를 맺는지 살펴보자.

힙 술어 `hempty -⋆ P`는 `P`와 같다. 뺄셈 비유로 보면 `-0 + P`를 `P`로 쓰는 것이다.
-/

theorem hwand_hempty_l (P : Hprop) : hwand hempty P = P := by
  apply himpl_antisymm
  · have elim := hwand_cancel hempty P
    simpa only [hstar_hempty_l] using elim
  · refine (hwand_equiv (P := hempty) (F := P) (Q := P)).mpr ?_
    rw [hstar_hempty_l]
    exact himpl_refl P

/-!
위 보조정리에 따르면 분리 함의의 왼쪽에 있는 `hempty`는 없앨 수 있다. 더 일반적으로는 `p`가 참이라면 분리 함의 왼쪽에
있는 순수 술어 `hpure p`도 없앨 수 있다.

#### 연습문제: 별 2개, 표준, 특히 유용 (hwand_hpure_l)
-/

theorem hwand_hpure_l (p : Prop) (P : Hprop) (hp : p) : hwand (hpure p) P = P := by
  sorry

/-!
반대로 힙이 `hpure p -⋆ Q`를 만족함을 보이려면 `p`가 참이라고 가정했을 때 그 힙이 `Q`를 만족함을 보이면 된다. 먼저 힙
함의의 왼쪽에 있는 순수 사실을 문맥으로 옮기는 규칙을 증명한다.
-/

theorem himpl_hstar_hpure_l {p : Prop} {P Q : Hprop} (h : p → P ⊢ₕ Q) : hpure p ⋆ P ⊢ₕ Q := by
  intro s hs
  obtain ⟨hp, hP⟩ := (hstar_pure_l _ _ _).mp hs
  exact h hp s hP

theorem himpl_hwand_hpure_r {P Q : Hprop} {p : Prop} (h : p → P ⊢ₕ Q) : P ⊢ₕ (hpure p -⋆ Q) :=
  himpl_hwand_r (himpl_hstar_hpure_l h)

/-!
#### 연습문제: 별 2개, 표준, 선택 (himpl_hwand_hpure_lr)

`hpure (p → q)`가 `hpure p -⋆ hpure q`를 함의함을 증명하라. 힌트: `himpl_hwand_hpure_r`로 시작하라.
`hpure (p → q) h`의 증명은 순서쌍이므로 `rintro`로 분해할 수 있다.
-/

theorem himpl_hwand_hpure_lr (p q : Prop) : hpure (p → q) ⊢ₕ (hpure p -⋆ hpure q) := by
  sorry

/-!
분리 함의 왼쪽의 인자는 커링하거나 반대로 하나로 묶어도 동치다. `A × B → C` 타입의 함수와 `A → B → C` 타입의 함수가
서로 대응하는 것과 같다.

힙 술어 `P ⋆ Q -⋆ R`, `P -⋆ Q -⋆ R`, `Q -⋆ P -⋆ R`은 모두 같다. 직관적으로는 셋 다 `R`에서 `P`와 `Q`가 빠진 상태를
나타낸다. 인자를 묶은 형태와 커링한 첫 번째 형태가 같다는 것이 아래 보조정리다. 세 번째 형태는 교환법칙
`P ⋆ Q = Q ⋆ P`에서 따라온다.
-/

theorem hwand_curry_eq (P Q R : Hprop) : hwand (hstar P Q) R = hwand P (hwand Q R) := by
  apply himpl_antisymm
  · apply himpl_hwand_r
    apply himpl_hwand_r
    exchange hwand_cancel (P ⋆ Q) R keeping hempty
    star_ac
  · apply himpl_hwand_r
    exchange hwand_cancel P (Q -⋆ R) keeping Q
    exchange hwand_cancel Q R keeping hempty
    star_ac

example (P Q R : Hprop) : (P -⋆ Q -⋆ R) = (Q -⋆ P -⋆ R) := by
  rw [← hwand_curry_eq, hstar_comm, hwand_curry_eq]

/-!
분리 함의에 따로 결합된 자원을 함의의 오른쪽으로 옮길 수 있다는 성질도 흥미롭다. `(P -⋆ Q) ⋆ F`의 `F`를 함의 오른쪽의
`Q`와 결합하면 `P -⋆ Q ⋆ F`를 얻는다. "`F`를 소유하고 있고 `P`를 받으면 `Q`를 소유할 수 있다면, `P`를 받았을 때 `Q`와
`F`를 모두 소유할 수 있다"라고 읽을 수 있다.
-/

theorem hstar_hwand (P Q F : Hprop) : himpl (hstar (hwand P Q) F) (hwand P (hstar Q F)) := by
  apply himpl_hwand_r
  exchange hwand_cancel P Q keeping F
  exact himpl_refl _

/-!
역방향은 성립하지 않는다. `P -⋆ Q ⋆ F`가 `(P -⋆ Q) ⋆ F`를 함의하지는 않는다. `P`에 `hpure False`를 대입해 보자. 모든
힙이 `hpure False -⋆ Q ⋆ F`를 만족하므로 이 술어는 힙에 아무 제약도 주지 않는다. 반면 `(hpure False -⋆ Q) ⋆ F`를
증명하려면 `F`를 만족하는 힙 조각을 실제로 제시해야 한다. `F`도 `hpure False`라면 그런 조각은 없다.
-/

example : ¬ ∀ P Q F : Hprop, (P -⋆ Q ⋆ F) ⊢ₕ ((P -⋆ Q) ⋆ F) := by
  intro all
  obtain ⟨_, _, _, _, ⟨no, _⟩, _⟩ := all (hpure False) hempty (hpure False) empty
    (fun _ _ no => no.1.elim)
  exact no

/-!
#### 연습문제: 별 1개, 표준, 특히 유용 (himpl_hwand_hstar_same_r)

`F`가 `P -⋆ P ⋆ F`를 함의함을 증명하라.
-/

theorem himpl_hwand_hstar_same_r (P F : Hprop) : himpl F (hwand P (hstar P F)) :=
  hwand_equiv.mpr (himpl_refl _)

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (hwand_cancel_part)

`P ⋆ (P ⋆ Q -⋆ R)`에서 `Q -⋆ R`을 얻을 수 있음을 증명하라.
-/

theorem hwand_cancel_part (P Q R : Hprop) : P ⋆ (P ⋆ Q -⋆ R) ⊢ₕ (Q -⋆ R) := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (hwand_frame)

`P -⋆ Q`가 `P ⋆ F -⋆ Q ⋆ F`를 함의함을 증명하라.
-/

theorem hwand_frame (P Q F : Hprop) : himpl (hwand P Q) (hwand (hstar P F) (hstar Q F)) := by
  refine hwand_equiv.mpr ?_
  rw [hstar_assoc, hstar_comm F (hwand P Q), ← hstar_assoc]
  exact hstar_mono (hwand_cancel P Q) (himpl_refl F)

/-!
#### 연습문제: 별 3개, 표준, 선택 (hwand_inv)

`hwand`에 관한 다음 역전 보조정리를 증명하라. `hexists`를 쓴 정의에서 출발하면 품이 조금 든다. 여기서 택한 정의에서는
정의를 펼친 것이 곧 이 명제다.
-/

theorem hwand_inv {a f : Heap} {P Q : Hprop} (d : disjoint a f) (p : P a)
    (w : hwand P Q f) : Q (union a f) := w a d p

/-!
### 사후 조건을 위한 분리 함의 연산자 `qwand`의 정의

이제 분리 함의를 사후 조건에 적용할 수 있도록 일반화해 `Q1 -⋆ₚ Q2` 형태의 술어를 도입한다. 사후 조건 둘 사이의 분리
함의는 사후 조건이 아니라 `Hprop` 타입의 힙 술어를 만든다는 점에 주목하라.

    hexists fun H0 => H0 ⋆ hpure ((fun v => Q1 v ⋆ H0) ⊢ₚ Q2)

`qwand`를 정의하는 방법은 두 가지다. 첫 번째는 위 식처럼 어떤 힙 술어 `H0`가 존재해, `H0`를 `Q1`과 분리 결합하면
`Q2`를 얻는다고 하는 것이다.

두 번째는 전칭 한정사 `hforall`을 이용해 `hwand` 위에 `qwand`를 직접 정의하는 것이다.
-/

def qwand (P Q : Post) : Hprop := hforall (fun v => hwand (P v) (Q v))

local infix:60 " -⋆ₚ " => qwand

/-!
이 장 뒤에서 두 정의가 같은 연산자를 정의함을 증명한다. 실제로 사후 조건 사이의 분리 함의를 이용할 때에는 전칭
한정사를 특정 값으로 구체화하는 방법이 가장 유용하므로 두 번째를 정의로 택한다. 아래 정리가 바로 이 구체화 연산이다.
`hforall`의 구체화 성질에서 곧바로 따라온다.
-/

theorem qwand_specialize (P Q : Post) (v : Val) : himpl (qwand P Q) (hwand (P v) (Q v)) :=
  hforall_specialize (fun v => P v -⋆ Q v) v

/-!
`qwand`는 `hwand`의 성질에 대응하는 여러 성질을 만족한다. 첫째, `qwand`를 특징짓는 동치 규칙이 있다.
-/

theorem qwand_equiv {F : Hprop} {P Q : Post} :
    himpl F (qwand P Q) ↔ ∀ v, himpl (hstar (P v) F) (Q v) := by
  constructor
  · intro h v
    exact hwand_equiv.mp (fun s hs => h s hs v)
  · intro h s hs v
    exact (hwand_equiv.mpr (h v)) s hs

/-!
둘째, `qwand`에도 상쇄 규칙이 성립한다.
-/

theorem qwand_cancel (P Q : Post) : qimpl (fun v => hstar (P v) (qwand P Q)) Q :=
  qwand_equiv.mp (himpl_refl _)

/-!
셋째, `P -⋆ₚ Q`는 `P`에 대해서는 반변이고 `Q`에 대해서는 공변이다.
-/

theorem qwand_himpl {P P' Q Q' : Post} (contra : qimpl P' P) (cov : qimpl Q Q') :
    himpl (qwand P Q) (qwand P' Q') :=
  fun frame hframe v => hwand_himpl (contra v) (cov v) frame (hframe v)

/-!
넷째, `P -⋆ₚ Q`에 분리 결합된 자원을 분리 함의의 오른쪽으로 옮길 수 있다.
-/

theorem hstar_qwand (P Q : Post) (F : Hprop) :
    himpl (hstar (qwand P Q) F) (qwand P (fun v => hstar (Q v) F)) := by
  refine qwand_equiv.mpr fun v => ?_
  exchange qwand_cancel P Q v keeping F
  exact himpl_refl _

/-!
#### 연습문제: 별 1개, 표준, 특히 유용 (himpl_qwand_hstar_same_r)

`F`가 `P -⋆ₚ (fun v => P v ⋆ F)`를 함의함을 증명하라.
-/

theorem himpl_qwand_hstar_same_r (P : Post) (F : Hprop) :
    himpl F (qwand P (fun v => hstar (P v) F)) := qwand_equiv.mpr (fun _ => himpl_refl _)

/-!
#### 연습문제: 별 2개, 표준, 선택 (qwand_cancel_part)

`H ⋆ ((fun v => P v ⋆ H) -⋆ₚ Q)`에서 `P -⋆ₚ Q`를 얻을 수 있음을 증명하라. 힌트: `exchange`를 쓰라.
-/

theorem qwand_cancel_part (H : Hprop) (P Q : Post) :
    H ⋆ ((fun v => P v ⋆ H) -⋆ₚ Q) ⊢ₕ (P -⋆ₚ Q) := by
  sorry

/-!
### 분리 함의가 든 힙 함의 단순화하기

힙 함의를 자동으로 단순화하는 전술을 만들면 분리 함의를 인식해 자주 나타나는 단순화를 대신하게 할 수 있다. 여기서는
지금까지 증명한 보조정리와 `exchange` 전술로 같은 단순화를 직접 수행한다. 각 예제는 어떤 상황에 어떤 보조정리를 쓰는지
보여 준다. 가설 `rest`가 있으면, 그것이 단순화한 뒤에 남는 함의다.

먼저 분리 함의를 상쇄할 수 있는 경우다. 여러 술어의 분리 논리곱에 `H2 -⋆ H3`와 `H2`가 함께 있으면 둘을 `H3`로
단순화한다.
-/

example (H1 H2 H3 H4 H5 : Hprop) (rest : H3 ⋆ H1 ⋆ H4 ⊢ₕ H5) :
    H1 ⋆ (H2 -⋆ H3) ⋆ H4 ⋆ H2 ⊢ₕ H5 := by
  exchange hwand_cancel H2 H3 keeping H1 ⋆ H4
  exact rest

/-!
인자를 하나로 묶은 분리 함의도 단순화할 수 있다. 여러 술어의 분리 논리곱에 `H1 ⋆ H2 ⋆ H3 -⋆ H4`와 `H2`가 있으면 둘을
`H1 ⋆ H3 -⋆ H4`로 바꿀 수 있다. `H2`를 맨 앞으로 옮긴 뒤 그 인자만 커링하면 된다.
-/

example (H1 H2 H3 H4 H5 H6 : Hprop) (rest : (H1 ⋆ H3 -⋆ H4) ⋆ H5 ⊢ₕ H6) :
    (H1 ⋆ H2 ⋆ H3 -⋆ H4) ⋆ H5 ⋆ H2 ⊢ₕ H6 := by
  rw [show H1 ⋆ H2 ⋆ H3 = H2 ⋆ H1 ⋆ H3 by ac_rfl, hwand_curry_eq H2]
  exchange hwand_cancel H2 (H1 ⋆ H3 -⋆ H4) keeping H5
  exact rest

/-!
오른쪽에 분리 함의만 남으면 도입 규칙 `himpl_hwand_r`을 적용한다. 아래 예제에서는 먼저 양쪽의 `H1`을 상쇄하고, 그다음
오른쪽의 `H3`를 왼쪽으로 옮긴다.
-/

example (H1 H2 H3 H4 H5 : Hprop) (rest : H3 ⋆ H2 ⊢ₕ H4 ⋆ H5) :
    H1 ⋆ H2 ⊢ₕ H1 ⋆ (H3 -⋆ H4 ⋆ H5) := by
  apply himpl_frame_r
  apply himpl_hwand_r
  exact rest

/-!
서로 다른 분리 함의에 대한 단순화를 여러 번 이어서 수행할 수도 있다.
-/

example (H1 H2 H3 H4 H5 : Hprop) (rest : H3 ⋆ H4 ⊢ₕ H5) :
    H2 ⋆ (H1 -⋆ H3) ⋆ H4 ⋆ (H2 -⋆ H1) ⊢ₕ H5 := by
  exchange hwand_cancel H2 H1 keeping (H1 -⋆ H3) ⋆ H4
  exchange hwand_cancel H1 H3 keeping H4
  exact rest

/-!
함의 양쪽에서 단순화를 반복할 수도 있다.
-/

example (H1 H2 H3 H4 H5 : Hprop) :
    H1 ⋆ H2 ⋆ (H1 ⋆ H3 -⋆ (H4 -⋆ H5)) ⋆ H4 ⊢ₕ ((H2 -⋆ H3) -⋆ H5) := by
  apply himpl_hwand_r
  exchange hwand_cancel H2 H3 keeping H1 ⋆ (H1 ⋆ H3 -⋆ (H4 -⋆ H5)) ⋆ H4
  exchange hwand_cancel (H1 ⋆ H3) (H4 -⋆ H5) keeping H4
  exchange hwand_cancel H4 H5 keeping hempty
  star_ac

/-!
사후 조건의 분리 함의도 같은 방식으로 다룬다. `Q1 -⋆ₚ Q2`와 `Q1 v`를 분리 결합한 것은 `Q2 v`로 단순화된다.
-/

example (v : Val) (Q1 Q2 : Post) (H1 H2 : Hprop) (rest : Q2 v ⋆ H1 ⊢ₕ H2) :
    (Q1 -⋆ₚ Q2) ⋆ H1 ⋆ Q1 v ⊢ₕ H2 := by
  exchange qwand_cancel Q1 Q2 v keeping H1
  exact rest

/-!
마지막은 오른쪽이 분리 함의인 힙 함의다. 첫 단계에서 목표가 `(H1 ⋆ H3) ⋆ (H1 -⋆ H2) ⊢ₕ H2 ⋆ H3`로 바뀐다.
-/

example (H1 H2 H3 : Hprop) : (H1 -⋆ H2) ⊢ₕ (H1 ⋆ H3 -⋆ H2 ⋆ H3) := by
  apply himpl_hwand_r
  exchange hwand_cancel H1 H2 keeping H3
  exact himpl_refl _

/-!
### 분리 논리 연산자 모아 보기

지금까지 나온 연산자는 모두 힙에 대한 술어다. 아래 등식은 모두 `rfl`로 증명되므로 정의를 그대로 보여 준다. 먼저 기본
연산자다.
-/

example : hempty = fun h => h = empty := rfl

example (p : Loc) (v : Val) : p ↦ₕ v = fun h => h = single p v := rfl

example (P Q : Hprop) :
    P ⋆ Q = fun h => ∃ a b, disjoint a b ∧ P a ∧ Q b ∧ h = union a b := rfl

example (J : α → Hprop) : hexists J = fun h => ∃ x, J x h := rfl

example (J : α → Hprop) : hforall J = fun h => ∀ x, J x h := rfl

/-!
나머지 연산자도 직접 정의되어 있다.
-/

example (p : Prop) : hpure p = fun h => p ∧ hempty h := rfl

example (P Q : Hprop) : hor P Q = fun h => P h ∨ Q h := rfl

example (P Q : Hprop) : hand P Q = fun h => P h ∧ Q h := rfl

example (P Q : Hprop) :
    (P -⋆ Q) = fun frame => ∀ h, disjoint h frame → P h → Q (union h frame) := rfl

example (P Q : Post) :
    (P -⋆ₚ Q) = fun frame => ∀ v h, disjoint h frame → P v h → Q v (union h frame) := rfl

/-!
나머지 연산자를 기본 연산자의 조합으로 얻을 수도 있다.

  - `hpure p`는 `hexists fun _ : p => hempty`와 같다. 바로 아래에서 증명한다.
  - `hor P Q`는 `hexists fun b : Bool => if b then P else Q`와 같다. (연습문제 `hor_eq_hor'`)
  - `hand P Q`는 `hforall fun b : Bool => if b then P else Q`와 같다. (연습문제 `hand_eq_hand'`)
  - `P -⋆ Q`는 `hexists fun F => F ⋆ hpure (P ⋆ F ⊢ₕ Q)`와 같다. (선택 절에서 증명하는 `hwand_eq_hexists`)
  - `P -⋆ₚ Q`는 정의상 `hforall fun v => P v -⋆ Q v`다.

두 방식에는 각각 장점이 있다. 직접 정의에서는 힙을 하나 도입하기만 하면 `rintro`, `cases`, `exact` 같은 Lean의 일반
전술을 바로 쓸 수 있다. 파생 정의에서는 기본 연산자의 성질로 증명하므로 힙이 아예 나타나지 않아도 된다.
-/

theorem hpure_eq_hexists (p : Prop) : hpure p = hexists fun _ : p => hempty := by
  funext h
  exact propext ⟨fun ⟨hp, e⟩ => ⟨hp, e⟩, fun ⟨hp, e⟩ => ⟨hp, e⟩⟩

example (P Q : Post) : (P -⋆ₚ Q) = hforall fun v => P v -⋆ Q v := rfl

/-!
### 분기 프레임 규칙

귀결-프레임 규칙을 떠올려 보자. 이 규칙은 여러 곳에서 쓰인다. 예를 들어 명세를 아는 함수의 호출을 추론할 때
사용한다. `triple_frame`과 `triple_conseq`를 합치면 얻을 수 있다.
-/

theorem triple_conseq_frame {H H1 : Hprop} {Q Q1 : Post} {t : Trm} (H2 : Hprop)
    (run : triple t H1 Q1) (pre : H ⊢ₕ H1 ⋆ H2) (post : (fun v => Q1 v ⋆ H2) ⊢ₚ Q) :
    triple t H Q :=
  triple_conseq pre (triple_frame run) post

/-!
이 규칙을 적용할 때는 `H2`를 정해야 해서 실제 증명에서 문제가 생긴다. 구체적인 예는 뒤에서 자세히 보자. `H2`를 손으로
적기는 번거로우므로 `H`에서 `H1`을 뺀 나머지로 추론하고, 그 값을 마지막 전제에서 `fun v => Q1 v ⋆ H2`를 구성하는 데
쓰고 싶다. 메타변수 `?H2`를 남겨 두고 첫 번째 함의를 증명하는 동안 값이 정해지게 하면 한 하위 목표에서 얻은 정보를
다른 목표로 넘길 수 있다. 하지만 `H`에 존재 한정사가 있으면 보통 `himpl_hexists_l`과 `intro`로 `H ⊢ₕ H1 ⋆ ?H2`의
왼쪽에서 그 변수를 먼저 꺼낸다. `intro`로 문맥에 추가한 변수는 그보다 먼저 만들어진 `?H2`의 유효 범위 바깥에 있으므로
원하는 값을 대입하지 못한다.

분기 프레임 규칙은 분리 함의를 써서 두 전제 `H ⊢ₕ H1 ⋆ H2`와 `(fun v => Q1 v ⋆ H2) ⊢ₚ Q`를 `H2`가 없는 한 전제
`H ⊢ₕ H1 ⋆ (Q1 -⋆ₚ Q)`로 합친다. 이 식이 나오는 과정을 보자. `qwand_equiv`에 따라 두 번째 전제는
`H2 ⊢ₕ (Q1 -⋆ₚ Q)`와 동치다. 첫 번째 전제에서 `H2`를 `Q1 -⋆ₚ Q`로 바꾸면 새 전제를 얻는다. 두 함의를 하나로 합친 결과가
아래의 분기 프레임 규칙이다. 증명은 귀결-프레임 규칙에 `H2 := Q1 -⋆ₚ Q`를 넣은 것이다.
-/

theorem triple_ramified_frame {P H : Hprop} {R Q : Post} {t : Trm}
    (run : triple t P R) (pre : himpl H (hstar P (qwand R Q))) : triple t H Q :=
  triple_conseq_frame (R -⋆ₚ Q) run pre (qwand_cancel R Q)

/-!
거꾸로 분기 프레임 규칙에서도 귀결-프레임 규칙을 유도할 수 있다. 따라서 두 규칙의 표현력은 같다.
-/

theorem triple_conseq_frame_of_ramified_frame {H H1 : Hprop} {Q Q1 : Post} {t : Trm}
    (H2 : Hprop) (run : triple t H1 Q1) (pre : H ⊢ₕ H1 ⋆ H2)
    (post : (fun v => Q1 v ⋆ H2) ⊢ₚ Q) : triple t H Q := by
  apply triple_ramified_frame run
  refine himpl_trans pre (himpl_frame_r H1 ?_)
  exact qwand_equiv.mpr post

/-!
## 더 알아보기

### 분기 프레임 규칙의 장점

귀결-프레임 규칙은 힙 술어 `H2`를 메타변수로 두고 값을 정하는 과정 때문에 실제 증명에서 쓰기 불편할 수 있다고 했다.
구체적인 예에서 어떤 문제가 생기는지 살펴보고, 같은 예를 분기 프레임 규칙이 어떻게 처리하는지 비교해 보자.

참조 셀을 할당하는 기본 연산 `ref`의 명세를 떠올려 보자.
-/

example (v : Val) :
    triple (unary .ref v) hempty (fun r => hexists fun p => hpure (r = .loc p) ⋆ p ↦ₕ v) :=
  triple_ref v

/-!
`triple_ref`의 사전 조건과 사후 조건 양쪽에 힙 술어 `hexists fun l => hexists fun w => l ↦ₕ w`를 추가한 트리플을
유도하려 한다고 하자. 이 술어는 위치와 값이 전혀 지정되지 않은 다른 참조 셀이 존재함을 뜻한다. 다소 인위적인 예지만
무엇이 문제인지 잘 보여 준다.

    error: Type mismatch
      himpl_refl (l ↦ₕ w)
    has type
      l ↦ₕ w ⊢ₕ l ↦ₕ w
    but is expected to have type
      l ↦ₕ w ⊢ₕ ?H2

먼저 귀결-프레임 규칙을 써 보자. `?H2`를 비워 두고 사전 조건에서 한정 변수를 꺼낸다. 그런 다음 `?H2`로 `l ↦ₕ w`를
고르고 싶지만 마지막 단계에서 위와 같은 오류가 난다. `l`과 `w`는 `?H2`를 도입한 시점에는 없던 변수이기 때문이다.
아래의 `fail_if_success`는 이 시도가 실패함을 확인한다. 한정사까지 포함한 프레임을 손으로 적으면 증명이 된다.
-/

example (v : Val) :
    triple (unary .ref v) (hexists fun l => hexists fun w => l ↦ₕ w)
      (fun r => (hexists fun p => hpure (r = .loc p) ⋆ p ↦ₕ v) ⋆
        hexists fun l => hexists fun w => l ↦ₕ w) := by
  fail_if_success
    refine triple_conseq_frame ?H2 (triple_ref v) ?pre ?post
    case pre =>
      apply himpl_hexists_l
      intro l
      apply himpl_hexists_l
      intro w
      rw [hstar_hempty_l]
      exact himpl_refl (l ↦ₕ w)
  exact triple_conseq_frame (hexists fun l => hexists fun w => l ↦ₕ w) (triple_ref v)
    (by star_ac) (qimpl_refl _)

/-!
이번에는 분기 프레임 규칙으로 똑같은 증명을 해 보자. 앞의 문제가 나타나지 않는다. 여기서도 왼쪽의 존재 한정 변수를
꺼내지만, 이후 추론 전체가 `l`과 `w`가 문맥에 있는 같은 하위 목표에서 이루어지므로 문제가 없다. 그다음 목표는
`l ↦ₕ w ⊢ₕ (Q1 -⋆ₚ Q2)` 형태이고, `qwand_equiv`로 사후 조건 사이의 함의로 바꾼다.
-/

theorem triple_ref_extended (v : Val) :
    triple (unary .ref v) (hexists fun l => hexists fun w => l ↦ₕ w)
      (fun r => (hexists fun p => hpure (r = .loc p) ⋆ p ↦ₕ v) ⋆
        hexists fun l => hexists fun w => l ↦ₕ w) := by
  apply triple_ramified_frame (triple_ref v)
  apply himpl_hexists_l
  intro l
  apply himpl_hexists_l
  intro w
  rw [hstar_hempty_l, qwand_equiv]
  intro r
  apply himpl_frame_r
  exact himpl_hexists_r l (himpl_hexists_r w (himpl_refl _))

/-!
### 그럴듯하지만 성립하지 않는 분리 함의의 성질

`hempty ⊢ₕ (H -⋆ H)`는 임의의 `H`에 대해 성립하지만, 반대 방향 `(H -⋆ H) ⊢ₕ hempty`는 성립하지 않는다. 반례로 `H`에
`hpure False`를 넣어 보자. 어떤 힙이든 `hpure False -⋆ hpure False`를 만족하지만 `hempty`를 만족하는 힙은 빈
힙뿐이다.
-/

theorem himpl_hwand_same_hempty_counterexample : ¬ ∀ H : Hprop, (H -⋆ H) ⊢ₕ hempty := by
  intro all
  have bad : single 1 Val.unit = empty :=
    all (hpure False) (single 1 .unit) (fun _ _ no => no.1.elim)
  have : (single 1 Val.unit).get 1 = (empty : Heap).get 1 := by rw [bad]
  simp [empty] at this

/-!
상쇄 보조정리의 역인 `Q ⊢ₕ P ⋆ (P -⋆ Q)`도 그럴듯하지만 일반적으로 거짓이다. 반례로 `Q := hempty`와
`P := hpure False`를 택하자. 빈 힙은 함의의 왼쪽을 만족하지만 `hpure False ⋆ (hpure False -⋆ hempty)`는 만족하지
않는다. 아무 가정 없이 `False`를 증명할 수 없기 때문이다.
-/

theorem not_himpl_hwand_r_inv_reciprocal : ∃ P Q : Hprop, ¬ (Q ⊢ₕ P ⋆ (P -⋆ Q)) := by
  refine ⟨hpure False, hempty, fun all => ?_⟩
  obtain ⟨no, _⟩ := (hstar_pure_l _ _ _).mp (all empty rfl)
  exact no

/-!
더 일반적으로, 왼쪽에 근거가 없는데도 갑자기 오른쪽에 분리 함의가 생기는 식은 의심해 보아야 한다.

`hwand_trans_elim`이 말하는 `(P -⋆ Q) ⋆ (Q -⋆ R) ⊢ₕ (P -⋆ R)`은 성립한다. `≤`를 느슨하게 '일부이다'라는 뜻으로
생각하면 왼쪽 식이 `P ≤ Q`와 `Q ≤ R`을 함께 표현한다고 볼 수 있다. 반면 `(P -⋆ R) ⊢ₕ (P -⋆ Q) ⋆ (Q -⋆ R)`은 거짓이다.
`P ≤ R`만으로는 `P ≤ Q`나 `Q ≤ R`을 정당화할 수 없다. 반례에서는 `P`와 `R`에 `hempty`를, `Q`에 `hpure False`를 넣는다.
-/

theorem hwand_trans_elim_reciprocal_false :
    ¬ ∀ P Q R : Hprop, (P -⋆ R) ⊢ₕ (P -⋆ Q) ⋆ (Q -⋆ R) := by
  intro all
  have here := all hempty (hpure False) hempty empty
    (himpl_hempty_hwand_same hempty empty rfl)
  rw [hwand_hempty_l] at here
  exact ((hstar_pure_l _ _ _).mp here).1

/-!
## 선택 학습

### 분리 함의의 여러 정의가 동치임을 보이기

지금까지 제시한 `P -⋆ Q`의 정의와 규칙을 네 가지로 정리하고 서로 동치임을 증명하자.

  1. 힙으로 직접 정의한다. `fun frame => ∀ h, disjoint h frame → P h → Q (union h frame)`
  2. 기존 연산자로 정의한다. `hexists fun F => F ⋆ hpure (P ⋆ F ⊢ₕ Q)`
  3. 동치 `hwand_equiv`로 특징짓는다. 모든 `F`, `P`, `Q`에 대해 `F ⊢ₕ (P -⋆ Q) ↔ P ⋆ F ⊢ₕ Q`이다.
  4. 도입 규칙 `himpl_hwand_r`과 제거 규칙 `hwand_cancel`의 쌍으로 특징짓는다.

네 가지가 동치임을 보이려면 먼저 (1)과 (2), 이어서 (2)와 (3), 마지막으로 (3)과 (4)가 동치임을 증명하면 된다. 각각을
후보 연산자 `op`에 대한 성질로 표현한다.
-/

namespace HwandEquiv

abbrev Op := Hprop → Hprop → Hprop

def hwand_characterization_1 (op : Op) : Prop :=
  op = fun P Q frame => ∀ h, disjoint h frame → P h → Q (union h frame)

def hwand_characterization_2 (op : Op) : Prop :=
  op = fun P Q => hexists fun F => F ⋆ hpure (P ⋆ F ⊢ₕ Q)

def hwand_characterization_3 (op : Op) : Prop :=
  ∀ F P Q, F ⊢ₕ op P Q ↔ P ⋆ F ⊢ₕ Q

def hwand_characterization_4 (op : Op) : Prop :=
  (∀ F P Q, P ⋆ F ⊢ₕ Q → F ⊢ₕ op P Q) ∧ (∀ P Q, P ⋆ op P Q ⊢ₕ Q)

/-!
핵심은 앞의 두 정의가 같다는 등식이다. 왼쪽에서 오른쪽으로는 분리 함의 자체를 증인 `F`로 고른다. 오른쪽에서
왼쪽으로는 `F`를 꺼내 도입 규칙을 쓴다. 이 정리는 (1)로 정의한 `hwand`에 대해 기술했다.
-/

theorem hwand_eq_hexists (P Q : Hprop) :
    (P -⋆ Q) = hexists fun F => F ⋆ hpure (P ⋆ F ⊢ₕ Q) := by
  apply himpl_antisymm
  · intro h w
    exact ⟨P -⋆ Q, (hstar_pure_r _ _ _).mpr ⟨hwand_cancel P Q, w⟩⟩
  · apply himpl_hexists_l
    intro F h hF
    obtain ⟨imp, f⟩ := (hstar_pure_r _ _ _).mp hF
    exact himpl_hwand_r imp h f

/-!
다음 증명은 참고용이다. 각 단계를 자세히 따라가지 않아도 된다.
-/

theorem hwand_characterization_1_iff_2 (op : Op) :
    hwand_characterization_1 op ↔ hwand_characterization_2 op := by
  have same : (fun P Q => P -⋆ Q) = fun P Q => hexists fun F => F ⋆ hpure (P ⋆ F ⊢ₕ Q) :=
    funext fun P => funext fun Q => hwand_eq_hexists P Q
  unfold hwand_characterization_1 hwand_characterization_2
  rw [← same]
  rfl

theorem hwand_characterization_2_iff_3 (op : Op) :
    hwand_characterization_2 op ↔ hwand_characterization_3 op := by
  constructor
  · rintro rfl F P Q
    change F ⊢ₕ (hexists fun F => F ⋆ hpure (P ⋆ F ⊢ₕ Q)) ↔ _
    rw [← hwand_eq_hexists]
    exact hwand_equiv
  · intro h
    funext P Q
    rw [← hwand_eq_hexists]
    exact himpl_antisymm (himpl_hwand_r ((h _ _ _).mp (himpl_refl _)))
      ((h _ _ _).mpr (hwand_cancel P Q))

theorem hwand_characterization_3_iff_4 (op : Op) :
    hwand_characterization_3 op ↔ hwand_characterization_4 op := by
  constructor
  · intro h
    exact ⟨fun F P Q => (h F P Q).mpr, fun P Q => (h _ P Q).mp (himpl_refl _)⟩
  · rintro ⟨introRule, elimRule⟩ F P Q
    constructor
    · intro m
      exact himpl_trans (himpl_frame_r P m) (elimRule P Q)
    · exact introRule F P Q

end HwandEquiv

/-!
### 사후 조건에 대한 분리 함의의 동치 정리

다음으로 `P -⋆ₚ Q`를 특징짓는 다섯 가지 방식이 모두 동치임을 증명한다.

  1. 힙으로 직접 정의한다. `fun frame => ∀ v h, disjoint h frame → P v h → Q v (union h frame)`
  2. `hexists`로 정의한다. `hexists fun F => F ⋆ hpure ((fun v => P v ⋆ F) ⊢ₚ Q)`
  3. 전칭 한정사로 정의한다. `hforall fun v => P v -⋆ Q v`
  4. 동치 `qwand_equiv`로 특징짓는다. 모든 `F`, `P`, `Q`에 대해 `F ⊢ₕ (P -⋆ₚ Q) ↔ (fun v => P v ⋆ F) ⊢ₚ Q`이다.
  5. 도입 규칙(`qwand_equiv`의 오른쪽에서 왼쪽 방향)과 제거 규칙 `qwand_cancel`의 쌍으로 특징짓는다.

`qwand`에만 해당하는 정의 (3)을 제외하면 증명은 `hwand`의 동치 증명과 거의 같다. `hforall`과 `hwand`도 힙으로 정의되어
있으므로 (1)과 (3)은 정의상 동치다.
-/

namespace QwandEquiv

abbrev Op := Post → Post → Hprop

def qwand_characterization_1 (op : Op) : Prop :=
  op = fun P Q frame => ∀ v h, disjoint h frame → P v h → Q v (union h frame)

def qwand_characterization_2 (op : Op) : Prop :=
  op = fun P Q => hexists fun F => F ⋆ hpure ((fun v => P v ⋆ F) ⊢ₚ Q)

def qwand_characterization_3 (op : Op) : Prop :=
  op = fun P Q => hforall fun v => P v -⋆ Q v

def qwand_characterization_4 (op : Op) : Prop :=
  ∀ F P Q, F ⊢ₕ op P Q ↔ (fun v => P v ⋆ F) ⊢ₚ Q

def qwand_characterization_5 (op : Op) : Prop :=
  (∀ F P Q, (fun v => P v ⋆ F) ⊢ₚ Q → F ⊢ₕ op P Q) ∧
    (∀ P Q, (fun v => P v ⋆ op P Q) ⊢ₚ Q)

theorem qwand_eq_hexists (P Q : Post) :
    (P -⋆ₚ Q) = hexists fun F => F ⋆ hpure ((fun v => P v ⋆ F) ⊢ₚ Q) := by
  apply himpl_antisymm
  · intro h w
    exact ⟨P -⋆ₚ Q, (hstar_pure_r _ _ _).mpr ⟨qwand_cancel P Q, w⟩⟩
  · apply himpl_hexists_l
    intro F h hF
    obtain ⟨imp, f⟩ := (hstar_pure_r _ _ _).mp hF
    exact qwand_equiv.mpr imp h f

/-!
이번에도 증명은 참고용으로 실었다. 세부 과정을 전부 따라가지 않아도 된다.
-/

theorem qwand_characterization_1_iff_3 (op : Op) :
    qwand_characterization_1 op ↔ qwand_characterization_3 op := Iff.rfl

theorem qwand_characterization_2_iff_3 (op : Op) :
    qwand_characterization_2 op ↔ qwand_characterization_3 op := by
  have same : (fun P Q => P -⋆ₚ Q) =
      fun P Q => hexists fun F => F ⋆ hpure ((fun v => P v ⋆ F) ⊢ₚ Q) :=
    funext fun P => funext fun Q => qwand_eq_hexists P Q
  unfold qwand_characterization_2 qwand_characterization_3
  rw [← same]
  rfl

theorem qwand_characterization_3_iff_4 (op : Op) :
    qwand_characterization_3 op ↔ qwand_characterization_4 op := by
  constructor
  · rintro rfl F P Q
    exact qwand_equiv
  · intro h
    funext P Q
    exact himpl_antisymm (qwand_equiv.mpr ((h _ _ _).mp (himpl_refl _)))
      ((h _ _ _).mpr (qwand_cancel P Q))

theorem qwand_characterization_4_iff_5 (op : Op) :
    qwand_characterization_4 op ↔ qwand_characterization_5 op := by
  constructor
  · intro h
    exact ⟨fun F P Q => (h F P Q).mpr, fun P Q => (h _ P Q).mp (himpl_refl _)⟩
  · rintro ⟨introRule, elimRule⟩ F P Q
    constructor
    · intro m v
      exact himpl_trans (himpl_frame_r (P v) m) (elimRule P Q v)
    · exact introRule F P Q

end QwandEquiv

/-!
### 역사적 배경

분리 함의는 분리 논리가 처음 등장할 때부터 있던 연산자다. 논리적 관점에서는 자연스럽지만 실제 명세와 증명을 어떻게
단순하게 해 주는지는 처음부터 분명하지 않았다. 실제로 CFML 1.0에서는 이 연산자를 한 번도 쓰지 않고 검증 프레임워크를
개발해 복잡한 자료구조와 알고리즘 수천 줄을 검증할 수 있었다. 분리 함의가 특히 유용한 곳은 (1) 분기 프레임 규칙과
(2) 최약 사전 조건 방식의 추론 규칙이다.

분기 프레임 규칙의 아이디어는 Krishnaswami, Birkedal, Aldrich(2010)가 소개했다. 이 장에서 사용한 일반적인 형태는 Hobor와
Villard(2013)가 제안했다. 이후 특히 Iris 프레임워크를 통해 이 규칙이 널리 알려졌다. 전체 서지 정보는 `Bib` 장에 있다.
-/

end SLF.Wand
