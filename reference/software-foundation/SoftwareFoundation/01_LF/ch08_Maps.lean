namespace LF.Maps

-- (** * Maps: Total and Partial Maps *)
-- * Maps: 전체 맵과 부분 맵
--
-- (** _Maps_ (or _dictionaries_) are ubiquitous data structures both in
--     ordinary programming and in the theory of programming languages;
--     we're going to need them in many places in the coming chapters.
-- _맵_(또는 _사전_)은 일반 프로그래밍과 프로그래밍 언어 이론 양쪽에서 널리 쓰이는 자료 구조다.
-- 앞으로 여러 장에 걸쳐 사용한다.
--
--     They also make a nice case study using ideas we've seen in
--     previous chapters, including building data structures out of
--     higher-order functions (from [Basics] and [Poly]) and the use of
--     reflection to streamline proofs (from [IndProp]).
-- 맵은 앞에서 본 기법을 함께 연습하기에도 좋다. [Basics]와 [Poly]에서 배운 고차 함수로 자료 구조를
-- 만들고, [IndProp]에서 배운 반영을 활용해 증명을 간결하게 한다.
--
--     We'll define two flavors of maps: _total_ maps, which include a
--     "default" element to be returned when a key being looked up
--     doesn't exist, and _partial_ maps, which instead return an
--     [option] to indicate success or failure.  Partial maps are defined
--     in terms of total maps, using [None] as the default element. *)
-- 여기서는 두 종류의 맵을 정의한다. _전체 맵_(total map)은 없는 키를 조회하면 지정해 둔 기본
-- 원소를 반환한다. _부분 맵_(partial map)은 [option]으로 조회 성공과 실패를 나타낸다. 부분 맵은
-- [None]을 기본 원소로 갖는 전체 맵을 이용해 정의한다.
--
-- (* ################################################################# *)
-- (** * The  Standard Library *)
-- * 표준 라이브러리
--
-- (** One small digression before we begin...
-- 시작하기 전에 한 가지 짚고 넘어가자.
--
--     Unlike the chapters we have seen so far, this one does not
--     [Require Import] the chapter before it (or, transitively, all the
--     earlier chapters).  Instead, in this chapter and from now on,
--     we're going to import the definitions and theorems we need
--     directly from Rocq's standard library.  You should not notice much
--     difference, though, because we've been careful to name our own
--     definitions and theorems the same as their counterparts in the
--     standard library, wherever they overlap. *)
-- 지금까지와 달리 이 장에서는 앞 장을 [Require Import]로 불러오지 않는다. 따라서 그보다 앞선
-- 장들이 간접적으로 딸려 들어오지도 않는다. 이 장부터는 필요한 정의와 정리를 Rocq 표준
-- 라이브러리에서 직접 가져온다. 지금까지 표준 라이브러리와 겹치는 정의와 정리에는 일부러 같은
-- 이름을 붙였으므로 큰 차이를 느끼지 못할 것이다.
--
-- From Stdlib Require Import Arith.
-- From Stdlib Require Import Bool.
-- From Stdlib Require Export Strings.String.
-- From Stdlib Require Import FunctionalExtensionality.
-- From Stdlib Require Import List.
-- Import ListNotations.
--
-- (** Documentation for the standard library can be found at
-- 표준 라이브러리 문서는 다음 주소에서 볼 수 있다.
--     https://rocq-prover.org/doc/V9.0.0/stdlib/index.html.
--
--     The [Search] command is a good way to look for theorems involving
--     objects of specific types. See [Lists] for a reminder of how
--     to use it. *)
-- 특정 타입의 객체가 등장하는 정리를 찾을 때는 [Search] 명령이 유용하다. 사용법은 [Lists] 장을
-- 참고하라.
--
-- (** If you want to find out how or where a notation is defined, the
--     [Locate] command is useful.  For example, where is the natural
--     addition operation defined in the standard library? *)
-- 표기를 어디에서 어떻게 정의했는지 알고 싶다면 [Locate] 명령을 쓸 수 있다. 예를 들어 표준
-- 라이브러리에서 자연수 덧셈은 어디에 정의되어 있을까?
--
-- Lean에서 일반 덧셈의 타입 클래스 연산과 자연수 구현을 각각 살펴본다.
#check HAdd.hAdd
#check (fun (a b : Nat) => a + b)

-- Locate "+".
--
-- (** (There are several uses of the [+] notation, but only one for
--     naturals.) *)
-- [+] 표기는 여러 곳에 쓰이지만 자연수 덧셈을 나타내는 것은 하나뿐이다.
--
#print Nat.add

-- Print Init.Nat.add.
--
-- (** We'll see some more uses of [Locate] in the [Imp] chapter. *)
-- [Imp] 장에서 [Locate]의 다른 사용 예도 살펴본다.
--
-- (* ################################################################# *)
-- (** * Identifiers *)
-- * 식별자
--
-- (** To define maps, we first need a type for the keys that we will use
--     to index into our maps.  In [Lists.v] we introduced a fresh type
--     [id] for a similar purpose; here and for the rest of _Software
--     Foundations_ we will use the [string] type from Rocq's standard
--     library. *)
-- 맵을 정의하려면 먼저 값을 조회할 때 사용할 키의 타입이 필요하다. [Lists.v]에서는 비슷한 용도로
-- 새 타입 [id]를 정의했다. 여기부터 _Software Foundations_의 나머지 장에서는 Rocq 표준
-- 라이브러리의 [string]을 사용한다.
--
-- (** To compare strings, we use the function [eqb_refl] from the [String]
--     module in the standard library. *)
-- 문자열을 비교할 때는 표준 라이브러리 [String] 모듈의 문자열 동등성 검사와 그 성질 [eqb_refl]을
-- 사용한다.
--
theorem string_eqb_refl (x : String) : (x == x) = true := by simp

-- Check String.eqb_refl :
--   forall x : string, (x =? x)%string = true.
--
-- (** We will often use a few basic properties of string equality... *)
-- 앞으로 문자열 동등성의 몇 가지 기본 성질을 자주 사용한다.
theorem string_eqb_eq (x y : String) : (x == y) = true ↔ x = y := by simp

-- Check String.eqb_eq :
--   forall n m : string, (n =? m)%string = true <-> n = m.
theorem string_eqb_neq (x y : String) : (x == y) = false ↔ x ≠ y := by simp

-- Check String.eqb_neq :
--   forall n m : string, (n =? m)%string = false <-> n <> m.
-- 판정을 분기하면 참인 경우에는 같은 문자열이라는 증거를,
-- 거짓인 경우에는 서로 다르다는 증거를 얻는다.
theorem string_eqb_spec (x y : String) :
    if x == y then x = y else x ≠ y := by
  by_cases h : x = y <;> simp [h]

-- Check String.eqb_spec :
--   forall x y : string, reflect (x = y) (String.eqb x y).
--
-- (* ################################################################# *)
-- (** * Total Maps *)
-- * 전체 맵

/-! `totalMap α`는 `String → α`의 약어다. 갱신한 맵은 새 키일 때 새 값을, 다른 키일 때 이전 맵의 값을 돌려주는 함수다. 맵 두 개의 등식을 보이려면 `funext key`로 임의의 키에서 반환값을 비교한다. -/

--
-- (** Our main job in this chapter will be to build a definition of
--     partial maps that is similar in behavior to the one we saw in the
--     [Lists] chapter, plus accompanying lemmas about its behavior.
-- 이 장의 중심 과제는 [Lists]에서 본 것과 비슷하게 동작하는 부분 맵을 정의하고, 그 동작을 기술하는
-- 보조정리들을 증명하는 것이다.
--
--     This time around, though, we're going to use _functions_, rather
--     than lists of key-value pairs, to build maps.  The advantage of
--     this representation is that it offers a more "extensional" view of
--     maps: two maps that respond to queries in the same way will be
--     represented as exactly the same function, rather than just as
--     "equivalent" list structures.  This simplifies proofs that use
--     maps. *)
-- 이번에는 키-값 쌍의 리스트 대신 _함수_로 맵을 만든다. 그러면 맵을 좀 더 ‘외연적’인 관점에서 볼
-- 수 있다. 어떤 키로 조회하든 같은 값을 주는 두 맵은 단지 동등하게 동작하는 별개의 리스트 구조가
-- 아니라 같은 함수로 표현된다. 덕분에 맵을 사용하는 증명이 단순해진다.
--
-- (** We build up to partial maps in two steps.  First, we define a type
--     of _total maps_ that return a default value when we look up a key
--     that is not present in the map. *)
-- 부분 맵은 두 단계로 구성한다. 먼저 없는 키를 조회하면 기본값을 돌려주는 _전역 맵_의 타입을
-- 정의한다.
--

abbrev totalMap (α : Type u) := String → α

-- Definition total_map (A : Type) := string -> A.
--
-- (** Intuitively, a total map over an element type [A] is just a
--     function that can be used to look up [string]s, yielding [A]s. *)
-- 원소 타입이 [A]인 전체 맵은 [string]으로 조회하면 [A]를 돌려주는 함수라고 보면 된다.
--
-- (** The function [t_empty] yields an empty total map, given a default
--     element; this map always returns the default element when applied
--     to any string. *)
-- [t_empty]는 기본 원소를 받아 빈 전체 맵을 만든다. 이 맵은 어떤 문자열을 인자로 받아도 기본
-- 원소를 반환한다.
--

def empty (v : α) : totalMap α := fun _ => v

-- Definition t_empty {A : Type} (v : A) : total_map A :=
--   (fun _ => v).
--
-- (** More interesting is the map-updating function, which (as always)
--     takes a map [m], a key [x], and a value [v] and returns a new map
--     that takes [x] to [v] and takes every other key to whatever [m]
--     does.  The novelty here is that we achieve this effect by wrapping
--     a new function around the old one. *)
-- 맵을 갱신하는 함수는 조금 더 흥미롭다. 평소처럼 맵 [m], 키 [x], 값 [v]를 받아 [x]에는 [v]를
-- 돌려주고 다른 모든 키에는 [m]이 주던 값을 돌려주는 새 맵을 만든다. 이번에는 기존 함수를 새
-- 함수로 감싸서 이 동작을 구현한다.
--

def updateTotal (m : totalMap α) (x : String) (v : α) : totalMap α :=
  fun key => if x = key then v else m key

-- Definition t_update {A : Type} (m : total_map A)
--                     (x : string) (v : A) :=
--   fun x' => if String.eqb x x' then v else m x'.
--
-- (** This definition is a nice example of higher-order programming:
--     [t_update] takes a _function_ [m] and yields a new function
--     [fun x' => ...] that behaves like the desired map. *)
-- 고차 프로그래밍의 좋은 예다. [t_update]는 _함수_ [m]을 받아 우리가 원하는 맵처럼 동작하는 새
-- 함수 [fun x' => ...]를 반환한다.
--
-- (** For example, we can build a map taking [string]s to [bool]s, where
--     ["foo"] and ["bar"] are mapped to [true] and every other key is
--     mapped to [false], like this: *)
-- 예를 들어 [string]에서 [bool]로 가는 맵으로, ["foo"]와 ["bar"]는 [true]에, 그 밖의 키는 모두
-- [false]에 대응시키려면 다음과 같이 쓴다.
--

def examplemap := updateTotal (updateTotal (empty false) "foo" true) "bar" true

-- Definition examplemap :=
--   t_update (t_update (t_empty false) "foo" true)
--            "bar" true.
--
-- (** Next, let's introduce some notations to facilitate working with
--     maps. *)
-- 맵을 편하게 다루기 위한 표기를 도입하자.
--
-- (** First, we use the following notation to represent an empty total
--     map with a default value. *)
-- 먼저 기본값을 갖는 빈 전체 맵을 다음 표기로 나타낸다.
local notation "total![" v "]" => empty v

-- Notation "'__' '!->' v" := (t_empty v)
--   (at level 100, right associativity).
--

def exampleEmpty := total![false]

-- Example example_empty := ( false).
--
-- (** We next introduce a symbolic notation for extending an existing
--     map with a new binding. *)
-- 이어서 기존 맵에 새 바인딩을 추가하는 기호 표기를 도입한다.
local notation "bindTotal![" x " ↦ " v ", " m "]" => updateTotal m x v

-- Notation "x '!->' v ';' m" := (t_update m x v)
--                                 (at level 100, v constr at level 100, right associativity).
--
-- (** The [examplemap] above can now be defined as follows: *)
-- 그러면 앞의 [examplemap]을 다음처럼 정의할 수 있다.
--

def examplemap' := bindTotal!["bar" ↦ true, bindTotal!["foo" ↦ true, total![false]]]

-- Definition examplemap' :=
--   ( "bar" !-> true;
--     "foo" !-> true;
--     __    !-> false
--   ).
--
-- (** This completes the definition of total maps.  Note that we
--     don't need to define a [find] operation on this representation of
--     maps because it is just function application! *)
-- 이것으로 전체 맵의 정의는 끝났다. 이 표현에서 조회는 바로 함수 적용이므로 [find] 연산을 따로
-- 정의할 필요가 없다.
--

example : examplemap' "baz" = false := rfl

-- Example update_example1 : examplemap' "baz" = false.
-- Proof. reflexivity. Qed.
--

example : examplemap' "foo" = true := rfl

-- Example update_example2 : examplemap' "foo" = true.
-- Proof. reflexivity. Qed.
--

example : examplemap' "quux" = false := rfl

-- Example update_example3 : examplemap' "quux" = false.
-- Proof. reflexivity. Qed.
--

example : examplemap' "bar" = true := rfl

-- Example update_example4 : examplemap' "bar" = true.
-- Proof. reflexivity. Qed.
--
-- (** When we use maps in later chapters, we'll need several fundamental
--     facts about how they behave. *)
-- 이후 장에서 맵을 쓰려면 맵의 동작에 관한 몇 가지 기본 성질이 필요하다.
--
-- (** Even if you don't work the following exercises, make sure
--     you thoroughly understand the statements of the lemmas! *)
-- 다음 연습문제를 직접 풀지 않더라도 각 보조정리가 무엇을 말하는지는 확실히 이해하고 넘어가자.
--
-- (** (Some of the proofs require the functional extensionality axiom,
--     which was discussed in the [Logic] chapter.) *)
-- 몇몇 증명에는 [Logic] 장에서 다룬 함수 외연성 공리가 필요하다.
--
-- (** **** Exercise: 1 star, standard, optional (t_apply_empty)
-- **** 연습문제: 별 1개, 표준, 선택 (t_apply_empty)
--
--     First, the empty map returns its default element for all keys: *)
-- 먼저 빈 맵은 어떤 키로 조회하든 기본 원소를 반환한다.
--

theorem t_apply_empty (x : String) (v : α) : empty v x = v := by sorry

-- Lemma t_apply_empty : forall (A : Type) (x : string) (v : A),
--   (__ !-> v) x = v.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (t_update_eq)
-- **** 연습문제: 별 2개, 표준, 선택 (t_update_eq)
--
--     Next, if we update a map [m] at a key [x] with a new value [v]
--     and then look up [x] in the map resulting from the [update], we
--     get back [v]: *)
-- 맵 [m]에서 키 [x]의 값을 [v]로 바꾼 뒤 [update]의 결과에서 [x]를 조회하면 [v]를 얻는다.
--

theorem t_update_eq (m : totalMap α) (x : String) (v : α) : updateTotal m x v x = v := by sorry

-- Lemma t_update_eq : forall (A : Type) (m : total_map A) x v,
--   (x !-> v ; m) x = v.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (t_update_neq)
-- **** 연습문제: 별 2개, 표준, 선택 (t_update_neq)
--
--     On the other hand, if we update a map [m] at a key [x1] and then
--     look up a _different_ key [x2] in the resulting map, we get the
--     same result that [m] would have given: *)
-- 반대로 맵 [m]에서 키 [x1]을 갱신한 뒤 _다른_ 키 [x2]를 조회하면 [m]에서 조회했을 때와 같은 값이
-- 나온다.
--

theorem t_update_neq (m : totalMap α) (x y : String) (v : α) (h : x ≠ y) :
    updateTotal m x v y = m y := by sorry

-- Theorem t_update_neq : forall (A : Type) (m : total_map A) x1 x2 v,
--   x1 <> x2 ->
--   (x1 !-> v ; m) x2 = m x2.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (t_update_shadow)
-- **** 연습문제: 별 2개, 표준, 선택 (t_update_shadow)
--
--     If we update a map [m] at a key [x] with a value [v1] and then
--     update again with the same key [x] and another value [v2], the
--     resulting map behaves the same (gives the same result when applied
--     to any key) as the simpler map obtained by performing just
--     the second [update] on [m]: *)
-- 맵 [m]에서 키 [x]의 값을 [v1]으로 갱신한 뒤 다시 [v2]로 갱신해 보자. 어느 키를 조회해도 [m]에 두
-- 번째 [update]만 적용한 맵과 결과가 같다.
--

theorem t_update_shadow (m : totalMap α) (x : String) (v w : α) :
    updateTotal (updateTotal m x v) x w = updateTotal m x w := by sorry

-- Lemma t_update_shadow : forall (A : Type) (m : total_map A) x v1 v2,
--   (x !-> v2 ; x !-> v1 ; m) = (x !-> v2 ; m).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (t_update_same)
-- **** 연습문제: 별 2개, 표준 (t_update_same)
--
--     Given [string]s [x1] and [x2], we can use the tactic
--     [destruct (eqb_spec x1 x2)] to simultaneously perform case
--     analysis on the result of [String.eqb x1 x2] and generate
--     hypotheses about the equality (in the sense of [=]) of [x1] and
--     [x2].  With the example in chapter [IndProp] as a template,
--     use [String.eqb_spec] to prove the following theorem, which states
--     that if we update a map to assign key [x] the same value as it
--     already has in [m], then the result is equal to [m]: *)
-- 두 [string] 값 [x1], [x2]에 [destruct (eqb_spec x1 x2)]를 적용하면 [String.eqb x1 x2]의 결과로
-- 경우를 나누면서 두 문자열의 동등성([=])에 관한 가정도 얻는다. [IndProp] 장의 예제를 본떠
-- [String.eqb_spec]로 다음 정리를 증명하라. 키 [x]에 [m]에서 이미 갖고 있던 값을 다시 대입하면
-- 결과는 [m]과 같다.
--

theorem t_update_same (m : totalMap α) (x : String) : updateTotal m x (m x) = m := by sorry

-- Theorem t_update_same : forall (A : Type) (m : total_map A) x,
--   (x !-> m x ; m) = m.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, especially useful (t_update_permute)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (t_update_permute)
--
--     Similarly, use [String.eqb_spec] to prove one final property of
--     the [update] function: If we update a map [m] at two distinct
--     keys, it doesn't matter in which order we do the updates. *)
-- 마찬가지로 [String.eqb_spec]를 사용해 [update]의 마지막 성질을 증명하라. [m]의 서로 다른 두 키를
-- 갱신할 때는 갱신 순서가 결과에 영향을 주지 않는다.
--

theorem t_update_permute (m : totalMap α) (v w : α) (x y : String) (h : y ≠ x) :
    updateTotal (updateTotal m y w) x v = updateTotal (updateTotal m x v) y w := by sorry

-- Theorem t_update_permute : forall (A : Type) (m : total_map A)
--                                   v1 v2 x1 x2,
--   x2 <> x1 ->
--   (x1 !-> v1 ; x2 !-> v2 ; m)
--   =
--   (x2 !-> v2 ; x1 !-> v1 ; m).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Partial maps *)
-- * 부분 맵

/-! `partialMap α`는 각 키를 `Option α`로 보낸다. 빈 맵은 모든 키에서 `none`이고 갱신한 키는 `some v`가 되므로, 전체 맵의 갱신 정리를 그대로 사용할 수 있다. -/

--
-- (** Lastly, we define _partial maps_ on top of total maps.  A partial
--     map with elements of type [A] is simply a total map with elements
--     of type [option A] and default element [None]. *)
-- 마지막으로 전체 맵을 바탕으로 _부분 맵_을 정의한다. 원소 타입이 [A]인 부분 맵은 원소 타입이
-- [option A]이고 기본 원소가 [None]인 전체 맵이다.
--

abbrev partialMap (α : Type u) := totalMap (Option α)

-- Definition partial_map (A : Type) := total_map (option A).
--

def emptyPartial : partialMap α := empty none

-- Definition empty {A : Type} : partial_map A :=
--   t_empty None.
--

def update (m : partialMap α) (x : String) (v : α) := updateTotal m x (some v)

-- Definition update {A : Type} (m : partial_map A)
--            (x : string) (v : A) :=
--   (x !-> Some v ; m).
-- (** We introduce a similar notation for partial maps: *)
-- 부분 맵에도 비슷한 표기를 도입한다.
local notation "bindPartial![" x " ↦ " v ", " m "]" => update m x v

-- Notation "x '|->' v ';' m" := (update m x v)
--   (at level 0, x constr, v at level 200, right associativity).
--
-- (** We can also hide the last case when it is empty. *)
-- 마지막 부분이 비어 있을 때는 그 부분을 생략하는 표기도 쓸 수 있다.
local notation "singleton![" x " ↦ " v "]" => update emptyPartial x v

-- Notation "x '|->' v" := (update empty x v)
--   (at level 0, x constr, v at level 200).
--

def examplepmap := bindPartial!["Church" ↦ true, singleton!["Turing" ↦ false]]

-- Definition examplepmap :=
--   ("Church" |-> true ; "Turing" |-> false).
--
-- (** We now straightforwardly lift all of the basic lemmas about total
--     maps to partial maps.  *)
-- 전체 맵의 기본 보조정리들은 부분 맵으로 곧바로 옮길 수 있다.
--

theorem apply_empty (x : String) : (emptyPartial : partialMap α) x = none := rfl

-- Lemma apply_empty : forall (A : Type) (x : string),
--   @empty A x = None.
-- Proof.
--   intros. unfold empty. rewrite t_apply_empty.
--   reflexivity.
-- Qed.
--

theorem update_eq (m : partialMap α) (x : String) (v : α) : update m x v x = some v :=
  t_update_eq _ _ _

-- Lemma update_eq : forall (A : Type) (m : partial_map A) x v,
--   (x |-> v ; m) x = Some v.
-- Proof.
--   intros. unfold update. rewrite t_update_eq.
--   reflexivity.
-- Qed.
--
-- (** The [update_eq] lemma is used very often in proofs.  Adding it to
--     Rocq's global "hint database" allows proof-automation tactics such
--     as [auto] to find it. *)
-- [update_eq]는 증명에서 매우 자주 쓴다. Rocq의 전역 힌트 데이터베이스에 등록해 두면 [auto] 같은
-- 증명 자동화 전술이 이 보조정리를 찾아 사용할 수 있다.
-- #[global] Hint Resolve update_eq : core.
--

theorem update_neq (m : partialMap α) (x y : String) (v : α) (h : y ≠ x) :
    update m y v x = m x := t_update_neq _ _ _ _ h

-- Theorem update_neq : forall (A : Type) (m : partial_map A) x1 x2 v,
--   x2 <> x1 ->
--   (x2 |-> v ; m) x1 = m x1.
-- Proof.
--   intros A m x1 x2 v H.
--   unfold update. rewrite t_update_neq.
--   - reflexivity.
--   - apply H.
-- Qed.
--

theorem update_shadow (m : partialMap α) (x : String) (v w : α) :
    update (update m x v) x w = update m x w := t_update_shadow _ _ _ _

-- Lemma update_shadow : forall (A : Type) (m : partial_map A) x v1 v2,
--   (x |-> v2 ; x |-> v1 ; m) = (x |-> v2 ; m).
-- Proof.
--   intros A m x v1 v2. unfold update. rewrite t_update_shadow.
--   reflexivity.
-- Qed.
--

theorem update_same (m : partialMap α) (x : String) (v : α) (h : m x = some v) :
    update m x v = m := by
  unfold update
  rw [← h, t_update_same]

-- Theorem update_same : forall (A : Type) (m : partial_map A) x v,
--   m x = Some v ->
--   (x |-> v ; m) = m.
-- Proof.
--   intros A m x v H. unfold update. rewrite <- H.
--   apply t_update_same.
-- Qed.
--

theorem update_permute (m : partialMap α) (x y : String) (v w : α) (h : y ≠ x) :
    update (update m y w) x v = update (update m x v) y w := t_update_permute _ _ _ _ _ h

-- Theorem update_permute : forall (A : Type) (m : partial_map A)
--                                 x1 x2 v1 v2,
--   x2 <> x1 ->
--   (x1 |-> v1 ; x2 |-> v2 ; m) = (x2 |-> v2 ; x1 |-> v1 ; m).
-- Proof.
--   intros A m x1 x2 v1 v2. unfold update.
--   apply t_update_permute.
-- Qed.
--
-- (** One last thing: For partial maps, it's convenient to introduce a
--     notion of map inclusion, stating that all the entries in one map
--     are also present in another: *)
-- 한 가지 더 있다. 부분 맵에서는 한 맵의 모든 항목이 다른 맵에도 들어 있다는 ‘맵의 포함 관계’를
-- 정의해 두면 편리하다.
--

def includedin (m m' : partialMap α) := ∀ x v, m x = some v → m' x = some v

-- Definition includedin {A : Type} (m m' : partial_map A) :=
--   forall x v, m x = Some v -> m' x = Some v.
--
-- (** We can then show that map update preserves map inclusion, that is: *)
-- 그러면 맵 갱신이 포함 관계를 보존한다는 다음 성질을 증명할 수 있다.
--

theorem includedin_update {m m' : partialMap α} (x : String) (v : α) (h : includedin m m') :
    includedin (update m x v) (update m' x v) := by
  intro y w hy
  by_cases he : x = y
  · subst y
    simpa [update, updateTotal] using hy
  · exact (update_neq m' y x v he).trans (h y w ((update_neq m y x v he).symm.trans hy))

-- Lemma includedin_update : forall (A : Type) (m m' : partial_map A)
--                                  (x : string) (vx : A),
--   includedin m m' ->
--   includedin (x |-> vx ; m) (x |-> vx ; m').
-- Proof.
--   unfold includedin.
--   intros A m m' x vx H.
--   intros y vy.
--   destruct (eqb_spec x y) as [Hxy | Hxy].
--   - rewrite Hxy.
--     rewrite update_eq. rewrite update_eq. intro H1. apply H1.
--   - rewrite update_neq.
--     + rewrite update_neq.
--       * apply H.
--       * apply Hxy.
--     + apply Hxy.
-- Qed.
--
-- (** This property is quite useful for reasoning about languages with
--     variable binding -- e.g., the Simply Typed Lambda Calculus, which
--     we will see in _Programming Language Foundations_, where maps are
--     used to keep track of which program variables are defined in a
--     given scope. *)
-- 이 성질은 변수를 바인딩하는 언어를 다룰 때 유용하다. 예를 들어 _Programming Language
-- Foundations_에서 다룰 단순 타입 람다 계산에서는 주어진 스코프에 어떤 프로그램 변수가 정의되어
-- 있는지 맵으로 기록한다.
--
-- (* 2026-08-24 09:55 *)

end LF.Maps
