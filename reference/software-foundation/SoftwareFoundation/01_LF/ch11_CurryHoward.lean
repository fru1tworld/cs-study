import Std

namespace LF.CurryHoward

-- (** * CurryHoward: A Formal Development of the Curry-Howard Correspondence *)
-- * CurryHoward: 커리-하워드 대응의 형식화
--
-- (** In [ProofObjects] we learned that Rocq tactics construct _proof
--     objects_: programs that manipulate evidence in Rocq's programming language,
--     Gallina. Each tactic step corresponds to building a piece of a program, and
--     the completed proof is a fully constructed term whose type expresses the
--     statement being proved. In this sense, proving a theorem is not just a
--     matter of logical reasoning -- it is also the act of writing a program.
-- [ProofObjects]에서는 Rocq의 전술이 _증명 객체_를 만든다는 사실을 배웠다. 증명 객체는 Rocq의
-- 프로그래밍 언어인 Gallina로 작성되며, 명제를 뒷받침하는 증거를 다루는 프로그램이다. 전술을 한
-- 단계 적용할 때마다 프로그램의 한 부분이 만들어진다. 증명이 끝나면 하나의 항이 완성되며, 그 항의
-- 타입이 바로 증명한 명제다. 이런 의미에서 정리를 증명하는 일은 논리적으로 추론하는 일이면서
-- 동시에 프로그램을 작성하는 일이기도 하다.
--
--     This perspective suggests a deeper connection. A proof of a proposition can
--     be understood as a program that transforms evidence for its assumptions
--     into evidence for its conclusion. Likewise, a function transforms inputs
--     into outputs. From this point of view, programs can be seen as proofs, and
--     the types of programs as propositions. This relationship between programs
--     and proofs, and between types and propositions, is the essence of the
--     Curry–Howard correspondence.
-- 여기서 한 걸음 더 나아가 보자. 어떤 명제의 증명은 가정의 증거를 받아 결론의 증거로 바꾸는
-- 프로그램으로 이해할 수 있다. 함수가 입력을 받아 출력으로 바꾸는 것과 같다. 이렇게 보면
-- 프로그램은 증명에, 프로그램의 타입은 명제에 해당한다. 프로그램과 증명, 타입과 명제 사이의 이런
-- 관계가 커리-하워드 대응의 핵심이다.
--
--     In this chapter we make that correspondence precise. Rather than relying on
--     Rocq's built-in logic and type system, we define our own _proof system_ for
--     logic and our own _type system_ for programs inside Rocq. We then prove
--     that whenever a program is well-typed, its type can be translated into a
--     proposition that is provable in the corresponding proof system. In other
--     words, typing derivations can be systematically transformed into logical
--     proofs. Conversely, we will also show that whenever a proposition is
--     provable, there exists a well-typed program whose type corresponds to that
--     proposition. Thus, programs and proofs correspond in both directions. The
--     program itself serves as a proof object, just as in Rocq, but now the
--     connection is made explicit and formal.
-- 이 장에서는 그 대응을 정확히 기술한다. 이를 위해 Rocq 안에 논리를 위한 _증명 체계_와 프로그램을
-- 위한 _타입 체계_를 직접 정의한다. 이렇게 하면 Rocq에 내장된 논리와 타입 체계에 기대지 않고 두
-- 체계의 관계를 살펴볼 수 있다. 먼저 프로그램에 타입을 부여할 수 있으면 그 타입을 명제로 옮길 수
-- 있고, 옮긴 명제를 대응하는 증명 체계에서 증명할 수 있음을 보인다. 다시 말해 타입을 유도하는
-- 과정을 일정한 절차에 따라 논리 증명으로 바꿀 수 있다. 반대 방향도 보인다. 명제를 증명할 수
-- 있으면 그 명제에 대응하는 타입을 갖는 프로그램이 존재한다. 프로그램과 증명이 양방향으로 대응하는
-- 것이다. Rocq에서처럼 프로그램 자체가 증명 객체가 되며, 여기서는 그 관계를 명시적으로 형식화한다.
--
--     Why is this correspondence so exciting? It shows that logic and programming
--     are not merely analogous; rather, they are fundamentally the same kind of
--     structure viewed from two different perspectives. Logical connectives
--     correspond to programming constructs, and proofs correspond to executable
--     programs. As a result, writing a correct program becomes a form of proving
--     a theorem, and proving a theorem becomes a way of constructing a program.
--     This unification helps explain why systems like Rocq work the way they do,
--     and it forms the foundation for modern ideas in programming languages and
--     formal verification.
-- 이 대응이 흥미로운 이유는 무엇일까? 논리와 프로그래밍이 닮아 보이는 데에는 근본적인 이유가 있다.
-- 같은 구조를 서로 다른 두 관점에서 보고 있기 때문이다. 논리 연결자는 프로그램을 구성하는 구문에
-- 대응하고, 증명은 실행할 수 있는 프로그램에 대응한다. 따라서 올바른 프로그램을 작성하는 것은
-- 정리를 증명하는 한 방법이고, 정리를 증명하는 것은 프로그램을 만드는 한 방법이다. 둘을 연결하면
-- Rocq 같은 시스템이 왜 그렇게 작동하는지 이해할 수 있다. 프로그래밍 언어와 정형 검증의 여러
-- 현대적 아이디어도 이 연결에 바탕을 둔다.
--
--     Historical note: Haskell B. Curry discovered this correspondence in the
--     1930s in his work on combinatory logic. William A. Howard later adapted it
--     to another logical system, the sequent calculus, in 1969, and extended the
--     analogy to show that computation corresponds to proof simplification.
--     Building on this connection, Per Martin-Löf developed constructive type
--     theory (on which Rocq itself is based) in the 1970s. The presentation in
--     this chapter follows [Sørensen and Urzyczyn 2006] (in Bib.v). *)
-- 이 대응을 처음 발견한 사람은 1930년대에 조합 논리를 연구하던 Haskell B. Curry였다. 1969년
-- William A. Howard는 이를 다른 논리 체계인 시퀀트 계산에 적용하고, 계산이 증명의 단순화에
-- 대응한다는 점까지 보였다. 1970년대에 Per Martin-Löf는 이러한 연결을 바탕으로 구성적 타입 이론을
-- 발전시켰다. Rocq 자체도 이 이론에 기반한다. 이 장은 [Sørensen and Urzyczyn 2006]의 설명을
-- 따른다(Bib.v 참고).
--
-- From Stdlib Require Import List String.
-- Import ListNotations.
--
-- (** We will first develop the correspondence in a setting that focuses
--     on implication. Later we will add conjunction and disjunction. *)
-- 먼저 함의를 중심으로 이 대응을 살펴보고, 뒤에서 논리곱과 논리합을 추가한다.
--
-- Module Implicational.

namespace Implicational

