import Std

namespace VFA.SearchTree

-- (** * SearchTree: Binary Search Trees *)
-- * SearchTree: 이진 탐색 트리
-- 
-- (** We have implemented maps twice so far: with lists in
--     [Lists], and with higher-order functions in [Maps].
--     Those are simple but inefficient implementations: looking up the
--     value bound to a given key takes time linear in the number of
--     bindings, both in the worst and expected case. *)
-- 지금까지 [Lists]에서는 리스트로, [Maps]에서는 고차 함수로 맵을 구현했다. 두 방식 모두 단순하지만
-- 비효율적이다. 주어진 키의 값을 조회할 때 최악의 경우에도 평균적으로도 키와 값의 쌍 수에 비례하는
-- 시간이 걸린다.
-- 
-- (** If the type of keys can be totally ordered -- that is, it supports
--     a well-behaved [<] comparison -- then maps can be implemented with
--     _binary search trees_ (BSTs).  Insert and lookup operations on
--     BSTs take time proportional to the height of the tree.  If the
--     tree is balanced, the operations therefore take logarithmic time. *)
-- 키 타입에 전순서가 있어 일관된 [<] 비교를 할 수 있다면 이진 탐색 트리(BST)로 맵을 구현할 수
-- 있다. BST에서 삽입과 조회에 걸리는 시간은 트리 높이에 비례한다. 따라서 트리의 균형이 잘 잡혀
-- 있으면 두 연산 모두 로그 시간이 걸린다.
-- 
-- (** If you don't recall BSTs or haven't seen them in a while, see
--     Wikipedia or read any standard textbook; for example:
-- BST가 잘 기억나지 않거나 본 지 오래되었다면 위키백과나 자료구조 교과서를 참고하라. 예를 들어
-- 다음 두 자료가 있다.
-- 
--     - Section 3.2 of _Algorithms, Fourth Edition_, by Sedgewick and
--       Wayne, Addison Wesley 2011; or
-- - Sedgewick과 Wayne, _Algorithms, Fourth Edition_, 3.2절. Addison Wesley, 2011.
-- 
--     - Chapter 12 of _Introduction to Algorithms, 3rd Edition_, by
--       Cormen, Leiserson, and Rivest, MIT Press 2009. *)
-- - Cormen, Leiserson, Rivest, _Introduction to Algorithms, 3rd Edition_, 12장. MIT Press, 2009.
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From Stdlib Require Import String.  (* for an example, and manual grading *)
-- 예제와 수동 채점용
-- From Stdlib Require Import FunctionalExtensionality.
-- From VFA Require Import Perm.
-- From VFA Require Import Maps.
-- From VFA Require Import Sort.
-- 
-- (* ################################################################# *)
-- (** * BST Implementation *)
-- * 이진 탐색 트리 구현
-- 
-- (** We use [nat] as the key type in our implementation of BSTs,
--     since it has a convenient total order [<=?] with lots of theorems
--     and automation available. *)
-- 여기서는 BST의 키 타입으로 [nat]를 사용한다. 전순서 비교 연산 [<=?]가 있고 관련 정리와 자동화도
-- 풍부하기 때문이다.
-- 
-- Definition key := nat.
-- 
-- (** [E] represents the empty map.  [T l k v r] represents the
--     map that binds [k] to [v], along with all the bindings in [l] and
--     [r].  No key may be bound more than once in the map. *)
-- [E]는 빈 맵이다. [T l k v r]은 [l]과 [r]에 들어 있는 모든 대응에 [k]와 [v]의 대응을 더한 맵이다.
-- 한 맵에서 같은 키에 두 번 이상 값을 대응시킬 수는 없다.
-- 
-- Inductive tree (V : Type) : Type :=
-- | E
-- | T (l : tree V) (k : key) (v : V) (r : tree V).
-- 
-- Arguments E {V}.
-- Arguments T {V}.

abbrev Key := Nat
inductive Tree (α : Type) where
  | empty
  | node (left : Tree α) (key : Key) (value : α) (right : Tree α)
  deriving Repr, DecidableEq
open Tree

-- 
-- (** An example tree:
-- 다음 트리를 예로 들자.
-- 
--       4 -> "four"
--       /        \
--      /          \
--   2 -> "two"   5 -> "five"
-- *)
-- 
-- Definition ex_tree : tree string :=
--   (T (T E 2 "two" E) 4 "four" (T E 5 "five" E))%string.
-- 
-- (** [empty_tree] contains no bindings. *)
-- [empty_tree]에는 키와 값의 대응이 하나도 없다.

def ex_tree : Tree String := .node (.node .empty 2 "two" .empty) 4 "four" (.node .empty 5 "five" .empty)

-- 
-- Definition empty_tree {V : Type} : tree V :=
--   E.
-- 
-- (** [bound k t] is whether [k] is bound in [t]. *)
-- [bound k t]는 [t]에 키 [k]가 등록되어 있는지를 나타낸다.
-- 
-- Fixpoint bound {V : Type} (k : key) (t : tree V) :=
--   match t with
--   | E => false
--   | T l x v r => if k <? x then bound k l
--                 else if k >? x then bound k r
--                      else true
--   end.
-- 
-- (** [lookup d k t] is the value bound to [k] in [t], or is default
--     value [d] if [k] is not bound in [t]. *)
-- [lookup d k t]는 [t]에서 키 [k]에 대응하는 값을 반환한다. 해당 키가 없으면 기본값 [d]를
-- 반환한다.
-- 
-- Fixpoint lookup {V : Type} (d : V) (k : key) (t : tree V) : V :=
--   match t with
--   | E => d
--   | T l x v r => if k <? x then lookup d k l
--                 else if k >? x then lookup d k r
--                      else v
--   end.
-- 
-- (** [insert k v t] is the map containing all the bindings of [t] along
--     with a binding of [k] to [v]. *)
-- [insert k v t]는 [t]에 키 [k]와 값 [v]의 대응을 넣은 맵이다.
-- 
-- Fixpoint insert {V : Type} (k : key) (v : V) (t : tree V) : tree V :=
--   match t with
--   | E => T E k v E
--   | T l x v' r => if k <? x then T (insert k v l) x v' r
--                  else if k >? x then T l x v' (insert k v r)
--                       else T l k v r
--   end.
-- 
-- (** Note that [insert] is a _functional_ aka _persistent_
--     implementation: [t] is not changed. *)
-- [insert]는 함수형, 즉 영속적인 구현이다. 원래 트리 [t]는 바뀌지 않는다.
-- 

def empty_tree : Tree α := .empty

def bound (k : Key) : Tree α → Bool
  | .empty => false
  | .node l x _ r => if k < x then bound k l else if x < k then bound k r else true

def lookup (d : α) (k : Key) : Tree α → α
  | .empty => d
  | .node l x v r => if k < x then lookup d k l else if x < k then lookup d k r else v

def insert (k : Key) (v : α) : Tree α → Tree α
  | .empty => .node .empty k v .empty
  | .node l x w r =>
    if k < x then .node (insert k v l) x w r
    else if x < k then .node l x w (insert k v r)
    else .node l k v r

-- Module Tests.
-- 
-- (** Here are some unit tests to check that BSTs behave the way we
--     expect. *)
-- BST가 기대한 대로 동작하는지 확인하는 단위 테스트 몇 개를 보자.
-- 
--   Open Scope string_scope.
-- 
--   Example bst_ex1 :
--     insert 5 "five" (insert 2 "two" (insert 4 "four" empty_tree)) = ex_tree.
--   Proof. reflexivity. Qed.
-- 
--   Example bst_ex2 : lookup "" 5 ex_tree = "five".
--   Proof. reflexivity. Qed.
-- 
--   Example bst_ex3 : lookup "" 3 ex_tree = "".
--   Proof. reflexivity. Qed.
-- 
--   Example bst_ex4 : bound 3 ex_tree = false.
--   Proof. reflexivity. Qed.
-- 
namespace Tests
theorem bst_ex1 : insert 5 "five" (insert 2 "two" (insert 4 "four" empty_tree)) = ex_tree := rfl
theorem bst_ex2 : lookup "" 5 ex_tree = "five" := rfl
theorem bst_ex3 : lookup "" 3 ex_tree = "" := rfl
theorem bst_ex4 : bound 3 ex_tree = false := rfl
end Tests

-- End Tests.
-- 
-- (** Although we can spot-check the behavior of BST operations with
--     unit tests like these, we of course should prove general theorems
--     about their correctness.  We will do that later in the chapter. *)
-- 이런 단위 테스트로 여러 사례를 점검할 수 있지만, 연산의 정확성은 일반적인 정리로도 증명해야
-- 한다. 이 장 뒤에서 그렇게 할 것이다.
-- 
-- (* ################################################################# *)
-- (** * BST Invariant *)
-- * 이진 탐색 트리의 불변식
-- 
-- (** The implementations of [lookup] and [insert] assume that
--     values of type [tree] obey the _BST invariant_: for any non-empty
--     node with key [k], all the values of the left subtree are less
--     than [k] and all the values of the right subtree are greater than
--     [k].  But that invariant is not part of the definition of
--     [tree]. For example, the following tree is not a BST: *)
-- [lookup]과 [insert] 구현은 [tree] 값이 BST 불변식을 만족한다고 가정한다. 비어 있지 않은 노드의
-- 키가 [k]라면 왼쪽 서브트리의 키는 모두 [k]보다 작고 오른쪽 서브트리의 키는 모두 [k]보다 커야
-- 한다. 하지만 [tree]의 타입 정의 자체에는 그런 제한이 없다. 예를 들어 다음 트리는 BST가 아니다.
-- 
-- Module NotBst.
--   Open Scope string_scope.
-- 
--   Definition t : tree string :=
--     T (T E 5 "five" E) 4 "four" (T E 2 "two" E).
-- 
--   (** The [insert] function we wrote above would never produce
--       such a tree, but we can still construct it by manually applying
--       [T]. When we try to lookup [2] in that tree, we get the wrong
--       answer, because [lookup] assumes [2] is in the left subtree: *)
-- 앞에서 작성한 [insert]로는 이런 트리가 만들어지지 않지만 생성자 [T]를 직접 적용하면 만들 수
-- 있다. 이 트리에서 [2]를 조회하면 잘못된 결과가 나온다. [lookup]은 [2]가 왼쪽 서브트리에 있을
-- 것이라고 가정하기 때문이다.
-- 
--   Example not_bst_lookup_wrong :
--     lookup "" 2 t <> "two".
--   Proof.
--     simpl. unfold not. intros contra. discriminate.
--   Qed.
-- End NotBst.
-- 

namespace NotBst
def t : Tree String := .node (.node .empty 5 "five" .empty) 4 "four" (.node .empty 2 "two" .empty)
example : lookup "" 2 t ≠ "two" := by decide
end NotBst

-- (** So, let's formalize the BST invariant. Here's one way to do
--     so.  First, we define a helper [ForallT] to express that idea that
--     a predicate holds at every node of a tree: *)
-- 이제 BST 불변식을 형식화해 보자. 한 가지 방법은 먼저 트리의 모든 노드가 어떤 술어를 만족한다는
-- 뜻의 보조 술어 [ForallT]를 정의하는 것이다.
-- 
-- Fixpoint ForallT {V : Type} (P: key -> V -> Prop) (t: tree V) : Prop :=
--   match t with
--   | E => True
--   | T l k v r => P k v /\ ForallT P l /\ ForallT P r
--   end.
-- 
-- (** Second, we define the BST invariant:
-- 다음으로 BST 불변식을 정의한다.
-- 
--     - An empty tree is a BST.
-- - 빈 트리는 BST다.
-- 
--     - A non-empty tree is a BST if all its left nodes have a lesser
--       key, its right nodes have a greater key, and the left and
--       right subtrees are themselves BSTs. *)
-- - 비어 있지 않은 트리는 왼쪽 서브트리의 키가 모두 루트 키보다 작고 오른쪽 서브트리의 키가 모두
-- 루트 키보다 크며, 두 서브트리 자체도 BST이면 BST다.
-- 
-- Inductive BST {V : Type} : tree V -> Prop :=
-- | BST_E : BST E
-- | BST_T : forall l x v r,
--     ForallT (fun y _ => y < x) l ->
--     ForallT (fun y _ => y > x) r ->
--     BST l ->
--     BST r ->
--     BST (T l x v r).
-- 
-- Hint Constructors BST : core.
-- 
-- (** Let's check that [BST] correctly classifies a couple of example
-- 몇 가지 예제를 통해 [BST]가 트리를 올바르게 판별하는지

def ForallT (p : Key → α → Prop) : Tree α → Prop
  | .empty => True
  | .node l k v r => p k v ∧ ForallT p l ∧ ForallT p r

inductive BST : Tree α → Prop where
  | empty : BST .empty
  | node {l r : Tree α} {k : Key} {v : α}
      (less : ForallT (fun x _ => x < k) l)
      (greater : ForallT (fun x _ => k < x) r)
      (left : BST l) (right : BST r) : BST (.node l k v r)

--     trees: *)
-- 확인해 보자.
-- 
-- Example is_BST_ex :
--   BST ex_tree.
-- Proof.
--   unfold ex_tree.
--   repeat (constructor; try lia).
-- Qed.
-- 
-- Example not_BST_ex :
--   ~ BST NotBst.t.
-- Proof.
--   unfold NotBst.t. intros contra.
--   inv contra. inv H3. lia.
-- Qed.
-- 
theorem is_BST_ex : BST ex_tree := by
  unfold ex_tree
  apply BST.node
  · simp [ForallT]
  · simp [ForallT]
  · exact .node True.intro True.intro .empty .empty
  · exact .node True.intro True.intro .empty .empty

theorem not_BST_ex : ¬ BST NotBst.t := by
  intro h
  cases h with
  | node hl _ _ _ => exact (by decide : ¬ 5 < 4) hl.1

-- (** **** Exercise: 1 star, standard (empty_tree_BST) *)
-- **** 연습문제: 별 1개, 표준 (empty_tree_BST)
-- 
-- (** Prove that the empty tree is a BST. *)
-- 빈 트리는 BST임을 증명하라.
-- 
-- Theorem empty_tree_BST : forall (V : Type),
--     BST (@empty_tree V).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 

theorem empty_tree_BST : BST (empty_tree : Tree α) := .empty

-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (insert_BST) *)
-- **** 연습문제: 별 3개, 표준 (insert_BST)
-- 
-- (** Prove that [insert] produces a BST, assuming it is given one.
-- [insert]에 BST를 입력하면 결과 역시 BST임을 증명하라.
-- 
--     Start by proving this helper lemma, which says that [insert]
--     preserves any node predicate. Proceed by induction on [t]. *)
-- 먼저 [insert]가 노드에 관한 임의의 술어를 보존한다는 다음 보조정리를 증명하라. [t]에 귀납법을
-- 적용하라.
-- 
-- Lemma ForallT_insert : forall (V : Type) (P : key -> V -> Prop) (t : tree V),
--     ForallT P t -> forall (k : key) (v : V),
--       P k v -> ForallT P (insert k v t).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** Now prove the main theorem. Proceed by induction on the evidence
--     that [t] is a BST. *)
-- 이제 본 정리를 증명하라. [t]가 BST라는 증거에 귀납법을 적용하라.
-- 
-- Theorem insert_BST : forall (V : Type) (k : key) (v : V) (t : tree V),
--     BST t -> BST (insert k v t).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)

