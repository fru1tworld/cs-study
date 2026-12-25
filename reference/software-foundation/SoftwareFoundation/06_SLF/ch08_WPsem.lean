import SoftwareFoundation.«06_SLF».ch07_Wand

/-!
# 최약 사전 조건의 의미론
-/

namespace SLF.WPsem

open SLF.LibSepReference

/-!
## 기본 내용

이 장에서는 분리 논리 트리플의 '최약 사전 조건'을 도입한다. `wp t Q`로 표기한다. `wp t Q`는 `Hprop` 타입의 힙 술어로,
`H`가 `wp t Q`를 함의하는 것과 `triple t H Q`가 동치가 되도록 정의한다.

최약 사전 조건을 도입하는 데에는 두 가지 이점이 있다.

  - `wp`를 사용하면 필요한 구조 규칙의 수가 크게 줄어 실제 증명에 필요한 보조정리와 전술도 줄어든다.
  - `wp`는 다음 장에서 '특성 공식 생성기'를 구성하는 기준이 된다. 이 생성기는 프로그램의 구문에서 공식을 계산하며,
    CFML 도구의 핵심이기도 하다.

전체적인 관계는 다음과 같다.

  1. `wp`와 트리플은 같은 내용을 표현하며 서로 동치다.
  2. `wp`를 쓰면 필요한 추론 규칙의 수가 상당히 줄어든다.
  3. 함수 명세를 읽을 때는 트리플이 여전히 더 직관적이다.

이 장에서는 다음을 다룬다.

  - `wp`로 표현하는 최약 사전 조건
  - `wp`를 사용한 구조 규칙의 표현
  - `wp`를 사용한 추론 규칙의 표현

이 장에서는 `Eval`이 정의하는 의미론에서 `wp` 방식의 추론 규칙을 직접 증명한다. 앞 장에서 증명한 트리플 규칙으로부터
`wp` 방식의 규칙을 유도할 수도 있다. 여기서는 `wp`에 기반한 프로그램 검증 체계를 처음부터 직접 구성할 때 어떤 증명이
필요한지 살펴본다.

선택 절에서는 `wp`의 여러 동치 정의를 다룬다. 함수 명세를 분리 함의로 표현하는 '텍사스식 트리플'도 소개한다.

`Wand` 장에서처럼 함수 이름과 함께 지역 표기도 사용한다. `H ⊢ₕ H'`는 `himpl H H'`, `Q ⊢ₚ Q'`는 `qimpl Q Q'`를
뜻하고, `⋆`, `-⋆`, `-⋆ₚ`는 각각 `hstar`, `hwand`, `qwand`를 뜻한다.
-/

local infixr:65 " ⋆ " => hstar
local infixr:60 " -⋆ " => SLF.Wand.hwand
local infix:60 " -⋆ₚ " => SLF.Wand.qwand
local infix:50 " ⊢ₕ " => himpl
local infix:50 " ⊢ₚ " => qimpl
local infix:70 " ↦ₕ " => hsingle

/-!
### 최약 사전 조건의 정의

항 `t`와 사후 조건 `Q`를 생각하자. 식 `wp t Q`를 사후 조건 `Q`에 대한 항 `t`의 '최약 사전 조건'이라고 한다. 이는 모든
힙 술어 `H`에 대해 함의 `H ⊢ₕ wp t Q`와 트리플 `triple t H Q`가 동치가 되는 힙 술어다. 아직 `wp`가 낯설 수 있다. 이
장에서 그 뜻을 차례로 살펴보자.

먼저 `wp`는 술어 `Eval`을 다시 표현한 것이다. 이유를 알아보기 위해 `triple`의 정의를 떠올려 보자.
-/

example (t : Trm) (H : Hprop) (Q : Post) : triple t H Q = ∀ h, H h → Eval h t Q := rfl

/-!
`wp`는 `H ⊢ₕ wp t Q`와 `triple t H Q`가 동치가 되도록 정해야 한다. `H ⊢ₕ wp t Q`의 정의를 펼치면
`∀ h, H h → wp t Q h`다. 이를 `∀ h, H h → Eval h t Q`와 비교하면 `wp t Q h`가 `Eval h t Q`에 대응해야 함을 알 수
있다. 다시 말해 `wp t Q`는 `fun h => Eval h t Q`에 해당한다.
-/

def wp (t : Trm) (Q : Post) : Hprop := fun h => Eval h t Q

/-!
`Eval`의 인자 순서를 바꾸고 `wp`를 아예 `Eval`로 정의해도 될까? 가능하지만 두 술어를 동일시해 얻는 이점은 크지 않다.
둘을 구분하는 이유는 두 가지다.

첫째, 전결과 큰걸음 술어 `Eval s t Q`는 처음 구성 `(s, t)`와 최종 구성 `(s', v)` 하나를 관계 짓는 보통의 큰걸음 술어를
일반화해, 최종 구성 하나를 가능한 최종 구성들의 집합 `Q`로 바꾼 것이다. 의미론에서는 구성 `(s, t)`를 입력으로, 집합
`Q`를 출력으로 본다. 따라서 입력 상태 `s`를 마지막 인자로 두면 다소 어색하다.

둘째, 여기서 사용하는 간단한 분리 논리에서 힙 술어는 물리적 상태에 대한 술어다. 타입은 `Heap → Prop`이며 `Heap`은 상태
`s`의 타입과 정확히 같다. 더 발전된 분리 논리에서는 잠금에 대응하는 불변식 등을 표현하기 위해 '유령 상태'를 사용한다.
이때 힙 술어는 물리적 상태와 유령 상태를 함께 다루므로 힙의 타입은 상태 `s` 이상의 정보를 포함할 수 있다. 이런 논리에서
`wp`는 `Eval`보다 더 많은 내용을 담으므로 둘을 동일시할 이유가 없다.