--
-- (* ################################################################# *)
-- (** * Logic *)
-- * 논리
--
-- (** So far we have been doing logic _with_ Rocq -- that is, with its
--     definitions of logical connectives like conjunction and disjunction, and
--     with its rules about how proofs can be formed. But to make the
--     correspondence precise, we need to do logic _embedded in_ Rocq -- that is,
--     to define the syntax of logical propositions with an inductive type,
--     and to define the proof rules with an inductively-defined proposition.
-- 지금까지는 _Rocq를 써서_ 논리를 다뤘다. 논리곱과 논리합 같은 연결자는 Rocq가 정의한 대로
-- 사용했고, 증명을 구성할 때도 Rocq의 규칙을 따랐다. 이제 대응을 정확히 기술하려면 논리를 _Rocq
-- 안에_ 정의해야 한다. 명제의 구문은 귀납 타입으로 정의하고, 증명 규칙은 귀납적으로 정의한 명제로
-- 나타낸다.
--
--     The logic formalized here is known as _propositional constructive logic_.
--     It is propositional because it does not contain quantifiers. It is
--     constructive for the same reasons we studied in [Logic]: it does not
--     include excluded middle (or an equivalent axiom). *)
-- 여기서 형식화할 논리는 _구성적 명제 논리_다. 한정자가 없으므로 명제 논리이고, [Logic]에서 살펴본
-- 것처럼 배중률이나 그와 동치인 공리를 포함하지 않으므로 구성적이다.
--
-- (* ================================================================= *)
-- (** ** Propositions *)
-- ** 명제
--
-- (** We start by modeling propositions.
-- 먼저 명제를 모델링한다.
--
--     - An _atom_ is an atomic proposition, much like [P] in [P : Prop], as we
--       are accustomed to in Rocq. Atomic propositions are given names using
--       Rocq [string]s.
-- - _원자_는 Rocq에서 익숙하게 보았던 [P : Prop]의 [P]와 같은 원자 명제다. 원자 명제의 이름은
-- Rocq의 [string]으로 나타낸다.
--
--     - An implication is the usual [P -> Q].
-- - 함의는 익숙한 [P -> Q]다.
--
--     - The contradictory proposition is named [false]. *)
-- - 모순을 나타내는 명제에는 [false]라는 이름을 붙인다.
--
-- Inductive proposition :=
--   | atom (id : string)
--   | implies (p q : proposition)
--   | false.
--

inductive Formula where
  | atom (name : String)
  | implies (p q : Formula)
  | bot
  deriving DecidableEq

-- (** From that starting point, we can define negation and truth in terms
--     of other propositions. *)
-- 이제 앞서 정의한 명제를 이용해 부정과 참을 정의할 수 있다.
--
-- Definition not (p : proposition) : proposition :=
--   implies p false.
--
-- Definition true : proposition :=
--   implies false false.
--

def neg (p : Formula) := p.implies .bot
def truth : Formula := .implies .bot .bot

-- (** Here are some examples of propositions. *)
-- 다음은 명제의 몇 가지 예다.
--
-- Definition ex_P :=
--   (* P -> P *)
--   implies (atom "P") (atom "P").
--
-- Definition ex_PQ :=
--   (* P -> Q -> P *)
--   implies (atom "P") (implies (atom "Q") (atom "P")).
--
-- Definition ex_PQR :=
--   (* (P -> Q -> R) -> (P -> Q) -> P -> R *)
--   implies
--     (implies (atom "P") (implies (atom "Q") (atom "R")))
--     (implies (implies (atom "P") (atom "Q")) (implies (atom "P") (atom "R"))).
--
-- (* ================================================================= *)
-- (** ** Proofs *)
-- ** 증명

open Formula
def ex_P := implies (atom "P") (atom "P")
def ex_PQ := implies (atom "P") (implies (atom "Q") (atom "P"))
def ex_PQR := implies (implies (atom "P") (implies (atom "Q") (atom "R")))
    (implies (implies (atom "P") (atom "Q")) (implies (atom "P") (atom "R")))

--
-- (** What is a proof? What makes a proof correct or incorrect? In the
--     study of formal logic, a _proof system_ is a collection of axioms and
--     inference rules that describe how to form correct proofs. Here we present a
--     proof system known as _natural deduction_. It is based on a _provability_
--     relation, which characterizes when a proposition is provable from a set of
--     assumptions.
-- 증명이란 무엇이며, 어떤 기준으로 증명의 옳고 그름을 가릴까? 형식 논리에서 _증명 체계_는 올바른
-- 증명을 구성하는 방법을 정한 공리와 추론 규칙의 모음이다. 여기서는 _자연 연역_이라는 증명 체계를
-- 사용한다. 이 체계의 바탕이 되는 _증명 가능성_ 관계는 주어진 가정들로부터 어떤 명제를 증명할 수
-- 있는지를 나타낸다.
--
--     The provability relation is written [A |- p], where [p] is a proposition,
--     [A] is a set of propositions (the assumptions), and the _turnstile_ symbol
--     [|-] is pronounced "proves". It is defined with these inference rules, in
--     which we write [A, p] to mean the union of [A] and [{p}]: *)
-- 증명 가능성 관계는 [A |- p]로 쓴다. [p]는 명제이고, [A]는 가정으로 삼은 명제들의 집합이다.
-- 턴스타일 기호 [|-]를 넣은 식 전체는 “가정 [A]로부터 [p]를 증명할 수 있다”라고 읽는다. 이 관계는
-- 다음 추론 규칙으로 정의한다. 규칙에서 [A, p]는 [A]와 [{p}]의 합집합을 뜻한다.
--
-- (**
--
--         -------------------- (axiom)
--               A, p |- p
--
--               A, p |- q
--         -------------------- (implies intro)
--              A |- p -> q
--
--         A |- p -> q   A |- p
--         -------------------- (implies elim)
--               A |- q
--
--              A |- false
--         -------------------- (false elim)
--                A |- p
--
-- *)
--
-- (** The rules can be interpreted as follows:
-- 각 규칙은 다음과 같이 해석할 수 있다.
--
--     - Axiom: from a set of assumptions that includes [p], it follows that
--       [p] is provable -- that is, [p] holds "by assumption."
-- - 공리. 가정에 [p]가 들어 있으면 [p]를 증명할 수 있다. 흔히 “[p]는 가정에 의해 성립한다”라고
-- 하는 경우다.
--
--     - Implies introduction: if it is possible to prove [q] from the assumption
--       of [A, p], then it follows that [p -> q] is provable from the assumption
--       of [A]. That is, a proof of [p -> q] is a way of transforming the
--       assumption of [p] into a proof of [q]. The name of the rule indicates
--       that the implication connective [->] is _introduced_ in the conclusion;
--       it was not present in the premise.
-- - 함의 도입. 가정 [A, p]로부터 [q]를 증명할 수 있으면 가정 [A]로부터 [p -> q]를 증명할 수 있다.
-- 곧 [p -> q]의 증명은 [p]라는 가정을 [q]의 증명으로 바꾸는 방법이다. ‘도입’이라는 이름은 전제에
-- 없던 함의 연결자 [->]가 결론에 _도입_된다는 데서 왔다.
--
--     - Implies elimination: if it is possible to prove [p -> q] as well as [p]
--       from [A], then it follows that [q] is provable from [A]. That is, since
--       there is a way of transforming an assumption of [p] into a proof of [q],
--       and since there is a proof of [p], it is possible to use those together
--       to construct a proof of [q]. The name of the rule indicates that [->]
--       is _eliminated_ in the conclusion; it was present in the premises.
--       This rule is commonly known as "modus ponens".
-- - 함의 제거. [A]로부터 [p -> q]와 [p]를 각각 증명할 수 있으면 [A]로부터 [q]를 증명할 수 있다.
-- [p]라는 가정을 [q]의 증명으로 바꾸는 방법도 있고 [p]의 증명도 있으니, 둘을 결합해 [q]의 증명을
-- 얻는다. ‘제거’라는 이름은 전제에 있던 [->]가 결론에서 _제거_된다는 데서 왔다. 이 규칙은 흔히
-- 전건 긍정법(modus ponens)이라고 부른다.
--
--     - False elimination: if it is possible to prove [false] from [A], then
--       the set of assumptions is inconsistent, so it follows that it is
--       possible to prove anything from [A] -- including an arbitrary
--       proposition [p]. This is the "ex falso quodlibet" principle.
--       Note that there is no inference rule for false introduction, since we
--       should never be able to prove [false] from a consistent set of
--       assumptions. *)
-- - 거짓 제거. [A]로부터 [false]를 증명할 수 있으면 가정 집합 [A]에는 모순이 있다. 따라서 임의의
-- 명제 [p]를 비롯해 어떤 명제든 [A]로부터 증명할 수 있다. 이것이 폭발 원리(ex falso quodlibet)다.
-- 거짓을 도입하는 추론 규칙이 없다는 점에도 주목하자. 일관된 가정 집합에서는 [false]를 증명할 수
-- 없어야 하기 때문이다.
--
-- (** The natural deduction inference rules are straightforward to formalize
--     in Rocq. It is convenient to represent the set of assumptions as a list,
--     since we already have lots of experience with that type. *)
-- 이 자연 연역의 추론 규칙은 Rocq에서 어렵지 않게 형식화할 수 있다. 가정들의 집합은 지금까지 자주
-- 다뤄 익숙한 리스트로 표현하면 편리하다.
--
-- Inductive provable : list proposition -> proposition -> Prop :=
--   | axiom : forall A p,
--       In p A ->
--       provable A p
--   | implies_intro : forall A p q,
--       provable (p :: A) q ->
--       provable A (implies p q)
--   | implies_elim : forall A p q,
--       provable A (implies p q) ->
--       provable A p ->
--       provable A q
--   | false_elim : forall A p,
--       provable A false ->
--       provable A p.
--

inductive Provable : List Formula → Formula → Prop where
  | hyp : p ∈ a → Provable a p
  | intro : Provable (p::a) q → Provable a (.implies p q)
  | elim : Provable a (.implies p q) → Provable a p → Provable a q
  | absurd : Provable a .bot → Provable a p

-- (** Here are some examples of using the proof system. *)
-- 다음 예제에서 이 증명 체계를 사용해 보자.
--
-- Example ex_P_provable : provable [] ex_P.
-- (*
--          -------------------- (axiom)
--                 p |- p
--          -------------------- (implies intro)
--               |- p -> p
-- *)
-- Proof.
--   unfold ex_P. apply implies_intro.
--   apply axiom. simpl. left. reflexivity.
-- Qed.
--
-- Example ex_PQ_provable : provable [] ex_PQ.
-- (*
--       ------------------- (axiom)
--            P, Q |- P
--       ------------------- (implies intro)
--           P |- Q -> P
--       ------------------- (implies intro)
--         |- P -> Q -> P
-- *)
-- Proof.
--   (* WORKED IN CLASS *)
--   unfold ex_PQ. apply implies_intro. apply implies_intro.
--   apply axiom. simpl. right. left. reflexivity.
-- Qed.
--

theorem ex_P_provable : Provable [] ex_P := by
  unfold ex_P
  apply Provable.intro
  exact .hyp (.head _)
theorem ex_PQ_provable : Provable [] ex_PQ := by
  unfold ex_PQ
  apply Provable.intro
  apply Provable.intro
  exact .hyp (.tail _ (.head _))

-- Example ex_mp : forall (P Q : string),
--   provable [implies (atom P) (atom Q); (atom P)] (atom Q).
-- (*
--     ------------------- (axiom)     -------------- (axiom)
--     P -> Q, P |- P -> Q             P -> Q, P |- P
--     ---------------------------------------------- (implies elim)
--                    P -> Q, P |- Q
-- *)
-- Proof.
--   (* WORKED IN CLASS *)
--   intros P Q. apply implies_elim with (atom P).
--   - apply axiom. simpl. left. reflexivity.
--   - apply axiom. simpl. right. left. reflexivity.
-- Qed.
--
-- (** The use of the [axiom] rule followed by reasoning about [In] gets tedious.
--     We can automate it with the following little custom tactic. The techniques
--     used in the tactic will be explained in [Auto] (or alternatively
--     [AltAuto]). *)
-- [axiom] 규칙을 적용할 때마다 [In]을 증명하는 일은 금세 번거로워진다. 다음과 같이 간단한 사용자
-- 정의 전술을 작성하면 이 과정을 자동화할 수 있다. 여기 쓰인 기법은 [Auto] 또는 [AltAuto]에서
-- 설명한다.

theorem ex_mp (p q : String) :
    Provable [implies (atom p) (atom q), atom p] (atom q) :=
  .elim (.hyp (List.Mem.head _)) (.hyp (.tail _ (.head _)))

--
-- Ltac by_assumption :=
--   constructor;
--   repeat match goal with
--   | |- In ?p (?h :: ?t) => simpl
--   | |- (?x = ?y) \/ ?p => first [left; reflexivity | right]
--   | |- False => idtac "by_assumption failed: not in assumptions"; fail
--   end.

local macro "by_assumption" : tactic => `(tactic| exact Provable.hyp (by simp))

--
-- Example in_assumptions : provable [atom "P"] (atom "P").
-- Proof.
--   by_assumption.
-- Qed.
--
-- Example not_in_assumptions : provable [atom "Q"] (atom "P").
-- Proof.
--   by_assumption.
-- Abort.
--

-- 가정 목록에서 Q는 찾을 수 있지만 P는 찾을 수 없다.
#check_failure (show Provable [atom "Q"] (atom "P") from by by_assumption)

-- Example ex_P_provable' : provable [] ex_P.
-- Proof.
--   unfold ex_P. apply implies_intro.

theorem in_assumptions : Provable [atom "P"] (atom "P") := by by_assumption
theorem ex_P_provable' : Provable [] ex_P := by
  apply Provable.intro
  by_assumption

--   by_assumption.
-- Qed.
--
-- (** **** Exercise: 2 stars, standard (ex_PQR_provable) *)
-- **** 연습문제: 별 2개, 표준 (ex_PQR_provable)
--
-- (** Show that the third example proposition we originally gave is provable.
--     First, as a warmup, prove an equivalent of it in Rocq. *)
-- 앞서 세 번째 예로 든 명제를 증명할 수 있음을 보여라. 먼저 준비 단계로 그에 해당하는 명제를 Rocq
-- 자체의 논리에서 증명해 보자.
--
-- Theorem ex_PQR_provable_rocq : forall (P Q R : Prop),
--   (P -> Q -> R) -> (P -> Q) -> P -> R.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** Second, prove it using natural deduction.
-- 이어서 자연 연역으로 같은 명제를 증명하라.
--
--     Tip: try sketching out the derivation with the inference rules on paper
--     first. The tricky part is finding the correct propositions to instantiate
--     [implies_elim] with each time. *)
-- 먼저 종이에 추론 규칙을 적용해 유도 과정을 그려 보자. 관건은 [implies_elim]을 적용할 때마다 어떤
-- 명제를 대입해야 하는지 찾는 것이다.

theorem ex_PQR_provable_rocq (P Q R : Prop) : (P → Q → R) → (P → Q) → P → R := by sorry

--
-- Theorem ex_PQR_provable_nd : provable [] ex_PQR.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--

theorem ex_PQR_provable_nd : Provable [] ex_PQR := by sorry

-- (** **** Exercise: 3 stars, standard (more_provable_propositions) *)
-- **** 연습문제: 별 3개, 표준 (more_provable_propositions)
--
-- (** Prove each of the following propositions. *)
-- 다음 명제들을 각각 증명하라.
--
-- Theorem implies_trans : forall (P Q R : string),
--   provable []
--   (implies (implies (atom P) (atom Q))
--            (implies (implies (atom Q) (atom R))
--                     (implies (atom P) (atom R)))).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem exfalso_quodlibet : forall (P : string),
--   provable [] (implies false (atom P)).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem contrapositive : forall (P Q : string),
--   provable []
--   (implies (implies (atom P) (atom Q))
--            (implies (not (atom Q)) (not (atom P)))).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)

theorem implies_trans (p q r : String) : Provable []
    (implies (implies (atom p) (atom q)) (implies (implies (atom q) (atom r)) (implies (atom p) (atom r)))) := by sorry
theorem exfalso_quodlibet (p : String) : Provable [] (implies bot (atom p)) := by sorry
theorem contrapositive (p q : String) : Provable []
    (implies (implies (atom p) (atom q)) (implies (neg (atom q)) (neg (atom p)))) := by sorry

--
-- (* ################################################################# *)
-- (** * Programs *)
-- * 프로그램
--
-- (** Much like we just embedded logic in Rocq, we now need to embed a
--     programming language in Rocq. That is, we model the syntax of programs
--     with inductive types, and we model type checking with an
--     inductively-defined proposition.
-- 앞에서 Rocq 안에 논리를 정의했듯이, 이번에는 Rocq 안에 프로그래밍 언어를 정의한다. 프로그램의
-- 구문은 귀납 타입으로 모델링하고, 타입 검사는 귀납적으로 정의한 명제로 표현한다.
--
--     The language we formalize is the _simply-typed pure lambda calculus_.
--     It is a small but expressive core of functional programming: programs
--     consist of variables, functions, and function application. At this level
--     of detail, the correspondence between programs and proofs can be
--     stated cleanly and proved precisely. Moreover, this calculus already
--     captures the essential structure underlying typed functional languages,
--     so the results we obtain here generalize well beyond this minimal setting. *)
-- 여기서 형식화할 언어는 _단순 타입 순수 람다 계산_이다. 프로그램은 변수, 함수, 함수 적용만으로
-- 구성되지만, 이 작은 언어로도 함수형 프로그래밍의 핵심을 표현할 수 있다. 이 정도로 단순한 언어를
-- 사용하면 프로그램과 증명의 대응을 명료하게 서술하고 엄밀하게 증명할 수 있다. 이 계산은 타입이
-- 있는 함수형 언어의 기본 구조를 이미 담고 있으므로, 여기서 얻는 결과는 훨씬 넓은 범위에 적용된다.
--
-- (* ================================================================= *)
-- (** ** Syntax *)
-- ** 구문
--
-- (** We start by modeling the types of programs.
-- 먼저 프로그램의 타입을 모델링한다.
--
--     - A _type variable_ stands for an unknown type, much like the [X]
--       in [X : Type] that we have used when defining polymorphic lists
--       in Rocq. We again use Rocq [string]s as identifiers.
-- - _타입 변수_는 아직 정해지지 않은 타입을 나타낸다. Rocq에서 다형 리스트를 정의할 때 사용한
-- [X : Type]의 [X]가 그 예다. 여기서도 식별자로 Rocq의 [string]을 쓴다.
--
--     - An _arrow_ represents a function type, like [t1 -> t2] in Rocq. *)
-- - _화살표_는 Rocq의 [t1 -> t2]와 같은 함수 타입을 나타낸다.
--
-- Inductive type :=
--   | tvar (id : string)
--   | arrow (t1 t2 : type).
--

inductive Ty where
  | tvar (name : String)
  | arrow (dom cod : Ty)
  deriving DecidableEq

-- (** Next, we model program _expressions_ (aka _terms_).
-- 이어서 프로그램의 _식_, 곧 _항_을 모델링한다.
--
--     - As usual we have _variables_.
-- - 보통의 프로그래밍 언어처럼 _변수_가 있다.
--
--     - A function aka _abstraction_ is like [fun (x : t) => e] in Rocq.
--       It binds a variable, explicitly states the type of that variable,
--       and has an expression as its body.
-- - 함수, 곧 _추상화_는 Rocq의 [fun (x : t) => e]와 같다. 변수 하나를 바인딩하면서 그 타입을
-- 명시하고, 식 하나를 본문으로 삼는다.
--
--     - An _application_ applies a function to an argument, like [e1 e2] in
--       Rocq.*)
-- - _적용_은 Rocq의 [e1 e2]처럼 함수를 인자에 적용하는 식이다.
--
-- Inductive expr :=
--   | var (id : string)
--   | abs (id : string) (t : type) (e : expr)
--   | app (e1 e2 : expr).
--

inductive Expr where
  | var (name : String)
  | abs (name : String) (ty : Ty) (body : Expr)
  | app (f arg : Expr)

-- (** Here are some examples of programs. *)
-- 다음은 이 언어로 작성한 프로그램들이다.
--
-- Definition e_I : expr :=
--   (* fun (x:T) => x *)
--   abs "x" (tvar "T") (var "x").
--
-- Definition e_K : expr :=
--   (* fun (x:T) (y:U) => x *)
--   abs "x" (tvar "T") (abs "y" (tvar "U") (var "x")).
--
-- Definition e_S : expr :=
--   (* fun (x:T->U->V) (y:T->U) (z:T) => x z (y z) *)
--   abs "x" (arrow (tvar "T") (arrow (tvar "U") (tvar "V")))
--     (abs "y" (arrow (tvar "T") (tvar "U"))
--       (abs "z" (tvar "T")
--         (app (app (var "x") (var "z"))
--              (app (var "y") (var "z"))))).
--

open Expr Ty
def e_I : Expr := abs "x" (tvar "T") (var "x")
def e_K : Expr := abs "x" (tvar "T") (abs "y" (tvar "U") (var "x"))
def e_S : Expr :=
  abs "x" (arrow (tvar "T") (arrow (tvar "U") (tvar "V")))
    (abs "y" (arrow (tvar "T") (tvar "U"))
      (abs "z" (tvar "T") (app (app (var "x") (var "z")) (app (var "y") (var "z")))))

-- (* ================================================================= *)
-- (** ** Type Checking *)
-- ** 타입 검사
--
-- (** A _type system_ is a collection of axioms and inference rules for
--     determining whether a program is well-typed. Because our little programming
--     language explicitly states the type of each variable as part of the [abs]
--     syntax, it is quite easy to build a type system for the language. In
--     particular, we do not need to infer any types.
-- _타입 체계_는 프로그램에 올바른 타입을 부여할 수 있는지 판단하는 공리와 추론 규칙의 모음이다. 이
-- 작은 언어에서는 [abs] 구문에 바인딩할 변수의 타입을 명시하므로 타입 체계를 만들기가 비교적 쉽다.
-- 특히 타입을 추론할 필요가 없다.
--
--     The basis for our type system is a _typing_ relation written [E |- e : t],
--     where [e] is an expression, [t] is a type, [E] is a _typing environment_
--     that records the types of variables, and as usual the colon is pronounced
--     "has type".
-- 타입 체계의 기초는 [E |- e : t]로 쓰는 _타입 부여_ 관계다. [e]는 식, [t]는 타입이고, [E]는
-- 변수의 타입을 기록하는 _타입 환경_이다. 콜론은 평소처럼 “타입이 …이다”라고 읽는다.
--
--     The typing environment can be thought of as a _partial map_ that binds
--     identifiers to types. We write [E, x:t] to denote the map that contains
--     all the bindings of [E] as well as a binding from [x] to [t]. We assume
--     (without loss of generality -- variables can be renamed as needed) in
--     that notation that [x] was not already bound in [E]. *)
-- 타입 환경은 식별자와 타입을 연결하는 _부분 맵_으로 볼 수 있다. [E, x:t]는 [E]에 있던 모든
-- 바인딩과 [x]를 [t]에 연결하는 바인딩을 함께 담은 맵을 뜻한다. 이 표기에서는 [x]가 [E]에 이미
-- 바인딩되어 있지 않다고 가정한다. 필요하면 변수 이름을 바꿀 수 있으므로 일반성을 잃지 않는다.
--
-- (** The typing relation is defined with the following inference rules:
-- 타입 부여 관계를 다음 추론 규칙으로 정의한다.
--
--         ---------------------------------- (t-var)
--                 E, x : t |- x : t
--
--               E, x : t1 |- e : t2
--         ---------------------------------- (t-abs)
--         E |- fun (x : t1) => e : t1 -> t2
--
--         E |- e1 : t1 -> t2    E |- e2 : t1
--         ---------------------------------- (t-app)
--                  E |- e1 e2 : t2
--
-- *)
--
-- (** The rules can be interpreted as follows:
-- 각 규칙은 다음과 같이 해석할 수 있다.
--
--     - T-Var: if the typing environment binds [x] to [t], then [x] has type [t]
--       in that environment.
-- - T-Var. 타입 환경이 [x]를 [t]에 연결한다면 그 환경에서 [x]의 타입은 [t]다.
--
--     - T-Abs: if [e] has type [t2] in a typing environment that binds [x] to
--       [t1], then the function [fun (x : t1) => e], created by abstracting [x],
--       has type [t1 -> t2].
-- - T-Abs. [x]를 [t1]에 연결한 타입 환경에서 [e]의 타입이 [t2]라면, [x]를 추상화해 만든 함수
-- [fun (x : t1) => e]의 타입은 [t1 -> t2]다.
--
--     - T-App: if [e1] is a function with type [t1 -> t2] and [e2] has type [t1],
--       then applying [e1] to input [e2] yields an output of type [t2]. *)
-- - T-App. [e1]이 타입 [t1 -> t2]의 함수이고 [e2]의 타입이 [t1]이라면, [e1]을 입력 [e2]에 적용한
-- 결과의 타입은 [t2]다.
--
-- (** As a simple representation of partial maps, we use an _association list_,
--     that is, a list of pairs, where the first component of the pair is a _key_
--     and the second component is the value to which that key is bound. For
--     simplicity, we omit any checking to prohibit duplicate keys. *)
-- 부분 맵은 간단히 _연관 리스트_로 표현한다. 연관 리스트는 쌍들의 리스트이며, 각 쌍의 첫 번째
-- 원소는 _키_, 두 번째 원소는 그 키에 연결된 값이다. 여기서는 간결성을 위해 중복 키를 막는 검사를
-- 생략한다.
--
-- Definition tenv := list (string * type).
--
-- (** The type system inference rules are straightforward to formalize in Rocq. *)
-- 이 타입 체계의 추론 규칙은 Rocq에서 다음과 같이 형식화할 수 있다.
--
-- Inductive hastype : tenv -> expr -> type -> Prop :=
--   | t_var : forall E x t,
--       In (x, t) E ->
--       hastype E (var x) t
--   | t_abs : forall E x t1 e t2,
--       hastype ((x, t1) :: E) e t2 ->
--       hastype E (abs x t1 e) (arrow t1 t2)
--   | t_app : forall E e1 t1 t2 e2,
--       hastype E e1 (arrow t1 t2) ->
--       hastype E e2 t1 ->
--       hastype E (app e1 e2) t2.

abbrev TEnv := List (String × Ty)
inductive HasType : TEnv → Expr → Ty → Prop where
  | var : (x,t) ∈ env → HasType env (.var x) t
  | abs : HasType ((x,t)::env) e u → HasType env (.abs x t e) (.arrow t u)
  | app : HasType env f (.arrow t u) → HasType env e t → HasType env (.app f e) u

--
-- (** The example programs given above are all well-typed. Our [by_assumption]
--     tactic continues to work equally well for association lists. *)
-- 앞에서 예로 든 프로그램에는 모두 타입을 부여할 수 있다. 앞서 정의한 [by_assumption] 전술은 연관
-- 리스트에도 그대로 쓸 수 있다.
--
-- Example e_I_typable :
--   hastype [] e_I (arrow (tvar "T") (tvar "T")).
-- (*
--         ---------------------------- (t-var)
--                x : T |- x : T
--         ---------------------------- (t-abs)
--         |- fun (x : T) => x : T -> T
-- *)
-- Proof.
--   unfold e_I. apply t_abs. by_assumption.
-- Qed.
--
-- Example e_K_typable :
--   hastype [] e_K (arrow (tvar "T") (arrow (tvar "U") (tvar "T"))).
-- (*
--       ------------------------------------------------ (t-var)
--                    x : T, y : U |- x : T
--       ------------------------------------------------ (t-abs)
--             x : T |- fun (y : U) => x : U -> T
--       ------------------------------------------------ (t-abs)
--       |- fun (x : T) => fun (y : U) => x : T -> U -> T
-- *)
-- Proof.
--   (* WORKED IN CLASS *)
--   unfold e_K. apply t_abs. apply t_abs. by_assumption.
-- Qed.
--
-- (** **** Exercise: 2 stars, standard (e_S_typable) *)
-- **** 연습문제: 별 2개, 표준 (e_S_typable)
--
-- (** Show that the third example program from above is typable.
--     Tip: try drawing out the proof on paper first. *)
-- 앞에서 세 번째로 제시한 프로그램에 타입을 부여할 수 있음을 보여라. 먼저 종이에 증명 트리를 그려
-- 보면 도움이 된다.
--
-- Theorem e_S_typable :
--   hastype [] e_S
--     (arrow (arrow (tvar "T") (arrow (tvar "U") (tvar "V")))
--            (arrow (arrow (tvar "T") (tvar "U"))
--                   (arrow (tvar "T") (tvar "V")))).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (more_typable_programs) *)
-- **** 연습문제: 별 3개, 표준 (more_typable_programs)
--

theorem e_I_typable : HasType [] e_I (.arrow (.tvar "T") (.tvar "T")) := .abs (.var (by decide))
theorem e_K_typable : HasType [] e_K (.arrow (.tvar "T") (.arrow (.tvar "U") (.tvar "T"))) :=
  .abs (.abs (.var (by decide)))
theorem e_S_typable :
    HasType [] e_S (arrow (arrow (tvar "T") (arrow (tvar "U") (tvar "V")))
      (arrow (arrow (tvar "T") (tvar "U")) (arrow (tvar "T") (tvar "V")))) := by sorry

-- Definition prog_B :=
--   (abs "g" (arrow (tvar "Y") (tvar "Z"))
--     (abs "f" (arrow (tvar "X") (tvar "Y"))
--       (abs "x" (tvar "X")
--         (app (var "g") (app (var "f") (var "x")))))).
--
-- Theorem prog_B_typable : exists (T : type),
--   hastype [] prog_B T.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Definition prog_C :=
--   (abs "f" (arrow (tvar "X") (arrow (tvar "Y") (tvar "Z" )))
--     (abs "y" (tvar "Y")
--       (abs "x" (tvar "X")
--         (app (app (var "f") (var "x")) (var "y"))))).
--
-- Theorem prog_C_typable : exists (T : type),
--   hastype [] prog_C T.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Definition prog_W_type :=
--   arrow (arrow (tvar "X") (arrow (tvar "X") (tvar "Y")))
--         (arrow (tvar "X") (tvar "Y")).
--
-- Theorem prog_W_typable : exists (e : expr),
--   hastype [] e prog_W_type.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

def prog_B : Expr :=
  abs "g" (arrow (tvar "Y") (tvar "Z")) (abs "f" (arrow (tvar "X") (tvar "Y"))
    (abs "x" (tvar "X") (app (var "g") (app (var "f") (var "x")))))
theorem prog_B_typable : ∃ t, HasType [] prog_B t := by sorry
def prog_C : Expr :=
  abs "f" (arrow (tvar "X") (arrow (tvar "Y") (tvar "Z"))) (abs "y" (tvar "Y")
    (abs "x" (tvar "X") (app (app (var "f") (var "x")) (var "y"))))
theorem prog_C_typable : ∃ t, HasType [] prog_C t := by sorry
def prog_W_type := arrow (arrow (tvar "X") (arrow (tvar "X") (tvar "Y"))) (arrow (tvar "X") (tvar "Y"))
theorem prog_W_typable : ∃ e, HasType [] e prog_W_type := by sorry

-- (** [] *)
--
-- (* ################################################################# *)
-- (** * The Correspondence *)
-- * 대응
--
-- (** Using the formalizations of provability and typability, we can now
--     make the Curry-Howard correspondence precise. Rather than treating it
--     as an informal analogy, we will compare the inference rules of the
--     proof system with those of the type system.
-- 증명 가능성과 타입 부여 가능성을 형식화했으니 이제 커리-하워드 대응을 정확하게 기술할 수 있다.
-- 두 개념이 어떻게 닮았는지 비유하는 데서 나아가 증명 체계와 타입 체계의 추론 규칙을 직접 비교해
-- 보자.
--
--     The key idea is that each logical rule has a corresponding typing rule,
--     and that typing derivations can be viewed as proof derivations with
--     additional computational content. To see this, we examine the rules
--     side by side and observe how they express the same underlying structure. *)
-- 각 논리 규칙에는 그에 대응하는 타입 규칙이 있다. 타입을 유도하는 과정은 증명을 유도하는 과정에
-- 계산에 관한 정보가 더해진 것으로 볼 수 있다. 두 체계의 규칙을 나란히 놓고, 같은 구조가 어떻게
-- 나타나는지 살펴보자.
--
-- (* ================================================================= *)
-- (** ** Arrow Elimination *)
-- ** 화살표 제거
--
-- (** First, consider the rules that involve eliminating an arrow, whether it's a
--     function type arrow or an implication arrow: *)
-- 먼저 함수 타입의 화살표와 함의의 화살표를 제거하는 규칙을 살펴보자.
--
-- (**
--
--         E |- e1 : t1 -> t2    E |- e2 : t1
--         ---------------------------------- (t-app)
--                 E |- e1 e2 : t2
--
--             A |- p -> q         A |- p
--         ---------------------------------- (implies elim)
--                      A |- q
--
-- *)
--
-- (** Observe what happens if we erase from [t-app] everything between
--     each turnstile [|-] (exclusive) and colon (inclusive): *)
-- [t-app]의 각 판단에서 턴스타일 [|-] 바로 뒤부터 콜론까지 지워 보자. 턴스타일은 남기고 콜론은
-- 지운다.
--
-- (**
--
--             E |- t1 -> t2       E |- t1
--         ---------------------------------- (t-app-erased)
--                      E |- t2
--
--             A |- p -> q         A |- p
--         ---------------------------------- (implies elim)
--                      A |- q
--
-- *)
--
-- (** The resulting rule (even if it is no longer a well-formed typing rule)
--     looks _exactly_ like [implies elim]. This is no accident!
-- 지우고 난 규칙은 더 이상 올바른 타입 규칙의 형태를 갖추지 않더라도 [implies elim]과 _정확히_
-- 같은 모양이다. 우연히 닮은 것이 아니다.
--
--     Recall that we can think of implication as a transformation: it takes a
--     proof of [p] and transforms it into a proof of [q]. Likewise, an arrow type
--     is a transformation: it takes an input of type [t1] and transforms it into
--     an output of type [t2].
-- 함의를 변환으로 볼 수 있다는 점을 떠올려 보자. 함의는 [p]의 증명을 받아 [q]의 증명으로 바꾼다.
-- 화살표 타입도 마찬가지다. 타입 [t1]의 입력을 받아 타입 [t2]의 출력으로 바꾼다.
--
--     The typing rule [t-app] thus is expressing the same idea as the provability
--     rule [implies elimination], but augments it with the code [e1] that
--     accomplishes the transformation. *)
-- 따라서 타입 규칙 [t-app]은 증명 규칙 [implies elimination]과 같은 원리를 표현한다. 여기에 실제로
-- 변환을 수행하는 코드 [e1]이 추가되어 있다.
--
-- (* ================================================================= *)
-- (** ** Arrow Introduction *)
-- ** 화살표 도입
--
-- (** Second, consider the rules that involve introducing an arrow: *)
-- 두 번째로 화살표를 도입하는 규칙을 살펴보자.
--
-- (**
--
--               E, x : t1 |- e : t2
--         --------------------------------- (t-abs)
--         E |- fun (x : t1) => e : t1 -> t2
--
--                     A, p |- q
--         --------------------------------- (implies intro)
--                    A |- p -> q
--
-- *)
--
-- (** As before, if we erase the programs from [t-abs], we obtain a rule
--     that looks exactly like [implies introduction]: *)
-- 앞에서처럼 [t-abs]에서 프로그램 부분을 지우면 [implies introduction]과 모양이 같은 규칙이
-- 남는다.
--
-- (**
--
--                    E, t1 |- t2
--         --------------------------------- (t-abs-erased)
--                   E |- t1 -> t2
--
--                     A, p |- q
--         --------------------------------- (implies intro)
--                    A |- p -> q
-- *)
--
-- (** Again, this is no accident. Both express the idea of how to create a
--     transformer, whether that is an implication or a function. The typing rule
--     [t-abs] is just more explicit by providing the code [fun (x : t1) => e]
--     that implements the transformation. *)
-- 여기에도 같은 이유가 있다. 두 규칙 모두 변환을 만드는 방법을 설명한다. 한쪽에서는 함의를 만들고
-- 다른 쪽에서는 함수를 만든다. 타입 규칙 [t-abs]에서는 그 변환을 구현하는 코드 [fun (x : t1) => e]까지
-- 명시한다.
--
-- (* ================================================================= *)
-- (** ** Assumptions *)
-- ** 가정
--
-- (** Third and finally, consider the rules that involve assumptions, and the
--     erasure of the typing rule: *)
-- 세 번째이자 마지막으로, 가정을 사용하는 규칙과 타입 규칙에서 프로그램을 지운 결과를 살펴보자.
--
-- (**
--
--         ----------------- (t-var)
--         E, x : t |- x : t
--
--         ----------------- (t-var-erased)
--             E, t |- t
--
--         ----------------- (axiom)
--             A, p |- p
--
-- *)
--
-- (** Again, [t-var-erased] looks exactly like its logical companion [axiom].
--     The rules are expressing the same basic principle of reasoning "by
-- 여기서도 [t-var-erased]는 그에 대응하는 논리 규칙 [axiom]과 모양이 정확히 같다. 둘 다 가정을
-- 근거로 추론한다는 같은 원리를 표현한다.
--     assumption." *)
--
-- (* ================================================================= *)
-- (** ** Proving the Correspondence *)
-- ** 대응의 증명
--
-- (** We saw above that by erasing programs from typability rules, we are
--     left essentially with provability rules. Thus, any derivation of
--     the type of a program also establishes a derivation of the provability
--     of a corresponding proposition. *)
-- 앞에서 타입 규칙의 프로그램 부분을 지우면 사실상 증명 규칙이 남는다는 점을 확인했다. 따라서 어떤
-- 프로그램의 타입을 유도하는 과정은 그에 대응하는 명제를 증명하는 과정도 제공한다.
--
-- (** For example, here is a derivation of the type [X -> (Y -> X)] of a program:
-- 예를 들어 다음은 한 프로그램에 타입 [X -> (Y -> X)]를 부여하는 유도 과정이다.
--
--         ------------------------------------------------- (t-var)
--                          x:X, y:Y |- x : X
--         ------------------------------------------------- (t-abs)
--                   x:X |- fun (y:Y) => x : Y -> X
--         ------------------------------------------------- (t-abs)
--         |- fun (x:X) => (fun (y:Y) => x)) : X -> (Y -> X)
--
-- And by erasing the code from that derivation we are left with a derivation
-- of the provability of [X -> (Y -> X)]:
-- 이 유도 과정에서 코드를 지우면 [X -> (Y -> X)]가 증명 가능함을 보이는 유도 과정이 남는다.
--
--         ---------------- (axiom)
--             X, Y |- X
--         ---------------- (implies introduction)
--           X |- Y -> X
--         ---------------- (implies introduction)
--         |- X -> (Y -> X)
--
-- *)
--
-- (** Therefore, our logical proof system rules are in a correspondence with our
--     type system rules:
-- 따라서 논리의 증명 규칙과 타입 규칙은 다음과 같이 대응한다.
--
--     - [axiom] corresponds to [t_var].
-- - [axiom]은 [t_var]에 대응한다.
--
--     - [implies_intro] corresponds to [t_abs].
-- - [implies_intro]는 [t_abs]에 대응한다.
--
--     - [implies_elim] corresponds to [t_app].
-- - [implies_elim]은 [t_app]에 대응한다.
--
--     And therefore there is a correspondence between logical connectives and
--     programming language features:
-- 여기에서 논리 연결자와 프로그래밍 언어 기능 사이의 대응도 얻는다.
--
--     - _Propositional variables_ correspond to _program variables_.
-- - _명제 변수_는 _프로그램 변수_에 대응한다.
--
--     - _Implication_ corresponds to _functions and application_.
-- - _함의_는 _함수와 함수 적용_에 대응한다.
--
--     *)
--
-- (** There is a small mismatch, however, between our data structures for
--     types and propositions. We can use the following function to
--     convert a type to a proposition: *)
-- 다만 타입과 명제를 나타내는 자료 구조에는 약간의 차이가 있다. 다음 함수를 사용하면 타입을 명제로
-- 바꿀 수 있다.
--
-- Fixpoint proposition_of_type (t : type) : proposition :=
--   match t with
--   | tvar x => atom x
--   | arrow t1 t2 =>
--     implies (proposition_of_type t1) (proposition_of_type t2)
--   end.
--

def proposition_of_type : Ty → Formula
  | .tvar s => .atom s
  | .arrow a b => .implies (proposition_of_type a) (proposition_of_type b)

-- Example pot_XY :
--   proposition_of_type
--     (arrow (tvar "X") (arrow (tvar "Y") (tvar "X")))
--   =
--     (implies (atom "X") (implies (atom "Y") (atom "X"))).
-- Proof. reflexivity. Qed.
--
-- (** With the help of that function, we can convert a type environment into a
--     list of assumptions: *)
-- 이 함수를 이용해 타입 환경도 가정의 리스트로 바꿀 수 있다.
--
-- Definition assumptions_of_tenv (E : tenv) : list proposition :=
--   map proposition_of_type (map snd E).
--
-- Example aot_XY :
--   assumptions_of_tenv
--     [("x"%string, tvar "X"); ("y"%string, tvar "Y")]
--   =
--     [atom "X"; atom "Y"].
-- Proof. reflexivity. Qed.

def assumptions_of_tenv (env : TEnv) := env.map (fun v => proposition_of_type v.2)
theorem pot_XY : proposition_of_type (arrow (tvar "X") (arrow (tvar "Y") (tvar "X"))) =
    implies (atom "X") (implies (atom "Y") (atom "X")) := rfl
theorem aot_XY : assumptions_of_tenv [("x", tvar "X"), ("y", tvar "Y")] = [atom "X", atom "Y"] := rfl

--
-- (** **** Exercise: 2 stars, standard (in_snd) *)
-- **** 연습문제: 별 2개, 표준 (in_snd)
--
-- (** The following lemma should be useful in the main theorem below. Hint: proceed by
--     induction on [l]. *)
-- 다음 보조정리는 아래의 주정리를 증명할 때 쓰인다. 힌트: [l]에 대한 귀납법을 사용한다.
--
-- Lemma in_snd : forall (X Y Z : Type) (x : X) (y : Y) (f : Y -> Z) (l : list (X*Y)),
--   In (x, y) l -> In (f y) (map f (map snd l)).
-- Proof. (* FILL IN HERE *) Admitted.
--

theorem in_snd {x : α} {y : β} (f : β → γ) (l : List (α × β)) :
    (x,y) ∈ l → f y ∈ (l.map Prod.snd).map f := by sorry

-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (curry_howard) *)
-- **** 연습문제: 별 3개, 표준 (curry_howard)
--
-- (** At last we can state the first of two main theorems of the Curry-Howard
--     correspondence: if [E |- e : t] then [E |- t] after applying appropriate
--     conversion functions to [E] and [t]. That is, a derivation of typability for a
--     program also yields a derivation of provability for a proposition.
--     (We return to the second of the two main theorems at the end of the chapter.)
-- 이제 커리-하워드 대응에 관한 두 주요 정리 중 첫 번째를 서술할 수 있다. [E |- e : t]가 성립하면
-- [E]와 [t]에 각각 적절한 변환 함수를 적용한 뒤 [E |- t]가 성립한다. 즉 프로그램에 타입을 부여하는
-- 유도 과정으로부터 명제의 증명을 얻을 수 있다. 두 번째 주요 정리는 이 장의 끝에서 다룬다.
--
--     Hint: proceed by induction on the evidence for [hastype]. *)
-- 힌트: [hastype]의 증거에 대한 귀납법을 사용하라.
--
-- Theorem curry_howard : forall E e t,
--   hastype E e t ->
--   provable (assumptions_of_tenv E) (proposition_of_type t).
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- End Implicational.

theorem curry_howard : HasType env e t → Provable (assumptions_of_tenv env) (proposition_of_type t) := by sorry
end Implicational

--
-- (* ################################################################# *)
-- (** * Extending the Correspondence to Larger Systems *)
-- * 더 큰 체계로 대응 확장하기
--
-- Module Propositional.

namespace Propositional

--
-- (* ================================================================= *)
-- (** ** Logic: Adding Conjunction and Disjunction *)
-- ** 논리에 논리곱과 논리합 추가하기
--
-- (** Now we extend the development to a full propositional logic with conjunction
--     and disjunction. *)
-- 이제 논리곱과 논리합을 포함하는 온전한 명제 논리로 확장한다.
--
-- Inductive proposition :=
--   | atom (id : string)
--   | implies (p q : proposition)
--   | and (p q : proposition)
--   | or (p q : proposition)
--   | false.
--
-- Definition not (f : proposition) : proposition :=
--   implies f false.
--
-- Definition true : proposition :=
--   implies false false.
--
-- Definition iff (p q : proposition) :=
--   and (implies p q) (implies q p).
--

inductive Formula where
  | atom (name : String)
  | implies (p q : Formula)
  | conj (p q : Formula)
  | disj (p q : Formula)
  | bot
  deriving DecidableEq
open Formula
def neg (p : Formula) := implies p bot
def truth := implies bot bot
def equiv (p q : Formula) := conj (implies p q) (implies q p)

-- (** The new proof system rules are as follows: *)
-- 새 증명 체계의 규칙은 다음과 같다.
--
-- (**
--
--         A |- p   A |- q
--         --------------- (and intro)
--           A |- p /\ q
--
--         A |- p /\ q
--         ----------- (and elim L)
--           A |- p
--
--         A |- p /\ q
--         ----------- (and elim R)
--           A |- q
--
--           A |- p
--         ----------- (or intro L)
--         A |- p \/ q
--
--           A |- q
--         ----------- (or intro R)
--         A |- p \/ q
--
--         A, p |- r    A, q |- r    A |- p \/ q
--         ------------------------------------- (or elim)
--                       A |- r
--
-- *)
--
-- (** The new rules can be interpreted as follows:
-- 새 규칙은 다음과 같이 해석할 수 있다.
--
--     - And introduction: if it is possible to prove both [p] and [q] from
--       [A], then it follows that [p /\ q] is provable from [A]. That is,
--       a proof of a conjunction consists of a proof of each component.
-- - 논리곱 도입. [A]로부터 [p]와 [q]를 모두 증명할 수 있다면 [A]로부터 [p /\ q]를 증명할 수 있다.
-- 곧 논리곱의 증명은 각 성분의 증명으로 이루어진다.
--
--     - And elimination (left): if it is possible to prove [p /\ q] from [A],
--       then it follows that [p] is provable from [A]. That is, from a proof
--       of a conjunction, we can extract its first component.
-- - 논리곱 제거(왼쪽). [A]로부터 [p /\ q]를 증명할 수 있다면 [A]로부터 [p]를 증명할 수 있다. 즉
-- 논리곱의 증명에서 첫 번째 성분을 꺼낼 수 있다.
--
--     - And elimination (right): if it is possible to prove [p /\ q] from [A],
--       then it follows that [q] is provable from [A].
-- - 논리곱 제거(오른쪽). [A]로부터 [p /\ q]를 증명할 수 있다면 [A]로부터 [q]를 증명할 수 있다.
--
--     - Or introduction (left): if it is possible to prove [p] from [A], then
--       it follows that [p \/ q] is provable from [A]. That is, to prove a
--       disjunction, it suffices to prove one of its components and identify
--       which component we proved (by choosing the left vs. right rule).
-- - 논리합 도입(왼쪽). [A]로부터 [p]를 증명할 수 있다면 [A]로부터 [p \/ q]를 증명할 수 있다. 곧
-- 논리합을 증명할 때는 한쪽 성분을 증명하고, 왼쪽과 오른쪽 중 어느 쪽 규칙을 적용했는지로 그
-- 성분을 표시하면 충분하다.
--
--     - Or introduction (right): if it is possible to prove [q] from [A], then
--       it follows that [p \/ q] is provable from [A].
-- - 논리합 도입(오른쪽). [A]로부터 [q]를 증명할 수 있다면 [A]로부터 [p \/ q]를 증명할 수 있다.
--
--     - Or elimination: if from [A, p] we can prove [r], and from [A, q] we can
--       prove [r], and we also have a proof of [p \/ q] from [A], then it follows
--       that [r] is provable from [A]. That is, to use a proof of a disjunction,
--       we must consider both cases -- assuming [p] and assuming [q] -- and show
--       that the same conclusion [r] follows in each case. *)
-- - 논리합 제거. [A, p]에서 [r]을 증명할 수 있고 [A, q]에서도 [r]을 증명할 수 있으며 [A]에서
-- [p \/ q]의 증명을 얻었다면, [A]로부터 [r]을 증명할 수 있다. 논리합의 증명을 사용할 때는 [p]를
-- 가정한 경우와 [q]를 가정한 경우를 모두 살펴서 각 경우에 같은 결론 [r]이 나온다는 것을 보여야
-- 한다.
--
-- (** We formalize those as follows. *)
-- 이 규칙들을 다음과 같이 형식화한다.
--
-- Inductive provable : list proposition -> proposition -> Prop :=
--   (* The first four rules were part of our previous development. *)
-- 처음 네 규칙은 앞에서 정의했다.
--   | axiom : forall A p,
--       In p A ->
--       provable A p
--   | implies_intro : forall A p q,
--       provable (p :: A) q ->
--       provable A (implies p q)
--   | implies_elim : forall A p q,
--       provable A (implies p q) ->
--       provable A p ->
--       provable A q
--   | false_elim : forall A p,
--       provable A false ->
--       provable A p
--   (* The next six rules are new. *)
-- 다음 여섯 규칙은 새로 도입한다.
--   | and_intro : forall A p q,
--       provable A p ->
--       provable A q ->
--       provable A (and p q)
--   | and_elim_L : forall A p q,
--       provable A (and p q) ->
--       provable A p
--   | and_elim_R : forall A p q,
--       provable A (and p q) ->
--       provable A q
--   | or_intro_L : forall A p q,
--       provable A p ->
--       provable A (or p q)
--   | or_intro_R : forall A p q,
--       provable A q ->
--       provable A (or p q)
--   | or_elim : forall A p q r,
--       provable (p :: A) r ->
--       provable (q :: A) r ->
--       provable A (or p q) ->
--       provable A r.

inductive Provable : List Formula → Formula → Prop where
  | hyp : p ∈ a → Provable a p
  | intro : Provable (p::a) q → Provable a (.implies p q)
  | elim : Provable a (.implies p q) → Provable a p → Provable a q
  | absurd : Provable a .bot → Provable a p
  | andI : Provable a p → Provable a q → Provable a (.conj p q)
  | andL : Provable a (.conj p q) → Provable a p
  | andR : Provable a (.conj p q) → Provable a q
  | orL : Provable a p → Provable a (.disj p q)
  | orR : Provable a q → Provable a (.disj p q)
  | orE : Provable (p::a) r → Provable (q::a) r → Provable a (.disj p q) → Provable a r

--
-- Ltac by_assumption :=
--   constructor;
--   repeat match goal with
--   | |- In ?p (?h :: ?t) => simpl
--   | |- (?x = ?y) \/ ?p => first [left; reflexivity | right]
--   | |- False => idtac "by_assumption failed: not in assumptions"; fail
--   end.
--

local macro "by_assumption" : tactic => `(tactic| exact Provable.hyp (by simp))

-- (** **** Exercise: 2 stars, standard (false_iff_inconsistency) *)
-- **** 연습문제: 별 2개, 표준 (false_iff_inconsistency)
--
-- (** Prove that [false] is equivalent to an inconsistency. *)
-- [false]가 모순과 동치임을 증명하라.
--
-- Theorem false_iff_inconsistency : forall (p : proposition),
--   provable [] (iff false (and p (not p))).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (and_comm) *)
-- **** 연습문제: 별 2개, 표준 (and_comm)
--
-- (** Prove that [and] is commutative. *)
-- [and]의 교환 법칙을 증명하라.
--
-- Theorem and_comm : forall (p q : proposition),
--   provable [] (iff (and p q) (and q p)).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (or_comm) *)
-- **** 연습문제: 별 2개, 표준 (or_comm)
--
-- (** Prove that [or] is commutative. *)
-- [or]의 교환 법칙을 증명하라.
--
-- Theorem or_comm : forall (p q : proposition),
--   provable [] (iff (or p q) (or q p)).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (and_distr_or) *)
-- **** 연습문제: 별 3개, 표준 (and_distr_or)
--
-- (** Prove that [and] distributes over [or]. *)
-- [and]가 [or]에 대해 분배됨을 증명하라.
--
-- Theorem and_distr_or : forall (p q r : proposition),
--   provable [] (iff (and p (or q r)) (or (and p q) (and p r))).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, optional (or_distr_and) *)
-- **** 연습문제: 별 3개, 표준, 선택 (or_distr_and)
--
-- (** Prove that [or] distributes over [and]. *)
-- [or]가 [and]에 대해 분배됨을 증명하라.
--
-- Theorem or_distr_and : forall (p q r : proposition),
--   provable [] (iff (or p (and q r)) (and (or p q) (or p r))).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)

