import Std

/-!
# 그래프 색칠

필수 읽을거리: Andrew W. Appel, _Kempe's graph-coloring algorithm_, 2016.

권장 읽을거리: Sandrine Blazy, Benoit Robillard, Andrew W. Appel, _Formal Verification of Coalescing
Graph-Coloring Register Allocation_. ESOP 2010(제19회 유럽 프로그래밍 심포지엄), 145–164쪽, 2010년 3월.

무방향 그래프를 색칠한다는 것은 간선으로 직접 연결된 두 정점의 색이 서로 다르도록 각 정점에 색을 배정한다는
뜻이다. 그래프의 색수는 이렇게 색칠하는 데 필요한 색의 최소 개수다. 그래프 색칠은 NP-완전 문제여서 일반적인 경우에
쓸 다항 시간 알고리즘이 알려져 있지 않다. 그렇다고 컴파일러의 레지스터 할당 같은 응용에서 색칠을 외면할 수는 없다.
그래서 특정 부류의 그래프에서만 모든 정점을 색칠하거나 일부 정점을 남겨 두는 불완전한 알고리즘을 흔히 쓴다. 중요한
응용에서도 이 정도면 충분한 경우가 많다.

이 장에서는 그래프에 K개의 색을 배정하는 켐프의 알고리즘을 살펴본다. 앨프리드 켐프는 1879년 모든 평면 그래프를 네
가지 색으로 칠할 수 있다는 4색 정리를 증명하려고 이 알고리즘을 고안했다. 그 증명에는 오류가 있었지만 알고리즘은
살아남았다. 1976년에 성공한 4색 정리의 증명에는 이를 크게 변형한 방법이 쓰였고, 1979년에는 그레고리 체이틴이
레지스터 할당에 맞게 바꿨다. 여기서 정확성을 증명할 대상은 이 켐프–체이틴 알고리즘이다.

무방향 그래프를 K개의 색으로 칠하되 일부 정점은 칠하지 않고 남겨 둘 수 있는 프로그램을 구현한다. 레지스터 할당에서
정점은 프로그램의 변수, 색은 레지스터, 간선은 간섭 제약을 나타낸다. 간선으로 연결된 변수는 같은 레지스터를 쓸 수
없다. 색을 받지 못한 변수는 레지스터 대신 메모리에 저장하는데 이를 스필(spill)이라고 한다. 가능한 한 적은 변수를
스필하고 싶지만 이 목표까지 정형 명세에 넣지는 않는다.

이 실습에서는 단순한 알고리즘을 쓴다. 앞서 인용한 Blazy 등의 프로그램은 레지스터 병합으로 할당 결과를 개선하고 작업
목록으로 실행 속도를 높이는 등 여러 면에서 더 정교하다.

여기서도 무방향 그래프와 인접 정점 집합 등을 나타낼 때는 효율적인 자료구조를 사용한다.
-/

namespace VFA.Color

/-!
## 준비: 그래프 표현하기

`Trie` 장에서는 양의 이진수를 키로 쓰는 효율적인 맵, 즉 조회 테이블을 만들었다. 여기서는 그 대신 `Std` 라이브러리의
맵을 사용한다. `Std.TreeMap α β cmp`는 비교 함수 `cmp : α → α → Ordering`으로 키의 순서를 정하는 균형 탐색
트리다. 이 맵은 부분 함수를 나타낸다. 즉 키를 조회하면 `Option β`를 얻는다.

키의 집합을 효율적으로 다루는 `Std.TreeSet α cmp`도 사용한다. 개념적으로는 키를 `Unit`에 대응시키는 맵으로 볼 수
있다. `none`은 키가 없다는 뜻이고 `some ()`은 있다는 뜻이다.

그래프의 정점에는 1, 2, 3과 같은 수로 이름을 붙인다.
-/

abbrev Node := Nat

/-!
정점에는 어떤 전순서를 써도 된다. 여기서는 보통의 대소 관계가 아니라 이진 트라이가 키를 배치하는 순서를 쓴다. 짝수
부분 트리, 루트, 홀수 부분 트리의 순서다. 함수 `trieKey`는 수의 이진 숫자를 하위 비트부터 늘어놓되 숫자 0은 0으로,
숫자 1은 2로 쓰고 맨 끝에는 1을 쓴다. 이 리스트들을 사전식으로 비교하면 바로 그 순서가 된다.

