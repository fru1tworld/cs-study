/-
# 03. Lists: Working with Structured Data

# 03. Lists: 구조화된 데이터 다루기

원문: https://softwarefoundations.cis.upenn.edu/lf-current/Lists.html
Lean 내장 `List`와 겹치지 않게 `NatList`를 직접 정의하고, `:::`를 cons 표기로 쓴다.
-/
import SoftwareFoundation.«01_LF».ch01_Basics

namespace LF.Lists



open LF.Basics (even odd eqb leb)

-- (** * Lists: Working with Structured Data *)
-- * Lists: 구조화된 데이터 다루기
--
-- From LF Require Export Induction.
-- Module NatList.
--
-- (* ################################################################# *)
-- (** * Pairs of Numbers *)
-- * 수의 쌍
--
-- (** In an [Inductive] type definition, each constructor can take
--     any number of arguments -- none (as with [true] and [O]), one (as
--     with [S]), or more than one (as with [nybble] and the following): *)
-- [Inductive]로 타입을 정의할 때 생성자는 인수를 몇 개든 받을 수 있다. [true]나 [O]처럼 인수가
-- 없어도 되고, [S]처럼 하나만 받아도 되며, [nybble]이나 다음 예처럼 여러 개를 받아도 된다.
--

/-! ## 자연수 쌍 -/

inductive NatProd where
  | pair (n1 n2 : Nat)
  deriving Repr, DecidableEq

-- Inductive natprod : Type :=
--   | pair (n1 n2 : nat).
--
-- (** This declaration can be read: "The one and only way to
--     construct a pair of numbers is by applying the constructor [pair]
--     to two arguments of type [nat]." *)
-- 이 선언은 “두 수의 쌍을 만드는 유일한 방법은 [nat] 타입의 인수 두 개에 생성자 [pair]를 적용하는
-- 것이다”라고 읽는다.
--
#check (NatProd.pair 3 5 : NatProd)

-- Check (pair 3 5) : natprod.
--
-- (** Functions for extracting the first and second components of a pair
--     can then be defined by pattern matching. *)
-- 이제 패턴 매칭으로 쌍의 첫째 성분과 둘째 성분을 꺼내는 함수를 정의할 수 있다.
--

def NatProd.fst : NatProd → Nat
  | .pair x _ => x

-- Definition fst (p : natprod) : nat :=
--   match p with
--   | pair x y => x
--   end.
--

def NatProd.snd : NatProd → Nat
  | .pair _ y => y

-- Definition snd (p : natprod) : nat :=
--   match p with
--   | pair x y => y
--   end.
--
#eval (NatProd.pair 3 5).fst

-- Compute (fst (pair 3 5)).
-- (* ===> 3 *)
--
-- (** Since pairs will be used heavily in what follows, it will be
--     convenient to write them with the standard mathematical notation
--     [(x,y)] instead of [pair x y].  We can tell Rocq to allow this with
--     a [Notation] declaration. *)
-- 앞으로 쌍을 자주 쓰므로 [pair x y]를 수학에서 흔히 쓰는 [(x,y)]로 적으면 편리하다. Rocq에서는
-- [Notation] 선언으로 이 표기를 허용할 수 있다.
--
-- Notation "( x , y )" := (pair x y).
--
-- (** The new notation can be used both in expressions and in pattern
--     matches. *)
-- 새 표기는 식과 패턴 양쪽에서 쓸 수 있다.
--
-- Compute (fst (3,5)).
--
def NatProd.fst' : NatProd → Nat
  | .pair x _ => x

-- Definition fst' (p : natprod) : nat :=
--   match p with
--   | (x,y) => x
--   end.
--
def NatProd.snd' : NatProd → Nat
  | .pair _ y => y

-- Definition snd' (p : natprod) : nat :=
--   match p with
--   | (x,y) => y
--   end.
--

def NatProd.swap : NatProd → NatProd
  | .pair x y => .pair y x

-- Definition swap_pair (p : natprod) : natprod :=
--   match p with
--   | (x,y) => (y,x)
--   end.
--
-- (** Note that pattern-matching on a pair (with parentheses: [(x, y)])
--     is not to be confused with the "multiple pattern" syntax (with no
--     parentheses: [x, y]) that we have seen previously.  The above
--     examples illustrate pattern matching on a pair with elements [x]
--     and [y], whereas, for example, the definition of [minus] in
--     [Basics] performs pattern matching on the values [n] and [m]:
-- 괄호로 감싼 [(x, y)]는 쌍 하나를 분해하는 패턴이다. 앞에서 본 [x, y]는 괄호 없이 패턴을 여러 개
-- 나열한 것이다. 위 예에서는 쌍 하나의 두 성분을 [x]와 [y]로 받는다. 반면 [Basics]의 [minus]
-- 정의는 두 값 [n]과 [m]을 각각 패턴과 대조한다.
--
--        Fixpoint minus (n m : nat) : nat :=
--          match n, m with
--          | O   , _    => O
--          | S _ , O    => n
--          | S n', S m' => minus n' m'
--          end.
--
--     The distinction is minor, but it is worth understanding that they
--     are not the same. For instance, the following definitions are
--     ill-formed:
-- 차이는 작지만 두 문법을 구별해야 한다. 다음 정의가 잘못된 이유도 여기에 있다.
--
--         (* Can't match on a pair with multiple patterns: *)
-- 여러 패턴을 나열해 쌍 하나를 분해할 수 없다.
--         Definition bad_fst (p : natprod) : nat :=
--           match p with
--           | x, y => x
--           end.
--
--         (* Can't match on multiple values with pair patterns: *)
-- 쌍 패턴 하나로 여러 값을 동시에 대조할 수 없다.
--         Definition bad_minus (n m : nat) : nat :=
--           match n, m with
--           | (O   , _   ) => O
--           | (S _ , O   ) => n
--           | (S n', S m') => bad_minus n' m'
--           end.
-- *)
--
-- (** If we state properties of pairs in a slightly peculiar way, we can
--     sometimes complete their proofs with just reflexivity and its
--     built-in simplification: *)
-- 쌍의 성질을 조금 색다르게 표현하면 [reflexivity]와 그 과정에서 일어나는 단순화만으로도 증명이
-- 끝날 때가 있다.
--
theorem surjective_pairing' (n m : Nat) :
    NatProd.pair n m = .pair (NatProd.pair n m).fst (NatProd.pair n m).snd := rfl

-- Theorem surjective_pairing' : forall (n m : nat),
--   (n,m) = (fst (n,m), snd (n,m)).
-- Proof.
--   reflexivity. Qed.
--
-- (** But just [reflexivity] is not enough if we state the lemma in a more
--     natural way: *)
-- 그런데 보조정리를 좀 더 자연스럽게 쓰면 [reflexivity]만으로는 부족하다.
--
/- p가 변수일 때는 p.fst의 패턴이 결정되지 않는다. p를 생성자별로 나누면
두 사영이 모두 계산되어 원문의 마지막 reflexivity에 해당하는 rfl을 쓸 수 있다. -/
example (p : NatProd) : p = .pair p.fst p.snd := by
  cases p with
  | pair x y => rfl

-- Theorem surjective_pairing_stuck : forall (p : natprod),
--   p = (fst p, snd p).
-- Proof.
--   simpl. (* Doesn't reduce anything! *)
-- 아무 식도 줄어들지 않는다!
-- Abort.
--
-- (** Instead, we need to expose the structure of [p] so that
--     [simpl] can perform the pattern match in [fst] and [snd].  We can
--     do this with [destruct]. *)
-- [fst]와 [snd]의 패턴 매칭을 [simpl]이 계산하려면 먼저 [p]의 구조를 드러내야 한다. [destruct]를
-- 쓰면 된다.
--

theorem surjective_pairing (p : NatProd) : p = .pair p.fst p.snd := by
  cases p; rfl

-- Theorem surjective_pairing : forall (p : natprod),
--   p = (fst p, snd p).
-- Proof.
--   intros p. destruct p as [n m]. simpl. reflexivity. Qed.
--
-- (** Notice that, by contrast with the behavior of [destruct] on
--     [nat]s, where it generates two subgoals, [destruct] generates just
--     one subgoal here.  That's because [natprod]s can only be
--     constructed in one way. *)
-- [nat]에 [destruct]를 적용하면 하위 목표가 두 개 생겼지만 여기서는 하나만 생긴다. [natprod] 값을
-- 만드는 방법이 하나뿐이기 때문이다.
--
-- (** **** Exercise: 1 star, standard (snd_fst_is_swap) *)
-- **** 연습문제: 별 1개, 표준 (snd_fst_is_swap)

/-! ### Exercise: 1 star, standard (snd_fst_is_swap) -/
-- ### 연습문제: 별 1개, 표준 (snd_fst_is_swap)

theorem snd_fst_is_swap (p : NatProd) : NatProd.pair p.snd p.fst = p.swap := by
  sorry

-- Theorem snd_fst_is_swap : forall (p : natprod),
--   (snd p, fst p) = swap_pair p.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 1 star, standard, optional (fst_swap_is_snd) *)
-- **** 연습문제: 별 1개, 표준, 선택 (fst_swap_is_snd)

/-! ### Exercise: 1 star, standard, optional (fst_swap_is_snd) -/
-- ### 연습문제: 별 1개, 표준, 선택 (fst_swap_is_snd)

theorem fst_swap_is_snd (p : NatProd) : p.swap.fst = p.snd := by
  sorry

-- Theorem fst_swap_is_snd : forall (p : natprod),
--   fst (swap_pair p) = snd p.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Lists of Numbers *)
-- * 수의 리스트
--
-- (** Generalizing the definition of pairs, we can describe the
--     type of _lists_ of numbers like this: "A list is either the empty
--     list or else a pair of a number and another list." *)
-- 쌍의 정의를 일반화하면 수의 _리스트_ 타입을 설명할 수 있다. “리스트는 빈 리스트이거나, 수 하나와
-- 다른 리스트 하나를 짝지은 것이다.”
--

/-! ## 자연수 리스트 -/

inductive NatList where
  | nil
  | cons (n : Nat) (l : NatList)
  deriving Repr, DecidableEq

infixr:67 " ::: " => NatList.cons

open NatList

-- Inductive natlist : Type :=
--   | nil
--   | cons (n : nat) (l : natlist).
--
-- (** For example, here is a three-element list: *)
-- 예를 들어 다음은 원소가 셋인 리스트다.
--
def mylist : NatList := .cons 1 (.cons 2 (.cons 3 .nil))

-- Definition mylist := cons 1 (cons 2 (cons 3 nil)).
--
-- (** As with pairs, it is convenient to write lists in familiar
--     notation.  The following declarations allow us to use [::] as an
--     infix [cons] operator and square brackets as an "outfix" notation
--     for constructing lists. *)
-- 쌍과 마찬가지로 리스트도 익숙한 표기로 쓰면 편리하다. 다음 선언을 추가하면 [cons]를 중위 연산자
-- [::]로 쓸 수 있고 대괄호로 원소들을 감싸 리스트를 만들 수 있다.
--
-- Notation "x :: l" := (cons x l)
--                      (at level 60, right associativity).
-- Notation "[ ]" := nil.
-- Notation "[ x ; .. ; y ]" := (cons x .. (cons y nil) ..).
--
-- (** It is not necessary to understand the details of these
--     declarations, but here is roughly what's going on in case you are
--     interested.  The "[right associativity]" annotation tells Rocq how to
--     parenthesize expressions involving multiple uses of [::] so that,
--     for example, the next three declarations mean exactly the same
--     thing: *)
-- 선언의 세부 사항을 모두 이해할 필요는 없다. 대략적인 원리를 살펴보자. [right associativity]는
-- [::]가 여러 번 나오는 식에 괄호를 어떻게 칠지 Rocq에 알려 준다. 그래서 다음 세 선언의 뜻은
-- 완전히 같다.
--
def mylist1 : NatList := 1 ::: (2 ::: (3 ::: nil))

-- Definition mylist1 := 1 :: (2 :: (3 :: nil)).
def mylist2 : NatList := 1 ::: 2 ::: 3 ::: nil

-- Definition mylist2 := 1 :: 2 :: 3 :: nil.
def mylist3 : NatList := [1, 2, 3].foldr NatList.cons .nil

-- Definition mylist3 := [1;2;3].
--
-- (** The "[at level 60]" part tells Rocq how to parenthesize
--     expressions that involve both [::] and some other infix operator.
--     For example, since we defined [+] as infix notation for the [plus]
--     function at level 50,
-- [at level 60]은 [::]와 다른 중위 연산자가 한 식에 함께 나올 때 괄호를 어떻게 칠지 정한다. 예를
-- 들어 [plus]의 중위 표기 [+]는 다음처럼 우선순위 50으로 선언했다.
--
--   Notation "x + y" := (plus x y) (at level 50, left associativity).
--
--     the [+] operator will bind tighter than [::], so [1 + 2 :: [3]]
--     will be parsed, as we'd expect, as [(1 + 2) :: [3]] rather than [1
-- 따라서 [+]가 [::]보다 먼저 묶인다. [1 + 2 :: [3]]은 예상대로 [(1 + 2) :: [3]]으로 해석된다.
--     + (2 :: [3])].
--
--     (Expressions like "[1 + 2 :: [3]]" can be a little confusing when
--     you read them in a [.v] file.  The inner brackets, around 3,
--     indicate a list, but the outer brackets, which are invisible in
--     the HTML rendering, are there to instruct the "rocq doc" tool that
--     the bracketed part should be displayed as Rocq code rather than
--     running text.)
-- [.v] 파일에서 “[1 + 2 :: [3]]” 같은 식을 읽으면 대괄호가 헷갈릴 수 있다. 3을 감싼 안쪽 대괄호는
-- 리스트를 나타낸다. HTML에서 보이지 않는 바깥 대괄호는 “rocq doc”에 안쪽 내용을 일반 문장이
-- 아니라 Rocq 코드로 표시하라고 알려 준다.
--
--     The second and third [Notation] declarations above introduce the
--     standard square-bracket notation for lists; the right-hand side of
--     the third one illustrates Rocq's syntax for declaring n-ary
--     notations and translating them to nested sequences of binary
--     constructors.
-- 위의 두 번째와 세 번째 [Notation] 선언은 리스트를 대괄호로 쓰는 표준 표기를 도입한다. 세 번째
-- 선언의 오른쪽을 보면 Rocq에서 인수가 여러 개인 표기를 선언하고 이항 생성자를 중첩한 식으로
-- 바꾸는 문법을 알 수 있다.
--
--     Again, don't worry if some of these parsing details are puzzling:
--     all the notations you'll need in this course will be defined for
--     you. *)
-- 구문 분석의 세부 사항이 아직 낯설어도 괜찮다. 이 과정에 필요한 표기는 모두 미리 정의해 둔다.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Repeat *)
-- *** 같은 원소 반복하기
--
-- (** Next let's look at several functions for constructing and
--     manipulating lists.  First is the [repeat] function, which takes a
--     number [n] and a [count] and returns a list of length [count] in
--     which every element is [n]. *)
-- 이제 리스트를 만들고 다루는 몇 가지 함수를 살펴보자. 첫 번째 함수 [repeat]는 수 [n]과 횟수
-- [count]를 받아 모든 원소가 [n]이고 길이가 [count]인 리스트를 반환한다.
--

def repeat' (n : Nat) : Nat → NatList
  | 0 => nil
  | count + 1 => n ::: repeat' n count

-- Fixpoint repeat (n count : nat) : natlist :=
--   match count with
--   | O => nil
--   | S count' => n :: (repeat n count')
--   end.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Length *)
-- *** 길이
--
-- (** The [length] function calculates the length of a list. *)
-- [length]는 리스트의 길이를 계산한다.
--

