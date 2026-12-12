import Std

namespace VFA.Color

-- (** * Color: Graph Coloring *)
-- * Color: 그래프 색칠
-- 
-- (** Required reading:
--   Kempe's graph-coloring algorithm, by Andrew W. Appel, 2016.
-- 필수 읽을거리: Andrew W. Appel, _Kempe's graph-coloring algorithm_, 2016.
-- 
--   Suggested reading:
--   Formal Verification of Coalescing Graph-Coloring Register Allocation,
--   by Sandrine Blazy, Benoit Robillard, and Andrew W. Appel.
--   ESOP 2010: 19th European Symposium on Programming, pp. 145-164, March 2010.
-- 권장 읽을거리: Sandrine Blazy, Benoit Robillard, Andrew W. Appel, _Formal Verification of
-- Coalescing Graph-Coloring Register Allocation_. ESOP 2010(제19회 유럽 프로그래밍 심포지엄),
-- 145–164쪽, 2010년 3월.
-- 
--    _Coloring_ an undirected graph means, assigning a color to each node,
--   so that any two nodes directly connected by an edge have different colors.
--   The _chromatic number_ of a graph is the minimum number of colors
--   needed to color the graph.  Graph coloring is NP-complete, so there is no
--   polynomial-time algorithm; but we need to do it anyway, for applications
--   such as register allocation in compilers.  So therefore we often use
--   incomplete algorithms:  ones that work only on certain classes of graphs,
--   or ones that color _most_ but not all of the nodes.  Those algorithms are
--   often good enough for important applications.
-- 무방향 그래프를 색칠한다는 것은 간선으로 직접 연결된 두 정점의 색이 서로 다르도록 각 정점에 색을
-- 배정한다는 뜻이다. 그래프의 색수는 이렇게 색칠하는 데 필요한 색의 최소 개수다. 그래프 색칠은
-- NP-완전 문제여서 일반적인 경우에 쓸 다항 시간 알고리즘이 알려져 있지 않다. 그렇다고 컴파일러의
-- 레지스터 할당 같은 응용에서 색칠을 외면할 수는 없다. 그래서 특정 부류의 그래프에서만 모든 정점을
-- 색칠하거나 일부 정점을 남겨 두는 불완전한 알고리즘을 흔히 쓴다. 중요한 응용에서도 이 정도면
-- 충분한 경우가 많다.
-- 
--   In this chapter we will study Kempe's algorithm for K-coloring a graph.
--   It was invented by Alfred Kempe in 1879, for use in his attempt to prove
--   the four-color theorem (that every planar graph is 4-colorable).  His 4-color
--   proof had a bug; but his algorithm continues to be useful:  a (major) variation of
--   it was used in the successful 1976 proof of the 4-color theorem, and in 1979
--   Kempe's algorithm was adapted by Gregory Chaitin for application to register
--   allocation. It is the Kempe-Chaitin algorithm that we'll prove here.
-- 이 장에서는 그래프에 K개의 색을 배정하는 켐프의 알고리즘을 살펴본다. 앨프리드 켐프는 1879년 모든
-- 평면 그래프를 네 가지 색으로 칠할 수 있다는 4색 정리를 증명하려고 이 알고리즘을 고안했다. 그
-- 증명에는 오류가 있었지만 알고리즘은 살아남았다. 1976년에 성공한 4색 정리의 증명에는 이를 크게
-- 변형한 방법이 쓰였고, 1979년에는 그레고리 체이틴이 레지스터 할당에 맞게 바꿨다. 여기서 정확성을
-- 증명할 대상은 이 켐프–체이틴 알고리즘이다.
-- 
--   We implement a program to K-color an undirected graph, perhaps leaving
--   some nodes uncolored.  In a register-allocation problem, the graph nodes
--   correspond to variables in a program, the colors correspond to registers,
--   and the graph edges are interference constraints:  two nodes connected
--   by an edge cannot be assigned the same color.  Nodes left uncolored are
--   "spilled," that is, a register allocator would implement such nodes in
--   memory locations instead of in registers.  We desire to have as few
--   uncolored nodes as possible, but this desire is not formally specified.
-- 무방향 그래프를 K개의 색으로 칠하되 일부 정점은 칠하지 않고 남겨 둘 수 있는 프로그램을 구현한다.
-- 레지스터 할당에서 정점은 프로그램의 변수, 색은 레지스터, 간선은 간섭 제약을 나타낸다. 간선으로
-- 연결된 변수는 같은 레지스터를 쓸 수 없다. 색을 받지 못한 변수는 레지스터 대신 메모리에
-- 저장하는데 이를 스필(spill)이라고 한다. 가능한 한 적은 변수를 스필하고 싶지만 이 목표까지 정형
-- 명세에 넣지는 않는다.
-- 
--   In this exercise we show a simple and unsophisticated algorithm; the program
--   described by Blazy et al. (cited above) is more sophisticated in several ways,
--   such as the use of "register coalescing" to get better results and the use of
--   worklists to make it run faster.
-- 이 실습에서는 단순한 알고리즘을 쓴다. 앞서 인용한 Blazy 등의 프로그램은 레지스터 병합으로 할당
-- 결과를 개선하고 작업 목록으로 실행 속도를 높이는 등 여러 면에서 더 정교하다.
-- 
--   Our algorithm does, at least, make use of efficient data structures for
--   representing undirected graphs, adjacency sets, and so on. *)
-- 여기서도 무방향 그래프와 인접 정점 집합 등을 나타낼 때는 효율적인 자료구조를 사용한다.
-- 
-- (* ################################################################# *)
-- (** * Preliminaries: Representing Graphs *)
-- * 준비: 그래프 표현하기
-- 
-- (** In the [Trie] chapter we saw how to represent efficient maps (lookup tables)
--     where the keys are [positive] numbers in Coq.  Those tries are implemented
--     in the Coq standard library as [FMaps], functional maps, and we will use them
--    directly from the standard library.   [FMaps] represent _partial functions_, that is,
--    mapping keys to [option(t)] for whatever [t].
-- [Trie] 장에서 Coq의 [positive]를 키로 쓰는 효율적인 맵, 즉 조회 테이블을 만드는 법을 보았다. 이
-- 트라이는 Coq 표준 라이브러리의 함수형 맵 [FMaps]에 구현되어 있으므로 그대로 사용한다. [FMaps]는
-- 임의의 값 타입 [t]에 대해 키를 [option(t)]에 대응시켜 부분 함수를 표현한다.
-- 
--    We will also use [FSets], efficient sets of keys; you can _think_ of those as FMaps from
--    keys to [unit], where [None] means absent and [Some tt] means present; but their
--    implementation is a bit more efficient. *)
-- 키의 집합을 효율적으로 다루는 [FSets]도 사용한다. 개념적으로는 키를 [unit]에 대응시키는 FMap으로
-- 볼 수 있다. [None]은 키가 없다는 뜻이고 [Some tt]는 있다는 뜻이다. 실제 구현은 이보다 조금 더
-- 효율적이다.
-- 
-- From Stdlib Require Import List.
-- From Stdlib Require Import Setoid.  (* Generalized rewriting *)
-- 일반화된 재작성
-- From Stdlib Require Import FSets.   (* Efficient functional sets *)
-- 효율적인 함수형 집합
-- From Stdlib Require Import FMaps.   (* Efficient functional maps *)
-- 효율적인 함수형 맵
-- From Stdlib Require Import PArith.  (* Positives *)
-- 양의 정수
-- From VFA Require Import Perm.   (* to use <? notation and [bdestruct] tactic *)
-- <? 표기와 [bdestruct] 전술을 사용하기 위해 불러온다.
-- 
-- (** The nodes in our graph will be named by positive numbers.
--   [FSets] and [FMaps] are interfaces for sets and maps over an element type.
--   One instance is when the element type is [positive], with a particular
--   comparison operator corresponding to easy lookup in tries.  The
--   Coq module for this element type (with its total order) is [PositiveOrderedTypeBits].
--   We'll use [E] as an abbreviation for this module name.  *)
-- 그래프의 정점에는 양의 정수로 이름을 붙인다. [FSets]와 [FMaps]는 주어진 원소 타입 위의 집합과
-- 맵을 위한 인터페이스다. 그중 [positive]를 사용하는 인스턴스는 트라이에서 쉽게 조회할 수 있도록
-- 비트 배열에 맞는 순서로 원소를 비교한다. 이 타입과 전순서를 담은 Coq 모듈은
-- [PositiveOrderedTypeBits]다. 여기서는 줄여서 [E]라고 부른다.
-- 
-- Module E := PositiveOrderedTypeBits.
-- Print Module E.
-- Print E.t.
-- 
-- (** The [Module Type FSetInterface.S] gives the API of "functional sets."
--    One instance of this, [PositiveSet], has keys = positive numbers.  We
--    abbreviate this as [Module S]. *)
-- [Module Type FSetInterface.S]는 함수형 집합의 API를 정의한다. 이를 구현한 [PositiveSet]의 키는
-- 양의 정수다. 여기서는 [Module S]라는 짧은 이름을 사용한다.
-- 
-- Module S <: FSetInterface.S := PositiveSet.
-- Print Module S.
-- Print S.elt.
-- 
-- (** And similarly for functional maps over positives *)
-- 양의 정수를 키로 쓰는 함수형 맵도 같은 방식으로 이름을 줄인다.
-- 
-- Module M <: FMapInterface.S := PositiveMap.
-- Print Module M.
-- Print M.E.
-- 
-- (* ################################################################# *)
-- (** * Lemmas About Sets and Maps *)
-- * 집합과 맵에 관한 보조정리
-- 
-- (** In order to reason about a graph coloring algorithm, we need to
--    prove lemmas such as, "if you remove an element (one domain->range binding)
--    from a finite map, then the result is a new finite map whose domain
--    has fewer elements."  (Duh!)  But to prove this, we need to build up
--    some definitions and lemmas.  We start by importing some modules
--    that have some already-proved properties of FMaps. *)
-- 그래프 색칠 알고리즘을 다루려면 “유한 맵에서 키와 값의 대응 한 개를 지우면 정의역의 원소 수가
-- 줄어든다” 같은 보조정리가 필요하다. 당연해 보여도 증명하려면 몇 가지 정의와 보조정리를 준비해야
-- 한다. 우선 FMaps에 대해 이미 증명해 둔 성질을 담은 모듈부터 불러오자.
-- 
-- Module WF := WFacts_fun E M.  (* Library of useful lemmas about maps *)
-- 맵에 유용한 보조정리 모음
-- Module WP := WProperties_fun E M.  (* More useful stuff about maps *)
-- 맵에 관한 그 밖의 유용한 성질
-- Print Module WF.
-- Print Module WP.
-- 
-- Check E.lt. (*   : positive -> positive -> Prop *)
-- 
-- (** [E.lt] is a comparison predicate on [positive] numbers.  It
--    is _not_ the usual less-than operator; it is a different ordering
--    that is more compatible with the order that a Positive Trie arranges
--    its keys.  In the application of certain lemmas about maps and sets,
--    we will need the facts that [E.lt] is a [StrictOrder] (irreflexive and
--    transitive) and respects a congruence over equality (is [Proper]
--    for [eq ==> eq ==> iff]).   As shown here, we just have to dig up
--    these facts from a submodule of a submodule of a submodule of [M]. *)
-- [E.lt]는 [positive] 값을 비교하는 술어다. 보통의 대소 관계 대신 양의 정수 트라이가 키를 배치하는
-- 방식에 맞춘 순서를 사용한다. 맵과 집합에 관한 보조정리를 적용하려면 [E.lt]가 비반사적이고
-- 추이적인 엄격 순서([StrictOrder])이며, 인자를 같은 값으로 바꿔도 결과가 동치라는 사실([eq ==> eq ==> iff]에
-- 대해 [Proper])이 필요하다. 이 사실들은 [M]에서 하위 모듈을 세 단계 내려가면 찾을 수 있다.
-- 
-- Lemma lt_strict: StrictOrder E.lt.
-- Proof. exact M.ME.MO.IsTO.lt_strorder. Qed.
-- 
-- Lemma lt_proper: Proper (eq ==> eq ==> iff) E.lt.
-- Proof. exact M.ME.MO.IsTO.lt_compat. Qed.
-- 
-- (** The domain of a map is the set of elements that map to [Some(_)].  To calculate
--    the domain, we can use [M.fold], an operation that comes with the [FMaps]
--    abstract data type.  It takes a map [m], function [f] and base value [b], and calculates
--    [f x1 y1 (f x2 y2 (f x3 y3 (... (f xn yn b)...)))], where [(xi,yi)] are the individual elements
--    of [m].  That is, [M.find xi m = Some yi], for each [i].
-- 맵의 정의역은 조회 결과가 [Some(_)]인 키들의 집합이다. 이를 계산하려면 [FMaps] 추상 자료형의
-- [M.fold]를 쓸 수 있다. 이 연산은 맵 [m], 함수 [f], 초깃값 [b]를 받아
-- [f x1 y1 (f x2 y2 (f x3 y3 (... (f xn yn b)...)))]를 계산한다. 각 [(xi,yi)]는 [m]에 들어 있는
-- 키와 값의 쌍이다. 따라서 모든 [i]에 대해 [M.find xi m = Some yi]다.
-- 
--    So, to compute the domain, we just use an [f] function that adds [xi] to a set;
--    mapping this over all the nodes will add all the keys in [m] to the set [S.empty].  *)
-- 이제 [xi]를 집합에 추가하는 함수를 [f]로 주면 된다. 빈 집합 [S.empty]에서 출발해 모든 정점에 이
-- 함수를 적용하면 [m]의 키가 전부 모인다.
-- 
-- Definition Mdomain {A} (m: M.t A) : S.t :=
--    M.fold (fun n _ s => S.add n s) m S.empty.
-- 
-- (** Example:  Make a map from _node_ (represented as [positive]) to
--       _set of node_ (represented as [S.t]), in which nodes [3,9,2] each map
--       to the empty set, and no other nodes map to anything. *)
-- 예를 들어 정점([positive])을 정점 집합([S.t])에 대응시키는 맵을 만들자. 정점 [3,9,2]에는 각각 빈
-- 집합을 대응시키고 다른 정점은 맵에 넣지 않는다.
-- 
-- Definition example_map : M.t S.t :=
-- (M.add 3%positive S.empty
--   (M.add 9%positive S.empty
--    (M.add 2%positive S.empty (M.empty S.t   )))).
-- 
-- Example domain_example_map:

abbrev Node := Nat
/-- PositiveOrderedTypeBits visits the even subtree, the root, then the odd subtree. -/
-- PositiveOrderedTypeBits는 짝수 부분 트리, 루트, 홀수 부분 트리 순서로 방문한다.
def trieKey : Nat → List Nat
  | 0 => []
  | 1 => [1]
  | n + 2 => (if n % 2 = 0 then 0 else 2) :: trieKey ((n + 2) / 2)
termination_by n => n
decreasing_by omega

def compareNode (x y : Node) : Ordering := compare (trieKey x) (trieKey y)

abbrev NodeSet := Std.TreeSet Node compareNode
abbrev NodeMap (α : Type) := Std.TreeMap Node α compareNode

def Mdomain (m : NodeMap α) : NodeSet := Std.TreeSet.ofList (m.toList.map Prod.fst) compareNode

--     S.elements (Mdomain example_map) = [2;9;3]%positive.
-- Proof. compute. reflexivity. Qed.
-- 
-- (* ================================================================= *)

def example_map : NodeMap NodeSet := Std.TreeMap.ofList [(3,∅),(9,∅),(2,∅)] compareNode

theorem domain_example_map : (Mdomain example_map).toList = [2, 9, 3] := by decide +kernel

-- (** ** equivlistA *)
-- 
-- Print equivlistA. (*
--    fun {A : Type} (eqA : A -> A -> Prop) (l l' : list A) =>
--             forall x : A, InA eqA x l <-> InA eqA x l'
--    : forall {A:Type}, (A->A->Prop) -> list A -> list A -> Prop *)
-- 
-- (** Suppose two lists [al,bl] both contain the same elements, not necessarily in the same
--      order.  That is, [forall x:A, In x al <-> In x bl].  In fact from this definition you can
--      see that [al] or [bl] might even have different numbers of repetitions of certain
--      elements.  Then we say the lists are "equivalent."
-- 두 리스트 [al,bl]이 원소의 순서에 관계없이 같은 원소를 담았다고 하자. 이를 식으로 쓰면
-- [forall x:A, In x al <-> In x bl]다. 이 정의에서는 같은 원소가 [al]과 [bl]에 서로 다른 횟수만큼
-- 나타나도 된다. 이런 두 리스트를 동치라고 한다.
-- 
--      We can generalize this.  Suppose instead of [In x al], which says that the value [x]
--      is in the list [al], we use a different equivalence relation on that [A].  That is,
--      [InA eqA x al] says that some element of [al] is _equivalent_ to [x], using the
--      equivalence relation [eqA].  For example: *)
-- 이를 일반화할 수 있다. [In x al]은 값 [x]가 리스트 [al]에 들어 있다는 뜻이다. 이번에는 타입 [A]에서
-- 다른 동치 관계를 골라 보자. [InA eqA x al]은 [al]의 원소 중 [eqA]에 따라 [x]와 동치인 것이
-- 있다는 뜻이다. 예를 들어 보자.
-- 
-- Definition same_mod_10 (i j: nat) := i mod 10 = j mod 10.
-- Example InA_example:  InA same_mod_10 27 [3;17;2].
-- Proof. right.  left. compute. reflexivity. Qed.
-- 
-- (** The predicate [equivlistA eqA al bl] says that lists [al] and [bl] have equivalent
--     sets of elements, using the equivalence relation [eqA].  For example: *)
-- [equivlistA eqA al bl]은 [eqA]를 기준으로 볼 때 리스트 [al]과 [bl]에 들어 있는 원소들의 집합이
-- 같다는 뜻이다. 다음이 그 예다.
-- 
-- Example equivlistA_example: equivlistA same_mod_10 [3; 17] [7; 3; 27].
-- Proof.
-- split; intro.
-- inv H. right; left. auto.
-- inv H1. left. apply H0.
-- inv H0.

def InA (r : α → α → Prop) (x : α) (xs : List α) := ∃ y ∈ xs, r x y
def equivlistA (r : α → α → Prop) (xs ys : List α) := ∀ x, InA r x xs ↔ InA r x ys
def same_mod_10 (i j : Nat) := i % 10 = j % 10
example : InA same_mod_10 27 [3,17,2] := ⟨17,by decide,rfl⟩

-- inv H. right; left. apply H1.
-- inv H1. left. apply H0.
-- inv H0. right. left. apply H1.
-- inv H1.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** SortA_equivlistA_eqlistA
-- 
--     Suppose two lists [al,bl] are "equivalent:" they contain the same set of elements
--     (modulo an equivalence relation [eqA] on elements, perhaps in different orders,
--     and perhaps with different numbers of repetitions).  That is, suppose
--     [equivlistA eqA al bl].
-- 리스트 [al,bl]이 동치라고 하자. 원소의 동치 관계 [eqA]를 기준으로 같은 원소들을 담고 있지만
-- 순서와 중복 횟수는 다를 수 있다. 이것이 [equivlistA eqA al bl]이다.
-- 
--     And suppose list [al] is sorted, in some strict total order (respecting the same equivalence
--     relation [eqA]).  And suppose list [bl] is sorted.  Then the lists must be _equal_
--     (modulo [eqA]).
-- 이번에는 [al]과 [bl]이 모두 [eqA]와 양립하는 엄격 전순서로 정렬되어 있다고 하자. 그러면 두
-- 리스트에서 같은 위치의 원소가 각각 [eqA]로 동치여야 한다.
-- 
--     Just to make this easier to think about, suppose [eqA] is just ordinary equality.
--     Then if [al] and [bl] contain the same set of elements (perhaps reordered),
--     and each list is sorted (by _less-than_, not by _less-or-equal_), then they must be equal.  Obviously.
-- 간단히 [eqA]가 보통의 등호라고 생각해 보자. [al]과 [bl]에 같은 원소가 들어 있고 두 리스트 모두
-- 엄격한 오름차순으로 정렬되어 있으면 두 리스트는 같다. 여기서 정렬 기준은 ‘작거나 같다’가 아니라
-- ‘작다’다.
-- 
--     That's what the theorem [SortA_equivlistA_eqlistA] says, in the Coq library: *)
-- Coq 라이브러리의 [SortA_equivlistA_eqlistA]가 바로 이 성질을 말한다.
-- 
-- Check SortA_equivlistA_eqlistA.    (*
--      : forall (A : Type) (eqA : A -> A -> Prop),
--        Equivalence eqA ->
--        forall ltA : A -> A -> Prop,
--        StrictOrder ltA ->
--        Proper (eqA ==> eqA ==> iff) ltA ->
--        forall l l' : list A,
--        Sorted ltA l ->
--        Sorted ltA l' -> equivlistA eqA l l' -> eqlistA eqA l l'  *)
-- 
-- (** That is, suppose [eqA] is an equivalence relation on type [A], that is,
--      [eqA] is reflexive, symmetric, and transitive.  And suppose [ltA] is a strict order,
--      that is, irreflexive and transitive.   And suppose [ltA] respects the equivalence
--      relation, that is, if [eqA x x'] and [eqA y y'], then [ltA x y <-> ltA x' y'].
--      THEN, if [l] is sorted (using the comparison [ltA]), and l' is sorted,
--      and [l,l'] contain equivalent sets of elements, then [l,l'] must be equal lists,
--      modulo the equivalence relation.
-- [eqA]는 타입 [A]에서 반사성, 대칭성, 추이성을 갖는 동치 관계이고, [ltA]는 비반사성과 추이성을
-- 갖는 엄격 순서라고 하자. 두 관계가 양립한다는 뜻은 [eqA x x']와 [eqA y y']가 성립하면
-- [ltA x y <-> ltA x' y']도 성립한다는 것이다. 이때 [l]과 l'이 모두 [ltA]로 정렬되어 있고 두
-- 리스트에 동치인 원소 집합이 들어 있으면, [l,l']의 같은 위치에 있는 원소들이 차례로 동치다.
-- 
--     To make this easier to think about, let's use ordinary equality for eqA.
--     We will be making sets and maps over the "node" type, [E.t], but that's just
--     type [positive].  Therefore, the equivalence [E.eq: E.t -> E.t -> Prop] is just
--     the same as [eq]. *)
-- 이해하기 쉽게 eqA에 보통의 등호를 쓰자. 집합과 맵의 키가 될 정점 타입 [E.t]는 [positive]다.
-- 따라서 [E.eq: E.t -> E.t -> Prop]는 [eq]와 같다.
-- 
-- Goal E.t = positive.  Proof. reflexivity. Qed.
-- Goal E.eq = @eq positive.  Proof. reflexivity. Qed.
-- 
-- (** And therefore, [eqlistA E.eq al bl] means the same as [al=bl]. *)
-- 그러므로 [eqlistA E.eq al bl]은 [al=bl]과 같은 뜻이다.
-- 
-- Lemma eqlistA_Eeq_eq: forall al bl, eqlistA E.eq al bl <-> al=bl.
-- Proof.
-- split; intro.
-- * induction H. reflexivity. unfold E.eq in H. subst. reflexivity.
-- * subst. induction bl. constructor. constructor.
--    unfold E.eq. reflexivity. assumption.
-- Qed.
-- 
-- (** So now, the theorem:  if [al] and [bl] are sorted, and contain "the same" elements,
--    then they are equal: *)
-- 이제 [al]과 [bl]이 모두 정렬되어 있고 같은 원소를 담고 있으면 두 리스트가 같다는 정리를 쓸 수
-- 있다.
-- 
-- Lemma SortE_equivlistE_eqlistE:
--  forall al bl, Sorted E.lt al ->
--                    Sorted E.lt bl ->
--                    equivlistA E.eq al bl -> eqlistA E.eq al bl.
-- Proof.
--   apply SortA_equivlistA_eqlistA; auto.
--   apply lt_strict.
--   apply lt_proper.
-- Qed.
-- 
-- (** If list [l] is sorted, and you apply [List.filter] to remove the elements on which
--      [f] is [false], then the result is still sorted.  Obviously.  *)
-- 정렬된 리스트 [l]에 [List.filter]를 적용해 [f]가 [false]인 원소를 제거해도 남은 원소의 순서는
-- 바뀌지 않으므로 여전히 정렬되어 있다.
-- 
-- Lemma filter_sortE: forall f l,
--      Sorted E.lt l -> Sorted E.lt (List.filter f l).
-- Proof.
--   apply filter_sort with E.eq; auto.
--   apply lt_strict.
--   apply lt_proper.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** S.remove and S.elements
-- ** S.remove와 S.elements
-- 
--     The [FSets] interface (and therefore our [Module S]) provides these two functions: *)
-- [FSets] 인터페이스는 다음 두 함수를 제공한다. 따라서 [Module S]에서도 쓸 수 있다.
-- 
-- Check S.remove.  (* : S.elt -> S.t -> S.t *)
-- Check S.elements. (* : S.t -> list S.elt *)
-- 
-- (** In module [S], of course, [S.elt=positive], as these are sets of positive numbers.
-- 모듈 [S]가 다루는 것은 양의 정수 집합이므로 [S.elt=positive]다.
-- 
--     Now, this relationship between [S.remove] and [S.elements] will soon be useful: *)
-- 곧 [S.remove]와 [S.elements] 사이의 다음 관계를 사용하게 된다.
-- 
def NodeLT (a b : Node) := trieKey a < trieKey b

theorem lt_strict : (∀ n : Node, ¬ NodeLT n n) ∧
    (∀ i j k : Node, NodeLT i j → NodeLT j k → NodeLT i k) :=
  ⟨fun n => List.lt_irrefl (trieKey n), fun _ _ _ => List.lt_trans⟩

theorem lt_proper {a a' b b' : Node} (ha : a = a') (hb : b = b') :
    NodeLT a b ↔ NodeLT a' b' := by subst a'; subst b'; rfl

theorem equivlistA_example : equivlistA same_mod_10 [3,17] [7,3,27] := by
  intro x
  simp [InA, same_mod_10] <;> omega

private theorem sorted_ext {α : Type u} {r : α → α → Prop}
    (irrefl : ∀ x, ¬ r x x) (asymm : ∀ x y, r x y → ¬ r y x)
    {l m : List α} (hl : l.Pairwise r) (hm : m.Pairwise r)
    (same : ∀ x, x ∈ l ↔ x ∈ m) : l = m := by
  have nd {xs : List α} (h : xs.Pairwise r) : xs.Nodup :=
    h.imp (by intro a b hab eq; subst b; exact irrefl a hab)
  refine List.Perm.eq_of_pairwise (le := r) ?_ hl hm
    ((List.perm_ext_iff_of_nodup (nd hl) (nd hm)).2 same)
  intro x y _ _ h₁ h₂
  exact False.elim (asymm x y h₁ h₂)

inductive EqListA (r : α → α → Prop) : List α → List α → Prop where
  | nil : EqListA r [] []
  | cons : r x y → EqListA r xs ys → EqListA r (x :: xs) (y :: ys)

theorem eqlistA_Eeq_eq (xs ys : List Node) : EqListA Eq xs ys ↔ xs = ys := by
  constructor
  · intro h
    induction h with
    | nil => rfl
    | cons h _ ih => rw [h, ih]
  · rintro rfl
    induction xs with
    | nil => exact .nil
    | cons a t ih => exact .cons rfl ih

theorem SortE_equivlistE_eqlistE (xs ys : List Node)
    (hx : xs.Pairwise NodeLT) (hy : ys.Pairwise NodeLT) (h : equivlistA Eq xs ys) :
    xs = ys := by
  apply sorted_ext lt_strict.1 (fun _ _ hxy => List.lt_asymm hxy) hx hy
  simpa [equivlistA, InA] using h

theorem filter_sortE (f : Node → Bool) (l : List Node) :
    l.Pairwise NodeLT → (l.filter f).Pairwise NodeLT := List.Pairwise.filter f

-- Lemma Sremove_elements:  forall (i: E.t) (s: S.t),
--   S.In i s ->
--      S.elements (S.remove i s) =
--          List.filter (fun x => if E.eq_dec x i then false else true) (S.elements s).
-- Abort.  (* Before we prove that, there is some preliminary work to do. *)
-- 증명에 앞서 준비할 것이 있다.
-- 
-- (** That is, if [i] is in the set [s], then the elements of [S.remove i s] is the
--     list that you get by filtering [i] out of [S.elements s].  Go ahead and prove it! *)
-- [i]가 집합 [s]에 속할 때, [S.remove i s]의 원소 목록은 [S.elements s]에서 [i]만 걸러 낸 리스트와
-- 같다. 직접 증명하라.
-- 
-- (** **** Exercise: 3 stars, standard (Sremove_elements) *)
-- **** 연습문제: 별 3개, 표준 (Sremove_elements)
-- Lemma Proper_eq_eq:
--   forall f, Proper (E.eq ==> @eq bool) f.
-- Proof.
-- unfold Proper. unfold respectful.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma Sremove_elements:  forall (i: E.t) (s: S.t),
--   S.In i s ->
--      S.elements (S.remove i s) =
--          List.filter (fun x => if E.eq_dec x i then false else true) (S.elements s).
-- Proof.
-- intros.
-- apply eqlistA_Eeq_eq.
-- apply SortE_equivlistE_eqlistE.
-- * (* To prove this one, [Search S.elements] *)
-- 이 목표에는 [Search S.elements]로 찾은 정리를 써라.
-- (* FILL IN HERE *) admit.
-- * (* Use [filter_sortE] to prove this one *)
-- 이 목표에는 [filter_sortE]를 써라.
-- (* FILL IN HERE *) admit.

theorem Proper_eq_eq (f : Node → Bool) (i j : Node) : i = j → f i = f j := by sorry
theorem Sremove_elements (i : Node) (s : NodeSet) : i ∈ s →
    (s.erase i).toList = s.toList.filter (· != i) := by sorry

-- *
-- intro j.
-- rewrite filter_InA; [ | apply Proper_eq_eq].
-- destruct (E.eq_dec j i).
-- (* To prove this one, you'll need  S.remove_1, S.remove_2, S.remove_3,
--     S.elements_1, S.elements_2. *)
-- 이 목표를 증명하려면 S.remove_1, S.remove_2, S.remove_3, S.elements_1, S.elements_2가 필요하다.
--  + (* j=i *)
-- (* FILL IN HERE *) admit.
--  + (* j <> i *)
-- (* FILL IN HERE *) admit.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Lists of (key,value) Pairs *)
-- ** (키, 값) 쌍의 리스트
-- 
-- (** The elements of a finite map from positives to type A
--      (that is, the [M.elements] of a [M.t A]) is a list of pairs [(positive*A)]. *)
-- 양의 정수를 타입 A의 값에 대응시키는 유한 맵 [M.t A]에 [M.elements]를 적용하면 [(positive*A)]
-- 타입의 쌍으로 이루어진 리스트를 얻는다.
-- 
-- Check M.elements. (*  : forall A : Type, M.t A -> list (positive * A) *)
-- 
-- (** Let's start with a little lemma about lists of pairs:  Suppose [l: list (positive*A)].
--      Then [j] is in [map fst l]   iff   there is some e such that (j,e) is in l. *)
-- 쌍의 리스트에 관한 간단한 보조정리부터 시작하자. [l: list (positive*A)]일 때 [j]가 [map fst l]에
-- 속할 필요충분조건은 어떤 e에 대해 (j,e)가 l에 속한다는 것이다.
-- 
-- (** **** Exercise: 2 stars, standard (InA_map_fst_key) *)
-- **** 연습문제: 별 2개, 표준 (InA_map_fst_key)
-- Lemma InA_map_fst_key:
--  forall A j l,
--  InA E.eq j (map (@fst M.E.t A) l) <-> exists e, InA (@M.eq_key_elt A) (j,e) l.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (Sorted_lt_key)
-- **** 연습문제: 별 3개, 표준 (Sorted_lt_key)
-- 
--     The function [M.lt_key] compares two elements of an [M.elements] list,
--     that is, two pairs of type [positive*A], by just comparing their first elements
--     using [E.lt].  Therefore, an elements list (of type [list(positive*A)] is [Sorted]
--     by [M.lt_key] iff its list-of-first-elements is [Sorted] by [E.lt]. *)
-- [M.lt_key]는 [M.elements] 리스트에 들어 있는 [positive*A] 타입의 쌍 두 개에서 첫 번째 값만 꺼내
-- [E.lt]로 비교한다. 따라서 [list(positive*A)]가 [M.lt_key]에 대해 [Sorted]일 필요충분조건은 각
-- 쌍의 첫 번째 값으로 만든 리스트가 [E.lt]에 대해 [Sorted]인 것이다.
-- 
-- Lemma Sorted_lt_key:
--   forall A (al: list (positive*A)),
--    Sorted (@M.lt_key A) al <->  Sorted E.lt (map (@fst positive A) al).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 

theorem InA_map_fst_key (j : Node) (l : List (Node × α)) :
    j ∈ l.map Prod.fst ↔ ∃ e, (j,e) ∈ l := by sorry
theorem Sorted_lt_key (l : List (Node × α)) :
    l.Pairwise (fun x y => compareNode x.1 y.1 = .lt) ↔
    (l.map Prod.fst).Pairwise (fun x y => compareNode x y = .lt) := by sorry

-- (* ================================================================= *)
-- (** ** Cardinality *)
-- ** 원소 수
-- 
-- (** The _cardinality_ of a set is the number of distinct elements.
--   The cardinality of a finite map is, essentially, the cardinality of
--    its domain set. *)
-- 집합의 크기(cardinality)는 서로 다른 원소의 수다. 유한 맵의 크기는 그 정의역에 속한 키의 수다.
-- 
-- (** **** Exercise: 4 stars, standard (cardinal_map) *)
-- **** 연습문제: 별 4개, 표준 (cardinal_map)
-- Lemma cardinal_map:  forall A B (f: A -> B) g,
--      M.cardinal (M.map f g) = M.cardinal g.
-- 
-- (** Hint:  To prove this theorem, I used these lemmas.
--      You might find a different way. *)
-- 힌트: 이 정리를 증명할 때 아래 보조정리들을 사용했다. 다른 방법으로 증명해도 된다.
-- 
-- Check M.cardinal_1.
-- Check M.elements_1.
-- Check M.elements_2.
-- Check M.elements_3.
-- Check length_map.
-- Check eqlistA_length.
-- Check SortE_equivlistE_eqlistE.
-- Check InA_map_fst_key.
-- Check WF.map_mapsto_iff.
-- Check Sorted_lt_key.
-- 
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 4 stars, standard (Sremove_cardinal_less) *)
-- **** 연습문제: 별 4개, 표준 (Sremove_cardinal_less)
-- Lemma Sremove_cardinal_less: forall i s,
--         S.In i s ->    S.cardinal (S.remove i s) < S.cardinal s.
-- Proof.
-- intros.
-- repeat rewrite S.cardinal_1.
-- generalize (Sremove_elements _ _ H); intro.
-- rewrite H0; clear H0.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)

theorem cardinal_map (f : α → β) (g : NodeMap α) :
    (Std.TreeMap.ofList (g.toList.map (fun (k,v) => (k,f v))) compareNode : NodeMap β).size = g.size := by sorry
theorem Sremove_cardinal_less (i : Node) (s : NodeSet) : i ∈ s → (s.erase i).size < s.size := by sorry

-- 
-- (** We have a lemma [SortA_equivlistA_eqlistA] that talks about
--     arbitrary equivalence relations and arbitrary total-order relations
--     (as long as they are compatible.  Here is a specialization to
--     a particular equivalence ([M.eq_key_elt]) and order ([M.lt_key]). *)
-- [SortA_equivlistA_eqlistA]는 서로 양립하는 임의의 동치 관계와 전순서에 적용할 수 있다. 여기서는
-- 동치 관계로 [M.eq_key_elt], 순서로 [M.lt_key]를 택한 특수한 경우를 살펴본다.
-- 
-- Lemma specialize_SortA_equivlistA_eqlistA:
--   forall A al bl,
--   Sorted (@M.lt_key A) al ->
--   Sorted (@M.lt_key A) bl ->
--   equivlistA (@M.eq_key_elt A) al bl ->
--   eqlistA (@M.eq_key_elt A) al bl.
-- Proof.
-- intros.
-- apply SortA_equivlistA_eqlistA with (@M.lt_key A); auto.
-- apply M.eqke_equiv.
-- apply M.ltk_strorder.
-- clear.
-- repeat intro.
-- unfold M.lt_key, M.eq_key_elt in *.
-- destruct H, H0. rewrite H,H0. split; auto.
-- Qed.
-- 
-- Lemma Proper_eq_key_elt:
--  forall A,
--    Proper (@M.eq_key_elt A ==> @M.eq_key_elt A ==> iff)
--                 (fun x y : E.t * A => E.lt (fst x) (fst y)).
-- Proof.
--  repeat intro. destruct H,H0. rewrite H,H0. split; auto.
-- Qed.
-- 
-- (** **** Exercise: 4 stars, standard (Mremove_elements) *)
-- **** 연습문제: 별 4개, 표준 (Mremove_elements)
theorem specialize_SortA_equivlistA_eqlistA (xs ys : List (Node × α))
    (hx : xs.Pairwise (fun a b => NodeLT a.1 b.1)) (hy : ys.Pairwise (fun a b => NodeLT a.1 b.1))
    (h : equivlistA Eq xs ys) : xs = ys := by
  apply sorted_ext (fun a => lt_strict.1 a.1)
    (fun _ _ hab => List.lt_asymm hab) hx hy
  simpa [equivlistA, InA] using h

theorem Proper_eq_key_elt (x x' y y' : Node × α) (hx : x = x') (hy : y = y') :
    NodeLT x.1 y.1 ↔ NodeLT x'.1 y'.1 := by subst x'; subst y'; rfl

-- Lemma Mremove_elements:  forall A i s,
--   M.In i s ->
--      eqlistA (@M.eq_key_elt A) (M.elements (M.remove i s))
--               (List.filter (fun x => if E.eq_dec (fst x) i then false else true) (M.elements s)).
-- 
-- (* Hints: *)
-- 힌트
-- Check specialize_SortA_equivlistA_eqlistA.
-- Check M.elements_1.
-- Check M.elements_2.
-- Check M.elements_3.
-- Check M.remove_1.
-- Check M.eqke_equiv.
-- Check M.ltk_strorder.
-- Check Proper_eq_key_elt.
-- Check filter_InA.
-- 
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (Mremove_cardinal_less) *)
-- **** 연습문제: 별 3개, 표준 (Mremove_cardinal_less)
-- Lemma Mremove_cardinal_less: forall A i (s: M.t A), M.In i s ->
--         M.cardinal (M.remove i s) < M.cardinal s.
-- 
-- (** Look at the proof of [Sremove_cardinal_less], if you succeeded
--    in that, for an idea of how to do this one.   *)
-- [Sremove_cardinal_less]를 증명했다면 그 풀이에서 이번 문제의 실마리를 찾아보라.
-- 
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (two_little_lemmas) *)
-- **** 연습문제: 별 2개, 표준 (two_little_lemmas)
-- 
-- Lemma fold_right_rev_left:
--   forall (A B: Type) (f: A -> B -> A) (l: list B) (i: A),
--   fold_left f l i = fold_right (fun x y => f y x) i (rev l).
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma Snot_in_empty: forall n, ~ S.In n S.empty.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (Sin_domain) *)
-- **** 연습문제: 별 3개, 표준 (Sin_domain)
-- Lemma Sin_domain: forall A n (g: M.t A), S.In n (Mdomain g) <-> M.In n g.
-- 
-- (** To reason about [M.fold], used in the definition of [Mdomain],
--     a useful theorem is [WP.fold_rec_bis]. *)
-- [Mdomain]의 정의에 쓰인 [M.fold]를 다룰 때는 [WP.fold_rec_bis] 정리가 유용하다.
-- 
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 