theorem false_iff_inconsistency (p : Formula) : Provable [] (equiv bot (conj p (neg p))) := by sorry
theorem and_comm (p q : Formula) : Provable [] (equiv (conj p q) (conj q p)) := by sorry
theorem or_comm (p q : Formula) : Provable [] (equiv (disj p q) (disj q p)) := by sorry
theorem and_distr_or (p q r : Formula) :
    Provable [] (equiv (conj p (disj q r)) (disj (conj p q) (conj p r))) := by sorry
theorem or_distr_and (p q r : Formula) :
    Provable [] (equiv (disj p (conj q r)) (conj (disj p q) (disj p r))) := by sorry

--
-- (* ================================================================= *)
-- (** ** Programs: Adding Products, Sums, and the Empty Type *)
-- ** 프로그램에 곱 타입, 합 타입, 빈 타입 추가하기
--
-- (** Next we extend our programming language to have pairs and variants.
-- 이제 프로그래밍 언어에 쌍과 변형값을 추가한다.
--
--     A _pair_ is just like the two-element pairs we've previously used in Rocq,
--     e.g., [(1, true)]. Each component of the pair has a potentially different
--     type. The type of a pair is a [product]. Informally, we write a product
--     type as [t1 * t2]. We introduce _projection_ functions [fst] and [snd] to
--     return the first and second components of pairs.
-- _쌍_은 앞서 Rocq에서 사용한 [(1, true)]처럼 두 원소를 묶은 값이다. 두 원소의 타입은 서로 달라도
-- 된다. 쌍의 타입은 [product], 곧 곱 타입이며, 보통 [t1 * t2]로 쓴다. 쌍에서 첫 번째 원소와 두
-- 번째 원소를 꺼내는 _사영_ 함수 [fst]와 [snd]도 도입한다.
--
--     A _variant_ is like the following Rocq type:
-- _변형값_은 Rocq의 다음 타입과 비슷하다.
--
--         Inductive sum (T1 T2 : Type) :=
--         | inl : T1 -> sum T1 T2
--         | inr : T2 -> sum T1 T2.
--
--     That is, it has two constructors named [inl] and [inr]. These are so-called
--     _injection_ functions that take a single value and inject it into the [sum]
--     type. The [l] and [r] stand for "left" and "right", i.e., whether the type
--     is [T1] on the left of the sum, or [T2] on the right. A value of a sum type
--     is thus a value of either type [T1] or [T2], along with a tag (the
--     constructor) to say which type it came from. Informally we write a sum type
--     as [T1 + T2].
-- 이 타입에는 [inl]과 [inr]이라는 두 생성자가 있다. 둘 다 값 하나를 받아 [sum], 곧 합 타입의
-- 값으로 만드는 _주입_ 함수다. 이름의 [l]과 [r]은 왼쪽과 오른쪽을 뜻한다. 왼쪽은 합의 왼편에 놓인
-- 타입 [T1], 오른쪽은 오른편에 놓인 타입 [T2]를 가리킨다. 합 타입의 값은 [T1] 또는 [T2]에 속하는
-- 값에 어느 쪽에서 왔는지 알려 주는 태그, 곧 생성자를 붙인 것이다. 합 타입은 보통 [T1 + T2]로
-- 쓴다.
--
--     To make use of a [sum], we add a [case] expression, which says how to
--     compute a result based on whether the value being examined is tagged with
--     [inl] or [inr]. Informally, we notate it as
-- [sum]의 값을 사용할 수 있도록 [case] 식을 추가한다. 이 식은 조사할 값의 태그가 [inl]인지 [inr]인지에
-- 따라 결과를 어떻게 계산할지 지정한다. 보통 다음과 같이 쓴다.
--
--         case e of (x1 : t1) => e1 | (x2 : t2) => e2 end
--
--     That is much like the following Rocq expression:
-- 이는 Rocq의 다음 식과 매우 비슷하다.
--
--         match e with (x1 : t1) => e1 | (x2 : t2) => e2 end
--
--     In fact we would happily use "match" as the name for it, but that word is
--     reserved by Rocq. The type annotations are required for our [case]
--     expression so that we can avoid any worries about type inference or
--     reconstruction.
-- 이 구문의 이름도 “match”로 정할 수 있으면 좋겠지만, Rocq에서 이미 예약한 단어다. 여기서 정의하는
-- [case] 식에는 타입 표기를 반드시 넣는다. 그러면 타입 추론이나 타입 재구성까지 고려할 필요가
-- 없다.
--
--     We also take this opportunity to introduce a new type and expression that
--     we will need much later on to complete the second of the main Curry-Howard
--     theorems. We introduce the _empty_ type, which has no values. It
--     corresponds to the [false] proposition.
-- 훗날 커리-하워드 대응의 두 번째 주요 정리를 완성하는 데 필요한 타입과 식도 이때 도입한다. 먼저
-- _빈 타입_에는 값이 하나도 없다. 이 타입은 명제 [false]에 대응한다.
--
--     And, we introduce the [magic] program, where [magic t e] is "magically" an
--     expression of type [t] as long as [e : empty] -- which of course is
--     impossible, since there are no values of the [empty] type. The [magic]
--     program somewhat resembles a type cast, except that type casts in some
--     languages allow arbitrary casting without justification, whereas [magic] is
--     justified by an impossible premise (a value of the empty type). *)
-- 이어서 프로그램 [magic]을 도입한다. [e : empty]이기만 하면 [magic t e]는 ‘마법처럼’ 타입 [t]의
-- 식이 된다. 물론 [empty] 타입에는 값이 없으므로 그런 값을 얻을 수는 없다. [magic]은 얼핏 타입
-- 캐스트와 닮았다. 다만 어떤 언어에서는 아무 근거 없이 임의의 캐스트를 허용하지만, [magic]의
-- 근거는 빈 타입의 값이 있다는 불가능한 전제다.
--
-- Inductive type :=
--   | tvar (id : string)
--   | arrow (t1 t2 : type)
--   | product (t1 t2 : type)
--   | sum (t1 t2 : type)
--   | empty.
--

