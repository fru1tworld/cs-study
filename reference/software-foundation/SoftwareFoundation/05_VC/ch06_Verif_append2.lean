import SoftwareFoundation.«05_VC».ch05_Verif_append1

/-!
# 매직 완드와 부분 자료구조

원래 장은 VST의 분리 논리로 `ch05_Verif_append1.lean`의 C 함수 `append`를 다시 검증하되 리스트 구간을 다른
방식으로 표현한다. 이 판에서는 분리 논리에 해당하는 부분을 Lean으로 전개한다. 먼저 임의의 메모리에
대해, 이어서 앞 장의 연결 리스트에 대해 살펴본다. 정리들은 이 모델에 관한 것이며 C 프로그램을 검증하는
것은 아니다.
-/

namespace VC.Verif_append2

/-!
## 분리 함의

분리 논리에는 분리 함의(separating implication)라는 연산자도 있다. 보통 `-*`로 표기하며, 기호의 모양을
따서 흔히 ‘매직 완드(magic wand)’라고 부른다.

분리 논리에서 힙 조각(메모리의 일부분) `m`이 `P -* Q`를 만족한다는 것은 다음과 동치다. 임의의 힙 조각
`n`에 대해, `n`이 `m`과 겹치지 않고 `P`를 만족하면 `n`과 `m`을 합친 힙이 `Q`를 만족한다.

이를 Lean으로 정의하려면 메모리 조각들을 어떻게 결합하는지만 알면 된다. 다음 구조체가 그 방법을
기술한다. `join a b c`는 `a`와 `b`가 겹치지 않고 `c`가 둘을 합친 것이라는 뜻이다. 법칙들은 결합하는
순서가 상관없고, `empty`를 더해도 변화가 없으며, 세 조각을 다시 묶을 수 있음을 말한다.
-/

/-- 독립적으로 소유하는 자원 조각의 결합. 결합에 실패하는 경우도 관계로 표현한다. -/
structure ResourceAlgebra (H : Type) where
  empty : H
  join : H → H → H → Prop
  comm : ∀ {a b c}, join a b c → join b a c
  unit : ∀ {a b}, join empty a b ↔ a = b
  assoc : ∀ {a b ab c total}, join a b ab → join ab c total →
    ∃ bc, join b c bc ∧ join a bc total

namespace ResourceAlgebra

variable {H : Type} (A : ResourceAlgebra H)

/-!
단언은 `H` 위의 술어다. `entails P Q`는 단언 사이의 함의로, `P`를 만족하는 모든 메모리 조각이 `Q`를
만족한다는 뜻이다. `emp`는 빈 조각을 나타내고 `sep P Q`는 분리 논리곱 `P * Q`, `magicWand P Q`는
`P -* Q`다.
-/

def entails (P Q : H → Prop) := ∀ h, P h → Q h
def emp (h : H) : Prop := h = A.empty
def sep (P Q : H → Prop) (h : H) : Prop :=
  ∃ a b, A.join a b h ∧ P a ∧ Q b
def magicWand (P Q : H → Prop) (a : H) : Prop :=
  ∀ b h, A.join a b h → P b → Q h

/-!
이런 메모리의 예로 주소에서 값으로 가는 부분 함수를 들 수 있다. 두 함수에서 모두 정의된 주소가 없을 때 둘을
합칠 수 있다. 임의의 `A`에 대해 증명한 것은 모두 이 메모리에서도 성립한다.
-/

def mapAlgebra (β : Type) : ResourceAlgebra (Nat → Option β) where
  empty := fun _ => none
  join a b c := ∀ p, (a p = none ∧ c p = b p) ∨ (b p = none ∧ c p = a p)
  comm := fun h p => (h p).symm
  unit := by
    intro a b
    constructor
    · intro h
      funext p
      rcases h p with ⟨_, e⟩ | ⟨e, e'⟩
      · exact e.symm
      · exact e.trans e'.symm
    · rintro rfl p
      exact Or.inl ⟨rfl, rfl⟩
  assoc := by
    intro a b ab c total h₁ h₂
    refine ⟨fun p => (b p).or (c p), fun p => ?_, fun p => ?_⟩
    · cases hb : b p with
      | none => exact Or.inl ⟨rfl, by simp [hb]⟩
      | some v => have := h₁ p; have := h₂ p; simp_all
    · cases hb : b p <;> have := h₁ p <;> have := h₂ p <;> grind

