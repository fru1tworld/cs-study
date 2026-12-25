import SoftwareFoundation.«06_SLF».ch07_Wand

/-!
# 힙 함의 단순화

분리 논리로 프로그램을 검증하다 보면 양변이 거의 같은 힙을 기술하는 힙 함의 `himpl H1 H2`가 많이 나온다.
항의 순서가 다르거나, 빈 힙 술어가 남아 있거나, 오른쪽에 값을 대입해야 할 존재 한정자가 있는 정도다. 이런
힙 함의를 손으로 증명하는 일은 길고 지루하다. 원래 강의에서는 `xsimpl`이라는 큰 전술이 이 일을 맡는다.

이 파일에서는 `xsimpl`의 바탕이 되는 생각을 설명하고, 각 단계를 정당화하는 보조정리를 Lean으로 진술하고
증명한다. 그 단계 중 일부를 자동화하는 작은 전술도 제공한다.

  - `slf_rew_heap`은 `hstar`로 만든 식을 정규화한다.
  - `slf_xsimpl`은 순서만 바꾸면 양변이 같아지는 힙 함의를 증명한다.
  - `slf_xpull`은 왼쪽에 있는 존재 한정자와 순수 명제를 꺼낸다.
  - `slf_xcancel P`는 양변에서 힙 술어 `P`를 소거한다.
  - `slf_xchange`는 왼쪽의 일부 힙 술어를, 그 술어들이 함의하는 다른 술어로 바꾼다.

원래 전술이 하는 일을 설명한 명세는 다음 문헌의 마지막 부록에 있다.
<http://www.chargueraud.org/research/2020/seq_seplogic/seq_seplogic.pdf>
-/

namespace SLF.LibSepSimpl

open SLF.LibSepReference SLF.Wand

/-!
### 자동화된 것과 아닌 것

이 전술들은 원래의 `xsimpl`보다 훨씬 약하다. 구체적으로는 다음과 같다.

  - 어떤 항을 어떤 순서로 소거할지 스스로 정하는 전술은 없다. 소거할 항은 사용자가 `slf_xcancel`에 하나씩
    지정한다.
  - 오른쪽의 존재 한정자에 값을 자동으로 대입하는 전술은 없다. 사용자가 `himpl_hexists_r`를 적용한다. 이때
    값을 직접 줄 수도 있고, 자리만 비워 두었다가 뒤의 소거 단계에서 채울 수도 있다.
  - 오른쪽의 순수 명제는 사용자가 처리한다.
  - 분리 함의는 자동으로 소거하지 않는다. 사용자가 `hwand_cancel`을 넘겨 `slf_xchange`를 부른다.
  - 자원을 버리는 데 쓰는 힙 술어, 즉 원래 강의에서 `\Top`과 `\GC`로 쓰는 술어는 여기서 다루지 않는다. 그중
    `\GC`는 `Affine` 장에서 `hgc`로 정의하고 성질을 증명한다.
-/

/-!
### 표기

예제에서는 `Wand` 장과 같은 지역 표기를 쓴다. 분리 논리곱이 분리 함의보다 강하게 결합하고, 분리 함의는
힙 함의보다 강하게 결합한다.
-/

local infixr:65 " ⋆ " => hstar
local infixr:60 " -⋆ " => hwand
local infix:50 " ⊢ₕ " => himpl

/-!
## 사용하는 법칙

단순화 단계는 힙 술어를 구체적으로 어떻게 정의했는지에 의존하지 않는다. 아래 법칙만 사용하며, 이 법칙들은
분리 논리의 여러 변형에서 성립한다. 그래서 원래 전술은 이 법칙들을 매개변수로 받도록 만들어졌다. 여기서는
`LibSepReference`와 `Wand`의 힙 술어를 바로 사용하며, 필요한 법칙은 모두 그 두 파일에서 증명했다.

  - 힙 함의는 순서 관계다. `himpl_refl`, `himpl_trans`, `himpl_antisymm`
  - 분리 논리곱과 빈 힙 술어는 가환 모노이드를 이룬다. `hstar_comm`, `hstar_assoc`, `hstar_hempty_l`,
    `hstar_hempty_r`
  - 분리 논리곱은 힙 함의에 대해 단조롭다. `hstar_mono`, `himpl_frame_l`, `himpl_frame_r`
  - 한정자와 순수 명제에는 도입 규칙과 제거 규칙이 있다. `himpl_hexists_l`, `himpl_hexists_r`,
    `himpl_hforall_r`, `hstar_pure_l`. 분리 논리곱과 존재 한정자는 순서를 바꿀 수 있다. `hstar_hexists`
  - 분리 함의는 `hwand_equiv`로 특징지어지며, `hwand_cancel`, `hwand_curry_eq`, `hwand_hempty_l`이 여기서
    나온다. 사후 조건에 대해서는 `qwand_equiv`와 `qwand_specialize`가 있다.