inductive Ty where
  | tvar (name : String)
  | arrow (dom cod : Ty)
  | prod (a b : Ty)
  | sum (a b : Ty)
  | empty

-- Inductive expr :=
--   | var (id : string)
--   | abs (id : string) (t : type) (e : expr)
--   | app (e1 e2 : expr)
--   | magic (t : type) (e : expr)
--   | pair (e1 e2 : expr)
--   | fst (e : expr)
--   | snd (e : expr)
--   | inl (e1 : expr)
--   | inr (e2 : expr)
--   | case (e : expr) (id1 : string) (t1 : type) (e1 : expr)
--                     (id2 : string) (t2 : type) (e2 : expr).
--

inductive Expr where
  | var (name : String)
  | abs (name : String) (ty : Ty) (body : Expr)
  | app (f arg : Expr)
  | magic (t : Ty) (e : Expr)
  | pair (x y : Expr)
  | fst (e : Expr)
  | snd (e : Expr)
  | inl (e : Expr)
  | inr (e : Expr)
  | casesOnSum (e : Expr) (x : String) (t : Ty) (left : Expr) (y : String) (u : Ty) (right : Expr)

-- (** The new type system rules are as follows: *)
-- 새 타입 규칙은 다음과 같다.
--
-- (**
--
--           E |- e : empty
--         ------------------ (t-magic)
--         E |- magic t e : t
--
--         E |- e1 : t1    E |- e2 : t2
--         ---------------------------- (t-pair)
--         E |- pair e1 e2 : t1 * t2
--
--         E |- e : t1 * t2
--         ---------------- (t-fst)
--         E |- fst e : t1
--
--         E |- e : t1 * t2
--         ---------------- (t-snd)
--         E |- snd e : t2
--
--               E |- e : t1
--         -------------------- (t-inl)
--         E |- inl e : t1 + t2
--
--               E |- e : t2
--         -------------------- (t-inr)
--         E |- inr e : t1 + t2
--
--         E |- e : t1 + t2   E, x1:t1 |- e1 : t   E, x2:t2 |- e2 : t
--         ---------------------------------------------------------- (t-case)
--         E |- case e of (x1 : t1) => e1 | (x2 : t2) => e2 end : t
--
-- *)
--
-- (** The new rules can be interpreted as follows:
-- 새 규칙은 다음과 같이 해석할 수 있다.
--
--     - T-Magic: if [e] has type [empty], then [magic t e] has type [t] for
--       any [t]. That is, from an impossible value (one of type [empty]),
--       we can produce a value of any type.
-- - T-Magic. [e]의 타입이 [empty]라면 임의의 [t]에 대해 [magic t e]의 타입은 [t]다. 존재할 수 없는
-- 값, 곧 [empty] 타입의 값이 있다면 어떤 타입의 값이든 만들 수 있다는 뜻이다.
--
--     - T-Pair: if [e1] has type [t1] and [e2] has type [t2], then the pair
--       [pair e1 e2] has type [t1 * t2]. That is, a pair packages together
--       two values, one of each type.
-- - T-Pair. [e1]의 타입이 [t1]이고 [e2]의 타입이 [t2]라면 쌍 [pair e1 e2]의 타입은 [t1 * t2]다.
-- 쌍은 각 타입의 값을 하나씩 가져와 묶는다.
--
--     - T-Fst: if [e] has type [t1 * t2], then [fst e] has type [t1].
--       That is, from a pair, we can extract its first component.
-- - T-Fst. [e]의 타입이 [t1 * t2]라면 [fst e]의 타입은 [t1]이다. 쌍에서 첫 번째 원소를 꺼내는
-- 규칙이다.
--
--     - T-Snd: if [e] has type [t1 * t2], then [snd e] has type [t2].
--       That is, from a pair, we can extract its second component.
-- - T-Snd. [e]의 타입이 [t1 * t2]라면 [snd e]의 타입은 [t2]다. 쌍에서 두 번째 원소를 꺼내는
-- 규칙이다.
--
--     - T-Inl: if [e] has type [t1], then [inl e] has type [t1 + t2] for
--       any type [t2]. That is, we can inject a value into the left side
--       of a sum type.
-- - T-Inl. [e]의 타입이 [t1]이라면 어떤 타입 [t2]에 대해서도 [inl e]의 타입은 [t1 + t2]다. 합
-- 타입의 왼쪽에 값을 주입하는 규칙이다.
--
--     - T-Inr: if [e] has type [t2], then [inr e] has type [t1 + t2] for
--       any type [t1]. That is, we can inject a value into the right side
--       of a sum type.
-- - T-Inr. [e]의 타입이 [t2]라면 어떤 타입 [t1]에 대해서도 [inr e]의 타입은 [t1 + t2]다. 합 타입의
-- 오른쪽에 값을 주입하는 규칙이다.
--
--     - T-Case: if [e] has type [t1 + t2], and if assuming [x1 : t1] we can
--       show that [e1] has type [t], and assuming [x2 : t2] we can show that
--       [e2] has type [t], then the case expression has type [t]. That is,
--       to use a value of sum type, we must consider both possibilities, one
--       for each injection, and ensure that both branches produce the same
--       type of result. *)
-- - T-Case. [e]의 타입이 [t1 + t2]라고 하자. [x1 : t1]을 가정하면 [e1]의 타입이 [t]임을 보일 수
-- 있고, [x2 : t2]를 가정하면 [e2]의 타입도 [t]임을 보일 수 있다면 [case] 식 전체의 타입은 [t]다.
-- 합 타입의 값을 사용하려면 두 주입에 해당하는 경우를 모두 다루고, 두 분기의 결과 타입이 같음을
-- 확인해야 한다.
--
-- (** We formalize those as follows. *)
-- 이 규칙들을 다음과 같이 형식화한다.
--
-- Definition tenv := list (string * type).
--
-- Inductive hastype : tenv -> expr -> type -> Prop :=
--   (* The first three rules were part of our previous development. *)
-- 처음 세 규칙은 앞에서 정의했다.
--   | t_var : forall E x t,
--       In (x, t) E ->
--       hastype E (var x) t
--   | t_abs : forall E x t1 e t2,
--       hastype ((x, t1) :: E) e t2 ->
--       hastype E (abs x t1 e) (arrow t1 t2)
--   | t_app : forall E e1 t1 t2 e2,
--       hastype E e1 (arrow t1 t2) ->
--       hastype E e2 t1 ->
--       hastype E (app e1 e2) t2
--   (* The next seven rules are new. *)
-- 다음 일곱 규칙은 새로 도입한다.
--   | t_magic : forall E e t,
--       hastype E e empty ->
--       hastype E (magic t e) t
--   | t_pair : forall E e1 e2 t1 t2,
--       hastype E e1 t1 ->
--       hastype E e2 t2 ->
--       hastype E (pair e1 e2) (product t1 t2)
--   | t_fst : forall E e t1 t2,
--       hastype E e (product t1 t2) ->
--       hastype E (fst e) t1
--   | t_snd : forall E e t1 t2,
--       hastype E e (product t1 t2) ->
--       hastype E (snd e) t2
--   | t_inl : forall E e t1 t2,
--       hastype E e t1 ->
--       hastype E (inl e) (sum t1 t2)
--   | t_inr : forall E e t1 t2,
--       hastype E e t2 ->
--       hastype E (inr e) (sum t1 t2)
--   | t_case : forall E e x1 t1 e1 x2 t2 e2 t,
--       hastype E e (sum t1 t2) ->
--       hastype ((x1, t1) :: E) e1 t ->
--       hastype ((x2, t2) :: E) e2 t ->
--       hastype E (case e x1 t1 e1 x2 t2 e2) t.