`(n + 2) / 2`는 `n + 2`의 부분항이 아니므로 `trieKey`는 구조 재귀가 아니다. 그래서 무엇이 작아지는지를
`termination_by`로, 그 증명을 `decreasing_by`로 알려 준다.
-/

def trieKey : Nat → List Nat
  | 0 => []
  | 1 => [1]
  | n + 2 => (if n % 2 = 0 then 0 else 2) :: trieKey ((n + 2) / 2)
termination_by n => n
decreasing_by omega

def compareNode (x y : Node) : Ordering := compare (trieKey x) (trieKey y)

#eval [2, 9, 3].map trieKey
-- ==> [[0, 1], [2, 0, 0, 1], [2, 1]]

/-!
이제 정점의 집합과, 정점에서 임의의 타입으로 가는 맵에 이름을 붙인다.
-/

abbrev NodeSet := Std.TreeSet Node compareNode
abbrev NodeMap (α : Type) := Std.TreeMap Node α compareNode

/-!
## 집합과 맵에 관한 보조정리

그래프 색칠 알고리즘을 다루려면 "유한 맵에서 키와 값의 대응 한 개를 지우면 정의역의 원소 수가 줄어든다" 같은
보조정리가 필요하다. 당연해 보여도 증명하려면 몇 가지 정의와 보조정리를 준비해야 한다.

`Std`에는 `TreeSet`과 `TreeMap`에 관해 이미 증명된 보조정리가 많다. 거의 모든 보조정리는 비교 함수가 제대로 된
것이라는 증명을 타입 클래스로 요구한다. `Std.TransCmp compareNode`는 `compareNode`가 추이적이고 두 인수를 바꾸면
`lt`와 `gt`도 서로 바뀐다는 뜻이다. `Std.LawfulEqCmp compareNode`는 같은 정점에 대해서만 `eq`를 답한다는 뜻이다. 앞의
성질은 `List Nat`의 순서에서 물려받는다. 뒤의 성질을 보이려면 서로 다른 정점의 `trieKey`가 서로 다르다는 사실이
필요하다. 이 증명들은 건너뛰어도 된다.
-/

theorem trieKey_injective : ∀ x y : Nat, trieKey x = trieKey y → x = y := by
  intro x
  induction x using trieKey.induct with
  | case1 => intro y h; unfold trieKey at h; split at h <;> simp_all
  | case2 => intro y h; unfold trieKey at h; split at h <;> simp_all <;> (split at h <;> simp_all)
  | case3 n ih =>
    intro y h
    match y with
    | 0 => simp [trieKey] at h
    | 1 => simp only [trieKey, List.cons.injEq] at h; have := h.1; split at this <;> simp at this
    | m + 2 =>
      simp only [trieKey, List.cons.injEq] at h
      have h2 := ih _ h.2
      have h1 := h.1
      show n + 2 = m + 2
      split at h1 <;> split at h1 <;> first | omega | simp at h1

local instance compareNode_trans : Std.TransCmp compareNode where
  eq_swap := Std.OrientedCmp.eq_swap (cmp := (compare : List Nat → List Nat → Ordering))
  isLE_trans := Std.TransCmp.isLE_trans (cmp := (compare : List Nat → List Nat → Ordering))

local instance compareNode_lawfulEq : Std.LawfulEqCmp compareNode where
  compare_self := Std.ReflCmp.compare_self (cmp := (compare : List Nat → List Nat → Ordering))
  eq_of_compare h := trieKey_injective _ _ (Std.LawfulEqCmp.eq_of_compare (cmp := (compare : List Nat → List Nat → Ordering)) h)

/-!
이 순서를 관계로 쓴 것이 `NodeLT`다. `NodeLT`는 비반사적이고 추이적인 엄격 순서이며, 인수를 같은 값으로 바꿔도
결과가 동치다. `Std`의 보조정리는 `compareNode x y = .lt`로 말하므로 둘 사이는 `compareNode_eq_lt`로 옮긴다.
-/

def NodeLT (a b : Node) := trieKey a < trieKey b

