import SoftwareFoundation.«03_VFA».ch13_Priqueue
import Std

namespace VFA.Binom

-- (** * Binom: Binomial Queues *)
-- * Binom: 이항 큐
-- 
-- (** Implementation and correctness proof of fast mergeable priority queues
--    using binomial queues.
-- 이항 큐를 이용해 효율적으로 병합할 수 있는 우선순위 큐를 구현하고 정확성을 증명한다.
-- 
--   Operation [empty] is constant time,  [insert], [delete_max], and [merge]
--   are logN time.  (Well, except that comparisons on [nat] take linear time.
--   Read the [Extract] chapter to see what can be done about that.) *)
-- [empty]는 상수 시간, [insert], [delete_max], [merge]는 로그 시간에 실행된다. 단, [nat]의 비교
-- 자체에는 선형 시간이 걸린다. 이를 어떻게 해결할 수 있는지는 [Extract] 장을 참고하라.
-- 
-- (* ################################################################# *)
-- (** * Required Reading
-- * 필수 읽을거리
--   Binomial Queues {https://www.cs.princeton.edu/~appel/Binom.pdf}
--   by Andrew W. Appel, 2016.
-- Andrew W. Appel, 「이항 큐(Binomial Queues)」, 2016년. {https://www.cs.princeton.edu/~appel/Binom.pdf}
-- 
--   Binomial Queues {https://www.cs.princeton.edu/~appel/BQ.pdf}
--   Section 9.7 of _Algorithms 3rd Edition in Java, Parts 1-4:
--     Fundamentals, Data Structures, Sorting, and Searching_,
--   by Robert Sedgewick.  Addison-Wesley, 2002.
-- Robert Sedgewick, 《Algorithms 3rd Edition in Java, Parts 1-4: Fundamentals, Data Structures,
-- Sorting, and Searching》 9.7절 「Binomial Queues」. Addison-Wesley, 2002. {https://www.cs.princeton.edu/~appel/BQ.pdf}
-- *)
-- 
-- (* ################################################################# *)
-- (** * The Program *)
-- * 프로그램
-- 
-- From Stdlib Require Import Strings.String. (* for manual grading *)
-- 수동 채점용
-- From VFA Require Import Perm.
-- From VFA Require Import Priqueue.
-- 
-- Module BinomQueue <: PRIQUEUE.
-- 
-- Definition key := nat.
-- 
-- Inductive tree : Type :=
-- |  Node: key -> tree -> tree -> tree
-- |  Leaf : tree.
-- 
-- (** A priority queue (using the binomial queues data structure) is a
--    list of trees.  The [i]'th element of the list is either [Leaf] or
--    it is a power-of-2-heap with exactly [2^i] nodes.
-- 이항 큐로 구현한 우선순위 큐는 트리들의 리스트다. 리스트의 [i]번째 원소는 [Leaf]이거나 노드가
-- 정확히 [2^i]개인 2의 거듭제곱 크기의 힙이다.
-- 
--   This program will make sense to you if you've read the Sedgewick
--   reading; otherwise it is rather mysterious.
-- 앞에서 소개한 Sedgewick의 글을 읽었다면 프로그램의 구조가 이해될 것이다. 읽지 않았다면 다소 낯설
-- 수 있다.
-- *)
-- 
-- Definition priqueue := list tree.
-- 
-- Definition empty : priqueue := nil.

inductive Tree
  | node (key : Nat) (child sibling : Tree)
  | leaf
  deriving DecidableEq, Repr

abbrev Priqueue := List Tree
def empty : Priqueue := []

-- 
-- Definition smash (t u:  tree) : tree :=
--   match t , u with
--   |  Node x t1 Leaf, Node y u1 Leaf =>
--                    if  x >? y then Node x (Node y u1 t1) Leaf
--                                 else Node y (Node x t1 u1) Leaf
--   | _ , _ => Leaf  (* arbitrary bogus tree *)
-- 이 경우에 임의로 반환하는 트리
--   end.
-- 
-- Fixpoint carry (q: list tree) (t: tree) : list tree :=
--   match q, t with
--   | nil, Leaf        => nil
--   | nil, _            => t :: nil
--   | Leaf :: q', _  => t :: q'
--   | u :: q', Leaf  => u :: q'
--   | u :: q', _       => Leaf :: carry q' (smash t u)
--  end.
-- 
-- Definition insert (x: key) (q: priqueue) : priqueue :=
--      carry q (Node x Leaf Leaf).
-- 
-- Eval compute in fold_left (fun x q =>insert q x) [3;1;4;1;5;9;2;3;5] empty.

def smash : Tree → Tree → Tree
  | .node x t .leaf, .node y u .leaf =>
    if x > y then .node x (.node y u t) .leaf else .node y (.node x t u) .leaf
  | _, _ => .leaf

def carry : Priqueue → Tree → Priqueue
  | [], .leaf => []
  | [], t => [t]
  | .leaf :: q, t => t :: q
  | u :: q, .leaf => u :: q
  | u :: q, t => .leaf :: carry q (smash t u)

def insert (x : Nat) (q : Priqueue) := carry q (.node x .leaf .leaf)

def insertionExample : Priqueue :=
  [3,1,4,1,5,9,2,3,5].foldl (fun q x => insert x q) empty


-- (**
--     = [Node 5 Leaf Leaf;
--        Leaf;
--        Leaf;
--        Node 9
--           (Node 4 (Node 3 (Node 1 Leaf Leaf) (Node 1 Leaf Leaf))
--              (Node 3 (Node 2 Leaf Leaf) (Node 5 Leaf Leaf)))
--           Leaf]
--      : priqueue
-- *)
-- 
-- Fixpoint join (p q: priqueue) (c: tree) : priqueue :=
--   match p, q, c with
--     [], _ , _            => carry q c
--   | _, [], _             => carry p c
--   | Leaf::p', Leaf::q', _              => c :: join p' q' Leaf
--   | Leaf::p', q1::q', Leaf            => q1 :: join p' q' Leaf
--   | Leaf::p', q1::q', Node _ _ _  => Leaf :: join p' q' (smash c q1)
--   | p1::p', Leaf::q', Leaf            => p1 :: join p' q' Leaf
--   | p1::p', Leaf::q',Node _ _ _   => Leaf :: join p' q' (smash c p1)
--   | p1::p', q1::q', _                   => c :: join p' q' (smash p1 q1)
--  end.
-- 

def join : Priqueue → Priqueue → Tree → Priqueue
  | [], q, c => carry q c
  | p, [], c => carry p c
  | .leaf :: p, .leaf :: q, c => c :: join p q .leaf
  | .leaf :: p, b :: q, .leaf => b :: join p q .leaf
  | .leaf :: p, b :: q, c => .leaf :: join p q (smash c b)
  | a :: p, .leaf :: q, .leaf => a :: join p q .leaf
  | a :: p, .leaf :: q, c => .leaf :: join p q (smash c a)
  | a :: p, b :: q, c => c :: join p q (smash a b)

-- Fixpoint unzip (t: tree) (cont: priqueue -> priqueue) : priqueue :=
--   match t with
--   |  Node x t1 t2   => unzip t2 (fun q => Node x t1 Leaf  :: cont q)
--   | Leaf => cont nil
--   end.
-- 
-- Definition heap_delete_max (t: tree) : priqueue :=
--   match t with
--     Node x t1 Leaf  => unzip t1 (fun u => u)
--   | _ => nil   (* bogus value for ill-formed or empty trees *)
-- 트리가 비었거나 올바른 형태가 아닐 때 반환하는 임의의 값
--   end.
-- 
-- Fixpoint find_max' (current: key) (q: priqueue) : key :=
--   match q with
--   |  []         => current
--   | Leaf::q' => find_max' current q'
--   | Node x _ _ :: q' => find_max' (if x >? current then x else current) q'
--   end.
-- 

def unzip : Tree → (Priqueue → Priqueue) → Priqueue
  | .leaf, cont => cont []
  | .node x child sibling, cont => unzip sibling (fun q => .node x child .leaf :: cont q)

def heap_delete_max : Tree → Priqueue
  | .node _ child .leaf => unzip child id
  | _ => []

def find_max' (current : Nat) : Priqueue → Nat
  | [] => current
  | .leaf :: q => find_max' current q
  | .node k _ _ :: q => find_max' (max k current) q

-- Fixpoint find_max (q: priqueue) : option key :=
--   match q with
--   | [] => None
--   | Leaf::q' => find_max q'
--   | Node x _ _ :: q' => Some (find_max' x q')
--  end.
-- 
-- Fixpoint delete_max_aux (m: key) (p: priqueue) : priqueue * priqueue :=
--   match p with
--   | Leaf :: p'   => let (j,k) := delete_max_aux m p'  in (Leaf::j, k)
--   | Node x t1 Leaf :: p' =>
--        if m >? x
--        then (let (j,k) := delete_max_aux m p'
--              in (Node x t1 Leaf::j,k))
--        else (Leaf::p', heap_delete_max (Node x t1 Leaf))
--   | _ => (nil, nil) (* Bogus value *)
-- 임의의 값
--   end.
-- 
-- Definition delete_max (q: priqueue) : option (key * priqueue) :=
--   match find_max q with
--   | None => None
--   | Some  m => let (p',q') := delete_max_aux m q
--                             in Some (m, join p' q' Leaf)
--   end.
-- 
-- Definition merge (p q: priqueue) := join p q Leaf.

def find_max : Priqueue → Option Nat
  | [] => none
  | .leaf :: q => find_max q
  | .node k _ _ :: q => some (find_max' k q)

def delete_max_aux (m : Nat) : Priqueue → Priqueue × Priqueue
  | .leaf :: q =>
    let (a,b) := delete_max_aux m q
    (.leaf :: a,b)
  | .node x t .leaf :: q =>
    if m > x then
      let (a,b) := delete_max_aux m q
      (.node x t .leaf :: a,b)
    else (.leaf :: q, heap_delete_max (.node x t .leaf))
  | _ => ([],[])

def delete_max (q : Priqueue) : Option (Nat × Priqueue) := do
  let m ← find_max q
  let (a,b) := delete_max_aux m q
  return (m, join a b .leaf)

def merge (p q : Priqueue) := join p q .leaf

-- 
-- (* ################################################################# *)
-- (** * Characterization Predicates *)
-- * 자료구조의 성질을 나타내는 술어
-- 
-- (** [t] is a complete binary tree of depth [n], with every key <= [m] *)
-- [t]는 깊이가 [n]인 완전 이진 트리이고 모든 키는 [m] 이하이다.
-- 
-- Fixpoint pow2heap' (n: nat) (m: key) (t: tree) :=
--  match n, m, t with
--     0, m, Leaf       => True
--   | 0, m, Node _ _ _  => False
--   | S _, m,Leaf    => False
--   | S n', m, Node k l r  =>
--        m >= k /\ pow2heap' n' k l /\ pow2heap' n' m r
--  end.
-- 
-- (** [t] is a power-of-2 heap of depth [n] *)
-- [t]는 깊이가 [n]인 2의 거듭제곱 크기의 힙이다.
-- 
-- Definition pow2heap (n: nat) (t: tree) :=
--   match t with
--     Node m t1 Leaf => pow2heap' n m t1
--   | _ => False
--   end.
-- 
-- (** [l] is the [i]th tail of a binomial heap *)
-- [l]은 이항 힙의 앞 원소 [i]개를 제외한 나머지 리스트다.
-- 
-- Fixpoint priq'  (i: nat) (l: list tree) : Prop :=
--    match l with
--   | t :: l' => (t=Leaf \/ pow2heap i t) /\ priq' (S i) l'
--   | nil => True
--  end.
-- 
-- (** [q] is a binomial heap *)
-- [q]는 이항 힙이다.
-- 
-- Definition priq (q: priqueue) : Prop := priq' 0 q.
-- 
-- (* ################################################################# *)

def pow2heap' : Nat → Nat → Tree → Prop
  | 0, _, .leaf => True
  | n+1, m, .node k l r => k ≤ m ∧ pow2heap' n k l ∧ pow2heap' n m r
  | _, _, _ => False

def pow2heap (n : Nat) : Tree → Prop
  | .node k t .leaf => pow2heap' n k t
  | _ => False

def priq' (i : Nat) : Priqueue → Prop
  | [] => True
  | t :: ts => (t = .leaf ∨ pow2heap i t) ∧ priq' (i+1) ts
def priq := priq' 0

-- (** * Proof of Algorithm Correctness *)
-- * 알고리즘의 정확성 증명
-- 
-- (* ================================================================= *)
-- (** ** Various Functions Preserve the Representation Invariant *)
-- ** 각 함수가 표현 불변식을 보존함을 보이기
-- 
-- (** ...that is, the [priq] property, or the closely related property [pow2heap].
-- 여기서 표현 불변식은 [priq]이거나 그와 밀접하게 관련된 [pow2heap]이다.
-- *)
-- 
-- (** **** Exercise: 1 star, standard (empty_priq)  *)
-- **** 연습문제: 별 1개, 표준 (empty_priq)
-- Theorem empty_priq: priq empty.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (smash_valid) *)
-- **** 연습문제: 별 2개, 표준 (smash_valid)
-- Theorem smash_valid:
--        forall n t u, pow2heap n t -> pow2heap n u -> pow2heap (S n) (smash t u).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (carry_valid) *)
-- **** 연습문제: 별 3개, 표준 (carry_valid)
-- Theorem carry_valid:
--            forall n q,  priq' n q ->
--            forall t, (t=Leaf \/ pow2heap n t) -> priq' n (carry q t).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (insert_valid) *)
-- **** 연습문제: 별 2개, 표준, 선택 (insert_valid)
-- Theorem insert_priq: forall x q, priq q -> priq (insert x q).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (join_valid) *)
-- **** 연습문제: 별 3개, 표준, 선택 (join_valid)
-- (* This proof is rather long, but each step is reasonably straightforward.
--     There's just one [induction] to do, right at the beginning. *)
-- 증명은 조금 길지만 각 단계는 어렵지 않다. [induction]은 맨 처음에 한 번만 쓰면 된다.
-- Theorem join_valid: forall p q c n, priq' n p -> priq' n q -> (c=Leaf \/ pow2heap n c) -> priq' n (join p q c).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- Theorem merge_priq:  forall p q, priq p -> priq q -> priq (merge p q).
-- Proof.
--  intros. unfold merge. apply join_valid; auto.
-- Qed.
-- 
-- (** **** Exercise: 5 stars, standard, optional (delete_max_Some_priq) *)
-- **** 연습문제: 별 5개, 표준, 선택 (delete_max_Some_priq)

theorem empty_priq : priq empty := True.intro
theorem smash_valid (n : Nat) (t u : Tree) :
    pow2heap n t → pow2heap n u → pow2heap (n+1) (smash t u) := by sorry
theorem carry_valid (n : Nat) (q : Priqueue) (t : Tree) :
    priq' n q → (t = .leaf ∨ pow2heap n t) → priq' n (carry q t) := by sorry
theorem join_valid (p q : Priqueue) (c : Tree) (n : Nat) : priq' n p → priq' n q →
    (c = .leaf ∨ pow2heap n c) → priq' n (join p q c) := by sorry
theorem insert_priq (x : Nat) (q : Priqueue) : priq q → priq (insert x q) := by sorry
theorem merge_priq (p q : Priqueue) : priq p → priq q → priq (merge p q) := fun hp hq => join_valid p q .leaf 0 hp hq (Or.inl rfl)

-- Theorem delete_max_Some_priq:
--       forall p q k, priq p -> delete_max p = Some(k,q) -> priq q.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)

theorem delete_max_Some_priq (p q : Priqueue) (k : Nat) :
    priq p → delete_max p = some (k,q) → priq q := by sorry

-- (** ** The Abstraction Relation *)
-- ** 추상화 관계
-- 
-- (** [tree_elems t l]    means that the keys in t are the same as the
--    elements of l (with repetition) *)
-- [tree_elems t l]은 중복 횟수까지 고려했을 때 트리 t의 키와 리스트 l의 원소가 같다는 뜻이다.
-- 
-- Inductive tree_elems: tree -> list key -> Prop :=
-- | tree_elems_leaf: tree_elems Leaf nil
-- | tree_elems_node:  forall bl br v tl tr b,
--            tree_elems tl bl ->
--            tree_elems tr br ->
--            Permutation b (v::bl++br) ->
--            tree_elems (Node v tl tr) b.
-- 

inductive TreeElems : Tree → List Nat → Prop where
  | leaf : TreeElems .leaf []
  | node {v : Nat} {l r : Tree} {bl br b : List Nat} :
    TreeElems l bl → TreeElems r br → b.Perm (v :: (bl ++ br)) → TreeElems (.node v l r) b

-- (** **** Exercise: 3 stars, standard (priqueue_elems)
-- **** 연습문제: 별 3개, 표준 (priqueue_elems)
-- 
--     Make an inductive definition, similar to [tree_elems], to relate
--   a priority queue  "l"  to a list of all its elements.
-- [tree_elems]처럼 귀납적으로 관계를 정의해 우선순위 큐 l을 그 원소 전체를 담은 리스트에
-- 대응시켜라.
-- 
--   As you can see in the definition of [tree_elems],  a [tree] relates to
--   _any_ permutation of its keys, not just a single permutation.
--   You should make your [priqueue_elems] relation behave similarly,
--   using (basically) the same technique as in [tree_elems].
-- [tree_elems]의 정의에서 [tree]는 키를 특정 순서로 나열한 리스트 하나뿐 아니라 키의 모든 순열과
-- 관계를 맺는다. [priqueue_elems]에서도 같은 방식으로 모든 순열을 허용하라.
-- *)
-- 
-- Inductive priqueue_elems: list tree -> list key -> Prop :=
--              (* FILL IN HERE *)
-- .
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_priqueue_elems : option (nat*string) := None.
-- (** [] *)
-- 
-- Definition Abs (p: priqueue) (al: list key) := priqueue_elems p al.
-- 

def PriqueueElems : Priqueue → List Nat → Prop := by sorry
abbrev Abs := PriqueueElems

-- (* ================================================================= *)
-- (** ** Sanity Checks on the Abstraction Relation *)
-- ** 추상화 관계의 기본 성질 확인하기
-- 
-- (** **** Exercise: 2 stars, standard (tree_elems_ext)
-- **** 연습문제: 별 2개, 표준 (tree_elems_ext)
-- 
--     Extensionality theorem for the tree_elems relation *)
-- tree_elems 관계의 외연성 정리
-- 
-- Theorem tree_elems_ext: forall t e1 e2,
--   Permutation e1 e2 -> tree_elems t e1 -> tree_elems t e2.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (tree_perm) *)
-- **** 연습문제: 별 2개, 표준 (tree_perm)
-- Theorem tree_perm: forall t e1 e2,
--   tree_elems t e1 -> tree_elems t e2 -> Permutation e1 e2.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (priqueue_elems_ext)
-- **** 연습문제: 별 2개, 표준 (priqueue_elems_ext)
-- 
--     To prove [priqueue_elems_ext], you should almost be able to cut-and-paste the
--    proof of [tree_elems_ext], with just a few edits.  *)
-- [tree_elems_ext]의 증명을 거의 그대로 옮겨 몇 군데만 바꾸면 [priqueue_elems_ext]도 증명할 수
-- 있다.
-- 
-- Theorem priqueue_elems_ext: forall q e1 e2,
--   Permutation e1 e2 -> priqueue_elems q e1 -> priqueue_elems q e2.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (abs_perm) *)
-- **** 연습문제: 별 2개, 표준 (abs_perm)
-- Theorem abs_perm: forall p al bl,
--    priq p -> Abs p al -> Abs p bl -> Permutation al bl.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (can_relate) *)
-- **** 연습문제: 별 2개, 표준 (can_relate)
-- Lemma tree_can_relate: forall t, exists al, tree_elems t al.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 
-- Theorem can_relate:  forall p, priq p -> exists al, Abs p al.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Various Functions Preserve the Abstraction Relation *)
-- ** 각 함수가 추상화 관계를 보존함을 보이기
-- (** **** Exercise: 1 star, standard (empty_relate) *)
-- **** 연습문제: 별 1개, 표준 (empty_relate)
-- Theorem empty_relate:  Abs empty nil.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (smash_elems)
-- **** 연습문제: 별 3개, 표준 (smash_elems)

theorem tree_elems_ext (t : Tree) (a b : List Nat) :
    a.Perm b → TreeElems t a → TreeElems t b := by sorry
theorem tree_perm (t : Tree) (a b : List Nat) :
    TreeElems t a → TreeElems t b → a.Perm b := by sorry
theorem priqueue_elems_ext (q : Priqueue) (a b : List Nat) :
    a.Perm b → PriqueueElems q a → PriqueueElems q b := by sorry
theorem abs_perm (p : Priqueue) (a b : List Nat) :
    priq p → Abs p a → Abs p b → a.Perm b := by sorry
theorem tree_can_relate (t : Tree) : ∃ a, TreeElems t a := by sorry
theorem can_relate (p : Priqueue) : priq p → ∃ a, Abs p a := by sorry
theorem empty_relate : Abs empty [] := by sorry

-- 
--      Warning:  This proof is rather long. *)
-- 이 증명은 꽤 길다.
-- 
-- Theorem smash_elems: forall n t u bt bu,
--                      pow2heap n t -> pow2heap n u ->
--                      tree_elems t bt -> tree_elems u bu ->
--                      tree_elems (smash t u) (bt ++ bu).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Optional Exercises *)
-- ** 선택 연습문제
-- 
-- (**  Some of these proofs are quite long, but they're not especially tricky. *)
-- 몇몇 증명은 꽤 길지만 특별히 까다롭지는 않다.
-- 
-- (** **** Exercise: 4 stars, standard, optional (carry_elems) *)
-- **** 연습문제: 별 4개, 표준, 선택 (carry_elems)
-- Theorem carry_elems:
--       forall n q,  priq' n q ->
--       forall t, (t=Leaf \/ pow2heap n t) ->
--       forall eq et, priqueue_elems q eq ->
--                           tree_elems t et ->
--                           priqueue_elems (carry q t) (eq++et).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (insert_elems) *)
-- **** 연습문제: 별 2개, 표준, 선택 (insert_elems)
-- Theorem insert_relate:
--         forall p al k, priq p -> Abs p al -> Abs (insert k p) (k::al).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 