의도한 대로 함의 `H ⊢ₕ wp t Q`와 트리플 `triple t H Q`는 동치다. Lean에서는 양쪽을 펼치면 똑같은 명제가 되므로 증명은
`Iff.rfl`이다. 한쪽의 증명을 다른 쪽이 필요한 자리에 그대로 써도 된다는 뜻이기도 하다.
-/

theorem wp_equiv (t : Trm) (H : Hprop) (Q : Post) : himpl H (wp t Q) ↔ triple t H Q :=
  Iff.rfl

/-!
`wp`를 정의하는 방법은 이 밖에도 여러 가지가 있으며 장 끝에서 모두 동치임을 보인다. 위 정의를 사용하면 추론 규칙을 가장
간단하게 증명할 수 있다. 추론 규칙이 올바른지는 의미론을 기준으로 증명해야 하는데, 의미론을 나타내는 술어가 바로
`Eval`이기 때문이다.

이제 `wp`를 왜 '최약 사전 조건'이라고 부르는지 살펴보자. 첫째, `wp t Q`는 사후 조건 `Q`에 대해 항상 `t`의 유효한 사전
조건이다.
-/

theorem wp_pre (t : Trm) (Q : Post) : triple t (wp t Q) Q := fun _ p => p

/-!
둘째, `wp t Q`는 `t`와 `Q`에 대한 모든 유효한 사전 조건 중 가장 약하다. 임의의 다른 유효한 사전 조건 `H`, 즉
`triple t H Q`를 만족하는 `H`는 `wp t Q`를 함의한다.
-/

theorem wp_weakest {t : Trm} {H : Hprop} {Q : Post} (ht : triple t H Q) :
    himpl H (wp t Q) := ht

/-!
### 최약 사전 조건으로 표현한 구조 규칙

프레임 규칙과 귀결 규칙을 최약 사전 조건으로 다시 표현해 보자. 항 `t`와 사후 조건 `Q`에 대해 '`t`가 `Q`를 낸다'고 하면
`t`의 모든 실행이 종료하고, 그 결과값과 최종 상태가 함께 사후 조건 `Q`를 만족한다는 뜻이다.

#### 프레임 규칙

`wp`의 프레임 규칙에 따르면 `wp t Q ⋆ F`가 `wp t (fun v => Q v ⋆ F)`를 함의한다. `F`를 만족하는 상태 조각과 `t`를 실행해
`Q`를 얻는 상태 조각을 함께 소유하면, `t`를 실행해 `Q`와 `F`를 함께 얻는 상태 조각을 소유한다는 뜻이다.

`Eval`의 프레임 성질로 이 보조정리를 증명한다. `wp_equiv`와 `triple_frame`으로 유도할 수도 있지만 여기서는 `triple`을
사용하지 않고 `wp`의 성질을 얻고자 한다. 정리 `eval_frame`의 사후 조건에는 힙 `f`가 `fun h => h = f` 형태로 그대로
들어 있다. `f`가 `F`를 만족하므로 `eval_conseq`로 이 사후 조건을 약화한다.
-/

theorem wp_frame (t : Trm) (Q : Post) (F : Hprop) :
    himpl (hstar (wp t Q) F) (wp t (fun v => hstar (Q v) F)) := by
  rintro _ ⟨s, f, d, run, hf, rfl⟩
  apply eval_conseq (eval_frame run f d)
  intro v
  apply himpl_frame_r
  rintro _ rfl
  exact hf

/-!
`wp_frame`의 역방향 함의, 즉 `wp t (fun v => Q v ⋆ H)`가 `wp t Q ⋆ H`를 함의하는지도 생각해 보자. 일반적으로는
성립하지 않는다. 반례로 항 `t`를 `let p = ref 1 in 0`으로 두자. 이 항은 `0`을 반환하고 참조할 수 없게 된 셀
`hexists fun p => p ↦ₕ .int 1`을 남긴다. `Q`를 `fun r => hpure (r = .int 0)`, `H`를 이 셀을 나타내는 술어로 두자. 빈
힙에서 `t`를 실행하면 사후 조건 `fun v => Q v ⋆ H`로 종료하므로 빈 힙은 `wp t (fun v => Q v ⋆ H)`를 만족한다. 그러나 빈
힙에서 셀 하나를 나타내는 `H`를 떼어 낼 수 없으므로 `wp t Q ⋆ H`는 성립하지 않는다.
-/

open SLF.LibSepFmap in
theorem wp_frame_reciprocal_false :
    ¬ ∀ t Q H, wp t (fun v => Q v ⋆ H) ⊢ₕ wp t Q ⋆ H := by
  intro all
  let t : Trm := .letIn "p" (unary .ref (.int 1)) (.val (.int 0))
  let Q : Post := fun r => hpure (r = .int 0)
  let H : Hprop := hexists fun p => p ↦ₕ .int 1
  have run : wp t (fun v => Q v ⋆ H) empty := by
    refine Eval.letIn (R := fun _ => H) (Eval.ref fun p _ => ⟨p, update_empty p _⟩) ?_
    intro v s hs
    exact Eval.val ((hstar_pure_l _ _ _).mpr ⟨rfl, hs⟩)
  obtain ⟨a, b, _, _, ⟨p, hb⟩, e⟩ := all t Q H empty run
  have none_at := (union_get_none.mp (show (union a b).get p = none by rw [← e]; rfl)).2
  rw [show b = single p (.int 1) from hb] at none_at
  simp at none_at

/-!
`wp_frame`과 `triple_frame`이 어떻게 연결되는지 살펴보자. 트리플의 프레임 규칙은 다음과 같다.
-/

