import SoftwareFoundation.«06_SLF».ch16_LibSepReference

namespace SLF.Wand

/-
(** * Wand: The Magic Wand and Other Operators *)

* Wand: 분리 함의와 그 밖의 연산자

Set Implicit Arguments.
From SLF Require Import LibSepReference.
From SLF Require Repr.
Close Scope trm_scope.

Implicit Types h : heap.
Implicit Types P : Prop.
Implicit Types H : hprop.
Implicit Types Q : val->hprop.

(* ################################################################# *)
(** * First Pass *)

* 기본 내용

(** This chapter presents some additional Separation Logic operators:

이 장에서는 분리 논리에서 사용할 연산자를 몇 가지 더 소개한다.

    - the disjunction, written [hor H1 H2],

- 논리합은 [hor H1 H2]라고 쓴다.
    - the non-separating conjunction, written [hand H1 H2],

- 비분리 논리곱은 [hand H1 H2]라고 쓴다.
    - the "forall", named [hforall] and written [\forall x, H],
    - the "magic wand", named [hwand] and written [H1 \-* H2],

- 분리 함의(magic wand)의 이름은 [hwand]이고, [H1 \-* H2]라고 쓴다.
    - the "magic wand for postconditions", named [qwand] and written
      [Q1 \--* Q2].

- 사후 조건에 대한 분리 함의의 이름은 [qwand]이고, [Q1 \--* Q2]라고 쓴다.

    The magic wand operator has multiple uses:

분리 함의 연산자는 여러 곳에서 쓰인다.

    - it is key to formulating the "ramified frame rule", a more practical rule
      for exploiting the frame and consequence properties,

- 프레임 성질과 귀결 성질을 함께 활용하기 편한 ‘확장 프레임 규칙(ramified frame rule)’을
표현하는 데 핵심이 된다.
    - it will be used in the chapter [WPgen] to define a
      weakest-precondition generator, and

- [WPgen] 장에서는 최약 사전 조건 생성기를 정의할 때 사용한다.
    - it can be useful to state the specifications for certain data structures.

- 일부 자료구조의 명세를 작성할 때도 유용하다.

    This chapter is organized as follows:

이 장의 순서는 다음과 같다.

    - definition and properties of [hand], [hor], and [hforall],

- [hand], [hor], [hforall]의 정의와 성질
    - definition and properties of the magic wand operator,

- 분리 함의 연산자의 정의와 성질
    - generalization of the magic wand to postconditions,

- 사후 조건으로 분리 함의 일반화하기
    - extension of the [xsimpl] tactic to handle the magic wand,

- [xsimpl] 전술이 분리 함의를 다루도록 확장하기
    - statement and benefits of the ramified frame rule.

- 확장 프레임 규칙의 내용과 장점

    The "optional material" presents several equivalent definitions for magic
    wand. *)

선택 절에서는 분리 함의를 정의하는 서로 동치인 방법들을 살펴본다.

(* ================================================================= *)
(** ** Definition of the Operator [hforall] *)

** [hforall] 연산자의 정의


-/

open SLF.LibSepReference SLF.LibSepFmap

theorem hforall_intro {J : α → Hprop} {h : Heap} (p : ∀ x, J x h) : hforall J h := p

theorem hforall_specialize (J : α → Hprop) (x : α) : himpl (hforall J) (J x) :=
  fun _ p => p x

theorem himpl_hforall_r {P : Hprop} {J : α → Hprop} (h : ∀ x, himpl P (J x)) :
    himpl P (hforall J) := fun s hs x => h x s hs

/-
Module Hforall.

(** The heap predicate [\forall x, H] holds of a heap [h] that, for any possible
    value of [x], satisfies [H]. It may be puzzling at first what could possibly
    be the use case for such a universal quantification, but we will see several
    examples through this chapter -- in particular the encoding of the
    non-separating conjunction ([hand]) and of the magic wand on postconditions
    ([qwand]).

힙 [h]가 [\forall x, H]를 만족한다는 것은 [x]에 어떤 값을 주어도 그 힙에서 [H]가 성립한다는
뜻이다. 처음에는 힙에 이런 전칭 한정이 왜 필요한가 싶을 수 있다. 이 장에서 비분리 논리곱([hand])과
사후 조건에 대한 분리 함의([qwand])를 정의하며 쓰임새를 살펴본다.

    The predicate [\forall x, H] stands for [hforall (fun x => H)], where the
    definition of [hforall] follows the same pattern as [hexists]. *)

[\forall x, H]는 [hforall (fun x => H)]의 표기다. [hforall]의 정의 방식은 [hexists]와 같다.

Definition hforall (A : Type) (J : A -> hprop) : hprop :=
  fun h => forall x, J x h.

Notation "'\forall' x1 .. xn , H" :=
  (hforall (fun x1 => .. (hforall (fun xn => H)) ..))
  (at level 39, x1 binder, H at level 50, right associativity,
   format "'[' '\forall' '/ '  x1  ..  xn , '/ '  H ']'").

(** To follow the rest of this chapter, it suffices to have in mind the
    introduction and elimination rules for [hforall]. *)

이후 내용을 따라가기 위해서는 [hforall]의 도입 규칙과 제거 규칙을 기억하면 된다.

Lemma hforall_intro : forall A (J:A->hprop) h,
  (forall x, J x h) ->
  (hforall J) h.
Proof using. introv M. applys* M. Qed.

Lemma hforall_inv : forall A (J:A->hprop) h,
  (hforall J) h ->
  forall x, J x h.
Proof using. introv M. applys* M. Qed.

(** The introduction rule in an entailment for [\forall] appears below. To
    prove that a heap satisfies [\forall x, J x], we must show that, for any
    [x], this heap satisfies [J x]. *)

힙 함의에서 [\forall]의 도입 규칙은 다음과 같다. 힙이 [\forall x, J x]를 만족함을 증명하려면
임의의 [x]에 대해 같은 힙이 [J x]를 만족함을 보인다.

Lemma himpl_hforall_r : forall A (J:A->hprop) H,
  (forall x, H ==> J x) ->
  H ==> (\forall x, J x).
Proof using. introv M. intros h K x. apply~ M. Qed.

(** The elimination rule in an entailment for [\forall] appears below. Assuming
    a heap satisfies [\forall x, J x], we can derive that the same heap
    satisfies [J v] for any desired value [v]. *)

힙 함의에서 [\forall]의 제거 규칙은 다음과 같다. 힙이 [\forall x, J x]를 만족한다면 원하는 값
[v]를 골라 같은 힙이 [J v]를 만족한다고 결론 내릴 수 있다.

Lemma hforall_specialize : forall A (v:A) (J:A->hprop),
  (\forall x, J x) ==> (J v).
Proof using. intros. intros h K. apply* K. Qed.

(** The lemma [hforall_specialize] can equivalently be formulated in the
    following way, which makes it easier to apply in some cases. *)

[hforall_specialize]는 다음과 같은 동치인 형태로도 쓸 수 있다. 경우에 따라 이 형태가 더 적용하기
쉽다.

Lemma himpl_hforall_l : forall A (v:A) (J:A->hprop) H,
  J v ==> H ->
  (\forall x, J x) ==> H.
Proof using. introv M. applys himpl_trans_r M. applys hforall_specialize. Qed.

(** Universal quantifers that appear in the precondition of a triple may be
    specialized like universal quantifiers appearing on the left-hand side of an
    entailment. *)

트리플의 사전 조건에 나오는 전칭 한정사도 힙 함의의 왼쪽에 있을 때처럼 특정 값으로 구체화할 수
있다.

Lemma triple_hforall : forall A (v:A) t (J:A->hprop) Q,
  triple t (J v) Q ->
  triple t (\forall x, J x) Q.
Proof.
  introv M. applys triple_conseq M.
  { applys hforall_specialize. }
  { applys qimpl_refl. }
Qed.

End Hforall.

(* ================================================================= *)
(** ** Definition of the Operator [hor] *)

** [hor] 연산자의 정의

Module Hor.

(** The heap predicate [hor H1 H2] describes a heap that satisfies [H1] or
    satifies [H2] (or possibly both). In other words, the heap predicate
    [hor H1 H2] lifts the disjunction operator [P1 \/ P2] from [Prop] to
    [hprop].

[hor H1 H2]는 [H1]이나 [H2] 중 적어도 하나를 만족하는 힙을 나타낸다. 둘 다 만족해도 된다. 즉
[hor H1 H2]는 [Prop]의 논리합 [P1 \/ P2]를 [hprop] 수준으로 옮긴 것이다.

    The disjunction operator does not appear to be critically useful in
    practice, because it can be encoded using Rocq's conditional construct, or
    using pattern matching. Nevertheless, there are situations where it proves
    handy.

논리합은 Rocq의 조건식이나 패턴 매칭으로도 표현할 수 있어 실무에서 꼭 필요한 연산자는 아니다.
그래도 직접 쓰면 편리한 상황이 있다.

    The heap disjunction predicate admits a direct definition as a function over
    heaps, written [hor']. *)

힙의 논리합은 힙을 받는 함수 [hor']로 직접 정의할 수 있다.


-/

def hor (P Q : Hprop) : Hprop := fun h => P h ∨ Q h

theorem himpl_hor_l {P Q R : Hprop} (p : himpl P R) (q : himpl Q R) : himpl (hor P Q) R :=
  fun h e => e.elim (p h) (q h)

theorem hor_comm (P Q : Hprop) : hor P Q = hor Q P :=
  funext fun _ => propext or_comm

/-
Definition hor' (H1 H2 : hprop) : hprop :=
  fun h => H1 h \/ H2 h.

(** An alternative definition leverages the [\exists] quantifier. The
    definition, shown below, reads as follows: "there exists an unspecified
    boolean value [b] such that if [b] is true then [H1] holds, else if [b] is
    false then [H2] holds".

[\exists]로도 정의할 수 있다. 아래 식은 “어떤 불리언 [b]가 존재해 [b]가 참이면 [H1]이 성립하고,
거짓이면 [H2]가 성립한다”라고 읽는다.

    The benefit of this definition is that its properties can be established
    without manipulating heaps explicitly. *)

이 정의를 쓰면 힙 자체를 명시적으로 조작하지 않고도 연산자의 성질을 증명할 수 있다.

Definition hor (H1 H2 : hprop) : hprop :=
  \exists (b:bool), if b then H1 else H2.

(** **** Exercise: 3 stars, standard, optional (hor_eq_hor')

**** 연습문제: 별 3개, 표준, 선택 (hor_eq_hor')

    Prove the equivalence of the definitions [hor] and [hor']. *)

두 정의 [hor]와 [hor']가 동치임을 증명하라.

Lemma hor_eq_hor' :
  hor = hor'.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** The two introduction rules for [hor] assert that if [H1] holds, then
    [hor H1 H2] holds; and, symmetrically, if [H2] holds, then [hor H1 H2]
    holds. *)

[hor]의 두 도입 규칙은 [H1]이 성립하면 [hor H1 H2]가 성립하고, 마찬가지로 [H2]가 성립해도
[hor H1 H2]가 성립한다는 뜻이다.

Lemma himpl_hor_r_l : forall H1 H2,
  H1 ==> hor H1 H2.
Proof using. intros. unfolds hor. exists* true. Qed.

Lemma himpl_hor_r_r : forall H1 H2,
  H2 ==> hor H1 H2.
Proof using. intros. unfolds hor. exists* false. Qed.

(** In practice, these rules are easier to exploit when combined with a
    transitivity step. *)

실제 증명에서는 이 규칙들을 함의의 추이성과 결합하면 더 쓰기 쉽다.

Lemma himpl_hor_r_l_trans : forall H1 H2 H3,
  H3 ==> H1 ->
  H3 ==> hor H1 H2.
Proof using. introv W. applys himpl_trans W. applys himpl_hor_r_l. Qed.

Lemma himpl_hor_r_r_trans : forall H1 H2 H3,
  H3 ==> H2 ->
  H3 ==> hor H1 H2.
Proof using. introv W. applys himpl_trans W. applys himpl_hor_r_r. Qed.

(** The elimination rule asserts that, if [hor H1 H2] holds, then we can perform
    a case analysis on whether it is [H1] or [H2] that holds. Concretely, to
    show that [hor H1 H2] entails a heap predicate [H3], we must show both that
    [H1] entails [H3] and that [H2] entails [H3]. *)

제거 규칙에 따르면 [hor H1 H2]가 성립할 때 [H1]이 성립하는 경우와 [H2]가 성립하는 경우로 나눌 수
있다. 구체적으로 [hor H1 H2]가 [H3]를 함의함을 보이려면 [H1]이 [H3]를 함의하고 [H2]도 [H3]를
함의함을 보인다.

Lemma himpl_hor_l : forall H1 H2 H3,
  H1 ==> H3 ->
  H2 ==> H3 ->
  hor H1 H2 ==> H3.
Proof using.
  introv M1 M2. unfolds hor. applys himpl_hexists_l. intros b. case_if*.
Qed.

(** The operator [hor] is commutative. To establish this property, it is useful
    to exploit the following lemma, called [if_neg], for swapping the two
    branches of a conditional by negating its boolean condition. *)

[hor]에서는 두 인자의 순서를 바꿀 수 있다. 이 성질을 증명할 때는 불리언 조건을 부정하면서
조건식의 두 분기를 맞바꾸는 보조정리 [if_neg]가 유용하다.

Lemma if_neg : forall (b:bool) A (X Y:A),
  (if b then X else Y) = (if neg b then Y else X).
Proof using. intros. case_if*. Qed.

(** **** Exercise: 2 stars, standard, especially useful (hor_comm)

**** 연습문제: 별 2개, 표준, 특히 유용 (hor_comm)

    Prove that [hor] is a symmetric operator. Hint: exploit [hprop_op_comm] and
    [if_neg] (from chapter [Himpl]). *)

[hor]의 두 인자를 바꿔도 결과가 같음을 증명하라. 힌트: [Himpl] 장의 [hprop_op_comm]과 [if_neg]를
쓰라.

Lemma hor_comm : forall H1 H2,
  hor H1 H2 = hor H2 H1.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

Module HorExample.
Import Repr.
Implicit Types q : loc.

(** **** Exercise: 4 stars, standard, especially useful (hor_comm)

**** 연습문제: 별 4개, 표준, 특히 유용 (hor_comm)

    Prove that the representation predicate [MList] introduced in chapter
    [Repr] can be equivalently characterized using the predicate [hor], as
    shown below. Hint: to prove this equivalence, do not attempt a proof by
    induction, and do not attempt to unfold [MList]. Instead, work using the
    equalities [MList_nil] and [MList_cons]. You may want to begin the proof by
    applying [himpl_antisym] and calling [destruct] on [L]. *)

[Repr] 장에서 소개한 표현 술어 [MList]를 다음처럼 [hor]로도 동치이게 나타낼 수 있음을 증명하라.
힌트: 귀납법을 쓰거나 [MList]를 펼치려 하지 말고 [MList_nil]과 [MList_cons] 등식을 사용하라.
먼저 [himpl_antisym]을 적용한 뒤 [L]에 [destruct]를 적용하면 좋다.

Lemma MList_using_hor : forall L p,
  MList L p =
     hor (\[L = nil /\ p = null])
         (\exists x q L', \[L = x::L']
                       \* (p ~~~>`{ head := x; tail := q})
                       \* (MList L' q)).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

End HorExample.
End Hor.

(* ================================================================= *)
(** ** Definition of the Operator [hand] *)

** [hand] 연산자의 정의

Module Hand.
Import Hforall Hor.

(** The heap predicate [hand H1 H2] describes a single heap that satisfies [H1]
    and at the same time satifies [H2]. In other words, the heap predicate
    [hand H1 H2] lifts the disjunction operator [P1 /\ P2] from [Prop] to
    [hprop]. The heap predicate [hand] admits a direct definition as a function
    over heaps. *)

[hand H1 H2]는 같은 힙 하나가 [H1]과 [H2]를 동시에 만족한다는 뜻이다. 즉 [hand H1 H2]는 [Prop]의
논리곱 [P1 /\ P2]를 [hprop] 수준으로 옮긴 것이다. [hand]는 힙을 받는 함수로 직접 정의할 수 있다.


-/

def hand (P Q : Hprop) : Hprop := fun h => P h ∧ Q h

theorem himpl_hand_r {P Q R : Hprop} (p : himpl R P) (q : himpl R Q) : himpl R (hand P Q) :=
  fun h e => ⟨p h e, q h e⟩

theorem hand_comm (P Q : Hprop) : hand P Q = hand Q P :=
  funext fun _ => propext and_comm

/-
Definition hand' (H1 H2 : hprop) : hprop :=
  fun h => H1 h /\ H2 h.

(** An alternative definition leverages the [\forall] quantifier. The definition
    reads as follows: "for any boolean value [b], if [b] is true then [H1]
    should hold, and if [b] is false then [H2] should hold". *)

[\forall]을 써도 된다. “어떤 불리언 [b]를 주어도, [b]가 참이면 [H1]이 성립하고 [b]가 거짓이면
[H2]가 성립해야 한다”라는 뜻이다.

Definition hand (H1 H2 : hprop) : hprop :=
  \forall (b:bool), if b then H1 else H2.

(** **** Exercise: 2 stars, standard, especially useful (hand_eq_hand')

**** 연습문제: 별 2개, 표준, 특히 유용 (hand_eq_hand')

    Prove the equivalence of the definitions [hand] and [hand']. Use functional
    extensionality to get started. *)

함수 외연성을 적용하는 것으로 시작해 [hand]와 [hand']의 정의가 동치임을 증명하라.

Lemma hand_eq_hand' :
  hand = hand'.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** The introduction and elimination rules for [hand] are as follows.

[hand]의 도입 규칙과 제거 규칙은 다음과 같다.

    - If "[H1] and [H2]" holds, then in particular [H1] holds.

- “[H1] 그리고 [H2]”가 성립하면 [H1]이 성립한다.
    - Symmetrically, if "[H1] and [H2]" holds, then in particular [H2] holds.

- 마찬가지로 “[H1] 그리고 [H2]”가 성립하면 [H2]도 성립한다.
    - Reciprocally, to prove that a heap predicate [H3] entails
      "[H1] and [H2]", we must prove that [H3] entails [H1], and that
      [H3] satisfies [H2].

- 반대로 힙 술어 [H3]가 “[H1] 그리고 [H2]”를 함의함을 보이려면 [H3]가 [H1]을 함의하고 [H3]가
[H2]도 함의함을 각각 증명해야 한다.
*)

Lemma himpl_hand_l_r : forall H1 H2,
  hand H1 H2 ==> H1.
Proof using. intros. unfolds hand. applys* himpl_hforall_l true. Qed.

Lemma himpl_hand_l_l : forall H1 H2,
  hand H1 H2 ==> H2.
Proof using. intros. unfolds hand. applys* himpl_hforall_l false. Qed.

Lemma himpl_hand_r : forall H1 H2 H3,
  H3 ==> H1 ->
  H3 ==> H2 ->
  H3 ==> hand H1 H2.
Proof using. introv M1 M2 Hh. intros b. case_if*. Qed.

(** **** Exercise: 1 star, standard, especially useful (hand_comm)

**** 연습문제: 별 1개, 표준, 특히 유용 (hand_comm)

    Prove that [hand] is symmetric. Hint: use [hprop_op_comm] and
    [rewrite if_neg], or a case analysis on the boolean value coming from
    [hand]. *)

[hand]의 두 인자를 바꿔도 결과가 같음을 증명하라. 힌트: [hprop_op_comm]과 [rewrite if_neg]를
쓰거나 [hand]의 정의에서 나온 불리언에 따라 경우를 나눠라.

Lemma hand_comm : forall H1 H2,
  hand H1 H2 = hand H2 H1.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

End Hand.

(* ================================================================= *)
(** ** Definition of the Magic Wand Operator: [hwand] *)

** 분리 함의 연산자 [hwand]의 정의

Module Hwand.

(* ----------------------------------------------------------------- *)
(** *** Definition of [hwand] *)

*** [hwand] 정의하기

(** The magic wand operation [H1 \-* H2], pronounced "H1 wand H2", defines a
    heap predicate such that, if we extend it with [H1], we obtain [H2].
    Formally, the following entailment holds:

‘H1 wand H2’라고 읽는 [H1 \-* H2]는 여기에 [H1]을 분리 결합하면 [H2]를 얻는다는 뜻의 힙 술어다.
형식적으로는 다음 함의가 성립한다.

      H1 \* (H1 \-* H2) ==> H2.

    Intuitively, if we think of the star [H1 \* H2] as a sort of addition,
    [H1 + H2], then we can think of [H1 \-* H2] as the subtraction [-H1 + H2].
    The entailment above intuitively captures the idea that [(-H1 + H2) + H1]
    simplifies to [H2].

분리 논리곱 [H1 \* H2]를 일종의 덧셈 [H1 + H2]로 생각하면 [H1 \-* H2]는 뺄셈 [-H1 + H2]에
해당한다. 위 함의는 [(-H1 + H2) + H1]을 정리하면 [H2]가 된다는 직관을 담고 있다.

    Note, however, that the operation [H1 \-* H2] only makes sense if [H1]
    describes a piece of heap that "can" be subtracted from [H2]. Otherwise, the
    predicate [H1 \-* H2] characterizes a heap that cannot possibly exist.
    Informally speaking, [H1] must somehow be a subset of [H2] for the
    subtraction [-H1 + H2] to make sense.

다만 이 뺄셈 비유에서 [H1 \-* H2]가 의미 있으려면 [H1]이 [H2]에서 ‘빼낼 수 있는’ 힙 조각을
나타내야 한다. 그렇지 않으면 비유상 [H1 \-* H2]에 해당하는 힙은 존재할 수 없다. 비형식적으로는
[H1]이 어떤 의미에서 [H2]의 일부여야 [-H1 + H2]라는 뺄셈을 생각할 수 있다.

    Another possible analogy is that of logical operators. If [P1] and [P2] were
    propositions (of type [Prop]), then [P1 \* P2] would mean [P1 /\ P2] and
    [P1 \-* P2] would mean [P1 -> P2]. The entailment [P1 \* (P1 \-* P2) ==> P2]
    then corresponds to the tautology [(P1 /\ (P1 -> P2)) -> P2].

논리 연산에 빗댈 수도 있다. [P1]과 [P2]가 [Prop] 타입의 명제라면 [P1 \* P2]는 [P1 /\ P2]에,
[P1 \-* P2]는 [P1 -> P2]에 대응한다. 그러면 [P1 \* (P1 \-* P2) ==> P2]는 항진식
[(P1 /\ (P1 -> P2)) -> P2]에 해당한다.

    Technically, [H1 \-* H2] holds of a heap [h] if, for any heap [h'] disjoint
    from [h] and satisfying [H1], the union of [h] and [h'] satisfies [H2]. The
    operator [hwand], which implements the notation [H1 \-* H2], may thus be
    defined as follows. *)

정확히 말하면, 힙 [h]가 [H1 \-* H2]를 만족할 조건은 [h]와 서로소이고 [H1]을 만족하는 어떤 힙
[h']를 골라도 [h]와 [h']의 합집합이 [H2]를 만족하는 것이다. 따라서 [H1 \-* H2] 표기를 구현하는
[hwand]를 다음처럼 정의할 수 있다.


-/

def hwand (P Q : Hprop) : Hprop :=
  fun frame => ∀ h, disjoint h frame → P h → Q (union h frame)

theorem hwand_equiv {P F Q : Hprop} : himpl F (hwand P Q) ↔ himpl (hstar P F) Q := by
  constructor
  · rintro wand _ ⟨a, b, hab, pa, fb, rfl⟩
    exact wand b fb a hab pa
  · intro combined b fb a hab pa
    exact combined _ ⟨a, b, hab, pa, fb, rfl⟩

theorem hwand_cancel (P Q : Hprop) : himpl (hstar P (hwand P Q)) Q :=
  hwand_equiv.mp (himpl_refl _)

theorem hwand_himpl {P P' Q Q' : Hprop} (contra : himpl P' P) (cov : himpl Q Q') :
    himpl (hwand P Q) (hwand P' Q') :=
  fun b hb a d pa => cov _ (hb a d (contra a pa))

/-
Definition hwand' (H1 H2:hprop) : hprop :=
  fun h => forall h', Fmap.disjoint h h' -> H1 h' -> H2 (h \u h').

(** The definition above is perfectly fine, however it is more practical to use
    an alternative, equivalent definition of [hwand], expressed in terms of
    previously introduced Separation Logic operators. Doing so enables us to
    establish all the properties of the magic wand by exploiting the tactic
    [xsimpl], thereby conducting all the reasoning at the level of [hprop],
    rather than having to work with concrete heaps.

위 정의도 옳지만 실제 증명에는 이미 도입한 분리 논리 연산자로 [hwand]를 동치이게 정의하는 편이
편리하다. 그러면 구체적인 힙을 직접 다루지 않고 [hprop] 수준에서 [xsimpl] 전술로 분리 함의의
성질을 증명할 수 있다.

    The alternative definition asserts that [H1 \-* H2] corresponds to some heap
    predicate, called [H0], such that [H0] starred with [H1] yields [H2]. In
    other words, [H0] is such that [(H1 \* H0) ==> H2]. In the definition below,
    observe how [H0] is existentially quantified. *)

다른 정의에서는 [H1 \-* H2]에 해당하는 힙 술어 [H0]가 존재하며, [H0]를 [H1]과 분리 결합하면 [H2]를
얻는다고 한다. 즉 [(H1 \* H0) ==> H2]이다. 아래 정의가 [H0]를 존재 한정한다는 점을 보자.

Definition hwand (H1 H2:hprop) : hprop :=
  \exists H0, H0 \* \[ H1 \* H0 ==> H2 ].

Notation "H1 \-* H2" := (hwand H1 H2) (at level 43, right associativity).

(* ----------------------------------------------------------------- *)
(** *** Characteristic Equivalence for [hwand] *)

*** [hwand]를 특징짓는 동치

(** The magic wand is not easy to make sense of at first. Reading its
    introduction and elimination rules may help further appreciate its meaning.

분리 함의는 처음에는 뜻을 파악하기 쉽지 않다. 무엇으로 이 연산자를 도입하고 무엇을 이끌어 낼 수
있는지 규칙을 보면 이해에 도움이 된다.

    The operator [H1 \-* H2] satisfies the following equivalence. Informally
    speaking, think of [H0 = -H1+H2] and [H1+H0 = H2] being equivalent claims.

[H1 \-* H2]에는 다음 동치가 성립한다. [H0 = -H1+H2]와 [H1+H0 = H2]가 같은 뜻이라는 비유를 떠올려
보라.
    *)

Lemma hwand_equiv : forall H0 H1 H2,
  (H0 ==> H1 \-* H2) <-> (H1 \* H0 ==> H2).
Proof using.
  unfold hwand. iff M.
  { xchange M. intros H N. xchange N. }
  { xsimpl H0. xchange M. }
Qed.

(** Indeed, we will see below that the magic wand operator is _uniquely defined_
    by the equivalence [(H0 ==> H1 \-* H2) <-> (H1 \* H0 ==> H2)]. In other
    words, any operator that satisfies the above equivalence is provably equal
    to [hwand]. *)

아래에서 보겠지만 [(H0 ==> H1 \-* H2) <-> (H1 \* H0 ==> H2)]라는 동치는 분리 함의 연산자를
유일하게 결정한다. 이 동치를 만족하는 연산자는 무엇이든 [hwand]와 같음을 증명할 수 있다.

(** The right-to-left direction of the equivalence is an introduction rule: it
    tells what needs to be proved for constructing a magic wand [H1 \-* H2] from
    a state [H0].

동치의 오른쪽에서 왼쪽으로 가는 방향은 도입 규칙이다. 상태 [H0]에서 분리 함의 [H1 \-* H2]를
구성하려면 무엇을 증명해야 하는지 말해 준다.

    To establish that [H0] entails [H1 \-* H2], we have to show that the
    conjunction of [H0] and [H1] yields [H2]. *)

[H0]가 [H1 \-* H2]를 함의한다는 것을 보이려면 [H0]와 [H1]의 분리 논리곱이 [H2]를 함의함을
보인다.

Lemma himpl_hwand_r : forall H0 H1 H2,
  (H1 \* H0) ==> H2 ->
  H0 ==> (H1 \-* H2).
Proof using. introv M. applys hwand_equiv. applys M. Qed.

(** The left-to-right direction of the equivalence is an elimination rule: it
    tells what can be deduced from an entailment [H0 ==> (H1 \-* H2)] -- namely,
    if [H0] is starred with [H1], then [H2] can be recovered. *)

왼쪽에서 오른쪽으로 가는 방향은 제거 규칙이다. [H0 ==> (H1 \-* H2)]에서 무엇을 이끌어 낼 수
있는지 알려 준다. [H0]를 [H1]과 분리 결합하면 [H2]를 복원할 수 있다.

Lemma himpl_hwand_r_inv : forall H0 H1 H2,
  H0 ==> (H1 \-* H2) ->
  (H1 \* H0) ==> H2.
Proof using. introv M. applys hwand_equiv. applys M. Qed.

(** This elimination rule can be equivalently reformulated in the following
    handy form: [H1 \-* H2], when starred with [H1], yields [H2]. *)

제거 규칙은 다음과 같이 쓰면 편리하다. [H1 \-* H2]에 [H1]을 분리 결합하면 [H2]를 얻는다.

Lemma hwand_cancel : forall H1 H2,
  H1 \* (H1 \-* H2) ==> H2.
Proof using. intros. applys himpl_hwand_r_inv. applys himpl_refl. Qed.

Arguments hwand_cancel : clear implicits.

(* ----------------------------------------------------------------- *)
(** *** Further Properties of [hwand] *)

*** [hwand]의 다른 성질

(** We next present the most important properties of the magic wand operator.
    Here, the tactic [xsimpl] is available only in a restricted form that does
    not support magic wand. (The full [xsimpl] tactic would trivially solve many
    of these lemmas, but using it here would be cheating because the
    implementation of [xsimpl] itself relies on several of these lemmas.) *)

이제 분리 함의 연산자의 주요 성질을 살펴본다. 여기서는 분리 함의를 다룰 수 없는 제한된 [xsimpl]을
사용한다. 완전한 [xsimpl]이라면 여러 보조정리를 바로 풀겠지만, 그 전술의 구현 자체가 이
보조정리들에 의존하므로 여기서 사용하면 순환 논증이 된다.

(** The operator [H1 \-* H2] is contravariant in [H1] and covariant in [H2],
    like the implication operator [->]. *)

함의 연산자 [->]와 마찬가지로 [H1 \-* H2]는 [H1]에 대해서는 반변이고 [H2]에 대해서는 공변이다.

Lemma hwand_himpl : forall H1 H1' H2 H2',
  H1' ==> H1 ->
  H2 ==> H2' ->
  (H1 \-* H2) ==> (H1' \-* H2').
Proof using.
  introv M1 M2. applys himpl_hwand_r. xchange M1.
  xchange (hwand_cancel H1 H2). applys M2.
Qed.

(** The predicates [H1 \-* H2] and [H2 \-* H3] together simplify to [H1 \-* H3].
    This is reminiscent of the arithmetic identity
    [(-H1 + H2) + (-H2 + H3) = (-H1 + H3)] (and to the transitivity of ordinary
    implication). *)

[H1 \-* H2]와 [H2 \-* H3]를 분리 결합하면 [H1 \-* H3]로 단순화할 수 있다. 산술 항등식
[(-H1 + H2) + (-H2 + H3) = (-H1 + H3)]이나 일반 함의의 추이성을 떠올려 보라.


-/

theorem hwand_trans_elim (P Q R : Hprop) :
    himpl (hstar (hwand P Q) (hwand Q R)) (hwand P R) := by
  refine (hwand_equiv (P := P) (F := hstar (hwand P Q) (hwand Q R)) (Q := R)).mpr ?_
  rw [← hstar_assoc]
  exact himpl_trans (hstar_mono (hwand_cancel P Q) (himpl_refl _)) (hwand_cancel Q R)

theorem hwand_hempty_l (P : Hprop) : hwand hempty P = P := by
  apply himpl_antisymm
  · have elim := hwand_cancel hempty P
    simpa only [hstar_hempty_l] using elim
  · refine (hwand_equiv (P := hempty) (F := P) (Q := P)).mpr ?_
    rw [hstar_hempty_l]
    exact himpl_refl P

theorem hwand_hpure_l (p : Prop) (P : Hprop) (hp : p) : hwand (hpure p) P = P := by
  sorry

theorem hwand_curry_eq (P Q R : Hprop) : hwand (hstar P Q) R = hwand P (hwand Q R) := by
  apply himpl_antisymm
  · refine (hwand_equiv (P := P) (F := hwand (hstar P Q) R) (Q := hwand Q R)).mpr ?_
    refine (hwand_equiv (P := Q) (F := hstar P (hwand (hstar P Q) R)) (Q := R)).mpr ?_
    rw [← hstar_assoc, hstar_comm Q P]
    exact hwand_cancel _ _
  · refine (hwand_equiv (P := hstar P Q) (F := hwand P (hwand Q R)) (Q := R)).mpr ?_
    rw [hstar_assoc, hstar_left_comm P Q]
    exact himpl_trans (hstar_mono (himpl_refl _) (hwand_cancel P _)) (hwand_cancel Q R)

/-
Lemma hwand_trans_elim : forall H1 H2 H3,
  (H1 \-* H2) \* (H2 \-* H3) ==> (H1 \-* H3).
Proof using.
  intros. applys himpl_hwand_r. xchange (hwand_cancel H1 H2).
Qed.

(** The predicate [H \-* H] holds of the empty heap. Intuitively, we can rewrite
    [0] as [-H + H]. *)

빈 힙은 [H \-* H]를 만족한다. 직관적으로는 [0]을 [-H + H]로 다시 쓰는 것과 같다.

Lemma himpl_hempty_hwand_same : forall H,
  \[] ==> (H \-* H).
Proof using. intros. apply himpl_hwand_r. xsimpl. Qed.

(** Let's now study the interaction of [hwand] with [hempty] and [hpure]. *)

이제 [hwand]가 [hempty], [hpure]와 어떤 관계를 맺는지 살펴보자.

(** The heap predicate [\[] \-* H] is equivalent to [H]. Intuitively, we can

힙 술어 [\[] \-* H]는 [H]와 동치다. 뺄셈 비유로 보면 다음과 같다.
    rewrite [-0+H] as [+H]. *)

Lemma hwand_hempty_l : forall H,
  (\[] \-* H) = H.
Proof using.
  intros. unfold hwand. xsimpl.
  { intros H0 M. xchange M. }
  { xsimpl. }
Qed.

(** The lemma above shows that [\[]] can be removed from the LHS of a magic
    wand.

위 보조정리에 따르면 분리 함의의 왼쪽에 있는 [\[]]는 없앨 수 있다.

    More generally, a pure predicate [\[P]] can be removed from the LHS of a
    magic wand as long as [P] is true. Formally: *)

더 일반적으로는 [P]가 참이라면 분리 함의 왼쪽에 있는 순수 술어 [\[P]]도 없앨 수 있다. 식으로
쓰면 다음과 같다.

(** **** Exercise: 2 stars, standard, especially useful (hwand_hpure_l) *)

**** 연습문제: 별 2개, 표준, 특히 유용 (hwand_hpure_l)

Lemma hwand_hpure_l : forall P H,
  P ->
  (\[P] \-* H) = H.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** Reciprocally, to prove that a heap satisfies [\[P] \-* H2], it suffices to
    prove that this heap satisfies [H2] under the assumption that [P] is true.
    Formally: *)

반대로 힙이 [\[P] \-* H2]를 만족함을 보이려면 [P]가 참이라고 가정했을 때 그 힙이 [H2]를 만족함을
보이면 된다. 형식적으로는 다음과 같다.

Lemma himpl_hwand_hpure_r : forall H1 H2 P,
  (P -> H1 ==> H2) ->
  H1 ==> (\[P] \-* H2).
Proof using. introv M. applys himpl_hwand_r. xsimpl. applys M. Qed.

(** **** Exercise: 2 stars, standard, optional (himpl_hwand_hpure_lr)

**** 연습문제: 별 2개, 표준, 선택 (himpl_hwand_hpure_lr)

    Prove that [\[P1 -> P2]] entails [\[P1] \-* \[P2]]. Hint: use [xpull], then
    use [xsimpl] by providing an explicit argument to indicate how the [\exists]
    on the right-hand side of the entailment should be instantiated. *)

[\[P1 -> P2]]가 [\[P1] \-* \[P2]]를 함의함을 증명하라. 힌트: 먼저 [xpull]을 쓰고, 함의 오른쪽의
[\exists]에 넣을 인자를 명시해 [xsimpl]을 적용하라.
Lemma himpl_hwand_hpure_lr : forall (P1 P2:Prop),
  \[P1 -> P2] ==> (\[P1] \-* \[P2]).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** Another interesting property is that arguments on the LHS of a magic wand
    can equivalently be "curried" or "uncurried", just as a function of type
    [(A * B) -> C] is equivalent to a function of type [A -> B -> C].

분리 함의 왼쪽의 인자는 커링하거나 반대로 하나로 묶어도 동치다. [(A * B) -> C] 타입의 함수와
[A -> B -> C] 타입의 함수가 서로 대응하는 것과 같다.

    The heap predicates [(H1 \* H2) \-* H3], [H1 \-* (H2 \-* H3)], and
    [H2 \-* (H1 \-* H3)] are all equivalent. Intuitively, they all describe [H3]
    with the missing pieces [H1] and [H2]. *)

힙 술어 [(H1 \* H2) \-* H3], [H1 \-* (H2 \-* H3)], [H2 \-* (H1 \-* H3)]은 모두 동치다.
직관적으로는 셋 다 [H3]에서 [H1]과 [H2]가 빠진 상태를 나타낸다.

(** The equivalence between the uncurried form [(H1 \* H2) \-* H3] and the
    curried form [H1 \-* (H2 \-* H3)] is formalized by the lemma shown below.
    The third form, [H2 \-* (H1 \-* H3)], follows from the commutativity
    property [H1 \* H2 = H2 \* H1]. *)

인자를 묶은 [(H1 \* H2) \-* H3]와 커링한 [H1 \-* (H2 \-* H3)]의 동치를 아래 보조정리로 표현한다.
세 번째 형태 [H2 \-* (H1 \-* H3)]는 교환법칙 [H1 \* H2 = H2 \* H1]에서 따라온다.

Lemma hwand_curry_eq : forall H1 H2 H3,
  (H1 \* H2) \-* H3 = H1 \-* (H2 \-* H3).
Proof using.
  intros. applys himpl_antisym.
  { apply himpl_hwand_r. apply himpl_hwand_r.
    xchange (hwand_cancel (H1 \* H2) H3). }
  { apply himpl_hwand_r. xchange (hwand_cancel H1 (H2 \-* H3)).
    xchange (hwand_cancel H2 H3). }
Qed.

(** Yet another interesting property is that the RHS of a magic wand can absorb
    resources that the magic wand is starred with.

분리 함의에 따로 결합된 자원을 함의의 오른쪽으로 옮길 수 있다는 성질도 흥미롭다.

    Concretely, from [(H1 \-* H2) \* H3], we can get the predicate [H3] to be
    absorbed by the [H2] in the magic wand, yielding [H1 \-* (H2 \* H3)]. One
    way to read this: "if you own [H3] and, when given [H1], you own [H2], then,
    when given [H1], you own both [H2] and [H3]." *)

예를 들어 [(H1 \-* H2) \* H3]의 [H3]를 함의 오른쪽의 [H2]와 결합하면 [H1 \-* (H2 \* H3)]를
얻는다. “[H3]를 소유하고 있고 [H1]을 받으면 [H2]를 소유할 수 있다면, [H1]을 받았을 때 [H2]와
[H3]를 모두 소유할 수 있다”라고 읽을 수 있다.

Lemma hstar_hwand : forall H1 H2 H3,
  (H1 \-* H2) \* H3 ==> H1 \-* (H2 \* H3).
Proof using.
  intros. applys himpl_hwand_r. xsimpl. xchange (hwand_cancel H1 H2).
Qed.

(** The reciprocal entailment is false: [H1 \-* (H2 \* H3)] does not entail
    [(H1 \-* H2) \* H3].

역방향은 성립하지 않는다. [H1 \-* (H2 \* H3)]가 [(H1 \-* H2) \* H3]를 함의하지는 않는다.

    To see why, instantiate [H1] with [\[False]]. The predicate
    [\[False] \-* (H2 \* H3)] is equivalent to [True], hence imposes no
    restriction on the heap. But, to establish [(\[False] \-* H2) \* H3], we
    would need to exhibit a piece of heap satisfiying [H3]. *)

[H1]에 [\[False]]를 대입해 보자. [\[False] \-* (H2 \* H3)]는 [True]와 동치이므로 힙에 아무
제약도 주지 않는다. 반면 [(\[False] \-* H2) \* H3]을 증명하려면 [H3]를 만족하는 힙 조각을 실제로
제시해야 한다.

(** **** Exercise: 1 star, standard, especially useful (himpl_hwand_hstar_same_r)

**** 연습문제: 별 1개, 표준, 특히 유용 (himpl_hwand_hstar_same_r)

    Prove that [H1] entails [H2 \-* (H2 \* H1)]. *)

[H1]이 [H2 \-* (H2 \* H1)]을 함의함을 증명하라.

Lemma himpl_hwand_hstar_same_r : forall H1 H2,
  H1 ==> (H2 \-* (H2 \* H1)).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** **** Exercise: 2 stars, standard, especially useful (hwand_cancel_part)

**** 연습문제: 별 2개, 표준, 특히 유용 (hwand_cancel_part)

    Prove that [H1 \* ((H1 \* H2) \-* H3)] simplifies to [H2 \-* H3]. *)

[H1 \* ((H1 \* H2) \-* H3)]에서 [H2 \-* H3]를 얻을 수 있음을 증명하라.

Lemma hwand_cancel_part : forall H1 H2 H3,
  H1 \* ((H1 \* H2) \-* H3) ==> (H2 \-* H3).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** **** Exercise: 3 stars, standard, optional (hwand_frame)

**** 연습문제: 별 3개, 표준, 선택 (hwand_frame)

    Prove that [H1 \-* H2] entails to [(H1 \* H3) \-* (H2 \* H3)]. Hint: use
    [xsimpl]. *)

[H1 \-* H2]가 [(H1 \* H3) \-* (H2 \* H3)]를 함의함을 증명하라. 힌트: [xsimpl]을 쓰라.

Lemma hwand_frame : forall H1 H2 H3,
  H1 \-* H2 ==> (H1 \* H3) \-* (H2 \* H3).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** **** Exercise: 3 stars, standard, optional (hwand_inv)

**** 연습문제: 별 3개, 표준, 선택 (hwand_inv)

    Prove the following inversion lemma for [hwand]. This lemma essentially
    captures the fact that [hwand] entails the alternative definition named
    [hwand']. *)

[hwand]에 관한 다음 역전 보조정리를 증명하라. 이 정리는 [hwand]로부터 다른 정의인 [hwand']가
따라온다는 사실을 나타낸다.

Lemma hwand_inv : forall h1 h2 H1 H2,
  (H1 \-* H2) h2 ->
  H1 h1 ->
  Fmap.disjoint h1 h2 ->
  H2 (h1 \u h2).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

End Hwand.

(* ================================================================= *)
(** ** Definition of the Magic Wand Operator for Postconditions: [qwand] *)

** 사후 조건을 위한 분리 함의 연산자 [qwand]의 정의

Module Qwand.
Import Hwand.

(** In what follows, we generalize the magic wand to operate on postconditions,
    introducing a heap predicate of the form [Q1 \--* Q2], of type [hprop].

이제 분리 함의를 사후 조건에 적용할 수 있도록 일반화한다. [Q1 \--* Q2] 형태의 술어를 도입하며 그
타입은 [hprop]이다.

    Note that the magic wand between two postconditions produces a heap
    predicate, not a postcondition. *)

사후 조건 둘 사이의 분리 함의는 사후 조건이 아니라 힙 술어를 만든다는 점에 주목하라.

(** There are two ways to define the operator [qwand]. The first is to follow
    the same pattern as for [hwand], that is, to quantify some heap predicate
    [H0] such that [H0] starred with [Q1] yields [Q2]. *)

[qwand]를 정의하는 방법은 두 가지다. 첫 번째는 [hwand]와 같은 방식으로 어떤 힙 술어 [H0]가
존재해, [H0]를 [Q1]과 분리 결합하면 [Q2]를 얻는다고 하는 것이다.


-/

def qwand (P Q : Post) : Hprop := hforall (fun v => hwand (P v) (Q v))

theorem qwand_specialize (P Q : Post) (v : Val) : himpl (qwand P Q) (hwand (P v) (Q v)) :=
  fun _ hp => hp v

theorem qwand_equiv {F : Hprop} {P Q : Post} :
    himpl F (qwand P Q) ↔ ∀ v, himpl (hstar (P v) F) (Q v) := by
  constructor
  · intro h v
    exact hwand_equiv.mp (fun s hs => h s hs v)
  · intro h s hs v
    exact (hwand_equiv.mpr (h v)) s hs

/-
Definition qwand' (Q1 Q2:val->hprop) : hprop :=
  \exists H0, H0 \* \[ Q1 \*+ H0 ===> Q2 ].

(** The second possibility is to define [qwand] directly on top of [hwand], by
    means of the [hforall] quantifier. *)

두 번째는 전칭 한정사 [hforall]을 이용해 [hwand] 위에 [qwand]를 직접 정의하는 것이다.

Definition qwand (Q1 Q2:val->hprop) : hprop :=
  \forall v, (Q1 v) \-* (Q2 v).

Notation "Q1 \--* Q2" := (qwand Q1 Q2) (at level 43).

(** As we establish later in this chapter, [qwand] and [qwand'] both define the
    same operator. We prefer taking [qwand] as the definition because in
    practice instantiating the universal quantifier is the most useful way to
    exploit a magic wand between postconditions. This specialization operation
    is formalized next. This result is a direct consequence of the
    specialization result for [\forall]. *)

이 장 뒤에서 [qwand]와 [qwand']가 같은 연산자를 정의함을 증명한다. 실제로 사후 조건 사이의 분리
함의를 이용할 때에는 전칭 한정사를 특정 값으로 구체화하는 방법이 가장 유용하므로 여기서는
[qwand]를 정의로 택한다. 아래 정리가 바로 이 구체화 연산이다. [\forall]의 구체화 성질에서 곧바로
따라온다.

Lemma qwand_specialize : forall (v:val) (Q1 Q2:val->hprop),
  (Q1 \--* Q2) ==> (Q1 v \-* Q2 v).
Proof using.
  intros. unfold qwand. applys himpl_hforall_l v. xsimpl.
Qed.

(** The predicate [qwand] satisfies numerous properties that are direct
    counterparts of the properties on [hwand]. First, [qwand] satisfies a
    characteristic equivalence rule. *)

[qwand]는 [hwand]의 성질에 대응하는 여러 성질을 만족한다. 첫째, [qwand]를 특징짓는 동치 규칙이
있다.

Lemma qwand_equiv : forall H Q1 Q2,
      H ==> (Q1 \--* Q2)
  <-> (Q1 \*+ H) ===> Q2.
Proof using.
  intros. iff M.
  { intros x. xchange M. xchange (qwand_specialize x).
    xchange (hwand_cancel (Q1 x)). }
  { applys himpl_hforall_r. intros x. applys himpl_hwand_r.
    xchange (M x). }
Qed.

(** Second, [qwand] satisfies a cancellation rule. *)

둘째, [qwand]에도 상쇄 규칙이 성립한다.

Lemma qwand_cancel : forall Q1 Q2,
  Q1 \*+ (Q1 \--* Q2) ===> Q2.
Proof using. intros. rewrite <- qwand_equiv. applys qimpl_refl. Qed.

(** Third, the operation [Q1 \--* Q2] is contravariant in [Q1] and covariant in
    [Q2]. *)

셋째, [Q1 \--* Q2]는 [Q1]에 대해서는 반변이고 [Q2]에 대해서는 공변이다.

Lemma qwand_himpl : forall Q1 Q1' Q2 Q2',
  Q1' ===> Q1 ->
  Q2 ===> Q2' ->
  (Q1 \--* Q2) ==> (Q1' \--* Q2').
Proof using.
  introv M1 M2. rewrite qwand_equiv. intros x.
  xchange (qwand_specialize x). xchange M1.
  xchange (hwand_cancel (Q1 x)). xchange M2.
Qed.

(** Fourth the operation [Q1 \--* Q2] can absorb in its RHS resources to which
    it is starred. *)

넷째, [Q1 \--* Q2]에 분리 결합된 자원을 분리 함의의 오른쪽으로 옮길 수 있다.

Lemma hstar_qwand : forall Q1 Q2 H,
  (Q1 \--* Q2) \* H ==> Q1 \--* (Q2 \*+ H).
Proof using.
  intros. rewrite qwand_equiv. xchange (@qwand_cancel Q1).
Qed.

(** **** Exercise: 1 star, standard, especially useful (himpl_qwand_hstar_same_r)

**** 연습문제: 별 1개, 표준, 특히 유용 (himpl_qwand_hstar_same_r)

    Prove that [H] entails [Q \--* (Q \*+ H)]. *)

[H]가 [Q \--* (Q \*+ H)]를 함의함을 증명하라.

Lemma himpl_qwand_hstar_same_r : forall H Q,
  H ==> Q \--* (Q \*+ H).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** **** Exercise: 2 stars, standard, optional (qwand_cancel_part)

**** 연습문제: 별 2개, 표준, 선택 (qwand_cancel_part)

    Prove that [H \* ((Q1 \*+ H) \--* Q2)] simplifies to [Q1 \--* Q2]. Hint: use
    [xchange]. *)

[H \* ((Q1 \*+ H) \--* Q2)]에서 [Q1 \--* Q2]를 얻을 수 있음을 증명하라. 힌트: [xchange]를 쓰라.

Lemma qwand_cancel_part : forall H Q1 Q2,
  H \* ((Q1 \*+ H) \--* Q2) ==> (Q1 \--* Q2).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

End Qwand.

(* ================================================================= *)
(** ** Simplifications of Magic Wands using [xsimpl] *)

** [xsimpl]로 분리 함의 단순화하기

(** We can extend the tactic [xsimpl] to recognize the magic wand and
    automatically perform a number of obvious simplifications. This extension is
    implemented in the file [LibSepSimpl], which exports the version of [xsimpl]
    illustrated here. *)

[xsimpl]이 분리 함의를 인식하고 자주 나타나는 몇 가지 단순화를 자동으로 수행하도록 확장할 수
있다. 이 버전은 [LibSepSimpl]에 구현되어 있으며, 그 파일이 제공하는 [xsimpl]을 아래에서
사용한다.

Module XsimplDemo.

(** [xsimpl] is able to spot a magic wand that cancels out. For example, if an
    iterated separating conjunction includes both [H2 \-* H3] and [H2], then
    these two heap predicates can be simplified into [H3]. *)

[xsimpl]은 상쇄할 수 있는 분리 함의를 찾아낸다. 예를 들어 여러 술어의 분리 논리곱에 [H2 \-* H3]와
[H2]가 함께 있으면 둘을 [H3]로 단순화한다.

Lemma xsimpl_demo_hwand_cancel : forall H1 H2 H3 H4 H5,
  H1 \* (H2 \-* H3) \* H4 \* H2 ==> H5.
Proof using. intros. xsimpl. Abort.

(** [xsimpl] is able to simplify uncurried magic wands. For example, if an
    iterated separating conjunction includes [(H1 \* H2 \* H3) \-* H4] and [H2],
    the two predicates can be simplified into [(H1 \* H3) \-* H4]. *)

[xsimpl]은 인자를 하나로 묶은 분리 함의도 단순화할 수 있다. 예를 들어 여러 술어의 분리 논리곱에
[(H1 \* H2 \* H3) \-* H4]와 [H2]가 있으면 둘을 [(H1 \* H3) \-* H4]로 바꿀 수 있다.

Lemma xsimpl_demo_hwand_cancel_partial : forall H1 H2 H3 H4 H5 H6,
  ((H1 \* H2 \* H3) \-* H4) \* H5 \* H2 ==> H6.
Proof using. intros. xsimpl. Abort.

(** [xsimpl] automatically applies the introduction rule [himpl_hwand_r] when
    the right-hand-side, after prior simplification, reduces to just a magic
    wand. In the example below, [H1] is first cancelled out from both sides,
    then [H3] is moved from the RHS to the LHS. *)

먼저 단순화한 뒤 오른쪽에 분리 함의만 남으면 [xsimpl]이 도입 규칙 [himpl_hwand_r]을 자동으로
적용한다. 아래 예제에서는 먼저 양쪽의 [H1]을 상쇄하고, 그다음 오른쪽의 [H3]를 왼쪽으로 옮긴다.

Lemma xsimpl_demo_himpl_hwand_r : forall H1 H2 H3 H4 H5,
  H1 \* H2 ==> H1 \* (H3 \-* (H4 \* H5)).
Proof using. intros. xsimpl. Abort.

(** [xsimpl] can iterate a number of simplifications involving different magic
    wands. *)

[xsimpl]은 서로 다른 분리 함의에 대한 단순화도 여러 번 이어서 수행한다.

Lemma xsimpl_demo_hwand_iter : forall H1 H2 H3 H4 H5,
  H4 \* H3 ==> H5 ->
  H2 \* (H1 \-* H3) \* H4 \* (H2 \-* H1) ==> H5.
Proof using. intros. xsimpl. auto. Qed.

(** [xsimpl] can iterate simplifications on both sides. *)

[xsimpl]은 함의 양쪽에서 단순화를 반복할 수 있다.

Lemma xsimpl_demo_hwand_iter_2 : forall H1 H2 H3 H4 H5,
  H1 \* H2 \* ((H1 \* H3) \-* (H4 \-* H5)) \* H4 ==> ((H2 \-* H3) \-* H5).
Proof using. intros. xsimpl. Qed.

(** [xsimpl] is also able to deal with the magic wand for postconditions. In
    particular, it is able to simplify the conjunction of [Q1 \--* Q2] and
    [Q1 v] into [Q2 v]. *)

[xsimpl]은 사후 조건의 분리 함의도 다룬다. 특히 [Q1 \--* Q2]와 [Q1 v]를 분리 결합한 것을 [Q2 v]로
단순화할 수 있다.

Lemma xsimpl_demo_qwand_cancel : forall v (Q1 Q2:val->hprop) H1 H2,
  (Q1 \--* Q2) \* H1 \* (Q1 v) ==> H2.
Proof using. intros. xsimpl. Abort.

(** [xsimpl] is able to prove entailments whose right-hand side is a magic wand.

[xsimpl]은 오른쪽이 분리 함의인 힙 함의도 증명할 수 있다.
    *)
Lemma xsimpl_hwand_frame : forall H1 H2 H3,
  (H1 \-* H2) ==> ((H1 \* H3) \-* (H2 \* H3)).
Proof using.
  intros.
  (* [xsimpl]'s first step is to turn the goal into
     [(H1 \-* H2) \* (H1 \* H3) ==> (H2 \* H3)]. *)

[xsimpl]은 첫 단계에서 목표를 [(H1 \-* H2) \* (H1 \* H3) ==> (H2 \* H3)]로 바꾼다.
  xsimpl.
Qed.

End XsimplDemo.

(* ================================================================= *)
(** ** Summary of All the Separation Logic Operators *)

** 분리 논리 연산자 모아 보기

Module SummaryHprop.

(** The core operators are defined as functions over heaps. *)

기본 연산자는 힙을 인자로 받는 함수로 정의한다.

  Definition hempty : hprop :=
    fun h => (h = Fmap.empty).

  Definition hsingle (p:loc) (v:val) : hprop :=
    fun h => (h = Fmap.single p v).

  Definition hstar (H1 H2 : hprop) : hprop :=
    fun h => exists h1 h2, H1 h1
                                /\ H2 h2
                                /\ Fmap.disjoint h1 h2
                                /\ h = Fmap.union h1 h2.

  Definition hexists A (J:A->hprop) : hprop :=
    fun h => exists x, J x h.

  Definition hforall (A : Type) (J : A -> hprop) : hprop :=
    fun h => forall x, J x h.

(** The remaining operators can be defined in terms of the core operators. *)

나머지 연산자는 기본 연산자를 조합해 정의할 수 있다.

Module ReaminingOperatorsDerived.

  Definition hpure (P:Prop) : hprop :=
    \exists (p:P), \[].

  Definition hand (H1 H2 : hprop) : hprop :=
    \forall (b:bool), if b then H1 else H2.

  Definition hor (H1 H2 : hprop) : hprop :=
    \exists (b:bool), if b then H1 else H2.

  Definition hwand (H1 H2 : hprop) : hprop :=
    \exists H0, H0 \* \[ (H1 \* H0) ==> H2 ].

  Definition qwand (Q1 Q2 : val->hprop) : hprop :=
    \forall v, (Q1 v) \-* (Q2 v).

End ReaminingOperatorsDerived.

(** Of course, these derived operators could also be defined directly as
    predicate over heaps. The definitions are shown below. However, establishing
    properties of such low-level definitions requires more effort than
    establishing properties for the derived definitions shown above. Indeed,
    when operators are defined as derived operations, their properties may be
    established with help of the powerful entailment simplification tactic
    [xsimpl]. *)

물론 파생 연산자도 힙에 대한 술어로 직접 정의할 수 있다. 아래가 그 정의다. 다만 이처럼 구체적인
힙을 다루는 정의에서 성질을 증명하려면 앞에서 본 파생 정의를 쓸 때보다 손이 더 간다. 기존
연산자를 조합해 정의하면 힙 함의를 단순화하는 [xsimpl]의 도움을 받을 수 있기 때문이다.

Module ReaminingOperatorsDirect.

  Definition hpure (P:Prop) : hprop :=
    fun h => (h = Fmap.empty) /\ P.

  Definition hor (H1 H2 : hprop) : hprop :=
    fun h => H1 h \/ H2 h.

  Definition hand (H1 H2 : hprop) : hprop :=
    fun h => H1 h /\ H2 h.
  Definition hwand (H1 H2:hprop) : hprop :=
    fun h => forall h', Fmap.disjoint h h' -> H1 h' -> H2 (h \u h').

  Definition qwand (Q1 Q2:val->hprop) : hprop :=
    fun h => forall v h', Fmap.disjoint h h' -> Q1 v h' -> Q2 v (h \u h').

End ReaminingOperatorsDirect.

End SummaryHprop.

(* ================================================================= *)
(** ** The Ramified Frame Rule *)

** 확장 프레임 규칙

Module RamifiedFrame.
Import Hwand Qwand.

(** Recall the consequence-frame rule, which is used pervasively -- for example
    by the tactic [xapp], for reasoning about applications. *)

귀결-프레임 규칙을 떠올려 보자. 이 규칙은 여러 곳에서 쓰인다. 예를 들어 함수 적용을 추론하는
[xapp] 전술에서도 사용한다.

Parameter triple_conseq_frame : forall H2 H1 Q1 t H Q,
  triple t H1 Q1 ->
  H ==> H1 \* H2 ->
  Q1 \*+ H2 ===> Q ->
  triple t H Q.

(** This rule suffers from a practical issue, which we illustrate in detail on a
    concrete example further on. At a high-level, though, the problem stems from
    the fact that we need to instantiate [H2] when applying the rule. Providing
    [H2] by hand is not practical, thus we need to infer it. The value of [H2]
    can be computed as the subtraction of [H] minus [H1]. The resulting value
    may then exploited in the last premise for constructing [Q1 \*+ H2]. This
    transfer of information via [H2] from one subgoal to another can be obtained
    by introducing an "evar" (Rocq unification variable) for [H2]. However this
    approach does not work well in cases where [H] contains existential
    quantifiers. This is because such existential quantifiers are typically
    first extracted out of the entailment [H ==> H1 \* H2] by the tactic
    [xsimpl]. But these existentially quantified variables are not in the scope
    of [H2], so the instantiation of the evar associated with [H2] typically
    fails. *)

이 규칙을 적용할 때는 [H2]를 정해야 해서 실제 증명에서 문제가 생긴다. 구체적인 예는 뒤에서
자세히 보자. [H2]를 손으로 적기는 번거로우므로 [H]에서 [H1]을 뺀 나머지로 추론하고, 그 값을
마지막 전제에서 [Q1 \*+ H2]를 구성하는 데 쓰고 싶다. [H2]에 evar(Rocq의 단일화 변수)를 도입하면
한 하위 목표에서 얻은 정보를 다른 목표로 넘길 수 있다. 하지만 [H]에 존재 한정사가 있으면
[xsimpl]이 보통 [H ==> H1 \* H2]의 왼쪽에서 그 변수를 먼저 꺼낸다. 꺼낸 변수는 [H2]의 유효 범위
바깥에 있으므로 [H2]에 대응하는 evar에 원하는 값을 넣는 데 실패하기 쉽다.

(** The "ramified frame rule" exploits the magic wand operator to circumvent
    this problem, by merging the two premises [H ==> H1 \* H2] and
    [Q1 \*+ H2 ===> Q] into a single premise that no longer mentions [H2]. This
    replacement premise is [H ==> H1 \* (Q1 \--* Q)]. To understand where it
    comes from, observe first that the second premise [Q1 \*+ H2 ===> Q] is
    equivalent to [H2 ==> (Q1 \--* Q)]. By replacing [H2] with [Q1 \--* Q]
    inside the first premise [H ==> H1 \* H2], we obtain the new premise
    [H ==> H1 \* (Q1 \--* Q)]. This merge of the two entailments leads us to the
    statement of the "ramified frame rule" shown below. *)

확장 프레임 규칙은 분리 함의를 써서 두 전제 [H ==> H1 \* H2]와 [Q1 \*+ H2 ===> Q]를 [H2]가 없는
한 전제 [H ==> H1 \* (Q1 \--* Q)]로 합친다. 이 식이 나오는 과정을 보자. 두 번째 전제
[Q1 \*+ H2 ===> Q]는 [H2 ==> (Q1 \--* Q)]와 동치다. 첫 번째 전제 [H ==> H1 \* H2]에서 [H2]를
[Q1 \--* Q]로 바꾸면 새 전제 [H ==> H1 \* (Q1 \--* Q)]를 얻는다. 두 함의를 하나로 합친 결과가
아래의 확장 프레임 규칙이다.

Lemma triple_ramified_frame : forall H1 Q1 t H Q,
  triple t H1 Q1 ->
  H ==> H1 \* (Q1 \--* Q) ->
  triple t H Q.
Proof using.
  introv M W. applys triple_conseq_frame (Q1 \--* Q) M.
  { applys W. } { applys qwand_cancel. }
Qed.

(** Reciprocally, we can prove that the ramified frame rule entails the
    consequence-frame rule. Hence, the ramified frame rule has the same
    expressive power as the consequence-frame rule. *)

거꾸로 확장 프레임 규칙에서도 귀결-프레임 규칙을 유도할 수 있다. 따라서 두 규칙의 표현력은 같다.

Lemma triple_conseq_frame_of_ramified_frame : forall H2 H1 Q1 t H Q,
  triple t H1 Q1 ->
  H ==> H1 \* H2 ->
  Q1 \*+ H2 ===> Q ->
  triple t H Q.
Proof using.
  introv M WH WQ. applys triple_ramified_frame M.
  xchange WH. xsimpl. rewrite qwand_equiv. applys WQ.
Qed.

(* ################################################################# *)
(** * More Details *)

* 더 알아보기

(* ================================================================= *)
(** ** Benefits of the Ramified Frame Rule *)

** 확장 프레임 규칙의 장점

(** Earlier on, we sketched an argument claiming that the consequence-frame rule
    is not very well suited for carrying out proofs in practice, due to issues
    with working with evars for instantiating the heap predicate [H2] in the
    rule. Let us come back to this point and describe the issue in depth on a
    concrete example, then show how the ramified frame rule smoothly handles
    that example. *)

귀결-프레임 규칙은 힙 술어 [H2]를 evar로 두고 값을 정하는 과정 때문에 실제 증명에서 쓰기 불편할
수 있다고 했다. 구체적인 예에서 어떤 문제가 생기는지 살펴보고, 같은 예를 확장 프레임 규칙이
어떻게 처리하는지 비교해 보자.

(** Recall, once again, the consequence-frame rule. *)

귀결-프레임 규칙을 다시 보자.

Parameter triple_conseq_frame' : forall H2 H1 Q1 t H Q,
  triple t H1 Q1 ->
  H ==> H1 \* H2 ->
  Q1 \*+ H2 ===> Q ->
  triple t H Q.

(** One practical caveat with this rule is that we must resolve [H2], which
    corresponds to the difference between [H] and [H1]. In practice, providing
    [H2] explicitly is extremely tedious. The alternative is to leave [H2] as an
    evar, and count on the fact that the tactic [xsimpl], when applied to
    [H ==> H1 \* H2], will correctly instantiate [H2]. This approach works in
    simple cases, but fails in particular in the case where [H] contains an
    existential quantifier.

이 규칙에서는 [H]에서 [H1]을 제외한 나머지가 무엇인지, 즉 [H2]를 정해야 한다. 이를 일일이 적는
일은 매우 번거롭다. 다른 방법은 [H2]를 evar로 남겨 두고 [H ==> H1 \* H2]에 [xsimpl]을 적용해
[H2]를 추론하게 하는 것이다. 단순한 경우에는 잘 되지만 [H]에 존재 한정사가 있을 때는 특히
실패하기 쉽다.

    For a concrete example, recall the specification of the primitive [ref],
    which allocates a reference. *)

구체적인 예로 참조 셀을 할당하는 기본 연산 [ref]의 명세를 떠올려 보자.

Parameter triple_ref : forall (v:val),
  triple (val_ref v)
    \[]
    (funloc p => p ~~> v).

(** Assume that wish to derive the following triple, which extends both the
    precondition and the postcondition of [triple_ref] with the heap predicate
    [\exists l' v', l' ~~> v'].

[triple_ref]의 사전 조건과 사후 조건 양쪽에 힙 술어 [\exists l' v', l' ~~> v']를 추가한 다음
트리플을 유도하려 한다고 하자.

    This predicate describes the existence of some other, totally unspecified,
    reference cell. It is a bit artificial but illustrates the issue. *)

이 술어는 위치와 값이 전혀 지정되지 않은 다른 참조 셀이 존재함을 뜻한다. 다소 인위적인 예지만
무엇이 문제인지 잘 보여 준다.

Lemma triple_ref_extended : forall (v:val),
  triple (val_ref v)
    (\exists l' v', l' ~~> v')
    (funloc p => p ~~> v \* \exists l' v', l' ~~> v').

(** Let's try to prove that this specification is derivable from the original
    [triple_ref]. *)

원래의 [triple_ref]에서 이 명세를 유도해 보자.

Proof using.
  intros. applys triple_conseq_frame.
  (* observe the evar [?H2] that appears in the second and third subgoals *)

두 번째와 세 번째 하위 목표에 나타난 evar [?H2]를 보라.
  { applys triple_ref. }
  { (* here, [?H2] should in theory be instantiated with the LHS.
       but [xsimpl]'s strategy is to first extract the quantifiers
       from the LHS. After that, the instantiation of [?H2] fails,
       because the LHS contains variables that are not defined in
       the scope of the evar [?H2] at the time it was introduced. *)

이론상 [?H2]에는 현재 함의의 왼쪽 식을 넣으면 된다. 하지만 [xsimpl]은 먼저 왼쪽에서 한정 변수를
꺼낸다. 그러면 왼쪽 식에 [?H2]를 처음 도입한 시점에는 범위에 없었던 변수가 생겨서 [?H2]에 그
식을 대입할 수 없다.
    xsimpl.
Abort.

(** Now, let us apply the ramified frame rule to carry out the same proof, and
    observe how the problem does not show up. *)

이번에는 확장 프레임 규칙으로 똑같은 증명을 해 보자. 앞의 문제가 나타나지 않는 이유가 드러난다.

Lemma triple_ref_extended' : forall (v:val),
  triple (val_ref v)
    (\exists l' v', l' ~~> v')
    (funloc p => p ~~> v \* \exists l' v', l' ~~> v').
Proof using.
  intros. applys triple_ramified_frame.
  { applys triple_ref. }
  { xsimpl.
    (* Here again, [xsimpl]'s strategy pulls out the existentially quantified
       variables from the LHS. But it works here because the remainder of the
       reasoning takes place in the same subgoal, in the scope of the extended
       Rocq context. *)

여기서도 [xsimpl]은 왼쪽의 존재 한정 변수를 꺼낸다. 하지만 이후 추론 전체가 같은 하위 목표에서
이루어지고 새 변수가 추가된 Rocq 문맥 안에 있으므로 문제가 없다.
    intros l' v'.
     (* The proof obligation is of the form [(l' ~~> v) ==> (Q1 \--* Q2)],
        which is equivalent to [Q1 \*+ (l' ~~> v) ===> Q2] according to
        the lemma [qwand_equiv]. *)

남은 증명 목표는 [(l' ~~> v) ==> (Q1 \--* Q2)] 형태다. [qwand_equiv]에 따르면 이는
[Q1 \*+ (l' ~~> v) ===> Q2]와 동치다.
    rewrite qwand_equiv. (* same as [apply qwand_equiv] *)

[apply qwand_equiv]와 같다.
    intros x. xsimpl. auto. }
Qed.

End RamifiedFrame.

(* ================================================================= *)
(** ** Some Tempting, But False, Properties of the Magic Wand *)

** 그럴듯하지만 성립하지 않는 분리 함의의 성질

Module HwandFalse.
Import Hwand.

(** The entailment [\[] ==> (H \-* H)] holds for any [H]. But the symmetrical
    entailement [(H \-* H) ==> \[]] is false. For a counterexample, instantiate
    [H] as [\[False]]. Any heap satisfies [\[False] \-* \[False]]. But only the
    empty heap satisfies [\[]]. *)

[\[] ==> (H \-* H)]는 임의의 [H]에 대해 성립하지만, 반대 방향 [(H \-* H) ==> \[]]는 성립하지
않는다. 반례로 [H]에 [\[False]]를 넣어 보자. 어떤 힙이든 [\[False] \-* \[False]]를 만족하지만
[\[]]를 만족하는 힙은 빈 힙뿐이다.

Lemma himpl_hwand_same_hempty_counterexample :
  ~ (forall H, (H \-* H) ==> \[]).
Proof using.
  rew_logic. (* rewrite "not forall" as "exists not" *)

‘모두가 그런 것은 아니다’를 ‘그렇지 않은 것이 존재한다’로 다시 쓴다.
  exists \[False]. intros M.
  lets (h,Hh): (@Fmap.exists_not_empty val _).
  forwards K: M h.
  { applys* himpl_hwand_r (fun h => h <> Fmap.empty). xsimpl*. }
  lets: hempty_inv K. false* Hh.
Qed.

(** As another tempting yet false property of the magic wand, consider the
    converse of the cancellation lemma, that is, [H2 ==> H1 \* (H1 \-* H2)]. It
    does not hold in general. As a counter-example, consider [H2 = \[]] and
    [H1 = \[False]]. The empty heap satisfies the left-hand side of the
    entailment, but it does does not satisfy [\[False] \* (\[False] \-* \[])],
    because there is no way to establish [False] out of thin air. *)

상쇄 보조정리의 역인 [H2 ==> H1 \* (H1 \-* H2)]도 그럴듯하지만 일반적으로 거짓이다. 반례로
[H2 = \[]]와 [H1 = \[False]]를 택하자. 빈 힙은 함의의 왼쪽을 만족하지만
[\[False] \* (\[False] \-* \[])]는 만족하지 않는다. 아무 가정 없이 [False]를 증명할 수 없기
때문이다.

Lemma not_himpl_hwand_r_inv_reciprocal : exists H1 H2,
  ~ (H2 ==> H1 \* (H1 \-* H2)).
Proof using.
  exists \[False] \[]. intros N. forwards K: N (Fmap.empty:heap).
  applys hempty_intro. rewrite hstar_hpure_l in K. destruct K. auto.
Qed.

(** More generally, we should be suspicious of any entailment that introduces
    wands "out of nowhere".

더 일반적으로, 왼쪽에 근거가 없는데도 갑자기 오른쪽에 분리 함의가 생기는 식은 의심해 보아야
한다.

    The entailment [hwand_trans_elim]:
    [(H1 \-* H2) \* (H2 \-* H3) ==> (H1 \-* H3)] is correct because,
    intuitively, the left-hand-side captures that [H1 <= H2] and that [H2 <= H3]
    for some vaguely defined notion of [<=] as "being a subset of". On the
    contrary, the reciprocal entailment
    [(H1 \-* H3) ==> (H1 \-* H2) \* (H2 \-* H3)] is false. Intuitively, from
    [H1 <= H3] there is no way to justify [H1 <= H2] nor [H2 <= H3]. *)

[hwand_trans_elim]이 말하는 [(H1 \-* H2) \* (H2 \-* H3) ==> (H1 \-* H3)]는 성립한다. [<=]를
느슨하게 ‘일부이다’라는 뜻으로 생각하면 왼쪽 식이 [H1 <= H2]와 [H2 <= H3]를 함께 표현한다고 볼
수 있다. 반면 [(H1 \-* H3) ==> (H1 \-* H2) \* (H2 \-* H3)]는 거짓이다. [H1 <= H3]만으로는
[H1 <= H2]나 [H2 <= H3]를 정당화할 수 없다.

End HwandFalse.

(* ################################################################# *)
(** * Optional Material *)

* 선택 학습

(* ================================================================= *)
(** ** Equivalence Between Alternative Definitions of the Magic Wand *)

** 분리 함의의 여러 정의가 동치임을 보이기

Module HwandEquiv.
Implicit Type op : hprop->hprop->hprop.

(** In what follows we prove the equivalence between the three characterizations
    of [hwand H1 H2] that we have presented:

지금까지 제시한 [hwand H1 H2]의 정의와 규칙들이 서로 동치임을 증명하자.

    1. The definition [hwand] expressed directly in terms of heaps:
    [fun h => forall h', Fmap.disjoint h h' -> H1 h' -> H2 (h' \u h)]

1. [hwand]를 힙으로 직접 정의한다.
[fun h => forall h', Fmap.disjoint h h' -> H1 h' -> H2 (h' \u h)]

    2. The definition [hwand] expressed in terms of existing operators:
    [\exists H0, H0 \* \[ (H1 \* H0) ==> H2]]

2. [hwand]를 기존 연산자로 정의한다. [\exists H0, H0 \* \[ (H1 \* H0) ==> H2]]

    3. The characterization via the equivalence [hwand_equiv]:
    [forall H0 H1 H2, (H0 ==> H1 \-* H2) <-> (H1 \* H0 ==> H2)].

3. 동치 [hwand_equiv]로 특징짓는다. [forall H0 H1 H2, (H0 ==> H1 \-* H2) <-> (H1 \* H0 ==> H2)].

    4. The characterization via the pair of the introduction rule
    [himpl_hwand_r] and the elimination rule [hwand_cancel].

4. 도입 규칙 [himpl_hwand_r]과 제거 규칙 [hwand_cancel]의 쌍으로 특징짓는다.

    To prove the 4-way equivalence, we first prove the equivalence between (1)
    and (2), then prove the equivalence between (2) and (3), and finally the
    equivalence between (3) and (4). *)

네 가지가 동치임을 보이려면 먼저 (1)과 (2), 이어서 (2)와 (3), 마지막으로 (3)과 (4)가 동치임을
증명하면 된다.

Definition hwand_characterization_1 (op:hprop->hprop->hprop) :=
  op = (fun H1 H2 =>
         (fun h => forall h', Fmap.disjoint h h' -> H1 h' -> H2 (h' \u h))).

Definition hwand_characterization_2 (op:hprop->hprop->hprop) :=
  op = (fun H1 H2 => \exists H0, H0 \* \[ H1 \* H0 ==> H2 ]).

Definition hwand_characterization_3 (op:hprop->hprop->hprop) :=
  forall H0 H1 H2, (H0 ==> op H1 H2) <-> (H1 \* H0 ==> H2).

Definition hwand_characterization_4 (op:hprop->hprop->hprop) :=
     (forall H0 H1 H2, (H1 \* H0 ==> H2) -> (H0 ==> op H1 H2))
  /\ (forall H1 H2, (H1 \* (op H1 H2) ==> H2)).

(** The equivalence proofs are given here for reference. The reader needs not
    follow through the details of these proofs. *)

다음 증명은 참고용이다. 각 단계를 자세히 따라가지 않아도 된다.

Lemma hwand_characterization_1_eq_2 :
  hwand_characterization_1 = hwand_characterization_2.
Proof using.
  applys pred_ext_1. intros op.
  unfold hwand_characterization_1, hwand_characterization_2.
  asserts K: (forall A B, A = B -> (op = A <-> op = B)).
  { intros. iff; subst*. } apply K; clear K.
  apply pred_ext_3. intros H1 H2 h. iff M.
  { exists (=h). rewrite hstar_hpure_r. split.
    { auto. }
    { intros h3 K3. rewrite hstar_comm in K3.
      destruct K3 as (h1&h2&K1&K2&D&U). subst h1 h3.
      rewrites (>> union_comm_of_disjoint D). applys M D K2. } }
  { (* This direction reproduces the proof of [hwand_inv]. *)

이 방향의 증명은 [hwand_inv]의 증명과 같다.
    intros h1 D K1. destruct M as (H0&M).
    destruct M as (h0&h2&K0&K2&D'&U).
    lets (N&E): hpure_inv (rm K2). subst h h2.
    rewrite Fmap.union_empty_r in *.
    applys N. applys hstar_intro K1 K0. applys disjoint_sym D. }
Qed.

Lemma hwand_characterization_2_eq_3 :
  hwand_characterization_2 = hwand_characterization_3.
Proof using.
  applys pred_ext_1. intros op.
  unfold hwand_characterization_2, hwand_characterization_3. iff K.
  { subst. intros. (* apply hwand_equiv. *) iff M.
    { xchange M. intros H3 N. xchange N. }
    { xsimpl H0. xchange M. } }
  { apply fun_ext_2. intros H1 H2. apply himpl_antisym.
    { lets (M&_): (K (op H1 H2) H1 H2). xsimpl (op H1 H2).
      applys M. applys himpl_refl. }
    { xsimpl. intros H0 M. rewrite K. applys M. } }
Qed.

Lemma hwand_characterization_3_eq_4 :
  hwand_characterization_3 = hwand_characterization_4.
Proof using.
  applys pred_ext_1. intros op.
  unfold hwand_characterization_3, hwand_characterization_4. iff K.
  { split.
    { introv M. apply <- K. apply M. }
    { intros. apply K. auto. } }
  { destruct K as (K1&K2). intros. split.
    { introv M. xchange M. xchange (K2 H1 H2). }
    { introv M. applys K1. applys M. } }
Qed.

End HwandEquiv.

(* ================================================================= *)
(** ** Equivalence Results for the Magic Wand for Postconditions *)

** 사후 조건에 대한 분리 함의의 동치 정리

Module QwandEquiv.
Implicit Type op : (val->hprop)->(val->hprop)->hprop.

(** In what follows we prove the equivalence between five equivalent
    characterizations of [qwand H1 H2]:

다음으로 [qwand H1 H2]를 특징짓는 다섯 가지 방식이 모두 동치임을 증명한다.

    1. The definition expressed directly in terms of heaps:
    [fun h => forall v h', Fmap.disjoint h h' -> Q1 v h' -> Q2 v (h \u h')]

1. 힙으로 직접 정의한다. [fun h => forall v h', Fmap.disjoint h h' -> Q1 v h' -> Q2 v (h \u h')]

    2. The definition [qwand], expressed in terms of existing operators:
    [\exists H0, H0 \* \[ (Q1 \*+ H0) ===> Q2]]

2. [qwand]를 기존 연산자로 정의한다. [\exists H0, H0 \* \[ (Q1 \*+ H0) ===> Q2]]

    3. The definition expressed using the universal quantifier:
    [\forall v, (Q1 v) \-* (Q2 v)]

3. 전칭 한정사로 정의한다. [\forall v, (Q1 v) \-* (Q2 v)]

    4. The characterization via the equivalence [hwand_equiv]:
    [forall H0 H1 H2, (H0 ==> H1 \-* H2) <-> (H1 \* H0 ==> H2)].

4. 동치 [hwand_equiv]로 특징짓는다. 원문에 제시된 식은
[forall H0 H1 H2, (H0 ==> H1 \-* H2) <-> (H1 \* H0 ==> H2)]이다.

    5. The characterization via the pair of the introduction rule
    [himpl_qwand_r] and the elimination rule [qwand_cancel].

5. 도입 규칙 [himpl_qwand_r]과 제거 규칙 [qwand_cancel]의 쌍으로 특징짓는다.

    The proof are essentially identical to the equivalence proofs for [hwand],
    except for definition (3), which is specific to [qwand]. *)

[qwand]에만 해당하는 정의 (3)을 제외하면 증명은 [hwand]의 동치 증명과 거의 같다.

Definition qwand_characterization_1 op :=
  op = (fun Q1 Q2 => (fun h => forall v h', Fmap.disjoint h h' ->
                                            Q1 v h' -> Q2 v (h \u h'))).

Definition qwand_characterization_2 op :=
  op = (fun Q1 Q2 => \exists H0, H0 \* \[ Q1 \*+ H0 ===> Q2 ]).

Definition qwand_characterization_3 op :=
  op = (fun Q1 Q2 => \forall v, (Q1 v) \-* (Q2 v)).

Definition qwand_characterization_4 op :=
  forall H0 Q1 Q2, (H0 ==> op Q1 Q2) <-> (Q1 \*+ H0 ===> Q2).

Definition qwand_characterization_5 op :=
     (forall H0 Q1 Q2, (Q1 \*+ H0 ===> Q2) -> (H0 ==> op Q1 Q2))
  /\ (forall Q1 Q2, (Q1 \*+ (op Q1 Q2) ===> Q2)).

(** Here again, we show proofs for the reference, but the reader needs not
    follow through the details. *)

이번에도 증명은 참고용으로 실었다. 세부 과정을 전부 따라가지 않아도 된다.

Lemma hwand_characterization_1_eq_2 :
  qwand_characterization_1 = qwand_characterization_2.
Proof using.
  applys pred_ext_1. intros op.
  unfold qwand_characterization_1, qwand_characterization_2.
  asserts K: (forall A B, A = B -> (op = A <-> op = B)).
  { intros. iff; subst*. } apply K; clear K.
  apply pred_ext_3. intros Q1 Q2 h. iff M.
  { exists (=h). rewrite hstar_hpure_r. split.
    { auto. }
    { intros v h3 K3. rewrite hstar_comm in K3.
      destruct K3 as (h1&h2&K1&K2&D&U). subst h1 h3. applys M D K2. } }
  { intros v h1 D K1. destruct M as (H0&M).
    destruct M as (h0&h2&K0&K2&D'&U).
    lets (N&E): hpure_inv (rm K2). subst h h2.
    rewrite Fmap.union_empty_r in *.
    applys N. rewrite hstar_comm. applys hstar_intro K0 K1 D. }
Qed.

Lemma qwand_characterization_2_eq_3 :
  qwand_characterization_2 = qwand_characterization_3.
Proof using.
  applys pred_ext_1. intros op.
  unfold qwand_characterization_2, qwand_characterization_3.
  asserts K: (forall A B, A = B -> (op = A <-> op = B)).
  { intros. iff; subst*. } apply K; clear K.
  apply fun_ext_2. intros Q1 Q2. apply himpl_antisym.
  { xpull. intros H0 M. applys himpl_hforall_r. intros v.
    rewrite hwand_equiv. xchange M. }
  { xsimpl (qwand Q1 Q2). applys qwand_cancel. }
Qed.

Lemma qwand_characterization_2_eq_4 :
  qwand_characterization_2 = qwand_characterization_4.
Proof using.
  applys pred_ext_1. intros op.
  unfold qwand_characterization_2, qwand_characterization_4. iff K.
  { subst. intros. iff M.
    { xchange M. intros v H3 N. xchange N. }
    { xsimpl H0. xchange M. } }
  { apply fun_ext_2. intros H1 H2. apply himpl_antisym.
    { lets (M&_): (K (op H1 H2) H1 H2). xsimpl (op H1 H2).
      applys M. applys himpl_refl. }
    { xsimpl. intros H0 M. rewrite K. applys M. } }
Qed.

Lemma qwand_characterization_4_eq_5 :
  qwand_characterization_4 = qwand_characterization_5.
Proof using.
  applys pred_ext_1. intros op.
  unfold qwand_characterization_4, qwand_characterization_5. iff K.
  { split.
    { introv M. apply <- K. apply M. }
    { intros. apply K. auto. } }
  { destruct K as (K1&K2). intros. split.
    { introv M. xchange M. xchange (K2 Q1 Q2). }
    { introv M. applys K1. applys M. } }
Qed.

End QwandEquiv.

(* ================================================================= *)
(** ** Historical Notes *)

** 역사적 배경

(** The magic wand is an operator that was introduced in the very first days of
    Separation Logic. From a logical perspective, it makes total sense to have
    it. From a practical perspective, however, it was not always entirely
    obvious how the magic wand could simplify specifications and proofs.
    Experience with CFML-1.0 shows that it is possible to develop a verification
    framework and verify thousands of lines of advanced data structures and
    algorithms without ever involving the magic wand operator. The magic wand,
    however, reveals its interest when exploited (1) in the ramified frame rule,
    and (2) in weakest-precondition style reasoning rules.

분리 함의는 분리 논리가 처음 등장할 때부터 있던 연산자다. 논리적 관점에서는 자연스럽지만 실제
명세와 증명을 어떻게 단순하게 해 주는지는 처음부터 분명하지 않았다. 실제로 CFML-1.0에서는 이
연산자를 한 번도 쓰지 않고 검증 프레임워크를 개발해 복잡한 자료구조와 알고리즘 수천 줄을 검증할
수 있었다. 분리 함의가 특히 유용한 곳은 (1) 확장 프레임 규칙과 (2) 최약 사전 조건 방식의 추론
규칙이다.

    The idea of the ramified frame rule was introduced by
    [Krishnaswami, Birkedal, and Aldrich 2010] (in Bib.v). Its general statement, as
    formulated in the present chapter, was proposed by
    [Hobor and Villard 2013] (in Bib.v). The rule has later been popularized by the
    Iris framework, in particular. *)

확장 프레임 규칙의 아이디어는 [Krishnaswami, Birkedal, and Aldrich 2010]이 소개했다(Bib.v 참조).
이 장에서 사용한 일반적인 형태는 [Hobor and Villard 2013]이 제안했다(Bib.v 참조). 이후 특히 Iris
프레임워크를 통해 이 규칙이 널리 알려졌다.

(* 2026-08-24 10:09 *)

-/

theorem himpl_hwand_r {F P Q : Hprop} : himpl (hstar P F) Q → himpl F (hwand P Q) :=
  hwand_equiv.mpr

theorem himpl_hwand_r_inv {F P Q : Hprop} : himpl F (hwand P Q) → himpl (hstar P F) Q :=
  hwand_equiv.mp

theorem hstar_hwand (P Q F : Hprop) : himpl (hstar (hwand P Q) F) (hwand P (hstar Q F)) := by
  refine hwand_equiv.mpr ?_
  rw [← hstar_assoc]
  exact hstar_mono (hwand_cancel P Q) (himpl_refl F)

theorem hwand_frame (P Q F : Hprop) : himpl (hwand P Q) (hwand (hstar P F) (hstar Q F)) := by
  refine hwand_equiv.mpr ?_
  rw [hstar_assoc, hstar_comm F (hwand P Q), ← hstar_assoc]
  exact hstar_mono (hwand_cancel P Q) (himpl_refl F)

theorem himpl_hempty_hwand_same (P : Hprop) : himpl hempty (hwand P P) := by
  refine hwand_equiv.mpr ?_
  rw [hstar_hempty_r]
  exact himpl_refl P

theorem qwand_cancel (P Q : Post) : qimpl (fun v => hstar (P v) (qwand P Q)) Q :=
  qwand_equiv.mp (himpl_refl _)

theorem qwand_himpl {P P' Q Q' : Post} (contra : qimpl P' P) (cov : qimpl Q Q') :
    himpl (qwand P Q) (qwand P' Q') :=
  fun frame hframe v => hwand_himpl (contra v) (cov v) frame (hframe v)

theorem hstar_qwand (P Q : Post) (F : Hprop) :
    himpl (hstar (qwand P Q) F) (qwand P (fun v => hstar (Q v) F)) := by
  intro h pre v
  exact hstar_hwand (P v) (Q v) F h
    (hstar_mono (qwand_specialize P Q v) (himpl_refl F) h pre)

theorem himpl_hwand_hstar_same_r (P F : Hprop) : himpl F (hwand P (hstar P F)) :=
  hwand_equiv.mpr (himpl_refl _)

theorem himpl_qwand_hstar_same_r (P : Post) (F : Hprop) :
    himpl F (qwand P (fun v => hstar (P v) F)) := qwand_equiv.mpr (fun _ => himpl_refl _)

theorem hwand_inv {a f : Heap} {P Q : Hprop} (d : disjoint a f) (p : P a)
    (w : hwand P Q f) : Q (union a f) := w a d p

theorem hforall_inv {J : α → Hprop} {h : Heap} (hh : hforall J h) (x : α) : J x h := hh x

theorem himpl_hforall_l (x : α) {J : α → Hprop} {P : Hprop} (h : himpl (J x) P) :
    himpl (hforall J) P := himpl_trans (hforall_specialize J x) h

theorem himpl_hor_r_l (P Q : Hprop) : himpl P (hor P Q) := fun _ => Or.inl
theorem himpl_hor_r_r (P Q : Hprop) : himpl Q (hor P Q) := fun _ => Or.inr
theorem himpl_hand_l_l (P Q : Hprop) : himpl (hand P Q) P := fun _ h => h.1
theorem himpl_hand_l_r (P Q : Hprop) : himpl (hand P Q) Q := fun _ h => h.2

theorem triple_hforall (x : α) (J : α → Hprop) (t : Trm) (Q : Post)
    (r : triple t (J x) Q) : triple t (hforall J) Q := fun h p => r h (p x)

theorem triple_ramified_frame {P H : Hprop} {R Q : Post} {t : Trm}
    (run : triple t P R) (pre : himpl H (hstar P (qwand R Q))) : triple t H Q :=
  triple_conseq pre (triple_frame run) (qwand_cancel R Q)

end SLF.Wand