abbrev TEnv := List (String × Ty)
inductive HasType : TEnv → Expr → Ty → Prop where
  | var : (x,t) ∈ env → HasType env (.var x) t
  | abs : HasType ((x,t)::env) e u → HasType env (.abs x t e) (.arrow t u)
  | app : HasType env f (.arrow t u) → HasType env e t → HasType env (.app f e) u
  | magic : HasType env e .empty → HasType env (.magic t e) t
  | pair : HasType env e t → HasType env f u → HasType env (.pair e f) (.prod t u)
  | fst : HasType env e (.prod t u) → HasType env (.fst e) t
  | snd : HasType env e (.prod t u) → HasType env (.snd e) u
  | inl : HasType env e t → HasType env (.inl e) (.sum t u)
  | inr : HasType env e u → HasType env (.inr e) (.sum t u)
  | caseSum : HasType env e (.sum t u) → HasType ((x,t)::env) l v → HasType ((y,u)::env) r v →
      HasType env (.casesOnSum e x t l y u r) v

--
-- (** **** Exercise: 2 stars, standard (swap_product) *)
-- **** 연습문제: 별 2개, 표준 (swap_product)
--
-- (** Show that there exists a program that can swap products. *)
-- 곱의 두 성분을 서로 바꾸는 프로그램이 존재함을 보여라.
--
-- Theorem swap_product :
--   forall (t1 t2 : type), exists (e : expr),
--     hastype [] e (arrow (product t1 t2) (product t2 t1)).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (swap_sum) *)
-- **** 연습문제: 별 2개, 표준 (swap_sum)
--
-- (** Show that there exists a program that can swap sums. *)
-- 합의 왼쪽과 오른쪽을 서로 바꾸는 프로그램이 존재함을 보여라.
--
-- Theorem swap_sum :
--   forall (t1 t2 : type), exists (e : expr),
--     hastype [] e (arrow (sum t1 t2) (sum t2 t1)).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (product_of_sum__sum_of_product) *)
-- **** 연습문제: 별 3개, 표준 (product_of_sum__sum_of_product)
--
-- (** Show that there exists a program that can distribute a product over
--     a sum. *)
-- 합에 대해 곱을 분배하는 프로그램이 존재함을 보여라.
--
-- Theorem product_of_sum__sum_of_product :
--   forall (t1 t2 t3 : type), exists (e : expr),
--     hastype [] e (arrow (product t1 (sum t2 t3))
--                         (sum (product t1 t2) (product t1 t3))).
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)

