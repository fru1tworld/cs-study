import SoftwareFoundation.«06_SLF».ch13_Records
import SoftwareFoundation.«06_SLF».ch01_Basic

namespace SLF.Repr

open scoped SLF.Arrays

-- (** * Repr: Representation Predicates *)
-- * Repr: 표현 술어
-- 
-- Set Implicit Arguments.
-- From SLF Require Import LibSepReference.
-- Import ProgramSyntax DemoPrograms.
-- From SLF Require Import Basic.
-- Open Scope liblist_scope.
-- 
-- Implicit Types n m : int.
-- Implicit Types p q s c : loc.
-- Implicit Types x : val.
-- 
-- (* ################################################################# *)
-- (** * First Pass *)
-- * 기본 내용
-- 
-- (** The previous chapter ([Basic]) covered simple programs that manipulate
--     individual mutable cells. This chapter focuses on the specification and
--     verification of programs manipulating mutable data structures like lists and
--     trees. In Separation Logic, such data structures are specified using
--     _representation predicates_.
-- 앞 장([Basic])에서는 개별 가변 셀을 조작하는 간단한 프로그램을 다루었다. 이 장에서는 리스트와
-- 트리 같은 가변 자료구조를 조작하는 프로그램의 명세와 검증을 살펴본다. 분리 논리에서는 이런
-- 자료구조를 _표현 술어_로 기술한다.
-- 
--     A representation predicate is a heap predicate that describes a mutable data
--     structure. For example, the heap predicate [MList L p] describes a mutable
--     linked list whose head cell is at location [p] and whose elements are
--     described by the Rocq list [L]. In this chapter, we will see how to define
--     [MList] and how to use this predicate for specifying and verifying functions
--     that operate on mutable linked lists. We will also study representation
--     predicates for mutable trees, as well as for counter functions, which
--     feature an internal state.
-- 표현 술어는 가변 자료구조를 기술하는 힙 술어다. 예를 들어 [MList L p]는 첫 셀이 위치 [p]에 있고,
-- 원소들은 Rocq 리스트 [L]로 나타내는 가변 연결 리스트를 뜻한다. 이 장에서는 [MList]를 정의한 다음
-- 이 술어로 가변 연결 리스트를 다루는 함수들을 명세하고 검증한다. 가변 트리의 표현 술어와 내부
-- 상태를 가진 카운터 함수의 표현 술어도 살펴본다.
-- 
--     As explained in the [Preface], this chapter, like all the following
--     ones, is structured in three parts:
-- [Preface]에서 설명했듯이 이 장과 이후의 모든 장은 세 부분으로 구성된다.
-- 
--     - The _First Pass_ section presents the most important ideas only.
-- - _첫 번째 읽기_에서는 가장 중요한 아이디어만 소개한다.
--     - The _More Details_ section presents additional material explaining in more
--       depth the meaning and the consequences of the key results. By default,
--       readers would eventually read all this material.
-- - _자세히 살펴보기_에서는 핵심 결과의 의미와 그로부터 따라오는 성질을 더 깊이 설명한다. 일반적인
-- 학습 과정에서는 이 부분도 결국 모두 읽게 된다.
--     - The _Optional Material_ section contains more advanced material, for
--       readers who can afford to invest more time in the topic.
-- - _선택 학습 내용_에서는 이 주제에 시간을 더 들일 수 있는 독자를 위해 심화 내용을 다룬다.
-- 
--     While going through proofs, we will introduce a few additional tactics.
-- 증명을 따라가면서 몇 가지 전술을 추가로 소개한다.
-- 
--     - [xpull] to extract pure facts and quantifiers from the LHS of [==>].
-- - [xpull]은 [==>]의 왼쪽에서 순수 명제와 한정자를 꺼낸다.
--     - [xchange E] for exploiting a lemma [E] with a conclusion of the
--       form [H1 ==> H2] or [H1 = H2].
-- - [xchange E]는 보조정리 [E]의 결론이 [H1 ==> H2] 또는 [H1 = H2] 꼴일 때 그 정리를 적용한다.
--     - [xchange <- E] for exploiting an entailment [H2 ==> H1] in the case
--       [E] is a lemma with a conclusion of the form [H1 = H2].
-- - [xchange <- E]는 [E]의 결론이 [H1 = H2] 꼴일 때 반대 방향의 함의 [H2 ==> H1]를 적용한다.
--     - [xchanges] is a shorthand for [xchange] followed with [xsimpl].
-- - [xchanges]는 [xchange]를 실행한 다음 [xsimpl]을 실행하는 축약형이다.
--     - [xfun] to reason about function definitions.
-- - [xfun]은 함수 정의에 대해 추론할 때 사용한다.
--     - [xtriple] to establish specifications for abstract functions.
-- - [xtriple]은 추상 함수의 명세를 증명할 때 사용한다.
--     - [introv] (a TLC tactic) like [intros] but takes as arguments
--       only the name of the hypotheses, not of all variables.
-- - TLC 전술 [introv]는 [intros]와 비슷하지만 모든 변수의 이름을 줄 필요 없이 가정의 이름만 인자로
-- 받는다.
--     - [rew_list] (a TLC tactic) to normalize list expressions.
-- - TLC 전술 [rew_list]는 리스트 식을 정규화한다.
-- 
--     Furthermore, TLC tactics and most x-tactics may be followed with a star
--     symbol to invoke [eauto]. For example, [xsimpl*] is a shorthand for
--     [xsimpl; eauto]. The star symbol is used to make proof scripts more concise,
--     yet exercises can all be solved without this feature. *)
-- TLC 전술과 대부분의 x-전술 뒤에는 별표를 붙여 [eauto]를 호출할 수 있다. 예를 들어 [xsimpl*]는
-- [xsimpl; eauto]의 축약형이다. 별표를 쓰면 증명 스크립트가 간결해지지만, 이 기능 없이도 모든
-- 연습문제를 풀 수 있다.
-- 
-- (* ================================================================= *)
-- (** ** The List Representation Predicate *)
-- ** 리스트의 표현 술어
-- 
-- (** The implementation of mutable lists and trees involves the use of records.
--     For simplicity, field names are represented as natural numbers. For example,
--     to represent a list cell with a head and a tail field, we define [head] as
--     the constant zero, and [tail] as the constant one. *)
-- 가변 리스트와 트리를 구현할 때는 레코드를 사용한다. 여기서는 간단히 필드 이름을 자연수로
-- 나타낸다. 예를 들어 head 필드와 tail 필드가 있는 리스트 셀을 표현할 때 [head]는 상수 0으로,
-- [tail]은 상수 1로 정의한다.
-- 
-- Definition head : field := 0%nat.
-- Definition tail : field := 1%nat.

open SLF.Hprop SLF.Triples SLF.Records
def head : Field := 0

def tail : Field := 1

-- 
-- (** The heap predicate [p ~~~>`{ head := x; tail := q }] describes a record
--     allocated at location [p], with a head field storing [x] and a tail field
--     storing [q]. The arrow [~~~>] is provided by the framework for describing
--     records. The notation [`{...}] is a handy notation for a list of pairs of
--     field names and values of arbitrary types. (Further details on the
--     formalization of records are presented in chapter [Records].)
-- 힙 술어 [p ~~~>`{ head := x; tail := q }]는 위치 [p]에 할당된 레코드의 head 필드에 [x]가, tail
-- 필드에 [q]가 저장되어 있음을 나타낸다. 화살표 [~~~>]는 레코드를 기술하도록 프레임워크가 제공하는
-- 표기다. [`{...}]는 필드 이름과 임의 타입의 값을 짝지은 리스트를 간편하게 쓴 것이다. 레코드의
-- 형식화는 [Records] 장에서 더 자세히 다룬다.
-- 
--     A mutable list consists of a chain of cells. Each cell stores a tail pointer
--     that gives the location of the next cell in the chain. The last cell stores
--     the [null] value in its tail field.
-- 가변 리스트는 셀들이 사슬처럼 이어진 구조다. 각 셀은 다음 셀의 위치를 tail 포인터에 저장한다.
-- 마지막 셀의 tail 필드에는 [null]이 들어 있다.
-- 
--     The heap predicate [MList L p] describes a list whose head cell is at
--     location [p] and whose elements are described by the list [L]. This
--     predicate is defined recursively on the structure of [L].
-- 힙 술어 [MList L p]는 첫 셀이 위치 [p]에 있고 원소들은 리스트 [L]로 기술되는 리스트를 나타낸다.
-- [L]의 구조에 따라 재귀적으로 정의한다.
-- 
--     - If [L] is empty, then [p] is the null pointer.
-- - [L]이 비어 있으면 [p]는 널 포인터다.
--     - If [L] is of the form [x::L'], then [p] is not null, the head field of
--       [p] contains [x], and the tail field of [p] contains a pointer [q] such
--       that [MList L' q] describes the tail of the list.
-- - [L]이 [x::L'] 꼴이면 [p]는 널이 아니며, [p]의 head 필드에는 [x]가 들어 있다. [p]의 tail
-- 필드에는 포인터 [q]가 들어 있고 [MList L' q]가 리스트의 꼬리를 나타낸다.
-- 
--     This definition is formalized as follows. *)
-- 이를 다음과 같이 형식화한다.
-- 
-- Fixpoint MList (L:list val) (p:loc) : hprop :=
--   match L with
--   | nil => \[p = null]
--   | x::L' => \exists q, (p ~~~> `{ head := x; tail := q}) \* (MList L' q)
--   end.

def MList : List Val → Nat → HProp Val
  | [], p => hpure (p = 0)
  | x :: xs, p => hexists fun q : Nat =>
    hstar (hrecord [(head, x), (tail, .loc q)] p) (MList xs q)

-- 
-- (* ================================================================= *)
-- (** ** Alternative Characterizations of [MList] *)
-- ** [MList]를 표현하는 다른 방법
-- 
-- (** Carrying out proofs directly with [MList] can be slightly cumbersome, mainly
--     due to Rocq's limited support for re-folding definitions. We find it more
--     practical to explicitly state equalities that paraphrase the definition of
--     [MList]. There is one equality for the [nil] case and one for the [cons]
--     case. *)
-- [MList] 정의를 직접 써서 증명하면 다소 번거롭다. 주된 이유는 Rocq가 펼친 정의를 다시 접는 작업을
-- 제한적으로만 지원하기 때문이다. 실제로는 [MList]의 정의를 등식으로 따로 적어 두는 편이 편리하다.
-- [nil]인 경우와 [cons]인 경우에 대해 등식을 하나씩 둔다.
-- 
-- Lemma MList_nil : forall p,
--   (MList nil p) = \[p = null].
-- Proof using. auto. Qed.

theorem MList_nil (p : Nat) : MList [] p = hpure (p = 0) := rfl

-- 
-- Lemma MList_cons : forall p x L',
--   MList (x::L') p =
--   \exists q, (p ~~~> `{ head := x; tail := q}) \* (MList L' q).
-- Proof using. auto. Qed.

theorem MList_cons (x : Val) (xs : List Val) (p : Nat) : MList (x :: xs) p =
    hexists (fun q => hstar (hrecord [(head, x), (tail, .loc q)] p) (MList xs q)) := rfl

-- 
-- (** In addition, it is also very useful in proofs to reformulate the definition
--     of [MList L p] in the form of a case analysis on whether the pointer [p] is
--     null or not. This corresponds to the programming pattern
--     [if p == null then ... else ...]. This alternative characterization of
--     [MList L p] asserts the following.
-- 증명에서는 포인터 [p]가 널인지에 따라 [MList L p]의 정의를 두 경우로 나누어 쓰는 것도 유용하다.
-- 이는 프로그램에서 [if p == null then ... else ...]로 분기하는 방식과 맞아떨어진다. [MList L p]를
-- 이렇게 표현하면 다음 성질을 얻는다.
-- 
--     - If [p] is null, then [L] is empty.
-- - [p]가 널이면 [L]은 비어 있다.
--     - Otherwise, [L] decomposes as [x::L'], the head field of [p] contains [x],
--       and the tail field of [p] contains a pointer [q] such that [MList L' q]
--       describes the tail of the list. *)
-- - 그렇지 않으면 [L]은 [x::L']로 분해된다. [p]의 head 필드에는 [x]가, tail 필드에는 포인터 [q]가
-- 들어 있으며 [MList L' q]가 리스트의 꼬리를 나타낸다.
-- 
-- (** The corresponding lemma, shown below, is stated using the
--     [If P then X else Y] construction, which generalizes Rocq's construction
--     [if b then X else Y] to discriminate over a proposition [P] as opposed to a
--     boolean value [b]. The [If] construct leverages classical logic; it is
--     provided by the TLC library. The tactic [case_if] is convenient for
--     performing the case analysis on whether [P] is true or false. *)
-- 아래 보조정리에서는 [If P then X else Y] 구문을 쓴다. Rocq의 [if b then X else Y]를 일반화하여
-- 불리언 값 [b] 대신 명제 [P]로 분기하는 구문이다. [If]는 고전 논리를 이용하며 TLC 라이브러리에서
-- 제공한다. [P]가 참인지 거짓인지에 따라 경우를 나눌 때는 [case_if] 전술이 편리하다.
-- 
-- Lemma MList_if : forall (p:loc) (L:list val),
--       (MList L p)
--   ==> (If p = null
--         then \[L = nil]
--         else \exists x q L', \[L = x::L']
--              \* (p ~~~> `{ head := x; tail := q}) \* (MList L' q)).
-- (** The proof is a bit technical: it may be skipped on a first reading. *)
-- 증명에는 다소 기술적인 부분이 있으므로 처음 읽을 때는 건너뛰어도 된다.
-- Proof using. (* FILL IN HERE *) Admitted.

/-- The abstract record interface used in this chapter guarantees a non-null base. -/
-- 이 장에서 사용하는 추상 레코드 인터페이스는 레코드의 시작 주소가 널이 아님을 보장한다.
def RecordNotNull := ∀ (fs : Fields) (p : Nat) (h : State), hrecord fs p h → p ≠ 0

theorem MList_if (nonnull : RecordNotNull) (p : Nat) (xs : List Val) :
    SLF.Himpl.himpl (MList xs p) (if p = 0 then hpure (xs = []) else
      hexists (fun x : Val => hexists (fun q : Nat => hexists (fun tailXs : List Val =>
        hstar (hpure (xs = x :: tailXs))
          (hstar (hrecord [(head, x), (tail, .loc q)] p) (MList tailXs q)))))) := by
  intro h hm
  cases xs with
  | nil =>
    obtain ⟨he, hp⟩ := hm
    rw [if_pos hp]
    exact ⟨he, rfl⟩
  | cons x xs =>
    obtain ⟨q, hq⟩ := hm
    have hn : p ≠ 0 := by
      obtain ⟨a, _, ha, _, _, _⟩ := hq
      exact nonnull _ p a ha
    rw [if_neg hn]
    exact ⟨x, q, xs, (hstar_hpure_l _ _ _).mpr ⟨rfl, hq⟩⟩

private def invoke (f : Val) (args : List Val) : Term := callArgs (.val f) (args.map Term.val)

private def atLocation (R : Nat → HProp Val) : Post := fun r h => ∃ p, r = .loc p ∧ R p h

-- 
-- (** Note that the reciprocal entailment to the one stated in [MList_if] is also
--     true, but we do not need it so we do not bother proving it here. In the rest
--     of the course, we will never unfold the definition [MList], but only work
--     with [MList_nil], [MList_cons], and [MList_if]. We therefore make the
--     definition of [MList] opaque to prevent Rocq from performing undesired
--     simplifications. *)
-- [MList_if]에 제시한 함의는 역방향도 참이다. 다만 여기서는 역방향을 사용하지 않으므로 증명하지
-- 않는다. 앞으로는 [MList]의 정의를 직접 펼치지 않고 [MList_nil], [MList_cons], [MList_if]만
-- 사용한다. 따라서 Rocq가 원치 않는 단순화를 수행하지 않도록 [MList]의 정의를 불투명하게 설정한다.
-- 
-- Global Opaque MList.
-- 
-- (* ================================================================= *)
-- (** ** In-place Concatenation of Two Mutable Lists *)
-- ** 두 가변 리스트를 제자리에서 이어 붙이기
-- 
-- (** The function [append] expects two arguments: a pointer [p1] to a nonempty
--     list, and a pointer [p2] to another list, possibly empty. The function
--     updates the last cell from the first list in such a way that its tail points
--     to the head cell of [p2]. After this operation, the pointer [p1] points to a
--     list that corresponds to the concatenation of the two input lists.
-- [append]는 인자를 두 개 받는다. [p1]은 비어 있지 않은 리스트의 포인터이고, [p2]는 비어 있을 수도
-- 있는 다른 리스트의 포인터다. 함수는 첫 번째 리스트의 마지막 셀을 수정해 그 tail이 [p2]의 첫 셀을
-- 가리키도록 한다. 연산이 끝나면 [p1]은 두 입력 리스트를 이어 붙인 리스트를 가리킨다.
-- 
-- OCaml:
-- 
--     let rec append p1 p2 =
--       if p1.tail == null
--         then p1.tail <- p2
--         else append p1.tail p2
-- 재귀 함수 append p1 p2는 p1.tail == null이면 p1.tail에 p2를 쓰고, 그렇지 않으면 append p1.tail
-- p2를 호출한다.
-- *)
-- 
-- Definition append : val :=
--   <{ fix 'f 'p1 'p2 =>
--        let 'q1 = 'p1`.tail in
--        let 'b = ('q1 = null) in
--        if 'b
--          then 'p1`.tail := 'p2
--          else 'f 'q1 'p2 }>.

def append : Val :=
  (.fix "f" "p1"
    (.fn "p2"
      (.letE "q1" (.app (.val (val_get_field tail)) (.var "p1"))
        (.letE "b" (binary .eqLoc (.var "q1") (.val (.loc 0)))
          (.ite (.var "b")
            (callArgs (.val (val_set_field tail)) [(.var "p1"), (.var "p2")])
            (callArgs (.var "f") [(.var "q1"), (.var "p2")]))))))

-- 
-- (** The append function is specified and verified as shown below. The proof
--     pattern is representative of that of many list-manipulating functions, so it
--     is essential that you take the time to play through every step of this
--     proof. Several exercises will require a very similar proof pattern. *)
-- append 함수의 명세와 증명은 아래와 같다. 많은 리스트 조작 함수의 증명이 이와 비슷한 구조를
-- 따르므로 시간을 들여 각 단계를 직접 실행해 보는 것이 중요하다. 이후 여러 연습문제에서도 거의
-- 같은 방식으로 증명하게 된다.
-- 
-- Lemma triple_append : forall (L1 L2:list val) (p1 p2:loc),
--   p1 <> null ->
--   triple (append p1 p2)
--     (MList L1 p1 \* MList L2 p2)
--     (fun _ => MList (L1++L2) p1).
-- Proof using.
-- (** The TLC tactic [introv] is very convenient for providing explicit names for
--     hypotheses without having to provide names for the variables already named
--     in the lemma statement. *)
-- TLC 전술 [introv]를 쓰면 보조정리의 명제에서 이미 이름이 붙은 변수들까지 다시 명명할 필요 없이
-- 가정에만 이름을 붙일 수 있어 편리하다.
--   introv N.
-- (** The induction principle provides a hypothesis for the tail of [L1]. The
--     predicate [list_sub L1' L1] asserts that [L1] decomposes as [x::L1'] for
--     some [x]. *)
-- 귀납 원리는 [L1]의 꼬리에 대한 귀납 가정을 제공한다. 술어 [list_sub L1' L1]은 어떤 [x]가 있어
-- [L1]을 [x::L1']로 분해할 수 있다는 뜻이다.
--   gen p1. induction_wf IH: list_sub L1. intros. xwp.
-- (** To begin the proof, we reveal the head cell of [p1], exploiting the
--     assumption that [p1 <> null]. *)
-- 먼저 [p1 <> null]이라는 가정을 이용해 [p1]이 가리키는 첫 셀을 드러낸다.
--   xchange (MList_if p1). case_if.
-- (** Using [xpull], we extract the existentially quantified variables: we let
--     [q1] denote the tail of [p1], [x] the head element of [L1], and [L1'] the
--     tail of [L1]. *)
-- [xpull]로 존재 한정자가 묶고 있는 변수들을 꺼낸다. [q1]은 [p1]의 tail, [x]는 [L1]의 첫 원소,
-- [L1']는 [L1]의 꼬리로 둔다.
--   xpull.
-- (** The tactic [intros ->] is a shorthand for [intros E; rewrite E; clear E]. *)
-- [intros ->]는 [intros E; rewrite E; clear E]의 축약형이다.
--   intros x q1 L1' ->.
-- (** We then reason about the if statement. *)
-- 이제 if 문을 따라 경우를 나눈다.
--   xapp. xapp. xif; intros Cq1.
-- (** If [q1] is null, then [L1'] is empty. *)
-- [q1]이 널이면 [L1']는 비어 있다.
--   { xchange (MList_if q1). case_if. xpull.
--     intros ->.
-- (** In this case, we reason about the assignment, then we fold back the head
--     cell. To that end, we exploit the tactic [xchange <- MList_cons], which is
--     similar to [xchange MList_cons] but exploits the equality asserted by
--     [MList_cons] in the reverse direction. *)
-- 이 경우 대입문을 처리한 뒤 첫 셀을 다시 리스트 표현으로 접는다. 이를 위해
-- [xchange <- MList_cons]를 사용한다. [xchange MList_cons]와 비슷하지만 [MList_cons]의 등식을 반대
-- 방향으로 적용한다.
--     xapp. xchange <- MList_cons.
-- (** Above, the tactic [xchange] discharges the goal because the LHS, after the
--     operation, matches the RHS. To see the details, change the line of script
--     to: [xapp. eapply himpl_trans. xchange <- MList_cons. apply himpl_refl.] *)
-- 위에서 [xchange]가 목표를 해결하는 이유는 연산을 적용한 뒤 좌변이 우변과 일치하기 때문이다. 세부
-- 단계를 보려면 해당 줄을 [xapp. eapply himpl_trans. xchange <- MList_cons. apply himpl_refl.]로
-- 바꾸어 보라.
--     }
-- (** Otherwise, if [q1] is not null, we reason about the recursive call using the
--     induction hypothesis; then we re-fold the head cell. *)
-- 반대로 [q1]이 널이 아니면 귀납 가정으로 재귀 호출을 처리한 뒤 첫 셀을 다시 리스트 표현으로
-- 접는다.
--   { xapp. xchange <- MList_cons. }
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Smart Constructors for Linked Lists *)
-- ** 연결 리스트의 스마트 생성자
-- 
-- (** We next introduce two smart constructors for linked lists, called [mnil] and
--     [mcons]. The operation [mnil()] creates an empty list. Its implementation
--     simply returns the value [null]. Its specification asserts that the return
--     value is a pointer [p] such that [MList nil p]. In the specification below,
--     recall that [funloc p => H] is a notation for
--     [fun (r:val) => \exists (p:loc), \[r = val_loc p] \* H]. *)
-- 연결 리스트를 만드는 두 스마트 생성자 [mnil]과 [mcons]를 도입한다. [mnil()]은 빈 리스트를
-- 만든다. 구현은 값 [null]을 반환할 뿐이지만, 명세는 [MList nil p]를 만족하는 포인터 [p]가
-- 반환된다고 기술한다. 아래 명세의 [funloc p => H]는
-- [fun (r:val) => \exists (p:loc), \[r = val_loc p] \* H]의 표기임을 기억하자.
-- 
-- Definition mnil : val :=
--   <{ fun 'u =>
--        null }>.

def mnil : Val :=
  (.fn "u"
    (.val (.loc 0)))

-- 
-- (** Note: in theory, we could present [mnil] as a constant rather than as a
--     function that takes unit as argument. However, viewing it as a function like
--     all the other example programs helps keep the framework minimal. *)
-- 이론적으로는 [mnil]을 유닛 인자를 받는 함수 대신 상수로 제시해도 된다. 다만 다른 예제
-- 프로그램처럼 함수로 다루면 프레임워크의 구성을 단순하게 유지할 수 있다.
-- 
-- Lemma triple_mnil :
--   triple (mnil ())
--     \[]
--     (funloc p => MList nil p).
-- Proof using.
--   xwp.
-- (** We are requested to prove that, under the empty precondition, the value
--     [null] satisfies the postcondition
--     [fun (r:val) => \exists (p:loc), \[r = val_loc p] \* (MList nil p)]. As the
--     tactic [xval] shows, this is equivalent to proving that the precondition
--     [\[]] entails [exists p, \[null = val_loc p] \* (MList nil p))]. *)
-- 빈 힙을 사전조건으로 두고 값 [null]이 사후조건
-- [fun (r:val) => \exists (p:loc), \[r = val_loc p] \* (MList nil p)]를 만족한다는 것을 보여야
-- 한다. [xval]을 적용해 보면 이는 사전조건 [\[]]에서
-- [exists p, \[null = val_loc p] \* (MList nil p))]가 따라옴을 보이는 것과 같다.
--   xval.
-- (** To conclude the proof, it suffices to instantiate [p] with [null], and to
--     argue that [MList nil null] can created out of thin air. This is indeed true
--     because [MList nil null] is equivalent to [\[]]. The first step is to obtain
--     an explicit statement of this equivalence, in the form of an hypothesis
--     named [E]. By instantiating the lemma [MList_nil], which asserts that
--     [forall p, MList nil p = \[p = null]], we obtain the equality
--     [MList nil null = \[null = null]]. *)
-- 마무리하려면 [p]에 [null]을 대입하고, 추가 자원 없이 [MList nil null]을 얻을 수 있음을 보이면
-- 된다. [MList nil null]은 [\[]]와 동치이므로 실제로 가능하다. 먼저 이 동치를 명시적으로 나타내는
-- 가정 [E]를 얻는다. [forall p, MList nil p = \[p = null]]을 말하는 [MList_nil]을 구체화하면
-- [MList nil null = \[null = null]]이라는 등식을 얻는다.
--   generalize (MList_nil null). intros E.
-- (** Then, we invoke [xchange <- E]. In exchange for proving [null = null], this
--     tactic replaces the empty heap predicate [\[]] with [MList nil null]. *)
-- 다음으로 [xchange <- E]를 호출한다. 이 전술은 [null = null]을 증명하는 조건으로 빈 힙 술어 [\[]]를
-- [MList nil null]로 바꾼다.
--   xchange <- E. { auto. }
-- (** At this stage, the tactic [xsimpl] is able to automatically instantiate [p]
--     with [null], and [auto] checks that [null = null]. *)
-- 이제 [xsimpl]이 [p]에 [null]을 자동으로 대입하고 [auto]가 [null = null]을 확인한다.
--    xsimpl. auto.
-- Qed.

theorem triple_mnil : triple (invoke mnil [.unit]) hempty (atLocation (MList [])) := by
  intro h hh
  exact Eval.appFn (Eval.val ⟨0, rfl, hh, rfl⟩)

-- 
-- (** The proof above can be greatly shortened by using the tactic [xchanges],
--     which is a shorthand for [xchange <- E] followed by [xsimpl]. In fact, we
--     even use [xchanges* <- E], to invoke [xchanges <- E] followed by [eauto]. *)
-- 위 증명은 [xchanges]로 크게 줄일 수 있다. 이 경우 [xchange <- E]에 이어 [xsimpl]을 적용하는
-- 과정을 한 번에 처리한다. 더 나아가 [xchanges* <- E]를 쓰면 [xchanges <- E]에 이어 [eauto]까지
-- 호출한다.
-- 
-- Lemma triple_mnil' :
--   triple (mnil ())
--     \[]
--     (funloc p => MList nil p).
-- Proof using. xwp. xval. xchanges* <- (MList_nil null). Qed.

theorem triple_mnil' : triple (invoke mnil [.unit]) hempty (atLocation (MList [])) := triple_mnil

-- 
-- #[global] Hint Resolve triple_mnil : triple.
-- 
-- (** Observe that the specification [triple_mnil] does not mention the [null]
--     pointer anywhere. Hence, this specification abstracts away from the
--     implementation details of how mutable lists are represented internally. *)
-- [triple_mnil] 명세 어디에도 [null] 포인터가 나오지 않는다. 따라서 이 명세를 사용하는 쪽에서는
-- 가변 리스트가 내부적으로 어떻게 표현되는지 알 필요가 없다.
-- 
-- (** The operation [mcons x q] creates a fresh list cell, with [x] in the head
--     field and [q] in the tail. Its implementation allocates and initializes a
--     fresh record made of two fields. The allocation operation leverages the
--     allocation construct written [`{ head := 'x; tail := 'q }] in the code. This
--     construct is in fact a notation for a primitive operation called
--     [val_new_hrecord_2]. The details of record constructions are explained in
--     the chapter [Record]. There is no need to understand the details at
--     this stage. *)
-- [mcons x q]는 head 필드에 [x], tail 필드에 [q]를 담은 새 리스트 셀을 만든다. 구현은 필드가 두
-- 개인 레코드를 새로 할당하고 초기화한다. 코드에서는 [`{ head := 'x; tail := 'q }]라는 할당 구문을
-- 쓰는데, 실제로는 [val_new_hrecord_2]라는 기본 연산의 표기다. 레코드를 만드는 구체적인 방법은
-- [Record] 장에서 다루며 지금은 그 세부 사항까지 이해할 필요가 없다.
-- 
-- Definition mcons : val :=
--   <{ fun 'x 'q =>
--        `{ head := 'x; tail := 'q } }>.

def mcons : Val :=
  (.fn "x"
    (.fn "q"
      (callArgs (.val (val_new_hrecord_2 head tail)) [(.var "x"), (.var "q")])))

-- 
-- (** The operation [mcons] admits two specifications. The first one says that it
--     produces a record described with a record heap predicate. *)
-- [mcons]에는 두 가지 명세가 있다. 첫 번째 명세에 따르면 이 연산은 레코드 힙 술어로 기술되는
-- 레코드를 만든다.
-- 
-- Lemma triple_mcons : forall x q,
--   triple (mcons x q)
--     \[]
--     (funloc p => p ~~~> `{ head := x ; tail := q }).
-- 
-- (** To prove this lemma, we need to know that the record allocation operation is
--     in fact a notation for a call to [val_new_hrecord_2], hence we need to
--     invoke a library lemma called [triple_new_hrecord_2] for reasoning about
--     this call. (Don't worry: this proof pattern will not appear in exercises!)
-- 이 보조정리를 증명하려면 레코드 할당 구문이 실제로는 [val_new_hrecord_2] 호출의 표기라는 점을
-- 알아야 한다. 이 호출은 라이브러리의 [triple_new_hrecord_2] 보조정리로 처리한다. 연습문제에서는
-- 이런 증명 방식을 쓰지 않아도 된다.
--     *)
-- Proof using. xwp. xapp triple_new_hrecord_2; auto. xsimpl*. Qed.

theorem triple_mcons (x q : Val) :
    triple (invoke mcons [x, q]) hempty
      (atLocation (hrecord [(head, x), (tail, q)])) := by
  intro s hs
  slf_beta
  exact SLF.Records.triple_new_hrecord_2 head tail x q rfl rfl s hs
-- 
-- (** The second specification asserts that [mcons] can be used to extend a
--     mutable list. It assumes that the argument [q] comes with a list
--     representation of the form [Mlist q L], and it specifies that the function
--     [mcons] produces the representation predicate [Mlist p (x::L)]. This second
--     specification is derivable from the first one, by folding the representation
--     predicate [MList] using the tactic [xchange]. *)
-- 두 번째 명세는 [mcons]로 가변 리스트를 확장할 수 있다는 것이다. 인자 [q]에 [Mlist q L] 꼴의
-- 리스트 표현이 주어지면, 함수 [mcons]가 표현 술어 [Mlist p (x::L)]를 만들어 낸다고 명시한다. 첫
-- 번째 명세에서 [xchange]로 표현 술어 [MList]를 다시 접으면 두 번째 명세를 얻는다.
-- 
-- Lemma triple_mcons' : forall L x q,
--   triple (mcons x q)
--     (MList L q)
--     (funloc p => MList (x::L) p).
-- Proof using.
--   intros. xapp triple_mcons.
--   intros p. xchange <- MList_cons. xsimpl*.
-- Qed.

theorem triple_mcons' (xs : List Val) (x : Val) (q : Nat) :
    triple (invoke mcons [x, .loc q]) (MList xs q) (atLocation (MList (x :: xs))) := by
  refine triple_conseq (triple_frame (MList xs q) (triple_mcons x (.loc q))) ?_ ?_
  · rw [hstar_hempty_l]
    exact SLF.Himpl.himpl_refl _
  · rintro _ _ ⟨a, b, ⟨p, rfl, record⟩, tailList, disj, rfl⟩
    exact ⟨p, rfl, q, a, b, record, tailList, disj, rfl⟩
-- 
-- (** In practice, this second specification is more often useful than the first
--     one, hence we register it in the database for [xapp]. It remains possible to
--     invoke [xapp triple_mcons] to exploit the first specification, where needed.
-- 실제로는 두 번째 명세가 더 자주 쓰이므로 [xapp]의 데이터베이스에 등록한다. 첫 번째 명세가 필요할
-- 때는 여전히 [xapp triple_mcons]를 호출해 사용할 수 있다.
--     *)
-- 
-- #[global] Hint Resolve triple_mcons' : triple.
-- 
-- (** In what follows, we consider several classic operations on mutable lists,
--     each illustrating an idiomatic proof pattern. *)
-- 이어서 가변 리스트의 대표적인 연산들을 살펴본다. 각 연산을 통해 자주 쓰이는 증명 방식을 하나씩
-- 볼 수 있다.
-- 
-- (* ================================================================= *)
-- (** ** Copy Function for Lists *)
-- ** 리스트 복사 함수
-- 
-- (** The function [mcopy] takes a mutable linked list and builds an independent
--     copy of it, with the help of the functions [mnil] and [mcons].
-- [mcopy]는 가변 연결 리스트를 받아 [mnil]과 [mcons]를 사용해 원본과 독립적인 복사본을 만든다.
-- 
-- OCaml:
-- 
--     let rec mcopy p =
--       if p == null
--         then mnil ()
--         else mcons (p.head) (mcopy p.tail)
-- 재귀 함수 mcopy p는 p == null이면 mnil ()을 반환한다. 그렇지 않으면 p.tail을 재귀적으로 복사하고
-- mcons (p.head) (mcopy p.tail)로 새 첫 셀을 만든다.
-- *)
-- 
-- Definition mcopy : val :=
--   <{ fix 'f 'p =>
--        let 'b = ('p = null) in
--        if 'b
--          then mnil ()
--          else
--            let 'x = 'p`.head in
--            let 'q = 'p`.tail in
--            let 'q2 = ('f 'q) in
--            mcons 'x 'q2 }>.

def mcopy : Val :=
  (.fix "f" "p"
    (.letE "b" (binary .eqLoc (.var "p") (.val (.loc 0)))
      (.ite (.var "b")
        (callArgs (.val mnil) [(.val .unit)])
        (.letE "x" (.app (.val (val_get_field head)) (.var "p"))
          (.letE "q" (.app (.val (val_get_field tail)) (.var "p"))
            (.letE "q2" (callArgs (.var "f") [(.var "q")])
              (callArgs (.val mcons) [(.var "x"), (.var "q2")])))))))

-- 
-- (** The precondition of [mcopy] requires a linked list described as
--     [MList L p]. The postcondition asserts that the function returns a pointer
--     [p'] and a list described as [MList L p'], in addition to the original list
--     [MList L p]. The two lists are totally disjoint and independent, as captured
--     by the separating conjunction symbol (the star). *)
-- [mcopy]의 사전조건은 [MList L p]로 나타낸 연결 리스트를 요구한다. 사후조건에 따르면 원래의
-- 리스트 [MList L p]가 그대로 있고, 함수가 반환한 포인터 [p']에는 [MList L p']로 나타낸 리스트가
-- 있다. 두 리스트의 메모리가 완전히 분리되어 서로 독립적이라는 점이 분리 논리곱 기호인 별표에
-- 나타난다.
-- 
-- Lemma triple_mcopy : forall L p,
--   triple (mcopy p)
--     (MList L p)
--     (funloc p' => (MList L p) \* (MList L p')).
-- 
-- (** The proof structure is like the previous ones. While playing the script, try
--     to spot the places where - [mnil] produces an empty list of the form
--     [MList nil p'], - the recursive call produces a list of the form
--     [MList L' q'], and - [mcons] produces a list of the form [MList (x::L') p'].
-- 증명 구조는 앞의 예들과 비슷하다. 스크립트를 실행하면서 [mnil]이 [MList nil p'] 꼴의 빈 리스트를
-- 만드는 지점, 재귀 호출이 [MList L' q'] 꼴의 리스트를 만드는 지점, [mcons]가 [MList (x::L') p']
-- 꼴의 리스트를 만드는 지점을 찾아보라.
--     *)
-- Proof using.
--   intros. gen p. induction_wf IH: list_sub L.
--   xwp. xapp. xchange MList_if. xif.
--   { intros C.
-- (** Note that [C] is actually [val_loc p = val_loc null], and not simply
--     [p = null]. This explains why a call to [subst] does nothing. If needed, use
--     the TLC tactic, [inverts C] or [invert C] to exploit the equality. In this
--     specific proof, though, we don't need that. *)
-- [C]가 나타내는 등식은 단순한 [p = null]이 아니라 [val_loc p = val_loc null]이다. 이 때문에
-- [subst]를 호출해도 아무 변화가 없다. 이 등식을 사용해야 한다면 TLC 전술 [inverts C] 또는
-- [invert C]를 쓰면 된다. 여기서는 그럴 필요가 없다.
--     case_if. (* automatically rules out the case [p <> null] *)
-- [p <> null]인 경우를 자동으로 배제한다.
--     xpull. intros E. subst L.
--     xapp. xsimpl. { auto. }
--     subst. xchange <- MList_nil. auto. }
--   { intros C. case_if. (* automatically rules out [p = null] *)
-- [p = null]인 경우를 자동으로 배제한다.
--     xpull. intros x q L' E. subst L.
--     xapp. xapp. xapp. intros q'.
--     xapp. intros p'.
--     xchange <- MList_cons. xsimpl. auto. }
-- Qed.
-- 
-- (** A Rocq expert would typically write the same proof script in a more compact
--     fashion, as follows. Recall that the token [->] can be provided instead of a
--     fresh name to indicate on-the-fly substitution, and that the star token
--     after a tactic indicates a call to [eauto]. *)
-- Rocq에 익숙한 사람은 같은 증명을 아래와 같이 더 짧게 작성할 수 있다. 새 이름 대신 [->]를 주면
-- 즉시 치환하고, 전술 뒤에 별표를 붙이면 [eauto]를 호출한다는 점을 기억하자.
-- 
-- Lemma triple_mcopy' : forall L p,
--   triple (mcopy p)
--     (MList L p)
--     (funloc p' => (MList L p) \* (MList L p')).
-- Proof using.
--   intros. gen p. induction_wf IH: list_sub L.
--   xwp. xapp. xchange MList_if. xif; intros C; case_if; xpull.
--   { intros ->. xapp. xsimpl*. subst. xchange* <- MList_nil. }
--   { intros x q L' ->. xapp. xapp. xapp. intros q'.
--     xapp. intros p'. xchange <- MList_cons. xsimpl*. }
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Length Function for Lists *)
-- ** 리스트 길이 함수
-- 
-- (** The function [mlength] computes the length of a mutable linked list.
-- [mlength]는 가변 연결 리스트의 길이를 계산한다.
-- 
-- OCaml:
-- 
--     let rec mlength p =
--       if p == null
--         then 0
--         else 1 + mlength p.tail
-- 재귀 함수 mlength p는 p == null이면 0을 반환하고, 그렇지 않으면 1 + mlength p.tail을 반환한다.
-- *)
-- 
-- Definition mlength : val :=
--   <{ fix 'f 'p =>
--        let 'b = ('p = null) in
--        if 'b
--          then 0
--          else (let 'q = 'p`.tail in
--                let 'n = 'f 'q in
--                'n + 1) }>.

def mlength : Val :=
  (.fix "f" "p"
    (.letE "b" (binary .eqLoc (.var "p") (.val (.loc 0)))
      (.ite (.var "b")
        (.val (.int 0))
        (.letE "q" (.app (.val (val_get_field tail)) (.var "p"))
          (.letE "n" (callArgs (.var "f") [(.var "q")])
            (binary .add (.var "n") (.val (.int 1))))))))

-- 
-- (** **** Exercise: 3 stars, standard, especially useful (triple_mlength)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (triple_mlength)
-- 
--     Prove the correctness of the function [mlength]. Hint: use the tactic
--     [rew_list] to normalize list expressions -- in particular, to prove
--     [length L' + 1 = length (x :: L')]. *)
-- [mlength]의 정확성을 증명하라. [rew_list] 전술로 리스트 식을 정규화하면 특히
-- [length L' + 1 = length (x :: L')]를 증명할 때 유용하다.
-- 
-- Lemma triple_mlength : forall L p,
--   triple (mlength p)
--     (MList L p)
--     (fun r => \[r = val_int (length L)] \* (MList L p)).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_mlength (xs : List Val) (p : Nat) :
    triple (invoke mlength [.loc p]) (MList xs p)
      (fun r => hstar (hpure (r = .int xs.length)) (MList xs p)) := by
  sorry

-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Alternative Length Function for Lists *)
-- ** 리스트 길이를 구하는 다른 방법
-- 
-- (** In this section, we consider an alternative implementation of [mlength] that
--     uses an auxiliary reference cell to keep track of the number of cells
--     traversed so far. The list is traversed recursively, incrementing the
--     contents of the reference once for every cell.
-- 이번에는 지금까지 방문한 셀 수를 보조 참조 셀에 기록하는 방식으로 [mlength]를 구현한다. 리스트를
-- 재귀적으로 순회하면서 셀을 하나 방문할 때마다 참조 셀의 값을 1씩 늘린다.
-- 
-- OCaml:
-- 
--     let rec listacc c p =
--       if p == null
--         then ()
--         else (incr c; listacc c p.tail)
-- 재귀 함수 listacc c p는 p == null이면 ()를 반환하고, 그렇지 않으면 incr c로 카운터를 하나 올린
-- 뒤 listacc c p.tail을 호출한다.
-- 
--     let mlength' p =
--       let c = ref 0 in
--       listacc c p;
--       !c
-- mlength' p는 ref 0으로 카운터 c를 만든 뒤 listacc c p를 호출하고, !c로 카운터의 최종 값을 읽어
-- 반환한다.
-- *)
-- 
-- Definition acclength : val :=
--   <{ fix 'f 'c 'p =>
--        let 'b = ('p <> null) in
--        if 'b then
--          incr 'c;
--          let 'q = 'p`.tail in
--          'f 'c 'q
--        end }>.

def acclength : Val :=
  (.fix "f" "c"
    (.fn "p"
      (.letE "b" (binary .neLoc (.var "p") (.val (.loc 0)))
        (.ite (.var "b")
          (.seq (callArgs (.val SLF.Basic.incr) [(.var "c")])
            (.letE "q" (.app (.val (val_get_field tail)) (.var "p"))
              (callArgs (.var "f") [(.var "c"), (.var "q")])))
          (.val .unit)))))

-- 
-- Definition mlength' : val :=
--   <{ fun 'p =>
--        let 'c = ref 0 in
--        acclength 'c 'p;
--        get_and_free 'c }>.

def mlength' : Val :=
  (.fn "p"
    (.letE "c" (callArgs (.val (.prim .alloc)) [(.val (.int 0))])
      (.seq (callArgs (.val acclength) [(.var "c"), (.var "p")])
        (callArgs (.val SLF.Basic.get_and_free) [(.var "c")]))))

-- 
-- (** (Recall that [get_and_free] was defined in chapter [Basic]. *)
-- [get_and_free]는 [Basic] 장에서 정의했다.
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (triple_mlength')
-- **** 연습문제: 별 3개, 표준, 특히 유용 (triple_mlength')
-- 
--     Prove the correctness of the function [mlength']. Hint: start by stating a
--     lemma [triple_acclength] expressing the specification of the recursive
--     function [acclength]. Make sure to generalize the appropriate variables
--     before applying the well-founded induction tactic. Then complete the proof
--     of the specification [triple_mlength'], using [xapp triple_acclength] to
--     reason about the call to the auxiliary function. Recall that [rew_list] can
--     be used to simplify [length (x :: L')] into [length L' + 1] and that [math]
--     can be used to prove arithmetic equalities such as
--     [(n + 1) + m = n + (m + 1)]. *)
-- [mlength']의 정확성을 증명하라. 먼저 재귀 함수 [acclength]의 명세를 나타내는 보조정리
-- [triple_acclength]를 작성하라. 정초 귀납법 전술을 쓰기 전에 어떤 변수를 일반화해야 하는지
-- 확인하라. 그런 다음 [xapp triple_acclength]로 보조 함수 호출을 처리해 [triple_mlength']의 증명을
-- 완성하라. [rew_list]로 [length (x :: L')]를 [length L' + 1]로 단순화할 수 있고, [math]로
-- [(n + 1) + m = n + (m + 1)] 같은 산술 등식을 증명할 수 있다.
-- 
-- (* FILL IN HERE *)
-- 
-- Lemma triple_mlength' : forall L p,
--   triple (mlength' p)
--     (MList L p)
--     (fun r => \[r = val_int (length L)] \* (MList L p)).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_mlength' (xs : List Val) (p : Nat) :
    triple (invoke mlength' [.loc p]) (MList xs p)
      (fun r => hstar (hpure (r = .int xs.length)) (MList xs p)) := by
  sorry

-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Free Function for Lists *)
-- ** 리스트 메모리 해제 함수
-- 
-- (** The operation [mfree] deallocates all the cells in a given list. Each cell
--     consists of a record that can be deallocated using the primitive operation
--     [delete]. The deallocation of a list is implemented by recursively
--     traversing the list, invoking [delete] on each cell after reading its tail
--     pointer.
-- [mfree]는 주어진 리스트의 모든 셀을 해제한다. 각 셀은 레코드이므로 기본 연산 [delete]로 해제할
-- 수 있다. 리스트를 재귀적으로 순회하면서 각 셀의 tail 포인터를 먼저 읽은 뒤 그 셀에 [delete]를
-- 호출한다.
-- 
-- OCaml:
-- 
--     let rec mfree p =
--       if p != null then begin
--         let q = p.tail in
--         delete p;
--         mfree q
--       end
-- 재귀 함수 mfree p는 p != null일 때 p.tail을 q에 저장한다. 그런 다음 delete p로 현재 셀을
-- 해제하고 mfree q로 나머지 리스트를 해제한다.
-- *)
-- 
-- Definition mfree : val :=
--   <{ fix 'f 'p =>
--        let 'b = ('p <> null) in
--        if 'b then
--          let 'q = 'p`.tail in
--          delete 'p;
--          'f 'q
--        end }>.

def mfree : Val :=
  (.fix "f" "p"
    (.letE "b" (binary .neLoc (.var "p") (.val (.loc 0)))
      (.ite (.var "b")
        (.letE "q" (.app (.val (val_get_field tail)) (.var "p"))
          (.seq (callArgs (.val (.prim .deleteBlock)) [(.var "p")])
            (callArgs (.var "f") [(.var "q")])))
        (.val .unit))))

-- 
-- (** The precondition of [mfree] requires a full list [MList L p]. The
--     postcondition is empty: the entire list is destroyed. *)
-- [mfree]의 사전조건은 리스트 전체인 [MList L p]를 요구한다. 사후조건은 빈 힙이다. 리스트가 통째로
-- 해제되었기 때문이다.
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (Triple_mfree)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (Triple_mfree)
-- 
--     Verify the function [mfree]. *)
-- 함수 [mfree]를 검증하라.
-- 
-- Lemma triple_mfree : forall L p,
--   triple (mfree p)
--     (MList L p)
--     (fun _ => \[]).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_mfree (xs : List Val) (p : Nat) :
    triple (invoke mfree [.loc p]) (MList xs p) (fun _ => hempty) := by
  sorry

-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** In-Place Reversal Function for Lists *)
-- ** 제자리에서 리스트를 뒤집는 함수
-- 
-- (** The function [mrev] takes as argument a pointer to a mutable list, and
--     returns a pointer on the reverse list, that is, a list with elements in the
--     reverse order. The cells from the input list are reused for constructing the
--     output list: the operation is said to be "in place".
-- [mrev]는 가변 리스트를 가리키는 포인터를 받아 원소 순서를 뒤집은 리스트의 포인터를 반환한다.
-- 출력 리스트를 만들 때 입력 리스트의 셀을 그대로 재사용하기 때문에 이를 ‘제자리(in-place)’
-- 연산이라고 한다.
-- 
-- OCaml:
-- 
--     let rec mrev_aux p1 p2 =
--       if p2 == null
--         then p1
--         else (let p3 = p2.tail in
--               p2.tail <- p1;
--               mrev_aux p2 p3)
-- 재귀 함수 mrev_aux p1 p2는 p2 == null이면 p1을 반환한다. 그렇지 않으면 p2.tail을 p3에 보관하고
-- p2.tail이 p1을 가리키도록 바꾼 뒤 mrev_aux p2 p3를 호출한다.
-- 
--     let mrev p =
--       mrev_aux null p
-- mrev p는 mrev_aux null p를 호출해 앞쪽 리스트가 비어 있는 상태에서 시작한다.
-- *)
-- 
-- Definition mrev_aux : val :=
--   <{ fix 'f 'p1 'p2 =>
--        let 'b = ('p2 = null) in
--        if 'b
--          then 'p1
--          else (
--            let 'p3 = 'p2`.tail in
--            'p2`.tail := 'p1;
--            'f 'p2 'p3) }>.

def mrev_aux : Val :=
  (.fix "f" "p1"
    (.fn "p2"
      (.letE "b" (binary .eqLoc (.var "p2") (.val (.loc 0)))
        (.ite (.var "b")
          (.var "p1")
          (.letE "p3" (.app (.val (val_get_field tail)) (.var "p2"))
            (.seq (callArgs (.val (val_set_field tail)) [(.var "p2"), (.var "p1")])
              (callArgs (.var "f") [(.var "p2"), (.var "p3")])))))))

-- 
-- Definition mrev : val :=
--   <{ fun 'p =>
--        mrev_aux null 'p }>.

def mrev : Val :=
  (.fn "p"
    (callArgs (.val mrev_aux) [(.val (.loc 0)), (.var "p")]))

-- 
-- (** **** Exercise: 4 stars, standard, optional (triple_mrev)
-- **** 연습문제: 별 4개, 표준, 선택 (triple_mrev)
-- 
--     Prove the correctness of the functions [mrev_aux] and [mrev]. Hint: here
--     again, start by stating a lemma [triple_mrev_aux] expressing the
--     specification of the recursive function [mrev_aux]. Make sure to generalize
--     the appropriate variables before applying the well-founded induction tactic.
-- [mrev_aux]와 [mrev]의 정확성을 증명하라. 이번에도 먼저 재귀 함수 [mrev_aux]의 명세를 나타내는
-- 보조정리 [triple_mrev_aux]를 작성하라. 정초 귀납법 전술을 적용하기 전에는 적절한 변수들을
-- 일반화해야 한다.
-- 
--     Then complete the proof of [triple_mrev], using [xapp triple_mrev_aux].
--     Hint: in [triple_mrev], you will need to create an empty list out of thin
--     air, using [xchange <- (MList_nil null)]. Also, make sure to call [rew_list]
--     before [xsimpl]; otherwise [xsimpl] might not guess the right existential
--     variable. The syntax [xsimpl v] is also available if you want to specify the
--     witness [x] inside a goal of the form [H1 ==> (\exists x, H2)]. *)
-- 이어서 [xapp triple_mrev_aux]를 사용해 [triple_mrev]의 증명을 완성하라. [triple_mrev]에서는
-- [xchange <- (MList_nil null)]로 추가 자원 없이 빈 리스트를 만들어야 한다. 또한 [xsimpl]보다
-- [rew_list]를 먼저 호출하라. 순서를 바꾸면 [xsimpl]이 존재 변수에 들어갈 값을 올바르게 추론하지
-- 못할 수 있다. [H1 ==> (\exists x, H2)] 꼴의 목표에서 [x]의 증인 값을 직접 지정하려면 [xsimpl v]
-- 문법을 쓸 수도 있다.
-- 
-- (* FILL IN HERE *)
-- 
-- Lemma triple_mrev : forall L p,
--   triple (mrev p)
--     (MList L p)
--     (funloc q => MList (rev L) q).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_mrev (xs : List Val) (p : Nat) :
    triple (invoke mrev [.loc p]) (MList xs p) (atLocation (MList xs.reverse)) := by
  sorry

-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * More Details *)
-- * 더 알아보기
-- 
-- (** The rest of this chapter presents the formal verification of more advanced
--     data structures and algorithms. The remaining chapters in the book explain
--     how to construct the program verification framework that we have been using
--     so far.
-- 이 장의 나머지 부분에서는 더 복잡한 자료구조와 알고리즘을 형식적으로 검증한다. 이후의 장에서는
-- 지금까지 사용한 프로그램 검증 프레임워크를 어떻게 구성하는지 설명한다.
-- 
--     The two aspects are completely orthogonal. Thus, if you have time and are
--     interested in the practical aspects of program verification, you should
--     complete the present chapter before moving on. On the other hand, if you are
--     eager to dive into the construction of Separation Logic, then you may safely
--     move on to the next chapter and come back to this later. *)
-- 두 주제는 서로 독립적이다. 시간이 있고 프로그램 검증의 실제 활용에 관심이 있다면 이 장을 끝까지
-- 읽고 다음 장으로 넘어가면 된다. 분리 논리 자체의 구성 방법이 더 궁금하다면 먼저 다음 장을 읽고
-- 나중에 이 부분으로 돌아와도 무방하다.
-- 
-- (* ================================================================= *)
-- (** ** A Stack Represented as a List and a Size *)
-- ** 리스트와 크기로 표현한 스택
-- 
-- Module SizedStack.
-- 
-- (** In this section, we consider the implementation of a mutable stack featuring
--     a constant-time access to the size of the stack. This stack structure
--     consists of a 2-field record storing a pointer to a mutable linked list plus
--     an integer recording the length of that list. The implementation includes a
--     function [create] to allocate an empty stack, a function [sizeof] for
--     reading the size, and functions [push], [top], and [pop] for manipulating
--     the top of the stack.
-- 이번 절에서는 스택의 크기를 상수 시간에 읽을 수 있는 가변 스택을 구현한다. 스택은 필드가 두 개인
-- 레코드다. 한 필드는 가변 연결 리스트의 포인터를, 다른 필드는 그 리스트의 길이를 정수로 저장한다.
-- 구현에는 빈 스택을 할당하는 [create], 크기를 읽는 [sizeof], 스택의 맨 위 원소를 조작하는 [push],
-- [top], [pop]이 있다.
-- 
-- OCaml:
-- 
--     type 'a stack = {
--       data : 'a list;
--       size : int }
-- 'a stack은 data 필드에 'a list를, size 필드에 int를 저장하는 레코드 타입이다.
-- 
--     let create () =
--       { data = null;
--         size = 0 }
-- create ()는 data가 null이고 size가 0인 레코드를 만든다.
-- 
--     let sizeof s =
--       s.size
-- 
--     let push p x =
--       s.data <- mcons x s.data;
--       s.size <- s.size + 1
-- push는 mcons x s.data로 x를 리스트 앞에 붙여 s.data를 갱신한 뒤 s.size를 1 늘린다.
-- 
--     let top s =
--       let p = s.data in
--       p.head
-- top s는 s.data를 p에 읽고 p.head를 반환한다.
-- 
--     let pop s =
--       let p = s.data in
--       let x = p.head in
--       let q = p.tail in
--       delete p;
--       s.data <- q in
--       s.size <- s.size - 1;
--       x
-- pop s는 s.data의 셀을 p라 하고 p.head와 p.tail을 각각 x와 q에 보관한다. delete p로 셀을 해제한
-- 뒤 s.data를 q로 바꾸고 s.size를 1 줄인 다음 x를 반환한다.
-- *)
-- 
-- (** The constants [data] and [size] are introduced as identifiers for the record
--     fields of the type ['a stack]. *)
-- 상수 [data]와 [size]는 타입 ['a stack]의 레코드 필드를 가리키는 식별자다.
-- 
-- Definition data : field := 0%nat.
-- Definition size : field := 1%nat.

def data : Field := 0

def size : Field := 1

-- 
-- (** The representation predicate for the stack takes the form [Stack L s], where
--     [s] denotes the location of the record describing the stack and [L] denotes
--     the list of items stored in the stack. The underlying mutable list is
--     described as [MList L p], where [p] is the location [p] stored in the first
--     field of the record. The definition of [Stack] is as follows. *)
-- 스택의 표현 술어는 [Stack L s] 꼴이다. [s]는 스택을 나타내는 레코드의 위치이고 [L]은 스택에
-- 저장된 원소들의 리스트다. 내부의 가변 리스트는 [MList L p]로 나타낸다. 이때 [p]는 레코드의 첫
-- 번째 필드에 저장된 위치 [p]다. [Stack]은 다음과 같이 정의한다.
-- 
-- Definition Stack (L:list val) (s:loc) : hprop :=
--   \exists p, s ~~~>`{ data := p; size := length L } \* (MList L p).

def Stack (xs : List Val) (s : Nat) : HProp Val := hexists fun p : Nat =>
  hstar (hrecord [(data, .loc p), (size, .int xs.length)] s) (MList xs p)

-- 
-- (** Observe that the predicate [Stack] does not expose the location of the
--     mutable list; this location is existentially quantified in the definition.
--     It also does not expose the size of the stack, as this value can be obtained
--     from [length L]. Let's start with the specification and verification of
--     [create] and [sizeof]. *)
-- [Stack]의 정의에서는 가변 리스트의 위치를 존재 한정자로 묶기 때문에 술어 밖으로 그 위치가
-- 드러나지 않는다. 스택의 크기도 [length L]에서 구할 수 있으므로 따로 노출하지 않는다. 먼저
-- [create]와 [sizeof]의 명세와 검증을 살펴보자.
-- 
-- Definition create : val :=
--   <{ fun 'u =>
--       `{ data := null; size := 0 } }>.

def create : Val :=
  (.fn "u"
    (callArgs (.val (val_new_hrecord_2 data size)) [(.val (.loc 0)), (.val (.int 0))]))

-- 
-- Lemma triple_create :
--   triple (create ())
--     \[]
--     (funloc s => Stack nil s).
-- Proof using.
--   xwp. xapp triple_new_hrecord_2; auto. intros s.
--   unfold Stack. xsimpl*. xchange* <- (MList_nil null).
-- Qed.

theorem triple_create : triple (invoke create [.unit]) hempty (atLocation (Stack [])) := by
  intro h hh
  apply Eval.appFn
  refine eval_conseq (SLF.Records.triple_new_hrecord_2 data size (.loc 0) (.int 0) rfl rfl h hh) ?_
  rintro _ s ⟨p, rfl, hp⟩
  refine ⟨p, rfl, 0, ?_⟩
  have emp : MList [] 0 = hempty := hprop_eq fun _ => ⟨And.left, fun e => ⟨e, rfl⟩⟩
  change hstar _ (MList [] 0) s
  rw [emp, hstar_hempty_r]
  exact hp
-- 
-- (** The [sizeof] operation returns the contents of the [size] field of a stack.
-- [sizeof]는 스택의 [size] 필드에 저장된 값을 반환한다.
--     *)
-- 
-- Definition sizeof : val :=
--   <{ fun 'p =>
--       'p`.size }>.

def sizeof : Val :=
  (.fn "p"
    (.app (.val (val_get_field size)) (.var "p")))

-- 
-- Lemma triple_sizeof : forall L s,
--   triple (sizeof s)
--     (Stack L s)
--     (fun r => \[r = length L] \* Stack L s).
-- Proof using.
--   xwp. unfold Stack. xpull. intros p. xapp. xsimpl*.
-- Qed.

theorem triple_sizeof (xs : List Val) (s : Nat) :
    triple (invoke sizeof [.loc s]) (Stack xs s) (fun r => hstar (hpure (r = .int xs.length)) (Stack xs s)) := by
  rintro h ⟨p, hs⟩
  apply Eval.appFn
  let fs : Fields := [(data, .loc p), (size, .int xs.length)]
  have lookup : hfields_lookup size fs = some (.int xs.length) := rfl
  refine eval_conseq (triple_frame (MList xs p) (triple_get_field_hrecord fs s size _ lookup) h hs) ?_
  intro r h' hr
  rw [hstar_assoc, hstar_hpure_l] at hr
  exact (hstar_hpure_l _ _ _).mpr ⟨hr.1, p, hr.2⟩
-- 
-- (** The [push] operation extends the head of the list and increments the size
--     field. *)
-- [push]는 리스트의 맨 앞에 원소를 추가하고 크기 필드의 값을 1 늘린다.
-- 
-- Definition push : val :=
--   <{ fun 's 'x =>
--        let 'p = 's`.data in
--        let 'p2 = mcons 'x 'p in
--        's`.data := 'p2;
--        let 'n = 's`.size in
--        let 'n2 = 'n + 1 in
--        's`.size := 'n2 }>.

def push : Val :=
  (.fn "s"
    (.fn "x"
      (.letE "p" (.app (.val (val_get_field data)) (.var "s"))
        (.letE "p2" (callArgs (.val mcons) [(.var "x"), (.var "p")])
          (.seq (callArgs (.val (val_set_field data)) [(.var "s"), (.var "p2")])
            (.letE "n" (.app (.val (val_get_field size)) (.var "s"))
              (.letE "n2" (binary .add (.var "n") (.val (.int 1)))
                (callArgs (.val (val_set_field size)) [(.var "s"), (.var "n2")]))))))))

-- 
-- (** **** Exercise: 3 stars, standard, especially useful (triple_push)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (triple_push)
-- 
--     Prove the following specification for the [push] operation. *)
-- [push] 연산의 다음 명세를 증명하라.
-- 
-- Lemma triple_push : forall L s x,
--   triple (push s x)
--     (Stack L s)
--     (fun u => Stack (x::L) s).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_push (xs : List Val) (s : Nat) (x : Val) :
    triple (invoke push [.loc s, x]) (Stack xs s) (fun _ => Stack (x :: xs) s) := by
  sorry

-- 
-- (** [] *)
-- 
-- (** The [pop] operation extracts the element at the head of the list, updates
--     the [data] field to the tail of the list and decrements the size field. *)
-- [pop]은 리스트의 첫 원소를 꺼내고 [data] 필드가 리스트의 꼬리를 가리키도록 바꾼 뒤 크기 필드의
-- 값을 1 줄인다.
-- 
-- Definition pop : val :=
--   <{ fun 's =>
--        let 'p = 's`.data in
--        let 'x = 'p`.head in
--        let 'p2 = 'p`.tail in
--        delete 'p;
--        's`.data := 'p2;
--        let 'n = 's`.size in
--        let 'n2 = 'n - 1 in
--        's`.size := 'n2;
--        'x }>.

def pop : Val :=
  (.fn "s"
    (.letE "p" (.app (.val (val_get_field data)) (.var "s"))
      (.letE "x" (.app (.val (val_get_field head)) (.var "p"))
        (.letE "p2" (.app (.val (val_get_field tail)) (.var "p"))
          (.seq (callArgs (.val (.prim .deleteBlock)) [(.var "p")])
            (.seq (callArgs (.val (val_set_field data)) [(.var "s"), (.var "p2")])
              (.letE "n" (.app (.val (val_get_field size)) (.var "s"))
                (.letE "n2" (binary .sub (.var "n") (.val (.int 1)))
                  (.seq (callArgs (.val (val_set_field size)) [(.var "s"), (.var "n2")])
                    (.var "x"))))))))))

-- 
-- (** **** Exercise: 4 stars, standard, especially useful (triple_pop)
-- **** 연습문제: 별 4개, 표준, 특히 유용 (triple_pop)
-- 
--     Prove the following specification for the [pop] operation. Hint: You'll need
--     to unfold the definition of [Stack] as in the proofs above, and at some
--     point you'll want to destruct [L]. *)
-- [pop] 연산의 다음 명세를 증명하라. 앞의 증명처럼 [Stack]의 정의를 펼쳐야 하며, 증명 도중에 [L]의
-- 형태에 따라 경우를 나누면 된다.
-- 
-- Lemma triple_pop : forall L s,
--   L <> nil ->
--   triple (pop s)
--     (Stack L s)
--     (fun x => \exists L', \[L = x::L'] \* Stack L' s).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_pop (xs : List Val) (s : Nat) (nonempty : xs ≠ []) :
    triple (invoke pop [.loc s]) (Stack xs s)
      (fun x => hexists (fun ys : List Val => hstar (hpure (xs = x :: ys)) (Stack ys s))) := by
  sorry

-- 
-- (** [] *)
-- 
-- (** The [top] operation extracts the element at the head of the list. *)
-- [top]은 리스트의 첫 원소를 읽어 반환한다.
-- 
-- Definition top : val :=
--   <{ fun 's =>
--        let 'p = 's`.data in
--        'p`.head }>.

def top : Val :=
  (.fn "s"
    (.letE "p" (.app (.val (val_get_field data)) (.var "s"))
      (.app (.val (val_get_field head)) (.var "p"))))

-- 
-- (** **** Exercise: 2 stars, standard, optional (triple_top)
-- **** 연습문제: 별 2개, 표준, 선택 (triple_top)
-- 
--     Prove the following specification for the [top] operation. *)
-- [top] 연산의 다음 명세를 증명하라.
-- 
-- Lemma triple_top : forall L s,
--   L <> nil ->
--   triple (top s)
--     (Stack L s)
--     (fun x => \exists L', \[L = x::L'] \* Stack L s).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_top (xs : List Val) (s : Nat) (nonempty : xs ≠ []) :
    triple (invoke top [.loc s]) (Stack xs s)
      (fun x => hexists (fun ys : List Val => hstar (hpure (xs = x :: ys)) (Stack xs s))) := by
  sorry

-- 
-- (** [] *)
-- 
-- End SizedStack.
-- 
-- (* ================================================================= *)
-- (** ** Formalization of the Tree Representation Predicate [MTree] *)
-- ** 트리 표현 술어 [MTree]의 형식화
-- 
-- (** In this section, we generalize the ideas presented for linked lists to
--     binary trees that store integer values in their nodes. Just as mutable lists
--     are specified with respect to Rocq's purely functional lists, mutable binary
--     trees are specified with respect to Rocq trees.
-- 이 절에서는 연결 리스트에 적용한 방법을 각 노드에 정수를 저장하는 이진 트리로 확장한다. 가변
-- 리스트를 Rocq의 순수 함수형 리스트로 명세했듯이, 가변 이진 트리는 Rocq의 트리로 명세한다.
-- 
--     Consider the following inductive definition of the type [tree]. A leaf is
--     represented by the constructor [Leaf], and a node takes the form
--     [Node n T1 T2], where [n] is an integer and [T1] and [T2] are its two
--     subtrees. *)
-- 다음은 [tree] 타입의 귀납적 정의다. 잎은 생성자 [Leaf]로 나타내고, 노드는 [Node n T1 T2]로
-- 나타낸다. 여기서 [n]은 정수이고 [T1]과 [T2]는 두 부분 트리다.
-- 
-- Inductive tree : Type :=
--   | Leaf : tree
--   | Node : int -> tree -> tree -> tree.

inductive Tree where
  | leaf
  | node (n : Int) (left right : Tree)

-- 
-- Implicit Types T : tree.
-- 
-- (** In a program manipulating a mutable tree, an empty tree is represented using
--     the [null] pointer, and a node is represented in memory using a three-cell
--     record. The first field, "item", stores an integer. The other two fields,
--     "left" and "right", store pointers to the left and right subtrees,
--     respectively. *)
-- 가변 트리를 조작하는 프로그램에서는 빈 트리를 [null] 포인터로, 노드를 메모리에 있는 세 필드짜리
-- 레코드로 나타낸다. 첫 필드 "item"에는 정수를 저장한다. 나머지 두 필드 "left"와 "right"에는 각각
-- 왼쪽과 오른쪽 부분 트리의 포인터를 저장한다.
-- 
-- Definition item : field := 0%nat.
-- Definition left : field := 1%nat.
-- Definition right : field := 2%nat.

def item : Field := 0

def left : Field := 1

def right : Field := 2

-- 
-- (** The heap predicate [p ~~~>`{ item := n; left := p1; right := p2 }] describes
--     a record allocated at location [p], storing the integer [n] and the two
--     pointers [p1] and [p2].
-- 힙 술어 [p ~~~>`{ item := n; left := p1; right := p2 }]는 위치 [p]에 할당되어 정수 [n]과 두
-- 포인터 [p1], [p2]를 저장하는 레코드를 나타낸다.
-- 
--     The representation predicate [MTree T p], of type [hprop], asserts that the
--     mutable tree structure with root at location [p] describes the logical tree
--     [T]. The predicate is defined recursively on the structure of [T].
-- 타입이 [hprop]인 표현 술어 [MTree T p]는 위치 [p]를 루트로 하는 가변 트리 구조가 논리적 트리 [T]를
-- 나타낸다는 뜻이다. 이 술어는 [T]의 구조에 따라 재귀적으로 정의한다.
-- 
--     - If [T] is a [Leaf], then [p] is the null pointer.
-- - [T]가 [Leaf]이면 [p]는 널 포인터다.
--     - If [T] is a node [Node n T1 T2], then [p] is not null and at location
--       [p] one finds a record with field contents [n], [p1] and [p2], with
--       [MTree T1 p1] and [MTree T2 p2] describing the two subtrees. *)
-- - [T]가 노드 [Node n T1 T2]이면 [p]는 널이 아니다. 위치 [p]에는 [n], [p1], [p2]를 필드 값으로
-- 가지는 레코드가 있고 [MTree T1 p1]과 [MTree T2 p2]가 두 부분 트리를 나타낸다.
-- 
-- Fixpoint MTree (T:tree) (p:loc) : hprop :=
--   match T with
--   | Leaf => \[p = null]
--   | Node n T1 T2 => \exists p1 p2,
--          (p ~~~>`{ item := n; left := p1; right := p2 })
--       \* (MTree T1 p1)
--       \* (MTree T2 p2)
--   end.

def MTree : Tree → Nat → HProp Val
  | .leaf, p => hpure (p = 0)
  | .node n l r, p => hexists fun p₁ : Nat => hexists fun p₂ : Nat =>
    hstar (hrecord [(item, .int n), (left, .loc p₁), (right, .loc p₂)] p)
      (hstar (MTree l p₁) (MTree r p₂))

-- 
-- (* ================================================================= *)
-- (** ** Alternative Characterization of [MTree] *)
-- ** [MTree]를 표현하는 다른 방법
-- 
-- (** As for [MList], it is very useful for proofs to state three lemmas that
--     paraphrase the definition of [MTree]. The first two lemmas correspond to the
--     folding/unfolding rules for leaves and nodes. *)
-- [MList]의 경우처럼 [MTree]의 정의를 다시 쓴 보조정리 세 개를 마련해 두면 증명에 유용하다. 처음
-- 두 정리는 잎과 노드에서 정의를 접거나 펼치는 규칙에 해당한다.
-- 
-- Lemma MTree_Leaf : forall p,
--   (MTree Leaf p) = \[p = null].
-- Proof using. auto. Qed.

theorem MTree_leaf (p : Nat) : MTree .leaf p = hpure (p = 0) := rfl

-- 
-- Lemma MTree_Node : forall p n T1 T2,
--   (MTree (Node n T1 T2) p) =
--   \exists p1 p2,
--        (p ~~~>`{ item := n; left := p1; right := p2 })
--     \* (MTree T1 p1) \* (MTree T2 p2).
-- Proof using. auto. Qed.

theorem MTree_Node (p : Nat) (n : Int) (l r : Tree) : MTree (.node n l r) p =
    hexists (fun p₁ : Nat => hexists (fun p₂ : Nat =>
      hstar (hrecord [(item, .int n), (left, .loc p₁), (right, .loc p₂)] p)
        (hstar (MTree l p₁) (MTree r p₂)))) := rfl

-- 
-- (** The third lemma reformulates [MTree T p] using a case analysis on whether
--     [p] is the null pointer. This formulation matches the case analysis
--     typically performed in the code of functions that operates on trees. *)
-- 세 번째 정리는 [p]가 널 포인터인지에 따라 경우를 나누어 [MTree T p]를 표현한다. 이 형태는 트리를
-- 다루는 함수의 코드에서 일반적으로 사용하는 분기와 일치한다.
-- 
-- Lemma MTree_if : forall (p:loc) (T:tree),
--       (MTree T p)
--   ==> (If p = null
--         then \[T = Leaf]
--         else \exists n p1 p2 T1 T2, \[T = Node n T1 T2]
--              \* (p ~~~>`{ item := n; left := p1; right := p2 })
--              \* (MTree T1 p1) \* (MTree T2 p2)).
-- Proof using.
--   intros. destruct T as [|n T1 T2].
--   { xchange MTree_Leaf. intros M. case_if. xsimpl*. }
--   { xchange MTree_Node. intros p1 p2.
--     xchange hrecord_not_null. intros N. case_if. xsimpl*. }
-- Qed.

theorem MTree_if (nonnull : RecordNotNull) (p : Nat) (t : Tree) :
    SLF.Himpl.himpl (MTree t p) (if p = 0 then hpure (t = .leaf) else
      hexists (fun n : Int => hexists (fun p₁ : Nat => hexists (fun p₂ : Nat =>
        hexists (fun l : Tree => hexists (fun r : Tree => hstar (hpure (t = .node n l r))
          (hstar (hrecord [(item, .int n), (left, .loc p₁), (right, .loc p₂)] p)
            (hstar (MTree l p₁) (MTree r p₂))))))))) := by
  intro h ht
  cases t with
  | leaf =>
    obtain ⟨he, hp⟩ := ht
    rw [if_pos hp]
    exact ⟨he, rfl⟩
  | node n l r =>
    obtain ⟨p₁, p₂, hnode⟩ := ht
    have hn : p ≠ 0 := by
      obtain ⟨a, _, ha, _, _, _⟩ := hnode
      exact nonnull _ p a ha
    rw [if_neg hn]
    exact ⟨n, p₁, p₂, l, r, (hstar_hpure_l _ _ _).mpr ⟨rfl, hnode⟩⟩

-- 
-- (** Beyond this point, the definition of [Mtree] not longer needs to be
--     unfolded: we make it opaque. *)
-- 이제부터 [Mtree]의 정의를 직접 펼칠 필요가 없으므로 불투명하게 설정한다.
-- 
-- Opaque MTree.
-- 
-- (* ================================================================= *)
-- (** ** Additional Tooling for [MTree] *)
-- ** [MTree]의 추론을 돕는 도구
-- 
-- (** For reasoning about recursive functions over trees, it is useful to exploit
--     the well-founded order associated with "immediate subtrees". Concretely,
--     [tree_sub T1 T] asserts that the tree [T1] is either the left or the right
--     subtree of the tree [T]. This order may be exploited for verifying recursive
--     functions over trees using the tactic [induction_wf IH: tree_sub T]. The
--     relation [tree_sub] is defined as follows. *)
-- 트리에 대한 재귀 함수를 추론할 때는 ‘바로 아래 부분 트리’ 관계가 이루는 정초 순서를 이용하면
-- 편리하다. 구체적으로 [tree_sub T1 T]는 [T1]이 [T]의 왼쪽 또는 오른쪽 부분 트리라는 뜻이다. 트리
-- 재귀 함수를 검증할 때 [induction_wf IH: tree_sub T] 전술로 이 순서를 사용할 수 있다. 관계
-- [tree_sub]는 다음과 같이 정의한다.
-- 
-- Inductive tree_sub : binary (tree) :=
--   | tree_sub_1 : forall n T1 T2,
--       tree_sub T1 (Node n T1 T2)
--   | tree_sub_2 : forall n T1 T2,
--       tree_sub T2 (Node n T1 T2).

inductive TreeSub : Tree → Tree → Prop where
  | leftChild (n l r) : TreeSub l (.node n l r)
  | rightChild (n l r) : TreeSub r (.node n l r)

-- 
-- Lemma tree_sub_wf : wf tree_sub.
-- Proof using.
--   intros T. induction T; constructor; intros t' H; inversions~ H.
-- Qed.

theorem tree_sub_wf : WellFounded TreeSub := by
  constructor
  intro t
  induction t with
  | leaf => exact .intro _ (fun _ h => by cases h)
  | node n l r il ir =>
    exact .intro _ (fun _ h => by cases h <;> assumption)

-- 
-- #[global] Hint Resolve tree_sub_wf : wf.
-- 
-- (** For allocating fresh tree nodes as a 3-field record, we introduce the
--     operation [mnode n p1 p2], defined and specified as follows. *)
-- 필드가 세 개인 레코드로 새 트리 노드를 할당하기 위해 [mnode n p1 p2] 연산을 도입한다. 정의와
-- 명세는 다음과 같다.
-- 
-- Definition mnode : val :=
--   val_new_hrecord_3 item left right.

def mnode : Val := .fn "x" <| .fn "l" <| .fn "r" <|
  .letE "p" (.app (.val (val_alloc_hrecord [item, left, right])) (.val .unit)) <|
  .seq (callArgs (.val (val_set_field item)) [.var "p", .var "x"]) <|
  .seq (callArgs (.val (val_set_field left)) [.var "p", .var "l"]) <|
  .seq (callArgs (.val (val_set_field right)) [.var "p", .var "r"]) (.var "p")

-- 
-- (** A first specification of [mnode] describes the allocation of a record. *)
-- [mnode]의 첫 번째 명세는 레코드의 할당을 기술한다.
-- 
-- Lemma triple_mnode : forall n p1 p2,
--   triple (mnode n p1 p2)
--     \[]
--     (funloc p => p ~~~> `{ item := n ; left := p1 ; right := p2 }).
-- Proof using. intros. apply triple_new_hrecord_3; auto. Qed.

theorem triple_mnode (n : Int) (p₁ p₂ : Nat) :
    triple (invoke mnode [.int n, .loc p₁, .loc p₂]) hempty
      (atLocation (hrecord [(item, .int n), (left, .loc p₁), (right, .loc p₂)])) := by
  intro h hh
  slf_beta
  refine Eval.letE (triple_alloc_hrecord [item, left, right] rfl h hh) ?_
  rintro _ s ⟨p, rfl, hs⟩
  refine Eval.seq (triple_set_field_hrecord [(0, .uninit), (1, .uninit), (2, .uninit)]
    [(0, .int n), (1, .uninit), (2, .uninit)] p 0 (.int n) rfl s hs) ?_
  intro _ s' hs'
  refine Eval.seq (triple_set_field_hrecord [(0, .int n), (1, .uninit), (2, .uninit)]
    [(0, .int n), (1, .loc p₁), (2, .uninit)] p 1 (.loc p₁) rfl s' hs') ?_
  intro _ s'' hs''
  refine Eval.seq (triple_set_field_hrecord [(0, .int n), (1, .loc p₁), (2, .uninit)]
    [(0, .int n), (1, .loc p₁), (2, .loc p₂)] p 2 (.loc p₂) rfl s'' hs'') ?_
  intro _ _ hf
  exact Eval.val ⟨p, rfl, hf⟩
-- 
-- (** A second specification, derived from the first, asserts that, when provided
--     two subtrees [T1] and [T2] at locations [p1] and [p2], the operation
--     [mnode n p1 p2] builds, at a fresh location [p], a tree described by
--     [Mtree [Node n T1 T2] p]. Compared with the first specification, this second
--     specification is said to "transfer ownership" of the two subtrees. *)
-- 첫 번째 명세에서 유도한 두 번째 명세는 다음과 같다. 위치 [p1]과 [p2]에 두 부분 트리 [T1]과 [T2]가
-- 주어지면 [mnode n p1 p2]는 새 위치 [p]에 [Mtree [Node n T1 T2] p]로 나타낸 트리를 만든다. 첫
-- 번째 명세와 비교해 두 번째 명세는 두 부분 트리의 ‘소유권을 이전한다’고 말한다.
-- 
-- (** **** Exercise: 2 stars, standard, optional (triple_mnode')
-- **** 연습문제: 별 2개, 표준, 선택 (triple_mnode')
-- 
--     Prove the specification [triple_mnode'] for node allocation. Because this
--     specification refines the previous specification [triple_mnode], the proof
--     should begin with [xapp triple_mnode]. *)
-- 노드 할당의 명세 [triple_mnode']를 증명하라. 이 명세는 앞의 [triple_mnode]를 더 구체화한
-- 것이므로 [xapp triple_mnode]로 증명을 시작하면 된다.
-- 
-- Lemma triple_mnode' : forall T1 T2 n p1 p2,
--   triple (mnode n p1 p2)
--     (MTree T1 p1 \* MTree T2 p2)
--     (funloc p => MTree (Node n T1 T2) p).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_mnode' (l r : Tree) (n : Int) (p₁ p₂ : Nat) :
    triple (invoke mnode [.int n, .loc p₁, .loc p₂]) (hstar (MTree l p₁) (MTree r p₂))
      (atLocation (MTree (.node n l r))) := by
  sorry

-- 
-- #[global] Hint Resolve triple_mnode' : triple.
-- 
-- (** [] *)
-- 
-- (** Similarly to what we had done for [mnil], we could implement a function
--     [mleaf] that returns the [null] pointer and derive a specification for it in
--     terms of [MTree]. Instead, we will see through the next examples how one may
--     directly reason about occurrences of [null] appearing in tree- manipulating
--     code, using [xchange <- (MTree_Leaf null)] directly. *)
-- [mnil]에서 했던 것처럼 [null] 포인터를 반환하는 [mleaf] 함수를 구현하고 [MTree]를 이용해 그
-- 명세를 유도할 수도 있다. 다음 예제들에서는 대신 트리를 다루는 코드에 나타난 [null]을
-- [xchange <- (MTree_Leaf null)]로 직접 처리하는 방법을 살펴본다.
-- 
-- (* ================================================================= *)
-- (** ** Deep-Copy of a Tree *)
-- ** 트리의 깊은 복사
-- 
-- (** The operation [tree_copy] takes as argument a pointer [p] on a mutable tree
--     and returns a fresh copy of that tree. It is defined in a similar way to the
--     function [mcopy] for lists.
-- [tree_copy]는 가변 트리의 포인터 [p]를 받아 그 트리의 새 복사본을 반환한다. 리스트에 대한
-- [mcopy]와 비슷하게 정의한다.
-- 
-- OCaml:
-- 
--     let rec tree_copy p =
--       if p = null
--         then null
--         else mnode p.item (tree_copy p.left) (tree_copy p.right)
-- 재귀 함수 tree_copy p는 p = null이면 null을 반환한다. 그렇지 않으면 p.left와 p.right를 각각
-- 재귀적으로 복사한 뒤 mnode에 p.item과 두 복사본을 넘겨 새 노드를 만든다.
-- *)
-- 
-- Definition tree_copy :=
--   <{ fix 'f 'p =>
--        let 'b = ('p = null) in
--        if 'b then null else (
--          let 'n = 'p`.item in
--          let 'p1 = 'p`.left in
--          let 'p2 = 'p`.right in
--          let 'q1 = 'f 'p1 in
--          let 'q2 = 'f 'p2 in
--          mnode 'n 'q1 'q2
--       ) }>.

def tree_copy : Val :=
  (.fix "f" "p"
    (.letE "b" (binary .eqLoc (.var "p") (.val (.loc 0)))
      (.ite (.var "b")
        (.val (.loc 0))
        (.letE "n" (.app (.val (val_get_field item)) (.var "p"))
          (.letE "p1" (.app (.val (val_get_field left)) (.var "p"))
            (.letE "p2" (.app (.val (val_get_field right)) (.var "p"))
              (.letE "q1" (callArgs (.var "f") [(.var "p1")])
                (.letE "q2" (callArgs (.var "f") [(.var "p2")])
                  (callArgs (.val mnode) [(.var "n"), (.var "q1"), (.var "q2")])))))))))

-- 
-- (** **** Exercise: 3 stars, standard, especially useful (triple_tree_copy)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (triple_tree_copy)
-- 
--     Prove the specification of [tree_copy]. Hint: you'll need to use
--     [xchange <- (MTree_Leaf null)] twice. *)
-- [tree_copy]의 명세를 증명하라. [xchange <- (MTree_Leaf null)]을 두 번 사용해야 한다.
-- 
-- Lemma triple_tree_copy : forall p T,
--   triple (tree_copy p)
--     (MTree T p)
--     (funloc q => (MTree T p) \* (MTree T q)).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_tree_copy (p : Nat) (t : Tree) :
    triple (invoke tree_copy [.loc p]) (MTree t p) (atLocation (fun q => hstar (MTree t p) (MTree t q))) := by
  sorry

-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Computing the Sum of the Items in a Tree *)
-- ** 트리 원소의 합 계산하기
-- 
-- (** The operation [mtreesum] takes as argument the location [p] of a mutable
--     tree, and it returns the sum of all the integers stored in the nodes of that
--     tree. The implementation traverses the tree, using an auxiliary reference
--     cell to maintain the sum of all the items visited so far.
-- [mtreesum]은 가변 트리의 위치 [p]를 받아 노드들에 저장된 모든 정수의 합을 반환한다. 트리를
-- 순회하는 동안 보조 참조 셀에 지금까지 방문한 원소들의 합을 누적한다.
-- 
-- OCaml:
-- 
--     let rec treeacc c p =
--       if p <> null then (
--         c := !c + p.item;
--         treeacc c p.left;
--         treeacc c p.right)
-- 재귀 함수 treeacc c p는 p <> null일 때 c := !c + p.item으로 누적값을 갱신하고 treeacc c p.left와
-- treeacc c p.right를 차례로 호출한다.
-- 
--     let mtreesum p =
--       let c = ref 0 in
--       treeacc c p;
--       !c
-- mtreesum p는 ref 0으로 참조 셀 c를 만들고 treeacc c p로 트리를 순회한 뒤 !c를 반환한다.
-- *)
-- 
-- Definition treeacc : val :=
--   <{ fix 'f 'c 'p =>
--        let 'b = ('p <> null) in
--        if 'b then
--          let 'm = ! 'c in
--          let 'x = 'p`.item in
--          let 'm2 = 'm + 'x in
--          'c := 'm2;
--          let 'p1 = 'p`.left in
--          'f 'c 'p1;
--          let 'p2 = 'p`.right in
--          'f 'c 'p2
--        end }>.

def treeacc : Val :=
  (.fix "f" "c"
    (.fn "p"
      (.letE "b" (binary .neLoc (.var "p") (.val (.loc 0)))
        (.ite (.var "b")
          (.letE "m" (callArgs (.val (.prim .get)) [(.var "c")])
            (.letE "x" (.app (.val (val_get_field item)) (.var "p"))
              (.letE "m2" (binary .add (.var "m") (.var "x"))
                (.seq (binary .set (.var "c") (.var "m2"))
                  (.letE "p1" (.app (.val (val_get_field left)) (.var "p"))
                    (.seq (callArgs (.var "f") [(.var "c"), (.var "p1")])
                      (.letE "p2" (.app (.val (val_get_field right)) (.var "p"))
                        (callArgs (.var "f") [(.var "c"), (.var "p2")]))))))))
          (.val .unit)))))

-- 
-- Definition mtreesum : val :=
--   <{ fun 'p =>
--        let 'c = ref 0 in
--        treeacc 'c 'p;
--        get_and_free 'c }>.

def mtreesum : Val :=
  (.fn "p"
    (.letE "c" (callArgs (.val (.prim .alloc)) [(.val (.int 0))])
      (.seq (callArgs (.val treeacc) [(.var "c"), (.var "p")])
        (callArgs (.val SLF.Basic.get_and_free) [(.var "c")]))))

-- 
-- (** The specification of [mtreesum] is expressed in terms of the Rocq function
--     [treesum], which computes the sum of the node items stored in a logical
--     tree. This operation is defined by recursion over the tree. *)
-- [mtreesum]의 명세에는 논리적 트리의 노드에 저장된 원소의 합을 구하는 Rocq 함수 [treesum]을
-- 사용한다. 이 함수는 트리 구조에 대한 재귀로 정의한다.
-- 
-- Fixpoint treesum (T:tree) : int :=
--   match T with
--   | Leaf => 0
--   | Node n T1 T2 => n + treesum T1 + treesum T2
--   end.

def treesum : Tree → Int
  | .leaf => 0
  | .node n l r => n + treesum l + treesum r

-- 
-- (** **** Exercise: 4 stars, standard, optional (triple_mtreesum)
-- **** 연습문제: 별 4개, 표준, 선택 (triple_mtreesum)
-- 
--     Prove the correctness of the function [mtreesum]. Hint: to begin with, state
--     and prove the specification lemma [triple_treeacc]. *)
-- [mtreesum]의 정확성을 증명하라. 먼저 [triple_treeacc]의 명세를 보조정리로 작성하고 증명하라.
-- 
-- (* FILL IN HERE *)
-- 
-- Lemma triple_mtreesum : forall T p,
--   triple (mtreesum p)
--     (MTree T p)
--     (fun r => \[r = treesum T] \* (MTree T p)).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_mtreesum (t : Tree) (p : Nat) :
    triple (invoke mtreesum [.loc p]) (MTree t p)
      (fun r => hstar (hpure (r = .int (treesum t))) (MTree t p)) := by
  sorry

-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Verification of a Counter Function with Local State *)
-- ** 지역 상태를 가진 카운터 함수의 검증
-- 
-- (** This section is concerned with the verification of counter functions, which
--     feature internal, mutable state. A counter function [f] is a function that,
--     each time it is called, returns the next integer. Concretely, the first call
--     to [f()] returns [1], the second call returns [2], the third returns [3],
--     and so on.
-- 이 절에서는 내부에 가변 상태를 가진 카운터 함수를 검증한다. 카운터 함수 [f]는 호출될 때마다 다음
-- 정수를 반환한다. 구체적으로 [f()]의 첫 번째 호출은 [1], 두 번째 호출은 [2], 세 번째 호출은 [3]을
-- 반환하고 이후에도 같은 방식으로 증가한다.
-- 
--     A counter function can be implemented using a reference cell, [p], that
--     stores the integer last returned by the counter. Initially, the contents of
--     the cell is zero. Each time the counter function is called, the contents is
--     increased by one unit, and the new value of the contents is returned to the
--     caller.
-- 카운터 함수는 마지막으로 반환한 정수를 참조 셀 [p]에 저장하는 방식으로 구현할 수 있다. 처음에
-- 셀의 값은 0이다. 카운터 함수를 호출할 때마다 저장된 값을 1 늘리고 새 값을 호출자에게 반환한다.
-- 
--     The function [create_counter] produces a fresh counter function. Concretely,
--     [create_counter()] returns a counter function [f] that is independent from
--     any other previously existing counter function.
-- [create_counter]는 새 카운터 함수를 만든다. [create_counter()]가 반환하는 카운터 함수 [f]는
-- 이전부터 존재하던 다른 모든 카운터 함수와 독립적이다.
-- 
-- OCaml:
-- 
--     let create_counter () =
--        let p = ref 0 in
--        (fun () -> (incr p; !p))
-- create_counter ()는 ref 0으로 참조 셀 p를 만든 뒤, 호출될 때마다 incr p를 실행하고 !p를 읽어
-- 반환하는 함수를 돌려준다.
-- *)
-- 
-- Definition create_counter : val :=
--   <{ fun 'u =>
--        let 'p = ref 0 in
--        (fun_ 'u => (incr 'p; !'p)) }>.

def create_counter : Val :=
  (.fn "u"
    (.letE "p" (callArgs (.val (.prim .alloc)) [(.val (.int 0))])
      (.fn "u"
        (.seq (callArgs (.val SLF.Basic.incr) [(.var "p")])
          (callArgs (.val (.prim .get)) [(.var "p")])))))

-- 
-- (** In this section, we present two specifications for counter functions. The
--     first specification is the most direct, but it exposes the existence of the
--     reference cell, revealing implementation details about the counter function.
--     The second specification is more abstract, hiding from the client the
--     internal representation of the counter using an abstract representation
--     predicate. *)
-- 여기서는 카운터 함수에 대해 두 가지 명세를 제시한다. 첫 번째 명세는 가장 직접적이지만 참조 셀의
-- 존재, 즉 구현 세부 사항을 드러낸다. 두 번째 명세는 추상 표현 술어를 사용해 카운터의 내부 표현을
-- 클라이언트에게 숨긴다.
-- 
-- (** Let us begin with the simple, direct specification. The proposition
--     [CounterSpec f p] asserts that [f] is a counter function [f] whose internal
--     state is stored in a reference cell at location [p]. Thus, invoking [f] in a
--     state [p ~~> m] updates the state to [p ~~> (m+1)] and produces the output
--     value [m+1]. *)
-- 먼저 직접적인 명세부터 살펴보자. [CounterSpec f p]는 [f]가 위치 [p]의 참조 셀에 내부 상태를
-- 저장하는 카운터 함수라는 뜻이다. 따라서 상태 [p ~~> m]에서 [f]를 호출하면 상태는 [p ~~> (m+1)]로
-- 바뀌고 반환값은 [m+1]이 된다.
-- 
-- Definition CounterSpec (f:val) (p:loc) : Prop :=
--   forall m, triple (f ())
--                     (p ~~> m)
--                     (fun r => \[r = m+1] \* p ~~> (m+1)).

def CounterSpec (f : Val) (p : Nat) : Prop :=
  ∀ m : Int, triple (.app (.val f) (.val .unit)) (hsingle p (.int m))
    (fun r => hstar (hpure (r = .int (m + 1))) (hsingle p (.int (m + 1))))

-- 
-- Implicit Type f : val.
-- 
-- (** The function [create_counter] creates a fresh counter. Its precondition is
--     empty. Its postcondition asserts that the function [f] being returned
--     satisfies [CounterSpec f p] and the output state contains a cell [p ~~> 0]
--     for some existentially quantified location [p]. *)
-- [create_counter]는 새 카운터를 만든다. 사전조건은 빈 힙이다. 사후조건은 어떤 위치 [p]가 존재해서
-- 반환된 함수 [f]가 [CounterSpec f p]를 만족하고 결과 상태에는 [p ~~> 0]인 셀이 있음을 나타낸다.
-- 
-- Lemma triple_create_counter :
--   triple (create_counter ())
--     \[]
--     (fun f => \exists p, (p ~~> 0) \* \[CounterSpec f p]).
-- 
-- (** Observe how the postcondition that appears in the triple above refers to
--     [CounterSpec], which itself involves a triple. In other words, a triple
--     appears nested inside another triple. In technical terms, we are leveraging
--     the "impredicativity of triples", which holds as a consequence of the
--     "impredicativity of predicates" in the logic of Rocq. *)
-- 위 트리플의 사후조건은 [CounterSpec]을 사용하고, [CounterSpec] 자체에도 트리플이 들어 있다. 즉,
-- 한 트리플 안에 다른 트리플이 중첩되어 있다. 엄밀히 말하면 여기서 이용하는 성질은 ‘트리플의
-- 비서술성(impredicativity)’이며, 이는 Rocq 논리에서 술어가 비서술적이라는 성질로부터 따라온다.
-- 
-- (** The proof involves the use of a new tactic, called [xfun], for reasoning
--     about local function definitions. Here, [xfun] gives us the hypothesis [Hf]
--     that specifies the code of [f]. This hypothesis is of the form:
--     [forall v H' Q', (PRE H' CODE B POST Q') -> triple (f v) H' Q'], where [B]
--     denotes the code of the body of the function [f] instantiated on the
--     argument [v], and where [H'] and [Q'] denote arbitrary pre- and
--     postconditions. Exploiting this assumption enables the user to subsequently
--     derive triples about the local function [f], by reasoning about the code of
--     the [f], just in the same way as when the user invokes [xwp] for reasoning
--     about a top-level function. *)
-- 지역 함수 정의를 추론하기 위해 새 전술 [xfun]을 사용한다. 여기서 [xfun]을 적용하면 [f]의 코드를
-- 명세하는 가정 [Hf]를 얻는다. 그 형태는
-- [forall v H' Q', (PRE H' CODE B POST Q') -> triple (f v) H' Q']다. [B]는 [f]의 본문에 인자 [v]를
-- 대입한 코드이고, [H']와 [Q']는 임의의 사전조건과 사후조건이다. 이 가정이 있으면 최상위 함수에
-- [xwp]를 적용할 때처럼 [f]의 코드를 직접 추론해 지역 함수 [f]에 대한 트리플을 유도할 수 있다.
-- Proof using.
--   xwp. xapp. intros p.
--   xfun. intros f Hf.
--   xsimpl.
--   { intros m.
--     (* To reason about the call to the function [f], we can exploit [Hf], either
--        explicitly by calling [apply Hf], or automatically by calling [xapp]. *)
-- 함수 [f]의 호출을 처리하려면 [Hf]를 쓰면 된다. [apply Hf]로 명시적으로 적용하거나 [xapp]으로
-- 자동 적용할 수 있다.
--     xapp.
--     xapp. xapp. xsimpl. auto. }
-- Qed.

theorem triple_create_counter : triple (invoke create_counter [.unit]) hempty
    (fun f => hexists (fun p : Nat => hstar (hsingle p (.int 0)) (hpure (CounterSpec f p)))) := by
  intro h hh
  apply Eval.appFn
  refine Eval.letE (SLF.Rules.triple_ref (.int 0) h hh) ?_
  rintro _ s ⟨p, rfl, hp⟩
  apply Eval.fn
  refine ⟨p, ?_⟩
  change hstar (hsingle p (.int 0)) (hpure (CounterSpec _ p)) s
  rw [hstar_comm, hstar_hpure_l]
  refine ⟨?_, hp⟩
  intro m h₁ h₁ok
  apply Eval.appFn
  refine Eval.seq (SLF.Basic.triple_incr p m h₁ h₁ok) ?_
  intro _ h₂ h₂ok
  exact eval_conseq (SLF.Rules.triple_get p (.int (m+1)) h₂ h₂ok)
    (fun _ _ got => (hstar_hpure_l _ _ _).mpr got)
-- 
-- (** Let us move on to the presentation of more abstract specifications. Their
--     purpose is to hide from the client the existence of the reference cell used
--     to represent the internal state of the counter functions. To that end, we
--     introduce the heap predicate [IsCounter f n], which relates a function [f],
--     its current value [n], and the piece of memory state involved in the
--     implementation of this function. This piece of memory is of the form
--     [p ~~> n], for some location [p], such that [CounterSpec f p] holds. *)
-- 이제 더 추상적인 명세를 살펴보자. 목적은 카운터 함수의 내부 상태를 참조 셀로 나타낸다는 사실을
-- 클라이언트에게 숨기는 것이다. 힙 술어 [IsCounter f n]은 함수 [f]와 현재 값 [n], 그리고 구현에
-- 사용되는 메모리 조각 사이의 관계를 기술한다. 이 메모리 조각은 [CounterSpec f p]를 만족하는 어떤
-- 위치 [p]에 대해 [p ~~> n] 꼴이다.
-- 
-- Definition IsCounter (f:val) (n:int) : hprop :=
--   \exists p, p ~~> n \* \[CounterSpec f p].

def IsCounter (f : Val) (n : Int) : HProp Val :=
  hexists fun p : Nat => hstar (hsingle p (.int n)) (hpure (CounterSpec f p))

-- 
-- (** Using [IsCounter], we can reformulate the specification of [create_counter]
--     with a postcondition asserting that the output function [f] is described by
--     the heap predicate [IsCounter f 0]. *)
-- [IsCounter]를 사용하면 [create_counter]가 반환한 함수 [f]를 힙 술어 [IsCounter f 0]으로 기술하는
-- 사후조건을 작성할 수 있다.
-- 
-- Lemma triple_create_counter_abstract :
--   triple (create_counter ())
--     \[]
--     (fun f => IsCounter f 0).
-- (** This lemma is the same as [triple_create_counter], except that the reference
--     cell [p] is no longer explicitly mentioned in the postcondition. In other
--     words, the address of the reference cell [p] used internally by the counter
--     becomes hidden from the user. *)
-- 이 보조정리는 사후조건에 참조 셀 [p]를 명시하지 않는다는 점을 제외하면 [triple_create_counter]와
-- 같다. 다시 말해 카운터가 내부적으로 사용하는 참조 셀 [p]의 주소가 사용자에게 드러나지 않는다.
-- Proof using. unfold IsCounter. apply triple_create_counter. Qed.

theorem triple_create_counter_abstract : triple (invoke create_counter [.unit]) hempty
    (fun f => IsCounter f 0) := triple_create_counter
-- 
-- (** Next, we reformulate the specification of a call to a counter function. A
--     call to [f()], in a state satisfying [IsCounter f n], produces a state
--     satisfying [IsCounter f (n+1)], and returns [n+1]. *)
-- 카운터 함수 호출의 명세도 다시 써 보자. [IsCounter f n]을 만족하는 상태에서 [f()]를 호출하면
-- 결과 상태는 [IsCounter f (n+1)]을 만족하고 반환값은 [n+1]이다.
-- 
-- (** **** Exercise: 4 stars, standard, especially useful (triple_apply_counter_abstract)
-- **** 연습문제: 별 4개, 표준, 특히 유용 (triple_apply_counter_abstract)
-- 
--     Prove the abstract specification for a counter function. You will need to
--     begin the proof using the tactic [xtriple], for turning goal into a form on
--     which other x-tactics can be invoked. Then, use [xpull] to extract facts
--     from the precondition. *)
-- 카운터 함수의 추상 명세를 증명하라. 먼저 [xtriple] 전술로 목표를 다른 x-전술을 적용할 수 있는
-- 형태로 바꾼다. 그런 다음 [xpull]로 사전조건에서 사실을 꺼내라.
-- 
-- Lemma triple_apply_counter_abstract : forall f n,
--   triple (f ())
--     (IsCounter f n)
--     (fun r => \[r = n+1] \* (IsCounter f (n+1))).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_apply_counter_abstract (f : Val) (n : Int) :
    triple (invoke f [.unit]) (IsCounter f n)
      (fun r => hstar (hpure (r = .int (n + 1))) (IsCounter f (n + 1))) := by
  sorry

-- 
-- (** [] *)
-- 
-- Opaque IsCounter.
-- 
-- (** Finally, let us illustrate how a client might work with counter functions.
-- 마지막으로 클라이언트가 카운터 함수를 어떻게 사용하는지 예를 살펴보자.
-- 
-- OCaml:
-- 
--     let test_counter () =
--        let c1 = create_counter () in
--        let c2 = create_counter () in
--        let n1 = c1() in
--        let n2 = c2() in
--        let n3 = c1() in
--        n2 + n3
-- test_counter ()는 create_counter ()를 두 번 호출해 독립적인 카운터 c1과 c2를 만든다. c1(), c2(),
-- c1()을 차례로 호출해 결과를 n1, n2, n3에 저장한 뒤 n2 + n3을 반환한다.
-- *)
-- 
-- Definition test_counter : val :=
--   <{ fun 'u =>
--        let 'c1 = create_counter () in
--        let 'c2 = create_counter () in
--        let 'n1 = 'c1 () in
--        let 'n2 = 'c2 () in
--        let 'n3 = 'c1 () in
--        'n2 + 'n3 }>.

def test_counter : Val :=
  (.fn "u"
    (.letE "c1" (callArgs (.val create_counter) [(.val .unit)])
      (.letE "c2" (callArgs (.val create_counter) [(.val .unit)])
        (.letE "n1" (callArgs (.var "c1") [(.val .unit)])
          (.letE "n2" (callArgs (.var "c2") [(.val .unit)])
            (.letE "n3" (callArgs (.var "c1") [(.val .unit)])
              (binary .add (.var "n2") (.var "n3"))))))))

-- 
-- (** **** Exercise: 2 stars, standard, optional (triple_test_counter)
-- **** 연습문제: 별 2개, 표준, 선택 (triple_test_counter)
-- 
--     Prove the example function manipulating abstract counters. In the
--     specification below, the heap predicate [\exists H, H] corresponds to the
--     two counters, which we currently have no way of deallocating. The necessary
--     mechanism for garbage collection will be introduced later in chapter
--     [Affine].
-- 추상 카운터를 사용하는 위 예제 함수의 명세를 증명하라. 아래 명세에서 힙 술어 [\exists H, H]는 두
-- 카운터에 해당한다. 지금까지 배운 방법으로는 이 카운터들을 해제할 수 없다. 가비지 컬렉션에 필요한
-- 장치는 뒤의 [Affine] 장에서 소개한다.
-- 
--     Hint: use [xapp triple_create_counter_abstract] and
--     [xapp triple_apply_counter_abstract] to invoke the specifications. *)
-- 각 명세를 적용할 때 [xapp triple_create_counter_abstract]와 [xapp triple_apply_counter_abstract]를
-- 사용하라.
-- 
-- Lemma triple_test_counter :
--   triple (test_counter ())
--     \[]
--     (fun r => \[r = 3] \* (\exists H, H)).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_test_counter :
    triple (invoke test_counter [.unit]) hempty
      (fun r => hstar (hpure (r = .int 3)) (hexists (fun H : HProp Val => H))) := by
  sorry

-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Optional Material *)
-- * 선택 학습
-- 
-- (** The verification of higher-order functions, and of their interaction with
--     mutable state, was a formidable challenge prior to the introduction of
--     Separation Logic. The rest of this chapter illustrates how to reason about
--     imperative, higher-order programs. *)
-- 분리 논리가 등장하기 전에는 고차 함수 자체와 고차 함수가 가변 상태와 상호작용하는 방식을
-- 검증하기가 무척 어려웠다. 이 장의 나머지 부분에서는 명령형 고차 프로그램을 추론하는 방법을 예로
-- 살펴본다.
-- 
-- (* ================================================================= *)
-- (** ** Specification of a Higher-Order Repeat Operator *)
-- ** 고차 반복 연산자의 명세
-- 
-- (** Consider the higher-order iterator [repeat]: a call to [repeat f n] executes
--     [n] times the call [f()].
-- 고차 반복자 [repeat]를 살펴보자. [repeat f n]은 [f()] 호출을 [n]번 실행한다.
-- 
-- OCaml:
-- 
--     let rec repeat f n =
--       if n > 0 then (f(); repeat f (n-1))
-- 재귀 함수 repeat f n은 n > 0이면 f()를 한 번 실행한 뒤 repeat f (n-1)을 호출한다.
-- *)
-- 
-- Definition repeat : val :=
--   <{ fix 'g 'f 'n =>
--        let 'b = ('n > 0) in
--        if 'b then
--          'f ();
--          let 'n2 = 'n - 1 in
--          'g 'f 'n2
--        end }>.

def «repeat» : Val :=
  (.fix "g" "f"
    (.fn "n"
      (.letE "b" (binary .gt (.var "n") (.val (.int 0)))
        (.ite (.var "b")
          (.seq (callArgs (.var "f") [(.val .unit)])
            (.letE "n2" (binary .sub (.var "n") (.val (.int 1)))
              (callArgs (.var "g") [(.var "f"), (.var "n2")])))
          (.val .unit)))))

-- 
-- (** For simplicity, let us assume for now [n >= 0]. The specification of
--     [repeat n f] can be expressed in terms of an invariant, named [I],
--     describing the state in between every two calls to [f]. We assume that the
--     initial state satisfies [I 0]. Moreover, we assume that, for every index [i]
--     in the range from [0] (inclusive) to [n] (exclusive), a call [f()] can
--     execute in a state that satisfies [I i] and produce a state that satisfies
--     [I (i+1)]. The specification below asserts that, under these two
--     assumptions, after the [n] calls to [f()], the final state satisfies [I n].
--     The specification takes the form:
-- 간단히 하기 위해 [n >= 0]을 가정하자. [repeat n f]의 명세는 [f] 호출 사이의 상태를 나타내는
-- 불변식 [I]로 표현할 수 있다. 초기 상태는 [I 0]을 만족한다고 하자. 또한 [0] 이상 [n] 미만인 모든
-- 인덱스 [i]에 대해, [I i]를 만족하는 상태에서 [f()]를 호출하면 [I (i+1)]을 만족하는 상태에
-- 도달한다고 가정하자. 아래 명제는 이 두 가정 아래 [f()]를 [n]번 호출한 최종 상태가 [I n]을
-- 만족한다고 말한다. 명세의 형태는 다음과 같다.
-- 
--       n >= 0 ->
--       Hypothesis_on_f ->
--       triple (repeat f n)
--         (I 0)
--         (fun u => I n)
-- 
--     where [Hypothesis_on_f] is a proposition that captures the following
--     specification:
-- 여기서 [Hypothesis_on_f]는 다음 명세를 표현하는 명제다.
-- 
--       forall i,
--       0 <= i < n ->
--       triple (f ())
--         (I i)
--         (fun u => I (i+1))
-- 
--     The complete specification of [repeat n f] is thus as shown below. *)
-- 이를 모두 합치면 [repeat n f]의 전체 명세는 아래와 같다.
-- 
-- Lemma triple_repeat : forall (I:int->hprop) (f:val) (n:int),
--   n >= 0 ->
--   (forall i, 0 <= i < n ->
--     triple (f ())
--       (I i)
--       (fun u => I (i+1))) ->
--   triple (repeat f n)
--     (I 0)
--     (fun u => I n).
-- Proof using.
--   introv Hn Hf.
-- 
-- (** To establish this specification, we carry out a proof by induction over a
--     generalized specification, covering the case where there remains [m]
--     iterations to perform, for any value of [m] between [0] and [n] inclusive.
-- 이 명세를 증명하기 위해 남은 반복 횟수가 [m]인 경우까지 일반화한 뒤 귀납법을 적용한다. [m]은 [0]
-- 이상 [n] 이하인 임의의 값이다.
-- 
--       forall m, 0 <= m <= n ->
--       triple (repeat f m)
--         (I (n-m))
--         (fun u => I n))
-- 
--     We use the TLC tactics [cuts], a variant of [cut], to state show that the
--     generalized specification entails the statement of [triple_repeat]. *)
-- [cut]의 변형인 TLC 전술 [cuts]를 사용해 일반화한 명세를 제시하고, 그 명세에서 [triple_repeat]가
-- 따라옴을 보인다.
--   cuts G: (forall m, 0 <= m <= n ->
--     triple (repeat f m)
--       (I (n-m))
--       (fun u => I n)).
--   { replace 0 with (n - n). { eapply G. math. } { math. } }
-- (** We then carry a proof by induction: during the execution, the value of [m]
--     decreases step by step down to [0]. *)
-- 이어서 귀납법으로 증명한다. 실행이 진행될 때마다 [m]의 값이 한 단계씩 줄어 결국 [0]에 도달한다.
--   intros m. induction_wf IH: (downto 0) m. intros Hm.
--   xwp. xapp. xif; intros C.
-- (** We reason about the call to [f] *)
-- 먼저 [f]의 호출을 처리한다.
--   { xapp. { math. } xapp.
-- (** We next reason about the recursive call. *)
-- 다음으로 재귀 호출을 처리한다.
--     xapp. { math. } { math. }
-- (** We need to exploit an arithmetic equality. We do so using [math_rewrite],
--     which is a convenient TLC tactic to assert an equality proved by the [math]
--     tactic, then immediately invoke [rewrite] with this equality. *)
-- 여기서는 산술 등식 하나를 적용해야 한다. TLC 전술 [math_rewrite]를 사용하면 [math]로 그 등식을
-- 증명한 뒤 곧바로 그 등식에 따라 [rewrite]할 수 있다.
--     math_rewrite ((n - m) + 1 = n - (m - 1)). xsimpl. }
-- (** Finally, when [m] reaches zero, we check that we obtain [I n]. *)
-- 마지막으로 [m]이 0이 되었을 때 [I n]을 얻는지 확인한다.
--   { xval. math_rewrite (n - m = n). xsimpl. }
-- Qed.
-- 
-- 
-- (* ================================================================= *)
-- (** ** Specification of an Iterator on Mutable Lists *)
-- ** 가변 리스트 반복자의 명세
-- 
-- (** The operation [miter] takes as argument a function [f] and a pointer [p] on
--     a mutable list and invokes [f] on each of the items stored in that list.
-- [miter]는 함수 [f]와 가변 리스트의 포인터 [p]를 인자로 받아 리스트에 저장된 각 원소에 [f]를
-- 적용한다.
-- 
-- OCaml:
-- 
--     let rec miter f p =
--       if p <> null then (f p.head; miter f p.tail)
-- 재귀 함수 miter f p는 p <> null이면 f p.head로 첫 원소를 처리하고 miter f p.tail로 나머지
-- 리스트를 순회한다.
-- *)
-- 
-- Definition miter : val :=
--   <{ fix 'g 'f 'p =>
--        let 'b = ('p <> null) in
--        if 'b then
--          let 'x = 'p`.head in
--          'f 'x;
--          let 'q = 'p`.tail in
--          'g 'f 'q
--        end }>.

def miter : Val :=
  (.fix "g" "f"
    (.fn "p"
      (.letE "b" (binary .neLoc (.var "p") (.val (.loc 0)))
        (.ite (.var "b")
          (.letE "x" (.app (.val (val_get_field head)) (.var "p"))
            (.seq (callArgs (.var "f") [(.var "x")])
              (.letE "q" (.app (.val (val_get_field tail)) (.var "p"))
                (callArgs (.var "g") [(.var "f"), (.var "q")]))))
          (.val .unit)))))

-- 
-- (** The specification of [miter] follows the same structure as that of the
--     function [repeat] from the previous section, with two main differences. The
--     first difference is that the invariant is expressed not in terms of an index
--     [i] ranging from [0] to [n], but in terms of a prefix of the list [L] being
--     traversed. This prefix ranges from [nil] to the full list [L]. The second
--     difference is that the operation [miter f p] requires in its precondition,
--     in addition to [I nil], the description of the mutable list [MList L p].
--     This predicate is returned in the postcondition, unchanged, reflecting the
--     fact that the iteration process does not alter the contents of the list. *)
-- [miter]의 명세는 앞 절의 [repeat] 명세와 같은 구조를 따르되 두 가지가 다르다. 첫째, 불변식을 [0]부터
-- [n]까지 변하는 인덱스 [i] 대신 지금까지 순회한 리스트 [L]의 접두 부분으로 표현한다. 그 부분은
-- 처음에는 [nil]이고 마지막에는 리스트 [L] 전체다. 둘째, [miter f p]의 사전조건에는 [I nil] 외에
-- 가변 리스트를 나타내는 [MList L p]도 필요하다. 이 술어는 사후조건에서 그대로 돌아온다. 순회가
-- 리스트의 내용을 바꾸지 않았다는 뜻이다.
-- 
-- (** **** Exercise: 5 stars, standard, especially useful (triple_miter)
-- **** 연습문제: 별 5개, 표준, 특히 유용 (triple_miter)
-- 
--     Prove the correctness of [triple_miter]. *)
-- [triple_miter]의 정확성을 증명하라.
-- 
-- Lemma triple_miter : forall (I:list val->hprop) L (f:val) p,
--   (forall x L1 L2, L = L1++x::L2 ->
--     triple (f x)
--       (I L1)
--       (fun u => I (L1++(x::nil)))) ->
--   triple (miter f p)
--     (MList L p \* I nil)
--     (fun u => MList L p \* I L).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_miter (I : List Val → HProp Val) (xs : List Val) (f : Val) (p : Nat)
    (step : ∀ x before after, xs = before ++ x :: after →
      triple (invoke f [x]) (I before) (fun _ => I (before ++ [x]))) :
    triple (invoke miter [f, .loc p]) (hstar (MList xs p) (I []))
      (fun _ => hstar (MList xs p) (I xs)) := by
  sorry

-- 
-- (** [] *)
-- 
-- (** For exploiting the specification [triple_miter] to reason about a call to
--     [miter], it is necessary to provide an invariant [I] of type
--     [list val -> hprop], that is, of the form [fun (K:list val) => ...]. This
--     invariant, which generally cannot be inferred automatically, should describe
--     the state at the point where the iteration has traversed a prefix [K] of the
--     list [L]. Concretely, for reasoning about a call to [miter], one should
--     exploit the tactic [xapp (triple_miter (fun K => ...))]. An example appears
--     next. *)
-- [triple_miter] 명세로 [miter] 호출을 처리하려면 타입이 [list val -> hprop]인 불변식 [I], 즉
-- [fun (K:list val) => ...] 형태의 함수를 제공해야 한다. 보통 자동으로 추론할 수 없는 이 불변식은
-- 리스트 [L]의 접두 부분 [K]까지 순회한 시점의 상태를 나타내야 한다. 실제로는
-- [xapp (triple_miter (fun K => ...))] 전술로 [miter] 호출을 처리한다. 다음 예에서 그 사용법을 볼
-- 수 있다.
-- 
-- (* ================================================================= *)
-- (** ** Computing the Length of a Mutable List using an Iterator *)
-- ** 반복자로 가변 리스트의 길이 구하기
-- 
-- (** The function [mlength_using_miter] computes the length of a mutable list by
--     iterating over that list a function that increments a reference cell once
--     for every item.
-- [mlength_using_miter]는 원소 하나마다 참조 셀의 값을 1씩 올리는 함수를 리스트 전체에 적용해 가변
-- 리스트의 길이를 계산한다.
-- 
-- OCaml:
-- 
--     let mlength_using_miter p =
--       let c = ref 0 in
--       miter (fun x -> incr c) p;
--       !c
-- mlength_using_miter p는 ref 0으로 c를 만든 뒤 miter (fun x -> incr c) p로 리스트를 순회하고 !c를
-- 반환한다.
-- *)
-- 
-- (** **** Exercise: 4 stars, standard, especially useful (triple_mlength_using_miter)
-- **** 연습문제: 별 4개, 표준, 특히 유용 (triple_mlength_using_miter)
-- 
--     Prove the correctness of [mlength_using_iter]. Hint: as explained earlier,
--     use [xfun; intros f Hf] for reasoning about the function definition, then
--     use [xapp] for reasoning about a call to [f]. Use of [xlet] is optional. *)
-- [mlength_using_iter]의 정확성을 증명하라. 앞서 설명한 대로 함수 정의는 [xfun; intros f Hf]로
-- 처리하고, [f]를 호출할 때는 [xapp]을 사용하라. [xlet]은 선택 사항이다.
-- 
-- Definition mlength_using_miter : val :=
--   <{ fun 'p =>
--        let 'c = ref 0 in
--        let 'f = (fun_ 'x => incr 'c) in
--        miter 'f 'p;
--        get_and_free 'c }>.

def mlength_using_miter : Val :=
  (.fn "p"
    (.letE "c" (callArgs (.val (.prim .alloc)) [(.val (.int 0))])
      (.letE "f" (.fn "x"
          (callArgs (.val SLF.Basic.incr) [(.var "c")]))
        (.seq (callArgs (.val miter) [(.var "f"), (.var "p")])
          (callArgs (.val SLF.Basic.get_and_free) [(.var "c")])))))

-- 
-- Lemma triple_mlength_using_miter : forall p L,
--   triple (mlength_using_miter p)
--     (MList L p)
--     (fun r => \[r = length L] \* MList L p).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_mlength_using_miter (p : Nat) (xs : List Val) :
    triple (invoke mlength_using_miter [.loc p]) (MList xs p)
      (fun r => hstar (hpure (r = .int xs.length)) (MList xs p)) := by
  sorry

-- 
-- (** [] *)
-- 
-- (** ** Factorial Function in Continuation-Passing Style*)
-- ** 연속 전달 방식의 팩토리얼 함수
-- 
-- (** This section and the next one present examples of functions involving
--     "continuations". As a warm-up, we first consider consider a function that
--     does not involve any mutable state.
-- 이번 절과 다음 절에서는 ‘연속(continuation)’을 사용하는 함수들을 살펴본다. 먼저 가변 상태를
-- 사용하지 않는 함수로 시작하자.
-- 
--     The function [cps_facto_aux n k] performs a call to the function [k] on the
--     value [facto n]. The function [cps_facto n] computes the value of [facto n]
--     by applying [cps_facto_aux] to the identity function.
-- [cps_facto_aux n k]는 값 [facto n]을 인자로 함수 [k]를 호출한다. [cps_facto n]은 [cps_facto_aux]에
-- 항등 함수를 넘겨 [facto n]의 값을 계산한다.
-- 
-- OCaml:
-- 
--     let rec cps_facto_aux n k =
--       if n <= 1
--         then k 1
--         else cps_facto_aux (n-1) (fun r -> k (n * r))
-- 재귀 함수 cps_facto_aux n k는 n <= 1이면 k 1을 호출한다. 그렇지 않으면 재귀 호출 cps_facto_aux
-- (n-1)에 연속 fun r -> k (n * r)을 넘긴다.
-- 
--     let cps_facto n =
--       cps_facto_aux n (fun r -> r)
-- cps_facto n은 항등 함수 fun r -> r을 연속으로 삼아 cps_facto_aux n을 호출한다.
-- *)
-- 
-- Definition cps_facto_aux : val :=
--   <{ fix 'f 'n 'k =>
--        let 'b = 'n <= 1 in
--        if 'b
--          then 'k 1
--          else let 'k2 = (fun_ 'r => let 'r2 = 'n * 'r in 'k 'r2) in
--               let 'n2 = 'n - 1 in
--               'f 'n2 'k2 }>.

def cps_facto_aux : Val :=
  (.fix "f" "n"
    (.fn "k"
      (.letE "b" (binary .le (.var "n") (.val (.int 1)))
        (.ite (.var "b")
          (callArgs (.var "k") [(.val (.int 1))])
          (.letE "k2" (.fn "r"
              (.letE "r2" (binary .mul (.var "n") (.var "r"))
                (callArgs (.var "k") [(.var "r2")])))
            (.letE "n2" (binary .sub (.var "n") (.val (.int 1)))
              (callArgs (.var "f") [(.var "n2"), (.var "k2")])))))))

-- 
-- Definition cps_facto : val :=
--   <{ fun 'n  =>
--        let 'k = (fun_ 'r => 'r) in
--        cps_facto_aux 'n 'k }>.

def cps_facto : Val :=
  (.fn "n"
    (.letE "k" (.fn "r"
        (.var "r"))
      (callArgs (.val cps_facto_aux) [(.var "n"), (.var "k")])))

-- 
-- Import Facto.
-- 
-- (** **** Exercise: 4 stars, standard, optional (triple_cps_facto_aux)
-- **** 연습문제: 별 4개, 표준, 선택 (triple_cps_facto_aux)
-- 
--     Verify [cps_facto_aux]. Hints: To set up the induction, use the usual
--     pattern [induction_wf IH: (downto 0) n]. To reason about the function
--     definition, use [xfun]. To reason about the recursive call, you'll need to
--     exploit the induction hypothesis, called [IH], which universally quantifies
--     over a function [F] of type [int->int]. To do so, use the syntax
--     [xapp (>> IH (fun a => ..))]. The function provided should describe the
--     behavior of the continuation [k2] that appears in the code. For the
--     mathematical reasoning, use the same pattern as in the proof of [factorec],
--     applying the tactics [rewrite facto_init] and [rewrite (@facto_step n)]. *)
-- [cps_facto_aux]를 검증하라. 귀납법은 평소처럼 [induction_wf IH: (downto 0) n]으로 시작한다. 함수
-- 정의는 [xfun]으로 처리한다. 재귀 호출에 사용할 귀납 가정 [IH]에는 타입이 [int->int]인 함수 [F]가
-- 전칭 한정되어 있다. [xapp (>> IH (fun a => ..))] 문법으로 여기에 구체적인 함수를 넘겨라.
-- 주어지는 함수는 코드의 연속 [k2]가 어떻게 동작하는지 나타내야 한다. 산술 추론은 [factorec]의
-- 증명과 같은 방식으로 [rewrite facto_init]과 [rewrite (@facto_step n)]을 적용한다.
-- 
-- Lemma triple_cps_facto_aux : forall (n:int) (k:val) (F:int->int),
--   n >= 0 ->
--   (forall (a:int), triple (k a) \[] (fun r => \[r = F a])) ->
--   triple (cps_facto_aux n k)
--     \[]
--     (fun r => \[r = F (facto n)]).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_cps_facto_aux (n : Int) (k : Val) (F : Int → Int) (hn : 0 ≤ n)
    (cont : ∀ a : Int, triple (invoke k [.int a]) hempty (fun r => hpure (r = .int (F a)))) :
    triple (invoke cps_facto_aux [.int n, k]) hempty
      (fun r => hpure (r = .int (F (SLF.Basic.facto n)))) := by
  sorry
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (triple_cps_facto)
-- **** 연습문제: 별 2개, 표준, 선택 (triple_cps_facto)
-- 
--     Verify [cps_facto]. Hint: use the syntax [xapp (>> triple_cps_append_aux F)]
--     to provide the function [F] that describes the behavior of the identity
--     continuation. *)
-- [cps_facto]를 검증하라. [xapp (>> triple_cps_append_aux F)] 문법으로 항등 연속의 동작을 기술하는
-- 함수 [F]를 넘겨라.
-- 
-- Lemma triple_cps_facto : forall n,
--   n >= 0 ->
--   triple (cps_facto n)
--     \[]
--     (fun r => \[r = facto n]).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_cps_facto (n : Int) (hn : 0 ≤ n) : triple (invoke cps_facto [.int n]) hempty
    (fun r => hpure (r = .int (SLF.Basic.facto n))) := by
  sorry
-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** In-Place Concatenation Function in Continuation-Passing Style *)
-- ** 연속 전달 방식으로 두 리스트를 제자리에서 이어 붙이기
-- 
-- (** This section presents an example verification of a function involving
--     "continuations". The function [cps_append] is similar to the function
--     [append] presented previously: it also performs in-place concatenation of
--     two lists. The main difference is that it is implemented using an auxiliary
--     recursive function in "continuation-passing style" (CPS).
-- 이번 절에서는 연속을 사용하는 함수를 검증한다. [cps_append]는 앞에서 본 [append]와 마찬가지로 두
-- 리스트를 제자리에서 이어 붙인다. 가장 큰 차이는 보조 재귀 함수를 ‘연속 전달
-- 방식(continuation-passing style, CPS)’으로 구현했다는 점이다.
-- 
--     The presentation of [cps_append p1 p2] is also slightly different: this
--     operation returns a pointer [p3] that describes the head of the result of
--     the concatenation. In the general case, [p3] is equal to [p1], but if [p1]
--     is the null pointer, meaning that the first list is empty, then [p3] is
--     equal to [p2].
-- [cps_append p1 p2]가 결과를 전달하는 방식도 조금 다르다. 이 연산은 두 리스트를 이어 붙인 결과의
-- 첫 셀을 가리키는 포인터 [p3]를 반환한다. 보통 [p3]는 [p1]과 같지만, [p1]이 널 포인터여서 첫 번째
-- 리스트가 비어 있으면 [p3]는 [p2]와 같다.
-- 
--     The code of [cps_append] involves the auxiliary function
--     [cps_append_aux p1 p2 k], which invokes the continuation function [k] on the
--     result of concatenating the lists at locations [p1] and [p2]. Its code
--     appears at first quite puzzling, because the recursive call is performed
--     inside the continuation. It takes a good drawing and at least a couple
--     minutes to figure out how the function works.
-- [cps_append]에서 사용하는 보조 함수 [cps_append_aux p1 p2 k]는 위치 [p1]과 [p2]의 리스트를 이어
-- 붙인 결과에 연속 함수 [k]를 적용한다. 재귀 호출과 연속이 얽혀 있어 코드를 처음 보면 다소
-- 난해하다. 그림을 그려 놓고 적어도 몇 분은 따라가야 함수의 동작 방식을 파악할 수 있다.
-- 
-- OCaml:
-- 
--     let rec cps_append_aux p1 p2 k =
--       if p1 == null
--         then k p2
--         else cps_append_aux p1.tail p2 (fun r => (p1.tail <- r); k p1)
-- 재귀 함수 cps_append_aux p1 p2 k는 p1 == null이면 k p2를 호출한다. 그렇지 않으면 p1.tail과 p2에
-- 대해 재귀 호출하면서, 결과 r을 받아 p1.tail을 r로 바꾼 뒤 k p1을 호출하는 함수를 새 연속으로
-- 넘긴다.
-- 
--     let cps_append p1 p2 =
--       cps_append_aux p1 p2 (fun r => r)
-- cps_append p1 p2는 항등 함수 fun r => r을 연속으로 넘겨 cps_append_aux p1 p2를 호출한다.
-- *)
-- 
-- Definition cps_append_aux : val :=
--   <{ fix 'f 'p1 'p2 'k =>
--        let 'b = ('p1 = null) in
--        if 'b
--          then 'k 'p2
--          else
--            let 'q1 = 'p1`.tail in
--            let 'k2 = (fun_ 'r => ('p1`.tail := 'r; 'k 'p1)) in
--            'f 'q1 'p2 'k2 }>.

def cps_append_aux : Val :=
  (.fix "f" "p1"
    (.fn "p2"
      (.fn "k"
        (.letE "b" (binary .eqLoc (.var "p1") (.val (.loc 0)))
          (.ite (.var "b")
            (callArgs (.var "k") [(.var "p2")])
            (.letE "q1" (.app (.val (val_get_field tail)) (.var "p1"))
              (.letE "k2" (.fn "r"
                  (.seq (callArgs (.val (val_set_field tail)) [(.var "p1"), (.var "r")])
                    (callArgs (.var "k") [(.var "p1")])))
                (callArgs (.var "f") [(.var "q1"), (.var "p2"), (.var "k2")]))))))))

-- 
-- Definition cps_append : val :=
--   <{ fun 'p1 'p2 =>
--       let 'f = (fun_ 'r => 'r) in
--       cps_append_aux 'p1 'p2 'f }>.

def cps_append : Val :=
  (.fn "p1"
    (.fn "p2"
      (.letE "f" (.fn "r"
          (.var "r"))
        (callArgs (.val cps_append_aux) [(.var "p1"), (.var "p2"), (.var "f")]))))

-- 
-- (** The goal is to establish the following specification for [cps_append].
-- 목표는 [cps_append]의 다음 명세를 증명하는 것이다.
-- 
--   Lemma triple_cps_append : forall (L1 L2:list val) (p1 p2:loc),
--     triple (cps_append p1 p2)
--       (MList L1 p1 \* MList L2 p2)
--       (funloc p3 => MList (L1++L2) p3).
-- 
--    If you are interested in the challenge of solving a 6-star exercise, then try
--    to prove the above specification without reading any further. If, however,
--    you are only looking for a 5-star exercise, keep reading. *)
-- 별 6개짜리 문제에 도전하고 싶다면 여기서 읽기를 멈추고 위 명제를 직접 증명해 보라. 별 5개짜리
-- 문제를 원한다면 계속 읽으면 된다.
-- 
-- (** **** Exercise: 5 stars, standard, optional (triple_cps_append_aux)
-- **** 연습문제: 별 5개, 표준, 선택 (triple_cps_append_aux)
-- 
--     The specification of [cps_append_aux] involves an hypothesis describing the
--     behavior of the continuation [k]. For this function, and more generally for
--     code in CPS form, we cannot easily leverage the frame property, thus we need
--     to quantify explicitly over a heap predicate [H] for describing the "rest of
--     the state". Prove that specification. Hint: you can use the syntax
--     [xapp (>> IH H')] to instantiate the induction hypothesis [IH] on a specific
--     heap predicate [H']. *)
-- [cps_append_aux]의 명세에는 연속 [k]의 동작을 기술하는 가정이 들어 있다. 이 함수뿐 아니라 CPS
-- 형태의 코드 전반에서는 프레임 성질을 곧바로 적용하기 어렵다. 따라서 ‘나머지 상태’를 나타내는 힙
-- 술어 [H]를 명시적으로 한정해야 한다. 이 명세를 증명하라. [xapp (>> IH H')] 문법을 쓰면 특정 힙
-- 술어 [H']에 귀납 가정 [IH]를 적용할 수 있다.
-- 
-- Lemma triple_cps_append_aux : forall H Q (L1 L2:list val) (p1 p2:loc) (k:val),
--   (forall (p3:loc), triple (k p3) (MList (L1 ++ L2) p3 \* H) Q) ->
--   triple (cps_append_aux p1 p2 k)
--     (MList L1 p1 \* MList L2 p2 \* H)
--     Q.
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_cps_append_aux (H : HProp Val) (Q : Post) (xs ys : List Val)
    (p₁ p₂ : Nat) (k : Val)
    (cont : ∀ p₃, triple (invoke k [.loc p₃]) (hstar (MList (xs ++ ys) p₃) H) Q) :
    triple (invoke cps_append_aux [.loc p₁, .loc p₂, k])
      (hstar (MList xs p₁) (hstar (MList ys p₂) H)) Q := by
  sorry

-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (triple_cps_append)
-- **** 연습문제: 별 3개, 표준, 선택 (triple_cps_append)
-- 
--     Verify [cps_append]. Hint: use the syntax [@triple_cps_append_aux H' Q'] to
--     specialize the specification of the auxiliary function to specific pre- and
--     post-conditions. *)
-- [cps_append]를 검증하라. [@triple_cps_append_aux H' Q'] 문법을 사용하면 보조 함수의 명세에
-- 원하는 사전조건과 사후조건을 지정할 수 있다.
-- 
-- Lemma triple_cps_append : forall (L1 L2:list val) (p1 p2:loc),
--   triple (cps_append p1 p2)
--     (MList L1 p1 \* MList L2 p2)
--     (funloc p3 => MList (L1++L2) p3).
-- Proof using. (* FILL IN HERE *) Admitted.

theorem triple_cps_append (xs ys : List Val) (p₁ p₂ : Nat) :
    triple (invoke cps_append [.loc p₁, .loc p₂]) (hstar (MList xs p₁) (MList ys p₂))
      (atLocation (MList (xs ++ ys))) := by
  sorry

-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Historical Notes *)
-- ** 역사적 배경
-- 
-- (** The representation predicate for lists appears in the seminal publications
--     on Separation Logic: the notes by Reynolds from the summer 1999, updated the
--     next summer [Reynolds 2000] (in Bib.v), and the paper by
--     [O’Hearn, Reynolds, and Yang 2001] (in Bib.v). The function [cps_append] was
--     proposed in Reynolds's article as an open challenge for verification.
--     Zhaozhong Ni and Zhong Shao presented the framework XCAP, which was the
--     first to support reasoning on embedded code pointers [Ni, Shao 2006] (in Bib.v).
--     Their proof, carried on a 23-line assembly program, consists of 1500+ lines
--     of Rocq. Subsequently, Charguéraud presented a concise proof for a high-level
--     implementation of the [cps_append] function, essentially equivalent to the
--     formalization presented above [Charguéraud 2011] (in Bib.v).
-- 리스트의 표현 술어는 분리 논리의 초기 주요 문헌에 등장한다. Reynolds가 1999년 여름에 작성해
-- 이듬해 여름에 갱신한 노트 [Reynolds 2000]와 [O’Hearn, Reynolds, and Yang 2001]의 논문이 그
-- 예다(Bib.v 참조). Reynolds는 논문에서 [cps_append]의 검증을 미해결 과제로 제안했다. 이후
-- Zhaozhong Ni와 Zhong Shao는 메모리에 저장된 코드 포인터를 처음으로 추론할 수 있게 한 프레임워크
-- XCAP을 발표했다([Ni, Shao 2006], Bib.v 참조). 이들은 어셈블리 23줄로 작성한 프로그램을 검증하는
-- 데 1,500줄이 넘는 Rocq 증명을 사용했다. 이후 Charguéraud는 고수준 언어로 구현한 [cps_append]에
-- 대해 위의 형식화와 본질적으로 동등한 간결한 증명을 제시했다([Charguéraud 2011], Bib.v 참조).
-- 
--     The specification of higher-order iterators requires higher-order Separation
--     Logic. Being embedded in the higher-order logic of Rocq, the Separation Logic
--     that we work with is inherently higher-order. Further information on the
--     history of higher-order Separation Logic for higher-order programs may be
--     found in the companion course notes, linked in the [Preface]. *)
-- 고차 반복자를 명세하려면 고차 분리 논리가 필요하다. 여기서 사용하는 분리 논리는 Rocq의 고차 논리
-- 안에 내장되어 있으므로 그 자체로 고차 논리다. 고차 프로그램을 위한 고차 분리 논리의 역사는
-- [Preface]에 링크된 동반 강의 노트에서 더 자세히 살펴볼 수 있다.
-- 
-- (* 2026-08-24 10:09 *)

end SLF.Repr
