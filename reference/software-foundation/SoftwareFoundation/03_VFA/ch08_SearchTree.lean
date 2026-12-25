import Std
import SoftwareFoundation.«03_VFA».ch07_Maps

namespace VFA.SearchTree

/-!
# 이진 탐색 트리

지금까지 `Lists`에서는 리스트로, `Maps`에서는 고차 함수로 맵을 구현했다. 두 방식 모두 단순하지만 비효율적이다.
주어진 키의 값을 조회할 때 최악의 경우에도 평균적으로도 키와 값의 쌍 수에 비례하는 시간이 걸린다.

키 타입에 전순서가 있어 일관된 `<` 비교를 할 수 있다면 이진 탐색 트리(BST)로 맵을 구현할 수 있다. BST에서 삽입과
조회에 걸리는 시간은 트리 높이에 비례한다. 따라서 트리의 균형이 잘 잡혀 있으면 두 연산 모두 로그 시간이 걸린다.

BST가 잘 기억나지 않거나 본 지 오래되었다면 위키백과나 자료구조 교과서를 참고하라. 예를 들어 다음 두 자료가
있다.

  - Sedgewick과 Wayne, _Algorithms, Fourth Edition_, 3.2절. Addison Wesley, 2011.
  - Cormen, Leiserson, Rivest, _Introduction to Algorithms, 3rd Edition_, 12장. MIT Press, 2009.
-/

/-!
## 이진 탐색 트리 구현

여기서는 BST의 키 타입으로 `Nat`을 사용한다. 전순서 `≤`가 있고 관련 정리와 자동화도 풍부하기 때문이다.
-/

abbrev Key := Nat

/-!
`.empty`는 빈 맵이다. `.node l k v r`은 `l`과 `r`에 들어 있는 모든 대응에 `k`와 `v`의 대응을 더한 맵이다. 한 맵에서
같은 키에 두 번 이상 값을 대응시킬 수는 없다.
-/

inductive Tree (α : Type) where
  | empty
  | node (left : Tree α) (key : Key) (value : α) (right : Tree α)
  deriving Repr, DecidableEq
open Tree

/-!
다음 트리를 예로 들자.

```
      4 -> "four"
      /        \
     /          \
  2 -> "two"   5 -> "five"
```
-/

def ex_tree : Tree String := .node (.node .empty 2 "two" .empty) 4 "four" (.node .empty 5 "five" .empty)

/-!
`empty_tree`에는 키와 값의 대응이 하나도 없다.
-/

def empty_tree : Tree α := .empty

/-!
`bound k t`는 `t`에 키 `k`가 등록되어 있는지를 나타낸다.
-/

def bound (k : Key) : Tree α → Bool
  | .empty => false
  | .node l x _ r => if k < x then bound k l else if x < k then bound k r else true

/-!
`lookup d k t`는 `t`에서 키 `k`에 대응하는 값을 반환한다. 해당 키가 없으면 기본값 `d`를 반환한다.
-/

def lookup (d : α) (k : Key) : Tree α → α
  | .empty => d
  | .node l x v r => if k < x then lookup d k l else if x < k then lookup d k r else v

/-!
`insert k v t`는 `t`에 키 `k`와 값 `v`의 대응을 넣은 맵이다.
-/

def insert (k : Key) (v : α) : Tree α → Tree α
  | .empty => .node .empty k v .empty
  | .node l x w r =>
    if k < x then .node (insert k v l) x w r
    else if x < k then .node l x w (insert k v r)
    else .node l k v r

/-!
`insert`는 함수형, 즉 영속적인 구현이다. 원래 트리 `t`는 바뀌지 않는다.

BST가 기대한 대로 동작하는지 확인하는 단위 테스트 몇 개를 보자.
-/

namespace Tests
theorem bst_ex1 : insert 5 "five" (insert 2 "two" (insert 4 "four" empty_tree)) = ex_tree := rfl
theorem bst_ex2 : lookup "" 5 ex_tree = "five" := rfl
theorem bst_ex3 : lookup "" 3 ex_tree = "" := rfl
theorem bst_ex4 : bound 3 ex_tree = false := rfl
end Tests

/-!
이런 단위 테스트로 여러 사례를 점검할 수 있지만, 연산의 정확성은 일반적인 정리로도 증명해야 한다. 이 장 뒤에서
그렇게 할 것이다.
-/

/-!
## 이진 탐색 트리의 불변식

`lookup`과 `insert` 구현은 `Tree α` 값이 BST 불변식을 만족한다고 가정한다. 비어 있지 않은 노드의 키가 `k`라면 왼쪽
서브트리의 키는 모두 `k`보다 작고 오른쪽 서브트리의 키는 모두 `k`보다 커야 한다. 하지만 `Tree`의 타입 정의
자체에는 그런 제한이 없다. 예를 들어 다음 트리는 BST가 아니다.
-/

namespace NotBst
def t : Tree String := .node (.node .empty 5 "five" .empty) 4 "four" (.node .empty 2 "two" .empty)

/-!
앞에서 작성한 `insert`로는 이런 트리가 만들어지지 않지만 생성자 `.node`를 직접 적용하면 만들 수 있다. 이 트리에서
`2`를 조회하면 잘못된 결과가 나온다. `lookup`은 `2`가 왼쪽 서브트리에 있을 것이라고 가정하기 때문이다.
-/

example : lookup "" 2 t ≠ "two" := by decide
end NotBst

/-!
이제 BST 불변식을 형식화해 보자. 한 가지 방법은 먼저 트리의 모든 노드가 어떤 술어를 만족한다는 뜻의 보조 술어
`ForallT`를 정의하는 것이다.
-/

def ForallT (p : Key → α → Prop) : Tree α → Prop
  | .empty => True
  | .node l k v r => p k v ∧ ForallT p l ∧ ForallT p r

/-!
다음으로 BST 불변식을 정의한다.

  - 빈 트리는 BST다.
  - 비어 있지 않은 트리는 왼쪽 서브트리의 키가 모두 루트 키보다 작고 오른쪽 서브트리의 키가 모두 루트 키보다
    크며, 두 서브트리 자체도 BST이면 BST다.
-/

inductive BST : Tree α → Prop where
  | empty : BST .empty
  | node {l r : Tree α} {k : Key} {v : α}
      (less : ForallT (fun x _ => x < k) l)
      (greater : ForallT (fun x _ => k < x) r)
      (left : BST l) (right : BST r) : BST (.node l k v r)

