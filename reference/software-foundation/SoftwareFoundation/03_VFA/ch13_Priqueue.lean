import Std

namespace VFA.Priqueue

-- (** * Priqueue: Priority Queues *)
-- * Priqueue: 우선순위 큐
-- 
-- (** A _priority queue_ is an abstract data type with the following operations:
-- 우선순위 큐는 다음 연산을 제공하는 추상 자료형이다.
-- 
--   - [ empty: priqueue ]
--   - [ insert: key -> priqueue -> priqueue ]
--   - [ delete_max: priqueue -> option (key * priqueue) ]
-- 
--   The idea is that you can find (and remove) the highest-priority element.
--   Priority queues have applications in:
-- 핵심은 우선순위가 가장 높은 원소를 찾아 꺼낼 수 있다는 데 있다. 우선순위 큐는 다음과 같은 곳에
-- 쓰인다.
--   - Discrete-event simulations: The highest-priority event is the
--      one whose scheduled time is the earliest.  Simulating one event
--      causes new events to be scheduled in the future.
-- - 이산 사건 시뮬레이션에서는 예정 시각이 가장 이른 사건을 먼저 처리한다. 사건 하나를 처리하면
-- 이후 시점에 새 사건이 예약될 수 있다.
--   - Sorting: _heap sort_ puts all the elements in a priority queue,
--      then removes them one at a time.
-- - 정렬에서는 힙 정렬이 원소를 모두 우선순위 큐에 넣었다가 하나씩 꺼낸다.
--   - Computational geometry:  algorithms such as _convex hull_ use
--      priority queues.
-- - 계산 기하에서는 볼록 껍질을 구하는 알고리즘 등에 우선순위 큐가 쓰인다.
--   - Graph algorithms: Dijkstra's algorithm for finding the shortest path
--      uses a priority queue.
-- - 그래프에서는 최단 경로를 찾는 다익스트라 알고리즘이 우선순위 큐를 사용한다.
-- 
--   We will be considering _mergeable_ priority queues, with one
--    additional operator:
-- 여기서는 두 큐를 병합할 수 있는 우선순위 큐를 다룬다. 이를 위해 다음 연산을 하나 추가한다.
-- 
--   - [ merge: priqueue -> priqueue -> priqueue ]
-- 
--   The classic data structure for priority queues is the "heap", a balanced
--   binary tree in which the the key at any node is _bigger_ than all the
--   keys in nodes below it.  With heaps, [empty] is constant time,
--   [insert] and [delete_max] are logN time.  But [merge] takes NlogN
--   time, as one must take all the elements out of one queue and
--   insert them into the other queue.
-- 우선순위 큐를 구현하는 전통적인 자료구조는 힙이다. 최대 힙은 각 노드의 키가 그 아래 모든 노드의
-- 키보다 큰 균형 이진 트리다. 힙에서 [empty]는 상수 시간, [insert]와 [delete_max]는 로그 시간이
-- 걸린다. 한 큐의 원소를 모두 꺼내 다른 큐에 넣는 방식의 [merge]에는 N log N 시간이 걸린다.
-- 
--   Another way to do priority queues is by _balanced binary search trees_
--   (such as red-black trees); again, [empty] is constant time,
--   [insert] and [delete_max] are logN time, and [merge] takes NlogN
--   time, as one must take all the elements out of one queue and
--   insert them into the other queue.
-- 레드블랙 트리 같은 균형 이진 탐색 트리로도 우선순위 큐를 구현할 수 있다. 이때도 [empty]는 상수
-- 시간, [insert]와 [delete_max]는 로그 시간이 걸린다. 한 큐의 모든 원소를 다른 큐에 넣어 병합하면
-- [merge]에는 N log N 시간이 걸린다.
-- 
--   In the _Binom_ chapter we will examine an algorithm in which
--   [empty] is constant time,  [insert], [delete_max], and [merge]
--   are logN time.
-- _Binom_ 장에서는 [empty]가 상수 시간이고 [insert], [delete_max], [merge] 모두 로그 시간인
-- 알고리즘을 살펴본다.
-- 
--   In _this_ chapter we will consider a much simpler (and slower)
--   implementation, using unsorted lists, in which:
-- 이번 장에서는 정렬되지 않은 리스트를 써서 더 단순하지만 느린 구현을 만든다. 각 연산의 실행
-- 시간은 다음과 같다.
--    - [empty] takes constant time
-- - [empty]는 상수 시간이다.
--    - [insert] takes constant time
-- - [insert]는 상수 시간이다.
--    - [delete_max] takes linear time
-- - [delete_max]는 선형 시간이다.
--    - [merge] takes linear time
-- - [merge]는 선형 시간이다.
-- 
-- *)
-- 
-- (* ################################################################# *)
-- (** * Module Signature
-- * 모듈 시그니처
-- 
--     This is the "signature" of a correct implementation of priority queues
--  where the keys are natural numbers.   Using [nat] for the key type is
--  a bit silly, since the comparison function Nat.ltb takes linear time
--  in the value of the numbers!  But you have already seen in the
--  [Extract] chapter how to define these kinds of algorithms
--  on key types that have efficient comparisons, so in this chapter
--  (and the [Binom] chapter) we simply won't worry about the
--  time per comparison. *)
-- 다음은 자연수를 키로 쓰는 우선순위 큐의 올바른 구현이 따라야 할 시그니처다. [nat]의 비교 함수
-- Nat.ltb는 수의 값에 비례하는 시간이 걸리므로 효율 면에서 좋은 키 타입은 아니다. 하지만 [Extract]
-- 장에서 비교가 효율적인 키 타입으로 알고리즘을 정의하는 방법을 이미 보았다. 이번 장과 [Binom]
-- 장에서는 개별 비교 비용은 따로 고려하지 않는다.
-- 
-- From VFA Require Import Perm.
-- 
-- Module Type PRIQUEUE.
--   Parameter priqueue: Type.
--   Definition key := nat.
-- 
--   Parameter empty: priqueue.
--   Parameter insert: key -> priqueue -> priqueue.
--   Parameter delete_max: priqueue -> option (key * priqueue).
--   Parameter merge: priqueue -> priqueue -> priqueue.
-- 
--   Parameter priq: priqueue -> Prop.
--   Parameter Abs: priqueue -> list key -> Prop.
--   Axiom can_relate:  forall p, priq p -> exists al, Abs p al.
--   Axiom abs_perm: forall p al bl,
--    priq p -> Abs p al -> Abs p bl -> Permutation al bl.
--   Axiom  empty_priq: priq empty.
--   Axiom empty_relate:  Abs empty nil.
--   Axiom insert_priq: forall k p, priq p -> priq (insert k p).
--   Axiom insert_relate:
--         forall p al k, priq p -> Abs p al -> Abs (insert k p) (k::al).
--   Axiom delete_max_None_relate:
--         forall p, priq p -> (Abs p nil <-> delete_max p = None).
--   Axiom delete_max_Some_priq:
--       forall p q k, priq p -> delete_max p = Some(k,q) -> priq q.
--   Axiom delete_max_Some_relate:
--   forall (p q: priqueue) k (pl ql: list key), priq p ->
--    Abs p pl ->
--    delete_max p = Some (k,q) ->
--    Abs q ql ->
--    Permutation pl (k::ql) /\ Forall (ge k) ql.
--   Axiom merge_priq: forall p q, priq p -> priq q -> priq (merge p q).
--   Axiom merge_relate:
--     forall p q pl ql al,
--        priq p -> priq q ->
--        Abs p pl -> Abs q ql -> Abs (merge p q) al ->
--        Permutation al (pl++ql).

structure QueueSpec (Q : Type) where
  empty : Q
  insert : Nat → Q → Q
  delete_max : Q → Option (Nat × Q)
  merge : Q → Q → Q
  priq : Q → Prop
  Abs : Q → List Nat → Prop
  can_relate : ∀ p, priq p → ∃ xs, Abs p xs
  abs_perm : ∀ p xs ys, priq p → Abs p xs → Abs p ys → xs.Perm ys
  empty_priq : priq empty
  empty_relate : Abs empty []
  insert_priq : ∀ k p, priq p → priq (insert k p)
  insert_relate : ∀ p xs k, priq p → Abs p xs → Abs (insert k p) (k :: xs)
  delete_none : ∀ p, priq p → (Abs p [] ↔ delete_max p = none)
  delete_some : ∀ p k q, priq p → delete_max p = some (k,q) → priq q
  delete_relate : ∀ p k q xs ys, priq p → Abs p xs → delete_max p = some (k,q) →
    Abs q ys → xs.Perm (k :: ys) ∧ ∀ j ∈ ys, j ≤ k
  merge_priq : ∀ p q, priq p → priq q → priq (merge p q)
  merge_relate : ∀ p q xs ys zs, priq p → priq q → Abs p xs → Abs q ys →
    Abs (merge p q) zs → zs.Perm (xs ++ ys)

-- End PRIQUEUE.
-- 
-- (** Take some time to consider whether this is the right specification!
--     As always, if we get the specification wrong, then proofs of
--     "correctness" are not so useful.
-- 이 명세가 의도한 동작을 담았는지 잠시 살펴보자. 명세가 잘못되면 그 명세를 만족한다는 ‘정확성’
-- 증명도 별 도움이 되지 않는다.
-- *)
-- 
-- (* ################################################################# *)
-- (** * Implementation *)
-- * 구현
-- 
-- Module List_Priqueue <: PRIQUEUE.
-- 
-- (** Now we are responsible for providing [Definitions] of all
--   those [Parameters], and proving [Theorems] for all those [Axioms],
--   so that the values in the [Module] match the types in
--   the [Module Type].   If we try to [End List_Priqueue] before
--   everything is provided, we'll get an error.  Uncomment the next
--   line and try it!
-- 이제 [Module]의 값들이 [Module Type]의 타입을 충족하도록 모든 [Parameters]에 [Definitions]를
-- 제공하고, 각 [Axioms]를 [Theorems]로 증명해야 한다. 전부 작성하기 전에 [End List_Priqueue]로
-- 모듈을 닫으면 오류가 난다. 다음 줄의 주석을 풀고 확인해 보라.
-- *)
-- 
-- (* End List_Priqueue. *)
-- 
-- (* ================================================================= *)
-- (** ** Some Preliminaries *)
-- ** 준비
-- 
-- (** A copy of the [select] function from Selection.v, but
--     getting the max element instead of the min element: *)
-- Selection.v의 [select] 함수를 가져오되 최솟값 대신 최댓값을 고르게 바꾼 것이다.
-- 
-- Fixpoint select (i: nat) (l: list nat) : nat * list nat :=
-- match l with
-- |  nil => (i, nil)
-- |  h::t => if i >=? h
--                then let (j, l') := select i t in (j, h::l')
--                else let (j,l') := select h t in (j, i::l')
-- end.
-- 
-- (** **** Exercise: 3 stars, standard (select_perm_and_friends) *)
-- **** 연습문제: 별 3개, 표준 (select_perm_and_friends)

def select (i : Nat) : List Nat → Nat × List Nat
  | [] => (i,[])
  | h :: t =>
    if i ≥ h then
      let (j,tail) := select i t
      (j,h :: tail)
    else
      let (j,tail) := select h t
      (j,i :: tail)

-- 
-- Lemma select_perm: forall i l,
--   let (j,r) := select i l in
--    Permutation (i::l) (j::r).
-- Proof. (* Copy your proof from Selection.v, and change one character. *)
-- Selection.v의 증명을 가져와 문자 하나를 바꿔라.
-- intros i l; revert i.
-- induction l; intros; simpl in *.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma select_biggest_aux:
--   forall i al j bl,
--     Forall (fun x => j >= x) bl ->
--     select i al = (j,bl) ->
--     j >= i.
-- Proof. (* Copy your proof of [select_smallest_aux] from Selection.v, and edit. *)
-- Selection.v에서 작성한 [select_smallest_aux]의 증명을 가져와 수정하라.
-- (* FILL IN HERE *) Admitted.
-- 
-- Theorem select_biggest:
--   forall i al j bl, select i al = (j,bl) ->
--      Forall (fun x => j >= x) bl.
-- Proof. (* Copy your proof of [select_smallest] from Selection.v, and edit. *)
-- Selection.v에서 작성한 [select_smallest]의 증명을 가져와 수정하라.
-- intros i al; revert i; induction al; intros; simpl in *.
-- (* FILL IN HERE *) admit.
-- bdestruct (i >=? a).
-- *
-- destruct (select i al) eqn:?H.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** The Program *)
-- ** 프로그램

theorem select_perm (i : Nat) (l : List Nat) :
    (i :: l).Perm ((select i l).1 :: (select i l).2) := by sorry
theorem select_biggest_aux (i j : Nat) (al bl : List Nat) :
    (∀ x ∈ bl, x ≤ j) → select i al = (j,bl) → i ≤ j := by sorry
theorem select_biggest (i j : Nat) (al bl : List Nat) :
    select i al = (j,bl) → ∀ x ∈ bl, x ≤ j := by sorry

-- 
-- Definition key := nat.
-- 
-- Definition priqueue := list key.
-- 
-- Definition empty : priqueue := nil.
-- Definition insert  (k: key)(p: priqueue) := k::p.
-- Definition delete_max (p: priqueue) :=
--   match p with
--   | i::p' => Some (select i p')
--   | nil => None
--   end.
-- Definition merge (p q: priqueue) : priqueue := p++q.
-- 