def length : NatList → Nat
  | nil => 0
  | _ ::: t => length t + 1

-- Fixpoint length (l:natlist) : nat :=
--   match l with
--   | nil => O
--   | h :: t => S (length t)
--   end.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Append *)
-- *** 이어 붙이기
--
-- (** The [app] function appends (concatenates) two lists. *)
-- [app]은 두 리스트를 이어 붙인다.
--

def app : NatList → NatList → NatList
  | nil, l2 => l2
  | h ::: t, l2 => h ::: app t l2

instance : Append NatList := ⟨app⟩

-- Fixpoint app (l1 l2 : natlist) : natlist :=
--   match l1 with
--   | nil    => l2
--   | h :: t => h :: (app t l2)
--   end.
--
-- (** Since [app] will be used extensively, it is again convenient
--     to have an infix operator for it. *)
-- [app]도 자주 쓰이므로 중위 연산자를 두면 편리하다.
--
-- Notation "x ++ y" := (app x y)
--                      (right associativity, at level 60).
--
-- Example test_app1:             [1;2;3] ++ [4;5] = [1;2;3;4;5].
-- Proof. reflexivity. Qed.
example (l : NatList) : nil ++ l = l := rfl

-- Example test_app2:             nil ++ [4;5] = [4;5].
-- Proof. reflexivity. Qed.
example : (1 ::: 2 ::: 3 ::: nil) ++ nil = 1 ::: 2 ::: 3 ::: nil := rfl

-- Example test_app3:             [1;2;3] ++ nil = [1;2;3].
-- Proof. reflexivity. Qed.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Head and Tail *)
-- *** 머리와 꼬리
--
-- (** Here are two more handy functions for working with lists.
--     The [hd] function returns the first element (the "head") of the
--     list, while [tl] returns everything but the first element (the
--     "tail").  Since the empty list has no first element, we pass
--     a default value to be returned in that case.  *)
-- 리스트를 다룰 때 편리한 함수가 두 개 더 있다. [hd]는 리스트의 첫 원소(머리)를 반환하고, [tl]은
-- 첫 원소를 뺀 나머지(꼬리)를 반환한다. 빈 리스트에는 첫 원소가 없으므로 그때 반환할 기본값을 [hd]에
-- 함께 넘긴다.
--

def hd (default : Nat) : NatList → Nat
  | nil => default
  | h ::: _ => h

-- Definition hd (default : nat) (l : natlist) : nat :=
--   match l with
--   | nil => default
--   | h :: t => h
--   end.
--

def tl : NatList → NatList
  | nil => nil
  | _ ::: t => t

example : (1 ::: 2 ::: 3 ::: nil) ++ (4 ::: 5 ::: nil) = 1 ::: 2 ::: 3 ::: 4 ::: 5 ::: nil := rfl

-- Definition tl (l : natlist) : natlist :=
--   match l with
--   | nil => nil
--   | h :: t => t
--   end.
--
example : hd 0 (1 ::: 2 ::: 3 ::: nil) = 1 := rfl

-- Example test_hd1:             hd 0 [1;2;3] = 1.
-- Proof. reflexivity. Qed.
example : hd 0 nil = 0 := rfl

-- Example test_hd2:             hd 0 [] = 0.
-- Proof. reflexivity. Qed.
example : tl (1 ::: 2 ::: 3 ::: nil) = 2 ::: 3 ::: nil := rfl

-- Example test_tl:              tl [1;2;3] = [2;3].
-- Proof. reflexivity. Qed.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Exercises *)
-- *** 연습문제
--
-- (** **** Exercise: 2 stars, standard, especially useful (list_funs)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (list_funs)
--
--     Complete the definitions of [nonzeros], [oddmembers], and
--     [countoddmembers] below. Have a look at the tests to understand
--     what these functions should do. *)
-- 아래 [nonzeros], [oddmembers], [countoddmembers]의 정의를 완성하라. 각 함수가 어떤 결과를 내야
-- 하는지 테스트에서 확인하라.
--

/-! ### Exercise: 2 stars, standard (list_funs) -/
-- ### 연습문제: 별 2개, 표준 (list_funs)

def nonzeros (l : NatList) : NatList := sorry

example : nonzeros (0 ::: 1 ::: 0 ::: 2 ::: 3 ::: 0 ::: 0 ::: nil) = 1 ::: 2 ::: 3 ::: nil := by sorry

-- Fixpoint nonzeros (l:natlist) : natlist
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_nonzeros:
--   nonzeros [0;1;0;2;3;0;0] = [1;2;3].
--   (* FILL IN HERE *) Admitted.
--

def oddmembers (l : NatList) : NatList := sorry

example : oddmembers (0 ::: 1 ::: 0 ::: 2 ::: 3 ::: 0 ::: 0 ::: nil) = 1 ::: 3 ::: nil := by sorry

-- Fixpoint oddmembers (l:natlist) : natlist
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_oddmembers:
--   oddmembers [0;1;0;2;3;0;0] = [1;3].
--   (* FILL IN HERE *) Admitted.
--
-- (** For the next problem, [countoddmembers], we're giving you a header
--     that uses the keyword [Definition] instead of [Fixpoint].  The
--     point of stating the question this way is to encourage you to
--     implement the function by using already-defined functions, rather
--     than writing your own recursive definition. *)
-- 다음 문제의 [countoddmembers] 선언에는 [Fixpoint] 대신 [Definition]을 썼다. 재귀 함수를 새로
-- 정의하지 않고 이미 정의한 함수들을 조합해 구현해 보라는 뜻이다.
--

