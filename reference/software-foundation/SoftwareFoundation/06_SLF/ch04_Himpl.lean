import SoftwareFoundation.«06_SLF».ch03_Hprop

namespace SLF.Himpl

/-!
# 힙 술어 사이의 함의

## 기본 내용

앞 장에서는 `HProp α` 타입과 그 위에 정의되는 주요 연산자 `hempty`, `hpure p`, `p ↦ₕ v`, `H₁ ⋆ H₂`,
`hexists (fun x => H x)`를 소개했다.

분리 논리의 추론 규칙을 기술하려면 힙 술어 사이의 ‘함의 관계’가 필요하다. `H₁ ⊢ₕ H₂`는 `H₁`을 만족하는 모든 힙이
`H₂`도 만족한다는 뜻이다. 이 관계를 사후조건으로도 확장한다. `qimpl Q₁ Q₂`는 임의의 결과값 `v`에 대해 `Q₁ v ⊢ₕ Q₂ v`가
성립한다는 뜻이다.

함수의 명세를 이용해 함수 호출을 추론할 때 근거가 되는 것이 ‘귀결-프레임 규칙’이다. 이 규칙에는 두 함의 관계가 모두
등장한다. 항 `t`의 명세 `triple t H₁ Q₁`을 알 때 `triple t H Q`를 유도하려면 두 조건을 만족해야 한다. 첫째, 사전조건
`H`를 명세가 요구하는 `H₁`과 나머지 `H₂`로 분해할 수 있어야 한다. 둘째, 명세가 보장하는 사후조건 `Q₁`과 나머지 `H₂`를
결합해서 원하는 사후조건 `Q`를 얻을 수 있어야 한다. `H₂`가 나타내는 부분은 `t`를 평가하는 동안 바뀌지 않아야 한다.

이 규칙은 `Triples` 장에서 `triple_conseq_frame`이라는 이름으로 증명한다. 우리 표기로 쓰면 다음과 같다.

```
triple t H₁ Q₁ →
H ⊢ₕ H₁ ⋆ H₂ →
qimpl (fun v => Q₁ v ⋆ H₂) Q →
triple t H Q
```

이 장에서는 다음을 살펴본다.

  - 힙 술어 사이의 함의와 사후조건 사이의 함의에 대한 형식적 정의
  - 함의와 분리곱 연산자의 관계를 나타내는 보조 정리
  - 함의를 다룰 때 반복되는 작업을 덜어 주는 작은 전술 매크로. `simp only`와 위의 보조 정리로 만든다.

### 함의의 정의

_함의 관계_ `H₁ ⊢ₕ H₂`는 힙 술어 `H₁`을 만족하는 모든 힙 `h`가 `H₂`도 만족한다는 뜻이다.
-/

open SLF.Hprop
def himpl (P Q : HProp α) := ∀ h, P h → Q h

/-!
앞 장에서와 마찬가지로 표기의 효력은 이 파일 안으로 한정된다. 분리곱과 단일 셀 표기가 함의보다 강하게 결합하므로
`H₁ ⋆ H₂ ⊢ₕ H₃ ⋆ H₄`에는 괄호가 필요 없다.
-/

local infixr:65 " ⋆ " => hstar
local infix:50 " ⊢ₕ " => himpl
local infix:70 " ↦ₕ " => hsingle

/-!
함의에는 반사성, 추이성, 반대칭성이 있다. 따라서 힙 술어 위의 순서 관계를 이룬다. 함의는 정의상 `P h`의 증명을 `Q h`의
증명으로 바꾸는 함수이므로, 반사성은 항등 함수이고 추이성은 두 함수의 합성이다.
-/

theorem himpl_refl (P : HProp α) : himpl P P := fun _ hp => hp

theorem himpl_trans {P Q R : HProp α} (pq : himpl P Q) (qr : himpl Q R) : himpl P R := fun h hp => qr h (pq h hp)

/-!
#### 연습문제: 별 1개, 표준, 선택 (himpl_antisym)

아래에 제시한 함의의 반대칭성을 증명하라. 힌트: `predicate_extensionality`를 사용하라.
-/

theorem himpl_antisym {P Q : HProp α} (pq : himpl P Q) (qp : himpl Q P) : P = Q := hprop_eq fun h => ⟨pq h, qp h⟩

/-!
### 사후조건 사이의 함의

사후조건 사이의 함의 `qimpl Q₁ Q₂`는 모든 값 `v`에 대해 힙 술어 `Q₁ v`가 `Q₂ v`를 함의한다는 뜻이다.
-/

def qimpl (P Q : β → HProp α) := ∀ x, himpl (P x) (Q x)

/-!
다시 말해 `qimpl Q₁ Q₂`가 성립할 필요충분조건은 모든 값 `v`와 모든 힙 `h`에 대해 명제 `Q₁ v h`가 `Q₂ v h`를 함의하는
것이다.

사후조건 사이의 함의도 순서 관계를 이룬다.
-/

theorem qimpl_refl (P : β → HProp α) : qimpl P P := fun x => himpl_refl (P x)

theorem qimpl_trans {P Q R : β → HProp α} (pq : qimpl P Q) (qr : qimpl Q R) : qimpl P R := fun x => himpl_trans (pq x) (qr x)

/-!
#### 연습문제: 별 1개, 표준, 선택 (qimpl_antisym)

사후조건 사이의 함의가 반대칭임을 증명하라. 힌트: `functional_extensionality`를 활용하라.
-/

theorem qimpl_antisym {P Q : β → HProp α} (pq : qimpl P Q) (qp : qimpl Q P) : P = Q := funext fun x => himpl_antisym (pq x) (qp x)

/-!
### 함의에 대한 프레임 규칙

분리곱 연산자의 기본 성질 하나는 함의에 대한 _단조성_이다. `H₁ ⊢ₕ H₁'`이면 `H₁ ⋆ H₂ ⊢ₕ H₁' ⋆ H₂`이다. 즉, 함의의
양변에 임의의 힙 술어 `H₂`를 프레임으로 덧붙일 수 있다.

반대로 `H₁ ⋆ H₂ ⊢ₕ H₁' ⋆ H₂`를 증명해야 할 때는 양변에서 `H₂`를 소거할 수 있다. 이렇게 보면 단조성은 함의 관계에 대한
일종의 프레임 규칙이다.

분리곱에는 교환법칙이 있으므로 단조성은 왼쪽 인자에 대해서만 기술해도 충분하다. 그래도 실제로는 오른쪽 인자에 대한
형태와 대칭적인 형태까지 갖추어 두면 편하다. 이 장의 뒤에서 정의할 전술 매크로가 이 보조 정리들에 의존하므로, 여기서는
매크로의 도움 없이 증명해야 한다.

#### 연습문제: 별 1개, 표준, 특히 유용 (himpl_frame_l)

함의의 프레임 성질을 증명하라. 힌트: `hstar`의 정의를 펼쳐라.
-/