/-!
이 메모리에서는 주소 `p`에 값 `v`가 든 셀이 정확히 하나 있다고 말할 수 있다. 주소가 같은 두 셀은 서로
분리될 수 없다.
-/

def singleCell {β : Type} (p : Nat) (v : β) (h : Nat → Option β) : Prop :=
  h = fun q => if q = p then some v else none

theorem singleCell_conflict {β : Type} (p : Nat) (v w : β) :
    entails ((mapAlgebra β).sep (singleCell p v) (singleCell p w)) (fun _ => False) := by
  rintro h ⟨a, b, j, rfl, rfl⟩
  have := j p
  simp at this

/-!
### 수반성

분리 함의에서 가장 중요한 추론 규칙은 수반성이다. `P * Q`에서 `R`을 이끌어 낼 수 있다는 것과 `P`에서
`Q -* R`을 이끌어 낼 수 있다는 것은 동치다.
-/

theorem wand_sepcon_adjoint (P Q R : H → Prop) :
    entails (A.sep P Q) R ↔ entails P (A.magicWand Q R) := by
  constructor
  · intro f a pa b h j qb
    exact f h ⟨a,b,j,pa,qb⟩
  · intro f h sepHyp
    rcases sepHyp with ⟨a,b,j,pa,qb⟩
    exact f a pa b h j qb

end ResourceAlgebra

/-!
이 성질 때문에 `-*`를 `*`의 오른쪽 수반이라고 부른다. 명제 논리에서도 함의 `→`는 논리곱 `∧`의 오른쪽
수반이다.
-/

theorem implies_and_adjoint (P Q R : Prop) : (P ∧ Q → R) ↔ (P → Q → R) :=
  ⟨fun f p q => f ⟨p,q⟩, fun f h => f h.1 h.2⟩

/-!
바로 이 공통점 때문에 `-*`를 ‘분리 함의’라고 한다. 다음은 `-*`의 또 다른 중요한 성질 두 가지다. 각각에
대응하는 성질을 명제 논리의 함의에서도 쉽게 찾을 수 있다.

  - `P'`에서 `P`가, `Q`에서 `Q'`가 따라오면 `P -* Q`에서 `P' -* Q'`가 따라온다.
  - 전건 긍정법: `P * (P -* Q)`에서 `Q`가 따라온다.

이제 `-*`에 관한 분리 논리의 규칙들을 증명해 보자. 간단한 규칙부터 시작한다. 수반성에서 `R` 자리에
`P * Q`를 넣으면 다음 규칙을 얻는다.
-/

namespace ResourceAlgebra

variable {H : Type} (A : ResourceAlgebra H)

theorem wand_trivial (P Q : H → Prop) :
    entails P (A.magicWand Q (A.sep P Q)) :=
  (A.wand_sepcon_adjoint P Q (A.sep P Q)).mp fun _ h => h

/-!
다음으로 `-*`와 `*`에 대한 전건 긍정법(modus ponens)을 증명한다. 이번에는 정의를 펼친다.
`P * (P -* Q)`를 만족하는 메모리를 `a`와 `b`로 나누고, `b`가 만족하는 완드에 `a`를 넘긴다. 완드는 조각을
반대 순서로 받으므로 `A.comm`이 필요하다.
-/

theorem modus_ponens_wand_from_adjoint (P Q : H → Prop) :
    entails (A.sep P (A.magicWand P Q)) Q := by
  intro h hs
  rcases hs with ⟨a,b,j,pa,w⟩
  exact w a h (A.comm j) pa

/-!
#### 연습문제: 별 2개, 표준 (wand_derives)

이제 `wand_sepcon_adjoint`와 `modus_ponens_wand_from_adjoint`를 사용해 위의 첫 번째 성질을 증명하라.
`rw [← wand_sepcon_adjoint]`를 쓰면 목표가 분리 논리곱에서 출발하는 함의로 바뀐다. `magicWand`의 정의에서
직접 증명해도 된다.
-/

theorem wand_derives_from_adjoint_and_modus_ponens (P P' Q Q' : H → Prop)
    (h₁ : entails P' P) (h₂ : entails Q Q') :
    entails (A.magicWand P Q) (A.magicWand P' Q') := by sorry

/-!
#### 연습문제: 별 2개, 표준 (wand_frame_ver)