def countoddmembers (l : NatList) : Nat := sorry

example : countoddmembers (1 ::: 0 ::: 3 ::: 1 ::: 4 ::: 5 ::: nil) = 4 := by sorry
example : countoddmembers (0 ::: 2 ::: 4 ::: nil) = 0 := by sorry
example : countoddmembers nil = 0 := by sorry

-- Definition countoddmembers (l:natlist) : nat
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_countoddmembers1:
--   countoddmembers [1;0;3;1;4;5] = 4.
--   (* FILL IN HERE *) Admitted.
--
-- Example test_countoddmembers2:
--   countoddmembers [0;2;4] = 0.
--   (* FILL IN HERE *) Admitted.
--
-- Example test_countoddmembers3:
--   countoddmembers nil = 0.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, advanced (alternate)
-- **** 연습문제: 별 3개, 심화 (alternate)
--
--     Complete the following definition of [alternate], which
--     interleaves two lists into one, alternating between elements taken
--     from the first list and elements from the second.  See the tests
--     below for more specific examples.
-- 아래 [alternate]의 정의를 완성하라. 이 함수는 첫째 리스트와 둘째 리스트에서 원소를 번갈아 꺼내
-- 하나의 리스트로 엮는다. 구체적인 예는 아래 테스트를 참고하라.
--
--     Hint: there are natural ways of writing [alternate] that fail to
--     satisfy Rocq's requirement that all [Fixpoint] definitions be
--     _structurally recursive_, as mentioned in [Basics]. If you
--     encounter this difficulty, consider pattern matching against both
--     lists at the same time with the "multiple pattern" syntax we've
--     seen before. *)
-- 힌트. [alternate]를 자연스럽게 작성해도 [Basics]에서 본 Rocq의 조건, 즉 모든 [Fixpoint] 정의가
-- _구조적으로 재귀_해야 한다는 조건을 어길 수 있다. 이 문제가 생기면 앞에서 본 다중 패턴 문법으로
-- 두 리스트를 동시에 분해해 보라.
--

/-! ### Exercise: 3 stars, advanced (alternate) -/
-- ### 연습문제: 별 3개, 심화 (alternate)

def alternate (l1 l2 : NatList) : NatList := sorry

example : alternate (1 ::: 2 ::: 3 ::: nil) (4 ::: 5 ::: 6 ::: nil)
    = 1 ::: 4 ::: 2 ::: 5 ::: 3 ::: 6 ::: nil := by sorry
example : alternate (1 ::: nil) (4 ::: 5 ::: 6 ::: nil) = 1 ::: 4 ::: 5 ::: 6 ::: nil := by sorry
example : alternate (1 ::: 2 ::: 3 ::: nil) (4 ::: nil) = 1 ::: 4 ::: 2 ::: 3 ::: nil := by sorry
example : alternate nil (20 ::: 30 ::: nil) = 20 ::: 30 ::: nil := by sorry

-- Fixpoint alternate (l1 l2 : natlist) : natlist
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_alternate1:
--   alternate [1;2;3] [4;5;6] = [1;4;2;5;3;6].
--   (* FILL IN HERE *) Admitted.
--
-- Example test_alternate2:
--   alternate [1] [4;5;6] = [1;4;5;6].
--   (* FILL IN HERE *) Admitted.
--
-- Example test_alternate3:
--   alternate [1;2;3] [4] = [1;4;2;3].
--   (* FILL IN HERE *) Admitted.
--
-- Example test_alternate4:
--   alternate [] [20;30] = [20;30].
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Bags via Lists *)
-- *** 리스트로 다중집합 구현하기
--
-- (** A [bag] (or [multiset]) is like a set, except that each element
--     can appear multiple times rather than just once.  One way of
--     representating a bag of numbers is as a list. *)
-- [bag](또는 [multiset], 다중집합)은 집합과 비슷하지만 같은 원소가 여러 번 나타날 수 있다. 수를
-- 담은 다중집합은 리스트로 표현할 수 있다.
--

/-! ## 리스트로 구현하는 bag(multiset) -/

abbrev Bag := NatList

-- Definition bag := natlist.
--
-- (** **** Exercise: 3 stars, standard, especially useful (bag_functions)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (bag_functions)
--
--     Complete the following definitions for the functions [count],
--     [sum], [add], and [member] for bags. *)
-- 다중집합을 다루는 함수 [count], [sum], [add], [member]의 정의를 완성하라.
--

/-! ### Exercise: 3 stars, standard (bag_functions) -/
-- ### 연습문제: 별 3개, 표준 (bag_functions)

def count (v : Nat) (s : Bag) : Nat := sorry

example : count 1 (1 ::: 2 ::: 3 ::: 1 ::: 4 ::: 1 ::: nil) = 3 := by sorry
example : count 6 (1 ::: 2 ::: 3 ::: 1 ::: 4 ::: 1 ::: nil) = 0 := by sorry

-- Fixpoint count (v : nat) (s : bag) : nat
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (** All these proofs can be completed with [reflexivity]. *)
-- 여기 나오는 증명은 모두 [reflexivity]로 끝낼 수 있다.
--
-- Example test_count1:              count 1 [1;2;3;1;4;1] = 3.
--  (* FILL IN HERE *) Admitted.
-- Example test_count2:              count 6 [1;2;3;1;4;1] = 0.
--  (* FILL IN HERE *) Admitted.
--
-- (** Multiset [sum] is similar to set [union]: [sum a b] contains all
--     the elements of [a] and those of [b].  (Mathematicians usually
--     define [union] on multisets a little bit differently -- using max
--     instead of sum -- which is why we don't call this operation
--     [union].)
-- 다중집합의 [sum]은 집합의 합집합 [union]과 비슷하다. [sum a b]에는 [a]와 [b]의 원소가 모두
-- 들어간다. 수학에서는 다중집합의 합집합을 정의할 때 각 원소의 출현 횟수를 더하지 않고 두 횟수 중
-- 최댓값을 취한다. 그래서 여기서는 이 연산을 [union]이라 부르지 않는다.
--
--     We've deliberately given you a header that does not give explicit
--     names to the arguments.  Implement [sum] in terms of an
--     already-defined function, without changing the header. *)
-- 일부러 선언부에서 인수의 이름을 생략했다. 선언부를 그대로 두고 이미 정의한 함수를 이용해 [sum]을
-- 구현하라.
--

def sum (s1 s2 : Bag) : Bag := sorry

example : count 1 (sum (1 ::: 2 ::: 3 ::: nil) (1 ::: 4 ::: 1 ::: nil)) = 3 := by sorry

-- Definition sum : bag -> bag -> bag
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_sum1:              count 1 (sum [1;2;3] [1;4;1]) = 3.
--  (* FILL IN HERE *) Admitted.
--

def add (v : Nat) (s : Bag) : Bag := sorry

example : count 1 (add 1 (1 ::: 4 ::: 1 ::: nil)) = 3 := by sorry
example : count 5 (add 1 (1 ::: 4 ::: 1 ::: nil)) = 0 := by sorry

-- Definition add (v : nat) (s : bag) : bag
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_add1:                count 1 (add 1 [1;4;1]) = 3.
--  (* FILL IN HERE *) Admitted.
-- Example test_add2:                count 5 (add 1 [1;4;1]) = 0.
--  (* FILL IN HERE *) Admitted.
--

def member (v : Nat) (s : Bag) : Bool := sorry

example : member 1 (1 ::: 4 ::: 1 ::: nil) = true := by sorry
example : member 2 (1 ::: 4 ::: 1 ::: nil) = false := by sorry

-- Fixpoint member (v : nat) (s : bag) : bool
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_member1:             member 1 [1;4;1] = true.
--  (* FILL IN HERE *) Admitted.
--
-- Example test_member2:             member 2 [1;4;1] = false.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, optional (bag_more_functions)
-- **** 연습문제: 별 3개, 표준, 선택 (bag_more_functions)
--
--     Here are some more [bag] functions for you to practice with. *)
-- [bag] 함수를 몇 가지 더 작성해 보라.
--
-- (** When [remove_one] is applied to a bag without the number to
--     remove, it should return the same bag unchanged.  (This exercise
--     is optional, but students following the advanced track will need
--     to fill in the definition of [remove_one] for a later
--     exercise.) *)
-- 다중집합에 삭제할 수가 없다면 [remove_one]은 원래 다중집합을 그대로 반환해야 한다. 이 문제는
-- 선택이지만 심화 과정을 따르는 독자는 뒤의 연습문제에 [remove_one]이 필요하므로 정의를 완성해
-- 두어야 한다.
--

/-! ### Exercise: 3 stars, standard, optional (bag_more_functions) -/
-- ### 연습문제: 별 3개, 표준, 선택 (bag_more_functions)

def removeOne (v : Nat) (s : Bag) : Bag := sorry

example : count 5 (removeOne 5 (2 ::: 1 ::: 5 ::: 4 ::: 1 ::: nil)) = 0 := by sorry
example : count 5 (removeOne 5 (2 ::: 1 ::: 5 ::: 4 ::: 5 ::: 1 ::: 4 ::: nil)) = 1 := by sorry

-- Fixpoint remove_one (v : nat) (s : bag) : bag
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_remove_one1:
--   count 5 (remove_one 5 [2;1;5;4;1]) = 0.
--   (* FILL IN HERE *) Admitted.
--
example : count 5 (removeOne 5 (2 ::: 1 ::: 4 ::: 1 ::: nil)) = 0 := by sorry

-- Example test_remove_one2:
--   count 5 (remove_one 5 [2;1;4;1]) = 0.
--   (* FILL IN HERE *) Admitted.
--
example : count 4 (removeOne 5 (2 ::: 1 ::: 4 ::: 5 ::: 1 ::: 4 ::: nil)) = 2 := by sorry

-- Example test_remove_one3:
--   count 4 (remove_one 5 [2;1;4;5;1;4]) = 2.
--   (* FILL IN HERE *) Admitted.
--
-- Example test_remove_one4:
--   count 5 (remove_one 5 [2;1;5;4;5;1;4]) = 1.
--   (* FILL IN HERE *) Admitted.
--

def removeAll (v : Nat) (s : Bag) : Bag := sorry

example : count 5 (removeAll 5 (2 ::: 1 ::: 5 ::: 4 ::: 5 ::: 1 ::: 4 ::: 5 ::: 1 ::: 4 ::: nil)) = 0 := by sorry

-- Fixpoint remove_all (v:nat) (s:bag) : bag
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
example : count 5 (removeAll 5 (2 ::: 1 ::: 5 ::: 4 ::: 1 ::: nil)) = 0 := by sorry

