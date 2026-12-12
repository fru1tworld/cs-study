import Std

namespace VFA.Maps

-- (** * Maps: Total and Partial Maps *)
-- * Maps: 전체 맵과 부분 맵
-- 
-- (** This brief chapter defines two kinds of maps: _total_ maps, which
--     include a _default_ element to be returned when a key being looked
--     up does not exist, and _partial_ maps, which return an [option] to
--     indicate success or failure. We'll use maps in upcoming chapters
--     to verify other data structures. *)
-- 이 짧은 장에서는 두 종류의 맵을 정의한다. 전체 맵은 찾는 키가 없으면 미리 정한 기본값을
-- 반환한다. 부분 맵은 조회의 성공과 실패를 [option]으로 구분한다. 이후 장에서는 다른 자료구조를
-- 검증할 때 이 맵들을 사용한다.
-- 
-- From Stdlib Require Import Bool.
-- From Stdlib Require Import FunctionalExtensionality.
-- From VFA Require Import Perm.
-- 
-- (* ################################################################# *)
-- (** * Total Maps *)
-- * 전체 맵
-- 
-- (** The [Lists] chapter in Volume 1 previously
--     implemented maps with lists of key-value pairs. Here, we instead
--     use functions to implement maps. Functions enable an _extensional_
--     treatment of maps: two maps will be equal if they take the keys to
--     the same values. We won't have to worry about issues that arise
--     with lists, such as duplicate keys, or order of pairs in the list,
--     etc. Proofs that use maps will therefore be simpler.
-- 1권의 [Lists] 장에서는 키와 값의 쌍을 리스트에 담아 맵을 구현했다. 여기서는 함수를 사용한다.
-- 함수로 구현하면 모든 키의 조회 결과가 같은 두 맵을 같은 맵으로 보는 외연적 관점을 취할 수 있다.
-- 리스트 안의 키 중복이나 쌍의 순서를 따질 필요가 없어 맵을 쓰는 증명도 단순해진다.
-- 
--     Intuitively, a total map over a type [A] _is_ just a function that
--     can be used to look up keys, yielding [A]s.  For simplicity, the
--     keys in our maps will be natural numbers. *)
-- 타입 [A]의 값을 담는 전체 맵은 키를 받아 [A] 값을 돌려주는 함수다. 여기서는 간단히 자연수를 키로
-- 사용한다.
-- 
-- Definition total_map (A : Type) : Type := nat -> A.
-- 
-- (** The function [t_empty] yields an empty total map, given a
--     default element; this map always returns the default element when
--     applied to any id. *)
-- [t_empty]에 기본값을 주면 빈 전체 맵을 얻는다. 이 맵은 어떤 식별자를 조회해도 그 기본값을
-- 반환한다.
-- 
-- Definition t_empty {A : Type} (v : A) : total_map A :=
--   (fun _ => v).
-- 
-- (** More interesting is the [update] function, which (as before)
--     takes a map [m], a key [x], and a value [v] and returns a new map
--     that takes [x] to [v] and takes every other key to whatever [m]
--     does. *)
-- [update]는 앞에서처럼 맵 [m], 키 [x], 값 [v]를 받아 새 맵을 반환한다. 새 맵은 [x]에 [v]를
-- 대응시키고, 나머지 키에는 [m]과 같은 값을 대응시킨다.
-- 
-- Definition t_update {A : Type}
--            (m : total_map A) (x : nat) (v : A) : total_map A :=
--   fun x' => if x =? x' then v else m x'.
-- 

abbrev TotalMap (α : Type) := Nat → α

def t_empty (v : α) : TotalMap α := fun _ => v

def t_update (m : TotalMap α) (k : Nat) (v : α) : TotalMap α :=
  fun j => if k = j then v else m j

-- (** This definition is a nice example of higher-order programming.
--     The [t_update] function takes a _function_ [m] and yields a new
--     function [fun x' => ...] that behaves like the desired map.
-- 이 정의는 고차 프로그래밍의 좋은 예다. [t_update]는 함수 [m]을 받아 원하는 맵처럼 동작하는 새
-- 함수 [fun x' => ...]를 돌려준다.
-- 
--     For example, we can build a map taking [id]s to [bool]s, where [Id 3]
--     is mapped to [true] and every other key is mapped to [false], like
--     this: *)
-- 예를 들어 식별자 [id]를 [bool]에 대응시키되 [Id 3]에는 [true], 나머지 키에는 [false]를 주는 맵을
-- 다음과 같이 만들 수 있다.
-- 
-- Definition examplemap :=
--   t_update (t_update (t_empty false) 1 false) 3 true.
-- 
-- (** This completes the definition of total maps.  Note that we don't
--     need to define a [find] operation because it is just function
--     application! *)
-- 이로써 전체 맵의 정의가 끝났다. 키 조회는 곧 함수 적용이므로 [find] 연산을 따로 정의할 필요가
-- 없다.
-- 
-- Example update_example1 : examplemap 0 = false.
-- Proof. reflexivity. Qed.
-- 
-- Example update_example2 : examplemap 1 = false.
-- Proof. reflexivity. Qed.
-- 
-- Example update_example3 : examplemap 2 = false.
-- Proof. reflexivity. Qed.
-- 
-- Example update_example4 : examplemap 3 = true.
-- Proof. reflexivity. Qed.

def examplemap := t_update (t_update (t_empty false) 1 false) 3 true

theorem update_example1 : examplemap 0 = false := rfl
theorem update_example2 : examplemap 1 = false := rfl
theorem update_example3 : examplemap 2 = false := rfl
theorem update_example4 : examplemap 3 = true := rfl

-- 
-- (** To use maps in later chapters, we'll need several
--     fundamental facts about how they behave.  Even if you don't work
--     the following exercises, make sure you thoroughly understand the
--     statements of the lemmas!  (Some of the proofs require the
--     [functional_extensionality] axiom, which is discussed in the
--     [Logic] chapter.)  *)
-- 뒤의 장에서 맵을 사용하려면 몇 가지 기본 성질이 필요하다. 다음 연습문제를 직접 풀지 않더라도 각
-- 보조정리가 정확히 무슨 뜻인지는 짚고 넘어가라. 일부 증명에는 [Logic] 장에서 다룬
-- [functional_extensionality] 공리가 필요하다.
-- 
-- (** **** Exercise: 1 star, standard (t_apply_empty)
-- **** 연습문제: 별 1개, 표준 (t_apply_empty)
-- 
--     The empty map returns its default element for all keys: *)
-- 빈 맵은 모든 키에 대해 기본값을 반환한다.
-- Lemma t_apply_empty:  forall A x v, @t_empty A v x = v.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)

theorem t_apply_empty (x : Nat) (v : α) : t_empty v x = v := by sorry

-- 
-- (** **** Exercise: 1 star, standard (t_update_eq)
-- **** 연습문제: 별 1개, 표준 (t_update_eq)
-- 
--     If we update a map [m] at a key [x] with a new value [v] and then
--     look up [x] in the map resulting from the [update], we get back
--     [v]: *)
-- 맵 [m]에서 키 [x]의 값을 [v]로 [update]한 뒤 같은 키 [x]를 조회하면 [v]를 얻는다.
-- 
-- Lemma t_update_eq : forall A (m: total_map A) x v,
--   (t_update m x v) x = v.
-- Proof.
--   (* FILL IN HERE *) Admitted.

theorem t_update_eq (m : TotalMap α) (x : Nat) (v : α) :
    t_update m x v x = v := by sorry

-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (t_update_neq)
-- **** 연습문제: 별 1개, 표준 (t_update_neq)
-- 
--     If we update a map [m] at a key [x1] and then look up a
--     _different_ key [x2] in the resulting map, we get the same result
--     that [m] would have given: *)
-- 맵 [m]에서 키 [x1]을 갱신한 뒤 다른 키 [x2]를 조회하면 갱신 전 [m]에서 조회한 것과 같은 값을
-- 얻는다.
-- 
-- Theorem t_update_neq : forall (X:Type) v x1 x2
--                          (m : total_map X),
--   x1 <> x2 ->
--   (t_update m x1 v) x2 = m x2.
-- Proof.
--   (* FILL IN HERE *) Admitted.

theorem t_update_neq (m : TotalMap α) (x y : Nat) (v : α) (h : x ≠ y) :
    t_update m x v y = m y := by sorry

-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (t_update_shadow)
-- **** 연습문제: 별 1개, 표준 (t_update_shadow)
-- 
--     If we update a map [m] at a key [x] with a value [v1] and then
--     update again with the same key [x] and another value [v2], the
--     resulting map behaves the same (gives the same result when applied
--     to any key) as the simpler map obtained by performing just
--     the second [update] on [m]: *)
-- 맵 [m]에서 키 [x]의 값을 [v1]으로 갱신한 뒤 다시 [v2]로 갱신해 보자. 어느 키를 조회해도 [m]에 두
-- 번째 [update]만 적용한 맵과 결과가 같다.
-- 
-- Lemma t_update_shadow : forall A (m: total_map A) v1 v2 x,
--     t_update (t_update m x v1) x v2
--   = t_update m x v2.
-- Proof.
--   (* FILL IN HERE *) Admitted.