다음 정리는 함의의 추이성에 대응한다. 앞으로 살펴보겠지만 이 정리를 사용하면 완드 프레임을 ‘수직으로
합성’할 수 있다. `A.assoc`과 `A.comm`으로 메모리 조각 세 개를 다시 묶어야 한다.
-/

theorem wand_frame_ver_from_adjoint_and_modus_ponens (P Q R : H → Prop) :
    entails (A.sep (A.magicWand P Q) (A.magicWand Q R)) (A.magicWand P R) := by sorry

/-!
#### 연습문제: 별 3개, 표준 (emp_wand_emp)

추가 연습문제: `emp -* emp`와 `emp`가 동치임을 증명하라.
-/

theorem emp_wand_emp_right : entails A.emp (A.magicWand A.emp A.emp) := by sorry
theorem emp_wand_emp_left : entails (A.magicWand A.emp A.emp) A.emp := by sorry

end ResourceAlgebra

/-!
## 매직 완드로 리스트 구간 표현하기

`ch05_Verif_append1.lean`에서는 리스트 구간을 나타내는 술어를 재귀적으로 정의했다. 이 술어는 연결 리스트의
일부를 담고 있는 힙 조각을 나타낸다. 이 장에서는 매직 완드와 양화사를 함께 사용해 부분 자료구조를
표현하는 방법을 배운다.

연결 리스트를 예로 들어 보자. 리스트 구간의 끝에 연결 리스트를 덧붙이면 구간의 머리에서 시작하는 완전한
리스트가 된다. 따라서 구간 자체는 ‘덧붙일 리스트 -* 완전한 리스트’로 표현할 수 있다.

여기서는 노드를 순회 순서대로 나열하는 앞 장의 메모리 `Heap α`로 돌아간다. 이 메모리에서는 순서가
중요하므로 구간을 앞에, 꼬리를 뒤에 놓고 `++`로 합친다. 결합의 순서를 바꿀 수 없어 `ResourceAlgebra`가
되지 않으므로 완드를 따로 정의한다.
-/

open VC.Verif_reverse (Heap Node listrep dataAtNode)
open VC.Verif_append1 (lseg disjoint lseg_list)

abbrev Assertion (α : Type) := Heap α → Prop

/-- 힙의 노드는 세그먼트의 노드, 이어지는 꼬리의 노드 순서로 나열된다. -/
-- 힙의 노드는 구간을 먼저 순회한 뒤 주어진 꼬리 부분을 순회하는 순서로 나열한다.
def wand (P Q : Assertion α) : Assertion α :=
  fun segment => ∀ tail, disjoint segment tail → P tail → Q (segment ++ tail)

/-!
이 완드에 대해서도 수반성이 성립한다.
-/

theorem heap_wand_adjoint (P Q R : Assertion α) :
    (∀ segment tail, disjoint segment tail → P segment → Q tail → R (segment ++ tail)) ↔
      ∀ segment, P segment → wand Q R segment :=
  ⟨fun f h p tail d q => f h tail d p q, fun f h tail d p q => f h p tail d q⟩

/-!
이제 새로운 리스트 구간을 정의하자. 분리 논리로 쓰면
`wlseg contents x y = ∀ tail, listrep tail y -* listrep (contents ++ tail) x`다.
-/

def wlseg (contents : List α) (x y : Nat) : Assertion α :=
  fun segment => ∀ tailContents,
    wand (listrep tailContents y) (listrep (contents ++ tailContents) x) segment

/-!
wlseg에서 w는 완드(wand)를 뜻한다. `lseg`와는 사뭇 다른 이 정의는 간결할 뿐 아니라 트리 같은 다른
자료구조로도 자연스럽게 일반화된다.

`wlseg`의 기본 성질을 증명해 보자. 다음 정리에서는 완드 식을 도입하고(`emp_wlseg`와 `singleton_wlseg`),
제거하고(`wlseg_list`), 두 식을 하나로 합치는(`wlseg_wlseg`) 방법을 살펴본다. 이 정의에는 완드와 전칭
양화사라는 두 논리 연산자가 등장한다. Lean에서는 둘 다 함수다. 그래서 `wlseg`를 증명할 때는 `intro`나
`fun`을 쓰고, 사용할 때는 꼬리에 적용한다.

`wlseg`의 첫 번째 성질은 빈 힙에서 `wlseg`를 도입할 수 있다는 것이다.
-/

theorem emp_wlseg (x : Nat) : wlseg ([] : List α) x x [] :=
  fun _ _ _ h => h