-- Example test_remove_all1:  count 5 (remove_all 5 [2;1;5;4;1]) = 0.
--  (* FILL IN HERE *) Admitted.
example : count 5 (removeAll 5 (2 ::: 1 ::: 4 ::: 1 ::: nil)) = 0 := by sorry

-- Example test_remove_all2:  count 5 (remove_all 5 [2;1;4;1]) = 0.
--  (* FILL IN HERE *) Admitted.
example : count 4 (removeAll 5 (2 ::: 1 ::: 4 ::: 5 ::: 1 ::: 4 ::: nil)) = 2 := by sorry

-- Example test_remove_all3:  count 4 (remove_all 5 [2;1;4;5;1;4]) = 2.
--  (* FILL IN HERE *) Admitted.
-- Example test_remove_all4:  count 5 (remove_all 5 [2;1;5;4;5;1;4;5;1;4]) = 0.
--  (* FILL IN HERE *) Admitted.
--

def included (s1 s2 : Bag) : Bool := sorry

example : included (1 ::: 2 ::: nil) (2 ::: 1 ::: 4 ::: 1 ::: nil) = true := by sorry
example : included (1 ::: 2 ::: 2 ::: nil) (2 ::: 1 ::: 4 ::: 1 ::: nil) = false := by sorry

-- Fixpoint included (s1 : bag) (s2 : bag) : bool
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_included1:              included [1;2] [2;1;4;1] = true.
--  (* FILL IN HERE *) Admitted.
-- Example test_included2:              included [1;2;2] [2;1;4;1] = false.
--  (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (add_inc_count)
-- **** 연습문제: 별 2개, 표준, 선택 (add_inc_count)
--
--     Adding a value to a bag should increase the value's count by one.
--     State this as a theorem and prove it in Rocq. *)
-- 다중집합에 값을 하나 추가하면 그 값이 나타나는 횟수가 하나 늘어나야 한다. 이 성질을 정리로 쓰고
-- Rocq에서 증명하라.
-- (*

/-! ### Exercise: 2 stars, standard, especially useful (add_inc_count) -/
-- ### 연습문제: 별 2개, 표준, 특히 유용 (add_inc_count)

theorem add_inc_count (v : Nat) (s : Bag) : count v (add v s) = count v s + 1 := by
  sorry

-- Theorem add_inc_count : ...
-- Proof.
--   ...
-- Qed.
-- *)
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_add_inc_count : option (nat*string) := None.
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Reasoning About Lists *)
-- * 리스트의 성질 증명하기
--
-- (** As with numbers, simple facts about list-processing
--     functions can sometimes be proved entirely by simplification.  For
--     example, just [reflexivity] is enough for this theorem... *)
-- 수에서와 마찬가지로 리스트를 처리하는 함수의 간단한 성질은 단순화만으로 증명할 수 있다. 예를
-- 들어 다음 정리에는 [reflexivity]면 충분하다.
--
theorem nil_app (l : NatList) : nil ++ l = l := rfl

-- Theorem nil_app : forall l : natlist,
--   [] ++ l = l.
-- Proof. reflexivity. Qed.
--
-- (** ...because the [[]] is substituted into the "scrutinee" (the
--     expression whose value is being "scrutinized" by the match) in the
--     definition of [app], allowing the match itself to be simplified. *)
-- [app] 정의에서 패턴과 대조할 식에 [[]]가 대입되므로 패턴 매칭 자체를 계산할 수 있기 때문이다.
--
-- (** Also, as with numbers, it is sometimes helpful to perform case
--     analysis on the possible shapes -- empty or non-empty -- of an unknown
--     list. *)
-- 수에서와 마찬가지로, 아직 구조를 모르는 리스트가 빈 경우와 비어 있지 않은 경우를 나누어 살펴보는
-- 방법도 유용하다.
--
theorem tl_length_pred (l : NatList) : Nat.pred (length l) = length (tl l) := by
  cases l <;> rfl