theorem compareNode_eq_lt (x y : Node) : compareNode x y = .lt ↔ NodeLT x y :=
  Std.compare_eq_lt

theorem lt_strict : (∀ n : Node, ¬ NodeLT n n) ∧
    (∀ i j k : Node, NodeLT i j → NodeLT j k → NodeLT i k) :=
  ⟨fun n => List.lt_irrefl (trieKey n), fun _ _ _ => List.lt_trans⟩

theorem lt_proper {a a' b b' : Node} (ha : a = a') (hb : b = b') :
    NodeLT a b ↔ NodeLT a' b' := by subst a'; subst b'; rfl

/-!
맵의 정의역은 조회 결과가 `some _`인 키들의 집합이다. 이를 계산하려면 맵에 든 `(키, 값)` 쌍을 키의 오름차순으로
나열하는 `toList`를 쓴다. 각 쌍의 첫 번째 성분만 뽑아 `Std.TreeSet.ofList`로 집합에 모은다.
-/

def Mdomain (m : NodeMap α) : NodeSet := Std.TreeSet.ofList (m.toList.map Prod.fst) compareNode

/-!
예를 들어 정점을 정점 집합에 대응시키는 맵을 만들자. 정점 3, 9, 2에는 각각 빈 집합을 대응시키고 다른 정점은 맵에
넣지 않는다.
-/

def example_map : NodeMap NodeSet := Std.TreeMap.ofList [(3,∅),(9,∅),(2,∅)] compareNode

/-!
원소는 트라이 순서로 나온다. 여기서 `rfl`과 옵션 없는 `decide`는 트리 연산과 `trieKey`를 끝까지 펼치지 못해
실패한다. `decide +kernel`은 계산 전체를 Lean 커널에 맡기며, 커널은 이 계산을 할 수 있다.
-/

theorem domain_example_map : (Mdomain example_map).toList = [2, 9, 3] := by decide +kernel

/-!
### equivlistA

두 리스트 `al`, `bl`이 원소의 순서에 관계없이 같은 원소를 담았다고 하자. 이를 식으로 쓰면 `∀ x, x ∈ al ↔ x ∈ bl`이다.
이 정의에서는 같은 원소가 `al`과 `bl`에 서로 다른 횟수만큼 나타나도 된다. 이런 두 리스트를 동치라고 한다.

이를 일반화할 수 있다. `x ∈ al`은 값 `x`가 리스트 `al`에 들어 있다는 뜻이다. 이번에는 원소 타입에서 다른 동치 관계를
골라 보자. `InA r x al`은 `al`의 원소 중 `r`에 따라 `x`와 동치인 것이 있다는 뜻이다. `equivlistA r al bl`은 `r`을
기준으로 볼 때 리스트 `al`과 `bl`에 들어 있는 원소들의 집합이 같다는 뜻이다.
-/

def InA (r : α → α → Prop) (x : α) (xs : List α) := ∃ y ∈ xs, r x y
def equivlistA (r : α → α → Prop) (xs ys : List α) := ∀ x, InA r x xs ↔ InA r x ys

/-!
예를 들어 보자.
-/

def same_mod_10 (i j : Nat) := i % 10 = j % 10
example : InA same_mod_10 27 [3,17,2] := ⟨17,by decide,rfl⟩

theorem equivlistA_example : equivlistA same_mod_10 [3,17] [7,3,27] := by
  intro x
  simp [InA, same_mod_10] <;> omega

/-!
### 원소가 같은 정렬된 리스트

리스트 `al`, `bl`이 동치라고 하자. 원소의 동치 관계 `r`을 기준으로 같은 원소들을 담고 있지만 순서와 중복 횟수는 다를
수 있다. 이것이 `equivlistA r al bl`이다.

이번에는 `al`과 `bl`이 모두 `r`과 양립하는 엄격 순서로 정렬되어 있다고 하자. 그러면 두 리스트에서 같은 위치의 원소가
각각 `r`로 동치여야 한다.