theorem t_update_shadow (m : TotalMap α) (x : Nat) (v w : α) :
    t_update (t_update m x v) x w = t_update m x w := by sorry

-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (t_update_same)
-- **** 연습문제: 별 1개, 표준 (t_update_same)
-- 
--     If we update a map to assign key [x] the same value as it already
--     has in [m], then the result is equal to [m]: *)
-- 맵 [m]의 키 [x]에 이미 저장된 값을 그대로 다시 넣으면 [m]과 같은 맵을 얻는다.
-- 
-- Theorem t_update_same : forall X x (m : total_map X),
--   t_update m x (m x) = m.
-- Proof.
--   (* FILL IN HERE *) Admitted.

theorem t_update_same (m : TotalMap α) (x : Nat) : t_update m x (m x) = m := by sorry

-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (t_update_permute)
-- **** 연습문제: 별 1개, 표준 (t_update_permute)
-- 
--     If we update a map [m] at two distinct keys, it doesn't matter in
--     which order we do the updates. *)
-- 맵 [m]에서 서로 다른 두 키를 갱신할 때는 어떤 키를 먼저 갱신해도 결과가 같다.
-- 
-- Theorem t_update_permute : forall (X:Type) v1 v2 x1 x2
--                              (m : total_map X),
--   x2 <> x1 ->
--     (t_update (t_update m x2 v2) x1 v1)
--   = (t_update (t_update m x1 v1) x2 v2).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)