/-!
몇 가지 예제를 통해 `BST`가 트리를 올바르게 판별하는지 확인해 보자.
-/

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

/-!
#### 연습문제: 별 1개, 표준 (empty_tree_BST)

빈 트리는 BST임을 증명하라.
-/

theorem empty_tree_BST : BST (empty_tree : Tree α) := .empty

/-!
#### 연습문제: 별 3개, 표준 (insert_BST)

`insert`에 BST를 입력하면 결과 역시 BST임을 증명하라.

먼저 `insert`가 노드에 관한 임의의 술어를 보존한다는 다음 보조정리를 증명하라. `t`에 귀납법을 적용하라.
-/

theorem ForallT_insert (p : Key → α → Prop) (t : Tree α) (k : Key) (v : α) :
    ForallT p t → p k v → ForallT p (insert k v t) := by sorry

/-!
이제 본 정리를 증명하라. `t`가 BST라는 증거에 귀납법을 적용하라.

실용적인 참고 사항이 하나 있다. `omega`는 `Nat`에 관한 사실을 찾는데, 줄임말 `Key`를 스스로 펼치지는 않는다. 필요한
키 사이의 부등식이 문맥에 있는데도 `No usable constraints found`라고 알리면 먼저 `simp only [Key] at *`를 실행한다.
`grind`에는 이런 문제가 없다.
-/

theorem insert_BST (k : Key) (v : α) (t : Tree α) : BST t → BST (insert k v t) := by sorry

/-!
BST를 만드는 연산은 `empty_tree`와 `insert`뿐이므로, `.node`를 직접 써서 만든 경우를 제외하면 이렇게 얻은 `Tree`는
모두 BST다. 따라서 `.node`는 외부에 공개하지 않고 트리 연산의 구현 안에서만 쓸 수 있게 하는 편이 좋겠다. Lean에서는
생성자를 `private`으로 만들거나, 트리와 그 트리가 BST라는 증명을 함께 묶은 타입을 사용자에게 제공하면 된다. 자세한
내용은 `ADT`를 참고하라.
-/

/-!
## 이진 탐색 트리 연산의 정확성

`lookup`과 `bound`의 정확성을 증명하려면 두 연산의 명세가 필요하다. 이 장에서는 명세를 작성하는 두 가지 방법을
살펴본다.

첫 번째 방법은 대수적 명세다. 여러 연산의 결과가 어떻게 연결되는지 등식으로 나타낸다. 예를 들어 `+`와 `*`의 명세를
다음과 같은 등식으로 쓸 수 있다.

```
(a + b) + c = a + (b + c)
a + b = b + a
a + 0 = a
(a * b) * c = a * (b * c)
a * b = b * a
a * 1 = a
a * 0 = 0
a * (b + c) = a * b + a * c
```

BST에서는 다른 연산의 결과에 `lookup`을 적용했을 때 무엇이 성립해야 하는지 살펴보자. `empty_tree`에서는 분명하다.
어떤 키도 찾을 수 없으므로 조회는 기본값을 반환해야 한다.

```
lookup d k empty_tree = d
```

비어 있지 않은 트리는 어떨까? 기존 트리 `t`에 `insert k v t`를 적용해 만들기 때문에 임의의 `insert` 결과에서
`lookup`이 어떻게 동작하는지 명시하면 충분하다. 경우는 두 가지다. 방금 넣은 키를 조회하면 함께 넣은 값이 나와야
한다.

```
lookup d k (insert k v t) = v
```

방금 넣은 키와 다른 키를 조회하면 삽입은 결과에 영향을 주지 않아야 한다. 즉 삽입 전의 원래 트리를 조회한 결과와
같아야 한다.

```
lookup d j (insert k v t) = lookup d j t      if k ≠ j
```

이 세 가지 기본 등식이 맵의 올바른 동작을 명시한다. 이제 등식이 성립함을 증명하자.
-/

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

/-!
증명의 기본 전략은 눈에 보이는 비교를 반복해서 경우로 나눈 뒤, 식을 단순화하고 그동안 얻은 산술 사실을 활용하는
것이다. 이 과정을 자동화해 보자. `grind` 전술이 바로 이런 일을 한다. 펼칠 함수를 알려 주면 `if`를 경우로 나누고,
귀납 가설을 사용하며, 모순인 경우는 선형 산술로 닫는다.
-/

theorem lookup_insert_eq' (t : Tree α) (d : α) (k : Key) (v : α) :
    lookup d k (insert k v t) = v := by
  induction t <;> grind [insert, lookup]

/-!
이 자동화는 곧바로 세 번째 등식을 증명할 때 유용하게 쓰인다.
-/

theorem lookup_insert_neq (t : Tree α) (d : α) (k j : Key) (v : α) (hne : k ≠ j) :
    lookup d j (insert k v t) = lookup d j t := by
  induction t <;> grind [insert, lookup]

/-!
뜻밖일 수 있지만 이 결과들을 증명하는 데 `t`가 BST 불변식을 만족한다는 가정은 필요 없다. `lookup`과 `insert`가
트리에서 똑같은 경로를 따라가기 때문이다. 노드가 잘못된 곳에 있더라도 두 연산에서 같은 방식으로 잘못된 곳에 있는
셈이다.

#### 연습문제: 별 3개, 표준, 선택 (bound_correct)

`bound`의 정확성을 명시하고 증명하라. 아래 세 정리는 방금 `lookup`에 대해 증명한 세 정리를 `bound`에 맞게 옮긴
것이다. 읽기 전에 먼저 직접 작성해 보라. 명제를 알맞게 정했다면 위의 자동화 덕분에 증명은 모두 쉬울 것이다.
-/

theorem bound_empty (k : Key) : bound k (empty_tree : Tree α) = false := by sorry
theorem bound_set_same (k : Key) (v : α) (t : Tree α) : bound k (insert k v t) = true := by sorry
theorem bound_set_other (k j : Key) (v : α) (t : Tree α) :
    k ≠ j → bound j (insert k v t) = bound j t := by sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (bound_default)

`bound`가 `false`를 반환하면 `lookup`이 기본값을 반환한다는 사실을 트리에 대한 귀납법으로 증명하라.
-/