/-!
다음으로 `wlseg` 술어 두 개를 하나로 합칠 수 있음을 보인다. 꼬리의 내용 `tailContents`와 힙 `tail`을
도입한 뒤, 두 번째 구간을 이 꼬리에 적용하고 첫 번째 구간을 더 긴 꼬리 `ys ++ tailContents`에 적용한다.
증명의 대부분은 힙이 겹치지 않는지 확인하는 데 쓰인다.
-/

theorem wlseg_wlseg (xs ys : List α) (x y z : Nat) (left right : Heap α)
    (hl : wlseg xs x y left) (hr : wlseg ys y z right) (hd : disjoint left right) :
    wlseg (xs ++ ys) x z (left ++ right) := by
  intro tailContents tail separated ht
  have hrt : disjoint right tail := by
    intro a ha
    exact separated a (by simpa using Or.inr (a := a ∈ left.map Node.address) ha)
  have hlrt : disjoint left (right ++ tail) := by
    intro a ha
    have outsideTail : a ∉ tail.map Node.address :=
      separated a (by simpa using Or.inl (b := a ∈ right.map Node.address) ha)
    simp [hd a ha, outsideTail]
  simpa [List.append_assoc] using
    hl (ys ++ tailContents) (right ++ tail) hlrt (hr tailContents tail hrt ht)

/-!
정리 `wlseg_wlseg`는 `lseg_lseg`와 같은 꼴이다. 실제로 `lseg`와 `wlseg`의 성질은 많이 닮았다. 다음
연습문제에서는 `singleton_lseg`와 `lseg_list`에 각각 대응하는 정리를 다룬다.

#### 연습문제: 별 2개, 표준 (singleton_wlseg)

`ch02_Verif_reverse.lean`의 `dataAtNode a y x h`는 `h`가 null이 아닌 주소 `x`에 있는 노드 하나로 이루어지며
그 값이 `a`, 다음 포인터가 `y`라는 뜻이다.
-/

theorem singleton_wlseg (a : α) (x y : Nat) (h : Heap α) (cell : dataAtNode a y x h) :
    wlseg [a] x y h := by sorry

/-!
#### 연습문제: 별 2개, 표준 (wlseg_list)

이 정리의 증명은 주어져 있다. 완드를 적용하는 것이 전부다.
-/

theorem wlseg_list (xs ys : List α) (x y : Nat) (left right : Heap α)
    (hw : wlseg xs x y left) (hd : disjoint left right) (ht : listrep ys y right) :
    listrep (xs ++ ys) x (left ++ right) := hw ys right hd ht

/-!
## `wlseg`를 이용한 모델의 정확성

이제 `append`가 올바르다는 것을 다시 논증할 수 있다. C 프로그램과 명세, Lean 함수 `append`와 `linkLast`는
`ch05_Verif_append1.lean`의 것과 같다. 이번에는 `wlseg`로 루프 불변식을 작성한다.
-/

def appendWandInv (s1 : List α) (x t u : Nat) (left : Heap α) : Prop :=
  ∃ s1a b s1c done rest,
    s1 = s1a ++ b :: s1c ∧ left = done ++ ⟨t, b, u⟩ :: rest ∧
    wlseg s1a x t done ∧ listrep (b :: s1c) t (⟨t, b, u⟩ :: rest) ∧
    disjoint done (⟨t, b, u⟩ :: rest)

/-!
#### 연습문제: 별 3개, 표준 (body_append_alter2)

먼저 루프 직전의 단언에서 루프 불변식을 이끌어 내라. 핵심은 `wlseg`를 도입하는 것이다. 여기에
`emp_wlseg`를 활용할 수 있다.
-/

theorem appendWandInv_init (h : α) (hs : List α) (x : Nat) (left : Heap α)
    (rep : listrep (h :: hs) x left) : ∃ u, appendWandInv (h :: hs) x x u left := by sorry

/-!
다음은 루프 본문이다. `s1a`를 담은 리스트 구간과 `b`를 담은 셀 하나가 `s1a ++ [b]`를 담은 더 긴 구간을
이룬다는 것을 보여야 한다. 이때 `singleton_wlseg`와 `wlseg_wlseg`를 활용할 수 있다.
-/

theorem appendWandInv_step (s1 : List α) (x t u : Nat) (left : Heap α) (hu : u ≠ 0)
    (inv : appendWandInv s1 x t u left) :
    ∃ n ∈ left, n.address = u ∧ appendWandInv s1 x u n.next left := by sorry