theorem smash_elems (n : Nat) (t u : Tree) (a b : List Nat) :
    pow2heap n t → pow2heap n u → TreeElems t a → TreeElems u b →
    TreeElems (smash t u) (a ++ b) := by sorry
theorem carry_elems (n : Nat) (q : Priqueue) (t : Tree) (a b : List Nat) :
    priq' n q → (t = .leaf ∨ pow2heap n t) → Abs q a → TreeElems t b →
    Abs (carry q t) (a ++ b) := by sorry
theorem insert_relate (q : Priqueue) (a : List Nat) (k : Nat) :
    priq q → Abs q a → Abs (insert k q) (k :: a) := by sorry

-- (** **** Exercise: 4 stars, standard, optional (join_elems) *)
-- **** 연습문제: 별 4개, 표준, 선택 (join_elems)
-- Theorem join_elems:
--                 forall p q c n,
--                       priq' n p ->
--                       priq' n q ->
--                       (c=Leaf \/ pow2heap n c) ->
--                   forall pe qe ce,
--                              priqueue_elems p pe ->
--                              priqueue_elems q qe ->
--                              tree_elems c ce ->
--                               priqueue_elems (join p q c) (ce++pe++qe).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (merge_relate) *)
-- **** 연습문제: 별 2개, 표준, 선택 (merge_relate)
-- Theorem merge_relate:
--     forall p q pl ql al,
--        priq p -> priq q ->
--        Abs p pl -> Abs q ql -> Abs (merge p q) al ->
--        Permutation al (pl++ql).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 5 stars, standard, optional (delete_max_None_relate) *)
-- **** 연습문제: 별 5개, 표준, 선택 (delete_max_None_relate)
-- Theorem delete_max_None_relate:
--         forall p, priq p -> (Abs p nil <-> delete_max p = None).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 5 stars, standard, optional (delete_max_Some_relate) *)
-- **** 연습문제: 별 5개, 표준, 선택 (delete_max_Some_relate)
-- Theorem delete_max_Some_relate:
--   forall (p q: priqueue) k (pl ql: list key), priq p ->
--    Abs p pl ->
--    delete_max p = Some (k,q) ->
--    Abs q ql ->
--    Permutation pl (k::ql) /\ Forall (ge k) ql.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** With the following line, we're done!  We have demonstrated that
--   Binomial Queues are a correct implementation of mergeable
-- 다음 한 줄이면 끝이다. 이항 큐가 병합 가능한 우선순위 큐를 올바르게 구현한다는 사실을 보였다.