theorem swap_product (t u : Ty) : ∃ e, HasType [] e (.arrow (.prod t u) (.prod u t)) := by sorry
theorem swap_sum (t u : Ty) : ∃ e, HasType [] e (.arrow (.sum t u) (.sum u t)) := by sorry
theorem product_of_sum__sum_of_product (t u v : Ty) :
    ∃ e, HasType [] e (.arrow (.prod t (.sum u v)) (.sum (.prod t u) (.prod t v))) := by sorry

--
--
-- (* ================================================================= *)
-- (** ** Proving the Extended Correspondence *)
-- ** 확장된 대응 증명하기
--
-- (** The new rules we've added are also in a correspondence:
-- 새로 추가한 규칙들도 서로 대응한다.
--
--     - [false_elim] corresponds to [t_magic].
-- - [false_elim]은 [t_magic]에 대응한다.
--     - [and_intro] corresponds to [t_pair].
-- - [and_intro]는 [t_pair]에 대응한다.
--     - [and_elim_L] corresponds to [t_fst].
-- - [and_elim_L]은 [t_fst]에 대응한다.
--     - [and_elim_R] corresponds to [t_snd].
-- - [and_elim_R]은 [t_snd]에 대응한다.
--     - [or_intro_L] corresponds to [t_inl].
-- - [or_intro_L]은 [t_inl]에 대응한다.
--     - [or_intro_R] corresponds to [t_inr].
-- - [or_intro_R]은 [t_inr]에 대응한다.
--     - [or_elim] corresponds to [t_case].
-- - [or_elim]은 [t_case]에 대응한다.
--
--     And therefore there is an extended correspondence between logical connectives
--     and programming language features:
-- 이에 따라 논리 연결자와 프로그래밍 언어 기능 사이의 대응도 확장된다.
--
--     - (_Propositional variables_ correspond to _program variables_.)
-- - (_명제 변수_는 _프로그램 변수_에 대응한다.)
--     - (_Implication_ corresponds to _functions and application_.)
-- - (_함의_는 _함수와 함수 적용_에 대응한다.)
--     - _False_ corresponds to the _empty type_.
-- - _거짓_은 _빈 타입_에 대응한다.
--     - _Conjunction_ corresponds to _pairs_.
-- - _논리곱_은 _쌍_에 대응한다.
--     - _Disjunction_ corresponds to _variants_.
-- - _논리합_은 _변형값_에 대응한다.
--
--     *)
--
-- (** Now we can re-prove the first of the two main Curry-Howard theorems for our
--     extended logic and programming language. First, we extend our conversion
--     function to change products to conjunctions, and sums to disjunctions. *)
-- 이제 확장된 논리와 프로그래밍 언어에 대해서도 커리-하워드 대응의 두 주요 정리 중 첫 번째를 다시
-- 증명할 수 있다. 먼저 변환 함수를 확장해 곱을 논리곱으로, 합을 논리합으로 바꾼다.
--
-- Fixpoint proposition_of_type (t : type) : proposition :=
--   match t with
--   | tvar x => atom x
--   | arrow t1 t2 =>
--     implies (proposition_of_type t1) (proposition_of_type t2)
--   | product t1 t2 =>
--     and (proposition_of_type t1) (proposition_of_type t2)
--   | sum t1 t2 =>
--     or (proposition_of_type t1) (proposition_of_type t2)
--   | empty => false
--   end.
--
-- Definition assumptions_of_tenv (E : tenv) : list proposition :=
--   map proposition_of_type (map Datatypes.snd E).