여기에 몇 가지 변형을 더한다. 힙 술어 사이의 등식은 양쪽 방향의 힙 함의로 쓸 수 있다.
-/

theorem himpl_of_eq {P Q : Hprop} (h : P = Q) : himpl P Q := h ▸ himpl_refl P

theorem himpl_of_eq_sym {P Q : Hprop} (eq : Q = P) : himpl P Q := himpl_of_eq eq.symm

/-!
사후 조건 사이의 함의도 순서 관계다.
-/

theorem qimpl_refl (Q : Post) : qimpl Q Q := fun _ => himpl_refl _

theorem qimpl_trans {P Q R : Post} (pq : qimpl P Q) (qr : qimpl Q R) : qimpl P R :=
  fun v => himpl_trans (pq v) (qr v)

theorem qimpl_antisym {P Q : Post} (pq : qimpl P Q) (qp : qimpl Q P) : P = Q :=
  funext fun v => himpl_antisymm (pq v) (qp v)

/-!
다음 두 보조정리는 분리 논리곱의 단조성과, 여러 항으로 된 분리 논리곱에서 맨 앞의 두 항을 맞바꾸는
성질이다.
-/

theorem himpl_frame_lr {A B C D : Hprop} (ac : himpl A C) (bd : himpl B D) :
    himpl (hstar A B) (hstar C D) := by
  rintro _ ⟨h, j, disj, ah, bj, rfl⟩
  exact ⟨h, j, disj, ac h ah, bd j bj, rfl⟩

theorem hstar_comm_assoc (P Q R : Hprop) : hstar P (hstar Q R) = hstar Q (hstar P R) :=
  hstar_left_comm P Q R

/-!
## 정규화

첫 번째 생각은 힙 술어를 표준형으로 만드는 것이다. 분리 논리곱은 오른쪽으로 묶고 빈 힙 술어 `hempty`는
없앤다.
-/

theorem star_post_empty (Q : α → Hprop) : (fun v => hstar (Q v) hempty) = Q :=
  funext fun v => hstar_hempty_r (Q v)

macro "slf_rew_heap" : tactic =>
  `(tactic| simp only [hstar_assoc,hstar_hempty_l,hstar_hempty_r,star_post_empty,hwand_hempty_l])

example (P Q R : Hprop) : (P ⋆ hempty) ⋆ (Q ⋆ (hempty -⋆ R)) ⊢ₕ P ⋆ Q ⋆ R := by
  slf_rew_heap
  exact himpl_refl _

/-!
`slf_xsimpl` 전술은 한 걸음 더 나아가 교환법칙까지 써서 양변의 항을 각각 정렬한다. 양변을 이루는 항이 같다면
두 식이 똑같아지므로 목표가 풀린다.
-/

abbrev Hparts := Hprop × Hprop × Hprop

def Hparts.pred (parts : Hparts) : Hprop :=
  hstar parts.1 (hstar parts.2.1 parts.2.2)

def Xsimpl (left right : Hparts) := himpl (Hparts.pred left) (Hparts.pred right)

macro "slf_xsimpl" : tactic =>
  `(tactic| simp only [Xsimpl, Hparts.pred, hstar_assoc, hstar_left_comm, hstar_comm,
    hstar_hempty_l, hstar_hempty_r, hstar_pure_l, hstar_pure_r, himpl_refl])

example (P Q R S : Hprop) : P ⋆ (Q ⋆ hempty) ⋆ R ⋆ S ⊢ₕ S ⋆ R ⋆ Q ⋆ P := by slf_xsimpl

/-!
(`Hparts`와 `Xsimpl`의 정의는 전이 보조정리를 다루는 절에서 설명한다.)

다른 항이 남아 있으면 양변에 공통된 항이 있어도 소거하지 않는다. 이때는 목표의 항 순서만 바꾸며, 바꿀
것이 없으면 실패한다.
-/

example (P Q R : Hprop) (h : Q ⊢ₕ R) : P ⋆ Q ⊢ₕ P ⋆ R := by
  fail_if_success slf_xsimpl
  exact himpl_frame_r P h