theorem bound_default (k : Key) (d : α) (t : Tree α) :
    bound k t = false → lookup d k t = d := by sorry

/-!
## 이진 탐색 트리와 고차 함수 비교 (선택)

`lookup`에 대해 방금 증명한 세 정리는 낯익을 것이다. `Maps`에서 고차 함수로 정의한 맵에 대해서도 같은 내용의
정리들을 다루었다.

  - `lookup_empty`와 `t_apply_empty`는 모두 빈 맵에서는 모든 키가 기본값에 대응한다는 뜻이다.
-/

#check @lookup_empty
-- ==> @lookup_empty : ∀ {α : Type} (d : α) (k : Key), lookup d k empty_tree = d

#check @Maps.t_apply_empty
-- ==> @Maps.t_apply_empty : ∀ {α : Type} (x : Nat) (v : α), Maps.t_empty v x = v

/-!
  - `lookup_insert_eq`와 `t_update_eq`는 모두 갱신한 키를 조회하면 새 값이 나온다는 뜻이다.
-/

#check @lookup_insert_eq
/- ==>
@lookup_insert_eq : ∀ {α : Type} (t : Tree α) (d : α) (k : Key) (v : α), lookup d k (insert k v t) = v
-/

#check @Maps.t_update_eq
/- ==>
@Maps.t_update_eq : ∀ {α : Type} (m : Maps.TotalMap α) (x : Nat) (v : α), Maps.t_update m x v x = v
-/

/-!
  - `lookup_insert_neq`와 `t_update_neq`는 모두 갱신한 키와 다른 키의 조회 결과는 원래 맵과 같다는 뜻이다.
-/

#check @lookup_insert_neq
/- ==>
@lookup_insert_neq : ∀ {α : Type} (t : Tree α) (d : α) (k j : Key) (v : α),
  k ≠ j → lookup d j (insert k v t) = lookup d j t
-/

#check @Maps.t_update_neq
/- ==>
@Maps.t_update_neq : ∀ {α : Type} (m : Maps.TotalMap α) (x y : Nat) (v : α), x ≠ y → Maps.t_update m x v y = m y
-/

/-!
`Maps`에서는 갱신과 조회를 여러 방식으로 조합했을 때 함수형 맵이 어떻게 동작하는지에 관한 정리도 세 개 다루었다.
-/

#check @Maps.t_update_shadow
/- ==>
@Maps.t_update_shadow : ∀ {α : Type} (m : Maps.TotalMap α) (x : Nat) (v w : α),
  Maps.t_update (Maps.t_update m x v) x w = Maps.t_update m x w
-/

#check @Maps.t_update_same
-- ==> @Maps.t_update_same : ∀ {α : Type} (m : Maps.TotalMap α) (x : Nat), Maps.t_update m x (m x) = m

#check @Maps.t_update_permute
/- ==>
@Maps.t_update_permute : ∀ {α : Type} (m : Maps.TotalMap α) (x y : Nat) (v w : α),
  y ≠ x → Maps.t_update (Maps.t_update m y w) x v = Maps.t_update (Maps.t_update m x v) y w
-/

/-!
탐색 트리에 대해서도 이에 대응하는 세 정리를 증명해 보자.

힌트: `empty_tree`, `insert`, `lookup`의 정의를 펼칠 필요는 없다. `lookup_insert_eq`와 `lookup_insert_neq`를 이용하라.
첫 번째 문제는 `by_cases h : k = j`로 `k = j`인지에 따라 경우를 나누며 시작하라.

#### 연습문제: 별 2개, 표준, 선택 (lookup_insert_shadow)
-/

theorem lookup_insert_shadow (t : Tree α) (v w d : α) (k j : Key) :
    lookup d j (insert k v (insert k w t)) = lookup d j (insert k v t) := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (lookup_insert_same)
-/

theorem lookup_insert_same (t : Tree α) (d : α) (k j : Key) :
    lookup d j (insert k (lookup d k t) t) = lookup d j t := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (lookup_insert_permute)
-/

theorem lookup_insert_permute (t : Tree α) (v w d : α) (k i j : Key) :
    k ≠ i → lookup d j (insert k v (insert i w t)) = lookup d j (insert i w (insert k v t)) := by sorry

/-!
트리의 내부 구현을 보지 않고 이 보조정리들을 증명할 수 있다는 것은 세 가지 기본 등식을 만족하는 어떤 맵 구현에도
이 성질들이 성립한다는 뜻이다.

방금 다룬 보조정리들은 두 맵에서 임의의 키 `j`를 조회한 결과가 같다는 등식으로 표현했다. 함수로 구현한 맵에 대한
보조정리에서는 두 맵 자체가 같다고 썼다.

트리에 대한 보조정리도 트리 자체의 등식으로 쓸 수 있을까? `insert_shadow`에 대해서는 가능하다.
-/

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

/-!
하지만 나머지 두 성질은 BST 자체의 등식으로 쓰면 항상 성립하지는 않는다.

#### 연습문제: 별 2개, 표준, 선택 (direct_equalities_break)

나머지 두 등식이 일반적으로 성립하지 않음을 증명하라. 힌트: 먼저 종이에 반례를 찾은 뒤 `exists` 전술이나
`refine ⟨_, _, ...⟩`로 그 반례를 제시하라. 반례가 단순할수록 뒤의 증명도 쉬워진다. 값의 타입이 `Nat`인 것처럼
구체적인 트리라면 `Tree`가 `DecidableEq`를 파생하므로 남은 목표를 `decide`로 계산할 수 있다.
-/

theorem insert_same_equality_breaks :
    ∃ (α : Type) (d : α) (t : Tree α) (k : Key), insert k (lookup d k t) t ≠ t := by sorry
theorem insert_permute_equality_breaks :
    ∃ (α : Type) (v w : α) (k j : Key) (t : Tree α),
      k ≠ j ∧ insert k v (insert j w t) ≠ insert j w (insert k v t) := by sorry

/-!
## 이진 탐색 트리를 리스트로 변환하기

BST에 새 연산을 추가해 보자. 트리의 키와 값을 쌍으로 담은 연관 리스트를 만드는 연산이다. 이 리스트를 키순으로
정렬하면 같은 맵을 표현하는 두 트리는 같은 리스트로 변환된다. 다음 함수는 중위 순회로 그 리스트를 만든다.
-/