theorem himpl_frame_l {P Q : HProp α} (F : HProp α) (pq : himpl P Q) : himpl (hstar P F) (hstar Q F) :=
  fun _ ⟨a, b, pa, fb, d, e⟩ => ⟨a, b, pq a pa, fb, d, e⟩

/-!
#### 연습문제: 별 1개, 표준, 특히 유용 (himpl_frame_r)

`himpl_frame_l`의 대칭형인 `himpl_frame_r`를 증명하라.
-/

theorem himpl_frame_r {F G : HProp α} (P : HProp α) (fg : himpl F G) : himpl (hstar P F) (hstar P G) :=
  fun _ ⟨a, b, pa, fb, d, e⟩ => ⟨a, b, pa, fg b fb, d, e⟩

/-!
#### 연습문제: 별 1개, 표준, 특히 유용 (himpl_frame_lr)

함의에 대한 분리곱 연산자의 단조성은 다음처럼 대칭적으로도 쓸 수 있다. 이를 증명하라. 힌트: 함의의
추이성(`himpl_trans`)과 직전 두 문제에서 증명한 비대칭형 단조성 정리를 활용하라.
-/

theorem himpl_frame_lr {P Q F G : HProp α} (pq : himpl P Q) (fg : himpl F G) : himpl (hstar P F) (hstar Q G) :=
  himpl_trans (himpl_frame_l F pq) (himpl_frame_r Q fg)

/-!
### 함의를 증명하는 규칙

함의를 증명하려면 순수 명제와 존재 양화사를 도입하고 제거하는 규칙이 필요하다. 이제 이 규칙들을 살펴보자.

첫 번째 규칙은 보조 정리 `himpl_hstar_hpure_r`로 나타낸다. `H ⊢ₕ hpure p ⋆ H'` 형태의 함의를 증명하려면 `p`가 참이고
`H`가 `H'`을 함의한다는 것을 보여야 한다.

#### 연습문제: 별 2개, 표준, 특히 유용 (himpl_hstar_hpure_r)

`himpl_hstar_hpure_r` 규칙을 증명하라.

힌트: `Hprop`에서 본 보조 정리 `hstar_hpure_l`은 동치 `(hpure p ⋆ H) h ↔ p ∧ H h`를 나타낸다.
-/

theorem himpl_hstar_hpure_r {p : Prop} {P Q : HProp α}
    (pq : himpl P Q) (hp : p) : himpl P (hstar (hpure p) Q) :=
  fun h ph => (hstar_hpure_l p Q h).mpr ⟨hp, pq h ph⟩

/-!
이번에는 `hpure p ⋆ H ⊢ₕ H'` 형태의 함의를 생각해 보자. `p`가 참이라고 가정했을 때 `H`가 `H'`을 함의함을 보이면 된다.
다음은 ‘함의의 왼쪽에서 순수 명제를 꺼내는 규칙’이다. 이 규칙을 쓰면 순수 명제 `hpure p`를 Lean 증명의 문맥으로 꺼낼
수 있다.

#### 연습문제: 별 2개, 표준, 특히 유용 (himpl_hstar_hpure_l)

`himpl_hstar_hpure_l` 규칙을 증명하라.
-/

theorem himpl_hstar_hpure_l {p : Prop} {P Q : HProp α}
    (pq : p → himpl P Q) : himpl (hstar (hpure p) P) Q := by
  intro h ph
  obtain ⟨hp, ph⟩ := (hstar_hpure_l p P h).mp ph
  exact pq hp h ph

/-!
`J`의 타입이 `β → HProp α`일 때 `H ⊢ₕ hexists J` 형태의 함의를 생각해 보자. 이 함의를 보이려면 `H`가 `J x`를
함의하도록 하는 `β` 타입의 값 `x`를 하나 제시해야 한다.

#### 연습문제: 별 2개, 표준, 선택 (himpl_hexists_r)

`himpl_hexists_r` 규칙을 증명하라.
-/

theorem himpl_hexists_r {P : HProp α} {J : β → HProp α} (x : β) (hx : himpl P (J x)) : himpl P (hexists J) := fun h hp => ⟨x, hx h hp⟩

/-!
반대로 `hexists J ⊢ₕ H`를 보이려면 `x`가 어떤 값이든 `J x`가 `H`를 함의함을 증명해야 한다. 앞의 표현은 힙 `h`가 어떤
`x`에 대해 `J x`를 만족하면 `h`가 `H`도 만족한다는 뜻이다. 뒤의 표현은 임의의 `x`에 대해 `h`가 `J x`를 만족하면 `h`가
`H`도 만족한다는 뜻이다.

함의의 왼쪽에 있는 존재 양화사를 Lean 증명의 문맥으로 꺼내는 규칙은 다음과 같다. 함의 왼쪽에 있던 존재 양화사가 함의
바깥의 전칭 양화사로 바뀐다는 점에 주목하자.

#### 연습문제: 별 2개, 표준, 특히 유용 (himpl_hexists_l)

`himpl_hexists_l` 규칙을 증명하라.
-/

theorem himpl_hexists_l {P : HProp α} {J : β → HProp α} (all : ∀ x, himpl (J x) P) : himpl (hexists J) P := fun h ⟨x, hx⟩ => all x h hx

/-!
### 힙 술어에서 정보 꺼내기

특정 힙 술어에서 어떤 정보를 꺼낼 수 있는지 보조 정리로 기술할 때에도 함의가 유용하다. 예를 들어 `p ↦ₕ v₁ ⋆ p ↦ₕ v₂`는
‘서로 겹치지 않는’ 두 셀이 모두 ‘주소 `p`에 있다’고 말한다. 그런 상태는 존재할 수 없으므로 이 술어에서 모순을 이끌어
낼 수 있다.

주소 `p` 하나에만 값을 할당하는 힙의 정의역은 원소가 하나뿐인 집합 `{p}`다. 따라서 같은 주소 `p`에 값을 할당하는 다른
단일 셀 힙과 정의역이 겹칠 수밖에 없다. 증명에서는 분리곱을 분해해 서로소라는 가정 `disj`를 드러낸다. 이를 `p`에
적용하면 두 힙 중 하나에는 `p`에 셀이 없다는 말이 되고, `simp`가 이를 계산해 거짓임을 알아낸다.
-/

theorem hstar_hsingle_same_loc (p : Nat) (x y : α) :
    himpl (hstar (hsingle p x) (hsingle p y)) (hpure False) := by
  rintro h ⟨a, b, ha, hb, disj, _⟩
  change a = Heap.single p x at ha
  change b = Heap.single p y at hb
  subst a
  subst b
  have no := disj p
  simp [Heap.single, Heap.write] at no

