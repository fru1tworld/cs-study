import SoftwareFoundation.«01_LF».ch07_IndProp
import Std

namespace LF.AltAuto

-- (** * AltAuto: A Streamlined Treatment of Automation *)
-- * AltAuto: 간결하게 배우는 증명 자동화
--
-- (** So far, we've been doing all our proofs using just a small
--     handful of Rocq's tactics and completely ignoring its powerful
--     facilities for constructing parts of proofs automatically. Getting
--     used to them will take some work -- Rocq's automation is a power
--     tool -- but it will allow us to scale up our efforts to more
--     complex definitions and more interesting properties without
--     becoming overwhelmed by boring, repetitive, low-level details.
-- 지금까지는 Rocq의 전술을 몇 가지만 사용해 직접 증명했다. Rocq에는 증명의 일부를 자동으로
-- 구성하는 강력한 기능도 있다. 익숙해지는 데는 수고가 들지만, 반복적인 세부 단계에 매달리지 않고
-- 더 복잡한 정의와 흥미로운 성질을 다룰 수 있다.
--
--     In this chapter, we'll learn about
-- 이 장에서는 다음 내용을 살펴본다.
--
--     - _tacticals_, which allow tactics to be combined;
-- - 여러 전술을 조합하는 _전술 조합자_
--
--     - new tactics that make dealing with hypothesis names less fussy
--       and more maintainable;
-- - 가설의 이름을 쉽게 다루고 증명을 유지보수하기 편하게 해 주는 전술
--
--     - _automatic solvers_ that can prove limited classes of theorems
--       without any human assistance;
-- - 일정한 범위의 정리를 사람의 도움 없이 증명하는 _자동 해결기_
--
--     - _proof search_ with the [auto] tactic; and
-- - [auto] 전술을 이용한 _증명 탐색_
--
--     - the _Ltac_ language for writing tactics.
-- - 전술을 작성하는 언어인 _Ltac_
--
--     These features enable startlingly short proofs. Used properly,
--     they can also make proofs more maintainable and robust to changes
--     in underlying definitions.
-- 이 기능들을 쓰면 놀랄 만큼 짧게 증명할 수 있다. 잘 활용하면 기반이 되는 정의가 바뀌어도 증명이
-- 쉽게 깨지지 않고 유지보수하기 편해진다.
--
--     This chapter is an alternative to the combination of [Imp]
--     and [Auto], which cover roughly the same material about
--     automation, but in the context of programming language metatheory.
--     A deeper treatment of [auto] can be found in the [UseAuto]
--     chapter in _Programming Language Foundations_.  *)
-- 이 장은 [Imp]와 [Auto] 두 장을 대신해 읽을 수 있다. 두 장은 프로그래밍 언어의 메타이론을 예로
-- 들어 자동화를 설명하지만, 다루는 내용은 대체로 같다. [auto]는 _Programming Language
-- Foundations_의 [UseAuto] 장에서 더 깊이 다룬다.
--
-- Set Warnings "-notation-overridden,-notation-incompatible-prefix".
-- From Stdlib Require Import Arith List.
-- From LF Require Import IndProp.
--
-- (** As a simple illustration of the benefits of automation,
--     let's consider another problem on regular expressions, which we
--     formalized in [IndProp].  A given set of strings can be
--     denoted by many different regular expressions.  For example, [App
--     EmptyString re] matches exactly the same strings as [re].  We can
--     write a function that "optimizes" any regular expression into a
--     potentially simpler one by applying this fact throughout the r.e.
--     (Note that, for simplicity, the function does not optimize
--     expressions that arise as the result of other optimizations.) *)
-- 자동화의 장점을 간단한 예로 살펴보자. [IndProp]에서 형식화한 정규식으로 돌아가 보자. 서로 다른
-- 정규식들이 같은 문자열 집합을 나타낼 수 있다. 예를 들어 [App EmptyString re]가 인식하는 문자열은
-- 정확히 [re]가 인식하는 문자열이다. 이 사실을 정규식 전체에 적용해 원래 식보다 간단한 식을 얻는
-- ‘최적화’ 함수를 작성할 수 있다. 편의상 한 번 최적화한 결과에 새로 나타난 식을 다시 최적화하지는
-- 않는다.
--

open LF.IndProp

private def dropEps (l a b : RegExp α) : RegExp α :=
  match l with
  | .eps => b
  | _ => .app a b

def re_opt_e : RegExp α → RegExp α
  | .app l r => dropEps l (re_opt_e l) (re_opt_e r)
  | .union l r => .union (re_opt_e l) (re_opt_e r)
  | .star r => .star (re_opt_e r)
  | .eps => .eps
  | .emptySet => .emptySet
  | .char x => .char x

-- Fixpoint re_opt_e {T:Type} (re: reg_exp T) : reg_exp T :=
--   match re with
--   | App EmptyStr re2 => re_opt_e re2
--   | App re1 re2 => App (re_opt_e re1) (re_opt_e re2)
--   | Union re1 re2 => Union (re_opt_e re1) (re_opt_e re2)
--   | Star re => Star (re_opt_e re)
--   | _ => re
--   end.
--
-- (** We would like to show the equivalence of re's with their
--     "optimized" form.  One direction of this equivalence looks like
--     this (the other is similar).  *)
-- 정규식과 ‘최적화한’ 정규식이 동치임을 보이고 싶다. 동치의 한 방향은 다음과 같고 반대 방향도
-- 비슷하다.
--

private theorem dropEps_sound {s t : List α} {l a b : RegExp α}
    (hl : Matches s l) (ha : Matches s a) (hb : Matches t b) : Matches (s ++ t) (dropEps l a b) := by
  cases l <;> simp only [dropEps] <;> first | exact .app ha hb | (cases hl; simpa using hb)

theorem re_opt_e_match {s : List α} {r : RegExp α} (h : Matches s r) : Matches s (re_opt_e r) := by
  induction h with
  | eps => exact .eps
  | char x => exact .char x
  | app hl _ il ir => exact dropEps_sound hl il ir
  | unionL _ ih => exact .unionL ih
  | unionR _ ih => exact .unionR ih
  | star0 r => exact .star0 _
  | starApp _ _ il ir => exact .starApp il ir

