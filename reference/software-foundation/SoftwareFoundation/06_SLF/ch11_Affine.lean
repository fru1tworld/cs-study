import SoftwareFoundation.«06_SLF».ch10_WPsound

namespace SLF.Affine

/-
(** * Affine: Affine Separation Logic *)

* Affine: 아핀 분리 논리

Set Implicit Arguments.
From SLF Require Rules.
From SLF Require Export LibSepReference.

Implicit Types f : var.
Implicit Types b : bool.
Implicit Types v : val.
Implicit Types h : heap.
Implicit Types P : Prop.
Implicit Types H : hprop.
Implicit Types Q : val->hprop.

(* ################################################################# *)
(** * First Pass *)

* 기본 내용

(** The Separation Logic framework that we have constructed is well suited for a
    language with explicit deallocation, but cannot be used as-is for a language
    equipped with a garbage collector. As pointed out in chapter [Basic],
    there is no rule in our basic Separation Logic that allows discarding a heap
    predicate from the precondition or the postcondition. From a theoretical
    perspective, discarding predicates from the postcondition is sufficient.
    From a practical perspective, however, the user may wish to clarify the
    proof obligations by discarding predicates appearing in the precondition as
    soon as they are no longer useful.

지금까지 만든 분리 논리는 메모리를 명시적으로 해제하는 언어에 잘 맞지만, 가비지 컬렉터가 있는
언어에 그대로 쓰기에는 한계가 있다. [Basic]에서 보았듯이, 이 논리에는 사전 조건이나 사후
조건에서 힙 술어를 버리는 규칙이 없다. 이론적으로는 사후 조건에서 술어를 버릴 수 있으면
충분하다. 실제로 증명할 때는 사전 조건에 있는 술어도 더는 필요하지 않은 순간에 버려야 앞으로
무엇을 증명할지 분명해진다.

    In this chapter, we explain how to generalize the Separation Logic framework
    to support a "discard rule", which one may invoke to discard heap predicates
    from the precondition or postcondition.

이 장에서는 사전 조건이나 사후 조건에서 힙 술어를 버리는 ‘폐기 규칙’을 쓸 수 있도록 분리 논리를
일반화한다.

    The framework extended with the discard rule corresponds to an "affine"
    logic, where heap predicates may be freely discarded, as opposed to a
    "linear" logic, where heap predicates cannot be thrown away. As we argue, it
    may be interesting for a program logic to accomodate both "affine"
    predicates and "linear" predicates. We will explain how to fine tune which
    heap predicates may be freely discarded.

선형 논리에서는 힙 술어를 버릴 수 없다. 여기에 폐기 규칙을 추가해 힙 술어를 자유롭게 버릴 수
있게 한 논리가 아핀 논리다. 프로그램을 검증할 때는 아핀 술어와 선형 술어가 모두 필요할 수 있다.
어떤 힙 술어를 버려도 되는지 개별적으로 정하는 방법도 살펴본다.

    For example, even in a programming language featuring a garbage collector,
    it may be useful to ensure that every file handle opened eventually gets
    closed, or that every lock acquired is eventually released. File handles and
    locks are example of resources that may be described in Separation Logic,
    yet that one should not be allowed to discard freely.

예를 들어 가비지 컬렉터가 있는 언어에서도, 연 파일 핸들은 언젠가 닫히고 획득한 잠금은 언젠가
풀린다는 보장이 필요할 수 있다. 파일 핸들과 잠금도 분리 논리로 기술할 수 있는 자원이지만, 이들을
나타내는 술어를 마음대로 버려서는 안 된다.

    Regarding garbage-collected data, another possible approach is to require
    the programmer to integrate "free" operations defined as no-ops, to
    materialize the places where memory cells can and should be discarded. This
    approach, however, is cumbersome for freeing recursive data structures. For
    example, to free a mutable list, the programmer would need to iterate over
    the list to free its cells one by one. In contrast, with a "discard rule" in
    the program logic, the user can discard at once the representation predicate
    for the full list, without involving any form of iteration. *)

가비지 컬렉터가 관리하는 데이터에 대해서는 아무 일도 하지 않는 free 연산을 두고, 메모리 셀을
버려도 되고 또 버려야 하는 자리에 프로그래머가 그 연산을 명시하게 할 수도 있다. 다만 재귀 자료
구조를 해제할 때 번거롭다. 예를 들어 가변 리스트의 셀을 하나씩 해제하려면 리스트를 순회해야
한다. 프로그램 논리에 폐기 규칙이 있으면 순회하지 않고도 리스트 전체를 나타내는 표현 술어를 한
번에 버릴 수 있다.

(** The chapter is organized as follows:

이 장에서는 다음 내용을 차례로 살펴본다.

    - first, we recall the example illustrating the limitation of a logic
      without a discard rule for a garbage-collected language;

- 먼저 가비지 컬렉터가 있는 언어에서 폐기 규칙이 없으면 무엇이 어려운지 예제로 다시 살펴본다.
    - second, we present several versions of the "discard rule";

- 이어서 폐기 규칙을 여러 형태로 제시한다.
    - third, we show how to refine the definition of Separation Logic
      triples in such a way that the discard rules are satisfied
      for certain classes of heap predicates. *)

- 마지막으로 특정 부류의 힙 술어에 폐기 규칙이 성립하도록 분리 논리 트리플의 정의를 다듬는다.

(* ================================================================= *)
(** ** Motivation for the Discard Rule *)

** 폐기 규칙이 필요한 이유

Module MotivatingExample.
Export DemoPrograms.

(** Recall the example of the function [succ_using_incr_attempt] from chapter
    [Basic]. This function allocates a reference with contents [n], then
    increments that reference, and finally returning its contents, that is,
    [n+1]. Let us revisit this example, this time with the intention of
    establishing for it a postcondition that does not leak the existence of a
    left-over reference cell. *)

[Basic]에서 살펴본 함수 [succ_using_incr_attempt]를 떠올려 보자. 이 함수는 값이 [n]인 참조 셀을
할당하고 그 값을 1만큼 늘린 뒤, 셀에 든 [n+1]을 반환한다. 이번에는 함수가 남긴 참조 셀의 존재를
드러내지 않는 사후 조건을 증명해 보자.

Definition succ_using_incr :=
  <{ fun 'n =>
       let 'p = ref 'n in
       incr 'p;
       ! 'p }>.

(** In the framework developed so far, the heap predicate describing the
    reference cell allocated by the function cannot be discarded, because the
    code does not include a deallocation operation. Thus, we are forced to
    include in the postcondition the description of a left-over reference with a
    heap predicate, e.g., [\exists p, p ~~> (n+1)], or [\exists p m, p ~~> m].

지금까지의 논리에서는 함수가 할당한 참조 셀을 나타내는 힙 술어를 버릴 수 없다. 코드에 해제
연산이 없기 때문이다. 따라서 사후 조건에 [\exists p, p ~~> (n+1)]이나 [\exists p m, p ~~> m]처럼
남은 참조 셀을 나타내는 힙 술어를 넣어야 한다.
    *)

Lemma triple_succ_using_incr : forall (n:int),
  triple (succ_using_incr n)
    \[]
    (fun r => \[r = n+1] \* \exists p, (p ~~> (n+1))).
Proof using.
  xwp. xapp. intros p. xapp. xapp. xsimpl. auto.
Qed.

(** If we try to prove a specification that does not mention the left-over
    reference, then we get stuck with a proof obligation of the form
    [p ~~> (n+1) ==> \[]]. *)

남은 참조 셀을 언급하지 않는 명세를 증명하려고 하면 [p ~~> (n+1) ==> \[]]를 보여야 하는 지점에서
막힌다.

Lemma triple_succ_using_incr' : forall (n:int),
  triple (succ_using_incr n)
    \[]
    (fun r => \[r = n+1]).
Proof using.
  xwp. xapp. intros p. xapp. xapp. xsimpl. { auto. } (* stuck here *)

여기서 증명이 막힌다.
Abort.

(** In what follows, we extend our Separation Logic with a "discard rule" that
    allows proving the above specification for [succ_using_incr]. *)

이제 분리 논리에 폐기 규칙을 추가해 [succ_using_incr]가 위 명세를 만족한다는 것을 증명해 보자.

End MotivatingExample.

(* ================================================================= *)
(** ** Statement of The Discard Rule *)

** 폐기 규칙의 진술

(** There are several ways to state the "discard rule". Let us begin with two
    variants: one that discards a heap predicate [H'] from the postcondition,
    and one that discards a heap predicate [H'] from the precondition.

폐기 규칙은 여러 가지로 표현할 수 있다. 먼저 힙 술어 [H']를 사후 조건에서 버리는 규칙과 사전
조건에서 버리는 규칙을 살펴보자.

    The first rule, named [triple_hany_post], asserts that an arbitrary heap
    predicate [H'] can be dropped from the postcondition, simplifying it from
    [Q \*+ H'] to [Q]. *)

첫 번째 규칙 [triple_hany_post]는 사후 조건에서 임의의 힙 술어 [H']를 버려 [Q \*+ H']를 [Q]로
단순화할 수 있다는 뜻이다.

Parameter triple_hany_post : forall t H H' Q,
  triple t H (Q \*+ H') ->
  triple t H Q.

(** Let us show that, using the rule [triple_hany_post], we can derive the
    desired specification for the motivating example from the specification that
    mentions the left-over postcondition. *)

앞의 예제에서 남은 참조 셀까지 기술한 명세에 [triple_hany_post]를 적용해 원하는 명세를 유도해
보자.

Module MotivatingExampleSolved.
Export MotivatingExample.

Lemma triple_succ_using_incr' : forall (n:int),
  triple (succ_using_incr n)
    \[]
    (fun r => \[r = n+1]).
Proof using.
  intros. applys triple_hany_post. applys triple_succ_using_incr.
Qed.

End MotivatingExampleSolved.

(** A symmetric rule, named [triple_hany_pre], asserts that an arbitrary heap
    predicate [H'] can be dropped from the precondition, simplifying it from
    [H \* H'] to [H]. *)

이에 대응하는 [triple_hany_pre]는 사전 조건에서 임의의 힙 술어 [H']를 버려 [H \* H']를 [H]로
단순화할 수 있다는 규칙이다.

Parameter triple_hany_pre : forall t H H' Q,
  triple t H Q ->
  triple t (H \* H') Q.

(** Observe the difference between the two rules. In [triple_hany_post], the
    discarded predicate [H'] appears in the premise, reflecting the fact that we
    discard it after the evaluation of the term [t].

두 규칙에서 [H']의 위치를 눈여겨보자. [triple_hany_post]에서는 버릴 술어 [H']가 전제에 등장한다.
항 [t]를 평가한 뒤에 이 술어를 버리기 때문이다.

    Conversely, in [triple_hany_pre], the discarded predicate [H'] appears in
    the conclusion, reflecting the fact that we discard it before the evaluation
    of [t]. *)

반대로 [triple_hany_pre]에서는 버릴 술어 [H']가 결론에 등장한다. 이 술어는 [t]를 평가하기 전에
버린다.

(** The rules [triple_hany_pre] and [triple_hany_post] can be derived from each
    other. As we will establish further on, [triple_hany_pre] is derivable from
    [triple_hany_post] by a simple application of the frame rule. Reciprocally,
    [triple_hany_post] is derivable from [triple_hany_pre], though the proof is
    slightly more involved. This proof appears in lemma
    [triple_hgc_post_from_hgc_pre] in the "optional material" section. *)

[triple_hany_pre]와 [triple_hany_post]는 서로에게서 유도할 수 있다. 뒤에서 보겠지만
[triple_hany_post]에 프레임 규칙을 적용하면 [triple_hany_pre]가 바로 나온다. [triple_hany_pre]에서
[triple_hany_post]를 유도하는 증명은 조금 더 복잡하다. 선택 학습 절의 보조정리
[triple_hgc_post_from_hgc_pre]에서 이 증명을 다룬다.

(* ================================================================= *)
(** ** Fine-grained Control of Collectable Predicates *)

** 버릴 수 있는 술어 지정하기

(* ----------------------------------------------------------------- *)
(** *** Axiomatization of [heap_affine] and [haffine] *)

*** [heap_affine]과 [haffine]의 공리화

(** As suggested in the introduction, it may be useful to constrain the discard
    rule in such a way that it can be used to discard only certain types of heap
    predicates, not arbitrary ones.

앞에서 보았듯이, 특정한 힙 술어만 버릴 수 있도록 폐기 규칙의 적용 범위를 제한하면 유용하다.

    The idea is to restrict the discard rules so that only predicates satisfying
    a predicate called [haffine] may be discarded.

이를 위해 [haffine]이라는 술어를 두고, 이를 만족하는 술어만 폐기 규칙으로 버릴 수 있게 한다.

    The two discard rules should thus feature an extra premise: to discard a
    heap predicate [H'], the proposition [haffine H'] must hold. *)

따라서 두 폐기 규칙에 전제가 하나씩 더 필요하다. 힙 술어 [H']를 버리려면 명제 [haffine H']가
성립해야 한다.

Module Preview.

Parameter haffine : hprop -> Prop.

Parameter triple_haffine_post : forall t H H' Q,
  haffine H' ->
  triple t H (Q \*+ H') ->
  triple t H Q.

Parameter triple_haffine_pre : forall t H H' Q,
  haffine H' ->
  triple t H Q ->
  triple t (H \* H') Q.

End Preview.

(** The predicate [haffine H] is defined in terms of a lower-level predicate
    [heap_affine]. The proposition [heap_affine h] asserts that the piece of
    heap [h] may be freely discarded, in the sense that it does not have to be
    accounted for in the program logic. The question of whether a heap or a heap
    predicate should be affine or not is to be decided on a case-by-case basis.
    It depends on the intention of the designer of the program logic. For the
    moment, we leave the predicate [heap_affine] abstract, and allow it to be
    customized later on. *)

[haffine H]는 힙 자체에 대한 술어 [heap_affine]으로 정의한다. [heap_affine h]는 프로그램
논리에서 힙 조각 [h]를 더는 추적하지 않아도 된다는 뜻이다. 어떤 힙이나 힙 술어를 아핀으로
취급할지는 프로그램 논리 설계자가 목적에 맞게 정한다. 지금은 [heap_affine]을 추상적인 술어로
남겨 두고, 구체적인 정의는 나중에 선택한다.

Parameter heap_affine : heap -> Prop.

(** The only assumptions we need to make about [heap_affine] is that it holds of
    the empty heap and that it is preserved by a disjoint union operation. *)

[heap_affine]에는 두 가지 성질만 가정한다. 빈 힙에서 성립하고, 서로 겹치지 않는 두 힙을 합쳐도
보존된다.

Parameter heap_affine_empty :
  heap_affine Fmap.empty.

Parameter heap_affine_union : forall h1 h2,
  heap_affine h1 ->
  heap_affine h2 ->
  Fmap.disjoint h1 h2 ->
  heap_affine (Fmap.union h1 h2).

(** We will later show two extreme instantiations: one that leads to a logic
    where all predicates are affine (i.e. can be freely discarded), and one that
    leads to a logic where all predicates are linear (i.e. none can be freely
    discarded, like in our previous set up). *)

뒤에서는 양 극단의 사례를 살펴본다. 한쪽에서는 모든 술어가 아핀이어서 자유롭게 버릴 수 있다.
다른 쪽에서는 앞서 다룬 논리처럼 모든 술어가 선형이어서 어느 것도 마음대로 버릴 수 없다.

(* ----------------------------------------------------------------- *)
(** *** Definition and Properties of [heap_affine] *)

*** [heap_affine]의 정의와 성질

(** The predicate [haffine H] captures the notion of "affine heap predicate".

[haffine H]는 [H]가 아핀 힙 술어라는 뜻이다.

    A heap predicate is affine iff it holds only of affine heaps. *)

힙 술어가 아핀일 필요충분조건은 그 술어를 만족하는 힙이 모두 아핀이라는 것이다.


-/

open SLF.LibSepReference SLF.LibSepFmap

structure Affinity where
  heapAffine : Heap → Prop
  emptyAffine : heapAffine empty
  unionAffine : ∀ {a b}, disjoint a b → heapAffine a → heapAffine b → heapAffine (union a b)

def haffine (A : Affinity) (P : Hprop) := ∀ h, P h → A.heapAffine h

theorem haffine_hempty (A : Affinity) : haffine A hempty :=
  fun h he => he.symm ▸ A.emptyAffine

theorem haffine_hpure (A : Affinity) (p : Prop) : haffine A (hpure p) :=
  fun h hp => haffine_hempty A h hp.2

theorem haffine_hstar {A : Affinity} {P Q : Hprop} (hp : haffine A P) (hq : haffine A Q) :
    haffine A (hstar P Q) := by
  rintro _ ⟨a, b, d, pa, qb, rfl⟩
  exact A.unionAffine d (hp a pa) (hq b qb)

theorem haffine_hexists {A : Affinity} {J : α → Hprop} (ha : ∀ x, haffine A (J x)) :
    haffine A (hexists J) := by
  rintro h ⟨x, hx⟩
  exact ha x h hx

theorem haffine_hforall {A : Affinity} {J : α → Hprop} (x : α) (ha : haffine A (J x)) :
    haffine A (hforall J) := fun h hh => ha h (hh x)

/-
Definition haffine (H:hprop) : Prop :=
  forall h, H h -> heap_affine h.

(** The predicate [haffine] distributes in a natural way over each of the
    operators of Separation Logic -- i.e., the combination of affine heap
    predicates yields affine heap predicates. In particular:

[haffine]은 분리 논리의 각 연산자와 자연스럽게 어우러진다. 아핀 힙 술어를 조합해 다시 아핀 힙
술어를 만들 수 있다. 구체적으로는 다음과 같다.

    - [\[]] and [\[P]], which describe empty heaps, can always be discarded;

- 빈 힙을 나타내는 [\[]]와 [\[P]]는 언제든 버릴 수 있다.
    - [H1 \* H2] can be discarded if both [H1] and [H2] can be discarded;

- [H1]과 [H2]를 모두 버릴 수 있으면 [H1 \* H2]도 버릴 수 있다.
    - [\forall x, H] can be discarded if [H] can be discarded for at least one
      [x];

- 적어도 하나의 [x]에 대해 [H]를 버릴 수 있으면 [\forall x, H]를 버릴 수 있다.
    - [\exists x, H] can be discarded if [H] can be discarded for every [x].

- 모든 [x]에 대해 [H]를 버릴 수 있으면 [\exists x, H]를 버릴 수 있다.

    The treatment of universal quantifiers can be explained as follows. Consider
    a heap [h] that satisfies [\forall (x:A), H], and consider a particular
    value [v] of type [A]. The heap [h] also satisfies [[x:=v]H]. Thus, if the
    heap predicate [[x:=v]H] can be discarded, the stronger predicate
    [\forall (x:A), H] can also be discarded.

전칭 한정자의 경우를 살펴보자. 힙 [h]가 [\forall (x:A), H]를 만족한다고 하고, 타입 [A]의 값 [v]를
하나 고른다. 그러면 [h]는 [[x:=v]H]도 만족한다. 따라서 [[x:=v]H]를 버릴 수 있으면, 이보다 강한
술어 [\forall (x:A), H]도 버릴 수 있다.

    Existential quantifiers can be explained as follows. Consider a heap [h]
    that satisfies [\exists (x:A), H]. We know that there exists a value [v] of
    type [A] such that [h] satisfies [[x:=v]H]. However, we know nothing about
    this value [v]. Therefore, to discard [\exists (x:A), H], we need to know
    that [[x:=v]H] can be discarded for every possible [v]. *)

존재 한정자는 사정이 다르다. 힙 [h]가 [\exists (x:A), H]를 만족하면, [h]가 [[x:=v]H]를 만족하게
하는 타입 [A]의 값 [v]가 존재한다. 그러나 그 [v]가 무엇인지는 모른다. 따라서 [\exists (x:A), H]를
버리려면 가능한 모든 [v]에 대해 [[x:=v]H]를 버릴 수 있어야 한다.

Lemma haffine_hempty :
  haffine \[].
Proof using.
  introv K. lets E: hempty_inv K. subst. applys heap_affine_empty.
Qed.

Lemma haffine_hpure : forall P,
  haffine \[P].
Proof using.
  intros. intros h K. lets (HP&M): hpure_inv K.
  subst. applys heap_affine_empty.
Qed.

Lemma haffine_hstar : forall H1 H2,
  haffine H1 ->
  haffine H2 ->
  haffine (H1 \* H2).
Proof using.
  introv M1 M2 K. lets (h1&h2&K1&K2&D&U): hstar_inv K.
  subst. applys* heap_affine_union.
Qed.

Lemma haffine_hexists : forall A (J:A->hprop),
  (forall x, haffine (J x)) ->
  haffine (\exists x, (J x)).
Proof using. introv F1 (x&Hx). applys* F1. Qed.

Lemma haffine_hforall' : forall A (J:A->hprop),
  (exists x, haffine (J x)) ->
  haffine (\forall x, (J x)).
Proof using.
  introv (x&Hx) M. lets N: hforall_inv M. applys* Hx.
Qed.

(** The rule [haffine_hforall'] requires the user to provide evidence that there
    exists at least one value [x] of type [A] for which [haffine (J x)] is true.
    In practice, the user is generally not interested in proving properties of a
    specific value [x], but is happy to justify that [J x] is affine for any
    [x]. The corresponding statement appears below, with an assumption [Inhab A]
    asserting that the type [A] is inhabited. In practice, the [\forall]
    quantifier is always invoked on inhabited types, so this is a benign
    restriction. *)

[haffine_hforall']을 쓰려면 [haffine (J x)]가 성립하는 타입 [A]의 값 [x]가 적어도 하나 있음을
보여야 한다. 실제로는 특정한 [x]를 골라 그 성질을 증명하기보다, 어떤 [x]를 골라도 [J x]가
아핀임을 보이는 편이 편리하다. 아래 명제에는 이를 위해 타입 [A]에 값이 존재한다는 가정 [Inhab A]를
둔다. 실제 사용에서 [\forall]은 항상 값이 존재하는 타입을 대상으로 하므로 부담스러운 제한은
아니다.

Lemma haffine_hforall : forall A `{Inhab A} (J:A->hprop),
  (forall x, haffine (J x)) ->
  haffine (\forall x, (J x)).
Proof using.
  introv IA M. applys haffine_hforall'. exists (arbitrary (A:=A)). applys M.
Qed.

(** Another useful fact about [haffine] is that to prove [haffine (\[P] \* H)]
    it is sufficient to prove [haffine H] under the hypothesis that [P] is true.
    Formally: *)

[haffine]에는 또 한 가지 유용한 성질이 있다. [haffine (\[P] \* H)]를 증명하려면 [P]가 참이라는
가정 아래 [haffine H]를 보이면 충분하다. 이를 명제로 쓰면 다음과 같다.

Lemma haffine_hstar_hpure_l : forall P H,
  (P -> haffine H) ->
  haffine (\[P] \* H).
Proof using. introv M. intros h K. rewrite hstar_hpure_l in K. applys* M. Qed.

(* ================================================================= *)
(** ** The Affine-Top Heap Predicate: [\GC] *)

** 아핀 최상위 힙 술어 [\GC]

(* ----------------------------------------------------------------- *)
(** *** Definition of The Affine-Top Predicate *)

*** 아핀 최상위 술어의 정의

(** We next introduce a new heap predicate, called "affine top", that is very
    handy for describing "the possibility to discard a heap predicate". We use
    this predicate to reformulate the discard rules in a more concise and usable
    manner. This predicate is written [\GC] and named [hgc] in the
    formalization. The predicate [\GC] holds of any affine heap.

힙 술어를 버려도 된다는 사실을 표현하기 위해 ‘아핀 최상위 술어’를 도입한다. 이를 쓰면 폐기
규칙을 더 간결하고 쓰기 쉬운 형태로 정리할 수 있다. 기호로는 [\GC], 형식화에서 쓰는 이름은 [hgc]다.
[\GC]는 모든 아핀 힙에서 성립한다.

    The reason [\GC] is named "affine top" is because it refines a
    representation predicate called "top", and written [\Top]. The predicate
    [\Top] is the heap predicate that holds of any heap. It can be defined as
    [fun (h:heap) => True], or, equivalently, as [\exists (H:hprop), H]. The
    characteristic property of [\Top] is the entailment
    [forall H, (H ==> \Top)].

[\GC]에 ‘아핀 최상위’라는 이름을 붙인 이유는 ‘최상위’라고 부르는 표현 술어 [\Top]의 범위를 좁힌
것이기 때문이다. [\Top]은 모든 힙에서 성립한다. [fun (h:heap) => True]로 정의할 수도 있고, 이와
동치인 [\exists (H:hprop), H]로 정의할 수도 있다. [\Top]의 특징은 모든 힙 술어가 이를 함의한다는
점이다. 즉 [forall H, (H ==> \Top)]이 성립한다.

    The affine top predicate [\GC] can be defined as
    [exists H, \[haffine H] \* H]. As we prove further on, it could be
    equivalently defined as [fun h => heap_affine h]. We prefer the former
    definition as it is easier to manipulate using the [xsimpl] tactic. *)

아핀 최상위 술어 [\GC]는 [exists H, \[haffine H] \* H]로 정의할 수 있다. 뒤에서 증명하듯이
[fun h => heap_affine h]로 정의해도 동치다. 여기서는 전술 [xsimpl]로 다루기 쉬운 첫 번째 정의를
쓴다.


-/

def hgc (A : Affinity) (h : Heap) := ∃ P : Hprop, haffine A P ∧ P h

theorem hgc_eq_heapAffine (A : Affinity) : hgc A = A.heapAffine := by
  funext h
  apply propext
  exact ⟨fun ⟨P, ha, hp⟩ => ha h hp, fun hh => ⟨A.heapAffine, fun _ p => p, hh⟩⟩

theorem haffine_equiv (A : Affinity) (P : Hprop) : haffine A P ↔ himpl P (hgc A) := by
  rw [hgc_eq_heapAffine]
  rfl

/-
Definition hgc : hprop :=
  \exists H, \[haffine H] \* H.

Declare Scope hgc_scope.
Open Scope hgc_scope.

Notation "\GC" := (hgc) : hgc_scope.

(** The following introduction lemma asserts that [\GC h] holds when [h]
    satisfies [heap_affine]. *)

다음 도입 보조정리는 [h]가 [heap_affine]을 만족하면 [\GC h]가 성립한다는 뜻이다.

(** **** Exercise: 2 stars, standard, especially useful (triple_frame)

**** 연습문제: 별 2개, 표준, 특히 유용 (triple_frame)

    Prove that the affine heap predicate holds of any affine heap. *)

모든 아핀 힙에서 아핀 최상위 술어가 성립함을 증명하라.

Lemma hgc_intro : forall h,
  heap_affine h ->
  \GC h.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** The elimination lemma asserts the converse. *)

제거 보조정리는 그 역을 말한다.

(** **** Exercise: 2 stars, standard, optional (hgc_inv)

**** 연습문제: 별 2개, 표준, 선택 (hgc_inv)

    Prove the elimination lemma for [\GC] expressed using [heap_affine]. *)

[heap_affine]으로 표현한 [\GC]의 제거 보조정리를 증명하라.

Lemma hgc_inv : forall h,
  \GC h ->
  heap_affine h.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** Together, the introduction and the elimination rule justify the fact that
    [hgc] could equivalently have been defined as [heap_affine]. *)

도입 규칙과 제거 규칙을 합치면 [hgc]를 [heap_affine]으로 정의해도 동치임을 알 수 있다.

Lemma hgc_eq_heap_affine :
  hgc = heap_affine.
Proof using.
  intros. applys himpl_antisym.
  { intros h M. applys* hgc_inv. }
  { intros h M. applys* hgc_intro. }
Qed.

(* ----------------------------------------------------------------- *)
(** *** Properties of the Affine-Top Predicate *)

*** 아핀 최상위 술어의 성질

(** One fundamental property of [\GC] that is useful in the soundness proofs is
    that the conjunction of two occurences of [\GC] may be merged into a single
    [\GC]. *)

[\GC]의 기본 성질 가운데 하나는 분리곱으로 결합한 두 [\GC]를 하나의 [\GC]로 합칠 수 있다는
것이다. 이 성질은 건전성을 증명할 때 쓰인다.


-/

theorem hgc_intro {A : Affinity} {h : Heap} (hh : A.heapAffine h) : hgc A h :=
  ⟨A.heapAffine, fun _ ha => ha, hh⟩

theorem hgc_inv {A : Affinity} {h : Heap} (hh : hgc A h) : A.heapAffine h :=
  hh.elim fun _ ⟨aff, holds⟩ => aff h holds

theorem haffine_hgc (A : Affinity) : haffine A (hgc A) := fun _ => hgc_inv

theorem hstar_hgc_hgc (A : Affinity) : hstar (hgc A) (hgc A) = hgc A := by
  apply himpl_antisymm
  · exact fun h hp => hgc_intro (haffine_hstar (haffine_hgc A) (haffine_hgc A) h hp)
  · intro h hg
    exact ⟨empty, h, empty_disjoint h, hgc_intro A.emptyAffine, hg, (union_empty_l h).symm⟩

theorem hempty_himpl_hgc (A : Affinity) : himpl hempty (hgc A) :=
  fun h he => hgc_intro (haffine_hempty A h he)

/-
Lemma hstar_hgc_hgc :
  (\GC \* \GC) = \GC.
Proof using.
  unfold hgc. applys himpl_antisym.
  { xpull. intros H1 K1 H2 K2. xsimpl (H1 \* H2). applys* haffine_hstar. }
  { xpull. intros H K. xsimpl H \[]. auto. applys haffine_hempty. }
Qed.

(** Another useful property is that the heap predicate [\GC] itself satisifes
    [haffine]. *)

힙 술어 [\GC] 자체가 [haffine]을 만족한다는 점도 유용하다.

Lemma haffine_hgc :
  haffine \GC.
Proof using.
  applys haffine_hexists. intros H. applys haffine_hstar_hpure_l. auto.
Qed.

(** The process of exploiting [\GC] to "absorb" affine heap predicates is
    captured by the following lemma, which asserts that a heap predicate [H]
    entails [\GC] whenever [H] is affine. *)

[\GC]는 아핀 힙 술어를 ‘흡수’할 수 있다. 다음 보조정리는 [H]가 아핀이면 [H]가 [\GC]를 함의한다고
진술한다.

Lemma himpl_hgc_r : forall H,
  haffine H ->
  H ==> \GC.
Proof using. introv M. intros h K. applys hgc_intro. applys M K. Qed.

(** In particular, the empty heap predicate [\[]] entails [\GC], because the
    empty heap predicate is affine (lemma [haffine_hempty]). *)

특히 빈 힙 술어 [\[]]는 아핀이므로 [\GC]를 함의한다. 빈 힙 술어가 아핀이라는 사실은
[haffine_hempty]에서 보였다.

Lemma hempty_himpl_hgc :
  \[] ==> \GC.
Proof using. applys himpl_hgc_r. applys haffine_hempty. Qed.

(** **** Exercise: 3 stars, standard, especially useful (himpl_hgc_absorb)

**** 연습문제: 별 3개, 표준, 특히 유용 (himpl_hgc_absorb)

    Show that [\GC * H] entails [\GC] for any [H] satisfying [haffine]. *)

[haffine]을 만족하는 임의의 [H]에 대해 [\GC * H]가 [\GC]를 함의함을 보여라.

Lemma himpl_hgc_absorb_r : forall H,
  haffine H ->
  \GC \* H ==> \GC.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** Using the predicate [\GC], we can reformulate the constrained discard rule
    [triple_haffine_post] as follows. *)

[\GC]를 쓰면 버릴 수 있는 술어를 제한하는 규칙 [triple_haffine_post]를 다음과 같이 다시 쓸 수
있다.

Parameter triple_hgc_post : forall t H Q,
  triple t H (Q \*+ \GC) ->
  triple t H Q.

(** This rule is more concise than [triple_haffine_post]. Moreover, the piece of
    heap being discarded, previously described by [H'], no longer needs to be
    provided up front, at the moment of applying the rule. Instead, it can be
    provided further on in the reasoning, by exploiting [himpl_hgc_r] to prove
    an entailment of the form [H' ==> \GC]. *)

이 규칙은 [triple_haffine_post]보다 간결하다. 또한 규칙을 적용하는 시점에 버릴 힙 조각을 술어
[H']로 지정할 필요가 없다. 나중에 [himpl_hgc_r]로 [H' ==> \GC] 꼴의 함의를 증명하면서 어떤
조각을 버릴지 정하면 된다.

(* ================================================================= *)
(** ** Example Instantiations of [heap_affine] *)

** [heap_affine]을 구체화한 두 예

(* ----------------------------------------------------------------- *)
(** *** Instantiation of [heap_affine] for a Fully Affine Logic *)

*** 모든 술어가 아핀인 논리의 [heap_affine]

Module FullyAffineLogic.

(** To set up a fully affine logic, we consider a definition of [heap_affine]
    that holds of any heap. *)

모든 술어가 아핀인 논리를 만들려면 [heap_affine]이 모든 힙에서 성립하도록 정의한다.

Parameter heap_affine_def : forall h,
  heap_affine h = True.

(** It is trivial to check that [heap_affine] satisfies the required
    distribution properties on the empty heap and the union of heaps. *)

[heap_affine]이 빈 힙과 힙의 합집합에 대해 요구되는 분배 성질을 만족한다는 것은 바로 확인할 수
있다.

Lemma heap_affine_empty :
  heap_affine Fmap.empty.
Proof using. rewrite* heap_affine_def. Qed.

Lemma heap_affine_union : forall h1 h2,
  heap_affine h1 ->
  heap_affine h2 ->
  Fmap.disjoint h1 h2 ->
  heap_affine (Fmap.union h1 h2).
Proof using. intros. rewrite* heap_affine_def. Qed.

(** With that instantiation, [haffine] holds of any heap predicate. *)

이렇게 정의하면 모든 힙 술어가 [haffine]을 만족한다.

Lemma haffine_equiv : forall H,
  (haffine H) <-> True.
Proof using.
  intros. iff M.
  { auto. }
  { unfold haffine. intros. rewrite* heap_affine_def. }
Qed.

(** Moreover, the affine top predicate [\GC] is equivalent to the top predicate
    [htop], defined as [fun h => True] or equivalently as [\exists H, H]. *)

또한 아핀 최상위 술어 [\GC]는 최상위 술어 [htop]과 동치다. [htop]은 [fun h => True]로 정의할 수
있고, 동치인 표현 [\exists H, H]로 써도 된다.

Definition htop : hprop :=
  \exists H, H.


-/

def allHeaps : Affinity := ⟨fun _ => True, trivial, fun _ _ _ => trivial⟩

theorem hgc_eq_htop : hgc allHeaps = (fun _ => True) := hgc_eq_heapAffine _

def emptyOnly : Affinity where
  heapAffine := hempty
  emptyAffine := rfl
  unionAffine := by
    rintro a b _ (rfl : a = empty) (rfl : b = empty)
    exact union_empty_l _

theorem hgc_eq_hempty : hgc emptyOnly = hempty := hgc_eq_heapAffine _

/-
Lemma hgc_eq_htop : hgc = htop.
Proof using.
  unfold hgc, htop. applys himpl_antisym.
  { xsimpl. }
  { xsimpl. intros. rewrite* haffine_equiv. }
Qed.

End FullyAffineLogic.

(* ----------------------------------------------------------------- *)
(** *** Instantiation of [heap_affine] for a Fully Linear Logic *)

*** 모든 술어가 선형인 논리의 [heap_affine]

Module FullyLinearLogic.

(** To set up a fully affine logic, we consider a definition of [heap_affine]
    that holds only of empty heaps. *)

이번에는 [heap_affine]이 빈 힙에서만 성립하도록 정의한다.

Parameter heap_affine_def : forall h,
  heap_affine h = (h = Fmap.empty).

(** Again, it is not hard to check that [heap_affine] satisfies the required
    distributivity properties. *)

이 정의 역시 [heap_affine]에 필요한 분배 성질을 만족한다는 것을 쉽게 확인할 수 있다.

Lemma heap_affine_empty :
  heap_affine Fmap.empty.
Proof using. rewrite* heap_affine_def. Qed.

Lemma heap_affine_union : forall h1 h2,
  heap_affine h1 ->
  heap_affine h2 ->
  Fmap.disjoint h1 h2 ->
  heap_affine (Fmap.union h1 h2).
Proof using.
  introv K1 K2 D. rewrite heap_affine_def in *.
  subst. rewrite* Fmap.union_empty_r.
Qed.

(** With that instantiation, the predicate [haffine H] is equivalent to
    [H ==> \[]], that is, it characterizes heap predicates that hold of the
    empty heap. *)

이렇게 정의하면 [haffine H]와 [H ==> \[]]가 동치다. 즉 [H]를 만족하는 힙은 반드시 비어 있다.

Lemma haffine_equiv : forall H,
  haffine H <-> (H ==> \[]).
Proof using.
  intros. unfold haffine. iff M.
  { intros h K. specializes M K. rewrite heap_affine_def in M.
    subst. applys hempty_intro. }
  { intros h K. specializes M K. rewrite heap_affine_def.
    applys hempty_inv M. }
Qed.

(** Moreover, the affine top predicate [\GC] is equivalent to the empty heap
    predicate [hempty]. *)

이때 아핀 최상위 술어 [\GC]는 빈 힙 술어 [hempty]와 동치다.

Lemma hgc_eq_hempty : hgc = hempty.
Proof using.
  unfold hgc. applys himpl_antisym.
  { xpull. introv N. rewrite* haffine_equiv in N. }
  { xsimpl \[]. applys haffine_hempty. }
Qed.

End FullyLinearLogic.

(* ================================================================= *)
(** ** Definition of a Partially Affine Separation Logic *)

** 일부 술어만 아핀인 분리 논리의 정의

(* ----------------------------------------------------------------- *)
(** *** Refined Definition of Triples *)

*** 트리플의 정의 확장

Module NewTriples.

(** We now explain how to refine the notion of Separation Logic triple so as to
    accomodate the discard rule. Recall the previous definition of triples,
    capturing a linear logic.

이제 폐기 규칙을 쓸 수 있도록 분리 논리 트리플의 정의를 바꾸어 보자. 먼저 선형 논리를 나타내던
기존 트리플의 정의를 떠올려 보자.

    Definition triple (t:trm) (H:hprop) (Q:val->hprop) : Prop :=
      forall s, H s -> eval s t Q.

    The new discard rule [triple_htop_post] asserts that postconditions may be
    freely extended with the [\GC] predicate. To support this rule, it suffices
    to modify the definition of [triple] to include the predicate [\GC] in the
    postcondition of the underlying Hoare triple, as follows. *)

새 폐기 규칙 [triple_htop_post]는 사후 조건을 [\GC]로 자유롭게 확장할 수 있다는 뜻이다. 이를
지원하려면 [triple]의 정의에서 바탕이 되는 호어 트리플의 사후 조건에 [\GC]를 추가하면 된다.


-/

def tripleAffine (A : Affinity) (t : Trm) (P : Hprop) (Q : Post) :=
  triple t P (fun v => hstar (Q v) (hgc A))

def wpAffine (A : Affinity) (t : Trm) (Q : Post) : Hprop :=
  fun h => Eval h t (fun v => hstar (Q v) (hgc A))

theorem wp_equiv (A : Affinity) (t : Trm) (P : Hprop) (Q : Post) :
    himpl P (wpAffine A t Q) ↔ tripleAffine A t P Q := Iff.rfl

theorem triple_hgc_post {A : Affinity} {t : Trm} {P : Hprop} {Q : Post}
    (ht : tripleAffine A t P (fun v => hstar (Q v) (hgc A))) : tripleAffine A t P Q := by
  intro h hp
  apply eval_conseq (ht h hp)
  intro v
  change himpl (hstar (hstar (Q v) (hgc A)) (hgc A)) (hstar (Q v) (hgc A))
  rw [hstar_assoc, hstar_hgc_hgc]
  exact himpl_refl _

/-
Definition triple (t:trm) (H:hprop) (Q:val->hprop) : Prop :=
  forall s, H s -> eval s t (Q \*+ \GC).

(** Next, for the updated definition of [triple] using [\GC], we establish:

[\GC]를 넣은 새 [triple] 정의에 대해 두 가지를 보인다.

    - that all the existing reasoning rules of Separation Logic remain sound,
      and

- 분리 논리의 기존 추론 규칙은 모두 여전히 건전하다.
    - that the new discard rules [triple_htop_post], [triple_haffine_hpost], and
      [triple_haffine_hpre] are provable. *)

- 새 폐기 규칙 [triple_htop_post], [triple_haffine_hpost], [triple_haffine_hpre]를 증명할 수
있다.

(* ----------------------------------------------------------------- *)
(** *** Soundness of the Existing Rules *)

*** 기존 규칙의 건전성

(** Let us update the soundness proof of the rules of Separation Logic to
    account for the addition of [\GC] in the definition of [triples]. All the
    rules are proved using exactly the same proof scripts as before, with
    [xsimpl] possibly performing extra work for cancelling out occurrences of
    [\GC] on both sides of an entailment. *)

[triples] 정의에 [\GC]를 추가했으므로 분리 논리 규칙의 건전성 증명을 다시 살펴보자. 각 규칙에는
기존 증명 스크립트를 그대로 쓸 수 있다. 함의 양변에 있는 [\GC]를 소거하는 작업이 늘어나더라도
[xsimpl]이 처리한다.

Lemma triple_conseq : forall t H' Q' H Q,
  triple t H' Q' ->
  H ==> H' ->
  Q' ===> Q ->
  triple t H Q.
Proof using.
  unfolds triple. introv M MH MQ HF. applys* eval_conseq. xsimpl*.
Qed.

Lemma triple_frame : forall t H Q H',
  triple t H Q ->
  triple t (H \* H') (Q \*+ H').
Proof using.
  introv M HF. lets (h1&h2&M1&M2&MD&MU): hstar_inv (rm HF).
  subst. specializes M M1. applys eval_conseq.
  { applys eval_frame M MD. } { xsimpl. intros h' ->. applys M2. }
Qed.

Lemma triple_hpure : forall t (P:Prop) H Q,
  (P -> triple t H Q) ->
  triple t (\[P] \* H) Q.
Proof using.
  introv M. intros h (h1&h2&M1&M2&D&U). destruct M1 as (M1&HP).
  lets E: hempty_inv HP. subst. rewrite Fmap.union_empty_l. applys~ M.
Qed.

Lemma triple_hexists : forall t (A:Type) (J:A->hprop) Q,
  (forall (x:A), triple t (J x) Q) ->
  triple t (hexists J) Q.
Proof using. introv M (x&K). applys M K. Qed.

(** We also need to update the reasoning rules for terms. We present one
    representative example: the proof rule for sequences. *)

항에 대한 추론 규칙도 새 정의에 맞춰야 한다. 대표적인 예로 순차 실행의 증명 규칙을 살펴보자.

Lemma triple_seq : forall t1 t2 H Q H1,
  triple t1 H (fun v => H1) ->
  triple t2 H1 Q ->
  triple (trm_seq t1 t2) H Q.
Proof using.
(** The proof is structured like in lemma [triple_seq] from chapter
    [Rules]. *)

증명 구조는 [Rules]의 보조정리 [triple_seq]와 같다.
  unfold triple. introv M1 M2. intros s Hs. applys eval_seq.
  { applys M1 Hs. }
  { simpl. intros v1 s2 Hs2. lets (h1&h2&N1&N2&D&->): hstar_inv (rm Hs2).
    applys eval_conseq. { applys eval_frame D. applys* M2. }
(** The main difference is the need to to invoke the lemma [hstar_hgc_hgc] for
    merging the left-over that originates from [t1] with the [\GC] that
    originates from [t2] into a single [\GC]. *)

달라지는 점은 [t1]에서 남은 힙과 [t2]에서 생긴 [\GC]를 하나의 [\GC]로 합치기 위해
[hstar_hgc_hgc]를 써야 한다는 것이다.
    asserts R: ((= h2) ==> \GC). { intros ? ->. auto. } xchange (rm R).
    xchange hstar_hgc_hgc. xsimpl. }
Qed.

(* ----------------------------------------------------------------- *)
(** *** Soundness of the Discard Rules *)

*** 폐기 규칙의 건전성

(** Let us first establish the soundness of the discard rule [triple_htop_post].

먼저 폐기 규칙 [triple_htop_post]의 건전성을 보이자.
    *)

(** **** Exercise: 3 stars, standard, especially useful (triple_hgc_post)

**** 연습문제: 별 3개, 표준, 특히 유용 (triple_hgc_post)

    Prove [triple_hgc_post] with respect to the refined definition of [triple]
    that includes [\GC] in the postcondition. Hint: exploit [hstar_hgc_hgc],
    with help from the tactics [xchange] and [xsimpl]. *)

사후 조건에 [\GC]가 들어간 새 [triple] 정의를 사용해 [triple_hgc_post]를 증명하라. 힌트: 전술
[xchange]와 [xsimpl]을 이용해 [hstar_hgc_hgc]를 적용하라.

Lemma triple_hgc_post : forall t H Q,
  triple t H (Q \*+ \GC) ->
  triple t H Q.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** **** Exercise: 1 star, standard, especially useful (triple_haffine_post)

**** 연습문제: 별 1개, 표준, 특히 유용 (triple_haffine_post)

    Prove that [triple_haffine_post] is derivable from [triple_hgc_post]. Hint:
    use the property [himpl_hgc_r], which asserts [H' ==> \GC]. *)

[triple_hgc_post]에서 [triple_haffine_post]를 유도하라. 힌트: [H' ==> \GC]를 보장하는
[himpl_hgc_r]를 이용하라.

Lemma triple_haffine_post : forall t H H' Q,
  haffine H' ->
  triple t H (Q \*+ H') ->
  triple t H Q.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** **** Exercise: 1 star, standard, optional (triple_hgc_post_from_triple_haffine_post)

**** 연습문제: 별 1개, 표준, 선택 (triple_hgc_post_from_triple_haffine_post)

    Conversely, prove that [triple_hgc_post] is derivable from
    [triple_haffine_post]. *)

반대로 [triple_haffine_post]에서 [triple_hgc_post]를 유도하라.

Lemma triple_hgc_post_from_triple_haffine_post : forall t H Q,
  triple t H (Q \*+ \GC) ->
  triple t H Q.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** **** Exercise: 1 star, standard, optional (triple_haffine_pre)

**** 연습문제: 별 1개, 표준, 선택 (triple_haffine_pre)

    Prove that [triple_haffine_pre] is derivable from [triple_hgc_post]. Hint:
    exploit the frame rule, and leverage [triple_hgc_post] either directly or by
    invoking its corollary [triple_haffine_post]. *)

[triple_hgc_post]에서 [triple_haffine_pre]를 유도하라. 힌트: 프레임 규칙을 이용하고,
[triple_hgc_post]를 직접 적용하거나 그 따름정리 [triple_haffine_post]를 써라.

Lemma triple_haffine_pre : forall t H H' Q,
  haffine H' ->
  triple t H Q ->
  triple t (H \* H') Q.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(* ----------------------------------------------------------------- *)
(** *** Combined Structural Rules *)

*** 구조 규칙 결합하기

(** **** Exercise: 2 stars, standard, optional (triple_conseq_frame_hgc)

**** 연습문제: 별 2개, 표준, 선택 (triple_conseq_frame_hgc)

    Prove the combined structural rule [triple_conseq_frame_hgc], which extends
    [triple_conseq_frame] with the discard rule, replacing [Q1 \*+ H2 ===> Q]
    with [Q1 \*+ H2 ===> Q \*+ \GC]. *)

[triple_conseq_frame]에 폐기 규칙을 결합한 [triple_conseq_frame_hgc]를 증명하라. 이 규칙에서는
[Q1 \*+ H2 ===> Q]를 [Q1 \*+ H2 ===> Q \*+ \GC]로 바꾼다.

Lemma triple_conseq_frame_hgc : forall H2 H1 Q1 t H Q,
  triple t H1 Q1 ->
  H ==> H1 \* H2 ->
  Q1 \*+ H2 ===> Q \*+ \GC ->
  triple t H Q.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** **** Exercise: 1 star, standard, optional (triple_ramified_frame_hgc)

**** 연습문제: 별 1개, 표준, 선택 (triple_ramified_frame_hgc)

    Prove the following generalization of the ramified frame rule that includes
    the discard rule. Hint: take inspiration from the proof of
    [triple_ramified_frame] presented in the chapter [Wand]. *)

분기 프레임 규칙을 폐기 규칙까지 포함하도록 일반화한 다음 명제를 증명하라. 힌트: [Wand]의
[triple_ramified_frame] 증명을 참고하라.

Lemma triple_ramified_frame_hgc : forall H1 Q1 t H Q,
  triple t H1 Q1 ->
  H ==> H1 \* (Q1 \--* (Q \*+ \GC)) ->
  triple t H Q.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(* ################################################################# *)
(** * More Details *)

* 더 알아보기

(* ================================================================= *)
(** ** Discard Rules in WP Style *)

** 최약 사전 조건으로 표현한 폐기 규칙

(* ----------------------------------------------------------------- *)
(** *** Definition of WP for a Partially Affine Separation Logic *)

*** 일부 술어만 아핀인 분리 논리에서 최약 사전 조건의 정의

(** In chapter [WPsem], we defined [wp t Q s] as [eval s t Q]. To account
    for affine heaps, we refine the definition to [eval s t (Q \*+ \GC)]. *)

[WPsem]에서는 [wp t Q s]를 [eval s t Q]로 정의했다. 아핀 힙을 다루기 위해 이 정의를
[eval s t (Q \*+ \GC)]로 바꾼다.

Definition wp (t:trm) (Q:val->hprop) : hprop :=
  fun s => eval s t (Q \*+ \GC).

(** The characteristic equivalence of [wp] remains valid, with respect to the
    definition of [wp] extended with [\GC] and the definition of [triple]
    extended with [\GC]. *)

[wp]와 [triple]의 정의를 모두 [\GC]로 확장해도 [wp]를 특징짓는 동치는 그대로 성립한다.

Lemma wp_equiv : forall t H Q,
  (H ==> wp t Q) <-> (triple t H Q).
Proof using. iff M; introv Hs; applys M Hs. Qed.

(** The structural reasoning rules also remain valid. *)

구조적 추론 규칙도 그대로 성립한다.

Lemma wp_conseq : forall t Q1 Q2,
  Q1 ===> Q2 ->
  wp t Q1 ==> wp t Q2.
Proof using.
  unfold wp. introv M. intros s Hs. applys* eval_conseq. xsimpl*.
Qed.

Lemma wp_frame : forall t H Q,
  (wp t Q) \* H ==> wp t (Q \*+ H).
Proof using.
  intros. unfold wp. intros h HF.
  lets (h1&h2&M1&M2&MD&MU): hstar_inv (rm HF).
  subst. applys eval_conseq.
  { applys eval_frame M1 MD. }
  { xsimpl. intros h' ->. applys M2. }
Qed.

(** In weakest precondition style, the discard rule [triple_hgc_post] translates
    into the entailment [wp t (Q \*+ \GC) ==> wp t Q]. *)

폐기 규칙 [triple_hgc_post]를 최약 사전 조건으로 표현하면 함의 [wp t (Q \*+ \GC) ==> wp t Q]가
된다.

(** **** Exercise: 1 star, standard, optional (wp_hgc_post) *)

**** 연습문제: 별 1개, 표준, 선택 (wp_hgc_post)
Lemma wp_hgc_post : forall t Q,
  wp t (Q \*+ \GC) ==> wp t Q.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** The wp-style presentation of the rule [triple_hgc_pre] is captured by the
    lemma [wp_haffine_pre] shown below. *)

다음 보조정리 [wp_haffine_pre]는 [triple_hgc_pre]를 최약 사전 조건으로 표현한 것이다.

(** **** Exercise: 3 stars, standard, optional (wp_haffine_pre)

**** 연습문제: 별 3개, 표준, 선택 (wp_haffine_pre)

    Prove [wp_haffine_pre]. Hint: one possibility is to use [eval_conseq] and
    [wp_frame], as well as [himpl_hgc_r] and [hstar_hgc_hgc]. Another
    possibility is to refine the proof of [wp_frame]. *)

[wp_haffine_pre]를 증명하라. 힌트: [eval_conseq]와 [wp_frame]에 더해 [himpl_hgc_r]와
[hstar_hgc_hgc]를 쓰는 방법이 있다. [wp_frame]의 증명을 변형해도 된다.

Lemma wp_haffine_pre : forall t H Q,
  haffine H ->
  (wp t Q) \* H ==> wp t Q.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** The revised presentation of the wp-style ramified frame rule includes an
    extra [\GC] predicate. This rule captures at once all the structural
    properties of Separation Logic, including the discard rule. *)

최약 사전 조건으로 표현한 분기 프레임 규칙에 [\GC]를 추가하면 폐기 규칙을 비롯한 분리 논리의
구조적 성질을 모두 하나의 규칙으로 나타낼 수 있다.

(** **** Exercise: 3 stars, standard, optional (wp_haffine_pre)

**** 연습문제: 별 3개, 표준, 선택 (wp_haffine_pre)

    Prove [wp_ramified] with support for [\GC]. *)

[\GC]를 지원하는 [wp_ramified]를 증명하라.

Lemma wp_ramified : forall Q1 Q2 t,
  (wp t Q1) \* (Q1 \--* (Q2 \*+ \GC)) ==> (wp t Q2).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(* ----------------------------------------------------------------- *)
(** *** Exploiting the Discard Rule in Proofs *)

*** 증명에서 폐기 규칙 활용하기

(** In a practical verification proof, there are two useful ways to discard heap
    predicates that are no longer needed:

실제 프로그램을 검증할 때 더는 필요하지 않은 힙 술어를 버리는 방법은 두 가지다.

    - by invoking [triple_haffine_pre] to remove a specific
      predicate from the current state, i.e., the precondition; or

- [triple_haffine_pre]로 현재 상태, 즉 사전 조건에서 특정 술어를 제거한다.
    - by invoking [triple_htop_post] to add a [\GC] into the
      current postcondition and allow subsequent removal of any
      predicate that may be left-over in the final entailment
      justifying that the final state satisfies the postcondition.

- [triple_htop_post]로 현재 사후 조건에 [\GC]를 추가한다. 그러면 마지막 상태가 사후 조건을
만족함을 보이는 함의에서 남은 술어를 버릴 수 있다.

    Eager removal of predicates from the current state is never necessary: one
    can always be lazy and postpone the application of the discard rule until
    the last step of reasoning.

현재 상태에서 술어를 바로 제거해야 하는 경우는 없다. 폐기 규칙의 적용을 추론의 마지막 단계까지
미뤄도 된다.

    It is cumbersome for the user to anticipate, right from the beginning of the
    proof of a function, the need to discard heap predicates at the last line of
    the function body. To ease the work of the user, it suffices to
    systematically apply the rule [triple_htop_post] as very first step of the
    proof of every function. The effect is to extend the postcondition of the
    function with a [\GC] predicate. This predicate may be used to absorb any
    garbage left-over at the end of the proof of the function body. If there is
    no such garbage, the tactic [xsimpl] automatically discards the [\GC]
    predicate.

함수를 증명하기도 전에 본문의 마지막 줄에서 술어를 버려야 할지를 미리 판단하기는 번거롭다. 모든
함수의 증명을 시작할 때 일괄적으로 [triple_htop_post]를 적용하면 된다. 이 규칙은 함수의 사후
조건에 [\GC]를 추가한다. 본문의 증명이 끝났을 때 남은 자원이 있으면 이 술어가 흡수하고, 남은
자원이 없으면 [xsimpl]이 [\GC]를 자동으로 제거한다.

    We implement this strategy by integrating the rule [triple_htop_post] into
    the tactic [xwp], which sets up the verification proof by computing the
    characteristic formula. To that end, we generalize the lemma [xwp_lemma],
    which the tactic [xwp] applies. Its original statement is as follows. *)

이 방법을 구현하려면 특성 공식을 계산해 검증을 시작하는 전술 [xwp]에 [triple_htop_post]를 넣으면
된다. 이를 위해 [xwp]가 적용하는 보조정리 [xwp_lemma]를 일반화한다. 기존 진술은 다음과 같다.

Parameter xwp_lemma : forall v1 v2 x t1 H Q,
  v1 = val_fun x t1 ->
  H ==> wpgen ((x,v2)::nil) t1 Q ->
  triple (trm_app v1 v2) H Q.

(** Its generalized form extends the postcondition from [Q] to [Q \*+ \GC], as
    shown below. *)

일반화한 진술에서는 다음과 같이 사후 조건 [Q]를 [Q \*+ \GC]로 확장한다.

Lemma xwp_lemma' : forall v1 v2 x t1 H Q,
  v1 = val_fun x t1 ->
  H ==> wpgen ((x,v2)::nil) t1 (Q \*+ \GC) ->
  triple (trm_app v1 v2) H Q.
Proof using. introv E M. applys triple_hgc_post. applys* xwp_lemma. Qed.

(** We update the tactic [xwp] to exploit the lemma [xwp_lemma'] instead of
    [xwp_lemma]. *)

[xwp]가 [xwp_lemma] 대신 [xwp_lemma']를 적용하도록 바꾼다.

Tactic Notation "xwp" :=
  intros; applys xwp_lemma';
  [ reflexivity | simpl; unfold wpgen_var; simpl ].

(* ----------------------------------------------------------------- *)
(** *** Example Proof in an Affine Separation Logic *)

*** 아핀 분리 논리에서의 증명 예제

(** Using the updated version of [xwp], let us revisite the proof of our
    motivating example [succ_using_incr] in a fully affine logic where any
    predicate can be discarded. *)

어떤 술어든 버릴 수 있는 아핀 논리에서, 새 [xwp]로 앞서 본 [succ_using_incr]의 명세를 다시
증명해 보자.

Module MotivatingExampleWithUpdatedXwp.
Export MotivatingExample.

(** Assume a fully affine logic. *)

모든 술어가 아핀인 논리를 가정한다.

Parameter haffine_hany : forall (H:hprop),
  haffine H.

(** Observe, in the proof below, the [\GC] introduced in the postcondition by
    the call to [xwp]. *)

아래 증명에서는 [xwp]를 호출하면 사후 조건에 [\GC]가 생긴다.

Lemma triple_succ_using_incr : forall (n:int),
  triple (succ_using_incr n)
    \[]
    (fun r => \[r = n+1]).
Proof using.
  xwp. xapp. intros r. xapp. xapp. xsimpl. { auto. }
  (* It remains to absorb the left-over reference into the [\GC] predicate *)

이제 남은 참조 셀을 [\GC]에 흡수하면 된다.
  applys himpl_hgc_r. applys haffine_hany.
Qed.

(** We will show further on how to automate the work from the last line of the
    proof above, by setting up [xsimpl] to automatically resolve goals of the
    form [H ==> \GC]. *)

뒤에서는 [H ==> \GC] 꼴의 목표를 [xsimpl]이 자동으로 해결하게 해, 위 증명의 마지막 줄도
자동화한다.

End MotivatingExampleWithUpdatedXwp.

(* ================================================================= *)
(** ** Revised Definition of [mkstruct] *)

** [mkstruct]의 정의 확장

(** Recall the definition [mkstruct], which is key to implementing [wpgen] and
    the x-tactics.

[wpgen]과 x 계열 전술 구현에 쓰이는 [mkstruct]의 정의를 떠올려 보자.

    Definition mkstruct (F:formula) : formula :=
      fun Q => \exists Q', (F Q') \* (Q' \--* Q).

    This definition can be generalized to handle not just the consequence and
    frame rules, but also the discard rule. To that end, [mkstruct] is extended
    with an additional [\GC], as follows. *)

[mkstruct]에 [\GC]를 하나 추가하면 귀결 규칙과 프레임 규칙뿐 아니라 폐기 규칙까지 다룰 수 있다.
확장한 정의는 다음과 같다.

Definition mkstruct (F:formula) : formula :=
  fun Q => \exists Q', F Q' \* (Q' \--* (Q \*+ \GC)).

(** Let us prove that this revised definition of [mkstruct] does indeed satisfy
    the [wp]-style statement of the discard rule, which is stated in a way
    similar to [wp_hgc_post]. *)

새 [mkstruct] 정의가 [wp]로 표현한 폐기 규칙을 만족함을 증명해 보자. 이 규칙은 [wp_hgc_post]와
비슷한 형태다.

Lemma mkstruct_hgc : forall Q F,
  mkstruct F (Q \*+ \GC) ==> mkstruct F Q.
Proof using.
  intros. unfold mkstruct. set (X := hgc) at 3. replace X with (\GC \* \GC).
  { xsimpl. } { subst X. apply hstar_hgc_hgc. }
Qed.

(** Further, let us prove that the revised definition of [mkstruct] still
    satisfies the four originally required properties: erasure, consequence,
    frame, and monoticity. *)

이어서 새 [mkstruct]가 원래 요구했던 제거, 귀결, 프레임, 단조성의 네 성질도 여전히 만족함을
증명하자.

Lemma mkstruct_erase : forall F Q,
  F Q ==> mkstruct F Q.
Proof using.
  intros. unfold mkstruct. xsimpl Q. apply himpl_hgc_r. apply haffine_hempty.
Qed.

Lemma mkstruct_conseq : forall F Q1 Q2,
  Q1 ===> Q2 ->
  mkstruct F Q1 ==> mkstruct F Q2.
Proof using.
  introv WQ. unfold mkstruct. xpull. intros Q'. xsimpl Q'. xchange WQ.
Qed.

Lemma mkstruct_frame : forall F H Q,
  (mkstruct F Q) \* H ==> mkstruct F (Q \*+ H).
Proof using.
  intros. unfold mkstruct. xpull. intros Q'. xsimpl Q'.
Qed.

Lemma mkstruct_monotone : forall F1 F2 Q,
  (forall Q, F1 Q ==> F2 Q) ->
  mkstruct F1 Q ==> mkstruct F2 Q.
Proof using.
  introv WF. unfolds mkstruct. xpull. intros Q'. xchange WF. xsimpl Q'.
Qed.

(** **** Exercise: 2 stars, standard, optional (mkstruct_haffine_post)

**** 연습문제: 별 2개, 표준, 선택 (mkstruct_haffine_post)

    Prove the reformulation of [triple_haffine_post] adapted to [mkstruct], for
    discarding an affine piece of postcondition. *)

사후 조건에서 아핀인 부분을 버리는 [triple_haffine_post]를 [mkstruct]에 맞게 바꾼 명제를
증명하라.

Lemma mkstruct_haffine_post : forall H Q F,
  haffine H ->
  mkstruct F (Q \*+ H) ==> mkstruct F Q.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** **** Exercise: 2 stars, standard, optional (mkstruct_haffine_pre)

**** 연습문제: 별 2개, 표준, 선택 (mkstruct_haffine_pre)

    Prove the reformulation of [triple_haffine_pre] adapted to [mkstruct], for
    discarding an affine piece of postcondition. *)

[triple_haffine_pre]를 [mkstruct]에 맞게 바꾼 명제를 증명하라. 여기서는 아핀인 부분을 버린다.

Lemma mkstruct_haffine_pre : forall H Q F,
  haffine H ->
  (mkstruct F Q) \* H ==> mkstruct F Q.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

End NewTriples.

(* ================================================================= *)
(** ** The Tactic [xaffine] and the Behavior of [xsimpl] on [\GC] *)

** [xaffine] 전술과 [\GC]에 대한 [xsimpl]의 동작

Module Xaffine.

(** The tactic [xaffine] applies to a goal of the form [haffine H]. It
    simplifies the goal using all the distributivity rules associated with
    [haffine]. Ultimately, it invokes [eauto with haffine], which can leverage
    knowledge specific to the definition of [haffine] from the Separation Logic
    setup at hand. *)

[xaffine]은 [haffine H] 꼴의 목표에 적용한다. [haffine]의 분배 규칙으로 목표를 단순화한 뒤
[eauto with haffine]을 호출한다. 이때 현재 분리 논리에서 선택한 [haffine]의 정의에 관한 사실을
활용할 수 있다.

Create HintDb haffine.

Tactic Notation "xaffine" :=
  repeat match goal with |- haffine ?H =>
    match H with
    | (hempty) => apply haffine_hempty
    | (hpure _) => apply haffine_hpure
    | (hstar _ _) => apply haffine_hstar
    | (hexists _) => apply haffine_hexists
    | (hforall _) => apply haffine_hforall
    | (hgc) => apply haffine_hgc
    | _ => eauto with haffine
    end
  end.

Lemma xaffine_demo : forall H1 H2 H3,
  haffine H1 ->
  haffine H3 ->
  haffine (H1 \* H2 \* H3).
Proof using. introv K1 KJ. xaffine. (* remains [haffine H2] *) Abort.

[haffine H2]가 남는다.

End Xaffine.

Module XsimplExtended.
Import LibSepReference.

(** The tactic [xsimpl] is extended with support for simplifying goals of the
    form [H ==> \GC] into [haffine H], using lemma [himpl_hgc_r]. For example,
    [xsimpl] can simplify the goal [H1 \* H2 ==> H2 \* \GC] into just
    [haffine H1]. *)

[xsimpl]은 보조정리 [himpl_hgc_r]로 [H ==> \GC] 꼴의 목표를 [haffine H]로 단순화할 수 있다. 예를
들어 [H1 \* H2 ==> H2 \* \GC]에서 남는 목표는 [haffine H1]뿐이다.

Lemma xsimpl_xgc_demo : forall H1 H2,
  H1 \* H2 ==> H2 \* \GC.
Proof using. intros. xsimpl. (* remains [haffine H1] *) Abort.

[haffine H1]이 남는다.

(** In addition, [xsimpl] invokes the tactic [xaffine] to simplify
    side-conditions of the form [haffine H]. For example, [xsimpl] can prove the
    following lemma. *)

[xsimpl]은 [haffine H] 꼴의 부가 조건을 단순화할 때 [xaffine]도 호출한다. 예를 들어 다음
보조정리를 [xsimpl]로 증명할 수 있다.

Lemma xsimpl_xaffine_demo : forall H1 H2,
  haffine H1 ->
  H1 \* H2 ==> H2 \* \GC.
Proof using. introv K1. xsimpl. Qed.

End XsimplExtended.

(* ================================================================= *)
(** ** Tactics for Applying the Discard Rules *)

** 폐기 규칙을 적용하는 전술

Module XGC.
Import LibSepReference.

(** This section presents the discard tactics [xgc], [xc_keep], and [xgc_post].
    Their implementation leverages the discard property of [mkstruct],
    reproduced below. *)

이 절에서는 폐기 전술 [xgc], [xc_keep], [xgc_post]를 살펴본다. 이 전술들은 아래에 다시 제시한
[mkstruct]의 폐기 성질을 이용한다.

Parameter mkstruct_hgc : forall Q F,
  mkstruct F (Q \*+ \GC) ==> mkstruct F Q.

(** The tactic [xgc H1] removes [H1] from the precondition (i.e., from the
    current state), in the course of a proof exploiting a formula produced by
    [wpgen]. More precisely, the tactic [xgc H1] removes [H1] from the current
    precondition [H]. It leverages [xsimpl] to simplify the entailment
    [H ==> H1 \* H2] and infer [H2], which describes what remains after removing
    [H1] from [H]. *)

[wpgen]이 만든 공식을 이용해 증명할 때 [xgc H1]은 현재 상태를 나타내는 사전 조건 [H]에서 [H1]을
제거한다. 이 전술은 [xsimpl]로 함의 [H ==> H1 \* H2]를 단순화하면서 [H2]를 추론한다. [H2]는 [H]에서
[H1]을 제거하고 남은 부분이다.

Lemma xgc_lemma: forall H1 H2 H F Q,
  H ==> H1 \* H2 ->
  haffine H1 ->
  H2 ==> mkstruct F Q ->
  H ==> mkstruct F Q.
Proof using.
  introv WH K M. xchange WH. xchange M.
  applys himpl_trans mkstruct_frame.
  applys himpl_trans_r mkstruct_hgc.
  applys mkstruct_conseq. xsimpl.
Qed.

Tactic Notation "xgc" constr(H) :=
  eapply (@xgc_lemma H); [ xsimpl | xaffine | ].

Lemma xgc_demo : forall H1 H2 H3 F Q,
  haffine H2 ->
  (H1 \* H2 \* H3) ==> mkstruct F Q.
Proof using. introv K2. xgc H2. (* clears [H2] *) Abort.

[H2]를 제거한다.

(** The tactic [xgc_keep H] is a variant of [xgc] that enables discarding
    everything but [H] from the precondition.

[xgc_keep H]는 [xgc]의 변형으로, 사전 조건에서 [H]만 남기고 나머지는 모두 버린다.

    The implementation of the tactic leverages the same lemma [xgc_lemma], but
    providing [H2] instead of [H1]. *)

이 전술도 [xgc_lemma]를 쓰되 [H1] 대신 [H2]를 지정한다.

Tactic Notation "xgc_keep" constr(H) :=
  eapply (@xgc_lemma _ H); [ xsimpl | xaffine | ].

Lemma xgc_keep_demo : forall H1 H2 H3 F Q,
  haffine H1 ->
  haffine H3 ->
  (H1 \* H2 \* H3) ==> mkstruct F Q.
Proof using. introv K1 K3. xgc_keep H2. Abort.

(** The tactic [xgc_post] simply extends the postcondition with a [\GC], to
    enable subsequent discarding of heap predicates in the final entailment. *)

[xgc_post]는 사후 조건에 [\GC]를 추가한다. 그러면 나중에 마지막 함의를 증명할 때 힙 술어를 버릴
수 있다.

Lemma xgc_post_lemma : forall H Q F,
  H ==> mkstruct F (Q \*+ \GC) ->
  H ==> mkstruct F Q.
Proof using. introv M. xchange M. applys mkstruct_hgc. Qed.

Tactic Notation "xgc_post" :=
  apply xgc_post_lemma.

(** The example below illustrates a usage of the [xgc_post] tactic. *)

다음은 [xgc_post]를 사용하는 예다.

Lemma xgc_keep_demo : forall H1 H2 H3 F Q,
  haffine H1 ->
  haffine H3 ->
  H1 ==> mkstruct F (Q \*+ H2 \*+ H3) ->
  H1 ==> mkstruct F Q.
Proof using.
  introv K1 K3 M.
  xgc_post. (* add [\GC] to the postcondition [Q] *)

사후 조건 [Q]에 [\GC]를 추가한다.
  xchange M. applys mkstruct_conseq.
  xsimpl.
Qed.

End XGC.

(* ################################################################# *)
(** * Optional Material *)

* 선택 학습

(* ================================================================= *)
(** ** Alternative Statement for Distribution of [haffine] on Quantifiers *)

** 한정자에 대한 [haffine]의 분배 성질을 표현하는 다른 방법

Module HaffineQuantifiers.

(** Recall the lemmas [haffine_hexists] and [haffine_hforall].

보조정리 [haffine_hexists]와 [haffine_hforall]을 떠올려 보자.

    Lemma haffine_hexists : forall A (J:A->hprop),
      (forall x, haffine (J x)) ->
      haffine (\exists x, (J x)).
    Lemma haffine_hforall : forall A `{Inhab A} (J:A->hprop),
      (forall x, haffine (J x)) ->
      haffine (\forall x, (J x)).

    They can be reformulated in a more concise way, as explained next. *)

이 두 보조정리는 다음과 같이 더 간결하게 표현할 수 있다.

(** First, to smoothly handle the distribution on the quantifiers, let us extend
    the notion of "affinity" to postconditions. The predicate [haffine_post J]
    asserts that [haffine] holds of [J x] for any [x]. *)

우선 한정자에 대한 분배 성질을 다루기 쉽도록 아핀성을 사후 조건으로 확장한다. [haffine_post J]는
모든 [x]에 대해 [J x]가 [haffine]을 만족한다는 뜻이다.

Definition haffine_post (A:Type) (J:A->hprop) : Prop :=
  forall x, haffine (J x).

(** The rules then reformulate as follows. *)

그러면 앞의 두 규칙을 다음과 같이 쓸 수 있다.

Lemma haffine_hexists : forall A (J:A->hprop),
  haffine_post J ->
  haffine (hexists J).
Proof using. introv F1 (x&Hx). applys* F1. Qed.

Lemma haffine_hforall : forall A `{Inhab A} (J:A->hprop),
  haffine_post J ->
  haffine (hforall J).
Proof using.
  introv IA F1 Hx. lets N: hforall_inv Hx. applys* F1 (arbitrary (A:=A)).
Qed.

End HaffineQuantifiers.

(* ================================================================= *)
(** ** Deriving the Rule GC-Post from the Rule GC-Pre *)

** GC-Pre에서 GC-Post 유도하기

Module FromPreToPostGC.
Import Rules ProofsSameSemantics.

(** Earlier on, we proved that [triple_hgc_pre] is derivable from
    [triple_hgc_post], through a simple application of the frame rule. We wrote
    that, reciprocally, the rule [triple_hgc_post] is derivable from
    [triple_hgc_pre], yet with a slightly more involved proof. Let us present
    this proof. Concretely, assume [triple_hgc_pre] and let us prove the result
    [triple_hgc_post]. *)

앞서 프레임 규칙을 한 번 적용해 [triple_hgc_post]에서 [triple_hgc_pre]를 유도했다. 반대로
[triple_hgc_pre]에서 [triple_hgc_post]도 유도할 수 있지만 증명이 조금 더 복잡하다고 했다. 이제
[triple_hgc_pre]를 가정하고 [triple_hgc_post]를 증명해 보자.

Parameter triple_hgc_pre : forall t H Q,
  triple t H Q ->
  triple t (H \* \GC) Q.

Parameter triple_hgc_post : forall t H Q,
  triple t H (Q \*+ \GC) ->
  triple t H Q.

(** The key idea of the proof is that a term [t] admits the same behavior as
    [let x = t in x]. Recall from chapter [Rules] the lemma
    [eta_same_triples] which asserts the equivalence of [t] and
    [let x = t in x]. *)

증명은 항 [t]와 [let x = t in x]의 동작이 같다는 점을 이용한다. [Rules]에서 두 항의 동치를
나타내는 보조정리 [eta_same_triples]를 다뤘다.

Parameter eta_same_triples : forall (t:trm) (x:var) H Q,
   triple t H Q <-> triple (trm_let x t x) H Q.

(** To discard a predicate from the postcondition of [t] if we only have at hand
    a rule for discarding predicates from preconditions, we replace [t] with
    [let x = t in x] and apply the discard rule after evaluating [t] but before
    returning the variable [x]. *)

사전 조건에서 술어를 버리는 규칙만으로 [t]의 사후 조건에서 술어를 버리려면, [t]를
[let x = t in x]로 바꾼다. 그러면 [t] 평가를 마친 뒤 변수 [x]를 반환하기 전에 폐기 규칙을 적용할
수 있다.

Lemma triple_hgc_post_from_hgc_pre : forall t H Q,
  triple t H (Q \*+ \GC) ->
  triple t H Q.
Proof using.
  introv M. rewrite (eta_same_triples t "x"). applys triple_let.
  { applys M. }
  { intros v. simpl. applys triple_hgc_pre. applys triple_val. auto. }
Qed.

End FromPreToPostGC.

(* ================================================================= *)
(** ** Historical Notes *)

** 역사적 배경

(** The seminal presentation of Separation Logic concerned a linear logic for a
    programming language with explicit deallocation. More recent works on
    Separation Logic for ML-style languages equipped with a garbage collector
    consider affine logics. For example, the original presentation of the Iris
    framework provides an affine entailment, for which [H ==> \[]] is always
    true. Follow-up work on Iris provides encodings for supporting linear
    resources, i.e., resources that cannot be dropped on the floor.

분리 논리를 처음 제시한 연구에서는 메모리를 명시적으로 해제하는 프로그래밍 언어를 위한 선형
논리를 다뤘다. 이후 가비지 컬렉터를 갖춘 ML 계열 언어를 연구하면서 아핀 논리도 쓰이기 시작했다.
예를 들어 초기 Iris에서는 [H ==> \[]]가 언제나 참인 아핀 함의를 제공했다. 후속 연구에서는
마음대로 버릴 수 없는 선형 자원도 표현하는 방법을 제시했다.

    The present chapter gives a presentation of Separation Logic featuring a
    customizable predicate [haffine] for controlling which resources should be
    treated as affine, and which ones should be treated as linear. This direct
    approach to controlling linearity was introduced in the context of CFML, in
    work by [Guéneau, Jourdan, Charguéraud, and Pottier 2019] (in Bib.v). *)

이 장에서는 [haffine]을 용도에 맞게 정의해 어떤 자원을 아핀으로, 어떤 자원을 선형으로 다룰지
정하는 분리 논리를 살펴봤다. 선형성을 이렇게 직접 제어하는 방법은 CFML을 대상으로 한
[Guéneau, Jourdan, Charguéraud, and Pottier 2019]의 연구에서 도입했다(Bib.v 참고).

(* 2026-08-24 10:09 *)

-/

open SLF.Wand

def haffinePost (A : Affinity) (J : α → Hprop) := ∀ x, haffine A (J x)

theorem haffine_hforall' {A : Affinity} {J : α → Hprop} (one : ∃ x, haffine A (J x)) :
    haffine A (hforall J) := one.elim fun x hx => haffine_hforall x hx

theorem haffine_hforall_inhabited {A : Affinity} [Inhabited α] {J : α → Hprop}
    (aff : haffinePost A J) : haffine A (hforall J) := haffine_hforall default (aff default)

theorem haffine_hstar_hpure_l {A : Affinity} {p : Prop} {P : Hprop} (aff : p → haffine A P) :
    haffine A (hstar (hpure p) P) := by
  intro h hh
  obtain ⟨proof, holds⟩ := (hstar_pure_l _ _ _).mp hh
  exact aff proof h holds

theorem himpl_hgc_r {A : Affinity} {P : Hprop} (hp : haffine A P) : himpl P (hgc A) :=
  (haffine_equiv A P).mp hp

theorem himpl_hgc_absorb_r {A : Affinity} {P : Hprop} (hp : haffine A P) :
    himpl (hstar (hgc A) P) (hgc A) := by
  sorry

def framePost (Q : Post) (F : Hprop) : Post := fun v => hstar (Q v) F

private theorem framePost_swap (Q : Post) (F G : Hprop) :
    framePost (framePost Q F) G = framePost (framePost Q G) F := by
  funext v
  simp only [framePost, hstar_assoc, hstar_comm F G]

theorem triple_conseq {A : Affinity} {t : Trm} {P P' : Hprop} {Q Q' : Post}
    (run : tripleAffine A t P' Q') (pre : himpl P P') (post : qimpl Q' Q) : tripleAffine A t P Q :=
  LibSepReference.triple_conseq pre run (fun v => hstar_mono (post v) (himpl_refl _))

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

theorem triple_seq {A : Affinity} {t u : Trm} {P I : Hprop} {Q : Post}
    (first : tripleAffine A t P (fun _ => I)) (second : tripleAffine A u I Q) :
    tripleAffine A (.seq t u) P Q := by
  intro s hp
  apply Eval.seq (first s hp)
  intro _ h hh
  exact triple_hgc_post (triple_frame (F := hgc A) second) h hh

theorem triple_haffine_post {A : Affinity} {t : Trm} {P F : Hprop} {Q : Post}
    (aff : haffine A F) (run : tripleAffine A t P (framePost Q F)) : tripleAffine A t P Q := by
  sorry

theorem triple_hgc_post_from_triple_haffine_post {A : Affinity} {t : Trm} {P : Hprop} {Q : Post}
    (run : tripleAffine A t P (framePost Q (hgc A))) : tripleAffine A t P Q := by
  sorry

theorem triple_haffine_pre {A : Affinity} {t : Trm} {P F : Hprop} {Q : Post}
    (aff : haffine A F) (run : tripleAffine A t P Q) : tripleAffine A t (hstar P F) Q := by
  sorry

theorem triple_conseq_frame_hgc {A : Affinity} {t : Trm} {P F H : Hprop} {R Q : Post}
    (run : tripleAffine A t P R) (pre : himpl H (hstar P F))
    (post : qimpl (framePost R F) (framePost Q (hgc A))) : tripleAffine A t H Q := by
  sorry

theorem triple_ramified_frame_hgc {A : Affinity} {t : Trm} {P H : Hprop} {R Q : Post}
    (run : tripleAffine A t P R) (pre : himpl H (hstar P (qwand R (framePost Q (hgc A))))) :
    tripleAffine A t H Q := by
  sorry

theorem wp_conseq {A : Affinity} (t : Trm) {P Q : Post} (post : qimpl P Q) :
    himpl (wpAffine A t P) (wpAffine A t Q) :=
  fun h run => eval_conseq run (fun v => hstar_mono (post v) (himpl_refl _))

theorem wp_frame (A : Affinity) (t : Trm) (H : Hprop) (Q : Post) :
    himpl (hstar (wpAffine A t Q) H) (wpAffine A t (framePost Q H)) :=
  triple_frame (show tripleAffine A t (wpAffine A t Q) Q from fun _ run => run)

theorem wp_hgc_post (A : Affinity) (t : Trm) (Q : Post) :
    himpl (wpAffine A t (framePost Q (hgc A))) (wpAffine A t Q) := by
  sorry

theorem wp_haffine_pre {A : Affinity} (t : Trm) {H : Hprop} (Q : Post) (aff : haffine A H) :
    himpl (hstar (wpAffine A t Q) H) (wpAffine A t Q) := by
  sorry

theorem wp_ramified (A : Affinity) (t : Trm) (R Q : Post) :
    himpl (hstar (wpAffine A t R) (qwand R (framePost Q (hgc A)))) (wpAffine A t Q) := by
  sorry

theorem xwp_lemma' {A : Affinity} {x : String} {v : Val} {body : Trm} {H : Hprop} {Q : Post}
    (pre : himpl H (WPgen.wpgen [(x,v)] body (framePost Q (hgc A)))) :
    tripleAffine A (.app (.val (.fn x body)) (.val v)) H Q :=
  WPsound.triple_app_fun_from_wpgen pre

def mkstruct (A : Affinity) (F : WPgen.Formula) : WPgen.Formula :=
  fun Q => WPgen.mkstruct F (framePost Q (hgc A))

theorem mkstruct_hgc (A : Affinity) (F : WPgen.Formula) (Q : Post) :
    himpl (mkstruct A F (framePost Q (hgc A))) (mkstruct A F Q) := by
  have collapse : framePost (framePost Q (hgc A)) (hgc A) = framePost Q (hgc A) := by
    funext v
    simp only [framePost, hstar_assoc, hstar_hgc_hgc]
  simp only [mkstruct, collapse]
  exact himpl_refl _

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

theorem mkstruct_haffine_post {A : Affinity} {H : Hprop} (Q : Post) (F : WPgen.Formula)
    (aff : haffine A H) : himpl (mkstruct A F (framePost Q H)) (mkstruct A F Q) := by
  sorry

theorem mkstruct_haffine_pre {A : Affinity} {H : Hprop} (Q : Post) (F : WPgen.Formula)
    (aff : haffine A H) : himpl (hstar (mkstruct A F Q) H) (mkstruct A F Q) := by
  sorry

theorem xsimpl_xaffine_demo {A : Affinity} (P Q : Hprop) (aff : haffine A P) :
    himpl (hstar P Q) (hstar Q (hgc A)) := by
  rw [hstar_comm P Q]
  exact hstar_mono (himpl_refl Q) (himpl_hgc_r aff)

theorem xgc_lemma {A : Affinity} {drop keep H : Hprop} {F : WPgen.Formula} {Q : Post}
    (parts : himpl H (hstar drop keep)) (aff : haffine A drop)
    (run : himpl keep (mkstruct A F Q)) : himpl H (mkstruct A F Q) := by
  rw [hstar_comm drop keep] at parts
  exact himpl_trans parts (himpl_trans (hstar_mono run (himpl_refl _)) (mkstruct_haffine_pre Q F aff))

theorem xgc_post_lemma {A : Affinity} {H : Hprop} {Q : Post} {F : WPgen.Formula}
    (run : himpl H (mkstruct A F (framePost Q (hgc A)))) : himpl H (mkstruct A F Q) :=
  himpl_trans run (mkstruct_hgc _ _ _)

syntax "slf_xaffine" : tactic
macro_rules
  | `(tactic| slf_xaffine) =>
    `(tactic| first | assumption | apply haffine_hgc | apply haffine_hpure | apply haffine_hempty | (apply haffine_hstar <;> slf_xaffine) | (apply haffine_hexists; intro x; slf_xaffine))

macro "slf_xgc" H:term : tactic =>
  `(tactic| apply xgc_lemma (drop := $H) <;> first | slf_xaffine | skip)

macro "slf_xgc_keep" H:term : tactic =>
  `(tactic| apply xgc_lemma (keep := $H) <;> first | slf_xaffine | skip)

macro "slf_xgc_post" : tactic => `(tactic| apply xgc_post_lemma)

namespace MotivatingExample

private def unaryTerm (op : Prim) (x : Trm) : Trm := .app (.val (.prim op)) x
private def binaryTerm (op : Prim) (x y : Trm) : Trm := .app (unaryTerm op x) y

def incr : Val := .fn "p" <|
  .letIn "n" (unaryTerm .get (.var "p")) <|
  .letIn "m" (binaryTerm .add (.var "n") (.val (.int 1))) <|
  binaryTerm .set (.var "p") (.var "m")

def succ_using_incr : Val := .fn "n" <|
  .letIn "p" (unaryTerm .ref (.var "n")) <|
  .seq (.app (.val incr) (.var "p")) (unaryTerm .get (.var "p"))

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

theorem triple_succ_using_incr_affine (n : Int) :
    tripleAffine allHeaps (.app (.val succ_using_incr) (.val (.int n))) hempty
      (fun r => hpure (r = .int (n+1))) := by
  intro s hs
  apply eval_conseq (triple_succ_using_incr n s hs)
  intro r
  exact hstar_mono (himpl_refl _) (himpl_hgc_r (A := allHeaps) (fun _ _ => trivial))

end MotivatingExample

theorem xgc_keep_demo (H₁ H₂ H₃ : Hprop) (F : WPgen.Formula) (Q : Post)
    (_ : haffine allHeaps H₁) (_ : haffine allHeaps H₃)
    (run : himpl H₁ (mkstruct allHeaps F (framePost (framePost Q H₂) H₃))) :
    himpl H₁ (mkstruct allHeaps F Q) :=
  himpl_trans run (himpl_trans (mkstruct_haffine_post _ _ (fun _ _ => trivial : haffine allHeaps H₃))
    (mkstruct_haffine_post _ _ (fun _ _ => trivial : haffine allHeaps H₂)))

/- 마지막 절은 사전 조건에서 버리는 규칙만 주어진 추상 논리에서의 유도다. -/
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

end SLF.Affine