-- Theorem tl_length_pred : forall l:natlist,
--   pred (length l) = length (tl l).
-- Proof.
--   intros l. destruct l as [| n l'].
--   - (* l = nil *)
--     reflexivity.
--   - (* l = cons n l' *)
--     reflexivity.  Qed.
--
-- (** Here, the [nil] case works because we've chosen to define
--     [tl nil = nil]. Notice that the [as] annotation on the [destruct]
--     tactic here introduces two names, [n] and [l'], corresponding to
--     the fact that the [cons] constructor for lists takes two
--     arguments (the head and tail of the list it is constructing). *)
-- [nil]인 경우는 [tl nil = nil]로 정의했으므로 성립한다. 여기서 [destruct]의 [as] 뒤에 이름 [n]과
-- [l']을 두 개 쓴다. 리스트 생성자 [cons]가 머리와 꼬리 두 인수를 받기 때문이다.
--
-- (** Usually, though, interesting theorems about lists require
--     induction for their proofs.  We'll see how to do this next. *)
-- 하지만 리스트의 좀 더 흥미로운 성질을 증명하려면 대개 귀납법이 필요하다. 다음으로 그 방법을
-- 살펴보자.
--
-- (** (Micro-Sermon: As we get deeper into this material, simply
--     _reading_ proof scripts will not help you very much.  Rather, it
--     is important to step through the details of each one using Rocq and
--     think about what each step achieves.  Otherwise it is more or less
--     guaranteed that the exercises will make no sense when you get to
--     them.  'Nuff said.) *)
-- 잠깐 당부한다. 앞으로는 증명 스크립트를 _읽기만_ 해서는 얻을 수 있는 것이 많지 않다. Rocq에서 각
-- 증명을 한 단계씩 실행하면서 무엇이 달라지는지 생각해 보라. 그렇지 않으면 연습문제에 이르러
-- 무엇을 하라는 것인지 이해하기 어려울 것이다. 당부는 이쯤 하자.
--
-- (* ================================================================= *)
-- (** ** Induction on Lists *)
-- ** 리스트에 대한 귀납법
--
-- (** Proofs by induction over datatypes like [natlist] are a
--     little less familiar than standard natural number induction, but
--     the idea is equally simple.  Each [Inductive] declaration defines
--     a set of data values that can be built up using the declared
--     constructors.  For example, a boolean can be either [true] or
--     [false]; a number can be either [O] or else [S] applied to another
--     number; and a list can be either [nil] or else [cons] applied to a
--     number and a list.  Moreover, applications of the declared
--     constructors to one another are the _only_ possible shapes that
--     elements of an inductively defined set can have.
-- [natlist] 같은 데이터 타입에 대한 귀납법은 자연수에 대한 귀납법보다 낯설 수 있지만 원리는 똑같이
-- 간단하다. [Inductive] 선언은 거기에 적힌 생성자로 만들 수 있는 값들의 집합을 정의한다. 불 값은
-- [true]이거나 [false]다. 수는 [O]이거나 다른 수에 [S]를 적용한 값이다. 리스트는 [nil]이거나 수와
-- 리스트에 [cons]를 적용한 값이다. 귀납적으로 정의한 집합의 모든 원소는 _오직_ 선언한 생성자를
-- 이처럼 조합해서 만들 수 있다.
--
--     This last fact directly gives rise to a way of reasoning about
--     inductively defined sets: a number is either [O] or else it is [S]
--     applied to some _smaller_ number; a list is either [nil] or else
--     it is [cons] applied to some number and some _smaller_ list;
--     etc.  Thus, if we have in mind some proposition [P] that mentions a
--     list [l] and we want to argue that [P] holds for _all_ lists, we
--     can reason as follows:
-- 여기서 귀납적으로 정의한 집합을 다루는 추론 방법이 나온다. 수는 [O]이거나 _더 작은_ 수에 [S]를
-- 적용한 값이다. 리스트는 [nil]이거나 수 하나와 _더 작은_ 리스트에 [cons]를 적용한 값이다. 따라서
-- 리스트 [l]에 관한 명제 [P]가 _모든_ 리스트에 대해 성립함을 보이려면 다음과 같이 추론할 수 있다.
--
--       - First, show that [P] is true of [l] when [l] is [nil].
-- - 먼저 [l]이 [nil]일 때 [P]가 참임을 보인다.
--
--       - Then show that [P] is true of [l] when [l] is [cons n l'] for
--         some number [n] and some smaller list [l'], assuming that [P]
--         is true for [l'].
-- - 다음으로 수 [n]과 더 작은 리스트 [l']에 대해 [l]이 [cons n l']인 경우를 생각한다. [l']에서 [P]가
-- 참이라고 가정하고 [l]에서도 [P]가 참임을 보인다.
--
--     Since larger lists can always be broken down into smaller ones,
--     eventually reaching [nil], these two arguments together establish
--     the truth of [P] for all lists [l].
-- 긴 리스트를 더 작은 리스트로 계속 분해하면 결국 [nil]에 이르므로 이 두 단계로 모든 리스트 [l]에
-- 대해 [P]가 참임을 보일 수 있다.
--
--     Here's a concrete example: *)
-- 구체적인 예를 살펴보자.
--
-- Theorem app_assoc : forall l1 l2 l3 : natlist,
--   (l1 ++ l2) ++ l3 = l1 ++ (l2 ++ l3).
-- Proof.
--   intros l1 l2 l3. induction l1 as [| n l1' IHl1'].
--   - (* l1 = nil *)
--     reflexivity.
--   - (* l1 = cons n l1' *)
--     simpl. rewrite -> IHl1'. reflexivity.  Qed.
--
-- (** Notice that, as we saw with induction on natural numbers,
--     the [as...] clause provided to the [induction] tactic gives a name
--     to the induction hypothesis corresponding to the smaller list
--     [l1'] in the [cons] case.
-- 자연수에 대한 귀납법에서처럼 [induction]의 [as...] 절로 귀납 가설에 이름을 붙인다. [cons]인
-- 경우에는 더 작은 리스트 [l1']에 대한 가설이다.
--
--     Once again, this Rocq proof is not especially illuminating as a
--     static document -- it is easy to see what's going on if you are
--     reading the proof in an interactive Rocq session and you can see
--     the current goal and context at each point, but this state is not
--     visible in the written-down parts of the Rocq proof.  So a
--     natural-language proof -- one written for human readers -- would
--     include more explicit signposts; in particular, it helps the
--     reader stay oriented to remind them exactly what the induction
--     hypothesis is in the second case. *)
-- 이 Rocq 증명도 글로 적힌 스크립트만 읽어서는 흐름을 파악하기 어렵다. 대화형 Rocq 세션에서는 각
-- 단계의 목표와 문맥을 볼 수 있어 무슨 일이 일어나는지 알기 쉽지만, 스크립트에는 그 상태가
-- 드러나지 않는다. 사람이 읽을 자연어 증명에는 흐름을 따라갈 단서를 더 자세히 적는다. 특히 두 번째
-- 경우에 귀납 가설의 내용을 다시 밝혀 주면 독자가 길을 잃지 않는다.
--
-- (** For comparison, here is an informal proof of the same theorem. *)
-- 비교를 위해 같은 정리를 비형식적으로 증명해 보자.
--
-- (** _Theorem_: For all lists [l1], [l2], and [l3],
--                [(l1 ++ l2) ++ l3 = l1 ++ (l2 ++ l3)].
-- _정리_. 모든 리스트 [l1], [l2], [l3]에 대해 [(l1 ++ l2) ++ l3 = l1 ++ (l2 ++ l3)]이다.
--
--    _Proof_: By induction on [l1].
-- _증명_. [l1]에 대한 귀납법을 쓴다.
--
--    - First, suppose [l1 = []].  We must show
-- - 먼저 [l1 = []]이라고 하자. 보일 식은 다음과 같다.
--
--        ([] ++ l2) ++ l3 = [] ++ (l2 ++ l3),
--
--      which follows directly from the definition of [++].
-- 이는 [++]의 정의에서 곧바로 나온다.
--
--    - Next, suppose [l1 = n::l1'], with
-- - 다음으로 [l1 = n::l1']이라고 하고 다음을 가정하자.
--
--        (l1' ++ l2) ++ l3 = l1' ++ (l2 ++ l3)
--
--      (the induction hypothesis). We must show
-- 이것이 귀납 가설이다. 보일 식은 다음과 같다.
--
--        ((n :: l1') ++ l2) ++ l3 = (n :: l1') ++ (l2 ++ l3).
--
--      By the definition of [++], this follows from
-- [++]의 정의에 따라 다음 식을 보이면 된다.
--
--        n :: ((l1' ++ l2) ++ l3) = n :: (l1' ++ (l2 ++ l3)),
--
--      which is immediate from the induction hypothesis.  [] *)
-- 이는 귀납 가설에서 곧바로 나온다. []
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Generalizing Statements *)
-- *** 명제 일반화하기
--
-- (** In some situations, it is necessary to generalize a
--     statement in order to prove it by induction.  Intuitively, the
--     reason is that a more general statement also yields a more general
--     (stronger) inductive hypothesis.  If you find yourself stuck in a
--     proof, it may help to step back and see whether you can prove a
--     stronger statement. *)
-- 귀납법으로 증명하려면 때로는 명제를 일반화해야 한다. 더 일반적인 명제를 증명하기로 하면 귀납
-- 가설도 더 일반적이고 강해지기 때문이다. 증명하다 막히면 한 걸음 물러서서 더 강한 명제를 증명할
-- 수 있는지 살펴보라.
--
/- 두 리스트의 반복 횟수를 같은 변수로 묶으면 귀납 가설도 같은 횟수에만 쓸 수 있다.
아래 repeat_plus는 두 번째 횟수를 따로 받아 귀납 가설을 필요한 합에 적용할 수 있다. -/
#check (∀ c n : Nat, repeat' n c ++ repeat' n c = repeat' n (c + c))

-- Theorem repeat_double_firsttry : forall c n: nat,
--   repeat n c ++ repeat n c = repeat n (c + c).
-- Proof.
--   intros c. induction c as [| c' IHc'].
--   - (* c = 0 *)
--     intros n. simpl. reflexivity.
--   - (* c = S c' *)
--     intros n. simpl.
--     (*  Now we seem to be stuck.  The IH cannot be used to
--         rewrite [repeat n (c' + S c')]: it only works
--         for [repeat n (c' + c')]. If the IH were more liberal here
--         (e.g., if it worked for an arbitrary second summand),
--         the proof would go through. *)
-- 여기서는 더 나아가기 어렵다. 귀납 가설은 [repeat n (c' + c')]에만 적용할 수 있어
-- [repeat n (c' + S c')]를 다시 쓸 수 없다. 둘째 항이 어떤 수이든 적용할 수 있는 귀납 가설이었다면
-- 증명을 마칠 수 있었을 것이다.
-- Abort.
--
-- (** To get a more general inductive hypothesis, we can generalize
--     the statement as follows: *)
-- 더 일반적인 귀납 가설을 얻으려면 다음처럼 명제를 일반화하면 된다.
--
theorem repeat_plus (c₁ c₂ n : Nat) : repeat' n c₁ ++ repeat' n c₂ = repeat' n (c₁ + c₂) := by
  induction c₁ with
  | zero => simp [repeat', nil_app]
  | succ c ih =>
    rw [Nat.succ_add]
    exact congrArg (NatList.cons n) ih

-- Theorem repeat_plus: forall c1 c2 n: nat,
--     repeat n c1 ++ repeat n c2 = repeat n (c1 + c2).
-- Proof.
--   intros c1 c2 n.
--   induction c1 as [| c1' IHc1'].
--   - simpl. reflexivity.
--   - simpl.
--     rewrite <- IHc1'.
--     reflexivity.
--   Qed.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Reversing a List *)
-- *** 리스트 뒤집기
--
-- (** For a slightly more involved example of inductive proof over
--     lists, suppose we use [app] to define a list-reversing function
--     [rev]: *)
-- 리스트에 귀납법을 적용하는 조금 더 복잡한 예를 보자. [app]으로 리스트를 뒤집는 함수 [rev]를
-- 다음과 같이 정의한다.
--

/-! ## 리스트에 대한 추론 -/

def rev : NatList → NatList
  | nil => nil
  | h ::: t => rev t ++ (h ::: nil)

theorem app_assoc (l1 l2 l3 : NatList) : (l1 ++ l2) ++ l3 = l1 ++ (l2 ++ l3) := by
  induction l1 with
  | nil => rfl
  | cons n l1 ih => show n ::: ((l1 ++ l2) ++ l3) = n ::: (l1 ++ (l2 ++ l3)); rw [ih]

-- Fixpoint rev (l:natlist) : natlist :=
--   match l with
--   | nil    => nil
--   | h :: t => rev t ++ [h]
--   end.
--
example : rev (1 ::: 2 ::: 3 ::: nil) = 3 ::: 2 ::: 1 ::: nil := rfl

-- Example test_rev1:            rev [1;2;3] = [3;2;1].
-- Proof. reflexivity.  Qed.
example : rev nil = nil := rfl

-- Example test_rev2:            rev nil = nil.
-- Proof. reflexivity.  Qed.
--
-- (** For something a bit more challenging, let's prove that
--     reversing a list does not change its length.  Our first attempt
--     gets stuck in the successor case... *)
-- 조금 더 어려운 문제로, 리스트를 뒤집어도 길이가 달라지지 않음을 증명해 보자. 첫 시도는 귀납
-- 단계에서 막힌다.
--
/- rev를 펼친 뒤에는 꼬리 리스트의 뒤에 붙는 원소 하나를 처리해야 한다.
이 하위 목표는 다음 app_length_S의 명제와 일치한다. -/
#check (∀ (l : NatList) (n : Nat), length (l ++ (n ::: nil)) = length l + 1)

-- Theorem rev_length_firsttry : forall l : natlist,
--   length (rev l) = length l.
-- Proof.
--   intros l. induction l as [| n l' IHl'].
--   - (* l = nil *)
--     reflexivity.
--   - (* l = n :: l' *)
--     (* This is the tricky case.  Let's begin as usual
--        by simplifying. *)
-- 이 경우가 까다롭다. 평소처럼 식을 단순화하는 데서 시작하자.
--     simpl.
--     (* Now we seem to be stuck: the goal is an equality
--        involving [++], but we don't have any useful equations
--        in either the immediate context or in the global
--        environment!  We can make a little progress by using
--        the IH to rewrite the goal... *)
-- 목표는 [++]가 들어 있는 등식인데 현재 문맥에도 전역 환경에도 활용할 만한 등식이 없다. 귀납
-- 가설로 목표를 다시 쓰면 조금 더 나아갈 수 있다.
--     rewrite <- IHl'.
--     (* ... but now we can't go any further. *)
-- 하지만 여기서 다시 막힌다.
-- Abort.
--
-- (** A first attempt to make progress would be to prove exactly
--     the statement that we are missing at this point.  But this attempt
--     will fail because the inductive hypothesis is not general enough. *)
-- 이 지점에서 딱 필요한 명제를 따로 증명해 보는 방법이 먼저 떠오른다. 하지만 그 명제의 귀납 가설은
-- 충분히 일반적이지 않아 이 시도도 실패한다.
/- 이 명제는 첫 번째 인수가 rev l인 특수한 경우다. app_length_S를 임의의
리스트에 대해 증명하면 그 리스트로 rev l을 전달할 수 있다. -/
#check (∀ (l : NatList) (n : Nat), length (rev l ++ (n ::: nil)) = Nat.succ (length (rev l)))

-- Theorem app_rev_length_S_firsttry: forall l n,
--   length (rev l ++ [n]) = S (length (rev l)).
-- Proof.
--   intros l. induction l as [| m l' IHl'].
--   - (* l = [] *)
--     intros n. simpl. reflexivity.
--   - (* l = m:: l' *)
--     intros n. simpl.
--     (* IHl' not applicable. *)
-- IHl'을 적용할 수 없다.
-- Abort.
--
-- (** It turns out that the above lemma is more specific than it
--     needs to be. We can strengthen the lemma to work not only on reversed
--     lists but on general lists. *)
-- 위 보조정리는 필요 이상으로 구체적이다. 뒤집은 리스트뿐 아니라 임의의 리스트에 적용할 수 있도록
-- 보조정리를 강화하자.
theorem app_length_S (l : NatList) (n : Nat) : length (l ++ (n ::: nil)) = Nat.succ (length l) := by
  induction l with
  | nil => rfl
  | cons h t ih => exact congrArg Nat.succ ih

-- Theorem app_length_S: forall l n,
--   length (l ++ [n]) = S (length l).
-- Proof.
--   intros l n. induction l as [| m l' IHl'].
--   - (* l = [] *)
--     simpl. reflexivity.
--   - (* l = m:: l' *)
--     simpl.
--     rewrite IHl'.
--     reflexivity.
-- Qed.
--
-- (** Now we can complete the original proof. *)
-- 이제 처음 시작한 증명을 마칠 수 있다.
--
-- Theorem rev_length : forall l : natlist,
--   length (rev l) = length l.
-- Proof.
--   intros l. induction l as [| n l' IHl'].
--   - (* l = nil *)
--     reflexivity.
--   - (* l = cons *)
--     simpl.
--     rewrite -> app_length_S.
--     rewrite -> IHl'.
--     reflexivity.
-- Qed.
--
-- (** Note that the [app_length_S] lemma we proved above is pretty
--     narrow, requiring that the second list contains only a single element.
--     We can prove a more general version for any two lists. *)
-- 위에서 증명한 [app_length_S]는 둘째 리스트에 원소가 하나뿐일 때만 쓸 수 있다. 임의의 두 리스트에
-- 대해 더 일반적인 정리를 증명할 수 있다.

theorem app_length (l1 l2 : NatList) : length (l1 ++ l2) = length l1 + length l2 := by
  induction l1 with
  | nil => exact (Nat.zero_add _).symm
  | cons h t ih =>
    change (length (t ++ l2) + 1) = (length t + 1) + length l2
    rw [ih, Nat.succ_add]

theorem rev_length (l : NatList) : length (rev l) = length l := by
  induction l with
  | nil => rfl
  | cons h t ih =>
    change length (rev t ++ (h ::: nil)) = length t + 1
    rw [app_length_S, ih]

-- Theorem app_length : forall l1 l2 : natlist,
--   length (l1 ++ l2) = (length l1) + (length l2).
-- Proof.
--   (* WORKED IN CLASS *)
--   intros l1 l2. induction l1 as [| n l1' IHl1'].
--   - (* l1 = nil *)
--     reflexivity.
--   - (* l1 = cons *)
--     simpl. rewrite -> IHl1'. reflexivity.  Qed.
--
-- (** For comparison, here are informal proofs of these two theorems:
-- 비교를 위해 두 정리를 비형식적으로 증명해 보자.
--
--     _Theorem_: For all lists [l1] and [l2],
--        [length (l1 ++ l2) = length l1 + length l2].
-- _정리_. 모든 리스트 [l1]과 [l2]에 대해 [length (l1 ++ l2) = length l1 + length l2]이다.
--
--     _Proof_: By induction on [l1].
-- _증명_. [l1]에 대한 귀납법을 쓴다.
--
--     - First, suppose [l1 = []].  We must show
-- - 먼저 [l1 = []]이라고 하자. 보일 식은 다음과 같다.
--
--         length ([] ++ l2) = length [] + length l2,
--
--       which follows directly from the definitions of [length],
--       [++], and [plus].
-- 이는 [length], [++], [plus]의 정의에서 곧바로 나온다.
--
--     - Next, suppose [l1 = n::l1'], with
-- - 다음으로 [l1 = n::l1']이라고 하고 다음을 가정하자.
--
--         length (l1' ++ l2) = length l1' + length l2.
--
--       We must show
-- 보일 식은 다음과 같다.
--
--         length ((n::l1') ++ l2) = length (n::l1') + length l2.
--
--       This follows directly from the definitions of [length] and [++]
--       together with the induction hypothesis. [] *)
-- [length]와 [++]의 정의에 귀납 가설을 적용하면 곧바로 성립한다. []
--
-- (** _Theorem_: For all lists [l], [length (rev l) = length l].
-- _정리_. 모든 리스트 [l]에 대해 [length (rev l) = length l]이다.
--
--     _Proof_: By induction on [l].
-- _증명_: [l]에 대한 귀납법을 사용한다.
--
--       - First, suppose [l = []].  We must show
-- - 먼저 [l = []]이라고 하자. 보일 식은 다음과 같다.
--
--           length (rev []) = length [],
--
--         which follows directly from the definitions of [length]
--         and [rev].
-- 이는 [length]와 [rev]의 정의에서 곧바로 나온다.
--
--       - Next, suppose [l = n::l'], with
-- - 다음으로 [l = n::l']이라고 하고 다음을 가정하자.
--
--           length (rev l') = length l'.
--
--         We must show
-- 보일 식은 다음과 같다.
--
--           length (rev (n :: l')) = length (n :: l').
--
--         By the definition of [rev], this follows from
-- [rev]의 정의에 따라 다음 식을 보이면 된다.
--
--           length ((rev l') ++ [n]) = S (length l')
--
--         which, by the previous lemma, is the same as
-- 앞의 보조정리를 적용하면 다음 식과 같다.
--
--           length (rev l') + length [n] = S (length l').
--
--         This follows directly from the induction hypothesis and the
--         definition of [length]. [] *)
-- 이는 귀납 가설과 [length]의 정의에서 곧바로 나온다. []
--
-- (** The style of these proofs is rather longwinded and pedantic.
--     After reading a couple like this, we might find it easier to
--     follow proofs that give fewer details (which we can easily work
--     out in our own minds or on scratch paper if necessary) and just
--     highlight the non-obvious steps.  In this more compressed style,
--     the above proof might look like this: *)
-- 이런 증명은 세세한 부분까지 다 적어서 다소 장황하다. 몇 번 읽고 나면 머릿속이나 연습장에서 쉽게
-- 채울 수 있는 단계는 생략하고, 한눈에 알기 어려운 단계만 짚어 주는 증명이 오히려 읽기 편할 수
-- 있다. 위 증명을 짧게 쓰면 다음과 같다.
--
-- (** _Theorem_: For all lists [l], [length (rev l) = length l].
-- _정리_. 모든 리스트 [l]에 대해 [length (rev l) = length l]이다.
--
--     _Proof_: First observe, by a straightforward induction on [l],
--      that [length (l ++ [n]) = S (length l)] for any [l].  The main
--      property then follows by another induction on [l], using the
--      observation together with the induction hypothesis in the case
--      where [l = n'::l']. [] *)
-- _증명_. 먼저 [l]에 대한 간단한 귀납법으로 임의의 [l]에 대해 [length (l ++ [n]) = S (length l)]임을
-- 확인한다. 이제 [l]에 귀납법을 한 번 더 적용한다. [l = n'::l']인 경우에 방금 보인 등식과 귀납
-- 가설을 함께 쓰면 원하는 성질을 얻는다. []
--
-- (** Which style is preferable in a given situation depends on
--     the sophistication of the expected audience and how similar the
--     proof at hand is to ones that they will already be familiar with.
--     The more pedantic style is a good default for our present purposes
--     because we're trying to be ultra-clear about the details. *)
-- 어느 쪽이 더 나은지는 독자의 경험과 독자가 이미 아는 증명이 지금 증명과 얼마나 닮았는지에 달려
-- 있다. 지금은 세부 사항 하나하나를 분명하게 이해하는 것이 목적이므로 자세히 적는 편을 기본으로
-- 삼자.
--
-- (* ================================================================= *)
-- (** ** [Search] *)
--
-- (** We've seen that proofs can make use of other theorems we've
--     already proved, e.g., using [rewrite].  But in order to refer to a
--     theorem, we need to know its name!  Indeed, it is often hard even
--     to remember what theorems have been proven, much less what they
--     are called.
-- [rewrite] 등을 쓰면 앞서 증명한 정리를 새 증명에서 활용할 수 있었다. 그런데 정리를 가리키려면
-- 이름을 알아야 한다. 막상 무엇을 증명했는지조차 기억하기 힘들 때가 있으니 이름을 떠올리기는 더
-- 어렵다.
--
--     Rocq's [Search] command is quite helpful with this.
-- 이때 Rocq의 [Search] 명령이 도움이 된다.
--
--     Let's say you've forgotten the name of a theorem about [rev].  The
--     command [Search rev] will cause Rocq to display a list of all
--     theorems involving [rev]. *)
-- 가령 [rev]에 관한 정리의 이름을 잊었다고 하자. [Search rev]를 실행하면 Rocq가 [rev]를 포함하는
-- 모든 정리를 보여 준다.
--
/- 원문의 Search는 선언을 검색한다. Lean 에디터에서는 이름에 마우스를 올려 타입을 살펴보고, #print로 정의와 패턴을 펼쳐 볼 수 있다. -/
#print rev

-- Search rev.
--
-- (** Or say you've forgotten the name of the theorem showing that plus
--     is commutative.  You can use a pattern to search for all theorems
--     involving the equality of two additions. *)
-- 덧셈의 교환법칙을 나타내는 정리의 이름을 잊었다고 하자. 패턴을 이용하면 두 덧셈식이 같다는
-- 등식을 포함하는 정리를 모두 찾을 수 있다.
--
-- Search (_ + _ = _ + _).
--
-- (** You'll see a lot of results there, nearly all of them from the
--     standard library.  To restrict the results, you can search inside
--     a particular module: *)
-- 결과가 많이 나오는데 대부분 표준 라이브러리에 속한다. 특정 모듈 안에서만 검색하면 범위를 좁힐 수
-- 있다.
--
-- Search (_ + _ = _ + _) inside Induction.
--
-- (** You can also make the search more precise by using variables in
--     the search pattern instead of wildcards: *)
-- 검색 패턴에 와일드카드 대신 변수를 쓰면 더 정확하게 검색할 수 있다.
--
#check Nat.add_comm

-- Search (?x + ?y = ?y + ?x).
--
-- (** (The question mark in front of the variable is needed to indicate
--     that it is a variable in the search pattern, rather than a defined
--     identifier that is expected to be in scope currently.) *)
-- 변수 앞의 물음표는 이 이름이 현재 범위에 정의된 식별자가 아니라 검색 패턴의 변수임을 나타낸다.
--
-- (** Keep [Search] in mind as you do the following exercises and
--     throughout the rest of the book; it can save you a lot of time!
-- 다음 연습문제를 풀 때도, 이 책을 더 읽어 나갈 때도 [Search]를 떠올려 보라. 시간을 많이 아낄 수
-- 있다.
--
--     Your IDE likely has its own functionality to help with searching.
--     For example, in VSRocq, you can open a tab for performing searches
--     with [Command-Control-K]. *)
-- 사용하는 IDE에도 검색을 도와주는 기능이 있을 것이다. 예를 들어 VSRocq에서는 [Command-Control-K]로
-- 검색 탭을 열 수 있다.
--
-- (* ================================================================= *)
-- (** ** List Exercises, Part 1 *)
-- ** 리스트 연습문제 1
--
-- (** **** Exercise: 3 stars, standard (list_exercises)
-- **** 연습문제: 별 3개, 표준 (list_exercises)
--
--     More practice with lists: *)
-- 리스트를 조금 더 연습해 보자.
--

/-! ### Exercise: 3 stars, standard (list_exercises) -/
-- ### 연습문제: 별 3개, 표준 (list_exercises)

theorem app_nil_r (l : NatList) : l ++ nil = l := by
  sorry

-- Theorem app_nil_r : forall l : natlist,
--   l ++ [] = l.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem rev_app_distr (l1 l2 : NatList) : rev (l1 ++ l2) = rev l2 ++ rev l1 := by
  sorry

-- Theorem rev_app_distr: forall l1 l2 : natlist,
--   rev (l1 ++ l2) = rev l2 ++ rev l1.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** An _involution_ is a function that is its own inverse. That is,
--     applying the function twice yield the original input. *)
-- _대합_(involution)은 자기 자신이 역함수인 함수다. 함수를 두 번 적용하면 원래 입력을 얻는다.

theorem rev_involutive (l : NatList) : rev (rev l) = l := by
  sorry

-- Theorem rev_involutive : forall l : natlist,
--   rev (rev l) = l.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** There is a short solution to the next one.  If you find yourself
--     getting tangled up, step back and try to look for a simpler
--     way. *)
-- 다음 문제에는 짧은 풀이가 있다. 증명이 자꾸 꼬이면 잠시 물러서서 더 간단한 방법을 찾아보라.
--

theorem app_assoc4 (l1 l2 l3 l4 : NatList) :
    l1 ++ (l2 ++ (l3 ++ l4)) = ((l1 ++ l2) ++ l3) ++ l4 := by
  sorry

-- Theorem app_assoc4 : forall l1 l2 l3 l4 : natlist,
--   l1 ++ (l2 ++ (l3 ++ l4)) = ((l1 ++ l2) ++ l3) ++ l4.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** An exercise about your implementation of [nonzeros]: *)
-- 직접 구현한 [nonzeros]에 관한 연습문제다.
--

theorem nonzeros_app (l1 l2 : NatList) : nonzeros (l1 ++ l2) = nonzeros l1 ++ nonzeros l2 := by
  sorry

-- Lemma nonzeros_app : forall l1 l2 : natlist,
--   nonzeros (l1 ++ l2) = (nonzeros l1) ++ (nonzeros l2).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (eqblist)
-- **** 연습문제: 별 2개, 표준 (eqblist)
--
--     Fill in the definition of [eqblist], which compares
--     lists of numbers for equality.  Prove that [eqblist l l]
--     yields [true] for every list [l]. *)
-- 수로 이루어진 두 리스트가 같은지 비교하는 [eqblist]의 정의를 완성하라. 모든 리스트 [l]에 대해
-- [eqblist l l]이 [true]임을 증명하라.
--

/-! ### Exercise: 2 stars, standard (eqblist) -/
-- ### 연습문제: 별 2개, 표준 (eqblist)

def eqblist (l1 l2 : NatList) : Bool := sorry

example : eqblist nil nil = true := by sorry
example : eqblist (1 ::: 2 ::: 3 ::: nil) (1 ::: 2 ::: 3 ::: nil) = true := by sorry
example : eqblist (1 ::: 2 ::: 3 ::: nil) (1 ::: 2 ::: 4 ::: nil) = false := by sorry

-- Fixpoint eqblist (l1 l2 : natlist) : bool
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_eqblist1 :
--   (eqblist nil nil = true).
--  (* FILL IN HERE *) Admitted.
--
-- Example test_eqblist2 :
--   eqblist [1;2;3] [1;2;3] = true.
-- (* FILL IN HERE *) Admitted.
--
-- Example test_eqblist3 :
--   eqblist [1;2;3] [1;2;4] = false.
--  (* FILL IN HERE *) Admitted.
--

theorem eqblist_refl (l : NatList) : eqblist l l = true := by
  sorry

-- Theorem eqblist_refl : forall l:natlist,
--   true = eqblist l l.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** List Exercises, Part 2 *)
-- ** 리스트 연습문제 2
--
-- (** Here are a couple of little theorems to prove about your
--     definitions about bags above. *)
-- 앞에서 정의한 다중집합에 관한 작은 정리 몇 개를 증명해 보자.
--
-- (** **** Exercise: 1 star, standard (count_member_nonzero) *)
-- **** 연습문제: 별 1개, 표준 (count_member_nonzero)

/-! ### Exercise: 1 star, standard (count_member_nonzero) -/
-- ### 연습문제: 별 1개, 표준 (count_member_nonzero)

theorem count_member_nonzero (s : Bag) : leb 1 (count 1 (1 ::: s)) = true := by
  sorry

-- Theorem count_member_nonzero : forall (s : bag),
--   1 <=? (count 1 (1 :: s)) = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** The following lemma about [leb] might help you in the next
--     exercise (it will also be useful in later chapters). *)
-- 다음 [leb]에 관한 보조정리는 바로 뒤 연습문제와 이후 장에서 유용하다.
--
theorem leb_n_Sn (n : Nat) : leb n (n + 1) = true := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

-- Theorem leb_n_Sn : forall n,
--   n <=? (S n) = true.
-- Proof.
--   intros n. induction n as [| n' IHn'].
--   - (* 0 *)
--     simpl.  reflexivity.
--   - (* S n' *)
--     simpl.  rewrite IHn'.  reflexivity.  Qed.
--
-- (** Before doing the next exercise, make sure you've filled in the
--    definition of [remove_one] above. *)
-- 다음 연습문제를 풀기 전에 위의 [remove_one] 정의를 완성했는지 확인하라.
-- (** **** Exercise: 3 stars, advanced (remove_does_not_increase_count) *)
-- **** 연습문제: 별 3개, 심화 (remove_does_not_increase_count)

theorem remove_does_not_increase_count (s : Bag) :
    leb (count 0 (removeOne 0 s)) (count 0 s) = true := by sorry

def bagCountSumStatement : Prop := sorry

theorem bag_count_sum : bagCountSumStatement := by sorry

-- Theorem remove_does_not_increase_count: forall (s : bag),
--   (count 0 (remove_one 0 s)) <=? (count 0 s) = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, optional (bag_count_sum)
-- **** 연습문제: 별 3개, 표준, 선택 (bag_count_sum)
--
--     Write down an interesting theorem [bag_count_sum] about bags
--     involving the functions [count] and [sum], and prove it using
--     Rocq.  (You may find that the difficulty of the proof depends on
--     how you defined [count]!
-- 다중집합에 관해 [count]와 [sum]을 함께 쓰는 흥미로운 정리 [bag_count_sum]을 직접 세우고 Rocq로
-- 증명하라. [count]를 어떻게 정의했느냐에 따라 증명의 난이도가 달라질 수 있다.
--
--     Hint: If you defined [count] using [=?] you may find it useful
--     to know that [destruct] works on arbitrary expressions, not just
--     simple identifiers.)
-- 힌트. [=?]를 써서 [count]를 정의했다면 [destruct]를 단순한 식별자뿐 아니라 임의의 식에도 적용할
-- 수 있다는 점을 이용해 보라.
-- *)
-- (* FILL IN HERE
--
--     [] *)
--
-- (** **** Exercise: 3 stars, advanced (involution_injective) *)
-- **** 연습문제: 별 3개, 심화 (involution_injective)
--
-- (** Prove that every involution is injective.
-- 모든 대합이 단사 함수임을 증명하라.
--
--     Involutions were defined above in [rev_involutive]. An _injective_
--     function is one-to-one: it maps distinct inputs to distinct
--     outputs, without any collisions. *)
-- 앞의 [rev_involutive]에서 대합을 정의했다. _단사 함수_는 서로 다른 두 입력을 항상 서로 다른
-- 출력으로 보내는 일대일 함수다.
--

/-! ### Exercise: 3 stars, advanced (involution_injective) -/
-- ### 연습문제: 별 3개, 심화 (involution_injective)

theorem involution_injective (f : Nat → Nat) (h : ∀ n, n = f (f n)) (n1 n2 : Nat) :
    f n1 = f n2 → n1 = n2 := by
  sorry

-- Theorem involution_injective : forall (f : nat -> nat),
--     (forall n : nat, n = f (f n)) -> (forall n1 n2 : nat, f n1 = f n2 -> n1 = n2).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 2 stars, advanced (rev_injective)
-- **** 연습문제: 별 2개, 심화 (rev_injective)
--
--     Prove that [rev] is injective. Do not prove this by induction --
--     that would be hard. Instead, re-use the same proof technique that
--     you used for [involution_injective]. (But: Don't try to use that
--     exercise directly as a lemma: the types are not the same!) *)
-- [rev]가 단사임을 증명하라. 귀납법으로 풀려면 어렵다. [involution_injective]를 증명한 방법을 다시
-- 사용하라. 다만 두 문제의 타입이 다르므로 앞 문제를 보조정리로 직접 적용할 수는 없다.
--

/-! ### Exercise: 2 stars, advanced (rev_injective) -/
-- ### 연습문제: 별 2개, 심화 (rev_injective)

theorem rev_injective (l1 l2 : NatList) : rev l1 = rev l2 → l1 = l2 := by
  sorry

-- Theorem rev_injective : forall (l1 l2 : natlist),
--   rev l1 = rev l2 -> l1 = l2.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Options *)
-- * 옵션 타입
--
-- (** Suppose we want to write a function that returns the [n]th
--     element of some list.  If we give it type [nat -> natlist -> nat],
--     then we'll have to choose some number to return when the list is
--     too short... *)
-- 리스트의 [n]번째 원소를 반환하는 함수를 작성한다고 하자. 타입을 [nat -> natlist -> nat]로 정하면
-- 리스트가 너무 짧을 때 돌려줄 수도 하나 선택해야 한다.
--
def nthBad : NatList → Nat → Nat
  | nil, _ => 42
  | a ::: _, 0 => a
  | _ ::: t, n+1 => nthBad t n

-- Fixpoint nth_bad (l:natlist) (n:nat) : nat :=
--   match l with
--   | nil => 42
--   | a :: l' => match n with
--                | 0 => a
--                | S n' => nth_bad l' n'
--                end
--   end.
--
-- (** This solution is not so good: If [nth_bad] returns [42], we
--     don't know whether that value actually appears in the input
--     or whether we gave bad arguments. A better alternative is to change the
--     return type of [nth_bad] to include an error value as a possible
--     outcome. We call this new type [natoption]. *)
-- 이 방법에는 문제가 있다. [nth_bad]가 [42]를 반환했을 때 입력에 실제로 [42]가 있었는지, 잘못된
-- 인수를 주었는지 알 수 없다. [nth_bad]의 반환 타입을 바꾸어 오류를 나타내는 값도 결과로 반환할 수
-- 있게 하자. 이 새 타입을 [natoption]이라 부른다.
--

/-! ## Option -/
-- ## 옵션

inductive NatOption where
  | some (n : Nat)
  | none
  deriving Repr, DecidableEq

-- Inductive natoption : Type :=
--   | Some (n : nat)
--   | None.
--
-- (* Note that we've capitalized the constructor names [None] and
--    [Some], following their definition in Rocq's standard library.  In
--    general, constructor (and variable) names can begin with either
--    capital or lowercase letters. *)
-- Rocq 표준 라이브러리의 정의를 따라 생성자 [None]과 [Some]은 대문자로 시작한다. 일반적으로
-- 생성자와 변수의 이름은 대문자로도 소문자로도 시작할 수 있다.
--
-- (** We can then change the above definition of [nth_bad] to
--     return [None] when the list is too short and [Some a] when the
--     list has enough members and [a] appears at position [n]. We call
--     this new function [nth_error] to indicate that it may result in an
--     error.
-- 이제 위의 [nth_bad]를 바꿔 리스트가 너무 짧으면 [None]을, 충분히 길고 [n]번째 위치에 [a]가
-- 있으면 [Some a]를 반환하게 하자. 오류가 발생할 수 있음을 나타내기 위해 새 함수의 이름은
-- [nth_error]로 정한다.
--
--     (As we see here, constructors of inductive definitions are allowed
--     to be be capitalized.) *)
-- 이 예에서 보듯이 귀납적 정의의 생성자 이름은 대문자로 시작해도 된다.
--

def nthError : NatList → Nat → NatOption
  | nil, _ => .none
  | a ::: _, 0 => .some a
  | _ ::: l', n + 1 => nthError l' n

-- Fixpoint nth_error (l:natlist) (n:nat) : natoption :=
--   match l with
--   | nil => None
--   | a :: l' => match n with
--                | O => Some a
--                | S n' => nth_error l' n'
--                end
--   end.
--
example : nthError (4 ::: 5 ::: 6 ::: 7 ::: nil) 0 = .some 4 := rfl

-- Example test_nth_error1 : nth_error [4;5;6;7] 0 = Some 4.
-- Proof. reflexivity. Qed.
example : nthError (4 ::: 5 ::: 6 ::: 7 ::: nil) 3 = .some 7 := rfl

-- Example test_nth_error2 : nth_error [4;5;6;7] 3 = Some 7.
-- Proof. reflexivity. Qed.
example : nthError (4 ::: 5 ::: 6 ::: 7 ::: nil) 9 = .none := rfl

-- Example test_nth_error3 : nth_error [4;5;6;7] 9 = None.
-- Proof. reflexivity. Qed.
--
-- (** (In the HTML version, the boilerplate proofs of these
--     examples are elided.  Click on a box if you want to see the
--     details.) *)
-- HTML판에서는 예제에서 반복되는 간단한 증명을 접어 두었다. 자세히 보려면 상자를 눌러라.
--
-- (** The function below pulls the [nat] out of a [natoption], returning
--     a supplied default in the [None] case. *)
-- 아래 함수는 [natoption]에서 [nat]를 꺼낸다. [None]인 경우에는 인수로 받은 기본값을 반환한다.
--

def optionElim (fallback : Nat) : NatOption → Nat
  | .some n => n
  | .none => fallback

-- Definition option_elim (d : nat) (o : natoption) : nat :=
--   match o with
--   | Some n' => n'
--   | None => d
--   end.
--
-- (** **** Exercise: 2 stars, standard (hd_error)
-- **** 연습문제: 별 2개, 표준 (hd_error)
--
--     Using the same idea, fix the [hd] function from earlier so we don't
--     have to pass a default element for the [nil] case.  *)
-- 같은 아이디어로 앞에서 본 [hd]를 고쳐 [nil]일 때 쓸 기본 원소를 따로 넘기지 않아도 되게 하라.
--

/-! ### Exercise: 2 stars, standard (hd_error) -/
-- ### 연습문제: 별 2개, 표준 (hd_error)

def hdError (l : NatList) : NatOption := sorry

example : hdError nil = .none := by sorry
example : hdError (1 ::: nil) = .some 1 := by sorry
example : hdError (5 ::: 6 ::: nil) = .some 5 := by sorry

-- Definition hd_error (l : natlist) : natoption
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_hd_error1 : hd_error [] = None.
--  (* FILL IN HERE *) Admitted.
--
-- Example test_hd_error2 : hd_error [1] = Some 1.
--  (* FILL IN HERE *) Admitted.
--
-- Example test_hd_error3 : hd_error [5;6] = Some 5.
--  (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 1 star, standard, optional (option_elim_hd)
-- **** 연습문제: 별 1개, 표준, 선택 (option_elim_hd)
--
--     This exercise relates your new [hd_error] to the old [hd]. *)
-- 새로 작성한 [hd_error]와 기존 [hd]의 관계를 확인하는 문제다.
--

theorem option_elim_hd (l : NatList) (fallback : Nat) :
    hd fallback l = optionElim fallback (hdError l) := by sorry

-- Theorem option_elim_hd : forall (l:natlist) (default:nat),
--   hd default l = option_elim default (hd_error l).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- End NatList.
--
-- (* ################################################################# *)
-- (** * Partial Maps *)
-- * 부분 맵
--
-- (** As a final illustration of how data structures can be defined in
--     Rocq, here is a simple _partial map_ data type, analogous to the
--     map or dictionary data structures found in most programming
--     languages. *)
-- Rocq에서 자료구조를 정의하는 마지막 예로 간단한 _부분 맵_ 타입을 살펴보자. 대부분의 프로그래밍
-- 언어에서 제공하는 맵이나 사전 자료구조와 비슷하다.
--
-- (** First, we define a new inductive datatype [id] to serve as the
--     "keys" of our partial maps. *)
-- 먼저 부분 맵의 키로 사용할 귀납적 데이터 타입 [id]를 새로 정의한다.
--

/-! ## Partial map -/
-- ## 부분 맵

inductive Id' where
  | id (n : Nat)
  deriving Repr, DecidableEq

-- Inductive id : Type :=
--   | Id (n : nat).
--
-- (** Internally, an [id] is just a number.  Introducing a separate type
--     by wrapping each nat with the tag [Id] makes definitions more
--     readable and gives us flexibility to change representations later
--     if we want to. *)
-- [id]의 내부 표현은 수 하나다. 자연수를 [Id]라는 태그로 감싸 별도 타입을 만들면 정의를 읽기 쉽고
-- 나중에 내부 표현도 바꿀 수 있다.
--
-- (** We'll also need an equality test for [id]s: *)
-- [id] 두 개가 같은지 검사하는 함수도 필요하다.
--

def eqbId : Id' → Id' → Bool
  | .id n1, .id n2 => eqb n1 n2

-- Definition eqb_id (x1 x2 : id) :=
--   match x1, x2 with
--   | Id n1, Id n2 => n1 =? n2
--   end.
--
-- (** **** Exercise: 1 star, standard (eqb_id_refl) *)
-- **** 연습문제: 별 1개, 표준 (eqb_id_refl)

/-! ### Exercise: 1 star, standard (eqb_id_refl) -/
-- ### 연습문제: 별 1개, 표준 (eqb_id_refl)

theorem eqb_id_refl (x : Id') : eqbId x x = true := by
  sorry

-- Theorem eqb_id_refl : forall x, eqb_id x x = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** Now we define the type of partial maps: *)
-- 이제 부분 맵의 타입을 정의한다.
--

inductive PartialMap where
  | empty
  | record (i : Id') (v : Nat) (m : PartialMap)
  deriving Repr

-- Module PartialMap.
-- Export NatList.  (* make the definitions from NatList available here *)
-- 이곳에서 NatList의 정의들을 사용할 수 있게 한다.
--
-- Inductive partial_map : Type :=
--   | empty
--   | record (i : id) (v : nat) (m : partial_map).
--
-- (** This declaration can be read: "There are two ways to construct a
--     [partial_map]: either using the constructor [empty] to represent an
--     empty partial map, or applying the constructor [record] to
--     a key, a value, and an existing [partial_map] to construct a
--     [partial_map] with an additional key-to-value mapping." *)
-- 이 선언은 “[partial_map]을 만드는 방법은 두 가지다. 생성자 [empty]로 빈 부분 맵을 만들거나,
-- 생성자 [record]에 키와 값, 기존 [partial_map]을 주어 키와 값의 대응 하나를 추가한 [partial_map]을
-- 만든다”라고 읽는다.
--
-- (** The [update] function overrides the entry for a given key in a
--     partial map by shadowing it with a new one (or simply adds a new
--     entry if the given key is not already present). *)
-- [update]는 새 항목을 앞에 두어 부분 맵에서 같은 키를 가진 기존 항목을 가린다. 키가 없었다면 새
-- 항목을 추가하는 셈이다.
--

def update (d : PartialMap) (x : Id') (value : Nat) : PartialMap :=
  .record x value d

-- Definition update (d : partial_map)
--                   (x : id) (value : nat)
--                   : partial_map :=
--   record x value d.
--
-- (** Last, the [find] function searches a [partial_map] for a given
--     key.  It returns [None] if the key was not found and [Some val] if
--     the key was associated with [val]. If the same key is mapped to
--     multiple values, [find] will return the first one it
--     encounters. *)
-- 마지막으로 [find]는 [partial_map]에서 주어진 키를 찾는다. 키가 없으면 [None]을, 값 [val]에
-- 대응하는 키를 찾으면 [Some val]을 반환한다. 같은 키에 값이 여러 개 대응하면 처음 만난 값을
-- 반환한다.
--

def find (x : Id') : PartialMap → NatOption
  | .empty => .none
  | .record y v d' => if eqbId x y then .some v else find x d'

-- Fixpoint find (x : id) (d : partial_map) : natoption :=
--   match d with
--   | empty         => None
--   | record y v d' => if eqb_id x y
--                      then Some v
--                      else find x d'
--   end.
--
-- (** **** Exercise: 1 star, standard (update_eq) *)
-- **** 연습문제: 별 1개, 표준 (update_eq)

/-! ### Exercise: 1 star, standard (update_eq) -/
-- ### 연습문제: 별 1개, 표준 (update_eq)

theorem update_eq (d : PartialMap) (x : Id') (v : Nat) : find x (update d x v) = .some v := by
  sorry

-- Theorem update_eq :
--   forall (d : partial_map) (x : id) (v: nat),
--     find x (update d x v) = Some v.
-- Proof.
--  (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 1 star, standard (update_neq) *)
-- **** 연습문제: 별 1개, 표준 (update_neq)

/-! ### Exercise: 1 star, standard (update_neq) -/
-- ### 연습문제: 별 1개, 표준 (update_neq)

theorem update_neq (d : PartialMap) (x y : Id') (o : Nat) :
    eqbId x y = false → find x (update d y o) = find x d := by
  sorry

-- Theorem update_neq :
--   forall (d : partial_map) (x y : id) (o: nat),
--     eqb_id x y = false -> find x (update d y o) = find x d.
-- Proof.
--  (* FILL IN HERE *) Admitted.
-- (** [] *)
-- End PartialMap.
--
-- (* 2026-08-24 09:55 *)

end LF.Lists