/-!
루프를 빠져나온 뒤에는 `s1a`를 담은 리스트 구간, `b`를 담은 셀 하나, `s2`를 담은 연결 리스트를 합쳐 내용이
`s1a ++ b :: s2`인 연결 리스트 하나를 얻어야 한다. 이때 `singleton_wlseg`와 `wlseg_list`를 활용할 수 있다.
`linkLast`가 마지막 노드를 어떻게 바꾸는지는 `VC.Verif_append1.linkLast_append_singleton`이 알려 준다.
-/

theorem appendWandInv_exit (s1 s2 : List α) (x y t : Nat) (left right : Heap α)
    (inv : appendWandInv s1 x t 0 left) (tailRep : listrep s2 y right)
    (apart : disjoint left right) :
    listrep (s1 ++ s2) x (VC.Verif_append1.linkLast y left ++ right) := by sorry

/-!
끝으로 `VC.Verif_append1.append_spec`을 쓰지 않고 이 조각들을 합쳐라.
-/

theorem body_append_alter2 (xs ys : List α) (x y : Nat) (left right : Heap α)
    (hl : listrep xs x left) (hr : listrep ys y right) (hd : disjoint left right) :
    let result := VC.Verif_append1.append x y left right
    listrep (xs ++ ys) result.1 result.2 := by sorry

/-!
## 매직 완드를 프레임으로 사용하는 원리

앞의 논증을 돌아보자. 루프에 들어가기 전에 `emp`에서 `wlseg [] x x`를 얻는다. 루프를 한 번 돌 때마다 셀
하나짜리 구간 `wlseg [b] t u`를 여기에 합친다. 루프에서 나오면 `s1 = s1a ++ [b]`를 만족하는
`wlseg s1a x t`가 남는다. 마지막으로 이 구간과 꼬리 `listrep ([b] ++ s2) t`를 합치면
`listrep (s1 ++ s2) x`를 얻는다.

증명에서 리스트 구간을 도입한 뒤 다른 리스트와 합쳐 제거할 때까지, C 프로그램은 그 `wlseg` 술어가 나타내는
메모리를 수정하지 않는다. 분리 논리에서는 이렇게 유지되는 분리 논리곱의 항을 ‘프레임’이라고 한다. 부분
자료구조를 완드 식으로 표현해 두면 프로그램을 검증할 때 그 식을 프레임으로 사용할 수 있다.

`append`에 필요한 `wlseg`의 성질은 `emp_wlseg`, `singleton_wlseg`, `wlseg_wlseg`, `wlseg_list` 네 개뿐이다. 이
성질들로 `wlseg` 술어를 도입하거나 합치거나 제거한다. 이제 개별 규칙에 담긴 공통 원리를 살펴보자. 임의의
`ResourceAlgebra`와, `α`의 원소마다 하나씩 정해진 단언들에 대해 서술한다. 첫 번째 규칙은 양화된 완드를
제거한다.
-/

namespace ResourceAlgebra

variable {H : Type} (A : ResourceAlgebra H)

theorem wandQ_frame_elim_mpred (P Q : α → H → Prop) (i : α) :
    entails (A.sep (fun h => ∀ j, A.magicWand (P j) (Q j) h) (P i)) (Q i) := by
  intro h hs
  rcases hs with ⟨a,b,j,w,pi⟩
  exact w i b h j pi

/-!
다음 정리의 이름에서 ver는 완드 프레임의 ‘수직 합성(vertical composition)’을 뜻한다. 한 완드 프레임을 다른
프레임 안에 넣는 방식이다. 증명에 연습문제 `wand_frame_ver_from_adjoint_and_modus_ponens`를 사용하므로 그
문제를 풀어야 이 증명도 완성된다.
-/

theorem wandQ_frame_ver_mpred (P Q R : α → H → Prop) :
    entails (A.sep (fun h => ∀ i, A.magicWand (P i) (Q i) h)
                   (fun h => ∀ i, A.magicWand (Q i) (R i) h))
            (fun h => ∀ i, A.magicWand (P i) (R i) h) := by
  intro h hs i
  rcases hs with ⟨a,b,j,wa,wb⟩
  exact A.wand_frame_ver_from_adjoint_and_modus_ponens (P i) (Q i) (R i) h ⟨a,b,j,wa i,wb i⟩