def elements : Tree α → List (Key × α)
  | .empty => []
  | .node l k v r => elements l ++ (k,v) :: elements r

theorem elements_ex : elements ex_tree = [(2,"two"),(4,"four"),(5,"five")] := rfl

/-!
`elements`가 만족하기를 기대하는 성질은 세 가지다.

  1. 리스트와 트리의 키와 값의 대응이 같다.
  2. 리스트가 키순으로 정렬되어 있다.
  3. 리스트에 중복 키가 없다.

이 성질들을 정형 명세로 쓰고 검증해 보자.
-/

/-!
### 1부: 키와 값의 대응이 같다

키와 값의 쌍이 `elements t`에 있을 필요충분조건은 그 쌍이 `t`에 있다는 것이다. 이 동치의 두 방향을 따로 증명한다.

  - `elements`의 완전성: `t`에 있는 쌍은 `elements t`에도 들어 있다.
  - `elements`의 정확성: `elements t`에 있는 쌍은 `t`에도 들어 있다.

완전성의 명세를 정확히 쓰려면 주의가 필요하다. 처음에는 다음처럼 지나치게 단순하게 쓰기 쉽다.
-/

def elements_complete_broken_spec := ∀ (α : Type) (k : Key) (v d : α) (t : Tree α),
  BST t → lookup d k t = v → (k,v) ∈ elements t

/-!
문제는 기본값 `d`를 다루는 방식이다. 이 명세대로라면 `t`에 없는 모든 키 `k`에 대해서도 `(k, d)`가 `elements t`에 들어
있어야 한다. 모든 자연수에 대한 쌍이 필요하므로 리스트의 길이가 무한해야 한다. `t = .empty`인 경우를 보면 문제가
바로 드러난다. 어떤 쌍이 `elements .empty`, 곧 `[]`의 원소임을 보여야 하기 때문이다. 이로부터 이 명세가 거짓임을
증명할 수 있다.
-/

theorem elements_complete_broken : ¬ elements_complete_broken_spec := by
  intro h
  have mem : (0, 0) ∈ elements .empty := h Nat 0 0 0 .empty .empty rfl
  simp [elements] at mem

/-!
해결책은 `k`가 실제로 `t`에 등록되어 있는지 먼저 확인하는 것이다. 등록된 키만 원소 목록에 있으면 된다.
-/

def elements_complete_spec := ∀ (α : Type) (k : Key) (v d : α) (t : Tree α),
  bound k t = true → lookup d k t = v → (k,v) ∈ elements t

/-!
#### 연습문제: 별 3개, 표준 (elements_complete)

`t`에 대한 귀납법으로 `elements`의 완전성을 증명하라.
-/

theorem elements_complete : elements_complete_spec := by sorry

/-!
정확성의 명세에도 키가 실제로 등록되어 있어야 한다는 조건이 나온다.
-/

def elements_correct_spec := ∀ (α : Type) (k : Key) (v d : α) (t : Tree α),
  BST t → (k,v) ∈ elements t → bound k t = true ∧ lookup d k t = v

/-!
정확성을 증명하려면 완전성을 증명할 때보다 손이 더 간다.

`BST`는 `ForallT`를 사용해 왼쪽 서브트리의 키는 모두 루트 키보다 작고 오른쪽 서브트리의 키는 모두 크다고 명시한다.
이제 트리의 모든 노드가 한 성질을 만족한다는 `ForallT`를, 리스트의 모든 원소가 한 성질을 만족한다는 명제
`∀ x ∈ l, p x`와 연결해야 한다.

표준 라이브러리에는 이런 명제에 관한 유용한 보조정리가 있다.
-/

#check @List.forall_mem_append
/- ==>
@List.forall_mem_append : ∀ {α : Type u_1} {p : α → Prop} {l₁ l₂ : List α},
  (∀ (x : α), x ∈ l₁ ++ l₂ → p x) ↔ (∀ (x : α), x ∈ l₁ → p x) ∧ ∀ (x : α), x ∈ l₂ → p x
-/

/-!
#### 연습문제: 별 2개, 표준 (elements_preserves_forall)

트리 `t`의 모든 노드가 성질 `p`를 만족하면 `elements t`에 있는 모든 쌍도 `p`를 만족함을 증명하라. `t`에 대한
귀납법을 써라.

`ForallT`의 `p`는 키와 값을 따로 받지만 리스트의 원소는 쌍이라서 타입이 조금 다르다. 그래서 `p`가 두 인자를 쌍
하나로 받도록 언커링해야 한다. 언커링은 `Poly`를 참고하라. 라이브러리에도 같은 함수가 `Function.uncurry`라는
이름으로 있다. 정의에 따라 `uncurry p (k, v)`는 `p k v`다.
-/

def uncurry (f : α → β → γ) (p : α × β) := f p.1 p.2

theorem elements_preserves_forall (p : Key → α → Prop) (t : Tree α) :
    ForallT p t → ∀ kv ∈ elements t, uncurry p kv := by sorry

/-!
#### 연습문제: 별 2개, 표준 (elements_preserves_relation)

`t`의 모든 키가 특정 키 `j`와 관계 `r`을 맺으면, `elements t`에 있는 모든 키 `k`도 `j`와 `r`의 관계에 있음을
증명하라. 예를 들어 `r`이 `<`이면 `t`의 키가 모두 `j`보다 작을 때 `elements t`의 키도 모두 `j`보다 작다는 뜻이다.

힌트: 귀납법은 필요 없다. 곧바로 `elements_preserves_forall`을 적용할 방법을 찾아라. 결론이 `∀` 명제이므로 리스트의
원소에 바로 적용할 수 있다.
-/

theorem elements_preserves_relation (k j : Key) (v : α) (t : Tree α) (r : Key → Key → Prop) :
    ForallT (fun y _ => r y j) t → (k,v) ∈ elements t → r k j := by sorry

/-!
#### 연습문제: 별 4개, 표준 (elements_correct)

`elements`의 정확성을 증명하라. `t`가 BST라는 증거에 귀납법을 적용하라.
-/

theorem elements_correct : elements_correct_spec := by sorry

/-!
완전성과 정확성에 각각 대응하는 다음 부정형 명제도 성립해야 한다.

  - 완전성의 역방향 부정 명제: `t`에 없는 쌍은 `elements t`에도 없다.
  - 정확성의 역방향 부정 명제: `elements t`에 없는 쌍은 `t`에도 없다.