/-!
### 리스트로 보는 분리 논리곱

분리 논리곱의 순서를 바꾸는 일은 리스트로 생각하면 이해하기 쉽다. 함수 `hstars`는 힙 술어의 리스트를
하나로 합친다.
-/

def hstars : List Hprop → Hprop
  | [] => hempty
  | H :: hs => hstar H (hstars hs)

example (P Q R : Hprop) : hstars [P, Q, R] = P ⋆ Q ⋆ R ⋆ hempty := rfl

theorem hstars_append (l r : List Hprop) : hstars (l ++ r) = hstar (hstars l) (hstars r) := by
  induction l with
  | nil => simp [hstars, hstar_hempty_l]
  | cons H hs ih => simp [hstars, ih, hstar_assoc]

/-!
리스트를 뒤집어도 힙 술어는 바뀌지 않는다. 원래 전술은 처리한 항을 역순으로 쌓아 두었다가 이 성질을 써서
처음 순서로 되돌린다.
-/

theorem hstars_flip (hs : List Hprop) : hstars hs.reverse = hstars hs := by
  induction hs with
  | nil => rfl
  | cons p ps ih =>
    simp only [List.reverse_cons, hstars_append, hstars, ih, hstar_hempty_r]
    exact hstar_comm _ _

/-!
어느 깊이에 있는 항이든 나머지 항의 순서를 유지한 채 맨 앞으로 옮길 수 있다. 리스트에 대한 명제 하나로
모든 위치를 다룰 수 있다.
-/

theorem hstars_pick (pre : List Hprop) (element : Hprop) (post : List Hprop) :
    hstars (pre ++ element :: post) = hstar element (hstars (pre ++ post)) := by
  simp only [hstars_append,hstars]
  exact hstar_left_comm _ _ _

example (P Q R S : Hprop) : hstars [P, Q, R, S] = hstars [R, P, Q, S] :=
  hstars_pick [P, Q] R [S]

/-!
## 왼쪽에서 꺼내기

두 번째 생각은 왼쪽에서 메모리에 관한 서술이 아닌 것을 모두 꺼내는 것이다. 왼쪽의 존재 한정자 `hexists J`는
문맥의 변수가 되고, 순수 명제 `hpure p`는 가정 `p`가 된다. 이 단계는 목표가 증명 가능한지 여부를 바꾸지
않으므로 언제 적용해도 안전하다. 여기서 도입한 변수와 사실이 오른쪽에 값을 대입할 때 필요할 수 있으므로
가장 먼저 수행하는 것이 좋다.
-/

theorem himpl_hstar_hpure_left {p : Prop} {P Q : Hprop} (under : p → himpl P Q) :
    himpl (hstar (hpure p) P) Q := by
  intro h hp
  obtain ⟨proof, holds⟩ := (hstar_pure_l _ _ _).mp hp
  exact under proof h holds

/-!
어느 깊이에 있는 항이든 꺼낼 수 있도록, 순수 명제를 그 증명에 대한 존재 한정으로 본다. 그러면 존재
한정자를 분리 논리곱 밖으로 옮기는 한 가지 규칙만 양쪽 방향으로 준비하면 된다.
-/

theorem hpure_eq_hexists (p : Prop) : hpure p = hexists (fun _ : p => hempty) :=
  himpl_antisymm (fun _ ⟨hp, he⟩ => ⟨hp, he⟩) (fun _ ⟨hp, he⟩ => ⟨hp, he⟩)

theorem hstar_hexists_r {α : Sort u} (P : Hprop) (J : α → Hprop) :
    hstar P (hexists J) = hexists (fun x => hstar P (J x)) := by
  rw [hstar_comm, hstar_hexists]
  exact congrArg hexists (funext fun x => hstar_comm _ _)

/-!
`slf_xpull` 전술은 이 등식들로 왼쪽을 다시 쓴 뒤 한정자를 모두 도입한다. 오른쪽은 건드리지 않지만 예외가 하나
있다. 오른쪽이 전칭 한정 `hforall J`이면 그 변수도 도입한다. 새 변수와 가정의 이름은 직접 쓸 수 없으므로
`rename_i`로 이름을 붙인다.
-/

