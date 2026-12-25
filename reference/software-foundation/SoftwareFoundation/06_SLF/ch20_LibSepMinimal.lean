import SoftwareFoundation.«06_SLF».ch17_LibSepFmap
import SoftwareFoundation.«06_SLF».ch18_LibSepVar

/-!
# 최소한의 건전성 증명

이 파일에서는 모든 실행 경로를 한꺼번에 다루는 큰 단계 의미론(omni-big-step semantics)에 대해 분리 논리의
추론 규칙이 건전함을 독립적으로 형식화한다. 꼭 필요한 내용만 담았고, 유한 맵과 프로그램 변수 파일만
가져온다. 작은 단계 의미론을 토대로 한 두 가지 방법은 `Triples` 장에서 다룬다.

의미론에서 출발해 검증된 프로그램에 이르기까지 다섯 단계를 거친다.

  1. 작은 명령형 언어와 그 의미론을 정의한다.
  2. 힙 술어와 힙 함의를 정의하고 분리 논리곱의 대수 법칙을 증명한다.
  3. 의미론을 이용해 트리플을 정의한다.
  4. 의미론의 두 성질 `eval_conseq`와 `eval_frame`을 증명하고, 여기서 프레임 규칙을 비롯한 구조 규칙을
     이끌어 낸다.
  5. 언어의 구문과 기본 연산마다 추론 규칙을 하나씩 이끌어 낸다.

모든 규칙은 의미론에 관한 정리다. 따라서 이 규칙들로 이끌어 낸 트리플은 프로그램의 실제 실행에 대해 참인
명제다. 마지막 절에서는 이 규칙들로 함수 `incr`를 검증한다.
-/

namespace SLF.LibSepMinimal

open SLF.LibSepFmap SLF.LibSepVar

/-!
## 대상 언어

### 구문

변수는 문자열이며 `LibSepVar`의 `Var`를 쓴다. 메모리 위치는 자연수다.
-/

abbrev Loc := Nat

/-!
기본 연산에는 메모리 연산이 들어간다. 모든 입력에서 정의되는 산술 연산과 일부 입력에서만 정의되는 산술
연산의 예로 덧셈과 나눗셈도 넣는다. `rand`는 비결정적 연산의 예다.
-/

inductive Prim where
  | ref | get | set | free | add | div | rand

/-!
값의 문법에는 기초 타입의 값, 기본 연산, 재귀 함수가 들어간다. 값은 닫혀 있다고, 즉 자유 변수가 없다고
가정한다. 항의 문법에는 값, 변수, 함수, 함수 적용, let 바인딩, 조건식이 들어간다. `fixpoint f x body`에서
`f`는 재귀 호출에 쓰는 함수 자신의 이름이고 `x`는 인수다. 두 타입이 서로를 참조하므로 `mutual` 블록 안에서
함께 정의한다.
-/

mutual
  inductive Val where
    | unit
    | bool (b : Bool)
    | int (n : Int)
    | loc (p : Loc)
    | prim (op : Prim)
    | fixpoint (f x : Var) (body : Trm)

  inductive Trm where
    | val (v : Val)
    | var (x : Var)
    | fixpoint (f x : Var) (body : Trm)
    | app (t u : Trm)
    | letIn (x : Var) (t u : Trm)
    | ite (c t u : Trm)
end

/-!
힙은 위치를 값에 대응시키는 유한 맵이다. 힙 술어의 타입은 `Hprop`이며, 힙의 집합을 기술한다. 사후 조건은 결과
값에 따라 달라지는 힙 술어다.
-/

abbrev Heap := Fmap Loc Val
abbrev Hprop := Heap → Prop
abbrev Post := Val → Hprop

/-!
기본 연산의 적용도 보통의 함수 적용이다. 인수가 하나인 경우와 둘인 경우에 이름을 붙인다.
-/

def unary (p : Prim) (v : Val) : Trm := .app (.val (.prim p)) (.val v)

def binary (p : Prim) (v w : Val) : Trm := .app (unary p v) (.val w)

/-!
### 치환