abbrev Priqueue := List Nat
def empty : Priqueue := []
def insert (k : Nat) (p : Priqueue) := k :: p
def delete_max : Priqueue → Option (Nat × Priqueue)
  | [] => none
  | k :: ks => some (select k ks)
def merge (p q : Priqueue) := p ++ q

-- (* ################################################################# *)
-- (** * Predicates on Priority Queues *)
-- * 우선순위 큐에 관한 술어
-- 
-- (* ================================================================= *)
-- (** ** The Representation Invariant *)
-- ** 표현 불변식
-- 
-- (** In this implementation of priority queues as unsorted lists,
--     the representation invariant is trivial. *)
-- 우선순위 큐를 정렬되지 않은 리스트로 구현하면 모든 리스트가 유효하므로 표현 불변식은 자명하다.
-- 
-- Definition priq (p: priqueue) := True.
-- 
-- (** The abstraction relation is trivial too. *)
-- 추상화 관계도 간단하다.
-- 
-- Inductive Abs':  priqueue -> list key -> Prop :=
-- Abs_intro: forall p, Abs' p p.
-- 
-- Definition Abs := Abs'.
-- 
-- (* ================================================================= *)
-- (** ** Sanity Checks on the Abstraction Relation *)
-- ** 추상화 관계의 기본 성질 확인하기
-- 
-- Lemma can_relate : forall p, priq p -> exists al, Abs p al.
-- Proof.
--   intros. exists p; constructor.
-- Qed.
-- 
-- (** When the [Abs] relation says, "priority queue [p] contains elements [al]",
--    it is free to report the elements in any order.  It could even relate [p]
-- [Abs]가 “우선순위 큐 [p]에는 [al]의 원소들이 들어 있다”고 할 때 그 원소를 나열하는 순서는
-- 자유롭다. 같은 [p]가

def priq (_ : Priqueue) := True
def Abs (p : Priqueue) (xs : List Nat) := p = xs
theorem can_relate (p : Priqueue) (_ : priq p) : ∃ xs, Abs p xs := ⟨p, rfl⟩

--    to two different lists [al] and [bl], as long as one is a permutation of
--    the other.  *)
-- 서로 다른 두 리스트 [al], [bl]과 관계를 맺어도 된다. 단, 하나가 다른 하나의 순열이어야 한다.
-- 
-- Lemma abs_perm: forall p al bl,
--    priq p -> Abs p al -> Abs p bl -> Permutation al bl.
-- Proof.
-- intros.
-- inv H0. inv H1. apply Permutation_refl.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Characterizations of the Operations on Queues *)
-- ** 큐 연산의 성질
-- 
-- Lemma empty_priq: priq empty.
-- Proof. constructor. Qed.
-- 
-- Lemma empty_relate:  Abs empty nil.
-- Proof. constructor. Qed.
-- 
-- Lemma insert_priq: forall k p, priq p -> priq (insert k p).
-- Proof. intros; constructor. Qed.
-- 
-- Lemma insert_relate:
--     forall p al k, priq p -> Abs p al -> Abs (insert k p) (k::al).
-- Proof. intros. unfold insert. inv H0. constructor. Qed.
-- 
-- Lemma delete_max_Some_priq:
--       forall p q k, priq p -> delete_max p = Some(k,q) -> priq q.