/-!
## 사례 연구: 연결 리스트 포인터를 담는 박스의 리스트 구간

다음 연습문제에서는 조금 다른 자료구조에 매직 완드를 프레임으로 사용하는 방법을 적용해 본다. 다음 C 함수
`append2`를 보자.

```c
struct list * append2 (struct list * x, struct list * y) {
  struct list **retp, **curp;
  retp = & x;
  curp = & x;
  while ( *curp != NULL ) {
    curp = & (( *curp ) -> tail);
  }
  *curp = y;
  return *retp;
}
```

비교를 위해 `append`도 다시 살펴보자.

```c
struct list *append (struct list *x, struct list *y) {
  struct list *t, *u;
  if (x==NULL)
    return y;
  else {
    t = x;
    u = t->tail;
    while (u!=NULL) {
      t = u;
      u = t->tail;
    }
    t->tail = y;
    return x;
  }
}
```

`append`에서는 반복이 한 번 끝날 때마다 `u`가 `t->tail`과 같다. 루프에서 나오면 `u`의 값은 항상 null이다.
중요한 것은 null이라는 값 자체보다 그 값을 읽어 온 주소다. 프로그램은 그 메모리 위치에 새 값을 저장해야
하므로 변수 `t`를 사용해 주소를 기억해 둔다.

C 함수 `append2`는 다른 방식으로 연결 리스트를 이어 붙인다. `curp`에는 리스트 노드의 주소가 아니라 그
주소를 저장한 위치가 들어간다. 머리 포인터 `x`를 가리킬 때 `curp`의 값은 `x` 자체의 주소다. 리스트 중간에
있는 노드를 가리킬 때는 그 노드의 주소가 들어 있는 앞 노드의 `tail` 필드 주소다. 따라서 처음에 `x`가
null인지 따로 검사할 필요가 없다.

다음 술어는 박스, 즉 리스트의 머리 포인터 `q`가 들어 있는 메모리 위치 `x`를 기술한다. 매개변수
`pointsTo x q`는 위치 `x`에 포인터 `q`가 들어 있다는 단언이고 `rep xs q`는 리스트 자체의 표현 술어다.
연습문제는 이 둘이 구체적으로 무엇인지에 의존하지 않으므로 추상적인 채로 둔다.
-/

variable (pointsTo : Nat → Nat → H → Prop) (rep : List α → Nat → H → Prop)

def listboxrep (xs : List α) (x : Nat) (h : H) : Prop :=
  ∃ q, A.sep (pointsTo x q) (rep xs q) h

def lbseg (xs : List α) (x y : Nat) (h : H) : Prop :=
  ∀ tail, A.magicWand (A.listboxrep pointsTo rep tail y)
    (A.listboxrep pointsTo rep (xs ++ tail) x) h

/-!
앞에서는 `emp_wlseg`, `singleton_wlseg`, `wlseg_list`, `wlseg_wlseg`를 증명해 완드 식을 도입하고 제거하고
합치는 방법을 살펴보았다. 이제 `lbseg`의 성질을 증명하라. 힌트: `wlseg`의 성질을 증명한 방법을 `lbseg`에도
거의 그대로 적용할 수 있다. 일반 규칙 `wandQ_frame_elim_mpred`와
`wand_frame_ver_from_adjoint_and_modus_ponens`를 여기에 쓸 수 있다.

#### 연습문제: 별 1개, 표준 (emp_lbseg)

`emp`에서 완드 식 `lbseg`를 도입한다.
-/

theorem emp_lbseg (x : Nat) : entails A.emp (A.lbseg pointsTo rep [] x x) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (lbseg_lbseg)

완드 식 두 개를 합친다.
-/

theorem lbseg_lbseg (xs ys : List α) (x y z : Nat) :
    entails (A.sep (A.lbseg pointsTo rep ys y z) (A.lbseg pointsTo rep xs x y))
            (A.lbseg pointsTo rep (xs ++ ys) x z) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (listbox_lbseg)

완드 식을 제거한다.
-/

theorem listbox_lbseg (xs ys : List α) (x y : Nat) :
    entails (A.sep (A.lbseg pointsTo rep xs x y) (A.listboxrep pointsTo rep ys y))
            (A.listboxrep pointsTo rep (xs ++ ys) x) := by sorry

end ResourceAlgebra