/-!
일반적으로 분리 논리에서 `H ⋆ H` 형태의 술어가 보이면 의미를 주의 깊게 살펴야 한다. 이 강의에서 다루는 단순한 분리
논리에서 `H ⋆ H`가 자연스럽게 쓰이는 경우는 보통 세 가지다.

  - (1) `H`가 빈 힙 술어 `hempty`인 경우
  - (2) `H`가 `hpure p` 형태의 순수 힙 술어인 경우
  - (3) `H`가 버려도 되는 모든 힙이 만족하는 술어인 경우. `Affine` 장에서는 이를 `hgc`로 적는다.

#### 힙에 이름을 붙이는 규칙

힙 술어 `fun s => s = h`는 정확히 `h`와 같은 힙만 만족한다. 이를 쓰면 힙 술어가 기술하는 힙에 이름을 붙일 수 있다.

##### 연습문제: 별 3개, 표준, 선택 (hexists_named_eq)

힙 술어 `H`가 `hexists (fun h => hpure (H h) ⋆ (fun s => s = h))`와 같음을 증명하라.

힌트: `himpl_antisym`으로 시작하라. 한 방향에서는 `hexists_intro`와 `hstar_hpure_l`을 쓰고, 반대 방향에서는 추출 규칙
`himpl_hexists_l`과 `himpl_hstar_hpure_l`을 쓰라.
-/

theorem hexists_named_eq (P : HProp α) :
    P = hexists (fun h => hstar (hpure (P h)) (fun s => s = h)) := by
  apply hprop_eq
  intro s
  constructor
  · intro hp
    exact ⟨s, (hstar_hpure_l _ _ _).mpr ⟨hp, rfl⟩⟩
  · rintro ⟨h, hh⟩
    obtain ⟨hp, rfl⟩ := (hstar_hpure_l _ _ _).mp hh
    exact hp

/-!
### 함의를 단순화하는 전술

함의를 손으로 단순화하는 작업은 꽤 번거롭다. 그래서 분리 논리에 기반을 둔 검증 프레임워크는 전용 전술을 제공한다. 그런
전술은 다음 세 단계를 수행한다.

  - 좌변에서 순수 명제와 존재 양화사를 꺼낸다.
  - 양변에 공통으로 나타나는 술어를 소거한다.
  - 우변의 존재 양화된 변수에 값을 넣고 순수 명제를 따로 떼어 낸다.

이런 전술을 완전하게 갖추려면 꽤 큰 프로그램이 필요하다. 이 장에서는 더 소박하게, 단계마다 작은 매크로를 하나씩
정의한다. 각 매크로는 이미 증명한 보조 정리에 `simp only`, `conv`, `apply`를 조합할 뿐이므로 무엇을 하고 무엇을 하지
않는지 쉽게 알 수 있다. 단계의 순서와 소거할 술어는 사용자가 정한다. 매크로의 효력은 이 파일 안으로 한정된다(`local`).
더 완전한 전술의 바탕이 될 보조 정리들은 `LibSepSimpl` 장에서 다룬다.

아래의 예제에는 “`rest`로부터 목표를 증명하라”는 모양이 많다. 가설 `rest`는 전술을 실행한 뒤 증명할 것으로 남는
함의다. 이렇게 하면 각 전술이 무엇을 남기는지에 대한 설명을 Lean이 직접 검사해 준다. 일반적으로 참이 아닌 예제에서는
이름이 `_goal`로 끝나는 정의에 처음 출발하는 함의를 적어 둔다.

#### `xsimpl`로 양변을 같은 순서로 정돈하기

매크로 `xsimpl`은 `hempty`를 없애고, 분리곱을 오른쪽으로 다시 묶고, 교환법칙으로 함의 양변의 조각들을 같은 순서로
늘어놓는다. 양변이 똑같아지면 `himpl_refl`이 목표를 `True`로 바꾸어 증명이 끝난다.
-/

/-- 결합·교환법칙으로 양쪽 분리곱을 같은 순서로 정돈한다. -/
local macro "xsimpl" : tactic =>
  `(tactic| simp only [hstar_hempty_l, hstar_hempty_r, hstar_assoc, hstar_comm,
    hstar_comm_assoc, himpl_refl])

theorem xsimpl_demo_cancel_all (H₁ H₂ H₃ H₄ : HProp α) :
    H₁ ⋆ H₂ ⋆ H₃ ⋆ H₄ ⊢ₕ H₄ ⋆ H₃ ⋆ H₁ ⋆ H₂ := by xsimpl

/-!
`xsimpl`은 아무것도 소거하지 않는다. 일부 조각만 일치하면 순서만 바꾸어 놓으므로, 그때는 아래에서 소개할 매크로
`xcancel`이 필요하다.

#### `xpull`로 좌변의 순수 명제와 양화사 꺼내기

규칙 `himpl_hstar_hpure_l`과 `himpl_hexists_l`은 순수 명제나 양화사가 좌변의 맨 앞에 있을 때만 적용된다. 매크로
`xpull`은 이들이 어디에 있든 먼저 앞으로 옮긴다. 앞 장의 등식 `hpure_eq_hexists_proof`를 써서 순수 명제를 증명에 대한
존재 양화사로 취급하고, 모든 양화사를 분리곱 밖으로 꺼내는 것이 핵심이다. 그러면 맨 앞에 `hexists`만 줄지어 남고, 이를
하나씩 `∀`나 함의로 바꾼다.

이미 있는 보조 정리를 조금 바꾼 형태가 몇 가지 필요하다.
-/

private theorem hpure_eq_hexists (p : Prop) : @hpure α p = hexists (fun _ : p => hempty) :=
  hpure_eq_hexists_proof p

private theorem hstar_hexists_r (P : HProp α) (J : β → HProp α) :
    P ⋆ hexists J = hexists (fun x => P ⋆ J x) := by
  rw [hstar_comm, hstar_hexists]
  simp only [hstar_comm P]

private theorem himpl_hexists_l_iff {P : HProp α} {J : β → HProp α} :
    (hexists J ⊢ₕ P) ↔ ∀ x, J x ⊢ₕ P :=
  ⟨fun m x h hx => m h ⟨x, hx⟩, himpl_hexists_l⟩

/-- 좌변의 순수 명제와 양화사를 함의 밖으로 꺼낸다. -/
local macro "xpull" : tactic =>
  `(tactic| (
    conv =>
      arg 1
      simp only [hpure_eq_hexists, hstar_hexists, hstar_hexists_r, hstar_hempty_l,
        hstar_hempty_r, hstar_assoc]
    simp only [himpl_hexists_l_iff, false_implies, implies_true]))

/-!
`conv => arg 1`은 첫 번째 치환을 함의의 첫째 인자로 한정한다. 그래서 우변은 그대로 남는다.

다음 예에서 좌변에는 순수 명제 `n > 0`이 있다. `xpull`을 호출하면 이 명제가 가설로 바뀌고, 이름을 붙여 문맥에 도입할
수 있다.
-/

