import SoftwareFoundation.«06_SLF».ch10_WPsound

/-!
# Affine: 아핀 분리 논리
-/

namespace SLF.Affine

open SLF.LibSepReference SLF.LibSepFmap SLF.Wand

/-!
앞 장들에서처럼 `P ⋆ Q`, `P ⊢ₕ Q`, `p ↦ₕ v`는 각각 `hstar P Q`, `himpl P Q`, `hsingle p v`를 뜻하는 지역
표기다.
-/

local infixr:65 " ⋆ " => hstar
local infix:50 " ⊢ₕ " => himpl
local infix:70 " ↦ₕ " => hsingle

/-!
## 기본 내용

지금까지 만든 분리 논리는 메모리를 명시적으로 해제하는 언어에 잘 맞지만, 가비지 컬렉터가 있는 언어에 그대로
쓰기에는 한계가 있다. `Basic`에서 보았듯이, 이 논리에는 사전 조건이나 사후 조건에서 힙 술어를 버리는 규칙이
없다. 이론적으로는 사후 조건에서 술어를 버릴 수 있으면 충분하다. 실제로 증명할 때는 사전 조건에 있는 술어도
더는 필요하지 않은 순간에 버려야 앞으로 무엇을 증명할지 분명해진다.

이 장에서는 사전 조건이나 사후 조건에서 힙 술어를 버리는 ‘폐기 규칙’을 쓸 수 있도록 분리 논리를 일반화한다.

선형 논리에서는 힙 술어를 버릴 수 없다. 여기에 폐기 규칙을 추가해 힙 술어를 자유롭게 버릴 수 있게 한 논리가
아핀 논리다. 프로그램을 검증할 때는 아핀 술어와 선형 술어가 모두 필요할 수 있다. 어떤 힙 술어를 버려도
되는지 개별적으로 정하는 방법도 살펴본다.

예를 들어 가비지 컬렉터가 있는 언어에서도, 연 파일 핸들은 언젠가 닫히고 획득한 잠금은 언젠가 풀린다는
보장이 필요할 수 있다. 파일 핸들과 잠금도 분리 논리로 기술할 수 있는 자원이지만, 이들을 나타내는 술어를
마음대로 버려서는 안 된다.

가비지 컬렉터가 관리하는 데이터에 대해서는 아무 일도 하지 않는 free 연산을 두고, 메모리 셀을 버려도 되고 또
버려야 하는 자리에 프로그래머가 그 연산을 명시하게 할 수도 있다. 다만 재귀 자료 구조를 해제할 때 번거롭다.
예를 들어 가변 리스트의 셀을 하나씩 해제하려면 리스트를 순회해야 한다. 프로그램 논리에 폐기 규칙이 있으면
순회하지 않고도 리스트 전체를 나타내는 표현 술어를 한 번에 버릴 수 있다.

이 장에서는 다음 내용을 차례로 살펴본다.

  - 먼저 가비지 컬렉터가 있는 언어에서 폐기 규칙이 없으면 무엇이 어려운지 예제로 다시 살펴본다.
  - 이어서 폐기 규칙을 여러 형태로 제시한다.
  - 마지막으로 특정 부류의 힙 술어에 폐기 규칙이 성립하도록 분리 논리 트리플의 정의를 다듬는다.
-/

/-!
### 폐기 규칙이 필요한 이유

`Basic`에서 살펴본 함수 `succ_using_incr_attempt`를 떠올려 보자. 이 함수는 값이 `n`인 참조 셀을 할당하고 그
값을 1만큼 늘린 뒤, 셀에 든 `n + 1`을 반환한다. 이번에는 함수가 남긴 참조 셀의 존재를 드러내지 않는 사후
조건을 증명해 보자.
-/

namespace MotivatingExample

@[reducible] private def unaryTerm (op : Prim) (x : Trm) : Trm := .app (.val (.prim op)) x
@[reducible] private def binaryTerm (op : Prim) (x y : Trm) : Trm := .app (unaryTerm op x) y

def incr : Val := .fn "p" <|
  .letIn "n" (unaryTerm .get (.var "p")) <|
  .letIn "m" (binaryTerm .add (.var "n") (.val (.int 1))) <|
  binaryTerm .set (.var "p") (.var "m")

def succ_using_incr : Val := .fn "n" <|
  .letIn "p" (unaryTerm .ref (.var "n")) <|
  .seq (.app (.val incr) (.var "p")) (unaryTerm .get (.var "p"))

/-!
지금까지의 논리에서는 함수가 할당한 참조 셀을 나타내는 힙 술어를 버릴 수 없다. 코드에 해제 연산이 없기
때문이다. 따라서 사후 조건에 `hexists fun p => p ↦ₕ .int (n + 1)`이나, 셀의 값까지 감춘 더 약한 술어처럼
남은 참조 셀을 나타내는 힙 술어를 넣어야 한다.

아래 증명은 의미론을 한 단계씩 따라간다. 첫 보조정리는 `incr` 호출을 처리한다.
-/

private theorem run_incr (p : Loc) (n : Int) :
    Eval (single p (.int n)) (.app (.val incr) (.val (.loc p)))
      (fun _ h => h = single p (.int (n+1))) := by
  apply Eval.appFn
  apply Eval.letIn (R := fun r h => r = .int n ∧ h = single p (.int n))
  · exact Eval.get (by simp) ⟨rfl,rfl⟩
  · rintro _ _ ⟨rfl,rfl⟩
    apply Eval.letIn (R := fun r h => r = .int (n+1) ∧ h = single p (.int n))
    · exact Eval.binop (.add n 1) (fun _ hr => ⟨hr,rfl⟩)
    · rintro _ _ ⟨rfl,rfl⟩
      exact Eval.set ((indom_single_eq ..).mpr rfl) (update_single ..)

theorem triple_succ_using_incr (n : Int) :
    triple (.app (.val succ_using_incr) (.val (.int n))) hempty
      (fun r => hstar (hpure (r = .int (n+1))) (hexists fun p => hsingle p (.int (n+1)))) := by
  rintro s (rfl : s = empty)
  apply Eval.appFn
  apply Eval.letIn (R := fun r h => ∃ p, r = .loc p ∧ h = single p (.int n))
  · exact Eval.ref (fun p _ => ⟨p,rfl,update_empty ..⟩)
  · rintro _ _ ⟨p,rfl,rfl⟩
    apply Eval.seq (run_incr p n)
    rintro _ _ rfl
    exact Eval.get (by simp) ((hstar_pure_l _ _ _).mpr ⟨rfl,p,rfl⟩)

/-!
남은 참조 셀을 언급하지 않는 명세를 증명하려고 하면 `p ↦ₕ .int (n + 1) ⊢ₕ hempty`를 보여야 하는 지점에서
막힌다. 이런 함의는 증명하기 어려운 정도가 아니라 아예 거짓이다. 셀이 하나 있는 힙은 왼쪽을 만족하지만 비어
있지 않다.
-/

theorem hsingle_not_himpl_hempty (p : Loc) (v : Val) : ¬ (p ↦ₕ v ⊢ₕ hempty) := by
  intro imp
  have eq : single p v = empty := imp _ rfl
  have cell : (single p v).get p = some v := by simp
  rw [eq] at cell
  exact nomatch cell

end MotivatingExample

/-!
이제 분리 논리에 폐기 규칙을 추가해 `succ_using_incr`가 원하는 명세를 만족한다는 것을 증명해 보자.
-/

/-!
### 폐기 규칙의 진술

폐기 규칙은 여러 가지로 표현할 수 있다. 먼저 힙 술어 `H'`를 사후 조건에서 버리는 규칙과 사전 조건에서 버리는
규칙을 살펴보자. 지금의 트리플은 아직 이 규칙들을 만족하지 않으므로, 트리플의 후보 `T`가 가져야 할 성질로
규칙을 진술한다.

첫 번째 규칙은 사후 조건에서 임의의 힙 술어 `H'`를 버려 `fun v => Q v ⋆ H'`를 `Q`로 단순화할 수 있다는
뜻이다.
-/

def HanyPost (T : Trm → Hprop → Post → Prop) : Prop :=
  ∀ t H H' Q, T t H (fun v => Q v ⋆ H') → T t H Q