theorem Mremove_elements (i : Node) (s : NodeMap α) : i ∈ s →
    (s.erase i).toList = s.toList.filter (fun p => p.1 != i) := by sorry
theorem Mremove_cardinal_less (i : Node) (s : NodeMap α) : i ∈ s → (s.erase i).size < s.size := by sorry
theorem fold_right_rev_left (f : α → β → α) (l : List β) (i : α) :
    l.foldl f i = l.reverse.foldr (fun x y => f y x) i := by sorry
theorem Snot_in_empty (n : Node) : n ∉ (∅ : NodeSet) := by sorry
theorem Sin_domain (n : Node) (g : NodeMap α) : n ∈ Mdomain g ↔ n ∈ g := by sorry

-- (* ################################################################# *)
-- (** * Now Begins the Graph Coloring Program *)
-- * 그래프 색칠 프로그램
-- 
-- Definition node := E.t.
-- Definition nodeset := S.t.
-- Definition nodemap: Type -> Type := M.t.
-- Definition graph := nodemap nodeset.
-- 
-- Definition adj (g: graph) (i: node) : nodeset :=
--   match M.find i g with Some a => a | None => S.empty end.
-- 
-- Definition undirected (g: graph) :=
--    forall i j, S.In j (adj g i) -> S.In i (adj g j).
-- 
-- Definition no_selfloop (g: graph) := forall i, ~ S.In i (adj g i).
-- 
-- Definition nodes (g: graph) := Mdomain g.
-- 
-- Definition subset_nodes
--                     (P: node -> nodeset -> bool)
--                     (g: graph) :=
--    M.fold (fun n adj s => if P n adj then S.add n s else s) g S.empty.
-- 
-- (** A node has "low degree" if the cardinality of its adjacency set is less than [K] *)
-- 정점의 인접 정점 수가 [K]보다 작으면 그 정점의 차수가 낮다고 한다.
-- 
-- Definition low_deg (K: nat) (n: node) (adj: nodeset) : bool := S.cardinal adj <? K.
-- 
-- Definition remove_node (n: node) (g: graph) : graph :=
--   M.map (S.remove n) (M.remove n g).
-- 

abbrev Graph := NodeMap NodeSet
def adj (g : Graph) (i : Node) : NodeSet := (g.get? i).getD ∅
def undirected (g : Graph) := ∀ i j, j ∈ adj g i → i ∈ adj g j
def no_selfloop (g : Graph) := ∀ i, i ∉ adj g i
def nodes (g : Graph) := Mdomain g
def subset_nodes (p : Node → NodeSet → Bool) (g : Graph) : NodeSet :=
  Mdomain (g.filter p)
def low_deg (k : Nat) (_ : Node) (neighbors : NodeSet) := decide (neighbors.size < k)
def remove_node (n : Node) (g : Graph) : Graph :=
  Std.TreeMap.ofList (((g.erase n).toList).map (fun (i,s) => (i,s.erase n))) compareNode

-- (* ================================================================= *)
-- (** ** Some Proofs in Support of Termination
-- ** 종료를 보장하는 증명
-- 
--     We need to prove some lemmas related to the termination of the algorithm
--   before we can actually define the [Function]. *)
-- [Function]으로 알고리즘을 정의하려면 먼저 종료에 필요한 보조정리를 증명해야 한다.
-- 
-- (** **** Exercise: 3 stars, standard (subset_nodes_sub) *)
-- **** 연습문제: 별 3개, 표준 (subset_nodes_sub)
-- Lemma subset_nodes_sub:  forall P g, S.Subset (subset_nodes P g) (nodes g).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (select_terminates) *)
-- **** 연습문제: 별 3개, 표준 (select_terminates)