def xsimpl_demo_lhs_hpure_goal (H₁ H₂ H₃ H₄ : HProp α) (n : Int) : Prop :=
  H₁ ⋆ H₂ ⋆ hpure (n > 0) ⋆ H₃ ⊢ₕ H₄

example (H₁ H₂ H₃ H₄ : HProp α) (n : Int) (rest : n > 0 → H₁ ⋆ H₂ ⋆ H₃ ⊢ₕ H₄) :
    xsimpl_demo_lhs_hpure_goal H₁ H₂ H₃ H₄ n := by
  unfold xsimpl_demo_lhs_hpure_goal
  xpull
  intro hn
  exact rest hn

/-!
좌변에 순수 명제 `False` 같은 모순이 있으면 `xpull`이 곧바로 목표를 해결한다.
-/

theorem xsimpl_demo_lhs_hpure (H₁ H₂ H₃ H₄ : HProp α) :
    H₁ ⋆ H₂ ⋆ hpure False ⋆ H₃ ⊢ₕ H₄ := by
  xpull

theorem xpull_example_2 (P : HProp α) : hpure False ⊢ₕ P := by
  xpull

/-!
이 매크로는 좌변의 존재 양화사도 꺼낸다. 그러면 존재 양화된 변수가 함의 바깥에서 전칭 양화된 변수로 바뀐다.
-/

def xsimpl_demo_lhs_hexists_goal (H₁ H₂ H₃ H₄ : HProp Int) (p : Nat) : Prop :=
  H₁ ⋆ hexists (fun n : Int => ((p ↦ₕ n) ⋆ H₂) ⋆ H₃) ⊢ₕ H₄

example (H₁ H₂ H₃ H₄ : HProp Int) (p : Nat)
    (rest : ∀ n : Int, H₁ ⋆ p ↦ₕ n ⋆ H₂ ⋆ H₃ ⊢ₕ H₄) :
    xsimpl_demo_lhs_hexists_goal H₁ H₂ H₃ H₄ p := by
  unfold xsimpl_demo_lhs_hexists_goal
  xpull
  intro n
  exact rest n

/-!
`xpull`을 한 번 호출하면 좌변의 순수 명제와 양화사를 _모두_ 꺼낸다. 나오는 순서는 적힌 순서와 다를 수 있으므로 목표를
보고 이름을 붙이자.
-/

def xsimpl_demo_lhs_several_goal (H₁ H₂ H₃ H₄ : HProp Int) (p q : Nat) : Prop :=
  H₁ ⋆ hexists (fun n : Int => ((p ↦ₕ n) ⋆ hpure (n > 0) ⋆ H₂) ⋆ hpure (p ≠ q) ⋆ H₃) ⊢ₕ H₄

example (H₁ H₂ H₃ H₄ : HProp Int) (p q : Nat)
    (rest : ∀ n : Int, p ≠ q → n > 0 → H₁ ⋆ p ↦ₕ n ⋆ H₂ ⋆ H₃ ⊢ₕ H₄) :
    xsimpl_demo_lhs_several_goal H₁ H₂ H₃ H₄ p q := by
  unfold xsimpl_demo_lhs_several_goal
  xpull
  intro n hp hn
  exact rest n hp hn

/-!
#### `xcancel`로 양변의 힙 술어 소거하기

다음 매크로는 함의 양변에 나타나는 힙 술어를 소거한다. `xcancel H`를 호출하면 `H`에 맞추어 구체화한 보조 정리
`hstar_comm_assoc`와 `hstar_comm`이 양변에서 `H`를 맨 앞으로 가져오고, `himpl_frame_r`가 이를 없앤다. 한쪽에 `H`밖에
없는 경우는 아래의 두 보조 정리로 처리한다.
-/

private theorem himpl_add_r {F P : HProp α} (hp : hempty ⊢ₕ P) : F ⊢ₕ F ⋆ P := by
  simpa only [hstar_hempty_r] using himpl_frame_r F hp

private theorem himpl_drop_l {F P : HProp α} (hp : P ⊢ₕ hempty) : F ⋆ P ⊢ₕ F := by
  simpa only [hstar_hempty_r] using himpl_frame_r F hp

