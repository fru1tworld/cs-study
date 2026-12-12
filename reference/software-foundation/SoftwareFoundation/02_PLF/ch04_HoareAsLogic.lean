import SoftwareFoundation.«02_PLF».ch02_Hoare

namespace PLF.HoareAsLogic

-- (** * HoareAsLogic: Hoare Logic as a Logic *)
-- * HoareAsLogic: 하나의 논리 체계로 본 호어 논리
--
-- (** The presentation of Hoare logic in chapter [Hoare] could be
--     described as "model-theoretic": the proof rules for each of the
--     constructors were presented as _theorems_ about the evaluation
--     behavior of programs, and proofs of program correctness (validity
--     of Hoare triples) were constructed by combining these theorems
--     directly in Rocq.
-- [Hoare] 장에서 호어 논리를 설명한 방식은 ‘모형론적’이라고 할 수 있다. 각 명령 생성자에 대응하는
-- 증명 규칙을 프로그램의 실행 동작에 관한 _정리_로 제시했고, Rocq에서 그 정리들을 직접 조합해
-- 프로그램의 정확성, 즉 호어 삼중항의 타당성을 증명했다.
--
--     Another way of presenting Hoare logic is to define a completely
--     separate proof system -- a set of axioms and inference rules that
--     talk about commands, Hoare triples, etc. -- and then say that a
--     proof of a Hoare triple is a valid derivation in _that_ logic.  We
--     can do this by giving an inductive definition of _valid
--     derivations_ in this new logic.
-- 호어 논리를 설명하는 또 다른 방법은 명령과 호어 삼중항을 다루는 공리와 추론 규칙으로 별도의 증명
-- 체계를 만드는 것이다. 이때 호어 삼중항의 증명이란 _그 논리 체계 안에서_ 규칙에 맞게 구성한
-- 유도를 뜻한다. 새 체계에서 어떤 것이 _올바른 유도_인지 귀납적으로 정의하면 이 방법을 형식화할 수
-- 있다.
--
--     This chapter is optional.  Before reading it, you'll want to read
--     the [ProofObjects] chapter in _Logical
--     Foundations_ (_Software Foundations_, volume 1). *)
-- 이 장은 선택 사항이다. 읽기 전에 _Software Foundations_ 1권인 _Logical Foundations_의
-- [ProofObjects] 장을 먼저 읽어 두면 좋다.
--
-- Set Warnings "-deprecated-hint-without-locality,-deprecated-hint-without-locality,-parsing".
-- From PLF Require Import Maps.
-- From PLF Require Import Hoare.
--
-- Hint Constructors ceval : core.
--
-- (* ################################################################# *)
-- (** * Hoare Logic and Model Theory *)
-- * 호어 논리와 모형론
--
-- (** In [Hoare] we introduced Hoare triples, which contain a
--     precondition, command, and postcondition.  For example (and for
--     the moment deliberately avoiding the notation we previously
--     introduced),
-- [Hoare]에서 소개한 호어 삼중항은 사전조건, 명령, 사후조건으로 이루어진다. 앞에서 도입한 표기법을
-- 잠시 쓰지 않고 예를 들어 보자.
--
--       Pre:  X = 0
--       Com:  X := X + 1
--       Post: X = 1
--
--     is a Hoare triple, as is
-- 위 예가 호어 삼중항인 것처럼 아래 예도 호어 삼중항이다.
--
--       Pre:  X = 0
--       Com:  skip
--       Post: X = 1
--
--     But there's an important difference between those two triples: the
--     former expresses a truth about how Imp programs execute, whereas
--     the latter does not.
-- 두 삼중항 사이에는 중요한 차이가 있다. 첫 번째는 Imp 프로그램의 실행에 관해 참인 사실을
-- 표현하지만 두 번째는 그렇지 않다.
--
--     To capture that difference, we introduced a definition
--     [valid_hoare_triple] that described when a triple expresses such a
--     truth.  Let's repeat that definition, but this time we'll call it
--     [valid]: *)
-- 앞에서는 이 차이를 나타내기 위해 삼중항이 언제 참인 사실을 표현하는지 [valid_hoare_triple]로
-- 정의했다. 여기서 같은 정의를 다시 쓰되 이름을 [valid]로 줄이자.
--
-- Definition valid (P : Assertion) (c : com) (Q : Assertion) : Prop :=
--   forall st st',
--      st =[ c ]=> st'  ->
--      P st  ->
--      Q st'.

abbrev Valid := ValidHoareTriple

--
-- (** This notion of _validity_ is based on the underlying model of how
--     Imp programs execute.  That model itself is based on states.  So,
-- 이렇게 정의한 _타당성_은 Imp 프로그램이 어떻게 실행되는지를 나타내는 모형을 기준으로 한다. 그
-- 모형의 바탕은 상태다. 이를테면 다음 삼중항을 보자.
--
--       Pre:  X = 0
--       Com:  X := X + 1
--       Post: X = 1
--
--     is _valid_, because starting from any state in which [X] is [0],
--     and executing [X := X + 1], we are guaranteed to reach a state in
--     which [X] is [1]. But,
-- 이 삼중항은 _타당하다_. [X]가 [0]인 어느 상태에서 시작하든 [X := X + 1]을 실행하면 [X]가 [1]인
-- 상태에 도달하기 때문이다. 반면 다음 삼중항을 보자.
--
--       Pre:  X = 0
--       Com:  skip
--       Post: X = 1
--
--     is _invalid_, because starting from any state in which [X] is [0],
--     we are guaranteed not to change the state, so [X] cannot be [1].
-- 이 삼중항은 _타당하지 않다_. [X]가 [0]인 어떤 상태에서 시작해도 명령 실행 후의 상태는
-- 그대로이므로 [X]가 [1]이 될 수 없다.
-- *)
--
-- (** So far, we have punned between the syntax of a Hoare triple,
--     written [{{P}} c {{Q}}], and its validity, as expressed by
--     [valid].  In essence, we have said that the semantic meaning of
--     that syntax is the proposition returned by [valid].  This way of
--     giving semantic meaning to something syntactic is part of the
--     branch of mathematical logic known as _model theory_.  *)
-- 지금까지는 [{{P}} c {{Q}}]라는 호어 삼중항의 구문과 [valid]가 표현하는 그 삼중항의 타당성을 따로
-- 구분하지 않고 썼다. 사실상 [valid]가 돌려주는 명제가 그 구문의 의미라고 정한 셈이다. 구문에 이런
-- 방식으로 의미를 부여하는 일은 수리논리학의 한 분야인 _모형론_에 속한다.
--
-- (** Our approach to Hoare logic through model theory led us to
--     state proof rules in terms of that same state-based model, and to
--     prove program correctness in it, too.  But there is another
--     approach, which is arguably more common in Hoare logic. We turn to
--     it, next.  *)
-- 호어 논리를 모형론적으로 접근했기 때문에 증명 규칙도 상태에 기반한 같은 모형으로 표현했고
-- 프로그램의 정확성도 그 안에서 증명했다. 호어 논리를 다루는 방법 중에는 이보다 더 흔하다고 할
-- 만한 접근법도 있다. 이제 그 방법을 살펴보자.
--
-- (* ################################################################# *)
-- (** * Hoare Logic and Proof Theory *)
-- * 호어 논리와 증명론
--
-- (** Instead of using states and evaluation as the basis for reasoning,
--     let's take the proof rules from [Hoare] as the basis.  Those
--     proof rules give us a set of axioms and inference rules that
--     constitute a logic in their own right.  We repeat them here: *)
-- 이번에는 상태와 평가 대신 [Hoare]의 증명 규칙을 추론의 출발점으로 삼자. 이 규칙들이 제시하는
-- 공리와 추론 규칙만으로도 하나의 논리 체계가 된다. 그 규칙들을 다시 적으면 다음과 같다.
--
-- (**
--
--              ----------------  (hoare_skip)
--              {{P}} skip {{P}}
--
--              ----------------------------- (hoare_asgn)
--              {{Q [X |-> a]}} X := a {{Q}}
--
--                {{P}} c1 {{Q}}
--                {{Q}} c2 {{R}}
--               ------------------  (hoare_seq)
--               {{P}} c1; c2 {{R}}
--
--               {{P /\   b}} c1 {{Q}}
--               {{P /\ ~ b}} c2 {{Q}}
--       ------------------------------------  (hoare_if)
--       {{P}} if b then c1 else c2 end {{Q}}
--
--             {{P /\ b}} c {{P}}
--       ----------------------------- (hoare_while)
--       {{P} while b do c end {{P /\ ~b}}
--
--                 {{P'}} c {{Q'}}
--                    P ->> P'
--                    Q' ->> Q
--          -----------------------------   (hoare_consequence)
--                 {{P}} c {{Q}}
-- *)
--
-- (** Read the Hoare triples in those rules as devoid of any
--     meaning other than what the rules give them.  Forget about states
--     and evaluations.  They are just syntax that the rules tell us how
--     to manipulate in legal ways.
-- 이 규칙에 등장하는 호어 삼중항을 읽을 때는 규칙이 부여한 의미만 생각하자. 상태와 평가는 잠시
-- 잊어도 좋다. 여기서 삼중항은 구문일 뿐이고, 그 구문을 어떻게 다룰 수 있는지는 규칙이 정한다.
--
--     Through this new lens, triple [{{X = 0}} X := X + 1 {{X = 1}}]
--     is _derivable_, because we can derive a proof tree using the rules:
-- 이런 관점에서 삼중항 [{{X = 0}} X := X + 1 {{X = 1}}]은 _유도할 수 있다_. 규칙을 적용해 다음과
-- 같은 증명 트리를 만들 수 있기 때문이다.
-- *)
--
-- (**
--
--                     ---------------------------  (hoare_asgn)
--    X=0 ->> X+1=1    {{X+1=1}} X := X+1 {{X=1}}
--    -------------------------------------------------------  (hoare_consequence)
--                      {{X=0}} X := X+1 {{X=1}}
-- *)
--
-- (** At each step we have either used one of the rules, or we
--     have appealed to reasoning about assertions, which do not involve
--     Hoare triples.  (Note that we have left off the trivial part of
--     [hoare_consequence] above, namely X=1 ->> X=1, only because of
--     horizontal space contraints: it's hard to fit that many characters
--     on a line and have the page still be readable.  If you prefer,
--     think of it as using [hoare_consequence_pre] instead.)
-- 각 단계에서는 규칙을 하나 적용하거나 호어 삼중항이 들어 있지 않은 단언에 관해 추론했다. 위에서는
-- [hoare_consequence]의 자명한 전제인 X=1 ->> X=1을 생략했다. 이유는 지면의 폭뿐이다. 이만큼의
-- 글자를 한 줄에 넣으면 읽기 어렵다. 원한다면 [hoare_consequence_pre]를 사용한 것으로 생각해도
-- 된다.
--
--     On the other hand, [{{X = 0}} skip {{X = 1}}] is _not_ derivable,
--     because there is no way to apply the rules to construct a proof
--     tree with this triple at its root. *)
-- 반면 [{{X = 0}} skip {{X = 1}}]은 _유도할 수 없다_. 규칙들을 어떻게 적용해도 이 삼중항을 루트에
-- 둔 증명 트리를 만들 수 없기 때문이다.
--
-- (** This approach gives meaning to triples not in terms of a model,
--     but in terms of how they can be used to construct proof trees.
--     It's a different way of giving semantic meaning to something
--     syntactic, and it's part of the branch of mathematical logic known
--     as _proof theory_.
-- 이 접근법은 모형을 참조하지 않고, 삼중항으로 어떤 증명 트리를 만들 수 있는지를 통해 삼중항에
-- 의미를 부여한다. 구문에 의미를 부여하는 또 한 가지 방법으로, 수리논리학의 한 분야인 _증명론_에
-- 속한다.
--
--     Our goal for the rest of this chapter is to formalize Hoare logic
--     using proof theory, and then to prove that the model-theoretic and
--     proof-theoretic formalizations are consistent with one another.
-- 이 장의 나머지 부분에서는 호어 논리를 증명론적으로 형식화하고, 그렇게 얻은 형식화가 모형론적
-- 형식화와 일치한다는 것을 증명한다.
-- *)
--
-- (* ################################################################# *)
-- (** * Derivability *)
-- * 유도 가능성
--
-- (** To formalize derivability of Hoare triples, we introduce inductive type
--     [derivable], which describes legal proof trees using the Hoare rules. *)
-- 호어 삼중항의 유도 가능성을 형식화하기 위해 귀납적 타입 [derivable]을 도입한다. 이 타입은 호어
-- 논리의 규칙으로 구성할 수 있는 올바른 증명 트리를 나타낸다.
--
-- Inductive derivable : Assertion -> com -> Assertion -> Type :=
--   | H_Skip : forall P,
--       derivable P <{skip}> P
--   | H_Asgn : forall Q V a,
--       derivable ({{Q [V |-> a]}}) <{V := a}> Q
--   | H_Seq : forall P c Q d R,
--       derivable Q d R -> derivable P c Q -> derivable P <{c;d}> R
--   | H_If : forall P Q b c1 c2,
--     derivable (fun st => P st /\ bassertion b st) c1 Q ->
--     derivable (fun st => P st /\ ~(bassertion b st)) c2 Q ->
--     derivable P <{if b then c1 else c2 end}> Q
--   | H_While : forall P b c,
--     derivable (fun st => P st /\ bassertion b st) c P ->
--     derivable P <{while b do c end}> (fun st => P st /\ ~ (bassertion b st))
--   | H_Consequence : forall (P Q P' Q' : Assertion) c,
--     derivable P' c Q' ->
--     (forall st, P st -> P' st) ->
--     (forall st, Q' st -> Q st) ->
--     derivable P c Q.

inductive Derivable : Assertion → Com → Assertion → Type where
  | skip (P : Assertion) : Derivable P .skip P
  | asgn (Q : Assertion) (x : Ident) (a : Aexp) :
      Derivable (Assertion.subst x a Q) (.asgn x a) Q
  | seq {P Q R : Assertion} {c d : Com} :
      Derivable Q d R → Derivable P c Q → Derivable P (.seq c d) R
  | cond {P Q : Assertion} {b : Bexp} {c d : Com} :
      Derivable (fun s => P s ∧ b.eval s = true) c Q →
      Derivable (fun s => P s ∧ ¬ b.eval s = true) d Q → Derivable P (.cond b c d) Q
  | loop {P : Assertion} {b : Bexp} {c : Com} :
      Derivable (fun s => P s ∧ b.eval s = true) c P →
      Derivable P (.whileDo b c) (fun s => P s ∧ ¬ b.eval s = true)
  | consequence {P Q P' Q' : Assertion} {c : Com} :
      Derivable P' c Q' → AssertImplies P P' → AssertImplies Q' Q → Derivable P c Q

--
-- (** We don't need to include axioms corresponding to
--     [hoare_consequence_pre] or [hoare_consequence_post], because these
--     can be proven easily from [H_Consequence]. *)
-- [hoare_consequence_pre]와 [hoare_consequence_post]에 해당하는 공리를 따로 넣을 필요는 없다. 둘
-- 다 [H_Consequence]에서 쉽게 증명할 수 있다.
--
-- Lemma H_Consequence_pre : forall (P Q P': Assertion) c,
--     derivable P' c Q ->
--     (forall st, P st -> P' st) ->
--     derivable P c Q.
-- Proof. eauto using H_Consequence. Qed.

def H_Consequence_pre {P P' Q : Assertion} {c : Com}
    (h : Derivable P' c Q) (pre : AssertImplies P P') : Derivable P c Q :=
  .consequence h pre (fun _ hq => hq)

--
-- Lemma H_Consequence_post  : forall (P Q Q' : Assertion) c,
--     derivable P c Q' ->
--     (forall st, Q' st -> Q st) ->
--     derivable P c Q.
-- Proof. eauto using H_Consequence. Qed.

def H_Consequence_post {P Q Q' : Assertion} {c : Com}
    (h : Derivable P c Q') (post : AssertImplies Q' Q) : Derivable P c Q :=
  .consequence h (fun _ hp => hp) post

--
-- (** As an example, let's construct a proof tree for
-- 예를 들어 다음 삼중항의 증명 트리를 만들어 보자.
--
--         {{(X=3) [X |-> X + 2] [X |-> X + 1]}}
--       X := X + 1;
--       X := X + 2
--         {{X=3}}
-- *)
--
-- Example sample_proof :
--   derivable
--     ({{ $(fun st:state => st X = 3)  [X |-> X + 2] [X |-> X + 1] }})
--     <{ X := X + 1; X := X + 2}>
--     (fun st:state => st X = 3).
-- Proof.
--   eapply H_Seq.
--   - apply H_Asgn.
--   - apply H_Asgn.
-- Qed.

def sample_proof : Derivable
    (Assertion.subst X (.plus (.id X) (.num 1))
      (Assertion.subst X (.plus (.id X) (.num 2)) (fun st => st.get X = 3)))
    (.seq (.asgn X (.plus (.id X) (.num 1))) (.asgn X (.plus (.id X) (.num 2))))
    (fun st => st.get X = 3) :=
  .seq (.asgn _ _ _) (.asgn _ _ _)

--
-- (** You can see how the structure of the proof script mirrors the structure
--     of the proof tree: at the root there is a use of the sequence rule; and
--     at the leaves, the assignment rule. *)
-- 증명 스크립트의 구조를 따라가면 증명 트리의 모양이 그대로 드러난다. 루트에는 순차 실행 규칙을,
-- 잎에는 대입 규칙을 적용했다.
--
-- (** **** Exercise: 3 stars, standard (provable_true_post) *)
-- **** 연습문제: 별 3개, 표준 (provable_true_post)
--
-- (** Show that any Hoare triple whose postcondition is [True] is derivable. Proceed
--     by induction on [c]. *)
-- 사후조건이 [True]인 호어 삼중항은 모두 유도할 수 있음을 보여라. [c]에 대한 귀납법을 사용하라.
--
-- Theorem provable_true_post : forall c P,
--     derivable P c True.
-- Proof.
--   (* FILL IN HERE *) Admitted.

def provable_true_post (c : Com) (P : Assertion) : Derivable P c (fun _ => True) := by
  sorry

--
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (provable_false_pre) *)
-- **** 연습문제: 별 3개, 표준 (provable_false_pre)
--
-- (** Show that any Hoare triple whose precondition is [False] is derivable. Again,
--     proceed by induction on [c]. *)
-- 사전조건이 [False]인 호어 삼중항은 모두 유도할 수 있음을 보여라. 이번에도 [c]에 대한 귀납법을
-- 사용하라.
--
-- Theorem provable_false_pre : forall c Q,
--     derivable False c Q.
-- Proof.
--   (* FILL IN HERE *) Admitted.

def provable_false_pre (c : Com) (Q : Assertion) : Derivable (fun _ => False) c Q := by
  sorry

--
-- (** [] *)
--
--
-- (* ################################################################# *)
-- (** * Soundness and Completeness *)
-- * 건전성과 완전성
--
-- (** We now have two approaches to formulating Hoare logic:
-- 이제 호어 논리를 형식화하는 두 가지 방법이 있다.
--
--     - The model-theoretic approach uses [valid] to characterize when a Hoare
--       triple holds in a model, which is based on states.
-- - 모형론적 접근에서는 상태에 기반한 모형에서 호어 삼중항이 언제 성립하는지를 [valid]로 규정한다.
--
--     - The proof-theoretic approach uses [derivable] to characterize when a Hoare
--       triple is derivable as the end of a proof tree.
-- - 증명론적 접근에서는 호어 삼중항을 언제 증명 트리의 결론으로 유도할 수 있는지를 [derivable]로
-- 규정한다.
--
--     Do these two approaches agree?  That is, are the valid Hoare triples exactly
--     the derivable ones?  This is a standard question investigated in
--     mathematical logic.  There are two pieces to answering it:
-- 두 접근법은 일치할까? 다시 말해, 타당한 호어 삼중항은 모두 유도할 수 있고 유도할 수 있는 호어
-- 삼중항은 모두 타당할까? 수리논리학에서 흔히 다루는 질문이다. 답은 두 부분으로 나뉜다.
--
--     - A logic is _sound_ if everything that is derivable is valid.
-- - 유도할 수 있는 것이 모두 타당하면 그 논리는 _건전하다_.
--
--     - A logic is _complete_ if everything that is valid is derivable.
-- - 타당한 것을 모두 유도할 수 있으면 그 논리는 _완전하다_.
--
--     We can prove that Hoare logic is sound and complete.
-- 호어 논리가 건전하고 완전하다는 것을 증명할 수 있다.
--
-- *)
--
-- (** **** Exercise: 3 stars, standard (hoare_sound) *)
-- **** 연습문제: 별 3개, 표준 (hoare_sound)
--
-- (** Prove that if a Hoare triple is derivable, then it is valid.
--     Nearly all the work for this was already done in [Hoare] as
--     theorems [hoare_skip], [hoare_asgn], etc.; leverage those
--     proofs. Proceed by induction on the derivation of the triple. *)
-- 유도할 수 있는 호어 삼중항은 타당하다는 것을 증명하라. 필요한 작업은 대부분 [Hoare]에서
-- [hoare_skip], [hoare_asgn] 등의 정리로 이미 마쳤으니 그 증명들을 활용하라. 삼중항의 유도에 대한
-- 귀납법을 사용하라.
--
-- Theorem hoare_sound : forall P c Q,
--   derivable P c Q -> valid P c Q.
-- Proof.
--   (* FILL IN HERE *) Admitted.

theorem hoare_sound {P Q : Assertion} {c : Com} (h : Derivable P c Q) : Valid P c Q := by
  sorry

-- (** [] *)
--
-- (** The proof of completeness is more challenging.  To carry out the
--     proof, we need to invent some intermediate assertions using a
--     technical device known as _weakest preconditions_ (which are also
--     discussed in [Hoare2]).  Given a command [c] and a desired
--     postcondition assertion [Q], the weakest precondition [wp c Q] is
--     an assertion [P] such that [{{P}} c {{Q}}] holds, and moreover,
--     for any other assertion [P'], if [{{P'}} c {{Q}}] holds then [P'
--     ->> P].
-- 완전성 증명은 더 까다롭다. 증명에 필요한 중간 단언을 찾기 위해 [Hoare2]에서도 다룬 _최약
-- 사전조건_을 사용한다. 명령 [c]와 원하는 사후조건 [Q]가 주어졌을 때 최약 사전조건 [wp c Q]는 다음
-- 두 성질을 만족하는 단언 [P]다. 먼저 [{{P}} c {{Q}}]가 성립한다. 또 다른 임의의 단언 [P']에 대해
-- [{{P'}} c {{Q}}]가 성립하면 [P' ->> P]도 성립한다.
--
--     Another way of stating that idea is that [wp c Q] is the following
--     assertion: *)
-- 같은 생각을 다르게 표현하면 [wp c Q]는 다음과 같은 단언이다.
--
-- Definition wp (c:com) (Q:Assertion) : Assertion :=
--   fun s => forall s', s =[ c ]=> s' -> Q s'.

def wp (c : Com) (Q : Assertion) : Assertion :=
  fun s => ∀ t, Com.EvalR c s t → Q t

--
-- Hint Unfold wp : core.
--
-- (** The following two theorems show that the two ways of thinking
--     about [wp] are the same. *)
-- 다음 두 정리는 [wp]를 바라보는 두 관점이 일치한다는 것을 보인다.
--
-- Theorem wp_is_precondition : forall c Q,
--   {{$(wp c Q)}} c {{Q}}.
-- Proof. auto. Qed.

theorem wp_is_precondition (c : Com) (Q : Assertion) : Valid (wp c Q) c Q := by
  apply validHoareTriple_def.mpr
  exact fun run w => w _ run

--
-- Theorem wp_is_weakest : forall c Q P',
--     {{P'}} c {{Q}} ->
--     P' ->> (wp c Q).
-- Proof. eauto. Qed.

theorem wp_is_weakest {P Q : Assertion} {c : Com} (h : Valid P c Q) :
    AssertImplies P (wp c Q) := fun _ hp _ hr => validHoareTriple_def.mp h hr hp

--
-- (** Weakest preconditions are useful because they enable us to
--     identify assertions that otherwise would require clever thinking.
--     The next two lemmas show that in action. *)
-- 최약 사전조건을 사용하면 달리 구하려면 묘안이 필요했을 단언을 찾아낼 수 있다. 다음 두
-- 보조정리에서 그 예를 살펴보자.
--
-- (** **** Exercise: 1 star, standard (wp_seq) *)
-- **** 연습문제: 별 1개, 표준 (wp_seq)
--
-- (** What if we have a sequence [c1; c2], but not an intermediate assertion for
--     what should hold in between [c1] and [c2]?  No problem.  Prove that [wp c2 Q]
--     suffices as such an assertion. *)
-- 순차 명령 [c1; c2]에서 [c1]과 [c2] 사이에 무엇이 성립해야 하는지 나타내는 중간 단언을 모르면
-- 어떻게 할까? [wp c2 Q]가 그 역할을 하기에 충분하다는 것을 증명하라.
--
-- Lemma wp_seq : forall P Q c1 c2,
--     derivable P c1 (wp c2 Q) -> derivable (wp c2 Q) c2 Q -> derivable P <{c1; c2}> Q.
-- Proof.
--   (* FILL IN HERE *) Admitted.

def wp_seq {P Q : Assertion} {c d : Com} (h : Derivable P c (wp d Q))
    (k : Derivable (wp d Q) d Q) : Derivable P (.seq c d) Q := by
  sorry

--
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (wp_invariant) *)
-- **** 연습문제: 별 2개, 표준 (wp_invariant)
--
-- (** What if we have a while loop, but not an invariant for it?  No
--     problem.  Prove that for any [Q], assertion [wp (while b do c end)
--     Q] is a loop invariant of [while b do c end]. *)
-- while 루프는 있지만 불변식을 모르면 어떻게 할까? 임의의 [Q]에 대해 단언
-- [wp (while b do c end) Q]가 [while b do c end]의 루프 불변식임을 증명하라.
--
-- Lemma wp_invariant : forall b c Q,
--     valid ({{$(wp <{while b do c end}> Q) /\ b}}) c (wp <{while b do c end}> Q).
-- Proof.
--   (* FILL IN HERE *) Admitted.

theorem wp_invariant (b : Bexp) (c : Com) (Q : Assertion) :
    Valid (fun s => wp (.whileDo b c) Q s ∧ b.eval s = true) c (wp (.whileDo b c) Q) := by
  sorry

--
-- (** [] *)
--
-- (** **** Exercise: 4 stars, standard (hoare_complete) *)
-- **** 연습문제: 별 4개, 표준 (hoare_complete)
--
-- (** Now we are ready to prove the completeness of Hoare logic.  Finish
--     the proof of the theorem below.
-- 이제 호어 논리의 완전성을 증명할 준비가 되었다. 아래 정리의 증명을 완성하라.
--
--     Hint: for the [while] case, use the invariant suggested by
--     [wp_invariant].
-- 힌트: [while]의 경우에는 [wp_invariant]에서 제시한 불변식을 사용하라.
--
--     Acknowledgment: Our approach to this proof is inspired by:
-- 이 증명에 사용한 접근법은 다음 문헌에서 영감을 받았다.
--
--       {https://www.ps.uni-saarland.de/courses/sem-ws11/script/Hoare.html}
-- *)
--
-- Theorem hoare_complete: forall P c Q,
--   valid P c Q -> derivable P c Q.
-- Proof.
--   unfold valid. intros P c. generalize dependent P.
--   induction c; intros P Q HT.
--   (* FILL IN HERE *) Admitted.

noncomputable def hoare_complete {P Q : Assertion} {c : Com} (h : Valid P c Q) :
    Derivable P c Q := by
  sorry

--
-- (** [] *)
--
--
-- (* ################################################################# *)
-- (** * Postscript: Decidability *)
-- * 후기: 결정 가능성
--
-- (** We might hope that Hoare logic would be _decidable_; that is, that
--     there would be an (terminating) algorithm (a _decision procedure_)
--     that can determine whether or not a given Hoare triple is valid or
--     derivable.  Sadly, such a decision procedure cannot exist.
-- 호어 논리가 _결정 가능_하기를 기대할 수도 있다. 즉, 주어진 호어 삼중항이 타당한지, 또는 유도할
-- 수 있는지를 판정하고 항상 종료하는 알고리즘, 곧 _결정 절차_가 있기를 바랄 수도 있다. 아쉽지만
-- 그런 절차는 존재할 수 없다.
--
--     Consider the triple [{{True}} c {{False}}]. This triple is valid
--     if and only if [c] is non-terminating.  So any algorithm that
--     could determine validity of arbitrary triples could solve the
--     Halting Problem.
-- 삼중항 [{{True}} c {{False}}]를 생각해 보자. 이 삼중항이 타당할 필요충분조건은 [c]가 종료하지
-- 않는다는 것이다. 따라서 임의의 삼중항의 타당성을 판정하는 알고리즘이 있다면 정지 문제를 풀 수
-- 있다.
--
--     Similarly, the triple [{{True}} skip {{P}}] is valid if and only
--     if [forall s, P s] is valid, where [P] is an arbitrary assertion
--     of Rocq's logic. But this logic is far too powerful to be
--     decidable. *)
-- 마찬가지로 [{{True}} skip {{P}}]는 [forall s, P s]가 타당할 때, 그리고 그때에만 타당하다. 여기서
-- [P]는 Rocq 논리의 임의의 단언이다. 이 논리는 표현력이 매우 강해서 결정 가능하지 않다.
--
-- (* 2026-08-24 09:57 *)

end PLF.HoareAsLogic