두 명제를 증명해 보자.

#### 연습문제: 별 2개, 심화 (elements_complete_inverse)

이 명제에는 귀납법이 필요 없다. `elements_correct`를 이용해 짧게 증명할 방법을 찾아라.
-/

theorem elements_complete_inverse (k : Key) (v : α) (t : Tree α) :
    BST t → bound k t = false → (k,v) ∉ elements t := by sorry

/-!
#### 연습문제: 별 4개, 심화 (elements_correct_inverse)

역방향 부정 명제를 증명하라. 먼저 `t`에 대한 귀납법으로 다음 보조정리를 증명하라.
-/

theorem bound_value (k : Key) (t : Tree α) :
    bound k t = true → ∃ v, ∀ d, lookup d k t = v := by sorry

/-!
이제 본 정리를 증명하라. 귀납법은 필요 없다.
-/

theorem elements_correct_inverse (k : Key) (t : Tree α) :
    (∀ v, (k,v) ∉ elements t) → bound k t = false := by sorry

/-!
### 2부: 정렬 (심화)

`elements`의 결과가 키순으로 정렬되어 있음을 보이려 한다. Lydia Symmons 등이 제안한 증명 기법을 사용한다.

여기서는 정렬 상태를 라이브러리 명제 `List.Pairwise (· ≤ ·)`로 쓴다. 모든 원소가 그 뒤에 나오는 모든 원소와 `≤`
관계에 있다는 뜻이다. `Sort`의 `Sorted`는 이웃한 원소만 비교하지만, `≤`가 추이적이므로 둘은 같은 리스트를 가리킨다.
-/