example (t : Trm) (P F : Hprop) (Q : Post) :
    triple t P Q → triple t (P ⋆ F) (fun v => Q v ⋆ F) := triple_frame

/-!
두 표현의 동치 `wp_equiv`에 따라 `triple t H Q` 꼴을 `H ⊢ₕ wp t Q` 꼴로 바꾸면 다음 명제를 얻는다. 아래 증명처럼 함의의
추이성을 사용해 `P`를 제거하면 정확히 `wp_frame`이 된다.
-/

theorem wp_frame_trans {t : Trm} {P F : Hprop} {Q : Post} (ht : himpl P (wp t Q)) :
    himpl (hstar P F) (wp t (fun v => hstar (Q v) F)) :=
  himpl_trans (hstar_mono ht (himpl_refl F)) (wp_frame t Q F)

/-!
#### 귀결 규칙

`wp`의 귀결 규칙은 `wp t Q`가 `Q`에 대해 공변임을 나타낸다. 즉 `Q`가 `R`을 함의하면 `wp t Q`가 `wp t R`을 함의한다.
-/

theorem wp_conseq (t : Trm) {Q R : Post} (w : qimpl Q R) : himpl (wp t Q) (wp t R) :=
  fun _ he => eval_conseq he w

/-!
여기서도 트리플의 추론 규칙과 어떤 관계인지 살펴보자. 트리플의 귀결 규칙에는 전제가 `P ⊢ₕ P'`, `triple t P' Q'`,
`Q' ⊢ₚ Q` 세 개 있다. 트리플을 `wp`에 대한 함의로 바꾸면 앞의 두 전제는 `P ⊢ₕ P'`와 `P' ⊢ₕ wp t Q'`가 되고, 추이성에
따라 `P ⊢ₕ wp t Q'` 하나로 합쳐진다. 그래서 아래 명제에는 전제가 둘뿐이다. 사전 조건 `H`까지 제거하면 정확히
`wp_conseq`가 된다.
-/

theorem wp_conseq_trans {t : Trm} {H : Hprop} {Q R : Post} (w : qimpl Q R)
    (hq : himpl H (wp t Q)) : himpl H (wp t R) := himpl_trans hq (wp_conseq t w)