macro "slf_xpull" : tactic => `(tactic| (
  try (conv => arg 1; simp only [hpure_eq_hexists, hstar_hexists, hstar_hexists_r,
    hstar_assoc, hstar_hempty_l, hstar_hempty_r])
  repeat (with_reducible first
    | refine SLF.LibSepReference.himpl_hexists_l (fun _ => ?_)
    | refine SLF.LibSepReference.himpl_hforall_r (fun _ => ?_))))

example (P Q : Hprop) (J : Int → Hprop) :
    P ⋆ (Q ⋆ hexists fun n => hpure (n = 3) ⋆ J n) ⊢ₕ P ⋆ Q ⋆ J 3 := by
  slf_xpull
  rename_i n eq
  subst eq
  exact himpl_refl _

/-!
왼쪽에 모순이 있으면 어떤 힙 함의든 증명된다.
-/

example (P Q R : Hprop) : P ⋆ hpure False ⋆ Q ⊢ₕ R := by
  slf_xpull
  contradiction

/-!
항등 함수 `protect`는 전술이 안을 들여다보지 않아야 할 항을 표시한다. 원래 강의의 추출 전술은 오른쪽을
`protect`로 가려 둔다. `slf_xpull`은 힙 함의의 첫 번째 인수만 다시 쓰므로 이 표시가 필요 없다.
-/

def protect (x : α) := x

theorem xpull_protect {P Q : Hprop} (h : himpl P (protect Q)) : himpl P Q := h

/-!
## 소거

세 번째 생각은 양변에 모두 나오는 항을 소거하는 것이다. 순서를 바꾸어 왼쪽을 `P ⋆ F`로, 오른쪽을 `P ⋆ G`로
쓸 수 있다면 프레임 성질에 따라 `F ⊢ₕ G`만 증명하면 된다.
-/

theorem himpl_cancel {H K P F G : Hprop} (left : H = hstar P F) (right : K = hstar P G)
    (rest : himpl F G) : himpl H K := by
  rw [left, right]
  exact himpl_frame_r P rest

/-!
값을 꺼내는 단계와 달리 소거는 언제나 안전하지는 않다. 소거한 항이 나머지를 증명하는 데 필요할 수도 있기
때문이다. 아래에서 첫 번째 힙 함의는 성립하지만, 양변에서 `P`를 소거하면 일반적으로 거짓인 두 번째 힙 함의가
남는다.
-/

example (P Q : Hprop) : P ⋆ (P -⋆ (P ⋆ Q)) ⊢ₕ P ⋆ Q := hwand_cancel P (P ⋆ Q)

example : ¬ ∀ P Q : Hprop, (P -⋆ (P ⋆ Q)) ⊢ₕ Q := by
  intro wrong
  have isEmpty := wrong (hpure False) hempty (SLF.LibSepFmap.single 0 .unit)
    (fun _ _ ⟨contra, _⟩ => contra.elim)
  have atZero := congrArg (fun h => h.get 0) isEmpty
  simp [SLF.LibSepFmap.empty] at atZero

/-!
이제 힙 술어 `H`에서 `P`를 찾는 일, 즉 `?F`를 모르는 채로 `H = hstar P ?F`를 증명하는 일이 남았다. 다음
보조정리들은 `H`를 왼쪽부터 훑는 탐색 과정을 나타낸다. `P`가 첫 항이거나, 마지막 항이거나, `H` 전체이거나,
아니면 첫 항을 건너뛰고 계속 찾는다. 찾으려는 술어 자체가 `A ⋆ B` 꼴이면 먼저 `A`를 찾고 나머지에서 `B`를
찾는다.
-/

theorem hstars_find_here (P F : Hprop) : hstar P F = hstar P F := rfl

theorem hstars_find_last (A P : Hprop) : hstar A P = hstar P A := hstar_comm A P

theorem hstars_find_all (P : Hprop) : P = hstar P hempty := (hstar_hempty_r P).symm

theorem hstars_find_skip {A B P F : Hprop} (h : B = hstar P F) :
    hstar A B = hstar P (hstar A F) := by rw [h, hstar_left_comm]

theorem hstars_find_split {H A B F G : Hprop} (first : H = hstar A G) (second : G = hstar B F) :
    H = hstar (hstar A B) F := by rw [first, second, hstar_assoc]

macro "slf_hstars_find" : tactic => `(tactic| (
  try (conv => lhs; simp only [hstar_assoc])
  repeat (with_reducible first
    | apply hstars_find_split
    | exact hstars_find_here _ _
    | exact hstars_find_last _ _
    | exact hstars_find_all _
    | apply hstars_find_skip)
  done))