/-!
이에 대응하는 두 번째 규칙은 사전 조건에서 임의의 힙 술어 `H'`를 버려 `H ⋆ H'`를 `H`로 단순화할 수 있다는
뜻이다.
-/

def HanyPre (T : Trm → Hprop → Post → Prop) : Prop :=
  ∀ t H H' Q, T t H Q → T t (H ⋆ H') Q

/-!
남은 참조 셀까지 기술한 명세에 첫 번째 규칙을 적용하면 앞의 예제에서 원하던 명세를 유도할 수 있다.
-/

theorem triple_succ_using_incr_of_hanyPost {T : Trm → Hprop → Post → Prop} (discard : HanyPost T)
    (n : Int)
    (spec : T (.app (.val MotivatingExample.succ_using_incr) (.val (.int n))) hempty
      (fun r => hpure (r = .int (n + 1)) ⋆ hexists fun p => p ↦ₕ .int (n + 1))) :
    T (.app (.val MotivatingExample.succ_using_incr) (.val (.int n))) hempty
      (fun r => hpure (r = .int (n + 1))) :=
  discard _ _ _ _ spec

/-!
두 규칙에서 `H'`의 위치를 눈여겨보자. `HanyPost`에서는 버릴 술어 `H'`가 전제에 등장한다. 항 `t`를 평가한
뒤에 이 술어를 버리기 때문이다. 반대로 `HanyPre`에서는 버릴 술어 `H'`가 결론에 등장한다. 이 술어는 `t`를
평가하기 전에 버린다.

두 규칙은 서로에게서 유도할 수 있다. 사후 조건의 규칙에 프레임 규칙을 적용하면 사전 조건의 규칙이 바로
나온다. 반대 방향의 증명은 조금 더 복잡하다. 선택 학습 절의 보조정리 `triple_hgc_post_from_hgc_pre`에서 이
증명을 다룬다.
-/