/-- 함의 양변에서 주어진 술어를 하나씩 없앤다. -/
local macro "xcancel " H:term:max : tactic =>
  `(tactic| (
    try simp only [hstar_hempty_l, hstar_hempty_r, hstar_assoc, hstar_comm_assoc _ $H,
      hstar_comm _ $H]
    first
      | exact himpl_refl _
      | apply himpl_frame_r $H
      | apply himpl_add_r (F := $H)
      | apply himpl_drop_l (F := $H)))

/-!
다음 예에서는 `H₂`가 양변에 있으므로 이를 소거할 수 있다.
-/

def xsimpl_demo_cancel_one_goal (H₁ H₂ H₃ H₄ H₅ H₆ H₇ : HProp α) : Prop :=
  H₁ ⋆ H₂ ⋆ H₃ ⋆ H₄ ⊢ₕ H₅ ⋆ H₆ ⋆ H₂ ⋆ H₇

example (H₁ H₂ H₃ H₄ H₅ H₆ H₇ : HProp α) (rest : H₁ ⋆ H₃ ⋆ H₄ ⊢ₕ H₅ ⋆ H₆ ⋆ H₇) :
    xsimpl_demo_cancel_one_goal H₁ H₂ H₃ H₄ H₅ H₆ H₇ := by
  unfold xsimpl_demo_cancel_one_goal
  xcancel H₂
  exact rest

/-!
이 매크로는 한 번에 술어 하나를 소거한다. 다음 예에서는 `H₂`, `H₃`, `H₄`를 차례로 소거한다.
-/

def xsimpl_demo_cancel_many_goal (H₁ H₂ H₃ H₄ H₅ : HProp α) : Prop :=
  H₁ ⋆ H₂ ⋆ H₃ ⋆ H₄ ⊢ₕ H₄ ⋆ H₃ ⋆ H₅ ⋆ H₂

example (H₁ H₂ H₃ H₄ H₅ : HProp α) (rest : H₁ ⊢ₕ H₅) :
    xsimpl_demo_cancel_many_goal H₁ H₂ H₃ H₄ H₅ := by
  unfold xsimpl_demo_cancel_many_goal
  xcancel H₂
  xcancel H₃
  xcancel H₄
  exact rest

/-!
인자에 숫자가 들어 있으면 `xcancel (p ↦ₕ (3 : Int))`처럼 타입을 적어야 한다. 인자를 목표와 비교하기 전에 따로
해석하므로, 그냥 `3`이라고 쓰면 자연수로 받아들인다.

#### 우변의 순수 명제와 양화사 다루기

우변에는 매크로가 필요 없다. 치환으로 순수 명제나 양화사를 맨 앞으로 옮긴 뒤 해당 규칙을 적용하면 된다.

먼저 순수 명제를 다루는 예를 보자. 다음 예에서는 `hstar_comm_assoc`로 `H₂`와 순수 명제의 자리를 바꾸고,
`himpl_hstar_hpure_r`를 적용한다. 그러면 `n > 0`이 별도의 하위 목표로 남는다.
-/

def xsimpl_demo_rhs_hpure_goal (H₁ H₂ H₃ : HProp α) (n : Int) : Prop :=
  H₁ ⊢ₕ H₂ ⋆ hpure (n > 0) ⋆ H₃

example (H₁ H₂ H₃ : HProp α) (n : Int) (rest : H₁ ⊢ₕ H₂ ⋆ H₃) (hn : n > 0) :
    xsimpl_demo_rhs_hpure_goal H₁ H₂ H₃ n := by
  unfold xsimpl_demo_rhs_hpure_goal
  rw [hstar_comm_assoc]
  apply himpl_hstar_hpure_r
  · exact rest
  · exact hn

/-!
우변에 존재 양화사가 있으면 값을 제시해야 한다. 보조 정리 `hstar_hexists_r`로 양화사를 분리곱 앞으로 옮기고,
`himpl_hexists_r`에 그 값을 인자로 준다. 값을 정하지 않고 둘 수도 있다. `himpl_hexists_r ?n ?_`에서 `?n`은 _메타변수_,
즉 나중에 정할 항의 자리를 도입한다. 그러면 Lean은 두 목표를 보여 준다. 하나는 `?n`이 나오는 함의이고, 다른 하나는
`Int` 타입인 `?n` 자체다.
-/

def xsimpl_demo_rhs_hexists_goal (H₁ H₂ H₃ H₄ : HProp Int) (p : Nat) : Prop :=
  H₁ ⊢ₕ H₂ ⋆ hexists (fun n => ((p ↦ₕ n) ⋆ H₃) ⋆ H₄)

example (H₁ H₂ H₃ H₄ : HProp Int) (p : Nat) (m : Int)
    (rest : H₁ ⊢ₕ H₂ ⋆ (p ↦ₕ m ⋆ H₃) ⋆ H₄) :
    xsimpl_demo_rhs_hexists_goal H₁ H₂ H₃ H₄ p := by
  unfold xsimpl_demo_rhs_hexists_goal
  rw [hstar_hexists_r]
  refine himpl_hexists_r ?n ?_
  case n => exact m
  exact rest

/-!
메타변수의 값은 뒤이은 단계에서 두 항을 비교할 때 정해지는 경우가 많다. 다음 두 예에서 `apply himpl_hexists_r`는 값을
`?x`로 남겨 둔다. 남은 함의의 왼쪽에는 `p ↦ₕ 3`이, 오른쪽에는 `p ↦ₕ ?x`가 있다. `himpl_refl`을 적용하면 양변이 같아야
하므로 Lean이 `?x`를 `3`과 통일한다. 그러면 우리가 값을 말하지 않아도 두 번째 목표가 사라진다.
-/

theorem xsimpl_demo_rhs_exists_solved_1 (p : Nat) :
    p ↦ₕ (3 : Int) ⊢ₕ hexists (fun n => p ↦ₕ n) := by
  apply himpl_hexists_r
  exact himpl_refl _

theorem xsimpl_demo_rhs_exists_solved_2 (p q : Nat) :
    (p ↦ₕ (3 : Int)) ⋆ (q ↦ₕ 3) ⊢ₕ hexists (fun n => (p ↦ₕ n) ⋆ (q ↦ₕ n)) := by
  apply himpl_hexists_r
  exact himpl_refl _

/-!
통일은 두 항을 놓인 그대로 비교할 뿐이다. 긴 분리곱 한가운데에서 맞는 셀을 찾아 주지는 않는다. 그래서 다음 예에서는
좌변에서 `p ↦ₕ 3`을 직접 찾아 값 `3`을 주고 그 셀을 소거한다.
-/

def xsimpl_demo_rhs_hexists_unify_goal (H₁ H₂ H₃ H₄ : HProp Int) (p : Nat) : Prop :=
  H₁ ⋆ (p ↦ₕ 3) ⊢ₕ H₂ ⋆ hexists (fun n => ((p ↦ₕ n) ⋆ H₃) ⋆ H₄)

example (H₁ H₂ H₃ H₄ : HProp Int) (p : Nat) (rest : H₁ ⊢ₕ H₂ ⋆ H₃ ⋆ H₄) :
    xsimpl_demo_rhs_hexists_unify_goal H₁ H₂ H₃ H₄ p := by
  unfold xsimpl_demo_rhs_hexists_unify_goal
  rw [hstar_hexists_r]
  apply himpl_hexists_r 3
  xcancel (p ↦ₕ (3 : Int))
  exact rest

/-!
함의 안에서 같은 변수가 다른 곳에도 나타나면 어떤 값을 넣었는지가 드러난다. 앞의 예를 조금 바꾼 다음 예에서는 우변의
단언 `n > 0`이 증명 목표 `3 > 0`으로 바뀐다.
-/

def xsimpl_demo_rhs_hexists_unify_view_goal (H₁ H₂ H₄ : HProp Int) (p : Nat) : Prop :=
  H₁ ⋆ (p ↦ₕ 3) ⊢ₕ H₂ ⋆ hexists (fun n => ((p ↦ₕ n) ⋆ hpure (n > 0)) ⋆ H₄)

example (H₁ H₂ H₄ : HProp Int) (p : Nat) (rest : H₁ ⊢ₕ H₂ ⋆ H₄) :
    xsimpl_demo_rhs_hexists_unify_view_goal H₁ H₂ H₄ p := by
  unfold xsimpl_demo_rhs_hexists_unify_view_goal
  rw [hstar_hexists_r]
  apply himpl_hexists_r 3
  xcancel (p ↦ₕ (3 : Int))
  rw [hstar_comm_assoc]
  apply himpl_hstar_hpure_r
  · exact rest
  · show (3 : Int) > 0
    omega

/-!
양화사가 여럿이면 하나마다 `himpl_hexists_r`를 한 번씩 적용한다.
-/

def xsimpl_demo_rhs_hints_goal (H : HProp Int) (p q : Nat) : Prop :=
  H ⊢ₕ hexists (fun n => hexists fun m => (p ↦ₕ n) ⋆ (q ↦ₕ m))

example (H : HProp Int) (p q : Nat) (rest : H ⊢ₕ p ↦ₕ 8 ⋆ q ↦ₕ 9) :
    xsimpl_demo_rhs_hints_goal H p q := by
  apply himpl_hexists_r 8
  apply himpl_hexists_r 9
  exact rest

/-!
첫째 양화사를 메타변수로 남겨 두면 두 번째 양화사의 값만 줄 수도 있다. 아래에서 `m`에는 `9`를 넣고, `n`의 값은
`exact rest`가 `p ↦ₕ ?n`을 `p ↦ₕ k`와 통일할 때 비로소 정해진다.
-/

def xsimpl_demo_rhs_hints_evar_goal := xsimpl_demo_rhs_hints_goal

example (H : HProp Int) (p q : Nat) (k : Int) (rest : H ⊢ₕ p ↦ₕ k ⋆ q ↦ₕ 9) :
    xsimpl_demo_rhs_hints_evar_goal H p q := by
  refine himpl_hexists_r ?n (himpl_hexists_r 9 ?_)
  rotate_left
  exact rest

/-!
#### 사후조건 사이의 함의 다루기

`qimpl Q₁ Q₂` 형태의 목표는 정의상 전칭 양화된 함의다. `intro v`를 하고 나면 같은 전술을 쓸 수 있다.
-/

def qimpl_example_1_goal (Q₁ Q₂ : β → HProp α) (H₂ H₃ : HProp α) : Prop :=
  qimpl (fun v => Q₁ v ⋆ H₂) (fun v => (Q₂ v ⋆ H₂) ⋆ H₃)

example (Q₁ Q₂ : β → HProp α) (H₂ H₃ : HProp α) (rest : ∀ v, Q₁ v ⊢ₕ Q₂ v ⋆ H₃) :
    qimpl_example_1_goal Q₁ Q₂ H₂ H₃ := by
  intro v
  xcancel H₂
  exact rest v

/-!
#### 예제: 값을 넣기 전에 먼저 꺼내기

단계의 순서는 중요하다. 우변의 양화사에 값을 넣기 전에 좌변의 양화사를 먼저 꺼내야 한다. 다음 예에서는 넣을 값이
단순하지 않다.
-/

def xpull_example_1_goal (p : Nat) : Prop :=
  hexists (fun n : Int => p ↦ₕ n) ⊢ₕ hexists (fun m : Int => p ↦ₕ (m + 1))

/-!
`m`에 넣을 값은 왼쪽에서 양화된 변수 `n`을 써서 `n - 1`이다. `himpl_hexists_r`부터 적용하면 `n`이 아직 범위 안에
없으므로 이 값을 적을 수조차 없다. 메타변수로 남겨 두어도 소용없다. 메타변수에는 그것이 만들어진 문맥에서 의미가 있는
항만 넣을 수 있는데, 그 문맥에는 `n`이 없었기 때문이다. 더 단순한 다음 목표에서 이를 확인할 수 있다. `intro n`을 하고
나면 양변은 `p ↦ₕ n`과 `p ↦ₕ ?x`지만, Lean은 `?x`를 `n`과 통일하지 않는다.
-/

example (p : Nat) : hexists (fun n : Int => p ↦ₕ n) ⊢ₕ hexists (fun m : Int => p ↦ₕ m) := by
  fail_if_success
    apply himpl_hexists_r
    xpull
    intro n
    exact himpl_refl _
  xpull
  intro n
  apply himpl_hexists_r
  exact himpl_refl _

/-!
따라서 먼저 `n`을 문맥으로 꺼낸 다음 `m`에 `n - 1`을 넣는 것이 올바른 순서다. 그러면 `n`과 `n - 1 + 1`의 차이만
남는데, 이는 산술로 해결된다.
-/

theorem xpull_example_3 (p : Nat) :
    hexists (fun n : Int => p ↦ₕ n) ⊢ₕ hexists (fun m : Int => p ↦ₕ (m + 1)) := by
  xpull
  intro n
  apply himpl_hexists_r (n - 1)
  rw [show n - 1 + 1 = n by omega]
  exact himpl_refl _

/-!
### 함의의 일부 바꾸기: `xchange`

등식에서 `rw`가 하는 일을 함의에서는 매크로 `xchange`가 한다.

목표가 `H₁ ⋆ H₂ ⋆ H₃ ⊢ₕ H₄`이고, 가설 `M`이 `H₂ ⊢ₕ H₂'`라고 하자. `xchange M with H₁ ⋆ H₃`을 호출하면 목표는
`H₂' ⋆ H₁ ⋆ H₃ ⊢ₕ H₄`가 된다. 즉, `H₂`를 `H₂'`으로 교체한다. `with` 뒤에는 좌변에서 `H₂`를 빼고 남는 부분을 직접
적어야 한다. 조각의 순서는 상관없다. `H₂`와 나머지를 합치면 좌변이 되는지를 `xsimpl`로 확인하기 때문이다.
-/