/-!
`slf_xcancel P` 전술은 양변에서 이 탐색을 실행하고 `F ⊢ₕ G`를 목표로 남긴다. 남은 항의 순서는 바뀌지 않는다.
한쪽에 `P`가 없으면 풀리지 않은 목표를 보고하며 실패한다.
-/

macro "slf_xcancel" P:term:max : tactic => `(tactic|
  refine himpl_cancel (P := $P) (by slf_hstars_find) (by slf_hstars_find) ?_)

example (P Q R S T : Hprop) (h : P ⊢ₕ T) : P ⋆ Q ⋆ R ⋆ S ⊢ₕ S ⋆ R ⋆ T ⋆ Q := by
  slf_xcancel Q -- P ⋆ R ⋆ S ⊢ₕ S ⋆ R ⋆ T
  slf_xcancel S -- P ⋆ R ⊢ₕ R ⋆ T
  slf_xcancel R -- P ⊢ₕ T
  exact h

/-!
## 존재 한정자에 값 대입하기

마지막 생각은 오른쪽에 있는 존재 한정자에 관한 것이다. 처리하는 방법은 두 가지다. 대입할 값을 알고 있다면
직접 주면 된다.
-/

theorem xsimpl_demo_hint (P : Hprop) (Q : Int → Hprop) (canChange : himpl (Q 4) (Q 3)) :
    himpl (hstar P (Q 4)) (hexists (fun x => hstar (Q x) P)) := by
  intro h hh
  refine ⟨3, ?_⟩
  change hstar (Q 3) P h
  rw [hstar_comm]
  exact hstar_mono (himpl_refl _) canChange h hh

/-!
위 증명은 힙을 직접 다룬다. 이 파일의 전술을 쓰면 같은 증명이 다음과 같이 바뀐다.
-/

example (P : Hprop) (Q : Int → Hprop) (canChange : Q 4 ⊢ₕ Q 3) :
    P ⋆ Q 4 ⊢ₕ hexists fun x => Q x ⋆ P := by
  apply himpl_hexists_r 3
  slf_xcancel P
  exact canChange

/-!
그렇지 않으면 값을 정하지 않은 채 두고 소거 단계에서 찾게 할 수 있다. 아래에서 `apply himpl_hexists_r`는
`x`를 미지수 `?x`로 바꾼다. 패턴 `(Q _)`는 왼쪽에서 `Q 4`와 맞고, 이어서 오른쪽의 `Q ?x`와도 맞아야 하므로
`?x`가 정해진다. 미지수는 그것이 분명하게 드러나는 항으로 정하는 것이 좋다. 패턴에 맞는 항이 여럿이면
가장 먼저 찾은 항을 고르므로 엉뚱한 항이 선택될 수 있다.
-/

example (P : Hprop) (Q : Int → Hprop) : P ⋆ Q 4 ⊢ₕ hexists fun x => Q x ⋆ P := by
  apply himpl_hexists_r
  slf_xcancel (Q _)
  exact himpl_refl _

/-!
### 표현 술어

같은 방법을 표현 술어에도 쓴다. 힙 술어 `repr (R X) p`는 표현 술어 `R`에 따라 논리적 값 `X`가 `p`에 있는 힙
구조를 기술한다는 뜻이다. `R X p`를 다르게 쓴 것일 뿐이다.
-/

def repr (S : α → Hprop) (x : α) := S x

theorem repr_eq (S : α → Hprop) (x : α) : repr S x = S x := rfl

/-!
이렇게 쓰면 구문만 보고도 어느 포인터 `p`에 관한 술어인지 알 수 있다. 양변이 같은 포인터의 구조를 소유한다면,
한쪽의 논리적 값을 아직 모르더라도 두 서술을 통일해야 한다.
-/

example (p q : Int) (R : Int → Int → Hprop) :
    repr (R 3) p ⋆ repr (R 4) q ⊢ₕ
      hexists fun n => hexists fun m => repr (R m) q ⋆ repr (R n) p := by
  apply himpl_hexists_r
  apply himpl_hexists_r
  slf_xcancel (repr (R _) p)
  slf_xcancel (repr (R _) q)
  exact himpl_refl _

/-!
포인터 자체를 모를 때는 소거 순서가 중요하다. 아래의 오른쪽에서 포인터 `q`는 `p`에 대한 서술이 정해 주므로
`p`에 관한 항을 먼저 소거해야 한다.
-/

example (p r : Int) (R : Int → Int → Hprop) :
    repr (R 3) r ⋆ repr (R r) p ⊢ₕ hexists fun q => repr (R q) p ⋆ repr (R 3) q := by
  apply himpl_hexists_r
  slf_xcancel (repr (R _) p)
  exact himpl_refl _

/-!
항등 표현 술어 `Id`는 값을 자기 자신과 관련짓는다. `repr (Id X) x`는 `X = x`일 때 빈 힙에서 성립한다.
-/

def Id (X x : α) : Hprop := hpure (X = x)

theorem repr_id (X x : α) : repr (Id X) x = hpure (X = x) := rfl

/-!
## 분리 함의

오른쪽의 분리 함의는 `hwand_equiv`로 도입한다. `F ⊢ₕ P -⋆ Q`를 증명하려면 왼쪽에 `P`를 더하고 `Q`를
증명한다.
-/

theorem xsimpl_demo_hwand_r (P Q R : Hprop) :
    himpl (hstar P Q) (hstar P (hwand R (hstar Q R))) := by
  apply hstar_mono (himpl_refl P)
  refine hwand_equiv.mpr ?_
  rw [hstar_comm]
  exact himpl_refl _

/-!
사후 조건에도 같은 규칙이 있다. 이때는 결과 값도 함께 도입한다.
-/

example (P Q : Hprop) (Q₁ : Post) : P ⋆ Q ⊢ₕ P ⋆ qwand Q₁ (fun v => Q₁ v ⋆ Q) := by
  slf_xcancel P
  refine qwand_equiv.mpr (fun v => ?_)
  exact himpl_refl _

/-!
왼쪽의 분리 함의는 `P ⋆ (P -⋆ Q) ⊢ₕ Q`라는 `hwand_cancel`로 제거한다. 이는 다음에 설명할 연산의 특수한
경우다.

## 교체

_교체_ 단계는 힙 함의의 왼쪽을 다시 쓴다. 순서를 바꾸어 `A ⋆ F ⊢ₕ K` 꼴로 만들 수 있는 목표에 힙 함의
`A ⊢ₕ B`를 적용해 목표를 `B ⋆ F ⊢ₕ K`로 바꾼다.
-/

theorem himpl_change {H K A B F : Hprop} (imp : himpl A B) (found : H = hstar A F)
    (rest : himpl (hstar B F) K) : himpl H K := by
  rw [found]
  exact himpl_trans (himpl_frame_l F imp) rest

/-!
`slf_xchange h` 전술은 `A ⊢ₕ B`의 증명을 받는다. `slf_xcancel`과 같은 방법으로 `A`를 찾아 교체한 다음, 그
결과에 `slf_xsimpl`을 실행한다. 그러면 목표가 풀리거나 항이 정렬된 상태로 남는다.
-/

macro "slf_xchange" proof:term : tactic => `(tactic|
  (refine himpl_change $proof (by slf_hstars_find) ?_; try slf_xsimpl))