theorem subset_nodes_sub (p : Node → NodeSet → Bool) (g : Graph) :
    ∀ i ∈ subset_nodes p g, i ∈ nodes g := by sorry

-- Lemma select_terminates:
--   forall (K: nat) (g : graph) (n : S.elt),
--    S.choose (subset_nodes (low_deg K) g) = Some n ->
--    M.cardinal (remove_node n g) < M.cardinal g.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** The Rest of the Algorithm *)
-- ** 알고리즘의 나머지 부분
-- From Stdlib Require Import Recdef.  (* Must import this to use the [Function] feature *)
-- [Function]을 사용하려면 이 모듈을 불러와야 한다.
-- 
-- Function select (K: nat) (g: graph) {measure M.cardinal g}: list node :=
--   match S.choose (subset_nodes (low_deg K) g) with
--   | Some n => n :: select K (remove_node n g)
--   | None => nil
--   end.
-- Proof. apply select_terminates.
-- Defined.  (* Do not use Qed on a Function, otherwise it won't Compute! *)
-- Function의 증명을 Qed로 끝내면 정의가 불투명해져 Compute로 값을 계산할 수 없다.
-- 
-- Definition coloring := M.t node.

theorem select_terminates (k : Nat) (g : Graph) (n : Node)
    (h : (subset_nodes (low_deg k) g).toList.head? = some n) :
    (remove_node n g).size < g.size := by sorry

def select (k : Nat) (g : Graph) : List Node :=
  match h : (subset_nodes (low_deg k) g).toList.head? with
  | none => []
  | some n => n :: select k (remove_node n g)
termination_by g.size
decreasing_by exact select_terminates k g _ h

-- 
-- Definition colors_of (f: coloring) (s: S.t) : S.t :=
--    S.fold (fun n s => match M.find n f with Some c => S.add c s | None => s end) s S.empty.
-- 
-- Definition color1 (palette: S.t) (g: graph) (n: node) (f: coloring) : coloring :=
--    match S.choose (S.diff palette (colors_of f (adj g n))) with
--    | Some c => M.add n c f
--    | None => f
--    end.
-- 
-- Definition color (palette: S.t) (g: graph) : coloring :=
--   fold_right (color1 palette g)  (M.empty _) (select (S.cardinal palette) g).
-- 
-- (* ################################################################# *)
-- (** * Proof of Correctness of the Algorithm. *)
-- * 알고리즘의 정확성 증명
-- 
-- (** We want to show that any coloring produced by the [color] function actually
--   respects the interference constraints.  This property is called [coloring_ok].
-- [color]가 내놓는 모든 색칠 결과가 간섭 제약을 지킨다는 것을 보이려 한다. 이 성질을 [coloring_ok]라고
-- 부른다.
-- *)
-- 
-- Definition coloring_ok (palette: S.t) (g: graph) (f: coloring) :=
--  forall i j, S.In j (adj g i) ->
--      (forall ci, M.find i f = Some ci -> S.In ci palette) /\
--      (forall ci cj, M.find i f = Some ci -> M.find j f = Some cj -> ci<>cj).
-- 

abbrev Coloring := NodeMap Node

def colors_of (f : Coloring) (s : NodeSet) : NodeSet :=
  Std.TreeSet.ofList (s.toList.filterMap (fun n => f.get? n)) compareNode

def color1 (palette : NodeSet) (g : Graph) (n : Node) (f : Coloring) : Coloring :=
  match (palette.diff (colors_of f (adj g n))).toList.head? with
  | some c => f.insert n c
  | none => f

def color (palette : NodeSet) (g : Graph) : Coloring :=
  (select palette.size g).foldr (color1 palette g) ∅
def coloring_ok (palette : NodeSet) (g : Graph) (f : Coloring) : Prop :=
  ∀ i j, j ∈ adj g i →
    (∀ ci, f.get? i = some ci → ci ∈ palette) ∧
    (∀ ci cj, f.get? i = some ci → f.get? j = some cj → ci ≠ cj)

-- (** **** Exercise: 2 stars, standard (adj_ext) *)
-- **** 연습문제: 별 2개, 표준 (adj_ext)
-- Lemma adj_ext: forall g i j, E.eq i j -> S.eq (adj g i) (adj g j).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (in_colors_of_1) *)
-- **** 연습문제: 별 3개, 표준 (in_colors_of_1)
-- Lemma in_colors_of_1:
--   forall i s f c, S.In i s -> M.find i f = Some c -> S.In c (colors_of f s).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 

theorem adj_ext (g : Graph) (i j : Node) : i = j → adj g i = adj g j := by sorry
theorem in_colors_of_1 (i : Node) (s : NodeSet) (f : Coloring) (c : Node) :
    i ∈ s → f.get? i = some c → c ∈ colors_of f s := by sorry

-- (** **** Exercise: 4 stars, standard (color_correct) *)
-- **** 연습문제: 별 4개, 표준 (color_correct)
-- Theorem color_correct:
--   forall palette g,
--        no_selfloop g ->
--        undirected g ->
--        coloring_ok palette g (color palette g).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 

theorem color_correct (palette : NodeSet) (g : Graph) :
    undirected g → no_selfloop g → coloring_ok palette g (color palette g) := by sorry

-- (** That concludes the proof that the algorithm is correct. *)
-- 이로써 알고리즘의 정확성 증명이 끝났다.
-- 
-- (* ################################################################# *)
-- (** * Trying Out the Algorithm on an Actual Test Case *)
-- * 예제 그래프에 알고리즘 적용하기
-- 
-- Local Open Scope positive.
-- (* now 1,2,3, etc. are notation for [positive] numbers. *)
-- 이제 1, 2, 3 등의 숫자는 [positive] 타입의 수를 나타낸다.
-- (* Let's use only three colors *)
-- 색을 세 개만 사용해 보자.
-- Definition palette: S.t := fold_right S.add S.empty [1; 2; 3].
-- 
-- Definition add_edge (e: (E.t*E.t)) (g: graph) : graph :=
--  M.add (fst e) (S.add (snd e) (adj g (fst e)))
--   (M.add (snd e) (S.add (fst e) (adj g (snd e))) g).
-- 
-- Definition mk_graph (el: list (E.t*E.t)) :=
--   fold_right add_edge (M.empty _) el.
-- 
-- Definition G :=
--     mk_graph [ (5,6); (6,2); (5,2); (1,5); (1,2); (2,4); (1,4)].
-- 
-- Compute (S.elements (Mdomain G)). (* = [4; 2; 6; 1; 5] *)
-- 

def palette : NodeSet := Std.TreeSet.ofList [1,2,3] compareNode
def add_edge (e : Node × Node) (g : Graph) : Graph :=
  (g.insert e.2 ((adj g e.2).insert e.1)).insert e.1 ((adj g e.1).insert e.2)
def mk_graph (edges : List (Node × Node)) : Graph := edges.foldr add_edge ∅
def G := mk_graph [(5,6),(6,2),(5,2),(1,5),(1,2),(2,4),(1,4)]

-- Compute (M.elements (color palette G)). (* = [(4, 1); (2, 3); (6, 2); (1, 2); (5, 1)] *)
-- 
-- (** That is our graph coloring:  Node [4] is colored with color [1], node [2] with color [3],
--   nodes [6] and [1] with [2], and node [5] with color [1]. *)
-- 색칠 결과를 읽어 보자. 정점 [4]와 [5]는 색 [1], 정점 [2]는 색 [3], 정점 [6]과 [1]은 색 [2]를
-- 받았다.
-- 
-- 
-- (* 2026-08-24 09:43 *)

end VFA.Color
