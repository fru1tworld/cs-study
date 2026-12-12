import SoftwareFoundation.«02_PLF».ch01_Equiv

-- (** * PE: Partial Evaluation *)
-- * PE: 부분 평가
--
-- (* Chapter written and maintained by Chung-chieh Shan *)
-- 이 장은 Chung-chieh Shan이 집필하고 관리한다.
--
-- (** The [Equiv] chapter introduced constant folding as an example of a
--     program transformation and proved that it preserves the meaning of
--     programs.  Constant folding operates on manifest constants such as
--     [ANum] expressions.  For example, it simplifies the command [Y :=
--     3 + 1] to the command [Y := 4].  However,
--     it does not propagate known constants along data flow.  For
--     example, it does not simplify the sequence
-- [Equiv] 장에서는 프로그램 변환의 예로 상수 접기를 소개하고, 상수 접기가 프로그램의 의미를
-- 보존한다는 것을 증명했다. 상수 접기는 [ANum] 식처럼 코드에 명시적으로 나타난 상수를 처리한다.
-- 예를 들어 [Y := 3 + 1]을 [Y := 4]로 단순화한다. 하지만 데이터의 흐름을 따라 이미 아는 상숫값을
-- 전파하지는 않는다. 다음 명령열을 보자.
--
--       X := 3; Y := X + 1
--
--     to
-- 다음은 이를 단순화한 명령열이다.
--
--       X := 3; Y := 4
--
--     because it forgets that [X] is [3] by the time it gets to [Y].
-- 상수 접기만으로는 이렇게 바뀌지 않는다. [Y]를 처리할 때쯤에는 [X]가 [3]이라는 정보를 잊었기
-- 때문이다.
--
--     We might naturally want to enhance constant folding so that it
--     propagates known constants and uses them to simplify programs.
--     Doing so constitutes a rudimentary form of _partial evaluation_.
--     As we will see, partial evaluation is so called because it is like
--     running a program, except only part of the program can be
--     evaluated because only part of the input to the program is known.
--     For example, we can only simplify the program
-- 그렇다면 상수 접기를 확장해 이미 아는 상숫값을 전파하고 그 값으로 프로그램을 단순화하면 어떨까?
-- 이것이 가장 단순한 형태의 _부분 평가_다. 부분 평가는 프로그램을 실행하는 것과 닮았지만, 입력의
-- 일부만 알고 있어 프로그램의 일부만 평가할 수 있다. 다음 프로그램을 예로 보자.
--
--       X := 3; Y := (X + 1) - Y
--
--     to
-- 다음은 이를 단순화한 명령열이다.
--
--       X := 3; Y := 4 - Y
--
--     without knowing the initial value of [Y]. *)
-- [Y]의 초깃값을 모르면 바로 위에 보인 식까지만 단순화할 수 있다.
--
-- From PLF Require Import Maps.
-- From Stdlib Require Import Bool.
-- From Stdlib Require Import Arith.
-- From Stdlib Require Import EqNat.
-- From Stdlib Require Import PeanoNat. Import Nat.
-- From Stdlib Require Import Lia.
-- From Stdlib Require Import FunctionalExtensionality.
-- From Stdlib Require Import List.
-- Import ListNotations.
--
-- Set Warnings "-parsing".
-- From PLF Require Import Smallstep.
-- From PLF Require Import Imp.
--
-- (* ################################################################# *)
-- (** * Generalizing Constant Folding *)
-- * 상수 접기의 일반화
--
-- (** The starting point of partial evaluation is to represent our
--     partial knowledge about the state.  For example, between the two
--     assignments above, the partial evaluator may know only that [X] is
--     [3] and nothing about any other variable. *)
-- 부분 평가의 출발점은 상태에 대해 알고 있는 정보를 표현하는 것이다. 예를 들어 앞의 두 대입문
-- 사이에서 부분 평가기가 아는 것은 [X]가 [3]이라는 사실뿐일 수 있다. 다른 변수의 값은 모두 모른다.
--
-- (* ================================================================= *)
-- (** ** Partial States *)
-- ** 부분 상태
--
-- (** Conceptually speaking, we can think of such partial states as the
--     type [string -> option nat] (as opposed to the type [string -> nat] of
--     concrete, full states).  However, in addition to looking up and
--     updating the values of individual variables in a partial state, we
--     may also want to compare two partial states to see if and where
--     they differ, to handle conditional control flow.  It is not possible
--     to compare two arbitrary functions in this way, so we represent
--     partial states in a more concrete format: as a list of [string * nat]
--     pairs. *)
-- 모든 변수의 값이 정해진 구체적인 상태의 타입은 [string -> nat]이다. 일부 변수의 값만 아는 부분
-- 상태의 타입은 [string -> option nat]로 생각할 수 있다. 부분 상태에서는 변수의 값을 조회하고
-- 갱신할 수 있어야 한다. 조건에 따라 실행 경로가 갈라질 때는 두 부분 상태를 비교해 값이 다른
-- 변수가 있는지, 있다면 어떤 변수인지도 알아야 한다. 임의의 두 함수를 이런 식으로 비교할 수는
-- 없으므로, 부분 상태를 [string * nat] 쌍의 리스트로 표현한다.
--
-- Definition pe_state := list (string * nat).
--
-- (** The idea is that a variable (of type [string]) appears in the list if and only
--     if we know its current [nat] value.  The [pe_lookup] function thus
--     interprets this concrete representation.  (If the same variable
--     appears multiple times in the list, the first occurrence
--     wins, but we will define our partial evaluator to never construct
--     such a [pe_state].) *)
-- [string] 타입의 변수가 리스트에 들어 있다는 것은 그 변수의 현재 [nat] 값을 안다는 뜻이고, 그
-- 역도 성립한다. [pe_lookup]은 이 규칙에 따라 리스트에서 값을 읽는다. 같은 변수가 여러 번 나오면
-- 첫 번째 값을 사용하지만, 앞으로 정의할 부분 평가기는 그런 [pe_state]를 만들지 않는다.
--
-- Fixpoint pe_lookup (pe_st : pe_state) (V:string) : option nat :=
--   match pe_st with
--   | [] => None
--   | (V',n')::pe_st => if String.eqb V V' then Some n'
--                       else pe_lookup pe_st V
--   end.
--
-- (** For example, [empty_pe_state] represents complete ignorance about
--     every variable -- the function that maps every identifier to [None]. *)
-- 예를 들어 [empty_pe_state]는 어떤 변수의 값도 모르는 상태를 나타낸다. 함수로 표현하면 모든
-- 식별자를 [None]에 대응시킨다.
--
-- Definition empty_pe_state : pe_state := [].
--
-- (** More generally, if the [list] representing a [pe_state] does not
--     contain some identifier, then that [pe_state] must map that identifier to
--     [None].  Before we prove this fact, we first define a useful
--     tactic for reasoning with [string] equality.  The tactic
-- 더 일반적으로, [pe_state]를 표현하는 [list]에 어떤 식별자가 없으면 그 [pe_state]에서 해당
-- 식별자를 조회한 결과는 [None]이어야 한다. 이를 증명하기 전에 [string]의 동등성을 다룰 때 쓸
-- 전술을 정의하자.
--
--       compare V V'
--
--     means to reason by cases over [String.eqb V V'].
--     In the case where [V = V'], the tactic
--     substitutes [V] for [V'] throughout. *)
-- 이 전술은 [String.eqb V V']의 결과에 따라 경우를 나눈다. [V = V']인 경우에는 모든 [V']를 [V]로
-- 치환한다.
--
-- Tactic Notation "compare" ident(i) ident(j) :=
--   let H := fresh "Heq" i j in
--   destruct (String.eqb_spec i j) as [H|H];
--   [ subst j | ].
--
-- Theorem pe_domain: forall pe_st V n,
--   pe_lookup pe_st V = Some n ->
--   In V (map (@fst _ _) pe_st).
-- Proof. intros pe_st V n H. induction pe_st as [| [V' n'] pe_st].
--   - (* [] *) inversion H.
--   - (* :: *) simpl in H. simpl. compare V V'; auto. Qed.
--
-- (** In what follows, we will make heavy use of the [In] property from
--     the standard library, also defined in [Logic.v]: *)
-- 앞으로 표준 라이브러리의 [In]을 자주 사용한다. [Logic.v]에서도 같은 성질을 다음과 같이 정의했다.
--
-- Print In.
-- (* ===> Fixpoint In {A:Type} (a: A) (l:list A) : Prop :=
--            match l with
--            | [] => False
--            | b :: m => b = a \/ In a m
--             end
--         : forall A : Type, A -> list A -> Prop *)
--
-- (** Besides the various lemmas about [In] that we've already come
--     across, the following one (taken from the standard library) will
--     also be useful: *)
-- 지금까지 살펴본 [In]에 관한 보조정리 외에, 표준 라이브러리에서 가져온 다음 보조정리도 쓸모가
-- 있다.
--
-- Check filter_In.
-- (* ===> filter_In : forall (A : Type) (f : A -> bool) (x : A) (l : list A),
--             In x (filter f l) <-> In x l /\ f x = true  *)
--
-- (** If a type [A] has an operator [eqb] for testing equality of its
--     elements, we can compute a boolean [inb eqb a l] for testing
--     whether [In a l] holds or not. *)
-- 타입 [A]의 두 원소가 같은지 검사하는 연산자 [eqb]가 있으면, 불리언 값 [inb eqb a l]을 계산해
-- [In a l]이 성립하는지 확인할 수 있다.
--
-- Fixpoint inb {A : Type} (eqb : A -> A -> bool) (a : A) (l : list A) :=
--   match l with
--   | [] => false
--   | a'::l' => eqb a a' || inb eqb a l'
--   end.
--
-- (** It is easy to relate [inb] to [In] with the [reflect] property: *)
-- [reflect]를 사용하면 [inb]의 계산 결과와 명제 [In]을 다음과 같이 연결할 수 있다.
--
-- Lemma inbP : forall A : Type, forall eqb : A->A->bool,
--   (forall a1 a2, reflect (a1 = a2) (eqb a1 a2)) ->
--   forall a l, reflect (In a l) (inb eqb a l).
-- Proof.
--   intros A eqb beqP a l.
--   induction l as [|a' l' IH].
--   - constructor. intros [].
--   - simpl. destruct (beqP a a').
--     + subst. constructor. left. reflexivity.
--     + simpl. destruct IH; constructor.
--       * right. trivial.
--       * intros [H1 | H2]; congruence.
-- Qed.
--
-- (* ================================================================= *)

namespace PLF.PE

#print List.Mem
#check List.mem_filter

abbrev PeState := List (Ident × Nat)

def pe_lookup : PeState → Ident → Option Nat
  | [], _ => none
  | (x, n) :: tail, y => if x = y then some n else pe_lookup tail y

def empty_pe_state : PeState := []

theorem pe_domain {p : PeState} {x : Ident} {n : Nat}
    (h : pe_lookup p x = some n) : x ∈ p.map Prod.fst := by
  induction p with
  | nil => simp [pe_lookup] at h
  | cons entry tail ih =>
    obtain ⟨y, m⟩ := entry
    by_cases eq : y = x
    · subst y
      simp
    · exact List.mem_cons_of_mem _ (ih (by simpa [pe_lookup, eq] using h))

def inb {α : Type} (eqb : α → α → Bool) (x : α) : List α → Bool
  | [] => false
  | y :: ys => eqb x y || inb eqb x ys

theorem inbP {α : Type} {eqb : α → α → Bool} (reflects : ∀ x y, eqb x y = true ↔ x = y)
    (x : α) (xs : List α) : inb eqb x xs = true ↔ x ∈ xs := by
  induction xs with
  | nil => simp [inb]
  | cons y ys ih => simp [inb, reflects, ih]

end PLF.PE

-- (** ** Arithmetic Expressions *)
-- ** 산술식
--
-- (** Partial evaluation of [aexp] is straightforward -- it is basically
--     the same as constant folding, [fold_constants_aexp], except that
--     sometimes the partial state tells us the current value of a
--     variable and we can replace it by a constant expression. *)
-- [aexp]의 부분 평가는 상수 접기 함수 [fold_constants_aexp]와 거의 같다. 한 가지 차이는 부분
-- 상태에서 변수의 현재 값을 알 수 있을 때 그 변수를 상수식으로 바꾼다는 점이다.
--
-- Fixpoint pe_aexp (pe_st : pe_state) (a : aexp) : aexp :=
--   match a with
--   | ANum n => ANum n
--   | AId i => match pe_lookup pe_st i with (* <----- NEW *)
--              | Some n => ANum n
--              | None => AId i
--              end
--   | <{ a1 + a2 }> =>
--       match (pe_aexp pe_st a1, pe_aexp pe_st a2) with
--       | (ANum n1, ANum n2) => ANum (n1 + n2)
--       | (a1', a2') => <{ a1' + a2' }>
--       end
--   | <{ a1 - a2 }> =>
--       match (pe_aexp pe_st a1, pe_aexp pe_st a2) with
--       | (ANum n1, ANum n2) => ANum (n1 - n2)
--       | (a1', a2') => <{ a1' - a2' }>
--       end
--   | <{ a1 * a2 }> =>
--       match (pe_aexp pe_st a1, pe_aexp pe_st a2) with
--       | (ANum n1, ANum n2) => ANum (n1 * n2)
--       | (a1', a2') => <{ a1' * a2' }>
--       end
--   end.
--
-- (** This partial evaluator folds constants but does not apply the
--     associativity of addition. *)
-- 이 부분 평가기는 상수를 접지만 덧셈의 결합법칙을 적용하지는 않는다.
--
-- Example test_pe_aexp1:
--   pe_aexp [(X,3)] <{X + 1 + Y}>
--   = <{4 + Y}>.
-- Proof. reflexivity. Qed.
--
-- Example text_pe_aexp2:
--   pe_aexp [(Y,3)] <{X + 1 + Y}>
--   = <{X + 1 + 3}>.
-- Proof. reflexivity. Qed.
--
-- (** Now, in what sense is [pe_aexp] correct?  It is reasonable to
--     define the correctness of [pe_aexp] as follows: whenever a full
--     state [st:state] is _consistent_ with a partial state
--     [pe_st:pe_state] (in other words, every variable to which [pe_st]
--     assigns a value is assigned the same value by [st]), evaluating
--     [a] and evaluating [pe_aexp pe_st a] in [st] yields the same
--     result.  This statement is indeed true. *)
-- [pe_aexp]가 정확하다는 것은 어떤 뜻일까? 전체 상태 [st:state]와 부분 상태 [pe_st:pe_state]가
-- _일치한다_고 하자. 즉, [pe_st]가 값을 지정한 모든 변수에 [st]도 같은 값을 지정한다. 그렇다면
-- [st]에서 [a]를 평가한 결과와 [pe_aexp pe_st a]를 평가한 결과는 같아야 한다. 실제로 이 명제는
-- 성립한다.
--
-- Definition pe_consistent (st:state) (pe_st:pe_state) :=
--   forall V n, Some n = pe_lookup pe_st V -> st V = n.
--
-- Theorem pe_aexp_correct_weak: forall st pe_st, pe_consistent st pe_st ->
--   forall a, aeval st a = aeval st (pe_aexp pe_st a).
-- Proof. unfold pe_consistent. intros st pe_st H a.
--   induction a; simpl;
--     try reflexivity;
--     try (destruct (pe_aexp pe_st a1);
--          destruct (pe_aexp pe_st a2);
--          rewrite IHa1; rewrite IHa2; reflexivity).
--   (* Compared to fold_constants_aexp_sound,
--      the only interesting case is AId *)
-- fold_constants_aexp_sound와 비교하면 따로 살펴볼 경우는 AId뿐이다.
--   - (* AId *)
--     remember (pe_lookup pe_st x) as l. destruct l.
--     + (* Some *) rewrite H with (n:=n) by apply Heql. reflexivity.
--     + (* None *) reflexivity.
-- Qed.
--
-- (** However, we will soon want our partial evaluator to remove
--     assignments.  For example, it will simplify
-- 이제 부분 평가기가 대입문도 제거하도록 확장하고 싶다. 예를 들어 다음 명령열을 보자.
--
--     X := 3; Y := X - Y; X := 4
--
--     to just
-- 이를 다음 두 대입문으로 줄일 수 있다.
--
--     Y := 3 - Y; X := 4
--
--     by delaying the assignment to [X] until the end.  To accomplish
--     this simplification, we need the result of partial evaluating
-- [X]에 대한 대입을 마지막까지 미루면 된다. 이렇게 단순화하려면 다음 부분 평가의 결과가 중요하다.
--
--     pe_aexp [(X,3)] (X - Y)
--
--     to be equal to [3 - Y] and _not_ the original
--     expression [X - Y].  After all, it would be
--     incorrect, not just inefficient, to transform
-- 그 결과는 원래 식 [X - Y]가 아니라 [3 - Y]여야 한다. 다음 프로그램을 아래와 같이 바꾸면 단순히
-- 비효율적인 정도가 아니라 실행 결과 자체가 달라진다.
--
--     X := 3; Y := X - Y; X := 4
--
--     to
-- 다음은 이를 단순화한 명령열이다.
--
--     Y := X - Y; X := 4
--
--     even though the output expressions [3 - Y] and
--     [X - Y] both satisfy the correctness criterion
--     that we just proved.  Indeed, if we were to just define [pe_aexp
--     pe_st a = a] then the theorem [pe_aexp_correct_weak] would already
--     trivially hold.
-- 그런데 [3 - Y]와 [X - Y]는 모두 방금 증명한 정확성 기준을 만족한다. 실제로 [pe_aexp pe_st a = a]라고만
-- 정의해도 [pe_aexp_correct_weak]는 자명하게 성립한다.
--
--     Instead, we want to prove that the [pe_aexp] is correct in a
--     stronger sense: evaluating the expression produced by partial
--     evaluation ([aeval st (pe_aexp pe_st a)]) must not depend on those
--     parts of the full state [st] that are already specified in the
--     partial state [pe_st].  To be more precise, let us define a
--     function [pe_override], which updates [st] with the contents of
--     [pe_st].  In other words, [pe_override] carries out the
--     assignments listed in [pe_st] on top of [st]. *)
-- 그래서 [pe_aexp]에 대해 더 강한 성질을 증명하려고 한다. 부분 평가로 얻은 식을 평가할 때([aeval st (pe_aexp pe_st a)]),
-- 부분 상태 [pe_st]에서 이미 정한 변수에 전체 상태 [st]가 어떤 값을 주는지는 결과에 영향을 주지
-- 않아야 한다. 이를 엄밀히 표현하기 위해 [pe_st]의 내용으로 [st]를 덮어쓰는 함수 [pe_override]를
-- 정의하자. 다시 말해 [pe_override]는 [st]에서 시작해 [pe_st]에 나열된 대입을 수행한다.
--
-- Fixpoint pe_update (st:state) (pe_st:pe_state) : state :=
--   match pe_st with
--   | [] => st
--   | (V,n)::pe_st => t_update (pe_update st pe_st) V n
--   end.
--
-- Example test_pe_update:
--   pe_update (Y !-> 1) [(X,3);(Z,2)]
--   = (X !-> 3 ; Z !-> 2 ; Y !-> 1).
-- Proof. reflexivity. Qed.
--
-- (** Although [pe_update] operates on a concrete [list] representing
--     a [pe_state], its behavior is defined entirely by the [pe_lookup]
--     interpretation of the [pe_state]. *)
-- [pe_update]는 [pe_state]를 표현하는 구체적인 [list]를 처리하지만, 그 동작은 [pe_lookup]으로 이
-- [pe_state]에서 어떤 값을 읽을 수 있는지만으로 완전히 정해진다.
--
-- (* A handy consequence of [eqb_neq] *)
-- [eqb_neq]에서 바로 얻을 수 있는 유용한 성질
-- Theorem false_eqb_string : forall x y : string,
--    x <> y -> String.eqb x y = false.
-- Proof.
--   intros x y. rewrite String.eqb_neq.
--   intros H. apply H. Qed.
--
-- Theorem pe_update_correct: forall st pe_st V0,
--   pe_update st pe_st V0 =
--   match pe_lookup pe_st V0 with
--   | Some n => n
--   | None => st V0
--   end.
-- Proof. intros. induction pe_st as [| [V n] pe_st]. reflexivity.
--   simpl in *. unfold t_update.
--   compare V0 V; auto. rewrite String.eqb_refl; auto. rewrite false_eqb_string; auto. Qed.
--
-- (** We can relate [pe_consistent] to [pe_update] in two ways.
--     First, overriding a state with a partial state always gives a
--     state that is consistent with the partial state.  Second, if a
--     state is already consistent with a partial state, then overriding
--     the state with the partial state gives the same state. *)
-- [pe_consistent]와 [pe_update]는 두 가지 성질로 연결된다. 첫째, 부분 상태로 전체 상태를 덮어쓰면
-- 결과는 항상 그 부분 상태와 일치한다. 둘째, 전체 상태가 이미 부분 상태와 일치하면 덮어써도 상태가
-- 그대로다.
--
-- Theorem pe_update_consistent: forall st pe_st,
--   pe_consistent (pe_update st pe_st) pe_st.
-- Proof. intros st pe_st V n H. rewrite pe_update_correct.
--   destruct (pe_lookup pe_st V); inversion H. reflexivity. Qed.
--
-- Theorem pe_consistent_update: forall st pe_st,
--   pe_consistent st pe_st -> forall V, st V = pe_update st pe_st V.
-- Proof. intros st pe_st H V. rewrite pe_update_correct.
--   remember (pe_lookup pe_st V) as l. destruct l; auto. Qed.
--
-- (** Now we can state and prove that [pe_aexp] is correct in the
--     stronger sense that will help us define the rest of the partial
--     evaluator.
-- 이제 [pe_aexp]의 정확성을 앞서 말한 더 강한 형태로 명시하고 증명할 수 있다. 부분 평가기의
-- 나머지를 정의할 때 이 성질을 사용한다.
--
--     Intuitively, running a program using partial evaluation is a
--     two-stage process.  In the first, _static_ stage, we partially
--     evaluate the given program with respect to some partial state to
--     get a _residual_ program.  In the second, _dynamic_ stage, we
--     evaluate the residual program with respect to the rest of the
--     state.  This dynamic state provides values for those variables
--     that are unknown in the static (partial) state.  Thus, the
--     residual program should be equivalent to _prepending_ the
--     assignments listed in the partial state to the original program. *)
-- 부분 평가로 프로그램을 실행하는 과정은 두 단계로 이해할 수 있다. 첫 번째인 _정적_ 단계에서는
-- 주어진 부분 상태를 바탕으로 프로그램을 부분 평가해 _잔여_ 프로그램을 얻는다. 두 번째인 _동적_
-- 단계에서는 나머지 상태를 사용해 잔여 프로그램을 평가한다. 이 동적 상태가 정적 상태, 즉 부분
-- 상태에서 몰랐던 변수의 값을 제공한다. 따라서 잔여 프로그램은 원래 프로그램 _앞에_ 부분 상태에
-- 나열된 대입문을 붙인 프로그램과 동치여야 한다.
--
-- Theorem pe_aexp_correct: forall (pe_st:pe_state) (a:aexp) (st:state),
--   aeval (pe_update st pe_st) a = aeval st (pe_aexp pe_st a).
-- Proof.
--   intros pe_st a st.
--   induction a; simpl;
--     try reflexivity;
--     try (destruct (pe_aexp pe_st a1);
--          destruct (pe_aexp pe_st a2);
--          rewrite IHa1; rewrite IHa2; reflexivity).
--   (* Compared to fold_constants_aexp_sound, the only
--      interesting case is AId. *)
-- fold_constants_aexp_sound와 비교하면 따로 살펴볼 경우는 AId뿐이다.
--   rewrite pe_update_correct. destruct (pe_lookup pe_st x); reflexivity.
-- Qed.
--
-- (* ================================================================= *)

namespace PLF.PE

def specializeVars (known : PeState) : Aexp → Aexp
  | .num n => .num n
  | .id x => match pe_lookup known x with
    | some n => .num n
    | none => .id x
  | .plus a b => .plus (specializeVars known a) (specializeVars known b)
  | .minus a b => .minus (specializeVars known a) (specializeVars known b)
  | .mult a b => .mult (specializeVars known a) (specializeVars known b)

def pe_aexp (known : PeState) (a : Aexp) : Aexp := (specializeVars known a).foldConstants

theorem test_pe_aexp1 : pe_aexp [(X, 3)] (.plus (.plus (.id X) (.num 1)) (.id Y)) =
    .plus (.num 4) (.id Y) := rfl

theorem text_pe_aexp2 : pe_aexp [(Y, 3)] (.plus (.plus (.id X) (.num 1)) (.id Y)) =
    .plus (.plus (.id X) (.num 1)) (.num 3) := rfl

def pe_consistent (s : State) (known : PeState) : Prop :=
  ∀ x n, pe_lookup known x = some n → s.get x = n

def pe_update (s : State) : PeState → State
  | [] => s
  | (x, n) :: tail => (pe_update s tail).update x n

theorem test_pe_update (s : State) : pe_update (s.update Y 1) [(X,3), (Z,2)] =
    ((s.update Y 1).update Z 2).update X 3 := rfl

theorem false_eqb_string {x y : String} (h : x ≠ y) : (x == y) = false := by simp [h]

private theorem get_update (s : State) (x : Ident) (n : Nat) (y : Ident) :
    (s.update x n).get y = if x = y then n else s.get y := by
  by_cases h : x = y
  · subst y
    rw [if_pos rfl]
    exact TotalMap.update_eq s x n
  · rw [if_neg h]
    exact TotalMap.update_neq (m := s) h n

theorem pe_update_correct (s : State) (p : PeState) (x : Ident) :
    (pe_update s p).get x = (pe_lookup p x).getD (s.get x) := by
  induction p with
  | nil => rfl
  | cons entry tail ih =>
    obtain ⟨y, n⟩ := entry
    simp only [pe_update, pe_lookup, get_update, ih]
    by_cases h : y = x <;> simp only [h, ↓reduceIte] <;> rfl

theorem pe_update_consistent (s : State) (p : PeState) : pe_consistent (pe_update s p) p := by
  intro x n h
  rw [pe_update_correct, h]
  rfl

theorem pe_consistent_update {s : State} {p : PeState} (h : pe_consistent s p) (x : Ident) :
    s.get x = (pe_update s p).get x := by
  rw [pe_update_correct]
  cases hx : pe_lookup p x with
  | none => rfl
  | some n => exact h x n hx

private theorem specializeVars_eval (p : PeState) (s : State) (a : Aexp) :
    a.eval (pe_update s p) = (specializeVars p a).eval s := by
  induction a with
  | num n => rfl
  | id x =>
    change (pe_update s p).get x = (specializeVars p (.id x)).eval s
    rw [pe_update_correct]
    cases h : pe_lookup p x <;> simp only [specializeVars, h] <;> rfl
  | plus _ _ h k | minus _ _ h k | mult _ _ h k =>
    simp only [specializeVars, Aexp.eval, h, k]

theorem pe_aexp_correct (p : PeState) (a : Aexp) (s : State) :
    a.eval (pe_update s p) = (pe_aexp p a).eval s :=
  (specializeVars_eval p s a).trans ((Aexp.foldConstants_sound (specializeVars p a) s).symm)

theorem pe_aexp_correct_weak {s : State} {p : PeState} (h : pe_consistent s p) (a : Aexp) :
    a.eval s = (pe_aexp p a).eval s := by
  have eq : s = pe_update s p := TotalMap.ext (pe_consistent_update h)
  exact (congrArg (fun st => a.eval st) eq).trans (pe_aexp_correct p a s)

end PLF.PE

-- (** ** Boolean Expressions *)
-- ** 불리언 식
--
-- (** The partial evaluation of boolean expressions is similar.  (In
--     fact, it is entirely analogous to the constant folding of boolean
--     expressions, because our language has no boolean variables.) *)
-- 불리언 식도 비슷하게 부분 평가한다. 이 언어에는 불리언 변수가 없으므로 실제 절차는 불리언 식의
-- 상수 접기와 같다.
--
-- Fixpoint pe_bexp (pe_st : pe_state) (b : bexp) : bexp :=
--   match b with
--   | <{ true }>        => <{ true }>
--   | <{ false }>      => <{ false }>
--   | <{ a1 = a2 }> =>
--       match (pe_aexp pe_st a1, pe_aexp pe_st a2) with
--       | (ANum n1, ANum n2) => if n1 =? n2 then <{ true }> else <{ false }>
--       | (a1', a2') => <{ a1' = a2' }>
--       end
--   | <{ a1 <> a2 }> =>
--       match (pe_aexp pe_st a1, pe_aexp pe_st a2) with
--       | (ANum n1, ANum n2) => if negb (n1 =? n2) then <{ true }> else <{ false }>
--       | (a1', a2') => <{ a1' <> a2' }>
--       end
--   | <{ a1 <= a2 }> =>
--       match (pe_aexp pe_st a1, pe_aexp pe_st a2) with
--       | (ANum n1, ANum n2) => if n1 <=? n2 then <{ true }> else <{ false }>
--       | (a1', a2') => <{ a1' <= a2' }>
--       end
--   | <{ a1 > a2 }> =>
--       match (pe_aexp pe_st a1, pe_aexp pe_st a2) with
--       | (ANum n1, ANum n2) => if n1 <=? n2 then <{ false }> else <{ true }>
--       | (a1', a2') => <{ a1' > a2' }>
--       end
--   | <{ ~ b1 }> =>
--       match (pe_bexp pe_st b1) with
--       | <{ true }> => <{ false }>
--       | <{ false }> => <{ true }>
--       | b1' => <{ ~ b1' }>
--       end
--   | <{ b1 && b2 }> =>
--       match (pe_bexp pe_st b1, pe_bexp pe_st b2) with
--       | (<{ true }>, <{ true }>) => <{ true }>
--       | (<{ true }>, <{ false }>) => <{ false }>
--       | (<{ false }>, <{ true }>) => <{ false }>
--       | (<{ false }>, <{ false }>) => <{ false }>
--       | (b1', b2') => <{ b1' && b2' }>
--       end
--   end.
--
-- Example test_pe_bexp1:
--   pe_bexp [(X,3)] <{~(X <= 3)}>
--   = <{ false }>.
-- Proof. reflexivity. Qed.
--
-- Example test_pe_bexp2: forall b:bexp,
--   b = <{ ~(X <= (X + 1)) }> ->
--   pe_bexp [] b = b.
-- Proof. intros b H. rewrite -> H. reflexivity. Qed.
--
-- (** The correctness of [pe_bexp] is analogous to the correctness of
--     [pe_aexp] above. *)
-- [pe_bexp]의 정확성은 앞에서 본 [pe_aexp]의 정확성과 같은 방식으로 표현할 수 있다.
--
-- Theorem pe_bexp_correct: forall (pe_st:pe_state) (b:bexp) (st:state),
--   beval (pe_update st pe_st) b = beval st (pe_bexp pe_st b).
-- Proof.
--   intros pe_st b st.
--   induction b; simpl;
--     try reflexivity;
--     try (remember (pe_aexp pe_st a1) as a1';
--          remember (pe_aexp pe_st a2) as a2';
--          assert (H1: aeval (pe_update st pe_st) a1 = aeval st a1');
--          assert (H2: aeval (pe_update st pe_st) a2 = aeval st a2');
--            try (subst; apply pe_aexp_correct);
--          destruct a1'; destruct a2'; rewrite H1; rewrite H2;
--          simpl; try destruct (n =? n0);
--          try destruct (n <=? n0); reflexivity);
--     try (destruct (pe_bexp pe_st b); rewrite IHb; reflexivity);
--     try (destruct (pe_bexp pe_st b1);
--          destruct (pe_bexp pe_st b2);
--          rewrite IHb1; rewrite IHb2; reflexivity).
-- Qed.
--
-- (* ################################################################# *)

namespace PLF.PE

def specializeGuard (s : PeState) : Bexp → Bexp
  | .bool b => .bool b
  | .eq a b => .eq (specializeVars s a) (specializeVars s b)
  | .neq a b => .neq (specializeVars s a) (specializeVars s b)
  | .le a b => .le (specializeVars s a) (specializeVars s b)
  | .gt a b => .gt (specializeVars s a) (specializeVars s b)
  | .not b => .not (specializeGuard s b)
  | .and b c => .and (specializeGuard s b) (specializeGuard s c)

def pe_bexp (known : PeState) (b : Bexp) : Bexp := (specializeGuard known b).foldConstants

theorem test_pe_bexp1 : pe_bexp [(X,3)] (.not (.le (.id X) (.num 3))) = .bool false := rfl

theorem test_pe_bexp2 (b : Bexp) (h : b = .not (.le (.id X) (.plus (.id X) (.num 1)))) :
    pe_bexp [] b = b := by subst b; rfl

private theorem specializeGuard_eval (p : PeState) (s : State) (b : Bexp) :
    b.eval (pe_update s p) = (specializeGuard p b).eval s := by
  induction b <;> simp_all only [Bexp.eval, specializeGuard, specializeVars_eval]

theorem pe_bexp_correct (p : PeState) (b : Bexp) (s : State) :
    b.eval (pe_update s p) = (pe_bexp p b).eval s :=
  (specializeGuard_eval p s b).trans ((Bexp.foldConstants_sound (specializeGuard p b) s).symm)

end PLF.PE

-- (** * Partial Evaluation of Commands, Without Loops *)
-- * 루프가 없는 명령의 부분 평가
--
-- (** What about the partial evaluation of commands?  The analogy
--     between partial evaluation and full evaluation continues: Just as
--     full evaluation of a command turns an initial state into a final
--     state, partial evaluation of a command turns an initial partial
--     state into a final partial state.  The difference is that, because
--     the state is partial, some parts of the command may not be
--     executable at the static stage.  Therefore, just as [pe_aexp]
--     returns a residual [aexp] and [pe_bexp] returns a residual [bexp]
--     above, partially evaluating a command yields a residual command.
-- 명령은 어떻게 부분 평가할까? 명령을 완전히 평가하면 초기 상태가 최종 상태로 바뀌듯, 부분
-- 평가하면 초기 부분 상태가 최종 부분 상태로 바뀐다. 다만 상태의 일부만 알기 때문에 정적
-- 단계에서는 명령의 일부를 실행하지 못할 수 있다. 그래서 앞에서 [pe_aexp]와 [pe_bexp]가 각각 잔여
-- [aexp]와 잔여 [bexp]를 반환한 것처럼, 명령을 부분 평가하면 잔여 명령이 나온다.
--
--     Another way in which our partial evaluator is similar to a full
--     evaluator is that it does not terminate on all commands.  It is
--     not hard to build a partial evaluator that terminates on all
--     commands; what is hard is building a partial evaluator that
--     terminates on all commands yet automatically performs desired
--     optimizations such as unrolling loops.  Often a partial evaluator
--     can be coaxed into terminating more often and performing more
--     optimizations by writing the source program differently so that
--     the separation between static and dynamic information becomes more
--     apparent.  Such coaxing is the art of _binding-time improvement_.
--     The binding time of a variable tells when its value is known --
--     either "static", or "dynamic."
-- 부분 평가기는 완전한 평가기와 마찬가지로 모든 명령에서 종료하지는 않는다. 모든 명령에서 종료하는
-- 부분 평가기를 만드는 것 자체는 어렵지 않다. 어려운 일은 종료를 보장하면서도 루프 펼치기처럼
-- 원하는 최적화를 자동으로 수행하는 것이다. 소스 프로그램을 고쳐 정적 정보와 동적 정보의 경계를 더
-- 분명히 하면 부분 평가기가 더 많은 경우에 종료하면서 더 많은 최적화를 수행하기도 한다. 이렇게
-- 프로그램을 다듬는 기법을 _바인딩 시점 개선(binding-time improvement)_이라고 한다. 변수의 바인딩
-- 시점은 그 값을 언제 알게 되는지를 가리키며, 정적이거나 동적이다.
--
--     Anyway, for now we will just live with the fact that our partial
--     evaluator is not a total function from the source command and the
--     initial partial state to the residual command and the final
--     partial state.  To model this non-termination, just as with the
--     full evaluation of commands, we use an inductively defined
--     relation.  We write
-- 지금은 소스 명령과 초기 부분 상태를 받아 잔여 명령과 최종 부분 상태를 내놓는 부분 평가기가
-- 전함수가 아니라는 점을 받아들이자. 완전한 명령 평가에서 했던 것처럼, 종료하지 않을 수 있다는
-- 사실을 귀납적으로 정의한 관계로 나타낸다. 다음 표기를 사용한다.
--
--       c1 / st ==> c1' / st'
--
--     to mean that partially evaluating the source command [c1] in the
--     initial partial state [st] yields the residual command [c1'] and
--     the final partial state [st'].  For example, we want something like
-- 이는 초기 부분 상태 [st]에서 소스 명령 [c1]을 부분 평가하면 잔여 명령 [c1']과 최종 부분 상태
-- [st']를 얻는다는 뜻이다. 예를 들어 다음과 같은 관계가 성립해야 한다.
--
--       [] / (X := 3 ; Y := Z * (X + X)) ==> (Y := Z * 6) / [(X,3)]
--
--     to hold.  The assignment to [X] appears in the final partial state,
--     not the residual command.
-- 여기서 [X]에 대한 대입은 잔여 명령에 남지 않고 최종 부분 상태에 반영된다.
--
--     (Writing something like [st =[ c1 ]=> c1' / st'] would be closer to
--     the notation used in [Imp]; perhaps this should be changed!)
-- (예를 들어 [st =[ c1 ]=> c1' / st']로 쓰면 [Imp]에서 쓰던 표기에 더 가깝다. 표기를 바꾸는 편이
-- 좋을지도 모르겠다.)
-- *)
--
-- (* ================================================================= *)
-- (** ** Assignment *)
-- ** 대입
--
-- (** Let's start by considering how to partially evaluate an
--     assignment.  The two assignments in the source program above needs
--     to be treated differently.  The first assignment [X := 3],
--     is _static_: its right-hand-side is a constant (more generally,
--     simplifies to a constant), so we should update our partial state
--     at [X] to [3] and produce no residual code.  (Actually, we produce
--     a residual [skip].)  The second assignment [Y := Z * (X + X)]
--     is _dynamic_: its right-hand-side does
--     not simplify to a constant, so we should leave it in the residual
--     code and remove [Y], if present, from our partial state.  To
--     implement these two cases, we define the functions [pe_add] and
--     [pe_remove].  Like [pe_update] above, these functions operate on
--     a concrete [list] representing a [pe_state], but the theorems
--     [pe_add_correct] and [pe_remove_correct] specify their behavior by
--     the [pe_lookup] interpretation of the [pe_state]. *)
-- 먼저 대입문을 부분 평가하는 방법을 살펴보자. 앞의 소스 프로그램에 있는 두 대입문은 서로 다르게
-- 처리해야 한다. 첫 번째 대입 [X := 3]은 _정적_이다. 우변이 상수이므로(더 일반적으로는 상수로
-- 단순화되므로) 부분 상태에서 [X]의 값을 [3]으로 갱신하고 잔여 코드에는 대입을 남기지 않는다.
-- 정확히는 잔여 명령으로 [skip]을 만든다. 두 번째 대입 [Y := Z * (X + X)]은 _동적_이다. 우변이
-- 상수로 단순화되지 않으므로 이 대입을 잔여 코드에 남기고, 부분 상태에 [Y]가 있으면 제거한다. 이
-- 두 경우를 처리하기 위해 [pe_add]와 [pe_remove]를 정의한다. 앞의 [pe_update]와 마찬가지로 두
-- 함수는 [pe_state]를 표현하는 [list]를 직접 다룬다. 두 함수의 동작은 [pe_add_correct]와
-- [pe_remove_correct]에서 [pe_lookup]으로 읽은 값을 통해 명시한다.
--
-- Fixpoint pe_remove (pe_st:pe_state) (V:string) : pe_state :=
--   match pe_st with
--   | [] => []
--   | (V',n')::pe_st => if String.eqb V V' then pe_remove pe_st V
--                       else (V',n') :: pe_remove pe_st V
--   end.
--
-- Theorem pe_remove_correct: forall pe_st V V0,
--   pe_lookup (pe_remove pe_st V) V0
--   = if String.eqb V V0 then None else pe_lookup pe_st V0.
-- Proof. intros pe_st V V0. induction pe_st as [| [V' n'] pe_st].
--   - (* [] *) destruct (String.eqb V V0); reflexivity.
--   - (* :: *) simpl. compare V V'.
--     + (* equal *) rewrite IHpe_st.
-- 같은 경우
--       destruct (String.eqb_spec V V0).  reflexivity.
--       rewrite false_eqb_string; auto.
--     + (* not equal *) simpl. compare V0 V'.
-- 다른 경우
--       * (* equal *) rewrite false_eqb_string; auto.
-- 같은 경우
--       * (* not equal *) rewrite IHpe_st. reflexivity.
-- 다른 경우
-- Qed.
--
-- Definition pe_add (pe_st:pe_state) (V:string) (n:nat) : pe_state :=
--   (V,n) :: pe_remove pe_st V.
--
-- Theorem pe_add_correct: forall pe_st V n V0,
--   pe_lookup (pe_add pe_st V n) V0
--   = if String.eqb V V0 then Some n else pe_lookup pe_st V0.
-- Proof. intros pe_st V n V0. unfold pe_add. simpl.
--   compare V V0.
--   - (* equal *) rewrite String.eqb_refl; auto.
-- 같은 경우
--   - (* not equal *) rewrite pe_remove_correct.
-- 다른 경우
--     repeat rewrite false_eqb_string; auto.
-- Qed.
--
-- (** We will use the two theorems below to show that our partial
--     evaluator correctly deals with dynamic assignments and static
--     assignments, respectively. *)
-- 다음 두 정리는 부분 평가기가 각각 동적 대입과 정적 대입을 올바르게 처리한다는 것을 보일 때
-- 사용한다.
--
-- Theorem pe_update_update_remove: forall st pe_st V n,
--   t_update (pe_update st pe_st) V n =
--   pe_update (t_update st V n) (pe_remove pe_st V).
-- Proof. intros st pe_st V n. apply functional_extensionality.
--   intros V0. unfold t_update. rewrite !pe_update_correct.
--   rewrite pe_remove_correct. destruct (String.eqb V V0); reflexivity.
--   Qed.
--
-- Theorem pe_update_update_add: forall st pe_st V n,
--   t_update (pe_update st pe_st) V n =
--   pe_update st (pe_add pe_st V n).
-- Proof. intros st pe_st V n. apply functional_extensionality. intros V0.
--   unfold t_update. rewrite !pe_update_correct. rewrite pe_add_correct.
--   destruct (String.eqb V V0); reflexivity. Qed.
--
-- (* ================================================================= *)

namespace PLF.PE

def pe_remove (known : PeState) (x : Ident) : PeState := known.filter (fun p => p.1 != x)

def pe_add (known : PeState) (x : Ident) (n : Nat) : PeState := (x,n) :: pe_remove known x

private theorem filter_lookup (p : PeState) (f : Ident → Bool) (x : Ident) :
    pe_lookup (p.filter (fun entry => f entry.1)) x =
      if f x then pe_lookup p x else none := by
  induction p with
  | nil => cases f x <;> rfl
  | cons entry tail ih =>
    obtain ⟨y, n⟩ := entry
    by_cases eq : y = x
    · subst y
      cases hx : f x <;> simp [hx, ih, pe_lookup]
    · cases hy : f y <;> cases hx : f x <;> simp [hy, hx, ih, eq, pe_lookup]

theorem pe_remove_correct (p : PeState) (x y : Ident) :
    pe_lookup (pe_remove p x) y = if x = y then none else pe_lookup p y := by
  unfold pe_remove
  rw [filter_lookup p (fun z => z != x) y]
  by_cases h : x = y
  · subst y
    simp
  · simp [h, Ne.symm h]

theorem pe_add_correct (p : PeState) (x : Ident) (n : Nat) (y : Ident) :
    pe_lookup (pe_add p x n) y = if x = y then some n else pe_lookup p y := by
  by_cases h : x = y <;> simp [pe_add, pe_lookup, pe_remove_correct, h]

theorem pe_update_update_remove (s : State) (p : PeState) (x : Ident) (n : Nat) :
    (pe_update s p).update x n = pe_update (s.update x n) (pe_remove p x) := by
  apply TotalMap.ext
  intro y
  change ((pe_update s p).update x n).get y = (pe_update (s.update x n) (pe_remove p x)).get y
  simp only [get_update, pe_update_correct, pe_remove_correct]
  by_cases h : x = y <;> simp only [h, ↓reduceIte] <;> rfl

theorem pe_update_update_add (s : State) (p : PeState) (x : Ident) (n : Nat) :
    (pe_update s p).update x n = pe_update s (pe_add p x n) := by
  apply TotalMap.ext
  intro y
  change ((pe_update s p).update x n).get y = (pe_update s (pe_add p x n)).get y
  simp only [get_update, pe_update_correct, pe_add_correct]
  by_cases h : x = y <;> simp only [h, ↓reduceIte] <;> rfl

end PLF.PE

-- (** ** Conditional *)
-- ** 조건문
--
-- (** Trickier than assignments to partially evaluate is the
--     conditional, [if b1 then c1 else c2 end].  If [b1] simplifies to
--     [BTrue] or [BFalse] then it's easy: we know which branch will be
--     taken, so just take that branch.  If [b1] does not simplify to a
--     constant, then we need to take both branches, and the final
--     partial state may differ between the two branches!
-- 조건문 [if b1 then c1 else c2 end]을 부분 평가하는 일은 대입보다 까다롭다. [b1]이 [BTrue]나
-- [BFalse]로 단순화되면 어느 분기를 실행할지 알 수 있으므로 그 분기만 따라가면 된다. [b1]이 상수로
-- 단순화되지 않으면 두 분기를 모두 따라가야 하는데, 각 분기의 최종 부분 상태가 서로 다를 수 있다.
--
--     The following program illustrates the difficulty:
-- 다음 프로그램을 보면 어디서 문제가 생기는지 알 수 있다.
--
--       X := 3;
--       if Y <= 4 then
--           Y := 4;
--           if X <= Y then Y := 999 else skip end
--       else skip end
--
--     Suppose the initial partial state is empty.  We don't know
--     statically how [Y] compares to [4], so we must partially evaluate
--     both branches of the (outer) conditional.  On the [then] branch,
--     we know that [Y] is set to [4] and can even use that knowledge to
--     simplify the code somewhat.  On the [else] branch, we still don't
--     know the exact value of [Y] at the end.  What should the final
--     partial state and residual program be?
-- 초기 부분 상태가 비어 있다고 하자. 정적 단계에서는 [Y]와 [4]의 대소 관계를 모르므로 바깥
-- 조건문의 두 분기를 모두 부분 평가해야 한다. [then] 분기에서는 [Y]에 [4]를 대입한다는 사실을
-- 알고, 이 정보를 이용해 코드를 조금 더 단순화할 수도 있다. 반면 [else] 분기에서는 끝까지 [Y]의
-- 정확한 값을 모른다. 이때 최종 부분 상태와 잔여 프로그램은 어떻게 구성해야 할까?
--
--     One way to handle such a dynamic conditional is to take the
--     intersection of the final partial states of the two branches.  In
--     this example, we take the intersection of [(Y,4),(X,3)] and
--     [(X,3)], so the overall final partial state is [(X,3)].  To
--     compensate for forgetting that [Y] is [4], we need to add an
--     assignment [Y := 4] to the end of the [then] branch.  So,
--     the residual program will be something like
-- 이런 동적 조건문을 처리하는 한 가지 방법은 두 분기의 최종 부분 상태에서 공통된 부분만 남기는
-- 것이다. 이 예에서 [(Y,4),(X,3)]과 [(X,3)]의 교집합은 [(X,3)]이므로 이것이 전체 조건문의 최종
-- 부분 상태가 된다. [Y]가 [4]라는 정보를 버린 만큼 [then] 분기의 끝에 [Y := 4]를 추가해야 한다.
-- 그러면 잔여 프로그램은 다음과 같은 형태가 된다.
--
--       skip;
--       if Y <= 4 then
--           skip;
--           skip;
--           Y := 4
--       else skip end
--
--     Programming this case in Rocq calls for several auxiliary
--     functions: we need to compute the intersection of two [pe_state]s
--     and turn their difference into sequences of assignments.
-- Rocq에서 이 경우를 구현하려면 보조 함수가 몇 개 필요하다. 두 [pe_state]의 교집합을 계산하고 두
-- 상태의 차이를 대입문의 열로 바꿔야 한다.
--
--     First, we show how to compute whether two [pe_state]s to disagree
--     at a given variable.  In the theorem [pe_disagree_domain], we
--     prove that two [pe_state]s can only disagree at variables that
--     appear in at least one of them. *)
-- 먼저 주어진 변수에서 두 [pe_state]가 서로 다른 값을 나타내는지 계산한다. [pe_disagree_domain]에서는
-- 두 [pe_state] 중 적어도 하나에 나타나는 변수에서만 차이가 날 수 있다는 것을 증명한다.
--
-- Definition pe_disagree_at (pe_st1 pe_st2 : pe_state) (V:string) : bool :=
--   match pe_lookup pe_st1 V, pe_lookup pe_st2 V with
--   | Some x, Some y => negb (x =? y)
--   | None, None => false
--   | _, _ => true
--   end.
--
-- Theorem pe_disagree_domain: forall (pe_st1 pe_st2 : pe_state) (V:string),
--   true = pe_disagree_at pe_st1 pe_st2 V ->
--   In V (map (@fst _ _) pe_st1 ++ map (@fst _ _) pe_st2).
-- Proof. unfold pe_disagree_at. intros pe_st1 pe_st2 V H.
--   apply in_app_iff.
--   remember (pe_lookup pe_st1 V) as lookup1.
--   destruct lookup1 as [n1|]. left.  apply pe_domain with n1. auto.
--   remember (pe_lookup pe_st2 V) as lookup2.
--   destruct lookup2 as [n2|]. right. apply pe_domain with n2. auto.
--   inversion H. Qed.
--
-- (** We define the [pe_compare] function to list the variables where
--     two given [pe_state]s disagree.  This list is exact, according to
--     the theorem [pe_compare_correct]: a variable appears on the list
--     if and only if the two given [pe_state]s disagree at that
--     variable.  Furthermore, we use the [pe_unique] function to
--     eliminate duplicates from the list. *)
-- [pe_compare]는 주어진 두 [pe_state]가 일치하지 않는 변수를 나열한다. [pe_compare_correct]가 이
-- 목록의 정확성을 보장한다. 변수가 목록에 들어 있을 필요충분조건은 두 [pe_state]가 그 변수에서
-- 일치하지 않는다는 것이다. 아울러 [pe_unique]로 목록의 중복을 제거한다.
--
-- Fixpoint pe_unique (l : list string) : list string :=
--   match l with
--   | [] => []
--   | x::l =>
--       x :: filter (fun y => if String.eqb x y then false else true) (pe_unique l)
--   end.
--
-- Theorem pe_unique_correct: forall l x,
--   In x l <-> In x (pe_unique l).
-- Proof. intros l x. induction l as [| h t]. reflexivity.
--   simpl in *. split.
--   - (* -> *)
--     intros. inversion H; clear H.
--       left. assumption.
--       destruct (String.eqb_spec h x).
--          left.  assumption.
--          right.  apply filter_In. split.
--            apply IHt. assumption.
--            rewrite false_eqb_string; auto.
--   - (* <- *)
--     intros. inversion H; clear H.
--        left. assumption.
--        apply filter_In in H0.  inversion H0. right. apply IHt. assumption.
-- Qed.
--
-- Definition pe_compare (pe_st1 pe_st2 : pe_state) : list string :=
--   pe_unique (filter (pe_disagree_at pe_st1 pe_st2)
--     (map (@fst _ _) pe_st1 ++ map (@fst _ _) pe_st2)).
--
-- Theorem pe_compare_correct: forall pe_st1 pe_st2 V,
--   pe_lookup pe_st1 V = pe_lookup pe_st2 V <->
--   ~ In V (pe_compare pe_st1 pe_st2).
-- Proof. intros pe_st1 pe_st2 V.
--   unfold pe_compare. rewrite <- pe_unique_correct. rewrite filter_In.
--   split; intros Heq.
--   - (* -> *)
--     intro. destruct H. unfold pe_disagree_at in H0. rewrite Heq in H0.
--     destruct (pe_lookup pe_st2 V).
--     rewrite -> eqb_refl in H0. inversion H0.
--     inversion H0.
--   - (* <- *)
--     assert (Hagree: pe_disagree_at pe_st1 pe_st2 V = false).
--     { (* Proof of assertion *)
-- 중간 명제의 증명
--       remember (pe_disagree_at pe_st1 pe_st2 V) as disagree.
--       destruct disagree; [| reflexivity].
--       apply  pe_disagree_domain in Heqdisagree.
--       exfalso. apply Heq. split. assumption. reflexivity. }
--     unfold pe_disagree_at in Hagree.
--     destruct (pe_lookup pe_st1 V) as [n1|];
--     destruct (pe_lookup pe_st2 V) as [n2|];
--       try reflexivity; try solve_by_invert.
--     rewrite negb_false_iff in Hagree.
--     apply eqb_eq in Hagree. subst. reflexivity. Qed.
--
-- (** The intersection of two partial states is the result of removing
--     from one of them all the variables where the two disagree.  We
--     define the function [pe_removes], in terms of [pe_remove] above,
--     to perform such a removal of a whole list of variables at once.
-- 두 부분 상태의 교집합은 두 상태가 일치하지 않는 변수를 한쪽 상태에서 모두 제거한 결과다. 여러
-- 변수를 한꺼번에 제거할 수 있도록 앞에서 정의한 [pe_remove]를 이용해 [pe_removes]를 정의한다.
--
--     The theorem [pe_compare_removes] testifies that the [pe_lookup]
--     interpretation of the result of this intersection operation is the
--     same no matter which of the two partial states we remove the
--     variables from.  Because [pe_update] only depends on the
--     [pe_lookup] interpretation of partial states, [pe_update] also
--     does not care which of the two partial states we remove the
--     variables from; that theorem [pe_compare_update] is used in the
--     correctness proof shortly. *)
-- [pe_compare_removes]에 따르면 두 부분 상태 중 어느 쪽에서 변수를 제거하든 교집합에서 [pe_lookup]으로
-- 조회한 값은 같다. [pe_update] 역시 부분 상태에서 [pe_lookup]으로 읽을 수 있는 값만 사용하므로
-- 어느 쪽에서 제거했는지는 결과에 영향을 주지 않는다. 이 성질을 나타내는 [pe_compare_update]를 곧
-- 정확성 증명에 사용한다.
--
-- Fixpoint pe_removes (pe_st:pe_state) (ids : list string) : pe_state :=
--   match ids with
--   | [] => pe_st
--   | V::ids => pe_remove (pe_removes pe_st ids) V
--   end.
--
-- Theorem pe_removes_correct: forall pe_st ids V,
--   pe_lookup (pe_removes pe_st ids) V =
--   if inb String.eqb V ids then None else pe_lookup pe_st V.
-- Proof. intros pe_st ids V. induction ids as [| V' ids]. reflexivity.
--   simpl. rewrite pe_remove_correct. rewrite IHids.
--   compare V' V.
--   - rewrite String.eqb_refl. reflexivity.
--   - rewrite false_eqb_string; try congruence. reflexivity.
-- Qed.
--
-- Theorem pe_compare_removes: forall pe_st1 pe_st2 V,
--   pe_lookup (pe_removes pe_st1 (pe_compare pe_st1 pe_st2)) V =
--   pe_lookup (pe_removes pe_st2 (pe_compare pe_st1 pe_st2)) V.
-- Proof.
--   intros pe_st1 pe_st2 V. rewrite !pe_removes_correct.
--   destruct (inbP _ _ String.eqb_spec V (pe_compare pe_st1 pe_st2)).
--   - reflexivity.
--   - apply pe_compare_correct. auto. Qed.
--
-- Theorem pe_compare_update: forall pe_st1 pe_st2 st,
--   pe_update st (pe_removes pe_st1 (pe_compare pe_st1 pe_st2)) =
--   pe_update st (pe_removes pe_st2 (pe_compare pe_st1 pe_st2)).
-- Proof. intros. apply functional_extensionality. intros V.
--   rewrite !pe_update_correct. rewrite pe_compare_removes. reflexivity.
-- Qed.
--
-- (** Finally, we define an [assign] function to turn the difference
--     between two partial states into a sequence of assignment commands.
--     More precisely, [assign pe_st ids] generates an assignment command
--     for each variable listed in [ids]. *)
-- 마지막으로 두 부분 상태의 차이를 대입문들의 열로 바꾸는 [assign]을 정의한다. 구체적으로
-- [assign pe_st ids]는 [ids]에 나열된 변수마다 대입문을 하나씩 만든다.
--
-- Fixpoint assign (pe_st : pe_state) (ids : list string) : com :=
--   match ids with
--   | [] => <{ skip }>
--   | V::ids => match pe_lookup pe_st V with
--               | Some n => <{ assign pe_st ids; V := n }>
--               | None => assign pe_st ids
--               end
--   end.
--
-- (** The command generated by [assign] always terminates, because it is
--     just a sequence of assignments.  The (total) function [assigned]
--     below computes the effect of the command on the (dynamic state).
--     The theorem [assign_removes] then confirms that the generated
--     assignments perfectly compensate for removing the variables from
--     the partial state. *)
-- [assign]이 만든 명령은 대입문들을 순서대로 실행할 뿐이므로 항상 종료한다. 아래의 전함수
-- [assigned]는 그 명령이 동적 상태를 어떻게 바꾸는지 계산한다. [assign_removes]는 부분 상태에서
-- 변수를 제거한 효과를 이렇게 생성한 대입문들이 정확히 보완한다는 것을 보인다.
--
-- Definition assigned (pe_st:pe_state) (ids : list string) (st:state) : state :=
--   fun V => if inb String.eqb V ids then
--                 match pe_lookup pe_st V with
--                 | Some n => n
--                 | None => st V
--                 end
--            else st V.
--
-- Theorem assign_removes: forall pe_st ids st,
--   pe_update st pe_st =
--   pe_update (assigned pe_st ids st) (pe_removes pe_st ids).
-- Proof. intros pe_st ids st. apply functional_extensionality. intros V.
--   rewrite !pe_update_correct. rewrite pe_removes_correct. unfold assigned.
--   destruct (inbP _ _ String.eqb_spec V ids); destruct (pe_lookup pe_st V); reflexivity.
-- Qed.
--
-- Lemma ceval_extensionality: forall c st st1 st2,
--   st =[ c ]=> st1 -> (forall V, st1 V = st2 V) -> st =[ c ]=> st2.
-- Proof. intros c st st1 st2 H Heq.
--   apply functional_extensionality in Heq. rewrite <- Heq. apply H. Qed.
--
-- Theorem eval_assign: forall pe_st ids st,
--   st =[ assign pe_st ids ]=> assigned pe_st ids st.
-- Proof. intros pe_st ids st. induction ids as [| V ids]; simpl.
--   - (* [] *) eapply ceval_extensionality. apply E_Skip. reflexivity.
--   - (* V::ids *)
--     remember (pe_lookup pe_st V) as lookup. destruct lookup.
--     + (* Some *) eapply E_Seq. apply IHids. unfold assigned. simpl.
--       eapply ceval_extensionality. apply E_Asgn. simpl. reflexivity.
--       intros V0. unfold t_update.  compare V V0.
--       * (* equal *) rewrite <- Heqlookup. rewrite String.eqb_refl. reflexivity.
-- 같은 경우
--       * (* not equal *) rewrite false_eqb_string; simpl; congruence.
-- 다른 경우
--     + (* None *) eapply ceval_extensionality. apply IHids.
--       unfold assigned. intros V0. simpl. compare V V0.
--       * (* equal *) rewrite <- Heqlookup.
-- 같은 경우
--         rewrite String.eqb_refl.
--         destruct (inbP _ _ String.eqb_spec V ids); reflexivity.
--       * (* not equal *) rewrite false_eqb_string; simpl; congruence.
-- 다른 경우
-- Qed.
--
-- (* ================================================================= *)

namespace PLF.PE

def pe_disagree_at (p q : PeState) (x : Ident) := pe_lookup p x != pe_lookup q x

def pe_unique : List Ident → List Ident
  | [] => []
  | x :: xs => x :: (pe_unique xs).filter (fun y => y != x)

def pe_compare (p q : PeState) : List Ident :=
  pe_unique ((p.map Prod.fst ++ q.map Prod.fst).filter (pe_disagree_at p q))

def pe_removes (p : PeState) (xs : List Ident) := p.filter (fun pair => !xs.contains pair.1)

def assign (known : PeState) : List Ident → Com
  | [] => .skip
  | x :: xs => match pe_lookup known x with
    | some n => .seq (assign known xs) (.asgn x (.num n))
    | none => assign known xs

def assigned (p : PeState) (xs : List Ident) (s : State) : State :=
  ⟨fun x => if xs.contains x then (pe_lookup p x).getD (s.get x) else s.get x⟩

theorem pe_disagree_domain {p q : PeState} {x : Ident} (h : pe_disagree_at p q x = true) :
    x ∈ p.map Prod.fst ++ q.map Prod.fst := by
  apply List.mem_append.mpr
  cases hp : pe_lookup p x with
  | some n => exact Or.inl (pe_domain hp)
  | none =>
    cases hq : pe_lookup q x with
    | some n => exact Or.inr (pe_domain hq)
    | none => simp [pe_disagree_at, hp, hq] at h

theorem pe_unique_correct (xs : List Ident) (x : Ident) : x ∈ xs ↔ x ∈ pe_unique xs := by
  induction xs with
  | nil => simp [pe_unique]
  | cons y ys ih =>
    by_cases h : x = y <;> simp [pe_unique, h, ih.symm]

theorem pe_compare_correct (p q : PeState) (x : Ident) :
    pe_lookup p x = pe_lookup q x ↔ x ∉ pe_compare p q := by
  unfold pe_compare
  rw [← pe_unique_correct, List.mem_filter]
  constructor
  · intro eq pair
    simp [pe_disagree_at, eq] at pair
  · intro h
    by_cases eq : pe_lookup p x = pe_lookup q x
    · exact eq
    · have diff : pe_disagree_at p q x = true := by simp [pe_disagree_at, eq]
      exact False.elim (h ⟨pe_disagree_domain diff, diff⟩)

theorem pe_removes_correct (p : PeState) (xs : List Ident) (x : Ident) :
    pe_lookup (pe_removes p xs) x = if xs.contains x then none else pe_lookup p x := by
  unfold pe_removes
  rw [filter_lookup p (fun y => !xs.contains y) x]
  cases h : xs.contains x <;> rfl

theorem pe_compare_removes (p q : PeState) (x : Ident) :
    pe_lookup (pe_removes p (pe_compare p q)) x = pe_lookup (pe_removes q (pe_compare p q)) x := by
  by_cases h : x ∈ pe_compare p q
  · simp [pe_removes_correct, h]
  · simp [pe_removes_correct, h, (pe_compare_correct p q x).mpr h]

theorem pe_compare_update (p q : PeState) (s : State) :
    pe_update s (pe_removes p (pe_compare p q)) = pe_update s (pe_removes q (pe_compare p q)) := by
  apply TotalMap.ext
  intro x
  change (pe_update s _).get x = (pe_update s _).get x
  simp only [pe_update_correct]
  rw [pe_compare_removes p q x]

theorem assign_removes (p : PeState) (xs : List Ident) (s : State) :
    pe_update s p = pe_update (assigned p xs s) (pe_removes p xs) := by
  apply TotalMap.ext
  intro x
  change (pe_update s p).get x = (pe_update _ _).get x
  simp only [pe_update_correct, pe_removes_correct]
  change (pe_lookup p x).getD (s.get x) =
    (if xs.contains x then none else pe_lookup p x).getD
      (if xs.contains x then (pe_lookup p x).getD (s.get x) else s.get x)
  cases h : xs.contains x <;> rfl

theorem ceval_extensionality {c : Com} {s t u : State}
    (run : Com.EvalR c s t) (eq : ∀ x, t.get x = u.get x) : Com.EvalR c s u :=
  (TotalMap.ext eq) ▸ run

theorem eval_assign (p : PeState) (xs : List Ident) (s : State) :
    Com.EvalR (assign p xs) s (assigned p xs s) := by
  induction xs with
  | nil =>
    apply ceval_extensionality Com.EvalR.skip
    intro x
    rfl
  | cons x xs ih =>
    cases hp : pe_lookup p x with
    | none =>
      rw [assign, hp]
      apply ceval_extensionality ih
      intro y
      by_cases h : x = y
      · subst y
        simp [assigned, TotalMap.get, hp]
      · simp [assigned, TotalMap.get, h, Ne.symm h]
    | some n =>
      rw [assign, hp]
      apply Com.EvalR.seq ih
      apply ceval_extensionality (Com.EvalR.asgn (n := n) rfl)
      intro y
      rw [get_update]
      by_cases h : x = y
      · subst y
        simp [assigned, TotalMap.get, hp]
      · simp [assigned, TotalMap.get, h, Ne.symm h]

end PLF.PE

-- (** ** The Partial Evaluation Relation *)
-- ** 부분 평가 관계
--
-- (** At long last, we can define a partial evaluator for commands
--     without loops, as an inductive relation!  The inequality
--     conditions in [PE_AsgnDynamic] and [PE_If] are just to keep the
--     partial evaluator deterministic; they are not required for
--     correctness. *)
-- 이제 루프가 없는 명령의 부분 평가기를 귀납적 관계로 정의할 수 있다. [PE_AsgnDynamic]과 [PE_If]에
-- 들어 있는 부등 조건은 부분 평가의 결과가 하나로 정해지도록 하는 데 필요하다. 정확성을 보이는
-- 데는 이 조건이 필요하지 않다.
--
-- Reserved Notation "c1 '/' st '==>' c1' '/' st'"
--   (at level 40, st at level 39, c1' at level 39).
--
-- Inductive pe_com : com -> pe_state -> com -> pe_state -> Prop :=
--   | PE_Skip : forall pe_st,
--       <{skip}> / pe_st ==> <{skip}> / pe_st
--   | PE_AsgnStatic : forall pe_st a1 (n1 : nat) l,
--       pe_aexp pe_st a1 = <{ n1 }> ->
--       <{l := a1}> / pe_st ==> <{skip}> / pe_add pe_st l n1
--   | PE_AsgnDynamic : forall pe_st a1 a1' l,
--       pe_aexp pe_st a1 = a1' ->
--       (forall n : nat , a1' <> <{ n }>) ->
--       <{l := a1}> / pe_st ==> <{l := a1'}> / pe_remove pe_st l
--   | PE_Seq : forall pe_st pe_st' pe_st'' c1 c2 c1' c2',
--       c1 / pe_st  ==> c1' / pe_st' ->
--       c2 / pe_st' ==> c2' / pe_st'' ->
--       <{c1 ; c2}> / pe_st ==> <{c1' ; c2'}> / pe_st''
--   | PE_IfTrue : forall pe_st pe_st' b1 c1 c2 c1',
--       pe_bexp pe_st b1 = <{ true }> ->
--       c1 / pe_st ==> c1' / pe_st' ->
--       <{if b1 then c1 else c2 end}> / pe_st ==> c1' / pe_st'
--   | PE_IfFalse : forall pe_st pe_st' b1 c1 c2 c2',
--       pe_bexp pe_st b1 = <{ false }> ->
--       c2 / pe_st ==> c2' / pe_st' ->
--       <{if b1 then c1 else c2 end}> / pe_st ==> c2' / pe_st'
--   | PE_If : forall pe_st pe_st1 pe_st2 b1 c1 c2 c1' c2',
--       pe_bexp pe_st b1 <> <{ true }> ->
--       pe_bexp pe_st b1 <> <{ false }> ->
--       c1 / pe_st ==> c1' / pe_st1 ->
--       c2 / pe_st ==> c2' / pe_st2 ->
--       <{if b1 then c1 else c2 end}> / pe_st
--         ==> <{if pe_bexp pe_st b1
--              then c1' ; assign pe_st1 (pe_compare pe_st1 pe_st2)
--              else c2' ; assign pe_st2 (pe_compare pe_st1 pe_st2) end}>
--             / pe_removes pe_st1 (pe_compare pe_st1 pe_st2)
--
--   where "c1 '/' st '==>' c1' '/' st'" := (pe_com c1 st c1' st').
--
-- Local Hint Constructors pe_com : core.
-- Local Hint Constructors ceval : core.
--
-- (* ================================================================= *)

namespace PLF.PE

inductive PeCom : Com → PeState → Com → PeState → Prop where
  | skip : PeCom .skip p .skip p
  | staticAsgn : pe_aexp p a = .num n → PeCom (.asgn x a) p .skip (pe_add p x n)
  | dynamicAsgn : pe_aexp p a = a' → (∀ n, a' ≠ .num n) →
      PeCom (.asgn x a) p (.asgn x a') (pe_remove p x)
  | seq : PeCom c p c' q → PeCom d q d' r → PeCom (.seq c d) p (.seq c' d') r
  | ifTrue : pe_bexp p b = .bool true → PeCom c p c' q → PeCom (.cond b c d) p c' q
  | ifFalse : pe_bexp p b = .bool false → PeCom d p d' q → PeCom (.cond b c d) p d' q
  | dynamicIf : pe_bexp p b ≠ .bool true → pe_bexp p b ≠ .bool false →
      PeCom c p c' q → PeCom d p d' r →
      PeCom (.cond b c d) p
        (.cond (pe_bexp p b) (.seq c' (assign q (pe_compare q r)))
          (.seq d' (assign r (pe_compare q r)))) (pe_removes q (pe_compare q r))

end PLF.PE

-- (** ** Examples *)
-- ** 예제
--
-- (** Below are some examples of using the partial evaluator.  To make
--     the [pe_com] relation actually usable for automatic partial
--     evaluation, we would need to define more automation tactics in
--     Rocq.  That is not hard to do, but it is not needed here. *)
-- 아래는 부분 평가기를 사용하는 예다. [pe_com] 관계를 실제 자동 부분 평가에 사용하려면 Rocq에
-- 자동화 전술을 더 정의해야 한다. 구현하기 어렵지는 않지만 여기서는 필요하지 않다.
--
-- Example pe_example1:
--   <{X := 3 ; Y := Z * (X + X)}>
--   / [] ==> <{skip; Y := Z * 6}> / [(X,3)].
-- Proof. eapply PE_Seq. eapply PE_AsgnStatic. reflexivity.
--   eapply PE_AsgnDynamic. reflexivity. intros n H. inversion H. Qed.
--
-- Example pe_example2:
--   <{X := 3 ; if X <= 4 then X := 4 else skip end}>
--   / [] ==> <{skip; skip}> / [(X,4)].
-- Proof. eapply PE_Seq. eapply PE_AsgnStatic. reflexivity.
--   eapply PE_IfTrue. reflexivity.
--   eapply PE_AsgnStatic. reflexivity. Qed.
--
-- Example pe_example3:
--   <{X := 3;
--    if Y <= 4 then
--      Y := 4;
--      if X = Y then Y := 999 else skip end
--    else skip end}> / []
--   ==> <{skip;
--        if Y <= 4 then
--          (skip; skip); (skip; Y := 4)
--        else skip; skip end}>
--       / [(X,3)].
-- Proof. erewrite f_equal2 with (f := fun c st => _ / _ ==> c / st).
--   eapply PE_Seq. eapply PE_AsgnStatic. reflexivity.
--   eapply PE_If; intuition eauto; try solve_by_invert.
--   econstructor. eapply PE_AsgnStatic. reflexivity.
--   eapply PE_IfFalse. reflexivity. econstructor.
--   reflexivity. reflexivity. Qed.
--
-- (* ================================================================= *)

namespace PLF.PE

theorem pe_example1 :
    PeCom (.seq (.asgn X (.num 3)) (.asgn Y (.mult (.id Z) (.plus (.id X) (.id X))))) []
      (.seq .skip (.asgn Y (.mult (.id Z) (.num 6)))) [(X,3)] := by
  apply PeCom.seq (PeCom.staticAsgn rfl)
  exact PeCom.dynamicAsgn rfl (by intro n h; cases h)

theorem pe_example2 :
    PeCom (.seq (.asgn X (.num 3)) (.cond (.le (.id X) (.num 4)) (.asgn X (.num 4)) .skip)) []
      (.seq .skip .skip) [(X,4)] :=
  .seq (.staticAsgn rfl) (.ifTrue rfl (.staticAsgn rfl))

open scoped Com in
theorem pe_example3 :
    PeCom
      (imp { X := 3; if (Y ≤ 4) { Y := 4; if (X = Y) { Y := 999 } else { skip } } else { skip } })
      []
      (.seq .skip (.cond (bexp {Y ≤ 4})
        (.seq (.seq .skip .skip) (.seq .skip (imp {Y := 4}))) (.seq .skip .skip)))
      [(X,3)] := by
  have onTrue : PeCom (imp { Y := 4; if (X = Y) { Y := 999 } else { skip } })
      [(X,3)] (.seq .skip .skip) [(Y,4),(X,3)] :=
    .seq (.staticAsgn rfl) (.ifFalse rfl .skip)
  exact .seq (.staticAsgn rfl) (.dynamicIf
    (by intro h; cases h) (by intro h; cases h) onTrue (.skip (p := [(X,3)])))

end PLF.PE

-- (** ** Correctness of Partial Evaluation *)
-- ** 부분 평가의 정확성
--
-- (** Finally let's prove that this partial evaluator is correct! *)
-- 이제 이 부분 평가기가 정확하다는 것을 증명하자.
--
-- Reserved Notation "c' '/' pe_st' '/' st '==>' st''"
--   (at level 40, pe_st' at level 39, st at level 39).
--
-- Inductive pe_ceval
--   (c':com) (pe_st':pe_state) (st:state) (st'':state) : Prop :=
--   | pe_ceval_intro : forall st',
--     st =[ c' ]=> st' ->
--     pe_update st' pe_st' = st'' ->
--     c' / pe_st' / st ==> st''
--   where "c' '/' pe_st' '/' st '==>' st''" := (pe_ceval c' pe_st' st st'').
--
-- Local Hint Constructors pe_ceval : core.
--
-- Theorem pe_com_complete:
--   forall c pe_st pe_st' c', c / pe_st ==> c' / pe_st' ->
--   forall st st'',
--   (pe_update st pe_st =[ c ]=> st'') ->
--   (c' / pe_st' / st ==> st'').
-- Proof. intros c pe_st pe_st' c' Hpe.
--   induction Hpe; intros st st'' Heval;
--   try (inversion Heval; subst;
--        try (rewrite -> pe_bexp_correct, -> H in *; solve_by_invert);
--        []);
--   eauto.
--   - (* PE_AsgnStatic *) econstructor. econstructor.
--     rewrite -> pe_aexp_correct. rewrite <- pe_update_update_add.
--     rewrite -> H. reflexivity.
--   - (* PE_AsgnDynamic *) econstructor. econstructor. reflexivity.
--     rewrite -> pe_aexp_correct. rewrite <- pe_update_update_remove.
--     reflexivity.
--   - (* PE_Seq *)
--     edestruct IHHpe1. eassumption. subst.
--     edestruct IHHpe2. eassumption.
--     eauto.
--   - (* PE_If *) inversion Heval; subst.
--     + (* E'IfTrue *) edestruct IHHpe1. eassumption.
--       econstructor. apply E_IfTrue. rewrite <- pe_bexp_correct. assumption.
--       eapply E_Seq. eassumption. apply eval_assign.
--       rewrite <- assign_removes. eassumption.
--     + (* E_IfFalse *) edestruct IHHpe2. eassumption.
--       econstructor. apply E_IfFalse. rewrite <- pe_bexp_correct. assumption.
--       eapply E_Seq. eassumption. apply eval_assign.
--       rewrite -> pe_compare_update.
--       rewrite <- assign_removes. eassumption.
-- Qed.
--
-- Theorem pe_com_sound:
--   forall c pe_st pe_st' c', c / pe_st ==> c' / pe_st' ->
--   forall st st'',
--   (c' / pe_st' / st ==> st'') ->
--   (pe_update st pe_st =[ c ]=> st'').
-- Proof. intros c pe_st pe_st' c' Hpe.
--   induction Hpe;
--     intros st st'' [st' Heval Heq];
--     try (inversion Heval; []; subst); auto.
--   - (* PE_AsgnStatic *) rewrite <- pe_update_update_add. apply E_Asgn.
--     rewrite -> pe_aexp_correct. rewrite -> H. reflexivity.
--   - (* PE_AsgnDynamic *) rewrite <- pe_update_update_remove. apply E_Asgn.
--     rewrite <- pe_aexp_correct. reflexivity.
--   - (* PE_Seq *) eapply E_Seq; eauto.
--   - (* PE_IfTrue *) apply E_IfTrue.
--     rewrite -> pe_bexp_correct. rewrite -> H. reflexivity. eauto.
--   - (* PE_IfFalse *) apply E_IfFalse.
--     rewrite -> pe_bexp_correct. rewrite -> H. reflexivity. eauto.
--   - (* PE_If *)
--     inversion Heval; subst; inversion H7;
--       (eapply ceval_deterministic in H8; [| apply eval_assign]); subst.
--     + (* E_IfTrue *)
--       apply E_IfTrue. rewrite -> pe_bexp_correct. assumption.
--       rewrite <- assign_removes. eauto.
--     + (* E_IfFalse *)
--       rewrite -> pe_compare_update.
--       apply E_IfFalse. rewrite -> pe_bexp_correct. assumption.
--       rewrite <- assign_removes. eauto.
-- Qed.
--
-- (** The main theorem. Thanks to David Menendez for this formulation! *)
-- 이 장의 핵심 정리다. 정리를 이 형태로 표현하는 방법을 제안한 David Menendez에게 감사한다.
--
-- Corollary pe_com_correct:
--   forall c pe_st pe_st' c', c / pe_st ==> c' / pe_st' ->
--   forall st st'',
--   (pe_update st pe_st =[ c ]=> st'') <->
--   (c' / pe_st' / st ==> st'').
-- Proof. intros c pe_st pe_st' c' H st st''. split.
--   - (* -> *) apply pe_com_complete. apply H.
--   - (* <- *) apply pe_com_sound. apply H.
-- Qed.
--
-- (* ################################################################# *)

namespace PLF.PE

def pe_ceval (c : Com) (p : PeState) (s t : State) : Prop :=
  ∃ mid, Com.EvalR c s mid ∧ pe_update mid p = t

private theorem run_skip_eq (s t : State) : Com.EvalR .skip s t ↔ s = t := by
  constructor
  · intro h
    cases h
    rfl
  · rintro rfl
    exact .skip

private theorem run_asgn_eq (x : Ident) (a : Aexp) (s t : State) :
    Com.EvalR (.asgn x a) s t ↔ s.update x (a.eval s) = t := by
  constructor
  · intro run
    exact ceval_deterministic (.asgn rfl) run
  · rintro rfl
    exact .asgn rfl

private theorem run_if_true {b : Bexp} {c d : Com} {s t : State}
    (hb : b.eval s = true) : Com.EvalR (.cond b c d) s t ↔ Com.EvalR c s t := by
  constructor
  · intro run
    cases run with
    | ifTrue _ h => exact h
    | ifFalse h _ => simp [hb] at h
  · exact .ifTrue hb

private theorem run_if_false {b : Bexp} {c d : Com} {s t : State}
    (hb : b.eval s = false) : Com.EvalR (.cond b c d) s t ↔ Com.EvalR d s t := by
  constructor
  · intro run
    cases run with
    | ifTrue h _ => simp [hb] at h
    | ifFalse _ h => exact h
  · exact .ifFalse hb

private theorem residual_if_true {b : Bexp} {c d : Com} {p : PeState} {s t : State}
    (hb : b.eval s = true) : pe_ceval (.cond b c d) p s t ↔ pe_ceval c p s t := by
  simp only [pe_ceval, run_if_true hb]

private theorem residual_if_false {b : Bexp} {c d : Com} {p : PeState} {s t : State}
    (hb : b.eval s = false) : pe_ceval (.cond b c d) p s t ↔ pe_ceval d p s t := by
  simp only [pe_ceval, run_if_false hb]

private theorem residual_assign (c : Com) (p : PeState) (xs : List Ident) (s t : State) :
    pe_ceval (.seq c (assign p xs)) (pe_removes p xs) s t ↔ pe_ceval c p s t := by
  constructor
  · rintro ⟨out, run, eq⟩
    cases run with
    | seq hc ha =>
      have hout := ceval_deterministic ha (by apply eval_assign)
      rw [hout] at eq
      exact ⟨_, hc, (by rw [assign_removes p xs]; exact eq)⟩
  · rintro ⟨mid, hc, rfl⟩
    refine ⟨assigned p xs mid, .seq hc ?_, ?_⟩
    · apply eval_assign
    · rw [← assign_removes]

theorem pe_com_correct {c r : Com} {p q : PeState} (spec : PeCom c p r q) (s t : State) :
    Com.EvalR c (pe_update s p) t ↔ pe_ceval r q s t := by
  induction spec generalizing s t with
  | skip =>
    simp only [pe_ceval, run_skip_eq, exists_eq_left']
  | staticAsgn ha =>
    simp only [pe_ceval, run_asgn_eq, run_skip_eq, exists_eq_left', pe_aexp_correct, ha,
      Aexp.eval_num, pe_update_update_add]
  | dynamicAsgn ha _ =>
    simp only [pe_ceval, run_asgn_eq, exists_eq_left', pe_aexp_correct, ha,
      pe_update_update_remove]
  | seq _ _ ih₁ ih₂ =>
    constructor
    · intro run
      cases run with
      | seq left right =>
        obtain ⟨mid, hc, hmid⟩ := (ih₁ _ _).mp left
        subst_vars
        obtain ⟨out, hd, hout⟩ := (ih₂ _ _).mp right
        exact ⟨out, .seq hc hd, hout⟩
    · rintro ⟨out, run, hout⟩
      cases run with
      | seq hc hd =>
        exact .seq ((ih₁ _ _).mpr ⟨_, hc, rfl⟩) ((ih₂ _ _).mpr ⟨_, hd, hout⟩)
  | @ifTrue p b c c' q d hb _ ih =>
    have guard : b.eval (pe_update s p) = true := by rw [pe_bexp_correct, hb] <;> rfl
    exact (run_if_true guard).trans (ih s t)
  | @ifFalse p b d d' q c hb _ ih =>
    have guard : b.eval (pe_update s p) = false := by rw [pe_bexp_correct, hb] <;> rfl
    exact (run_if_false guard).trans (ih s t)
  | @dynamicIf p b c c' q d d' r _ _ _ _ ih₁ ih₂ =>
    cases hg : (pe_bexp p b).eval s with
    | true =>
      have guard := (pe_bexp_correct p b s).trans hg
      rw [run_if_true guard, residual_if_true hg, residual_assign]
      exact ih₁ s t
    | false =>
      have guard := (pe_bexp_correct p b s).trans hg
      rw [run_if_false guard, residual_if_false hg]
      have hmerged : ∀ u, pe_update u (pe_removes q (pe_compare q r)) =
          pe_update u (pe_removes r (pe_compare q r)) := by
        intro u
        apply pe_compare_update
      change _ ↔ ∃ u, _ ∧ pe_update u (pe_removes q (pe_compare q r)) = t
      simp only [hmerged]
      exact (ih₂ s t).trans (residual_assign _ _ _ _ _).symm

theorem pe_com_sound {c r : Com} {p q : PeState} (spec : PeCom c p r q) {s t : State}
    (run : pe_ceval r q s t) : Com.EvalR c (pe_update s p) t :=
  (pe_com_correct spec s t).mpr run

theorem pe_com_complete {c r : Com} {p q : PeState} (spec : PeCom c p r q) {s t : State}
    (run : Com.EvalR c (pe_update s p) t) : pe_ceval r q s t :=
  (pe_com_correct spec s t).mp run

end PLF.PE

-- (** * Partial Evaluation of Loops *)
-- * 루프의 부분 평가
--
-- (** It may seem straightforward at first glance to extend the partial
--     evaluation relation [pe_com] above to loops.  Indeed, many loops
--     are easy to deal with.  Considered this repeated-squaring loop,
--     for example:
-- 앞에서 정의한 부분 평가 관계 [pe_com]을 루프까지 확장하는 일은 언뜻 간단해 보인다. 실제로 쉽게
-- 처리할 수 있는 루프도 많다. 예를 들어 다음과 같이 제곱을 반복하는 루프를 보자.
--
--       while 1 <= X do
--           Y := Y * Y;
--           X := X - 1
--       end
--
--     If we know neither [X] nor [Y] statically, then the entire loop is
--     dynamic and the residual command should be the same.  If we know
--     [X] but not [Y], then the loop can be unrolled all the way and the
--     residual command should be, for example,
-- 정적 단계에서 [X]와 [Y]의 값을 둘 다 모르면 루프 전체가 동적이므로 잔여 명령도 원래 루프와
-- 같아야 한다. 반면 [X]의 값을 알고 [Y]의 값을 모르면 루프를 끝까지 펼칠 수 있다. 예를 들어 잔여
-- 명령이 다음과 같아진다.
--
--       Y := Y * Y;
--       Y := Y * Y;
--       Y := Y * Y
--
--     if [X] is initially [3] (and finally [0]).  In general, a loop is
--     easy to partially evaluate if the final partial state of the loop
--     body is equal to the initial state, or if its guard condition is
--     static.
-- 위 코드는 [X]가 처음에 [3]이고 끝에 [0]이 되는 경우다. 일반적으로 루프 본문의 최종 부분 상태가
-- 초기 부분 상태와 같거나 루프의 조건을 정적으로 판정할 수 있으면 부분 평가가 쉽다.
--
--     But there are other loops for which it is hard to express the
--     residual program we want in Imp.  For example, take this program
--     for checking whether [Y] is even or odd:
-- 반면 원하는 잔여 프로그램을 Imp로 표현하기 어려운 루프도 있다. 다음은 [Y]가 짝수인지 홀수인지
-- 판별하는 프로그램이다.
--
--       X := 0;
--       while 1 <= Y do
--           Y := Y - 1 ;
--           X := 1 - X
--       end
--
--     The value of [X] alternates between [0] and [1] during the loop.
--     Ideally, we would like to unroll this loop, not all the way but
--     _two-fold_, into something like
-- 루프가 반복될 때마다 [X]의 값은 [0]과 [1] 사이를 오간다. 이때는 루프를 끝까지 펼치기보다 _두
-- 번의 반복을 한 번으로_ 묶어 다음과 같은 코드를 얻고 싶다.
--
--       while 1 <= Y do
--           Y := Y - 1;
--           if 1 <= Y then
--               Y := Y - 1
--           else
--               X := 1; EXIT
--           end
--       end;
--       X := 0
--
--     Unfortunately, there is no [EXIT] command in Imp.  Without
--     extending the range of control structures available in our
--     language, the best we can do is to repeat loop-guard tests or add
--     flag variables.  Neither option is terribly attractive.
-- 아쉽게도 Imp에는 [EXIT] 명령이 없다. 언어에 제어 구조를 추가하지 않는 한 루프 조건을 여러 번
-- 검사하거나 플래그 변수를 두는 것이 최선이다. 둘 다 썩 만족스럽지는 않다.
--
--     Still, as a digression, below is an attempt at performing partial
--     evaluation on Imp commands.  We add one more command argument
--     [c''] to the [pe_com] relation, which keeps track of a loop to
--     roll up. *)
-- 그래도 잠시 Imp 명령을 직접 부분 평가하는 방법을 시도해 보자. [pe_com] 관계에 명령 인자 [c'']를
-- 하나 더 두어, 나중에 다시 루프로 묶을 명령을 기록한다.
--
-- Module Loop.
--
-- Reserved Notation "c1 '/' st '==>' c1' '/' st' '/' c''"
--   (at level 40, st at level 39, c1' at level 39, st' at level 39).
--
-- Inductive pe_com : com -> pe_state -> com -> pe_state -> com -> Prop :=
--   | PE_Skip : forall pe_st,
--       <{ skip }> / pe_st ==> <{ skip }> / pe_st / <{skip}>
--   | PE_AsgnStatic : forall pe_st a1 (n1 : nat) l,
--       pe_aexp pe_st a1 = <{ n1 }> ->
--       <{ l := a1 }> / pe_st ==> <{ skip }> / pe_add pe_st l n1 / <{skip}>
--   | PE_AsgnDynamic : forall pe_st a1 a1' l,
--       pe_aexp pe_st a1 = a1' ->
--       (forall n : nat, a1' <> <{ n }> ) ->
--       <{l := a1}> / pe_st ==> <{l := a1'}> / pe_remove pe_st l / <{skip}>
--   | PE_Seq : forall pe_st pe_st' pe_st'' c1 c2 c1' c2' c'',
--       c1 / pe_st  ==> c1' / pe_st' / <{skip}> ->
--       c2 / pe_st' ==> c2' / pe_st'' / c'' ->
--       <{c1 ; c2}> / pe_st ==> <{c1' ; c2'}> / pe_st'' / c''
--   | PE_IfTrue : forall pe_st pe_st' b1 c1 c2 c1' c'',
--       pe_bexp pe_st b1 = <{ true }> ->
--       c1 / pe_st ==> c1' / pe_st' / c'' ->
--       <{if b1 then c1 else c2 end}> / pe_st ==> c1' / pe_st' / c''
--   | PE_IfFalse : forall pe_st pe_st' b1 c1 c2 c2' c'',
--       pe_bexp pe_st b1 = <{ false }> ->
--       c2 / pe_st ==> c2' / pe_st' / c'' ->
--       <{if b1 then c1 else c2 end}> / pe_st ==> c2' / pe_st' / c''
--   | PE_If : forall pe_st pe_st1 pe_st2 b1 c1 c2 c1' c2' c'',
--       pe_bexp pe_st b1 <> <{ true }> ->
--       pe_bexp pe_st b1 <> <{ false }> ->
--       c1 / pe_st ==> c1' / pe_st1 / c'' ->
--       c2 / pe_st ==> c2' / pe_st2 / c'' ->
--       <{if b1 then c1 else c2 end}> / pe_st
--         ==> <{if pe_bexp pe_st b1
--              then c1' ; assign pe_st1 (pe_compare pe_st1 pe_st2)
--              else c2' ; assign pe_st2 (pe_compare pe_st1 pe_st2) end}>
--             / pe_removes pe_st1 (pe_compare pe_st1 pe_st2)
--             / c''
--   | PE_WhileFalse : forall pe_st b1 c1,
--       pe_bexp pe_st b1 = <{ false }> ->
--       <{while b1 do c1 end}> / pe_st ==> <{skip}> / pe_st / <{skip}>
--   | PE_WhileTrue : forall pe_st pe_st' pe_st'' b1 c1 c1' c2' c2'',
--       pe_bexp pe_st b1 = <{ true }> ->
--       c1 / pe_st ==> c1' / pe_st' / <{skip}> ->
--       <{while b1 do c1 end}> / pe_st' ==> c2' / pe_st'' / c2'' ->
--       pe_compare pe_st pe_st'' <> [] ->
--       <{while b1 do c1 end}> / pe_st ==> <{c1';c2'}> / pe_st'' / c2''
--   | PE_While : forall pe_st pe_st' pe_st'' b1 c1 c1' c2' c2'',
--       pe_bexp pe_st b1 <> <{ false }> ->
--       pe_bexp pe_st b1 <> <{ true }> ->
--       c1 / pe_st ==> c1' / pe_st' / <{skip}> ->
--       <{while b1 do c1 end}> / pe_st' ==> c2' / pe_st'' / c2'' ->
--       pe_compare pe_st pe_st'' <> [] ->
--       (c2'' = <{skip}> \/ c2'' = <{while b1 do c1 end}>) ->
--       <{while b1 do c1 end}> / pe_st
--         ==> <{if pe_bexp pe_st b1
--              then c1'; c2'; assign pe_st'' (pe_compare pe_st pe_st'')
--              else assign pe_st (pe_compare pe_st pe_st'') end}>
--             / pe_removes pe_st (pe_compare pe_st pe_st'')
--             / c2''
--   | PE_WhileFixedEnd : forall pe_st b1 c1,
--       pe_bexp pe_st b1 <> <{ false }> ->
--       <{while b1 do c1 end}> / pe_st ==> <{skip}> / pe_st / <{while b1 do c1 end}>
--   | PE_WhileFixedLoop : forall pe_st pe_st' pe_st'' b1 c1 c1' c2',
--       pe_bexp pe_st b1 = <{ true }> ->
--       c1 / pe_st ==> c1' / pe_st' / <{skip}> ->
--       <{while b1 do c1 end}> / pe_st'
--         ==> c2' / pe_st'' / <{while b1 do c1 end}>->
--       pe_compare pe_st pe_st'' = [] ->
--       <{while b1 do c1 end}> / pe_st
--         ==> <{while true do skip end}> / pe_st / <{skip}>
--       (* Because we have an infinite loop, we should actually
--          start to throw away the rest of the program:
--          (while b1 do c1 end) / pe_st
--          ==> skip / pe_st / (while true do skip end) *)
-- 여기서는 무한 루프에 빠지므로 실제로는 프로그램의 나머지 부분을 버려도 된다. (while b1 do c1
-- end) / pe_st ==> skip / pe_st / (while true do skip end)
--   | PE_WhileFixed : forall pe_st pe_st' pe_st'' b1 c1 c1' c2',
--       pe_bexp pe_st b1 <> <{ false }> ->
--       pe_bexp pe_st b1 <> <{ true }> ->
--       c1 / pe_st ==> c1' / pe_st' / <{skip}> ->
--       <{while b1 do c1 end}> / pe_st'
--         ==> c2' / pe_st'' / <{while b1 do c1 end}> ->
--       pe_compare pe_st pe_st'' = [] ->
--       <{while b1 do c1 end}> / pe_st
--         ==> <{while pe_bexp pe_st b1 do c1'; c2' end}> / pe_st / <{skip}>
--
--   where "c1 '/' st '==>' c1' '/' st' '/' c''" := (pe_com c1 st c1' st' c'').
--
-- Local Hint Constructors pe_com : core.
--
-- (* ================================================================= *)

namespace PLF.PE.Loop

inductive PeCom : Com → PeState → Com → PeState → Com → Prop where
  | skip : PeCom .skip p .skip p .skip
  | staticAsgn : pe_aexp p a = .num n → PeCom (.asgn x a) p .skip (pe_add p x n) .skip
  | dynamicAsgn : pe_aexp p a = a' → (∀ n, a' ≠ .num n) →
      PeCom (.asgn x a) p (.asgn x a') (pe_remove p x) .skip
  | seq : PeCom c p c' q .skip → PeCom d q d' r k → PeCom (.seq c d) p (.seq c' d') r k
  | ifTrue : pe_bexp p b = .bool true → PeCom c p c' q k → PeCom (.cond b c d) p c' q k
  | ifFalse : pe_bexp p b = .bool false → PeCom d p d' q k → PeCom (.cond b c d) p d' q k
  | dynamicIf : pe_bexp p b ≠ .bool true → pe_bexp p b ≠ .bool false →
      PeCom c p c' q k → PeCom d p d' r k →
      PeCom (.cond b c d) p
        (.cond (pe_bexp p b) (.seq c' (assign q (pe_compare q r)))
          (.seq d' (assign r (pe_compare q r)))) (pe_removes q (pe_compare q r)) k
  | whileFalse : pe_bexp p b = .bool false → PeCom (.whileDo b c) p .skip p .skip
  | whileTrue : pe_bexp p b = .bool true → PeCom c p c' q .skip →
      PeCom (.whileDo b c) q d' r k → pe_compare p r ≠ [] →
      PeCom (.whileDo b c) p (.seq c' d') r k
  | dynamicWhile : pe_bexp p b ≠ .bool false → pe_bexp p b ≠ .bool true →
      PeCom c p c' q .skip → PeCom (.whileDo b c) q d' r k → pe_compare p r ≠ [] →
      (k = .skip ∨ k = .whileDo b c) →
      PeCom (.whileDo b c) p (.cond (pe_bexp p b)
        (.seq c' (.seq d' (assign r (pe_compare p r)))) (assign p (pe_compare p r)))
        (pe_removes p (pe_compare p r)) k
  | fixedEnd : pe_bexp p b ≠ .bool false → PeCom (.whileDo b c) p .skip p (.whileDo b c)
  | fixedLoop : pe_bexp p b = .bool true → PeCom c p c' q .skip →
      PeCom (.whileDo b c) q d' r (.whileDo b c) → pe_compare p r = [] →
      PeCom (.whileDo b c) p (.whileDo (.bool true) .skip) p .skip
  | fixed : pe_bexp p b ≠ .bool false → pe_bexp p b ≠ .bool true → PeCom c p c' q .skip →
      PeCom (.whileDo b c) q d' r (.whileDo b c) → pe_compare p r = [] →
      PeCom (.whileDo b c) p (.whileDo (pe_bexp p b) (.seq c' d')) p .skip

end PLF.PE.Loop

-- (** ** Examples *)
-- ** 예제
--
-- Ltac step i :=
--   (eapply i; intuition eauto; try solve_by_invert);
--   repeat (try eapply PE_Seq;
--           try (eapply PE_AsgnStatic; simpl; reflexivity);
--           try (eapply PE_AsgnDynamic;
--                [ simpl; reflexivity
--                | intuition eauto; solve_by_invert])).
--
-- Definition square_loop: com :=
--   <{while 1 <= X do
--     Y := Y * Y;
--     X := X - 1
--   end}>.
--
-- Example pe_loop_example1:
--   square_loop / []
--   ==> <{while 1 <= X do
--          (Y := Y * Y;
--           X := X - 1); skip
--        end}> / [] / <{skip}>.
-- Proof. erewrite f_equal2 with (f := fun c st => _ / _ ==> c / st / <{skip}>).
--   step PE_WhileFixed. step PE_WhileFixedEnd. reflexivity.
--   reflexivity. reflexivity. Qed.
--
-- Example pe_loop_example2:
--   <{X := 3; square_loop}> / []
--   ==> <{skip;
--        (Y := Y * Y; skip);
--        (Y := Y * Y; skip);
--        (Y := Y * Y; skip);
--        skip}> / [(X,0)] / <{skip}>.
-- Proof. erewrite f_equal2 with (f := fun c st => _ / _ ==> c / st / <{skip}>).
--   eapply PE_Seq. eapply PE_AsgnStatic. reflexivity.
--   step PE_WhileTrue.
--   step PE_WhileTrue.
--   step PE_WhileTrue.
--   step PE_WhileFalse.
--   inversion H. inversion H. inversion H.
--   reflexivity. reflexivity. Qed.
--
-- Example pe_loop_example3:
--   <{Z := 3; subtract_slowly}> / []
--   ==> <{skip;
--        if X <> 0 then
--          (skip; X := X - 1);
--          if X <> 0 then
--            (skip; X := X - 1);
--            if X <> 0 then
--              (skip; X := X - 1);
--              while X <> 0 do
--                (skip; X := X - 1); skip
--              end;
--              skip; Z := 0
--            else skip; Z := 1 end; skip
--          else skip; Z := 2 end; skip
--        else skip; Z := 3 end}> / [] / <{skip}>.
-- Proof. erewrite f_equal2 with (f := fun c st => _ / _ ==> c / st / <{skip}>).
--   eapply PE_Seq. eapply PE_AsgnStatic. reflexivity.
--   step PE_While.
--   step PE_While.
--   step PE_While.
--   step PE_WhileFixed.
--   step PE_WhileFixedEnd.
--   reflexivity. inversion H. inversion H. inversion H.
--   reflexivity. reflexivity. Qed.
--
-- Example pe_loop_example4:
--   <{X := 0;
--    while X <= 2 do
--      X := 1 - X
--    end}> / [] ==> <{skip; while true do skip end}> / [(X,0)] / <{skip}>.
-- Proof. erewrite f_equal2 with (f := fun c st => _ / _ ==> c / st / <{skip}>).
--   eapply PE_Seq. eapply PE_AsgnStatic. reflexivity.
--   step PE_WhileFixedLoop.
--   step PE_WhileTrue.
--   step PE_WhileFixedEnd.
--   inversion H. reflexivity. reflexivity. reflexivity. Qed.
--
-- (* ================================================================= *)

namespace PLF.PE.Loop

def square_loop : Com :=
  .whileDo (.le (.num 1) (.id X))
    (.seq (.asgn Y (.mult (.id Y) (.id Y))) (.asgn X (.minus (.id X) (.num 1))))

open scoped Com

private def squareY := imp {Y := Y * Y}
private def decrementX := imp {X := X - 1}

theorem pe_loop_example1 :
    PeCom square_loop [] (.whileDo (bexp {1 ≤ X}) (.seq (.seq squareY decrementX) .skip)) [] .skip := by
  have hy : PeCom squareY [] squareY [] .skip :=
    .dynamicAsgn rfl (by intro n h; cases h)
  have hx : PeCom decrementX [] decrementX [] .skip :=
    .dynamicAsgn rfl (by intro n h; cases h)
  have stop : PeCom square_loop [] .skip [] square_loop :=
    .fixedEnd (by intro h; cases h)
  exact .fixed (by intro h; cases h) (by intro h; cases h) (.seq hy hx) stop rfl

-- 한 번 펼치면 X의 정적 값이 하나 줄고, Y의 제곱만 잔여 프로그램에 남는다.
private theorem specializeSquareStep (n : Nat) :
    PeCom (.seq squareY decrementX) [(X,n+1)] (.seq squareY .skip) [(X,n)] .skip := by
  have hy : PeCom squareY [(X,n+1)] squareY [(X,n+1)] .skip :=
    .dynamicAsgn rfl (by intro m h; cases h)
  exact .seq hy (.staticAsgn rfl)

theorem pe_loop_example2 :
    PeCom (.seq (imp {X := 3}) square_loop) []
      (.seq .skip (.seq (.seq squareY .skip)
        (.seq (.seq squareY .skip) (.seq (.seq squareY .skip) .skip)))) [(X,0)] .skip := by
  have done : PeCom square_loop [(X,0)] .skip [(X,0)] .skip := .whileFalse rfl
  have once : PeCom square_loop [(X,1)] _ [(X,0)] .skip :=
    .whileTrue rfl (specializeSquareStep 0) done (by decide)
  have twice : PeCom square_loop [(X,2)] _ [(X,0)] .skip :=
    .whileTrue rfl (specializeSquareStep 1) once (by decide)
  exact .seq (.staticAsgn rfl)
    (.whileTrue rfl (specializeSquareStep 2) twice (by decide))

-- Z가 정적이면 Z의 대입은 실행 시점에 필요하지 않다. X는 여전히 동적이다.
private theorem specializeSubtractBody (n : Nat) :
    PeCom subtract_slowly_body [(Z,n)] (.seq .skip decrementX) [(Z,n-1)] .skip := by
  have hx : PeCom decrementX [(Z,n-1)] decrementX [(Z,n-1)] .skip :=
    .dynamicAsgn rfl (by intro m h; cases h)
  exact .seq (.staticAsgn rfl) hx

theorem pe_loop_example3 :
    let guard := bexp {X ≠ 0}
    let body := Com.seq .skip decrementX
    let fixed := Com.whileDo guard (.seq body .skip)
    let writeZ := fun n => Com.seq .skip (.asgn Z (.num n))
    let one := Com.cond guard (.seq body (.seq fixed (writeZ 0))) (writeZ 1)
    let two := Com.cond guard (.seq body (.seq one .skip)) (writeZ 2)
    let three := Com.cond guard (.seq body (.seq two .skip)) (writeZ 3)
    PeCom (.seq (imp {Z := 3}) subtract_slowly) [] (.seq .skip three) [] .skip := by
  let guard := bexp {X ≠ 0}
  let body := Com.seq .skip decrementX
  let fixed := Com.whileDo guard (.seq body .skip)
  let writeZ := fun n => Com.seq .skip (.asgn Z (.num n))
  let one := Com.cond guard (.seq body (.seq fixed (writeZ 0))) (writeZ 1)
  let two := Com.cond guard (.seq body (.seq one .skip)) (writeZ 2)
  have stop : PeCom subtract_slowly [(Z,0)] .skip [(Z,0)] subtract_slowly :=
    .fixedEnd (by intro h; cases h)
  have zero : PeCom subtract_slowly [(Z,0)] fixed [(Z,0)] .skip :=
    .fixed (by intro h; cases h) (by intro h; cases h) (specializeSubtractBody 0) stop rfl
  have h₁ : PeCom subtract_slowly [(Z,1)] one [] .skip :=
    .dynamicWhile (by intro h; cases h) (by intro h; cases h)
      (specializeSubtractBody 1) zero (by decide) (.inl rfl)
  have h₂ : PeCom subtract_slowly [(Z,2)] two [] .skip :=
    .dynamicWhile (by intro h; cases h) (by intro h; cases h)
      (specializeSubtractBody 2) h₁ (by decide) (.inl rfl)
  exact .seq (.staticAsgn rfl) (.dynamicWhile (by intro h; cases h) (by intro h; cases h)
    (specializeSubtractBody 3) h₂ (by decide) (.inl rfl))

theorem pe_loop_example4 :
    PeCom (imp {X := 0; while (X ≤ 2) { X := 1 - X }}) []
      (.seq .skip (.whileDo (.bool true) .skip)) [(X,0)] .skip := by
  let body := imp { X := 1 - X }
  let loop := Com.whileDo (bexp {X ≤ 2}) body
  have flip₀ : PeCom body [(X,0)] .skip [(X,1)] .skip := .staticAsgn rfl
  have flip₁ : PeCom body [(X,1)] .skip [(X,0)] .skip := .staticAsgn rfl
  have stop : PeCom loop [(X,0)] .skip [(X,0)] loop := .fixedEnd (by intro h; cases h)
  have second : PeCom loop [(X,1)] (.seq .skip .skip) [(X,0)] loop :=
    .whileTrue rfl flip₁ stop (by decide)
  exact .seq (.staticAsgn rfl) (.fixedLoop rfl flip₀ second rfl)

end PLF.PE.Loop

-- (** ** Correctness *)
-- ** 정확성
--
-- (** Because this partial evaluator can unroll a loop n-fold where n is
--     a (finite) integer greater than one, in order to show it correct
--     we need to perform induction not structurally on dynamic
--     evaluation but on the number of times dynamic evaluation enters a
--     loop body. *)
-- 이 부분 평가기는 루프를 n회분씩 펼칠 수 있다. 여기서 n은 1보다 큰 유한한 정수다. 따라서 정확성을
-- 증명할 때는 동적 평가의 구조에 대한 귀납법 대신, 동적 평가가 루프 본문에 진입하는 횟수에 대한
-- 귀납법을 사용한다.
--
-- Reserved Notation "c1 '/' st '==>' st' '#' n"
--   (at level 40, st at level 39, st' at level 39).
--
-- Inductive ceval_count : com -> state -> state -> nat -> Prop :=
--   | E'Skip : forall st,
--       <{skip}> / st ==> st # 0
--   | E'Asgn  : forall st a1 n l,
--       aeval st a1 = n ->
--       <{l := a1}> / st ==> (t_update st l n) # 0
--   | E'Seq : forall c1 c2 st st' st'' n1 n2,
--       c1 / st  ==> st'  # n1 ->
--       c2 / st' ==> st'' # n2 ->
--       <{c1 ; c2}> / st ==> st'' # (n1 + n2)
--   | E'IfTrue : forall st st' b1 c1 c2 n,
--       beval st b1 = true ->
--       c1 / st ==> st' # n ->
--       <{if b1 then c1 else c2 end}> / st ==> st' # n
--   | E'IfFalse : forall st st' b1 c1 c2 n,
--       beval st b1 = false ->
--       c2 / st ==> st' # n ->
--       <{if b1 then c1 else c2 end}> / st ==> st' # n
--   | E'WhileFalse : forall b1 st c1,
--       beval st b1 = false ->
--       <{while b1 do c1 end}> / st ==> st # 0
--   | E'WhileTrue : forall st st' st'' b1 c1 n1 n2,
--       beval st b1 = true ->
--       c1 / st ==> st' # n1 ->
--       <{while b1 do c1 end}> / st' ==> st'' # n2 ->
--       <{while b1 do c1 end}> / st ==> st'' # S (n1 + n2)
--
--   where "c1 '/' st '==>' st' # n" := (ceval_count c1 st st' n).
--
-- Local Hint Constructors ceval_count : core.
--
-- Theorem ceval_count_complete: forall c st st',
--   st =[ c ]=> st' -> exists n, c / st ==> st' # n.
-- Proof. intros c st st' Heval.
--   induction Heval;
--     try inversion IHHeval1;
--     try inversion IHHeval2;
--     try inversion IHHeval;
--     eauto. Qed.
--
-- Theorem ceval_count_sound: forall c st st' n,
--   c / st ==> st' # n -> st =[ c ]=> st'.
-- Proof. intros c st st' n Heval. induction Heval; eauto. Qed.
--
-- Theorem pe_compare_nil_lookup: forall pe_st1 pe_st2,
--   pe_compare pe_st1 pe_st2 = [] ->
--   forall V, pe_lookup pe_st1 V = pe_lookup pe_st2 V.
-- Proof. intros pe_st1 pe_st2 H V.
--   apply (pe_compare_correct pe_st1 pe_st2 V).
--   rewrite H. intro. inversion H0. Qed.
--
-- Theorem pe_compare_nil_update: forall pe_st1 pe_st2,
--   pe_compare pe_st1 pe_st2 = [] ->
--   forall st, pe_update st pe_st1 = pe_update st pe_st2.
-- Proof. intros pe_st1 pe_st2 H st.
--   apply functional_extensionality. intros V.
--   rewrite !pe_update_correct.
--   apply pe_compare_nil_lookup with (V:=V) in H.
--   rewrite H. reflexivity. Qed.
--
-- Reserved Notation "c' '/' pe_st' '/' c'' '/' st '==>' st'' '#' n"
--   (at level 40, pe_st' at level 39, c'' at level 39,
--    st at level 39, st'' at level 39).
--
-- Inductive pe_ceval_count (c':com) (pe_st':pe_state) (c'':com)
--                          (st:state) (st'':state) (n:nat) : Prop :=
--   | pe_ceval_count_intro : forall st' n',
--     st =[ c' ]=> st' ->
--     c'' / pe_update st' pe_st' ==> st'' # n' ->
--     n' <= n ->
--     c' / pe_st' / c'' / st ==> st'' # n
--   where "c' '/' pe_st' '/' c'' '/' st '==>' st'' '#' n" :=
--         (pe_ceval_count c' pe_st' c'' st st'' n).
--
-- Local Hint Constructors pe_ceval_count : core.
--
-- Lemma pe_ceval_count_le: forall c' pe_st' c'' st st'' n n',
--   n' <= n ->
--   c' / pe_st' / c'' / st ==> st'' # n' ->
--   c' / pe_st' / c'' / st ==> st'' # n.
-- Proof. intros c' pe_st' c'' st st'' n n' Hle H. inversion H.
--   econstructor; try eassumption. lia. Qed.
--
-- Theorem pe_com_complete:
--   forall c pe_st pe_st' c' c'', c / pe_st ==> c' / pe_st' / c'' ->
--   forall st st'' n,
--   (c / pe_update st pe_st ==> st'' # n) ->
--   (c' / pe_st' / c'' / st ==> st'' # n).
-- Proof. intros c pe_st pe_st' c' c'' Hpe.
--   induction Hpe; intros st st'' n Heval;
--   try (inversion Heval; subst;
--        try (rewrite -> pe_bexp_correct, -> H in *; solve_by_invert);
--        []);
--   eauto.
--   - (* PE_AsgnStatic *) econstructor. econstructor.
--     rewrite -> pe_aexp_correct. rewrite <- pe_update_update_add.
--     rewrite -> H. apply E'Skip. auto.
--   - (* PE_AsgnDynamic *) econstructor. econstructor. reflexivity.
--     rewrite -> pe_aexp_correct. rewrite <- pe_update_update_remove.
--     apply E'Skip. auto.
--   - (* PE_Seq *)
--     edestruct IHHpe1 as [? ? ? Hskip ?]. eassumption.
--     inversion Hskip. subst.
--     edestruct IHHpe2. eassumption.
--     econstructor; eauto. lia.
--   - (* PE_If *) inversion Heval; subst.
--     + (* E'IfTrue *) edestruct IHHpe1. eassumption.
--       econstructor. apply E_IfTrue. rewrite <- pe_bexp_correct. assumption.
--       eapply E_Seq. eassumption. apply eval_assign.
--       rewrite <- assign_removes. eassumption. eassumption.
--     + (* E_IfFalse *) edestruct IHHpe2. eassumption.
--       econstructor. apply E_IfFalse. rewrite <- pe_bexp_correct. assumption.
--       eapply E_Seq. eassumption. apply eval_assign.
--       rewrite -> pe_compare_update.
--       rewrite <- assign_removes. eassumption. eassumption.
--   - (* PE_WhileTrue *)
--     edestruct IHHpe1 as [? ? ? Hskip ?]. eassumption.
--     inversion Hskip. subst.
--     edestruct IHHpe2. eassumption.
--     econstructor; eauto. lia.
--   - (* PE_While *) inversion Heval; subst.
--     + (* E_WhileFalse *) econstructor. apply E_IfFalse.
--       rewrite <- pe_bexp_correct. assumption.
--       apply eval_assign.
--       rewrite <- assign_removes. inversion H2; subst; auto.
--       auto.
--     + (* E_WhileTrue *)
--       edestruct IHHpe1 as [? ? ? Hskip ?]. eassumption.
--       inversion Hskip. subst.
--       edestruct IHHpe2. eassumption.
--       econstructor. apply E_IfTrue.
--       rewrite <- pe_bexp_correct. assumption.
--       repeat eapply E_Seq; eauto. apply eval_assign.
--       rewrite -> pe_compare_update, <- assign_removes. eassumption.
--       lia.
--   - (* PE_WhileFixedLoop *) exfalso.
--     generalize dependent (S (n1 + n2)). intros n.
--     clear - H H0 IHHpe1 IHHpe2. generalize dependent st.
--     induction n using lt_wf_ind; intros st Heval. inversion Heval; subst.
--     + (* E'WhileFalse *) rewrite pe_bexp_correct, H in H7. inversion H7.
--     + (* E'WhileTrue *)
--       edestruct IHHpe1 as [? ? ? Hskip ?]. eassumption.
--       inversion Hskip. subst.
--       edestruct IHHpe2. eassumption.
--       rewrite <- (pe_compare_nil_update _ _ H0) in H7.
--       apply H1 in H7; [| lia]. inversion H7.
--   - (* PE_WhileFixed *) generalize dependent st.
--     induction n using lt_wf_ind; intros st Heval. inversion Heval; subst.
--     + (* E'WhileFalse *) rewrite pe_bexp_correct in H8. eauto.
--     + (* E'WhileTrue *) rewrite pe_bexp_correct in H5.
--       edestruct IHHpe1 as [? ? ? Hskip ?]. eassumption.
--       inversion Hskip. subst.
--       edestruct IHHpe2. eassumption.
--       rewrite <- (pe_compare_nil_update _ _ H1) in H8.
--       apply H2 in H8; [| lia]. inversion H8.
--       econstructor; [ eapply E_WhileTrue; eauto | eassumption | lia].
-- Qed.
--
-- Theorem pe_com_sound:
--   forall c pe_st pe_st' c' c'', c / pe_st ==> c' / pe_st' / c'' ->
--   forall st st'' n,
--   (c' / pe_st' / c'' / st ==> st'' # n) ->
--   (pe_update st pe_st =[ c ]=> st'').
-- Proof. intros c pe_st pe_st' c' c'' Hpe.
--   induction Hpe;
--     intros st st'' n [st' n' Heval Heval' Hle];
--     try (inversion Heval; []; subst);
--     try (inversion Heval'; []; subst); eauto.
--   - (* PE_AsgnStatic *) rewrite <- pe_update_update_add. apply E_Asgn.
--     rewrite -> pe_aexp_correct. rewrite -> H. reflexivity.
--   - (* PE_AsgnDynamic *) rewrite <- pe_update_update_remove. apply E_Asgn.
--     rewrite <- pe_aexp_correct. reflexivity.
--   - (* PE_Seq *) eapply E_Seq; eauto.
--   - (* PE_IfTrue *) apply E_IfTrue.
--     rewrite -> pe_bexp_correct. rewrite -> H. reflexivity.
--     eapply IHHpe. eauto.
--   - (* PE_IfFalse *) apply E_IfFalse.
--     rewrite -> pe_bexp_correct. rewrite -> H. reflexivity.
--     eapply IHHpe. eauto.
--   - (* PE_If *) inversion Heval; subst; inversion H7; subst; clear H7.
--     + (* E_IfTrue *)
--       eapply ceval_deterministic in H8; [| apply eval_assign]. subst.
--       rewrite <- assign_removes in Heval'.
--       apply E_IfTrue. rewrite -> pe_bexp_correct. assumption.
--       eapply IHHpe1. eauto.
--     + (* E_IfFalse *)
--       eapply ceval_deterministic in H8; [| apply eval_assign]. subst.
--       rewrite -> pe_compare_update in Heval'.
--       rewrite <- assign_removes in Heval'.
--       apply E_IfFalse. rewrite -> pe_bexp_correct. assumption.
--       eapply IHHpe2. eauto.
--   - (* PE_WhileFalse *) apply E_WhileFalse.
--     rewrite -> pe_bexp_correct. rewrite -> H. reflexivity.
--   - (* PE_WhileTrue *) eapply E_WhileTrue.
--     rewrite -> pe_bexp_correct. rewrite -> H. reflexivity.
--     eapply IHHpe1. eauto. eapply IHHpe2. eauto.
--   - (* PE_While *) inversion Heval; subst.
--     + (* E_IfTrue *)
--       inversion H9. subst. clear H9.
--       inversion H10. subst. clear H10.
--       eapply ceval_deterministic in H11; [| apply eval_assign]. subst.
--       rewrite -> pe_compare_update in Heval'.
--       rewrite <- assign_removes in Heval'.
--       eapply E_WhileTrue. rewrite -> pe_bexp_correct. assumption.
--       eapply IHHpe1. eauto.
--       eapply IHHpe2. eauto.
--     + (* E_IfFalse *) apply ceval_count_sound in Heval'.
--       eapply ceval_deterministic in H9; [| apply eval_assign]. subst.
--       rewrite <- assign_removes in Heval'.
--       inversion H2; subst.
--       * (* c2'' = skip *) inversion Heval'. subst. apply E_WhileFalse.
--         rewrite -> pe_bexp_correct. assumption.
--       * (* c2'' = while b1 do c1 end *) assumption.
--   - (* PE_WhileFixedEnd *) eapply ceval_count_sound. apply Heval'.
--   - (* PE_WhileFixedLoop *)
--     apply loop_never_stops in Heval. inversion Heval.
--   - (* PE_WhileFixed *)
--     clear - H1 IHHpe1 IHHpe2 Heval.
--     remember <{while pe_bexp pe_st b1 do c1'; c2' end}> as c'.
--     induction Heval;
--       inversion Heqc'; subst; clear Heqc'.
--     + (* E_WhileFalse *) apply E_WhileFalse.
--       rewrite pe_bexp_correct. assumption.
--     + (* E_WhileTrue *)
--       assert (IHHeval2' := IHHeval2 (refl_equal _)).
--       apply ceval_count_complete in IHHeval2'. inversion IHHeval2'.
--       clear IHHeval1 IHHeval2 IHHeval2'.
--       inversion Heval1. subst.
--       eapply E_WhileTrue. rewrite pe_bexp_correct. assumption. eauto.
--       eapply IHHpe2. econstructor. eassumption.
--       rewrite <- (pe_compare_nil_update _ _ H1). eassumption. apply le_n.
-- Qed.
--
-- Corollary pe_com_correct:
--   forall c pe_st pe_st' c', c / pe_st ==> c' / pe_st' / <{skip}> ->
--   forall st st'',
--   (pe_update st pe_st =[ c ]=> st'') <->
--   (exists st', st =[ c' ]=> st' /\ pe_update st' pe_st' = st'').
-- Proof. intros c pe_st pe_st' c' H st st''. split.
--   - (* -> *) intros Heval.
--     apply ceval_count_complete in Heval. inversion Heval as [n Heval'].
--     apply pe_com_complete with (st:=st) (st'':=st'') (n:=n) in H.
--     inversion H as [? ? ? Hskip ?]. inversion Hskip. subst. eauto.
--     assumption.
--   - (* <- *) intros [st' [Heval Heq] ]. subst st''.
--     eapply pe_com_sound in H. apply H.
--     econstructor. apply Heval. apply E'Skip. apply le_n.
-- Qed.
--
-- End Loop.
--
-- (* ################################################################# *)

namespace PLF.PE.Loop

inductive EvalCount : Com → State → State → Nat → Prop where
  | skip : EvalCount .skip s s 0
  | asgn {a : Aexp} {s : State} : EvalCount (.asgn x a) s (s.update x (a.eval s)) 0
  | seq : EvalCount c s t n → EvalCount d t u m → EvalCount (.seq c d) s u (n+m)
  | ifTrue {b : Bexp} : b.eval s = true → EvalCount c s t n → EvalCount (.cond b c d) s t n
  | ifFalse {b : Bexp} : b.eval s = false → EvalCount d s t n → EvalCount (.cond b c d) s t n
  | whileFalse {b : Bexp} : b.eval s = false → EvalCount (.whileDo b c) s s 0
  | whileTrue {b : Bexp} : b.eval s = true → EvalCount c s t n →
      EvalCount (.whileDo b c) t u m → EvalCount (.whileDo b c) s u (n+m+1)

theorem ceval_count_sound {c : Com} {s t : State} {n : Nat} (run : EvalCount c s t n) :
    Com.EvalR c s t := by
  induction run with
  | skip => exact .skip
  | asgn => exact .asgn rfl
  | seq _ _ ih₁ ih₂ => exact .seq ih₁ ih₂
  | ifTrue hb _ ih => exact .ifTrue hb ih
  | ifFalse hb _ ih => exact .ifFalse hb ih
  | whileFalse hb => exact .whileFalse hb
  | whileTrue hb _ _ ih₁ ih₂ => exact .whileTrue hb ih₁ ih₂

theorem ceval_count_complete {c : Com} {s t : State} (run : Com.EvalR c s t) :
    ∃ n, EvalCount c s t n := by
  induction run with
  | skip => exact ⟨_, .skip⟩
  | asgn h => cases h; exact ⟨_, .asgn⟩
  | seq _ _ ih₁ ih₂ =>
    obtain ⟨_, h⟩ := ih₁
    obtain ⟨_, k⟩ := ih₂
    exact ⟨_, .seq h k⟩
  | ifTrue hb _ ih =>
    obtain ⟨_, h⟩ := ih
    exact ⟨_, .ifTrue hb h⟩
  | ifFalse hb _ ih =>
    obtain ⟨_, h⟩ := ih
    exact ⟨_, .ifFalse hb h⟩
  | whileFalse hb => exact ⟨_, .whileFalse hb⟩
  | whileTrue hb _ _ ih₁ ih₂ =>
    obtain ⟨_, h⟩ := ih₁
    obtain ⟨_, k⟩ := ih₂
    exact ⟨_, .whileTrue hb h k⟩

theorem pe_compare_nil_lookup {p q : PeState} (h : pe_compare p q = []) (x : Ident) :
    pe_lookup p x = pe_lookup q x :=
  (pe_compare_correct p q x).mpr (by simp [h])

theorem pe_compare_nil_update {p q : PeState} (h : pe_compare p q = []) (s : State) :
    pe_update s p = pe_update s q := by
  apply TotalMap.ext
  intro x
  change (pe_update s p).get x = (pe_update s q).get x
  rw [pe_update_correct, pe_update_correct, pe_compare_nil_lookup h]

def pe_ceval_count (c : Com) (p : PeState) (k : Com) (s t : State) (n : Nat) : Prop :=
  ∃ u m, Com.EvalR c s u ∧ EvalCount k (pe_update u p) t m ∧ m ≤ n

theorem pe_ceval_count_le {c k : Com} {p : PeState} {s t : State} {n m : Nat}
    (h : pe_ceval_count c p k s t n) (nm : n ≤ m) : pe_ceval_count c p k s t m := by
  obtain ⟨u, count, run, tail, le⟩ := h
  exact ⟨u, count, run, tail, Nat.le_trans le nm⟩

private abbrev CountComplete (c : Com) (p : PeState) (c' : Com) (q : PeState) (k : Com) :=
  ∀ (s t : State) (n : Nat), EvalCount c (pe_update s p) t n → pe_ceval_count c' q k s t n

-- When the first specialization leaves no residual command, the second
-- starts in precisely the partial state produced by the first.
-- 첫 번째 특수화가 잔여 명령을 남기지 않으면 두 번째 특수화는 첫 번째가 만들어 낸 바로 그 부분
-- 상태에서 시작한다.
private theorem complete_chain {c d c' d' k : Com} {p q r : PeState}
    (leftIH : CountComplete c p c' q .skip) (rightIH : CountComplete d q d' r k)
    {s mid t : State} {n₁ n₂ : Nat} (left : EvalCount c (pe_update s p) mid n₁)
    (right : EvalCount d mid t n₂) :
    ∃ u v m, Com.EvalR c' s u ∧ Com.EvalR d' u v ∧ EvalCount k (pe_update v r) t m ∧ m ≤ n₂ := by
  obtain ⟨u, _, left', skipped, _⟩ := leftIH _ _ _ left
  cases skipped
  obtain ⟨v, m, right', tail, bound⟩ := rightIH u _ _ right
  exact ⟨u, v, m, left', right', tail, bound⟩

private theorem complete_dynamic_if {b : Bexp} {c d c' d' k : Com} {p q r : PeState}
    (yes : CountComplete c p c' q k) (no : CountComplete d p d' r k) :
    CountComplete (.cond b c d) p
      (.cond (pe_bexp p b) (.seq c' (assign q (pe_compare q r)))
        (.seq d' (assign r (pe_compare q r)))) (pe_removes q (pe_compare q r)) k := by
  intro s t n run
  cases run with
  | ifTrue hb run =>
    obtain ⟨u, m, hc, tail, bound⟩ := yes s _ _ run
    refine ⟨assigned q (pe_compare q r) u, m,
      .ifTrue ((pe_bexp_correct p b s).symm.trans hb) (.seq hc (eval_assign _ _ _)), ?_, bound⟩
    rwa [← assign_removes]
  | ifFalse hb run =>
    obtain ⟨u, m, hd, tail, bound⟩ := no s _ _ run
    refine ⟨assigned r (pe_compare q r) u, m,
      .ifFalse ((pe_bexp_correct p b s).symm.trans hb) (.seq hd (eval_assign _ _ _)), ?_, bound⟩
    rwa [pe_compare_update q r, ← assign_removes]

private theorem complete_dynamic_while {b : Bexp} {c c' d' k : Com} {p q r : PeState}
    (body : CountComplete c p c' q .skip) (loop : CountComplete (.whileDo b c) q d' r k)
    (rest : k = .skip ∨ k = .whileDo b c) :
    CountComplete (.whileDo b c) p
      (.cond (pe_bexp p b) (.seq c' (.seq d' (assign r (pe_compare p r))))
        (assign p (pe_compare p r))) (pe_removes p (pe_compare p r)) k := by
  intro s t n run
  cases run with
  | whileFalse hb =>
    refine ⟨assigned p (pe_compare p r) s, 0,
      .ifFalse ((pe_bexp_correct p b s).symm.trans hb) (eval_assign _ _ _), ?_, Nat.le_refl 0⟩
    rw [← assign_removes]
    rcases rest with rfl | rfl
    · exact .skip
    · exact .whileFalse hb
  | whileTrue hb step iters =>
    obtain ⟨u, v, m, hc, hd, tail, bound⟩ := complete_chain body loop step iters
    refine ⟨assigned r (pe_compare p r) v, m,
      .ifTrue ((pe_bexp_correct p b s).symm.trans hb) (.seq hc (.seq hd (eval_assign _ _ _))),
      ?_, by omega⟩
    rwa [pe_compare_update p r, ← assign_removes]

-- At a fixed point the residual loop can run again with the same partial
-- state. Its remaining iteration count is smaller than the original one.
-- 고정점에서는 잔여 반복문이 같은 부분 상태에서 다시 실행될 수 있다. 이때 남은 반복 횟수는 원래
-- 반복 횟수보다 작다.
private theorem complete_fixed {b : Bexp} {c c' d' : Com} {p q r : PeState}
    (body : CountComplete c p c' q .skip)
    (loop : CountComplete (.whileDo b c) q d' r (.whileDo b c))
    (agree : pe_compare p r = []) :
    CountComplete (.whileDo b c) p (.whileDo (pe_bexp p b) (.seq c' d')) p .skip := by
  intro s t n
  induction n using Nat.strongRecOn generalizing s t with
  | ind n smaller =>
    intro run
    cases run with
    | whileFalse hb =>
      exact ⟨s, 0, .whileFalse ((pe_bexp_correct p b s).symm.trans hb), .skip, Nat.le_refl 0⟩
    | whileTrue hb step iters =>
      obtain ⟨u, v, m, hc, hd, tail, bound⟩ := complete_chain body loop step iters
      rw [← pe_compare_nil_update agree v] at tail
      obtain ⟨out, j, more, finalStep, hj⟩ := smaller m (by omega) v _ tail
      exact ⟨out, j, .whileTrue ((pe_bexp_correct p b s).symm.trans hb) (.seq hc hd) more,
        finalStep, by omega⟩

private theorem complete_specialization {c r k : Com} {p q : PeState} (spec : PeCom c p r q k) :
    CountComplete c p r q k := by
  induction spec with
  | skip =>
    intro s t n run
    cases run
    exact ⟨s, 0, .skip, .skip, Nat.le_refl 0⟩
  | staticAsgn ha =>
    intro s t n run
    cases run
    refine ⟨s, 0, .skip, ?_, Nat.le_refl 0⟩
    rw [pe_aexp_correct, ha, Aexp.eval_num, pe_update_update_add]
    exact .skip
  | dynamicAsgn ha _ =>
    intro s t n run
    cases run
    refine ⟨_, 0, .asgn rfl, ?_, Nat.le_refl 0⟩
    rw [pe_aexp_correct, ha, pe_update_update_remove]
    exact .skip
  | seq _ _ leftIH rightIH =>
    intro s t n run
    cases run with
    | seq left right =>
      obtain ⟨_, v, m, hc, hd, tail, bound⟩ := complete_chain leftIH rightIH left right
      exact ⟨v, m, .seq hc hd, tail, by omega⟩
  | ifTrue hb _ yes =>
    intro s t n run
    cases run with
    | ifTrue _ branch => exact yes s _ _ branch
    | ifFalse wrong _ => rw [pe_bexp_correct, hb] at wrong <;> cases wrong
  | ifFalse hb _ no =>
    intro s t n run
    cases run with
    | ifFalse _ branch => exact no s _ _ branch
    | ifTrue wrong _ => rw [pe_bexp_correct, hb] at wrong <;> cases wrong
  | dynamicIf _ _ _ _ yes no => exact complete_dynamic_if yes no
  | whileFalse hb =>
    intro s t n run
    cases run with
    | whileFalse _ => exact ⟨s, 0, .skip, .skip, Nat.le_refl 0⟩
    | whileTrue wrong _ _ => rw [pe_bexp_correct, hb] at wrong <;> cases wrong
  | whileTrue hb _ _ _ body loop =>
    intro s t n run
    cases run with
    | whileFalse wrong => rw [pe_bexp_correct, hb] at wrong <;> cases wrong
    | whileTrue _ step iters =>
      obtain ⟨_, v, m, hc, hd, tail, bound⟩ := complete_chain body loop step iters
      exact ⟨v, m, .seq hc hd, tail, by omega⟩
  | dynamicWhile _ _ _ _ _ rest body loop => exact complete_dynamic_while body loop rest
  | fixedEnd _ =>
    intro s t n run
    exact ⟨s, n, .skip, run, Nat.le_refl n⟩
  | fixedLoop hb _ _ agree body loop =>
    intro s t n run
    obtain ⟨out, _, infiniteLoop, _, _⟩ := complete_fixed body loop agree s t n run
    rw [hb] at infiniteLoop
    exact False.elim (Com.while_true_nonterm Bexp.equiv_refl infiniteLoop)
  | fixed _ _ _ _ agree body loop => exact complete_fixed body loop agree

theorem pe_com_complete {c r k : Com} {p q : PeState} (spec : PeCom c p r q k) {s t : State}
    {n : Nat} (run : EvalCount c (pe_update s p) t n) : pe_ceval_count r q k s t n :=
  complete_specialization spec s t n run

private theorem assigned_state_restored {p : PeState} {xs : List Ident} {s t : State}
    (written : Com.EvalR (assign p xs) s t) :
    pe_update t (pe_removes p xs) = pe_update s p := by
  rw [ceval_deterministic written (eval_assign p xs s), ← assign_removes]

private theorem fixed_loop_sound {b : Bexp} {c firstCmd rest : Com} {p q : PeState}
    (body : ∀ {s t}, Com.EvalR firstCmd s t → Com.EvalR c (pe_update s p) (pe_update t q))
    (unrolled : ∀ {s u t}, Com.EvalR rest s u →
      Com.EvalR (.whileDo b c) (pe_update u p) t → Com.EvalR (.whileDo b c) (pe_update s q) t)
    {s t : State} (run : Com.EvalR (.whileDo (pe_bexp p b) (.seq firstCmd rest)) s t) :
    Com.EvalR (.whileDo b c) (pe_update s p) (pe_update t p) := by
  generalize hcmd : Com.whileDo (pe_bexp p b) (.seq firstCmd rest) = cmd at run
  induction run with
  | whileFalse hg =>
    cases hcmd
    exact .whileFalse ((pe_bexp_correct p b _).trans hg)
  | whileTrue hg hbody _ _ ih =>
    cases hcmd
    cases hbody with
    | seq hfirst hrest =>
      exact .whileTrue ((pe_bexp_correct p b _).trans hg) (body hfirst) (unrolled hrest (ih rfl))
  | _ => cases hcmd

private theorem residual_sound {c rc k : Com} {p q : PeState} (spec : PeCom c p rc q k) :
    ∀ {s u t}, Com.EvalR rc s u → Com.EvalR k (pe_update u q) t →
      Com.EvalR c (pe_update s p) t := by
  induction spec with
  | skip =>
    intro s u t run tail
    cases run
    exact tail
  | staticAsgn ha =>
    intro s u t run tail
    cases tail
    exact PLF.PE.pe_com_sound (.staticAsgn ha) ⟨u, run, rfl⟩
  | dynamicAsgn ha hn =>
    intro s u t run tail
    cases tail
    exact PLF.PE.pe_com_sound (.dynamicAsgn ha hn) ⟨u, run, rfl⟩
  | seq _ _ ih₁ ih₂ =>
    intro s u t run tail
    cases run with
    | seq h₁ h₂ => exact .seq (ih₁ h₁ .skip) (ih₂ h₂ tail)
  | ifTrue hb _ ih =>
    intro s u t run tail
    refine .ifTrue ?_ (ih run tail)
    rw [pe_bexp_correct, hb] <;> rfl
  | ifFalse hb _ ih =>
    intro s u t run tail
    refine .ifFalse ?_ (ih run tail)
    rw [pe_bexp_correct, hb] <;> rfl
  | dynamicIf _ _ _ _ ih₁ ih₂ =>
    intro s u t run tail
    cases run with
    | ifTrue hg branch =>
      cases branch with
      | seq hc written =>
        rw [assigned_state_restored written] at tail
        exact .ifTrue ((pe_bexp_correct _ _ s).trans hg) (ih₁ hc tail)
    | ifFalse hg branch =>
      cases branch with
      | seq hd written =>
        rw [pe_compare_update, assigned_state_restored written] at tail
        exact .ifFalse ((pe_bexp_correct _ _ s).trans hg) (ih₂ hd tail)
  | whileFalse hb =>
    intro s u t run tail
    cases run
    cases tail
    apply Com.EvalR.whileFalse
    rw [pe_bexp_correct, hb] <;> rfl
  | whileTrue hb _ _ _ ih₁ ih₂ =>
    intro s u t run tail
    cases run with
    | seq hbody hrest =>
      refine .whileTrue ?_ (ih₁ hbody .skip) (ih₂ hrest tail)
      rw [pe_bexp_correct, hb] <;> rfl
  | dynamicWhile _ _ _ _ _ alternatives ih₁ ih₂ =>
    intro s u t run tail
    cases run with
    | ifTrue hg branch =>
      cases branch with
      | seq body rest =>
        cases rest with
        | seq rolled written =>
          rw [pe_compare_update, assigned_state_restored written] at tail
          exact .whileTrue ((pe_bexp_correct _ _ s).trans hg)
            (ih₁ body .skip) (ih₂ rolled tail)
    | ifFalse hg written =>
      rw [assigned_state_restored written] at tail
      rcases alternatives with rfl | rfl
      · cases tail
        exact .whileFalse ((pe_bexp_correct _ _ s).trans hg)
      · exact tail
  | fixedEnd _ =>
    intro s u t run tail
    cases run
    exact tail
  | fixedLoop _ _ _ _ _ _ =>
    intro s u t run _
    exact False.elim (Com.while_true_nonterm (fun _ => rfl) run)
  | fixed _ _ _ _ agree ih₁ ih₂ =>
    intro s u t run tail
    cases tail
    apply fixed_loop_sound (run := run)
    · intro s t body
      exact ih₁ body .skip
    · intro s u t rolled loop
      apply ih₂ rolled
      rwa [← pe_compare_nil_update agree]

theorem pe_com_sound {c rc k : Com} {p q : PeState} (spec : PeCom c p rc q k)
    {s t : State} {n : Nat} (run : pe_ceval_count rc q k s t n) :
    Com.EvalR c (pe_update s p) t := by
  obtain ⟨_, _, residual, tail, _⟩ := run
  exact residual_sound spec residual (ceval_count_sound tail)

theorem pe_com_correct {c r : Com} {p q : PeState} (spec : PeCom c p r q .skip)
    (s t : State) : Com.EvalR c (pe_update s p) t ↔ PLF.PE.pe_ceval r q s t := by
  constructor
  · intro run
    obtain ⟨n, counted⟩ := ceval_count_complete run
    obtain ⟨u, m, first, rest, _⟩ := pe_com_complete spec counted
    cases rest
    exact ⟨u, first, rfl⟩
  · rintro ⟨u, first, rfl⟩
    exact pe_com_sound (n := 0) spec ⟨u, 0, first, .skip, Nat.le_refl 0⟩

end PLF.PE.Loop

-- (** * Partial Evaluation of Flowchart Programs *)
-- * 흐름도 프로그램의 부분 평가
--
-- (** Instead of partially evaluating [while] loops directly, the
--     standard approach to partially evaluating imperative programs is
--     to convert them into _flowcharts_.  In other words, it turns out
--     that adding labels and jumps to our language makes it much easier
--     to partially evaluate.  The result of partially evaluating a
--     flowchart is a residual flowchart.  If we are lucky, the jumps in
--     the residual flowchart can be converted back to [while] loops, but
--     that is not possible in general; we do not pursue it here. *)
-- 명령형 프로그램을 부분 평가할 때는 보통 [while] 루프를 직접 다루는 대신 프로그램을 _흐름도_로
-- 변환한다. 언어에 레이블과 점프를 추가하면 부분 평가가 훨씬 쉬워지기 때문이다. 흐름도를 부분
-- 평가하면 잔여 흐름도가 나온다. 운이 좋으면 잔여 흐름도의 점프를 다시 [while] 루프로 표현할 수
-- 있지만 항상 가능한 것은 아니다. 여기서는 이 변환까지 다루지는 않는다.
--
-- (* ================================================================= *)
-- (** ** Basic blocks *)
-- ** 기본 블록
--
-- (** A flowchart is made of _basic blocks_, which we represent with the
--     inductive type [block].  A basic block is a sequence of
--     assignments (the constructor [Assign]), concluding with a
--     conditional jump (the constructor [If]) or an unconditional jump
--     (the constructor [Goto]).  The destinations of the jumps are
--     specified by _labels_, which can be of any type.  Therefore, we
--     parameterize the [block] type by the type of labels. *)
-- 흐름도는 _기본 블록_으로 이루어지며, 이를 귀납적 타입 [block]으로 표현한다. 기본 블록은
-- 대입문(생성자 [Assign])을 차례로 실행한 뒤 조건부 점프(생성자 [If])나 무조건 점프(생성자 [Goto])로
-- 끝난다. 점프할 위치를 지정하는 _레이블_에는 어떤 타입이든 사용할 수 있다. 따라서 [block]은
-- 레이블의 타입을 매개변수로 받는다.
--
-- Inductive block (Label:Type) : Type :=
--   | Goto : Label -> block Label
--   | If : bexp -> Label -> Label -> block Label
--   | Assign : string -> aexp -> block Label -> block Label.
--
-- Arguments Goto {Label} _.
-- Arguments If   {Label} _ _ _.
-- Arguments Assign {Label} _ _ _.
--
-- (** We use the "even or odd" program, expressed above in Imp, as our
--     running example.  Converting this program into a flowchart turns
--     out to require 4 labels, so we define the following type. *)
-- 앞에서 Imp로 작성한 짝수·홀수 판별 프로그램을 계속 예로 사용하자. 이 프로그램을 흐름도로
-- 옮기려면 레이블이 네 개 필요하므로 다음 타입을 정의한다.
--
-- Inductive parity_label : Type :=
--   | entry : parity_label
--   | loop  : parity_label
--   | body  : parity_label
--   | done  : parity_label.
--
-- (** The following [block] is the basic block found at the [body] label
--     of the example program. *)
-- 다음 [block]은 예제 프로그램의 [body] 레이블에 있는 기본 블록이다.
--
-- Definition parity_body : block parity_label :=
--   Assign Y <{Y - 1}>
--    (Assign X <{1 - X}>
--      (Goto loop)).
--
-- (** To evaluate a basic block, given an initial state, is to compute
--     the final state and the label to jump to next.  Because basic
--     blocks do not _contain_ loops or other control structures,
--     evaluation of basic blocks is a total function -- we don't need to
--     worry about non-termination. *)
-- 기본 블록을 평가한다는 것은 주어진 초기 상태에서 블록이 끝났을 때의 상태와 다음에 점프할
-- 레이블을 계산한다는 뜻이다. 기본 블록 _안에는_ 루프나 다른 제어 구조가 없으므로 기본 블록의
-- 평가는 전함수다. 종료하지 않을 경우는 고려할 필요가 없다.
--
-- Fixpoint keval {L:Type} (st:state) (k : block L) : state * L :=
--   match k with
--   | Goto l => (st, l)
--   | If b l1 l2 => (st, if beval st b then l1 else l2)
--   | Assign i a k => keval (t_update st i (aeval st a)) k
--   end.
--
-- Example keval_example:
--   keval empty_st parity_body
--   = ((X !-> 1 ; Y !-> 0), loop).
-- Proof. reflexivity. Qed.
--
-- (* ================================================================= *)

namespace PLF.PE

inductive Block (Label : Type) where
  | goto (dest : Label)
  | branch (b : Bexp) (yes no : Label)
  | assign (x : Ident) (a : Aexp) (rest : Block Label)

inductive ParityLabel where
  | entry | loop | body | done

def parity_body : Block ParityLabel :=
  .assign Y (.minus (.id Y) (.num 1)) (.assign X (.minus (.num 1) (.id X)) (.goto .loop))

def keval {L : Type} (s : State) : Block L → State × L
  | .goto l => (s, l)
  | .branch b l r => (s, if b.eval s then l else r)
  | .assign x a k => keval (s.update x (a.eval s)) k

theorem keval_example : keval (∅ : State) parity_body =
    (((∅ : State).update Y 0).update X 1, ParityLabel.loop) := rfl

end PLF.PE

-- (** ** Flowchart programs *)
-- ** 흐름도 프로그램
--
-- (** A flowchart program is simply a lookup function that maps labels
--     to basic blocks.  Actually, some labels are _halting states_ and
--     do not map to any basic block.  So, more precisely, a flowchart
--     [program] whose labels are of type [L] is a function from [L] to
--     [option (block L)]. *)
-- 흐름도 프로그램은 레이블로 기본 블록을 조회하는 함수다. 다만 _정지 상태_를 나타내는 레이블에는
-- 대응하는 기본 블록이 없다. 따라서 정확히 말하면 레이블 타입이 [L]인 흐름도 [program]은 [L]에서
-- [option (block L)]로 가는 함수다.
--
-- Definition program (L:Type) : Type := L -> option (block L).
--
-- Definition parity : program parity_label := fun l =>
--   match l with
--   | entry => Some (Assign X 0 (Goto loop))
--   | loop => Some (If <{1 <= Y}> body done)
--   | body => Some parity_body
--   | done => None (* halt *)
-- 정지
--   end.
--
-- (** Unlike a basic block, a program may not terminate, so we model the
--     evaluation of programs by an inductive relation [peval] rather
--     than a recursive function. *)
-- 기본 블록 하나의 평가와 달리 프로그램 전체의 평가는 종료하지 않을 수 있다. 그래서 프로그램의
-- 평가는 재귀 함수 대신 귀납적 관계 [peval]로 나타낸다.
--
-- Inductive peval {L:Type} (p : program L)
--   : state -> L -> state -> L -> Prop :=
--   | E_None: forall st l,
--     p l = None ->
--     peval p st l st l
--   | E_Some: forall st l k st' l' st'' l'',
--     p l = Some k ->
--     keval st k = (st', l') ->
--     peval p st' l' st'' l'' ->
--     peval p st l st'' l''.
--
-- Example parity_eval: peval parity empty_st entry  empty_st done.
-- Proof. erewrite f_equal with (f := fun st => peval _ _ _ st _).
--   eapply E_Some. reflexivity. reflexivity.
--   eapply E_Some. reflexivity. reflexivity.
--   apply E_None. reflexivity.
--   apply functional_extensionality. intros i. rewrite t_update_same; auto.
-- Qed.
--
-- (* ================================================================= *)

namespace PLF.PE

abbrev Program (L : Type) := L → Option (Block L)

def parity : Program ParityLabel
  | .entry => some (.assign X (.num 0) (.goto .loop))
  | .loop => some (.branch (.le (.num 1) (.id Y)) .body .done)
  | .body => some parity_body
  | .done => none

inductive ProgramEval {L : Type} (p : Program L) : State → L → State → L → Prop where
  | halt : p l = none → ProgramEval p s l s l
  | step : p l = some k → keval s k = (t,m) → ProgramEval p t m u n → ProgramEval p s l u n

theorem parity_eval : ProgramEval parity (∅ : State) .entry ∅ .done := by
  have initial : (∅ : State).update X 0 = ∅ := TotalMap.update_same (∅ : State) X
  apply ProgramEval.step (k := .assign X (.num 0) (.goto .loop)) rfl
    (t := (∅ : State).update X 0) (m := .loop) rfl
  rw [initial]
  exact .step (k := .branch (.le (.num 1) (.id Y)) .body .done) rfl
    (t := ∅) (m := .done) rfl (.halt rfl)

end PLF.PE

-- (** ** Partial Evaluation of Basic Blocks and Flowchart Programs *)
-- ** 기본 블록과 흐름도 프로그램의 부분 평가
--
-- (** Partial evaluation changes the label type in a systematic way: if
--     the label type used to be [L], it becomes [pe_state * L].  So the
--     same label in the original program may be unfolded, or blown up,
--     into multiple labels by being paired with different partial
--     states.  For example, the label [loop] in the [parity] program
--     will become two labels: [([(X,0)], loop)] and [([(X,1)], loop)].
--     This change of label type is reflected in the types of [pe_block]
--     and [pe_program] defined presently. *)
-- 부분 평가를 거치면 레이블의 타입이 일정한 규칙에 따라 바뀐다. 원래 타입이 [L]이었다면 새 타입은
-- [pe_state * L]이다. 따라서 원래 프로그램의 레이블 하나가 서로 다른 부분 상태와 짝을 이루면서
-- 여러 레이블로 펼쳐질 수 있다. 예를 들어 [parity] 프로그램의 [loop] 레이블은 [([(X,0)], loop)]와
-- [([(X,1)], loop)] 두 개로 나뉜다. 이 변화는 아래에서 정의하는 [pe_block]과 [pe_program]의
-- 타입에도 드러난다.
--
-- Fixpoint pe_block {L:Type} (pe_st:pe_state) (k : block L)
--   : block (pe_state * L) :=
--   match k with
--   | Goto l => Goto (pe_st, l)
--   | If b l1 l2 =>
--     match pe_bexp pe_st b with
--     | BTrue  => Goto (pe_st, l1)
--     | BFalse => Goto (pe_st, l2)
--     | b'     => If b' (pe_st, l1) (pe_st, l2)
--     end
--   | Assign i a k =>
--     match pe_aexp pe_st a with
--     | ANum n => pe_block (pe_add pe_st i n) k
--     | a' => Assign i a' (pe_block (pe_remove pe_st i) k)
--     end
--   end.
--
-- Example pe_block_example:
--   pe_block [(X,0)] parity_body
--   = Assign Y <{Y - 1}> (Goto ([(X,1)], loop)).
-- Proof. reflexivity. Qed.
--
-- Theorem pe_block_correct: forall (L:Type) st pe_st k st' pe_st' (l':L),
--   keval st (pe_block pe_st k) = (st', (pe_st', l')) ->
--   keval (pe_update st pe_st) k = (pe_update st' pe_st', l').
-- Proof. intros. generalize dependent pe_st. generalize dependent st.
--   induction k as [l | b l1 l2 | i a k];
--     intros st pe_st H.
--   - (* Goto *) inversion H; reflexivity.
--   - (* If *)
--     replace (keval st (pe_block pe_st (If b l1 l2)))
--        with (keval st (If (pe_bexp pe_st b) (pe_st, l1) (pe_st, l2)))
--        in H by (simpl; destruct (pe_bexp pe_st b); reflexivity).
--     simpl in *. rewrite pe_bexp_correct.
--     destruct (beval st (pe_bexp pe_st b)); inversion H; reflexivity.
--   - (* Assign *)
--     simpl in *. rewrite pe_aexp_correct.
--     destruct (pe_aexp pe_st a); simpl;
--       try solve [rewrite pe_update_update_add; apply IHk; apply H];
--       solve [rewrite pe_update_update_remove; apply IHk; apply H].
-- Qed.
--
-- Definition pe_program {L:Type} (p : program L)
--   : program (pe_state * L) :=
--   fun pe_l => match pe_l with | (pe_st, l) =>
--                 option_map (pe_block pe_st) (p l)
--               end.
--
-- Inductive pe_peval {L:Type} (p : program L)
--   (st:state) (pe_st:pe_state) (l:L) (st'o:state) (l':L) : Prop :=
--   | pe_peval_intro : forall st' pe_st',
--     peval (pe_program p) st (pe_st, l) st' (pe_st', l') ->
--     pe_update st' pe_st' = st'o ->
--     pe_peval p st pe_st l st'o l'.
--
-- Theorem pe_program_correct:
--   forall (L:Type) (p : program L) st pe_st l st'o l',
--   peval p (pe_update st pe_st) l st'o l' <->
--   pe_peval p st pe_st l st'o l'.
-- Proof. intros.
--   split.
--   - (* -> *) intros Heval.
--     remember (pe_update st pe_st) as sto.
--     generalize dependent pe_st. generalize dependent st.
--     induction Heval as
--       [ sto l Hlookup | sto l k st'o l' st''o l'' Hlookup Hkeval Heval ];
--       intros st pe_st Heqsto; subst sto.
--     + (* E_None *) eapply pe_peval_intro. apply E_None.
--       simpl. rewrite Hlookup. reflexivity. reflexivity.
--     + (* E_Some *)
--       remember (keval st (pe_block pe_st k)) as x.
--       destruct x as [st' [pe_st' l'_] ].
--       symmetry in Heqx. erewrite pe_block_correct in Hkeval by apply Heqx.
--       inversion Hkeval. subst st'o l'_. clear Hkeval.
--       edestruct IHHeval. reflexivity. subst st''o. clear IHHeval.
--       eapply pe_peval_intro; [| reflexivity]. eapply E_Some; eauto.
--       simpl. rewrite Hlookup. reflexivity.
--   - (* <- *) intros [st' pe_st' Heval Heqst'o].
--     remember (pe_st, l) as pe_st_l.
--     remember (pe_st', l') as pe_st'_l'.
--     generalize dependent pe_st. generalize dependent l.
--     induction Heval as
--       [ st [pe_st_ l_] Hlookup
--       | st [pe_st_ l_] pe_k st' [pe_st'_ l'_] st'' [pe_st'' l'']
--         Hlookup Hkeval Heval ];
--       intros l pe_st Heqpe_st_l;
--       inversion Heqpe_st_l; inversion Heqpe_st'_l'; repeat subst.
--     + (* E_None *) apply E_None. simpl in Hlookup.
--       destruct (p l'); [ solve [ inversion Hlookup ] | reflexivity ].
--     + (* E_Some *)
--       simpl in Hlookup. remember (p l) as k.
--       destruct k as [k|]; inversion Hlookup; subst.
--       eapply E_Some; eauto. apply pe_block_correct. apply Hkeval.
-- Qed.
--
-- (* 2026-08-24 09:57 *)

namespace PLF.PE

def pe_block {L : Type} (p : PeState) : Block L → Block (PeState × L)
  | .goto l => .goto (p,l)
  | .branch b l r => match pe_bexp p b with
    | .bool true => .goto (p,l)
    | .bool false => .goto (p,r)
    | b' => .branch b' (p,l) (p,r)
  | .assign x a k => match pe_aexp p a with
    | .num n => pe_block (pe_add p x n) k
    | a' => .assign x a' (pe_block (pe_remove p x) k)

theorem pe_block_example : pe_block [(X,0)] parity_body =
    .assign Y (.minus (.id Y) (.num 1)) (.goto ([(X,1)],.loop)) := rfl

def pe_program {L : Type} (p : Program L) : Program (PeState × L) :=
  fun (s,l) => (p l).map (pe_block s)

def pe_peval {L : Type} (p : Program L) (s : State) (q : PeState)
    (l : L) (out : State) (dest : L) : Prop :=
  ∃ t r, ProgramEval (pe_program p) s (q,l) t (r,dest) ∧ pe_update t r = out

private def restoreLabel {L : Type} (res : State × (PeState × L)) : State × L :=
  (pe_update res.1 res.2.1, res.2.2)

private theorem specialize_block_eval {L : Type} (k : Block L) (p : PeState) (s : State) :
    restoreLabel (keval s (pe_block p k)) = keval (pe_update s p) k := by
  induction k generalizing s p with
  | goto l => rfl
  | branch b yes no =>
    cases hb : pe_bexp p b with
    | bool v =>
      cases v <;> simp [pe_block, keval, pe_bexp_correct, hb, restoreLabel]
    | _ =>
      simp only [pe_block, keval, pe_bexp_correct, hb, restoreLabel]
      split <;> rfl
  | assign x a k ih =>
    cases ha : pe_aexp p a with
    | num n =>
      simp only [pe_block, keval, pe_aexp_correct, ha, Aexp.eval_num, pe_update_update_add]
      apply ih
    | _ =>
      simp only [pe_block, keval, pe_aexp_correct, ha, pe_update_update_remove]
      apply ih

theorem pe_block_correct {L : Type} {k : Block L} {p q : PeState} {s t : State} {dest : L}
    (run : keval s (pe_block p k) = (t, (q, dest))) :
    keval (pe_update s p) k = (pe_update t q, dest) := by
  simpa only [run, restoreLabel] using (specialize_block_eval k p s).symm

private theorem program_complete {L : Type} {prog : Program L} {start out : State} {l dest : L}
    (run : ProgramEval prog start l out dest) :
    ∀ s p, pe_update s p = start → pe_peval prog s p l out dest := by
  induction run with
  | halt lookup =>
    intro s p eq
    exact ⟨s, p, .halt (by simp [pe_program, lookup]), eq⟩
  | @step l k start mid label out dest lookup exec _ ih =>
    rintro s p rfl
    obtain ⟨⟨t,q,j⟩, extracted⟩ : ∃ r, keval s (pe_block p k) = r := ⟨_, rfl⟩
    have paired := (pe_block_correct extracted).symm.trans exec
    have equalState := congrArg Prod.fst paired
    have equalLabel := congrArg Prod.snd paired
    change j = label at equalLabel
    subst label
    obtain ⟨u,r,tail,restored⟩ := ih t q equalState
    exact ⟨u, r, .step (by simp [pe_program, lookup]) extracted tail, restored⟩

private theorem program_sound {L : Type} (prog : Program L) {s t : State} {a z : PeState × L}
    (run : ProgramEval (pe_program prog) s a t z) :
    ProgramEval prog (pe_update s a.1) a.2 (pe_update t z.1) z.2 := by
  induction run with
  | @halt a s lookup =>
    apply ProgramEval.halt
    cases a with
    | mk p l =>
      cases h : prog l with
      | none => first | rfl | exact h
      | some k => simp [pe_program, h] at lookup
  | @step a k s t b u z lookup exec _ ih =>
    rcases a with ⟨p,l⟩
    rcases b with ⟨q,j⟩
    cases h : prog l with
    | none => simp [pe_program, h] at lookup
    | some source =>
      have eq : pe_block p source = k := by simpa [pe_program, h] using lookup
      subst k
      exact .step h (pe_block_correct exec) ih

theorem pe_program_correct {L : Type} (prog : Program L) (s : State) (p : PeState)
    (l : L) (out : State) (dest : L) :
    ProgramEval prog (pe_update s p) l out dest ↔ pe_peval prog s p l out dest := by
  constructor
  · intro run
    exact program_complete run s p rfl
  · rintro ⟨t,q,run,rfl⟩
    exact program_sound prog run

end PLF.PE