/-- 좌변을 `M`의 전제와 `F`로 나눈 뒤, 전제를 `M`의 결론으로 바꾼다. -/
local macro "xchange " M:term " with " F:term : tactic =>
  `(tactic| refine himpl_trans (himpl_trans (by xsimpl) (himpl_frame_l $F $M)) ?_)

def xchange_demo_base_goal (H₁ H₂ H₂' H₃ H₄ : HProp α) : Prop :=
  (H₂ ⊢ₕ H₂') → H₁ ⋆ H₂ ⋆ H₃ ⊢ₕ H₄

/-!
새로 생긴 항목이 맨 앞에 나타난다는 점에 주목하자.
-/

example (H₁ H₂ H₂' H₃ H₄ : HProp α) (rest : H₂' ⋆ H₁ ⋆ H₃ ⊢ₕ H₄) :
    xchange_demo_base_goal H₁ H₂ H₂' H₃ H₄ := by
  intro M
  xchange M with H₁ ⋆ H₃
  exact rest

/-!
`M`이 등식이면 `xchange`가 필요 없다. 힙 술어도 평범한 항이므로 `rw [M]`으로 왼쪽에서 오른쪽으로, `rw [← M]`으로
오른쪽에서 왼쪽으로 쓰면 된다. 다만 바꿀 쪽이 목표에 글자 그대로 나타나야 한다. 다음 예에서는 `H₁`과 `H₃`이 붙어 있지
않으므로 먼저 둘을 나란히 놓는다.
-/

def xchange_demo_eq_goal (H₁ H₂ H₃ H₄ H₅ : HProp α) : Prop :=
  (H₁ ⋆ H₃ = H₅) → H₁ ⋆ H₂ ⋆ H₃ ⊢ₕ H₄

example (H₁ H₂ H₃ H₄ H₅ : HProp α) (rest : H₅ ⋆ H₂ ⊢ₕ H₄) :
    xchange_demo_eq_goal H₁ H₂ H₃ H₄ H₅ := by
  intro M
  fail_if_success rw [M]
  rw [hstar_comm H₂ H₃, ← hstar_assoc, M]
  exact rest

/-!
전칭 양화사가 있는 보조 정리나 가설도 쓸 수 있다. 등식이면 `rw`가 양화된 변수의 값을 스스로 찾는다. `xchange`에서는
`xchange (M 3) with F`처럼 인자를 직접 적으면 된다.
-/

def xchange_demo_inst_goal (H₁ H₃ H₄ : HProp α) (J J' : Int → HProp α) : Prop :=
  (∀ n, J n = J' (n + 1)) → H₁ ⋆ J 3 ⋆ H₃ ⊢ₕ H₄

example (H₁ H₃ H₄ : HProp α) (J J' : Int → HProp α)
    (rest : H₁ ⋆ J' (3 + 1) ⋆ H₃ ⊢ₕ H₄) : xchange_demo_inst_goal H₁ H₃ H₄ J J' := by
  intro M
  rw [M]
  exact rest

/-!
### 참인 함의와 거짓인 함의 구분하기

퀴즈: 아래의 함의가 각각 참인지 거짓인지 Lean으로 증명하지 말고 판단해 보라. 매개변수가 있는 함의는 매개변수의 모든
값에 대해 성립할 때 참이라고 본다. 정답은 뒤에 나온다.
-/

def quiz_1 (p q : Nat) : Prop :=
  (p ↦ₕ (3 : Int)) ⋆ (q ↦ₕ 4) ⊢ₕ (q ↦ₕ 4) ⋆ (p ↦ₕ 3)

def quiz_2 (p q : Nat) : Prop :=
  (p ↦ₕ (3 : Int)) ⊢ₕ (q ↦ₕ 4) ⋆ (p ↦ₕ 3)

def quiz_3 (p q : Nat) : Prop :=
  (q ↦ₕ (4 : Int)) ⋆ (p ↦ₕ 3) ⊢ₕ p ↦ₕ 3

def quiz_4 (p q : Nat) : Prop :=
  hpure False ⋆ (p ↦ₕ (3 : Int)) ⊢ₕ (p ↦ₕ 4) ⋆ (q ↦ₕ 4)

def quiz_5 (p q : Nat) : Prop :=
  (p ↦ₕ (3 : Int)) ⋆ (q ↦ₕ 4) ⊢ₕ hpure False

def quiz_6 (p : Nat) : Prop :=
  (p ↦ₕ (3 : Int)) ⋆ (p ↦ₕ 4) ⊢ₕ hpure False

def quiz_7 (p : Nat) : Prop :=
  (p ↦ₕ (3 : Int)) ⋆ (p ↦ₕ 3) ⊢ₕ hpure False

def quiz_8 (p : Nat) : Prop :=
  (p ↦ₕ (3 : Int)) ⊢ₕ hexists (fun n => p ↦ₕ n)

def quiz_9 (p : Nat) : Prop :=
  hexists (fun n : Int => p ↦ₕ n) ⊢ₕ (p ↦ₕ 3)

def quiz_10 (p : Nat) : Prop :=
  hexists (fun n : Int => (p ↦ₕ n) ⋆ hpure (n > 0)) ⊢ₕ hexists (fun n : Int => hpure (n > 1) ⋆ (p ↦ₕ (n - 1)))

def quiz_11 (p q : Nat) : Prop :=
  (p ↦ₕ (3 : Int)) ⋆ (q ↦ₕ 3) ⊢ₕ hexists (fun n => (p ↦ₕ n) ⋆ (q ↦ₕ n))

def quiz_12 (p : Nat) (n : Int) : Prop :=
  (p ↦ₕ n) ⋆ hpure (n > 0) ⋆ hpure (n < 0) ⊢ₕ (p ↦ₕ n) ⋆ (p ↦ₕ n)

/-!
퀴즈의 정답은 다음과 같다.

  1. 참. 교환법칙이 성립한다.
  2. 거짓. 셀 하나가 있다는 사실로부터 셀 두 개가 있다는 결론은 나오지 않는다.
  3. 거짓. 정확히 두 셀로 이루어진 힙은 셀 하나로 이루어진 힙이 아니다.
  4. 참. `hpure False`로부터는 무엇이든 따라온다.
  5. 거짓. 만족 가능한 힙 술어는 `hpure False`를 함의하지 않는다. 좌변은 `p`와 `q`가 다를 때 만족 가능하다.
  6. 참. 한 셀과 그 셀 자체를 분리곱으로 결합할 수 없다.
  7. 참. 같은 셀을 그 셀 자체와 분리곱으로 결합할 수 없다.
  8. 참. `n`에 `3`을 넣으면 된다.
  9. 거짓. `n`은 `3`이 아닌 값일 수도 있다.
  10. 참. 좌변의 `n`을 이용해 우변의 `n` 자리에 `n + 1`을 넣으면 된다.
  11. 참. `n`에 `3`을 넣으면 된다.
  12. 참. 좌변에 모순이 들어 있다.

아래에서는 이 장의 보조 정리와 매크로로 참인 명제를 증명한다. 작은 보조 정리 둘을 더 마련해 둔다. 첫째는 분리곱의 끝에
있는 순수 명제를 꺼내고, 둘째는 모순이 있으면 무엇이 함께 있든 어떤 술어든 함의한다는 뜻이다.
-/

private theorem pull_pure_right {p : Prop} {P : HProp α} {h} (hp : (P ⋆ hpure p) h) : p ∧ P h := by
  rw [hstar_comm] at hp
  exact (hstar_hpure_l _ _ _).mp hp

private theorem ex_falso_frame (F : HProp α) {P : HProp α} : hpure False ⋆ F ⊢ₕ P := by
  xpull

theorem case_study_1 (p q : Nat) :
    (p ↦ₕ (3 : Int)) ⋆ (q ↦ₕ 4) ⊢ₕ (q ↦ₕ 4) ⋆ (p ↦ₕ 3) := by xsimpl

theorem case_study_4 (p q : Nat) :
    hpure False ⋆ (p ↦ₕ (3 : Int)) ⊢ₕ (p ↦ₕ 4) ⋆ (q ↦ₕ 4) := ex_falso_frame _

theorem case_study_6 (p : Nat) :
    (p ↦ₕ (3 : Int)) ⋆ (p ↦ₕ 4) ⊢ₕ hpure False := hstar_hsingle_same_loc _ _ _

theorem case_study_7 (p : Nat) :
    (p ↦ₕ (3 : Int)) ⋆ (p ↦ₕ 3) ⊢ₕ hpure False := hstar_hsingle_same_loc _ _ _

theorem case_study_8 (p : Nat) :
    (p ↦ₕ (3 : Int)) ⊢ₕ hexists (fun n => p ↦ₕ n) := xsimpl_demo_rhs_exists_solved_1 p

theorem case_study_10 (p : Nat) :
    hexists (fun n : Int => (p ↦ₕ n) ⋆ hpure (n > 0)) ⊢ₕ hexists (fun n : Int => hpure (n > 1) ⋆ (p ↦ₕ (n - 1))) := by
  xpull
  intro n hn
  apply himpl_hexists_r (n + 1)
  apply himpl_hstar_hpure_r
  · rw [show n + 1 - 1 = n by omega]
    exact himpl_refl _
  · omega

theorem case_study_11 (p q : Nat) :
    (p ↦ₕ (3 : Int)) ⋆ (q ↦ₕ 3) ⊢ₕ hexists (fun n => (p ↦ₕ n) ⋆ (q ↦ₕ n)) := xsimpl_demo_rhs_exists_solved_2 p q

theorem case_study_12 (p : Nat) (n : Int) :
    (p ↦ₕ n) ⋆ hpure (n > 0) ⋆ hpure (n < 0) ⊢ₕ (p ↦ₕ n) ⋆ (p ↦ₕ n) := by
  xpull
  intro hn1 hn2
  omega

/-!
함의를 반박하려면 좌변은 만족하지만 우변은 만족하지 않는 힙을 제시한다. 퀴즈의 거짓 명제들에서는 주소 하나를 잘 골라
내용을 찾아보면 양변이 구별된다. 보조 정리 `two_cells`는 주소 `0`과 `1`에 셀이 하나씩 있는 힙을 만든다.
-/

private theorem two_cells (n m : Int) :
    ((0 ↦ₕ n) ⋆ (1 ↦ₕ m)) ((Heap.single 0 n).union (Heap.single 1 m)) := by
  apply hstar_intro (hsingle_intro _ _) (hsingle_intro _ _)
  intro i
  simp [Heap.single, Heap.write, Heap.empty]
  omega

theorem case_study_2_false : ¬ ∀ p q, quiz_2 p q := by
  intro claim
  obtain ⟨a, b, ha, _, _, e⟩ := claim 0 1 (Heap.single 0 3) (hsingle_intro _ _)
  have e₁ := congrArg (fun h : Heap Int => h.lookup 1) e
  rw [hsingle_inv ha] at e₁
  simp [Heap.single, Heap.write, Heap.empty, Heap.union] at e₁

theorem case_study_3_false : ¬ ∀ p q, quiz_3 p q := by
  intro claim
  have e := hsingle_inv (claim 1 0 _ (two_cells 4 3))
  have e₀ := congrArg (fun h : Heap Int => h.lookup 0) e
  simp [Heap.single, Heap.write, Heap.empty, Heap.union] at e₀

theorem case_study_5_false : ¬ ∀ p q, quiz_5 p q := by
  intro claim
  exact (hpure_inv (claim 0 1 _ (two_cells 3 4))).2

theorem case_study_9_false (p : Nat) : ¬ quiz_9 p := by
  intro claim
  have eq := claim (Heap.single p 4) ⟨4, rfl⟩
  change Heap.single p (4 : Int) = Heap.single p 3 at eq
  have same := congrArg (fun h : Heap Int => h.lookup p) eq
  simp [Heap.single, Heap.write] at same

/-!
## 더 알아보기

### 함의를 손으로 증명하기

함의를 손으로 증명하는 일은 대체로 번거롭다. 그래서 분리 논리에 기반을 둔 대부분의 프레임워크는 함의를 단순화하는 자동
전술을 제공하고, 우리도 위의 매크로들을 만들었다. 이런 전술이 얼마나 일을 덜어 주는지 느끼고 내부 동작을 이해하려면
보조 정리만 써서 함의를 몇 개 직접 증명해 보는 것이 좋다.

#### 연습문제: 별 3개, 표준, 선택 (himpl_example_1)

아래 함의를 증명하라. 힌트: `hstar_comm`과 `hstar_assoc`, 또는 둘을 결합한 `hstar_comm_assoc`를 활용하라. 서로
일치하는 부분은 `himpl_frame_l`이나 `himpl_frame_r`로 소거하라. `rw`가 엉뚱한 분리곱을 바꾸면
`hstar_comm (p₁ ↦ₕ 6)`처럼 보조 정리에 인자를 주면 된다.
-/

theorem himpl_example_1 (p₁ p₂ p₃ p₄ : Nat) :
    (p₁ ↦ₕ (6 : Int)) ⋆ (p₂ ↦ₕ 7) ⋆ (p₃ ↦ₕ 8) ⋆ (p₄ ↦ₕ 9) ⊢ₕ
    (p₄ ↦ₕ 9) ⋆ (p₃ ↦ₕ 8) ⋆ (p₂ ↦ₕ 7) ⋆ (p₁ ↦ₕ 6) := by xsimpl

/-!
#### 연습문제: 별 2개, 표준, 선택 (himpl_example_2)

아래 함의를 증명하라. 힌트: 순수 명제가 함의 좌변의 맨 앞에 오면 `himpl_hstar_hpure_l`로 꺼내라. 산술 부등식에는
`omega` 전술을 쓰라.
-/

theorem himpl_example_2 (p₁ p₂ p₃ : Nat) (n : Int) :
    (p₁ ↦ₕ (6 : Int)) ⋆ hpure (n > 0) ⋆ (p₂ ↦ₕ 7) ⋆ hpure (n < 0) ⊢ₕ (p₃ ↦ₕ 8) := by
  rintro h ⟨a, b, _, hh, _, _⟩
  obtain ⟨pos, hh'⟩ := (hstar_hpure_l _ _ _).mp hh
  obtain ⟨neg, _⟩ := pull_pure_right hh'
  omega

/-!
#### 연습문제: 별 2개, 표준, 선택 (himpl_example_3)

퀴즈 10번의 함의를 손으로 증명하라. 힌트: 순수 명제와 양화사는 `himpl_hexists_r`, `himpl_hexists_l`,
`himpl_hstar_hpure_l`, `himpl_hstar_hpure_r` 가운데 필요한 정리를 골라 처리하라. 여기서는
`show n + 1 - 1 = n by omega`로 치환하면 도움이 된다.
-/

theorem himpl_example_3 (p : Nat) : quiz_10 p := case_study_10 p

/-!
### `xchange`의 근거

`xchange`가 하는 교체는 왜 올바를까? 목표가 `H ⊢ₕ H'`이고 `H₁ ⊢ₕ H₁'` 타입의 가설을 `xchange`에 넘겼다고 하자. 먼저
`H`를 `H₁`과 나머지 부분 `H₂`의 분리곱으로 나눌 수 있어야 한다. 나눌 수 있으면 목표 `H ⊢ₕ H'`를 `H₁ ⋆ H₂ ⊢ₕ H'`로 쓸
수 있다. 이제 가설 `H₁ ⊢ₕ H₁'`을 활용해 목표를 `H₁' ⋆ H₂ ⊢ₕ H'`로 바꾼다. 다음 보조 정리가 이 추론 과정을 나타낸다.

#### 연습문제: 별 2개, 표준, 특히 유용 (xchange_lemma)

`xchange`를 사용하지 말고 다음 보조 정리를 증명하라.
-/

theorem xchange_lemma {H₁ H₁' H H' F : HProp α} (change : H₁ ⊢ₕ H₁')
    (split : H ⊢ₕ H₁ ⋆ F) (finish : H₁' ⋆ F ⊢ₕ H') : H ⊢ₕ H' := by
  intro h pre
  obtain ⟨a, b, ha, hb, d, e⟩ := split h pre
  exact finish h ⟨a, b, change a ha, hb, d, e⟩

end SLF.Himpl