간단히 `r`이 보통의 등호라고 생각해 보자. `al`과 `bl`에 같은 원소가 들어 있고 두 리스트 모두 엄격한 오름차순으로
정렬되어 있으면 두 리스트는 같다. 여기서 정렬 기준은 '작거나 같다'가 아니라 '작다'다. Lean에서 'lt로 정렬되어 있다'는
`l.Pairwise lt`로 쓴다. 각 원소가 그 뒤에 오는 모든 원소와 `lt`로 이어진다는 뜻이다. 다음은 보통의 등호에 대한
정리다.
-/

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

/-!
일반적인 정리를 쓰려면 관계를 기준으로 한 리스트의 동등성이 필요하다. `EqListA r xs ys`는 `xs`와 `ys`의 길이가 같고
같은 위치의 원소끼리 `r`로 이어진다는 뜻이다.
-/

inductive EqListA (r : α → α → Prop) : List α → List α → Prop where
  | nil : EqListA r [] []
  | cons : r x y → EqListA r xs ys → EqListA r (x :: xs) (y :: ys)

/-!
`r`은 반사성, 대칭성, 추이성을 갖는 동치 관계이고, `lt`는 비반사성과 추이성을 갖는 엄격 순서라고 하자. 두 관계가
양립한다는 뜻은 `r x x'`와 `r y y'`가 성립하면 `lt x y ↔ lt x' y'`도 성립한다는 것이다. 이때 `l`과 `l'`이 모두 `lt`로
정렬되어 있고 두 리스트에 동치인 원소 집합이 들어 있으면, `l`과 `l'`의 같은 위치에 있는 원소들이 차례로 동치다. 이
증명은 건너뛰어도 된다.
-/