theorem join_elems (p q : Priqueue) (c : Tree) (n : Nat) (pe qe ce : List Nat) :
    priq' n p → priq' n q → (c = .leaf ∨ pow2heap n c) →
    Abs p pe → Abs q qe → TreeElems c ce → Abs (join p q c) (ce ++ pe ++ qe) := by sorry
theorem merge_relate (p q : Priqueue) (pl ql al : List Nat) :
    priq p → priq q → Abs p pl → Abs q ql → Abs (merge p q) al → al.Perm (pl ++ ql) := by sorry
theorem delete_max_None_relate (p : Priqueue) : priq p → (Abs p [] ↔ delete_max p = none) := by sorry
theorem delete_max_Some_relate (p q : Priqueue) (k : Nat) (pl ql : List Nat) :
    priq p → Abs p pl → delete_max p = some (k,q) → Abs q ql →
    pl.Perm (k :: ql) ∧ ∀ x ∈ ql, x ≤ k := by sorry

--   priority queues.  That is, we have exhibited a [Module BinomQueue]
--   that satisfies the [Module Type PRIQUEUE]. *)
-- 구체적으로는 [Module Type PRIQUEUE]를 만족하는 [Module BinomQueue]를 구성했다.
-- 
-- End BinomQueue.
-- 
-- (* ################################################################# *)
-- (** * Measurement. *)
-- 
-- (** **** Exercise: 5 stars, standard, optional (binom_measurement)
-- **** 연습문제: 별 5개, 표준, 선택 (binom_measurement)
-- 
--     Adapt the program (but not necessarily the proof) to use Ocaml integers
--   as keys, in the style shown in [Extract].   Write an ML program to
--   exercise it with random inputs.  Compare the runtime to the implementation
--   from [Priqueue], also adapted for Ocaml integers.
-- [Extract]에서 본 방식으로 프로그램을 수정해 OCaml 정수를 키로 사용하라. 증명까지 바꿀 필요는
-- 없다. 무작위 입력으로 큐를 실행하는 ML 프로그램을 작성하고, [Priqueue]의 구현도 OCaml 정수를
-- 사용하도록 바꾼 뒤 실행 시간을 비교하라.
-- *)
-- (** [] *)
-- 
-- (* 2026-08-24 09:43 *)

def binomQueue : VFA.Priqueue.QueueSpec Priqueue where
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

end VFA.Binom