example (P Q R S : Hprop) (h : P ⊢ₕ Q ⋆ R) : S ⋆ P ⊢ₕ R ⋆ S ⋆ Q := by slf_xchange h

/-!
결론이 힙 함의인 보조정리라면 한정자나 분리 함의에 관한 것까지 무엇이든 쓸 수 있다.
-/

example (P Q : Hprop) (J : Int → Hprop) : P ⋆ hforall J ⋆ Q ⊢ₕ J 2 ⋆ P ⋆ Q := by
  slf_xchange (hforall_specialize J 2)

example (P Q R S : Hprop) : (P -⋆ (Q -⋆ R)) ⋆ P ⋆ S ⊢ₕ Q -⋆ (R ⋆ S) := by
  refine hwand_equiv.mpr ?_
  slf_xchange (hwand_cancel P (Q -⋆ R))
  slf_xchange (hwand_cancel Q R)

example (P Q R S T : Hprop) :
    P ⋆ Q ⋆ ((P ⋆ R) -⋆ (S -⋆ T)) ⋆ (Q -⋆ R) ⋆ S ⊢ₕ T := by
  slf_xchange (hwand_cancel Q R)
  slf_xchange (hwand_cancel (P ⋆ R) (S -⋆ T))
  slf_xchange (hwand_cancel S T)

/-!
어떤 가정으로 항 하나가 모순이 된다면, 교체한 뒤 꺼내면 목표가 풀린다.
-/