theorem abs_perm (p : Priqueue) (al bl : List Nat) (_ : priq p) (ha : Abs p al) (hb : Abs p bl) :
    al.Perm bl := by
  change p = al at ha
  change p = bl at hb
  subst al
  subst bl
  exact List.Perm.refl _
theorem empty_priq : priq empty := True.intro
theorem empty_relate : Abs empty [] := rfl
theorem insert_priq (k : Nat) (p : Priqueue) (_ : priq p) : priq (insert k p) := True.intro
theorem insert_relate (p : Priqueue) (al : List Nat) (k : Nat) (_ : priq p) (h : Abs p al) :
    Abs (insert k p) (k :: al) := congrArg (List.cons k) h

-- Proof. constructor. Qed.
-- 
-- (** **** Exercise: 2 stars, standard (simple_priq_proofs) *)
-- **** 연습문제: 별 2개, 표준 (simple_priq_proofs)
-- 
-- Lemma delete_max_None_relate:
--   forall p, priq p ->
--       (Abs p nil <-> delete_max p = None).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma delete_max_Some_relate:
--   forall (p q: priqueue) k (pl ql: list key), priq p ->
--    Abs p pl ->
--    delete_max p = Some (k,q) ->
--    Abs q ql ->
--    Permutation pl (k::ql) /\ Forall (ge k) ql.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma merge_priq:
--   forall p q, priq p -> priq q -> priq (merge p q).
-- Proof. intros. constructor. Qed.
-- 
-- Lemma merge_relate:
--     forall p q pl ql al,
--        priq p -> priq q ->
--        Abs p pl -> Abs q ql -> Abs (merge p q) al ->
--        Permutation al (pl++ql).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- End List_Priqueue.

