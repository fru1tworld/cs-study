import SoftwareFoundation.«06_SLF».ch09_WPgen

namespace SLF.WPsound

/-
(** * WPsound: Soundness of the Weakest Precondition Generator *)

* WPsound: 최약 사전 조건 생성기의 건전성

Set Implicit Arguments.
From SLF Require Import WPsem WPgen.
Import WPgenRec.

Implicit Types f : var.
Implicit Types b : bool.
Implicit Types v : val.
Implicit Types h : heap.
Implicit Types P : Prop.
Implicit Types H : hprop.
Implicit Types Q : val->hprop.

(* ################################################################# *)
(** * More Details *)

* 더 알아보기

(** This chapter develops the soundness proof for [wpgen]. The key theorem
    asserts that, for any term and and postcondition, [wpgen] (on an empty
    substitution context) yields a formula that entails [wp]. Formally:
    [wpgen nil t Q ==> wp t Q]. The present "more details" section contains the
    proof of this theorem. The "optional material" section details the proofs of
    two technical lemmas related to permutation of substitutions. This chapter
    may be safely skipped. *)

이 장에서는 [wpgen]의 건전성을 증명한다. 핵심 정리는 임의의 항과 사후 조건에 대해 빈 치환
문맥에서 [wpgen]이 생성한 공식이 [wp]를 함의한다는 것이다. 형식적으로는
[wpgen nil t Q ==> wp t Q]이다. '더 자세히' 절에서 이 정리를 증명한다. '선택 자료' 절에서는 치환
순서를 바꾸는 데 필요한 두 보조정리의 증명을 자세히 다룬다. 이 장은 건너뛰어도 된다.

(* ================================================================= *)
(** ** Definition of the Predicate [formula_sound] *)

** 술어 [formula_sound]의 정의

(** The soundness theorem that we aim to establish for [wpgen] is:

증명하려는 [wpgen]의 건전성 정리는 다음과 같다.

    Parameter wpgen_sound : forall E t Q,
      wpgen E t Q ==> wp (isubst E t) Q.
*)

(** Before entering into the details of the proof, let us reformulate the
    statement of the soundness theorem to make proof obligations and induction
    hypotheses easier to read. To that end, we introduce the predicate
    [formula_sound t F], read "F is a formula sound for t". It asserts that [F]
    is a weakest-precondition style formula that entails [wp t]. Formally: *)

증명에 들어가기 전에, 증명할 명제와 귀납 가정을 읽기 쉽게 건전성 정리를 다시 표현하자. 이를 위해
'[formula_sound t F]'라는 술어를 도입하고 'F는 t에 대해 건전한 공식이다'라고 읽는다. 이는 [F]가
[wp t]를 함의하는 최약 사전 조건 방식의 공식이라는 뜻이다. 형식적으로는 다음과 같다.


-/

open SLF.LibSepReference SLF.WPsem SLF.WPgen

def formulaSound (t : Trm) (F : Formula) := ∀ Q, himpl (F Q) (wp t Q)

theorem wpgen_val_sound (v : Val) : formulaSound (.val v) (wpgenVal v) := wp_val v

theorem wpgen_seq_sound {t u : Trm} {F G : Formula} (ht : formulaSound t F)
    (hu : formulaSound u G) : formulaSound (.seq t u) (wpgenSeq F G) :=
  fun Q h hh => .seq (ht _ h hh) (fun _ s hs => hu Q s hs)

theorem wpgen_let_sound {x : String} {t u : Trm} {F : Formula} {G : Val → Formula}
    (ht : formulaSound t F) (hu : ∀ v, formulaSound (subst x v u) (G v)) :
    formulaSound (.letIn x t u) (wpgenLet F G) :=
  fun Q h hh => .letIn (ht _ h hh) (fun v s hs => hu v Q s hs)

theorem wpgen_fail_sound (t : Trm) : formulaSound t wpgenFail :=
  fun _ _ hh => False.elim hh.1

/-
Definition formula_sound (t:trm) (F:formula) : Prop :=
  forall Q, F Q ==> wp t Q.

(** Using [formula_sound], the soundness theorem for [wpgen] is reformulated as
    follows.

[formula_sound]를 사용하면 [wpgen]의 건전성 정리를 다음처럼 쓸 수 있다.

    Parameter wpgen_sound : forall E t,
      formula_sound (isubst E t) (wpgen E t).
*)

(** The soundness theorem [wpgen_sound] is proved by induction on [t]. Each case
    of this inductive proof corresponds to a term construct. For each term
    construct, we need to exploit two lemmas. The first lemma, common to all
    term constructs, is called [mkstruct_sound], and is used to argue that the
    presence of [mkstruct] in the definition of [wpgen] is sound. The second
    lemma is specific to the term construct. For example, [wpgen_sound_seq] is
    of the form [formula_sound (trm_seq t1 t2) (wpgen_seq F1 F2)]. We next
    explain the details of how to state and prove [wpgen_sound_seq], then
    present the other auxiliary lemmas useful for completing the proof by
    induction of [wpgen_sound]. *)

건전성 정리 [wpgen_sound]는 [t]에 대한 귀납법으로 증명한다. 증명의 각 경우는 항을 만드는 구문
하나에 대응하며, 구문마다 두 보조정리가 필요하다. 첫째, 모든 구문에서 공통으로 쓰는
[mkstruct_sound]는 [wpgen]의 정의에 [mkstruct]를 넣어도 건전하다는 것을 보여 준다. 둘째
보조정리는 구문에 따라 달라진다. 예를 들어 [wpgen_sound_seq]의 명제는
[formula_sound (trm_seq t1 t2) (wpgen_seq F1 F2)] 꼴이다. 먼저 [wpgen_sound_seq]의 명제를 어떻게
세우고 증명하는지 살펴본 뒤, [wpgen_sound]의 귀납 증명을 마치는 데 필요한 나머지 보조정리를
소개한다.

(* ================================================================= *)
(** ** Soundness for the Case of Sequences *)

** 순차 실행의 건전성

(** Consider the soundness theorem [wpgen_sound] and let us specialize it to the
    particular case where [t] is of the form [trm_seq t1 t2]. The corresponding
    statement is: *)

건전성 정리 [wpgen_sound]에서 [t]가 [trm_seq t1 t2] 꼴인 경우만 보면 명제는 다음과 같다.

Parameter wpgen_sound_seq_1 : forall E t1 t2,
  formula_sound (isubst E (trm_seq t1 t2))
                (wpgen E (trm_seq t1 t2)).

(** Let us ignore [mkstruct] for a minute -- that is, pretend that [wpgen] is
    defined without [mkstruct]. Under this assumption, [wpgen E (trm_seq t1 t2)]
    evaluates to [wpgen_seq (wpgen E t1) (wpgen E t2)]. Besides, the expression
    [isubst E (trm_seq t1 t2)] evaluates to
    [trm_seq (isubst E t1) (isubst E t2)]. Therefore, the soundness statement to
    establish can be reformulated as: *)

잠시 [mkstruct]을 제쳐 두고 [wpgen]을 [mkstruct] 없이 정의했다고 하자. 이때
[wpgen E (trm_seq t1 t2)]는 [wpgen_seq (wpgen E t1) (wpgen E t2)]로 계산된다. 또한
[isubst E (trm_seq t1 t2)]은 [trm_seq (isubst E t1) (isubst E t2)]로 계산된다. 따라서 증명할
건전성 명제는 다음과 같다.

Parameter wpgen_sound_seq_2 : forall E t1 t2,
  formula_sound (trm_seq (isubst E t1) (isubst E t2))
                (wpgen_seq (wpgen E t1) (wpgen E t2)).

(** By induction hypothesis, we can assume that [wpgen E t1] is a sound formula
    for [isubst E t1], and likewise [wpgen E t2] is a sound formula for
    [isubst E t2]. Thus, what we actually will need to prove as part of the
    induction is: *)

귀납 가정에 따라 [wpgen E t1]이 [isubst E t1]에 대해 건전한 공식이고 [wpgen E t2]가
[isubst E t2]에 대해 건전한 공식이라고 가정할 수 있다. 따라서 귀납 단계에서 실제로 증명할 내용은
다음과 같다.

Parameter wpgen_sound_seq_3 : forall E t1 t2,
  formula_sound (isubst E t1) (wpgen E t1) ->
  formula_sound (isubst E t2) (wpgen E t2) ->
  formula_sound (trm_seq (isubst E t1) (isubst E t2))
                (wpgen_seq (wpgen E t1) (wpgen E t2)).

(** In the above statement, let us abstract [isubst E t1] as [t1'] and
    [wpgen t1] as [F1], and similarly [isubst E t2] as [t2'] and [wpgen t2] as
    [F2]. The statement reformulates as: *)

위 명제에서 [isubst E t1]은 [t1']로, [wpgen t1]은 [F1]으로 나타내자. 마찬가지로 [isubst E t2]는
[t2']로, [wpgen t2]는 [F2]로 나타내면 다음과 같다.

Lemma wpgen_seq_sound : forall t1' t2' F1 F2,
  formula_sound t1' F1 ->
  formula_sound t2' F2 ->
  formula_sound (trm_seq t1' t2') (wpgen_seq F1 F2).

(** This statement captures the essence of the correctness of the definition of
    [wpgen_seq]. Now let's prove it. *)

이 명제는 [wpgen_seq]의 정의가 올바르다는 뜻을 담고 있다. 이제 증명해 보자.

Proof using.
  introv S1 S2.
  (* Reveal the soundness statement *)

건전성 명제의 정의를 펼친다.
  unfolds formula_sound.
  (* Consider a postcondition [Q] *)

사후 조건 [Q]를 하나 잡는다.
  intros Q.
  (* Reveal [wpgen_seq F1 F2], which is defined as [F1 (fun v => F2 Q)]. *)

[F1 (fun v => F2 Q)]로 정의된 [wpgen_seq F1 F2]를 펼친다.
  unfolds wpgen_seq.
  (* By transitivity of entailment *)

함의의 추이성을 사용한다.
  applys himpl_trans.
  (* Apply the wp-style reasoning rule for sequences:
     [wp t1 (fun v => wp t2 Q) ==> wp (trm_seq t1 t2) Q]. *)

순차 실행에 대한 wp 추론 규칙 [wp t1 (fun v => wp t2 Q) ==> wp (trm_seq t1 t2) Q]를 적용한다.
  2:{ applys wp_seq. }
  (* Exploit the induction hypotheses to conclude *)

귀납 가정으로 증명을 마친다.
  { applys himpl_trans.
    { applys S1. }
    { applys wp_conseq. intros v. applys S2. } }
Qed.

(* ================================================================= *)
(** ** Soundness for the Other Term Constructs *)

** 나머지 항 구문의 건전성

(** Similarly, for every other language construct, we state and prove a lemma
    about [formula_sound]. The reader may skip over the proof details. What is
    most interesting here is the pattern followed by the statements. *)

다른 각 구문에 대해서도 같은 방식으로 [formula_sound]에 관한 보조정리를 기술하고 증명한다. 세부
증명은 건너뛰어도 된다. 각 명제가 따르는 공통 형태에 주목하자.

Lemma wpgen_val_sound : forall v,
  formula_sound (trm_val v) (wpgen_val v).
Proof using. intros. intros Q. unfolds wpgen_val. applys wp_val. Qed.

Lemma wpgen_let_sound : forall F1 F2of x t1 t2,
  formula_sound t1 F1 ->
  (forall v, formula_sound (subst x v t2) (F2of v)) ->
  formula_sound (trm_let x t1 t2) (wpgen_let F1 F2of).
Proof using.
  introv S1 S2. intros Q. unfolds wpgen_let. applys himpl_trans_r wp_let.
  applys himpl_trans S1. applys wp_conseq. intros v. applys S2.
Qed.


-/

theorem wpgen_if_sound {c t u : Trm} {F G : Formula} (ht : formulaSound t F)
    (hu : formulaSound u G) : formulaSound (.ite c t u) (wpgenIf c F G) := by
  rintro Q h ⟨b, hb⟩
  obtain ⟨rfl, hbranch⟩ := (hstar_pure_l _ _ _).mp hb
  apply Eval.ite b
  cases b with
  | false => exact hu Q h hbranch
  | true => exact ht Q h hbranch

theorem wpgen_app_sound (t : Trm) : formulaSound t (wpgenApp t) := by
  rintro Q h ⟨H, hh⟩
  obtain ⟨ht, hp⟩ := (hstar_pure_r _ _ _).mp hh
  exact ht h hp

theorem wpgen_fun_val_sound (x : String) (t : Trm) :
    formulaSound (.fn x t) (wpgenVal (.fn x t)) := wp_fun x t

theorem wpgen_fix_val_sound (f x : String) (t : Trm) :
    formulaSound (.fixpoint f x t) (wpgenVal (.fixpoint f x t)) := wp_fix f x t

/-
Lemma wpgen_if_sound : forall F1 F2 t0 t1 t2,
  formula_sound t1 F1 ->
  formula_sound t2 F2 ->
  formula_sound (trm_if t0 t1 t2) (wpgen_if t0 F1 F2).
Proof using.
  introv S1 S2. intros Q. unfold wpgen_if. xpull. intros b ->.
  applys himpl_trans_r wp_if. case_if. { applys S1. } { applys S2. }
Qed.

Lemma wpgen_app_sound : forall t,
  formula_sound t (wpgen_app t).
Proof using.
  intros t Q. unfold wpgen_app. xpull. intros H M. rewrite wp_equiv. apply M.
Qed.

Lemma wpgen_fail_sound : forall t,
  formula_sound t wpgen_fail.
Proof using. intros. intros Q. unfold wpgen_fail. xpull. Qed.

Lemma wpgen_fun_sound : forall x t1 Fof,
  (forall vx, formula_sound (subst x vx t1) (Fof vx)) ->
  formula_sound (trm_fun x t1) (wpgen_fun Fof).
Proof using.
  introv M. intros Q. unfolds wpgen_fun. applys himpl_hforall_l (val_fun x t1).
  xchange hwand_hpure_l.
  { intros. applys himpl_trans_r. { applys* wp_app_fun. } { applys* M. } }
  { applys wp_fun. }
Qed.

Lemma wpgen_fix_sound : forall f x t1 Fof,
  (forall vf vx, formula_sound (subst x vx (subst f vf t1)) (Fof vf vx)) ->
  formula_sound (trm_fix f x t1) (wpgen_fix Fof).
Proof using.
  introv M. intros Q. unfolds wpgen_fix.
  applys himpl_hforall_l (val_fix f x t1). xchange hwand_hpure_l.
  { intros. applys himpl_trans_r. { applys* wp_app_fix. } { applys* M. } }
  { applys wp_fix. }
Qed.

(** Additional lemmas establishing the soundness of a version of [wpgen] that
    does not recurse inside local function definitions. *)

지역 함수 정의 안으로 재귀 호출하지 않는 [wpgen]의 변형이 건전함을 보이는 보조정리들이다.

Lemma wpgen_fun_val_sound : forall x t,
  formula_sound (trm_fun x t) (wpgen_val (val_fun x t)).
Proof using. intros. intros Q. unfolds wpgen_val. applys wp_fun. Qed.

Lemma wpgen_fix_val_sound : forall f x t,
  formula_sound (trm_fix f x t) (wpgen_val (val_fix f x t)).
Proof using. intros. intros Q. unfolds wpgen_val. applys wp_fix. Qed.

(* ================================================================= *)
(** ** Soundness of the Predicate Transformer [mkstruct] *)

** 술어 변환기 [mkstruct]의 건전성

(** Above, we have ignored the existence of [mkstruct] at the head of
    formulae produced by [wpgen]. We next show that the insertion of [mkstruct]
    in formulae preserves their soundness. In other words, if the formula [F] is
    a valid weakest precondition for [t], then so is [mkstruct F].

앞에서는 [wpgen]이 생성한 공식의 맨 앞에 붙는 [mkstruct]을 고려하지 않았다. 이제 공식에
[mkstruct]을 넣어도 건전성이 보존됨을 보인다. 즉 공식 [F]가 [t]에 대해 유효한 최약 사전 조건이면
[mkstruct F]도 그렇다.

    Lemma mkstruct_sound : forall t F,
      formula_sound t F ->
      formula_sound t (mkstruct F).

    In order to prove this result, we first need to show that [mkstruct] is a
    predicate transformer that does not affect the meaning of any formula of the
    form [wp t]. Intuitively, [mkstruct] adds support for applying structural
    rules of Separation Logic; but a formula [wp t] _inherently_ satisfies all
    the structural rules; hence wrapping [wp t] inside a call to [mkstruct] does
    not increase (nor decrease) its expressive power. *)

이를 증명하려면 우선 술어 변환기 [mkstruct]이 [wp t] 꼴인 공식의 의미를 바꾸지 않음을 보여야
한다. [mkstruct]은 분리 논리의 구조 규칙을 적용할 수 있게 하지만 [wp t]는 본래 모든 구조 규칙을
만족한다. 따라서 [wp t]를 [mkstruct]으로 감싸도 표현력은 그대로다.

Lemma mkstruct_wp : forall t,
  mkstruct (wp t) = (wp t).
Proof using.
  intros. applys fun_ext_1. intros Q. applys himpl_antisym.
  { unfold mkstruct. xpull. intros H Q' M. applys wp_conseq_frame M. xsimpl. }
  { applys mkstruct_erase. }
Qed.

(** We are now ready to prove the desired result [mkstruct_sound]. *)

이제 원하는 결과 [mkstruct_sound]를 증명할 수 있다.

Lemma mkstruct_sound : forall t F,
  formula_sound t F ->
  formula_sound t (mkstruct F).
Proof using.
  introv M. unfolds formula_sound. intros Q.
  rewrite <- mkstruct_wp. applys mkstruct_monotone. applys M.
Qed.

(** Another, lower-level proof for the same result reveals the definition of
    [mkstruct] and exploits the consequence-frame rule for [wp]. *)

같은 결과를 더 직접 증명하려면 [mkstruct]의 정의를 펼치고 [wp]의 귀결·프레임 규칙을 이용한다.

Lemma mkstruct_sound' : forall t F,
  formula_sound t F ->
  formula_sound t (mkstruct F).
Proof using.
  introv M. unfolds formula_sound.
  (* Consider a postcondition [Q] *)

사후 조건 [Q]를 하나 잡는다.
  intros Q.
  (* Reveal the definition of [mkstruct] *)

[mkstruct]의 정의를 펼친다.
  unfolds mkstruct.
  (* Extract the [Q'] quantified in the definition of [mkstruct] *)

[mkstruct]의 정의에서 한정한 [Q']를 추출한다.
  xsimpl. intros Q'.
  (* Exploit the assumption on [forall Q, F Q ==> wp t Q] *)

[forall Q, F Q ==> wp t Q]에 대한 가정을 이용한다.
  xchange (M Q').
  (* Conclude using the structural rules for [wp]. *)

[wp]의 구조 규칙으로 마무리한다.
  applys wp_ramified.
Qed.

(** Another interesting property of [mkstruct] is its idempotence property, that
    is, it is such that [mkstruct (mkstruct F) = mkstruct F]. Idempotence
    asserts that applying the predicate [mkstruct] more than once does not
    provide more expressiveness than applying it just once.

[mkstruct]의 또 다른 성질은 멱등성, 즉 [mkstruct (mkstruct F) = mkstruct F]이다. 멱등성은
[mkstruct]을 여러 번 적용해도 한 번 적용했을 때와 표현력이 같다는 뜻이다.

    Intuitively, idempotence reflects in particular the fact that two nested
    applications of the rule of consequence can always be combined into a single
    application of that rule (due to the transitivity of entailment); and that,
    similarly, two nested applications of the frame rule can always be combined
    into a single application of that rule (framing on [H1] then framing on [H2]
    is equivalent to framing on [H1 \* H2]). *)

귀결 규칙을 두 번 연이어 적용해도 함의의 추이성 덕분에 한 번의 적용으로 합칠 수 있다. 프레임
규칙도 마찬가지다. [H1]을 프레임으로 추가한 뒤 [H2]를 더하는 것은 [H1 \* H2]를 한 번에 추가하는
것과 같다. 멱등성은 이런 사실을 반영한다.

(** **** Exercise: 3 stars, standard, especially useful (mkstruct_idempotent)

**** 연습문제: 별 3개, 표준, 특히 유용 (mkstruct_idempotent)

    Complete the proof of the idempotence of [mkstruct]. Hint: leverage [xpull]
    and [xsimpl]. *)

[mkstruct]의 멱등성 증명을 완성하라. 힌트: [xpull]과 [xsimpl]을 이용하라.

Lemma mkstruct_idempotent : forall F,
  mkstruct (mkstruct F) = mkstruct F.
Proof using.
  intros. apply fun_ext_1. intros Q. applys himpl_antisym.
  (* FILL IN HERE *) Admitted.

(** [] *)

(* ================================================================= *)
(** ** Lemmas Capturing Properties of Iterated Substitutions *)

** 반복 치환의 성질에 관한 보조정리

(** In the soundness proof for [wpgen], we need to exploit two basic properties
    of the iterated substitution function [isubst]. The first property asserts
    that the substitution for the empty context is the identity. This result is
    useful to beautify the final statement of the soundness theorem. *)

[wpgen]의 건전성 증명에는 반복 치환 함수 [isubst]의 기본 성질 두 가지가 필요하다. 첫째, 빈
문맥에 대한 치환은 항등 함수다. 이 성질을 사용하면 최종 건전성 정리를 간결하게 쓸 수 있다.

Parameter isubst_nil : forall t,
  isubst nil t = t.

(** The second property asserts that the substitution for a context [(x,v)::E]
    is the same as the substitution for the context [rem x E] followed with the
    substitution of [subst x v]. This second property is needed to handle the
    case of let-bindings. *)

둘째, 문맥 [(x,v)::E]에 대한 치환은 [rem x E]에 대해 치환한 뒤 [subst x v]를 적용하는 것과 같다.
let 바인딩의 경우를 다룰 때 이 성질이 필요하다.

Parameter isubst_rem : forall x v E t,
  isubst ((x,v)::E) t = subst x v (isubst (rem x E) t).

(** The proofs for these two lemmas is fairly technical and of limited interest
    for the course. They can be found in the "optional material" near the end of
    this chapter. *)

두 보조정리의 증명에는 이 수업의 주제와 거리가 있는 기술적인 내용이 많다. 증명은 장 끝의 '선택
자료'에 있다.

(* ================================================================= *)
(** ** Main Induction for the Soundness Proof of [wpgen] *)

** [wpgen]의 건전성 증명을 위한 귀납법

(** At last, we are ready to establish the soundness of [wpgen E t]. As
    previously announced, the proof is by structural induction on [t]. For each
    term construct, the proof has two steps:

이제 [wpgen E t]의 건전성을 증명할 수 있다. 앞서 예고한 대로 [t]에 대한 구조적 귀납법을
사용한다. 각 구문의 증명은 두 단계로 이루어진다.

    - first, invoke the lemma [mkstruct_sound] to justify soundness
      of the leading [mkstruct] produced by [wpgen],

- 먼저 [wpgen]이 생성한 맨 앞의 [mkstruct]이 건전함을 보조정리 [mkstruct_sound]로 정당화한다.
    - second, invoke the the soundness lemma specific to that term
      construct, e.g. [wpgen_seq_sound] for sequences. *)

- 이어서 그 구문에 해당하는 건전성 보조정리를 사용한다. 예를 들어 순차 실행에는
[wpgen_seq_sound]를 쓴다.

Lemma wpgen_sound_induct : forall E t,
  formula_sound (isubst E t) (wpgen E t).
Proof using.
  intros. gen E. induction t; intros; simpl;
   applys mkstruct_sound. (* common to all cases *)

모든 경우에 공통이다.
  { applys wpgen_val_sound. }
  { rename v into x. unfold wpgen_var. case_eq (lookup x E).
    { intros v EQ. applys wpgen_val_sound. }
    { intros N. applys wpgen_fail_sound. } }
  { applys wpgen_fun_sound.
     { intros vx. rewrite <- isubst_rem. applys IHt. } }
  { introv IH. applys wpgen_fix_sound IH.
    { intros vf vx. rewrite <- isubst_rem_2. applys IHt. } }
  { applys wpgen_app_sound. }
  { applys wpgen_seq_sound. { applys IHt1. } { applys IHt2. } }
  { rename v into x. applys wpgen_let_sound.
    { applys IHt1. }
    { intros v. rewrite <- isubst_rem. applys IHt2. } }
  { applys wpgen_if_sound. { applys IHt2. } { applys IHt3. } }
Qed.

(* ================================================================= *)
(** ** Statement of Soundness of [wpgen] for Closed Terms *)

** 닫힌 항에 대한 [wpgen]의 건전성 명제

(** For a closed term [t], the context [E] is instantiated as [nil], and
    [isubst nil t] simplifies to [t]. We derive the main soundness statement for
    [wpgen]. *)

닫힌 항 [t]에서는 문맥 [E]를 [nil]로 놓는다. 이때 [isubst nil t]는 [t]로 단순화되어 [wpgen]의
핵심 건전성 명제를 얻는다.

Lemma wpgen_sound : forall t Q,
  wpgen nil t Q ==> wp t Q.
Proof using.
  introv M. lets N: (wpgen_sound nil t). rewrite isubst_nil in N. applys* N.
Qed.

(** The lemma [triple_of_wpgen] triggers the initial evaluation of [wpgen] for a
    given program [t] that appears in a triple. *)

보조정리 [triple_of_wpgen]은 트리플 안에 주어진 프로그램 [t]에 대해 [wpgen]의 첫 계산을
시작한다.


-/

theorem triple_of_sound_formula {t : Trm} {F : Formula} {Q : Post} {H : Hprop}
    (sound : formulaSound t F) (h : himpl H (F Q)) : triple t H Q :=
  fun s hs => sound Q s (h s hs)

/-
Lemma triple_of_wpgen : forall t H Q,
  H ==> wpgen nil t Q ->
  triple t H Q.
Proof using.
  introv M. rewrite <- wp_equiv. xchange M. applys wpgen_sound.
Qed.

(** The lemma [triple_app_fun_from_wpgen] is at the core of the implementation
    of the tactic [xwp]. It is a specialized version of triple_of_wpgen]
    specialized for establishing a triple for a function application. In
    essence, this lemma is a reformulation of the rule [triple_app_fun], but
    triggering an evaluation of [wpgen] for the body of the function. *)

보조정리 [triple_app_fun_from_wpgen]은 전술 [xwp]의 구현에서 핵심 역할을 한다. triple_of_wpgen을
함수 적용의 트리플에 맞춰 특수화한 것이다. 기본적으로 [triple_app_fun] 규칙을 다시 표현하되,
함수 본문에 대해 [wpgen]의 계산을 시작한다.

Lemma triple_app_fun_from_wpgen : forall v1 v2 x t1 H Q,
  v1 = val_fun x t1 ->
  H ==> wpgen ((x,v2)::nil) t1 Q ->
  triple (trm_app v1 v2) H Q.
Proof using.
  introv M1 M2. applys triple_app_fun M1.
  asserts_rewrite (subst x v2 t1 = isubst ((x,v2)::nil) t1).
  { rewrite isubst_rem. rewrite* isubst_nil. }
  rewrite <- wp_equiv. xchange M2. applys wpgen_sound_induct.
Qed.

(** The lemma [triple_app_fix_from_wpgen] is similar but handles recursive
    functions. *)

보조정리 [triple_app_fix_from_wpgen]도 비슷한 역할을 하며 재귀 함수를 다룬다.

Lemma triple_app_fix_from_wpgen : forall v1 v2 f x t1 H Q,
  v1 = val_fix f x t1 ->
  H ==> wpgen ((f,v1)::(x,v2)::nil) t1 Q ->
  triple (trm_app v1 v2) H Q.
Proof using.
  introv M1 M2. applys triple_app_fix M1.
  asserts_rewrite (subst x v2 (subst f v1 t1)
                 = isubst ((f,v1)::(x,v2)::nil) t1).
  { rewrite isubst_rem_2. rewrite* isubst_nil. }
  rewrite <- wp_equiv. xchange M2. applys wpgen_sound_induct.
Qed.

(* ################################################################# *)
(** * Optional Material *)

* 선택 학습

(* ================================================================= *)
(** ** Proofs of Properties of Iterated Substitution *)

** 반복 치환의 성질 증명

Module IsubstProp.

Open Scope liblist_scope.

Implicit Types E : ctx.

(** Recall that [isubst E t] denotes the multi-substitution in the term [t] of
    all bindings form the association list [E]. The soundness proof for [wpgen]
    and the proof of its corollary [triple_app_fun_from_wpgen] rely on two key
    properties of iterated substitutions, captured by the lemmas called
    [isubst_nil] and [isubst_rem], which we state and prove next.

[isubst E t]는 연관 리스트 [E]의 모든 바인딩을 항 [t]에 다중 치환한 것이다. [wpgen]의 건전성
증명과 그 따름정리 [triple_app_fun_from_wpgen]의 증명에는 반복 치환의 두 가지 성질이 필요하다.
이 성질을 나타내는 보조정리 [isubst_nil]과 [isubst_rem]을 기술하고 증명하자.

    isubst nil t = t

    subst x v (isubst (rem x E) t) = isubst ((x,v)::E) t
*)

(** The first lemma is straightforward by induction. The TLC tactic [fequals] is
    an enhanced variant of Rocq's tactic [f_equal]. *)

첫 번째 보조정리는 귀납법으로 쉽게 증명할 수 있다. TLC 전술 [fequals]는 Rocq 전술 [f_equal]을
확장한 것이다.

Lemma isubst_nil : forall t,
  isubst nil t = t.
Proof using.
  intros t. induction t; simpl; fequals.
Qed.

(** The second lemma is much more involved to prove. We introduce the notion of
    "two equivalent contexts" [E1] and [E2], and argue that substitution for two
    equivalent contexts yields the same result. We then introduce the notion of
    "contexts with disjoint domains", and argue that if [E1] and [E2] are
    disjoint then [isubst (E1 ++ E2) t = isubst E1 (isubst E2 t)].

두 번째 보조정리의 증명은 더 복잡하다. 먼저 두 문맥 [E1]과 [E2]의 동치를 정의하고 동치인
문맥으로 치환하면 결과가 같음을 보인다. 이어서 정의역이 서로소인 문맥을 정의하고 [E1]과 [E2]가
서로소이면 [isubst (E1 ++ E2) t = isubst E1 (isubst E2 t)]임을 보인다.

Before we start, we describe the tactic [case_var], which helps with the
case_analyses on variable equalities, and we prove an auxiliary lemma that
describes the result of a lookup on a context from which a binding has been
removed. It is defined in the file [LibSepVar.v] as:

먼저 변수 등식의 경우를 나누는 전술 [case_var]를 살펴보고, 바인딩을 제거한 문맥에서 조회한
결과를 나타내는 보조정리를 증명한다. 이 전술은 파일 [LibSepVar.v]에 다음과 같이 정의되어 있다.

    Tactic Notation "case_var" :=
      repeat rewrite var_eq_spec in *; repeat case_if.

    The tactic [case_var*] is a shorthand for [case_var] followed with
    automation (essentially, [eauto]). *)

[case_var*]는 [case_var]를 호출한 뒤 자동화 전술(주로 [eauto])을 적용하는 축약형이다.

(** A key auxiliary lemma relates [subst] and [isubst]. *)

[subst]와 [isubst]의 관계를 나타내는 핵심 보조정리다.

Lemma subst_eq_isubst_one : forall x v t,
  subst x v t = isubst ((x,v)::nil) t.
Proof using.
  intros. induction t; simpl.
  { fequals. }
  { case_var*. }
  { fequals. case_var*. { rewrite* isubst_nil. } }
  { fequals. case_var; try case_var; simpl; try case_var;
              try rewrite isubst_nil; auto. }
  { fequals*. }
  { fequals*. }
  { fequals*. case_var*. { rewrite* isubst_nil. } }
  { fequals*. }
Qed.

(** A lemma about the lookup in a removal. *)

바인딩을 삭제한 문맥에서의 조회에 관한 보조정리다.

Lemma lookup_rem : forall x y E,
  lookup x (rem y E) = if var_eq x y then None else lookup x E.
Proof using.
  intros. induction E as [|(z,v) E'].
  { simpl. case_var*. }
  { simpl. case_var*; simpl; case_var*. }
Qed.

(** A lemma about the removal over an append. *)

두 문맥을 이은 뒤 바인딩을 삭제하는 연산에 관한 보조정리다.

Lemma rem_app : forall x E1 E2,
  rem x (E1 ++ E2) = rem x E1 ++ rem x E2.
Proof using.
  intros. induction E1 as [|(y,w) E1']; rew_list; simpl. { auto. }
  { case_var*. { rew_list. fequals. } }
Qed.

(** The definition of equivalent contexts. *)

동치인 문맥을 정의한다.

Definition ctx_equiv E1 E2 :=
  forall x, lookup x E1 = lookup x E2.

(** The fact that removal preserves equivalence. *)

바인딩을 삭제해도 동치는 보존된다.

Lemma ctx_equiv_rem : forall x E1 E2,
  ctx_equiv E1 E2 ->
  ctx_equiv (rem x E1) (rem x E2).
Proof using.
  introv M. unfolds ctx_equiv. intros y.
  do 2 rewrite lookup_rem. case_var*.
Qed.

(** The fact that substitution for equivalent contexts yields equal results. *)

동치인 문맥으로 치환하면 결과가 같다.

Lemma isubst_ctx_equiv : forall t E1 E2,
  ctx_equiv E1 E2 ->
  isubst E1 t = isubst E2 t.
Proof using.
  hint ctx_equiv_rem.
  intros t. induction t; introv EQ; simpl; fequals*.
  { rewrite EQ. auto. }
Qed.

(** The definition of disjoint contexts. *)

서로소인 문맥을 정의한다.

Definition ctx_disjoint E1 E2 :=
  forall x v1 v2, lookup x E1 = Some v1 -> lookup x E2 = Some v2 -> False.

(** Removal preserves disjointness. *)

바인딩을 삭제해도 서로소 관계는 보존된다.

Lemma ctx_disjoint_rem : forall x E1 E2,
  ctx_disjoint E1 E2 ->
  ctx_disjoint (rem x E1) (rem x E2).
Proof using.
  introv D. intros y v1 v2 K1 K2. rewrite lookup_rem in *.
  case_var. applys* D K1 K2.
Qed.

(** Lookup in the concatenation of two disjoint contexts [E1] and [E2] is
    equivalent to a lookup in [E1] if it succeeds, or a lookup in [E2]
    otherwise. *)

정의역이 서로소인 문맥 [E1]과 [E2]을 이은 뒤 조회하는 것은 먼저 [E1]에서 조회하고, 실패하면 [E2]에서
조회하는 것과 같다.

Lemma lookup_app : forall x E1 E2,
  lookup x (E1 ++ E2) = match lookup x E1 with
                        | None => lookup x E2
                        | Some v => Some v
                        end.
Proof using.
  introv. induction E1 as [|(y,w) E1']; rew_list; simpl; intros.
  { auto. }
  { case_var*. }
Qed.

(** The key induction shows that [isubst] distributes over context
    concatenation. *)

핵심 귀납 증명에서는 문맥 연결에 대해 [isubst]이 분배됨을 보인다.

Lemma isubst_app : forall t E1 E2,
  isubst (E1 ++ E2) t = isubst E2 (isubst E1 t).
Proof using.
  hint ctx_disjoint_rem.
  intros t. induction t; simpl; intros.
  { fequals. }
  { rename v into x. rewrite* lookup_app.
    case_eq (lookup x E1); introv K1; case_eq (lookup x E2); introv K2; auto.
    { simpl. rewrite* K2. }
    { simpl. rewrite* K2. } }
  { fequals. rewrite* rem_app. }
  { fequals. do 2 rewrite* rem_app. }
  { fequals*. }
  { fequals*. }
  { fequals*. { rewrite* rem_app. } }
  { fequals*. }
Qed.

(** The next lemma asserts that the concatenation order is irrelevant in a
    substitution if the contexts have disjoint domains. *)

다음 보조정리는 두 문맥의 정의역이 서로소라면 어느 쪽을 먼저 이어 붙여도 치환 결과가 같다는
뜻이다.

Lemma isubst_app_swap : forall t E1 E2,
  ctx_disjoint E1 E2 ->
  isubst (E1 ++ E2) t = isubst (E2 ++ E1) t.
Proof using.
  introv D. applys isubst_ctx_equiv. applys* ctx_disjoint_equiv_app.
Qed.

(** At last, we derive the desired property of [isubst]. *)

이제 원하는 [isubst]의 성질을 얻는다.

Lemma isubst_rem : forall x v E t,
  isubst ((x, v)::E) t = subst x v (isubst (rem x E) t).
Proof using.
  intros. rewrite subst_eq_isubst_one. rewrite <- isubst_app.
  rewrite isubst_app_swap.
  { applys isubst_ctx_equiv. intros y. rew_list. simpl. case_var*.
    { rewrite lookup_rem. case_var*. } }
  { intros y v1 v2 K1 K2. simpls. case_var.
    { subst. rewrite lookup_rem in K1. case_var*. } }
Qed.

(** We also prove the variant lemma which is useful for handling recursive
    functions in the soundness proof for [wpgen]. *)

[wpgen]의 건전성 증명 중 재귀 함수를 다룰 때 쓸 수 있는 변형도 증명한다.

Lemma isubst_rem_2 : forall f x vf vx E t,
    isubst ((f,vf)::(x,vx)::E) t
  = subst x vx (subst f vf (isubst (rem x (rem f E)) t)).
Proof using.
  intros. do 2 rewrite subst_eq_isubst_one. do 2 rewrite <- isubst_app.
  rewrite isubst_app_swap.
  { applys isubst_ctx_equiv. intros y. rew_list. simpl.
    do 2 rewrite lookup_rem. case_var*. }
  { intros y v1 v2 K1 K2. rew_listx in *. simpls.
    do 2 rewrite lookup_rem in K1. case_var. }
Qed.

End IsubstProp.

(* 2026-08-24 10:09 *)

-/

open SLF.Wand SLF.LibSepFmap

/- 프레임 힙에서 얻은 wand를 본체가 돌려준 힙에 적용한다. -/
theorem mkstruct_sound {t : Trm} {F : Formula} (sound : formulaSound t F) :
    formulaSound t (mkstruct F) := by
  rintro Q h ⟨R, hs⟩
  have cancel : qimpl (fun v => hstar (R v) (qwand R Q)) Q :=
    qwand_equiv.mp (himpl_refl (qwand R Q))
  exact wp_conseq_frame (t := t) cancel h (hstar_mono (sound R) (himpl_refl _) h hs)

theorem wpgen_fun_sound (x : String) (t : Trm) (F : Val → Formula)
    (body : ∀ v, formulaSound (subst x v t) (F v)) : formulaSound (.fn x t) (wpgenFun F) := by
  intro Q h hh
  apply Eval.fn
  have call : ∀ v R, himpl (F v R) (wp (.app (.val (.fn x t)) (.val v)) R) :=
    fun v R => himpl_trans (body v R) (wp_app_fun x v t R)
  simpa only [union_empty_l] using (hh (.fn x t) empty (empty_disjoint h) ⟨call, rfl⟩)

theorem wpgen_fix_sound (f x : String) (t : Trm) (F : Val → Val → Formula)
    (body : ∀ vf v, formulaSound (subst x v (subst f vf t)) (F vf v)) :
    formulaSound (.fixpoint f x t) (wpgenFix F) := by
  intro Q h hh
  apply Eval.fixpoint
  have call : ∀ v R, himpl (F (.fixpoint f x t) v R)
      (wp (.app (.val (.fixpoint f x t)) (.val v)) R) :=
    fun v R => himpl_trans (body (.fixpoint f x t) v R) (wp_app_fix f x v t R)
  simpa only [union_empty_l] using (hh (.fixpoint f x t) empty (empty_disjoint h) ⟨call, rfl⟩)

theorem wpgen_sound_induct (e : Ctx) (t : Trm) : formulaSound (isubst e t) (wpgen e t) := by
  induction t using term_induction generalizing e with
  | valCase v => exact mkstruct_sound (wpgen_val_sound v)
  | varCase x =>
    cases h : lookup x e with
    | none => simpa [wpgen, isubst, wpgenVar, h] using mkstruct_sound (wpgen_fail_sound (.var x))
    | some v => simpa [wpgen, isubst, wpgenVar, h] using mkstruct_sound (wpgen_val_sound v)
  | funCase x t ih =>
    apply mkstruct_sound
    apply wpgen_fun_sound
    intro v
    rw [← isubst_rem]
    exact ih _
  | fixCase f x t ih =>
    apply mkstruct_sound
    apply wpgen_fix_sound
    intro vf v
    rw [← isubst_rem_2]
    exact ih _
  | appCase t u _ _ => exact mkstruct_sound (wpgen_app_sound _)
  | seqCase t u ih jh => exact mkstruct_sound (wpgen_seq_sound (ih e) (jh e))
  | letCase x t u ih jh =>
    apply mkstruct_sound
    apply wpgen_let_sound (ih e)
    intro v
    rw [← isubst_rem]
    exact jh _
  | ifCase c t u _ ih jh => exact mkstruct_sound (wpgen_if_sound (ih e) (jh e))

theorem wpgen_sound (t : Trm) (Q : Post) : himpl (wpgen [] t Q) (wp t Q) := by
  simpa only [isubst_nil] using wpgen_sound_induct [] t Q

theorem triple_of_wpgen {t : Trm} {H : Hprop} {Q : Post} (pre : himpl H (wpgen [] t Q)) :
    triple t H Q := himpl_trans pre (wpgen_sound t Q)

theorem triple_app_fun_from_wpgen {x : String} {v : Val} {t : Trm} {H : Hprop} {Q : Post}
    (pre : himpl H (wpgen [(x,v)] t Q)) : triple (.app (.val (.fn x t)) (.val v)) H Q := by
  intro h hp
  apply Eval.appFn
  rw [subst_eq_isubst_one]
  exact wpgen_sound_induct _ t Q h (pre h hp)

theorem triple_app_fix_from_wpgen {f x : String} {v : Val} {t : Trm} {H : Hprop} {Q : Post}
    (pre : himpl H (wpgen [(f,.fixpoint f x t),(x,v)] t Q)) :
    triple (.app (.val (.fixpoint f x t)) (.val v)) H Q := by
  intro h hp
  apply Eval.appFix
  have run := wpgen_sound_induct [(f, .fixpoint f x t), (x,v)] t Q h (pre h hp)
  simpa only [wp, isubst_rem_2, rem, isubst_nil] using run

theorem mkstruct_wp (t : Trm) : mkstruct (wp t) = wp t := by
  funext Q
  exact himpl_antisymm (mkstruct_sound (t := t) (F := wp t) (fun _ => himpl_refl _) Q)
    (mkstruct_erase _ Q)

theorem mkstruct_sound' {t : Trm} {F : Formula} (sound : formulaSound t F) :
    formulaSound t (mkstruct F) := by
  intro Q
  rw [← mkstruct_wp t]
  exact mkstruct_monotone sound Q

theorem mkstruct_idempotent (F : Formula) : mkstruct (mkstruct F) = mkstruct F := by
  sorry

end SLF.WPsound