example (P Q : Hprop) (h : P ⊢ₕ hpure False) : P ⋆ Q ⊢ₕ hpure False := by
  slf_xchange h
  slf_xpull
  contradiction

/-!
## 전이 보조정리

지금까지의 전술은 힙 함의를 바로 다시 쓴다. 원래의 `xsimpl`은 구성이 다르다. 항을 하나씩 처리하는 기계처럼
동작하며, 어디까지 진행했는지를 목표 안에 기록한다. 이 절에서는 이 기계의 상태와 주요 전이를 정당화하는
보조정리를 살펴본다. 이 파일의 전술은 이 보조정리들을 쓰지 않지만, 각 단계의 정확한 의미는 여기서 볼 수
있다.

상태는 힙 술어 세 개의 묶음 두 개로 이루어지며, 묶음 하나가 한쪽 변을 나타낸다.
-/

example (left right : Hparts) :
    Xsimpl left right =
      (left.1 ⋆ left.2.1 ⋆ left.2.2 ⊢ₕ right.1 ⋆ right.2.1 ⋆ right.2.2) := rfl

/-!
`Xsimpl (a, w, t) (b, g, u)`에서 각 부분의 뜻은 다음과 같다.

  - `a`는 왼쪽에서 정리를 마친 항들이다.
  - `w`는 왼쪽의 분리 함의들이다.
  - `t`는 왼쪽에서 아직 처리하지 않은 항들이다.
  - `b`는 오른쪽에서 정리를 마친 항들이다.
  - `g`는 원래 강의에서 `\Top`과 `\GC`를 모아 두는 자리다.
  - `u`는 오른쪽에서 아직 처리하지 않은 항들이다.

### 시작과 종료

처음에는 모든 항이 처리할 대상이다. 정리를 마친 항만 남으면 기계가 멈춘다.
-/

theorem xsimpl_start {P Q : Hprop}
    (run : Xsimpl (hempty,hempty,hstar P hempty) (hempty,hempty,hstar Q hempty)) : himpl P Q := by
  simpa only [Xsimpl,Hparts.pred,hstar_hempty_l,hstar_hempty_r] using run

theorem xsimpl_lr_exit_nogc {a b : Hprop} (run : himpl a b) :
    Xsimpl (a,hempty,hempty) (b,hempty,hempty) := by
  simpa only [Xsimpl,Hparts.pred,hstar_hempty_r] using run

/-!
### 한쪽 바꾸기

전이할 때 왼쪽은 더 약한 것으로, 오른쪽은 더 강한 것으로 바꿀 수 있다. 아래의 전이는 모두 이 원리에서
나온다.
-/

theorem xsimpl_trans_l {a b c : Hparts} (bc : Xsimpl b c) (ab : himpl (Hparts.pred a) (Hparts.pred b)) :
    Xsimpl a c := himpl_trans ab bc

theorem xsimpl_trans_r {left fromParts toParts : Hparts} (run : Xsimpl left fromParts)
    (post : himpl (Hparts.pred fromParts) (Hparts.pred toParts)) : Xsimpl left toParts :=
  himpl_trans run post

theorem xsimpl_trans {l₁ l₂ r₁ r₂ : Hparts} (run : Xsimpl l₂ r₂)
    (step : himpl (Hparts.pred l₂) (Hparts.pred r₂) → himpl (Hparts.pred l₁) (Hparts.pred r₁)) :
    Xsimpl l₁ r₁ := step run

/-!
### 왼쪽 처리하기

`t`의 첫 항을 살펴본다. 빈 힙 술어는 버리고, 순수 명제는 가정으로, 존재 한정자는 변수로 바꾼다.
-/

theorem xsimpl_l_hempty {a w t : Hprop} {right : Hparts} (run : Xsimpl (a,w,t) right) :
    Xsimpl (a,w,hstar hempty t) right := by simpa only [hstar_hempty_l] using run

theorem xsimpl_l_hpure {p : Prop} {a w t : Hprop} {right : Hparts}
    (run : p → Xsimpl (a,w,t) right) : Xsimpl (a,w,hstar (hpure p) t) right := by
  rintro _ ⟨a₀, rest, d, ha, ⟨w₀, t₀, dw, hw, hp, rfl⟩, rfl⟩
  obtain ⟨proof, ht⟩ := (hstar_pure_l _ _ _).mp hp
  exact run proof _ ⟨a₀, _, d, ha, ⟨w₀,t₀,dw,hw,ht,rfl⟩,rfl⟩