theorem hanyPre_of_hanyPost {T : Trm → Hprop → Post → Prop} (discard : HanyPost T)
    (frame : ∀ t H F Q, T t H Q → T t (H ⋆ F) (fun v => Q v ⋆ F)) : HanyPre T :=
  fun t H H' Q run => discard t _ H' Q (frame t H H' Q run)

/-!
지금까지 쓴 트리플은 선형 논리를 이루므로 폐기 규칙을 만족하지 않는다. 반례로 셀이 하나 있는 힙에서 이미
값인 항을 평가해 보자. 평가한 뒤에도 셀은 그대로 남으므로 사후 조건 `hempty`는 성립하지 않는다.
-/

theorem triple_not_hanyPost : ¬ HanyPost triple := by
  intro discard
  have keep : triple (.val .unit) (0 ↦ₕ .unit) (fun _ => hempty ⋆ 0 ↦ₕ .unit) := by
    rw [hstar_hempty_l]
    exact triple_val .unit (fun _ => 0 ↦ₕ .unit)
  have lost := discard _ _ _ _ keep
  apply MotivatingExample.hsingle_not_himpl_hempty 0 .unit
  intro h hh
  cases lost h hh with
  | val holds => exact holds

/-!
### 버릴 수 있는 술어 지정하기

#### 인터페이스: `Affinity`와 `haffine`

앞에서 보았듯이, 특정한 힙 술어만 버릴 수 있도록 폐기 규칙의 적용 범위를 제한하면 유용하다. 이를 위해
`haffine`이라는 술어를 두고, 이를 만족하는 술어만 폐기 규칙으로 버릴 수 있게 한다. 따라서 두 폐기 규칙에
전제가 하나씩 더 필요하다. 힙 술어 `H'`를 버리려면 명제 `haffine H'`가 성립해야 한다.

```lean
haffine H' → triple t H (fun v => Q v ⋆ H') → triple t H Q
haffine H' → triple t H Q → triple t (H ⋆ H') Q
```

`haffine`은 힙 자체에 대한 술어 `heapAffine`으로 정의한다. `heapAffine h`는 프로그램 논리에서 힙 조각 `h`를
더는 추적하지 않아도 된다는 뜻이다. 어떤 힙이나 힙 술어를 아핀으로 취급할지는 프로그램 논리 설계자가 목적에
맞게 정한다.

`heapAffine`에는 두 가지 성질만 가정한다. 빈 힙에서 성립하고, 서로 겹치지 않는 두 힙을 합쳐도 보존된다.
Lean에서는 이 술어와 두 가정을 구조체 하나에 모은다. 뒤따르는 정의와 정리는 모두 `A : Affinity`를 인자로
받으므로 어떤 선택에도 성립하고, 공리는 필요 없다.
-/

structure Affinity where
  heapAffine : Heap → Prop
  emptyAffine : heapAffine empty
  unionAffine : ∀ {a b}, disjoint a b → heapAffine a → heapAffine b → heapAffine (union a b)

/-!
뒤에서는 양 극단의 사례를 살펴본다. 한쪽에서는 모든 술어가 아핀이어서 자유롭게 버릴 수 있다. 다른 쪽에서는
앞서 다룬 논리처럼 모든 술어가 선형이어서, 빈 힙만 나타내는 술어를 빼면 어느 것도 마음대로 버릴 수 없다.
-/

/-!
#### `haffine`의 정의와 성질

`haffine A P`는 `P`가 아핀 힙 술어라는 뜻이다. 힙 술어가 아핀일 필요충분조건은 그 술어를 만족하는 힙이 모두
아핀이라는 것이다.
-/

def haffine (A : Affinity) (P : Hprop) := ∀ h, P h → A.heapAffine h

/-!
`haffine`은 분리 논리의 각 연산자와 자연스럽게 어우러진다. 아핀 힙 술어를 조합해 다시 아핀 힙 술어를 만들 수
있다. 구체적으로는 다음과 같다.

  - 빈 힙을 나타내는 `hempty`와 `hpure p`는 언제든 버릴 수 있다.
  - `P`와 `Q`를 모두 버릴 수 있으면 `P ⋆ Q`도 버릴 수 있다.
  - 모든 `x`에 대해 `J x`를 버릴 수 있으면 `hexists J`를 버릴 수 있다.
  - 적어도 하나의 `x`에 대해 `J x`를 버릴 수 있으면 `hforall J`를 버릴 수 있다.
-/

theorem haffine_hempty (A : Affinity) : haffine A hempty :=
  fun _ he => he.symm ▸ A.emptyAffine

theorem haffine_hpure (A : Affinity) (p : Prop) : haffine A (hpure p) :=
  fun h hp => haffine_hempty A h hp.2

theorem haffine_hstar {A : Affinity} {P Q : Hprop} (hp : haffine A P) (hq : haffine A Q) :
    haffine A (hstar P Q) := by
  rintro _ ⟨a, b, d, pa, qb, rfl⟩
  exact A.unionAffine d (hp a pa) (hq b qb)

/-!
존재 한정자를 살펴보자. 힙 `h`가 `hexists J`를 만족하면, `h`가 `J x`를 만족하게 하는 값 `x`가 존재한다.
그러나 그 `x`가 무엇인지는 모른다. 따라서 `hexists J`를 버리려면 가능한 모든 `x`에 대해 `J x`를 버릴 수
있어야 한다.
-/

theorem haffine_hexists {A : Affinity} {J : α → Hprop} (ha : ∀ x, haffine A (J x)) :
    haffine A (hexists J) := by
  rintro h ⟨x, hx⟩
  exact ha x h hx

/-!
전칭 한정자는 사정이 다르다. 힙 `h`가 `hforall J`를 만족한다고 하고, 값 `x`를 하나 고른다. 그러면 `h`는
`J x`도 만족한다. 따라서 `J x`를 버릴 수 있으면, 이보다 강한 술어 `hforall J`도 버릴 수 있다.
-/

theorem haffine_hforall {A : Affinity} {J : α → Hprop} (x : α) (ha : haffine A (J x)) :
    haffine A (hforall J) := fun h hh => ha h (hh x)

theorem haffine_hforall' {A : Affinity} {J : α → Hprop} (one : ∃ x, haffine A (J x)) :
    haffine A (hforall J) := one.elim fun x hx => haffine_hforall x hx

/-!
이 규칙들을 쓰려면 `haffine A (J x)`가 성립하는 값 `x`가 적어도 하나 있음을 보여야 한다. 실제로는 특정한
`x`를 골라 그 성질을 증명하기보다, 어떤 `x`를 골라도 `J x`가 아핀임을 보이는 편이 편리하다. `x`의 타입에
값이 하나라도 있으면 이것으로 충분하며, Lean의 타입 클래스 `Inhabited`가 그 조건을 나타낸다. 실제 사용에서
`hforall`은 값이 존재하는 타입을 대상으로 하므로 부담스러운 제한은 아니다. 빈 타입에서는 `hforall J`가 모든
힙에서 성립하므로, 모든 힙이 아핀일 때만 아핀이다. 이에 해당하는 보조정리 `haffine_hforall_inhabited`는 그
가정을 편리하게 쓰는 방법과 함께 선택 학습 절에 나온다.

`haffine`에는 또 한 가지 유용한 성질이 있다. `haffine A (hpure p ⋆ P)`를 증명하려면 `p`가 참이라는 가정 아래
`haffine A P`를 보이면 충분하다. 이를 명제로 쓰면 다음과 같다.
-/

theorem haffine_hstar_hpure_l {A : Affinity} {p : Prop} {P : Hprop} (aff : p → haffine A P) :
    haffine A (hstar (hpure p) P) := by
  intro h hh
  obtain ⟨proof, holds⟩ := (hstar_pure_l _ _ _).mp hh
  exact aff proof h holds

/-!
### 아핀 최상위 힙 술어 `hgc`

#### 아핀 최상위 술어의 정의

힙 술어를 버려도 된다는 사실을 표현하기 위해 ‘아핀 최상위 술어’를 도입한다. 이를 쓰면 폐기 규칙을 더 간결하고
쓰기 쉬운 형태로 정리할 수 있다. 이름은 `hgc`이고, 글에서는 흔히 `\GC`라고 쓴다. `hgc A`는 모든 아핀 힙에서
성립한다.

‘아핀 최상위’라는 이름을 붙인 이유는 ‘최상위’라고 부르는 표현 술어의 범위를 좁힌 것이기 때문이다. 최상위
술어는 모든 힙에서 성립한다. `fun h => True`로 정의할 수도 있고, 이와 동치인
`hexists fun P : Hprop => P`로 정의할 수도 있다. 두 번째 형태를 `htop`이라고 부르자. 최상위 술어의 특징은
모든 힙 술어가 이를 함의한다는 점이다.
-/

def htop : Hprop := hexists fun P : Hprop => P

theorem himpl_htop_r (P : Hprop) : P ⊢ₕ htop := fun _ hp => ⟨P, hp⟩

theorem htop_eq : htop = fun _ => True :=
  himpl_antisymm (fun _ _ => trivial) (himpl_htop_r _)

/-!
아핀 최상위 술어 `hgc A`도 같은 방식으로 정의한다. 어떤 아핀 힙 술어가 그 힙에서 성립한다는 뜻이다.
-/

def hgc (A : Affinity) (h : Heap) := ∃ P : Hprop, haffine A P ∧ P h

/-!
분리 논리의 연산자로 쓰면 이 정의는 `hexists fun P => hpure (haffine A P) ⋆ P`가 된다.
-/

theorem hgc_eq_hexists (A : Affinity) : hgc A = hexists fun P => hpure (haffine A P) ⋆ P := by
  funext h
  exact propext (exists_congr fun P => (hstar_pure_l _ _ _).symm)

/-!
다음 도입 보조정리는 `h`가 `A.heapAffine`을 만족하면 `hgc A h`가 성립한다는 뜻이다. 제거 보조정리는 그 역을
말한다.
-/

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (hgc_intro)

모든 아핀 힙에서 아핀 최상위 술어가 성립함을 증명하라. 해답이 들어 있다.
-/

theorem hgc_intro {A : Affinity} {h : Heap} (hh : A.heapAffine h) : hgc A h :=
  ⟨A.heapAffine, fun _ ha => ha, hh⟩

/-!
#### 연습문제: 별 2개, 표준, 선택 (hgc_inv)

`heapAffine`으로 표현한 `hgc`의 제거 보조정리를 증명하라. 해답이 들어 있다.
-/

theorem hgc_inv {A : Affinity} {h : Heap} (hh : hgc A h) : A.heapAffine h :=
  hh.elim fun _ ⟨aff, holds⟩ => aff h holds

/-!
도입 규칙과 제거 규칙을 합치면 `hgc A`를 `A.heapAffine`으로 정의해도 동치임을 알 수 있다. 보조정리
`haffine_equiv`는 이에 맞추어 `haffine`을 다시 표현한다. 힙 술어가 아핀일 필요충분조건은 `hgc A`를 함의하는
것이다.
-/

theorem hgc_eq_heapAffine (A : Affinity) : hgc A = A.heapAffine := by
  funext h
  apply propext
  exact ⟨fun ⟨P, ha, hp⟩ => ha h hp, fun hh => ⟨A.heapAffine, fun _ p => p, hh⟩⟩

theorem haffine_equiv (A : Affinity) (P : Hprop) : haffine A P ↔ himpl P (hgc A) := by
  rw [hgc_eq_heapAffine]
  rfl

/-!
#### 아핀 최상위 술어의 성질

힙 술어 `hgc A` 자체가 `haffine A`를 만족한다.
-/

theorem haffine_hgc (A : Affinity) : haffine A (hgc A) := fun _ => hgc_inv

/-!
`hgc`의 기본 성질 가운데 하나는 분리곱으로 결합한 두 `hgc A`를 하나로 합칠 수 있다는 것이다. 이 성질은
건전성을 증명할 때 쓰인다. 한 방향에서는 아핀 힙 두 개의 합집합이 아핀이라는 사실을 쓰고, 다른 방향에서는
빈 힙을 떼어 낸다.
-/

theorem hstar_hgc_hgc (A : Affinity) : hstar (hgc A) (hgc A) = hgc A := by
  apply himpl_antisymm
  · exact fun h hp => hgc_intro (haffine_hstar (haffine_hgc A) (haffine_hgc A) h hp)
  · intro h hg
    exact ⟨empty, h, empty_disjoint h, hgc_intro A.emptyAffine, hg, (union_empty_l h).symm⟩

/-!
`hgc`는 아핀 힙 술어를 ‘흡수’할 수 있다. 다음 보조정리는 `P`가 아핀이면 `P`가 `hgc A`를 함의한다고 진술한다.
특히 빈 힙 술어는 `hgc A`를 함의한다.
-/

theorem himpl_hgc_r {A : Affinity} {P : Hprop} (hp : haffine A P) : himpl P (hgc A) :=
  (haffine_equiv A P).mp hp

theorem hempty_himpl_hgc (A : Affinity) : himpl hempty (hgc A) :=
  fun h he => hgc_intro (haffine_hempty A h he)

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (himpl_hgc_absorb)

`haffine A`를 만족하는 임의의 `P`에 대해 `hgc A ⋆ P`가 `hgc A`를 함의함을 보여라.
-/

theorem himpl_hgc_absorb_r {A : Affinity} {P : Hprop} (hp : haffine A P) :
    himpl (hstar (hgc A) P) (hgc A) := by
  sorry

/-!
`hgc A`를 쓰면 버릴 수 있는 술어를 제한하는 사후 조건의 폐기 규칙을 다음과 같이 다시 쓸 수 있다.

```lean
triple t H (fun v => Q v ⋆ hgc A) → triple t H Q
```

이 규칙은 더 간결하다. 또한 규칙을 적용하는 시점에 버릴 힙 조각을 술어 `H'`로 지정할 필요가 없다. 나중에
`himpl_hgc_r`로 `H' ⊢ₕ hgc A` 꼴의 함의를 증명하면서 어떤 조각을 버릴지 정하면 된다.
-/

/-!
### `Affinity`를 구체화한 예

#### 모든 술어가 아핀인 논리

모든 술어가 아핀인 논리를 만들려면 `heapAffine`이 모든 힙에서 성립하도록 정의한다. 빈 힙과 힙의 합집합에
대해 요구되는 성질을 만족한다는 것은 바로 확인할 수 있다. 이렇게 정의하면 모든 힙 술어가 `haffine`을
만족한다.
-/

def allHeaps : Affinity := ⟨fun _ => True, trivial, fun _ _ _ => trivial⟩

theorem haffine_allHeaps (P : Hprop) : haffine allHeaps P := fun _ _ => trivial

/-!
또한 아핀 최상위 술어는 최상위 술어와 같다.
-/

theorem hgc_eq_htop : hgc allHeaps = (fun _ => True) := hgc_eq_heapAffine _

/-!
#### 모든 술어가 선형인 논리

이번에는 `heapAffine`이 빈 힙에서만 성립하도록 정의해 모든 술어가 선형인 논리를 만든다. 이 정의 역시 필요한
성질을 만족한다는 것을 쉽게 확인할 수 있다.
-/

def emptyOnly : Affinity where
  heapAffine := hempty
  emptyAffine := rfl
  unionAffine := by
    rintro a b _ (rfl : a = empty) (rfl : b = empty)
    exact union_empty_l _

/-!
이렇게 정의하면 `haffine emptyOnly P`와 `P ⊢ₕ hempty`가 동치다. 즉 `P`를 만족하는 힙은 반드시 비어 있다.
사실 두 명제를 펼치면 같은 명제가 되므로 `Iff.rfl`로 증명된다. 이때 아핀 최상위 술어는 빈 힙 술어
`hempty`와 같다.
-/

theorem haffine_emptyOnly (P : Hprop) : haffine emptyOnly P ↔ P ⊢ₕ hempty := Iff.rfl

theorem hgc_eq_hempty : hgc emptyOnly = hempty := hgc_eq_heapAffine _

/-!
#### 두 극단의 사이

도입부에서 평범한 셀은 버려도 되지만 파일 핸들과 잠금은 버리면 안 되는 경우를 언급했다. 그런 논리의 작은
모형을 만들어 보자. 그런 자원을 나타내는 값을 표시하는 술어 `linear`가 주어졌다고 하자. 표시된 값이 든 셀이
하나도 없으면 그 힙은 아핀이다.
-/

def exceptLinear (linear : Val → Prop) : Affinity where
  heapAffine h := ∀ p v, h.get p = some v → ¬ linear v
  emptyAffine := fun _ _ no => nomatch no
  unionAffine := by
    intro a b _ ha hb p v found
    cases eq : a.get p with
    | none => exact hb p v (by simpa [union, mapUnion, eq] using found)
    | some w => exact ha p v (by simpa [union, mapUnion, eq] using found)

/-!
그러면 셀 하나는 거기에 든 값이 표시되어 있지 않을 때만 버릴 수 있다.
-/

theorem haffine_hsingle_exceptLinear (linear : Val → Prop) (p : Loc) (v : Val) :
    haffine (exceptLinear linear) (p ↦ₕ v) ↔ ¬ linear v := by
  constructor
  · intro aff
    exact aff _ rfl p v (by simp)
  · rintro ordinary h (rfl : h = single p v) q w found
    by_cases eq : p = q
    · subst q
      have same : v = w := by simpa using found
      exact same ▸ ordinary
    · exact absurd found (by simp [single, Ne.symm eq])

/-!
## 일부 술어만 아핀인 분리 논리의 정의

### 트리플의 정의 확장

이제 폐기 규칙을 쓸 수 있도록 분리 논리 트리플의 정의를 바꾸어 보자. 먼저 선형 논리를 나타내던 기존 트리플의
정의를 떠올려 보자.

```lean
def triple (t : Trm) (P : Hprop) (Q : Post) := ∀ s, P s → Eval s t Q
```

새 폐기 규칙 `triple_hgc_post`는 사후 조건에서 `hgc A`를 버릴 수 있다는 뜻이다. 이를 지원하려면 바탕이 되는
판단의 사후 조건에 다음과 같이 `hgc A`를 추가하면 된다.
-/

def tripleAffine (A : Affinity) (t : Trm) (P : Hprop) (Q : Post) :=
  triple t P (fun v => hstar (Q v) (hgc A))

/-!
얼마나 버릴 수 있는지는 매개변수 `A`가 정한다. `emptyOnly`를 쓰면 아무것도 버릴 수 없으므로 앞 장들의
트리플이 그대로 나온다.
-/

theorem tripleAffine_emptyOnly (t : Trm) (P : Hprop) (Q : Post) :
    tripleAffine emptyOnly t P Q ↔ triple t P Q := by
  unfold tripleAffine
  simp only [hgc_eq_hempty, hstar_hempty_r]

/-!
새 정의에 대해 다음 두 가지를 보인다.

  - 분리 논리의 기존 추론 규칙은 여전히 건전하다.
  - 새 폐기 규칙 `triple_hgc_post`, `triple_haffine_post`, `triple_haffine_pre`를 증명할 수 있다.

### 기존 규칙의 건전성

`hgc A`를 추가했으므로 분리 논리 규칙의 건전성 증명을 다시 살펴보자. `tripleAffine`은 `triple`로 정의했으므로
각 구조 규칙은 `LibSepReference`에 있는 같은 이름의 규칙을 확장한 사후 조건에 적용하면 나온다. 귀결
규칙에서는 함의 양변에 `hgc A`를 그대로 둔다.
-/

theorem triple_conseq {A : Affinity} {t : Trm} {P P' : Hprop} {Q Q' : Post}
    (run : tripleAffine A t P' Q') (pre : himpl P P') (post : qimpl Q' Q) : tripleAffine A t P Q :=
  LibSepReference.triple_conseq pre run (fun v => hstar_mono (post v) (himpl_refl _))

/-!
사후 조건 `Q`에 `F`를 더한 것이 아래 명제에 자주 나오므로 `framePost Q F`라는 이름을 붙인다. 프레임 규칙에서는
`Q`에 더한 두 술어 `F`와 `hgc A`의 순서를 바꾸어야 한다.
-/

def framePost (Q : Post) (F : Hprop) : Post := fun v => hstar (Q v) F

private theorem framePost_swap (Q : Post) (F G : Hprop) :
    framePost (framePost Q F) G = framePost (framePost Q G) F := by
  funext v
  simp only [framePost, hstar_assoc, hstar_comm F G]

theorem triple_frame {A : Affinity} {t : Trm} {P F : Hprop} {Q : Post}
    (run : tripleAffine A t P Q) : tripleAffine A t (hstar P F) (framePost Q F) := by
  change triple t (hstar P F) (framePost (framePost Q F) (hgc A))
  rw [framePost_swap]
  exact LibSepReference.triple_frame run

theorem triple_hpure {A : Affinity} {t : Trm} {P : Hprop} {Q : Post} {p : Prop}
    (run : p → tripleAffine A t P Q) : tripleAffine A t (hstar (hpure p) P) Q :=
  LibSepReference.triple_hpure t p P _ run

theorem triple_hexists {A : Affinity} {t : Trm} {J : α → Hprop} {Q : Post}
    (run : ∀ x, tripleAffine A t (J x) Q) : tripleAffine A t (hexists J) Q :=
  LibSepReference.triple_hexists t J _ run

/-!
### 폐기 규칙의 건전성

폐기 규칙 `triple_hgc_post`의 건전성을 보이자.
-/

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (triple_hgc_post)

사후 조건에 `hgc A`가 들어간 새 트리플의 정의를 사용해 `triple_hgc_post`를 증명하라. 힌트: `hstar_hgc_hgc`를
이용하라. 바로 뒤에 나오는 순차 실행 규칙의 증명이 이 보조정리를 쓰므로 해답을 넣어 두었다.
-/

theorem triple_hgc_post {A : Affinity} {t : Trm} {P : Hprop} {Q : Post}
    (ht : tripleAffine A t P (fun v => hstar (Q v) (hgc A))) : tripleAffine A t P Q := by
  intro h hp
  apply eval_conseq (ht h hp)
  intro v
  change himpl (hstar (hstar (Q v) (hgc A)) (hgc A)) (hstar (Q v) (hgc A))
  rw [hstar_assoc, hstar_hgc_hgc]
  exact himpl_refl _

/-!
항에 대한 추론 규칙도 새 정의에 맞춰야 한다. 대표적인 예로 순차 실행의 증명 규칙을 살펴보자. 증명 구조는
`Rules` 장의 `triple_seq`와 같다. 달라지는 점은 `t`에서 남은 `hgc A`와 `u`에서 남은 `hgc A`를 합쳐야 한다는
것이다. `u`를 평가하는 동안 앞의 것을 프레임으로 둔 다음 `triple_hgc_post`로 둘을 합친다. 결국
`hstar_hgc_hgc`를 쓰는 셈이다.
-/

theorem triple_seq {A : Affinity} {t u : Trm} {P I : Hprop} {Q : Post}
    (first : tripleAffine A t P (fun _ => I)) (second : tripleAffine A u I Q) :
    tripleAffine A (.seq t u) P Q := by
  intro s hp
  apply Eval.seq (first s hp)
  intro _ h hh
  exact triple_hgc_post (triple_frame (F := hgc A) second) h hh

/-!
#### 연습문제: 별 1개, 표준, 특히 유용 (triple_haffine_post)

`triple_hgc_post`에서 `triple_haffine_post`를 유도하라. 힌트: `F ⊢ₕ hgc A`를 보장하는 `himpl_hgc_r`를
이용하라.
-/

theorem triple_haffine_post {A : Affinity} {t : Trm} {P F : Hprop} {Q : Post}
    (aff : haffine A F) (run : tripleAffine A t P (framePost Q F)) : tripleAffine A t P Q := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (triple_hgc_post_from_triple_haffine_post)

반대로 `triple_haffine_post`에서 `triple_hgc_post`를 유도하라.
-/

theorem triple_hgc_post_from_triple_haffine_post {A : Affinity} {t : Trm} {P : Hprop} {Q : Post}
    (run : tripleAffine A t P (framePost Q (hgc A))) : tripleAffine A t P Q := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (triple_haffine_pre)

`triple_hgc_post`에서 `triple_haffine_pre`를 유도하라. 힌트: 프레임 규칙을 이용하고, `triple_hgc_post`를 직접
적용하거나 그 따름정리 `triple_haffine_post`를 써라.
-/

theorem triple_haffine_pre {A : Affinity} {t : Trm} {P F : Hprop} {Q : Post}
    (aff : haffine A F) (run : tripleAffine A t P Q) : tripleAffine A t (hstar P F) Q := by
  sorry

/-!
### 구조 규칙 결합하기

#### 연습문제: 별 2개, 표준, 선택 (triple_conseq_frame_hgc)

`triple_conseq_frame`에 폐기 규칙을 결합한 `triple_conseq_frame_hgc`를 증명하라. 이 규칙에서는
`qimpl (framePost R F) Q`를 `qimpl (framePost R F) (framePost Q (hgc A))`로 바꾼다.
-/

theorem triple_conseq_frame_hgc {A : Affinity} {t : Trm} {P F H : Hprop} {R Q : Post}
    (run : tripleAffine A t P R) (pre : himpl H (hstar P F))
    (post : qimpl (framePost R F) (framePost Q (hgc A))) : tripleAffine A t H Q := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (triple_ramified_frame_hgc)

분기 프레임 규칙을 폐기 규칙까지 포함하도록 일반화한 다음 명제를 증명하라. 힌트: `Wand` 장의
`triple_ramified_frame` 증명을 참고하라.
-/

theorem triple_ramified_frame_hgc {A : Affinity} {t : Trm} {P H : Hprop} {R Q : Post}
    (run : tripleAffine A t P R) (pre : himpl H (hstar P (qwand R (framePost Q (hgc A))))) :
    tripleAffine A t H Q := by
  sorry

/-!
## 더 알아보기

### 최약 사전 조건으로 표현한 폐기 규칙

#### 일부 술어만 아핀인 분리 논리에서 최약 사전 조건의 정의

`WPsem`에서는 `Eval h t Q`가 성립할 때 `h`에서 성립하는 힙 술어로 `wp t Q`를 정의했다. 아핀 힙을 다루기 위해
여기서도 사후 조건에 `hgc A`를 추가한다.
-/

def wpAffine (A : Affinity) (t : Trm) (Q : Post) : Hprop :=
  fun h => Eval h t (fun v => hstar (Q v) (hgc A))

/-!
두 정의를 모두 `hgc A`로 확장해도 최약 사전 조건을 특징짓는 동치는 그대로 성립한다.
-/

theorem wp_equiv (A : Affinity) (t : Trm) (P : Hprop) (Q : Post) :
    himpl P (wpAffine A t Q) ↔ tripleAffine A t P Q := Iff.rfl

/-!
구조적 추론 규칙도 그대로 성립한다.
-/

theorem wp_conseq {A : Affinity} (t : Trm) {P Q : Post} (post : qimpl P Q) :
    himpl (wpAffine A t P) (wpAffine A t Q) :=
  fun _ run => eval_conseq run (fun v => hstar_mono (post v) (himpl_refl _))

theorem wp_frame (A : Affinity) (t : Trm) (H : Hprop) (Q : Post) :
    himpl (hstar (wpAffine A t Q) H) (wpAffine A t (framePost Q H)) :=
  triple_frame (show tripleAffine A t (wpAffine A t Q) Q from fun _ run => run)

/-!
폐기 규칙 `triple_hgc_post`를 최약 사전 조건으로 표현하면 `wpAffine A t (framePost Q (hgc A))`에서
`wpAffine A t Q`로 가는 함의가 된다.
-/

/-!
#### 연습문제: 별 1개, 표준, 선택 (wp_hgc_post)
-/

theorem wp_hgc_post (A : Affinity) (t : Trm) (Q : Post) :
    himpl (wpAffine A t (framePost Q (hgc A))) (wpAffine A t Q) := by
  sorry

/-!
다음 보조정리 `wp_haffine_pre`는 `triple_haffine_pre`를 최약 사전 조건으로 표현한 것이다.
-/

/-!
#### 연습문제: 별 3개, 표준, 선택 (wp_haffine_pre)

`wp_haffine_pre`를 증명하라. 힌트: `eval_conseq`와 `wp_frame`에 더해 `himpl_hgc_r`와 `hstar_hgc_hgc`를 쓰는
방법이 있다.
-/

theorem wp_haffine_pre {A : Affinity} (t : Trm) {H : Hprop} (Q : Post) (aff : haffine A H) :
    himpl (hstar (wpAffine A t Q) H) (wpAffine A t Q) := by
  sorry

/-!
최약 사전 조건으로 표현한 분기 프레임 규칙에 `hgc A`를 추가하면 폐기 규칙을 비롯한 분리 논리의 구조적 성질을
모두 하나의 규칙으로 나타낼 수 있다.
-/

/-!
#### 연습문제: 별 3개, 표준, 선택 (wp_ramified)

`hgc A`를 지원하는 `wp_ramified`를 증명하라.
-/

theorem wp_ramified (A : Affinity) (t : Trm) (R Q : Post) :
    himpl (hstar (wpAffine A t R) (qwand R (framePost Q (hgc A)))) (wpAffine A t Q) := by
  sorry

/-!
#### 증명에서 폐기 규칙 활용하기

실제 프로그램을 검증할 때 더는 필요하지 않은 힙 술어를 버리는 방법은 두 가지다.

  - `triple_haffine_pre`로 현재 상태, 즉 사전 조건에서 특정 술어를 제거한다.
  - `triple_hgc_post`로 현재 사후 조건에 `hgc A`를 추가한다. 그러면 마지막 상태가 사후 조건을 만족함을 보이는
    함의에서 남은 술어를 버릴 수 있다.

현재 상태에서 술어를 바로 제거해야 하는 경우는 없다. 폐기 규칙의 적용을 추론의 마지막 단계까지 미뤄도 된다.

함수를 증명하기도 전에 본문의 마지막 줄에서 술어를 버려야 할지를 미리 판단하기는 번거롭다. 모든 함수의
증명을 시작할 때 일괄적으로 `triple_hgc_post`를 적용하면 된다. 이 규칙은 함수의 사후 조건에 `hgc A`를
추가한다. 본문의 증명이 끝났을 때 남은 자원이 있으면 이 술어가 흡수하고, 남은 자원이 없으면 보조정리
`hempty_himpl_hgc`로 처리한다.

이 방법을 구현하려면 특성 공식을 계산해 검증을 시작하는 전술 `xwp`에 이 규칙을 넣으면 된다. `xwp`의 바탕이
되는 보조정리는 `WPsound` 장 끝에서 증명한 `triple_app_fun_from_wpgen`이다.

```lean
himpl H (wpgen [(x,v)] t Q) → triple (.app (.val (.fn x t)) (.val v)) H Q
```

일반화한 진술에서는 다음과 같이 사후 조건 `Q`를 `framePost Q (hgc A)`로 확장한다. `tripleAffine`의 정의에 이미
`hgc A`가 들어 있으므로 증명은 바로 끝난다.
-/

theorem xwp_lemma' {A : Affinity} {x : String} {v : Val} {body : Trm} {H : Hprop} {Q : Post}
    (pre : himpl H (WPgen.wpgen [(x,v)] body (framePost Q (hgc A)))) :
    tripleAffine A (.app (.val (.fn x body)) (.val v)) H Q :=
  WPsound.triple_app_fun_from_wpgen pre

/-!
`WPgen` 장의 `xwp` 전술에 보조정리 `xwp_lemma'`를 쓰는 규칙을 추가한다. x 계열 전술과 마찬가지로 이 규칙도
`scoped`다.
-/

open WPgen.XTactics

scoped macro_rules
  | `(tactic| xwp) => `(tactic| (
      intros
      refine xwp_lemma' ?_
      simp only [WPgen.wpgen, WPgen.wpgenVar, WPgen.isubst, WPgen.lookup, WPgen.rem,
        String.reduceEq, reduceIte]))

/-!
#### 아핀 분리 논리에서의 증명 예제

어떤 술어든 버릴 수 있는 아핀 논리에서 앞서 본 `succ_using_incr`를 다시 살펴보자. 간단한 방법은 남은 참조 셀을
언급하는 기존 명세에서 출발해 그 셀을 `hgc allHeaps`에 흡수하는 것이다.
-/

namespace MotivatingExample

theorem triple_succ_using_incr_affine (n : Int) :
    tripleAffine allHeaps (.app (.val succ_using_incr) (.val (.int n))) hempty
      (fun r => hpure (r = .int (n+1))) := by
  intro s hs
  apply eval_conseq (triple_succ_using_incr n s hs)
  intro r
  exact hstar_mono (himpl_refl _) (himpl_hgc_r (A := allHeaps) (fun _ _ => trivial))

/-!
x 계열 전술로 프로그램을 직접 검증할 수도 있다. 먼저 `incr`의 명세가 필요하다. 이 함수는 쓰레기를 남기지
않으므로 보통의 선형 트리플로 명세한다.
-/

theorem triple_incr (p : Loc) (n : Int) :
    triple (.app (.val incr) (.val (.loc p))) (p ↦ₕ .int n) (fun _ => p ↦ₕ .int (n+1)) := by
  rintro _ rfl
  exact run_incr p n

/-!
아래 증명에서 `xwp`를 호출하면 사후 조건에 `hgc allHeaps`가 생긴다. 마지막 `xapp` 다음의 목표는
`p ↦ₕ .int (n + 1) ⊢ₕ framePost (fun r => hpure (r = .int (n + 1))) (hgc allHeaps) (.int (n + 1))`이다. 이제
결과값에 관한 등식을 증명하고 남은 참조 셀을 흡수하면 된다.
-/

theorem triple_succ_using_incr_affine' (n : Int) :
    tripleAffine allHeaps (.app (.val succ_using_incr) (.val (.int n))) hempty
      (fun r => hpure (r = .int (n+1))) := by
  xwp
  xapp
  intro p
  xapp (triple_incr p n)
  xapp
  intro s hs
  apply (hstar_pure_l _ _ _).mpr
  constructor
  · rfl
  · exact himpl_hgc_r (haffine_allHeaps _) s hs

end MotivatingExample

/-!
위 증명의 마지막 몇 줄을 자동화하는 방법은 뒤에서 살펴본다.
-/

/-!
### `mkstruct`의 정의 확장

`wpgen`과 x 계열 전술 구현에 쓰이는 `mkstruct`의 정의를 떠올려 보자.

```lean
def mkstruct (F : Formula) : Formula := fun Q =>
  hexists (fun R => hstar (F R) (qwand R Q))
```

`mkstruct`에 `hgc A`를 하나 추가하면 귀결 규칙과 프레임 규칙뿐 아니라 폐기 규칙까지 다룰 수 있다. 기존
`mkstruct`를 사후 조건 `framePost Q (hgc A)`에 적용하면 된다.
-/

def mkstruct (A : Affinity) (F : WPgen.Formula) : WPgen.Formula :=
  fun Q => WPgen.mkstruct F (framePost Q (hgc A))

/-!
기존 정의를 펼치면 추가한 술어의 위치가 드러난다.
-/

theorem mkstruct_eq (A : Affinity) (F : WPgen.Formula) :
    mkstruct A F = fun Q => hexists fun R : Post => F R ⋆ qwand R (fun v => Q v ⋆ hgc A) := rfl

/-!
새 `mkstruct` 정의가 최약 사전 조건으로 표현한 폐기 규칙을 만족함을 증명해 보자. 이 규칙은 `wp_hgc_post`와
비슷한 형태다.
-/

theorem mkstruct_hgc (A : Affinity) (F : WPgen.Formula) (Q : Post) :
    himpl (mkstruct A F (framePost Q (hgc A))) (mkstruct A F Q) := by
  have collapse : framePost (framePost Q (hgc A)) (hgc A) = framePost Q (hgc A) := by
    funext v
    simp only [framePost, hstar_assoc, hstar_hgc_hgc]
  simp only [mkstruct, collapse]
  exact himpl_refl _

/-!
이어서 새 `mkstruct`가 원래 요구했던 제거, 귀결, 프레임, 단조성의 네 성질도 여전히 만족함을 증명하자. 제거
성질에서는 `hgc A`가 빈 힙을 흡수한다.
-/

theorem mkstruct_erase (A : Affinity) (F : WPgen.Formula) (Q : Post) : himpl (F Q) (mkstruct A F Q) := by
  refine himpl_trans (WPgen.mkstruct_erase F Q) (WPgen.mkstruct_conseq F ?_)
  intro v h q
  exact ⟨h,empty,disjoint_empty h,q,hempty_himpl_hgc A empty rfl,(union_empty_r h).symm⟩

theorem mkstruct_conseq (A : Affinity) (F : WPgen.Formula) {P Q : Post} (post : qimpl P Q) :
    himpl (mkstruct A F P) (mkstruct A F Q) :=
  WPgen.mkstruct_conseq F (fun v => hstar_mono (post v) (himpl_refl _))

theorem mkstruct_frame (A : Affinity) (F : WPgen.Formula) (H : Hprop) (Q : Post) :
    himpl (hstar (mkstruct A F Q) H) (mkstruct A F (framePost Q H)) := by
  unfold mkstruct
  rw [framePost_swap Q H (hgc A)]
  exact WPgen.mkstruct_frame _ _ _

theorem mkstruct_monotone (A : Affinity) {F G : WPgen.Formula} (imp : ∀ Q, himpl (F Q) (G Q)) (Q : Post) :
    himpl (mkstruct A F Q) (mkstruct A G Q) := WPgen.mkstruct_monotone imp _

/-!
#### 연습문제: 별 2개, 표준, 선택 (mkstruct_haffine_post)

사후 조건에서 아핀인 부분을 버리는 `triple_haffine_post`를 `mkstruct`에 맞게 바꾼 명제를 증명하라.
-/

theorem mkstruct_haffine_post {A : Affinity} {H : Hprop} (Q : Post) (F : WPgen.Formula)
    (aff : haffine A H) : himpl (mkstruct A F (framePost Q H)) (mkstruct A F Q) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (mkstruct_haffine_pre)

사전 조건에서 아핀인 부분을 버리는 `triple_haffine_pre`를 `mkstruct`에 맞게 바꾼 명제를 증명하라.
-/

theorem mkstruct_haffine_pre {A : Affinity} {H : Hprop} (Q : Post) (F : WPgen.Formula)
    (aff : haffine A H) : himpl (hstar (mkstruct A F Q) H) (mkstruct A F Q) := by
  sorry

/-!
### `haffine` 전술과 `hgc`로 가는 함의

`slf_xaffine` 전술은 `haffine A H` 꼴의 목표에 적용한다. `haffine`의 분배 규칙과 문맥의 가정을 써서 목표를
증명하며, 규칙의 전제에 대해서는 자신을 다시 호출한다.
-/

syntax "slf_xaffine" : tactic
macro_rules
  | `(tactic| slf_xaffine) =>
    `(tactic| first | assumption | apply haffine_hgc | apply haffine_hpure | apply haffine_hempty | (apply haffine_hstar <;> slf_xaffine) | (apply haffine_hexists; intro x; slf_xaffine))

example {A : Affinity} (P : Hprop) (aff : haffine A P) :
    haffine A (P ⋆ hgc A ⋆ hexists fun x : Int => hpure (x = 0) ⋆ P) := by
  slf_xaffine

/-!
이 전술은 목표를 완전히 증명하거나, 실패하면서 목표를 그대로 둔다. 다음 예에서는 `haffine A H₂`의 증명을 찾지
못하므로 실패한다. 무엇이 부족한지 보려면 규칙을 직접 적용하면 된다.
-/

example {A : Affinity} (H₁ H₂ H₃ : Hprop) (h₁ : haffine A H₁) (h₃ : haffine A H₃)
    (side : 0 < 1 → haffine A H₂) : haffine A (H₁ ⋆ H₂ ⋆ H₃) := by
  fail_if_success slf_xaffine
  refine haffine_hstar h₁ (haffine_hstar ?_ h₃)
  -- 이제 목표는 `haffine A H₂`다
  exact side (by decide)

/-!
구체적인 분리 논리를 정하면 `haffine`에 대해 더 많은 사실을 알 수 있다. x 계열 전술에서처럼 규칙을 추가해
이런 사실을 등록할 수 있다. `allHeaps`로 정한 논리에서는 모든 힙 술어가 아핀이다.
-/

scoped macro_rules
  | `(tactic| slf_xaffine) => `(tactic| exact haffine_allHeaps _)

example (H₁ H₂ : Hprop) : haffine allHeaps (H₁ ⋆ H₂) := by
  slf_xaffine

/-!
이제 오른쪽에 `hgc A`가 있는 함의, 예를 들어 `P ⋆ Q ⊢ₕ Q ⋆ hgc A`를 살펴보자. `Q`를 소거하면
`P ⊢ₕ hgc A`가 남고, `himpl_hgc_r`는 이를 `haffine A P`로 바꾼다. 다음 보조정리는 이 과정을 직접 밟는다.
-/

theorem xsimpl_xaffine_demo {A : Affinity} (P Q : Hprop) (aff : haffine A P) :
    himpl (hstar P Q) (hstar Q (hgc A)) := by
  rw [hstar_comm P Q]
  exact hstar_mono (himpl_refl Q) (himpl_hgc_r aff)

/-!
일반적으로는 왼쪽을 남길 부분과 나머지로 나누고, 나머지가 아핀인지 확인한다. 작은 전술 `xsimpl_hgc`는
`H ⊢ₕ keep ⋆ hgc A` 꼴의 목표에서 이 일을 한다. 나머지는 `xapp`이 프레임을 찾을 때 쓰는 전술
`xframe_find`로 찾는다. 나머지가 아핀임을 `slf_xaffine`이 증명하지 못하면 그 부가 조건을 사용자에게 남긴다.

남길 부분이 `rfl`이나 가정으로 증명되는 순수 명제라면 이 전술이 그 명제를 증명한다. 이때는 왼쪽 전체가
아핀이어야 한다.
-/

theorem xsimpl_hgc_lemma {A : Affinity} {H keep rest : Hprop} (parts : H ⊢ₕ keep ⋆ rest)
    (aff : haffine A rest) : H ⊢ₕ keep ⋆ hgc A :=
  himpl_trans parts (hstar_mono (himpl_refl _) (himpl_hgc_r aff))

theorem xsimpl_hgc_pure_lemma {A : Affinity} {H : Hprop} {p : Prop} (fact : p)
    (aff : haffine A H) : H ⊢ₕ hpure p ⋆ hgc A :=
  fun s hs => (hstar_pure_l _ _ _).mpr ⟨fact, himpl_hgc_r aff s hs⟩

scoped macro "xsimpl_hgc" : tactic => `(tactic| (
  first
    | refine xsimpl_hgc_pure_lemma (by first | rfl | assumption) ?_
    | refine xsimpl_hgc_lemma (by xframe_find) ?_
  first | slf_xaffine | try simp only [hstar_hempty_r]))

example {A : Affinity} (P Q : Hprop) (aff : haffine A P) : P ⋆ Q ⊢ₕ Q ⋆ hgc A := by
  xsimpl_hgc

example {A : Affinity} (P Q : Hprop) (later : 0 < 1 → haffine A P) : P ⋆ Q ⊢ₕ Q ⋆ hgc A := by
  xsimpl_hgc
  -- 이제 목표는 `haffine A P`다
  exact later (by decide)

/-!
이 전술은 `succ_using_incr`에 관한 증명도 마무리한다.
-/

example (n : Int) :
    tripleAffine allHeaps (.app (.val MotivatingExample.succ_using_incr) (.val (.int n))) hempty
      (fun r => hpure (r = .int (n+1))) := by
  xwp
  xapp
  intro p
  xapp (MotivatingExample.triple_incr p n)
  xapp
  xsimpl_hgc

/-!
### 폐기 규칙을 적용하는 전술

이 절에서는 폐기 전술 `slf_xgc`, `slf_xgc_keep`, `slf_xgc_post`를 살펴본다. 이 전술들은 새 `mkstruct`의 폐기
성질 `mkstruct_hgc`를 이용하므로 `H ⊢ₕ mkstruct A F Q` 꼴의 목표에 적용한다. `WPgen` 장의 `wpgen`은 여전히 기존
`mkstruct`를 넣는다. 그 결과에 이 전술을 쓰려면 `mkstruct A`를 대신 넣고 건전성 증명을 다시 해야 한다. 이
파일에서는 거기까지 하지 않으며, 아래 예제는 임의의 공식 `F`를 다룬다.

`slf_xgc H₁`은 현재 상태를 나타내는 사전 조건에서 `H₁`을 제거한다. 정확히 말하면 현재 사전 조건 `H`를, `H`에서
`H₁`을 제거하고 남은 부분을 나타내는 술어 `H₂`로 바꾼다. 먼저 `xframe_find`로 함의 `H ⊢ₕ H₁ ⋆ H₂`를 증명하면서
`H₂`를 추론한다. 그다음 `H₁`이 아핀이라는 부가 조건에 `slf_xaffine`을 호출하고, 실패하면 이 조건을 사용자에게
남긴다.

`xgc_lemma`의 증명은 연습문제 `mkstruct_haffine_pre`에 의존한다.
-/

theorem xgc_lemma {A : Affinity} {drop keep H : Hprop} {F : WPgen.Formula} {Q : Post}
    (parts : himpl H (hstar drop keep)) (aff : haffine A drop)
    (run : himpl keep (mkstruct A F Q)) : himpl H (mkstruct A F Q) := by
  rw [hstar_comm drop keep] at parts
  exact himpl_trans parts (himpl_trans (hstar_mono run (himpl_refl _)) (mkstruct_haffine_pre Q F aff))

macro "slf_xgc" H:term : tactic =>
  `(tactic| (
    first
      | refine xgc_lemma (drop := $H) (by xframe_find) (by slf_xaffine) ?_
      | refine xgc_lemma (drop := $H) (by xframe_find) ?_ ?_
    try simp only [hstar_hempty_r]))

theorem xgc_demo {A : Affinity} (H₁ H₂ H₃ : Hprop) (F : WPgen.Formula) (Q : Post)
    (aff : haffine A H₂) (run : H₁ ⋆ H₃ ⊢ₕ mkstruct A F Q) :
    H₁ ⋆ H₂ ⋆ H₃ ⊢ₕ mkstruct A F Q := by
  slf_xgc H₂
  -- `H₂`가 사라졌고, 이제 목표는 `H₁ ⋆ H₃ ⊢ₕ mkstruct A F Q`다
  exact run

/-!
`slf_xgc_keep H`는 `slf_xgc`의 변형으로, 사전 조건에서 `H`만 남기고 나머지는 모두 버린다. 이 전술도
`xgc_lemma`를 쓰되 `drop` 대신 `keep`을 지정한다. `xframe_find`는 별표의 왼쪽 술어를 찾으므로
`hstar_comm_himpl`로 양쪽을 바꾼다.
-/

macro "slf_xgc_keep" H:term : tactic =>
  `(tactic| first
    | refine xgc_lemma (keep := $H)
        (himpl_trans (by xframe_find) (WPgen.hstar_comm_himpl $H _)) (by slf_xaffine) ?_
    | refine xgc_lemma (keep := $H)
        (himpl_trans (by xframe_find) (WPgen.hstar_comm_himpl $H _)) ?_ ?_)

example {A : Affinity} (H₁ H₂ H₃ : Hprop) (F : WPgen.Formula) (Q : Post)
    (h₁ : haffine A H₁) (h₃ : haffine A H₃) (run : H₂ ⊢ₕ mkstruct A F Q) :
    H₁ ⋆ H₂ ⋆ H₃ ⊢ₕ mkstruct A F Q := by
  slf_xgc_keep H₂
  exact run

/-!
`slf_xgc_post`는 사후 조건에 `hgc A`를 추가한다. 그러면 나중에 마지막 함의를 증명할 때 힙 술어를 버릴 수
있다.
-/

theorem xgc_post_lemma {A : Affinity} {H : Hprop} {Q : Post} {F : WPgen.Formula}
    (run : himpl H (mkstruct A F (framePost Q (hgc A)))) : himpl H (mkstruct A F Q) :=
  himpl_trans run (mkstruct_hgc _ _ _)

macro "slf_xgc_post" : tactic => `(tactic| apply xgc_post_lemma)

/-!
다음은 `slf_xgc_post`를 사용하는 예다.
-/

theorem xgc_keep_demo (H₁ H₂ H₃ : Hprop) (F : WPgen.Formula) (Q : Post)
    (_ : haffine allHeaps H₁) (_ : haffine allHeaps H₃)
    (run : himpl H₁ (mkstruct allHeaps F (framePost (framePost Q H₂) H₃))) :
    himpl H₁ (mkstruct allHeaps F Q) := by
  slf_xgc_post
  -- 이제 사후조건은 `framePost Q (hgc allHeaps)`다
  refine himpl_trans run ?_
  apply mkstruct_conseq
  intro v
  change (Q v ⋆ H₂) ⋆ H₃ ⊢ₕ Q v ⋆ hgc allHeaps
  rw [hstar_assoc]
  xsimpl_hgc

/-!
## 선택 학습

### 한정자에 대한 `haffine`의 분배 성질을 표현하는 다른 방법

보조정리 `haffine_hexists`와 `haffine_hforall`을 떠올려 보자. 둘 다 `∀ x, haffine A (J x)`를 가정으로 삼을 수
있는데, 이 가정을 더 간결하게 쓸 수 있다. 이를 위해 아핀성을 사후 조건으로, 더 일반적으로는 힙 술어를 내놓는
함수로 확장한다. `haffinePost A J`는 모든 `x`에 대해 `J x`가 `haffine A`를 만족한다는 뜻이다.
-/

def haffinePost (A : Affinity) (J : α → Hprop) := ∀ x, haffine A (J x)

/-!
그러면 두 규칙을 다음과 같이 쓸 수 있다. 전칭 한정자의 규칙에서 `default`는 타입 클래스 `Inhabited`가 제공하는
값이다.
-/

theorem haffine_hexists_post {A : Affinity} {J : α → Hprop} (aff : haffinePost A J) :
    haffine A (hexists J) := haffine_hexists aff

theorem haffine_hforall_inhabited {A : Affinity} [Inhabited α] {J : α → Hprop}
    (aff : haffinePost A J) : haffine A (hforall J) := haffine_hforall default (aff default)

/-!
이 보조정리를 쓰면 `slf_xaffine`이 전칭 한정자도 처리하게 만들 수 있다.
-/

scoped macro_rules
  | `(tactic| slf_xaffine) =>
    `(tactic| (apply haffine_hforall_inhabited; intro x; slf_xaffine))

example {A : Affinity} (P : Hprop) (aff : haffine A P) :
    haffine A (hforall fun x : Int => hpure (x = 0) ⋆ P) := by
  slf_xaffine

/-!
### 사전 조건의 규칙에서 사후 조건의 규칙 유도하기

앞서 프레임 규칙을 한 번 적용해 사후 조건의 폐기 규칙에서 사전 조건의 폐기 규칙을 유도했다. 반대로 사전
조건의 규칙에서 사후 조건의 규칙도 유도할 수 있지만 증명이 조금 더 복잡하다고 했다. 이제 그 증명을 살펴보자.

증명은 항 `t`와 `let x = t in x`의 동작이 같다는 점을 이용한다. `Rules` 장에서는 그 장의 정의에 대해 이 동치를
`eta_same_triples`라는 이름으로 다룬다. 사전 조건에서 술어를 버리는 규칙만으로 `t`의 사후 조건에서 술어를
버리려면, `t`를 `let x = t in x`로 바꾼다. 그러면 `t`의 평가를 마친 뒤 변수 `x`를 반환하기 전에 폐기 규칙을
적용할 수 있다.

결과는 임의의 판단 `T`에 대해 진술한다. 가정에는 논증에 쓰는 규칙만 둔다. 동치 `eta`, let 바인딩과 값의 규칙,
그리고 사전 조건의 폐기 규칙이다.
-/

theorem triple_hgc_post_from_hgc_pre (A : Affinity) (T : Trm → Hprop → Post → Prop)
    (eta : ∀ t x H Q, T t H Q ↔ T (.letIn x t (.var x)) H Q)
    (bindRule : ∀ x t u H (R Q : Post), T t H R →
      (∀ v, T (subst x v u) (R v) Q) → T (.letIn x t u) H Q)
    (valRule : ∀ v H Q, himpl H (Q v) → T (.val v) H Q)
    (discard : ∀ t H Q, T t H Q → T t (hstar H (hgc A)) Q)
    {t H Q} (run : T t H (framePost Q (hgc A))) : T t H Q := by
  apply (eta t "x" H Q).mpr
  apply bindRule _ _ _ _ _ _ run
  intro v
  change T (.val v) (hstar (Q v) (hgc A)) Q
  exact discard _ _ _ (valRule _ _ _ (himpl_refl _))

/-!
### 역사적 배경

분리 논리를 처음 제시한 연구에서는 메모리를 명시적으로 해제하는 프로그래밍 언어를 위한 선형 논리를 다뤘다.
이후 가비지 컬렉터를 갖춘 ML 계열 언어를 연구하면서 아핀 논리도 쓰이기 시작했다. 예를 들어 초기 Iris에서는
모든 힙 술어가 빈 힙 술어를 함의하는 아핀 함의를 제공했다. 후속 연구에서는 마음대로 버릴 수 없는 선형 자원도
표현하는 방법을 제시했다.

이 장에서는 `haffine`을 용도에 맞게 정의해 어떤 자원을 아핀으로, 어떤 자원을 선형으로 다룰지 정하는 분리
논리를 살펴봤다. 선형성을 이렇게 직접 제어하는 방법은 CFML을 대상으로 한
[Guéneau, Jourdan, Charguéraud, and Pottier 2019]의 연구에서 도입했다. 참고문헌은 `Bib` 장에 있다.
-/

end SLF.Affine
