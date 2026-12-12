import Std

namespace LF.Imp

-- (** * Imp: Simple Imperative Programs *)
-- * Imp: 간단한 명령형 프로그램
--
-- (** In this chapter, we take a more serious look at how to use Rocq as
--     a tool to study other things.  Our case study is a _simple
--     imperative programming language_ called Imp, embodying a tiny core
--     fragment of conventional mainstream languages such as C and Java.
-- 이 장에서는 Rocq를 다른 대상을 연구하는 도구로 본격적으로 사용해 본다. 사례로 다룰 Imp는 C나
-- Java처럼 널리 쓰이는 언어에서 작은 핵심 부분만 취한 _간단한 명령형 프로그래밍 언어_다.
--
--     Here is a familiar mathematical function written in Imp.
-- 다음은 익숙한 수학 함수를 Imp로 작성한 예다.
--
--        Z := X;
--        Y := 1;
--        while Z <> 0 do
--          Y := Y * Z;
--          Z := Z - 1
--        end
-- *)
--
-- (** We concentrate here on defining the _syntax_ and _semantics_ of
--     Imp; later, in _Programming Language Foundations_ (_Software
--     Foundations_, volume 2), we develop a theory of _program
--     equivalence_ and introduce _Hoare Logic_, a popular logic for
--     reasoning about imperative programs. *)
-- 여기서는 Imp의 _구문_과 _의미론_을 정의한다. 이후 _Software Foundations_ 2권 _Programming
-- Language Foundations_에서는 _프로그램 동치_ 이론을 전개하고 명령형 프로그램을 추론하는 데 널리
-- 쓰이는 _호어 논리_를 소개한다.
--
-- Set Warnings "-notation-overridden".
-- From Stdlib Require Import Bool.
-- From Stdlib Require Import Init.Nat.
-- From Stdlib Require Import Arith.
-- From Stdlib Require Import EqNat. Import Nat.
-- From Stdlib Require Import Lia.
-- From Stdlib Require Import List. Import ListNotations.
-- From Stdlib Require Import Strings.String.
-- From LF Require Import Maps.
--
-- (* ################################################################# *)
-- (** * Arithmetic and Boolean Expressions *)
-- * 산술식과 불리언 식
--
-- (** We'll present Imp in three parts: first a core language of
--     _arithmetic and boolean expressions_, then an extension of these
--     with _variables_, and finally a language of _commands_ including
--     assignment, conditionals, sequencing, and loops. *)
-- Imp를 세 부분으로 나누어 소개한다. 먼저 _산술식과 불리언 식_으로 이루어진 핵심 언어를 정의하고,
-- 여기에 _변수_를 추가한다. 마지막으로 대입, 조건문, 순차 실행, 루프를 포함하는 _명령_ 언어를
-- 정의한다.
--
-- (* ================================================================= *)
-- (** ** Syntax *)
-- ** 구문
--
-- Module AExp.
--
-- (** These two definitions specify the _abstract syntax_ of
--     arithmetic and boolean expressions. *)
-- 두 정의는 산술식과 불리언 식의 _추상 구문_을 명시한다.
--
-- Inductive aexp : Type :=
--   | ANum (n : nat)
--   | APlus (a1 a2 : aexp)
--   | AMinus (a1 a2 : aexp)
--   | AMult (a1 a2 : aexp).
--

namespace Closed
inductive AExp where
  | num (n : Nat)
  | plus (l r : AExp)
  | minus (l r : AExp)
  | mult (l r : AExp)
  deriving Repr, DecidableEq

-- Inductive bexp : Type :=
--   | BTrue
--   | BFalse
--   | BEq (a1 a2 : aexp)
--   | BNeq (a1 a2 : aexp)
--   | BLe (a1 a2 : aexp)
--   | BGt (a1 a2 : aexp)
--   | BNot (b : bexp)
--   | BAnd (b1 b2 : bexp).
--
-- (** In this chapter, we'll mostly elide the translation from the
--     concrete syntax that a programmer would actually write to these
--     abstract syntax trees -- the process that, for example, would
--     translate the string ["1 + 2 * 3"] to the AST
-- 이 장에서는 프로그래머가 실제로 쓰는 구체 구문을 추상 구문 트리로 옮기는 과정을 대부분 생략한다.
-- 예를 들어 문자열 ["1 + 2 * 3"]을 다음 AST로 옮기는 과정이다.
--

inductive BExp where
  | tru | fls
  | eq (l r : AExp)
  | ne (l r : AExp)
  | le (l r : AExp)
  | gt (l r : AExp)
  | not (b : BExp)
  | and (l r : BExp)
  deriving Repr, DecidableEq

--       APlus (ANum 1) (AMult (ANum 2) (ANum 3)).
--
--     The optional chapter [ImpParser] develops a simple lexical
--     analyzer and parser that can perform this translation.  You do not
--     need to understand that chapter to understand this one, but if you
--     haven't already taken a course where these techniques are
--     covered (e.g., a course on compilers) you may want to skim it. *)
-- 선택 장인 [ImpParser]에서는 이 변환을 수행하는 간단한 어휘 분석기와 파서를 만든다. 이 장을
-- 이해하려고 그 내용을 알아야 하는 것은 아니지만, 컴파일러 강의 등에서 이런 기법을 배운 적이
-- 없다면 가볍게 읽어 봐도 좋다.
--
-- (** For comparison, here's a conventional BNF (Backus-Naur Form)
--     grammar defining the same abstract syntax:
-- 비교를 위해 같은 추상 구문을 전통적인 BNF(Backus-Naur Form) 문법으로 정의해 보자.
--
--     a := nat
--         | a + a
--         | a - a
--         | a * a
--
--     b := true
--         | false
--         | a = a
--         | a <> a
--         | a <= a
--         | a > a
--         | ~ b
--         | b && b
-- *)
--
-- (** Compared to the Rocq version above...
-- 위의 Rocq 버전과 비교하면 다음과 같다.
--
--        - The BNF is more informal -- for example, it gives some
--          suggestions about the surface syntax of expressions (like the
--          fact that the addition operation is written with an infix
--          [+]) while leaving other aspects of lexical analysis and
--          parsing (like the relative precedence of [+], [-], and [*],
--          the use of parens to group subexpressions, etc.)
--          unspecified.  Some additional information -- and human
--          intelligence -- would be required to turn this description
--          into a formal definition, e.g., for implementing a compiler.
-- - BNF는 좀 더 비형식적이다. 예를 들어 덧셈을 중위 연산자 [+]로 쓴다는 식으로 표현식의 겉모양을
-- 어느 정도 알려 주지만, [+], [-], [*]의 상대적 우선순위나 하위 식을 괄호로 묶는 방법 같은 어휘
-- 분석과 파싱의 다른 측면은 명시하지 않는다. 이 설명을 컴파일러 구현 등에 쓸 형식적 정의로
-- 바꾸려면 사람이 판단해 빠진 정보를 보태야 한다.
--
--          The Rocq version consistently omits all this information and
--          concentrates on the abstract syntax only.
-- Rocq 버전은 이런 정보를 일관되게 생략하고 추상 구문에만 집중한다.
--
--        - Conversely, the BNF version is lighter and easier to read.
--          Its informality makes it flexible, a big advantage in
--          situations like discussions at the blackboard, where
--          conveying general ideas is more important than nailing down
--          every detail precisely.
-- - 반대로 BNF는 간결하고 읽기 쉽다. 세부 사항을 정확히 규정하는 것보다 개념을 전달하는 일이
-- 중요한 칠판 토론에서는 이런 유연성이 장점이다.
--
--          Indeed, there are dozens of BNF-like notations and people
--          switch freely among them -- usually without bothering to say
--          which kind of BNF they're using, because there is no need to:
--          a rough-and-ready informal understanding is all that's
--          important.
-- 실제로 BNF와 비슷한 표기법은 수십 가지나 되며, 사람들은 어떤 변형을 쓰는지 굳이 밝히지 않고도
-- 자유롭게 오간다. 대략적인 생각만 공유하면 되는 상황에서는 그럴 필요가 없기 때문이다.
--
--     It's good to be comfortable with both sorts of notations: informal
--     ones for communicating between humans and formal ones for carrying
--     out implementations and proofs. *)
-- 사람끼리 뜻을 주고받을 때는 비형식 표기를, 구현하고 증명할 때는 형식 표기를 쓸 수 있도록 둘 다
-- 익혀 두면 좋다.
--
-- (* ================================================================= *)
-- (** ** Evaluation *)
-- ** 평가
--
-- (** _Evaluating_ an arithmetic expression produces a number. *)
-- 산술식을 _평가_하면 수가 나온다.
--
-- Fixpoint aeval (a : aexp) : nat :=
--   match a with
--   | ANum n => n
--   | APlus  a1 a2 => (aeval a1) + (aeval a2)
--   | AMinus a1 a2 => (aeval a1) - (aeval a2)
--   | AMult  a1 a2 => (aeval a1) * (aeval a2)
--   end.
--

def aeval : AExp → Nat
  | .num n => n
  | .plus a b => aeval a + aeval b
  | .minus a b => aeval a - aeval b
  | .mult a b => aeval a * aeval b

-- Example test_aeval1:
--   aeval (APlus (ANum 2) (ANum 2)) = 4.
-- Proof. reflexivity. Qed.
--
-- (** Similarly, evaluating a boolean expression yields a boolean. *)
-- 마찬가지로 불리언 식을 평가하면 불리언 값이 나온다.

example : aeval (.plus (.num 2) (.num 2)) = 4 := rfl

--
-- Fixpoint beval (b : bexp) : bool :=
--   match b with
--   | BTrue       => true
--   | BFalse      => false
--   | BEq a1 a2   => (aeval a1) =? (aeval a2)
--   | BNeq a1 a2  => negb ((aeval a1) =? (aeval a2))
--   | BLe a1 a2   => (aeval a1) <=? (aeval a2)
--   | BGt a1 a2   => negb ((aeval a1) <=? (aeval a2))
--   | BNot b1     => negb (beval b1)
--   | BAnd b1 b2  => andb (beval b1) (beval b2)
--   end.
--
-- (* ================================================================= *)
-- (** ** Optimization *)
-- ** 최적화

def beval : BExp → Bool
  | .tru => true
  | .fls => false
  | .eq a b => aeval a == aeval b
  | .ne a b => aeval a != aeval b
  | .le a b => decide (aeval a ≤ aeval b)
  | .gt a b => decide (aeval a > aeval b)
  | .not b => !(beval b)
  | .and b c => beval b && beval c

--
-- (** We haven't defined very much yet, but we can already get
--     some mileage out of the definitions.  Suppose we define a function
--     that takes an arithmetic expression and slightly simplifies it,
--     changing every occurrence of [0 + e] (i.e., [(APlus (ANum 0) e])
--     into just [e]. *)
-- 지금까지 정의한 것은 많지 않지만 벌써 활용할 곳이 있다. 산술식을 받아 조금 단순화하는 함수를
-- 정의해 보자. 이 함수는 [0 + e], 즉 [(APlus (ANum 0) e]가 나타날 때마다 이를 [e]로 바꾼다.
--
-- Fixpoint optimize_0plus (a:aexp) : aexp :=
--   match a with
--   | ANum n => ANum n
--   | APlus (ANum 0) e2 => optimize_0plus e2
--   | APlus  e1 e2 => APlus  (optimize_0plus e1) (optimize_0plus e2)
--   | AMinus e1 e2 => AMinus (optimize_0plus e1) (optimize_0plus e2)
--   | AMult  e1 e2 => AMult  (optimize_0plus e1) (optimize_0plus e2)
--   end.
--
-- (** To gain confidence that our optimization is doing the right
--     thing we can test it on some examples and see if the output looks
--     OK. *)
-- 몇 가지 예제로 최적화를 시험하고 출력이 적절해 보이는지 확인하면 함수가 의도대로 동작한다는
-- 확신을 조금 얻을 수 있다.
--

def optimize0plus : AExp → AExp
  | .num n => .num n
  | .plus a b =>
    if a = .num 0 then optimize0plus b else .plus (optimize0plus a) (optimize0plus b)
  | .minus a b => .minus (optimize0plus a) (optimize0plus b)
  | .mult a b => .mult (optimize0plus a) (optimize0plus b)

-- Example test_optimize_0plus:
--   optimize_0plus (APlus (ANum 2)
--                         (APlus (ANum 0)
--                                (APlus (ANum 0) (ANum 1))))
--   = APlus (ANum 2) (ANum 1).
-- Proof. reflexivity. Qed.
--

example : optimize0plus (.plus (.num 2) (.plus (.num 0) (.plus (.num 0) (.num 1)))) =
    .plus (.num 2) (.num 1) := rfl

-- (** But if we want to be certain the optimization is correct --
--     that evaluating an optimized expression _always_ gives the same
--     result as the original -- we should prove it! *)
-- 하지만 최적화된 식을 평가하면 _항상_ 원래 식과 같은 결과가 나온다고 확신하려면 이를 증명해야
-- 한다.
--
-- Theorem optimize_0plus_sound: forall a,
--   aeval (optimize_0plus a) = aeval a.
-- Proof.
--   intros a. induction a.
--   - (* ANum *) reflexivity.
--   - (* APlus *) destruct a1 eqn:Ea1.
--     + (* a1 = ANum n *) destruct n eqn:En.
--       * (* n = 0 *)  simpl. apply IHa2.
--       * (* n <> 0 *) simpl. rewrite IHa2. reflexivity.
--     + (* a1 = APlus a1_1 a1_2 *)
--       simpl. simpl in IHa1. rewrite IHa1.
--       rewrite IHa2. reflexivity.
--     + (* a1 = AMinus a1_1 a1_2 *)
--       simpl. simpl in IHa1. rewrite IHa1.
--       rewrite IHa2. reflexivity.
--     + (* a1 = AMult a1_1 a1_2 *)
--       simpl. simpl in IHa1. rewrite IHa1.
--       rewrite IHa2. reflexivity.
--   - (* AMinus *)
--     simpl. rewrite IHa1. rewrite IHa2. reflexivity.

theorem optimize0plus_sound (a : AExp) : aeval (optimize0plus a) = aeval a := by
  induction a with
  | num => rfl
  | minus a b ha hb => simp [optimize0plus, aeval, ha, hb]
  | mult a b ha hb => simp [optimize0plus, aeval, ha, hb]
  | plus a b ha hb =>
    by_cases hz : a = .num 0
    · subst a
      simp [optimize0plus, aeval, hb]
    · simp [optimize0plus, hz, aeval, ha, hb]

--   - (* AMult *)
--     simpl. rewrite IHa1. rewrite IHa2. reflexivity.  Qed.
--
-- (* ################################################################# *)
-- (** * Rocq Automation *)
-- * Rocq의 자동화
--
-- (** The amount of repetition in this last proof is a little
--     annoying.  And if either the language of arithmetic expressions or
--     the optimization being proved sound were significantly more
--     complex, it would start to be a real problem.
-- 방금 증명은 같은 과정이 조금 거슬릴 정도로 반복된다. 산술식 언어나 건전성을 증명할 최적화가
-- 지금보다 훨씬 복잡했다면 반복은 실제 문제가 되었을 것이다.
--
--     So far, we've been doing all our proofs using just a small handful
--     of Rocq's tactics and completely ignoring its powerful facilities
--     for constructing parts of proofs automatically.  This section
--     introduces some of these facilities, and we will see more over the
--     next several chapters.  Getting used to them will take some
--     energy -- Rocq's automation is a power tool -- but it will allow us
--     to scale up our efforts to more complex definitions and more
--     interesting properties without becoming overwhelmed by boring,
--     repetitive, low-level details. *)
-- 지금까지는 Rocq의 전술 몇 개만 써서 증명을 직접 작성했고, 증명의 일부를 자동으로 구성하는 기능은
-- 사용하지 않았다. 이 절에서는 그런 기능 몇 가지를 소개하고 이후 여러 장에서 더 살펴본다. Rocq의
-- 자동화는 강력해서 익히는 데도 노력이 들지만, 반복적인 세부 작업에 매달리지 않고 더 복잡한 정의와
-- 흥미로운 성질을 다룰 수 있게 해 준다.
--
-- (* ================================================================= *)
-- (** ** Tacticals *)
-- ** 전술 조합자
--
-- (** _Tacticals_ is Rocq's term for tactics that take other tactics as
--     arguments -- "higher-order tactics," if you will.  *)
-- Rocq는 다른 전술을 인자로 받는 전술을 _전술 조합자_라고 부른다. 말하자면 ‘고차 전술’이다.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** The [try] Tactical *)
-- *** [try] 조합자
--
-- (** If [T] is a tactic, then [try T] is a tactic that is just like [T]
--     except that, if [T] fails, [try T] _successfully_ does nothing at
--     all (rather than failing). *)
-- [T]가 전술이라면 [try T]는 [T]와 거의 같다. 단, [T]가 실패하면 [try T]는 아무것도 바꾸지 않고
-- _성공_한다.
-- Theorem silly1 : forall (P : Prop), P -> P.
-- Proof.
--   intros P HP.
--   try reflexivity. (* Plain [reflexivity] would have failed. *)
-- [reflexivity]만 사용했다면 실패했을 것이다.
--   apply HP. (* We can still finish the proof in some other way. *)
-- 다른 방식으로 증명을 마저 끝낼 수 있다.
-- Qed.
--
-- Theorem silly2 : forall ae, aeval ae = aeval ae.
-- Proof.
--     try reflexivity. (* This just does [reflexivity]. *)
-- 여기서는 [reflexivity]만 실행한다.
-- Qed.

theorem silly1 (p : Prop) (hp : p) : p := hp
theorem silly2 (a : AExp) : aeval a = aeval a := rfl

--
-- (** There is not much reason to use [try] in completely manual
--     proofs like these, but it is very useful for doing automated
--     proofs in conjunction with the [;] tactical, which we show
--     next. *)
-- 모든 단계를 직접 작성하는 이런 증명에는 [try]를 쓸 이유가 거의 없다. 하지만 다음에 볼 [;]
-- 조합자와 함께 사용하면 자동화에 매우 유용하다.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** The [;] Tactical (Simple Form) *)
-- *** [;] 조합자의 기본형
--
-- (** In its most common form, the [;] tactical takes two tactics as
--     arguments.  The compound tactic [T;T'] first performs [T] and then
--     performs [T'] on _each subgoal_ generated by [T]. *)
-- 가장 흔히 쓰는 형태에서 [;] 조합자는 두 전술을 인자로 받는다. [T;T']는 먼저 [T]를 실행한 뒤 [T]가
-- 만든 _각 하위 목표에_ [T']를 실행한다.
--
-- (** For example, consider the following trivial lemma: *)
-- 예를 들어 다음의 간단한 보조정리를 보자.
--
-- Lemma foo : forall n, 0 <=? n = true.
-- Proof.
--   intros.
--   destruct n.
--     (* Leaves two subgoals, which are discharged identically...  *)
-- 하위 목표 두 개가 남고, 둘 다 같은 방식으로 해결한다.
--     - (* n=0 *) simpl. reflexivity.
--     - (* n=Sn' *) simpl. reflexivity.
-- Qed.
--
-- (** We can simplify this proof using the [;] tactical: *)
-- [;] 조합자를 사용하면 증명을 다음과 같이 줄일 수 있다.
--
-- Lemma foo' : forall n, 0 <=? n = true.
-- Proof.
--   intros.
--   (* [destruct] the current goal *)
-- 현재 목표에 [destruct]를 적용하고,
--   destruct n;

theorem foo (n : Nat) : decide (0 ≤ n) = true := by simp

--   (* then [simpl] each resulting subgoal *)
-- 그 결과로 생긴 각 하위 목표에 [simpl]을 적용한 뒤,
--   simpl;
--   (* and do [reflexivity] on each resulting subgoal *)
-- 남은 각 하위 목표에 [reflexivity]를 적용한다.
--   reflexivity.
-- Qed.
--

theorem foo' (n : Nat) : decide (0 ≤ n) = true := by cases n <;> simp

-- (** Using [try] and [;] together, we can get rid of the repetition in
--     the proof that was bothering us a little while ago. *)
-- [try]와 [;]를 함께 쓰면 조금 전 최적화 증명에서 거슬렸던 반복을 없앨 수 있다.
--
-- Theorem optimize_0plus_sound': forall a,
--   aeval (optimize_0plus a) = aeval a.
-- Proof.
--   intros a.
--   induction a;
--     (* Most cases follow directly by the IH... *)
-- 대부분의 경우는 귀납 가설에서 바로 따른다.
--     try (simpl; rewrite IHa1; rewrite IHa2; reflexivity).
--     (* ... but the remaining cases -- ANum and APlus --
--        are different: *)
-- 다만 남은 ANum과 APlus의 경우는 다르다.
--   - (* ANum *) reflexivity.
--   - (* APlus *)
--     destruct a1 eqn:Ea1;
--       (* Again, most cases follow directly by the IH: *)
-- 이번에도 대부분의 경우는 귀납 가설에서 바로 따른다.
--       try (simpl; simpl in IHa1; rewrite IHa1;
--            rewrite IHa2; reflexivity).
--     (* The interesting case, on which the [try...]
--        does nothing, is when [e1 = ANum n]. In this
--        case, we have to destruct [n] (to see whether
--        the optimization applies) and rewrite with the
-- 따로 볼 것은 [e1 = ANum n]인 경우로, 여기서는 [try...]가 아무것도 하지 않는다. 최적화가
-- 적용되는지 알아보려면 [n]을 경우 분석한 뒤 해당 가설로 다시 써야 한다.
--        induction hypothesis. *)
--     + (* a1 = ANum n *) destruct n eqn:En;
--       simpl; rewrite IHa2; reflexivity.   Qed.
--
-- (** Rocq experts often use this "[...; try... ]" idiom after a tactic
--     like [induction] to take care of many similar cases all at once.
-- Rocq에 익숙한 사람들은 [induction] 같은 전술 뒤에 “[...; try... ]” 패턴을 자주 사용해 비슷한
-- 여러 경우를 한꺼번에 처리한다.

theorem optimize0plus_sound' (a : AExp) : aeval (optimize0plus a) = aeval a := by
  induction a with
  | num => rfl
  | plus a b ha hb =>
    by_cases hz : a = .num 0
    · subst a; simp [optimize0plus, aeval, hb]
    · simp [optimize0plus, hz, aeval, ha, hb]
  | minus a b ha hb | mult a b ha hb => simp [optimize0plus, aeval, ha, hb]

--     Indeed, this practice has an analog in informal proofs.  For
--     example, here is an informal proof of the optimization theorem
--     that matches the structure of the formal one:
-- 비형식적 증명에서도 비슷한 방법을 쓴다. 다음은 위 형식적 증명과 구조가 일치하는 최적화 정리의
-- 비형식적 증명이다.
--
--     _Theorem_: For all arithmetic expressions [a],
-- _정리_: 모든 산술식 [a]에 대해 다음 등식이 성립한다.
--
--        aeval (optimize_0plus a) = aeval a.
--
--     _Proof_: By induction on [a].  Most cases follow directly from the
--     IH.  The remaining cases are as follows:
-- _증명_: [a]에 대한 귀납법을 사용한다. 대부분의 경우는 귀납 가설에서 바로 따른다. 남은 경우는
-- 다음과 같다.
--
--       - Suppose [a = ANum n] for some [n].  We must show
-- - 어떤 [n]에 대해 [a = ANum n]이라고 하자. 보일 것은 다음과 같다.
--
--           aeval (optimize_0plus (ANum n)) = aeval (ANum n).
--
--         This is immediate from the definition of [optimize_0plus].
-- 이는 [optimize_0plus]의 정의에서 곧바로 따른다.
--
--       - Suppose [a = APlus a1 a2] for some [a1] and [a2].  We must
--         show
-- - 어떤 [a1]과 [a2]에 대해 [a = APlus a1 a2]라고 하자. 보일 것은 다음과 같다.
--
--           aeval (optimize_0plus (APlus a1 a2)) = aeval (APlus a1 a2).
--
--         Consider the possible forms of [a1].  For most of them,
--         [optimize_0plus] simply calls itself recursively for the
--         subexpressions and rebuilds a new expression of the same form
--         as [a1]; in these cases, the result follows directly from the
--         IH.
-- [a1]이 취할 수 있는 형태를 살펴보자. 대부분의 경우 [optimize_0plus]는 하위 식에 자신을
-- 재귀적으로 호출하고 [a1]과 형태가 같은 새 식을 만든다. 이때 결과는 귀납 가설에서 바로 따른다.
--
--         The interesting case is when [a1 = ANum n] for some [n].  If
--         [n = 0], then
-- 따로 볼 것은 어떤 [n]에 대해 [a1 = ANum n]인 경우다. [n = 0]이면 다음과 같다.
--
--           optimize_0plus (APlus a1 a2) = optimize_0plus a2
--
--         and the IH for [a2] is exactly what we need.  On the other
--         hand, if [n = S n'] for some [n'], then again [optimize_0plus]
--         simply calls itself recursively, and the result follows from
--         the IH.  [] *)
-- 이때는 [a2]에 대한 귀납 가설이 정확히 필요한 등식이다. 반대로 어떤 [n']에 대해 [n = S n']이면
-- [optimize_0plus]가 다시 단순히 재귀 호출을 하므로 결과는 귀납 가설에서 따른다. []
--
-- (** However, this proof can still be improved: the first case (for
--     [a = ANum n]) is very trivial -- even more trivial than the cases
--     that we said simply followed from the IH -- yet we have chosen to
--     write it out in full.  It would be better and clearer to drop it
--     and just say, at the top, "Most cases are either immediate or
--     direct from the IH.  The only interesting case is the one for
--     [APlus]..."  We can make the same improvement in our formal proof
--     too.  Here's how it looks: *)
-- 이 증명은 더 개선할 수 있다. 첫 번째 경우([a = ANum n])는 귀납 가설에서 바로 따른다고 생략한
-- 경우들보다도 자명한데, 오히려 전부 적었다. 이를 빼고 처음에 ‘대부분은 정의에서 즉시 성립하거나
-- 귀납 가설에서 바로 따른다. 따로 볼 것은 [APlus]뿐이다’라고 쓰면 더 명료하다. 형식적 증명도
-- 다음과 같이 개선할 수 있다.
--
-- Theorem optimize_0plus_sound'': forall a,
--   aeval (optimize_0plus a) = aeval a.
-- Proof.
--   intros a.
--   induction a;
--     (* Most cases follow directly by the IH *)
-- 대부분은 귀납 가설에서 바로 따른다.
--     try (simpl; rewrite IHa1; rewrite IHa2; reflexivity);
--     (* ... or are immediate by definition *)
-- 또는 정의에서 즉시 성립한다.
--     try reflexivity.
--   (* The interesting case is when a = APlus a1 a2. *)
-- 따로 볼 것은 a = APlus a1 a2인 경우다.
--   - (* APlus *)
--     destruct a1; try (simpl; simpl in IHa1; rewrite IHa1;
--                       rewrite IHa2; reflexivity).
--     + (* a1 = ANum n *) destruct n;
--       simpl; rewrite IHa2; reflexivity. Qed.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** The [;] Tactical (General Form) *)
-- *** [;] 조합자의 일반형
--

theorem optimize0plus_sound'' (a : AExp) : aeval (optimize0plus a) = aeval a := by
  induction a with
  | num => rfl
  | plus a b ha hb =>
    by_cases h : a = .num 0 <;> simp_all [optimize0plus, aeval]
  | minus a b ha hb | mult a b ha hb => simp [optimize0plus, aeval, ha, hb]

-- (** The [;] tactical also has a more general form than the simple
--     [T;T'] we've seen above.  If [T], [T1], ..., [Tn] are tactics,
--     then
-- [;] 조합자에는 앞에서 본 [T;T']보다 일반적인 형태도 있다. [T], [T1], ..., [Tn]이 전술이라면 다음
-- 식을 보자.
--
--       T; [T1 | T2 | ... | Tn]
--
--     is a tactic that first performs [T] and then performs [T1] on the
--     first subgoal generated by [T], performs [T2] on the second
--     subgoal, etc.
-- 먼저 [T]를 실행한 뒤, [T]가 만든 첫 번째 하위 목표에는 [T1]을, 두 번째에는 [T2]를 적용하는
-- 식이다.
--
--     So [T;T'] is just special notation for the case when all of the
--     [Ti]'s are the same tactic; i.e., [T;T'] is shorthand for:
-- 따라서 [T;T']는 모든 [Ti]가 같은 전술일 때 쓰는 특수한 표기다. 다음을 줄여 쓴 것이다.
--
--       T; [T' | T' | ... | T']
-- *)
--
-- (* ----------------------------------------------------------------- *)
-- (** *** The [repeat] Tactical *)
-- *** [repeat] 조합자
--
-- (** The [repeat] tactical takes another tactic and keeps applying this
--     tactic until it fails or until it succeeds but doesn't make any
--     progress.
-- [repeat]는 전술 하나를 받아 그 전술이 실패하거나 성공해도 더 이상 진전이 없을 때까지 반복해
-- 적용한다.
--
--     Here is an example proving that [10] is in a long list using
--     [repeat]. *)
-- 다음은 [repeat]를 사용해 긴 리스트에 [10]이 들어 있음을 증명하는 예다.
--
-- Theorem In10 : In 10 [1;2;3;4;5;6;7;8;9;10].
-- Proof.
--   repeat (try (left; reflexivity); right).
-- Qed.
--
-- (** The tactic [repeat T] never fails: if the tactic [T] doesn't apply
--     to the original goal, then repeat _succeeds_ without changing the
--     goal at all (i.e., it repeats zero times). *)
-- [repeat T]는 실패하지 않는다. 처음부터 [T]를 목표에 적용할 수 없으면 목표를 전혀 바꾸지 않고
-- _성공_한다. 즉, 반복 횟수가 0이다.
--
-- Theorem In10' : In 10 [1;2;3;4;5;6;7;8;9;10].
-- Proof.
--   repeat simpl.

theorem in10 : 10 ∈ ([1,2,3,4,5,6,7,8,9,10] : List Nat) := by decide

--   repeat (left; reflexivity).

theorem in10' : 10 ∈ ([1,2,3,4,5,6,7,8,9,10] : List Nat) := by
  repeat first | exact List.Mem.head _ | apply List.Mem.tail

--   repeat (right; try (left; reflexivity)).
-- Qed.
--
-- (** The tactic [repeat T] does not have any upper bound on the
--     number of times it applies [T].  If [T] is a tactic that _always_
--     succeeds (and makes progress), then repeat [T] will loop
--     forever. *)
-- [repeat T]가 [T]를 적용하는 횟수에는 상한이 없다. [T]가 _항상_ 성공하고 그때마다 상태를 바꾸면
-- [repeat T]는 영원히 반복된다.
--
-- Theorem repeat_loop : forall (m n : nat),
--   m + n = n + m.
-- Proof.
--   intros m n.
--   (* Uncomment the next line to see the infinite loop occur.  You will
--      then need to interrupt Rocq to make it listen to you again.  (In
--      Proof General, [C-c C-c] does this.) *)
-- 다음 줄의 주석을 해제해 무한 루프를 확인해 보라. Rocq가 다시 명령에 응답하려면 실행을 중단해야
-- 한다. Proof General에서는 [C-c C-c]를 누른다.
--   (* repeat rewrite Nat.add_comm. *)
-- Admitted.
--

theorem repeatLoop (m n : Nat) : m+n = n+m := Nat.add_comm m n

-- (** Wait -- did we just write an infinite loop in Rocq?!?!
-- 잠깐, 방금 Rocq에서 무한 루프를 작성한 걸까?
--
--     Sort of.
-- 어떤 의미에서는 그렇다.
--
--     While evaluation in Rocq's term language, Gallina, is guaranteed to
--     terminate, _tactic_ evaluation is not.  This does not affect Rocq's
--     logical consistency, however, since the job of [repeat] and other
--     tactics is to guide Rocq in constructing proofs; if the
--     construction process diverges (i.e., it does not terminate), this
--     simply means that we have failed to construct a proof at all, not
--     that we have constructed a bad proof. *)
-- Rocq의 항 언어인 Gallina에서는 평가가 반드시 종료하지만 _전술_ 실행에는 그런 보장이 없다. 그래도
-- Rocq의 논리적 일관성에는 영향을 주지 않는다. [repeat]를 비롯한 전술은 Rocq가 증명을 구성하도록
-- 안내한다. 그 과정이 발산해 종료하지 않으면 증명을 전혀 얻지 못했을 뿐, 잘못된 증명을 얻은 것은
-- 아니다.
--
-- (** **** Exercise: 3 stars, standard (optimize_0plus_b_sound)
-- **** 연습문제: 별 3개, 표준 (optimize_0plus_b_sound)
--
--     Since the [optimize_0plus] transformation doesn't change the value
--     of [aexp]s, we should be able to apply it to all the [aexp]s that
--     appear in a [bexp] without changing the [bexp]'s value.  Write a
--     function that performs this transformation on [bexp]s and prove
--     it is sound.  Use the tacticals we've just seen to make the proof
--     as short and elegant as possible. *)
-- [optimize_0plus] 변환은 [aexp]의 값을 바꾸지 않으므로 [bexp]에 나타나는 모든 [aexp]에 적용해도
-- [bexp]의 값은 그대로여야 한다. [bexp]에 이 변환을 적용하는 함수를 작성하고 건전성을 증명하라.
-- 방금 배운 전술 조합자로 가능한 한 짧고 명료하게 증명하라.
--
-- Fixpoint optimize_0plus_b (b : bexp) : bexp
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.

def optimize0plusB (b : BExp) : BExp := by sorry

--
-- Example optimize_0plus_b_test1:
--   optimize_0plus_b (BNot (BGt (APlus (ANum 0) (ANum 4)) (ANum 8))) =
--                    (BNot (BGt (ANum 4) (ANum 8))).
-- Proof. (* FILL IN HERE *) Admitted.
--

example : optimize0plusB (.not (.gt (.plus (.num 0) (.num 4)) (.num 8))) =
    .not (.gt (.num 4) (.num 8)) := by sorry

-- Example optimize_0plus_b_test2:
--   optimize_0plus_b (BAnd (BLe (APlus (ANum 0) (ANum 4)) (ANum 5)) BTrue) =
--                    (BAnd (BLe (ANum 4) (ANum 5)) BTrue).
-- Proof. (* FILL IN HERE *) Admitted.
--

example : optimize0plusB (.and (.le (.plus (.num 0) (.num 4)) (.num 5)) .tru) =
    .and (.le (.num 4) (.num 5)) .tru := by sorry

-- Theorem optimize_0plus_b_sound : forall b,
--   beval (optimize_0plus_b b) = beval b.
-- Proof.
--   (* FILL IN HERE *) Admitted.

theorem optimize0plusB_sound (b : BExp) : beval (optimize0plusB b) = beval b := by sorry

-- (** [] *)
--
-- (** **** Exercise: 4 stars, standard, optional (optimize)
-- **** 연습문제: 별 4개, 표준, 선택 (optimize)
--
--     _Design exercise_: The optimization implemented by our
--     [optimize_0plus] function is only one of many possible
--     optimizations on arithmetic and boolean expressions.  Write a more
--     sophisticated optimizer and prove it correct.  (You will probably
--     find it easiest to start small -- add just a single, simple
--     optimization and its correctness proof -- and build up
--     incrementally to something more interesting.)  *)
-- _설계 연습문제_: [optimize_0plus]는 산술식과 불리언 식에 적용할 수 있는 많은 최적화 중 하나다.
-- 더 정교한 최적화 함수를 작성하고 정확성을 증명하라. 간단한 최적화 하나와 그 증명부터 추가한 뒤
-- 차츰 확장해 가면 수월할 것이다.
--
-- (* FILL IN HERE
--
--     [] *)
--
def optimizeA (a : AExp) : AExp := by sorry
def optimizeB (b : BExp) : BExp := by sorry
theorem optimizeA_correct (a : AExp) : aeval (optimizeA a) = aeval a := by sorry
theorem optimizeB_correct (b : BExp) : beval (optimizeB b) = beval b := by sorry

-- (* ================================================================= *)
-- (** ** Defining New Tactics *)
-- ** 새 전술 정의하기
--
-- (** Rocq also provides facilities for "programming" in tactic
--     scripts.
-- Rocq에는 전술 스크립트 안에서 ‘프로그래밍’하는 기능도 있다.
--
--     The [Ltac] idiom illustrated below gives a handy way to define
--     "shorthand tactics" that bundle several tactics into a single
--     command.
-- 아래의 [Ltac] 패턴을 이용하면 여러 전술을 하나의 명령으로 묶는 ‘단축 전술’을 손쉽게 정의할 수
-- 있다.
--
--     Ltac also includes syntactic pattern-matching on the goal and
--     context, as well as general programming facilities.
-- Ltac는 일반적인 프로그래밍 기능뿐 아니라 목표와 문맥의 구문을 패턴으로 대조하는 기능도 제공한다.
--
--     It is useful for proof automation and there are several idioms for
--     programming with Ltac. Because it is a language style you might
--     not have seen before, a good reference is the textbook "Certified
--     Programming with dependent types" [CPDT], which is more advanced
--     that what we will need in this course, but is considered by many
--     the best reference for Ltac programming.
-- Ltac는 증명 자동화에 유용하고 자주 쓰는 프로그래밍 패턴도 여럿 있다. 익숙하지 않은 스타일의
-- 언어일 수 있으니 “Certified Programming with Dependent Types” [CPDT]를 참고하면 좋다. 이
-- 과정에서 필요한 것보다 심화된 책이지만 많은 사람이 Ltac 프로그래밍의 가장 좋은 참고서로 꼽는다.
--
--     Just for future reference: Rocq provides two other ways of defining
--     new tactics.  There is a [Tactic Notation] command that allows
--     defining new tactics with custom control over their concrete
--     syntax. And there is also a low-level API that can be used to
--     build tactics that directly manipulate Rocq's internal structures.
--     We will not need either of these for present purposes.
-- 나중을 위해 덧붙이면 Rocq에는 전술을 정의하는 방법이 두 가지 더 있다. [Tactic Notation] 명령을
-- 쓰면 새 전술의 구체 구문을 직접 정할 수 있다. 저수준 API로 Rocq의 내부 구조를 직접 조작하는
-- 전술을 만드는 방법도 있다. 여기서는 어느 쪽도 필요하지 않다.
--
--     Here's an example [Ltac] script called [invert]. *)
-- 다음은 [invert]라는 [Ltac] 스크립트다.
--
-- Ltac invert H :=
--   inversion H; subst; clear H.
--
/- Lean의 `injection`은 같은 생성자로 만든 두 값의 등식에서 인자들의 등식을
   끌어낸다. 남은 가설과 목표를 `simp_all`로 정리한다. -/
local macro "invert " h:ident : tactic =>
  `(tactic| injection $h <;> simp_all)

-- (** This defines a new tactic called [invert] that takes a hypothesis
--     [H] as an argument and performs the sequence of commands
--     [inversion H; subst; clear H]. This gives us quick way to do
--     inversion on evidence and constructors, rewrite with the generated
--     equations, and remove the redundant hypothesis at the end. *)
-- [invert]는 가설 [H]를 인자로 받아 [inversion H; subst; clear H]를 차례로 실행하는 새 전술이다.
-- 증거나 생성자를 역전 분석하고, 그 과정에서 얻은 등식으로 다시 쓴 뒤, 마지막에 필요 없어진
-- 가설까지 한꺼번에 제거한다.
--
-- Lemma invert_example1: forall {a b c: nat}, [a ;b] = [a;c] -> b = c.
--   intros.
--   invert H.
--   reflexivity.
-- Qed.
--
-- (* ================================================================= *)
-- (** ** The [lia] Tactic *)
-- ** [lia] 전술
--
-- (** The [lia] tactic implements a decision procedure for integer linear
--     arithmetic, a subset of propositional logic and arithmetic.
-- [lia]는 명제논리와 산술의 일부인 선형 정수 산술의 결정 절차를 구현한다.
--
--     If the goal is a universally quantified formula made out of
-- 다음 요소로 이루어진 전칭 한정식이 목표라고 하자.

theorem invert_example1 {a b c : Nat} (h : [a,b] = [a,c]) : b = c := by
  invert h

--
--       - numeric constants, addition ([+] and [S]), subtraction ([-]
--         and [pred]), and multiplication by constants (this is what
--         makes it Presburger arithmetic),
-- - 수 상수, 덧셈([+]와 [S]), 뺄셈([-]와 [pred]), 상수와의 곱셈. 곱셈을 이렇게 제한하기 때문에
-- 프레스버거 산술이다.
--
--       - equality ([=] and [<>]) and ordering ([<=] and [>]), and
-- - 동등·부등 관계([=], [<>])와 순서 관계([<=], [>])
--
--       - the logical connectives [/\], [\/], [~], and [->],
-- - 논리 연결자 [/\], [\/], [~], [->]
--
--     then invoking [lia] will either solve the goal or fail, meaning
--     that the goal is actually false.  (If the goal is _not_ of this
--     form, [lia] will fail.) *)
-- 이런 목표에 [lia]를 호출하면 목표를 해결하거나 실패한다. 여기서 실패는 목표가 실제로 거짓이라는
-- 뜻이다. (목표가 이런 형태가 _아니면_ [lia]가 실패한다.)
--
-- Example silly_presburger_example : forall m n o p,
--   m + n <= n + o /\ o + 3 = p + 3 ->
--   m <= p.
-- Proof.
--   intros. lia.
-- Qed.
--
-- Example add_comm__lia : forall m n,
--     m + n = n + m.
-- Proof.
--   intros. lia.
-- Qed.
--
-- Example add_assoc__lia : forall m n p,
--     m + (n + p) = m + n + p.
-- Proof.
--   intros. lia.
-- Qed.
--

theorem sillyPresburgerExample (m n o p : Nat) (h : m+n ≤ n+o ∧ o+3 = p+3) : m ≤ p := by omega
theorem add_comm_omega (m n : Nat) : m+n = n+m := by omega
theorem add_assoc_omega (m n p : Nat) : m+(n+p) = m+n+p := by omega

-- (** (Note the [From Stdlib Require Import Lia.] at the top of
--     this file, which makes [lia] available.) *)
-- (이 파일 맨 위의 [From Stdlib Require Import Lia.] 덕분에 [lia]가 사용 가능하다.)
--
-- (* ================================================================= *)
-- (** ** A Few More Handy Tactics *)
-- ** 그 밖의 유용한 전술
--
-- (** Finally, here are some miscellaneous tactics that you may find
--     convenient.
-- 마지막으로 알아 두면 편리한 전술을 몇 개 더 소개한다.
--
--      - [clear H]: Delete hypothesis [H] from the context.
-- - [clear H]: 문맥에서 가설 [H]를 제거한다.
--
--      - [subst x]: Given a variable [x], find an assumption [x = e] or
--        [e = x] in the context, replace [x] with [e] throughout the
--        context and current goal, and clear the assumption.
-- - [subst x]: 변수 [x]에 대해 문맥에서 [x = e]나 [e = x] 형태의 가정을 찾는다. 문맥 전체와 현재
-- 목표의 [x]를 [e]로 치환하고 해당 가정을 제거한다.
--
--      - [subst]: Substitute away _all_ assumptions of the form [x = e]
--        or [e = x] (where [x] is a variable).
-- - [subst]: [x]가 변수일 때 [x = e]나 [e = x] 형태의 가정을 _모두_ 치환해 없앤다.
--
--      - [rename... into...]: Change the name of a hypothesis in the
--        proof context.  For example, if the context includes a variable
--        named [x], then [rename x into y] will change all occurrences
--        of [x] to [y].
-- - [rename... into...]: 증명 문맥의 가설 이름을 바꾼다. 예를 들어 문맥에 변수 [x]가 있으면
-- [rename x into y]는 모든 [x]를 [y]로 바꾼다.
--
--      - [assumption]: Try to find a hypothesis [H] in the context that
--        exactly matches the goal; if one is found, solve the goal.
-- - [assumption]: 문맥에서 목표와 정확히 일치하는 가설 [H]를 찾아 목표를 해결한다.
--
--      - [contradiction]: Try to find a hypothesis [H] in the context
--        that is logically equivalent to [False].  If one is found,
--        solve the goal.
-- - [contradiction]: 문맥에서 [False]와 논리적으로 동치인 가설 [H]를 찾는다. 찾으면 목표를
-- 해결한다.
--
--      - [constructor]: Try to find a constructor [c] (from some
--        [Inductive] definition in the current environment) that can be
--        applied to solve the current goal.  If one is found, behave
--        like [apply c].
-- - [constructor]: 현재 환경의 [Inductive] 정의에서 목표에 적용할 수 있는 생성자 [c]를 찾는다.
-- 찾으면 [apply c]처럼 동작한다.
--
--     We'll see examples of all of these as we go along. *)
-- 이 전술들의 사용 예는 앞으로 차례로 보게 된다.
--
-- (* ################################################################# *)
-- (** * Evaluation as a Relation *)
-- * 관계로 표현한 평가
--
-- (** We have presented [aeval] and [beval] as functions defined by
--     [Fixpoint]s.  Another way to think about evaluation -- one that is
--     often more flexible -- is as a _relation_ between expressions and
--     their values.  This perspective leads to [Inductive] definitions
--     like the following... *)
-- 지금까지 [aeval]과 [beval]을 [Fixpoint]로 정의한 함수로 표현했다. 평가를 식과 값 사이의 _관계_로
-- 보는 방법도 있고, 이쪽이 더 유연할 때가 많다. 이런 관점에서는 다음과 같은 [Inductive] 정의가
-- 나온다.
--
-- Module aevalR_first_try.
--
-- Inductive aevalR : aexp -> nat -> Prop :=
--   | E_ANum (n : nat) :
--       aevalR (ANum n) n
--   | E_APlus (e1 e2 : aexp) (n1 n2 : nat) :
--       aevalR e1 n1 ->
--       aevalR e2 n2 ->
--       aevalR (APlus e1 e2) (n1 + n2)
--   | E_AMinus (e1 e2 : aexp) (n1 n2 : nat) :
--       aevalR e1 n1 ->
--       aevalR e2 n2 ->
--       aevalR (AMinus e1 e2) (n1 - n2)
--   | E_AMult (e1 e2 : aexp) (n1 n2 : nat) :
--       aevalR e1 n1 ->
--       aevalR e2 n2 ->
--       aevalR (AMult e1 e2) (n1 * n2).
--
namespace FirstTry

inductive AEvalR : AExp → Nat → Prop where
  | num : AEvalR (.num n) n
  | plus : AEvalR a x → AEvalR b y → AEvalR (.plus a b) (x + y)
  | minus : AEvalR a x → AEvalR b y → AEvalR (.minus a b) (x - y)
  | mult : AEvalR a x → AEvalR b y → AEvalR (.mult a b) (x * y)

-- Module HypothesisNames.
--
-- (** A small notational aside. We could also write the definition of
--     [aevalR] as follow, with explicit names for the hypotheses in each
--     case: *)
-- 표기에 관해 잠시 덧붙이자. 각 경우의 가설 이름을 명시해 [aevalR]을 다음과 같이 정의할 수도 있다.
--
-- Inductive aevalR : aexp -> nat -> Prop :=
--   | E_ANum (n : nat) :
--       aevalR (ANum n) n
--   | E_APlus (e1 e2 : aexp) (n1 n2 : nat)
--       (H1 : aevalR e1 n1)
--       (H2 : aevalR e2 n2) :
--       aevalR (APlus e1 e2) (n1 + n2)
--   | E_AMinus (e1 e2 : aexp) (n1 n2 : nat)
--       (H1 : aevalR e1 n1)
--       (H2 : aevalR e2 n2) :
--       aevalR (AMinus e1 e2) (n1 - n2)
--   | E_AMult (e1 e2 : aexp) (n1 n2 : nat)
--       (H1 : aevalR e1 n1)
--       (H2 : aevalR e2 n2) :
--       aevalR (AMult e1 e2) (n1 * n2).
--
-- (** This style gives us more control over the names that Rocq chooses
--     during proofs involving [aevalR], at the cost of making the
--     definition a little more verbose. *)
-- 이렇게 쓰면 정의가 조금 길어지지만, [aevalR]이 등장하는 증명에서 Rocq가 붙이는 이름을 더
-- 세밀하게 제어할 수 있다.
--
namespace HypothesisNames

inductive AEvalR : AExp → Nat → Prop where
  | num (n : Nat) : AEvalR (.num n) n
  | plus (h₁ : AEvalR a x) (h₂ : AEvalR b y) : AEvalR (.plus a b) (x + y)
  | minus (h₁ : AEvalR a x) (h₂ : AEvalR b y) : AEvalR (.minus a b) (x - y)
  | mult (h₁ : AEvalR a x) (h₂ : AEvalR b y) : AEvalR (.mult a b) (x * y)

end HypothesisNames

-- End HypothesisNames.
--
-- (** It will be convenient to have an infix notation for
--     [aevalR].  We'll write [e ==> n] to mean that arithmetic expression
--     [e] evaluates to value [n]. *)
-- [aevalR]에 중위 표기를 붙이면 편리하다. 산술식 [e]를 평가한 값이 [n]이라는 뜻으로 [e ==> n]이라고
-- 쓰겠다.
--
-- Notation "e '==>' n"
--          := (aevalR e n)
--             (at level 90, left associativity)
--          : type_scope.
--
local infix:50 " ==> " => AEvalR

example : AExp.plus (.num 2) (.num 2) ==> 4 := .plus .num .num

end FirstTry

-- End aevalR_first_try.
--
-- (** As we saw in our case study of regular expressions in
--     chapter [IndProp], Rocq provides a way to use this notation in
--     the definition of [aevalR] itself. *)
-- [IndProp]의 정규식 예에서 보았듯이, Rocq에서는 이 표기를 [aevalR]의 정의 안에서도 사용할 수
-- 있다.
--
-- Reserved Notation "e '==>' n" (at level 90, left associativity).
--
-- Inductive aevalR : aexp -> nat -> Prop :=
--   | E_ANum (n : nat) :
--       (ANum n) ==> n
--   | E_APlus (e1 e2 : aexp) (n1 n2 : nat) :
--       (e1 ==> n1) ->
--       (e2 ==> n2) ->
--       (APlus e1 e2)  ==> (n1 + n2)
--   | E_AMinus (e1 e2 : aexp) (n1 n2 : nat) :
--       (e1 ==> n1) ->
--       (e2 ==> n2) ->
--       (AMinus e1 e2) ==> (n1 - n2)
--   | E_AMult (e1 e2 : aexp) (n1 n2 : nat) :
--       (e1 ==> n1) ->
--       (e2 ==> n2) ->
--       (AMult e1 e2)  ==> (n1 * n2)
--
--   where "e '==>' n" := (aevalR e n) : type_scope.
--
-- (* ================================================================= *)
-- (** ** Inference Rule Notation *)
-- ** 추론 규칙 표기법
--

inductive AEvalR : AExp → Nat → Prop where
  | num : AEvalR (.num n) n
  | plus : AEvalR a x → AEvalR b y → AEvalR (.plus a b) (x+y)
  | minus : AEvalR a x → AEvalR b y → AEvalR (.minus a b) (x-y)
  | mult : AEvalR a x → AEvalR b y → AEvalR (.mult a b) (x*y)

-- (** In informal discussions, it is convenient to write the rules
--     for [aevalR] and similar relations in the more readable graphical
--     form of _inference rules_, where the premises above the line
--     justify the conclusion below the line.
-- 비형식적으로 논의할 때는 [aevalR]이나 비슷한 관계를 그림처럼 읽기 쉬운 _추론 규칙_으로 나타내면
-- 편리하다. 가로선 위의 전제들이 선 아래의 결론을 정당화한다.
--
--     For example, the constructor [E_APlus]...
-- 예를 들어 생성자 [E_APlus]를 보자.
--
--       | E_APlus : forall (e1 e2 : aexp) (n1 n2 : nat),
--           aevalR e1 n1 ->
--           aevalR e2 n2 ->
--           aevalR (APlus e1 e2) (n1 + n2)
--
--     ...can be written like this as an inference rule:
-- 추론 규칙으로 쓰면 다음과 같다.
--
--                                e1 ==> n1
--                                e2 ==> n2
--                          --------------------                (E_APlus)
--                          APlus e1 e2 ==> n1+n2
-- *)
--
-- (** Formally, there is nothing deep about inference rules: they
--     are just implications.
-- 형식적으로 보면 추론 규칙은 특별할 것 없이 함의일 뿐이다.
--
--     You can read the rule name on the right as the name of the
--     constructor and read each of the linebreaks between the premises
--     above the line (as well as the line itself) as [->].
-- 오른쪽의 규칙 이름은 생성자 이름으로 읽으면 된다. 가로선 위에서 전제들 사이의 줄바꿈과 가로선
-- 자체는 각각 [->]로 읽는다.
--
--     All the variables mentioned in the rule ([e1], [n1], etc.) are
--     implicitly bound by universal quantifiers at the beginning. (Such
--     variables are often called _metavariables_ to distinguish them
--     from the variables of the language we are defining.  At the
--     moment, our arithmetic expressions don't include variables, but
--     we'll soon be adding them.)
-- 규칙에 나오는 모든 변수([e1], [n1] 등)는 맨 앞의 전칭 한정자에 암묵적으로 묶인다. 정의 중인
-- 언어의 변수와 구별하기 위해 이를 _메타변수_라고 부르기도 한다. 지금 산술식에는 변수가 없지만 곧
-- 추가할 예정이다.
--
--     The whole collection of rules is understood as being wrapped in an
--     [Inductive] declaration.  In informal prose, this is sometimes
--     indicated by saying something like "Let [aevalR] be the smallest
--     relation closed under the following rules...". *)
-- 규칙 전체는 하나의 [Inductive] 선언으로 감싼 것으로 이해한다. 비형식적인 글에서는 이를 ‘[aevalR]을
-- 다음 규칙들에 대해 닫힌 가장 작은 관계라 하자’처럼 표현하기도 한다.
--
-- (** For example, we could define [==>] as the smallest relation
--     closed under these rules:
-- 예를 들어 [==>]를 다음 규칙들에 대해 닫힌 가장 작은 관계로 정의할 수 있다.
--
--                              -----------                               (E_ANum)
--                              ANum n ==> n
--
--                                e1 ==> n1
--                                e2 ==> n2
--                          --------------------                         (E_APlus)
--                          APlus e1 e2 ==> n1+n2
--
--                                e1 ==> n1
--                                e2 ==> n2
--                         ---------------------                        (E_AMinus)
--                         AMinus e1 e2 ==> n1-n2
--
--                                e1 ==> n1
--                                e2 ==> n2
--                          --------------------                         (E_AMult)
--                          AMult e1 e2 ==> n1*n2
-- *)
--
-- (** **** Exercise: 1 star, standard, optional (beval_rules)
-- **** 연습문제: 별 1개, 표준, 선택 (beval_rules)
--
--     Here, again, is the Rocq definition of the [beval] function:
-- [beval] 함수의 Rocq 정의를 다시 보자.
--
--   Fixpoint beval (e : bexp) : bool :=
--     match e with
--     | BTrue       => true
--     | BFalse      => false
--     | BEq a1 a2   => (aeval a1) =? (aeval a2)
--     | BNeq a1 a2  => negb ((aeval a1) =? (aeval a2))
--     | BLe a1 a2   => (aeval a1) <=? (aeval a2)
--     | BGt a1 a2   => negb ((aeval a1) <=? (aeval a2))
--     | BNot b      => negb (beval b)
--     | BAnd b1 b2  => andb (beval b1) (beval b2)
--     end.
--
--     Write out a corresponding definition of boolean evaluation as a
--     relation (in inference rule notation). *)
-- 이에 대응하는 불리언 평가 관계를 추론 규칙 표기법으로 작성하라.
-- (* FILL IN HERE *)
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_beval_rules : option (nat*string) := None.

def manual_grade_for_beval_rules : Option (Nat × String) := none
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Equivalence of the Definitions *)
-- ** 두 정의의 동치
--
-- (** It is straightforward to prove that the relational and functional
--     definitions of evaluation agree: *)
-- 평가를 관계로 정의한 것과 함수로 정의한 것이 일치한다는 점은 어렵지 않게 증명할 수 있다.
--
-- Theorem aevalR_iff_aeval : forall a n,
--   (a ==> n) <-> aeval a = n.
-- Proof.
--   split.
--   - (* -> *)
--     intros H.
--     induction H; simpl.
--     + (* E_ANum *)
--       reflexivity.
--     + (* E_APlus *)
--       rewrite IHaevalR1.  rewrite IHaevalR2.  reflexivity.
--     + (* E_AMinus *)
--       rewrite IHaevalR1.  rewrite IHaevalR2.  reflexivity.
--     + (* E_AMult *)
--       rewrite IHaevalR1.  rewrite IHaevalR2.  reflexivity.
--   - (* <- *)
--     generalize dependent n.
--     induction a;
--        simpl; intros; subst.
--     + (* ANum *)
--       apply E_ANum.
--     + (* APlus *)
--       apply E_APlus.
--       * apply IHa1. reflexivity.
--       * apply IHa2. reflexivity.
--     + (* AMinus *)
--       apply E_AMinus.
--       * apply IHa1. reflexivity.
--       * apply IHa2. reflexivity.
--     + (* AMult *)
--       apply E_AMult.
--       * apply IHa1. reflexivity.
--       * apply IHa2. reflexivity.
-- Qed.
--
-- (** Again, we can make the proof quite a bit shorter using some
--     tacticals. *)
-- 이번에도 전술 조합자를 사용하면 증명을 상당히 줄일 수 있다.
--
-- Theorem aevalR_iff_aeval' : forall a n,

theorem aevalR_iff_aeval (a : AExp) (n : Nat) : AEvalR a n ↔ aeval a = n := by
  constructor
  · intro h
    induction h <;> simp_all [aeval]
  · rintro rfl
    induction a with
    | num => exact .num
    | plus _ _ h k => exact .plus h k
    | minus _ _ h k => exact .minus h k
    | mult _ _ h k => exact .mult h k

--   (a ==> n) <-> aeval a = n.
-- Proof.
--   (* WORKED IN CLASS *)
--   split.
--   - (* -> *)
--     intros H; induction H; subst; reflexivity.
--   - (* <- *)
--     generalize dependent n.
--     induction a; simpl; intros; subst; constructor;
--        try apply IHa1; try apply IHa2; reflexivity.
-- Qed.
--
theorem aevalR_iff_aeval' (a : AExp) (n : Nat) : AEvalR a n ↔ aeval a = n := by
  constructor
  · intro h
    induction h <;> simp_all [aeval]
  · intro h
    subst n
    induction a <;> constructor <;> assumption

-- (** **** Exercise: 3 stars, standard (bevalR)
-- **** 연습문제: 별 3개, 표준 (bevalR)
--
--     Write a relation [bevalR] in the same style as
--     [aevalR], and prove that it is equivalent to [beval]. *)
-- [aevalR]과 같은 방식으로 관계 [bevalR]을 작성하고 [beval]과 동치임을 증명하라.
--
-- Reserved Notation "e '==>b' b" (at level 90, left associativity).
-- Inductive bevalR: bexp -> bool -> Prop :=
-- (* FILL IN HERE *)
-- where "e '==>b' b" := (bevalR e b) : type_scope
-- .
--
-- Lemma bevalR_iff_beval : forall b bv,
--   b ==>b bv <-> beval b = bv.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--

def BEvalR : BExp → Bool → Prop := by sorry
theorem bevalR_iff_beval (b : BExp) (v : Bool) : BEvalR b v ↔ beval b = v := by sorry

-- End AExp.

end Closed

--
-- (* ================================================================= *)
-- (** ** Computational vs. Relational Definitions *)
-- ** 계산에 의한 정의와 관계에 의한 정의
--
-- (** For the definitions of evaluation for arithmetic and boolean
--     expressions, the choice of whether to use functional or relational
--     definitions is mainly a matter of taste: either way works fine.
-- 산술식과 불리언 식의 평가를 정의할 때는 함수와 관계 중 어느 것을 쓸지가 주로 취향의 문제다. 두
-- 방법 모두 잘 동작한다.
--
--     However, there are many situations where relational definitions of
--     evaluation work much better than functional ones.  *)
-- 하지만 평가를 함수보다 관계로 정의하는 편이 훨씬 나은 상황도 많다.
--
-- Module aevalR_division.
--
-- (** For example, suppose that we wanted to extend the arithmetic
--     operations with division: *)
-- 예를 들어 산술 연산에 나눗셈을 추가하고 싶다고 하자.
--
-- Inductive aexp : Type :=
--   | ANum (n : nat)
--   | APlus (a1 a2 : aexp)
--   | AMinus (a1 a2 : aexp)
--   | AMult (a1 a2 : aexp)
--   | ADiv (a1 a2 : aexp).         (* <--- NEW *)
--
-- (** Extending the definition of [aeval] to handle this new
--     operation would not be straightforward (what should we return as
--     the result of [ADiv (ANum 5) (ANum 0)]?).  But extending [aevalR]
--     is very easy. *)
-- 이 연산까지 처리하도록 [aeval]을 확장하기는 간단하지 않다. [ADiv (ANum 5) (ANum 0)]의 결과로
-- 무엇을 반환해야 할까? 반면 [aevalR]은 쉽게 확장할 수 있다.
--
-- Reserved Notation "e '==>' n"
--                   (at level 90, left associativity).
--
-- Inductive aevalR : aexp -> nat -> Prop :=
--   | E_ANum (n : nat) :
--       (ANum n) ==> n
--   | E_APlus (a1 a2 : aexp) (n1 n2 : nat) :
--       (a1 ==> n1) -> (a2 ==> n2) -> (APlus a1 a2) ==> (n1 + n2)
--   | E_AMinus (a1 a2 : aexp) (n1 n2 : nat) :
--       (a1 ==> n1) -> (a2 ==> n2) -> (AMinus a1 a2) ==> (n1 - n2)
--   | E_AMult (a1 a2 : aexp) (n1 n2 : nat) :
--       (a1 ==> n1) -> (a2 ==> n2) -> (AMult a1 a2) ==> (n1 * n2)
--   | E_ADiv (a1 a2 : aexp) (n1 n2 n3 : nat) :          (* <----- NEW *)
--       (a1 ==> n1) -> (a2 ==> n2) -> (n2 > 0) ->
--       (mult n2 n3 = n1) -> (ADiv a1 a2) ==> n3
--
-- where "a '==>' n" := (aevalR a n) : type_scope.
--
-- (** Notice that this evaluation relation corresponds to a _partial_
--     function: There are some inputs for which it does not specify an
--     output. *)
-- 이 평가 관계는 _부분 함수_에 해당한다. 어떤 입력에는 출력이 정해져 있지 않다.
--
-- End aevalR_division.

namespace Division
inductive Expr where
  | num (n : Nat)
  | plus (l r : Expr)
  | minus (l r : Expr)
  | mult (l r : Expr)
  | div (l r : Expr)

inductive Eval : Expr → Nat → Prop where
  | num : Eval (.num n) n
  | plus : Eval a x → Eval b y → Eval (.plus a b) (x+y)
  | minus : Eval a x → Eval b y → Eval (.minus a b) (x-y)
  | mult : Eval a x → Eval b y → Eval (.mult a b) (x*y)
  | div : Eval a x → Eval b y → 0 < y → y*z = x → Eval (.div a b) z
end Division

--
-- Module aevalR_extended.
--
-- (** Or suppose that we want to extend the arithmetic operations
--     by a nondeterministic number generator [any] that, when evaluated,
--     may yield any number.
-- 또는 평가할 때 임의의 수를 낼 수 있는 비결정적 수 생성기 [any]를 산술 연산에 추가한다고 하자.
--
--     (Note that this is not the same as making a _probabilistic_ choice
--     among all possible numbers -- we're not specifying any particular
--     probability distribution for the results, just saying what results
--     are _possible_.) *)
-- (모든 수 중 하나를 _확률적으로_ 고른다는 뜻은 아니다. 결과의 확률분포를 지정하지 않고 어떤
-- 결과들이 _가능한지_만 말한다.)
--
-- Reserved Notation "e '==>' n" (at level 90, left associativity).
--
-- Inductive aexp : Type :=
--   | AAny                           (* <--- NEW *)
--   | ANum (n : nat)
--   | APlus (a1 a2 : aexp)
--   | AMinus (a1 a2 : aexp)
--   | AMult (a1 a2 : aexp).
--
-- (** Again, extending [aeval] would be tricky, since now
--     evaluation is _not_ a deterministic function from expressions to
--     numbers; but extending [aevalR] is no problem... *)
-- 이제 평가는 식에서 수로 가는 결정적 함수가 _아니므로_ [aeval]을 확장하기가 까다롭다. 하지만
-- [aevalR]은 여전히 쉽게 확장할 수 있다.
--
-- Inductive aevalR : aexp -> nat -> Prop :=
--   | E_Any (n : nat) :
--       AAny ==> n                        (* <--- NEW *)
--   | E_ANum (n : nat) :
--       (ANum n) ==> n
--   | E_APlus (a1 a2 : aexp) (n1 n2 : nat) :
--       (a1 ==> n1) -> (a2 ==> n2) -> (APlus a1 a2) ==> (n1 + n2)
--   | E_AMinus (a1 a2 : aexp) (n1 n2 : nat) :
--       (a1 ==> n1) -> (a2 ==> n2) -> (AMinus a1 a2) ==> (n1 - n2)
--   | E_AMult (a1 a2 : aexp) (n1 n2 : nat) :
--       (a1 ==> n1) -> (a2 ==> n2) -> (AMult a1 a2) ==> (n1 * n2)
--
-- where "a '==>' n" := (aevalR a n) : type_scope.
--
-- End aevalR_extended.

namespace Nondeterministic
inductive Expr where
  | any
  | num (n : Nat)
  | plus (l r : Expr)
  | minus (l r : Expr)
  | mult (l r : Expr)
inductive Eval : Expr → Nat → Prop where
  | any : Eval .any n
  | num : Eval (.num n) n
  | plus : Eval a x → Eval b y → Eval (.plus a b) (x+y)
  | minus : Eval a x → Eval b y → Eval (.minus a b) (x-y)
  | mult : Eval a x → Eval b y → Eval (.mult a b) (x*y)
end Nondeterministic

--
-- (** At this point you maybe wondering: Which of these styles
--     should I use by default?
-- 그렇다면 평소에는 어느 방식을 사용하는 것이 좋을까?
--
--     In the examples we've just seen, relational definitions turned out
--     to be more useful than functional ones.  For situations like
--     these, where the thing being defined is not easy to express as a
--     function, or indeed where it is _not_ a function, there is no real
--     choice.  But what about when both styles are workable?
-- 방금 본 예에서는 함수보다 관계로 정의하는 편이 더 유용했다. 정의하려는 것을 함수로 표현하기
-- 어렵거나 실제로 함수가 _아닌_ 경우에는 선택의 여지가 별로 없다. 그렇다면 두 방법이 모두 가능할
-- 때는 어떨까?
--
--     One point in favor of relational definitions is that they can be
--     more elegant and easier to understand.
-- 관계로 정의하는 쪽이 더 간결하고 이해하기 쉬울 때가 있다는 점이 한 가지 장점이다.
--
--     Another is that Rocq automatically generates nice inversion and
--     induction principles from [Inductive] definitions.
-- 또 [Inductive] 정의로부터 Rocq가 유용한 역전 원리와 귀납 원리를 자동으로 만들어 준다.
--
--     On the other hand, functional definitions can often be more
--     convenient:
-- 반면 함수로 정의하는 것이 더 편리한 경우도 많다.
--      - Functions are automatically deterministic and total; for a
--        relational definition, we have to _prove_ these properties
--        explicitly if we need them.
-- - 함수라면 결정성과 전역성은 자동으로 성립한다. 관계로 정의했을 때 이 성질들이 필요하다면 따로
-- _증명_해야 한다.
--      - With functions we can also take advantage of Rocq's computation
--        mechanism to simplify expressions during proofs.
-- - 함수는 증명 도중 Rocq의 계산 기능으로 식을 단순화할 수 있다.
--
--     Furthermore, functions can be directly "extracted" from Gallina to
--     executable code in OCaml or Haskell.
-- 또 Gallina 함수는 OCaml이나 Haskell에서 실행할 수 있는 코드로 직접 ‘추출’할 수 있다.
--
--     Ultimately, the choice often comes down to either the specifics of
--     a particular situation or simply a question of taste.  Indeed, in
--     large Rocq developments it is common to see a definition given in
--     _both_ functional and relational styles, plus a lemma stating that
--     the two coincide, allowing further proofs to switch from one point
--     of view to the other at will. *)
-- 결국 구체적인 상황이나 취향에 따라 선택하는 경우가 많다. 큰 Rocq 프로젝트에서는 같은 개념을
-- 함수와 관계 _두 방식으로 모두_ 정의하고 둘의 일치를 보이는 보조정리를 둬서 후속 증명에서 필요에
-- 따라 관점을 바꾸기도 한다.
--
-- (* ################################################################# *)
-- (** * Expressions With Variables *)
-- * 변수가 있는 식
--
-- (** Let's return to defining Imp, where the next thing we need to do
--     is to enrich our arithmetic and boolean expressions with
--     variables.
-- 다시 Imp의 정의로 돌아가자. 다음 단계는 산술식과 불리언 식에 변수를 추가하는 것이다.
--
--     To keep things simple, we'll assume that all variables are global
--     and that they only hold numbers. *)
-- 단순하게 하기 위해 모든 변수는 전역 변수이고 수만 저장한다고 가정한다.
--
-- (* ================================================================= *)
-- (** ** States *)
-- ** 상태
--
-- (** Since we'll want to look variables up to find out their current
--     values, we'll use total maps from the [Maps] chapter.
-- 변수를 조회해 현재 값을 알아내야 하므로 [Maps] 장의 전체 맵(total map)을 사용한다.
--
--     A _machine state_ (or just _state_) represents the current values
--     of all variables at some point in the execution of a program. *)
-- _기계 상태_(줄여서 _상태_)는 프로그램 실행 중 한 시점에서 모든 변수의 현재 값을 나타낸다.
--
-- (** For simplicity, we assume that the state is defined for
--     _all_ variables, even though any given program is only able to
--     mention a finite number of them.  Because each variable stores a
--     natural number, we can represent the state as a total map from
--     strings (variable names) to [nat], and will use [0] as default
--     value in the store. *)
-- 프로그램 하나에 등장할 수 있는 변수는 유한하지만 편의상 상태는 _모든_ 변수에 대해 정의된다고
-- 가정한다. 각 변수가 자연수를 저장하므로 상태는 문자열(변수 이름)에서 [nat]로 가는 전체 맵으로
-- 표현한다. 저장소의 기본값은 [0]이다.
--
-- Definition state := total_map nat.

abbrev State := String → Nat
def update (st : State) (x : String) (n : Nat) : State :=
  fun y => if y = x then n else st y

--
-- (* ================================================================= *)
-- (** ** Syntax  *)
-- ** 구문
--
-- (** We can add variables to the arithmetic expressions we had before
--     simply by including one more constructor: *)
-- 앞에서 만든 산술식에 생성자 하나만 추가하면 변수를 넣을 수 있다.
--
-- Inductive aexp : Type :=
--   | ANum (n : nat)
--   | AId (x : string)              (* <--- NEW *)
--   | APlus (a1 a2 : aexp)
--   | AMinus (a1 a2 : aexp)
--   | AMult (a1 a2 : aexp).
--
-- (** Defining a few variable names as notational shorthands will make
--     examples easier to read: *)
-- 예제를 읽기 쉽게 변수 이름 몇 개를 약칭으로 정의하자.
--
-- Definition W : string := "W".
-- Definition X : string := "X".
-- Definition Y : string := "Y".
-- Definition Z : string := "Z".

inductive AExp where
  | num (n : Nat)
  | id (x : String)
  | plus (l r : AExp)
  | minus (l r : AExp)
  | mult (l r : AExp)
  deriving Repr, DecidableEq

def W := "W"
def X := "X"
def Y := "Y"
def Z := "Z"

--
-- (** (This convention for naming program variables ([X], [Y],
--     [Z]) clashes a bit with our earlier use of uppercase letters for
--     types.  Since we're not using polymorphism heavily in the chapters
--     developed to Imp, this overloading should not cause confusion.) *)
-- (프로그램 변수에 [X], [Y], [Z]처럼 대문자를 쓰는 관례는 앞에서 타입에 대문자를 쓰던 관례와 조금
-- 겹친다. Imp를 다루는 장들에서는 다형성을 많이 사용하지 않으므로 혼란은 없을 것이다.)
--
-- (** The definition of [bexp]s is unchanged (except that it now refers
--     to the new [aexp]s): *)
-- [bexp]의 정의는 이제 새 [aexp]를 가리킨다는 점만 빼면 그대로다.
--
-- Inductive bexp : Type :=
--   | BTrue
--   | BFalse
--   | BEq (a1 a2 : aexp)
--   | BNeq (a1 a2 : aexp)
--   | BLe (a1 a2 : aexp)
--   | BGt (a1 a2 : aexp)
--   | BNot (b : bexp)
--   | BAnd (b1 b2 : bexp).
--
-- (* ================================================================= *)
-- (** ** Notations *)
-- ** 표기법

inductive BExp where
  | tru | fls
  | eq (l r : AExp)
  | ne (l r : AExp)
  | le (l r : AExp)
  | gt (l r : AExp)
  | not (b : BExp)
  | and (l r : BExp)
  deriving Repr, DecidableEq

--
-- (** To make Imp programs easier to read and write, we introduce some
--     notations and implicit coercions.  *)
-- Imp 프로그램을 읽고 쓰기 쉽도록 표기법과 암묵적 타입 변환을 도입한다.
--
-- (** You do not need to understand exactly what these declarations do.
-- 각 선언이 정확히 무슨 일을 하는지까지 이해할 필요는 없다.
--
--     Briefly, though:
-- 간단히 설명하면 다음과 같다.
--        - The [Coercion] declaration stipulates that a function (or
--          constructor) can be implicitly used by the type system to
--          coerce a value of the input type to a value of the output
--          type.  For instance, the coercion declaration for [AId]
--          allows us to use plain strings when an [aexp] is expected;
--          the string will implicitly be wrapped with [AId].
-- - [Coercion]은 입력 타입의 값을 출력 타입의 값으로 변환할 때 타입 시스템이 지정된 함수나
-- 생성자를 암묵적으로 사용해도 된다고 선언한다. 예를 들어 [AId]의 변환 선언 덕분에 [aexp]가 필요한
-- 자리에 문자열을 쓸 수 있다. 문자열은 자동으로 [AId]에 감싸진다.
--        - [Declare Custom Entry com] tells Rocq to create a new "custom
--          grammar" for parsing Imp expressions and programs. The first
--          notation declaration after this tells Rocq that anything
--          between [<{] and [}>] should be parsed using the Imp
--          grammar. Again, it is not necessary to understand the
--          details, but it is important to recognize that we are
--          defining _new_ interpretations for some familiar operators
--          like [+], [-], [*], [=], [<=], etc., when they occur between
--          [<{] and [}>]. *)
-- - [Declare Custom Entry com]은 Imp 식과 프로그램을 파싱할 새 ‘사용자 정의 문법’을 만들라고
-- Rocq에 지시한다. 그 다음 첫 번째 표기 선언은 [<{]와 [}>] 사이의 내용을 Imp 문법으로 해석하게
-- 한다. 세부 사항을 알 필요는 없지만 [+], [-], [*], [=], [<=]처럼 익숙한 연산자도 [<{]와 [}>]
-- 사이에서는 _새로운_ 의미로 해석된다는 점을 기억하자.
--
-- Coercion AId : string >-> aexp.
-- Coercion ANum : nat >-> aexp.
--
-- Declare Custom Entry com.
-- Declare Scope com_scope.
--
-- Notation "<{ e }>" := e
--   (e custom com, format "'[hv' <{ '/  ' '[v' e ']' '/' }> ']'") : com_scope.
--
-- Notation "( x )" := x (in custom com, x at level 99).
-- Notation "x" := x (in custom com at level 0, x constr at level 0).
--
-- Notation "f x .. y" := (.. (f x) .. y)
--                   (in custom com at level 0, only parsing,
--                   f constr at level 0, x constr at level 1,
--                       y constr at level 1).
-- Notation "x + y"   := (APlus x y) (in custom com at level 50, left associativity).
-- Notation "x - y"   := (AMinus x y) (in custom com at level 50, left associativity).
-- Notation "x * y"   := (AMult x y) (in custom com at level 40, left associativity).
-- Notation "'true'"  := true (at level 1).
-- Notation "'true'"  := BTrue (in custom com at level 0).
-- Notation "'false'" := false (at level 1).
-- Notation "'false'" := BFalse (in custom com at level 0).
-- Notation "x <= y"  := (BLe x y) (in custom com at level 70, no associativity).
-- Notation "x > y"   := (BGt x y) (in custom com at level 70, no associativity).
-- Notation "x = y"   := (BEq x y) (in custom com at level 70, no associativity).
-- Notation "x <> y"  := (BNeq x y) (in custom com at level 70, no associativity).
-- Notation "x && y"  := (BAnd x y) (in custom com at level 80, left associativity).
-- Notation "'~' b"   := (BNot b) (in custom com at level 75, right associativity).
--
instance : Coe String AExp := ⟨AExp.id⟩
instance : Coe Nat AExp := ⟨AExp.num⟩

/- 별도의 문법 범주에서 Imp의 우선순위를 정한다. 꺾쇠 안의 `X`, `Y`는
   Lean에서 정의한 문자열 상수이고 숫자 리터럴은 `AExp.num`이 된다. -/
declare_syntax_cat lfImpArith
syntax:max num : lfImpArith
syntax:max ident : lfImpArith
syntax:max str : lfImpArith
syntax:max "(" lfImpArith ")" : lfImpArith
syntax:65 lfImpArith:65 " + " lfImpArith:66 : lfImpArith
syntax:65 lfImpArith:65 " - " lfImpArith:66 : lfImpArith
syntax:70 lfImpArith:70 " * " lfImpArith:71 : lfImpArith

scoped syntax "[ImpA|" lfImpArith "]" : term
macro_rules
  | `([ImpA| $n:num]) => `(AExp.num $n)
  | `([ImpA| $x:ident]) => `(($x : AExp))
  | `([ImpA| $x:str]) => `(AExp.id $x)
  | `([ImpA| ($a)]) => `([ImpA| $a])
  | `([ImpA| $a + $b]) => `(AExp.plus [ImpA| $a] [ImpA| $b])
  | `([ImpA| $a - $b]) => `(AExp.minus [ImpA| $a] [ImpA| $b])
  | `([ImpA| $a * $b]) => `(AExp.mult [ImpA| $a] [ImpA| $b])

declare_syntax_cat lfImpBool
syntax:max ident : lfImpBool
syntax:50 lfImpArith:51 " = " lfImpArith:51 : lfImpBool
syntax:50 lfImpArith:51 " ≠ " lfImpArith:51 : lfImpBool
syntax:50 lfImpArith:51 " ≤ " lfImpArith:51 : lfImpBool
syntax:50 lfImpArith:51 " > " lfImpArith:51 : lfImpBool
syntax:40 "¬ " lfImpBool:40 : lfImpBool
syntax:35 lfImpBool:35 " && " lfImpBool:36 : lfImpBool
syntax:max "(" lfImpBool ")" : lfImpBool

scoped syntax "[ImpB|" lfImpBool "]" : term
macro_rules
  | `([ImpB| true]) => `(BExp.tru)
  | `([ImpB| false]) => `(BExp.fls)
  | `([ImpB| $a:lfImpArith = $b:lfImpArith]) => `(BExp.eq [ImpA| $a] [ImpA| $b])
  | `([ImpB| $a:lfImpArith ≠ $b:lfImpArith]) => `(BExp.ne [ImpA| $a] [ImpA| $b])
  | `([ImpB| $a:lfImpArith ≤ $b:lfImpArith]) => `(BExp.le [ImpA| $a] [ImpA| $b])
  | `([ImpB| $a:lfImpArith > $b:lfImpArith]) => `(BExp.gt [ImpA| $a] [ImpA| $b])
  | `([ImpB| ¬ $b]) => `(BExp.not [ImpB| $b])
  | `([ImpB| $b && $c]) => `(BExp.and [ImpB| $b] [ImpB| $c])
  | `([ImpB| ($b)]) => `([ImpB| $b])

-- Open Scope com_scope.
--
-- (** We can now write [3 + (X * 2)] instead  of [APlus 3 (AMult X 2)],
--     and [true && ~(X <= 4)] instead of [BAnd true (BNot (BLe X 4))]. *)
-- 이제 [APlus 3 (AMult X 2)] 대신 [3 + (X * 2)]를, [BAnd true (BNot (BLe X 4))] 대신
-- [true && ~(X <= 4)]를 쓸 수 있다.
--
-- Definition example_aexp : aexp := <{ 3 + (X * 2) }>.
-- Definition example_bexp : bexp := <{ true && ~(X <= 4) }>.
--
-- (* ================================================================= *)

def exampleAExp : AExp := [ImpA| 3 + X * 2]
def exampleBExp : BExp := [ImpB| true && ¬(X ≤ 4)]

-- (** ** Evaluation *)
-- ** 평가
--
-- (** The arith and boolean evaluators must now be extended to
--     handle variables in the obvious way, taking a state [st] as an
--     extra argument: *)
-- 산술식과 불리언 식의 평가기는 변수 값을 읽을 수 있도록 상태 [st]를 추가 인자로 받게 확장한다.
--
-- Fixpoint aeval (st : state) (* <--- NEW *)
--                (a : aexp) : nat :=
--   match a with
--   | ANum n => n
--   | AId x => st x                                (* <--- NEW *)
--   | <{a1 + a2}> => (aeval st a1) + (aeval st a2)
--   | <{a1 - a2}> => (aeval st a1) - (aeval st a2)
--   | <{a1 * a2}> => (aeval st a1) * (aeval st a2)
--   end.
--

def aeval (st : State) : AExp → Nat
  | .num n => n
  | .id x => st x
  | .plus a b => aeval st a + aeval st b
  | .minus a b => aeval st a - aeval st b
  | .mult a b => aeval st a * aeval st b

-- Fixpoint beval (st : state) (* <--- NEW *)
--                (b : bexp) : bool :=
--   match b with
--   | <{true}>      => true
--   | <{false}>     => false
--   | <{a1 = a2}>   => (aeval st a1) =? (aeval st a2)
--   | <{a1 <> a2}>  => negb ((aeval st a1) =? (aeval st a2))
--   | <{a1 <= a2}>  => (aeval st a1) <=? (aeval st a2)
--   | <{a1 > a2}>   => negb ((aeval st a1) <=? (aeval st a2))
--   | <{~ b1}>      => negb (beval st b1)
--   | <{b1 && b2}>  => andb (beval st b1) (beval st b2)
--   end.
--
-- (** We can use our notation for total maps in the specific case of
--     states -- i.e., we write the empty state as [(__ !-> 0)]. *)
-- 전체 맵의 표기를 상태에도 사용할 수 있다. 예를 들어 빈 상태는 [(__ !-> 0)]이다.
--
-- Definition empty_st := (__ !-> 0).

def beval (st : State) : BExp → Bool
  | .tru => true
  | .fls => false
  | .eq a b => aeval st a == aeval st b
  | .ne a b => aeval st a != aeval st b
  | .le a b => decide (aeval st a ≤ aeval st b)
  | .gt a b => decide (aeval st a > aeval st b)
  | .not b => !(beval st b)
  | .and b c => beval st b && beval st c

def emptyState : State := fun _ => 0

--
-- (** Also, we can add a notation for a "singleton state" with just one
--     variable bound to a value. *)
-- 변수 하나에만 값을 바인딩한 ‘단일 원소 상태’를 나타내는 표기도 추가할 수 있다.
-- Notation "x '!->' v" := (x !-> v ; empty_st) (at level 100, right associativity).
--
-- Example aexp1 :
--     aeval (X !-> 5) <{ 3 + (X * 2) }>
--   = 13.
-- Proof. reflexivity. Qed.
-- Example aexp2 :
--     aeval (X !-> 5 ; Y !-> 4) <{ Z + (X * Y) }>
--   = 20.
-- Proof. reflexivity. Qed.
--
-- Example bexp1 :
--     beval (X !-> 5) <{ true && ~(X <= 4) }>
--   = true.
-- Proof. reflexivity. Qed.
--

example : aeval (update emptyState X 5) exampleAExp = 13 := rfl
example : aeval (update (update emptyState Y 4) X 5) (.plus (.id Z) (.mult (.id X) (.id Y))) = 20 := rfl
example : beval (update emptyState X 5) exampleBExp = true := rfl

-- (* ################################################################# *)
-- (** * Commands *)
-- * 명령
--
-- (** Now we are ready to define the syntax and behavior of Imp
--     _commands_ (or _statements_). *)
-- 이제 Imp의 _명령_(또는 _문장_)의 구문과 동작을 정의할 준비가 되었다.
--
-- (* ================================================================= *)
-- (** ** Syntax *)
-- ** 구문
--
-- (** Informally, commands [c] are described by the following BNF
--     grammar.
-- 명령 [c]의 형태는 비형식적으로 다음 BNF 문법으로 나타낼 수 있다.
--
--      c := skip
--         | x := a
--         | c ; c
--         | if b then c else c end
--         | while b do c end
-- *)
--
-- (** Here is the formal definition of the abstract syntax of
--     commands: *)
-- 명령의 추상 구문을 형식적으로 정의하면 다음과 같다.
--
-- Inductive com : Type :=
--   | CSkip
--   | CAsgn (x : string) (a : aexp)
--   | CSeq (c1 c2 : com)
--   | CIf (b : bexp) (c1 c2 : com)
--   | CWhile (b : bexp) (c : com).
--
-- (** As we did for expressions, we can use a few [Notation]
--     declarations to make reading and writing Imp programs more
--     convenient. *)
-- 식에서 그랬듯 [Notation] 선언 몇 개를 추가하면 Imp 프로그램을 읽고 쓰기가 편해진다.

inductive Com where
  | skip
  | assign (x : String) (a : AExp)
  | seq (first second : Com)
  | ite (cond : BExp) (yes no : Com)
  | whileDo (cond : BExp) (body : Com)
  deriving Repr, DecidableEq

--
-- Notation "'skip'"  := CSkip
--   (in custom com at level 0) : com_scope.
-- Notation "x := y"  := (CAsgn x y)
--   (in custom com at level 0, x constr at level 0, y at level 85, no associativity,
--     format "x  :=  y") : com_scope.
-- Notation "x ; y" := (CSeq x y)
--   (in custom com at level 90,
--     right associativity,
--     format "'[v' x ; '/' y ']'") : com_scope.
-- Notation "'if' x 'then' y 'else' z 'end'" := (CIf x y z)
--   (in custom com at level 89, x at level 99, y at level 99, z at level 99,
--     format "'[v' 'if'  x  'then' '/  ' y '/' 'else' '/  ' z '/' 'end' ']'") : com_scope.
-- Notation "'while' x 'do' y 'end'" := (CWhile x y)
--   (in custom com at level 89, x at level 99, y at level 99,
--     format "'[v' 'while'  x  'do' '/  ' y '/' 'end' ']'") : com_scope.
--
-- (** For example, here is the factorial function again, written as a
--     formal Rocq definition.  When this command terminates, the variable
--     [Y] will contain the factorial of the initial value of [X]. *)
-- 예를 들어 앞에서 본 팩토리얼 함수를 Rocq의 형식적 정의로 다시 써 보자. 이 명령이 종료하면 변수
-- [Y]에 [X]의 초깃값의 팩토리얼이 들어 있다.
--
declare_syntax_cat lfImpCommand
syntax:max ident : lfImpCommand
syntax:max ident " := " lfImpArith : lfImpCommand
syntax:10 lfImpCommand:11 ";" lfImpCommand:10 : lfImpCommand
syntax:max "if " lfImpBool " then " lfImpCommand " else " lfImpCommand " end" : lfImpCommand
syntax:max "while " lfImpBool " do " lfImpCommand " end" : lfImpCommand

scoped syntax "[ImpC|" lfImpCommand "]" : term
macro_rules
  | `([ImpC| skip]) => `(Com.skip)
  | `([ImpC| $x:ident := $a]) => `(Com.assign $x [ImpA| $a])
  | `([ImpC| $p ; $q]) => `(Com.seq [ImpC| $p] [ImpC| $q])
  | `([ImpC| if $b then $p else $q end]) => `(Com.ite [ImpB| $b] [ImpC| $p] [ImpC| $q])
  | `([ImpC| while $b do $p end]) => `(Com.whileDo [ImpB| $b] [ImpC| $p])

-- Definition fact_in_coq : com :=
--   <{ Z := X;
--      Y := 1;
--      while Z <> 0 do
--        Y := Y * Z;
--        Z := Z - 1
--      end }>.
--
-- Print fact_in_coq.

def factorial : Com := [ImpC|
  Z := X;
  Y := 1;
  while Z ≠ 0 do
    Y := Y * Z;
    Z := Z - 1
  end]

--
-- (* ================================================================= *)
-- (** ** Desugaring Notations *)
-- ** 표기법을 풀어 보기
--
-- (** Rocq offers a rich set of features to manage the increasing
--     complexity of the objects we work with, such as coercions and
--     notations. However, their heavy usage can make it hard to
--     understand what the expressions we enter actually mean. In such
--     situations it is often instructive to "turn off" those features to
--     get a more elementary picture of things, using the following
--     commands:
-- Rocq는 다루는 대상이 복잡해질 때를 위해 암묵적 타입 변환과 표기법 등 다양한 기능을 제공한다.
-- 하지만 이런 기능을 많이 쓰면 입력한 식이 실제로 무엇을 뜻하는지 알아보기 어려울 수 있다. 그럴
-- 때는 다음 명령으로 편의 기능을 ‘끄고’ 더 기본적인 표현을 확인해 보자.
--
--     - [Unset Printing Notations] (undo with [Set Printing Notations])
-- - [Unset Printing Notations] (되돌리려면 [Set Printing Notations])
--     - [Set Printing Coercions] (undo with [Unset Printing Coercions])
-- - [Set Printing Coercions] (되돌리려면 [Unset Printing Coercions])
--     - [Set Printing All] (undo with [Unset Printing All])
-- - [Set Printing All] (되돌리려면 [Unset Printing All])
--
--     These commands can also be used in the middle of a proof, to
--     elaborate the current goal and context. *)
-- 증명 도중에 이 명령들을 쓰면 현재 목표와 문맥을 더 자세히 살펴볼 수 있다.
--
/- `#print`는 정의 본문을, `#check`는 이름이나 식의 타입을 출력한다.
   `pp.notation`으로 표기를 끄면 생성자 적용을 볼 수 있다. -/
set_option pp.notation false in
#print factorial

-- Unset Printing Notations.
-- Print fact_in_coq.
-- (* ===>
--    fact_in_coq =
--    CSeq (CAsgn Z X)
--         (CSeq (CAsgn Y (S O))
--               (CWhile (BNot (BEq Z O))
--                       (CSeq (CAsgn Y (AMult Y Z))
--                             (CAsgn Z (AMinus Z (S O))))))
--         : com *)
-- Set Printing Notations.
--
-- Print example_bexp.
-- (* ===> example_bexp = <{(true && ~ (X <= 4))}> *)
--
set_option pp.coercions true in
#print exampleBExp

-- Set Printing Coercions.
-- Print example_bexp.
-- (* ===> example_bexp = <{(true && ~ (AId X <= ANum 4))}> *)
--
-- Print fact_in_coq.
-- (* ===>
--   fact_in_coq =
--   <{ Z := (AId X);
--      Y := (ANum 1);
--      while ~ (AId Z) = (ANum 0) do
--        Y := (AId Y) * (AId Z);
--        Z := (AId Z) - (ANum 1)
--      end }>
--        : com *)
-- Unset Printing Coercions.
--
-- (* ================================================================= *)
-- (** ** [Locate] Again *)
-- ** [Locate] 다시 보기
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Finding identifiers *)
-- *** 식별자 찾기
--
-- (** When used with an identifier, the [Locate] prints the full path to
--     every value in scope with the same name.  This is useful to
--     troubleshoot problems due to variable shadowing. *)
-- [Locate]에 식별자를 주면 현재 범위에서 이름이 같은 모든 값의 전체 경로를 출력한다. 같은 이름의
-- 변수가 다른 변수를 가려서 생긴 문제를 진단할 때 유용하다.
#check AExp
#check BExp.and
#check Com.seq
#check Com.whileDo

-- Locate aexp.
-- (* ===>
--      Inductive LF.Imp.aexp
--      Inductive LF.Imp.AExp.aexp
--        (shorter name to refer to it in current context is AExp.aexp)
--      Inductive LF.Imp.aevalR_division.aexp
--        (shorter name to refer to it in current context is aevalR_division.aexp)
--      Inductive LF.Imp.aevalR_extended.aexp
--        (shorter name to refer to it in current context is aevalR_extended.aexp)
-- *)
-- (* ----------------------------------------------------------------- *)
-- (** *** Finding notations *)
-- *** 표기법 찾기
--
-- (** When faced with an unknown notation, you can use [Locate] with a
--     string containing one of its symbols to see its possible
--     interpretations. *)
-- 낯선 표기를 만나면 그 기호 하나를 포함한 문자열을 [Locate]에 주어 가능한 해석들을 확인할 수
-- 있다.
-- Locate "&&".
-- (* ===>
--     Notation
--       "x && y" := BAnd x y (default interpretation)
--       "x && y" := andb x y : bool_scope (default interpretation)
-- *)
-- Locate ";".
-- (* ===>
--     Notation
--       "x '|->' v ';' m" := (update m x v) (default interpretation)
--       "x ; y" := (CSeq x y) (default interpretation)
--       "x '!->' v ';' m" := (t_update m x v) (default interpretation)
--       "[ x ; y ; .. ; z ]" := cons x (cons y .. (cons z nil) ..) : list_scope
--       (default interpretation) *)
--
-- Locate "while".
-- (* ===>
--     Notation
--       "'while' x 'do' y 'end'" :=
--           (CWhile x y) (default interpretation)
-- *)
--
-- (* ================================================================= *)
-- (** ** More Examples *)
-- ** 추가 예제
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Assignment: *)
-- *** 대입
--
-- Definition plus2 : com :=
--   <{ X := X + 2 }>.
--
-- Definition XtimesYinZ : com :=
--   <{ Z := X * Y }>.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Loops *)
-- *** 루프
--
-- Definition subtract_slowly_body : com :=
--   <{ Z := Z - 1 ;
--      X := X - 1 }>.
--
-- Definition subtract_slowly : com :=
--   <{ while X <> 0 do
--        subtract_slowly_body
--      end }>.
--
-- Definition subtract_3_from_5_slowly : com :=
--   <{ X := 3 ;
--      Z := 5 ;
--      subtract_slowly }>.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** An infinite loop: *)
-- *** 무한 루프
--
-- Definition loop : com :=
--   <{ while true do
--        skip
--      end }>.

def plus2 : Com := .assign X (.plus (.id X) (.num 2))
def xTimesYinZ : Com := .assign Z (.mult (.id X) (.id Y))
def subtractSlowlyBody : Com :=
  .seq (.assign Z (.minus (.id Z) (.num 1))) (.assign X (.minus (.id X) (.num 1)))
def subtractSlowly : Com := .whileDo (.ne (.id X) (.num 0)) subtractSlowlyBody
def subtract3From5Slowly : Com :=
  .seq (.assign X (.num 3)) (.seq (.assign Z (.num 5)) subtractSlowly)
def loop : Com := .whileDo .tru .skip

--
-- (* ################################################################# *)
-- (** * Evaluating Commands *)
-- * 명령 평가
--
-- (** Next we need to define what it means to evaluate an Imp command.
--     The fact that [while] loops don't necessarily terminate makes
--     defining an evaluation function tricky... *)
-- 이제 Imp 명령을 평가한다는 것이 무슨 뜻인지 정의하자. [while] 루프가 항상 종료하지는 않으므로
-- 평가 함수를 정의하기가 까다롭다.
--
-- (* ================================================================= *)
-- (** ** Evaluation as a Function (Failed Attempt) *)
-- ** 함수로 정의한 평가: 실패한 시도
--
-- (** Here's an attempt at defining an evaluation function for commands
--     (with a bogus [while] case). *)
-- 먼저 명령의 평가 함수를 정의해 보자. [while]의 경우는 임시로 잘못된 값을 넣었다.
--
-- Fixpoint ceval_fun_no_while (st : state) (c : com) : state :=
--   match c with
--     | <{ skip }> =>
--         st
--     | <{ x := a }> =>
--         (x !-> aeval st a ; st)
--     | <{ c1 ; c2 }> =>
--         let st' := ceval_fun_no_while st c1 in
--         ceval_fun_no_while st' c2
--     | <{ if b then c1 else c2 end}> =>
--         if (beval st b)
--           then ceval_fun_no_while st c1
--           else ceval_fun_no_while st c2

def cevalFunNoWhile (st : State) : Com → State
  | .skip | .whileDo _ _ => st
  | .assign x a => update st x (aeval st a)
  | .seq c d => cevalFunNoWhile (cevalFunNoWhile st c) d
  | .ite b c d => if beval st b then cevalFunNoWhile st c else cevalFunNoWhile st d

--     | <{ while b do c end }> =>
--         st  (* bogus *)
-- 임시로 넣은 잘못된 값
--   end.
--
-- (** In a more conventional functional programming language like OCaml or
--     Haskell we could add the [while] case as follows:
-- OCaml이나 Haskell 같은 일반적인 함수형 언어라면 [while]의 경우를 다음과 같이 추가할 수 있다.
--
--         Fixpoint ceval_fun (st : state) (c : com) : state :=
--           match c with
--             ...
--             | <{ while b do c end}> =>
--                 if (beval st b)
--                   then ceval_fun st <{c ; while b do c end}>
--                   else st
--           end.
--
--     Rocq doesn't accept such a definition ("Error: Cannot guess
--     decreasing argument of fix") because the function we want to
--     define is not guaranteed to terminate. Indeed, it _doesn't_ always
--     terminate: for example, the full version of the [ceval_fun]
--     function applied to the [loop] program above would never
--     terminate. Since Rocq aims to be not just a functional programming
--     language but also a consistent logic, any potentially
--     non-terminating function needs to be rejected.
-- Rocq는 이 정의를 거부한다. “Error: Cannot guess decreasing argument of fix”라는 오류는
-- 정의하려는 함수의 종료를 보장할 수 없기 때문이다. 실제로 이 함수는 _항상 종료하지 않는다_. 예를
-- 들어 완전한 [ceval_fun]을 앞의 [loop] 프로그램에 적용하면 영원히 종료하지 않는다. Rocq는 함수형
-- 언어이면서 일관된 논리 체계여야 하므로 종료하지 않을 수 있는 함수는 거부해야 한다.
--
--     Here is an example showing what would go wrong if Rocq allowed
--     non-terminating recursive functions:
-- Rocq가 종료하지 않는 재귀 함수를 허용하면 어떤 문제가 생기는지 다음 예를 보자.
--
--          Fixpoint loop_false (n : nat) : False := loop_false n.
--
--     That is, propositions like [False] would become provable
--     ([loop_false 0] would be a proof of [False]), which would be
--     a disaster for Rocq's logical consistency.
-- 그러면 [False] 같은 명제도 증명할 수 있다. [loop_false 0]이 [False]의 증명이 되어 Rocq 논리의
-- 일관성이 무너진다.
--
--     Thus, because it doesn't terminate on all inputs, [ceval_fun]
--     cannot be written in Rocq -- at least not without additional tricks
--     and workarounds (see chapter [ImpCEvalFun] if you're curious
--     about those). *)
-- 이처럼 일부 입력에서 종료하지 않으므로 별다른 장치 없이는 Rocq에 [ceval_fun]을 작성할 수 없다.
-- 우회 방법이 궁금하면 [ImpCEvalFun] 장을 보라.
--
-- (* ================================================================= *)
-- (** ** Evaluation as a Relation *)
-- ** 관계로 정의한 평가
--
-- (** Here's a better way: define [ceval] as a _relation_ rather than a
--     _function_ -- i.e., make its result a [Prop] rather than a
--     [state], similar to what we did for [aevalR] above. *)
-- 더 나은 방법은 [ceval]을 _함수_ 대신 _관계_로 정의하는 것이다. 위의 [aevalR]처럼 결과를 [state]
-- 대신 [Prop]으로 둔다.
--
-- (** This is an important change.  Besides freeing us from awkward
--     workarounds, it gives us a ton more flexibility in the definition.
--     For example, if we add nondeterministic features like [any] to the
--     language, we want the definition of evaluation to be
--     nondeterministic -- i.e., not only will it not be total, it will
--     not even be a function! *)
-- 이는 중요한 변화다. 번거로운 우회책을 피할 뿐 아니라 정의도 훨씬 유연해진다. 예를 들어 언어에
-- [any] 같은 비결정적 기능을 추가하면 평가도 비결정적이어야 한다. 이때 평가는 전함수가 아닐 뿐더러
-- 아예 함수가 아니다.
--
-- (** We'll use the notation [st =[ c ]=> st'] for the [ceval] relation:
--     [st =[ c ]=> st'] means that executing program [c] in a starting
--     state [st] results in an ending state [st'].  This can be
--     pronounced "[c] takes state [st] to [st']". *)
-- [ceval] 관계에는 [st =[ c ]=> st']라는 표기를 쓴다. 이는 초기 상태 [st]에서 프로그램 [c]를
-- 실행한 최종 상태가 [st']라는 뜻이다. ‘[c]가 상태 [st]를 [st']로 바꾼다’고 읽을 수 있다.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Operational Semantics *)
-- *** 연산 의미론
--
-- (** Here is an informal definition of evaluation, presented as inference
--     rules for readability:
-- 평가의 뜻을 먼저 추론 규칙으로 적어 보자.
--
--                            -----------------                            (E_Skip)
--                            st =[ skip ]=> st
--
--                            aeval st a = n
--                    -------------------------------                      (E_Asgn)
--                    st =[ x := a ]=> (x !-> n ; st)
--
--                            st  =[ c1 ]=> st'
--                            st' =[ c2 ]=> st''
--                          ---------------------                           (E_Seq)
--                          st =[ c1;c2 ]=> st''
--
--                           beval st b = true
--                            st =[ c1 ]=> st'
--                 --------------------------------------               (E_IfTrue)
--                 st =[ if b then c1 else c2 end ]=> st'
--
--                          beval st b = false
--                            st =[ c2 ]=> st'
--                 --------------------------------------              (E_IfFalse)
--                 st =[ if b then c1 else c2 end ]=> st'
--
--                          beval st b = false
--                     -----------------------------                 (E_WhileFalse)
--                     st =[ while b do c end ]=> st
--
--                           beval st b = true
--                            st =[ c ]=> st'
--                   st' =[ while b do c end ]=> st''
--                   --------------------------------                 (E_WhileTrue)
--                   st  =[ while b do c end ]=> st''
-- *)
--
-- (** Here is the formal definition.  Make sure you understand
--     how it corresponds to the inference rules. *)
-- 다음은 이를 형식화한 정의다. 각 생성자가 어떤 추론 규칙에 대응하는지 확인하자.
--
-- Reserved Notation
--          "st0 '=[' c ']=>' st1"
--          (at level 40, c custom com at level 99,
--           st0 constr, st1 constr at next level,
--           format "'[hv' st0  =[ '/  ' '[' c ']' '/' ]=>  st1 ']'").
--
-- Inductive ceval : com -> state -> state -> Prop :=
--   | E_Skip : forall st,
--       st =[ skip ]=> st
--   | E_Asgn  : forall st a n x,
--       aeval st a = n ->
--       st =[ x := a ]=> (x !-> n ; st)
--   | E_Seq : forall c1 c2 st st' st'',
--       st  =[ c1 ]=> st'  ->
--       st' =[ c2 ]=> st'' ->
--       st  =[ c1 ; c2 ]=> st''
--   | E_IfTrue : forall st st' b c1 c2,
--       beval st b = true ->
--       st =[ c1 ]=> st' ->
--       st =[ if b then c1 else c2 end]=> st'
--   | E_IfFalse : forall st st' b c1 c2,
--       beval st b = false ->
--       st =[ c2 ]=> st' ->
--       st =[ if b then c1 else c2 end]=> st'
--   | E_WhileFalse : forall b st c,
--       beval st b = false ->
--       st =[ while b do c end ]=> st
--   | E_WhileTrue : forall st st' st'' b c,
--       beval st b = true ->
--       st  =[ c ]=> st' ->
--       st' =[ while b do c end ]=> st'' ->

inductive CEval : Com → State → State → Prop where
  | skip : CEval .skip st st
  | assign : CEval (.assign x a) st (update st x (aeval st a))
  | seq : CEval c st mid → CEval d mid out → CEval (.seq c d) st out
  | ifTrue : beval st b = true → CEval c st out → CEval (.ite b c d) st out
  | ifFalse : beval st b = false → CEval d st out → CEval (.ite b c d) st out
  | whileFalse : beval st b = false → CEval (.whileDo b c) st st
  | whileTrue : beval st b = true → CEval c st mid → CEval (.whileDo b c) mid out →
      CEval (.whileDo b c) st out

--       st  =[ while b do c end ]=> st''
--
--   where "st0 =[ c ]=> st1" := (ceval c st0 st1).
--
scoped notation:45 st " =[" c "]=> " out => CEval c st out

-- (** The cost of defining evaluation as a relation instead of a
--     function is that we now need to construct a _proof_ that some
--     program evaluates to some result state, rather than just letting
--     Rocq's computation mechanism do it for us. *)
-- 평가를 함수 대신 관계로 정의한 대가는 어떤 프로그램을 실행해 특정 상태가 된다는 사실을 이제
-- _증명_해야 한다는 것이다. Rocq의 계산 기능에만 맡길 수 없다.
--
-- Example ceval_example1:
--   empty_st =[
--      X := 2;
--      if (X <= 1)
--        then Y := 3
--        else Z := 4
--      end
--   ]=> (Z !-> 4 ; X !-> 2).
-- Proof.
--   (* We must supply the intermediate state *)
-- 중간 상태를 직접 지정해야 한다.
--   apply E_Seq with (X !-> 2).
--   - (* assignment command *)
-- 대입 명령
--     apply E_Asgn. reflexivity.
--   - (* if command *)
-- if 명령
--     apply E_IfFalse.
--     + reflexivity.
--     + apply E_Asgn. reflexivity.
-- Qed.
--

example : CEval (.seq (.assign X (.num 2)) (.ite (.le (.id X) (.num 1))
    (.assign Y (.num 3)) (.assign Z (.num 4)))) emptyState (update (update emptyState X 2) Z 4) :=
  .seq .assign (.ifFalse rfl .assign)

-- (** **** Exercise: 2 stars, standard (ceval_example2) *)
-- **** 연습문제: 별 2개, 표준 (ceval_example2)
-- Example ceval_example2:
--   empty_st =[
--     X := 0;
--     Y := 1;
--     Z := 2
--   ]=> (Z !-> 2 ; Y !-> 1 ; X !-> 0).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- Set Printing Implicit.

theorem ceval_example2 : CEval (.seq (.assign X (.num 0)) (.seq (.assign Y (.num 1)) (.assign Z (.num 2))))
    emptyState (update (update (update emptyState X 0) Y 1) Z 2) := by sorry

-- Check @ceval_example2.

#check @ceval_example2
--
-- (** **** Exercise: 3 stars, standard, optional (pup_to_n)
-- **** 연습문제: 별 3개, 표준, 선택 (pup_to_n)
--
--     Write an Imp program that sums the numbers from [1] to [X]
--     (inclusive: [1 + 2 + ... + X]) in the variable [Y].  Your program
--     should update the state as shown in theorem [pup_to_2_ceval],
--     which you can reverse-engineer to discover the program you should
--     write.  The proof of that theorem will be somewhat lengthy. *)
-- [1]부터 [X]까지 양 끝을 포함한 수의 합 [1 + 2 + ... + X]를 변수 [Y]에 저장하는 Imp 프로그램을
-- 작성하라. 정리 [pup_to_2_ceval]에 나온 대로 상태를 갱신해야 한다. 정리에서 거꾸로 생각하면 어떤
-- 프로그램을 써야 하는지 알 수 있다. 증명은 조금 길 것이다.
--
-- Definition pup_to_n : com
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Theorem pup_to_2_ceval :
--   (X !-> 2) =[
--     pup_to_n

def pupToN : Com := by sorry

--   ]=> (X !-> 0 ; Y !-> 3 ; X !-> 1 ; Y !-> 2 ; Y !-> 0 ; X !-> 2).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)

theorem pupTo2Ceval : CEval pupToN (update emptyState X 2)
    (update (update (update (update (update (update emptyState X 2) Y 0) Y 2) X 1) Y 3) X 0) := by sorry

-- (** ** Determinism of Evaluation *)
-- ** 평가의 결정성
--
-- (** Changing from a computational to a relational definition of
--     evaluation is a good move because it frees us from the artificial
--     requirement that evaluation should be a total function.  But it
--     also raises a question: Is the second definition of evaluation
--     really a partial _function_?  Or is it possible that, beginning from
--     the same state [st], we could evaluate some command [c] in
--     different ways to reach two different output states [st1] and
--     [st2]?
-- 평가를 계산 대신 관계로 정의하면 평가가 전함수여야 한다는 인위적인 요구에서 벗어날 수 있다.
-- 하지만 두 번째 정의가 정말 부분 _함수_인지 확인해야 한다. 같은 상태 [st]에서 같은 명령 [c]를
-- 서로 다르게 평가해 두 결과 상태 [st1]과 [st2]에 도달할 수 있지 않을까?
--
--     In fact, this cannot happen: [ceval] _is_ a partial function: *)
-- 실제로는 그럴 수 없다. [ceval]은 부분 함수가 _맞다_.
--
-- Theorem ceval_deterministic: forall c st st1 st2,
--      st =[ c ]=> st1  ->
--      st =[ c ]=> st2 ->
--      st1 = st2.
-- Proof.
--   intros c st st1 st2 E1 E2.
--   generalize dependent st2.
--   induction E1; intros st2 E2; inversion E2; subst.
--   - (* E_Skip *) reflexivity.
--   - (* E_Asgn *) reflexivity.
--   - (* E_Seq *)
--     rewrite (IHE1_1 st'0 H1) in *.
--     apply IHE1_2. assumption.
--   - (* E_IfTrue, b evaluates to true *)
-- E_IfTrue에서 b를 평가하면 true다.
--       apply IHE1. assumption.
--   - (* E_IfTrue,  b evaluates to false (contradiction) *)
-- E_IfTrue에서 b를 평가하면 false다(모순).
--       rewrite H in H5. discriminate.
--   - (* E_IfFalse, b evaluates to true (contradiction) *)
-- E_IfFalse에서 b를 평가하면 true다(모순).
--       rewrite H in H5. discriminate.
--   - (* E_IfFalse, b evaluates to false *)
-- E_IfFalse에서 b를 평가하면 false다.
--       apply IHE1. assumption.
--   - (* E_WhileFalse, b evaluates to false *)
-- E_WhileFalse에서 b를 평가하면 false다.
--     reflexivity.
--   - (* E_WhileFalse, b evaluates to true (contradiction) *)
-- E_WhileFalse에서 b를 평가하면 true다(모순).
--     rewrite H in H2. discriminate.
--   - (* E_WhileTrue, b evaluates to false (contradiction) *)
-- E_WhileTrue에서 b를 평가하면 false다(모순).
--     rewrite H in H4. discriminate.
--   - (* E_WhileTrue, b evaluates to true *)
-- E_WhileTrue에서 b를 평가하면 true다.
--     rewrite (IHE1_1 st'0 H3) in *.
--     apply IHE1_2. assumption.  Qed.
--
-- (* ################################################################# *)

theorem ceval_deterministic {c : Com} {st a b : State}
    (h : CEval c st a) (k : CEval c st b) : a = b := by
  induction h generalizing b with
  | skip => cases k; rfl
  | assign => cases k; rfl
  | seq _ _ ih₁ ih₂ =>
    cases k with
    | seq h₁ h₂ => cases ih₁ h₁; exact ih₂ h₂
  | ifTrue hb _ ih =>
    cases k with
    | ifTrue _ hc => exact ih hc
    | ifFalse hn _ => simp_all
  | ifFalse hb _ ih =>
    cases k with
    | ifTrue hn _ => simp_all
    | ifFalse _ hc => exact ih hc
  | whileFalse hb =>
    cases k with
    | whileFalse => rfl
    | whileTrue hn _ _ => simp_all
  | whileTrue hb _ _ ih₁ ih₂ =>
    cases k with
    | whileFalse hn => simp_all
    | whileTrue _ h₁ h₂ => cases ih₁ h₁; exact ih₂ h₂

-- (** * Reasoning About Imp Programs *)
-- * Imp 프로그램 추론
--
-- (** We'll get into more systematic and powerful techniques for
--     reasoning about Imp programs in _Programming Language
--     Foundations_, but we can already do a few things (albeit in a
--     somewhat low-level way) just by working with the bare definitions.
--     This section explores some examples. *)
-- Imp 프로그램에 대한 더 체계적이고 강력한 추론 기법은 _Programming Language Foundations_에서
-- 다룬다. 지금도 다소 저수준이기는 하지만 정의만 직접 사용해 몇 가지를 할 수 있다. 이 절에서 예를
-- 살펴보자.
--
-- Theorem plus2_spec : forall st n st',
--   st X = n ->
--   st =[ plus2 ]=> st' ->
--   st' X = n + 2.
-- Proof.
--   intros st n st' HX Heval.
--
--   (** Inverting [Heval] essentially forces Rocq to expand one step of
--       the [ceval] computation -- in this case revealing that [st']
--       must be [st] extended with the new value of [X], since [plus2]
--       is an assignment. *)
-- [Heval]을 역전 분석하면 사실상 Rocq가 [ceval] 계산을 한 단계 펼치게 된다. 여기서는 [plus2]가
-- 대입문이므로 [st']가 [st]에서 [X]만 새 값으로 갱신한 상태여야 한다는 점이 드러난다.
--
--   inversion Heval. subst. clear Heval. simpl.
--   apply t_update_eq.  Qed.

theorem plus2_spec (st st' : State) (n : Nat) (hx : st X = n)
    (h : CEval plus2 st st') : st' X = n + 2 := by
  cases h
  simp [update, aeval, hx]

--
-- (** **** Exercise: 3 stars, standard, optional (XtimesYinZ_spec)
-- **** 연습문제: 별 3개, 표준, 선택 (XtimesYinZ_spec)
--
--     State and prove a specification of [XtimesYinZ]. *)
-- [XtimesYinZ]의 명세를 작성하고 증명하라.
--
-- (* FILL IN HERE *)
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
theorem xTimesYinZ_spec (h : CEval xTimesYinZ st out) : out Z = st X * st Y := by sorry

-- Definition manual_grade_for_XtimesYinZ_spec : option (nat*string) := None.

def manual_grade_for_XtimesYinZ_spec : Option (Nat × String) := none
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, especially useful (loop_never_stops) *)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (loop_never_stops)
-- Theorem loop_never_stops : forall st st',
--   ~(st =[ loop ]=> st').
-- Proof.
--   intros st st' contra. unfold loop in contra.
--   remember <{ while true do skip end }> as loopdef
--            eqn:Heqloopdef.
--
--   (** Proceed by induction on the assumed derivation showing that
--       [loopdef] terminates.  Most of the cases are immediately
--       contradictory and so can be solved in one step with
--       [discriminate]. *)
-- [loopdef]가 종료한다고 가정한 유도에 귀납법을 적용하라. 대부분의 경우 즉시 모순이 생기므로
-- [discriminate] 한 단계로 해결할 수 있다.
--
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--

theorem loop_never_stops (st st' : State) : ¬ CEval loop st st' := by sorry

-- (** **** Exercise: 3 stars, standard (no_whiles_eqv)
-- **** 연습문제: 별 3개, 표준 (no_whiles_eqv)
--
--     Consider the following function: *)
-- 다음 함수를 보자.
--
-- Fixpoint no_whiles (c : com) : bool :=
--   match c with
--   | <{ skip }> =>
--       true
--   | <{ _ := _ }> =>
--       true
--   | <{ c1 ; c2 }> =>
--       andb (no_whiles c1) (no_whiles c2)
--   | <{ if _ then ct else cf end }> =>

def noWhiles : Com → Bool
  | .skip | .assign _ _ => true
  | .seq c d | .ite _ c d => noWhiles c && noWhiles d
  | .whileDo _ _ => false

--       andb (no_whiles ct) (no_whiles cf)
--   | <{ while _ do _ end }>  =>
--       false
--   end.
--
-- (** This predicate yields [true] just on programs that have no while
--     loops.  Using [Inductive], write a property [no_whilesR] such that
--     [no_whilesR c] is provable exactly when [c] is a program with no
--     while loops.  Then prove its equivalence with [no_whiles]. *)
-- 이 술어는 while 루프가 없는 프로그램에 대해서만 [true]를 반환한다. [c]에 while 루프가 없을 때,
-- 그리고 그때만 [no_whilesR c]를 증명할 수 있도록 [Inductive]로 성질 [no_whilesR]을 정의하라. 그런
-- 다음 [no_whiles]와의 동치를 증명하라.
--
-- Inductive no_whilesR: com -> Prop :=
--  (* FILL IN HERE *)
-- .
--
-- Theorem no_whiles_eqv:
--   forall c, no_whiles c = true <-> no_whilesR c.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--

def NoWhilesR : Com → Prop := by sorry
theorem noWhiles_eqv (c : Com) : noWhiles c = true ↔ NoWhilesR c := by sorry

-- (** **** Exercise: 4 stars, standard (no_whiles_terminating)
-- **** 연습문제: 별 4개, 표준 (no_whiles_terminating)
--
--     Imp programs that don't involve while loops always terminate.
--     State and prove a theorem [no_whiles_terminating] that says this.
-- while 루프가 없는 Imp 프로그램은 항상 종료한다. 이를 나타내는 정리 [no_whiles_terminating]을
-- 서술하고 증명하라.
--
--     Use either [no_whiles] or [no_whilesR], as you prefer. *)
-- [no_whiles]와 [no_whilesR] 중 편한 것을 사용하라.
--
-- (* FILL IN HERE *)
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.

theorem noWhiles_terminating (st : State) (c : Com) (h : NoWhilesR c) :
    ∃ out, CEval c st out := by sorry

-- Definition manual_grade_for_no_whiles_terminating : option (nat*string) := None.

def manual_grade_for_no_whiles_terminating : Option (Nat × String) := none
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Additional Exercises *)
-- * 추가 연습문제
--
-- (** **** Exercise: 3 stars, standard (stack_compiler)
-- **** 연습문제: 별 3개, 표준 (stack_compiler)
--
--     Old HP Calculators, programming languages like Forth and Postscript,
--     and abstract machines like the Java Virtual Machine all evaluate
--     arithmetic expressions using a _stack_. For instance, the expression
-- 예전 HP 계산기, Forth와 Postscript 같은 프로그래밍 언어, 자바 가상 머신 같은 추상 기계는 모두
-- _스택_으로 산술식을 평가한다. 예를 들어 다음 식을 보자.
--
--       (2*3)+(3*(4-2))
--
--    would be written as
-- 이 식을 스택 명령으로 쓰면 다음과 같다.
--
--       2 3 * 3 4 2 - * +
--
--    and evaluated like this (where we show the program being evaluated
--    on the right and the contents of the stack on the left):
-- 평가 과정은 다음과 같다. 왼쪽에는 스택의 내용이, 오른쪽에는 실행할 프로그램이 있다.
--
--       [ ]           |    2 3 * 3 4 2 - * +
--       [2]           |    3 * 3 4 2 - * +
--       [3, 2]        |    * 3 4 2 - * +
--       [6]           |    3 4 2 - * +
--       [3, 6]        |    4 2 - * +
--       [4, 3, 6]     |    2 - * +
--       [2, 4, 3, 6]  |    - * +
--       [2, 3, 6]     |    * +
--       [6, 6]        |    +
--       [12]          |
--
--   The goal of this exercise is to write a small compiler that
--   translates [aexp]s into stack machine instructions.
-- 이 연습문제에서는 [aexp]를 스택 기계 명령어로 번역하는 작은 컴파일러를 작성한다.
--
--   The instruction set for our stack language will consist of the
--   following instructions:
-- 스택 언어의 명령어 집합은 다음과 같다.
--      - [SPush n]: Push the number [n] on the stack.
-- - [SPush n]: 수 [n]을 스택에 넣는다.
--      - [SLoad x]: Load the identifier [x] from the store and push it
--                   on the stack
-- - [SLoad x]: 저장소에서 식별자 [x]의 값을 읽어 스택에 넣는다.
--      - [SPlus]:   Pop the two top numbers from the stack, add them, and
--                   push the result onto the stack.
-- - [SPlus]: 스택 맨 위의 수 두 개를 꺼내 더하고 결과를 스택에 넣는다.
--      - [SMinus]:  Similar, but subtract the first number from the second.
-- - [SMinus]: 마찬가지로 두 수를 꺼내되 두 번째 수에서 첫 번째 수를 뺀다.
--      - [SMult]:   Similar, but multiply. *)
-- - [SMult]: 같은 방식으로 두 수를 곱한다.
--
-- Inductive sinstr : Type :=
-- | SPush (n : nat)
-- | SLoad (x : string)
-- | SPlus

inductive SInstr where
  | push (n : Nat)
  | load (x : String)
  | plus | minus | mult
  deriving Repr, DecidableEq

-- | SMinus
-- | SMult.
--
-- (** Write a function to evaluate programs in the stack language. It
--     should take as input a state, a stack represented as a list of
--     numbers (top stack item is the head of the list), and a program
--     represented as a list of instructions, and it should return the
--     stack after executing the program.  Test your function on the
--     examples below.
-- 스택 언어 프로그램을 평가하는 함수를 작성하라. 입력은 상태, 수의 리스트로 나타낸 스택, 명령의
-- 리스트로 나타낸 프로그램이다. 리스트의 첫 원소가 스택의 맨 위에 있다. 프로그램을 실행한 뒤의
-- 스택을 반환하고 아래 예제로 함수를 확인하라.
--
--     Note that it is unspecified what to do when encountering an
--     [SPlus], [SMinus], or [SMult] instruction if the stack contains
--     fewer than two elements.  In a sense, it is immaterial what we do,
--     since a correct compiler will never emit such a malformed program.
--     But for sake of later exercises, it would be best to skip the
--     offending instruction and continue with the next one.  *)
-- 스택에 원소가 둘 미만인데 [SPlus], [SMinus], [SMult]를 만나면 어떻게 할지는 명세에 정해져 있지
-- 않다. 올바른 컴파일러는 이렇게 잘못된 프로그램을 생성하지 않으므로 어떤 선택을 해도 무방하다.
-- 다만 이후 연습문제를 위해서는 문제가 된 명령을 건너뛰고 다음 명령을 계속 실행하는 편이 좋다.
--
-- Fixpoint s_execute (st : state) (stack : list nat)
--                    (prog : list sinstr)
--                  : list nat
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--

def sExecute (st : State) (stack : List Nat) (prog : List SInstr) : List Nat := by sorry

#check sExecute

-- Check s_execute.
--
-- Example s_execute1 :
--      s_execute empty_st []
--        [SPush 5; SPush 3; SPush 1; SMinus]
--    = [2; 5].
-- (* FILL IN HERE *) Admitted.
--
-- Example s_execute2 :
--      s_execute (X !-> 3) [3;4]
--        [SPush 4; SLoad X; SMult; SPlus]
--    = [15; 4].
-- (* FILL IN HERE *) Admitted.
--

example : sExecute emptyState [] [.push 5, .push 3, .push 1, .minus] = [2,5] := by sorry
example : sExecute (update emptyState X 3) [3,4] [.push 4, .load X, .mult, .plus] = [15,4] := by sorry

-- (** Next, write a function that compiles an [aexp] into a stack
--     machine program. The effect of running the program should be the
--     same as pushing the value of the expression on the stack. *)
-- 다음으로 [aexp]를 스택 기계 프로그램으로 컴파일하는 함수를 작성하라. 생성한 프로그램을 실행하면
-- 식의 값을 계산해 스택에 넣은 것과 효과가 같아야 한다.
--
-- Fixpoint s_compile (e : aexp) : list sinstr
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (** After you've defined [s_compile], prove the following to test
-- [s_compile]을 정의한 뒤 다음 명제를 증명해

def sCompile (a : AExp) : List SInstr := by sorry

--     that it works. *)
-- 의도대로 동작하는지 확인하라.
--
-- Example s_compile1 :
--   s_compile <{ X - (2 * Y) }>
--   = [SLoad X; SPush 2; SLoad Y; SMult; SMinus].
-- (* FILL IN HERE *) Admitted.
-- (** [] *)

example : sCompile (.minus (.id X) (.mult (.num 2) (.id Y))) =
    [.load X, .push 2, .load Y, .mult, .minus] := by sorry

--
-- (** **** Exercise: 3 stars, standard (execute_app) *)
-- **** 연습문제: 별 3개, 표준 (execute_app)
--
-- (** Execution can be decomposed in the following sense: executing
--     stack program [p1 ++ p2] is the same as executing [p1], taking
--     the resulting stack, and executing [p2] from that stack. Prove
--     that fact. *)
-- 실행은 다음과 같이 나눌 수 있다. 스택 프로그램 [p1 ++ p2]를 실행하는 것은 [p1]을 실행하고 그
-- 결과 스택에서 [p2]를 실행하는 것과 같다. 이를 증명하라.
--
-- Theorem execute_app : forall st p1 p2 stack,
--   s_execute st stack (p1 ++ p2) = s_execute st (s_execute st stack p1) p2.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--

theorem execute_app (st : State) (p q : List SInstr) (s : List Nat) :
    sExecute st s (p ++ q) = sExecute st (sExecute st s p) q := by sorry

-- (** **** Exercise: 3 stars, standard (stack_compiler_correct) *)
-- **** 연습문제: 별 3개, 표준 (stack_compiler_correct)
--
-- (** Now we'll prove the correctness of the compiler implemented in the
--     previous exercise.  Begin by proving the following lemma. If it
--     becomes difficult, consider whether your implementation of
-- 이제 앞선 문제에서 구현한 컴파일러의 정확성을 증명하자. 먼저 다음 보조정리를 증명하라. 막힌다면
-- 아래 두 함수의 구현을

-- 스택 기계에서 뺄셈의 두 피연산자 순서를 확인한다.

--     [s_execute] or [s_compile] could be simplified. *)
-- 더 단순하게 만들 수 있는지 살펴보라. 대상은 [s_execute]와 [s_compile]이다.
--
-- Lemma s_compile_correct_aux : forall st e stack,
--   s_execute st stack (s_compile e) = aeval st e :: stack.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** The main theorem should be a very easy corollary of that lemma. *)
-- 이 보조 정리를 증명하면 본 정리는 쉽게 따라온다.
--

theorem sCompile_correct_aux (st : State) (e : AExp) (s : List Nat) :
    sExecute st s (sCompile e) = aeval st e :: s := by sorry

-- Theorem s_compile_correct : forall (st : state) (e : aexp),
--   s_execute st [] (s_compile e) = [ aeval st e ].
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, optional (short_circuit)
-- **** 연습문제: 별 3개, 표준, 선택 (short_circuit)

theorem sCompile_correct (st : State) (e : AExp) :
    sExecute st [] (sCompile e) = [aeval st e] := sCompile_correct_aux st e []

--
--     Most modern programming languages use a "short-circuit" evaluation
--     rule for boolean [and]: to evaluate [BAnd b1 b2], first evaluate
--     [b1].  If it evaluates to [false], then the entire [BAnd]
--     expression evaluates to [false] immediately, without evaluating
--     [b2].  Otherwise, [b2] is evaluated to determine the result of the
--     [BAnd] expression.
-- 오늘날 대부분의 프로그래밍 언어는 불리언 [and]에 ‘단락 평가’ 규칙을 사용한다. [BAnd b1 b2]를
-- 평가할 때 [b1]부터 평가한다. [false]가 나오면 [b2]를 평가하지 않고 곧바로 전체 [BAnd] 식의 값을
-- [false]로 정한다. 참이면 [b2]를 평가한 값이 [BAnd] 식의 결과다.
--
--     Write an alternate version of [beval] that performs short-circuit
--     evaluation of [BAnd] in this manner, and prove that it is
--     equivalent to [beval].  (N.b. This is only true because expression
--     evaluation in Imp is rather simple.  In a bigger language where
--     evaluating an expression might diverge, the short-circuiting [BAnd]
--     would _not_ be equivalent to the original, since it would make more
--     programs terminate.) *)
-- 이 방식으로 [BAnd]를 단락 평가하는 [beval]의 변형을 작성하고 [beval]과 동치임을 증명하라. (이는
-- Imp의 식 평가가 단순하기 때문에 성립한다. 식의 평가가 끝나지 않을 수도 있는 더 큰 언어에서는
-- 단락 평가가 더 많은 프로그램을 종료시키므로 단락 평가하는 [BAnd]와 원래 연산은 동치가 _아니다_.)
--
-- (* FILL IN HERE
--
--     [] *)
--

def bevalShortCircuit (st : State) (b : BExp) : Bool := by sorry
theorem bevalShortCircuit_correct (st : State) (b : BExp) :
    bevalShortCircuit st b = beval st b := by sorry

-- Module BreakImp.
-- (** **** Exercise: 4 stars, standard, optional (break_imp)
-- **** 연습문제: 별 4개, 표준, 선택 (break_imp)
--
--     Imperative languages like C and Java often include a [break] or
--     similar statement for interrupting the execution of loops. In this
--     exercise we consider how to add [break] to Imp.  First, we need to
--     enrich the language of commands with an additional case. *)
-- C와 Java 같은 명령형 언어에는 루프 실행을 중단하는 [break]나 비슷한 문장이 흔히 있다. 이
-- 연습문제에서는 Imp에 [break]를 추가하는 방법을 다룬다. 먼저 명령 언어에 새 경우를 하나 추가한다.
--
-- Inductive com : Type :=
--   | CSkip
--   | CBreak                        (* <--- NEW *)
--   | CAsgn (x : string) (a : aexp)
--   | CSeq (c1 c2 : com)
--   | CIf (b : bexp) (c1 c2 : com)
--   | CWhile (b : bexp) (c : com).
--
-- Notation "'break'" := CBreak (in custom com at level 0) : com_scope.
-- Notation "'skip'"  := CSkip
--   (in custom com at level 0) : com_scope.

namespace BreakImp
inductive Command where
  | skip | breakNow
  | assign (x : String) (a : AExp)
  | seq (c d : Command)
  | ite (b : BExp) (c d : Command)
  | whileDo (b : BExp) (c : Command)

-- Notation "x := y"  := (CAsgn x y)
--   (in custom com at level 0, x constr at level 0, y at level 85, no associativity,
--     format "x  :=  y") : com_scope.
-- Notation "x ; y" := (CSeq x y)
--   (in custom com at level 90,
--     right associativity,
--     format "'[v' x ; '/' y ']'") : com_scope.
-- Notation "'if' x 'then' y 'else' z 'end'" := (CIf x y z)
--   (in custom com at level 89, x at level 99, y at level 99, z at level 99,
--     format "'[v' 'if'  x  'then' '/  ' y '/' 'else' '/  ' z '/' 'end' ']'") : com_scope.
-- Notation "'while' x 'do' y 'end'" := (CWhile x y)
--   (in custom com at level 89, x at level 99, y at level 99,
--     format "'[v' 'while'  x  'do' '/  ' y '/' 'end' ']'") : com_scope.
--
local syntax "break" : lfImpCommand
local syntax "[BreakImp|" lfImpCommand "]" : term
local macro_rules
  | `([BreakImp| skip]) => `(Command.skip)
  | `([BreakImp| break]) => `(Command.breakNow)
  | `([BreakImp| $x:ident := $a]) => `(Command.assign $x [ImpA| $a])
  | `([BreakImp| $p ; $q]) => `(Command.seq [BreakImp| $p] [BreakImp| $q])
  | `([BreakImp| if $b then $p else $q end]) =>
      `(Command.ite [ImpB| $b] [BreakImp| $p] [BreakImp| $q])
  | `([BreakImp| while $b do $p end]) => `(Command.whileDo [ImpB| $b] [BreakImp| $p])

-- (** Next, we need to define the behavior of [break].  Informally,
--     whenever [break] is executed in a sequence of commands, it stops
--     the execution of that sequence and signals that the innermost
--     enclosing loop should terminate.  (If there aren't any
--     enclosing loops, then the whole program simply terminates.)  The
--     final state should be the same as the one in which the [break]
--     statement was executed.
-- 이제 [break]의 동작을 정해야 한다. 명령열에서 [break]를 실행하면 그 명령열의 실행을 멈추고 가장
-- 안쪽의 둘러싼 루프를 종료하라는 신호를 보낸다. 둘러싼 루프가 없으면 프로그램 전체가 종료한다.
-- 최종 상태는 [break]가 실행된 시점의 상태와 같아야 한다.
--
--     One important point is what to do when there are multiple loops
--     enclosing a given [break]. In those cases, [break] should only
--     terminate the _innermost_ loop. Thus, after executing the
--     following...
-- 중요한 점은 [break]가 여러 루프 안에 중첩되어 있을 때다. 이 경우에는 _가장 안쪽_ 루프만 종료해야
-- 한다. 따라서 다음을 실행하면
--
--        X := 0;
--        Y := 1;
--        while 0 <> Y do
--          while true do
--            break
--          end;
--          X := 1;
--          Y := Y - 1
--        end
--
--     ... the value of [X] should be [1], and not [0].
-- [X]의 값은 [0]이 아니라 [1]이어야 한다.
--
--     One way of expressing this behavior is to add another parameter to
--     the evaluation relation that specifies whether evaluation of a
--     command executes a [break] statement: *)
-- 이를 표현하는 한 가지 방법은 명령을 평가할 때 [break]가 실행되었는지 나타내는 매개변수를 평가
-- 관계에 추가하는 것이다.
--
-- Inductive result : Type :=
--   | SContinue
--   | SBreak.
--
-- Reserved Notation

inductive Result where
  | normal | broke
  deriving DecidableEq

--          "st0 '=[' c ']=>' st1 '/' s"
--          (at level 40, c custom com at level 99,
--           st0 constr, st1 constr at next level,
--           format "'[hv' st0  =[ '/  ' '[' c ']' '/' ]=>  st1 / s ']'").
--
-- (** Intuitively, [st =[ c ]=> st' / s] means that, if [c] is started in
--     state [st], then it terminates in state [st'] and either signals
--     that the innermost surrounding loop (or the whole program) should
--     exit immediately ([s = SBreak]) or that execution should continue
--     normally ([s = SContinue]).
-- 직관적으로 [st =[ c ]=> st' / s]는 상태 [st]에서 [c]를 시작하면 [st']에서 종료하며 신호 [s]를
-- 낸다는 뜻이다. [s = SBreak]이면 가장 안쪽의 둘러싼 루프 또는 프로그램 전체를 즉시 종료하고,
-- [s = SContinue]이면 정상적으로 실행을 계속한다.
--
--     The definition of the "[st =[ c ]=> st' / s]" relation is very
--     similar to the one we gave above for the regular evaluation
--     relation ([st =[ c ]=> st']) -- we just need to handle the
--     termination signals appropriately:
-- “[st =[ c ]=> st' / s]” 관계는 앞에서 본 일반 평가 관계([st =[ c ]=> st'])와 거의 같다. 종료
-- 신호만 다음과 같이 처리하면 된다.
--
--     - If the command is [skip], then the state doesn't change and
--       execution of any enclosing loop can continue normally.
-- - [skip]이면 상태가 그대로이고 둘러싼 루프는 정상적으로 계속 실행할 수 있다.
--
--     - If the command is [break], the state stays unchanged but we
--       signal a [SBreak].
-- - [break]이면 상태는 그대로지만 [SBreak] 신호를 보낸다.
--
--     - If the command is an assignment, then we update the binding for
--       that variable in the state accordingly and signal that execution
--       can continue normally.
-- - 대입 명령은 상태에서 해당 변수의 값을 갱신하고 정상적으로 계속하라는 신호를 보낸다.
--
--     - If the command is of the form [if b then c1 else c2 end], then
--       the state is updated as in the original semantics of Imp, except
--       that we also propagate the signal from the execution of
--       whichever branch was taken.
-- - [if b then c1 else c2 end]이면 기존 Imp 의미론처럼 상태를 갱신한 뒤, 실제로 실행한 분기에서
-- 나온 신호도 전달한다.
--
--     - If the command is a sequence [c1 ; c2], we first execute
--       [c1].  If this yields a [SBreak], we skip the execution of [c2]
--       and propagate the [SBreak] signal to the surrounding context;
--       the resulting state is the same as the one obtained by
--       executing [c1] alone. Otherwise, we execute [c2] on the state
--       obtained after executing [c1], and propagate the signal
--       generated there.
-- - 순차 명령 [c1 ; c2]이면 먼저 [c1]을 실행한다. 그 결과가 [SBreak]이면 [c2]를 건너뛰고 바깥
-- 문맥에 [SBreak]를 전달한다. 이때 결과 상태는 [c1]만 실행했을 때와 같다. 그렇지 않으면 [c1]의
-- 결과 상태에서 [c2]를 실행하고 거기서 나온 신호를 전달한다.
--
--     - Finally, for a loop of the form [while b do c end], the
--       semantics is almost the same as before. The only difference is
--       that, when [b] evaluates to true, we execute [c] and check the
--       signal that it raises.  If that signal is [SContinue], then the
--       execution proceeds as in the original semantics. Otherwise, we
--       stop the execution of the loop, and the resulting state is the
--       same as the one resulting from the execution of the current
--       iteration.  In either case, since [break] only terminates the
--       innermost loop, [while] signals [SContinue]. *)
-- - 마지막으로 루프 [while b do c end]의 의미는 앞과 거의 같다. 차이는 [b]가 참일 때 [c]를 실행한
-- 뒤 그 신호를 검사하는 점이다. [SContinue]이면 기존 의미론대로 진행한다. 그렇지 않으면 루프를
-- 멈추고 현재 반복에서 나온 상태를 결과로 삼는다. [break]는 가장 안쪽 루프만 종료하므로 어느
-- 경우든 [while] 자체는 [SContinue] 신호를 보낸다.
--
def nestedBreak : Command := [BreakImp|
  X := 0;
  Y := 1;
  while 0 ≠ Y do
    while true do break end;
    X := 1;
    Y := Y - 1
  end]

-- (** Based on the above description, complete the definition of the
--     [ceval] relation. *)
-- 위 설명에 따라 [ceval] 관계의 정의를 완성하라.
--
-- Inductive ceval : com -> state -> result -> state -> Prop :=
--   | E_Skip : forall st,
--       st =[ CSkip ]=> st / SContinue
--   (* FILL IN HERE *)
--
--   where "st '=[' c ']=>' st' '/' s" := (ceval c st s st').

inductive Eval : Command → State → Result → State → Prop where
  | skip : Eval .skip st .normal st
  -- 나머지 평가 규칙을 생성자로 추가한다.

--
/- `break`는 현재 명령열을 중단한다. 루프 규칙은 몸체가 돌려준 신호를
   소비하고 루프 밖으로는 `normal`을 전달한다. -/
local notation:45 st " =[" c "]=> " out " // " sig => Eval c st sig out

-- (** Now prove the following properties of your definition of [ceval]: *)
-- 이제 직접 정의한 [ceval]에 대해 다음 성질들을 증명하라.
--
-- Theorem break_ignore : forall c st st' s,
--      st =[ break; c ]=> st' / s ->
--      st = st'.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem while_continue : forall b c st st' s,
--   st =[ while b do c end ]=> st' / s ->
--   s = SContinue.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem while_stops_on_break : forall b c st st',
--   beval st b = true ->
--   st =[ c ]=> st' / SBreak ->
--   st =[ while b do c end ]=> st' / SContinue.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem seq_continue : forall c1 c2 st st' st'',
--   st =[ c1 ]=> st' / SContinue ->
--   st' =[ c2 ]=> st'' / SContinue ->
--   st =[ c1 ; c2 ]=> st'' / SContinue.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem seq_stops_on_break : forall c1 c2 st st',
--   st =[ c1 ]=> st' / SBreak ->
--   st =[ c1 ; c2 ]=> st' / SBreak.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, advanced, optional (while_break_true) *)
-- **** 연습문제: 별 3개, 심화, 선택 (while_break_true)
-- Theorem while_break_true : forall b c st st',
--   st =[ while b do c end ]=> st' / SContinue ->
--   beval st' b = true ->
--   exists st'', st'' =[ c ]=> st' / SBreak.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 4 stars, advanced, optional (ceval_deterministic) *)
-- **** 연습문제: 별 4개, 심화, 선택 (ceval_deterministic)
-- Theorem ceval_deterministic: forall (c:com) st st1 st2 s1 s2,
--      st =[ c ]=> st1 / s1 ->
--      st =[ c ]=> st2 / s2 ->
--      st1 = st2 /\ s1 = s2.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
-- End BreakImp.

theorem break_ignore (h : Eval (.seq .breakNow c) st s st') : st = st' := by sorry
theorem while_continue (h : Eval (.whileDo b c) st s st') : s = .normal := by sorry
theorem while_stops_on_break (hb : beval st b = true) (h : Eval c st .broke st') :
    Eval (.whileDo b c) st .normal st' := by sorry
theorem seq_continue (hp : Eval p st .normal mid) (hq : Eval q mid .normal st') :
    Eval (.seq p q) st .normal st' := by sorry
theorem seq_stops_on_break (hp : Eval p st .broke st') : Eval (.seq p q) st .broke st' := by sorry
theorem while_break_true (h : Eval (.whileDo b c) st .normal st') (hb : beval st' b = true) :
    ∃ mid, Eval c mid .broke st' := by sorry
theorem deterministic (h : Eval c st s a) (k : Eval c st t b) : a = b ∧ s = t := by sorry
end BreakImp

--
-- (** **** Exercise: 4 stars, standard, optional (add_for_loop)
-- **** 연습문제: 별 4개, 표준, 선택 (add_for_loop)
--
--     Add C-style [for] loops to the language of commands, update the
--     [ceval] definition to define the semantics of [for] loops, and add
--     cases for [for] loops as needed so that all the proofs in this
--     file are accepted by Rocq.
-- 명령 언어에 C 스타일 [for] 루프를 추가하고 [ceval] 정의에 [for]의 의미를 반영하라. 이 파일의
-- 모든 증명을 Rocq가 받아들이도록 필요한 곳에 [for]의 경우를 추가하라.
--
--     A [for] loop should be parameterized by (a) a statement executed
--     initially, (b) a test that is run on each iteration of the loop to
--     determine whether the loop should continue, (c) a statement
--     executed at the end of each loop iteration, and (d) a statement
--     that makes up the body of the loop.  (You don't need to worry
--     about making up a concrete Notation for [for] loops, but feel free
--     to play with this too if you like.) *)
-- [for] 루프는 (a) 시작할 때 실행할 문장, (b) 반복을 계속할지 매회 검사하는 조건, (c) 각 반복의
-- 끝에서 실행할 문장, (d) 루프 본문에 해당하는 문장을 인자로 받아야 한다. [for]를 위한 구체
-- [Notation]까지 만들 필요는 없지만 원하면 직접 만들어 봐도 좋다.
--
-- (* FILL IN HERE
--
--     [] *)
--
-- (* 2026-08-24 10:03 *)

namespace ForImp

/- 마지막 설계 연습. 기존 Imp와 for 루프를 한 언어에서 중첩할 수 있도록
   명령 구문을 확장했다. 평가 규칙과 결정성 증명을 완성한다. -/
inductive Command where
  | skip
  | assign (x : String) (a : AExp)
  | seq (first second : Command)
  | ite (cond : BExp) (yes no : Command)
  | whileDo (cond : BExp) (body : Command)
  | forDo (initial : Command) (cond : BExp) (step body : Command)

def Eval : Command → State → State → Prop := by sorry

theorem deterministic (h₁ : Eval c st a) (h₂ : Eval c st b) : a = b := by sorry

end ForImp

end LF.Imp