theorem xsimpl_l_hexists {J : α → Hprop} {a w t : Hprop} {right : Hparts}
    (run : ∀ x, Xsimpl (a,w,hstar (J x) t) right) : Xsimpl (a,w,hstar (hexists J) t) right := by
  rintro _ ⟨a₀, _, d, ha, ⟨w₀, _, dw, hw, ⟨j₀,t₀,dj,⟨x,hj⟩,ht,rfl⟩,rfl⟩,rfl⟩
  exact run x _ ⟨a₀,_,d,ha,⟨w₀,_,dw,hw,⟨j₀,t₀,dj,hj,ht,rfl⟩,rfl⟩,rfl⟩

/-!
### 오른쪽 처리하기

규칙은 왼쪽과 쌍을 이룬다. 순수 명제는 증명해야 하고 존재 한정자에는 값을 대입해야 한다.
-/

theorem xsimpl_r_hempty {a g t : Hprop} {left : Hparts} (run : Xsimpl left (a,g,t)) :
    Xsimpl left (a,g,hstar hempty t) := by simpa only [hstar_hempty_l] using run

theorem xsimpl_r_hpure {p : Prop} {a g t : Hprop} {left : Hparts}
    (hp : p) (run : Xsimpl left (a,g,t)) : Xsimpl left (a,g,hstar (hpure p) t) := by
  apply xsimpl_trans_r run
  exact hstar_mono (himpl_refl _) (hstar_mono (himpl_refl _) (fun h ht => (hstar_pure_l p t h).mpr ⟨hp,ht⟩))

theorem xsimpl_r_hexists (x : α) {J : α → Hprop} {a g t : Hprop} {left : Hparts}
    (run : Xsimpl left (a,g,hstar (J x) t)) : Xsimpl left (a,g,hstar (hexists J) t) := by
  apply xsimpl_trans_r run
  exact hstar_mono (himpl_refl _) (hstar_mono (himpl_refl _)
    (hstar_mono (fun _ hx => ⟨x,hx⟩) (himpl_refl _)))

/-!
### 양변 처리하기

양변에 모두 나오는 항은 소거한다. 두 번째 보조정리에서는 두 항이 구문상 똑같지 않으므로 서로 같다는 것을
증명해야 한다.
-/

theorem xsimpl_lr_cancel_same {P a w t b g u : Hprop} (run : Xsimpl (a,w,t) (b,g,u)) :
    Xsimpl (hstar P a,w,t) (b,g,hstar P u) := by
  have keep := hstar_mono (himpl_refl P) run
  simpa only [Xsimpl,Hparts.pred,hstar_assoc,hstar_left_comm,hstar_comm] using keep

theorem xsimpl_lr_cancel_eq {P Q a w t b g u : Hprop} (eq : P = Q)
    (run : Xsimpl (a,w,t) (b,g,u)) : Xsimpl (hstar P a,w,t) (b,g,hstar Q u) := by
  subst Q
  exact xsimpl_lr_cancel_same run

/-!
오른쪽에 분리 함의 하나만 남으면 그 전제를 왼쪽으로 옮기고 처음부터 다시 진행한다.
-/

theorem xsimpl_lr_hwand {P Q a : Hprop}
    (run : Xsimpl (hempty,hempty,hstar P a) (hempty,hempty,hstar Q hempty)) :
    Xsimpl (a,hempty,hempty) (hstar (hwand P Q) hempty,hempty,hempty) := by
  simp only [Xsimpl,Hparts.pred,hstar_hempty_l,hstar_hempty_r] at *
  exact hwand_equiv.mpr run

/-!
### 전체 실행 예

다음 증명에서는 이 기계를 손으로 한 단계씩 실행한다. 각 단계를 마친 뒤의 상태를 주석에 적었다.
-/

example (Q : Int → Hprop) :
    (hexists fun n => hpure (n = 4) ⋆ Q n) ⊢ₕ hexists fun x => Q x := by
  apply xsimpl_start
  apply xsimpl_l_hexists -- (hempty, hempty, (hpure (n = 4) ⋆ Q n) ⋆ hempty)
  intro n
  rw [hstar_assoc]
  apply xsimpl_l_hpure -- (hempty, hempty, Q n ⋆ hempty)
  rintro rfl
  apply xsimpl_r_hexists 4 -- 양변 모두 (hempty, hempty, Q 4 ⋆ hempty)
  exact himpl_refl _

end SLF.LibSepSimpl