`subst x v t`는 `t`에 자유롭게 나오는 변수 `x`를 값 `v`로 바꾼다. `x`를 다시 바인딩하는 자리를 만나면 그
안쪽은 바꾸지 않는다. 값은 닫혀 있다고 가정하므로 바인더 안쪽에 `v`를 넣어도 변수 포획이 일어나지 않는다.
-/

def subst (x : Var) (v : Val) : Trm → Trm
  | .val w => .val w
  | .var y => if y = x then .val v else .var y
  | .fixpoint f y body =>
    .fixpoint f y (if f = x ∨ y = x then body else subst x v body)
  | .app t u => .app (subst x v t) (subst x v u)
  | .letIn y t u => .letIn y (subst x v t) (if y = x then u else subst x v u)
  | .ite c t u => .ite (subst x v c) (subst x v t) (subst x v u)

/-!
### 모든 실행 경로를 다루는 큰 단계 의미론

`Eval s t Q`는 힙 `s`에서 시작하는 항 `t`의 모든 실행이 막히지 않고 끝나며, 그 결과 값과 힙이 사후 조건 `Q`를
만족한다는 뜻이다. 보통의 큰 단계 의미론은 입력을 가능한 출력 하나와 연결하지만, 이 판단은 입력을 가능한
출력을 모두 포함하는 집합과 연결한다.

비결정성을 어떻게 다루는지는 `rand`와 `ref`의 규칙에서 볼 수 있다. 가능한 모든 수에 대해, 할당되지 않은 모든
위치에 대해 사후 조건이 성립해야 한다. `div`, `get`, `set`, `free`의 규칙에는 실행이 막히는 경우를 배제하는
전제가 있다. `letIn` 규칙에서 중간 사후 조건 `Q₁`은 `t`의 모든 결과를 기술하며, 그 결과 각각에 대해 `u`의
평가가 성공해야 한다.
-/