theorem SortA_equivlistA_eqlistA (r lt : α → α → Prop) (hr : Equivalence r)
    (irrefl : ∀ x, ¬ lt x x) (trans : ∀ x y z, lt x y → lt y z → lt x z)
    (compat : ∀ x x' y y', r x x' → r y y' → (lt x y ↔ lt x' y'))
    (l l' : List α) (hl : l.Pairwise lt) (hl' : l'.Pairwise lt) (h : equivlistA r l l') :
    EqListA r l l' := by
  induction l generalizing l' with
  | nil =>
    cases l' with
    | nil => exact .nil
    | cons b bs =>
      obtain ⟨y, hy, _⟩ := (h b).mpr ⟨b, by simp, hr.refl b⟩
      simp at hy
  | cons a as ih =>
    cases l' with
    | nil =>
      obtain ⟨y, hy, _⟩ := (h a).mp ⟨a, by simp, hr.refl a⟩
      simp at hy
    | cons b bs =>
      rw [List.pairwise_cons] at hl hl'
      have hab : r a b := by
        obtain ⟨y, hy, ray⟩ := (h a).mp ⟨a, by simp, hr.refl a⟩
        obtain ⟨z, hz, rbz⟩ := (h b).mpr ⟨b, by simp, hr.refl b⟩
        rcases List.mem_cons.mp hy with rfl | hy
        · exact ray
        rcases List.mem_cons.mp hz with rfl | hz
        · exact hr.symm rbz
        have ba := (compat _ _ _ _ (hr.refl b) ray).mpr (hl'.1 y hy)
        have ab := (compat _ _ _ _ (hr.refl a) rbz).mpr (hl.1 z hz)
        exact absurd (trans _ _ _ ab ba) (irrefl a)
      refine .cons hab (ih bs hl.2 hl'.2 fun x => ⟨?_, ?_⟩)
      · rintro ⟨y, hy, rxy⟩
        obtain ⟨z, hz, rxz⟩ := (h x).mp ⟨y, by simp [hy], rxy⟩
        rcases List.mem_cons.mp hz with rfl | hz
        · have : r a y := hr.trans hab (hr.trans (hr.symm rxz) rxy)
          exact absurd ((compat _ _ _ _ this (hr.refl y)).mp (hl.1 y hy)) (irrefl y)
        · exact ⟨z, hz, rxz⟩
      · rintro ⟨y, hy, rxy⟩
        obtain ⟨z, hz, rxz⟩ := (h x).mpr ⟨y, by simp [hy], rxy⟩
        rcases List.mem_cons.mp hz with rfl | hz
        · have : r b y := hr.trans (hr.symm hab) (hr.trans (hr.symm rxz) rxy)
          exact absurd ((compat _ _ _ _ this (hr.refl y)).mp (hl'.1 y hy)) (irrefl y)
        · exact ⟨z, hz, rxz⟩

/-!
집합과 맵의 키는 `Node`이고, 여기서 동치 관계는 보통의 등호다. 이때 `EqListA Eq xs ys`는 `xs = ys`와 같은 뜻이다.
-/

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

/-!
이제 `xs`와 `ys`가 모두 정렬되어 있고 같은 원소를 담고 있으면 두 리스트가 같다는 정리를 쓸 수 있다.
-/

theorem SortE_equivlistE_eqlistE (xs ys : List Node)
    (hx : xs.Pairwise NodeLT) (hy : ys.Pairwise NodeLT) (h : equivlistA Eq xs ys) :
    xs = ys := by
  apply sorted_ext lt_strict.1 (fun _ _ hxy => List.lt_asymm hxy) hx hy
  simpa [equivlistA, InA] using h

/-!
정렬된 리스트 `l`에 `List.filter`를 적용해 `f`가 `false`인 원소를 제거해도 남은 원소의 순서는 바뀌지 않으므로 여전히
정렬되어 있다.
-/

theorem filter_sortE (f : Node → Bool) (l : List Node) :
    l.Pairwise NodeLT → (l.filter f).Pairwise NodeLT := List.Pairwise.filter f

/-!
### `erase`와 `toList`

`Std.TreeSet`은 다음 두 함수를 제공한다.
-/

#check (Std.TreeSet.erase : NodeSet → Node → NodeSet)
#check (Std.TreeSet.toList : NodeSet → List Node)

/-!
### 연습문제: 별 3개, 표준 (Sremove_elements)

곧 `erase`와 `toList` 사이의 다음 관계를 사용하게 된다. `i`가 집합 `s`에 속할 때, `s.erase i`의 원소 목록은
`s.toList`에서 `i`만 걸러 낸 리스트와 같다. 직접 증명하라.

먼저 몸풀기로, 정점에 대한 모든 함수가 등호를 존중함을 보여라.
-/

theorem Proper_eq_eq (f : Node → Bool) (i j : Node) : i = j → f i = f j := by sorry

/-!
본 보조정리에는 `SortE_equivlistE_eqlistE`를 적용하라. 그러면 목표 세 개가 남는다.

  - `(s.erase i).toList`가 정렬되어 있다는 목표에는 `Std.TreeSet.ordered_toList`를 쓴다. `NodeLT`로 옮길 때는
    `compareNode_eq_lt`를 쓴다. (`List.Pairwise.imp`는 모든 쌍에 함의를 적용한다.)
  - 걸러 낸 리스트가 정렬되어 있다는 목표에는 `filter_sortE`를 쓴다.
  - 두 리스트의 원소가 같다는 목표에서는 원소 `j`를 도입하고 `j = i`인 경우와 `j ≠ i`인 경우를 살핀다.
    `Std.TreeSet.mem_toList`, `Std.TreeSet.mem_erase`, `List.mem_filter`가 필요하다.
-/

theorem Sremove_elements (i : Node) (s : NodeSet) : i ∈ s →
    (s.erase i).toList = s.toList.filter (· != i) := by sorry

/-!
### (키, 값) 쌍의 리스트

정점을 타입 `α`의 값에 대응시키는 유한 맵 `NodeMap α`에 `toList`를 적용하면 `Node × α` 타입의 쌍으로 이루어진
리스트를 얻는다.
-/

#check (Std.TreeMap.toList : NodeMap NodeSet → List (Node × NodeSet))

/-!
### 연습문제: 별 2개, 표준 (InA_map_fst_key)

쌍의 리스트에 관한 간단한 보조정리부터 시작하자. `l : List (Node × α)`일 때 `j`가 `l.map Prod.fst`에 속할
필요충분조건은 어떤 `e`에 대해 `(j,e)`가 `l`에 속한다는 것이다.
-/

theorem InA_map_fst_key (j : Node) (l : List (Node × α)) :
    j ∈ l.map Prod.fst ↔ ∃ e, (j,e) ∈ l := by sorry

/-!
### 연습문제: 별 3개, 표준 (Sorted_lt_key)

맵의 `toList`에 들어 있는 쌍들은 첫 번째 값만 `compareNode`로 비교해 정렬한 것이다. 따라서 쌍의 리스트가 이런 뜻으로
정렬되어 있을 필요충분조건은 각 쌍의 첫 번째 값으로 만든 리스트가 `compareNode`에 대해 정렬되어 있는 것이다.
-/

theorem Sorted_lt_key (l : List (Node × α)) :
    l.Pairwise (fun x y => compareNode x.1 y.1 = .lt) ↔
    (l.map Prod.fst).Pairwise (fun x y => compareNode x y = .lt) := by sorry

/-!
### 원소 수

집합의 크기(cardinality)는 서로 다른 원소의 수다. 유한 맵의 크기는 그 정의역에 속한 키의 수다. 둘 다 `size`로 구한다.

### 연습문제: 별 4개, 표준 (cardinal_map)

맵의 모든 값에 함수를 적용해도 크기는 바뀌지 않는다. 아래 식의 좌변은 쌍을 나열하고 각 값에 `f`를 적용한 다음 맵을
새로 만든다.

힌트: 이 정리를 증명할 때 아래 보조정리들을 사용했다. 다른 방법으로 증명해도 된다.
-/

#check @Std.TreeMap.size_ofList
#check @Std.TreeMap.length_toList
#check @Std.TreeMap.distinct_keys_toList
#check @List.length_map
#check @List.pairwise_map

theorem cardinal_map (f : α → β) (g : NodeMap α) :
    (Std.TreeMap.ofList (g.toList.map (fun (k,v) => (k,f v))) compareNode : NodeMap β).size = g.size := by sorry

/-!
### 연습문제: 별 4개, 표준 (Sremove_cardinal_less)

먼저 `← Std.TreeSet.length_toList`로 두 크기를 리스트의 길이로 바꾸고, 이어서 `Sremove_elements`를 사용하라.
-/

theorem Sremove_cardinal_less (i : Node) (s : NodeSet) : i ∈ s → (s.erase i).size < s.size := by sorry

/-!
`SortA_equivlistA_eqlistA`는 서로 양립하는 임의의 동치 관계와 엄격 순서에 적용할 수 있다. 여기서는 쌍의 리스트에 맞춘
특수한 경우를 살펴본다. 동치 관계는 쌍의 등호이고 순서는 키만 비교한다. 이 순서도 등호를 존중한다.
-/

theorem specialize_SortA_equivlistA_eqlistA (xs ys : List (Node × α))
    (hx : xs.Pairwise (fun a b => NodeLT a.1 b.1)) (hy : ys.Pairwise (fun a b => NodeLT a.1 b.1))
    (h : equivlistA Eq xs ys) : xs = ys := by
  apply sorted_ext (fun a => lt_strict.1 a.1)
    (fun _ _ hab => List.lt_asymm hab) hx hy
  simpa [equivlistA, InA] using h

theorem Proper_eq_key_elt (x x' y y' : Node × α) (hx : x = x') (hy : y = y') :
    NodeLT x.1 y.1 ↔ NodeLT x'.1 y'.1 := by subst x'; subst y'; rfl

/-!
### 연습문제: 별 4개, 표준 (Mremove_elements)

힌트:
-/

#check @specialize_SortA_equivlistA_eqlistA
#check @Std.TreeMap.ordered_keys_toList
#check @Std.TreeMap.mem_toList_iff_getElem?_eq_some
#check @Std.TreeMap.getElem?_erase
#check @List.Pairwise.filter
#check @List.mem_filter

theorem Mremove_elements (i : Node) (s : NodeMap α) : i ∈ s →
    (s.erase i).toList = s.toList.filter (fun p => p.1 != i) := by sorry

/-!
### 연습문제: 별 3개, 표준 (Mremove_cardinal_less)

`Sremove_cardinal_less`를 증명했다면 그 풀이에서 이번 문제의 실마리를 찾아보라.
-/

theorem Mremove_cardinal_less (i : Node) (s : NodeMap α) : i ∈ s → (s.erase i).size < s.size := by sorry

/-!
### 연습문제: 별 2개, 표준 (two_little_lemmas)
-/

theorem fold_right_rev_left (f : α → β → α) (l : List β) (i : α) :
    l.foldl f i = l.reverse.foldr (fun x y => f y x) i := by sorry
theorem Snot_in_empty (n : Node) : n ∉ (∅ : NodeSet) := by sorry

/-!
### 연습문제: 별 3개, 표준 (Sin_domain)

`Mdomain`의 정의를 다룰 때는 `Std.TreeSet.mem_ofList`, `Std.TreeMap.map_fst_toList_eq_keys`, `Std.TreeMap.mem_keys`
정리가 유용하다.
-/

theorem Sin_domain (n : Node) (g : NodeMap α) : n ∈ Mdomain g ↔ n ∈ g := by sorry

/-!
## 그래프 색칠 프로그램

그래프는 각 정점을 이웃 정점의 집합 `adj g i`에 대응시킨다. 우리가 다루려는 그래프는 무방향이고, 정점에서 자기
자신으로 가는 간선이 없다.
-/

abbrev Graph := NodeMap NodeSet
def adj (g : Graph) (i : Node) : NodeSet := (g.get? i).getD ∅
def undirected (g : Graph) := ∀ i j, j ∈ adj g i → i ∈ adj g j
def no_selfloop (g : Graph) := ∀ i, i ∉ adj g i
def nodes (g : Graph) := Mdomain g
def subset_nodes (p : Node → NodeSet → Bool) (g : Graph) : NodeSet :=
  Mdomain (g.filter p)

/-!
정점의 인접 정점 수가 `k`보다 작으면 그 정점의 차수가 낮다고 한다.
-/

def low_deg (k : Nat) (_ : Node) (neighbors : NodeSet) := decide (neighbors.size < k)

/-!
그래프에서 정점을 제거할 때는 그 정점의 항목을 지우고, 다른 모든 정점의 인접 집합에서도 지운다.
-/

def remove_node (n : Node) (g : Graph) : Graph :=
  Std.TreeMap.ofList (((g.erase n).toList).map (fun (i,s) => (i,s.erase n))) compareNode

/-!
### 종료를 보장하는 증명

알고리즘을 정의하려면 먼저 종료에 필요한 보조정리를 증명해야 한다.

### 연습문제: 별 3개, 표준 (subset_nodes_sub)
-/

theorem subset_nodes_sub (p : Node → NodeSet → Bool) (g : Graph) :
    ∀ i ∈ subset_nodes p g, i ∈ nodes g := by sorry

/-!
### 연습문제: 별 3개, 표준 (select_terminates)

집합에서 정점 하나를 고를 때는 `toList`의 첫 원소를 쓴다. 집합이 비었으면 고를 것이 없다.
-/

theorem select_terminates (k : Nat) (g : Graph) (n : Node)
    (h : (subset_nodes (low_deg k) g).toList.head? = some n) :
    (remove_node n g).size < g.size := by sorry

/-!
### 알고리즘의 나머지 부분

`select k g`는 차수가 낮은 정점이 없어질 때까지 그런 정점을 하나씩 그래프에서 꺼내고, 꺼낸 정점의 리스트를 돌려준다.
재귀 호출의 인수 `remove_node n g`는 `g`의 부분항이 아니므로 구조 재귀가 아니다. 그 대신 `termination_by`로 측도
`g.size`를 정하고, 재귀 호출에서 측도가 작아진다는 것을 `decreasing_by`로 증명한다. 이 증명에는 `n`이 어디에서
나왔는지에 관한 정보가 필요하다. 그래서 `match h : ...`라고 써서, 매칭 대상과 패턴 `some n`이 같다는 등식에 `h`라는
이름을 붙인다.
-/

def select (k : Nat) (g : Graph) : List Node :=
  match h : (subset_nodes (low_deg k) g).toList.head? with
  | none => []
  | some n => n :: select k (remove_node n g)
termination_by g.size
decreasing_by exact select_terminates k g _ h

/-!
정초 재귀로 정의한 함수는 `rfl`로 펼쳐지지 않는다. 증명에서 `select`를 펼치려면 `rw [select]`를 쓴다. 실행에는 문제가
없다. 컴파일러는 종료 증명을 무시한다.

색칠은 정점을 색에 대응시키는 맵이고, 색의 이름도 수로 붙인다. `colors_of f s`는 `f`가 `s`의 정점들에 준 색의
집합이다. `color1`은 정점 하나를 색칠한다. 팔레트에서 이웃 정점이 쓰지 않은 색을 고르고, 그런 색이 없으면 그 정점을
칠하지 않고 둔다. `color`는 고른 정점의 리스트를 오른쪽에서 왼쪽으로 처리하므로 마지막에 제거한 정점을 가장 먼저
칠한다. 어떤 정점의 차례가 되었을 때 이미 색을 받은 이웃은 그 정점을 제거하던 순간 그래프에 남아 있던 이웃들
가운데 있고, 그 수는 `k`보다 작다.
-/

abbrev Coloring := NodeMap Node

def colors_of (f : Coloring) (s : NodeSet) : NodeSet :=
  Std.TreeSet.ofList (s.toList.filterMap (fun n => f.get? n)) compareNode

def color1 (palette : NodeSet) (g : Graph) (n : Node) (f : Coloring) : Coloring :=
  match (palette.diff (colors_of f (adj g n))).toList.head? with
  | some c => f.insert n c
  | none => f

def color (palette : NodeSet) (g : Graph) : Coloring :=
  (select palette.size g).foldr (color1 palette g) ∅

/-!
## 알고리즘의 정확성 증명

`color`가 내놓는 모든 색칠 결과가 간섭 제약을 지킨다는 것을 보이려 한다. 이 성질을 `coloring_ok`라고 부른다.
-/

def coloring_ok (palette : NodeSet) (g : Graph) (f : Coloring) : Prop :=
  ∀ i j, j ∈ adj g i →
    (∀ ci, f.get? i = some ci → ci ∈ palette) ∧
    (∀ ci cj, f.get? i = some ci → f.get? j = some cj → ci ≠ cj)

/-!
(`Std`의 보조정리는 대부분 `f.get? i`가 아니라 `f[i]?` 표기로 쓰여 있다. 둘은 같으며
`Std.TreeMap.get?_eq_getElem?`으로 바꿔 쓸 수 있다.)

### 연습문제: 별 2개, 표준 (adj_ext)
-/

theorem adj_ext (g : Graph) (i j : Node) : i = j → adj g i = adj g j := by sorry

/-!
### 연습문제: 별 3개, 표준 (in_colors_of_1)
-/

theorem in_colors_of_1 (i : Node) (s : NodeSet) (f : Coloring) (c : Node) :
    i ∈ s → f.get? i = some c → c ∈ colors_of f s := by sorry

/-!
### 연습문제: 별 4개, 표준 (color_correct)
-/

theorem color_correct (palette : NodeSet) (g : Graph) :
    undirected g → no_selfloop g → coloring_ok palette g (color palette g) := by sorry

/-!
이로써 알고리즘의 정확성 증명이 끝났다.

## 예제 그래프에 알고리즘 적용하기

색을 세 개만 사용해 보자.
-/

def palette : NodeSet := Std.TreeSet.ofList [1,2,3] compareNode

/-!
간선의 리스트로 그래프를 만든다. 간선마다 양쪽 방향을 모두 추가한다.
-/

def add_edge (e : Node × Node) (g : Graph) : Graph :=
  (g.insert e.2 ((adj g e.2).insert e.1)).insert e.1 ((adj g e.1).insert e.2)
def mk_graph (edges : List (Node × Node)) : Graph := edges.foldr add_edge ∅
def G := mk_graph [(5,6),(6,2),(5,2),(1,5),(1,2),(2,4),(1,4)]

#eval (Mdomain G).toList
-- ==> [4, 2, 6, 1, 5]

/-!
`select_terminates`를 증명하기 전에는 `color`를 실행할 때 `#eval!`을 써야 한다. `#eval`은 `sorry`에 의존하는 식을
계산하지 않는다. 그 연습문제와 거기에 쓰이는 연습문제를 풀고 나면 `#eval`로도 실행된다.
-/

#eval! (color palette G).toList
-- ==> [(4, 2), (2, 3), (6, 1), (1, 1), (5, 2)]

/-!
색칠 결과를 읽어 보자. 정점 4와 5는 색 2, 정점 2는 색 3, 정점 6과 1은 색 1을 받았다.
-/

end VFA.Color