#print List.Pairwise
/- ==>
inductive List.Pairwise.{u} : {α : Type u} → (α → α → Prop) → List α → Prop
number of parameters: 2
constructors:
List.Pairwise.nil : ∀ {α : Type u} {R : α → α → Prop}, List.Pairwise R []
List.Pairwise.cons : ∀ {α : Type u} {R : α → α → Prop} {a : α} {l : List α},
  (∀ (a' : α), a' ∈ l → R a a') → List.Pairwise R l → List.Pairwise R (a :: l)
-/

/-!
#### 연습문제: 별 3개, 심화 (sorted_app)

정렬된 두 리스트 사이에 두 리스트의 값들을 가르는 중간값을 끼워서 이어 붙여도 정렬이 유지됨을 증명하라. `l`이
정렬되었다는 증거에 귀납법을 적용하라.
-/

theorem sorted_app (l r : List Nat) (x : Nat) :
    l.Pairwise (· ≤ ·) → r.Pairwise (· ≤ ·) → (∀ n ∈ l, n < x) → (∀ n ∈ r, x < n) →
    (l ++ x :: r).Pairwise (· ≤ ·) := by sorry

/-!
#### 연습문제: 별 4개, 심화 (sorted_elements)

연관 리스트의 키는 각 쌍의 첫 번째 원소다.
-/

def list_keys (kvs : List (Key × α)) := kvs.map Prod.fst

/-!
`elements t`가 키순으로 정렬되어 있음을 증명하라. `t`가 BST라는 증거에 귀납법을 적용하라.
-/

theorem sorted_elements (t : Tree α) :
    BST t → (list_keys (elements t)).Pairwise (· ≤ ·) := by sorry

/-!
### 3부: 중복이 없다 (심화, 선택)

`elements t`에 중복 키가 없음을 보이려 한다. 트리 `t` 자체에 중복 키가 없으므로 `elements`가 만든 리스트에도 없어야
한다. 표준 라이브러리에는 이 성질을 나타내는 명제 `List.Nodup`이 있다. 이것도 `List.Pairwise`의 한 예다.
-/

#print List.Nodup
/- ==>
def List.Nodup.{u} : {α : Type u} → List α → Prop :=
fun {α} => List.Pairwise fun x1 x2 => x1 ≠ x2
-/

/-!
`Nodup`과 `++`를 연결하는 정리가 필요하다. 정리를 쓰기 전에 두 리스트가 서로소라는 말부터 형식화하자.
-/

def disjoint (l r : List α) := ∀ x, x ∈ l → x ∉ r

/-!
#### 연습문제: 별 3개, 심화, 선택 (NoDup_append)

서로소인 두 리스트를 이어 붙일 때 `Nodup`이 보존됨을 증명하라. 힌트: `IndProp`의 심화 연습문제에서 이미 증명했을
수도 있다. 라이브러리에도 비슷한 정리 `List.nodup_append`가 있지만, 먼저 그것 없이 증명해 보라.
-/

theorem NoDup_append (l r : List α) : l.Nodup → r.Nodup → disjoint l r → (l ++ r).Nodup := by sorry

/-!
#### 연습문제: 별 4개, 심화, 선택 (elements_nodup_keys)

`elements`가 반환하는 리스트에 중복 키가 없음을 증명하라. `t`가 BST라는 증거에 귀납법을 적용하고, 필요하면
`List.map`에 대한 라이브러리 정리를 사용하라.
-/

theorem elements_nodup_keys (t : Tree α) :
    BST t → (list_keys (elements t)).Nodup := by sorry

/-!
이로써 `elements`의 정확성 증명이 끝났다.
-/

/-!
## 더 빠른 `elements` 구현

기존 `elements`는 `++`를 사용하는 방식 때문에 비효율적이다. 균형 트리에서도 각 깊이에서 리스트를 이어 붙이는
총비용이 선형이므로 전체 실행 시간은 N log N이다. 균형이 무너지면 최악의 경우 제곱 시간이 걸린다. 누산기를 사용하는
아래 구현은 트리의 균형과 관계없이 선형 시간에 실행된다.
-/

def fast_elements_tr : Tree α → List (Key × α) → List (Key × α)
  | .empty, acc => acc
  | .node l k v r, acc => fast_elements_tr l ((k,v) :: fast_elements_tr r acc)

def fast_elements (t : Tree α) := fast_elements_tr t []

/-!
#### 연습문제: 별 3개, 표준 (fast_elements_eq_elements)

`fast_elements`와 `elements`가 같은 함수를 계산함을 증명하라. 여기에는 증명을 실어 두었다. `generalizing acc`에
주목하자. 재귀 호출에서 누산기가 바뀌므로 귀납 가설이 모든 누산기에 대해 성립해야 한다.
-/

theorem fast_elements_tr_helper (t : Tree α) (acc : List (Key × α)) :
    fast_elements_tr t acc = elements t ++ acc := by
  induction t generalizing acc with
  | empty => rfl
  | node l k v r ihl ihr => simp [fast_elements_tr, elements, ihl, ihr, List.append_assoc]
theorem fast_elements_eq_elements (t : Tree α) : fast_elements t = elements t := by
  simp [fast_elements, fast_elements_tr_helper]

/-!
두 구현이 같은 함수를 계산하므로 `elements`에 대해 증명한 정확성 성질은 `fast_elements`에도 그대로 성립한다. 예를
들어 다음과 같다.
-/

theorem fast_elements_correct (k : Key) (v d : α) (t : Tree α)
    (h : BST t) (hmem : (k,v) ∈ fast_elements t) :
    bound k t = true ∧ lookup d k t = v := by
  rw [fast_elements_eq_elements] at hmem
  exact elements_correct α k v d t h hmem

/-!
이 따름정리는 흔히 쓰이는 검증 기법을 보여 준다. 먼저 단순하지만 느린 구현이 정확함을 증명한 뒤 빠른 구현이 같은
함수를 계산함을 보이면, 빠른 구현의 정확성도 따라온다. 물론 여기서는 연습문제 `elements_correct`를 풀어야 증명이
완성된다.
-/

/-!
## `elements`의 대수적 명세

지금까지 `elements`를 검증할 때는 대수적 명세 방식을 따르지 않았다. 그 방식을 따른다면 다음과 같은 형태의 등식을
찾아야 한다.

```
elements empty_tree = ...
elements (insert k v t) = ... (elements t) ...
```

첫 등식은 간단하다. 다음과 같이 바로 증명할 수 있다.
-/

theorem elements_empty : elements (empty_tree : Tree α) = [] := rfl

/-!
두 번째 등식에서는 `t`의 원소 리스트에 `(k, v)`를 넣은 결과를 표현해야 한다. 키의 순서를 지키면서, `t`에 이미
`(k, w)`가 있다면 그 값을 교체해야 한다. 다소 복잡하지만 다음 함수로 이 동작을 나타낼 수 있다.
-/

def kvs_insert (k : Key) (v : α) : List (Key × α) → List (Key × α)
  | [] => [(k,v)]
  | (j,w) :: xs =>
    if k < j then (k,v) :: (j,w) :: xs
    else if j < k then (j,w) :: kvs_insert k v xs else (k,v) :: xs

/-!
이 방식은 썩 만족스럽지 않다. `kvs_insert` 자체가 복잡하고, 이 등식만 보아서는 주어진 트리 `t`에 대해 `elements t`
전체가 어떤 성질을 갖는지도 바로 알기 어렵다. 그래도 이 방식으로 검증을 진행해 보자.

#### 연습문제: 별 3개, 표준, 선택 (kvs_insert_split)
-/

theorem kvs_insert_split (v w : α) (l r : List (Key × α)) (k j : Key) :
    (∀ p ∈ l, p.1 < j) → (∀ p ∈ r, j < p.1) →
    kvs_insert k v (l ++ (j,w) :: r) =
      (if k < j then kvs_insert k v l ++ (j,w) :: r
       else if j < k then l ++ (j,w) :: kvs_insert k v r else l ++ (k,v) :: r) := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (kvs_insert_elements)
-/

theorem kvs_insert_elements (t : Tree α) (k : Key) (v : α) :
    BST t → elements (insert k v t) = kvs_insert k v (elements t) := by sorry

/-!
## 모델 기반 명세

이 장을 시작하며 BST 연산의 정확성을 명시하는 두 가지 방법을 살펴본다고 했다. 첫 번째는 대수적 명세였다.

다른 방법은 탐색 트리와 `Maps`에서 다룬 함수형 부분 맵의 관계를 밝히는 것이다. 이 방법으로 탐색 트리 알고리즘의
정확성을 증명하려면 다음을 보이면 된다.

  - 우리가 정의한 함수나 관계에 따라 각 탐색 트리에 대응하는 함수형 부분 맵이 존재한다.
  - 트리에 `lookup`을 적용한 결과는 대응하는 맵에 `find`를 적용한 결과와 같다.
  - 서로 대응하는 트리와 맵에 같은 키와 값을 넣을 때, 트리에 `insert`를 적용한 결과와 맵에 `update`를 적용한 결과도
    서로 대응한다.

이 방식을 모델 기반 명세라고 부르기도 한다. 구현한 자료형을 이미 잘 이해하고 있는 더 추상적인 모델 타입에
대응시킨다. 그러면 그 구현을 사용하는 프로그램에 대해 추론할 때, 훨씬 다루기 쉬운 추상 타입의 동작을 살펴보는
것으로 충분하다. 예를 들어 함수형 맵의 `update_eq`처럼 추상 타입에 대해 이미 증명한 법칙을 구체적인 트리 타입에
대해 처음부터 증명할 필요가 없다.

다만 `Maps`의 함수형 맵과 트리 기반 맵은 완전히 같은 방식으로 동작하지 않는다는 점에 유의해야 한다. 함수형 맵에는
값이 정의된 키가 무한히 많을 수 있고, 그 키들을 열거하는 연산도 없다. 유한한 트리와 대응시키려면 `empty`와
`update`를 유한 번 적용해 만든 함수형 맵만 고려해야 한다. 또한 위 `direct_equalities_break` 연습문제에서 보았듯
함수 외연성 때문에 함수형 맵에서는 트리보다 더 강한 등식이 성립한다. 추상 맵에 대한 모든 정리가 구체적인 트리에도
그대로 성립한다고 생각해서는 안 된다.

이 장 앞부분의 대수적 명세에 비해, 모델 기반 방식은 추상 모델에 관한 이론이 잘 갖춰져 있을 때 증명의 수고를 덜 수
있다. 대신 트리와 맵 사이의 추상화 관계를 명시하고 모든 연산이 이를 보존함을 보여야 한다. 결국 정확성을 보이는 데
필요한 전체 작업량은 비슷하지만, 어느 부분에서 일이 많아지는지는 추상화 관계를 어떻게 정하는지에 따라 달라진다.

이제 함수형 부분 맵으로 트리의 모델 기반 명세를 작성하자. 원소 리스트를 이용하는 간단한 추상화 함수를 사용한다. 이
맵은 키를 받아, 그 키가 들어 있는 첫 번째 쌍이 있으면 그 쌍의 값을 돌려준다. 빈 맵에서 시작해 리스트의 끝에서부터
쌍을 하나씩 `update`로 더하는 정의와 동치다.
-/

def map_of_list (el : List (Key × α)) (k : Key) : Option α :=
  (el.find? (fun p => p.1 == k)).map Prod.snd
def Abs (t : Tree α) := map_of_list (elements t)

/-!
일반적으로 모델 기반 명세에는 추상화 관계를 쓸 수 있어서 구체적인 값 하나가 여러 추상 값에 대응할 수 있다.
여기서는 각 구체적인 값에 추상 값 하나를 정해 주는 단순한 추상화 함수로 충분하다.

모델 타입은 키의 타입이 `Key`인 부분 맵이고 `update` 연산이 딸려 있다. `Maps`에 있는 것과 같지만 여기서는 `update`를
직접 풀어 써서 다시 정의한다.
-/

abbrev PartialMap (α : Type) := Key → Option α
def update (m : PartialMap α) (k : Key) (v : α) : PartialMap α :=
  fun j => if k = j then some v else m j

example (m : PartialMap α) (k : Key) (v : α) : update m k v = Maps.update m k v := rfl

/-!
함수형 맵을 적용하면 `Option α`가 나오므로 키가 없을 때의 결과는 `none`일 수 있다. 반면 트리의 `lookup`은 키가 없으면
기본값을 돌려준다. 함수형 부분 맵에도 이와 같은 동작을 하는 함수를 쉽게 추가할 수 있다.
-/

def find (d : α) (k : Key) (m : PartialMap α) := (m k).getD d

/-!
맵에 대한 `bound` 연산도 필요하다.
-/

def map_bound (k : Key) (m : PartialMap α) := (m k).isSome

/-!
이제 각 연산이 추상화 함수가 정하는 대응을 성립시키거나 이미 성립한 대응을 보존함을 증명한다.

| 구체 연산 | 추상 연산 |
| --- | --- |
| `empty_tree` | `fun _ => none` |
| `bound` | `map_bound` |
| `lookup` | `find` |
| `insert` | `update` |

다음 보조정리들이 유용하다. 직접 증명하는 것은 선택이며, 모두 리스트에 대한 귀납법으로 증명할 수 있다.

#### 연습문제: 별 2개, 표준, 선택 (in_fst)
-/

theorem in_fst (l : List (α × β)) (x : α) (y : β) : (x,y) ∈ l → x ∈ l.map Prod.fst := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (in_map_of_list)
-/

theorem in_map_of_list (l : List (Key × α)) (k : Key) (v : α) :
    (l.map Prod.fst).Nodup → (k,v) ∈ l → map_of_list l k = some v := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (not_in_map_of_list)
-/

theorem not_in_map_of_list (l : List (Key × α)) (k : Key) :
    k ∉ l.map Prod.fst → map_of_list l k = none := by sorry

/-!
빈 트리가 빈 맵에 대응한다는 것은 계산만으로 증명된다.
-/

theorem empty_relate : Abs (empty_tree : Tree α) = fun _ => none := rfl

/-!
#### 연습문제: 별 3개, 표준, 선택 (bound_relate)
-/

theorem bound_relate (t : Tree α) (k : Key) :
    BST t → bound k t = map_bound k (Abs t) := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (lookup_relate)
-/

theorem lookup_relate (t : Tree α) (d : α) (k : Key) :
    BST t → lookup d k t = find d k (Abs t) := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (insert_relate)

힌트: `Abs`를 펼치고 `kvs_insert_elements`로 고쳐 쓴다. 그러면 목표는 더 이상 트리에 의존하지 않는다.
`generalize elements t = l`로 그 리스트를 임의의 `l`로 바꾼 뒤 `l`에 귀납법을 적용하라.
-/

theorem insert_relate (t : Tree α) (k : Key) (v : α) :
    BST t → Abs (insert k v t) = update (Abs t) k v := by sorry

/-!
앞의 세 보조정리가 말하는 바는 다음 도식에서 어느 경로를 따라가도 같은 결과에 이른다는 것이다.

```
           bound k
    t -------------------+
    |                    |
Abs |                    |
    V                    V
    m -----------------> b
         map_bound k

          lookup d k
    t -----------------> v
    |                    |
Abs |                    | (same value)
    V                    V
    m -----------------> v
           find d k

          insert k v
    t -----------------> t'
    |                    |
Abs |                    | Abs
    V                    V
    m -----------------> m'
          update' k v
```

여기서는 다음 정의를 쓴다.

```
update' k v m = update m k v
```

함수형 부분 맵에는 원소 목록을 꺼내거나 원소를 순회할 방법이 없어서 `elements`에 대응하는 추상 연산을 정의할 수
없다. 대신 다음의 간단한 보조정리를 증명할 수 있다.
-/

theorem elements_relate (t : Tree α) (_ : BST t) : map_of_list (elements t) = Abs t := rfl

/-!
## 또 다른 추상화 관계 (선택, 심화)

같은 구체 자료형과 추상 자료형을 연결하는 적절한 관계가 하나뿐인 것은 아니다. 다음 연습문제에서는 `elements`를 중간
단계로 거치지 않고 탐색 트리를 함수형 부분 맵에 대응시키는 방법을 살펴본다.

함수형 부분 맵의 정의에 두 맵을 합치는 `union` 연산을 추가한다. 키 집합이 서로소인 맵을 합치는 용도다. 연산의
대칭성을 유지하기 위해 양쪽에 모두 있는 키에서는 결과가 정의되지 않도록 한다.
-/

def union (a b : PartialMap α) : PartialMap α := fun k =>
  match a k, b k with
  | some v, none | none, some v => some v
  | _, _ => none

/-!
합친 맵에서 조회와 갱신이 만족하는 몇 가지 성질을 증명해 두면 뒤에서 유용하다.

#### 연습문제: 별 2개, 표준, 선택 (union_collapse)
-/

theorem union_left (a b : PartialMap α) (k : Key) : b k = none → union a b k = a k := by sorry
theorem union_right (a b : PartialMap α) (k : Key) : a k = none → union a b k = b k := by sorry
theorem union_both (a b : PartialMap α) (k : Key) (v w : α) :
    a k = some v → b k = some w → union a b k = none := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (union_update)
-/

theorem union_update_right (a b : PartialMap α) (k : Key) (v : α) :
    a k = none → update (union a b) k v = union a (update b k v) := by sorry
theorem union_update_left (a b : PartialMap α) (k : Key) (v : α) :
    b k = none → update (union a b) k v = union (update a k v) b := by sorry

/-!
이제 트리의 구조를 따라 트리를 맵으로 직접 변환하는 함수를 작성하고, 이 변환이 기본 성질을 보존함을 증명할 수 있다.
-/

def map_of_tree : Tree α → PartialMap α
  | .empty => fun _ => none
  | .node l k v r => update (union (map_of_tree l) (map_of_tree r)) k v

/-!
#### 연습문제: 별 3개, 심화, 선택 (map_of_tree_prop)
-/

theorem map_of_tree_prop (p : Key → α → Prop) (t : Tree α) :
    ForallT p t → ∀ k v, map_of_tree t k = some v → p k v := by sorry

/-!
마지막으로 새 추상화 함수를 정의하고 앞에서와 같은 보조정리들을 증명한다. `Abs'`은 줄임말일 뿐이므로 아래 명제에서는
`map_of_tree`를 그대로 쓴다.
-/

abbrev Abs' := @map_of_tree

theorem empty_relate' : map_of_tree (empty_tree : Tree α) = fun _ => none := rfl

/-!
#### 연습문제: 별 3개, 심화, 선택 (bound_relate')
-/

theorem bound_relate' (t : Tree α) (k : Key) :
    BST t → bound k t = map_bound k (map_of_tree t) := by sorry

/-!
#### 연습문제: 별 3개, 심화, 선택 (lookup_relate')
-/

theorem lookup_relate' (t : Tree α) (d : α) (k : Key) :
    BST t → lookup d k t = find d k (map_of_tree t) := by sorry

/-!
#### 연습문제: 별 4개, 심화, 선택 (insert_relate')
-/

theorem insert_relate' (t : Tree α) (k : Key) (v : α) :
    BST t → map_of_tree (insert k v t) = update (map_of_tree t) k v := by sorry

/-!
이전 `Abs` 함수에서는 자명했던 `elements_relate` 보조정리가 이번에는 훨씬 어렵다. 다음 보조정리부터 증명해 보라.

#### 연습문제: 별 3개, 심화, 선택 (map_of_list_app)
-/

theorem map_of_list_app (l r : List (Key × α)) :
    disjoint (l.map Prod.fst) (r.map Prod.fst) →
    map_of_list (l ++ r) = union (map_of_list l) (map_of_list r) := by sorry

/-!
#### 연습문제: 별 4개, 심화, 선택 (elements_relate')
-/

theorem elements_relate' (t : Tree α) :
    BST t → map_of_list (elements t) = map_of_tree t := by sorry

/-!
## 탐색 트리의 효율

지금까지 전개한 이론은 정확성에 관한 것이었다. 하지만 이진 탐색 트리를 쓰는 이유는 효율에 있다. 균형이 적절히 잡힌
BST에 원소가 `N`개 있다면 한 번의 삽입이나 조회에는 대략 `log N` 시간이 걸린다.

어떤 문제가 생길 수 있을까?

1. 탐색 트리의 균형이 무너질 수 있다. 그러면 삽입이나 조회 한 번에 최악의 경우 선형 시간이 걸린다.

   - 해결 방법: 트리의 균형을 유지하는 알고리즘을 사용한다. `Redblack`에서 이 방법을 다룬다.

2. 키는 자연수이고, `Nat`은 단항 표현으로 정의되어 있다. 이 정의를 그대로 따라 비교하면 선형 시간이 걸린다. 실제로는
   Lean이 이 비용을 피한다. 컴파일된 코드는 `Nat`을 기계 단어로, 큰 수는 임의 정밀도 정수로 표현하고, 커널에도 기본
   연산의 빠른 내장 구현이 있다.

   - 키의 타입이 다르면 같은 문제가 다시 생긴다. 효율적인 비교 연산을 제공하는 표현을 골라야 한다. 이 장에서는
     다루기 편해서 `Nat`을 사용했다.

3. Lean의 논리에는 실행 시간을 나타내는 개념이 따로 없다. 즉 Lean 함수의 계산에 ‘N단계가 걸린다’는 것이 무슨 뜻인지
   지금의 정의만으로는 말할 수 없다. 결과가 같은 두 함수는 속도가 아무리 달라도 서로 같다고 증명되기까지 한다. 이 장
   끝의 예에서 `fast_elements`와 `elements`가 그렇다. 그래서 이진 탐색 트리의 시간 효율을 직접 증명할 수 없다.

   - 해결 방법 1: Lean에서는 정확성만 증명하고, 효율은 종이와 연필로 분석하는 전통적인 방법으로 증명한다.
   - 해결 방법 2: 효율에 직접 영향을 미치는 트리의 높이에 관한 성질을 Lean에서 증명한다. `Redblack`에서 살펴볼
     방법이다.
   - 해결 방법 3: 단계 수까지 함께 세도록 프로그램을 Lean 안에서 표현하고, 그 프로그램을 추론해 비용을 드러낸다.

4. 실제로 실행되는 프로그램이 정확성을 증명한 함수와 다르면 어떻게 할까?

   - 해결 방법: 검증한 함수 자체를 실행한다. Lean은 증명 도구이면서 프로그래밍 언어다. 컴파일러는 위의 정의를 그대로
     실행 코드로 바꾸고, `#eval`은 에디터 안에서 실행해 준다. 이때 컴파일러와, 컴파일러가 일부 라이브러리 함수 대신
     사용하는 빠른 구현은 믿어야 한다. 반면 실제 제품의 코드를 다른 언어로 작성한다면 우리가 쓴 Lean 함수는 그 코드의
     모델일 뿐이다. 이 주제는 `Extract`에서 살펴본다.
-/

example : @fast_elements α = elements := funext fast_elements_eq_elements

#eval elements (insert 5 "five" (insert 2 "two" (insert 4 "four" empty_tree)))
-- ==> [(2, "two"), (4, "four"), (5, "five")]

end VFA.SearchTree