/-!
`append2`에 관해 증명한다면 프레임을 다룰 때 이 규칙들을 쓰게 된다. 이 파일에 `append2` 자체의 Lean 모델은
없다. 포인터를 가리키는 포인터를 노드 리스트 `Heap α`로는 표현할 수 없기 때문이다.
-/

/-!
## `lseg`와 `wlseg`의 관계

지금까지 리스트 구간을 나타내는 술어를 두 가지 방법으로 정의했다. `ch05_Verif_append1.lean`에서는 리스트
구조에 따라 재귀적으로 정의했고, 이 장에서는 양화사가 붙은 매직 완드 식을 사용했다. 그렇다면 `lseg`와
`wlseg`는 어떤 관계일까? 두 술어는 동치일까? 다음 정리들이 그 답을 보여 준다.

우선 재귀적으로 정의한 `lseg`가 `wlseg`보다 논리적으로 더 강한 술어다.
-/

theorem lseg2wlseg (contents : List α) (x y : Nat) (h : Heap α)
    (hl : lseg contents x y h) : wlseg contents x y h :=
  fun ys tail hd ht => lseg_list contents ys x y h tail hd hl ht

/-!
몇몇 특수한 경우에는 `wlseg`에서도 `lseg`가 따라온다. 구간이 null 포인터로 끝난다고 하자. 완드 식에서
완드가 없는 단언을 이끌어 내는 일은 보통 까다롭다. 완드의 왼쪽을 만족하는 메모리를 가지고 있어야만 완드를
쓸 수 있기 때문이다. 그런데 이번에는 사정이 다르다. 빈 힙이 `listrep [] 0`을 만족하므로 완드를 여기에
적용하면 `listrep xs x`를 얻는다. 이것이 `lseg xs x 0`과 같다는 것은 이미 알고 있다.
-/

theorem wlseg_listrep_equiv (xs : List α) (x : Nat) (h : Heap α) :
    wlseg xs x 0 h ↔ listrep xs x h := by
  constructor
  · intro hw
    have hd : disjoint h [] := fun _ _ => by simp
    simpa using hw [] [] hd ⟨rfl, rfl⟩
  · intro hl
    exact lseg2wlseg xs x 0 h ((VC.Verif_append1.lseg_listrep_equiv _ _ _).mpr hl)

theorem wlseg2lseg_nullval (xs : List α) (x : Nat) (h : Heap α)
    (w : wlseg xs x 0 h) : lseg xs x 0 h :=
  (VC.Verif_append1.lseg_listrep_equiv _ _ _).mpr ((wlseg_listrep_equiv _ _ _).mp w)

/-!
이를 `lseg2wlseg`와 합치면 null에서 끝나는 `wlseg`가 같은 구간을 나타내는 `lseg`와 동치임을 알 수 있다.
-/

theorem wlseg_nullval (xs : List α) (x : Nat) (h : Heap α) :
    wlseg xs x 0 h ↔ lseg xs x 0 h := ⟨wlseg2lseg_nullval xs x h, lseg2wlseg xs x 0 h⟩

/-!
그러나 일반적으로는 `wlseg`에서 `lseg`가 따라오지 않는다. `y ≠ 0`이면 꼬리를 어떻게 골라도 빈 힙이 완드의
왼쪽을 만족하게 할 수 없다. 반례를 보자. 주소 `y`에 있는 노드 하나는 `a`와 `x`, 노드의 내용이 무엇이든
`wlseg [a] x y`를 만족한다. 완드의 전제를 충족할 방법이 없기 때문이다. `y`에서 시작하는 비어 있지 않은
리스트에는 `y`의 노드가 필요한데 그 노드는 이미 구간이 소유하고 있고, 빈 리스트는 `y ≠ 0`에서 시작할 수
없다.
-/

theorem wlseg_weird (a : α) (x y : Nat) (n : Node α) (hy : y ≠ 0) (hn : n.address = y) :
    wlseg [a] x y [n] := by
  intro s tail apart rep
  rcases VC.Verif_reverse.listrep_valid_pointer s y tail rep with eq | mem
  · exact False.elim (hy eq)
  · exact False.elim (apart y (by simp [hn]) mem)

/-!
반면 `x ≠ y`일 때 이 노드는 `x`에서 `y`까지의 리스트 구간이 아니다.
-/

theorem wlseg_weird_not_lseg (a b : α) (x y z : Nat) (hne : x ≠ y) :
    ¬ lseg [a] x y [⟨y, b, z⟩] := by
  simp [lseg, hne.symm]

end VC.Verif_append2
