import Std

namespace VFA.Redblack

-- (** * Redblack: Red-Black Trees *)
-- * Redblack: 레드블랙 트리
-- 
-- (** Red-black trees are a kind of _balanced_ binary search tree (BST).
--     Keeping the tree balanced ensures that the worst-case running
--     time of operations is logarithmic rather than linear. *)
-- 레드블랙 트리는 균형 이진 탐색 트리(BST)의 일종이다. 트리의 균형을 유지하면 최악의 경우에도 연산
-- 시간이 선형이 아니라 로그 규모로 늘어난다.
-- 
-- (** This chapter uses Okasaki's algorithms for red-black trees.
--     If you don't recall those or haven't seem them in a while, read one
--     of the following:
-- 이 장에서는 오카사키의 레드블랙 트리 알고리즘을 사용한다. 잘 기억나지 않거나 본 지 오래되었다면
-- 다음 자료 중 하나를 읽어 보라.
-- 
--     - Red-Black Trees in a Functional Setting, by Chris Okasaki.
--       _Journal of Functional Programming_, 9(4):471-477, July 1999.
--       Available from {https://doi.org/10.1017/S0956796899003494}.
--       Archived at
-- - Chris Okasaki, “Red-Black Trees in a Functional Setting”, _Journal of Functional Programming_,
-- 9(4), 471–477쪽, 1999년 7월. {https://doi.org/10.1017/S0956796899003494}. 다음 위치에도 보관되어
-- 있다.
--       {https://web.archive.org/web/20070926220746/http://www.eecs.usma.edu/webs/people/okasaki/jfp99.ps}.
-- 
--     - _Purely Functional Data Structures_, by Chris Okasaki. Section
--       3.3.  Cambridge University Press, 1998.
-- - Chris Okasaki, _Purely Functional Data Structures_, 3.3절. Cambridge University Press, 1998.
-- 
--     You can also consult Wikipedia or other standard textbooks, though
--     they are likely to use different, imperative implementations. *)
-- 위키백과나 다른 교과서도 참고할 수 있다. 다만 대개 여기서 쓰는 것과 다른 명령형 구현을 설명한다.
-- 
-- (** This chapter is based on the Coq standard library module
--     [MSetRBT], which can be found at
--     [https://coq.inria.fr/distrib/current/stdlib/Coq.MSets.MSetRBT.html].
--     The design decisions for that module are described in the
--     following paper:
-- 이 장은 Coq 표준 라이브러리 모듈 [MSetRBT]를 바탕으로 한다. 구현은
-- [https://coq.inria.fr/distrib/current/stdlib/Coq.MSets.MSetRBT.html]에서 볼 수 있고, 설계상의
-- 선택은 다음 논문에 설명되어 있다.
-- 
--     - Efficient Verified Red-Black Trees, by Andrew W. Appel,
--       September 2011.  Available from
-- - Andrew W. Appel, _Efficient Verified Red-Black Trees_, 2011년 9월. 다음 위치에서 읽을 수 있다.
--       {http://www.cs.princeton.edu/~appel/papers/redblack.pdf}.  *)
-- 
-- Set Warnings "-undo-batch-mode".
-- From Stdlib Require Import String.
-- From Stdlib Require Import FunctionalExtensionality.
-- From Stdlib Require Import ZArith.
-- From VFA Require Import Perm.
-- From VFA Require Import Extract.
-- Open Scope Z_scope.
-- 
-- (* ################################################################# *)
-- (** * Implementation *)
-- * 구현
-- 
-- (** We use the [int] type axiomatized in [Extract] as the
--     key type. *)
-- 키 타입으로는 [Extract]에서 공리로 정의한 [int]를 사용한다.
-- Definition key := int.
-- 
-- Inductive color := Red | Black.
-- 
-- Inductive tree (V : Type) : Type :=
-- | E : tree V
-- | T : color -> tree V -> key -> V -> tree V -> tree V.
-- 
-- Arguments E {V}.
-- Arguments T {V}.
-- 
-- Definition empty_tree (V : Type) : tree V :=
--   E.

inductive Color | red | black deriving Repr, DecidableEq
inductive Tree (α : Type) where
  | empty
  | node (color : Color) (left : Tree α) (key : Int) (value : α) (right : Tree α)
  deriving Repr

def empty_tree : Tree α := .empty

-- 
-- (** The [lookup] implementation for red-black trees is exactly
--     the same as the [lookup] for BSTs, except that the [T] constructor
--     carries a [color] component that is ignored. *)
-- 레드블랙 트리의 [lookup]은 일반 BST의 [lookup]과 같다. 다만 [T] 생성자에 [color] 필드가 하나 더
-- 있고, 조회할 때는 이 필드를 무시한다.
-- 
-- Fixpoint lookup {V : Type} (d : V) (x: key) (t : tree V) : V :=
--   match t with
--   | E => d
--   | T _ tl k v tr => if ltb x k then lookup d x tl
--                     else if ltb k x then lookup d x tr
--                          else v
--   end.
-- 

def lookup (d : α) (x : Int) : Tree α → α
  | .empty => d
  | .node _ l k v r => if x < k then lookup d x l else if k < x then lookup d x r else v

-- (** We won't explain the [insert] algorithm here; read Okasaki's
--     work if you want to understand it.  In fact, you'll need very
--     little understanding of it to follow along with the verification
--     below. It uses [balance] and [ins] as helpers:
-- 여기서는 [insert] 알고리즘 자체를 설명하지 않는다. 알고리즘이 궁금하다면 오카사키의 글을 읽어
-- 보자. 아래 검증은 알고리즘을 자세히 몰라도 따라갈 수 있다. [insert]는 [balance]와 [ins]를 보조
-- 함수로 쓴다.
-- 
--     - [ins] recurses down the tree to find where to insert, and is
--       mostly the same as the BST [insert] algorithm.
-- - [ins]는 트리를 재귀적으로 내려가며 삽입 위치를 찾는다. 일반 BST의 [insert]와 거의 같다.
-- 
--     - [balance] takes care of rebalancing the tree on the way back
--       up. *)
-- - [balance]는 재귀 호출이 끝나 트리를 거슬러 올라올 때 균형을 되잡는다.
-- 
-- Definition balance
--            {V : Type} (c : color) (t1 : tree V) (k : key) (vk : V)
--            (t2 : tree V) : tree V :=
--   match c with
--   | Red => T Red t1 k vk t2
--   | _ => match t1 with
--         | T Red (T Red a x vx b) y vy c =>
--             T Red (T Black a x vx b) y vy (T Black c k vk t2)
--         | T Red a x vx (T Red b y vy c) =>
--             T Red (T Black a x vx b) y vy (T Black c k vk t2)
--         | _ => match t2 with
--               | T Red (T Red b y vy c) z vz d =>
-- 	          T Red (T Black t1 k vk b) y vy (T Black c z vz d)
--               | T Red b y vy (T Red c z vz d)  =>
-- 	          T Red (T Black t1 k vk b) y vy (T Black c z vz d)
--               | _ => T Black t1 k vk t2
--               end
--         end
--   end.
-- 

def balance : Color → Tree α → Int → α → Tree α → Tree α
  | .black, .node .red (.node .red a x vx b) y vy c, z, vz, d
  | .black, .node .red a x vx (.node .red b y vy c), z, vz, d
  | .black, a, x, vx, .node .red (.node .red b y vy c) z vz d
  | .black, a, x, vx, .node .red b y vy (.node .red c z vz d) =>
    .node .red (.node .black a x vx b) y vy (.node .black c z vz d)
  | color, l, k, v, r => .node color l k v r

-- Fixpoint ins {V : Type} (x : key) (vx : V) (t : tree V) : tree V :=
--   match t with
--   | E => T Red E x vx E
--   | T c a y vy b => if ltb x y then balance c (ins x vx a) y vy b
--                    else if ltb y x then balance c a y vy (ins x vx b)
--                         else T c a x vx b
--   end.
-- 
-- Definition make_black {V : Type} (t : tree V) : tree V :=
--   match t with
--   | E => E
--   | T _ a x vx b => T Black a x vx b
--   end.
-- 
-- Definition insert {V : Type} (x : key) (vx : V) (t : tree V) :=
--   make_black (ins x vx t).
-- 
-- (** The [elements] implementation is the same as for BSTs,
-- [elements] 구현도 일반 BST와 같고,

def ins (x : Int) (v : α) : Tree α → Tree α
  | .empty => .node .red .empty x v .empty
  | .node c l y w r =>
    if x < y then balance c (ins x v l) y w r
    else if y < x then balance c l y w (ins x v r)
    else .node c l x v r

def make_black : Tree α → Tree α
  | .empty => .empty
  | .node _ l k v r => .node .black l k v r

def insert (k : Int) (v : α) (t : Tree α) := make_black (ins k v t)

--     except that it ignores colors. *)
-- 노드의 색은 무시한다.
-- 
-- Fixpoint elements_aux {V : Type} (t : tree V) (acc: list (key * V))
--   : list (key * V) :=
--   match t with
--   | E => acc
--   | T _ l k v r => elements_aux l ((k, v) :: elements_aux r acc)
--   end.
-- 
-- Definition elements {V : Type} (t : tree V) : list (key * V) :=
--   elements_aux t [].
-- 

def elements_aux : Tree α → List (Int × α) → List (Int × α)
  | .empty, acc => acc
  | .node _ l k v r, acc => elements_aux l ((k,v) :: elements_aux r acc)
def elements (t : Tree α) := elements_aux t []

-- (** Sedgewick has proposed _left-leaning red-black trees_, which
--     have a simpler [balance] function but a more complicated
--     representation invariant. He does this in order to make the proof
--     of correctness easier: there are fewer cases in the [balance]
--     function, and therefore fewer cases in the case-analysis of the
--     proof of correctness of [balance]. But as you will see, our proofs
--     about [balance] will have automated case analyses, so we don't
--     care how many cases there are! *)
-- Sedgewick은 왼쪽으로 기운 레드블랙 트리를 제안했다. 표현 불변식이 더 복잡해지는 대신 [balance]
-- 함수는 단순해진다. [balance]의 경우가 줄면 정확성 증명에서 나눠 보아야 할 경우도 줄기 때문이다.
-- 여기서는 [balance]의 경우 분석을 자동화할 예정이므로 경우가 많아도 괜찮다.
-- 
-- (* ################################################################# *)
-- (** * Case-Analysis Automation *)
-- * 경우 분석 자동화
-- 
-- (** Before verifying the correctness of our red-black tree
--     implementation, let's warm up by proving that the result of any
--     [insert] is a nonempty tree. *)
-- 레드블랙 트리 구현의 정확성을 본격적으로 검증하기 전에, [insert]의 결과가 항상 비어 있지 않은
-- 트리임을 증명하며 준비하자.
-- 
-- Lemma ins_not_E : forall (V : Type) (x : key) (vx : V) (t : tree V),
--     ins x vx t <> E.
-- Proof.
--   intros. destruct t; simpl.
--   discriminate.
-- 
--   (* Let's [destruct] on the topmost case, [ltb x k]. We can use
--      [destruct] instead of [bdestruct] because we don't need to know
--      whether [x < k] or [x >= k]. *)
-- 가장 바깥쪽 조건 [ltb x k]에 [destruct]를 적용하자. 이 증명에서는 [x < k]인지 [x >= k]인지에
-- 대한 증거가 필요하지 않으므로 [bdestruct] 대신 [destruct]로 충분하다.
-- 
--   destruct (ltb x k).
--   unfold balance.
-- 
--   (* A huge goal!  The proof of this goal begins by matching
--      against a color. *)
-- 목표가 몹시 길어졌다. 가장 먼저 나오는 패턴 매칭은 노드의 색을 검사한다.
-- 
--   destruct c.
--   discriminate.
-- 
--   (* Another [match], this time against a tree. *)
-- 다음 [match]는 트리의 형태를 검사한다.
-- 
--   destruct (ins x vx t1).
-- 
--   (* Another [match] against a tree. *)
-- 또 트리에 대한 [match]다.
-- 
--   destruct t2.
--   discriminate.
-- 
--   (* Yet another [match]. This pattern deserves automation.  The
--      following tactic applies [destruct] whenever the current goal is
--      a [match] against a color or a tree. *)
-- 다시 [match]가 나온다. 이제 이 반복을 자동화하자. 다음 전술은 현재 목표에서 색이나 트리를
-- 대상으로 [match]할 때마다 [destruct]를 적용한다.
-- 
--   match goal with
--   | |- match ?c with Red => _ | Black => _  end <> _ => destruct c
--   | |- match ?t with E => _ | T _ _ _ _ _ => _ end  <> _=> destruct t
--   end.
-- 
--   (* Let's apply that tactic repeatedly. *)
-- 이 전술을 반복해서 적용해 보자.
-- 
--   repeat
--     match goal with
--     | |- match ?c with Red => _ | Black => _  end <> _ => destruct c
--     | |- match ?t with E => _ | T _ _ _ _ _ => _ end  <> _=> destruct t
--     end.
-- 
--   (* Now we're down to a base case. *)
-- 이제 기저 사례에 도달했다.
-- 
--   discriminate.
-- 
--   (* And another base case. We could match against those, too. *)
-- 여기에도 기저 사례가 있다. 이런 경우도 패턴으로 처리할 수 있겠다.
-- 
--   match goal with
--   | |- T _ _ _ _ _ <> E => discriminate
--   end.
-- 
--   (* Let's restart the proof to incorporate this automation. *)
-- 지금 만든 자동화를 넣어 증명을 처음부터 다시 써 보자.
-- 
-- Abort.
-- 
-- Lemma ins_not_E : forall (V : Type) (x : key) (vx : V) (t : tree V),
--     ins x vx t <> E.
-- Proof.
--   intros. destruct t; simpl.
--   - discriminate.
--   - unfold balance.
--     repeat
--       match goal with
--       | |- (if ?x then _ else _) <> _ => destruct x
--       | |- match ?c with Red => _ | Black => _  end <> _=> destruct c
--       | |- match ?t with E => _ | T _ _ _ _ _ => _ end  <> _=> destruct t
--       | |- T _ _ _ _ _ <> E => discriminate
--       end.
-- Qed.
-- 
-- (** This automation of case analysis will be quite useful in the
--     rest of our development. *)
-- 이 경우 분석 자동화는 뒤의 증명에서도 유용하게 쓰인다.
-- 
-- (* ################################################################# *)
-- (** * The BST Invariant *)
-- * 이진 탐색 트리의 불변식
-- 
-- (** The BST invariant is mostly the same for red-black trees as
--     it was for ordinary BSTs as defined in [SearchTree].  We
--     adapt it by ignoring the color of each node, and changing from [nat]
--     keys to [int]. *)
-- 레드블랙 트리의 BST 불변식은 [SearchTree]에서 정의한 일반 이진 탐색 트리의 불변식과 거의 같다.
-- 각 노드의 색을 무시하고 키 타입을 [nat]에서 [int]로 바꾸면 된다.
-- 
-- (** [ForallT P t] holds if [P k v] holds for every [(k, v)] node
--     of tree [t]. *)
-- 트리 [t]의 모든 노드 [(k, v)]에서 [P k v]가 성립하면 [ForallT P t]가 성립한다.
-- 
-- Fixpoint ForallT {V : Type} (P: int -> V -> Prop) (t : tree V) : Prop :=
--   match t with
--   | E => True
--   | T c l k v r => P k v /\ ForallT P l /\ ForallT P r
--   end.
-- 
-- Inductive BST {V : Type} : tree V -> Prop :=
-- | ST_E : BST E
-- | ST_T : forall (c : color) (l : tree V) (k : key) (v : V) (r : tree V),
--     ForallT (fun k' _ => (Abs k') < (Abs k)) l ->
--     ForallT (fun k' _ => (Abs k') > (Abs k)) r ->
--     BST l ->
--     BST r ->
--     BST (T c l k v r).
-- 
-- Lemma empty_tree_BST : forall (V : Type), BST (@empty_tree V).
-- Proof.
--   unfold empty_tree. constructor.

private theorem balance_ne_empty (c : Color) (l : Tree α) (k : Int) (v : α) (r : Tree α) :
    balance c l k v r ≠ .empty := by
  unfold balance
  split <;> simp

theorem ins_not_E (x : Int) (v : α) (t : Tree α) : ins x v t ≠ .empty := by
  cases t with
  | empty => simp [ins]
  | node c l k w r =>
    simp only [ins]
    split
    · apply balance_ne_empty
    · split
      · apply balance_ne_empty
      · simp

def ForallT (p : Int → α → Prop) : Tree α → Prop
  | .empty => True
  | .node _ l k v r => p k v ∧ ForallT p l ∧ ForallT p r

inductive BST : Tree α → Prop where
  | empty : BST .empty
  | node {l r : Tree α} {k : Int} {v : α} {c : Color} :
    ForallT (fun i _ => i < k) l → ForallT (fun i _ => k < i) r →
    BST l → BST r → BST (.node c l k v r)

theorem empty_tree_BST : BST (empty_tree : Tree α) := .empty

-- Qed.
-- 
-- (** Let's show that [insert] preserves the BST invariant, that is: *)
-- [insert]가 BST 불변식을 보존한다는 것을 다음과 같이 표현할 수 있다.
-- 
-- Theorem insert_BST : forall (V : Type) (t : tree V) (v : V) (k : key),
--     BST t ->
--     BST (insert k v t).
-- Abort.
-- 
-- (** It will take quite a bit of work, but automation will help. *)
-- 증명에는 손이 좀 가지만 자동화의 도움을 받을 수 있다.
-- 
-- (** First, we show that if a non-empty tree would be a BST, then the
--     balanced version of it is also a BST: *)
-- 먼저 비어 있지 않은 트리가 BST라면 [balance]로 균형을 맞춘 결과도 BST임을 보이자.
-- 
-- Lemma balance_BST: forall (V : Type) (c : color) (l : tree V) (k : key)
--                      (v : V) (r : tree V),
--     ForallT (fun k' _ => (Abs k') < (Abs k)) l ->
--     ForallT (fun k' _ => (Abs k') > (Abs k)) r ->
--     BST l ->
--     BST r ->
--     BST (balance c l k v r).
-- Proof.
--   intros V c l k v r PL PR BL BR. unfold balance.
-- 
--   repeat
--     match goal with
--     | |- BST (match ?c with Red => _ | Black => _ end)  => destruct c
--     | |- BST (match ?t with E => _ | T _ _ _ _ _ => _ end)  => destruct t
--     end.
-- 
--   (* 58 cases remaining. *)
-- 58가지 경우가 남았다.
-- 
--   - constructor. assumption. assumption. assumption. assumption.
--   - constructor; auto.
--   - constructor; auto.
--   - (* Now the tree gets bigger, and the proof gets more complicated. *)
-- 트리가 커지면서 증명도 더 복잡해진다.
--     constructor; auto.
-- 
--     + simpl in *. repeat split.
--       (* The intro pattern [?] means to let Coq choose the name. *)
-- intro 패턴 [?]는 Coq가 이름을 정하도록 맡긴다는 뜻이다.
--       destruct PR as [? _]. lia.
-- 
--     + simpl in *. repeat split.
--       * inv BR. simpl in *. destruct H5 as [? _]. lia.
--       * inv BR. simpl in *. destruct H5 as [_ [? _]]. auto.
--       * inv BR. simpl in *. destruct H5 as [_ [_ ?]]. auto.
-- 
--     + constructor; auto.
-- 
--     + inv BR. inv H7. constructor; auto.
-- 
--   - constructor; auto.
-- 
--   - (* 53 cases remain. This could go on for a while... *)
-- 아직 53가지 경우가 남았다. 이대로라면 한참 걸리겠다.
-- 
-- Abort.
-- 
-- (** Let's use some of what we discovered above to automate.
--     Whenever we have a subgoal of the form
-- 앞에서 찾은 규칙으로 자동화해 보자. 하위 목표가 다음 형태이면
-- 
--     ForallT _ (T _ _ _ _ _)
-- 
--     we can split it.  Whenever we have a hypothesis of the form
-- 여러 목표로 나눌 수 있다. 다음 형태의 가정은
-- 
--     BST (T _ _ _ _ _)
-- 
--     we can invert it.  And with a hypothesis
-- 역전을 적용할 수 있다. 또 다음 형태의 가정은
-- 
--     ForallT _ (T _ _ _ _ _)
-- 
--     we can simplify then destruct it.  Actually, the simplification
--     is optional -- Coq will do the destruct without needing the
--     simplification.  Anything else seems able to be finished with
--     [constructor], [auto], and [lia].  Let's see how far that can
--     take us...  *)
-- 단순화한 뒤 분해하면 된다. 사실 Coq는 먼저 단순화하지 않아도 분해할 수 있다. 나머지는
-- [constructor], [auto], [lia]로 해결할 수 있을 듯하다. 어디까지 되는지 보자.
-- 
-- Lemma balance_BST: forall (V : Type) (c : color) (l : tree V) (k : key)
--                      (v : V) (r : tree V),
--     ForallT (fun k' _ => (Abs k') < (Abs k)) l ->
--     ForallT (fun k' _ => (Abs k') > (Abs k)) r ->
--     BST l ->
--     BST r ->
--     BST (balance c l k v r).
-- Proof.
--   intros. unfold balance.
-- 
--   repeat
--     match goal with
--     |  H: ForallT _ (T _ _ _ _ _) |- _ => destruct H as [? [? ?] ]
--     |  H: BST (T _ _ _ _ _) |- _ => inv H
--     |  |- BST (T _ _ _ _ _) => constructor
--     |  |- BST (match ?c with Red => _ | Black => _ end)  => destruct c
--     |  |- BST (match ?t with E => _ | T _ _ _ _ _ => _ end)  => destruct t
--     |  |- ForallT _ (T _ _ _ _ _) => repeat split
--     end;
--     auto; try lia.
-- 
-- (** 41 cases remain.  It's a little disappointing that we didn't clear
--     more of them.  Let's look at why are we stuck.
-- 41가지 경우가 남았다. 기대만큼 줄지 않았으니 무엇에 막혔는지 살펴보자.
-- 
--     All the remaining subgoals appear to be about proving an inequality
--     over all the nodes of a subtree.  For example, the first subgoal
--     follows from the hypotheses:
-- 남은 하위 목표는 모두 서브트리 전체의 노드에 어떤 부등식이 성립함을 보이는 문제로 보인다. 예를
-- 들어 첫 번째 목표는 다음 가정들에서 나온다.
-- 
--     ForallT (fun (k' : int) (_ : V) => Abs k' > Abs k0) r2
--     Abs k1 < Abs k0
-- 
--     The other goals look similar. *)
-- 나머지 목표도 비슷하다.
-- 
-- Abort.
-- 
-- (** To make progress, we can set up some helper lemmas. *)
-- 증명을 이어 가려면 보조정리를 몇 개 준비해 두자.
-- 
-- Lemma ForallT_imp : forall (V : Type) (P Q : int -> V -> Prop) t,
--     ForallT P t ->
--     (forall k v, P k v -> Q k v) ->
--     ForallT Q t.
-- Proof.
--   induction t; intros.
--   - auto.
--   - destruct H as [? [? ?]]. repeat split; auto.
-- Qed.

theorem ForallT_imp (p q : Int → α → Prop) (t : Tree α) (hp : ForallT p t)
    (h : ∀ k v, p k v → q k v) : ForallT q t := by
  induction t with
  | empty => trivial
  | node c l k v r ihl ihr => exact ⟨h k v hp.1, ihl hp.2.1, ihr hp.2.2⟩

-- 
-- Lemma ForallT_greater : forall (V : Type) (t : tree V) (k k0 : key),
--     ForallT (fun k' _ => Abs k' > Abs k) t  ->
--     Abs k > Abs k0 ->
--     ForallT (fun k' _ => Abs k' > Abs k0) t.
-- Proof.
--   intros. eapply ForallT_imp; eauto.
--   intros. simpl in H1. lia.
-- Qed.
-- 
-- Lemma ForallT_less : forall (V : Type) (t : tree V) (k k0 : key),
--     ForallT (fun k' _ => Abs k' < Abs k) t  ->
--     Abs k < Abs k0 ->
--     ForallT (fun k' _ => Abs k' < Abs k0) t.
-- Proof.
--   intros; eapply ForallT_imp; eauto.
--   intros. simpl in H1. lia.
-- Qed.
-- 

theorem ForallT_greater (t : Tree α) (k j : Int) (h : ForallT (fun i _ => k < i) t)
    (hj : j < k) : ForallT (fun i _ => j < i) t :=
  ForallT_imp _ _ t h (fun _ _ hi => Int.lt_trans hj hi)
theorem ForallT_less (t : Tree α) (k j : Int) (h : ForallT (fun i _ => i < k) t)
    (hj : k < j) : ForallT (fun i _ => i < j) t :=
  ForallT_imp _ _ t h (fun _ _ hi => Int.lt_trans hi hj)

-- (** Now we can return to automating the proof. *)
-- 이제 증명 자동화로 돌아갈 수 있다.
-- 
-- Lemma balance_BST: forall (V : Type) (c : color) (l : tree V) (k : key)
--                      (v : V) (r : tree V),
--     ForallT (fun k' _ => (Abs k') < (Abs k)) l ->
--     ForallT (fun k' _ => (Abs k') > (Abs k)) r ->
--     BST l ->
--     BST r ->
--     BST (balance c l k v r).
-- Proof.
--   intros. unfold balance.
-- 
--   repeat
--     match goal with
--     |  H: ForallT _ (T _ _ _ _ _) |- _ => destruct H as [? [? ?] ]
--     |  H: BST (T _ _ _ _ _) |- _ => inv H
--     |  |- BST (T _ _ _ _ _) => constructor
--     |  |- BST (match ?c with Red => _ | Black => _ end)  => destruct c
--     |  |- BST (match ?t with E => _ | T _ _ _ _ _ => _ end)  => destruct t
--     |  |- ForallT _ (T _ _ _ _ _) => repeat split
--     end;
--     auto; try lia.
-- 
--   (* [all: t] applies [t] to every subgoal. *)
-- [all: t]는 모든 하위 목표에 전술 [t]를 적용한다.
--   all: try eapply ForallT_greater; try eapply ForallT_less; eauto; try lia.
-- Qed.
-- 
/- 회전 뒤 달라진 경계 키는 ForallT_less와 ForallT_greater로 옮긴다. -/
private theorem bst_node_iff (c : Color) (l r : Tree α) (k : Int) (v : α) :
    BST (.node c l k v r) ↔
      ForallT (fun i _ => i < k) l ∧ ForallT (fun i _ => k < i) r ∧ BST l ∧ BST r := by
  constructor
  · intro h
    cases h with
    | node hl hr bl br => exact ⟨hl, hr, bl, br⟩
  · rintro ⟨hl,hr,bl,br⟩
    exact .node hl hr bl br

theorem balance_BST (c : Color) (l : Tree α) (k : Int) (v : α) (r : Tree α)
    (hl : ForallT (fun x _ => x < k) l) (hr : ForallT (fun x _ => k < x) r)
    (bl : BST l) (br : BST r) : BST (balance c l k v r) := by
  unfold balance
  split <;> revert hl hr bl br <;>
    simp only [bst_node_iff, ForallT, and_imp] <;> intros
  all_goals
    repeat' apply And.intro
    all_goals first
      | assumption
      | exact ForallT_less _ _ _ (by assumption) (by omega)
      | exact ForallT_greater _ _ _ (by assumption) (by omega)
      | omega

-- (** **** Exercise: 2 stars, standard (balanceP) *)
-- **** 연습문제: 별 2개, 표준 (balanceP)
-- 
-- (** Prove that [balance] preserves [ForallT P]. Use proof automation
--     with [match goal] and/or [all:].*)
-- [balance]가 [ForallT P]를 보존함을 증명하라. [match goal]이나 [all:]을 사용하거나 둘을 함께 써서
-- 증명을 자동화하라.
-- 
-- Lemma balanceP : forall (V : Type) (P : key -> V -> Prop) (c : color) (l r : tree V)
--                    (k : key) (v : V),
--     ForallT P l ->
--     ForallT P r ->
--     P k v ->
--     ForallT P (balance c l k v r).
-- Proof.
--   (* FILL IN HERE *) Admitted.

theorem balanceP (p : Int → α → Prop) (c : Color) (l r : Tree α) (k : Int) (v : α) :
    ForallT p l → ForallT p r → p k v → ForallT p (balance c l k v r) := by sorry

-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (insP) *)
-- **** 연습문제: 별 2개, 표준 (insP)
-- 
-- (** Prove that [ins] preserves [ForallT P]. Hint: proceed by induction on [t].
--     Use the previous lemma. There's no need for automated case analysis. *)
-- [ins]가 [ForallT P]를 보존함을 증명하라. 힌트: [t]에 대한 귀납법과 바로 앞의 보조정리를 써라.
-- 경우 분석을 자동화할 필요는 없다.
-- 
-- Lemma insP : forall (V : Type) (P : key -> V -> Prop) (t : tree V) (k : key) (v : V),
--     ForallT P t ->
--     P k v ->
--     ForallT P (ins k v t).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (ins_BST) *)
-- **** 연습문제: 별 3개, 표준 (ins_BST)
-- 
-- (** Prove that [ins] maintains [BST].  Proceed by induction on [t].
--     You don't need any automated case analysis. *)
-- [ins]가 [BST]를 보존함을 증명하라. [t]에 대한 귀납법으로 진행하면 된다. 이 문제에서도 경우 분석
-- 자동화는 필요 없다.
-- 
-- Lemma ins_BST : forall (V : Type) (t : tree V) (k : key) (v : V),
--     BST t ->
--     BST (ins k v t).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (insert_BST) *)
-- **** 연습문제: 별 2개, 표준 (insert_BST)
-- 
-- (** Prove the main theorem: [insert] preserves [BST]. You do
--     not need induction. *)
-- 핵심 정리인 “[insert]는 [BST]를 보존한다”를 증명하라. 귀납법은 필요 없다.
-- 
-- Theorem insert_BST : forall (V : Type) (t : tree V) (v : V) (k : key),
--     BST t ->
--     BST (insert k v t).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)

theorem insP (p : Int → α → Prop) (t : Tree α) (k : Int) (v : α) :
    ForallT p t → p k v → ForallT p (ins k v t) := by sorry
theorem ins_BST (t : Tree α) (k : Int) (v : α) : BST t → BST (ins k v t) := by sorry
theorem insert_BST (t : Tree α) (k : Int) (v : α) : BST t → BST (insert k v t) := by sorry

-- 
-- (* ################################################################# *)
-- (** * Verification *)
-- * 검증
-- 
-- (** We now verify that the equational specification of maps holds for
--     red-black trees:
-- 이제 레드블랙 트리가 맵의 등식 명세를 만족하는지 검증한다.
-- 
--         lookup d k empty_tree = d
--         lookup d k (insert k v t) = v
--         lookup d k' (insert k v t) = lookup d k' t       if k <> k'
-- 
--     The first equation is trivial to verify. *)
-- 첫 등식은 바로 증명할 수 있다.
-- 
-- Lemma lookup_empty : forall (V : Type) (d : V) (k : key),
--     lookup d k (@empty_tree V) = d.
-- Proof. auto. Qed.
-- 
-- (** The next two equations are more challenging because of [balance]. *)
-- 다음 두 등식은 [balance] 때문에 조금 더 까다롭다.
-- 
-- (** **** Exercise: 4 stars, standard (balance_lookup) *)
-- **** 연습문제: 별 4개, 표준 (balance_lookup)

theorem lookup_empty (d : α) (k : Int) : lookup d k empty_tree = d := rfl

-- 
-- (** Prove that [balance] preserves the result of [lookup] on non-empty
--     trees. Use the same proof technique as in [balance_BST]. *)
-- 비어 있지 않은 트리에 [balance]를 적용해도 [lookup] 결과가 같음을 증명하라. [balance_BST]와 같은
-- 증명 기법을 써라.
-- 
-- Lemma balance_lookup: forall (V : Type) (d : V) (c : color) (k k' : key) (v : V)
--                         (l r : tree V),
--     BST l ->
--     BST r ->
--     ForallT (fun k' _ => Abs k' < Abs k) l ->
--     ForallT (fun k' _ => Abs k' > Abs k) r ->
--     lookup d k' (balance c l k v r) =
--       if Abs k' <? Abs k
--       then lookup d k' l
--       else if Abs k' >? Abs k
--            then lookup d k' r
--            else v.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (lookup_ins_eq) *)
-- **** 연습문제: 별 3개, 표준 (lookup_ins_eq)
-- 
-- (** Verify the second equation, though for [ins] rather than [insert].
--     Proceed by induction on the evidence that [t] is a [BST].  Note
--     that precondition [BST t] will be essential in your proof, unlike
--     the ordinary BST's we saw in [SearchTree].
-- 먼저 [insert] 대신 [ins]에 대해 두 번째 등식을 검증하라. [t]가 [BST]라는 증거에 귀납법을
-- 적용하라. [SearchTree]의 일반 이진 탐색 트리와 달리 여기서는 [BST t]라는 사전 조건이 꼭
-- 필요하다.
-- 
--     Hint: no automation of case analysis is needed; rely on the lemmas
--     we've already proved above about [balance] and [ins]. *)
-- 힌트: 경우 분석을 자동화할 필요는 없다. 앞에서 [balance]와 [ins]에 대해 증명한 보조정리를
-- 이용하라.
-- 
-- Lemma lookup_ins_eq: forall (V : Type) (d : V) (t : tree V) (k : key) (v : V),
--     BST t ->
--     lookup d k (ins k v t) = v.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (lookup_ins_neq) *)
-- **** 연습문제: 별 3개, 표준 (lookup_ins_neq)
-- 
-- (** Verify the third equation, again for [ins] instead of [insert].
--     The same hints as for the second equation hold. *)
-- 세 번째 등식도 [insert] 대신 [ins]에 대해 검증하라. 두 번째 등식에 대한 힌트가 여기에도
-- 적용된다.
-- 
-- Theorem lookup_ins_neq: forall (V : Type) (d : V) (t : tree V) (k k' : key)
--                           (v : V),
--     BST t ->
--     k <> k' ->
--     lookup d k' (ins k v t) = lookup d k' t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** Finish verifying the second and third equations. The proofs are
--     almost identical to each other. No induction is needed. *)
-- 이제 [insert]에 대해 두 번째와 세 번째 등식의 검증을 마쳐라. 두 증명은 거의 같고 귀납법은 필요
-- 없다.
-- 
-- (** **** Exercise: 2 stars, standard (lookup_insert) *)
-- **** 연습문제: 별 2개, 표준 (lookup_insert)
-- 
-- Theorem lookup_insert_eq : forall (V : Type) (d : V) (t : tree V) (k : key)
--                              (v : V),
--     BST t ->
--     lookup d k (insert k v t) = v.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- Theorem lookup_insert_neq: forall (V : Type) (d : V) (t : tree V) (k k' : key)
--                              (v : V),
--     BST t ->
--     k <> k' ->
--     lookup d k' (insert k v t) = lookup d k' t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 

theorem balance_lookup (d : α) (c : Color) (k j : Int) (v : α) (l r : Tree α) :
    BST l → BST r → ForallT (fun x _ => x < k) l → ForallT (fun x _ => k < x) r →
    lookup d j (balance c l k v r) =
      (if j < k then lookup d j l else if k < j then lookup d j r else v) := by sorry
theorem lookup_ins_eq (d : α) (t : Tree α) (k : Int) (v : α) :
    BST t → lookup d k (ins k v t) = v := by sorry
theorem lookup_ins_neq (d : α) (t : Tree α) (k j : Int) (v : α) :
    BST t → k ≠ j → lookup d j (ins k v t) = lookup d j t := by sorry
theorem lookup_insert_eq (d : α) (t : Tree α) (k : Int) (v : α) :
    BST t → lookup d k (insert k v t) = v := by sorry
theorem lookup_insert_neq (d : α) (t : Tree α) (k j : Int) (v : α) :
    BST t → k ≠ j → lookup d j (insert k v t) = lookup d j t := by sorry

-- (** [] *)
-- 
-- (** That concludes the verification of the map equations for red-black
--     trees.  We have proved these main theorems: *)
-- 이로써 레드블랙 트리가 맵의 등식 명세를 만족한다는 검증이 끝났다. 증명한 핵심 정리는 다음과
-- 같다.
-- 
-- Check empty_tree_BST :
--   forall (V : Type),
--     BST (@empty_tree V).
-- 
-- Check insert_BST :
--   forall (V : Type) (t : tree V) (v : V) (k : key),
--     BST t -> BST (insert k v t).
-- 
-- Check lookup_empty :
--   forall (V : Type) (d : V) (k : key),
--     lookup d k (@empty_tree V) = d.
-- 
-- Check lookup_insert_eq :
--   forall (V : Type) (d : V) (t : tree V) (k : key) (v : V),
--     BST t -> lookup d k (insert k v t) = v.
-- 
-- Check lookup_insert_neq :
--   forall (V : Type) (d : V) (t : tree V) (k k' : key) (v : V),
--     BST t ->
--     k <> k' ->
--     lookup d k' (insert k v t) = lookup d k' t.
-- 
-- (** We could now proceed to reprove all the facts about [elements]
--     that we developed in [SearchTree].  But since [elements] does
--     not not pay attention to colors, and does not rebalance the tree,
--     these proofs should be a simple copy-paste from that chapter, with
--     only minor edits.  This would be an uninteresting exercise, so we
--     don't pursue it here. *)
-- 이어서 [SearchTree]에서 [elements]에 대해 증명한 성질들을 다시 증명할 수도 있다. 하지만
-- [elements]는 색을 보지도 않고 트리의 균형을 조정하지도 않으므로, 앞 장의 증명을 가져와 조금만
-- 수정하면 된다. 여기서는 이 반복 작업을 생략한다.
-- 
-- (* ################################################################# *)
-- (** * Efficiency *)
-- * 효율
-- 
-- (** Red-black trees are more efficient than ordinary search
--     trees, because red-black trees stay balanced.  The [insert]
--     operation ensures that these _red-black invariants_ hold: *)
-- 레드블랙 트리는 균형을 유지하므로 일반 탐색 트리보다 효율적이다. [insert]는 다음 두 레드블랙
-- 불변식이 성립하도록 한다.
-- 
-- (** - Local Invariant: No red node has a red child.
-- - 지역 불변식: 빨간 노드의 자식은 빨간색일 수 없다.
-- 
--     - Global Invariant: Every path from the root to a leaf has the
--       same number of black nodes. *)
-- - 전역 불변식: 루트에서 잎까지 어떤 경로로 내려가도 검은 노드의 개수는 같다.
-- 
-- (** Together these invariants guarantee that no leaf is more
--     than twice as deep as another leaf, a property that we will here
--     call _approximately balanced_.  The maximum depth of a node is
--     therefore [2 log N], so the running-time of [insert] and [lookup]
--     is [O(log N)], where [N] is the number of nodes in the tree.
-- 두 불변식이 성립하면 가장 깊은 잎의 깊이가 다른 잎 깊이의 두 배를 넘지 않는다. 여기서는 이를
-- 근사적으로 균형을 이루었다고 부른다. 노드 수가 [N]일 때 최대 깊이는 [2 log N]으로 제한되므로
-- [insert]와 [lookup]의 실행 시간은 [O(log N)]이다.
-- 
--     Coq does not have a formal time--cost model for its execution, so
--     we cannot verify that logarithmic running time in Coq.  But we can
--     prove that the trees are approximately balanced. *)
-- Coq에는 실행 시간 비용을 나타내는 정형 모델이 없으므로 위 로그 실행 시간 자체를 Coq에서 검증할
-- 수는 없다. 대신 트리가 근사적으로 균형을 이룬다는 성질은 증명할 수 있다.
-- 
-- (** These ensure that the tree remains approximately balanced. *)
-- 이 성질들 덕분에 트리는 근사적인 균형을 유지한다.
-- 
-- (** Relation [RB], below, formalizes the red-black
--     invariants. Proposition [RB t c n] holds when [t] satisfies the
--     red-black invariants, assuming that [c] is the color of [t]'s
--     parent, and [n] is the black height that [t] is supposed to have.
-- 다음 관계 [RB]는 레드블랙 불변식을 형식화한다. [RB t c n]은 [t]의 부모 색을 [c]라고 할 때 [t]가
-- 레드블랙 불변식을 만족하고 검은 높이가 [n]이라는 뜻이다.
-- 
--     If [t] happens to have no parent (i.e., it is the entire tree),
--     then it will be colored black by [insert], so it won't actually
--     matter what color its (non-existent) parent might purportedly
--     have: whether red or black, it can't violate the local invariant.
-- [t]가 트리 전체여서 부모가 없으면 [insert]가 루트를 검은색으로 칠한다. 따라서 존재하지 않는
-- 부모의 색을 무엇으로 가정해도 된다. 빨간색이든 검은색이든 지역 불변식을 위반할 수 없다.
-- 
--     If [t] is a leaf, then it likewise won't matter what its parent
--     color is, and its black height must be zero. *)
-- [t]가 잎일 때도 부모의 색은 상관없으며 검은 높이는 0이어야 한다.
-- 
-- Inductive RB {V : Type} : tree V -> color -> nat -> Prop :=
-- | RB_leaf: forall (c : color), RB E c 0
-- | RB_r: forall (l r : tree V) (k : key) (v : V) (n : nat),
--     RB l Red n ->
--     RB r Red n ->
--     RB (T Red l k v r) Black n
-- | RB_b: forall (c : color) (l r : tree V) (k : key) (v : V) (n : nat),
--     RB l Black n ->
--     RB r Black n ->
--     RB (T Black l k v r) c (S n).
-- 
-- (** **** Exercise: 1 star, standard (RB_blacken_parent) *)
-- **** 연습문제: 별 1개, 표준 (RB_blacken_parent)
-- 
-- (** Prove that blackening a parent would preserve the red-black
--     invariants. *)
-- 부모를 검은색으로 바꿔도 레드블랙 불변식이 유지됨을 증명하라.

inductive RB : Tree α → Color → Nat → Prop where
  | empty (parent : Color) : RB .empty parent 0
  | red {l r : Tree α} {k : Int} {v : α} {n : Nat} :
    RB l .red n → RB r .red n → RB (.node .red l k v r) .black n
  | black {l r : Tree α} {k : Int} {v : α} {n : Nat} (parent : Color) :
    RB l .black n → RB r .black n → RB (.node .black l k v r) parent (n+1)

-- 
-- Lemma RB_blacken_parent : forall (V : Type) (t : tree V) (n : nat),
--     RB t Red n -> RB t Black n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** Relation [NearlyRB] expresses, "the tree is a red-black tree,
--     except that it's nonempty and it is permitted to have two
--     consecutive red nodes at the root only."  *)
-- [NearlyRB]는 비어 있지 않고, 루트에서만 빨간 노드 두 개가 연달아 나올 수 있다는 예외를 제외하면
-- 레드블랙 트리라는 뜻이다.
-- 
-- Inductive NearlyRB {V : Type} : tree V -> nat -> Prop :=
-- | NearlyRB_r : forall (l r : tree V) (k : key) (v : V) (n : nat),
--     RB l Black n ->
--     RB r Black n ->
--     NearlyRB (T Red l k v r) n
-- | NearlyRB_b : forall (l r : tree V) (k : key) (v : V) (n : nat),
--     RB l Black n ->
--     RB r Black n ->
--     NearlyRB (T Black l k v r) (S n).
-- 

theorem RB_blacken_parent (t : Tree α) (n : Nat) : RB t .red n → RB t .black n := by sorry

inductive NearlyRB : Tree α → Nat → Prop where
  | red {l r : Tree α} {k : Int} {v : α} {n : Nat} :
    RB l .black n → RB r .black n → NearlyRB (.node .red l k v r) n
  | black {l r : Tree α} {k : Int} {v : α} {n : Nat} :
    RB l .black n → RB r .black n → NearlyRB (.node .black l k v r) (n+1)

-- (** **** Exercise: 4 stars, standard (ins_RB) *)
-- **** 연습문제: 별 4개, 표준 (ins_RB)
-- 
-- (** Prove that [ins] creates a tree that is either red-black or nearly
--     so, depending on what the parent's color was.
-- [ins]의 결과가 부모의 색에 따라 레드블랙 트리이거나 [NearlyRB]를 만족함을 증명하라.
-- 
--     The proof is already completed for you, except for the tactic
--     [prove_RB]. Replace the provided [admit] with your own proof
--     automation. Use a technique similar to [ins_not_E] and
--     [balance_lookup] -- that is, write a [repeat match goal] that
--     finds opportunities to use tactics such as [bdestruct],
--     [destruct], [inv], and [constructor]; as well as previously proved
--     lemmas and [auto]. *)
-- [prove_RB] 전술을 제외한 증명은 이미 작성되어 있다. [admit] 자리에 직접 자동화 전술을 넣어라.
-- [ins_not_E]와 [balance_lookup]에서처럼 [repeat match goal]을 작성해 [bdestruct], [destruct],
-- [inv], [constructor]를 적용할 곳을 찾고, 앞서 증명한 보조정리와 [auto]도 활용하라.
-- 
-- Ltac prove_RB := admit.
-- 
-- Lemma ins_RB : forall (V : Type) (k : key) (v : V) (t : tree V) (n : nat),
--     (RB t Black n -> NearlyRB (ins k v t) n) /\
--       (RB t Red n -> RB (ins k v t) Black n).
-- Proof.
--   induction t; split; intros; inv H; repeat constructor; simpl.
--   - (* Instantiate the inductive hypotheses. *)
-- 귀납 가정에 필요한 인자를 넣는다.
--     specialize (IHt1 n). specialize (IHt2 n).
--     (* Derive what propositional facts we can from the hypotheses. *)
-- 가정들에서 끌어낼 수 있는 명제 논리적 사실을 구한다.
--     intuition.
--     (* Get rid of some extraneous hypotheses. *)
-- 불필요한 가정을 정리한다.
--     clear H H1.
--     (* Finish with automation. *)
-- 자동화로 증명을 마친다.
--     prove_RB.
-- 
--   - specialize (IHt1 n0). specialize (IHt2 n0). intuition.
--     clear H0 H2.
--     prove_RB.
-- 
--   - specialize (IHt1 n0). specialize (IHt2 n0). intuition.
--     clear H0 H2.
--     prove_RB.
-- 
--     (* There's nothing more you need to fill in here. Just don't
--        forget to change the [Admitted.] to [Qed.] when you have
--        finished developing [prove_RB]. *)
-- 더 채울 부분은 없다. 다만 [prove_RB]를 완성하면 [Admitted.]를 [Qed.]로 바꾸는 것을 잊지 마라.
--     (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** Therefore, [ins] produces a red-black tree when given one as input
--     -- though the parent color changes. *)
-- 따라서 [ins]는 입력이 레드블랙 트리이면 레드블랙 트리를 돌려준다. 단, 부모의 색에 대한 가정은
-- 바뀐다.
-- Corollary ins_red : forall (V : Type) (t : tree V) (k : key) (v : V) (n : nat),
--     RB t Red n -> RB (ins k v t) Black n.
-- Proof.
--   intros. apply ins_RB. assumption.
-- Qed.
-- 
-- (** **** Exercise: 1 star, standard (RB_blacken_root) *)
-- **** 연습문제: 별 1개, 표준 (RB_blacken_root)

theorem ins_RB (k : Int) (v : α) (t : Tree α) (n : Nat) :
    (RB t .black n → NearlyRB (ins k v t) n) ∧ (RB t .red n → RB (ins k v t) .black n) := by sorry
theorem ins_red (k : Int) (v : α) (t : Tree α) (n : Nat) :
    RB t .red n → RB (ins k v t) .black n := (ins_RB k v t n).2

-- 
-- (** Prove that blackening a subtree root (whose hypothetical parent is
--     black) would preserve the red-black invariants, though the black
--     height of the subtree might change (and the color of the parent
--     would need to become red). *)
-- 부모가 검은색이라고 가정한 서브트리의 루트를 검은색으로 바꿔도 레드블랙 불변식이 유지됨을
-- 증명하라. 이때 서브트리의 검은 높이는 달라질 수 있고 부모의 색은 빨간색으로 가정해야 한다.
-- 
-- Lemma RB_blacken_root : forall (V : Type) (t : tree V) (n : nat),
--     RB t Black n ->
--     exists (n' : nat), RB (make_black t) Red n'.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (insert_RB) *)
-- **** 연습문제: 별 1개, 표준 (insert_RB)
-- 
-- (** Prove that [insert] produces a red-black tree when given one as
--     input.  This can be done entirely with lemmas already proved. *)
-- 레드블랙 트리를 [insert]에 넣으면 다시 레드블랙 트리가 나옴을 증명하라. 이미 증명한
-- 보조정리만으로 충분하다.
-- 
-- Lemma insert_RB : forall (V : Type) (t : tree V) (k : key) (v : V) (n : nat),
--     RB t Red n ->
--     exists (n' : nat), RB (insert k v t) Red n'.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 

theorem RB_blacken_root (t : Tree α) (n : Nat) :
    RB t .black n → ∃ n', RB (make_black t) .red n' := by sorry
theorem insert_RB (t : Tree α) (k : Int) (v : α) (n : Nat) :
    RB t .red n → ∃ n', RB (insert k v t) .red n' := by sorry

-- (** **** Exercise: 4 stars, advanced (redblack_bound) *)
-- **** 연습문제: 별 4개, 심화 (redblack_bound)
-- 
-- (** To confirm that red-black trees are approximately balanced, define
--     functions to compute the height (i.e., maximum depth) and minimum
--     depth of a red-black tree, and prove that the height is bounded by
--     twice the minimum depth, plus 1.  Hints:
-- 레드블랙 트리가 근사적으로 균형을 이룸을 확인해 보자. 트리의 높이(최대 깊이)와 최소 깊이를
-- 구하는 함수를 정의하고, 높이가 최소 깊이의 두 배에 1을 더한 값 이하임을 증명하라. 다음 힌트를
-- 참고하라.
-- 
--     - The standard library has [min] and [max] functions for [nat].
-- - 표준 라이브러리는 [nat]에 대해 [min]과 [max]를 제공한다.
-- 
--     - Note that [RB] does not require the root to be [Black].
-- - [RB]는 루트가 [Black]이어야 한다고 요구하지 않는다.
-- 
--     - Prove two auxiliary lemmas, one about an upper bound on the
--       number of black nodes in a path, and another about a lower
--       bound. Combine those lemmas to prove the main theorem.
-- - 경로에 있는 검은 노드 수의 상한과 하한에 관한 보조정리를 하나씩 증명한 뒤 두 정리를 결합해 본
-- 정리를 증명하라.
-- 
--     - All of the proofs can be quite short. The challenge is to invent
--       helpful lemmas. *)
-- - 각 증명은 짧게 쓸 수 있다. 어려운 점은 어떤 보조정리가 도움이 될지 찾아내는 데 있다.
-- 
-- Fixpoint height {V : Type} (t : tree V) : nat
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
-- Fixpoint mindepth {V : Type} (t : tree V) : nat
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
-- Lemma redblack_balanced : forall (V : Type) (t : tree V) (c : color) (n : nat),
--     RB t c n ->
--     (height t <= 2 * mindepth t + 1)%nat.

def height : Tree α → Nat
  | .empty => 0
  | .node _ l _ _ r => 1 + max (height l) (height r)
def mindepth : Tree α → Nat
  | .empty => 0
  | .node _ l _ _ r => 1 + min (mindepth l) (mindepth r)

-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.

theorem redblack_balanced (t : Tree α) (c : Color) (n : Nat) :
    RB t c n → height t ≤ 2 * mindepth t + 1 := by sorry

-- Definition manual_grade_for_redblack_bound : option (nat*string) := None.
-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Performance of Extracted Code *)
-- * 추출한 코드의 성능
-- 
-- (** We can extract the red-black tree implementation: *)
-- 레드블랙 트리 구현을 다음과 같이 추출할 수 있다.
-- 
-- Extraction "redblack.ml" empty_tree insert lookup elements.
-- 
-- (** Run it in the OCaml top level with these commands:
-- OCaml 대화형 환경에서 다음 명령으로 실행하라.
-- 
--     #use "redblack.ml";;
--     #use "test_searchtree.ml";;
-- 
--     On a recent machine with a 2.9 GHz Intel Core i9 that prints:
-- 저자가 사용한 2.9 GHz Intel Core i9 컴퓨터에서는 다음과 같이 출력된다.
-- 
--     Insert and lookup 1000000 random integers in 0.860663 seconds.
--     Insert and lookup 20000 random integers in 0.007908 seconds.
--     Insert and lookup 20000 consecutive integers in 0.004668 seconds.
-- 무작위 정수 1000000개를 삽입하고 조회하는 데 0.860663초, 무작위 정수 20000개에는 0.007908초,
-- 연속된 정수 20000개에는 0.004668초가 걸렸다.
-- 
--     That execution uses the bytecode interpreter.  The native compiler
--     will have better performance:
-- 이 결과는 바이트코드 인터프리터로 실행한 것이다. 네이티브 컴파일러로 빌드하면 더 빠르다.
-- 
--       $ ocamlopt -c redblack.mli redblack.ml
--       $ ocamlopt redblack.cmx -open Redblack test_searchtree.ml -o test_redblack
--       $ ./test_redblack
-- 
-- On the same machine that prints,
-- 같은 기기에서 실행한 결과다.
-- 
--     Insert and lookup 1000000 random integers in 0.475669 seconds.
--     Insert and lookup 20000 random integers in 0.00312 seconds.
--     Insert and lookup 20000 consecutive integers in 0.001183 seconds.
-- 무작위 정수 1000000개를 삽입하고 조회하는 데 0.475669초, 무작위 정수 20000개에는 0.00312초,
-- 연속된 정수 20000개에는 0.001183초가 걸렸다.
-- *)
-- 
-- (** The benchmark measurements above (and in [Extract])
--     demonstrate the following:
-- 위 측정값과 [Extract]의 벤치마크를 비교하면 다음을 알 수 있다.
-- 
--     - On random insertions, red-black trees are about the same as
--       ordinary BSTs.
-- - 무작위 순서로 삽입할 때는 레드블랙 트리와 일반 BST의 속도가 비슷하다.
-- 
--     - On consecutive insertions, red-black trees are _much_ faster
--       than ordinary BSTs.
-- - 연속된 값을 차례로 삽입할 때는 레드블랙 트리가 일반 BST보다 훨씬 빠르다.
-- 
--     - Red-black trees are about as fast on consecutive insertions as
--       on random. *)
-- - 레드블랙 트리에서는 연속된 값을 삽입해도 무작위 순서로 삽입할 때와 속도가 비슷하다.
-- 
-- (* 2026-08-24 09:43 *)

end VFA.Redblack