def proposition_of_type : Ty → Formula
  | .tvar s => .atom s
  | .arrow a b => .implies (proposition_of_type a) (proposition_of_type b)
  | .prod a b => .conj (proposition_of_type a) (proposition_of_type b)
  | .sum a b => .disj (proposition_of_type a) (proposition_of_type b)
  | .empty => .bot
def assumptions_of_tenv (env : TEnv) := env.map (fun v => proposition_of_type v.2)

--
-- (** **** Exercise: 3 stars, standard (curry_howard_extended) *)
-- **** 연습문제: 별 3개, 표준 (curry_howard_extended)
--
-- (** Derivation of typability for a program still yields a derivation of
--     provability for a proposition. *)
-- 확장된 체계에서도 프로그램의 타입 유도로부터 그에 대응하는 명제의 증명을 얻을 수 있다.
--
-- (** Hint: the first three cases of the proof should go through with minimal
--     changes from your previous version. The new cases should be similar in
--     difficulty to the previous cases. *)
-- 힌트: 처음 세 경우는 앞서 작성한 증명을 조금만 고치면 된다. 새로 추가된 경우도 앞의 경우와
-- 난이도가 비슷하다.
--
-- Theorem curry_howard_extended : forall E e t,
--   hastype E e t ->
--   provable (assumptions_of_tenv E) (proposition_of_type t).
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)