inductive Eval : Heap → Trm → Post → Prop where
  | val {s : Heap} {v : Val} {Q : Post} : Q v s → Eval s (.val v) Q
  | fixpoint {s : Heap} {f x : Var} {t : Trm} {Q : Post} : Q (.fixpoint f x t) s → Eval s (.fixpoint f x t) Q
  | appFix {s : Heap} {f x : Var} {t : Trm} {v : Val} {Q : Post} :
    Eval s (subst x v (subst f (.fixpoint f x t) t)) Q →
    Eval s (.app (.val (.fixpoint f x t)) (.val v)) Q
  | letIn {s : Heap} {x : Var} {t u : Trm} {Q : Post} (Q₁ : Post) :
    Eval s t Q₁ → (∀ v s', Q₁ v s' → Eval s' (subst x v u) Q) →
    Eval s (.letIn x t u) Q
  | ite {s : Heap} {b : Bool} {t u : Trm} {Q : Post} : Eval s (if b then t else u) Q →
    Eval s (.ite (.val (.bool b)) t u) Q
  | add {s : Heap} {a b : Int} {Q : Post} : Q (.int (a + b)) s → Eval s (binary .add (.int a) (.int b)) Q
  | div {s : Heap} {a b : Int} {Q : Post} : b ≠ 0 → Q (.int (Int.tdiv a b)) s →
    Eval s (binary .div (.int a) (.int b)) Q
  | rand {s : Heap} {n : Int} {Q : Post} : n > 0 → (∀ i, 0 ≤ i → i < n → Q (.int i) s) →
    Eval s (unary .rand (.int n)) Q
  | ref {s : Heap} {v : Val} {Q : Post} : (∀ p, ¬ indom s p → Q (.loc p) (update s p v)) →
    Eval s (unary .ref v) Q
  | get {s : Heap} {p : Loc} {v : Val} {Q : Post} : s.get p = some v → Q v s → Eval s (unary .get (.loc p)) Q
  | set {s : Heap} {p : Loc} {v : Val} {Q : Post} : indom s p → Q .unit (update s p v) →
    Eval s (binary .set (.loc p) v) Q
  | free {s : Heap} {p : Loc} {Q : Post} : indom s p → Q .unit (remove s p) →
    Eval s (unary .free (.loc p)) Q

/-!
## 힙 술어와 힙 함의

### 기본 힙 술어

기본 힙 술어는 다음과 같다.

  - `hempty`는 빈 힙을 기술한다.
  - `hsingle p v`는 위치 `p`에 내용이 `v`인 셀 하나만 있는 힙을 기술한다.
  - `hstar P Q`는 분리 논리곱이다. 힙을 `P`를 만족하는 부분과 `Q`를 만족하는 부분으로 서로소가 되게 나눌 수
    있다는 뜻이다.
  - `hexists J`와 `hforall J`는 존재 한정과 전칭 한정이다.
  - `hpure P`는 명제 `P`가 성립함을 나타내며, 힙은 비어 있다.
-/

def hempty (h : Heap) := h = empty

def hsingle (p : Loc) (v : Val) (h : Heap) := h = single p v

def hstar (P Q : Hprop) (h : Heap) :=
  ∃ a b, disjoint a b ∧ P a ∧ Q b ∧ h = union a b

def hexists (J : α → Hprop) (h : Heap) := ∃ x, J x h

def hforall (J : α → Hprop) (h : Heap) := ∀ x, J x h

def hpure (P : Prop) (h : Heap) := P ∧ hempty h

/-!
### 힙 함의

`himpl P Q`는 `P`를 만족하는 모든 힙이 `Q`를 만족한다는 뜻이다. `qimpl`은 사후 조건 사이의 같은 관계다.
-/

def himpl (P Q : Hprop) := ∀ h, P h → Q h

def qimpl (P Q : Post) := ∀ v, himpl (P v) (Q v)

/-!
힙 함의는 순서 관계다. 반대칭성이 있으므로 힙 술어 사이의 등식을 증명해서 식을 다시 쓰는 데 활용할 수 있다.
여기에는 두 가지 외연성 원리가 쓰인다. `funext`는 Lean이 `Quot.sound`로부터 증명하는 정리이고, `propext`는
동치인 명제가 서로 같다는 공리다.
-/

theorem himpl_refl (P : Hprop) : himpl P P := fun _ h => h

theorem himpl_trans {P Q R : Hprop} (pq : himpl P Q) (qr : himpl Q R) : himpl P R :=
  fun h p => qr h (pq h p)

theorem himpl_antisymm {P Q : Hprop} (pq : himpl P Q) (qp : himpl Q P) : P = Q :=
  funext fun h => propext ⟨pq h, qp h⟩

theorem qimpl_refl (Q : Post) : qimpl Q Q := fun _ => himpl_refl _

/-!
### 분리 논리곱의 성질

분리 논리곱과 `hempty`는 가환 모노이드를 이룬다. 각 법칙은 서로소인 힙의 합집합이 갖는 대응 법칙에서 나온다.
조금 신경 써야 하는 것은 결합법칙뿐이다. 서로소라는 사실들을 다시 나누어 배치해야 한다.
-/

theorem hstar_intro {P Q : Hprop} {a b : Heap} (pa : P a) (qb : Q b) (d : disjoint a b) :
    hstar P Q (union a b) := ⟨a, b, d, pa, qb, rfl⟩

theorem hstar_comm (P Q : Hprop) : hstar P Q = hstar Q P := by
  have swap (A B : Hprop) : himpl (hstar A B) (hstar B A) := by
    rintro h ⟨a, b, disj, ha, hb, rfl⟩
    exact ⟨b, a, mapDisjoint_symm disj, hb, ha, union_comm disj⟩
  exact himpl_antisymm (swap P Q) (swap Q P)

theorem hstar_assoc (P Q R : Hprop) : hstar (hstar P Q) R = hstar P (hstar Q R) := by
  apply himpl_antisymm
  · rintro _ ⟨_, c, d, ⟨a, b, ab, pa, qb, rfl⟩, rc, rfl⟩
    obtain ⟨ac, bc⟩ := disjoint_union_l.mp d
    exact ⟨a, union b c, disjoint_union_r.mpr ⟨ab, ac⟩, pa,
      ⟨b, c, bc, qb, rc, rfl⟩, union_assoc a b c⟩
  · rintro _ ⟨a, _, d, pa, ⟨b, c, bc, qb, rc, rfl⟩, rfl⟩
    obtain ⟨ab, ac⟩ := disjoint_union_r.mp d
    exact ⟨union a b, c, disjoint_union_l.mpr ⟨ac, bc⟩,
      ⟨a, b, ab, pa, qb, rfl⟩, rc, (union_assoc a b c).symm⟩

theorem hstar_left_comm (P Q R : Hprop) : hstar P (hstar Q R) = hstar Q (hstar P R) := by
  rw [← hstar_assoc, hstar_comm P Q, hstar_assoc]

theorem hstar_hempty_l (P : Hprop) : hstar hempty P = P := by
  apply himpl_antisymm
  · rintro _ ⟨a, b, _, (rfl : a = empty), hb, rfl⟩
    simpa using hb
  · intro h hp
    exact ⟨empty, h, empty_disjoint h, rfl, hp, (union_empty_l h).symm⟩

theorem hstar_hempty_r (P : Hprop) : hstar P hempty = P := by
  rw [hstar_comm, hstar_hempty_l]

/-!
분리 논리곱은 힙 함의에 대해 단조롭다. 이것이 힙 함의의 프레임 성질이다.
-/

theorem hstar_mono {P P' Q Q' : Hprop} (lp : himpl P P') (rq : himpl Q Q') :
    himpl (hstar P Q) (hstar P' Q') := by
  rintro _ ⟨a, b, dab, pa, qb, rfl⟩
  exact ⟨a, b, dab, lp _ pa, rq _ qb, rfl⟩

theorem himpl_frame_l {P Q : Hprop} (F : Hprop) (imp : himpl P Q) :
    himpl (hstar P F) (hstar Q F) := hstar_mono imp (himpl_refl F)

theorem himpl_frame_r {P Q : Hprop} (F : Hprop) (imp : himpl P Q) :
    himpl (hstar F P) (hstar F Q) := hstar_mono (himpl_refl F) imp

/-!
### 순수 명제와 한정자

`p`가 참이고 힙이 `P`를 만족할 때, 그리고 그때만 그 힙이 `hstar (hpure p) P`를 만족한다.
-/

theorem hstar_pure_l (p : Prop) (P : Hprop) (h : Heap) :
    hstar (hpure p) P h ↔ p ∧ P h := by
  constructor
  · rintro ⟨a, b, _, ⟨pr, (rfl : a = empty)⟩, pb, rfl⟩
    exact ⟨pr, by simpa using pb⟩
  · rintro ⟨pr, ph⟩
    exact ⟨empty, h, empty_disjoint h, ⟨pr, rfl⟩, ph, (union_empty_l h).symm⟩

theorem hstar_pure_r (P : Hprop) (p : Prop) (h : Heap) :
    hstar P (hpure p) h ↔ p ∧ P h := by
  rw [hstar_comm, hstar_pure_l]

/-!
존재 한정자에는 예상할 수 있는 도입 규칙과 제거 규칙이 있으며, 존재 한정자를 분리 논리곱 밖으로 꺼낼 수
있다.
-/

theorem himpl_hexists_l {P : Hprop} {J : α → Hprop} (m : ∀ x, himpl (J x) P) :
    himpl (hexists J) P := fun h ⟨x,p⟩ => m x h p

theorem himpl_hexists_r {P : Hprop} {J : α → Hprop} (x : α) (m : himpl P (J x)) :
    himpl P (hexists J) := fun h p => ⟨x,m h p⟩

theorem himpl_hexists {J K : α → Hprop} (m : ∀ x, himpl (J x) (K x)) :
    himpl (hexists J) (hexists K) := fun h ⟨x,p⟩ => ⟨x,m x h p⟩

theorem hstar_hexists (J : α → Hprop) (F : Hprop) :
    hstar (hexists J) F = hexists (fun x => hstar (J x) F) := by
  apply himpl_antisymm
  · rintro h ⟨a,b,d,⟨x,p⟩,fb,e⟩
    exact ⟨x,a,b,d,p,fb,e⟩
  · rintro h ⟨x,a,b,d,p,fb,e⟩
    exact ⟨a,b,d,⟨x,p⟩,fb,e⟩

/-!
전칭 한정자의 규칙은 이와 쌍을 이룬다. 전칭 한정자를 분리 논리곱 밖으로 옮기는 것은 한 방향으로만 된다. 반대
방향에서는 `x`마다 힙을 다르게 나눌 수도 있기 때문이다.
-/

theorem himpl_hforall_r {P : Hprop} {J : α → Hprop} (m : ∀ x, himpl P (J x)) :
    himpl P (hforall J) := fun h p x => m x h p

theorem himpl_hforall_l {P : Hprop} {J : α → Hprop} (x : α) (m : himpl (J x) P) :
    himpl (hforall J) P := fun h p => m h (p x)

theorem himpl_hforall {J K : α → Hprop} (m : ∀ x, himpl (J x) (K x)) :
    himpl (hforall J) (hforall K) := fun h holds x => m x h (holds x)

theorem hstar_hforall (P : Hprop) (J : α → Hprop) :
    himpl (hstar (hforall J) P) (hforall (fun x => hstar (J x) P)) := by
  rintro h ⟨a,b,d,pa,pb,e⟩ x
  exact ⟨a,b,d,pa x,pb,e⟩

/-!
### 같은 위치의 두 셀

서로소인 두 힙에 위치 `p`가 동시에 들어 있을 수는 없다. 분리 논리는 이런 방식으로 별칭이 없음을 표현한다.
-/

theorem hstar_hsingle_same_loc (p : Loc) (v w : Val) :
    himpl (hstar (hsingle p v) (hsingle p w)) (hpure False) := by
  rintro h ⟨a,b,d,(rfl : a = single p v),(rfl : b = single p w),_⟩
  exact False.elim ((disjoint_single_single ..).mp d rfl)

/-!
### 힙 함의 안에서 다시 쓰기

다음 보조정리는 `himpl P P'`일 때 왼쪽 `H`의 일부인 `P`를 `P'`로 바꾼다. 아래의 `incr` 증명은 짧아서 이
정리를 쓰지 않는다. 더 긴 증명에 쓸 전술은 부록 `LibSepSimpl`에서 소개한다.
-/

theorem xchange_lemma {P P' H H' F : Hprop} (changeP : himpl P P')
    (find : himpl H (hstar P F)) (finish : himpl (hstar P' F) H') : himpl H H' :=
  himpl_trans find (himpl_trans (himpl_frame_l F changeP) finish)

/-!
## 분리 논리

### 트리플

`triple t P Q`는 사전 조건 `P`를 만족하는 어떤 힙에서 시작하더라도 `t`의 모든 실행이 오류 없이 끝나고 그때의
상태가 `Q`를 만족한다는 뜻이다. 모든 실행 경로를 다루는 의미론이 있으므로 정의는 바로 나온다. 사전 조건은
힙 전체를 기술하며 정의에 프레임은 나오지 않는다. 프레임 규칙은 정리로 증명한다.
-/

def triple (t : Trm) (P : Hprop) (Q : Post) := ∀ h, P h → Eval h t Q

/-!
### 의미론의 핵심 성질

건전성 증명 전체가 `Eval`의 두 성질에 달려 있다. 둘 다 평가에 대한 귀납법으로 증명한다. 첫째, 사후 조건은
약화할 수 있다.
-/

theorem eval_conseq {s : Heap} {t : Trm} {Q Q' : Post} (run : Eval s t Q) (w : qimpl Q Q') :
    Eval s t Q' := by
  induction run generalizing Q' with
  | val hv => exact .val (w _ _ hv)
  | fixpoint hv => exact .fixpoint (w _ _ hv)
  | appFix _ ih => exact .appFix (ih w)
  | letIn Q₁ first _ _ ih => exact .letIn Q₁ first (fun v s hs => ih v s hs w)
  | ite _ ih => exact .ite (ih w)
  | add post => exact .add (w _ _ post)
  | div nonzero post => exact .div nonzero (w _ _ post)
  | rand pos post => exact .rand pos (fun i lo hi => w _ _ (post i lo hi))
  | ref post => exact .ref (fun p free => w _ _ (post p free))
  | get found post => exact .get found (w _ _ post)
  | set allocated post => exact .set allocated (w _ _ post)
  | free allocated post => exact .free allocated (w _ _ post)

/-!
둘째, 더 큰 힙에서도 같은 평가를 할 수 있다. `s`에서 `t`가 평가되고 `f`가 `s`와 서로소이면, `s`와 `f`의
합집합에서도 `t`가 평가된다. 평가가 끝난 힙에도 `f`가 바뀌지 않은 채 나머지와 서로소로 남아 있다. 사후 조건
`hstar (Q v) (· = f)`가 이를 나타낸다.

눈여겨볼 경우는 다음과 같다.

  - `letIn`: `t`에 대한 귀납 가정에 따르면 각 결과의 힙도 어떤 부분 `s'`과 같은 프레임 `f`로 이루어진다.
    `u`에 대한 귀납 가정에 필요한 것이 바로 이것이다.
  - `ref`: 합집합에서 할당되지 않은 위치는 `s`에서도 할당되지 않았고 프레임에도 없다. 따라서 새 셀은 `f`와
    서로소다.
  - `set`과 `free`: 위치가 `s`에 속하므로 프레임에는 없다. `update_union`과 `remove_union` 등식에 따라 합집합에서
    한 갱신이나 삭제는 `s`에만 영향을 준다.
-/

theorem eval_frame {s : Heap} {t : Trm} {Q : Post} (run : Eval s t Q) (f : Heap)
    (d : disjoint s f) : Eval (union s f) t (fun v => hstar (Q v) (· = f)) := by
  induction run with
  | val hv => exact .val (hstar_intro hv rfl d)
  | fixpoint hv => exact .fixpoint (hstar_intro hv rfl d)
  | appFix _ ih => exact .appFix (ih d)
  | letIn Q₁ _ _ ih₁ ih₂ =>
    apply Eval.letIn _ (ih₁ d)
    rintro v _ ⟨s', _, ds, hs, rfl, rfl⟩
    exact ih₂ v s' hs ds
  | ite _ ih => exact .ite (ih d)
  | add post => exact .add (hstar_intro post rfl d)
  | div nonzero post => exact .div nonzero (hstar_intro post rfl d)
  | rand pos post => exact .rand pos (fun i lo hi => hstar_intro (post i lo hi) rfl d)
  | ref post =>
    apply Eval.ref
    intro p free
    have notS : ¬ indom _ p := fun h => free (indom_union_left h)
    have notF : f.get p = none :=
      Classical.byContradiction fun h => free ((indom_union_eq ..).mpr (.inr h))
    rw [update_union]
    exact hstar_intro (post p notS) rfl (disjoint_update _ d notF)
  | get found post => exact .get (get_union_of_some found) (hstar_intro post rfl d)
  | set allocated post =>
    apply Eval.set (indom_union_left allocated)
    rw [update_union]
    exact hstar_intro post rfl (disjoint_update _ d ((d _).resolve_left allocated))
  | free allocated post =>
    apply Eval.free (indom_union_left allocated)
    rw [remove_union _ _ _ ((d _).resolve_left allocated)]
    exact hstar_intro post rfl (disjoint_remove _ d)

/-!
### 구조 규칙

귀결 규칙은 `eval_conseq`에서, 프레임 규칙은 `eval_frame`에서 나온다.
-/

theorem triple_conseq {t : Trm} {P P' : Hprop} {Q Q' : Post} (pre : himpl P P')
    (run : triple t P' Q') (post : qimpl Q' Q) : triple t P Q :=
  fun s hs => eval_conseq (run s (pre s hs)) post

theorem triple_frame {t : Trm} {P : Hprop} {Q : Post} (F : Hprop) (run : triple t P Q) :
    triple t (hstar P F) (fun v => hstar (Q v) F) := by
  rintro _ ⟨s, f, d, ps, ff, rfl⟩
  apply eval_conseq (eval_frame (run s ps) f d)
  exact fun v => himpl_frame_r _ (fun _ e => e ▸ ff)

/-!
나머지 두 규칙은 사전 조건에서 존재 한정자와 순수 명제를 꺼낸다. 이 규칙들은 의미론과 무관하다.
-/

theorem triple_hexists {α : Sort u} {t : Trm} {J : α → Hprop} {Q : Post}
    (run : ∀ x, triple t (J x) Q) : triple t (hexists J) Q :=
  fun s ⟨x, hx⟩ => run x s hx

theorem triple_hpure {t : Trm} {p : Prop} {P : Hprop} {Q : Post}
    (run : p → triple t P Q) : triple t (hstar (hpure p) P) Q := by
  intro s hs
  obtain ⟨hp, holds⟩ := (hstar_pure_l _ _ _).mp hs
  exact run hp s holds

/-!
### 항에 대한 추론 규칙

언어의 구문마다 규칙이 하나씩 있으며, 각 규칙은 `Eval`의 해당 생성자에서 바로 나온다. 값에 대한 규칙의 사전
조건은 `Q v`다. 사전 조건이 다른 힙 술어라면 `triple_conseq`와 함께 쓰면 된다.
-/

theorem triple_val (v : Val) (Q : Post) : triple (.val v) (Q v) Q :=
  fun _ hv => .val hv

example {v : Val} {P : Hprop} {Q : Post} (h : himpl P (Q v)) : triple (.val v) P Q :=
  triple_conseq h (triple_val v Q) (qimpl_refl Q)

theorem triple_fix {f x : Var} {t : Trm} {P : Hprop} {Q : Post}
    (post : himpl P (Q (.fixpoint f x t))) : triple (.fixpoint f x t) P Q :=
  fun s hs => .fixpoint (post s hs)

theorem triple_if {b : Bool} {t u : Trm} {P : Hprop} {Q : Post}
    (run : triple (if b then t else u) P Q) : triple (.ite (.val (.bool b)) t u) P Q :=
  fun s hs => .ite (run s hs)

theorem triple_app_fix {f x : Var} {t : Trm} {v : Val} {P : Hprop} {Q : Post}
    (run : triple (subst x v (subst f (.fixpoint f x t) t)) P Q) :
    triple (.app (.val (.fixpoint f x t)) (.val v)) P Q :=
  fun s hs => .appFix (run s hs)

theorem triple_let {x : Var} {t u : Trm} {P : Hprop} {Q₁ Q : Post} (first : triple t P Q₁)
    (rest : ∀ v, triple (subst x v u) (Q₁ v) Q) : triple (.letIn x t u) P Q :=
  fun s hs => .letIn Q₁ (first s hs) (fun v s' hs' => rest v s' hs')

/-!
### 기본 연산의 명세

산술 연산은 힙에 접근하지 않으므로 사전 조건이 `hempty`다. 사후 조건은 결과에 관한 순수 명제다. 이 명세에는
연산이 사용하는 것만 나온다. 더 큰 힙으로 확장하는 일은 프레임 규칙이 맡는다.
-/

theorem triple_add (a b : Int) : triple (binary .add (.int a) (.int b)) hempty
    (fun r => hpure (r = .int (a + b))) :=
  fun _ hs => .add ⟨rfl, hs⟩

theorem triple_div {b : Int} (a : Int) (nonzero : b ≠ 0) :
    triple (binary .div (.int a) (.int b)) hempty (fun r => hpure (r = .int (Int.tdiv a b))) :=
  fun _ hs => .div nonzero ⟨rfl, hs⟩

theorem triple_rand {n : Int} (pos : n > 0) : triple (unary .rand (.int n)) hempty
    (fun r => hpure (∃ i, r = .int i ∧ 0 ≤ i ∧ i < n)) :=
  fun _ hs => .rand pos (fun i lo hi => ⟨⟨i, rfl, lo, hi⟩, hs⟩)

/-!
메모리 연산의 명세도 같은 방식으로 셀 하나만 가지고 적는다.
-/

theorem triple_ref (v : Val) : triple (unary .ref v) hempty
    (fun r => hexists (fun p => hstar (hpure (r = .loc p)) (hsingle p v))) := by
  rintro s (rfl : s = empty)
  apply Eval.ref
  intro p _
  refine ⟨p, (hstar_pure_l _ _ _).mpr ⟨rfl, ?_⟩⟩
  exact update_empty _ _

theorem triple_get (v : Val) (p : Loc) : triple (unary .get (.loc p)) (hsingle p v)
    (fun r => hstar (hpure (r = v)) (hsingle p v)) := by
  rintro s (rfl : s = single p v)
  exact Eval.get (by simp) ((hstar_pure_l _ _ _).mpr ⟨rfl,rfl⟩)

theorem triple_set (old v : Val) (p : Loc) :
    triple (binary .set (.loc p) v) (hsingle p old) (fun _ => hsingle p v) := by
  rintro s (rfl : s = single p old)
  exact Eval.set ((indom_single_eq ..).mpr rfl) (update_single p v old)

theorem triple_free (v : Val) (p : Loc) :
    triple (unary .free (.loc p)) (hsingle p v) (fun _ => hempty) := by
  rintro s (rfl : s = single p v)
  exact Eval.free ((indom_single_eq ..).mpr rfl) (remove_single p v)

/-!
`set`과 `free`에 대해서는 결과가 unit 값이라는 사실까지 명세에 적을 수 있다. 이름 끝에 프라임을 붙인 다음
변형이 정보를 더 많이 담고 있다.
-/

theorem triple_set' (old v : Val) (p : Loc) :
    triple (binary .set (.loc p) v) (hsingle p old)
      (fun r => hstar (hpure (r = .unit)) (hsingle p v)) := by
  rintro s (rfl : s = single p old)
  exact Eval.set ((indom_single_eq ..).mpr rfl)
    ((hstar_pure_l _ _ _).mpr ⟨rfl, update_single p v old⟩)

theorem triple_free' (v : Val) (p : Loc) :
    triple (unary .free (.loc p)) (hsingle p v) (fun r => hpure (r = .unit)) := by
  rintro s (rfl : s = single p v)
  exact Eval.free ((indom_single_eq ..).mpr rfl) ⟨rfl, remove_single p v⟩

/-!
## 증명 예제

마지막으로 검증할 함수는 다음과 같다.

```
let incr p =
  let n = !p in
  let m = n + 1 in
  p := m
```

마지막으로 참조의 내용을 1 증가시키는 함수 `incr`를 검증한다. OCaml로 쓰면 위와 같다. 이 증명에 대한 설명은
`Rules` 장을 참고하자.

`incr`는 구문 트리로 직접 정의한다.
-/

def incr : Val :=
  .fixpoint "f" "p"
    (.letIn "n" (.app (.val (.prim .get)) (.var "p"))
      (.letIn "m" (.app (.app (.val (.prim .add)) (.var "n")) (.val (.int 1)))
        (.app (.app (.val (.prim .set)) (.var "p")) (.var "m"))))

/-!
이 명세는 내용이 `n`인 참조 `p`를 받으면 함수가 끝나고 내용이 `n + 1`이 된다는 뜻이다.

증명에서는 추론 규칙을 하나씩 직접 적용한다. 함수 적용이나 let 바인딩을 처리할 때마다 `simp only [subst, ...]`가
변수 이름을 비교하며 치환을 계산한다. 이어서 `triple_hpure`가 중간 결과에 관한 등식을 꺼내고, `rintro rfl`이
결과를 그 값으로 바꾼다. 프레임 규칙은 한 번 쓴다. 덧셈은 셀 `p`를 언급하지 않으므로 이 셀이 프레임이 된다.
-/

theorem triple_incr (p : Loc) (n : Int) :
    triple (.app (.val incr) (.val (.loc p))) (hsingle p (.int n))
      (fun _ => hsingle p (.int (n + 1))) := by
  apply triple_app_fix
  simp only [subst, String.reduceEq, reduceIte]
  apply triple_let (triple_get (.int n) p)
  intro n'
  apply triple_hpure
  rintro rfl
  simp only [subst, String.reduceEq, reduceIte]
  apply triple_let
  · refine triple_conseq ?_ (triple_frame (hsingle p (.int n)) (triple_add n 1)) (qimpl_refl _)
    rw [hstar_hempty_l]
    exact himpl_refl _
  intro m'
  apply triple_hpure
  rintro rfl
  simp only [subst, reduceIte]
  exact triple_set (.int n) (.int (n + 1)) p

/-!
증명이 완성되었다. 이 증명이 의존하는 공리는 Lean의 표준 공리 세 가지뿐이다.
-/

#print axioms triple_incr
-- ==> 'SLF.LibSepMinimal.triple_incr' depends on axioms: [propext, Classical.choice, Quot.sound]

end SLF.LibSepMinimal