theorem t_update_permute (m : TotalMap α) (x y : Nat) (v w : α) (h : y ≠ x) :
    t_update (t_update m y w) x v = t_update (t_update m x v) y w := by sorry

-- 
-- (* ################################################################# *)
-- (** * Partial Maps *)
-- * 부분 맵
-- 
-- (** A partial map with elements of type [A] is simply a total map with
--     elements of type [option A] and default element [None]. *)
-- [A] 타입의 값을 담는 부분 맵은 값의 타입이 [option A]이고 기본값이 [None]인 전체 맵이다.
-- 
-- Definition partial_map (A : Type) := total_map (option A).
-- 
-- Definition empty {A : Type} : partial_map A :=
--   t_empty None.
-- 
-- Definition update {A : Type}
--            (m : partial_map A) (x : nat) (v : A) : partial_map A :=
--   t_update m x (Some v).
-- 

abbrev PartialMap (α : Type) := TotalMap (Option α)
def empty : PartialMap α := t_empty none
def update (m : PartialMap α) (x : Nat) (v : α) := t_update m x (some v)

-- (** We can easily lift all of the basic lemmas about total maps to
--     partial maps.  *)
-- 따라서 전체 맵에서 증명한 기본 보조정리를 모두 부분 맵에도 쉽게 적용할 수 있다.
-- 
-- Lemma apply_empty : forall A x, @empty A x = None.
-- Proof.
--   intros. unfold empty. rewrite t_apply_empty.
--   reflexivity.
-- Qed.
-- 
-- Lemma update_eq : forall A (m: partial_map A) x v,
--   (update m x v) x = Some v.
-- Proof.
--   intros. unfold update. rewrite t_update_eq.
--   reflexivity.
-- Qed.
-- 
-- Theorem update_neq : forall (X:Type) v x1 x2
--                        (m : partial_map X),
--   x2 <> x1 ->
--   (update m x2 v) x1 = m x1.
-- Proof.
--   intros X v x1 x2 m H.
--   unfold update. rewrite t_update_neq; auto.
-- Qed.
-- 
-- Lemma update_shadow : forall A (m: partial_map A) v1 v2 x,
--   update (update m x v1) x v2 = update m x v2.
-- Proof.
--   intros A m v1 v2 x1. unfold update. rewrite t_update_shadow.
--   reflexivity.
-- Qed.
-- 
-- Theorem update_same : forall X v x (m : partial_map X),
--   m x = Some v ->
--   update m x v = m.
-- Proof.
--   intros X v x m H. unfold update. rewrite <- H.
--   apply t_update_same.
-- Qed.
-- 
-- Theorem update_permute : forall (X:Type) v1 v2 x1 x2
--                                 (m : partial_map X),
--   x2 <> x1 ->
--     (update (update m x2 v2) x1 v1)
--   = (update (update m x1 v1) x2 v2).
-- Proof.
--   intros X v1 v2 x1 x2 m. unfold update.

theorem apply_empty (x : Nat) : (empty : PartialMap α) x = none := rfl
theorem update_eq (m : PartialMap α) (x : Nat) (v : α) : update m x v x = some v :=
  t_update_eq _ _ _
theorem update_neq (m : PartialMap α) (x y : Nat) (v : α) (h : x ≠ y) :
    update m x v y = m y := t_update_neq _ _ _ _ h
theorem update_shadow (m : PartialMap α) (x : Nat) (v w : α) :
    update (update m x v) x w = update m x w := t_update_shadow _ _ _ _
theorem update_same (m : PartialMap α) (x : Nat) (v : α) (h : m x = some v) :
    update m x v = m := by
  unfold update
  rw [← h]
  exact t_update_same m x
theorem update_permute (m : PartialMap α) (x y : Nat) (v w : α) (h : y ≠ x) :
    update (update m y w) x v = update (update m x v) y w := t_update_permute _ _ _ _ _ h

--   apply t_update_permute.
-- Qed.
-- 
-- (* 2026-08-24 09:43 *)

end VFA.Maps