theorem curry_howard_extended : HasType env e t → Provable (assumptions_of_tenv env) (proposition_of_type t) := by sorry

--
-- (* ################################################################# *)
-- (** * The Second Main Theorem of the Correspondence (Advanced) *)
-- * 대응의 두 번째 주요 정리(심화)
--
-- (** So far, we have shown that if [E |- e : t] then [E |- t] after applying
--     appropriate conversion functions to [E] and [t]. That is, a derivation of
--     typability for a program also yields a derivation of provability for a
--     proposition.
-- 지금까지 [E |- e : t]가 성립하면 [E]와 [t]에 알맞은 변환 함수를 적용한 뒤 [E |- t]가 성립함을
-- 보였다. 즉 프로그램의 타입 유도로부터 명제의 증명을 얻었다.
--
--     What about the converse direction? Could we get a derivation of
--     typability from a derivation of provability? The answer is yes -- but it
--     takes more work. The reason for that is that in the original direction we
--     could erase information (the programs) from the derivations to do the
--     conversion. In this new direction, we have to _synthesize_ the missing
--     programs. *)
-- 반대 방향은 어떨까? 명제의 증명으로부터 프로그램의 타입 유도를 얻을 수 있을까? 가능하지만 할
-- 일이 더 많다. 앞 방향에서는 유도 과정에서 정보, 곧 프로그램을 지우면 변환할 수 있었다. 반대
-- 방향에서는 빠져 있는 프로그램을 _합성_해야 한다.
--
-- (** First, we define a function that converts a proposition to a string
--     representation. *)
-- 먼저 명제를 문자열 표현으로 바꾸는 함수를 정의한다.
--
-- Fixpoint string_of_proposition (p : proposition) : string :=
--   match p with
--   | atom id => "(" ++ id ++ ")"
--   | implies p q =>
--     "(implies " ++ (string_of_proposition p) ++ " "
--                 ++ (string_of_proposition q) ++ ")"
--   | and p q =>
--     "(and " ++ (string_of_proposition p) ++ " "
--             ++ (string_of_proposition q) ++ ")"
--   | or p q =>
--     "(or " ++ (string_of_proposition p) ++ " "
--            ++ (string_of_proposition q) ++ ")"
--   | false => "(false)"
--   end.
--

def string_of_proposition : Formula → String
  | .atom s => "(" ++ s ++ ")"
  | .implies p q => "(implies " ++ string_of_proposition p ++ " " ++ string_of_proposition q ++ ")"
  | .conj p q => "(and " ++ string_of_proposition p ++ " " ++ string_of_proposition q ++ ")"
  | .disj p q => "(or " ++ string_of_proposition p ++ " " ++ string_of_proposition q ++ ")"
  | .bot => "(false)"

-- (** Second, we define a function that converts a proposition to
--     its equivalent type. *)
-- 다음으로 명제를 그에 대응하는 타입으로 바꾸는 함수를 정의한다.
--
-- Fixpoint type_of_proposition (p : proposition) : type :=
--   match p with
--   | atom id => tvar id
--   | implies p q => arrow (type_of_proposition p) (type_of_proposition q)
--   | and p q => product (type_of_proposition p) (type_of_proposition q)
--   | or p q => sum (type_of_proposition p) (type_of_proposition q)
--   | false => empty
--   end.
--
-- (** Third, we define a function to convert assumptions to a type
--     environment. Each assumption gets a name, which is its conversion
--     to a string. *)
-- 세 번째로 가정들을 타입 환경으로 바꾸는 함수를 정의한다. 각 가정의 이름으로는 그 가정을 문자열로
-- 바꾼 결과를 사용한다.
--
-- Definition tenv_of_assumptions (A : list proposition) : tenv :=
--   map (fun p => (string_of_proposition p, type_of_proposition p)) A.
--

def type_of_proposition : Formula → Ty
  | .atom s => .tvar s
  | .implies p q => .arrow (type_of_proposition p) (type_of_proposition q)
  | .conj p q => .prod (type_of_proposition p) (type_of_proposition q)
  | .disj p q => .sum (type_of_proposition p) (type_of_proposition q)
  | .bot => .empty
def tenv_of_assumptions (a : List Formula) : TEnv := a.map (fun p => (string_of_proposition p, type_of_proposition p))

-- (** Now we're ready for the second of the main Curry-Howard theorems. *)
-- 이제 커리-하워드 대응의 두 번째 주요 정리를 다룰 준비가 되었다.
--
-- (** **** Exercise: 4 stars, advanced (curry_howard_converse) *)
-- **** 연습문제: 별 4개, 심화 (curry_howard_converse)
--
-- (** Prove that if a proposition is provable, then there is a well-typed
--     program whose type corresponds to that proposition. *)
-- 어떤 명제가 증명 가능하면 그 명제에 대응하는 타입을 갖는 프로그램이 존재함을 증명하라.
--
-- (** Hint: proceed by induction on the evidence that [p] is provable.
--     In the (many) inductive cases, use the inductive hypotheses to
--     derive the existence of some subexpressions, then assemble those
--     into an expression with the required type. *)
-- 힌트: [p]가 증명 가능하다는 증거에 귀납법을 적용하라. 귀납 단계가 여럿 나오는데, 각 단계에서
-- 귀납 가설로부터 필요한 부분 식들의 존재를 이끌어 내고, 그 식들을 조합해 원하는 타입의 식을
-- 만들면 된다.
--
-- Theorem curry_howard_converse : forall A p,
--   provable A p ->
--   exists e, hastype (tenv_of_assumptions A) e (type_of_proposition p).
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- End Propositional.

theorem curry_howard_converse : Provable a p → ∃ e, HasType (tenv_of_assumptions a) e (type_of_proposition p) := by sorry
end Propositional

--
-- (* ################################################################# *)
-- (** * Further Extensions *)
-- * 더 나아가기
--
-- (** The Curry–Howard correspondence extends far beyond the systems we have
--     studied in this chapter. What we have seen here is just the beginning of a
--     much richer connection between logic and programming.
-- 커리-하워드 대응은 이 장에서 공부한 체계를 훨씬 넘어선다. 지금까지 살펴본 내용은 논리와
-- 프로그래밍 사이에 놓인 훨씬 풍부한 연결의 시작이다.
--
--     Many other logical constructs correspond to programming language features,
--     including:
-- 이 밖에도 많은 논리 구성이 프로그래밍 언어 기능과 대응한다. 몇 가지 예를 들면 다음과 같다.
--
--     - _Classical axioms_, which correspond to _control flow operators_
--       (e.g., mechanisms related to exceptions and non-local jumps).
-- - _고전 논리의 공리_는 _제어 흐름 연산자_에 대응한다. 예외나 비지역 점프와 관련된 메커니즘이 그
-- 예다.
--
--     - _First-order universal quantification_, which corresponds to
--       _dependent types_, where types may depend on values.
-- - _일차 전칭 한정_은 타입이 값에 의존할 수 있는 _의존 타입_에 대응한다.
--
--     - _First-order existential quantification_, which corresponds to
--       _abstract types_, which hide implementation details.
-- - _일차 존재 한정_은 구현 세부 사항을 감추는 _추상 타입_에 대응한다.
--
--     - _Second-order propositional quantification_, which corresponds to
--       _polymorphism_, where programs can be written generically over types.
-- - _이차 명제 한정_은 여러 타입에 공통으로 적용되는 프로그램을 작성할 수 있게 하는 _다형성_에
-- 대응한다.
--
--     These correspondences are not just curiosities: they form the foundation
--     of modern type systems, proof assistants, and techniques for building
--     reliable software. The same ideas you have seen here reappear in the
--     design of programming languages, in the verification of critical systems,
--     and in ongoing research at the boundary of logic and computation.
-- 이런 대응은 현대 타입 체계와 증명 보조기, 신뢰할 수 있는 소프트웨어를 개발하는 기법의 토대다. 이
-- 장에서 본 아이디어는 프로그래밍 언어 설계와 중요 시스템의 검증은 물론, 논리와 계산의 접점을
-- 다루는 오늘날의 연구에서도 다시 만날 수 있다.
--
--     See [Sørensen and Urzyczyn 2006] (in Bib.v) for a deeper exploration. *)
-- 더 깊이 알고 싶다면 [Sørensen and Urzyczyn 2006]을 참고하라(Bib.v 참고).
--
-- (* 2026-08-24 09:55 *)

end LF.CurryHoward