theorem delete_max_Some_priq (p q : Priqueue) (k : Nat) :
    priq p → delete_max p = some (k,q) → priq q := fun _ _ => True.intro
theorem delete_max_None_relate (p : Priqueue) : priq p → (Abs p [] ↔ delete_max p = none) := by sorry
theorem delete_max_Some_relate (p q : Priqueue) (k : Nat) (pl ql : List Nat) :
    priq p → Abs p pl → delete_max p = some (k,q) → Abs q ql →
    pl.Perm (k :: ql) ∧ ∀ x ∈ ql, x ≤ k := by sorry
theorem merge_priq (p q : Priqueue) : priq p → priq q → priq (merge p q) :=
  fun _ _ => True.intro
theorem merge_relate (p q : Priqueue) (pl ql al : List Nat) :
    priq p → priq q → Abs p pl → Abs q ql → Abs (merge p q) al → al.Perm (pl ++ ql) := by sorry

-- 
-- (* 2026-08-24 09:43 *)

def listPriqueue : QueueSpec Priqueue where
  empty := empty
  insert := insert
  delete_max := delete_max
  merge := merge
  priq := priq
  Abs := Abs
  can_relate := can_relate
  abs_perm := abs_perm
  empty_priq := empty_priq
  empty_relate := empty_relate
  insert_priq := insert_priq
  insert_relate := insert_relate
  delete_none := delete_max_None_relate
  delete_some := fun p k q => delete_max_Some_priq p q k
  delete_relate := fun p k q => delete_max_Some_relate p q k
  merge_priq := merge_priq
  merge_relate := merge_relate

end VFA.Priqueue