-- Lemma re_opt_e_match : forall T (re: reg_exp T) s,
--   s =~ re -> s =~ re_opt_e re.
-- Proof.
--   intros T re s M.
--   induction M
--     as [| x'
--         | s1 re1 s2 re2 Hmatch1 IH1 Hmatch2 IH2
--         | s1 re1 re2 Hmatch IH | s2 re1 re2 Hmatch IH
--         | re | s1 s2 re Hmatch1 IH1 Hmatch2 IH2].
--   - (* MEmpty *) simpl. apply MEmpty.
--   - (* MChar *) simpl. apply MChar.
--   - (* MApp *) simpl.
--     destruct re1.
--     + apply MApp.
--       * apply IH1.
--       * apply IH2.
--     + inversion Hmatch1. simpl. apply IH2.
--     + apply MApp.
--       * apply IH1.
--       * apply IH2.
--     + apply MApp.
--       * apply IH1.
--       * apply IH2.
--     + apply MApp.
--       * apply IH1.
--       * apply IH2.
--     + apply MApp.
--       * apply IH1.
--       * apply IH2.
--   - (* MUnionL *) simpl. apply MUnionL. apply IH.
--   - (* MUnionR *) simpl. apply MUnionR. apply IH.
--   - (* MStar0 *) simpl. apply MStar0.
--   - (* MStarApp *) simpl. apply MStarApp.
--     * apply IH1.
--     * apply IH2.
-- Qed.
--
-- (** The amount of repetition in that proof is annoying.  And if
--     we wanted to extend the optimization function to handle other,
--     similar, rewriting opportunities, it would start to be a real
--     problem. We can streamline the proof with _tacticals_, which we
--     turn to, next. *)
-- 이 증명에서는 같은 과정을 너무 많이 반복한다. 다른 유사한 변환까지 처리하도록 최적화 함수를
-- 확장하면 반복이 실제 문제가 된다. 다음에 살펴볼 _전술 조합자_로 증명을 간결하게 만들어 보자.
--
-- (* ################################################################# *)
-- (** * Tacticals *)
-- * 전술 조합자
--
-- (** _Tacticals_ are tactics that take other tactics as arguments --
--     "higher-order tactics," if you will.  *)
-- _전술 조합자_는 다른 전술을 인자로 받는 전술이다. 말하자면 ‘고차 전술’이다.
--
-- (* ================================================================= *)
-- (** ** The [try] Tactical *)
-- ** [try] 조합자

/-! `try rfl`은 정의적 등식이면 목표를 끝내고, 실패하면 그 목표를 남긴다. 한 분기에서만 통하는 전술을 여러 분기에 적용할 때 사용한다. -/

--
-- (** If [T] is a tactic, then [try T] is a tactic that is just like [T]
--     except that, if [T] fails, [try T] _successfully_ does nothing at
--     all instead of failing. *)
-- [T]가 전술이라면 [try T]는 대체로 [T]처럼 동작한다. 단, [T]가 실패하면 [try T]는 아무것도 바꾸지
-- 않고 _성공_한다.
--

theorem silly1 (n : Nat) : 1+n = Nat.succ n := by omega

-- Theorem silly1 : forall n, 1 + n = S n.
-- Proof. try reflexivity. (* this just does [reflexivity] *) Qed.
-- 여기서는 [reflexivity]만 실행한다.
--

theorem silly2 {P : Prop} : P → P := id

-- Theorem silly2 : forall (P : Prop), P -> P.
-- Proof.
--   intros P HP.
--   Fail reflexivity.
--   try reflexivity. (* proof state is unchanged *)
-- 증명 상태는 그대로다.
--   apply HP.
-- Qed.
--
-- (** There is no real reason to use [try] in completely manual
--     proofs like these, but it is very useful for doing automated
--     proofs in conjunction with the [;] tactical, which we show
--     next. *)
-- 이렇게 모든 단계를 직접 작성하는 증명에는 [try]를 쓸 이유가 별로 없다. 하지만 자동화할 때는
-- 다음에 소개할 [;] 조합자와 함께 쓰면 유용하다.
--
-- (* ================================================================= *)
-- (** ** The Sequence Tactical [;] (Simple Form) *)
-- ** 순차 조합자 [;]의 기본형

/-! `cases b <;> rfl`은 불리언의 두 생성자를 나눈 다음 각 목표에 `rfl`을 실행한다. Lean의 `<;>`가 여기서 원문의 세미콜론 역할을 한다. -/

--
-- (** In its most common form, the sequence tactical, written with
--     semicolon [;], takes two tactics as arguments.  The compound
--     tactic [T; T'] first performs [T] and then performs [T'] on _each
--     subgoal_ generated by [T]. *)
-- 세미콜론 [;]으로 쓰는 순차 조합자는 보통 전술 두 개를 인자로 받는다. [T; T']는 먼저 [T]를 실행한
-- 뒤 [T]가 만든 _각 하위 목표에_ [T']를 실행한다.
--
-- (** For example, consider the following trivial lemma: *)
-- 예를 들어 다음의 간단한 보조정리를 보자.
--

theorem simple_semi (n : Nat) : ((n+1) == 0) = false := by simp

-- Lemma simple_semi : forall n, (n + 1 =? 0) = false.
-- Proof.
--   intros n.
--   destruct n eqn:E.
--     (* Leaves two subgoals, which are discharged identically...  *)
-- 하위 목표 두 개가 남고, 둘 다 같은 방식으로 해결한다.
--     - (* n=0 *) simpl. reflexivity.
--     - (* n=Sn' *) simpl. reflexivity.
-- Qed.
--
-- (** We can simplify this proof using the [;] tactical: *)
-- [;] 조합자를 사용하면 증명을 다음과 같이 줄일 수 있다.
--

theorem simple_semi' (n : Nat) : ((n+1) == 0) = false := by simp

-- Lemma simple_semi' : forall n, (n + 1 =? 0) = false.
-- Proof.
--   intros n.
--   (* [destruct] the current goal *)
-- 현재 목표에 [destruct]를 적용하고,
--   destruct n;
--   (* then [simpl] each resulting subgoal *)
-- 그 결과로 생긴 각 하위 목표에 [simpl]을 적용한 뒤,
--   simpl;
--   (* and do [reflexivity] on each resulting subgoal *)
-- 남은 각 하위 목표에 [reflexivity]를 적용한다.
--   reflexivity.
-- Qed.
--
-- (** Or even more tersely, [destruct] can do the [intro], and [simpl]
--     can be omitted: *)
-- 더 간결하게 쓰려면 [destruct]가 [intro]까지 맡게 하고 [simpl]은 생략해도 된다.
--

theorem simple_semi'' (n : Nat) : ((n+1) == 0) = false := by simp

-- Lemma simple_semi'' : forall n, (n + 1 =? 0) = false.
-- Proof.
--   destruct n; reflexivity.
-- Qed.
--
-- (** **** Exercise: 3 stars, standard (try_sequence) *)
-- **** 연습문제: 별 3개, 표준 (try_sequence)
--
-- (** Prove the following theorems using [try] and [;]. Like
--     [simple_semi''] above, each proof script should be a sequence [t1;
--     ...; tn.] of tactics, and there should be only one period in
--     between [Proof.] and [Qed.]. Let's call that a "one shot"
--     proof. *)
-- [try]와 [;]를 사용해 다음 정리들을 증명하라. 위의 [simple_semi'']처럼 각 증명 스크립트는 전술의
-- 열 [t1; ...; tn.]으로 작성하고 [Proof.]와 [Qed.] 사이의 마침표는 하나만 사용하라. 이런 증명을
-- ‘한 번에 끝내는’ 증명이라고 하자.
--

theorem andb_eq_orb (b c : Bool) : (b && c) = (b || c) → b = c := by sorry

-- Theorem andb_eq_orb :
--   forall (b c : bool),
--   (andb b c = orb b c) ->
--   b = c.
-- Proof. (* FILL IN HERE *) Admitted.
--

theorem add_assoc (n m p : Nat) : n+(m+p) = n+m+p := by sorry

-- Theorem add_assoc : forall n m p : nat,
--     n + (m + p) = (n + m) + p.
-- Proof. (* FILL IN HERE *) Admitted.
--

def nonzeros : List Nat → List Nat
  | [] => []
  | 0 :: t => nonzeros t
  | (n+1) :: t => (n+1) :: nonzeros t

-- Fixpoint nonzeros (lst : list nat) :=
--   match lst with
--   | [] => []
--   | 0 :: t => nonzeros t
--   | h :: t => h :: nonzeros t
--   end.
--

theorem nonzeros_app (l₁ l₂ : List Nat) : nonzeros (l₁ ++ l₂) = nonzeros l₁ ++ nonzeros l₂ := by sorry

-- Lemma nonzeros_app : forall lst1 lst2 : list nat,
--   nonzeros (lst1 ++ lst2) = (nonzeros lst1) ++ (nonzeros lst2).
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** Using [try] and [;] together, we can improve the proof about
--     regular expression optimization. *)
-- [try]와 [;]를 함께 사용하면 정규식 최적화에 관한 증명도 개선할 수 있다.
--

theorem re_opt_e_match' {s : List α} {r : RegExp α} : Matches s r → Matches s (re_opt_e r) := re_opt_e_match

-- Lemma re_opt_e_match' : forall T (re: reg_exp T) s,
--   s =~ re -> s =~ re_opt_e re.
-- Proof.
--   intros T re s M.
--   induction M
--     as [| x'
--         | s1 re1 s2 re2 Hmatch1 IH1 Hmatch2 IH2
--         | s1 re1 re2 Hmatch IH | s2 re1 re2 Hmatch IH
--         | re | s1 s2 re Hmatch1 IH1 Hmatch2 IH2];
--     (* Do the [simpl] for every case here: *)
-- 여기서 모든 경우에 [simpl]을 적용한다.
--     simpl.
--   - (* MEmpty *) apply MEmpty.
--   - (* MChar *) apply MChar.
--   - (* MApp *)
--     destruct re1;
--     (* Most cases follow by the same formula.  Notice that [apply
--        MApp] gives two subgoals: [try apply IH1] is run on _both_ of
--        them and succeeds on the first but not the second; [apply IH2]
--        is then run on this remaining goal. *)
-- 대부분의 경우는 같은 패턴을 따른다. [apply MApp]는 하위 목표 두 개를 만든다. [try apply IH1]은
-- _양쪽 모두_에 실행되지만 첫 번째에서만 성공한다. 남은 두 번째 목표에는 [apply IH2]가 실행된다.
--     try (apply MApp; try apply IH1; apply IH2).
--     (* The interesting case, on which [try...] does nothing, is when
--        [re1 = EmptyStr]. In this case, we have to appeal to the fact
--        that [re1] matches only the empty string: *)
-- 따로 살펴볼 것은 [re1 = EmptyStr]인 경우다. 이때 [try...]는 아무것도 하지 않으므로 [re1]가 빈
-- 문자열만 인식한다는 사실을 사용해야 한다.
--     inversion Hmatch1. simpl. apply IH2.
--   - (* MUnionL *) apply MUnionL. apply IH.
--   - (* MUnionR *) apply MUnionR. apply IH.
--   - (* MStar0 *) apply MStar0.
--   - (* MStarApp *)  apply MStarApp. apply IH1.  apply IH2.
-- Qed.
--
-- (* ================================================================= *)
-- (** ** The Sequence Tactical [;] (Local Form) *)
-- ** 순차 조합자 [;]의 목표별 적용

/-! 분기마다 다른 전술이 필요하면 `case` 또는 `·`로 분기를 나눈다. 같은 마무리가 필요한 분기들에는 한 줄의 `<;>`를 적용할 수 있다. -/

--
-- (** The sequence tactical [;] also has a more general form than the
--     simple [T; T'] we saw above.  If [T], [T1], ..., [Tn] are tactics,
--     then
-- 순차 조합자 [;]에는 앞에서 본 [T; T']보다 일반적인 형태도 있다. [T], [T1], ..., [Tn]이 전술일 때
-- 다음 표기를 보자.
--
-- [[ T; [T1 | T2 | ... | Tn] ]]
--
--     is a tactic that first performs [T] and then locally performs [T1]
--     on the first subgoal generated by [T], locally performs [T2] on
--     the second subgoal, etc. So [T; T'] is equivalent to locally
--     performing [T'] on all the subgoals:
-- 먼저 [T]를 실행한 뒤, [T]가 만든 첫 번째 하위 목표에는 [T1]을, 두 번째에는 [T2]를 적용하는
-- 식이다. 따라서 [T; T']는 다음처럼 모든 하위 목표에 각각 [T']를 적용하는 것과 같다.
--
--       T; [T' | T' | ... | T']
--
--     For example, the following proof makes it clear which tactics are
--     used to solve the base case vs. the inductive case.
-- 예를 들어 다음 증명에서는 기초 경우와 귀납 경우에 각각 어느 전술을 쓰는지 한눈에 볼 수 있다.
--  *)
--

theorem app_length (a b : List α) : (a ++ b).length = a.length + b.length := by simp

-- Theorem app_length : forall (X : Type) (lst1 lst2 : list X),
--     length (lst1 ++ lst2) = (length lst1) + (length lst2).
-- Proof.
--   intros; induction lst1;
--     [reflexivity | simpl; rewrite IHlst1; reflexivity].
-- Qed.
--
-- (** The identity tactic [idtac] always succeeds without changing the
--     proof state. We can use it to factor out [reflexivity] in the
--     previous proof. *)
-- 항등 전술 [idtac]은 증명 상태를 바꾸지 않고 항상 성공한다. 이를 사용하면 앞선 증명에서 공통으로
-- 쓰는 [reflexivity]를 밖으로 빼낼 수 있다.
--

theorem app_length' (a b : List α) : (a ++ b).length = a.length + b.length := by simp

-- Theorem app_length' : forall (X : Type) (lst1 lst2 : list X),
--     length (lst1 ++ lst2) = (length lst1) + (length lst2).
-- Proof.
--   intros; induction lst1;
--     [idtac | simpl; rewrite IHlst1];
--     reflexivity.
-- Qed.
--
-- (** **** Exercise: 1 star, standard (notry_sequence) *)
-- **** 연습문제: 별 1개, 표준 (notry_sequence)
--
-- (** Prove the following theorem with a one-shot proof, but this
--     time, do not use [try]. *)
-- 다음 정리를 한 번에 끝나는 증명으로 증명하라. 이번에는 [try]를 사용하지 마라.
--

theorem add_assoc' (n m p : Nat) : n+(m+p) = n+m+p := by sorry

-- Theorem add_assoc' : forall n m p : nat,
--     n + (m + p) = (n + m) + p.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** We can use the local form of the sequence tactical to give a
--     slightly neater version of our optimization proof. Two lines
--     change, as shown below with [<===]. *)
-- 순차 조합자를 목표별로 적용하면 최적화 증명을 조금 더 정리할 수 있다. 아래에서 [<===]로 표시한
-- 두 줄이 바뀐다.
--

theorem re_opt_e_match'' {s : List α} {r : RegExp α} : Matches s r → Matches s (re_opt_e r) := re_opt_e_match

-- Lemma re_opt_e_match'' : forall T (re: reg_exp T) s,
--   s =~ re -> s =~ re_opt_e re.
-- Proof.
--   intros T re s M.
--   induction M
--     as [| x'
--         | s1 re1 s2 re2 Hmatch1 IH1 Hmatch2 IH2
--         | s1 re1 re2 Hmatch IH | s2 re1 re2 Hmatch IH
--         | re | s1 s2 re Hmatch1 IH1 Hmatch2 IH2];
--     (* Do the [simpl] for every case here: *)
-- 여기서 모든 경우에 [simpl]을 적용한다.
--     simpl.
--   - (* MEmpty *) apply MEmpty.
--   - (* MChar *) apply MChar.
--   - (* MApp *)
--     destruct re1;
--     try (apply MApp; [apply IH1 | apply IH2]).  (* <=== *)
--     inversion Hmatch1. simpl. apply IH2.
--   - (* MUnionL *) apply MUnionL. apply IH.
--   - (* MUnionR *) apply MUnionR. apply IH.
--   - (* MStar0 *) apply MStar0.
--   - (* MStarApp *)  apply MStarApp; [apply IH1 | apply IH2].  (* <=== *)
-- Qed.
--
-- (** The local form can also be used with a [..] in the middle of the list of
--     tactics:
-- 전술 목록의 중간에 [..]를 넣을 수도 있다.
--
-- [[ T; [T1 .. | Tn] ]]
--
--     That causes [T1] to be applied to the first goal, [Tn] to be applied to the
--     last goal, and [T1] also to be applied to all the goals between the first
--     and last. *)
-- 이때 첫 번째 목표에는 [T1], 마지막 목표에는 [Tn]이 적용된다. 첫 번째와 마지막 사이에 있는 모든
-- 목표에도 [T1]이 적용된다.
--
-- (** Note that there is no bar between [T1] and [..]. The bar can be supplied,
--     though:
-- [T1]과 [..] 사이에는 세로줄이 없다. 다음처럼 세로줄을 넣을 수도 있다.
--
-- [[ T; [T1 | .. | Tn] ]]
--
--     Then no tactic is applied to the goals between the first and the last.
-- 그러면 첫 번째와 마지막 사이에 있는 목표에는 아무 전술도 적용하지 않는다.
--
--     Other tactics can appear in the list before or after the [..], or can be
--     omitted:
-- [..] 앞뒤에 다른 전술을 더 쓰거나 생략할 수도 있다.
--
--     - [T; [T1 | T2 .. | Tn' | Tn]]
--     - [T; [T1 ..]]
--     - [T; [.. | Tn]]
--
--     Of course only one [..] can appear in the list, becuase otherwise it would be
--     ambiguous how many times to repeat the tactic. *)
-- 목록에 [..]는 하나만 올 수 있다. 두 개 이상이면 각 전술을 몇 번 반복해야 할지 모호해진다.
--
-- (** As an example, here is a lemma we proved in [IndProp]: *)
-- [IndProp]에서 증명한 보조정리를 예로 보자.
--

theorem star_app' {s t : List α} {r : RegExp α} :
    Matches s (.star r) → Matches t (.star r) → Matches (s ++ t) (.star r) := star_app

-- Lemma star_app': forall T (s1 s2 : list T) (re : reg_exp T),
--   s1 =~ Star re ->
--   s2 =~ Star re ->
--   s1 ++ s2 =~ Star re.
-- Proof.
--   intros T s1 s2 re H1.
--   remember (Star re) as re' eqn:Eq.
--   induction H1
--     as [|x'|s1 re1 s2' re2 Hmatch1 IH1 Hmatch2 IH2
--         |s1 re1 re2 Hmatch IH|re1 s2' re2 Hmatch IH
--         |re''|s1 s2' re'' Hmatch1 IH1 Hmatch2 IH2].
--   - (* MEmpty *)  discriminate.
--   - (* MChar *)   discriminate.
--   - (* MApp *)    discriminate.
--   - (* MUnionL *) discriminate.
--   - (* MUnionR *) discriminate.
--   - (* MStar0 *)  intros H. apply H.
--   - (* MStarApp *)
--     intros H1. rewrite <- app_assoc.
--     apply MStarApp.
--     + apply Hmatch1.
--     + apply IH2.
--       * apply Eq.
--       * apply H1.
-- Qed.
--
-- (** Using [..], we can shorten it as follows: *)
-- [..]를 사용하면 다음과 같이 줄일 수 있다.
--

theorem star_app'' {s t : List α} {r : RegExp α} :
    Matches s (.star r) → Matches t (.star r) → Matches (s ++ t) (.star r) := star_app

-- Lemma star_app'': forall T (s1 s2 : list T) (re : reg_exp T),
--   s1 =~ Star re ->
--   s2 =~ Star re ->
--   s1 ++ s2 =~ Star re.
-- Proof.
--   intros T s1 s2 re H1.
--   remember (Star re) as re' eqn:Eq.
--   induction H1
--     as [|x'|s1 re1 s2' re2 Hmatch1 IH1 Hmatch2 IH2
--         |s1 re1 re2 Hmatch IH|re1 s2' re2 Hmatch IH
--         |re''|s1 s2' re'' Hmatch1 IH1 Hmatch2 IH2];
--     [discriminate .. | intros H; apply H | idtac]. (* <=== *)
--   (* MStarApp *)
--   intros H1. rewrite <- app_assoc.
--   apply MStarApp.
--   + apply Hmatch1.
--   + apply IH2.
--     * apply Eq.
--     * apply H1.
-- Qed.
--
-- (* ================================================================= *)
-- (** ** The [repeat] Tactical *)
-- ** [repeat] 조합자

/-! `repeat`의 몸체는 성공할 때마다 목표를 줄여야 한다. 매번 성공하는 `try`를 단독으로 반복하면 멈출 조건이 사라진다. -/

--
-- (** The [repeat] tactical takes another tactic and keeps
--     applying this tactic until it fails or stops making progress. Here
--     is an example showing that [10] is in a long list: *)
-- [repeat]는 전술 하나를 받아 그 전술이 실패하거나 더 이상 진전이 없을 때까지 적용한다. 긴
-- 리스트에 [10]이 들어 있음을 보이는 예를 살펴보자.
--

theorem In10 : 10 ∈ ([1,2,3,4,5,6,7,8,9,10] : List Nat) := by decide

-- Theorem In10 : In 10 [1;2;3;4;5;6;7;8;9;10].
-- Proof.
--   repeat (try (left; reflexivity); right).
-- Qed.
--
-- (** The tactic [repeat T] never fails: if the tactic [T] doesn't apply
--     to the original goal, then [repeat] still succeeds without
--     changing the original goal (i.e., it repeats zero times). *)
-- [repeat T]는 실패하지 않는다. 처음부터 목표에 [T]를 적용할 수 없어도 [repeat]는 원래 목표를
-- 그대로 두고 성공한다. 즉, 반복 횟수는 0이 된다.
--

example : 10 ∈ ([1,2,3,4,5,6,7,8,9,10] : List Nat) := by simp

-- Theorem In10' : In 10 [1;2;3;4;5;6;7;8;9;10].
-- Proof.
--   repeat (left; reflexivity).
--   repeat (right; try (left; reflexivity)).
-- Qed.
--
-- (** The tactic [repeat T] also does not have any upper bound on the
--     number of times it applies [T].  If [T] is a tactic that always
--     succeeds, then repeat [T] will loop forever (e.g., [repeat simpl]
--     loops, since [simpl] always succeeds). Evaluation in Rocq's term
--     language, Gallina, is guaranteed to terminate, but tactic
--     evaluation is not. This does not affect Rocq's logical consistency,
--     however, since the job of [repeat] and other tactics is to guide
--     Rocq in constructing proofs. If the construction process diverges,
--     it simply means that we have failed to construct a proof, not that
--     we have constructed an incorrect proof. *)
-- [repeat T]가 [T]를 적용하는 횟수에는 상한도 없다. [T]가 계속 성공하면 [repeat T]가 영원히 반복될
-- 수 있다. 예를 들어 [simpl]은 항상 성공하므로 [repeat simpl]이 끝나지 않을 수 있다. Rocq의 항
-- 언어인 Gallina에서는 평가가 반드시 종료하지만, 전술 실행에는 그런 보장이 없다. 그래도 Rocq의
-- 논리적 일관성에는 영향이 없다. [repeat]를 비롯한 전술은 Rocq가 증명을 구성하도록 안내할 뿐이다.
-- 그 과정이 끝나지 않으면 증명을 얻지 못한 것이지 잘못된 증명을 얻은 것은 아니다.
--
-- (** **** Exercise: 1 star, standard (ev100)
-- **** 연습문제: 별 1개, 표준 (ev100)
--
--     Prove that 100 is even. Your proof script should be quite short. *)
-- 100이 짝수임을 증명하라. 짧은 스크립트로 증명할 수 있다.
--

theorem ev100 : Ev 100 := by sorry

-- Theorem ev100: ev 100.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** An Optimization Exercise  *)
-- ** 최적화 연습문제
-- (** **** Exercise: 4 stars, standard (re_opt) *)
-- **** 연습문제: 별 4개, 표준 (re_opt)
--
-- (** Consider this more powerful version of the regular expression
--     optimizer. *)
-- 다음은 더 많은 변환을 처리하는 정규식 최적화 함수다.
--

private def optApp (l r a b : RegExp α) : RegExp α :=
  match l, r with
  | _, .emptySet => .emptySet
  | .eps, _ => b
  | _, .eps => a
  | _, _ => .app a b

private def optUnion (l r a b : RegExp α) : RegExp α :=
  match l, r with
  | .emptySet, _ => b
  | _, .emptySet => a
  | _, _ => .union a b

private def optStar (r a : RegExp α) : RegExp α :=
  match r with
  | .emptySet | .eps => .eps
  | _ => .star a

def re_opt : RegExp α → RegExp α
  | .app l r => optApp l r (re_opt l) (re_opt r)
  | .union l r => optUnion l r (re_opt l) (re_opt r)
  | .star r => optStar r (re_opt r)
  | .emptySet => .emptySet
  | .eps => .eps
  | .char x => .char x

-- Fixpoint re_opt {T:Type} (re: reg_exp T) : reg_exp T :=
--   match re with
--   | App _ EmptySet => EmptySet
--   | App EmptyStr re2 => re_opt re2
--   | App re1 EmptyStr => re_opt re1
--   | App re1 re2 => App (re_opt re1) (re_opt re2)
--   | Union EmptySet re2 => re_opt re2
--   | Union re1 EmptySet => re_opt re1
--   | Union re1 re2 => Union (re_opt re1) (re_opt re2)
--   | Star EmptySet => EmptyStr
--   | Star EmptyStr => EmptyStr
--   | Star re => Star (re_opt re)
--   | EmptySet => EmptySet
--   | EmptyStr => EmptyStr
--   | Char x => Char x
--   end.
--
-- (* Here is an incredibly tedious manual proof of (one direction of)
--    its correctness: *)
-- 다음은 이 함수의 정확성을 한 방향으로 직접 증명한 것이다. 같은 작업을 상당히 많이 반복한다.
--

private theorem optApp_sound {s t : List α} {l r a b : RegExp α}
    (hl : Matches s l) (hr : Matches t r) (ha : Matches s a) (hb : Matches t b) :
    Matches (s ++ t) (optApp l r a b) := by
  cases l <;> cases r <;> simp only [optApp] <;>
    first | exact Matches.app ha hb | (cases hr <;> simpa using ha) | (cases hl <;> simpa using hb)

private theorem optUnion_left {s : List α} {l a : RegExp α} (r b : RegExp α)
    (hl : Matches s l) (ha : Matches s a) : Matches s (optUnion l r a b) := by
  cases l <;> cases r <;> simp only [optUnion] <;>
    first | exact .unionL ha | exact ha | cases hl

private theorem optUnion_right {s : List α} {r b : RegExp α} (l a : RegExp α)
    (hr : Matches s r) (hb : Matches s b) : Matches s (optUnion l r a b) := by
  cases l <;> cases r <;> simp only [optUnion] <;>
    first | exact .unionR hb | exact hb | cases hr

private theorem optStar_zero (r a : RegExp α) : Matches [] (optStar r a) := by
  cases r <;> first | exact .eps | exact .star0 _

private theorem optStar_step {s t : List α} {r a : RegExp α} (hr : Matches s r)
    (ha : Matches s a) (ht : Matches t (optStar r a)) : Matches (s ++ t) (optStar r a) := by
  cases r <;> simp only [optStar] at ht ⊢ <;>
    first | exact .starApp ha ht | (cases hr <;> simpa using ht)

theorem re_opt_match {s : List α} {r : RegExp α} (h : Matches s r) : Matches s (re_opt r) := by
  induction h with
  | eps => exact .eps
  | char x => exact .char x
  | app hl hr il ir => exact optApp_sound hl hr il ir
  | unionL hl il => exact optUnion_left _ _ hl il
  | unionR hr ir => exact optUnion_right _ _ hr ir
  | star0 r => exact optStar_zero r _
  | starApp hr _ ir it => exact optStar_step hr ir it

-- Lemma re_opt_match : forall T (re: reg_exp T) s,
--   s =~ re -> s =~ re_opt re.
-- Proof.
--   intros T re s M.
--   induction M
--     as [| x'
--         | s1 re1 s2 re2 Hmatch1 IH1 Hmatch2 IH2
--         | s1 re1 re2 Hmatch IH | s2 re1 re2 Hmatch IH
--         | re | s1 s2 re Hmatch1 IH1 Hmatch2 IH2].
--   - (* MEmpty *) simpl. apply MEmpty.
--   - (* MChar *) simpl. apply MChar.
--   - (* MApp *) simpl.
--     destruct re1.
--     + inversion IH1.
--     + inversion IH1. simpl. destruct re2.
--       * apply IH2.
--       * apply IH2.
--       * apply IH2.
--       * apply IH2.
--       * apply IH2.
--       * apply IH2.
--     + destruct re2.
--       * inversion IH2.
--       * inversion IH2. rewrite app_nil_r. apply IH1.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--     + destruct re2.
--       * inversion IH2.
--       * inversion IH2. rewrite app_nil_r.  apply IH1.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--     + destruct re2.
--       * inversion IH2.
--       * inversion IH2. rewrite app_nil_r. apply IH1.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--     + destruct re2.
--       * inversion IH2.
--       * inversion IH2. rewrite app_nil_r. apply IH1.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--   - (* MUnionL *) simpl.
--     destruct re1.
--     + inversion IH.
--     + destruct re2.
--       * apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--     + destruct re2.
--       * apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--     + destruct re2.
--       * apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--     + destruct re2.
--       * apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--     + destruct re2.
--       * apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--   - (* MUnionR *) simpl.
--     destruct re1.
--     + apply IH.
--     + destruct re2.
--       * inversion IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--     + destruct re2.
--       * inversion IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--     + destruct re2.
--       * inversion IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--     + destruct re2.
--       * inversion IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--     + destruct re2.
--       * inversion IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--  - (* MStar0 *) simpl.
--     destruct re.
--     + apply MEmpty.
--     + apply MEmpty.
--     + apply MStar0.
--     + apply MStar0.
--     + apply MStar0.
--     + simpl.
--       destruct re.
--       * apply MStar0.
--       * apply MStar0.
--       * apply MStar0.
--       * apply MStar0.
--       * apply MStar0.
--       * apply MStar0.
--  - (* MStarApp *) simpl.
--    destruct re.
--    + inversion IH1.
--    + inversion IH1. inversion IH2. apply MEmpty.
--    + apply star_app.
--      * apply MStar1. apply IH1.
--      * apply IH2.
--    + apply star_app.
--      * apply MStar1.  apply IH1.
--      * apply IH2.
--    + apply star_app.
--      * apply MStar1.  apply IH1.
--      * apply IH2.
--    + apply star_app.
--      * apply MStar1.  apply IH1.
--      * apply IH2.
-- Qed.
--
-- (* Use the tacticals described so far to shorten the proof. The proof
--    above is about 200 lines. Reduce it to 50 or fewer lines of similar
--    density. Solve each of the seven top-level bullets with a one-shot
--    proof.
-- 지금까지 배운 전술 조합자로 증명을 줄여 보라. 위 증명은 약 200줄이다. 한 줄에 담는 내용의 양을
-- 비슷하게 유지하면서 50줄 이하로 줄여라. 최상위 항목 일곱 개를 각각 한 번에 끝나는 증명으로
-- 해결하라.
--
--    Hint: use a bottom-up approach. First copy-paste the entire proof
--    below. Then automate the innermost bullets first, proceeding
--    outwards. Frequently double-check that the entire proof still
--    compiles. If it doesn't, undo the most recent changes you made
--    until you get back to a compiling proof. *)
-- 힌트: 안쪽부터 작업하라. 먼저 증명 전체를 아래에 복사한 다음 가장 안쪽 항목부터 자동화하고
-- 바깥으로 나아가라. 증명 전체가 여전히 컴파일되는지 자주 확인하라. 컴파일에 실패하면 다시
-- 컴파일되는 지점까지 최근 변경을 되돌려라.
--

theorem re_opt_match' {s : List α} {r : RegExp α} : Matches s r → Matches s (re_opt r) := by sorry

-- Lemma re_opt_match' : forall T (re: reg_exp T) s,
--   s =~ re -> s =~ re_opt re.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
def manual_grade_for_re_opt : Option (Nat × String) := none

-- Definition manual_grade_for_re_opt : option (nat*string) := None.
--
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Tactics that Make Mentioning Names Unnecessary *)
-- * 가설 이름을 직접 쓰지 않아도 되는 전술
--
-- (** So far we have been dependent on knowing the names of
--     hypotheses.  For example, to prove the following simple theorem,
--     we hardcode the name [HP]: *)
-- 지금까지는 가설의 이름을 알아야 했다. 예를 들어 다음의 간단한 정리를 증명할 때는 [HP]라는 이름을
-- 스크립트에 직접 쓴다.
--

theorem hyp_name {P : Prop} : P → P := by intro h; assumption

-- Theorem hyp_name : forall (P : Prop), P -> P.
-- Proof.
--   intros P HP. apply HP.
-- Qed.
--
-- (** We took the trouble to invent a name for [HP], then we had
--     to remember that name. If we later change the name in one place,
--     we have to change it everywhere. Likewise, if we were to add new
--     arguments to the theorem, we would have to adjust the [intros]
--     list. That makes it challenging to maintain large proofs. So, Rocq
--     provides several tactics that make it possible to write proof
--     scripts that do not hardcode names. *)
-- [HP]라는 이름을 지어 주고 그 이름을 기억해야 했다. 나중에 이름을 바꾸려면 쓰인 곳을 모두 고쳐야
-- 한다. 정리에 인자를 추가할 때도 [intros]의 목록을 손봐야 한다. 증명이 커지면 이런 작업 때문에
-- 유지보수가 어렵다. 그래서 Rocq는 가설 이름을 직접 쓰지 않고 스크립트를 작성할 수 있는 전술을
-- 제공한다.
--
-- (* ================================================================= *)
-- (** ** The [assumption] tactic *)
-- ** [assumption] 전술
--
-- (** The [assumption] tactic is useful to streamline the proof
--     above. It looks through the hypotheses and, if it finds the goal
--     as one them, it uses that to finish the proof. *)
-- [assumption]을 사용하면 앞의 증명이 간결해진다. 이 전술은 가설 중에 목표와 같은 것이 있으면 그
-- 가설로 증명을 끝낸다.
--

theorem no_hyp_name {P : Prop} : P → P := by intro h; assumption

-- Theorem no_hyp_name : forall (P : Prop), P -> P.
-- Proof.
--   intros. assumption.
-- Qed.
--
-- (** Some might argue to the contrary that hypothesis names
--     improve self-documention of proof scripts. Maybe they do,
--     sometimes. But in the case of the two proofs above, the first
--     mentions unnecessary detail, whereas the second could be
--     paraphrased simply as "the conclusion follows from the
--     assumptions."
-- 가설에 이름을 붙이면 스크립트 자체만으로도 증명을 이해하기 쉽다는 의견도 있다. 경우에 따라서는
-- 맞는 말이다. 하지만 위의 두 증명을 비교하면 첫 번째는 불필요한 세부 사항까지 적은 반면, 두
-- 번째는 ‘가정으로부터 결론이 바로 따른다’는 한마디로 읽을 수 있다.
--
--     Anyway, unlike informal (good) mathematical proofs, Rocq proof
--     scripts are generally not that illuminating to readers. Worries
--     about rich, self-documenting names for hypotheses might be
--     misplaced. *)
-- 어쨌든 Rocq 증명 스크립트는 잘 쓴 비형식적 수학 증명처럼 독자에게 통찰을 주는 경우가 많지 않다.
-- 가설 이름 하나하나에 설명을 담는 데 너무 신경 쓸 필요는 없을지도 모른다.
--
-- (* ================================================================= *)
-- (** ** The [contradiction] tactic *)
-- ** [contradiction] 전술
--
-- (** The [contradiction] tactic handles some ad hoc situations where a
--     hypothesis contains [False], or two hypotheses derive [False]. *)
-- [contradiction]은 가설에 [False]가 있거나 두 가설에서 [False]를 이끌어낼 수 있는 몇 가지 경우를
-- 처리한다.
--

theorem false_assumed : False → 0 = 1 := False.elim

-- Theorem false_assumed : False -> 0 = 1.
-- Proof.
--   intros H. destruct H.
-- Qed.
--

theorem false_assumed' : False → 0 = 1 := False.elim

-- Theorem false_assumed' : False -> 0 = 1.
-- Proof.
--   intros. contradiction.
-- Qed.
--

theorem contras {P : Prop} : P → ¬P → 0 = 1 := fun p h => (h p).elim

-- Theorem contras : forall (P : Prop), P -> ~P -> 0 = 1.
-- Proof.
--   intros P HP HNP. exfalso. apply HNP. apply HP.
-- Qed.
--

theorem contras' {P : Prop} : P → ¬P → 0 = 1 := fun p h => (h p).elim

-- Theorem contras' : forall (P : Prop), P -> ~P -> 0 = 1.
-- Proof.
--   intros. contradiction.
-- Qed.
--
-- (* ================================================================= *)
-- (** ** The [subst] tactic *)
-- ** [subst] 전술
--
-- (** The [subst] tactic substitutes away an identifier, replacing
--     it everywhere and eliminating it from the context. That helps
--     us to avoid naming hypotheses in [rewrite]s. *)
-- [subst]는 식별자를 모든 곳에서 다른 식으로 치환한 뒤 문맥에서 없앤다. 덕분에 [rewrite]에 가설
-- 이름을 적지 않아도 된다.
--

theorem many_eq (n m o p : Nat) : n = m → o = p → [n,o] = [m,p] := by grind

-- Theorem many_eq : forall (n m o p : nat),
--   n = m ->
--   o = p ->
--   [n; o] = [m; p].
-- Proof.
--   intros n m o p Hnm Hop. rewrite Hnm. rewrite Hop. reflexivity.
-- Qed.
--

theorem many_eq' (n m o p : Nat) : n = m → o = p → [n,o] = [m,p] := by grind

-- Theorem many_eq' : forall (n m o p : nat),
--   n = m ->
--   o = p ->
--   [n; o] = [m; p].
-- Proof.
--   intros. subst. reflexivity.
-- Qed.
--
-- (** Actually there are two forms of this tactic.
-- 이 전술에는 두 가지 형태가 있다.
--
--      - [subst x] finds an assumption [x = e] or [e = x] in the
--        context, replaces [x] with [e] throughout the context and
--        current goal, and removes the assumption from the context.
-- - [subst x]는 문맥에서 [x = e]나 [e = x] 형태의 가정을 찾은 뒤, 문맥 전체와 현재 목표에서 [x]를
-- [e]로 바꾸고 그 가정을 제거한다.
--
--      - [subst] substitutes away _all_ assumptions of the form [x = e]
--        or [e = x]. *)
-- - [subst]는 [x = e]나 [e = x] 형태의 가정을 _모두_ 치환해 없앤다.
--
-- (* ================================================================= *)
-- (** ** The [constructor] tactic *)
-- ** [constructor] 전술
--
-- (** The [constructor] tactic tries to find a constructor [c] (from the
--     appropriate [Inductive] definition in the current environment)
--     that can be applied to solve the current goal. *)
-- [constructor]는 현재 환경의 알맞은 [Inductive] 정의에서 목표에 적용할 수 있는 생성자 [c]를
-- 찾는다.
--
#check Ev.zero

-- Check ev_0 : ev 0.
#check @Ev.step

-- Check ev_SS : forall n : nat, ev n -> ev (S (S n)).
--

example (n : Nat) : Ev (n+n) := by
  induction n with
  | zero => exact .zero
  | succ n ih => simpa only [Nat.succ_add, Nat.add_succ] using Ev.step ih

-- Example constructor_example: forall (n:nat),
--     ev (n + n).
-- Proof.
--   induction n; simpl.
--   - constructor. (* applies ev_0 *)
-- ev_0을 적용한다.
--   - rewrite add_comm. simpl. constructor. (* applies ev_SS *)
-- ev_SS를 적용한다.
--     assumption.
-- Qed.
--
-- (** Warning: if more than one constructor can apply,
--     [constructor] picks the first one, in the order in which they were
--     defined in the [Inductive] definition. That might not be the one
--     you want. *)
-- 여러 생성자를 적용할 수 있으면 [constructor]는 [Inductive] 정의에 먼저 나온 생성자를 선택한다.
-- 그것이 원하는 생성자와 다를 수 있다.
--
-- (* ################################################################# *)
-- (** * Automatic Solvers *)
-- * 자동 해결기
--
-- (** Rocq has several special-purpose tactics that can solve
--     certain kinds of goals in a completely automated way. These
--     tactics are based on sophisticated algorithms developed for
--     verification in specific mathematical or logical domains.
-- Rocq에는 특정 종류의 목표를 완전히 자동으로 해결하는 전용 전술이 여럿 있다. 각각 특정한 수학
-- 또는 논리 분야의 검증을 위해 개발한 알고리즘을 사용한다.
--
--     Some automatic solvers are _decision procedures_, which are
--     algorithms that always terminate, and always give a correct
--     answer. Here, that means that they always find a correct proof, or
--     correctly determine that the goal is invalid.  Other automatic
--     solvers are _incomplete_: they might fail to find a proof of a
--     valid goal. *)
-- 일부 자동 해결기는 _결정 절차_다. 결정 절차는 반드시 종료하고 항상 올바른 답을 낸다. 여기서는
-- 올바른 증명을 찾거나 목표가 타당하지 않다는 것을 정확히 판정한다는 뜻이다. 반면 _불완전한_ 자동
-- 해결기는 목표가 타당해도 증명을 찾지 못할 수 있다.
--
-- (* ================================================================= *)
-- (** ** Linear Integer Arithmetic: The [lia] Tactic *)
-- ** 선형 정수 산술과 [lia] 전술

/-! 자연수와 정수의 선형 부등식에는 `omega`를 쓴다. 변수끼리의 곱이나 거듭제곱이 관건이면 `Nat.mul_comm`, `Nat.pow_succ`처럼 해당 연산의 정리를 먼저 적용한다. -/

--
-- (** The [lia] tactic implements a decision procedure for integer
--     linear arithmetic, a subset of propositional logic and arithmetic.
--     As input it accepts goals constructed as follows:
-- [lia]는 명제논리와 산술의 일부인 선형 정수 산술의 결정 절차를 구현한다. 입력으로는 다음 요소를
-- 조합한 목표를 받는다.
--
--       - variables and constants of type [nat], [Z], and other integer
--         types;
--
--       - arithmetic operators [+], [-], [*], and [^];
--
--       - equality [=] and ordering [<], [>], [<=], [>=]; and
-- - 등호 [=]와 순서 관계 [<], [>], [<=], [>=]
--
--       - the logical connectives [/\], [\/], [~], [->], and [<->]; and
--         constants [True] and [False].
-- - 논리 연결자 [/\], [\/], [~], [->], [<->]와 상수 [True], [False]
--
--     _Linear_ goals involve (in)equalities over expressions of the form
--     [c1 * x1 + ... + cn * xn], where [ci] are constants and [xi] are
--     variables.
-- _선형_ 목표는 [c1 * x1 + ... + cn * xn] 형태의 식 사이에 성립하는 등식이나 부등식을 다룬다.
-- 여기서 [ci]는 상수이고 [xi]는 변수다.
--
--     - For linear goals, [lia] will either solve the goal or fail,
--       meaning that the goal is actually invalid.
-- - 선형 목표에서는 [lia]가 목표를 해결하거나 실패한다. 실패하면 실제로 그 목표가 타당하지 않다는
-- 뜻이다.
--
--     - For non-linear goals, [lia] will also either solve the goal or
--       fail. But in this case, the failure does not necessarily mean
--       that the goal is invalid -- it might just be beyond [lia]'s
--       reach to prove because of non-linearity.
-- - 비선형 목표에서도 [lia]는 목표를 해결하거나 실패한다. 다만 이 경우 실패했다고 해서 목표가
-- 타당하지 않은 것은 아니다. 비선형성 때문에 [lia]가 증명할 수 있는 범위를 벗어났을 수도 있다.
--
--     Also, [lia] will do [intros] as necessary. *)
-- [lia]는 필요에 따라 [intros]도 수행한다.
--
-- From Stdlib Require Import Lia.
--

theorem lia_succeed1 (n : Nat) : n > 0 → n*2 > n := by omega

-- Theorem lia_succeed1 : forall (n : nat),
--   n > 0 -> n * 2 > n.
-- Proof. lia. Qed.
--

theorem lia_succeed2 (n m : Nat) : n*m = m*n := Nat.mul_comm _ _

-- Theorem lia_succeed2 : forall (n m : nat),
--     n * m = m * n.
-- Proof.
--   lia. (* solvable though non-linear *)
-- 비선형이지만 해결할 수 있다.
-- Qed.
--
-- 반례가 있는 산술 목표에는 증명을 만들 수 없다.
#check_failure (show (0 : Nat) = 1 from by omega)
example : (0 : Nat) ≠ 1 := by
  fail_if_success have : (0 : Nat) = 1 := by omega
  decide

-- Theorem lia_fail1 : 0 = 1.
-- Proof.
--   Fail lia. (* goal is invalid *)
-- 목표가 타당하지 않다.
-- Abort.
--
-- 거듭제곱의 재귀식을 먼저 펼쳐 선형 산술의 범위를 벗어나는 부분을 처리한다.
theorem lia_fail2 (n : Nat) (hn : n ≥ 1) : 2^n = 2 * 2^(n-1) := by
  cases n with
  | zero => omega
  | succ k => simp [Nat.pow_succ, Nat.mul_comm]

-- Theorem lia_fail2 : forall (n : nat),
--     n >= 1 -> 2 ^ n = 2 * 2 ^ (n - 1).
-- Proof.
--   Fail lia. (*goal is non-linear, valid, but unsolvable by lia *)
-- 타당한 비선형 목표지만 lia로는 해결할 수 없다.
-- Abort.
--
-- (** There are other tactics that can solve arithmetic goals.  The
--     [ring] and [field] tactics, for example, can solve equations over
--     the algebraic structures of _rings_ and _fields_, from which the
--     tactics get their names. These tactics do not do [intros]. *)
-- 산술 목표를 해결하는 다른 전술도 있다. 예를 들어 [ring]과 [field]는 각각 이름의 유래인 대수 구조
-- _환_과 _체_의 방정식을 풀 수 있다. 이 전술들은 [intros]를 수행하지 않는다.
--
-- From Stdlib Require Import Ring.
--

theorem mult_comm (n m : Nat) : n*m = m*n := by grind

-- Theorem mult_comm : forall (n m : nat),
--     n * m = m * n.
-- Proof.
--   intros n m. ring.
-- Qed.
--
-- (* ================================================================= *)
-- (** ** Equalities: The [congruence] Tactic *)
-- ** 등식과 [congruence] 전술
--
-- (** The [lia] tactic makes use of facts about addition and
--     multiplication to prove equalities. A more basic way of treating
--     such formulas is to regard every function appearing in them as
--     a black box: nothing is known about the function's behavior.
--     Based on the properties of equality itself, it is still possible
--     to prove some formulas. For example, [y = f x -> g y = g (f x)],
--     even if we know nothing about [f] or [g]:
-- [lia]는 덧셈과 곱셈의 성질을 이용해 등식을 증명한다. 더 기초적인 접근법은 식에 나타나는 모든
-- 함수를 동작을 알 수 없는 블랙박스로 보는 것이다. 그래도 등호 자체의 성질만으로 증명할 수 있는
-- 식이 있다. 예를 들어 [f]와 [g]에 대해 아무것도 몰라도 [y = f x -> g y = g (f x)]가 성립한다.
--  *)
--

theorem eq_example1 (f : α → β) (g : β → γ) (x : α) (y : β) (h : y = f x) : g y = g (f x) :=
  congrArg g h

-- Theorem eq_example1 :
--   forall (A B C : Type) (f : A -> B) (g : B -> C) (x : A) (y : B),
--     y = f x -> g y = g (f x).
-- Proof.
--   intros. rewrite H. reflexivity.
-- Qed.
--
-- (** The essential properties of equality are that it is:
-- 등호의 핵심 성질은 다음과 같다.
--
--     - reflexive
-- - 반사성
--
--     - symmetric
-- - 대칭성
--
--     - transitive
-- - 추이성
--
--     - a _congruence_: it respects function and predicate
--       application. *)
-- - _합동성_. 같은 값은 함수나 술어에 대입해도 같다.
--
-- (** It is that congruence property that we're using when we
--     [rewrite] in the proof above: if [a = b] then [f a = f b].  (The
--     [ProofObjects] chapter explores this idea further under the
--     name "Leibniz equality".) *)
-- 위 증명에서 [rewrite]가 이용한 것이 바로 합동성이다. [a = b]이면 [f a = f b]이다. [ProofObjects]
-- 장에서는 이 생각을 ‘라이프니츠 등식’이라는 이름으로 더 자세히 다룬다.
--
-- (** The [congruence] tactic is a decision procedure for equality with
--     uninterpreted functions and other symbols.  *)
-- [congruence] 전술은 해석을 부여하지 않은 함수와 다른 기호가 들어 있는 등식에 대한 결정 절차다.
--

theorem eq_example1' (f : α → β) (g : β → γ) (x : α) (y : β) : y = f x → g y = g (f x) := by grind

-- Theorem eq_example1' :
--   forall (A B C : Type) (f : A -> B) (g : B -> C) (x : A) (y : B),
--     y = f x -> g y = g (f x).
-- Proof.
--   congruence.
-- Qed.
--
-- (** The [congruence] tactic is able to work with constructors,
--     even taking advantage of their injectivity and distinctness. *)
-- [congruence]는 생성자도 처리할 수 있다. 각 생성자가 단사라는 점과 서로 다른 생성자가 구별된다는
-- 점도 이용한다.
--

theorem eq_example2 (n m o p : Nat) : n = m → o = p → (n,o) = (m,p) := by grind

-- Theorem eq_example2 : forall (n m o p : nat),
--     n = m ->
--     o = p ->
--     (n, o) = (m, p).
-- Proof.
--   congruence.
-- Qed.
--

theorem eq_example3 (h : α) (t : List α) : [] ≠ h :: t := by simp

-- Theorem eq_example3 : forall (X : Type) (h : X) (t : list X),
--     [] <> h :: t.
-- Proof.
--   congruence.
-- Qed.
--
-- (* ================================================================= *)
-- (** ** Propositions: The [intuition] Tactic *)
-- ** 명제와 [intuition] 전술

/-! `constructor`로 논리곱을 나누고 `cases`로 논리합의 경우를 처리한다. 이중 부정에서 원래 명제를 얻으려면 이 장의 `intuition_simplify1`처럼 고전 논리 원리를 따로 사용한다. -/

--
-- (** A _tautology_ is a logical formula that is always
--     provable. A formula is _propositional_ if it does not use
--     quantifiers -- or at least, if quantifiers do not have to be
--     instantiated to carry out the proof. The [intuition] tactic
--     implements a decision procedure for propositional tautologies in
--     Rocq's constructive (that is, intuitionistic) logic. Even if a goal
--     is not a propositional tautology, [intuition] will still attempt
--     to reduce it to simpler subgoals. *)
-- _항진식_은 항상 증명할 수 있는 논리식이다. 한정자가 없거나, 적어도 증명 과정에서 한정된 변수에
-- 값을 대입할 필요가 없는 식을 여기서 _명제논리식_이라고 한다. [intuition]은 Rocq의 구성적 논리,
-- 즉 직관주의 논리에서 명제논리 항진식을 판정하는 결정 절차다. 목표가 항진식이 아니더라도 더
-- 단순한 하위 목표로 줄이려고 시도한다.
--

theorem intuition_succeed1 {P : Prop} : P → P := by intro h; assumption

-- Theorem intuition_succeed1 : forall (P : Prop),
--     P -> P.
-- Proof. intuition. Qed.
--

theorem intuition_succeed2 {P Q : Prop} (h : ¬ (P ∨ Q)) : ¬P ∧ ¬Q :=
  ⟨fun hp => h (.inl hp), fun hq => h (.inr hq)⟩

-- Theorem intuition_succeed2 : forall (P Q : Prop),
--     ~ (P \/ Q) -> ~P /\ ~Q.
-- Proof. intuition. Qed.
--
-- 이중 부정 제거에 필요한 고전 논리 원리를 명시한다.
theorem intuition_simplify1 (P : Prop) : ¬¬P → P := Classical.byContradiction

-- Theorem intuition_simplify1 : forall (P : Prop),
--     ~~P -> P.
-- Proof.
--   intuition. (* not a constructively valid formula *)
-- 구성적으로 타당한 식이 아니다.
-- Abort.
--

theorem intuition_simplify2 (x y : Nat) (P Q : Nat → Prop) : x = y ∧ (P x → Q x) ∧ P x → Q y := by grind

-- Theorem intuition_simplify2 : forall (x y : nat) (P Q : nat -> Prop),
--   x = y /\ (P x -> Q x) /\ P x -> Q y.
-- Proof.
--   Fail congruence. (* the propositions stump it *)
-- 명제 부분 때문에 해결하지 못한다.
--   intuition. (* the [=] stumps it, but it simplifies the propositions *)
-- [=] 때문에 해결하지 못하지만 명제 부분은 단순화한다.
--   congruence.
-- Qed.
--
-- (** In the previous example, neither [congruence] nor
--     [intuition] alone can solve the goal. But after [intuition]
--     simplifies the propositions involved in the goal, [congruence] can
--     succeed. For situations like this, [intuition] takes an optional
--     argument, which is a tactic to apply to all the unsolved goals
--     that [intuition] generated. Using that we can offer a shorter
--     proof: *)
-- 앞의 예에서는 [congruence]와 [intuition] 중 어느 하나만으로는 목표를 해결할 수 없다. 하지만 먼저
-- [intuition]으로 목표에 있는 명제들을 단순화하면 [congruence]가 성공한다. 이럴 때 [intuition]에는
-- 선택적으로 전술을 인자로 줄 수 있다. [intuition]이 해결하지 못한 모든 하위 목표에 그 전술을
-- 적용하므로 다음처럼 더 짧게 증명할 수 있다.
--

theorem intuition_simplify2' (x y : Nat) (P Q : Nat → Prop) : x = y ∧ (P x → Q x) ∧ P x → Q y := by grind

-- Theorem intuition_simplify2' : forall (x y : nat) (P Q : nat -> Prop),
--   x = y /\ (P x -> Q x) /\ P x -> Q y.
-- Proof.
--   intuition congruence.
-- Qed.
--
-- (* ================================================================= *)
-- (** ** Exercises with Automatic Solvers *)
-- ** 자동 해결기 연습문제
--
-- (** **** Exercise: 2 stars, standard (automatic_solvers)
-- **** 연습문제: 별 2개, 표준 (automatic_solvers)
--
--     The exercises below are gleaned from previous chapters, where they
--     were proved with (relatively) long proof scripts. Each should now
--     be provable with just a single invocation of an automatic
--     solver. *)
-- 다음 문제들은 앞 장에서 비교적 긴 스크립트로 증명한 것들이다. 이제는 각 문제를 자동 해결기 한
-- 번으로 증명할 수 있다.
--

theorem plus_id_exercise_from_basics (n m o : Nat) : n = m → m = o → n+m = m+o := by sorry

-- Theorem plus_id_exercise_from_basics : forall n m o : nat,
--   n = m -> m = o -> n + m = m + o.
-- Proof. (* FILL IN HERE *) Admitted.
--

theorem add_assoc_from_induction (n m p : Nat) : n+(m+p) = n+m+p := by sorry

-- Theorem add_assoc_from_induction : forall n m p : nat,
--     n + (m + p) = (n + m) + p.
-- Proof. (* FILL IN HERE *) Admitted.
--

theorem S_injective_from_tactics (n m : Nat) : Nat.succ n = Nat.succ m → n = m := by sorry

-- Theorem S_injective_from_tactics : forall (n m : nat),
--   S n = S m ->
--   n = m.
-- Proof. (* FILL IN HERE *) Admitted.
--

theorem or_distributes_over_and_from_logic {P Q R : Prop} : P ∨ (Q ∧ R) ↔ (P ∨ Q) ∧ (P ∨ R) := by sorry

-- Theorem or_distributes_over_and_from_logic : forall P Q R : Prop,
--     P \/ (Q /\ R) <-> (P \/ Q) /\ (P \/ R).
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Search Tactics *)
-- * 탐색 전술
--
-- (** The automated solvers we just discussed are capable of finding
--     proofs in specific domains. Some of them might pay attention to
--     local hypotheses, but overall they don't make use of any custom
--     lemmas we've proved, or that are provided by libraries that we
--     load.
-- 방금 살펴본 자동 해결기는 특정 분야에서 증명을 찾는다. 일부는 지역 가설을 참고하지만, 대체로
-- 직접 증명한 보조정리나 불러온 라이브러리가 제공하는 보조정리를 이용하지는 않는다.
--
--     Another kind of automation that Rocq provides does just that: the
--     [auto] tactic and its variants search for proofs that can be
--     assembled out of hypotheses and lemmas. *)
-- Rocq에는 바로 그런 보조정리를 이용하는 자동화도 있다. [auto]와 그 변형은 가설과 보조정리를
-- 조합해 만들 수 있는 증명을 탐색한다.
--
-- (* ================================================================= *)
-- (** ** The [auto] Tactic *)
-- ** [auto] 전술
--
-- (** Until this chapter, our proof scripts mostly applied relevant
--     hypotheses or lemmas by name, and one at a time. *)
-- 이전 장까지는 대부분 필요한 가설이나 보조정리의 이름을 지정해 한 번에 하나씩 적용했다.
--

theorem auto_example_1 {P Q R : Prop} (pq : P → Q) (qr : Q → R) (p : P) : R := qr (pq p)

-- Example auto_example_1 : forall (P Q R: Prop),
--   (P -> Q) -> (Q -> R) -> P -> R.
-- Proof.
--   intros P Q R H1 H2 H3.
--   apply H2. apply H1. apply H3.
-- Qed.
--
-- (** The [auto] tactic frees us from this drudgery by _searching_ for a
--     sequence of applications that will prove the goal: *)
-- [auto]는 어떤 순서로 적용하면 목표를 증명할 수 있을지 _탐색_해 이 수고를 덜어 준다.
--

theorem auto_example_1' {P Q R : Prop} : (P → Q) → (Q → R) → P → R := by grind

-- Example auto_example_1' : forall (P Q R: Prop),
--   (P -> Q) -> (Q -> R) -> P -> R.
-- Proof.
--   auto.
-- Qed.
--
-- (** The [auto] tactic solves goals that are solvable by any combination of
-- [auto]는 다음 두 전술을 조합해서 해결할 수 있는 목표를 다룬다.
--      - [intros] and
-- - [intros]와
--      - [apply] (of hypotheses from the local context, by default). *)
-- - [apply]. 기본적으로 지역 문맥의 가설에 적용한다.
--
-- (** Using [auto] is always "safe" in the sense that it will
--     never fail and will never change the proof state: either it
--     completely solves the current goal, or it does nothing. *)
-- [auto]는 실패하지 않고 목표를 불완전한 상태로 바꾸어 놓지도 않는다는 점에서 항상 ‘안전하다’.
-- 현재 목표를 완전히 해결하거나 그대로 둔다.
--
-- (** Here is a more interesting example showing [auto]'s power: *)
-- [auto]가 어떤 일을 할 수 있는지 조금 더 흥미로운 예로 살펴보자.
--

theorem auto_example_2 {P Q R S T U : Prop} :
    (P → Q) → (P → R) → (T → R) → (S → T → U) → ((P → Q) → P → S) → T → P → U :=
  fun pq _ _ stu ps t p => stu (ps pq p) t

-- Example auto_example_2 : forall P Q R S T U : Prop,
--   (P -> Q) ->
--   (P -> R) ->
--   (T -> R) ->
--   (S -> T -> U) ->
--   ((P -> Q) -> (P -> S)) ->
--   T ->
--   P ->
--   U.
-- Proof. auto. Qed.
--
-- (** Proof search could, in principle, take an arbitrarily long time,
--     so there are limits to how far [auto] will search by default. *)
-- 원칙적으로 증명 탐색에는 얼마든지 오랜 시간이 걸릴 수 있으므로, [auto]는 기본적으로 탐색 깊이에
-- 한도를 둔다.
--

theorem auto_example_3 {P Q R S T U : Prop} :
    (P → Q) → (Q → R) → (R → S) → (S → T) → (T → U) → P → U :=
  fun pq qr rs st tu p => tu (st (rs (qr (pq p))))

-- Example auto_example_3 : forall (P Q R S T U: Prop),
--   (P -> Q) ->
--   (Q -> R) ->
--   (R -> S) ->
--   (S -> T) ->
--   (T -> U) ->
--   P ->
--   U.
-- Proof.
--   (* When it cannot solve the goal, [auto] does nothing *)
-- 목표를 해결할 수 없으면 [auto]는 아무것도 바꾸지 않는다.
--   auto.
--   (* Optional argument says how deep to search (default is 5) *)
-- 선택 인자로 탐색 깊이를 지정한다. 기본값은 5다.
--   auto 6.
-- Qed.
--
-- (** The [auto] tactic considers the hypotheses in the current context
--     together with a _hint database_ of other lemmas and constructors.
--     Some common facts about equality and logical operators are
--     installed in the hint database by default. *)
-- [auto]는 현재 문맥의 가설과 더불어 다른 보조정리와 생성자를 모은 _힌트 데이터베이스_를 살펴본다.
-- 등식과 논리 연산자의 자주 쓰이는 성질 일부가 여기에 기본으로 등록되어 있다.
--

theorem auto_example_4 {P Q R : Prop} (q : Q) (qr : Q → R) : P ∨ (Q ∧ R) := .inr ⟨q, qr q⟩

-- Example auto_example_4 : forall P Q R : Prop,
--   Q ->
--   (Q -> R) ->
--   P \/ (Q /\ R).
-- Proof. auto. Qed.
--
-- (** If we want to see which facts [auto] is using, we can use
--     [info_auto] instead. *)
-- [auto]가 어떤 사실을 사용하는지 보고 싶으면 [info_auto]를 사용하자.
--

example : 2 = 2 := by decide

-- Example auto_example_5 : 2 = 2.
-- Proof.
--   (* [auto] subsumes [reflexivity] because [eq_refl] is in the hint
--      database. *)
-- [eq_refl]이 힌트 데이터베이스에 있으므로 [auto]는 [reflexivity]가 하는 일도 할 수 있다.
--   info_auto.
-- Qed.
--
-- (** We can extend the hint database with theorem [t] just for the
--     purposes of one application of [auto] by writing [auto using
--     t]. *)
-- [auto using t]라고 쓰면 그 [auto] 호출에 한해서 정리 [t]를 힌트 데이터베이스에 추가할 수 있다.
--

theorem le_antisym (n m : Nat) (h : n ≤ m ∧ m ≤ n) : n = m := Nat.le_antisymm h.1 h.2

-- Lemma le_antisym : forall n m: nat, (n <= m /\ m <= n) -> n = m.
-- Proof. intros. lia. Qed.
--

theorem auto_example_6 (n m p : Nat) (h : n ≤ p → n ≤ m ∧ m ≤ n) (k : n ≤ p) : n = m := le_antisym _ _ (h k)

-- Example auto_example_6 : forall n m p : nat,
--   (n <= p -> (n <= m /\ m <= n)) ->
--   n <= p ->
--   n = m.
-- Proof.
--   auto using le_antisym.
-- Qed.
--
-- (** Of course, in any given development there will probably be
--     some specific constructors and lemmas that are used very often in
--     proofs.  We can add these to a hint database named [db] by writing
-- 한 주제를 형식화하다 보면 증명에서 자주 쓰는 생성자나 보조정리가 생긴다. 이를 [db]라는 힌트
-- 데이터베이스에 추가하려면 먼저 다음 명령을 쓴다.
--
--       Create HintDb db.
--
--     to create the database, then
-- 이 명령으로 데이터베이스를 만든 뒤 다음과 같이 쓴다.
--
--       Hint Resolve T : db.
--
--     to add [T] to the database, where [T] is a top-level theorem or a
--     constructor of an inductively defined proposition (i.e., anything
--     whose type is an implication). We tell [auto] to use that database
--     by writing [auto with db]. Technically creation of the database
--     is optional; Rocq will create it automatically the first time
--     we use [Hint]. *)
-- 그러면 [T]가 데이터베이스에 추가된다. [T]에는 최상위 정리나 귀납적으로 정의한 명제의 생성자, 즉
-- 타입이 함의인 것을 쓸 수 있다. [auto with db]로 [auto]에 이 데이터베이스를 사용하라고 지정한다.
-- 엄밀히 말하면 데이터베이스 생성 명령은 생략해도 된다. 처음 [Hint]를 사용하면 Rocq가 자동으로
-- 생성한다.
--
-- Create HintDb le_db.
-- Hint Resolve le_antisym : le_db.
--

theorem auto_example_6' (n m p : Nat) (h : n ≤ p → n ≤ m ∧ m ≤ n) (k : n ≤ p) : n = m := le_antisym _ _ (h k)

-- Example auto_example_6' : forall n m p : nat,
--   (n <= p -> (n <= m /\ m <= n)) ->
--   n <= p ->
--   n = m.
-- Proof.
--   auto with le_db.
-- Qed.
--
-- (** As a shorthand, we can write
-- 다음과 같이 줄여 쓸 수도 있다.
--
--       Hint Constructors c : db.
--
--     to tell Rocq to do a [Hint Resolve] for _all_ of the constructors
--     from the inductive definition of [c].
-- 그러면 Rocq는 [c]의 귀납적 정의에 있는 _모든_ 생성자에 [Hint Resolve]를 적용한다.
--
--     It is also sometimes necessary to add
-- 때로는 다음 힌트도 추가해야 한다.
--
--       Hint Unfold d : db.
--
--     where [d] is a defined symbol, so that [auto] knows to expand uses
--     of [d], thus enabling further possibilities for applying lemmas that
--     it knows about. *)
-- 여기서 [d]는 정의한 기호다. 이 힌트를 주면 [auto]가 [d]의 정의를 펼쳐서 아는 보조정리를 적용할
-- 다른 기회도 찾는다.
--

def is_fortytwo (x : Nat) := x = 42

-- Definition is_fortytwo x := (x = 42).
--
-- 가설의 결론은 두 부등식이다. 등식으로 바꾸는 보조정리를 지정해 탐색한다.
theorem auto_example_7 (x : Nat) (h : x ≤ 42 ∧ 42 ≤ x) : is_fortytwo x := by
  unfold is_fortytwo
  exact le_antisym _ _ h

-- Example auto_example_7: forall x,
--   (x <= 42 /\ 42 <= x) -> is_fortytwo x.
-- Proof.
--   auto.  (* does nothing *)
-- 아무 변화가 없다.
-- Abort.
--
-- Hint Unfold is_fortytwo : le_db.
--

theorem auto_example_7' (x : Nat) (h : x ≤ 42 ∧ 42 ≤ x) : is_fortytwo x := le_antisym _ _ h

-- Example auto_example_7' : forall x,
--   (x <= 42 /\ 42 <= x) -> is_fortytwo x.
-- Proof. info_auto with le_db. Qed.
--
-- (** The "global" database that [auto] always uses is named [core].
--     You can add your own hints to it, but the Rocq manual discourages
--     that, preferring instead to have specialized databases for
--     specific developments. Many of the important libraries have their
--     own hint databases that you can tag in: [arith], [bool], [datatypes]
--     (including lists), etc. *)
-- [auto]가 항상 사용하는 ‘전역’ 데이터베이스의 이름은 [core]다. 여기에 직접 힌트를 추가할 수도
-- 있지만 Rocq 설명서는 주제별로 별도의 데이터베이스를 만들기를 권한다. 주요 라이브러리 중 상당수는
-- 필요할 때 지정해 쓸 수 있는 자체 힌트 데이터베이스를 제공한다. 예를 들어 [arith], [bool],
-- 리스트를 포함하는 [datatypes]가 있다.
--

example (n m : Nat) : n+m = m+n := by omega

-- Example auto_example_8 : forall (n m : nat),
--     n + m = m + n.
-- Proof.
--   auto. (* no progress *)
-- 진전 없음
--   info_auto with arith. (* uses [Nat.add_comm] *)
-- [Nat.add_comm]을 사용한다.
-- Qed.
--
-- (** **** Exercise: 3 stars, standard (re_opt_match_auto) *)
-- **** 연습문제: 별 3개, 표준 (re_opt_match_auto)
--
-- (** Use [auto] to shorten your proof of [re_opt_match] even
--     more. Eliminate all uses of [apply], thus removing the need to
--     name specific constructors and lemmas about regular expressions.
--     The number of lines of proof script won't decrease that much,
--     because [auto] won't be able to find [induction], [destruct], or
--     [inversion] opportunities by itself.
-- [auto]를 써서 [re_opt_match]의 증명을 더 줄여 보라. [apply]를 모두 없애면 정규식에 관한 특정
-- 생성자와 보조정리의 이름을 직접 쓸 필요도 없어진다. [auto] 스스로는 [induction], [destruct],
-- [inversion]을 적용할 곳을 찾지 못하므로 전체 줄 수가 크게 줄지는 않는다.
--
--     Hint: again, use a bottom-up approach. Always keep the proof
--     compiling. You might find it easier to return to the original,
--     very long proof, and shorten it, rather than starting with
--     [re_opt_match']; but, either way can work. *)
-- 힌트: 이번에도 안쪽부터 바깥쪽으로 진행하고 매 단계에서 전체 증명이 컴파일되는 상태를 유지하라.
-- [re_opt_match']에서 출발하는 대신 처음의 긴 증명으로 돌아가 줄이는 편이 쉬울 수도 있다. 어느
-- 방법이든 가능하다.
--

theorem re_opt_match'' {s : List α} {r : RegExp α} : Matches s r → Matches s (re_opt r) := by sorry

-- Lemma re_opt_match'' : forall T (re: reg_exp T) s,
--   s =~ re -> s =~ re_opt re.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
def manual_grade_for_re_opt_match'' : Option (Nat × String) := none

-- Definition manual_grade_for_re_opt_match'' : option (nat*string) := None.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, advanced, optional (pumping_redux)
-- **** 연습문제: 별 3개, 심화, 선택 (pumping_redux)
--
--     Use [auto], [lia], and any other useful tactics from this chapter
--     to shorten your proof (or the "official" solution proof) of the
--     weak Pumping Lemma exercise from [IndProp]. *)
-- [IndProp]의 약한 펌핑 보조정리 연습문제에 대해 직접 작성한 증명이나 ‘공식’ 풀이를 가져오라.
-- [auto], [lia]와 이 장에서 배운 다른 전술을 활용해 증명을 줄여라.
--
-- Import Pumping.
--

theorem weak_pumping {s : List α} {r : RegExp α} (h : Matches s r) (len : pumping_constant r ≤ s.length) :
    ∃ s₁ s₂ s₃, s = s₁ ++ s₂ ++ s₃ ∧ s₂ ≠ [] ∧ ∀ m, Matches (s₁ ++ napp m s₂ ++ s₃) r := by sorry

-- Lemma weak_pumping : forall T (re : reg_exp T) s,
--     s =~ re ->
--     pumping_constant re <= length s ->
--     exists s1 s2 s3,
--       s = s1 ++ s2 ++ s3 /\
--         s2 <> [] /\
--         forall m, s1 ++ napp m s2 ++ s3 =~ re.
--
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
def manual_grade_for_pumping_redux : Option (Nat × String) := none

-- Definition manual_grade_for_pumping_redux : option (nat*string) := None.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, advanced, optional (pumping_redux_strong)
-- **** 연습문제: 별 3개, 심화, 선택 (pumping_redux_strong)
--
--     Use [auto], [lia], and any other useful tactics from this chapter
--     to shorten your proof (or the "official" solution proof) of the
--     stronger Pumping Lemma exercise from [IndProp]. *)
-- [IndProp]의 더 강한 펌핑 보조정리 연습문제에 대해 직접 작성한 증명이나 ‘공식’ 풀이를 가져오라.
-- [auto], [lia]와 이 장에서 배운 다른 전술을 활용해 증명을 줄여라.
--

theorem pumping {s : List α} {r : RegExp α} (h : Matches s r) (len : pumping_constant r ≤ s.length) :
    ∃ s₁ s₂ s₃, s = s₁ ++ s₂ ++ s₃ ∧ s₂ ≠ [] ∧ s₁.length + s₂.length ≤ pumping_constant r ∧
      ∀ m, Matches (s₁ ++ napp m s₂ ++ s₃) r := by sorry

-- Lemma pumping : forall T (re : reg_exp T) s,
--     s =~ re ->
--     pumping_constant re <= length s ->
--     exists s1 s2 s3,
--       s = s1 ++ s2 ++ s3 /\
--         s2 <> [] /\
--         length s1 + length s2 <= pumping_constant re /\
--         forall m, s1 ++ napp m s2 ++ s3 =~ re.
--
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
def manual_grade_for_pumping_redux_strong : Option (Nat × String) := none

-- Definition manual_grade_for_pumping_redux_strong : option (nat*string) := None.
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** The [eauto] variant *)
-- ** [eauto] 변형
--
-- (** There is a variant of [auto] (and other tactics, such as
--     [apply]) that makes it possible to delay instantiation of
--     quantifiers. To motivate this feature, consider again this simple
--     example: *)
-- [auto]와 [apply]를 비롯한 몇몇 전술에는 한정된 변수에 값을 정하는 시점을 늦출 수 있는 변형이
-- 있다. 왜 이런 기능이 필요한지 간단한 예를 다시 보자.
--

theorem trans_example1 (a b c d : Nat) (h : a ≤ b+b*c) (k : (1+c)*b ≤ d) : a ≤ d := by rw [Nat.add_mul, Nat.one_mul, Nat.mul_comm c b] at k; exact Nat.le_trans h k

-- Example trans_example1:  forall a b c d,
--     a <= b + b * c  ->
--     (1 + c) * b <= d ->
--     a <= d.
-- Proof.
--   intros a b c d H1 H2.
--   apply Nat.le_trans with (b + b * c).
--     (* ^ We must supply the intermediate value *)
-- ^ 중간값은 직접 지정해야 한다.
--   - apply H1.
--   - simpl in H2. rewrite mul_comm. apply H2.
-- Qed.
--
-- (** In the first step of the proof, we had to explicitly provide a
--     longish expression to help Rocq instantiate a "hidden" argument to
--     the [le_trans] constructor. This was needed because the definition
--     of [le_trans]...
-- 증명의 첫 단계에서는 Rocq가 [le_trans] 생성자의 ‘숨은’ 인자를 정할 수 있도록 제법 긴 식을 직접
-- 넘겨야 했다. 그 이유는 [le_trans]의 타입을 보면 알 수 있다.
--
--     le_trans : forall m n o : nat, m <= n -> n <= o -> m <= o
--
--     is quantified over a variable, [n], that does not appear in its
--     conclusion, so unifying its conclusion with the goal state doesn't
--     help Rocq find a suitable value for this variable.  If we leave
--     out the [with], this step fails ("Error: Unable to find an
--     instance for the variable [n]").
-- 여기서 한정하는 변수 [n]은 결론에 나타나지 않는다. 따라서 결론을 목표와 단일화해도 Rocq는 [n]의
-- 값을 알아낼 수 없다. [with]를 생략하면 이 단계에서 실패한다. 오류는 “Error: Unable to find an
-- instance for the variable [n]”이다.
--
--     We already know one way to avoid an explicit [with] clause, namely
--     to provide [H1] as the (first) explicit argument to [le_trans].
--     But here's another way, using the [eapply tactic]: *)
-- [with] 절을 직접 쓰지 않는 방법은 이미 하나 알고 있다. [H1]을 [le_trans]의 첫 번째 명시적 인자로
-- 주면 된다. 이번에는 [eapply tactic]을 이용하는 다른 방법을 보자.
--

theorem trans_example1' (a b c d : Nat) (h : a ≤ b+b*c) (k : (1+c)*b ≤ d) : a ≤ d := by rw [Nat.add_mul, Nat.one_mul, Nat.mul_comm c b] at k; exact Nat.le_trans h k

-- Example trans_example1':  forall a b c d,
--     a <= b + b * c  ->
--     (1 + c) * b <= d ->
--     a <= d.
-- Proof.
--   intros a b c d H1 H2.
--   eapply Nat.le_trans. (* 1 *)
--   - apply H1. (* 2 *)
--   - simpl in H2. rewrite mul_comm. apply H2.
-- Qed.
--
-- (** The [eapply H] tactic behaves just like [apply H] except
--     that, after it finishes unifying the goal state with the
--     conclusion of [H], it does not bother to check whether all the
--     variables that were introduced in the process have been given
--     concrete values during unification.
-- [eapply H]는 [apply H]와 거의 같다. 한 가지 차이는 [H]의 결론을 현재 목표와 단일화한 뒤, 그
-- 과정에서 도입한 변수들이 모두 구체적인 값으로 정해졌는지를 검사하지 않는다는 점이다.
--
--     If you step through the proof above, you'll see that the goal
--     state at position [1] mentions the _existential variable_ [?n] in
--     both of the generated subgoals.  The next step (which gets us to
--     position [2]) replaces [?n] with a concrete value.  When we start
--     working on the second subgoal (position [3]), we observe that the
--     occurrence of [?n] in this subgoal has been replaced by the value
--     that it was given during the first subgoal. *)
-- 위 증명을 한 단계씩 실행하면 위치 [1]에서 두 하위 목표 모두에 _존재 변수_ [?n]이 나타난다. 다음
-- 단계를 실행해 위치 [2]로 가면 [?n]에 구체적인 값이 들어간다. 두 번째 하위 목표를 다루기 시작하는
-- 위치 [3]을 보면, 여기 있던 [?n]도 첫 번째 하위 목표에서 정한 값으로 바뀌어 있다.
--
-- (** Several of the tactics that we've seen so far, including
--     [exists], [constructor], and [auto], have [e...] variants.  For
--     example, here's a proof using [eauto]: *)
-- 지금까지 본 [exists], [constructor], [auto] 등 여러 전술에는 [e...] 변형이 있다. 다음은 [eauto]를
-- 사용한 증명이다.
--

example (a b c d : Nat) : a ≤ b+b*c → b+b*c ≤ d → a ≤ d := Nat.le_trans

-- Example trans_example2:  forall a b c d,
--     a <= b + b * c  ->
--     b + b * c <= d ->
--     a <= d.
-- Proof.
--   intros a b c d H1 H2.
--   info_eauto using Nat.le_trans.
-- Qed.
--
-- (** The [eauto] tactic works just like [auto], except that it
--     uses [eapply] instead of [apply].
-- [eauto]는 [apply] 대신 [eapply]를 사용한다는 점만 빼면 [auto]처럼 동작한다.
--
--     Pro tip: One might think that, since [eapply] and [eauto] are more
--     powerful than [apply] and [auto], it would be a good idea to use
--     them all the time.  Unfortunately, they are also significantly
--     slower -- especially [eauto].  Rocq experts tend to use [apply] and
--     [auto] most of the time, only switching to the [e] variants when
--     the ordinary variants don't do the job. *)
-- 한 가지 요령이 있다. [eapply]와 [eauto]가 [apply]와 [auto]보다 강력하니 항상 쓰고 싶을 수 있다.
-- 하지만 실행 속도도 눈에 띄게 느리며 특히 [eauto]가 그렇다. Rocq에 익숙한 사람들은 대부분 [apply]와
-- [auto]를 쓰고, 이것으로 해결되지 않을 때만 [e] 변형을 쓴다.
--
-- (* ################################################################# *)
-- (** * Ltac: The Tactic Language *)
-- * Ltac: 전술 언어
--
-- (** Most of the tactics we have been using are implemented in
--     OCaml, where they are able to use an API to access Rocq's internal
--     structures at a low level. But this is seldom worth the trouble
--     for ordinary Rocq users.
-- 지금까지 사용한 전술은 대부분 OCaml로 구현되었고 API를 통해 Rocq의 내부 구조에 저수준으로
-- 접근한다. 하지만 일반적으로 Rocq 사용자가 직접 전술을 만들 때 이만큼의 수고를 들일 일은 드물다.
--
--     Rocq has a high-level language called Ltac for programming new
--     tactics in Rocq itself, without having to escape to OCaml.
--     Actually we've been using Ltac all along -- anytime we are in
--     proof mode, we've been writing Ltac programs. At their most basic,
--     those programs are just invocations of built-in tactics.  The
--     tactical constructs we learned at the beginning of this chapter
--     are also part of Ltac.
-- Rocq에는 OCaml로 넘어가지 않고도 새 전술을 작성할 수 있는 고수준 언어 Ltac가 있다. 사실
-- 지금까지도 증명 모드에서 작성한 프로그램은 모두 Ltac 프로그램이었다. 가장 단순한 Ltac 프로그램은
-- 내장 전술을 호출할 뿐이다. 이 장 처음에 배운 전술 조합자도 Ltac의 일부다.
--
--     What we turn to, next, is ways to use Ltac to reduce the amount of
--     proof script we have to write ourselves. *)
-- 이제 Ltac를 사용해 직접 작성해야 하는 증명 스크립트를 줄이는 방법을 살펴보자.
--
-- (* ================================================================= *)
-- (** ** Ltac Functions *)
-- ** Ltac 함수
--
-- (** Here is a simple [Ltac] example: *)
-- 간단한 [Ltac] 예를 보자.
--

local macro "simplAndTry " t:tacticSeq : tactic => `(tactic| (try simp) <;> (try $t))

-- Ltac simpl_and_try tac := simpl; try tac.
--
-- (** This defines a new tactic called [simpl_and_try] that takes one
--     tactic [tac] as an argument and is defined to be equivalent to
--     [simpl; try tac]. Now writing "[simpl_and_try reflexivity.]" in a
--     proof will be the same as writing "[simpl; try reflexivity.]" *)
-- 새 전술 [simpl_and_try]는 전술 [tac] 하나를 인자로 받아 [simpl; try tac]를 실행한다. 이제
-- 증명에서 [simpl_and_try reflexivity.]라고 쓰면 [simpl; try reflexivity.]를 쓴 것과 같다.
--

example : 1+1 = 2 := by simplAndTry rfl

-- Example sat_ex1 : 1 + 1 = 2.
-- Proof. simpl_and_try reflexivity. Qed.
--

example (n : Nat) : 1-1+n+1 = 1+n := by omega

-- Example sat_ex2 : forall (n : nat), 1 - 1 + n + 1 = 1 + n.
-- Proof. simpl_and_try reflexivity. lia. Qed.
--
-- (** Of course, that little tactic is not so useful. But it
--     demonstrates that we can parameterize Ltac-defined tactics, and
--     that their bodies are themselves tactics that will be run in the
--     context of a proof. So Ltac can be used to create functions on
--     tactics. *)
-- 이 짧은 전술 자체가 대단히 유용한 것은 아니다. 하지만 Ltac로 정의한 전술이 매개변수를 받을 수
-- 있고, 그 본문 역시 증명 문맥에서 실행되는 전술임을 보여 준다. 즉, Ltac로 전술을 인자로 받는
-- 함수를 만들 수 있다.
--
-- (** For a more useful tactic, consider these three proofs from
--     [Basics], and how structurally similar they all are: *)
-- 좀 더 유용한 전술을 만들어 보자. [Basics]에 나오는 다음 세 증명의 구조가 얼마나 비슷한지
-- 살펴보라.
--

theorem plus_1_neq_0 (n : Nat) : ((n+1) == 0) = false := by simp

-- Theorem plus_1_neq_0 : forall n : nat,
--   (n + 1) =? 0 = false.
-- Proof.
--   intros n. destruct n.
--   - reflexivity.
--   - reflexivity.
-- Qed.
--

theorem negb_involutive (b : Bool) : (!(!b)) = b := by cases b <;> rfl

-- Theorem negb_involutive : forall b : bool,
--   negb (negb b) = b.
-- Proof.
--   intros b. destruct b.
--   - reflexivity.
--   - reflexivity.
-- Qed.
--

theorem andb_commutative (b c : Bool) : (b && c) = (c && b) := by cases b <;> cases c <;> rfl

-- Theorem andb_commutative : forall b c, andb b c = andb c b.
-- Proof.
--   intros b c. destruct b.
--   - destruct c.
--     + reflexivity.
--     + reflexivity.
--   - destruct c.
--     + reflexivity.
--     + reflexivity.
-- Qed.
--
-- (** We can factor out the common structure:
-- 공통된 구조를 뽑아내면 다음과 같다.
--
--     - Do a destruct.
-- - destruct로 경우를 나눈다.
--
--     - For each branch, finish with [reflexivity] -- if possible. *)
-- - 각 분기에서 가능하면 [reflexivity]로 끝낸다.
--

local macro "destructpf " x:Lean.Parser.Tactic.elimTarget : tactic => `(tactic| cases $x <;> try rfl)

-- Ltac destructpf x :=
--   destruct x; try reflexivity.
--

theorem plus_1_neq_0' (n : Nat) : ((n+1) == 0) = false := by simp

-- Theorem plus_1_neq_0' : forall n : nat,
--     (n + 1) =? 0 = false.
-- Proof. intros n; destructpf n. Qed.
--

theorem negb_involutive' (b : Bool) : (!(!b)) = b := by destructpf b

-- Theorem negb_involutive' : forall b : bool,
--   negb (negb b) = b.
-- Proof. intros b; destructpf b. Qed.
--

theorem andb_commutative' (b c : Bool) : (b && c) = (c && b) := by cases b <;> cases c <;> rfl

-- Theorem andb_commutative' : forall b c, andb b c = andb c b.
-- Proof.
--   intros b c; destructpf b; destructpf c.
-- Qed.
--
-- (** **** Exercise: 1 star, standard (andb3_exchange)
-- **** 연습문제: 별 1개, 표준 (andb3_exchange)
--
--     Re-prove the following theorem from [Basics], using only
--     [intros] and [destructpf]. You should have a one-shot proof. *)
-- [intros]와 [destructpf]만 사용해서 [Basics]의 다음 정리를 다시 증명하라. 한 번에 끝나는 증명으로
-- 작성하라.
--

theorem andb3_exchange (b c d : Bool) : ((b && c) && d) = ((b && d) && c) := by sorry

-- Theorem andb3_exchange :
--   forall b c d, andb (andb b c) d = andb (andb b d) c.
-- Proof. (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (andb_true_elim2)
-- **** 연습문제: 별 2개, 표준 (andb_true_elim2)
--
--     The following theorem from [Basics] can't be proved with
--     [destructpf]. *)
-- [Basics]의 다음 정리는 [destructpf]만으로 증명할 수 없다.
--

theorem andb_true_elim2 (b c : Bool) : (b && c) = true → c = true := by cases b <;> simp

-- Theorem andb_true_elim2 : forall b c : bool,
--   andb b c = true -> c = true.
-- Proof.
--   intros b c. destruct b eqn:Eb.
--   - simpl. intros H. rewrite H. reflexivity.
--   - simpl. intros H. destruct c eqn:Ec.
--     + reflexivity.
--     + rewrite H. reflexivity.
-- Qed.
--
-- (** Uncomment the definition of [destructpf'], below, and define your
--     own, improved version of [destructpf]. Use it to prove the
-- 아래 [destructpf'] 정의의 주석을 해제하고 [destructpf]를 개선한 전술을 직접 작성하라. 이를
-- 사용해 다음 정리를 증명하라.
--     theorem. *)
--
-- (*
-- 이 연습에서는 cases로 나뉜 각 분기에서 가설을 도입하고 등식을 정리한다.
-- 아래 전술의 몸체를 완성한 뒤 바로 뒤의 두 연습문제에서 호출한다.
local macro "destructpf' " x:Lean.Parser.Tactic.elimTarget : tactic =>
  `(tactic| fail "destructpf' 연습문제의 전술 본문을 채우세요")

-- Ltac destructpf' x := ...
-- *)
--
-- (** Your one-shot proof should need only [intros] and
--     [destructpf']. *)
-- 한 번에 끝나는 이 증명에는 [intros]와 [destructpf']만 있으면 된다.
--

example (b c : Bool) : (b && c) = true → c = true := by sorry

-- Theorem andb_true_elim2' : forall b c : bool,
--     andb b c = true -> c = true.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** Double-check that [intros] and your new [destructpf'] still
--     suffice to prove this earlier theorem -- i.e., that your improved
--     tactic is general enough to still prove it in one shot: *)
-- [intros]와 새 [destructpf']만으로 앞에서 본 다음 정리도 여전히 증명할 수 있는지 확인하라. 개선한
-- 전술이 이 정리까지 한 번에 증명할 만큼 일반적이어야 한다.
--

theorem andb3_exchange' (b c d : Bool) : ((b && c) && d) = ((b && d) && c) := by sorry

-- Theorem andb3_exchange' :
--   forall b c d, andb (andb b c) d = andb (andb b d) c.
-- Proof. (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Ltac Pattern Matching *)
-- ** Ltac의 패턴 매칭

/-! `first | t₁ | t₂`는 첫 전술이 실패하면 이전 증명 상태로 돌아가 다음 전술을 시도한다. `fail_if_success t`는 실패가 예상되는 예제를 전체 파일의 오류 없이 보여준다. -/

--
-- (** Here is another common proof pattern that we have seen in
--     many simple proofs by induction: *)
-- 다음은 간단한 귀납 증명에서 여러 번 보았던 또 하나의 공통 패턴이다.
--

theorem app_nil_r (l : List α) : l ++ [] = l := by simp

-- Theorem app_nil_r : forall (X : Type) (lst : list X),
--     lst ++ [] = lst.
-- Proof.
--   intros X lst. induction lst as [ | h t IHt].
--   - reflexivity.
--   - simpl. rewrite IHt. reflexivity.
-- Qed.
--
-- (** At the point we [rewrite], we can't substitute away [t]: it
--     is present on both sides of the equality in the inductive
--     hypothesis [IHt : t ++ [] = t]. How can we pick out which
--     hypothesis to rewrite in an Ltac tactic?
-- [rewrite]를 하는 지점에서는 [t]를 치환해 없앨 수 없다. 귀납 가설 [IHt : t ++ [] = t]의 등호
-- 양쪽에 [t]가 등장하기 때문이다. Ltac 전술에서 어느 가설을 골라 다시 쓸지 어떻게 정할까?
--
--     To solve this and other problems, Ltac contains a pattern-matching
--     tactic [match goal].  It allows us to match against the _proof
--     state_ rather than against a program. *)
-- 이런 문제를 해결하기 위해 Ltac에는 패턴 매칭 전술 [match goal]이 있다. 프로그램 대신 _증명
-- 상태_를 패턴과 대조하는 전술이다.
--

theorem match_ex1 : True := True.intro

-- Theorem match_ex1 : True.
-- Proof.
--   match goal with
--   | [ |- True ] => apply I
--   end.
-- Qed.
--
-- (** The syntax is similar to a [match] in Gallina (Rocq's term
--     language), but has some new features:
-- 문법은 Gallina(Rocq의 항 언어)의 [match]와 비슷하지만 몇 가지 차이가 있다.
--
--     - The word [goal] here is a keyword, rather than an expression
--       being matched. It means to match against the proof state, rather
--       than a program term.
-- - 여기서 [goal]은 대조할 식이 아니라 키워드다. 프로그램 항 대신 증명 상태와 대조한다는 뜻이다.
--
--     - The square brackets around the pattern can often be omitted, but
--       they do make it easier to visually distinguish which part of the
--       code is the pattern.
-- - 패턴을 둘러싼 대괄호는 대개 생략할 수 있지만, 적어 두면 어느 부분이 패턴인지 구분하기 쉽다.
--
--     - The turnstile [|-] separates the hypothesis patterns (if any)
--       from the conclusion pattern. It represents the big horizontal
--       line shown by your IDE in the proof state: the hypotheses are to
--       the left of it, the conclusion is to the right.
-- - [|-] 기호는 가설 패턴이 있다면 그것을 결론 패턴과 구분한다. IDE의 증명 상태에서 보이는 긴
-- 가로선에 해당하며 왼쪽에는 가설을, 오른쪽에는 결론을 쓴다.
--
--     - The hypotheses in the pattern need not completely describe all
--       the hypotheses present in the proof state. It is fine for there
--       to be additional hypotheses in the proof state that do not match
--       any of the patterns. The point is for [match goal] to pick out
--       particular hypotheses of interest, rather than fully specify the
--       proof state.
-- - 패턴에 있는 가설이 증명 상태의 모든 가설을 묘사할 필요는 없다. 어떤 패턴에도 맞지 않는 가설이
-- 더 있어도 괜찮다. [match goal]의 목적은 증명 상태 전체를 명시하는 것이 아니라 관심 있는 가설을
-- 골라내는 것이다.
--
--     - The right-hand side of a branch is a tactic to run, rather than
--       a program term.
-- - 분기의 오른쪽에는 프로그램 항 대신 실행할 전술이 온다.
--
--     The single branch above therefore specifies to match a goal whose
--     conclusion is the term [True] and whose hypotheses may be anything.
--     If such a match occurs, it will run [apply I]. *)
-- 따라서 위의 유일한 분기는 가설은 무엇이든 상관없고 결론이 [True]인 목표와 일치한다. 일치하면
-- [apply I]를 실행한다.
--
-- (** There may be multiple branches, which are tried in order. *)
-- 분기를 여러 개 쓰면 순서대로 시도한다.
--

theorem match_ex2 : True ∧ True := by
  first | exact True.intro | constructor <;> exact True.intro

-- Theorem match_ex2 : True /\ True.
-- Proof.
--   match goal with
--   | [ |- True ] => apply I
--   | [ |- True /\ True ] => split; apply I
--   end.
-- Qed.
--
-- (** To see what branches are being tried, it can help to insert calls
--     to the identity tactic [idtac]. It optionally accepts an argument
--     to print out as debugging information. *)
-- 어떤 분기를 시도하는지 보려면 항등 전술 [idtac]을 중간에 넣어 보자. 선택 인자를 주면 디버깅
-- 메시지로 출력한다.
--

theorem match_ex2' : True ∧ True := by constructor <;> trivial

-- Theorem match_ex2' : True /\ True.
-- Proof.
--   match goal with
--   | [ |- True ] => idtac "branch 1"; apply I
--   | [ |- True /\ True ] => idtac "branch 2"; split; apply I
--   end.
-- Qed.
--
-- (** Only the second branch was tried. The first one did not match the
--     goal. *)
-- 두 번째 분기만 시도했다. 첫 번째 분기는 목표와 일치하지 않았다.
--
-- (** The semantics of the tactic [match goal] have a big
--     difference with the semantics of the term [match].  With the
--     latter, the first matching pattern is chosen, and later branches
--     are never considered. In fact, an error is produced if later
--     branches are known to be redundant. *)
-- 전술 [match goal]과 항 [match]의 동작에는 중요한 차이가 있다. 항을 대조할 때는 처음 일치하는
-- 패턴을 선택하고 이후 분기는 살펴보지 않는다. 뒤의 분기가 불필요하다는 것을 알아낼 수 있으면
-- 오히려 오류가 난다.
--
-- 첫 패턴이 모든 입력을 받으므로 그 뒤의 0 분기는 도달할 수 없다.
def firstMatchingBranch (n : Nat) : Nat := match n with | x => x
example : firstMatchingBranch 0 = 0 := rfl

-- Fail Definition redundant_match (n : nat) : nat :=
--   match n with
--   | x => x
--   | 0 => 1
--   end.
--
-- (** But with [match goal], if the tactic for the branch fails,
--     pattern matching continues with the next branch, until a branch
--     succeeds, or all branches have failed. *)
-- 반면 [match goal]에서는 분기의 전술이 실패하면 다음 분기에서 대조를 계속한다. 어느 한 분기가
-- 성공하거나 모든 분기가 실패할 때까지 반복한다.
--

theorem match_ex2'' : True ∧ True := by
  first | exact True.intro | exact ⟨True.intro, True.intro⟩

-- Theorem match_ex2'' : True /\ True.
-- Proof.
--   match goal with
--   | [ |- _ ] => idtac "branch 1"; apply I
--   | [ |- True /\ True ] => idtac "branch 2"; split; apply I
--   end.
-- Qed.
--
-- (** The first branch was tried but failed, then the second
--     branch was tried and succeeded. If all the branches fail, the
--     [match goal] fails. *)
-- 첫 번째 분기는 시도했지만 실패했고, 그다음 두 번째 분기에서 성공했다. 모든 분기가 실패하면
-- [match goal]도 실패한다.
--

theorem match_ex2''' : True ∧ True := by
  fail_if_success first | exact True.intro | exact True.intro
  exact ⟨True.intro, True.intro⟩

-- Theorem match_ex2''' : True /\ True.
-- Proof.
--   Fail match goal with
--   | [ |- _ ] => idtac "branch 1"; apply I
--   | [ |- _ ] => idtac "branch 2"; apply I
--   end.
-- Abort.
--
-- (** Next, let's try matching against hypotheses. We can bind a
--     hypothesis name, as with [H] below, and use that name on the
--     right-hand side of the branch. *)
-- 이번에는 가설에 패턴을 맞춰 보자. 아래의 [H]처럼 가설 이름을 바인딩하고 그 이름을 분기
-- 오른쪽에서 쓸 수 있다.
--

theorem match_ex3 {P : Prop} : P → P := by intro h; assumption

-- Theorem match_ex3 : forall (P : Prop), P -> P.
-- Proof.
--   intros P HP.
--   match goal with
--   | [ H : _ |- _ ] => apply H
--   end.
-- Qed.
--
-- (** The actual name of the hypothesis is of course [HP], but the
--     pattern binds it as [H]. Using [idtac], we can even observe the
--     actual name: stepping through the following proof causes "HP" to
--     be printed. *)
-- 가설의 실제 이름은 [HP]이지만 패턴에서는 [H]로 바인딩된다. [idtac]을 사용하면 실제 이름도 볼 수
-- 있다. 다음 증명을 단계별로 실행하면 “HP”가 출력된다.
--

theorem match_ex3' {P : Prop} : P → P := by intro h; assumption

-- Theorem match_ex3' : forall (P : Prop), P -> P.
-- Proof.
--   intros P HP.
--   match goal with
--   | [ H : _ |- _ ] => idtac H; apply H
--   end.
-- Qed.
--
-- (** We'll keep using [idtac] for awhile to observe the behavior
--     of [match goal], but, note that it isn't necessary for the
--     successful proof of any of the following examples.
-- 당분간 [match goal]의 동작을 관찰하기 위해 [idtac]을 계속 쓰겠다. 다만 아래 예들의 증명을
-- 성공시키는 데 [idtac] 자체가 필요한 것은 아니다.
--
--     If there are multiple hypotheses that match, which one does Ltac
--     choose? Here is a big difference with regular [match] against
--     terms: Ltac will try all possible matches until one succeeds (or
--     all have failed). *)
-- 여러 가설이 패턴과 일치하면 Ltac는 어느 것을 고를까? 항에 대한 일반 [match]와 달리, Ltac는 한
-- 가지가 성공하거나 모두 실패할 때까지 가능한 모든 대조를 시도한다.
--

theorem match_ex4 {P Q : Prop} : P → Q → P := by grind

-- Theorem match_ex4 : forall (P Q : Prop), P -> Q -> P.
-- Proof.
--   intros P Q HP HQ.
--   match goal with
--   | [ H : _ |- _ ] => idtac H; apply H
--   end.
-- Qed.
--
-- (** That example prints "HQ" followed by "HP". Ltac first
--     matched against the most recently introduced hypothesis [HQ] and
--     tried applying it. That did not solve the goal. So Ltac
--     _backtracks_ and tries the next most-recent matching hypothesis,
--     which is [HP]. Applying that does succeed. *)
-- 이 예는 “HQ”를 출력한 다음 “HP”를 출력한다. Ltac는 가장 최근에 도입된 가설 [HQ]를 먼저 골라
-- 적용해 보지만 목표를 해결하지 못한다. 그러면 _백트래킹_하여 그다음으로 최근에 도입된 가설 [HP]를
-- 시도한다. 이번에는 적용에 성공한다.
--
-- (** But if there were no successful hypotheses, the entire match
--     would fail: *)
-- 어떤 가설로도 성공하지 못하면 패턴 매칭 전체가 실패한다.
--
#check_failure (fun (P Q R : Prop) (hp : P) (hq : Q) => (show R from by assumption))

-- 가설에 임의의 R의 증거가 없다는 것은 P와 Q에 True, R에 False를 넣어 확인한다.
example : ¬ (∀ P Q R : Prop, P → Q → R) :=
  fun h => h True True False True.intro True.intro

-- Theorem match_ex5 : forall (P Q R : Prop), P -> Q -> R.
-- Proof.
--   intros P Q R HP HQ.
--   Fail match goal with
--   | [ H : _ |- _ ] => idtac H; apply H
--   end.
-- Abort.
--
-- (** So far we haven't been very demanding in how to match
--     hypotheses. The _wildcard_ (aka _joker_) pattern we've used
--     matches everything. We could be more specific by using
--     _metavariables_: *)
-- 지금까지는 가설에 맞출 패턴을 까다롭게 고르지 않았다. 사용한 _와일드카드_(_조커_) 패턴은
-- 무엇이든 일치한다. _메타변수_를 쓰면 더 구체적으로 지정할 수 있다.
--
theorem match_ex5 (P Q : Prop) : P → Q → P := by
  intro hp hq
  assumption

-- Theorem match_ex5 : forall (P Q : Prop), P -> Q -> P.
-- Proof.
--   intros P Q HP HQ.
--   match goal with
--   | [ H : ?X |- ?X ] => idtac H; apply H
--   end.
-- Qed.
--
-- (** Note that this time, the only hypothesis printed by [idtac]
--     is [HP]. The [HQ] hypothesis is ruled out, because it does not
--     have the form [?X |- ?X].
-- 이번에 [idtac]이 출력하는 가설은 [HP]뿐이다. [HQ]는 [?X |- ?X] 형태에 맞지 않아 제외된다.
--
--     The occurrences of [?X] in that pattern are as _metavariables_
--     that stand for the same term appearing both as the type of
--     hypothesis [H] and as the conclusion of the goal.
-- 이 패턴에서 [?X]는 가설 [H]의 타입과 목표의 결론에 같은 항이 나타나야 한다는 것을 표현하는
-- _메타변수_다.
--
--     (The syntax of [match goal] requires that [?] to distinguish
--     metavariables from other identifiers that might be in
--     scope. However, the [?] is used only in the pattern. On the
--     right-hand side of the branch, it's actually required to drop the
--     [?].) *)
-- ([match goal] 문법에서는 현재 범위의 다른 식별자와 메타변수를 구분하려고 [?]를 붙인다. [?]는
-- 패턴 안에서만 사용한다. 분기 오른쪽에서는 반드시 [?]를 빼야 한다.)
--
-- (** Now we have seen yet another difference between [match goal]
--     and regular [match] against terms: [match goal] allows a
--     metavariable to be used multiple times in a pattern, each time
--     standing for the same term.  The regular [match] does not allow
--     that: *)
-- [match goal]과 항에 대한 일반 [match] 사이의 또 다른 차이도 드러났다. [match goal]에서는 한
-- 패턴에 메타변수를 여러 번 쓸 수 있고 그때마다 같은 항을 가리킨다. 일반 [match]는 이를 허용하지
-- 않는다.
--
-- 두 원소에 서로 다른 이름을 붙이고 같은지 명시적으로 비교한다.
def dup_first_two_elts : List Nat → Bool
  | x :: y :: _ => x == y
  | _ => false

-- Fail Definition dup_first_two_elts (lst : list nat) :=
--   match lst with
--   | x :: x :: _ => true
--   | _ => false
--   end.
--
-- (** The technical term for this is _linearity_: regular [match]
--     requires pattern variables to be _linear_, meaning that they are
--     used only once. Tactic [match goal] permits _non-linear_
--     metavariables, meaning that they can be used multiple times in a
--     pattern and must bind the same term each time. *)
-- 이 성질을 _선형성_이라고 한다. 일반 [match]의 패턴 변수는 _선형_이어야 하므로 한 번만 쓴다. 반면
-- 전술 [match goal]에서는 _비선형_ 메타변수도 쓸 수 있다. 하나의 패턴에 여러 번 등장해도 되지만
-- 매번 같은 항에 바인딩되어야 한다.
--
-- (** Now that we've learned a bit about [match goal], let's return
--     to the proof pattern of some simple inductions: *)
-- [match goal]을 배웠으니 간단한 귀납 증명에서 보았던 패턴으로 돌아가 보자.
--

theorem app_nil_r' (l : List α) : l ++ [] = l := by simp

-- Theorem app_nil_r' : forall (X : Type) (lst : list X),
--     lst ++ [] = lst.
-- Proof.
--   intros X lst. induction lst as [ | h t IHt].
--   - reflexivity.
--   - simpl. rewrite IHt. reflexivity.
-- Qed.
--
-- (** With [match goal], we can automate that proof pattern: *)
-- [match goal]을 사용하면 이 증명 패턴을 자동화할 수 있다.
--

local macro "simpleInduction " x:Lean.Parser.Tactic.elimTarget : tactic => `(tactic| induction $x <;> simp_all)

-- Ltac simple_induction t :=
--   induction t; simpl;
--   try match goal with
--       | [H : _ = _ |- _] => rewrite H
--       end;
--   reflexivity.
--

theorem app_nil_r'' (l : List α) : l ++ [] = l := by simpleInduction l

-- Theorem app_nil_r'' : forall (X : Type) (lst : list X),
--     lst ++ [] = lst.
-- Proof.
--   intros X lst. simple_induction lst.
-- Qed.
--
-- (** That works great! Here are two other proofs that follow the same
--     pattern. *)
-- 이 방법은 잘 작동한다. 다음 두 증명도 같은 패턴을 따른다.
--

theorem add_assoc'' (n m p : Nat) : n+(m+p) = n+m+p := by omega

-- Theorem add_assoc'' : forall n m p : nat,
--     n + (m + p) = (n + m) + p.
-- Proof.
--   intros n m p. induction n.
--   - reflexivity.
--   - simpl. rewrite IHn. reflexivity.
-- Qed.
--

theorem add_assoc''' (n m p : Nat) : n+(m+p) = n+m+p := by omega

-- Theorem add_assoc''' : forall n m p : nat,
--     n + (m + p) = (n + m) + p.
-- Proof.
--   intros n m p. simple_induction n.
-- Qed.
--

theorem plus_n_Sm (n m : Nat) : Nat.succ (n+m) = n+Nat.succ m := rfl

-- Theorem plus_n_Sm : forall n m : nat,
--     S (n + m) = n + (S m).
-- Proof.
--   intros n m. induction n.
--   - reflexivity.
--   - simpl. rewrite IHn. reflexivity.
-- Qed.
--

theorem plus_n_Sm' (n m : Nat) : Nat.succ (n+m) = n+Nat.succ m := rfl

-- Theorem plus_n_Sm' : forall n m : nat,
--     S (n + m) = n + (S m).
-- Proof.
--   intros n m. simple_induction n.
-- Qed.
--
-- (* ================================================================= *)
-- (** ** Using [match goal] to Prove Tautologies *)
-- ** [match goal]로 항진식 증명하기
--
-- (** The Ltac source code of [intuition] can be found in the GitHub
--     repo for Rocq in [theories/Init/Tauto.v]. At heart, it is a big
--     loop that runs [match goal] to find propositions it can [apply]
--     and [destruct].
-- [intuition]의 Ltac 소스 코드는 Rocq의 GitHub 저장소에 있는 [theories/Init/Tauto.v]에서 볼 수
-- 있다. 핵심은 [match goal]을 반복해 [apply]나 [destruct]를 적용할 명제를 찾는 것이다.
--
--     Let's build our own simplified "knock off" of [intuition]. Here's
--     a start on implication: *)
-- [intuition]을 흉내 낸 간단한 전술을 직접 만들어 보자. 먼저 함의를 처리하는 것부터 시작한다.
--

local macro "impIntuition" : tactic =>
  `(tactic| intros <;> solve_by_elim)

-- Ltac imp_intuition :=
--   repeat match goal with
--          | [ H : ?P |- ?P ] => apply H
--          | [ |- forall _, _ ] => intro
--          | [ H1 : ?P -> ?Q, H2 : ?P |- _ ] => apply H1 in H2
--          end.
--
-- (** That tactic repeatedly matches against the goal until the match
--     fails to make progress. At each step, the [match goal] does one of
--     three things:
-- 이 전술은 더 이상 진전이 없을 때까지 목표에 대한 패턴 매칭을 반복한다. 각 단계에서 [match goal]이
-- 처리하는 경우는 세 가지다.
--
--     - Finds that the conclusion is already in the hypotheses, in which
--       case the goal is finished.
-- - 결론이 이미 가설에 있으면 목표를 해결한다.
--
--     - Finds that the conclusion is a quantification, in which case it
--       is introduced. Since implication [P -> Q] is itself a
--       quantification [forall (_ : P), Q], this case handles introduction of
--       implications, too.
-- - 결론에 한정자가 있으면 이를 도입한다. 함의 [P -> Q]도 사실 [forall (_ : P), Q] 형태의
-- 한정이므로 이 경우에 함의 도입까지 처리한다.
--
--     - Finds that two formulas of the form [?P -> ?Q] and [?P] are in
--       the hypotheses. This is the first time we've seen an example of
--       matching against two hypotheses simultaneously.  Note that the
--       metavariable [?P] is once more non-linear: the same formula must
--       occur in two different hypotheses.  In this case, the tactic
--       uses forward reasoning to change hypothesis [H2] into [?Q].
-- - 가설에서 [?P -> ?Q]와 [?P] 형태의 두 식을 찾는다. 두 가설을 동시에 대조하는 예는 이번이
-- 처음이다. 여기서도 메타변수 [?P]는 비선형이다. 다른 두 가설에 같은 식이 나와야 하기 때문이다. 이
-- 경우 전방 추론으로 가설 [H2]를 [?Q]로 바꾼다.
--
--     Already we can prove many theorems with this tactic: *)
-- 이 전술만으로도 이미 여러 정리를 증명할 수 있다.
--

example {P : Prop} : P → P := by impIntuition

-- Example imp1 : forall (P : Prop), P -> P.
-- Proof. imp_intuition. Qed.
--

example {P Q : Prop} : P → (P → Q) → Q := by impIntuition

-- Example imp2 : forall (P Q : Prop), P -> (P -> Q) -> Q.
-- Proof. imp_intuition. Qed.
--

example {P Q R : Prop} : (P → Q → R) → (Q → P → R) := by impIntuition

-- Example imp3 : forall (P Q R : Prop), (P -> Q -> R) -> (Q -> P -> R).
-- Proof. imp_intuition. Qed.
--
-- (** Suppose we were to add a new logical connective: [nor], the "not
--     or" connective. *)
-- ‘논리합의 부정’을 뜻하는 새 논리 연결자 [nor]를 추가한다고 하자.
--

inductive Nor (P Q : Prop) : Prop where
  | stroke : (¬P) → (¬Q) → Nor P Q

-- Inductive nor (P Q : Prop) :=
-- | stroke : ~P -> ~Q -> nor P Q.
--

theorem nor_not_or {P Q : Prop} (h : Nor P Q) : ¬ (P ∨ Q) := by
  cases h with
  | stroke hp hq => exact fun pq => pq.elim hp hq

-- Theorem nor_not_or : forall (P Q : Prop),
--     nor P Q -> ~ (P \/ Q).
-- Proof.
--   intros. destruct H. unfold not. intros. destruct H. auto. auto.
-- Qed.
--

theorem nor_comm {P Q : Prop} : Nor P Q ↔ Nor Q P := by
  constructor <;> intro h <;> cases h with
  | stroke a b => exact .stroke b a

-- Theorem nor_comm : forall (P Q : Prop),
--     nor P Q <-> nor Q P.
-- Proof.
--   intros P Q. split.
--   - intros H. destruct H. apply stroke; assumption.
--   - intros H. destruct H. apply stroke; assumption.
-- Qed.
--

theorem nor_not {P : Prop} : Nor P P ↔ ¬P :=
  ⟨fun | .stroke a _ => a, fun a => .stroke a a⟩

-- Theorem nor_not : forall (P : Prop),
--     nor P P <-> ~P.
-- Proof.
--   intros P. split.
--   - intros H. destruct H. assumption.
--   - intros H. apply stroke; assumption.
-- Qed.
--
-- (** **** Exercise: 4 stars, advanced (nor_intuition) *)
-- **** 연습문제: 별 4개, 심화 (nor_intuition)
--
-- (** Create your own tactic [nor_intuition]. It should be able to
--     prove the three theorems above -- [nor_not_and], [nor_comm], and
--     [nor_not] -- fully automatically. You may not use [intuition] or
--     any other automated solvers in your solution.
-- 전술 [nor_intuition]을 직접 작성하라. 위의 세 정리 [nor_not_and], [nor_comm], [nor_not]을 완전히
-- 자동으로 증명할 수 있어야 한다. 풀이에 [intuition]이나 다른 자동 해결기를 사용하면 안 된다.
--
--     Begin by copying the code from [imp_intuition]. You will then need
--     to expand it to handle conjunctions, negations, bi-implications,
--     and [nor]. *)
-- 먼저 [imp_intuition]의 코드를 복사하라. 그런 다음 논리곱, 부정, 쌍방 함의, [nor]를 처리하도록
-- 확장하라.
--
-- (* Ltac nor_intuition := ... *)
--
-- (** Each of the three theorems below, and many others involving these
--     logical connectives, should be provable with just
--     [Proof. nor_intuition. Qed.] *)
-- 아래 세 정리뿐 아니라 이 논리 연결자를 사용하는 다른 여러 정리도 [Proof. nor_intuition. Qed.]만으로
-- 증명할 수 있어야 한다.
--

theorem nor_comm' {P Q : Prop} : Nor P Q ↔ Nor Q P := by sorry

-- Theorem nor_comm' : forall (P Q : Prop),
--     nor P Q <-> nor Q P.
-- Proof. (* FILL IN HERE *) Admitted.
--

theorem nor_not' {P : Prop} : Nor P P ↔ ¬P := by sorry

-- Theorem nor_not' : forall (P : Prop),
--     nor P P <-> ~P.
-- Proof. (* FILL IN HERE *) Admitted.
--

theorem nor_not_and' {P Q : Prop} : Nor P Q → ¬(P ∧ Q) := by sorry

-- Theorem nor_not_and' : forall (P Q : Prop),
--     nor P Q -> ~ (P /\ Q).
-- Proof. (* FILL IN HERE *) Admitted.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
def manual_grade_for_nor_intuition : Option (Nat × String) := none

-- Definition manual_grade_for_nor_intuition : option (nat*string) := None.
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Review *)
-- * 복습
--
-- (** We've learned a lot of new features and tactics in this chapter:
-- 이 장에서는 다음과 같은 새로운 기능과 전술을 배웠다.
--
--     - [try], [;], [repeat]
--
--     - [assumption], [contradiction], [subst], [constructor]
--
--     - [lia], [congruence], [intuition]
--
--     - [auto], [eauto], [eapply]
--
--     - Ltac functions and [match goal] *)
-- - Ltac 함수와 [match goal]
--
-- (* 2026-08-24 09:55 *)

end LF.AltAuto