example (t : Trm) (P P' : Hprop) (Q Q' : Post) (pre : P ⊢ₕ P') (run : P' ⊢ₕ wp t Q')
    (post : Q' ⊢ₚ Q) : P ⊢ₕ wp t Q := wp_conseq_trans post (himpl_trans pre run)

/-!
#### 추출 규칙

트리플의 추출 규칙 `triple_hpure`와 `triple_hexists`에 각각 대응하는 별도의 `wp` 규칙은 없다. 최약 사전 조건으로
표현하면 트리플의 추출 규칙이 바로 함의의 추출 규칙이 되기 때문이다.

규칙 `triple_hpure`로 확인해 보자.
-/

example (t : Trm) (p : Prop) (H : Hprop) (Q : Post) :
    (p → triple t H Q) → triple t (hpure p ⋆ H) Q := triple_hpure t p H Q

/-!
이제 함의를 보자. 다음 추출 보조정리는 함의의 왼쪽에 있는 순수한 사실을 문맥으로 옮긴다. 오른쪽 `H'`가 무엇이든
성립한다. (`Wand` 장에서도 같은 보조정리를 증명한다.)
-/

private theorem himpl_hstar_hpure_l {p : Prop} {H H' : Hprop} (h : p → H ⊢ₕ H') :
    hpure p ⋆ H ⊢ₕ H' := by
  intro s hs
  obtain ⟨hp, hH⟩ := (hstar_pure_l _ _ _).mp hs
  exact h hp s hH

/-!
`triple_hpure`에서 `triple t H Q`를 `H ⊢ₕ wp t Q`로 바꾸면 아래 명제가 된다. 앞의 보조정리에서 `H'`를 `wp t Q`로 정한
특수한 경우일 뿐이다.
-/

theorem triple_hpure_with_wp (t : Trm) (H : Hprop) (Q : Post) (p : Prop)
    (pre : p → himpl H (wp t Q)) : himpl (hstar (hpure p) H) (wp t Q) :=
  himpl_hstar_hpure_l pre

/-!
존재 한정자를 추출하는 규칙에도 같은 추론을 적용할 수 있다.
-/

example (t : Trm) (J : α → Hprop) (Q : Post) (h : ∀ x, J x ⊢ₕ wp t Q) :
    hexists J ⊢ₕ wp t Q := himpl_hexists_l h

/-!
#### 결합 구조 규칙

`Wand` 장에서 `triple_conseq_frame`으로 증명한 `triple`의 귀결·프레임 결합 규칙을 떠올려 보자. `triple t H Q`를
`H ⊢ₕ wp t Q`로 바꾸어 이 규칙을 `wp`로 표현해 보자.

##### 연습문제: 별 2개, 표준, 특히 유용 (wp_conseq_frame_trans)

결합 구조 규칙을 `wp` 방식으로 증명하라. 힌트: `wp_conseq`나 `wp_conseq_trans`, 그리고 `wp_frame`이나
`wp_frame_trans`를 이용하라.
-/

theorem wp_conseq_frame_trans {t : Trm} {H P F : Hprop} {Q R : Post}
    (run : himpl P (wp t Q)) (split : himpl H (hstar P F))
    (post : qimpl (fun v => hstar (Q v) F) R) : himpl H (wp t R) :=
  himpl_trans split (himpl_trans (wp_frame_trans run) (wp_conseq t post))

/-!
`wp`의 결합 구조 규칙은 더 간단하게 표현할 수 있다. `t`를 실행해 `Q`를 만족하는 결과와 상태를 얻는 상태 조각과 `F`를
함께 소유한다고 하자. 또한 `Q`와 `F`의 조합을 `R`로 바꿀 수 있다고 하자. 그러면 `t`를 실행해 `R`을 얻는 상태 조각을
소유한다.

##### 연습문제: 별 2개, 표준, 특히 유용 (wp_conseq_frame)

결합 구조 규칙의 간결한 형태를 `wp` 방식으로 증명하라. 여러 가지 증명이 가능하다.
-/

theorem wp_conseq_frame {t : Trm} {F : Hprop} {Q R : Post}
    (post : qimpl (fun v => hstar (Q v) F) R) : himpl (hstar (wp t Q) F) (wp t R) :=
  himpl_trans (wp_frame t Q F) (wp_conseq t post)

/-!
#### 분기 프레임 규칙

`Wand` 장의 분기 프레임 규칙을 떠올려 보자.
-/

open SLF.Wand SLF.LibSepFmap

example (t : Trm) (H H1 : Hprop) (Q Q1 : Post) :
    triple t H1 Q1 → H ⊢ₕ H1 ⋆ (Q1 -⋆ₚ Q) → triple t H Q := triple_ramified_frame

/-!
이 규칙의 `wp` 버전은 `wp_conseq_frame`에서 얻는다. `qwand_equiv`에 따라 전제 `(fun v => P v ⋆ F) ⊢ₚ Q`를
`F ⊢ₕ (P -⋆ₚ Q)`로 바꿀 수 있다. `wp_conseq_frame`의 결론에서 `F`를 `P -⋆ₚ Q`로 바꾸면 최약 사전 조건으로 표현한 분기
프레임 규칙 `wp_ramified`가 된다. 명제가 간결하며 분리 논리의 다른 모든 구조 규칙을 포괄한다. 이 과정을 따라가면 분기
프레임 규칙의 형태가 어디에서 나오는지도 알 수 있다.
-/

theorem wp_ramified (t : Trm) (P Q : Post) :
    himpl (hstar (wp t P) (qwand P Q)) (wp t Q) := wp_conseq_frame (qwand_cancel P Q)

/-!
`wp_ramified`를 다음과 같이 바꾸면 `H ⊢ₕ wp t Q` 꼴의 모든 목표에 적용할 수 있어 실제 증명에서 편리하다.
-/

theorem wp_ramified_trans {t : Trm} {H : Hprop} {R Q : Post}
    (pre : himpl H (hstar (wp t R) (qwand R Q))) : himpl H (wp t Q) :=
  himpl_trans pre (wp_ramified t R Q)

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (wp_conseq_of_wp_ramified)

`wp_ramified`에서 `wp_conseq`를 유도할 수 있음을 증명하라. 구체적으로 `wp_ramified` 또는 `wp_ramified_trans`와 힙 함의,
분리 논리곱, 분리 함의의 성질만으로 `wp_conseq`를 증명하라.
-/

theorem wp_conseq_of_wp_ramified (t : Trm) {P Q : Post} (post : qimpl P Q) :
    himpl (wp t P) (wp t Q) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (wp_frame_of_wp_ramified)

`wp_ramified`에서 `wp_frame`을 유도할 수 있음을 증명하라. 구체적으로 `wp_ramified`와 힙 함의, 분리 논리곱, 분리 함의의
성질만으로 `wp_frame`을 증명하라.
-/

theorem wp_frame_of_wp_ramified (t : Trm) (H : Hprop) (Q : Post) :
    himpl (hstar (wp t Q) H) (wp t (fun v => hstar (Q v) H)) := by
  sorry

/-!
### 최약 사전 조건으로 표현한 항의 추론 규칙

이제 각 항 구문에 대해 `wp` 규칙을 기술한다. 아래 증명은 모두 그 구문에 해당하는 `Eval`의 생성자를 적용한다.
`wp t Q h`가 정의상 `Eval h t Q`이기 때문에 가능하다.

#### 값

`H ⊢ₕ Q v`이면 사전 조건이 `H`이고 사후 조건이 `Q`인 값 `v`의 트리플이 성립한다. 이 규칙을 `wp`로 표현하면
`H ⊢ₕ Q v → H ⊢ₕ wp (.val v) Q`가 된다. 함의의 추이성을 사용해 `H`를 제거하자. `Q v`를 만족하는 상태를 소유하면 값 `v`를
평가해 `Q`를 얻는 상태를 소유한다는 규칙을 얻는다.
-/

theorem wp_val (v : Val) (Q : Post) : himpl (Q v) (wp (.val v) Q) :=
  fun _ hv => .val hv

/-!
#### 순차 실행

    H ⊢ₕ wp t (fun _ => H1) →
    H1 ⊢ₕ wp u Q →
    H ⊢ₕ wp (.seq t u) Q

순차 실행 `.seq t u`에 대한 트리플 규칙은 중간 힙 술어 `H1`을 거친다. `triple t H (fun _ => H1)`과 `triple u H1 Q`에서
`triple (.seq t u) H Q`를 얻는다. 트리플을 `wp`에 대한 함의로 바꾸면 위와 같다.

이 명제는 어떤 `H`와 `H1`에 대해서도 성립한다. `H1 := wp u Q`와 `H := wp t (fun _ => wp u Q)`를 대입하면 다음 규칙을
얻는다. 어떤 상태에서 `t`를 평가하고, 그렇게 얻은 상태에서 `u`를 평가해 사후 조건 `Q`를 얻는다고 하자. 그 상태에서 순차
실행을 평가하면 `Q`를 얻는다.
-/

theorem wp_seq (t u : Trm) (Q : Post) : himpl (wp t (fun _ => wp u Q)) (wp (.seq t u) Q) :=
  fun _ ht => .seq ht (fun _ _ hu => hu)

/-!
#### let 바인딩

`.letIn x t u`의 규칙은 `.seq t u`의 규칙과 거의 같다. 다만 `u` 안의 `x`를 `v`로 치환한다. 여기서 `v`는 `t`의 결과다.
-/

theorem wp_let (x : String) (t u : Trm) (Q : Post) :
    himpl (wp t (fun v => wp (subst x v u) Q)) (wp (.letIn x t u) Q) :=
  fun _ ht => .letIn ht (fun _ _ hu => hu)

/-!
#### 함수

함수는 항 `Trm.fn x t`와 값 `Val.fn x t` 두 형태로 나타나며, 항을 평가하면 값이 된다. 그래서 함수에 대한 규칙은 값에 대한
규칙과 정확히 같은 형태다. 아래 명제에서 `.fn x t`는 `Q`의 인자로 쓰이면 `Val`, `wp`의 인자로 쓰이면 `Trm`이다. Lean은
그 자리에 올 타입을 보고 둘을 구분한다.
-/

theorem wp_fun (x : String) (t : Trm) (Q : Post) :
    himpl (Q (.fn x t)) (wp (.fn x t) Q) := fun _ ht => .fn ht

/-!
재귀 함수를 평가할 때도 비슷한 규칙이 성립한다.
-/

theorem wp_fix (f x : String) (t : Trm) (Q : Post) :
    himpl (Q (.fixpoint f x t)) (wp (.fixpoint f x t) Q) := fun _ ht => .fixpoint ht

/-!
#### 조건문

    H ⊢ₕ wp (if b then t else u) Q →
    H ⊢ₕ wp (.ite (.val (.bool b)) t u) Q

조건이 불리언 값 `b`인 조건문의 트리플 규칙은 `triple (if b then t else u) H Q`에서
`triple (.ite (.val (.bool b)) t u) H Q`를 이끌어 낸다. `triple`을 `wp`에 대한 함의로 바꾸면 위와 같다.

`∀ H, H ⊢ₕ H1 → H ⊢ₕ H2` 꼴의 명제가 성립할 필요충분조건은 `H1 ⊢ₕ H2`다. `H`에 `H1`을 대입하면
`H1 ⊢ₕ H1 → H1 ⊢ₕ H2`이므로 `H1 ⊢ₕ H2`를 얻는다. 거꾸로 `H1 ⊢ₕ H2`와 `H ⊢ₕ H1`이 성립하면 `himpl_trans`로 `H ⊢ₕ H2`를
얻는다.
-/

example (H1 H2 : Hprop) : (∀ H, H ⊢ₕ H1 → H ⊢ₕ H2) ↔ H1 ⊢ₕ H2 :=
  ⟨fun h => h H1 (himpl_refl H1), fun h _ m => himpl_trans m h⟩

/-!
따라서 앞의 명제를 함의 하나로 단순화할 수 있다. 이것이 최약 사전 조건으로 표현한 조건문의 추론 규칙이다.
-/

theorem wp_if (b : Bool) (t u : Trm) (Q : Post) :
    himpl (wp (if b then t else u) Q) (wp (.ite (.val (.bool b)) t u) Q) :=
  fun _ ht => .ite b ht

/-!
조건문을 `wp t Q`와 `wp u Q` 바깥에 두어도 동치인 규칙을 얻는다.

##### 연습문제: 별 1개, 표준, 선택 (wp_if')

`wp_if`에서 출발하거나 `Eval.ite`를 직접 사용해 `wp_if`의 다른 표현을 증명하라.
-/

theorem wp_if' (b : Bool) (t u : Trm) (Q : Post) :
    himpl (if b then wp t Q else wp u Q) (wp (.ite (.val (.bool b)) t u) Q) := by
  sorry

/-!
#### 함수 적용 규칙

함수 값을 인자 값에 적용하면 매개변수를 인자로 치환한 함수 본문을 평가한다. 트리플 규칙과 `wp` 규칙은 모두 이 치환을
표현한다.
-/

theorem wp_app_fun (x : String) (v : Val) (t : Trm) (Q : Post) :
    himpl (wp (subst x v t) Q) (wp (.app (.val (.fn x t)) (.val v)) Q) :=
  fun _ h => Eval.appFn h

/-!
재귀 함수의 적용에도 비슷한 규칙이 성립한다. 이번에는 함수 본문에 나오는 함수 이름 `f`도 그 함수 자신으로 치환한다.
-/

theorem wp_app_fix (f x : String) (v : Val) (t : Trm) (Q : Post) :
    himpl (wp (subst x v (subst f (.fixpoint f x t) t)) Q)
      (wp (.app (.val (.fixpoint f x t)) (.val v)) Q) :=
  fun _ h => Eval.appFix h

/-!
## 선택 학습

### 트리플로부터 최약 사전 조건 유도하기: 첫 번째 방법

정리 `wp_equiv`는 `wp`를 특징짓는 성질 `H ⊢ₕ wp t Q ↔ triple t H Q`를 나타낸다. `wp`는 `triple`과 마찬가지로 `Eval`을
이용해 정의할 수 있다. 또한 `triple`로 `wp`를 정의할 수도 있다. `wp t Q`를
`hexists fun H => H ⋆ hpure (triple t H Q)`로 정의한다. 말 그대로 항 `t`와 사후 조건 `Q`에 대한 트리플의 유효한 사전
조건 `H`가 하나라도 있어 그 `H`를 만족하는 힙이면 충분하다는 뜻이다.
-/

def wp₁ (t : Trm) (Q : Post) : Hprop :=
  hexists (fun H => hstar H (hpure (triple t H Q)))

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (wp_equiv_1)

새 정의 `wp₁`이 최약 사전 조건을 특징짓는 동치식을 만족함을 증명하라. 힌트: 귀결 규칙(`triple_conseq`)과 추출
규칙(`triple_hexists`, `triple_hpure`)을 사용하라.
-/

theorem wp_equiv_1 (t : Trm) (H : Hprop) (Q : Post) : himpl H (wp₁ t Q) ↔ triple t H Q := by
  sorry

/-!
### 트리플로부터 최약 사전 조건 유도하기: 두 번째 방법

위에서는 분리 논리의 결합자로 `wp₁`을 정의했다. 힙을 인자로 받는 함수로 더 직접 정의할 수도 있다. 이때 힙 술어
`wp₂ t Q`가 힙 `h`에 성립할 필요충분조건은 정확히 힙 `h`에서 시작해 `t`를 실행하면 사후 조건 `Q`를 얻는 것이다. 이를
엄밀히 쓰면 `triple t (fun h' => h' = h) Q`다.
-/

def wp₂ (t : Trm) (Q : Post) : Hprop := fun h => triple t (fun h' => h' = h) Q

/-!
#### 연습문제: 별 4개, 표준, 선택 (wp_equiv_2)

이 정의 `wp₂`도 최약 사전 조건을 특징짓는 동치식을 만족함을 증명하라. 힌트: `Triples` 장의 정리 `triple_named_heap`을
떠올려 보라. 사전 조건이 `H`인 트리플을 증명하려면 `H`를 만족하는 모든 힙 `h`에 대해 사전 조건이 `fun s => s = h`인
트리플을 증명하면 된다는 정리다. 그 장은 언어를 별도로 정의하므로 정리를 여기에 바로 적용할 수는 없지만, 같은 논증이
통한다.
-/

theorem wp_equiv_2 (t : Trm) (H : Hprop) (Q : Post) : himpl H (wp₂ t Q) ↔ triple t H Q := by
  sorry

/-!
### `wp`를 특징짓는 동치 조건

먼저 동치식 `triple t H Q ↔ H ⊢ₕ wp t Q`를 만족하는 술어 `wp`가 유일함을 보인다. 즉 이 식을 만족하는 정의들은 모두
같다. 그러므로 `wp`의 구체적인 정의로 무엇을 골라도 차이가 없다. 구체적으로 술어 `W₁`과 `W₂`가 모두 이 동치식을
만족한다고 가정하고 둘이 같음을 증명한다.
-/

theorem wp_unique (W₁ W₂ : Trm → Post → Hprop)
    (h₁ : ∀ t P Q, triple t P Q ↔ himpl P (W₁ t Q))
    (h₂ : ∀ t P Q, triple t P Q ↔ himpl P (W₂ t Q)) : W₁ = W₂ := by
  funext t Q
  exact himpl_antisymm ((h₂ _ _ _).mp ((h₁ _ _ _).mpr (himpl_refl _)))
    ((h₁ _ _ _).mp ((h₂ _ _ _).mpr (himpl_refl _)))

/-!
다음으로 '최약 사전 조건이다'라는 성질만으로도 `wp`가 유일하게 결정됨을 보인다. 여기에는 두 조건이 있다. `wp t Q`는
`t`와 `Q`에 대한 트리플의 유효한 사전 조건이어야 한다. 또한 `t`와 `Q`에 대한 트리플의 모든 유효한 사전 조건이
`wp t Q`를 함의해야 한다. 앞의 조건은 `wp_pre`, 뒤의 조건은 `wp_weakest`이다.

#### 연습문제: 별 2개, 표준, 특히 유용 (wp_equiv_iff_wp_pre_and_wp_weakest)

두 성질 `wp_pre`와 `wp_weakest`의 논리곱이 성질 `wp_equiv`와 동치임을 증명하라.
-/

theorem wp_equiv_iff_wp_pre_and_wp_weakest (W : Trm → Post → Hprop) :
    ((∀ t Q, triple t (W t Q) Q) ∧ (∀ t H Q, triple t H Q → himpl H (W t Q))) ↔
    ∀ t H Q, himpl H (W t Q) ↔ triple t H Q := by
  sorry

/-!
### 텍사스식 트리플

최약 사전 조건을 사용하면 명세 트리플을 다른 방식으로 표현할 수 있다. Iris 프레임워크와 관련된 일부 연구에서는 이를
'텍사스식 트리플'이라 부른다. 이 표현을 쓰면 함수를 호출하는 곳에서 명세를 쓰기가 조금 간단해진다. 호출하는 쪽의 사후
조건이 명제의 변수로 들어 있어, 구조 규칙을 따로 쓰지 않고 명세를 적용할 수 있기 때문이다. 반면 명세를 읽기는 다소
어려워질 수 있다. 그래서 Iris 사용자들도 논문에서는 대체로 표준 트리플 표기를 쓴다. 다만 상황에 따라 유용하므로 `wp`로
명세를 직접 쓰는 방법도 알아 두자.

#### 1. 예제

메모리 할당에 대한 명세 트리플을 살펴보자. 결과가 `v`를 담은 새 셀의 위치라는 사후 조건에 이름을 붙인다.
-/

def allocatedPost (v r : Val) : Hprop :=
  hexists (fun p => hstar (hpure (r = .loc p)) (hsingle p v))

example (v : Val) : triple (unary .ref v) hempty (allocatedPost v) := triple_ref v

/-!
    (hforall fun p => p ↦ₕ v -⋆ Q (.loc p)) ⊢ₕ wp (unary .ref v) Q

이 명세를 모든 사후 조건 `Q`에 대한 위와 같은 함의로 바꿀 수 있다. 트리플의 사전 조건이 비어 있지 않다면 왼쪽 식의 맨
앞에 분리 논리곱으로 붙는다. 트리플 표현에서 이 `wp` 표현으로 바꾸는 과정을 단계별로 살펴보자. 이어서 트리플을 `wp`에
기반한 명세인 '텍사스식 트리플'로 바꾸는 일반적인 형태를 형식화하고 역방향도 성립함을 보인다.

`triple t H Q`를 `H ⊢ₕ wp t Q`로 바꾸면 명세 `triple_ref`를 다음과 같이 쓸 수 있다.
-/

theorem wp_ref_0 (v : Val) : himpl hempty (wp (unary .ref v) (allocatedPost v)) :=
  triple_ref v

/-!
우변을 임의의 사후 조건 `Q`에 대해 `wp (unary .ref v) Q` 꼴로 만들고자 한다. 이를 위해 사후 조건 `allocatedPost v`와
`Q`를 잇는 분리 함의를 위 명제에 넣는다. 증명에는 분기 프레임 규칙을 쓴다.
-/

theorem wp_ref_1 (Q : Post) (v : Val) : himpl (qwand (allocatedPost v) Q) (wp (unary .ref v) Q) := by
  apply wp_ramified_trans (R := allocatedPost v)
  have alloc := himpl_frame_l (allocatedPost v -⋆ₚ Q) (wp_ref_0 v)
  rwa [hstar_hempty_l] at alloc

/-!
사후 조건에 대한 분리 함의의 정의를 펼치면 이 명제를 좀 더 읽기 쉽게 쓸 수 있다. 이는 결과값 `r`에 대해 명시적으로
한정하는 것과 같다. 정의만 펼친 것이므로 Lean은 앞의 정리를 그대로 증명으로 받아들인다.
-/

theorem wp_ref_2 (Q : Post) (v : Val) :
    himpl (hforall (fun r => hwand (hexists (fun p => hstar (hpure (r = Val.loc p)) (hsingle p v))) (Q r)))
      (wp (unary .ref v) Q) := wp_ref_1 Q v

/-!
이제 변수 `r`는 `.loc p`와 같으므로 치환해 없애면 명세가 더욱 간결해진다. 이렇게 얻은 것이 할당의 텍사스식 명세다.
증명에서는 `rintro rfl`이 이 치환을 수행한다. `Wand.himpl_hforall_r`라고 쓴 까닭은 `LibSepReference`와 `Wand`에
`himpl_hforall_r`라는 정리가 모두 있어서 짧은 이름만 쓰면 Lean이 모호하다고 보고하기 때문이다.
-/

theorem wp_ref_3 (Q : Post) (v : Val) :
    himpl (hforall (fun p => hwand (hsingle p v) (Q (.loc p)))) (wp (unary .ref v) Q) := by
  refine himpl_trans ?_ (wp_ref_2 Q v)
  apply Wand.himpl_hforall_r
  intro r
  apply himpl_hwand_r
  rw [hstar_hexists]
  apply himpl_hexists_l
  intro p
  rw [hstar_assoc]
  apply himpl_hstar_hpure_l
  rintro rfl
  exact himpl_trans (himpl_frame_r (p ↦ₕ v) (hforall_specialize _ p)) (hwand_cancel _ _)

/-!
#### 2. 일반적인 형태

대부분의 명세 트리플은 `triple t H (fun r => hexists fun x => hpure (r = v) ⋆ H')` 꼴로 쓸 수 있다. 한정 변수 `x`는 여러
개여도 된다. 이때 다음이 성립한다.

  - 값 `v`는 변수 `x`에 의존할 수 있다.
  - 힙 술어 `H'`는 `r`와 변수 `x`에 의존할 수 있다.
  - 존재 한정된 변수의 개수는 달라질 수 있으며 하나도 없을 수 있다.
  - `r`에 대한 순수한 사실이 필요 없으면 등식 `hpure (r = v)`를 생략해도 된다.

이런 명세를 모든 `Q`에 대한 텍사스식 트리플 `H ⋆ (hforall fun x => H' -⋆ Q v) ⊢ₕ wp t Q`로 바꿀 수 있다. 보조 변수 `x`가
하나인 경우에 대해 두 표현의 동치를 형식화한다. 아래 명제에서 `v`를 `value x`로, `H'`를 `J r x`로 써서 `v`가 `x`에
의존할 수 있고 `H'`가 `r`와 `x`에 의존할 수 있음을 명시했다.

왼쪽에서 오른쪽으로는 결합 구조 규칙을 쓴다. 오른쪽에서 왼쪽으로는 `Q`로 트리플의 사후 조건 자체를 고른다.
-/

theorem texan_triple_equiv (t : Trm) (H : Hprop) (J : Val → α → Hprop) (value : α → Val) :
    triple t H (fun r => hexists (fun x => hstar (hpure (r = value x)) (J r x))) ↔
      ∀ Q : Post, himpl (hstar H (hforall (fun x => hwand (J (value x) x) (Q (value x))))) (wp t Q) := by
  let R : Post := fun r => hexists (fun x => hstar (hpure (r = value x)) (J r x))
  constructor
  · intro run Q
    apply wp_conseq_frame_trans run (himpl_refl _)
    rintro r h ⟨a, b, d, ⟨x, ax⟩, wand, rfl⟩
    obtain ⟨rfl, jx⟩ := (hstar_pure_l _ _ _).mp ax
    exact wand x a d jx
  · intro spec h hh
    apply spec R h
    refine ⟨h, empty, disjoint_empty h, hh, ?_, (union_empty_r h).symm⟩
    intro x a _ ja
    rw [union_empty_r]
    exact ⟨x, (hstar_pure_l _ _ _).mpr ⟨rfl, ja⟩⟩

/-!
#### 3. 추가 예제

셀을 읽고, 쓰고, 해제하는 연산의 명세를 `wp`로 표현하면 다음과 같다. 읽기의 결과는 셀에 저장된 값 `v`이며, 셀은 그대로
돌려받는다.
-/

theorem wp_get (v : Val) (p : Loc) (Q : Post) :
    himpl (hstar (hsingle p v) (hwand (hsingle p v) (Q v))) (wp (unary .get (.loc p)) Q) := by
  refine wp_conseq_frame_trans (triple_get v p) (himpl_refl _) ?_
  intro r
  show (hpure _ ⋆ _) ⋆ _ ⊢ₕ _
  rw [hstar_assoc]
  apply himpl_hstar_hpure_l
  rintro rfl
  exact hwand_cancel _ _

/-!
쓰기와 해제의 명세에는 반환값이 유닛 값이라는 사실도 명시할 수 있다.
-/

theorem wp_set' (v w : Val) (p : Loc) (Q : Post) :
    himpl (hstar (hsingle p v) (hwand (hsingle p w) (Q .unit))) (wp (binary .set (.loc p) w) Q) := by
  refine wp_conseq_frame_trans (triple_set' v w p) (himpl_refl _) ?_
  intro r
  show (hpure _ ⋆ _) ⋆ _ ⊢ₕ _
  rw [hstar_assoc]
  apply himpl_hstar_hpure_l
  rintro rfl
  exact hwand_cancel _ _

theorem wp_free' (v : Val) (p : Loc) (Q : Post) :
    himpl (hstar (hsingle p v) (Q .unit)) (wp (unary .free (.loc p)) Q) := by
  refine wp_conseq_frame_trans (triple_free' v p) (himpl_refl _) ?_
  intro r
  apply himpl_hstar_hpure_l
  rintro rfl
  exact himpl_refl _

/-!
반환값을 정하지 않는 명세도 가능하다. 그러면 호출하는 쪽은 어떤 결과 `r`에도 대비해야 하므로 전칭 한정이 나타난다. 이
버전은 `r`를 유닛 값으로 구체화하면 앞의 명세에서 바로 따라온다.
-/

theorem wp_set (v w : Val) (p : Loc) (Q : Post) :
    himpl (hstar (hsingle p v) (hforall (fun r => hwand (hsingle p w) (Q r))))
      (wp (binary .set (.loc p) w) Q) :=
  himpl_trans (hstar_mono (himpl_refl _) (fun _ all => all .unit)) (wp_set' v w p Q)

theorem wp_free (v : Val) (p : Loc) (Q : Post) :
    himpl (hstar (hsingle p v) (hforall Q)) (wp (unary .free (.loc p)) Q) :=
  himpl_trans (hstar_mono (himpl_refl _) (fun _ all => all .unit)) (wp_free' v p Q)

/-!
#### 4. 연습문제

다른 예제에서 텍사스식 트리플을 사용해 보자. 함수 `incr`는 참조 셀의 값을 1 증가시킨다. 이 언어로 쓴 정의와 트리플로 쓴
명세는 다음과 같다. 증명은 `Eval`의 생성자로 본문을 한 단계씩 실행한다.
-/

namespace TexanTriples

def incr : Val := .fn "p" <|
  .letIn "n" (.app (.val (.prim .get)) (.var "p")) <|
  .letIn "m" (.app (.app (.val (.prim .add)) (.var "n")) (.val (.int 1))) <|
  .app (.app (.val (.prim .set)) (.var "p")) (.var "m")

theorem triple_incr (p : Loc) (n : Int) :
    triple (.app (.val incr) (.val (.loc p))) (p ↦ₕ .int n)
      (fun r => hpure (r = .unit) ⋆ p ↦ₕ .int (n + 1)) := by
  rintro s (rfl : s = single p (.int n))
  apply Eval.appFn
  apply Eval.letIn (R := fun r h => r = .int n ∧ h = single p (.int n))
  · exact Eval.get (by simp) ⟨rfl, rfl⟩
  · rintro _ _ ⟨rfl, rfl⟩
    apply Eval.letIn (R := fun r h => r = .int (n + 1) ∧ h = single p (.int n))
    · exact Eval.binop (.add n 1) (fun _ hr => ⟨hr, rfl⟩)
    · rintro _ _ ⟨rfl, rfl⟩
      exact Eval.set ((indom_single_eq ..).mpr rfl)
        ((hstar_pure_l _ _ _).mpr ⟨rfl, update_single ..⟩)

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (wp_incr)

`incr`의 텍사스식 트리플을 `wp_incr`라는 정리로 작성하고 `triple_incr`에서 이 정리를 증명하라.
-/

-- 여기에 작성한다.

end TexanTriples

/-!
### 역사적 배경

최약 사전 조건이라는 발상은 Dijkstra(1975)의 논문 "Guarded Commands, Nondeterminacy and Formal Derivation of
Programs"에서 나왔다. 서지 정보는 `Bib` 장에 있다. 최약 사전 조건을 사용하면 플로이드–호어 논리를 다른 형태로 표현할 수
있다. ESC/Java, Why3, Boogie, Spec# 등 많은 검증 도구가 최약 사전 조건을 활용한다.

증명 보조기에서 분리 논리를 구현한 사례로는 2015년부터 개발된 Iris 프레임워크(https://iris-project.org/)가 있다. Iris는
추론 규칙 전반을 최약 사전 조건으로 표현한다. Iris와 VST 개발자들은 분기 프레임 규칙의 사용을 제안했고, 2018년에 이
규칙이 CFML 2.0에 포함되었다.
-/

end SLF.WPsem