theorem ForallT_insert (p : Key → α → Prop) (t : Tree α) (k : Key) (v : α) :
    ForallT p t → p k v → ForallT p (insert k v t) := by sorry
theorem insert_BST (k : Key) (v : α) (t : Tree α) : BST t → BST (insert k v t) := by sorry

-- 
-- (** Since [empty_tree] and [insert] are the only operations that
--     create BSTs, we are guaranteed that any [tree] is a BST -- unless
--     it was constructed manually with [T].  It would therefore make
--     sense to limit the use of [T] to only within the tree operations,
--     rather than expose it.  Coq, like OCaml and other functional
--     languages, can do this with its module system.  See [ADT] for
--     details. *)
-- BST를 만드는 연산은 [empty_tree]와 [insert]뿐이므로, [T]를 직접 써서 만든 경우를 제외하면 이렇게
-- 얻은 [tree]는 모두 BST다. 따라서 [T]는 외부에 공개하지 않고 트리 연산의 구현 안에서만 쓸 수 있게
-- 하는 편이 좋겠다. Coq는 OCaml 등 다른 함수형 언어처럼 모듈 시스템으로 이를 지원한다. 자세한
-- 내용은 [ADT]를 참고하라.
-- 
-- (* ################################################################# *)
-- (** * Correctness of BST Operations *)
-- * 이진 탐색 트리 연산의 정확성
-- 
-- (** To prove the correctness of [lookup] and [bound], we need
--     specifications for them.  We'll study two different techniques for
--     that in this chapter.
-- [lookup]과 [bound]의 정확성을 증명하려면 두 연산의 명세가 필요하다. 이 장에서는 명세를 작성하는
-- 두 가지 방법을 살펴본다.
-- 
--     The first is called _algebraic specification_.  With it, we write
--     down equations relating the results of operations.  For example,
--     we could write down equations like the following to specify the
--     [+] and [*] operations:
-- 첫 번째 방법은 대수적 명세다. 여러 연산의 결과가 어떻게 연결되는지 등식으로 나타낸다. 예를 들어
-- [+]와 [*]의 명세를 다음과 같은 등식으로 쓸 수 있다.
-- 
--       (a + b) + c = a + (b + c)
--       a + b = b + a
--       a + 0 = a
--       (a * b) * c = a * (b * c)
--       a * b = b * a
--       a * 1 = a
--       a * 0 = 0
--       a * (b + c) = a * b + a * c
-- 
--     For BSTs, let's examine how [lookup] should interact with
--     when applied to other operations.  It is easy to see what needs to
--     be true for [empty_tree]: looking up any value at all in the empty
--     tree should fail and return the default value:
-- BST에서는 다른 연산의 결과에 [lookup]을 적용했을 때 무엇이 성립해야 하는지 살펴보자.
-- [empty_tree]에서는 분명하다. 어떤 키도 찾을 수 없으므로 조회는 기본값을 반환해야 한다.
-- 
--       lookup d k empty_tree = d
-- 
--     What about non-empty trees?  The only way to build a non-empty
--     tree is by applying [insert k v t] to an existing tree [t]. So it
--     suffices to describe the behavior of [lookup] on the result of an
--     arbitrary [insert] operation. There are two cases.  If we look up
--     the same key that was just inserted, we should get the value that
--     was inserted with it:
-- 비어 있지 않은 트리는 어떨까? 기존 트리 [t]에 [insert k v t]를 적용해 만들기 때문에 임의의
-- [insert] 결과에서 [lookup]이 어떻게 동작하는지 명시하면 충분하다. 경우는 두 가지다. 방금 넣은
-- 키를 조회하면 함께 넣은 값이 나와야 한다.
-- 
--       lookup d k (insert k v t) = v
-- 
--     If we look up a different key than was just inserted, the insert
--     should not affect the answer -- which should be the same as if we
--     did the lookup in the original tree before the insert occured:
-- 방금 넣은 키와 다른 키를 조회하면 삽입은 결과에 영향을 주지 않아야 한다. 즉 삽입 전의 원래
-- 트리를 조회한 결과와 같아야 한다.
-- 
--       lookup d k' (insert k v t) = lookup d k' t      if k <> k'
-- 
--     These three basic equations specify the correct behavior of maps.
--     Let's prove that they hold. *)
-- 이 세 가지 기본 등식이 맵의 올바른 동작을 명시한다. 이제 등식이 성립함을 증명하자.
-- 
-- Theorem lookup_empty : forall (V : Type) (d : V) (k : key),
--     lookup d k empty_tree = d.
-- Proof.
--   auto.
-- Qed.
-- 
-- Theorem lookup_insert_eq : forall (V : Type) (t : tree V) (d : V) (k : key) (v : V),
--     lookup d k (insert k v t)  = v.
-- Proof.
--   induction t; intros; simpl.

theorem lookup_empty (d : α) (k : Key) : lookup d k empty_tree = d := rfl
theorem lookup_insert_eq (t : Tree α) (d : α) (k : Key) (v : α) :
    lookup d k (insert k v t) = v := by
  induction t with
  | empty => simp [insert, lookup]
  | node l x w r ihl ihr =>
    by_cases h : k < x
    · simp [insert, lookup, h, ihl]
    · by_cases h' : x < k
      · simp [insert, lookup, h, h', ihr]
      · simp [insert, lookup, h, h']

--   - bdestruct (k <? k); bdestruct (k >? k); try lia; auto.
--   - bdestruct (k0 <? k); bdestruct (k0 >? k); simpl; try lia; auto.
--     + bdestruct (k0 <? k); bdestruct (k0 >? k); try lia; auto.
--     + bdestruct (k0 <? k); bdestruct (k0 >? k); try lia; auto.
--     + bdestruct (k0 <? k0); bdestruct (k0 >? k0); try lia; auto.
-- Qed.
-- 
-- (** The basic method of that proof is to repeatedly [bdestruct]
--     everything in sight, followed by generous use of [lia] and
--     [auto]. Let's automate that. *)
-- 증명의 기본 전략은 눈에 보이는 조건들을 [bdestruct]로 반복해서 나눈 뒤 [lia]와 [auto]를 충분히
-- 활용하는 것이다. 이 과정을 자동화해 보자.
-- 
-- Ltac bdestruct_guard :=
--   match goal with
--   | |- context [ if ?X =? ?Y then _ else _ ] => bdestruct (X =? Y)
--   | |- context [ if ?X <=? ?Y then _ else _ ] => bdestruct (X <=? Y)
--   | |- context [ if ?X <? ?Y then _ else _ ] => bdestruct (X <? Y)
--   | |- context [ if ?X >=? ?Y then _ else _ ] => bdestruct (X >=? Y)
--   | |- context [ if ?X >? ?Y then _ else _ ] => bdestruct (X >? Y)
--   end.
-- 
-- Ltac bdall :=
--   repeat (simpl; bdestruct_guard; try lia; auto).
-- 
-- Theorem lookup_insert_eq' :
--   forall (V : Type) (t : tree V) (d : V) (k : key) (v : V),
--     lookup d k (insert k v t) = v.
-- Proof.
--   induction t; intros; bdall.
-- Qed.
-- 
-- (** The tactic immediately pays off in proving the third
--     equation. *)
-- 방금 작성한 전술은 곧바로 세 번째 등식을 증명할 때 유용하게 쓰인다.
-- 
-- Theorem lookup_insert_neq :
--   forall (V : Type) (t : tree V) (d : V) (k k' : key) (v : V),
--    k <> k' -> lookup d k' (insert k v t) = lookup d k' t.
-- Proof.
--   induction t; intros; bdall.
-- Qed.
-- 
-- (** Perhaps surprisingly, the proofs of these results do not
--     depend on whether [t] satisfies the BST invariant.  That's because
-- 뜻밖일 수 있지만 이 결과들을 증명하는 데 [t]가 BST 불변식을 만족한다는 가정은 필요 없다. 그
-- 이유는

theorem lookup_insert_eq' (t : Tree α) (d : α) (k : Key) (v : α) :
    lookup d k (insert k v t) = v := lookup_insert_eq t d k v

theorem lookup_insert_neq (t : Tree α) (d : α) (k j : Key) (v : α) (hne : k ≠ j) :
    lookup d j (insert k v t) = lookup d j t := by
  induction t with
  | empty =>
    by_cases hj : j < k
    · simp [lookup, insert, hj]
    · have hj' : k < j := Nat.lt_of_le_of_ne (Nat.ge_of_not_lt hj) hne
      simp [lookup, insert, hj, hj']
  | node l x w r ihl ihr =>
    by_cases hk : k < x
    · by_cases hj : j < x <;> by_cases hxj : x < j <;>
        simp [lookup, insert, hk, hj, hxj, ihl]
    · by_cases hx : x < k
      · by_cases hj : j < x <;> by_cases hxj : x < j <;>
          simp [lookup, insert, hk, hx, hj, hxj, ihr]
      · have h : k = x := Nat.le_antisymm (Nat.ge_of_not_lt hx) (Nat.ge_of_not_lt hk)
        subst x
        by_cases hj : j < k
        · simp [insert, lookup, hj]
        · have hj' : k < j := Nat.lt_of_le_of_ne (Nat.ge_of_not_lt hj) hne
          simp [insert, lookup, hj, hj']

--     [lookup] and [insert] follow the same path through the tree, so
--     even if nodes are in the "wrong" place, they are consistently
--     "wrong". *)
-- [lookup]과 [insert]가 트리에서 똑같은 경로를 따라가기 때문이다. 노드가 잘못된 곳에 있더라도 두
-- 연산에서 같은 방식으로 잘못된 곳에 있는 셈이다.
-- 
-- (** **** Exercise: 3 stars, standard, optional (bound_correct) *)
-- **** 연습문제: 별 3개, 표준, 선택 (bound_correct)
-- 
-- (** Specify and prove the correctness of [bound]. State and prove
--     three theorems, inspired by those we just proved for [lookup]. If
--     you have the right theorem statements, the proofs should all be
--     quite easy -- thanks to [bdall]. *)
-- [bound]의 정확성을 명시하고 증명하라. 방금 [lookup]에 대해 증명한 세 정리를 참고해 [bound]에
-- 해당하는 세 정리를 작성하라. 명제를 알맞게 정했다면 [bdall] 덕분에 증명은 모두 쉬울 것이다.
-- 
-- (* FILL IN HERE *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_bound_correct : option (nat*string) := None.
-- (** [] *)

theorem bound_empty (k : Key) : bound k (empty_tree : Tree α) = false := by sorry
theorem bound_set_same (k : Key) (v : α) (t : Tree α) : bound k (insert k v t) = true := by sorry
theorem bound_set_other (k j : Key) (v : α) (t : Tree α) :
    k ≠ j → bound j (insert k v t) = bound j t := by sorry

-- 
-- (** **** Exercise: 1 star, standard, optional (bound_default) *)
-- **** 연습문제: 별 1개, 표준, 선택 (bound_default)
-- 
-- (** Prove that if [bound] returns [false], then [lookup] returns
--     the default value. Proceed by induction on the tree. *)
-- [bound]가 [false]를 반환하면 [lookup]이 기본값을 반환한다는 사실을 트리에 대한 귀납법으로
-- 증명하라.
-- 
-- Theorem bound_default :
--   forall (V : Type) (k : key) (d : V) (t : tree V),
--     bound k t = false ->
--     lookup d k t = d.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)

theorem bound_default (k : Key) (d : α) (t : Tree α) :
    bound k t = false → lookup d k t = d := by sorry

-- 
-- (* ################################################################# *)
-- (** * BSTs vs. Higher-order Functions (Optional) *)
-- * 이진 탐색 트리와 고차 함수 비교 (선택)
-- 
-- (** The three theorems we just proved for [lookup] should seem
--     familiar: we proved equivalent theorems in [Maps] for maps
--     defined as higher-order functions. *)
-- [lookup]에 대해 방금 증명한 세 정리는 낯익을 것이다. [Maps]에서 고차 함수로 정의한 맵에 대해서도
-- 같은 내용의 정리들을 증명했다.
-- 
-- (** - [lookup_empty] and [t_apply_empty] both state that the empty map
--       binds all keys to the default value. *)
-- - [lookup_empty]와 [t_apply_empty]는 모두 빈 맵에서는 모든 키가 기본값에 대응한다는 뜻이다.
-- 
-- Check lookup_empty : forall (V : Type) (d : V) (k : key),
--     lookup d k empty_tree = d.
-- 
-- Check t_apply_empty : forall (V : Type) (k : key) (d : V),
--     t_empty d k = d.
-- 
-- (** - [lookup_insert_eq] and [t_update_eq] both state that updating a map
--       then looking for the updated key produces the updated value. *)
-- - [lookup_insert_eq]와 [t_update_eq]는 모두 갱신한 키를 조회하면 새 값이 나온다는 뜻이다.
-- 
-- Check lookup_insert_eq : forall (V : Type) (t : tree V) (d : V) (k : key) (v : V),
--     lookup d k (insert k v t) = v.
-- 
-- Check t_update_eq : forall (V : Type) (m : total_map V) (k : key) (v : V),
--     (t_update m k v) k = v.
-- 
-- (** - [lookup_insert_neq] and [t_update_neq] both state that updating
--       a map then looking for a different key produces the same value
--       as the original map. *)
-- - [lookup_insert_neq]와 [t_update_neq]는 모두 갱신한 키와 다른 키의 조회 결과는 원래 맵과 같다는
-- 뜻이다.
-- 
-- Check lookup_insert_neq :
--   forall (V : Type) (t : tree V) (d : V) (k k' : key) (v : V),
--     k <> k' -> lookup d k' (insert k v t) = lookup d k' t.
-- 
-- Check t_update_neq : forall (V : Type) (v : V) (k k' : key) (m : total_map V),
--     k <> k' -> (t_update m k v) k' = m k'.
-- 
-- (** In [Maps], we also proved three other theorems about the
--     behavior of functional maps on various combinations of updates and
--     lookups: *)
-- [Maps]에서는 갱신과 조회를 여러 방식으로 조합했을 때 함수형 맵이 어떻게 동작하는지에 관한 정리도
-- 세 개 증명했다.
-- 
-- Check t_update_shadow : forall (V : Type) (m : total_map V) (v1 v2 : V) (k : key),
--     t_update (t_update m k v1) k v2 = t_update m k v2.
-- 
-- Check t_update_same : forall (V : Type) (k : key) (m : total_map V),
--     t_update m k (m k) = m.
-- 
-- Check t_update_permute :
--   forall (V : Type) (v1 v2 : V) (k1 k2 : key) (m : total_map V),
--     k2 <> k1 ->
--     t_update (t_update m k2 v2) k1 v1 = t_update (t_update m k1 v1) k2 v2.
-- 
-- (** Let's prove analogues to these three theorems for search trees.
-- 탐색 트리에 대해서도 이에 대응하는 세 정리를 증명해 보자.
-- 
--     Hint: you do not need to unfold the definitions of [empty_tree],
--     [insert], or [lookup].  Instead, use [lookup_insert_eq] and
--     [lookup_insert_neq]. *)
-- 힌트: [empty_tree], [insert], [lookup]의 정의를 펼칠 필요는 없다. [lookup_insert_eq]와
-- [lookup_insert_neq]를 이용하라.
-- 
-- (** **** Exercise: 2 stars, standard, optional (lookup_insert_shadow) *)
-- **** 연습문제: 별 2개, 표준, 선택 (lookup_insert_shadow)
-- 
-- Lemma lookup_insert_shadow :
--   forall (V : Type) (t : tree V) (v v' d: V) (k k' : key),
--     lookup d k' (insert k v (insert k v' t)) = lookup d k' (insert k v t).
-- Proof.
--   intros. bdestruct (k =? k').
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (lookup_insert_same) *)
-- **** 연습문제: 별 2개, 표준, 선택 (lookup_insert_same)
-- 
-- Lemma lookup_insert_same :
--   forall (V : Type) (k k' : key) (d : V) (t : tree V),
--     lookup d k' (insert k (lookup d k t) t) = lookup d k' t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (lookup_insert_permute) *)
-- **** 연습문제: 별 2개, 표준, 선택 (lookup_insert_permute)
-- 
-- Lemma lookup_insert_permute :
--   forall (V : Type) (v1 v2 d : V) (k1 k2 k': key) (t : tree V),
--     k1 <> k2 ->
--     lookup d k' (insert k1 v1 (insert k2 v2 t))
--     = lookup d k' (insert k2 v2 (insert k1 v1 t)).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 

theorem lookup_insert_shadow (t : Tree α) (v w d : α) (k j : Key) :
    lookup d j (insert k v (insert k w t)) = lookup d j (insert k v t) := by sorry
theorem lookup_insert_same (t : Tree α) (d : α) (k j : Key) :
    lookup d j (insert k (lookup d k t) t) = lookup d j t := by sorry
theorem lookup_insert_permute (t : Tree α) (v w d : α) (k i j : Key) :
    k ≠ i → lookup d j (insert k v (insert i w t)) = lookup d j (insert i w (insert k v t)) := by sorry

-- (** Our ability to prove these lemmas without reference to the
--     underlying tree implementation demonstrates they hold for any map
--     implementation that satisfies the three basic equations. *)
-- 트리의 내부 구현을 보지 않고 이 보조정리들을 증명할 수 있다는 것은 세 가지 기본 등식을 만족하는
-- 어떤 맵 구현에도 이 성질들이 성립한다는 뜻이다.
-- 
-- (** Each of these lemmas just proved was phrased as an equality
--     between the results of looking up an arbitrary key [k'] in two
--     maps.  But the lemmas for the function-based maps were phrased as
--     direct equalities between the maps themselves.
-- 방금 증명한 보조정리들은 두 맵에서 임의의 키 [k']를 조회한 결과가 같다는 등식으로 표현했다.
-- 함수로 구현한 맵에 대한 보조정리에서는 두 맵 자체가 같다고 썼다.
-- 
--     Could we state the tree lemmas with direct equalities?  For
--     [insert_shadow], the answer is yes: *)
-- 트리에 대한 보조정리도 트리 자체의 등식으로 쓸 수 있을까? [insert_shadow]에 대해서는 가능하다.
-- 
-- Lemma insert_shadow_equality : forall (V : Type) (t : tree V) (k : key) (v v' : V),
--     insert k v (insert k v' t) = insert k v t.
-- Proof.
--   induction t; intros; bdall.
--   - rewrite IHt1; auto.
--   - rewrite IHt2; auto.
-- Qed.
-- 
theorem insert_shadow_equality (t : Tree α) (k : Key) (v w : α) :
    insert k v (insert k w t) = insert k v t := by
  induction t with
  | empty => simp [insert]
  | node l j x r ihl ihr =>
    by_cases h : k < j
    · simp [insert, h, ihl]
    · by_cases h' : j < k
      · simp [insert, h, h', ihr]
      · simp [insert, h, h']

-- (** But the other two direct equalities on BSTs do not necessarily
--     hold. *)
-- 하지만 나머지 두 성질은 BST 자체의 등식으로 쓰면 항상 성립하지는 않는다.
-- 
-- (** **** Exercise: 2 stars, standard, optional (direct_equalities_break) *)
-- **** 연습문제: 별 2개, 표준, 선택 (direct_equalities_break)
-- 
-- (** Prove that the other equalities do not hold.  Hint: find a counterexample
--     first on paper, then use the [exists] tactic to instantiate the theorem
--     on your counterexample.  The simpler your counterexample, the simpler
--     the rest of the proof will be. *)
-- 나머지 두 등식이 일반적으로 성립하지 않음을 증명하라. 힌트: 먼저 종이에 반례를 찾은 뒤 [exists]
-- 전술로 그 반례를 제시하라. 반례가 단순할수록 뒤의 증명도 쉬워진다.
-- 
-- Lemma insert_same_equality_breaks :
--   exists (V : Type) (d : V) (t : tree V) (k : key),
--       insert k (lookup d k t) t <> t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- Lemma insert_permute_equality_breaks :
--   exists (V : Type) (v1 v2 : V) (k1 k2 : key) (t : tree V),
--     k1 <> k2 /\ insert k1 v1 (insert k2 v2 t) <> insert k2 v2 (insert k1 v1 t).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)

theorem insert_same_equality_breaks :
    ∃ (α : Type) (d : α) (t : Tree α) (k : Key), insert k (lookup d k t) t ≠ t := by sorry
theorem insert_permute_equality_breaks :
    ∃ (α : Type) (v w : α) (k j : Key) (t : Tree α),
      k ≠ j ∧ insert k v (insert j w t) ≠ insert j w (insert k v t) := by sorry

-- 
-- (* ################################################################# *)
-- (** * Converting a BST to a List *)
-- * 이진 탐색 트리를 리스트로 변환하기
-- 
-- (** Let's add a new operation to our BST: converting it to an
--     _association list_ that contains the key--value bindings from the
--     tree stored as pairs.  If that list is sorted by the keys, then
--     any two trees that represent the same map would be converted to
--     the same list. Here's a function that does so with an in-order
--     traversal of the tree: *)
-- BST에 새 연산을 추가해 보자. 트리의 키와 값을 쌍으로 담은 연관 리스트를 만드는 연산이다. 이
-- 리스트를 키순으로 정렬하면 같은 맵을 표현하는 두 트리는 같은 리스트로 변환된다. 다음 함수는 중위
-- 순회로 그 리스트를 만든다.
-- 
-- Fixpoint elements {V : Type} (t : tree V) : list (key * V) :=
--   match t with
--   | E => []
--   | T l k v r => elements l ++ [(k, v)] ++ elements r
--   end.

def elements : Tree α → List (Key × α)
  | .empty => []
  | .node l k v r => elements l ++ (k,v) :: elements r

-- 
-- Example elements_ex :
--     elements ex_tree = [(2, "two"); (4, "four"); (5, "five")]%string.
-- Proof. reflexivity. Qed.
-- 
theorem elements_ex : elements ex_tree = [(2,"two"),(4,"four"),(5,"five")] := rfl

-- (** Here are three desirable properties for [elements]:
-- [elements]가 만족하기를 기대하는 성질은 세 가지다.
-- 
--     1. The list has the same bindings as the tree.
-- 1. 리스트와 트리의 키와 값의 대응이 같다.
-- 
--     2. The list is sorted by keys.
-- 2. 리스트가 키순으로 정렬되어 있다.
-- 
--     3. The list contains no duplicate keys.
-- 3. 리스트에 중복 키가 없다.
-- 
--     Let's formally specify and verify them. *)
-- 이 성질들을 정형 명세로 쓰고 검증해 보자.
-- 
-- (* ================================================================= *)
-- (** ** Part 1: Same Bindings *)
-- ** 1부: 키와 값의 대응이 같다
-- 
-- (** We want to show that a binding is in [elements t] iff it's in
--     [t]. We'll prove the two directions of that bi-implication
--     separately:
-- 키와 값의 쌍이 [elements t]에 있을 필요충분조건은 그 쌍이 [t]에 있다는 것이다. 이 동치의 두
-- 방향을 따로 증명한다.
-- 
--     - [elements] is _complete_: if a binding is in [t] then it's in
--       [elements t].
-- - [elements]의 완전성: [t]에 있는 쌍은 [elements t]에도 들어 있다.
-- 
--     - [elements] is _correct_: if a binding is in [elements t] then
--       it's in [t].  *)
-- - [elements]의 정확성: [elements t]에 있는 쌍은 [t]에도 들어 있다.
-- 
-- (** Getting the specification of completeness right is a little
--     tricky.  It's tempting to start off with something too simple like
--     this: *)
-- 완전성의 명세를 정확히 쓰려면 주의가 필요하다. 처음에는 다음처럼 지나치게 단순하게 쓰기 쉽다.
-- 
-- Definition elements_complete_broken_spec :=
--   forall (V : Type) (k : key) (v d : V) (t : tree V),
--     BST t ->
--     lookup d k t = v ->
--     In (k, v) (elements t).
-- 
-- (** The problem with that specification is how it handles the default
--     element [d]: the specification would incorrectly require [elements
--     t] to contain a binding [(k, d)] for all keys [k] unbound in
--     [t]. That would force [elements t] to be infinitely long, since
--     it would have to contain a binding for every natural number. We can
--     observe this problem right away if we begin the proof: *)
-- 문제는 기본값 [d]를 다루는 방식이다. 이 명세대로라면 [t]에 없는 모든 키 [k]에 대해서도 [(k, d)]가
-- [elements t]에 들어 있어야 한다. 모든 자연수에 대한 쌍이 필요하므로 리스트의 길이가 무한해야
-- 한다. 증명을 시작하면 문제가 바로 드러난다.

def elements_complete_broken_spec := ∀ (α : Type) (k : Key) (v d : α) (t : Tree α),
  BST t → lookup d k t = v → (k,v) ∈ elements t

-- 
-- Theorem elements_complete_broken : elements_complete_broken_spec.
-- Proof.
--   unfold elements_complete_broken_spec. intros. induction t.
--   - (* t = E *) simpl.
--     (** We have nothing to work with, since [elements E] is [[]]. *)
-- [elements E]는 [[]]이므로 목표로 한 원소가 들어 있음을 증명할 수 없다.
-- Abort.
-- 
-- (** The solution is to check first to see whether [k] is bound in [t].
--     Only bound keys need be in the list of elements: *)
-- 해결책은 [k]가 실제로 [t]에 등록되어 있는지 먼저 확인하는 것이다. 등록된 키만 원소 목록에 있으면
-- 된다.
-- 
-- Definition elements_complete_spec :=
--   forall (V : Type) (k : key) (v d : V) (t : tree V),
--     bound k t = true ->
--     lookup d k t = v ->
--     In (k, v) (elements t).
-- 
-- (** **** Exercise: 3 stars, standard (elements_complete) *)
-- **** 연습문제: 별 3개, 표준 (elements_complete)
-- 
-- (** Prove that [elements] is complete. Proceed by induction on [t]. *)
-- [t]에 대한 귀납법으로 [elements]의 완전성을 증명하라.
-- 
-- Theorem elements_complete : elements_complete_spec.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** The specification for correctness likewise mentions that the
--     key must be bound: *)
-- 정확성의 명세에도 키가 실제로 등록되어 있어야 한다는 조건이 나온다.
-- 
-- Definition elements_correct_spec :=
--   forall (V : Type) (k : key) (v d : V) (t : tree V),
--     BST t ->
--     In (k, v) (elements t) ->
--     bound k t = true /\ lookup d k t = v.
-- 
-- (** Proving correctness requires more work than completeness.
-- 정확성을 증명하려면 완전성을 증명할 때보다 손이 더 간다.
-- 

def elements_complete_spec := ∀ (α : Type) (k : Key) (v d : α) (t : Tree α),
  bound k t = true → lookup d k t = v → (k,v) ∈ elements t

theorem elements_complete : elements_complete_spec := by sorry

def elements_correct_spec := ∀ (α : Type) (k : Key) (v d : α) (t : Tree α),
  BST t → (k,v) ∈ elements t → bound k t = true ∧ lookup d k t = v

--     [BST] uses [ForallT] to say that all nodes in the left/right
--     subtree have smaller/greater keys than the root.  We need to
--     relate [ForallT], which expresses that all nodes satisfy a
--     property, to [Forall], which expresses that all list elements
--     satisfy a property.
-- [BST]는 [ForallT]를 사용해 왼쪽 서브트리의 키는 모두 루트 키보다 작고 오른쪽 서브트리의 키는
-- 모두 크다고 명시한다. 이제 트리의 모든 노드가 한 성질을 만족한다는 [ForallT]를, 리스트의 모든
-- 원소가 한 성질을 만족한다는 [Forall]과 연결해야 한다.
-- 
--     The standard library contains a helpful lemma about [Forall]: *)
-- 표준 라이브러리에는 [Forall]에 관한 유용한 보조정리가 있다.
-- 
-- Check Forall_app.
-- 
-- (** **** Exercise: 2 stars, standard (elements_preserves_forall) *)
-- **** 연습문제: 별 2개, 표준 (elements_preserves_forall)
-- 
-- (** Prove that if a property [P] holds of every node in a tree [t],
--     then that property holds of every pair in [elements t]. Proceed
--     by induction on [t].
-- 트리 [t]의 모든 노드가 성질 [P]를 만족하면 [elements t]에 있는 모든 쌍도 [P]를 만족함을
-- 증명하라. [t]에 대한 귀납법을 써라.
-- 
--     There is a little mismatch between the type of [P] in [ForallT]
--     and the type of the property accepted by [Forall], so we have to
--     _uncurry_ [P] when we pass it to [Forall]. (See [Poly] for
--     more about uncurrying.) The single quote used below is the Coq
--     syntax for doing a pattern match in the function arguments. *)
-- [ForallT]가 받는 [P]의 타입과 [Forall]이 받는 술어의 타입이 조금 다르다. 그래서 [P]를 [Forall]에
-- 전달할 때에는 두 인자를 쌍 하나로 받도록 언커링해야 한다. 언커링은 [Poly]를 참고하라. 아래
-- 작은따옴표는 Coq에서 함수의 인자 자리에 패턴 매칭을 쓰는 문법이다.
-- 
-- Definition uncurry {X Y Z : Type} (f : X -> Y -> Z) '(a, b) :=
--   f a b.
-- 
-- Hint Transparent uncurry : core.
-- 
-- Lemma elements_preserves_forall : forall (V : Type) (P : key -> V -> Prop) (t : tree V),
--     ForallT P t ->
--     Forall (uncurry P) (elements t).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (elements_preserves_relation) *)
-- **** 연습문제: 별 2개, 표준 (elements_preserves_relation)
-- 
-- (** Prove that if all the keys in [t] are in a relation [R] with a
--     distinguished key [k'], then any key [k] in [elements t] is also
--     related by [R] to [k']. For example, [R] could be [<], in which
--     case the lemma says that if all the keys in [t] are less than
--     [k'], then all the keys in [elements t] are also less than
--     [k'].
-- [t]의 모든 키가 특정 키 [k']와 관계 [R]을 맺으면, [elements t]에 있는 모든 키 [k]도 [k']와 [R]의
-- 관계에 있음을 증명하라. 예를 들어 [R]이 [<]이면 [t]의 키가 모두 [k']보다 작을 때 [elements t]의
-- 키도 모두 [k']보다 작다는 뜻이다.
-- 
--     Hint: you don't need induction.  Immediately look for a way
--     to use [elements_preserves_forall] and library theorem
--     [Forall_forall]. *)
-- 힌트: 귀납법은 필요 없다. 곧바로 [elements_preserves_forall]과 라이브러리 정리 [Forall_forall]을
-- 적용할 방법을 찾아라.
-- 
-- Lemma elements_preserves_relation :
--   forall (V : Type) (k k' : key) (v : V) (t : tree V) (R : key -> key -> Prop),
--     ForallT (fun y _ => R y k') t
--     -> In (k, v) (elements t)
--     -> R k k'.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 4 stars, standard (elements_correct) *)
-- **** 연습문제: 별 4개, 표준 (elements_correct)
-- 
-- (** Prove that [elements] is correct. Proceed by induction on the
-- [elements]의 정확성을 증명하라. 귀납법을 적용할 대상은

def uncurry (f : α → β → γ) (p : α × β) := f p.1 p.2
theorem elements_preserves_forall (p : Key → α → Prop) (t : Tree α) :
    ForallT p t → ∀ kv ∈ elements t, uncurry p kv := by sorry
theorem elements_preserves_relation (k j : Key) (v : α) (t : Tree α) (r : Key → Key → Prop) :
    ForallT (fun y _ => r y j) t → (k,v) ∈ elements t → r k j := by sorry

--     evidence that [t] is a BST. *)
-- [t]가 BST라는 증거다.
-- 
-- Theorem elements_correct : elements_correct_spec.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** The inverses of completeness and correctness also should hold:
-- 완전성과 정확성에 각각 대응하는 다음 부정형 명제도 성립해야 한다.

theorem elements_correct : elements_correct_spec := by sorry

-- 
--     - inverse completeness: if a binding is not in [t] then it's not
--       in [elements t].
-- - 완전성의 역방향 부정 명제: [t]에 없는 쌍은 [elements t]에도 없다.
-- 
--     - inverse correctness: if a binding is not in [elements t] then
--       it's not in [t]. *)
-- - 정확성의 역방향 부정 명제: [elements t]에 없는 쌍은 [t]에도 없다.
-- 
-- (* Let's prove that they do. *)
-- 두 명제를 증명해 보자.
-- 
-- (** **** Exercise: 2 stars, advanced (elements_complete_inverse) *)
-- **** 연습문제: 별 2개, 심화 (elements_complete_inverse)
-- 
-- (** This inverse doesn't require induction.  Look for a way to use
--     [elements_correct] to quickly prove the result. *)
-- 이 명제에는 귀납법이 필요 없다. [elements_correct]를 이용해 짧게 증명할 방법을 찾아라.
-- 
-- Theorem elements_complete_inverse :
--   forall (V : Type) (k : key) (v : V) (t : tree V),
--     BST t ->
--     bound k t = false ->
--     ~ In (k, v) (elements t).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 4 stars, advanced (elements_correct_inverse) *)
-- **** 연습문제: 별 4개, 심화 (elements_correct_inverse)
-- 
-- (** Prove the inverse.  First, prove this helper lemma by induction on
--     [t]. *)
-- 역방향 부정 명제를 증명하라. 먼저 [t]에 대한 귀납법으로 다음 보조정리를 증명하라.
-- 
-- Lemma bound_value : forall (V : Type) (k : key) (t : tree V),
--     bound k t = true -> exists v, forall d, lookup d k t = v.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** Prove the main result.  You don't need induction. *)
-- 이제 본 정리를 증명하라. 귀납법은 필요 없다.
-- 
-- Theorem elements_correct_inverse :
--   forall (V : Type) (k : key) (t : tree V),
--     (forall v, ~ In (k, v) (elements t)) ->
--     bound k t = false.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 

theorem elements_complete_inverse (k : Key) (v : α) (t : Tree α) :
    BST t → bound k t = false → (k,v) ∉ elements t := by sorry
theorem bound_value (k : Key) (t : Tree α) :
    bound k t = true → ∃ v, ∀ d, lookup d k t = v := by sorry
theorem elements_correct_inverse (k : Key) (t : Tree α) :
    (∀ v, (k,v) ∉ elements t) → bound k t = false := by sorry

-- (* ================================================================= *)
-- (** ** Part 2: Sorted (Advanced) *)
-- ** 2부: 정렬 (심화)
-- 
-- (** We want to show that [elements] is sorted by keys.  We follow a
--     proof technique contributed by Lydia Symmons et al.*)
-- [elements]의 결과가 키순으로 정렬되어 있음을 보이려 한다. Lydia Symmons 등이 제안한 증명 기법을
-- 사용한다.
-- 
-- (** **** Exercise: 3 stars, advanced (sorted_app) *)
-- **** 연습문제: 별 3개, 심화 (sorted_app)
-- 
-- (** Prove that inserting an intermediate value between two lists
--     maintains sortedness. Proceed by induction on the evidence
--     that [l1] is sorted. *)
-- 정렬된 두 리스트 사이에 두 리스트의 값들을 가르는 중간값을 끼워서 이어 붙여도 정렬이 유지됨을
-- 증명하라. [l1]이 정렬되었다는 증거에 귀납법을 적용하라.
-- 
-- Lemma sorted_app: forall l1 l2 x,
--   Sort.sorted l1 -> Sort.sorted l2 ->
--   Forall (fun n => n < x) l1 -> Forall (fun n => n > x) l2 ->
--   Sort.sorted (l1 ++ x :: l2).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 4 stars, advanced (sorted_elements) *)
-- **** 연습문제: 별 4개, 심화 (sorted_elements)
-- 
-- (** The keys in an association list are the first elements of every
--     pair: *)
-- 연관 리스트의 키는 각 쌍의 첫 번째 원소다.
-- 
-- Definition list_keys {V : Type} (lst : list (key * V)) :=
--   map fst lst.
-- 
-- (** Prove that [elements t] is sorted by keys. Proceed by induction
--     on the evidence that [t] is a BST. *)
-- [elements t]가 키순으로 정렬되어 있음을 증명하라. [t]가 BST라는 증거에 귀납법을 적용하라.
-- 
-- Theorem sorted_elements : forall (V : Type) (t : tree V),
--     BST t -> Sort.sorted (list_keys (elements t)).
-- Proof. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Part 3: No Duplicates (Advanced and Optional) *)
-- ** 3부: 중복이 없다 (심화, 선택)
-- 
-- (** We want to show that [elements t] contains no duplicate
--     key bindings. Tree [t] itself cannot contain any duplicates, so the
--     list that [elements] produces shouldn't either. The standard
--     library already contains a helpful inductive proposition,
--     [NoDup]. *)
-- [elements t]에 중복 키가 없음을 보이려 한다. 트리 [t] 자체에 중복 키가 없으므로 [elements]가
-- 만든 리스트에도 없어야 한다. 표준 라이브러리에는 이 성질을 나타내는 귀납 명제 [NoDup]가 있다.
-- 
-- Print NoDup.
-- 
-- (** The library is missing a theorem, though, about [NoDup] and [++].
--     To state that theorem, we first need to formalize what it means
--     for two lists to be disjoint: *)
-- 다만 [NoDup]와 [++]를 연결하는 다음 정리는 라이브러리에 없다. 정리를 쓰기 전에 두 리스트가
-- 서로소라는 말부터 형식화하자.
-- 
-- Definition disjoint {X:Type} (l1 l2: list X) := forall (x : X),
--     In x l1 -> ~ In x l2.
-- 
-- (** **** Exercise: 3 stars, advanced, optional (NoDup_append) *)
-- **** 연습문제: 별 3개, 심화, 선택 (NoDup_append)
-- 
-- (** Prove that if two lists are disjoint, appending them preserves
--     [NoDup].  Hint: You might already have proved this theorem in an
--     advanced exercise in [IndProp]. *)
-- 서로소인 두 리스트를 이어 붙일 때 [NoDup]가 보존됨을 증명하라. 힌트: [IndProp]의 심화
-- 연습문제에서 이미 증명했을 수도 있다.
-- 
-- Lemma NoDup_append : forall (X:Type) (l1 l2: list X),
--   NoDup l1 -> NoDup l2 -> disjoint l1 l2 ->
--   NoDup (l1 ++ l2).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 4 stars, advanced, optional (elements_nodup_keys) *)
-- **** 연습문제: 별 4개, 심화, 선택 (elements_nodup_keys)
-- 
-- (** Prove that there are no duplicate keys in the list returned
--     by [elements]. Proceed by induction on the evidence that [t] is a
--     BST. Make use of library theorems about [map] as needed. *)
-- [elements]가 반환하는 리스트에 중복 키가 없음을 증명하라. [t]가 BST라는 증거에 귀납법을
-- 적용하고, 필요하면 [map]에 대한 라이브러리 정리를 사용하라.
-- 

theorem sorted_app (l r : List Nat) (x : Nat) :
    l.Pairwise (· ≤ ·) → r.Pairwise (· ≤ ·) → (∀ n ∈ l, n < x) → (∀ n ∈ r, x < n) →
    (l ++ x :: r).Pairwise (· ≤ ·) := by sorry
def disjoint (l r : List α) := ∀ x, x ∈ l → x ∉ r
theorem NoDup_append (l r : List α) : l.Nodup → r.Nodup → disjoint l r → (l ++ r).Nodup := by sorry

-- Theorem elements_nodup_keys : forall (V : Type) (t : tree V),
--     BST t ->
--     NoDup (list_keys (elements t)).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** That concludes the proof of correctness of [elements]. *)
-- 이로써 [elements]의 정확성 증명이 끝났다.
-- 
-- (* ################################################################# *)
-- (** * A Faster [elements] Implementation *)
-- * 더 빠른 [elements] 구현

def list_keys (kvs : List (Key × α)) := kvs.map Prod.fst
theorem sorted_elements (t : Tree α) :
    BST t → (list_keys (elements t)).Pairwise (· ≤ ·) := by sorry
theorem elements_nodup_keys (t : Tree α) :
    BST t → (list_keys (elements t)).Nodup := by sorry

-- 
-- (** The implemention of [elements] is inefficient because of how
--     it uses the [++] operator.  On a balanced tree its running time is
--     linearithmic, because it does a linear number of concatentations
--     at each level of the tree. On an unbalanced tree it's quadratic
--     time.  Here's a tail-recursive implementation than runs in linear
--     time, regardless of whether the tree is balanced: *)
-- 기존 [elements]는 [++]를 사용하는 방식 때문에 비효율적이다. 균형 트리에서도 각 깊이에서 리스트를
-- 이어 붙이는 총비용이 선형이므로 전체 실행 시간은 N log N이다. 균형이 무너지면 최악의 경우 제곱
-- 시간이 걸린다. 아래 꼬리 재귀 구현은 트리의 균형과 관계없이 선형 시간에 실행된다.
-- 
-- Fixpoint fast_elements_tr {V : Type} (t : tree V)
--          (acc : list (key * V)) : list (key * V) :=
--   match t with
--   | E => acc
--   | T l k v r => fast_elements_tr l ((k, v) :: fast_elements_tr r acc)
--   end.
-- 
-- Definition fast_elements {V : Type} (t : tree V) : list (key * V) :=
--   fast_elements_tr t [].
-- 
-- (** **** Exercise: 3 stars, standard (fast_elements_eq_elements) *)
-- **** 연습문제: 별 3개, 표준 (fast_elements_eq_elements)
-- 

def fast_elements_tr : Tree α → List (Key × α) → List (Key × α)
  | .empty, acc => acc
  | .node l k v r, acc => fast_elements_tr l ((k,v) :: fast_elements_tr r acc)

def fast_elements (t : Tree α) := fast_elements_tr t []

-- (** Prove that [fast_elements] and [elements] compute the same
--     function. *)
-- [fast_elements]와 [elements]가 같은 함수를 계산함을 증명하라.
-- 
-- Lemma fast_elements_tr_helper :
--   forall (V : Type) (t : tree V) (lst : list (key * V)),
--     fast_elements_tr t lst = elements t ++ lst.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- Lemma fast_elements_eq_elements : forall (V : Type) (t : tree V),
--     fast_elements t = elements t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)

theorem fast_elements_tr_helper (t : Tree α) (acc : List (Key × α)) :
    fast_elements_tr t acc = elements t ++ acc := by
  induction t generalizing acc with
  | empty => rfl
  | node l k v r ihl ihr => simp [fast_elements_tr, elements, ihl, ihr, List.append_assoc]
theorem fast_elements_eq_elements (t : Tree α) : fast_elements t = elements t := by
  simp [fast_elements, fast_elements_tr_helper]

-- 
-- (** Since the two implementations compute the same function, all
--     the results we proved about the correctness of [elements]
--     also hold for [fast_elements].  For example: *)
-- 두 구현이 같은 함수를 계산하므로 [elements]에 대해 증명한 정확성 성질은 [fast_elements]에도
-- 그대로 성립한다. 예를 들어 다음과 같다.
-- 
-- Corollary fast_elements_correct :
--   forall (V : Type) (k : key) (v d : V) (t : tree V),
--     BST t ->
--     In (k, v) (fast_elements t) ->
--     bound k t = true /\ lookup d k t = v.
-- Proof.
--   intros. rewrite fast_elements_eq_elements in *.
--   apply elements_correct; assumption.
-- Qed.
-- 
theorem fast_elements_correct (k : Key) (v d : α) (t : Tree α)
    (h : BST t) (hmem : (k,v) ∈ fast_elements t) :
    bound k t = true ∧ lookup d k t = v := by
  rw [fast_elements_eq_elements] at hmem
  exact elements_correct α k v d t h hmem

-- (** This corollary illustrates a general technique:  prove the correctness
--     of a simple, slow implementation; then prove that the slow version
--     is functionally equivalent to a fast implementation.  The proof of
--     correctness for the fast implementation then comes "for free". *)
-- 이 따름정리는 흔히 쓰이는 검증 기법을 보여 준다. 먼저 단순하지만 느린 구현이 정확함을 증명한 뒤
-- 빠른 구현이 같은 함수를 계산함을 보이면, 빠른 구현의 정확성도 따라온다.
-- 
-- (* ################################################################# *)
-- (** * An Algebraic Specification of [elements] *)
-- * [elements]의 대수적 명세
-- 
-- (** The verification of [elements] we did above did not adhere to the
--     algebraic specification approach, which would suggest that we look
--     for equations of the form
-- 지금까지 [elements]를 검증할 때는 대수적 명세 방식을 따르지 않았다. 그 방식을 따른다면 다음과
-- 같은 형태의 등식을 찾아야 한다.
-- 
--       elements empty_tree = ...
--       elements (insert k v t) = ... (elements t) ...
-- 
--     The first of these is easy; we can trivially prove the following:
-- 첫 등식은 간단하다. 다음과 같이 바로 증명할 수 있다.
--     *)
-- 
-- Lemma elements_empty : forall (V : Type),
--     @elements V empty_tree = [].
-- Proof.
--   intros. simpl. reflexivity.
-- Qed.
-- 
-- (** But for the second equation, we have to express the result of
--     inserting [(k, v)] into the elements list for [t], accounting for
--     ordering and the possibility that [t] may already contain a pair
--     [(k, v')] which must be replaced.  The following rather ugly
--     function will do the trick: *)
-- 두 번째 등식에서는 [t]의 원소 리스트에 [(k, v)]를 넣은 결과를 표현해야 한다. 키의 순서를
-- 지키면서, [t]에 이미 [(k, v')]가 있다면 그 값을 교체해야 한다. 다소 복잡하지만 다음 함수로 이
-- 동작을 나타낼 수 있다.
-- 
-- Fixpoint kvs_insert {V : Type} (k : key) (v : V) (kvs : list (key * V)) :=
--   match kvs with
--   | [] => [(k, v)]
--   | (k', v') :: kvs' =>
--     if k <? k' then (k, v) :: kvs
--     else if k >? k' then (k', v') :: kvs_insert k v kvs'
--          else (k, v) :: kvs'
--   end.
-- 
-- (** That's not satisfactory, because the definition of
--     [kvs_insert] is so complex. Moreover, this equation doesn't tell
--     us anything directly about the overall properties of [elements t]
--     for a given tree [t].  Nonetheless, we can proceed with a rather
--     ugly verification. *)
-- 이 방식은 썩 만족스럽지 않다. [kvs_insert] 자체가 복잡하고, 이 등식만 보아서는 주어진 트리 [t]에
-- 대해 [elements t] 전체가 어떤 성질을 갖는지도 바로 알기 어렵다. 그래도 이 방식으로 검증을 진행해
-- 보자.
-- 
-- (** **** Exercise: 3 stars, standard, optional (kvs_insert_split) *)
-- **** 연습문제: 별 3개, 표준, 선택 (kvs_insert_split)
-- Lemma kvs_insert_split :
--   forall (V : Type) (v v0 : V) (e1 e2 : list (key * V)) (k k0 : key),
--     Forall (fun '(k',_) => k' < k0) e1 ->
--     Forall (fun '(k',_) => k' > k0) e2 ->
--     kvs_insert k v (e1 ++ (k0,v0):: e2) =
--     if k <? k0 then
--       (kvs_insert k v e1) ++ (k0,v0)::e2
--     else if k >? k0 then
--            e1 ++ (k0,v0)::(kvs_insert k v e2)
--          else
--            e1 ++ (k,v)::e2.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (kvs_insert_elements) *)
-- **** 연습문제: 별 3개, 표준, 선택 (kvs_insert_elements)
-- Lemma kvs_insert_elements : forall (V : Type) (t : tree V),
--     BST t ->
--     forall (k : key) (v : V),
--       elements (insert k v t) = kvs_insert k v (elements t).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)

theorem elements_empty : elements (empty_tree : Tree α) = [] := rfl
def kvs_insert (k : Key) (v : α) : List (Key × α) → List (Key × α)
  | [] => [(k,v)]
  | (j,w) :: xs =>
    if k < j then (k,v) :: (j,w) :: xs
    else if j < k then (j,w) :: kvs_insert k v xs else (k,v) :: xs
theorem kvs_insert_split (v w : α) (l r : List (Key × α)) (k j : Key) :
    (∀ p ∈ l, p.1 < j) → (∀ p ∈ r, j < p.1) →
    kvs_insert k v (l ++ (j,w) :: r) =
      (if k < j then kvs_insert k v l ++ (j,w) :: r
       else if j < k then l ++ (j,w) :: kvs_insert k v r else l ++ (k,v) :: r) := by sorry
theorem kvs_insert_elements (t : Tree α) (k : Key) (v : α) :
    BST t → elements (insert k v t) = kvs_insert k v (elements t) := by sorry

-- 
-- (* ################################################################# *)
-- (** * Model-based Specifications *)
-- * 모델 기반 명세
-- 
-- (** At the outset, we mentioned studying two techniques for
--     specifying the correctness of BST operations in this chapter.  The
--     first was algebraic specification.
-- 이 장을 시작하며 BST 연산의 정확성을 명시하는 두 가지 방법을 살펴본다고 했다. 첫 번째는 대수적
-- 명세였다.
-- 
--     Another approach to proving correctness of search trees is to
--     relate them to our existing implementation of functional partial
--     maps, as developed in [Maps]. To prove the correctness of a
--     search-tree algorithm, we can prove:
-- 다른 방법은 탐색 트리와 [Maps]에서 이미 구현한 함수형 부분 맵의 관계를 밝히는 것이다. 이
-- 방법으로 탐색 트리 알고리즘의 정확성을 증명하려면 다음을 보이면 된다.
-- 
--     - Any search tree corresponds to some functional partial map,
--       using a function or relation that we write down.
-- - 우리가 정의한 함수나 관계에 따라 각 탐색 트리에 대응하는 함수형 부분 맵이 존재한다.
-- 
--     - The [lookup] operation on trees gives the same result as the
--       [find] operation on the corresponding map.
-- - 트리에 [lookup]을 적용한 결과는 대응하는 맵에 [find]를 적용한 결과와 같다.
-- 
--     - Given a tree and corresponding map, if we [insert] on the tree
--       and [update] the map with the same key and value, the resulting
--       tree and map are in correspondence.
-- - 서로 대응하는 트리와 맵에 같은 키와 값을 넣을 때, 트리에 [insert]를 적용한 결과와 맵에
-- [update]를 적용한 결과도 서로 대응한다.
-- 
--     This approach is sometimes called _model-based specification_: we
--     show that our implementation of a data type corresponds to a
--     more abstract _model_ type that we already understand. To reason
--     about programs that use the implementation, it suffices to reason
--     about the behavior of the abstract type, which may be
--     significantly easier.  For example, we can take advantage of laws
--     that we proved for the abstract type, like [update_eq] for
--     functional maps, without having to prove them again for the
--     concrete tree type.
-- 이 방식을 모델 기반 명세라고 부르기도 한다. 구현한 자료형을 이미 잘 이해하고 있는 더 추상적인
-- 모델 타입에 대응시킨다. 그러면 그 구현을 사용하는 프로그램에 대해 추론할 때, 훨씬 다루기 쉬운
-- 추상 타입의 동작을 살펴보는 것으로 충분하다. 예를 들어 함수형 맵의 [update_eq]처럼 추상 타입에
-- 대해 이미 증명한 법칙을 구체적인 트리 타입에 대해 처음부터 증명할 필요가 없다.
-- 
--     We also need to be careful here, because the type of functional
--     maps as defined in [Maps] do not actually behave quite like
--     our tree-based maps. For one thing, functional maps can be defined
--     on an infinite number of keys, and there is no mechanism for
--     enumerating over the key set. To maintain correspondence with our
--     finite trees, we need to make sure that we consider only
--     functional maps built by finitely many applications of constructor
--     functions ([empty] and [update]). Also, thanks to functional
--     extensionality, functional maps obey stronger equality laws than
--     our trees do (as we investigated in the [direct_equalities]
--     exercise above), so we should not be misled into thinking that
--     every fact we can prove about abstract maps necessarily holds for
--     concrete ones.
-- 다만 [Maps]의 함수형 맵과 트리 기반 맵은 완전히 같은 방식으로 동작하지 않는다는 점에 유의해야
-- 한다. 함수형 맵에는 값이 정의된 키가 무한히 많을 수 있고, 그 키들을 열거하는 연산도 없다. 유한한
-- 트리와 대응시키려면 [empty]와 [update]를 유한 번 적용해 만든 함수형 맵만 고려해야 한다. 또한 위
-- [direct_equalities] 연습문제에서 보았듯 함수 외연성 때문에 함수형 맵에서는 트리보다 더 강한
-- 등식이 성립한다. 추상 맵에 대한 모든 정리가 구체적인 트리에도 그대로 성립한다고 생각해서는 안
-- 된다.
-- 
--     Compared to the algebraic-specification approach described earlier
--     in this chapter, the model-based approach can save some proof
--     effort, especially if we already have a well-developed theory for
--     the abstract model type.  On the other hand, we have to give an
--     explicit _abstraction_ relation between trees and maps, and show
--     that it is maintained by all operations. In the end, about the
--     same amount of work is needed to show correctness, though the work
--     shows up in different places depending on how the abstraction
--     relation is defined. *)
-- 이 장 앞부분의 대수적 명세에 비해, 모델 기반 방식은 추상 모델에 관한 이론이 잘 갖춰져 있을 때
-- 증명의 수고를 덜 수 있다. 대신 트리와 맵 사이의 추상화 관계를 명시하고 모든 연산이 이를 보존함을
-- 보여야 한다. 결국 정확성을 보이는 데 필요한 전체 작업량은 비슷하지만, 어느 부분에서 일이
-- 많아지는지는 추상화 관계를 어떻게 정하는지에 따라 달라진다.
-- 
-- (** We now give a model-based specification for trees in terms
--     of functional partial maps. It is based on a simple abstraction
--     relation that builds a functional map element by element. *)
-- 이제 함수형 부분 맵으로 트리의 모델 기반 명세를 작성하자. 원소를 하나씩 더해 함수형 맵을 만드는
-- 간단한 추상화 관계를 사용한다.
-- 
-- Fixpoint map_of_list {V : Type} (el : list (key * V)) : partial_map V :=
--   match el with
--   | [] => empty
--   | (k, v) :: el' => update (map_of_list el') k v
--   end.
-- 
-- Definition Abs {V : Type} (t : tree V) : partial_map V :=
--   map_of_list (elements t).
-- 
-- (** In general, model-based specifications may use an abstraction
--     relation, allowing each concrete value to be related to multiple
-- 일반적으로 모델 기반 명세에는 추상화 관계를 쓸 수 있어서 구체적인 값 하나가 여러

def map_of_list (el : List (Key × α)) (k : Key) : Option α :=
  (el.find? (fun p => p.1 == k)).map Prod.snd
def Abs (t : Tree α) := map_of_list (elements t)

--     abstract values.  But in this case a simple abstraction _function_
--     will do, assigning a unique abstract value to each concrete
--     one. *)
-- 추상 값에 대응할 수 있다. 여기서는 각 구체적인 값에 추상 값 하나를 정해 주는 단순한 추상화
-- 함수로 충분하다.
-- 
-- (** One difference between trees and functional maps is that
--     applying the latter returns an [option V] which might be [None],
--     whereas [lookup] returns a default value if key is not bound
--     lookup fails.  We can easily provide a function on functional
--     partial maps having the latter behavior. *)
-- 함수형 맵을 적용하면 [option V]가 나오므로 키가 없을 때의 결과는 [None]일 수 있다. 반면 트리의
-- [lookup]은 키가 없으면 기본값을 돌려준다. 함수형 부분 맵에도 이와 같은 동작을 하는 함수를 쉽게
-- 추가할 수 있다.
-- 
-- Definition find {V : Type} (d : V) (k : key) (m : partial_map V) : V :=
--   match m k with
--   | Some v => v
--   | None => d
--   end.
-- 
-- (** We also need a [bound] operation on maps. *)
-- 맵에 대한 [bound] 연산도 필요하다.
-- 
-- Definition map_bound {V : Type} (k : key) (m : partial_map V) : bool :=
--   match m k with
--   | Some _ => true
--   | None => false
--   end.
-- 
-- (** We now prove that each operation preserves (or establishes)
--     the abstraction function.
-- 이제 각 연산이 추상화 함수가 정하는 대응을 성립시키거나 이미 성립한 대응을 보존함을 증명한다.
-- 
--     concrete        abstract
-- 구체 연산과 추상 연산
--     --------        --------
--     empty_tree      empty
--     bound           map_bound
--     lookup          find
--     insert          update
-- *)
-- 
-- (** The following lemmas will be useful, though you are not required
--     to prove them. They can all be proved by induction on the list. *)
-- 다음 보조정리들이 유용하다. 직접 증명하는 것은 선택이며, 모두 리스트에 대한 귀납법으로 증명할 수
-- 있다.
-- 
-- (** **** Exercise: 2 stars, standard, optional (in_fst) *)
-- **** 연습문제: 별 2개, 표준, 선택 (in_fst)
-- Lemma in_fst : forall (X Y : Type) (lst : list (X * Y)) (x : X) (y : Y),
--     In (x, y) lst -> In x (map fst lst).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (in_map_of_list) *)
-- **** 연습문제: 별 2개, 표준, 선택 (in_map_of_list)
-- Lemma in_map_of_list : forall (V : Type) (el : list (key * V)) (k : key) (v : V),
--     NoDup (map fst el) ->
--     In (k,v) el -> (map_of_list el) k = Some v.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (not_in_map_of_list) *)
-- **** 연습문제: 별 2개, 표준, 선택 (not_in_map_of_list)
-- Lemma not_in_map_of_list : forall (V : Type) (el : list (key * V)) (k : key),
--     ~ In k (map fst el) -> (map_of_list el) k = None.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- Lemma empty_relate : forall (V : Type),
--     @Abs V empty_tree = empty.
-- Proof.
--   reflexivity.
-- Qed.

theorem in_fst (l : List (α × β)) (x : α) (y : β) : (x,y) ∈ l → x ∈ l.map Prod.fst := by sorry
theorem in_map_of_list (l : List (Key × α)) (k : Key) (v : α) :
    (l.map Prod.fst).Nodup → (k,v) ∈ l → map_of_list l k = some v := by sorry
theorem not_in_map_of_list (l : List (Key × α)) (k : Key) :
    k ∉ l.map Prod.fst → map_of_list l k = none := by sorry

-- 

abbrev PartialMap (α : Type) := Key → Option α
def find (d : α) (k : Key) (m : PartialMap α) := (m k).getD d
def map_bound (k : Key) (m : PartialMap α) := (m k).isSome
def update (m : PartialMap α) (k : Key) (v : α) : PartialMap α :=
  fun j => if k = j then some v else m j

theorem empty_relate : Abs (empty_tree : Tree α) = fun _ => none := rfl

-- (** **** Exercise: 3 stars, standard, optional (bound_relate) *)
-- **** 연습문제: 별 3개, 표준, 선택 (bound_relate)
-- 
-- Theorem bound_relate : forall (V : Type) (t : tree V) (k : key),
--     BST t ->
--     map_bound k (Abs t) = bound k t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (lookup_relate) *)
-- **** 연습문제: 별 3개, 표준, 선택 (lookup_relate)
-- 
-- Lemma lookup_relate : forall (V : Type) (t : tree V) (d : V) (k : key),
--     BST t -> find d k (Abs t) = lookup d k t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (insert_relate) *)
-- **** 연습문제: 별 3개, 표준, 선택 (insert_relate)
-- Lemma insert_relate : forall (V : Type) (t : tree V) (k : key) (v : V),
--   BST t -> Abs (insert k v t) = update (Abs t) k v.
-- Proof.
--   unfold Abs.
--   intros.
--   rewrite kvs_insert_elements; auto.
--   remember (elements t) as l.
--   clear -l. (* clear everything not about [l] *)
-- [l]과 관계없는 가정은 모두 지운다.
--   (* Hint: proceed by induction on [l]. *)
-- 힌트: [l]에 귀납법을 적용하라.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** The previous three lemmas are in essence saying that the following
--     diagrams commute.
-- 앞의 세 보조정리가 말하는 바는 다음 도식에서 어느 경로를 따라가도 같은 결과에 이른다는 것이다.
-- 
--              bound k
--       t -------------------+
--       |                    |
--   Abs |                    |
--       V                    V
--       m -----------------> b
--            map_bound k
-- 
--             lookup d k
--       t -----------------> v
--       |                    |
--   Abs |                    | Some
--       V                    V
--       m -----------------> Some v
--              find d k
-- 
--             insert k v
--       t -----------------> t'
--       |                    |
--   Abs |                    | Abs
--       V                    V
--       m -----------------> m'
--             update' k v
-- 
--     Where we define:
-- 여기서는 다음 정의를 쓴다.
-- 
--       update' k v m = update m k v
-- 
-- *)
-- 
-- (** Functional partial maps lack a way to extract or iterate
--     over their elements, so we cannot give an analogous abstract
--     operation for [elements]. Instead, we can prove this trivial
--     little lemma. *)
-- 함수형 부분 맵에는 원소 목록을 꺼내거나 원소를 순회할 방법이 없어서 [elements]에 대응하는 추상
-- 연산을 정의할 수 없다. 대신 다음의 간단한 보조정리를 증명할 수 있다.
-- 
-- Lemma elements_relate : forall (V : Type) (t : tree V),
--   BST t ->
--   map_of_list (elements t) = Abs t.
-- Proof.
--   unfold Abs. intros. reflexivity.
-- Qed.
-- 
-- (* ################################################################# *)
-- (** * An Alternative Abstraction Relation (Optional, Advanced) *)
-- * 또 다른 추상화 관계 (선택, 심화)

theorem bound_relate (t : Tree α) (k : Key) :
    BST t → bound k t = map_bound k (Abs t) := by sorry
theorem lookup_relate (t : Tree α) (d : α) (k : Key) :
    BST t → lookup d k t = find d k (Abs t) := by sorry
theorem insert_relate (t : Tree α) (k : Key) (v : α) :
    BST t → Abs (insert k v t) = update (Abs t) k v := by sorry

-- 

theorem elements_relate (t : Tree α) (_ : BST t) : map_of_list (elements t) = Abs t := rfl

-- (** There is often more than one way to specify a suitable abstraction
--     relation between given concrete and abstract datatypes. The
--     following exercises explore another way to relate search trees to
--     functional partial maps without using [elements] as an
--     intermediate step.
-- 같은 구체 자료형과 추상 자료형을 연결하는 적절한 관계가 하나뿐인 것은 아니다. 다음
-- 연습문제에서는 [elements]를 중간 단계로 거치지 않고 탐색 트리를 함수형 부분 맵에 대응시키는
-- 방법을 살펴본다.
-- 
--     We extend our definition of functional partial maps by adding a
--     new primitive for combining two partial maps, which we call
--     [union].  Our intention is that it only be used to combine maps
--     with disjoint key sets; to keep the operation symmetric, we make
--     the result be undefined on any key they have in common.  *)
-- 함수형 부분 맵의 정의에 두 맵을 합치는 [union] 연산을 추가한다. 키 집합이 서로소인 맵을 합치는
-- 용도다. 연산의 대칭성을 유지하기 위해 양쪽에 모두 있는 키에서는 결과가 정의되지 않도록 한다.
-- 
-- Definition union {X} (m1 m2: partial_map X) : partial_map X :=
--   fun k =>
--     match (m1 k, m2 k) with
--     | (None, None) => None
--     | (None, Some v) => Some v
--     | (Some v, None) => Some v
--     | (Some _, Some _) => None
--     end.
-- 
-- (** We can prove some simple properties of lookup and update on unions,
--     which will prove useful later. *)
-- 합친 맵에서 조회와 갱신이 만족하는 몇 가지 성질을 증명해 두면 뒤에서 유용하다.
-- 
-- (** **** Exercise: 2 stars, standard, optional (union_collapse) *)
-- **** 연습문제: 별 2개, 표준, 선택 (union_collapse)
-- Lemma union_left : forall {X} (m1 m2: partial_map X) k,
--     m2 k = None -> union m1 m2 k = m1 k.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma union_right : forall {X} (m1 m2: partial_map X) k,
--     m1 k = None ->
--     union m1 m2 k = m2 k.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma union_both : forall {X} (m1 m2 : partial_map X) k v1 v2,
--     m1 k = Some v1 ->
--     m2 k = Some v2 ->
--     union m1 m2 k = None.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (union_update) *)
-- **** 연습문제: 별 3개, 표준, 선택 (union_update)
-- Lemma union_update_right : forall {X} (m1 m2: partial_map X) k v,
--     m1 k = None ->
--     update (union m1 m2) k v = union m1 (update m2 k v).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma union_update_left : forall {X} (m1 m2: partial_map X) k v,
--     m2 k = None ->
--     update (union m1 m2) k v = union (update m1 k v) m2.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** We can now write a direct conversion function from trees to maps
-- 이제 트리의 구조를 따라 트리를 맵으로 직접 변환하는 함수를 작성하고

def union (a b : PartialMap α) : PartialMap α := fun k =>
  match a k, b k with
  | some v, none | none, some v => some v
  | _, _ => none
theorem union_left (a b : PartialMap α) (k : Key) : b k = none → union a b k = a k := by sorry
theorem union_right (a b : PartialMap α) (k : Key) : a k = none → union a b k = b k := by sorry
theorem union_both (a b : PartialMap α) (k : Key) (v w : α) :
    a k = some v → b k = some w → union a b k = none := by sorry
theorem union_update_right (a b : PartialMap α) (k : Key) (v : α) :
    a k = none → update (union a b) k v = union a (update b k v) := by sorry
theorem union_update_left (a b : PartialMap α) (k : Key) (v : α) :
    b k = none → update (union a b) k v = union (update a k v) b := by sorry

--     based on the structure of the tree, and prove a basic property
--     preservation result. *)
-- 이 변환이 기본 성질을 보존함을 증명할 수 있다.
-- 
-- Fixpoint map_of_tree {V : Type} (t: tree V) : partial_map V :=
--   match t with
--   | E => empty
--   | T l k v r => update (union (map_of_tree l) (map_of_tree r)) k v
--   end.
-- 
-- (** **** Exercise: 3 stars, advanced, optional (map_of_tree_prop) *)
-- **** 연습문제: 별 3개, 심화, 선택 (map_of_tree_prop)
-- Lemma map_of_tree_prop : forall (V : Type) (P : key -> V -> Prop) (t : tree V),
--     ForallT P t ->
--     forall k v, (map_of_tree t) k = Some v ->
--            P k v.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Finally, we define our new abstraction function, and prove the
--     same lemmas as before. *)
-- 마지막으로 새 추상화 함수를 정의하고 앞에서와 같은 보조정리들을 증명한다.
-- 
-- Definition Abs' {V : Type} (t: tree V) : partial_map V :=
--   map_of_tree t.
-- 
-- Lemma empty_relate' : forall (V : Type),
--     @Abs' V empty_tree = empty.
-- Proof.
--   reflexivity.

def map_of_tree : Tree α → PartialMap α
  | .empty => fun _ => none
  | .node l k v r => update (union (map_of_tree l) (map_of_tree r)) k v
theorem map_of_tree_prop (p : Key → α → Prop) (t : Tree α) :
    ForallT p t → ∀ k v, map_of_tree t k = some v → p k v := by sorry
abbrev Abs' := @map_of_tree

-- Qed.
-- 
-- (** **** Exercise: 3 stars, advanced, optional (bound_relate') *)
-- **** 연습문제: 별 3개, 심화, 선택 (bound_relate')
-- Theorem bound_relate' : forall (V : Type) (t : tree V) (k : key),
--     BST t ->
--     map_bound k (Abs' t) = bound k t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, advanced, optional (lookup_relate') *)
-- **** 연습문제: 별 3개, 심화, 선택 (lookup_relate')
-- Lemma lookup_relate' : forall (V : Type) (d : V) (t : tree V) (k : key),
--     BST t -> find d k (Abs' t) = lookup d k t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 4 stars, advanced, optional (insert_relate') *)
-- **** 연습문제: 별 4개, 심화, 선택 (insert_relate')
-- Lemma insert_relate' : forall (V : Type) (k : key) (v : V) (t : tree V),
--    BST t -> Abs' (insert k v t) = update (Abs' t) k v.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** The [elements_relate] lemma, which was trivial for our previous [Abs]
--     function, is considerably harder this time.  We suggest starting with
--     an auxiliary lemma. *)
-- 이전 [Abs] 함수에서는 자명했던 [elements_relate] 보조정리가 이번에는 훨씬 어렵다. 다음
-- 보조정리부터 증명해 보라.

theorem empty_relate' : map_of_tree (empty_tree : Tree α) = fun _ => none := rfl
theorem bound_relate' (t : Tree α) (k : Key) :
    BST t → bound k t = map_bound k (map_of_tree t) := by sorry
theorem lookup_relate' (t : Tree α) (d : α) (k : Key) :
    BST t → lookup d k t = find d k (map_of_tree t) := by sorry
theorem insert_relate' (t : Tree α) (k : Key) (v : α) :
    BST t → map_of_tree (insert k v t) = update (map_of_tree t) k v := by sorry

-- 
-- (** **** Exercise: 3 stars, advanced, optional (map_of_list_app) *)
-- **** 연습문제: 별 3개, 심화, 선택 (map_of_list_app)
-- Lemma map_of_list_app : forall (V : Type) (el1 el2: list (key * V)),
--    disjoint (map fst el1) (map fst el2) ->
--    map_of_list (el1 ++ el2) = union (map_of_list el1) (map_of_list el2).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 4 stars, advanced, optional (elements_relate') *)
-- **** 연습문제: 별 4개, 심화, 선택 (elements_relate')
-- Lemma elements_relate' : forall (V : Type) (t : tree V),
--   BST t ->
--   map_of_list (elements t) = Abs' t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)

theorem map_of_list_app (l r : List (Key × α)) :
    disjoint (l.map Prod.fst) (r.map Prod.fst) →
    map_of_list (l ++ r) = union (map_of_list l) (map_of_list r) := by sorry
theorem elements_relate' (t : Tree α) :
    BST t → map_of_list (elements t) = map_of_tree t := by sorry

-- (** * Efficiency of Search Trees *)
-- * 탐색 트리의 효율
-- 
-- (** All the theory we've developed so far has been about
--     correctness.  But the reason we use binary search trees is that
--     they are efficient.  That is, if there are [N] elements in a
--     (reasonably well balanced) BST, each insertion or lookup takes
--     about [log N] time.
-- 지금까지 전개한 이론은 정확성에 관한 것이었다. 하지만 이진 탐색 트리를 쓰는 이유는 효율에 있다.
-- 균형이 적절히 잡힌 BST에 원소가 [N]개 있다면 한 번의 삽입이나 조회에는 대략 [log N] 시간이
-- 걸린다.
-- 
--     What could go wrong? *)
-- 어떤 문제가 생길 수 있을까?
-- 
-- (**  1. The search tree might not be balanced.  In that case, each
--         insertion or lookup will take as much as linear time.
-- 1. 탐색 트리의 균형이 무너질 수 있다. 그러면 삽입이나 조회 한 번에 최악의 경우 선형 시간이
-- 걸린다.
-- 
--         - SOLUTION: use an algorithm that ensures the trees stay
--           balanced.  We'll do that in [Redblack]. *)
-- - 해결 방법: 트리의 균형을 유지하는 알고리즘을 사용한다. [Redblack]에서 이 방법을 다룬다.
-- 
-- (**   2. Our keys are natural numbers, and Coq's [nat] type takes linear
--         time per comparison.  That is, computing (j <? k) takes time
--         proportional to the value of [k-j].
-- 2. 키는 자연수이고 Coq의 [nat] 비교에는 선형 시간이 걸린다. 원문은 (j <? k)의 계산 시간이 [k-j]의
-- 값에 비례한다고 설명한다.
-- 
--         - SOLUTION: represent keys by a data type that has a more
--           efficient comparison operator.  We used [nat] in this chapter
--           because it's something easy to work with. *)
-- - 해결 방법: 더 효율적인 비교 연산을 제공하는 자료형으로 키를 표현한다. 이 장에서는 다루기
-- 편해서 [nat]를 사용했다.
-- 
-- (**   3. There's no notion of running time in Coq.  That is, we can't
--         say what it means that a Coq function "takes N steps to
--         evaluate."  Therefore, we can't prove that binary search trees
--         are efficient.
-- 3. Coq에는 실행 시간을 나타내는 개념이 따로 없다. 즉 Coq 함수의 계산에 ‘N단계가 걸린다’는 것이
-- 무슨 뜻인지 지금의 정의만으로는 말할 수 없다. 그래서 이진 탐색 트리의 시간 효율을 직접 증명할 수
-- 없다.
-- 
--         - SOLUTION 1: Don't prove (in Coq) that they're efficient;
--           just prove that they are correct.  Prove things about their
--           efficiency the old-fashioned way, on pencil and paper.
-- - 해결 방법 1: Coq에서는 정확성만 증명하고, 효율은 종이와 연필로 분석하는 전통적인 방법으로
-- 증명한다.
-- 
--         - SOLUTION 2: Prove in Coq some facts about the height of the
--           trees, which have direct bearing on their efficiency.  We'll
--           explore that in [Redblack].
-- - 해결 방법 2: 효율에 직접 영향을 미치는 트리의 높이에 관한 성질을 Coq에서 증명한다. [Redblack]에서
-- 살펴볼 방법이다.
-- 
--         - SOLUTION 3: Apply bleeding-edge frameworks for reasoning
--           about run-time of programs represented in Coq. *)
-- - 해결 방법 3: Coq로 표현한 프로그램의 실행 시간을 추론하는 최신 연구 도구를 적용한다.
-- 
-- (**   4. Our functions in Coq are models of implementations in "real"
--          programming languages.  What if the real implementations
--          differ from the Coq models?
-- 4. 우리가 작성한 Coq 함수는 실제 프로그래밍 언어로 만든 구현의 모델이다. 실제 구현이 Coq 모델과
-- 다르면 어떻게 할까?
-- 
--          - SOLUTION: Use Coq's [extraction] feature to derive the real
-- 	   implementation (in Ocaml or Haskell) automatically from the
-- 	   Coq function.  Or, use Coq's [Compute] or [Eval
-- 	   native_compute] feature to compile and run the programs
-- 	   efficiently inside Coq.  We'll explore [extraction] in
-- 	   [Extract]. *)
-- - 해결 방법: Coq의 [extraction] 기능으로 Coq 함수에서 실제 구현(OCaml 또는 Haskell)을 자동으로
-- 얻는다. 또는 [Compute]나 [Eval native_compute]로 Coq 안에서 프로그램을 컴파일하고 효율적으로
-- 실행한다. [Extract]에서 [extraction]을 살펴본다.
-- 
-- (* 2026-08-24 09:43 *)

end VFA.SearchTree
