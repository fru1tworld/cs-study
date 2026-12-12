import SoftwareFoundation.«06_SLF».ch07_Wand

namespace SLF.WPsem

/-
(** * WPsem: Semantics of Weakest Preconditions *)

* WPsem: 최약 사전 조건의 의미론

Set Implicit Arguments.
From SLF Require Export Rules.

Implicit Types f : var.
Implicit Types b : bool.
Implicit Types v w : val.
Implicit Types p : loc.
Implicit Types h : heap.
Implicit Types P : Prop.
Implicit Types H : hprop.
Implicit Types Q : val->hprop.

(* ################################################################# *)
(** * First Pass *)

* 기본 내용

(** In this chapter, we introduce the notion of "weakest precondition" for
    Separation Logic triples, written [wp t Q].

이 장에서는 분리 논리 트리플의 '최약 사전 조건'을 도입한다. [wp t Q]로 표기한다.

    The intention is for [wp t Q] to be a heap predicate (of type [hprop]) such
    that [H ==> wp t Q] iff [triple t H Q]. *)

[wp t Q]는 [hprop] 타입의 힙 술어로, [H ==> wp t Q]와 [triple t H Q]가 동치가 되도록 정의한다.

(** The benefits of introducing weakest preconditions are twofold.

최약 사전 조건을 도입하는 데에는 두 가지 이점이 있다.

      - The use of [wp] greatly reduces the number of structural rules required,
        thus reducing the number of tactics required for carrying out proofs in
        practice;

- [wp]를 사용하면 필요한 구조 규칙의 수가 크게 줄어 실제 증명에 필요한 전술도 줄어든다.

      - The predicate [wp] will serve as guidelines for setting up (in the next
        chapter) a "characteristic formula generator", which is the key
        ingredient at the heart of the CFML tool. *)

- [wp]는 다음 장에서 CFML 도구의 핵심인 '특성 공식 생성기'를 구성하는 기준이 된다.

(** The high-level picture is:

전체적인 관계는 다음과 같다.

       - (1) wp and triples are equivalent presentations of the same thing.

- (1) wp와 트리플은 같은 내용을 표현하며 서로 동치다.

       - (2) wp has practical benefits, reducing the number of reasoning rules
             and tactics that are needed, by a fair amount.

- (2) wp를 쓰면 필요한 추론 규칙과 전술의 수가 상당히 줄어든다.

       - (3) specifications of functions remain more intuitive to read with
             triples.

- (3) 함수 명세를 읽을 때는 트리플이 여전히 더 직관적이다.
*)

(** The chapter presents:

이 장에서는 다음을 다룬다.

      - the notion of weakest precondition, as captured by [wp],

- [wp]로 표현하는 최약 사전 조건
      - the reformulation of structural rules in [wp]-style, and

- [wp]를 사용한 구조 규칙의 표현
      - the reformulation of reasoning rules in [wp]-style.

- [wp]를 사용한 추론 규칙의 표현

    Throughout the chapter, we aim to establish reasoning rules in [wp]-style
    directly with respect to the semantics defined by [eval], as opposed to
    deriving [wp]-style rules from the reasoning rules on triples proved in the
    previous chapters. The interest is to present the proofs involved in the
    most direct construction of a program verification framework based on [wp].

이 장에서는 [eval]이 정의하는 의미론에서 [wp] 방식의 추론 규칙을 직접 증명한다. 앞 장에서 증명한
트리플 규칙으로부터 [wp] 방식의 규칙을 유도할 수도 있다. 여기서는 [wp]에 기반한 프로그램 검증
체계를 처음부터 직접 구성할 때 어떤 증명이 필요한지 살펴본다.
    *)

(** The "optional material" section presents several equivalent definitions for
    [wp], alternative proofs for deriving [wp]-style reasoning rules, as well as
    a presentation of "Texan triples", which reformulate function specifications
    using magic wands instead of triples. *)

선택 자료에서는 [wp]의 여러 동치 정의와 [wp] 방식의 추론 규칙을 유도하는 다른 증명을 다룬다.
함수 명세를 분리 함의로 표현하는 '텍사스식 트리플'도 소개한다.

(* ================================================================= *)
(** ** Definition of Weakest Preconditions *)

** 최약 사전 조건의 정의

(** Consider a term [t] and a postcondition [Q].

항 [t]와 사후 조건 [Q]를 생각하자.

    The expression [wp t Q] is called the "weakest precondition" of the term [t]
    with respect to the postcondition [Q].

식 [wp t Q]를 사후 조건 [Q]에 대한 항 [t]의 '최약 사전 조건'이라고 한다.

    It is a heap predicate such that, for any heap predicate [H], the entailment
    [H ==> wp t Q] holds if and only if [triple t H Q] does. *)

이는 모든 힙 술어 [H]에 대해 함의 [H ==> wp t Q]와 트리플 [triple t H Q]가 동치가 되는 힙
술어다.

(** The concept of [wp] might seem a bit mysterious at this point. Hopefully it
    will become clearer in the rest of this chapter. *)

아직 [wp]가 낯설 수 있다. 이 장에서 그 뜻을 차례로 살펴보자.

(** The first critical observation is that [wp] is in fact nothing but a
    reformulation of the predicate [eval]. To see why, recall the definition of
    [triple t H Q].

먼저 [wp]는 술어 [eval]을 다시 표현한 것이다. 이유를 알아보기 위해 [triple t H Q]의 정의를
떠올려 보자.

    Definition triple (t:trm) (H:hprop) (Q:val->hprop) : Prop :=
      forall s, H s -> eval s t Q.

    By definition, the predicate [wp] should be such that [H ==> wp t Q] is
    equivalent to [triple t H Q]. But [H ==> wp t Q] unfolds to
    [forall s, H s -> wp t Q s]. If we compare [forall s, H s -> eval s t Q]
    with [forall s, H s -> wp t Q s], we see that [wp t Q s] should match
    [eval s t Q]. In other words, [wp t Q] should correspond to
    [fun s => eval s t Q]. *)

정의상 [wp]는 [H ==> wp t Q]와 [triple t H Q]가 동치가 되도록 정해야 한다. [H ==> wp t Q]의
정의를 펼치면 [forall s, H s -> wp t Q s]다. [forall s, H s -> eval s t Q]와
[forall s, H s -> wp t Q s]을 비교하면 [wp t Q s]가 [eval s t Q]에 대응해야 함을 알 수 있다.
다시 말해 [wp t Q]는 [fun s => eval s t Q]에 해당한다.


-/

open SLF.LibSepReference

def wp (t : Trm) (Q : Post) : Hprop := fun h => Eval h t Q

theorem wp_equiv (t : Trm) (H : Hprop) (Q : Post) : himpl H (wp t Q) ↔ triple t H Q :=
  Iff.rfl

theorem wp_pre (t : Trm) (Q : Post) : triple t (wp t Q) Q := fun _ p => p

theorem wp_weakest {t : Trm} {H : Hprop} {Q : Post} (ht : triple t H Q) :
    himpl H (wp t Q) := ht

/-
Definition wp (t : trm) (Q : val->hprop) : hprop :=
  fun s => eval s t Q.

(** Remark: the reader may wonder why [wp] is not just defined to *be* [eval],
    by simply modifying our earlier definition of [eval] to take its arguments
    in a different order. Certainly, it could be done. However, the benefits of
    identifying [wp] and [eval] are limited, and there are two orthogonal
    motivations for not following that route.

[eval]의 인자 순서를 바꾸고 [wp]를 아예 [eval]로 정의해도 될까? 가능하지만 두 술어를 동일시해
얻는 이점은 크지 않다. 둘을 구분하는 이유는 두 가지다.

    Firstly, the omni-big-step predicate [eval s t Q] is devised as an immediate
    generalization of the big-step predicate [eval s t s' v], by generalizing
    from out final configuration [(s',v)] to a set [Q] of final configurations.
    From the perspective of a semantics, we view the configuration [(s,t)] as an
    input and the set [Q] as an output, thus it would be fairly awckward to
    write [eval t Q s], with the input state [s] taken as last argument.

첫째, 전결과 큰걸음 술어 [eval s t Q]는 큰걸음 술어 [eval s t s' v]의 최종 구성 [(s',v)]를
가능한 최종 구성들의 집합 [Q]로 일반화한 것이다. 의미론에서는 구성 [(s,t)]를 입력으로, 집합 [Q]를
출력으로 본다. 따라서 입력 상태 [s]를 마지막에 두는 [eval t Q s]라는 표기는 다소 어색하다.

    Secondly, we are looking here at a simple Separation Logic where heap
    predicates are predicates over the physical state. They have type
    [heap->Prop], where [heap] corresponds exactly to the type of of a state
    [s]. More advanced Separation Logic feature something known as "ghost state"
    (used, e.g., to represent invariants associated with locks). In such logics,
    heap predicates are predicates over both the physical and the ghost state.
    In other words, the type [heap] in general may consist of more than just a
    state [s]. The point of this discussion is that, for more advanced
    Separation Logics, [wp] is more than just [eval]. Thus, there is no reason
    to attempt to identify the two. *)

둘째, 여기서 사용하는 간단한 분리 논리에서 힙 술어는 물리적 상태에 대한 술어다. 타입은
[heap->Prop]이며 [heap]은 상태 [s]의 타입과 정확히 같다. 더 발전된 분리 논리에서는 잠금에
대응하는 불변식 등을 표현하기 위해 '유령 상태'를 사용한다. 이때 힙 술어는 물리적 상태와 유령
상태를 함께 다루므로 [heap] 타입은 상태 [s] 이상의 정보를 포함할 수 있다. 이런 논리에서 [wp]는
[eval]보다 더 많은 내용을 담으므로 둘을 동일시할 이유가 없다.

(** As intended, the entailment [H ==> wp t Q] holds if and only if
    [triple t H Q] does.*)

의도한 대로 함의 [H ==> wp t Q]와 트리플 [triple t H Q]는 동치다.

Lemma wp_equiv : forall t H Q,
  (H ==> wp t Q) <-> (triple t H Q).
Proof using.
  iff M. { introv Hs. applys M Hs. } { introv Hs. applys M Hs. }
Qed.

(** There are several other ways of defining [wp]. As we show near the end of
    this chapter, they are all equivalent. The definition above is the one that
    leads to the simplest proofs for the reasoning rules. Indeed, reasoning
    rules must be proved correct with respect to the semantics, and the
    semantics is captured by the predicate [eval]. *)

[wp]를 정의하는 방법은 이 밖에도 여러 가지가 있으며 장 끝에서 모두 동치임을 보인다. 위 정의를
사용하면 추론 규칙을 가장 간단하게 증명할 수 있다. 추론 규칙이 올바른지는 의미론을 기준으로
증명해야 하는데, 의미론을 나타내는 술어가 바로 [eval]이기 때문이다.

(** Let us now explain why [wp] is called a "weakest precondition". First,
    [wp t Q] is always a _valid_ precondition for [t] with respect to the
    postcondition [Q]. *)

이제 [wp]를 왜 '최약 사전 조건'이라고 부르는지 살펴보자. 첫째, [wp t Q]는 사후 조건 [Q]에 대해
항상 [t]의 유효한 사전 조건이다.

Lemma wp_pre : forall t Q,
  triple t (wp t Q) Q.
Proof using. intros. rewrite <- wp_equiv. applys himpl_refl. Qed.

(** Second, [wp t Q] is the "weakest" of all valid preconditions for [t] and
    [Q], in the sense that, for any other valid precondition [H] (i.e., such
    that [triple t H Q] holds), it is the case that [H] entails [wp t Q]. *)

둘째, [wp t Q]는 [t]와 [Q]에 대한 모든 유효한 사전 조건 중 가장 약하다. 임의의 다른 유효한 사전
조건 [H], 즉 [triple t H Q]를 만족하는 조건에 대해 [H]는 [wp t Q]를 함의한다.

Lemma wp_weakest : forall t H Q,
  triple t H Q ->
  H ==> wp t Q.
Proof using. introv M. rewrite wp_equiv. applys M. Qed.

(* ================================================================= *)
(** ** Structural Rules in Weakest-Precondition Style *)

** 최약 사전 조건으로 표현한 구조 규칙

(** We next present reformulations of the frame rule and the rule of consequence
    in _weakest-precondition style_.

프레임 규칙과 귀결 규칙을 최약 사전 조건으로 다시 표현해 보자.

    Given a term [t] and a postcondition [Q], we say that "[t] produces [Q]" if
    [t] terminates and produces a output value and an output state that,
    together, satisfy the postcondition [Q]. *)

항 [t]와 사후 조건 [Q]에 대해 '[t]가 [Q]를 낸다'고 하면 [t]가 종료하고, 그 결과값과 최종 상태가
함께 사후 조건 [Q]를 만족한다는 뜻이다.

(* ----------------------------------------------------------------- *)
(** *** The Frame Rule *)

*** 프레임 규칙

(** The frame rule for [wp] asserts that [(wp t Q) \* H] entails
    [wp t (Q \*+ H)]. This statement can be read as follows: if you own both a
    piece of state satisfying [H] and a piece of state in which the execution of
    [t] produces [Q], then you own a piece of state in which the execution of
    [t] produces [Q \*+ H], that is, produces both [Q] and [H]. *)

[wp]의 프레임 규칙에 따르면 [(wp t Q) \* H]가 [wp t (Q \*+ H)]를 함의한다. [H]를 만족하는 상태
조각과 [t]를 실행해 [Q]를 얻는 상태 조각을 함께 소유하면, [t]를 실행해 [Q \*+ H], 즉 [Q]와 [H]를
함께 얻는 상태 조각을 소유한다는 뜻이다.

Lemma wp_frame : forall t H Q,
  (wp t Q) \* H ==> wp t (Q \*+ H).

(** The lemma is proved by exploiting the frame property on [eval]. (It could
    also be derived using [wp_equiv] and [triple_frame], but the point here is
    to derive properties of [wp] without mentioning [triple].) *)

[eval]의 프레임 성질로 이 보조정리를 증명한다. [wp_equiv]와 [triple_frame]으로 유도할 수도
있지만 여기서는 [triple]를 사용하지 않고 [wp]의 성질을 얻고자 한다.

Proof using.
  intros. unfold wp. intros h HF.
  lets (h1&h2&M1&M2&MD&MU): hstar_inv HF.
  subst. applys eval_conseq.
  { applys eval_frame M1 MD. }
  { xsimpl. intros h' ->. applys M2. }
Qed.

(** Looking at the entaileent expressed by [wp_frame], the reader may wander
    whether the reverse entailment holds, that is, if [wp t (Q \*+ H)] entails
    [(wp t Q) \* H]. This reverse entailment does not hold in general. Consider
    the following counterexample term [t], defined as [let p = ref 1 in 0]. This
    term returns [0] and produces a dangling reference cell that can be
    described as [\exists p, (p ~~> 1)]. Let [Q] be [fun r => \[r = 0]] and [H]
    be [\exists p, (p ~~> 1)]. The term [t], executed in the empty heap,
    terminates with postcondition [Q \*+ H]. Therefore, the predicate
    [wp t (Q \*+ H)] holds of the empty heap. However, [(wp t Q) \* H] does not
    hold of the empty heap, because [H], which describes one memory cell, cannot
    be carved out of the empty heap. We conclude that [wp t (Q \*+ H)] does not
    entail [(wp t Q) \* H] in general. *)

[wp_frame]의 역방향 함의, 즉 [wp t (Q \*+ H)]가 [(wp t Q) \* H]를 함의하는지도 생각해 보자.
일반적으로는 성립하지 않는다. 반례로 항 [t]를 [let p = ref 1 in 0]으로 두자. 이 항은 [0]을
반환하고 참조할 수 없게 된 셀 [\exists p, (p ~~> 1)]을 남긴다. [Q]를 [fun r => \[r = 0]], [H]를
[\exists p, (p ~~> 1)]로 두자. 빈 힙에서 [t]를 실행하면 사후 조건 [Q \*+ H]로 종료하므로 빈 힙은
[wp t (Q \*+ H)]를 만족한다. 그러나 빈 힙에서 셀 하나를 나타내는 [H]를 떼어 낼 수 없으므로
[(wp t Q) \* H]는 성립하지 않는다. 따라서 [wp t (Q \*+ H)]에서 [(wp t Q) \* H]가 일반적으로
따라오지는 않는다.

(** The connection between [wp_frame] and the rule [triple_frame] is not be
    totally obvious. Recall the statement of the frame rule for triples.

[wp_frame]과 [triple_frame]이 어떻게 연결되는지 살펴보자. 트리플의 프레임 규칙은 다음과 같다.

    triple t H1 Q ->
    triple t (H1 \* H) (Q \*+ H)

    Let us replace the pattern [triple t H Q] with the pattern [H ==> wp t Q],
    following the characteristic equivalence [wp_equiv]. We obtain the statement
    shown below. *)

두 표현의 동치 [wp_equiv]에 따라 [triple t H Q] 꼴을 [H ==> wp t Q] 꼴로 바꾸면 다음 명제를
얻는다.

Lemma wp_frame_trans : forall t H1 Q H,
  H1 ==> wp t Q ->
  (H1 \* H) ==> wp t (Q \*+ H).

(** If we exploit transitivity of entailment to eliminate [H1], then we obtain
    exactly [wp_frame], as illustrated by the proof script below. *)

아래 증명처럼 함의의 추이성을 사용해 [H1]을 제거하면 정확히 [wp_frame]이 된다.

Proof using. introv M. xchange M. applys* wp_frame. Qed.

(* ----------------------------------------------------------------- *)
(** *** The Rule of Consequence *)

*** 귀결 규칙

(** The rule of consequence for [wp] is a covariance property: it asserts that
    [wp t Q] is covariant in [Q]. In other words, if [Q1] entails [Q2], then
    [wp t Q1] entails [wp t Q2]. *)

[wp]의 귀결 규칙은 [wp t Q]가 [Q]에 대해 공변임을 나타낸다. 즉 [Q1]이 [Q2]를 함의하면 [wp t Q1]이
[wp t Q2]를 함의한다.


-/

theorem wp_conseq (t : Trm) {Q R : Post} (w : qimpl Q R) : himpl (wp t Q) (wp t R) :=
  fun _ he => eval_conseq he w

theorem wp_conseq_trans {t : Trm} {H : Hprop} {Q R : Post} (w : qimpl Q R)
    (hq : himpl H (wp t Q)) : himpl H (wp t R) := himpl_trans hq (wp_conseq t w)

/-
Lemma wp_conseq : forall t Q1 Q2,
  Q1 ===> Q2 ->
  wp t Q1 ==> wp t Q2.
Proof using. unfold wp. introv M. intros s Hs. applys* eval_conseq. Qed.

(** Here again, the connection with the corresponding reasoning rule for triples
    is not totally obvious. Recall the statement of the rule of consequence.

여기서도 트리플의 추론 규칙과 어떤 관계인지 살펴보자. 트리플의 귀결 규칙은 다음과 같다.

    triple t H1 Q1 ->
    H2 ==> H1 ->
    Q1 ===> Q2 ->
    triple t H2 Q2

    Let us replace [triple t H Q] with [H ==> wp t Q] to obtain the following
    statement: *)

[triple t H Q]를 [H ==> wp t Q]로 바꾸면 다음 명제를 얻는다.

Lemma wp_conseq_trans : forall t H1 H2 Q1 Q2,
  H1 ==> wp t Q1 ->
  H2 ==> H1 ->
  Q1 ===> Q2 ->
  H2 ==> wp t Q2.

(** If we exploit transitivity of entailment to eliminate [H1] and [H2], then we
    obtain exactly [wp_conseq], as illustrated by the proof script below. *)

아래 증명처럼 함의의 추이성을 사용해 [H1]과 [H2]를 제거하면 정확히 [wp_conseq]가 된다.

Proof using.
  introv M WH WQ. xchange WH. xchange M. applys wp_conseq WQ.
Qed.

(* ----------------------------------------------------------------- *)
(** *** The Extraction Rules *)

*** 추출 규칙

(** The extraction rules [triple_hpure] and [triple_hexists] have no specific
    counterpart with the [wp] presentation. Indeed, in a weakest-precondition
    style presentation, the extraction rules for triples correspond exactly to
    the extraction rules for entailment.

트리플의 추출 규칙 [triple_hpure]와 [triple_hexists]에 각각 대응하는 별도의 [wp] 규칙은 없다.
최약 사전 조건으로 표현하면 트리플의 추출 규칙이 바로 함의의 추출 규칙이 되기 때문이다.

    To see why, consider the rule [triple_hpure]. *)

규칙 [triple_hpure]로 확인해 보자.

Parameter triple_hpure : forall t (P:Prop) H Q,
  (P -> triple t H Q) ->
  triple t (\[P] \* H) Q.

(** Replacing [triple t H Q] with [H ==> wp t Q] yields the following: *)

[triple t H Q]를 [H ==> wp t Q]로 바꾸면 다음과 같다.

Lemma triple_hpure_with_wp : forall t H Q (P:Prop),
  (P -> (H ==> wp t Q)) ->
  (\[P] \* H) ==> wp t Q.

(** This implication is just a special case of the extraction lemma for pure
    facts on the left on an entailment, [himpl_hstar_hpure_l]:

이 함의는 함의의 왼쪽에서 순수한 사실을 추출하는 보조정리 [himpl_hstar_hpure_l]의 특수한 경우다.

    (P -> (H ==> H')) ->
    (\[P] \* H) ==> H'.
*)

Proof using. introv M. applys himpl_hstar_hpure_l M. Qed.

(** Similar reasoning applies to the extraction rule for existentials. *)

존재 한정자를 추출하는 규칙에도 같은 추론을 적용할 수 있다.

(* ----------------------------------------------------------------- *)
(** *** The Ramified Frame Rule *)

*** 분기 프레임 규칙

(** Recall the ramified frame rule: *)

분기 프레임 규칙을 떠올려 보자.

Parameter triple_ramified_frame : forall H1 Q1 t H Q,
  triple t H1 Q1 ->
  H ==> H1 \* (Q1 \--* Q) ->
  triple t H Q.

(** The ramified frame rule in weakest-precondition style, named [wp_ramified],
    admits a concise statement and subsumes all the other structural rules of
    Separation Logic. Its very elegant statement is as follows. *)

최약 사전 조건으로 표현한 분기 프레임 규칙 [wp_ramified]는 간결하며 분리 논리의 다른 모든 구조
규칙을 포괄한다. 명제는 다음과 같다.

Lemma wp_ramified : forall t Q1 Q2,
  (wp t Q1) \* (Q1 \--* Q2) ==> (wp t Q2).
Proof using. intros. applys wp_conseq_frame. applys qwand_cancel. Qed.

(** The following reformulation of [wp_ramified] can be more practical to
    exploit in practice, because it applies to any goal of the form
    [H ==> wp t Q]. *)

[wp_ramified]를 다음과 같이 바꾸면 [H ==> wp t Q] 꼴의 모든 목표에 적용할 수 있어 실제 증명에서
편리하다.

Lemma wp_ramified_trans : forall t H Q1 Q2,
  H ==> (wp t Q1) \* (Q1 \--* Q2) ->
  H ==> (wp t Q2).
Proof using. introv M. xchange M. applys wp_ramified. Qed.

(** **** Exercise: 3 stars, standard, especially useful (wp_conseq_of_wp_ramified)

**** 연습문제: 별 3개, 표준, 특히 유용 (wp_conseq_of_wp_ramified)

    Prove that [wp_conseq] is derivable from [wp_ramified]. Concretely, prove
    [wp_conseq] using only [wp_ramified] or [wp_ramified_trans], plus properties
    of the entailment relation. *)

[wp_ramified]에서 [wp_conseq]를 유도할 수 있음을 증명하라. 구체적으로 [wp_ramified] 또는
[wp_ramified_trans]와 함의 관계의 성질만으로 [wp_conseq]를 증명하라.

Lemma wp_conseq_of_wp_ramified : forall t Q1 Q2,
  Q1 ===> Q2 ->
  wp t Q1 ==> wp t Q2.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** **** Exercise: 2 stars, standard, especially useful (wp_frame_of_wp_ramified)

**** 연습문제: 별 2개, 표준, 특히 유용 (wp_frame_of_wp_ramified)

    Prove that [wp_frame] is derivable from [wp_ramified]. Concretely, prove
    [wp_frame] using only [wp_ramified] plus properties of entailment. *)

[wp_ramified]에서 [wp_frame]을 유도할 수 있음을 증명하라. 구체적으로 [wp_ramified]와 함의의
성질만으로 [wp_frame]을 증명하라.

Lemma wp_frame_of_wp_ramified : forall t H Q,
  (wp t Q) \* H ==> wp t (Q \*+ H).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(* ================================================================= *)
(** ** Reasoning Rules for Terms in Weakest-Precondition Style *)

** 최약 사전 조건으로 표현한 항의 추론 규칙

(* ----------------------------------------------------------------- *)
(** *** Values *)

*** 값

(** Recall the rule [triple_val] which establishes a triple for a value [v]. *)

값 [v]에 대한 트리플을 세우는 규칙 [triple_val]을 떠올려 보자.

Parameter triple_val : forall v H Q,
  H ==> Q v ->
  triple (trm_val v) H Q.

(** If we rewrite this rule in [wp] style, we obtain this:

이 규칙을 [wp]로 표현하면 다음과 같다.

    H ==> Q v ->
    H ==> wp (trm_val v) Q.

    By exploiting transitivity of entailment, we can eliminate [H]. We obtain
    the following rule: If you own a state satisfying [Q v], then you own a
    state from which the evaluation of the value [v] produces [Q]. *)

함의의 추이성을 사용해 [H]를 제거하자. [Q v]를 만족하는 상태를 소유하면 값 [v]를 평가해 [Q]를
얻는 상태를 소유한다는 규칙을 얻는다.


-/

theorem wp_val (v : Val) (Q : Post) : himpl (Q v) (wp (.val v) Q) :=
  fun _ hv => .val hv

theorem wp_seq (t u : Trm) (Q : Post) : himpl (wp t (fun _ => wp u Q)) (wp (.seq t u) Q) :=
  fun _ ht => .seq ht (fun _ _ hu => hu)

theorem wp_let (x : String) (t u : Trm) (Q : Post) :
    himpl (wp t (fun v => wp (subst x v u) Q)) (wp (.letIn x t u) Q) :=
  fun _ ht => .letIn ht (fun _ _ hu => hu)

theorem wp_fun (x : String) (t : Trm) (Q : Post) :
    himpl (Q (.fn x t)) (wp (.fn x t) Q) := fun _ ht => .fn ht

theorem wp_fix (f x : String) (t : Trm) (Q : Post) :
    himpl (Q (.fixpoint f x t)) (wp (.fixpoint f x t) Q) := fun _ ht => .fixpoint ht

theorem wp_if (b : Bool) (t u : Trm) (Q : Post) :
    himpl (wp (if b then t else u) Q) (wp (.ite (.val (.bool b)) t u) Q) :=
  fun _ ht => .ite b ht

/-
Lemma wp_val : forall v Q,
  Q v ==> wp (trm_val v) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_val. Qed.

(* ----------------------------------------------------------------- *)
(** *** Sequences *)

*** 순차 실행

(** Recall the reasoning rule for a sequence [trm_seq t1 t2]. *)

순차 실행 [trm_seq t1 t2]의 추론 규칙을 떠올려 보자.

Parameter triple_seq : forall t1 t2 H Q H1,
  triple t1 H (fun _ => H1) ->
  triple t2 H1 Q ->
  triple (trm_seq t1 t2) H Q.

(** Replacing [triple t H Q] with [H ==> wp t Q] gives this:

[triple t H Q]를 [H ==> wp t Q]로 바꾸면 다음과 같다.

      H ==> (wp t1) (fun _ => H1) ->
      H1 ==> (wp t2) Q ->
      H ==> wp (trm_seq t1 t2) Q.

    This entailment holds for any [H] and [H1]. Let us specialize it to
    [H1 := (wp t2) Q] and [H := (wp t1) (fun v => (wp t2) Q)].

이 함의는 어떤 [H]와 [H1]에 대해서도 성립한다. [H1 := (wp t2) Q]과
[H := (wp t1) (fun v => (wp t2) Q)]을 대입하자.

    This leads us to the following rule: If you own a state from which the
    evaluation of [t1] produces a state from which the evaluation of [t2]
    produces the postcondition [Q], then you own a state from which the
    evaluation of the sequence [t1;t2] produces [Q]. *)

다음 규칙을 얻는다. 어떤 상태에서 [t1]을 평가하고, 그렇게 얻은 상태에서 [t2]를 평가해 사후 조건
[Q]를 얻는다고 하자. 그 상태에서 순차 실행 [t1;t2]를 평가하면 [Q]를 얻는다.

Lemma wp_seq : forall t1 t2 Q,
  wp t1 (fun v => wp t2 Q) ==> wp (trm_seq t1 t2) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_seq. Qed.

(* ----------------------------------------------------------------- *)
(** *** Let-Bindings *)

*** let 바인딩

(** Recall the reasoning rule for a term [trm_let x t1 t2]. *)

항 [trm_let x t1 t2]의 추론 규칙을 떠올려 보자.

Parameter triple_let : forall x t1 t2 Q1 H Q,
  triple t1 H Q1 ->
  (forall v1, triple (subst x v1 t2) (Q1 v1) Q) ->
  triple (trm_let x t1 t2) H Q.

(** The rule of [trm_let x t1 t2] is very similar to that for [trm_seq], the
    only difference being the substitution of [x] by [v] in [t2], where [v]
    denotes the result of [t1]. *)

[trm_let x t1 t2]의 규칙은 [trm_seq]의 규칙과 거의 같다. 다만 [t2] 안의 [x]를 [v]로 치환한다.
여기서 [v]는 [t1]의 결과다.

Lemma wp_let : forall x t1 t2 Q,
  wp t1 (fun v1 => wp (subst x v1 t2) Q) ==> wp (trm_let x t1 t2) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_let. Qed.

(* ----------------------------------------------------------------- *)
(** *** Functions *)

*** 함수

(** Recall the reasoning rule for a term [trm_fun x t1], which evaluates to the
    value [val_fun x t1]. *)

값 [val_fun x t1]로 평가되는 항 [trm_fun x t1]의 추론 규칙을 떠올려 보자.

Parameter triple_fun : forall x t1 H Q,
  H ==> Q (val_fun x t1) ->
  triple (trm_fun x t1) H Q.

(** The rule for functions follows exactly the same pattern as for values. *)

함수에 대한 규칙은 값에 대한 규칙과 정확히 같은 형태다.

Lemma wp_fun : forall x t Q,
  Q (val_fun x t) ==> wp (trm_fun x t) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_fun. Qed.

(** A similar rule holds for the evaluation of a recursive function. *)

재귀 함수를 평가할 때도 비슷한 규칙이 성립한다.

Lemma wp_fix : forall f x t Q,
  Q (val_fix f x t) ==> wp (trm_fix f x t) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_fix. Qed.

(* ----------------------------------------------------------------- *)
(** *** Conditionals *)

*** 조건문

(** Recall the reasoning rule for a term [triple_if b t1 t2]. *)

[triple_if b t1 t2]의 추론 규칙을 떠올려 보자.

Parameter triple_if : forall b t1 t2 H Q,
  triple (if b then t1 else t2) H Q ->
  triple (trm_if (val_bool b) t1 t2) H Q.

(** Replacing [triple] using [wp] entailments yields

[triple]를 [wp]에 대한 함의로 바꾸면 다음과 같다.

    H ==> wp (if b then t1 else t2) Q ->
    H ==> wp (trm_if (val_bool b) t1 t2) Q

    A necessary and sufficient condition to prove a proposition of the form
    [forall H, (H ==> H1) -> (H ==> H2)] is [H1 ==> H2]. Indeed, if we
    instantiate [H] with [H1], we have [(H1 ==> H1) -> (H1 ==> H2)], thus we
    deduce [H1 ==> H2]. Reciprocally, if we have [H1 ==> H2] and [H ==> H1],
    then by the transitivity property [himpl_trans], we deduce [H ==> H2].

[forall H, (H ==> H1) -> (H ==> H2)] 꼴의 명제가 성립할 필요충분조건은 [H1 ==> H2]다. [H]에 [H1]을
대입하면 [(H1 ==> H1) -> (H1 ==> H2)]이므로 [H1 ==> H2]를 얻는다. 거꾸로 [H1 ==> H2]와
[H ==> H1]이 성립하면 추이성 [himpl_trans]에 의해 [H ==> H2]를 얻는다.

    Therefore, the previous entailment simplifies to:

따라서 앞의 함의를 다음처럼 단순화할 수 있다.

    wp (if b then t1 else t2) Q ==> wp (trm_if (val_bool b) t1 t2) Q.

    This is the wp-style reasoning rule for conditionals. *)

이것이 최약 사전 조건으로 표현한 조건문의 추론 규칙이다.

Lemma wp_if : forall b t1 t2 Q,
  wp (if b then t1 else t2) Q ==> wp (trm_if (val_bool b) t1 t2) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_if. Qed.

(** Equivalently, the rule may be stated with the conditional around the calls
    to [wp t1 Q] and [wp t2 Q]. *)

조건문을 [wp t1 Q] 및 [wp t2 Q] 호출 바깥에 두어도 동치인 규칙을 얻는다.

(** **** Exercise: 1 star, standard, optional (wp_if')

**** 연습문제: 별 1개, 표준, 선택 (wp_if')

    Prove the alternative statement of rule [wp_if], either from [wp_if] or
    directly from [eval_if]. *)

[wp_if]에서 출발하거나 [eval_if]를 직접 사용해 [wp_if]의 다른 표현을 증명하라.

Lemma wp_if' : forall b t1 t2 Q,
  (if b then (wp t1 Q) else (wp t2 Q)) ==> wp (trm_if b t1 t2) Q.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(* ----------------------------------------------------------------- *)
(** *** Rule For Function Applications *)

*** 함수 적용 규칙

(** Recall the reasoning rule for an application [(val_fun x t1) v2]. *)

함수 적용 [(val_fun x t1) v2]의 추론 규칙을 떠올려 보자.

Parameter triple_app_fun : forall x v1 v2 t1 H Q,
  v1 = val_fun x t1 ->
  triple (subst x v2 t1) H Q ->
  triple (trm_app v1 v2) H Q.

(** The corresponding [wp] rule is: *)

이에 대응하는 [wp] 규칙은 다음과 같다.

Lemma wp_app_fun : forall x v1 v2 t1 Q,
  v1 = val_fun x t1 ->
  wp (subst x v2 t1) Q ==> wp (trm_app v1 v2) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_app_fun. Qed.

(** A similar rule holds for the application of a recursive function. *)

재귀 함수의 적용에도 비슷한 규칙이 성립한다.

Lemma wp_app_fix : forall f x v1 v2 t1 Q,
  v1 = val_fix f x t1 ->
  wp (subst x v2 (subst f v1 t1)) Q ==> wp (trm_app v1 v2) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_app_fix. Qed.

(* ################################################################# *)
(** * More Details *)

* 더 알아보기

(* ================================================================= *)
(** ** Combined Structural Rule *)

** 결합 구조 규칙

(** Recall the combined consequence-frame rule for [triple]. *)

[triple]의 귀결·프레임 결합 규칙을 떠올려 보자.

Parameter triple_conseq_frame : forall H2 H1 Q1 t H Q,
  triple t H1 Q1 ->
  H ==> H1 \* H2 ->
  Q1 \*+ H2 ===> Q ->
  triple t H Q.

(** Let us reformulate this rule using [wp], replacing [triple t H Q] with
    [H ==> wp t Q]. *)

[triple t H Q]를 [H ==> wp t Q]로 바꾸어 이 규칙을 [wp]로 표현해 보자.

(** **** Exercise: 2 stars, standard, especially useful (wp_conseq_frame_trans)

**** 연습문제: 별 2개, 표준, 특히 유용 (wp_conseq_frame_trans)

    Prove the combined structural rule in [wp] style. Hint: exploit
    [wp_conseq_trans] and [wp_frame]. *)

결합 구조 규칙을 [wp] 방식으로 증명하라. 힌트: [wp_conseq_trans]와 [wp_frame]을 이용하라.

Lemma wp_conseq_frame_trans : forall t H H1 H2 Q1 Q,
  H1 ==> wp t Q1 ->
  H ==> H1 \* H2 ->
  Q1 \*+ H2 ===> Q ->
  H ==> wp t Q.
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** The combined structural rule for [wp] can actually be stated in a more
    concise way. The rule reads as follows: If you own a state from which the
    execution of [t] produces (a result and a state satisfying) [Q1] and you
    also own [H]; and if, furthermore, you can trade the combination of [Q1] and
    [H] against [Q2]; then you own a piece of state from which the execution of
    [t] produces [Q2]. *)

[wp]의 결합 구조 규칙은 더 간단하게 표현할 수 있다. [t]를 실행해 [Q1]을 만족하는 결과와 상태를
얻는 상태 조각과 [H]를 함께 소유한다고 하자. 또한 [Q1]과 [H]의 조합을 [Q2]로 바꿀 수 있다고
하자. 그러면 [t]를 실행해 [Q2]를 얻는 상태 조각을 소유한다.

(** **** Exercise: 2 stars, standard, especially useful (wp_conseq_frame)

**** 연습문제: 별 2개, 표준, 특히 유용 (wp_conseq_frame)

    Prove the concise version of the combined structural rule in [wp] style.
    (Many proofs are possible.) *)

결합 구조 규칙의 간결한 형태를 [wp] 방식으로 증명하라. 여러 가지 증명이 가능하다.

Lemma wp_conseq_frame : forall t H Q1 Q2,
  Q1 \*+ H ===> Q2 ->
  (wp t Q1) \* H ==> (wp t Q2).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(** Let us reformulate the rule [wp_conseq_frame] using a magic wand. The
    premise [Q1 \*+ H ===> Q2] can be rewritten as [H ==> (Q1 \--* Q2)]. By
    replacing [H] with [Q1 \--* Q2] in the conclusion of [wp_conseq_frame], we
    obtain the ramified rule for [wp].

분리 함의로 [wp_conseq_frame]을 다시 표현하자. 전제 [Q1 \*+ H ===> Q2]를 [H ==> (Q1 \--* Q2)]로
바꿀 수 있다. [wp_conseq_frame]의 결론에서 [H]를 [Q1 \--* Q2]로 바꾸면 [wp]의 분기 프레임 규칙을
얻는다.

    Lemma wp_ramified : forall t Q1 Q2,
      (wp t Q1) \* (Q1 \--* Q2) ==> (wp t Q2).

    This explaination suggests how one might have come up with the statement of
    the ramified frame rule. *)

이 과정을 따라가면 분기 프레임 규칙의 형태가 어디에서 나오는지 알 수 있다.

(* ################################################################# *)
(** * Optional Material *)

* 선택 학습

(* ================================================================= *)
(** ** Weakest Preconditions Derived from Triples, a First Route *)

** 트리플로부터 최약 사전 조건 유도하기: 첫 번째 방법

Module WpFromTriple.

(** The lemma [wp_equiv] captures the characteristic property of [wp], that is,
    [(H ==> wp t Q) <-> (triple t H Q)]. The predicate [wp] can be defined in
    terms of [eval], like [triple]. Interestingly, [wp] may also be defined in
    terms of [triple]. The idea is to define [wp t Q] as the predicate
    [\exists H, H \* \[triple t H Q]], which, reading literally, is satisfied by
    "any" heap predicate [H] which is a valid precondition for a triple for the
    term [t] and the postcondition [Q]. *)

보조정리 [wp_equiv]는 [wp]를 특징짓는 성질 [(H ==> wp t Q) <-> (triple t H Q)]를 나타낸다. [wp]는
[triple]과 마찬가지로 [eval]을 이용해 정의할 수 있다. 또한 [triple]로 [wp]를 정의할 수도 있다.
[wp t Q]를 [\exists H, H \* \[triple t H Q]]로 정의한다. 말 그대로 항 [t]와 사후 조건 [Q]에 대한
트리플의 유효한 사전 조건인 힙 술어 [H]가 무엇이든 그 술어를 만족하는 힙이면 충분하다는 뜻이다.


-/

def wp₁ (t : Trm) (Q : Post) : Hprop :=
  hexists (fun H => hstar H (hpure (triple t H Q)))

theorem wp_equiv_1 (t : Trm) (H : Hprop) (Q : Post) : himpl H (wp₁ t Q) ↔ triple t H Q := by
  sorry

/-
Definition wp_1 (t:trm) (Q:val->hprop) : hprop :=
  \exists (H:hprop), H \* \[triple t H Q].

(** **** Exercise: 3 stars, standard, especially useful (wp_equiv_1)

**** 연습문제: 별 3개, 표준, 특히 유용 (wp_equiv_1)

    Prove that the alternative definition [wp_1] satisfies the characteristic
    equivalence for weakest preconditions. Hint: use the consequence rule and
    the extraction rules. *)

새 정의 [wp_1]이 최약 사전 조건을 특징짓는 동치식을 만족함을 증명하라. 힌트: 귀결 규칙과 추출
규칙을 사용하라.

Lemma wp_equiv_1 : forall t H Q,
  (H ==> wp_1 t Q) <-> (triple t H Q).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

End WpFromTriple.

(* ================================================================= *)
(** ** Weakest Preconditions Derived From Triples, a Second Route *)

** 트리플로부터 최약 사전 조건 유도하기: 두 번째 방법

Module WpFromTriple2.

(** The concrete definition for [wp] given above is expressed in terms of
    Separation Logic combinators. In contrast to this "high level" definition,
    there exists a more "low level" definition, expressed directly as a function
    over heaps. In this alternative definition, the heap predicate [wp t Q] is
    defined as a predicate that holds of a heap [h] if and only if the execution
    of [t] starting in exactly the heap [h] produces the post-condition [Q]. The
    latter statement is formally captured as [triple t (fun h' => h' = h) Q].
    The low-level definition of [wp] is thus as shown below. *)

위에서는 분리 논리의 결합자로 [wp]를 정의했다. 힙을 인자로 받는 함수로 더 직접 정의할 수도 있다.
이때 힙 술어 [wp t Q]가 힙 [h]에 성립할 필요충분조건은 정확히 힙 [h]에서 시작해 [t]를 실행하면
사후 조건 [Q]를 얻는 것이다. 이를 엄밀히 쓰면 [triple t (fun h' => h' = h) Q]다. 따라서 [wp]의
정의는 다음과 같다.


-/

def wp₂ (t : Trm) (Q : Post) : Hprop := fun h => triple t (fun h' => h' = h) Q

theorem wp_equiv_2 (t : Trm) (H : Hprop) (Q : Post) : himpl H (wp₂ t Q) ↔ triple t H Q := by
  sorry

/-
Definition wp_2 (t:trm) (Q:val->hprop) : hprop :=
  fun (h:heap) => triple t (fun h' => (h' = h)) Q.

(** **** Exercise: 4 stars, standard, optional (wp_equiv_2)

**** 연습문제: 별 4개, 표준, 선택 (wp_equiv_2)

    Prove that the low-level definition [wp_2] also satisfies the characteristic
    equivalence [H ==> wp Q <-> triple t H Q]. Hint: exploit the lemma
    [triple_named_heap] which was established as an exercise in the chapter
    [Triples]. *)

이 정의 [wp_2]도 동치식 [H ==> wp Q <-> triple t H Q]를 만족함을 증명하라. 힌트: [Triples] 장의
연습문제에서 보인 [triple_named_heap]을 사용하라.

Lemma wp_equiv_2 : forall t H Q,
  (H ==> wp_2 t Q) <-> (triple t H Q).
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

End WpFromTriple2.

(* ================================================================= *)
(** ** Equivalent Characterizations of [wp] *)

** [wp]를 특징짓는 동치 조건

(** First, we establish that the equivalence [(triple t H Q) <-> (H ==> wp t Q)]
    defines a unique predicate [wp]. In other words, all possible definitions of
    [wp] are equivalent to each another. Thus, it really does not matter which
    concrete definition of [wp] we consider: they are all equivalent.
    Concretely, assume two predicates [wp1] and [wp2] to both satisfy the
    characteristic equivalence. We prove that they are equal. *)

먼저 동치식 [(triple t H Q) <-> (H ==> wp t Q)]을 만족하는 술어 [wp]가 유일함을 보인다. 즉 [wp]를
어떻게 정의하더라도 이 식을 만족하는 정의들은 모두 동치다. 그러므로 [wp]의 구체적인 정의를 고를
때 차이가 없다. 구체적으로 술어 [wp1]과 [wp2]가 모두 이 동치식을 만족한다고 가정하고 둘이 같음을
증명한다.


-/

theorem wp_unique (W₁ W₂ : Trm → Post → Hprop)
    (h₁ : ∀ t P Q, triple t P Q ↔ himpl P (W₁ t Q))
    (h₂ : ∀ t P Q, triple t P Q ↔ himpl P (W₂ t Q)) : W₁ = W₂ := by
  funext t Q
  exact himpl_antisymm ((h₂ _ _ _).mp ((h₁ _ _ _).mpr (himpl_refl _)))
    ((h₁ _ _ _).mp ((h₂ _ _ _).mpr (himpl_refl _)))

theorem wp_equiv_iff_wp_pre_and_wp_weakest (W : Trm → Post → Hprop) :
    ((∀ t Q, triple t (W t Q) Q) ∧ (∀ t H Q, triple t H Q → himpl H (W t Q))) ↔
    ∀ t H Q, himpl H (W t Q) ↔ triple t H Q := by
  sorry

/-
Lemma wp_unique : forall wp1 wp2,
  (forall t H Q, (triple t H Q) <-> (H ==> wp1 t Q)) ->
  (forall t H Q, (triple t H Q) <-> (H ==> wp2 t Q)) ->
  wp1 = wp2.
Proof using.
  introv M1 M2. applys fun_ext_2. intros t Q. applys himpl_antisym.
  { rewrite <- M2. rewrite M1. auto. }
  { rewrite <- M1. rewrite M2. auto. }
Qed.

(** Second, we establish that the property of "being the weakest precondition"
    also uniquely characterizes the definition of [wp]. This property is the
    conjunction of two facts: [wp t Q] must be a valid precondition for a triple
    involving [t] and [Q]; and [wp t Q] must be entailed by any valid
    precondition of a triple involving [t] and [Q]. These two facts correspond
    to [wp_pre] and [wp_weakest]. *)

다음으로 '최약 사전 조건이다'라는 성질만으로도 [wp]가 유일하게 결정됨을 보인다. 여기에는 두
조건이 있다. [wp t Q]는 [t]와 [Q]에 대한 트리플의 유효한 사전 조건이어야 한다. 또한 [t]와 [Q]에
대한 트리플의 모든 유효한 사전 조건이 [wp t Q]를 함의해야 한다. 앞의 조건은 [wp_pre], 뒤의
조건은 [wp_weakest]이다.

(** **** Exercise: 2 stars, standard, especially useful (wp_equiv_iff_wp_pre_and_wp_weakest)

**** 연습문제: 별 2개, 표준, 특히 유용 (wp_equiv_iff_wp_pre_and_wp_weakest)

    Prove that the conjunction of the properties [wp_pre] and [wk_weakest] is
    equivalent to the property [wp_equiv]. *)

두 성질 [wp_pre]와 [wk_weakest]의 논리곱이 성질 [wp_equiv]와 동치임을 증명하라.

Lemma wp_equiv_iff_wp_pre_and_wp_weakest : forall wp',
  (   (forall t Q, triple t (wp' t Q) Q) (* [wp_pre] *)
   /\ (forall t H Q, triple t H Q -> H ==> wp' t Q)) (* [wp_weakest] *)
  <->
  (forall t H Q, H ==> wp' t Q <-> triple t H Q). (* [wp_equiv] *)
Proof using. (* FILL IN HERE *) Admitted.

(** [] *)

(* ================================================================= *)
(** ** Texan Triples *)

** 텍사스식 트리플

(** In this section, we show that specification triples can be presented in a
    different style using weakest preconditions. This style has appeared under
    the name "Texan triples" in certain work related to the Iris framework. The
    main motivation is to slighly simplify the implementation of the tactic
    [xapp]. The main drawback is that it makes specifications, one could argue,
    slightly less easy to read. For this reason, users of the Iris framework
    usually stick to the standard triple notation in their publications. Despite
    the readability issue, it may be interesting for the reader to be aware of
    the possibility of stating specifications directly using [wp], as there
    might be useful applications of this technique in certain contexts. *)

최약 사전 조건을 사용하면 명세 트리플을 다른 방식으로 표현할 수 있다. Iris 프레임워크와 관련된
일부 연구에서는 이를 '텍사스식 트리플'이라 부른다. 이 표현을 쓰면 [xapp] 전술의 구현이 조금
간단해지는 반면, 명세를 읽기는 다소 어려워질 수 있다. 그래서 Iris 사용자들도 논문에서는 대체로
표준 트리플 표기를 쓴다. 다만 상황에 따라 유용하므로 [wp]로 명세를 직접 쓰는 방법도 알아 두자.

Module TexanTriples.

(* ----------------------------------------------------------------- *)
(** *** 1. An Example *)

*** 1. 예제

(** Consider the specification triple for allocation. *)

메모리 할당에 대한 명세 트리플을 살펴보자.

Parameter triple_ref : forall v,
  triple (val_ref v)
    \[]
    (funloc p => p ~~> v).

(** This specification may be equivalently reformulated in the form of an
    entailment, as shown below. Note that we purposely leave an empty heap
    predicate at the front to indicate where the precondition, if it were not
    empty, would go in the reformulation. *)

이 명세를 아래와 같이 동치인 함의로 바꿀 수 있다. 사전 조건이 비어 있지 않을 때 어느 자리에
오는지 보여 주기 위해 맨 앞에 빈 힙 술어를 일부러 남겨 두었다.

Parameter wp_ref : forall Q v,
  \[] \* (\forall p, p ~~> v \-* Q (val_loc p)) ==> wp (val_ref v) Q.

(** In what follows, we describe a chain of transformations that can take us
    from the triple form to the [wp] form, and we establish the reciprocal.
    Afterwards, we will formalize the general pattern of the translation from a
    triple to a "texan triple", that is, to a wp-based specification. *)

트리플 표현에서 [wp] 표현으로 바꾸는 과정을 단계별로 살펴보고 역방향도 성립함을 보인다. 이어서
트리플을 wp에 기반한 명세인 '텍사스식 트리플'로 바꾸는 일반적인 형태를 형식화한다.

(** By replacing [triple t H Q] with [H ==> wp t Q], the specification
    [triple_ref] can be reformulated as follows. *)

[triple t H Q]를 [H ==> wp t Q]로 바꾸면 명세 [triple_ref]를 다음과 같이 쓸 수 있다.

Lemma wp_ref_0 : forall v,
  \[] ==> wp (val_ref v) (funloc p => p ~~> v).
Proof using. intros. rewrite wp_equiv. applys triple_ref. Qed.

(** We wish to cast the RHS in the form [wp (val_ref v) Q] for an abstract
    postcondition [Q]. To that end, we reformulate the above statement by
    including a magic wand relating the postcondition [(funloc p => p ~~> v)]
    with [Q]. *)

우변을 임의의 사후 조건 [Q]에 대해 [wp (val_ref v) Q] 꼴로 만들고자 한다. 이를 위해 사후 조건
[(funloc p => p ~~> v)]와 [Q]를 잇는 분리 함의를 위 명제에 넣는다.

Lemma wp_ref_1 : forall Q v,
  ((funloc p => p ~~> v) \--* Q) ==> wp (val_ref v) Q.
Proof using. intros. xchange (wp_ref_0 v). applys wp_ramified. Qed.

(** This statement can be made slightly more readable by unfolding the
    definition of the magic wand for postconditions. Doing so amounts to
    quantifying explicitly on the result, named [r]. *)

사후 조건에 대한 분리 함의의 정의를 펼치면 이 명제를 좀 더 읽기 쉽게 쓸 수 있다. 이는 결과값 [r]에
대해 명시적으로 한정하는 것과 같다.

Lemma wp_ref_2 : forall Q v,
  (\forall r,     (\exists p, \[r = val_loc p] \* p ~~> v) \-* Q r)
              ==> wp (val_ref v) Q.
Proof using. intros. applys himpl_trans wp_ref_1. xsimpl. Qed.

(** Interestingly, the variable [r], which is equal to [val_loc p], can now be
    substituted away, further increasing readability. We obtain the
    specification of [val_ref] in "Texan triple style". *)

이제 변수 [r]는 [val_loc p]와 같으므로 치환해 없애면 명세가 더욱 간결해진다. 이렇게 얻은 것이
[val_ref]의 텍사스식 명세다.

Lemma wp_ref_3 : forall Q v,
  (\forall p, (p ~~> v) \-* Q (val_loc p)) ==> wp (val_ref v) Q.
Proof using.
  intros. applys himpl_trans_r wp_ref_2. xsimpl. intros ? p ->.
  xchange (hforall_specialize p).
Qed.

(* ----------------------------------------------------------------- *)
(** *** 2. The General Pattern *)

*** 2. 일반적인 형태

(** Most specification triples can be cast in the form:
    [triple t H (fun r => exists x1 .. xN, \[r = v] \* H')]. In such a
    specification:

대부분의 명세 트리플은 [triple t H (fun r => exists x1 .. xN, \[r = v] \* H')] 꼴로 쓸 수 있다.
이때 다음이 성립한다.

    - the value [v] may depend on the [xi] variables,

- 값 [v]는 변수 [xi]에 의존할 수 있다.
    - the heap predicate [H'] may depend on [r] and the [xi],

- 힙 술어 [H']는 [r]와 [xi]에 의존할 수 있다.
    - the number of existentials [xi] may vary, possibly be zero,

- 존재 한정된 변수 [xi]의 개수는 달라질 수 있으며 하나도 없을 수 있다.
    - the equality [\[r = v]] may be removed if no pure fact is needed
      about [r].

- [r]에 대한 순수한 사실이 필요 없으면 등식 [\[r = v]]를 생략해도 된다.

    Such a specification triple of the form
    [triple t H (fun r => exists x1 xN, \[r = v] \* H'] can be be reformulated
    as the Texan triple: [(\forall x1 xN, H \-* Q v) ==> wp t Q].

이처럼 [triple t H (fun r => exists x1 xN, \[r = v] \* H'] 꼴의 명세 트리플을 텍사스식 트리플
[(\forall x1 xN, H \-* Q v) ==> wp t Q]로 바꿀 수 있다.

    We next formalize the equivalence between the two presentations, for the
    specific case where the specification involves a single auxiliary variable,
    named [x]. The statement below makes it explicit that [v] may depend on [x],
    and that [H] may depend on [r] and [x]. *)

보조 변수 [x]가 하나인 경우에 대해 두 표현의 동치를 형식화한다. 아래 명제에는 [v]가 [x]에 의존할
수 있고 [H]가 [r]와 [x]에 의존할 수 있음이 명시되어 있다.

Lemma texan_triple_equiv : forall t H A (Hof:val->A->hprop) (vof:A->val),
      (triple t H (fun r => \exists x, \[r = vof x] \* Hof r x))
  <-> (forall Q, H \* (\forall x, Hof (vof x) x \-* Q (vof x)) ==> wp t Q).
Proof using.
  intros. rewrite <- wp_equiv. iff M.
  { intros Q. xchange M. applys wp_ramified_trans.
    xsimpl. intros r x ->.
    xchange (hforall_specialize x). }
  { applys himpl_trans_r M. xsimpl~. }
Qed.

(* ----------------------------------------------------------------- *)
(** *** 3. Further Examples *)

*** 3. 추가 예제

Section WpSpecRef.

(** The wp-style specifications of [ref], [get], and [set] are presented next.

[ref], [get], [set]의 명세를 wp로 표현하면 다음과 같다.
    *)

Lemma wp_get : forall v p Q,
  (p ~~> v) \* (p ~~> v \-* Q v) ==> wp (val_get p) Q.
Proof using.
  intros. rewrite wp_equiv. applys triple_conseq_frame.
  { applys triple_get. } { applys himpl_refl. } { xsimpl. intros ? ->. auto. }
Qed.

Lemma wp_set : forall v w p Q,
  (p ~~> v) \* (\forall r, p ~~> w \-* Q r) ==> wp (val_set p w) Q.
Proof using.
  intros. rewrite wp_equiv. applys triple_conseq_frame.
  { applys triple_set. } { applys himpl_refl. }
  { intros r. xchange (hforall_specialize r). xsimpl. }
Qed.

Lemma wp_free : forall v p Q,
  (p ~~> v) \* (\forall r, Q r) ==> wp (val_free p) Q.
Proof using.
  intros. rewrite wp_equiv. applys triple_conseq_frame.
  { applys triple_free. } { applys himpl_refl. }
  { intros r. xchange (hforall_specialize r). }
Qed.

(** Alternatively, the specifications of [set] and [free] may advertize that the
    output value is the unit value. *)

[set]과 [free]의 명세에는 반환값이 유닛 값이라는 사실도 명시할 수 있다.

Parameter triple_set' : forall w p v,
  triple (val_set p w)
    (p ~~> v)
    (fun r => \[r = val_unit] \* p ~~> w).

Lemma wp_set' : forall v w p Q,
  (p ~~> v) \* (p ~~> w \-* Q val_unit) ==> wp (val_set p w) Q.
Proof using.
  intros. rewrite wp_equiv. applys triple_conseq_frame.
  { applys triple_set'. }
  { applys himpl_refl. }
  { xsimpl. intros ? ->. auto. }
Qed.

Parameter triple_free' : forall p v,
  triple (val_free p)
    (p ~~> v)
    (fun r => \[r = val_unit]).

Lemma wp_free' : forall v w p Q,
  (p ~~> v) \* (Q val_unit) ==> wp (val_free p) Q.
Proof using.
  intros. rewrite wp_equiv. applys triple_conseq_frame.
  { applys triple_free'. }
  { applys himpl_refl. }
  { xsimpl. intros ? ->. auto. }
Qed.

End WpSpecRef.

(* ----------------------------------------------------------------- *)
(** *** 4. Exercise *)

*** 4. 연습문제

(** Let us put to practice the use of a Texan triple on a different example.
    Recall the function [incr] and its specification (from [Hprop.v]). *)

다른 예제에서 텍사스식 트리플을 사용해 보자. [Hprop.v]에서 살펴본 함수 [incr]와 그 명세를 떠올려
보자.

Parameter incr : val.

Parameter triple_incr : forall (p:loc) (n:int),
  triple (incr p)
    (p ~~> n)
    (fun v => \[v = val_unit] \* (p ~~> (n+1))).

(** **** Exercise: 3 stars, standard, especially useful (wp_incr)

**** 연습문제: 별 3개, 표준, 특히 유용 (wp_incr)

    State a Texan triple for [incr] as a lemma called [wp_incr], then prove this
    lemma from [triple_incr]. *)

[incr]의 텍사스식 트리플을 [wp_incr]라는 보조정리로 작성하고 [triple_incr]에서 이 보조정리를
증명하라.

(* FILL IN HERE *)

(** [] *)

End TexanTriples.

(* ================================================================= *)
(** ** Historical Notes *)

** 역사적 배경

(** The idea of weakest precondition was introduced by [Dijstra 1975] (in Bib.v) in
    his seminal paper "Guarded Commands, Nondeterminacy and Formal Derivation of
    Programs". Weakest preconditions provide a reformulation of Floyd-Hoare
    logic. Numerous practical verification tools leverage weakest preconditions,
    e.g. ESC/Java, Why3, Boogie, Spec#, etc.

최약 사전 조건이라는 발상은 [Dijstra 1975](Bib.v)의 논문 “Guarded Commands, Nondeterminacy and
Formal Derivation of Programs”에서 나왔다. 최약 사전 조건을 사용하면 플로이드–호어 논리를 다른
형태로 표현할 수 있다. ESC/Java, Why3, Boogie, Spec# 등 많은 검증 도구가 최약 사전 조건을
활용한다.

    In the context of Separation Logic in proof assistants, the Iris framework
    (https://iris-project.org/), developed since 2015, prevasively exploits
    weakest preconditions to state reasoning rules. The developers of Iris and
    VST have advocated for this rule. The ramified frame rule was integrated in
    CFML 2.0 in 2018. *)

증명 보조기에서 분리 논리를 구현한 사례로는 2015년부터 개발된 Iris 프레임워크(https://iris-project.org/)가
있다. Iris는 추론 규칙 전반을 최약 사전 조건으로 표현한다. Iris와 VST 개발자들은 분기 프레임
규칙의 사용을 제안했고, 2018년에 이 규칙이 CFML 2.0에 포함되었다.

(* 2026-08-24 10:09 *)

-/

theorem wp_frame (t : Trm) (Q : Post) (F : Hprop) :
    himpl (hstar (wp t Q) F) (wp t (fun v => hstar (Q v) F)) :=
  triple_frame (wp_pre t Q)

theorem wp_frame_trans {t : Trm} {P F : Hprop} {Q : Post} (ht : himpl P (wp t Q)) :
    himpl (hstar P F) (wp t (fun v => hstar (Q v) F)) :=
  himpl_trans (hstar_mono ht (himpl_refl F)) (wp_frame t Q F)

theorem wp_app_fun (x : String) (v : Val) (t : Trm) (Q : Post) :
    himpl (wp (subst x v t) Q) (wp (.app (.val (.fn x t)) (.val v)) Q) :=
  fun _ h => Eval.appFn h

theorem wp_app_fix (f x : String) (v : Val) (t : Trm) (Q : Post) :
    himpl (wp (subst x v (subst f (.fixpoint f x t) t)) Q)
      (wp (.app (.val (.fixpoint f x t)) (.val v)) Q) :=
  fun _ h => Eval.appFix h

theorem wp_conseq_frame_trans {t : Trm} {H P F : Hprop} {Q R : Post}
    (run : himpl P (wp t Q)) (split : himpl H (hstar P F))
    (post : qimpl (fun v => hstar (Q v) F) R) : himpl H (wp t R) :=
  himpl_trans split (himpl_trans (wp_frame_trans run) (wp_conseq t post))

theorem wp_conseq_frame {t : Trm} {F : Hprop} {Q R : Post}
    (post : qimpl (fun v => hstar (Q v) F) R) : himpl (hstar (wp t Q) F) (wp t R) :=
  himpl_trans (wp_frame t Q F) (wp_conseq t post)

open SLF.Wand SLF.LibSepFmap

theorem triple_hpure_with_wp (t : Trm) (H : Hprop) (Q : Post) (p : Prop)
    (pre : p → himpl H (wp t Q)) : himpl (hstar (hpure p) H) (wp t Q) :=
  triple_hpure t p H Q pre

theorem wp_ramified (t : Trm) (P Q : Post) :
    himpl (hstar (wp t P) (qwand P Q)) (wp t Q) := wp_conseq_frame (qwand_cancel P Q)

theorem wp_ramified_trans {t : Trm} {H : Hprop} {R Q : Post}
    (pre : himpl H (hstar (wp t R) (qwand R Q))) : himpl H (wp t Q) :=
  himpl_trans pre (wp_ramified t R Q)

theorem wp_conseq_of_wp_ramified (t : Trm) {P Q : Post} (post : qimpl P Q) :
    himpl (wp t P) (wp t Q) := by
  sorry

theorem wp_frame_of_wp_ramified (t : Trm) (H : Hprop) (Q : Post) :
    himpl (hstar (wp t Q) H) (wp t (fun v => hstar (Q v) H)) := by
  sorry

theorem wp_if' (b : Bool) (t u : Trm) (Q : Post) :
    himpl (if b then wp t Q else wp u Q) (wp (.ite (.val (.bool b)) t u) Q) := by
  sorry

def allocatedPost (v r : Val) : Hprop :=
  hexists (fun p => hstar (hpure (r = .loc p)) (hsingle p v))

theorem wp_ref_0 (v : Val) : himpl hempty (wp (unary .ref v) (allocatedPost v)) :=
  triple_ref v

theorem wp_ref_1 (Q : Post) (v : Val) : himpl (qwand (allocatedPost v) Q) (wp (unary .ref v) Q) := by
  intro h hh
  apply wp_ramified (unary .ref v) (allocatedPost v) Q h
  exact ⟨empty, h, empty_disjoint h, wp_ref_0 v empty rfl, hh, (union_empty_l h).symm⟩

theorem wp_ref_2 (Q : Post) (v : Val) :
    himpl (hforall (fun r => hwand (hexists (fun p => hstar (hpure (r = Val.loc p)) (hsingle p v))) (Q r)))
      (wp (unary .ref v) Q) := wp_ref_1 Q v

theorem wp_ref_3 (Q : Post) (v : Val) :
    himpl (hforall (fun p => hwand (hsingle p v) (Q (.loc p)))) (wp (unary .ref v) Q) := by
  intro h wand
  apply Eval.ref
  intro p free
  have out := wand p (single p v) (disjoint_single_of_not_indom v free) (rfl : hsingle p v (single p v))
  exact out

theorem wp_get (v : Val) (p : Loc) (Q : Post) :
    himpl (hstar (hsingle p v) (hwand (hsingle p v) (Q v))) (wp (unary .get (.loc p)) Q) := by
  rintro s ⟨a, b, d, (rfl : a = single p v), w, rfl⟩
  exact Eval.get (get_union_of_some (by simp)) (w _ d rfl)

theorem wp_set' (v w : Val) (p : Loc) (Q : Post) :
    himpl (hstar (hsingle p v) (hwand (hsingle p w) (Q .unit))) (wp (binary .set (.loc p) w) Q) := by
  rintro s ⟨a, b, d, (rfl : a = single p v), cont, rfl⟩
  have allocated : indom (single p v) p := (indom_single_eq ..).mpr rfl
  apply Eval.set (indom_union_left allocated)
  rw [update_union, update_single]
  apply cont _ _ rfl
  exact disjoint_single_of_not_indom w (fun h => h ((d p).resolve_left allocated))

theorem wp_set (v w : Val) (p : Loc) (Q : Post) :
    himpl (hstar (hsingle p v) (hforall (fun r => hwand (hsingle p w) (Q r))))
      (wp (binary .set (.loc p) w) Q) :=
  himpl_trans (hstar_mono (himpl_refl _) (fun _ all => all .unit)) (wp_set' v w p Q)

theorem wp_free' (v : Val) (p : Loc) (Q : Post) :
    himpl (hstar (hsingle p v) (Q .unit)) (wp (unary .free (.loc p)) Q) := by
  rintro s ⟨a, b, d, (rfl : a = single p v), qb, rfl⟩
  have allocated : indom (single p v) p := (indom_single_eq ..).mpr rfl
  apply Eval.free (indom_union_left allocated)
  rw [remove_union _ _ _ ((d p).resolve_left allocated), remove_single, union_empty_l]
  exact qb

theorem wp_free (v : Val) (p : Loc) (Q : Post) :
    himpl (hstar (hsingle p v) (hforall Q)) (wp (unary .free (.loc p)) Q) :=
  himpl_trans (hstar_mono (himpl_refl _) (fun _ all => all .unit)) (wp_free' v p Q)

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

end SLF.WPsem
