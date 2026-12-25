import Std

/-!
# 레드블랙 트리
-/

namespace VFA.Redblack

/-!
레드블랙 트리는 균형 이진 탐색 트리(BST)의 일종이다. 트리의 균형을 유지하면 최악의 경우에도 연산 시간이 선형이
아니라 로그 규모로 늘어난다.

이 장에서는 오카사키의 레드블랙 트리 알고리즘을 사용한다. 잘 기억나지 않거나 본 지 오래되었다면 다음 자료 중
하나를 읽어 보라.

위키백과나 다른 교과서도 참고할 수 있다. 다만 대개 여기서 쓰는 것과 다른 명령형 구현을 설명한다.

이 장의 구성은 다른 증명 보조기의 검증된 라이브러리 모듈인 `MSetRBT`에서 왔다. 그 설계상의 선택은 다음 논문에
설명되어 있다.

  - Andrew W. Appel, _Efficient Verified Red-Black Trees_, 2011년 9월.
    http://www.cs.princeton.edu/~appel/papers/redblack.pdf 에서 볼 수 있다.
-/

/-!
## 구현

키 타입으로는 `Int`를 사용한다. `Extract`에서 기계 정수의 의미를 `Int`로 나타냈는데 여기서는 그 의미를 바로
다룬다. 그래서 키의 비교가 곧 `Int`에 관한 명제이고, 다른 변환 없이 `omega`로 처리할 수 있다.
-/

inductive Color | red | black deriving Repr, DecidableEq
inductive Tree (α : Type) where
  | empty
  | node (color : Color) (left : Tree α) (key : Int) (value : α) (right : Tree α)
  deriving Repr

def empty_tree : Tree α := .empty

/-!
레드블랙 트리의 `lookup`은 일반 BST의 `lookup`과 같다. 다만 `node` 생성자에 `color` 필드가 하나 더 있고,
조회할 때는 이 필드를 무시한다.
-/

def lookup (d : α) (x : Int) : Tree α → α
  | .empty => d
  | .node _ l k v r => if x < k then lookup d x l else if k < x then lookup d x r else v

/-!
여기서는 `insert` 알고리즘 자체를 설명하지 않는다. 알고리즘이 궁금하다면 오카사키의 글을 읽어 보자. 아래
검증은 알고리즘을 자세히 몰라도 따라갈 수 있다. `insert`는 `balance`와 `ins`를 보조 함수로 쓴다.

  - `ins`는 트리를 재귀적으로 내려가며 삽입 위치를 찾는다. 일반 BST의 `insert`와 거의 같다.
  - `balance`는 재귀 호출이 끝나 트리를 거슬러 올라올 때 균형을 되잡는다. 빨간 노드 두 개가 연달아 나오는 네
    가지 패턴을 모두 같은 모양의 균형 잡힌 트리로 다시 만들고, 나머지는 그대로 둔다.
-/

def balance : Color → Tree α → Int → α → Tree α → Tree α
  | .black, .node .red (.node .red a x vx b) y vy c, z, vz, d
  | .black, .node .red a x vx (.node .red b y vy c), z, vz, d
  | .black, a, x, vx, .node .red (.node .red b y vy c) z vz d
  | .black, a, x, vx, .node .red b y vy (.node .red c z vz d) =>
    .node .red (.node .black a x vx b) y vy (.node .black c z vz d)
  | color, l, k, v, r => .node color l k v r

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

/-!
`elements` 구현도 일반 BST와 같고, 노드의 색은 무시한다.
-/

def elements_aux : Tree α → List (Int × α) → List (Int × α)
  | .empty, acc => acc
  | .node _ l k v r, acc => elements_aux l ((k,v) :: elements_aux r acc)
def elements (t : Tree α) := elements_aux t []

/-!
Sedgewick은 왼쪽으로 기운 레드블랙 트리를 제안했다. 표현 불변식이 더 복잡해지는 대신 `balance` 함수는
단순해진다. `balance`의 경우가 줄면 정확성 증명에서 나눠 보아야 할 경우도 줄기 때문이다. 여기서는 `balance`의
경우 분석을 자동화할 예정이므로 경우가 많아도 괜찮다.
-/

/-!
## 경우 분석 자동화

레드블랙 트리 구현의 정확성을 본격적으로 검증하기 전에, `insert`의 결과가 항상 비어 있지 않은 트리임을
증명하며 준비하자. 까다로운 부분은 `balance`다. `unfold balance`를 실행하면 목표는 다음과 같은 모양이 된다.

```
(match c, l, k, v, r with
  | .black, .node .red (.node .red a x vx b) y vy c, z, vz, d => ...
  ...) ≠ .empty
```

손으로 계속할 수도 있다. `cases c`로 색을 알아내고, `cases l`을 하고, `l`의 색과 왼쪽 서브트리에도 `cases`를
적용하는 식으로 `match`가 계산될 때까지 이어 가면 된다. 매번 `match`가 막힌 대상을 경우로 나누는 일이다. 이런
반복은 자동화할 만하고, Lean에는 이미 그런 전술이 있다. `split`은 목표에서 `match`나 `if`를 찾아 갈래마다
목표를 하나씩 만든다. 여기서는 패턴 네 개와 나머지 하나를 합쳐 목표가 다섯 개이고, 어느 목표에서나 결과가
`node`임이 바로 드러난다. 서로 다른 생성자는 같을 수 없다는 사실을 `simp`가 알고 있으므로 이것으로 증명이
끝난다.
-/

private theorem balance_ne_empty (c : Color) (l : Tree α) (k : Int) (v : α) (r : Tree α) :
    balance c l k v r ≠ .empty := by
  unfold balance
  split <;> simp

/-!
`ins`에 관한 정리에서는 같은 전술로 두 조건식을 나눈다.
-/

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

/-!
이 경우 분석 자동화는 뒤의 증명에서도 유용하게 쓰인다.
-/

/-!
## 이진 탐색 트리의 불변식

레드블랙 트리의 BST 불변식은 `SearchTree`에서 정의한 일반 이진 탐색 트리의 불변식과 거의 같다. 각 노드의 색을
무시하고 키 타입을 `Nat`에서 `Int`로 바꾸면 된다.

트리 `t`의 모든 노드 `(k, v)`에서 `p k v`가 성립하면 `ForallT p t`가 성립한다.
-/

def ForallT (p : Int → α → Prop) : Tree α → Prop
  | .empty => True
  | .node _ l k v r => p k v ∧ ForallT p l ∧ ForallT p r

inductive BST : Tree α → Prop where
  | empty : BST .empty
  | node {l r : Tree α} {k : Int} {v : α} {c : Color} :
    ForallT (fun i _ => i < k) l → ForallT (fun i _ => k < i) r →
    BST l → BST r → BST (.node c l k v r)

theorem empty_tree_BST : BST (empty_tree : Tree α) := .empty

/-!
`insert`가 BST 불변식을 보존한다는 것, 즉 `BST t`이면 `BST (insert k v t)`임을 보이자. 증명에는 손이 좀 가지만
자동화의 도움을 받을 수 있다.

먼저 비어 있지 않은 트리가 BST라면 `balance`로 균형을 맞춘 결과도 BST임을 보이자. 경우를 나누는 방법은 이미
안다. 각 경우에서는 무엇을 할 수 있을까?

  - `ForallT _ (.node _ _ _ _ _)` 형태의 가정이나 목표는 정의를 펼쳐 논리곱으로 바꿀 수 있다.
  - `BST (.node _ _ _ _ _)` 형태의 가정은 역전할 수 있고, 같은 형태의 목표는 생성자로 증명할 수 있다. 두
    방향을 동치 하나로 묶어 두면 `simp`가 이 동치로 식을 바꿔 쓸 수 있다.
-/

private theorem bst_node_iff (c : Color) (l r : Tree α) (k : Int) (v : α) :
    BST (.node c l k v r) ↔
      ForallT (fun i _ => i < k) l ∧ ForallT (fun i _ => k < i) r ∧ BST l ∧ BST r := by
  constructor
  · intro h
    cases h with
    | node hl hr bl br => exact ⟨hl, hr, bl, br⟩
  · rintro ⟨hl,hr,bl,br⟩
    exact .node hl hr bl br

/-!
그러면 목표는 논리곱이 되고, 각 부분은 `assumption`과 `omega`로 풀릴 듯하다. 어디까지 되는지 보자.
`balance_BST`를 증명하려는 첫 시도는 다음과 같다.

```
  unfold balance
  split <;> revert hl hr bl br <;>
    simp only [bst_node_iff, ForallT, and_imp] <;> intros
  all_goals
    repeat' apply And.intro
    all_goals try first | assumption | omega
```

`revert`로 가정들을 목표에 되돌려 놓으면 `simp`가 가정과 목표를 함께 바꿔 쓴다. `and_imp`는 `A ∧ B → C`를
`A → B → C`로 바꾸므로 `intros`가 논리곱의 각 부분을 따로 도입한다.

여섯 가지 목표가 남는다. 전부 해결되지 않았으니 무엇에 막혔는지 살펴보자. 남은 목표는 모두 서브트리 전체의
노드에 어떤 부등식이 성립함을 보이는 문제다. 첫 번째 목표는 `ForallT (fun i _ => y < i) r`이고 다음 가정들에서
나온다.

```
ForallT (fun i _ => k < i) r
y < k
```

나머지 목표도 비슷하다. 증명을 이어 가려면 보조정리를 몇 개 준비해 두자.
-/

theorem ForallT_imp (p q : Int → α → Prop) (t : Tree α) (hp : ForallT p t)
    (h : ∀ k v, p k v → q k v) : ForallT q t := by
  induction t with
  | empty => trivial
  | node c l k v r ihl ihr => exact ⟨h k v hp.1, ihl hp.2.1, ihr hp.2.2⟩

theorem ForallT_greater (t : Tree α) (k j : Int) (h : ForallT (fun i _ => k < i) t)
    (hj : j < k) : ForallT (fun i _ => j < i) t :=
  ForallT_imp _ _ t h (fun _ _ hi => Int.lt_trans hj hi)
theorem ForallT_less (t : Tree α) (k j : Int) (h : ForallT (fun i _ => i < k) t)
    (hj : k < j) : ForallT (fun i _ => i < j) t :=
  ForallT_imp _ _ t h (fun _ _ hi => Int.lt_trans hi hj)

/-!
이제 증명 자동화로 돌아갈 수 있다. 시도할 방법의 목록에 두 보조정리를 추가한다.
`exact ForallT_less _ _ _ (by assumption) (by omega)`에서는 `assumption`이 찾은 가정에서 이전 경계 키가
정해지고, 새 경계 키와의 대소 관계는 `omega`가 증명한다. `all_goals t`는 모든 목표에 전술 `t`를 적용하고,
`first`는 나열한 방법 중 처음으로 성공하는 것을 쓴다.
-/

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

/-!
### 연습문제: 별 2개, 표준 (balanceP)

`balance`가 `ForallT p`를 보존함을 증명하라. `split`, `all_goals`, `<;>`를 써서 증명을 자동화하라.
-/

theorem balanceP (p : Int → α → Prop) (c : Color) (l r : Tree α) (k : Int) (v : α) :
    ForallT p l → ForallT p r → p k v → ForallT p (balance c l k v r) := by sorry

/-!
### 연습문제: 별 2개, 표준 (insP)

`ins`가 `ForallT p`를 보존함을 증명하라. 힌트: `t`에 대한 귀납법과 바로 앞의 보조정리를 써라. 경우 분석을
자동화할 필요는 없다.
-/

theorem insP (p : Int → α → Prop) (t : Tree α) (k : Int) (v : α) :
    ForallT p t → p k v → ForallT p (ins k v t) := by sorry

/-!
### 연습문제: 별 3개, 표준 (ins_BST)

`ins`가 `BST`를 보존함을 증명하라. `t`에 대한 귀납법으로 진행하면 된다. 이 문제에서도 경우 분석 자동화는 필요
없다.
-/

theorem ins_BST (t : Tree α) (k : Int) (v : α) : BST t → BST (ins k v t) := by sorry

/-!
### 연습문제: 별 2개, 표준 (insert_BST)

핵심 정리인 “`insert`는 `BST`를 보존한다”를 증명하라. 귀납법은 필요 없다.
-/

theorem insert_BST (t : Tree α) (k : Int) (v : α) : BST t → BST (insert k v t) := by sorry

/-!
## 검증

이제 레드블랙 트리가 맵의 등식 명세를 만족하는지 검증한다.

```
lookup d k empty_tree = d
lookup d k (insert k v t) = v
lookup d j (insert k v t) = lookup d j t       if k ≠ j
```

첫 등식은 바로 증명할 수 있다.
-/

theorem lookup_empty (d : α) (k : Int) : lookup d k empty_tree = d := rfl

/-!
다음 두 등식은 `balance` 때문에 조금 더 까다롭다.
-/

/-!
### 연습문제: 별 4개, 표준 (balance_lookup)

비어 있지 않은 트리에 `balance`를 적용해도 `lookup` 결과가 같음을 증명하라. `balance_BST`와 같은 증명 기법을
써라.
-/

theorem balance_lookup (d : α) (c : Color) (k j : Int) (v : α) (l r : Tree α) :
    BST l → BST r → ForallT (fun x _ => x < k) l → ForallT (fun x _ => k < x) r →
    lookup d j (balance c l k v r) =
      (if j < k then lookup d j l else if k < j then lookup d j r else v) := by sorry

/-!
### 연습문제: 별 3개, 표준 (lookup_ins_eq)

먼저 `insert` 대신 `ins`에 대해 두 번째 등식을 검증하라. `t`가 `BST`라는 증거에 귀납법을 적용하라.
`SearchTree`의 일반 이진 탐색 트리와 달리 여기서는 `BST t`라는 사전 조건이 꼭 필요하다.

힌트: 경우 분석을 자동화할 필요는 없다. 앞에서 `balance`와 `ins`에 대해 증명한 보조정리를 이용하라.
-/

theorem lookup_ins_eq (d : α) (t : Tree α) (k : Int) (v : α) :
    BST t → lookup d k (ins k v t) = v := by sorry

/-!
### 연습문제: 별 3개, 표준 (lookup_ins_neq)

세 번째 등식도 `insert` 대신 `ins`에 대해 검증하라. 두 번째 등식에 대한 힌트가 여기에도 적용된다.
-/

theorem lookup_ins_neq (d : α) (t : Tree α) (k j : Int) (v : α) :
    BST t → k ≠ j → lookup d j (ins k v t) = lookup d j t := by sorry

/-!
### 연습문제: 별 2개, 표준 (lookup_insert)

이제 `insert`에 대해 두 번째와 세 번째 등식의 검증을 마쳐라. 두 증명은 거의 같고 귀납법은 필요 없다.
-/

theorem lookup_insert_eq (d : α) (t : Tree α) (k : Int) (v : α) :
    BST t → lookup d k (insert k v t) = v := by sorry
theorem lookup_insert_neq (d : α) (t : Tree α) (k j : Int) (v : α) :
    BST t → k ≠ j → lookup d j (insert k v t) = lookup d j t := by sorry

/-!
연습문제를 모두 풀면 레드블랙 트리가 맵의 등식 명세를 만족한다는 검증이 끝난다. 핵심 정리는 다음과 같다.
-/

#check @empty_tree_BST
#check @insert_BST
#check @lookup_empty
#check @lookup_insert_eq
#check @lookup_insert_neq

/-!
이어서 `SearchTree`에서 `elements`에 대해 증명한 성질들을 다시 증명할 수도 있다. 하지만 `elements`는 색을
보지도 않고 트리의 균형을 조정하지도 않으므로, 앞 장의 증명을 가져와 조금만 수정하면 된다. 여기서는 이 반복
작업을 생략한다.
-/

/-!
## 효율

레드블랙 트리는 균형을 유지하므로 일반 탐색 트리보다 효율적이다. `insert`는 다음 두 레드블랙 불변식이
성립하도록 한다.

  - 지역 불변식: 빨간 노드의 자식은 빨간색일 수 없다.
  - 전역 불변식: 루트에서 잎까지 어떤 경로로 내려가도 검은 노드의 개수는 같다.

두 불변식이 성립하면 가장 깊은 잎의 깊이가 다른 잎 깊이의 두 배 정도를 넘지 않는다. 여기서는 이를 근사적으로
균형을 이루었다고 부른다. 노드 수가 `N`일 때 최대 깊이는 대략 `2 log N` 이하이므로 `insert`와 `lookup`의 실행
시간은 `O(log N)`이다.

Lean 함수는 수학적 함수이고 논리에는 그 함수를 계산하는 데 걸리는 시간이 나타나지 않는다. 그래서 로그 실행
시간을 `insert` 자체에 관한 정리로 쓸 수는 없다. 대신 트리가 근사적으로 균형을 이룬다는 성질은 증명할 수 있다.

다음 관계 `RB`는 레드블랙 불변식을 형식화한다. `RB t c n`은 `t`의 부모 색을 `c`라고 할 때 `t`가 레드블랙
불변식을 만족하고 검은 높이가 `n`이라는 뜻이다.

`t`가 트리 전체여서 부모가 없으면 `insert`가 루트를 검은색으로 칠한다. 따라서 존재하지 않는 부모의 색을
무엇으로 가정해도 된다. 빨간색이든 검은색이든 지역 불변식을 위반할 수 없다.

`t`가 잎일 때도 부모의 색은 상관없으며 검은 높이는 0이어야 한다.
-/

inductive RB : Tree α → Color → Nat → Prop where
  | empty (parent : Color) : RB .empty parent 0
  | red {l r : Tree α} {k : Int} {v : α} {n : Nat} :
    RB l .red n → RB r .red n → RB (.node .red l k v r) .black n
  | black {l r : Tree α} {k : Int} {v : α} {n : Nat} (parent : Color) :
    RB l .black n → RB r .black n → RB (.node .black l k v r) parent (n+1)

/-!
### 연습문제: 별 1개, 표준 (RB_blacken_parent)

부모를 검은색으로 바꿔도 레드블랙 불변식이 유지됨을 증명하라.
-/

theorem RB_blacken_parent (t : Tree α) (n : Nat) : RB t .red n → RB t .black n := by sorry

/-!
`NearlyRB`는 비어 있지 않고, 루트에서만 빨간 노드 두 개가 연달아 나올 수 있다는 예외를 제외하면 레드블랙
트리라는 뜻이다.
-/

inductive NearlyRB : Tree α → Nat → Prop where
  | red {l r : Tree α} {k : Int} {v : α} {n : Nat} :
    RB l .black n → RB r .black n → NearlyRB (.node .red l k v r) n
  | black {l r : Tree α} {k : Int} {v : α} {n : Nat} :
    RB l .black n → RB r .black n → NearlyRB (.node .black l k v r) (n+1)

/-!
### 연습문제: 별 4개, 표준 (ins_RB)

`ins`의 결과가 부모의 색에 따라 레드블랙 트리이거나 `NearlyRB`를 만족함을 증명하라.

`prove_RB` 전술을 제외한 증명은 이미 작성되어 있다. 매크로의 `sorry` 자리에 직접 자동화 전술을 넣어라.
`ins_not_E`와 `balance_BST`에서처럼 `repeat'` 안에 `first`를 써서 `split`, `cases`, `constructor`를 적용할
곳을 찾고, `assumption`과 앞서 증명한 보조정리도 활용하라.

매크로에 관해 두 가지를 알아 두자. 아래 증명에 나오는 `hl` 같은 이름은 매크로 안에서 보이지 않으므로 가정을
형태로 찾아야 한다. `assumption`이 그런 일을 하고, `rename NearlyRB _ _ => h`는 그런 형태의 가정에 `h`라는
이름을 붙인다. 필요하면 매크로 앞에 보조정리를 추가해도 된다.
-/

local macro "prove_RB" : tactic => `(tactic| sorry)

theorem ins_RB (k : Int) (v : α) (t : Tree α) (n : Nat) :
    (RB t .black n → NearlyRB (ins k v t) n) ∧ (RB t .red n → RB (ins k v t) .black n) := by
  induction t generalizing n with
  | empty => constructor <;> intro h <;> cases h <;> simp only [ins] <;> repeat constructor
  | node c l x w r ihl ihr =>
    constructor <;> intro h <;> cases h <;> simp only [ins]
    · rename_i hl hr
      -- 귀납 가정에 필요한 인자를 넣는다.
      have hl' := (ihl n).2 hl
      have hr' := (ihr n).2 hr
      -- 불필요한 가정을 정리한다.
      clear ihl ihr
      -- 이제 재귀 호출의 결과에 관해서는 위에서 얻은 사실만 필요하다.
      generalize ins k v l = l' at *
      generalize ins k v r = r' at *
      -- 자동화로 증명을 마친다.
      prove_RB
    · rename_i n hl hr
      have hl' := (ihl n).1 hl
      have hr' := (ihr n).1 hr
      clear ihl ihr
      generalize ins k v l = l' at *
      generalize ins k v r = r' at *
      prove_RB
    · rename_i n hl hr
      have hl' := (ihl n).1 hl
      have hr' := (ihr n).1 hr
      clear ihl ihr
      generalize ins k v l = l' at *
      generalize ins k v r = r' at *
      prove_RB

/-!
따라서 `ins`는 입력이 레드블랙 트리이면 레드블랙 트리를 돌려준다. 단, 부모의 색에 대한 가정은 바뀐다.
-/

theorem ins_red (k : Int) (v : α) (t : Tree α) (n : Nat) :
    RB t .red n → RB (ins k v t) .black n := (ins_RB k v t n).2

/-!
### 연습문제: 별 1개, 표준 (RB_blacken_root)

부모가 검은색이라고 가정한 서브트리의 루트를 검은색으로 바꿔도 레드블랙 불변식이 유지됨을 증명하라. 이때
서브트리의 검은 높이는 달라질 수 있고 부모의 색은 빨간색으로 가정해야 한다.
-/

theorem RB_blacken_root (t : Tree α) (n : Nat) :
    RB t .black n → ∃ n', RB (make_black t) .red n' := by sorry

/-!
### 연습문제: 별 1개, 표준 (insert_RB)

레드블랙 트리를 `insert`에 넣으면 다시 레드블랙 트리가 나옴을 증명하라. 이미 증명한 보조정리만으로 충분하다.
-/

theorem insert_RB (t : Tree α) (k : Int) (v : α) (n : Nat) :
    RB t .red n → ∃ n', RB (insert k v t) .red n' := by sorry

/-!
### 연습문제: 별 4개, 심화 (redblack_bound)

레드블랙 트리가 근사적으로 균형을 이룸을 확인해 보자. 아래 두 함수는 트리의 높이(최대 깊이)와 최소 깊이를
구한다. 높이가 최소 깊이의 두 배에 1을 더한 값 이하임을 증명하라. 다음 힌트를 참고하라.

  - `omega`는 `Nat`의 `min`과 `max`를 처리할 수 있다.
  - `RB`는 루트가 `black`이어야 한다고 요구하지 않는다.
  - 경로에 있는 검은 노드 수의 상한과 하한에 관한 보조정리를 하나씩 증명한 뒤 두 정리를 결합해 본 정리를
    증명하라.
  - 각 증명은 짧게 쓸 수 있다. 어려운 점은 어떤 보조정리가 도움이 될지 찾아내는 데 있다.
-/

def height : Tree α → Nat
  | .empty => 0
  | .node _ l _ _ r => 1 + max (height l) (height r)
def mindepth : Tree α → Nat
  | .empty => 0
  | .node _ l _ _ r => 1 + min (mindepth l) (mindepth r)

theorem redblack_balanced (t : Tree α) (c : Color) (n : Nat) :
    RB t c n → height t ≤ 2 * mindepth t + 1 := by sorry

/-!
## 컴파일한 코드의 성능

균형을 맞추면 무엇이 달라지는지 확인해 보자. 비교를 위해 같은 타입의 트리에 균형을 맞추지 않고 삽입하는 함수를
정의한다. 색은 무시하고 새 노드는 모두 검은색으로 만든다.
-/

def insert_unbalanced (x : Int) (v : α) : Tree α → Tree α
  | .empty => .node .black .empty x v .empty
  | .node c l y w r =>
    if x < y then .node c (insert_unbalanced x v l) y w r
    else if y < x then .node c l y w (insert_unbalanced x v r)
    else .node c l x v r

def fill (insertKey : Int → Nat → Tree Nat → Tree Nat) (n : Nat) : Tree Nat :=
  (List.range n).foldl (fun t (i : Nat) => insertKey i 1 t) empty_tree

#eval (height (fill insert_unbalanced 1000), height (fill insert 1000))
-- ==> (1000, 15)

/-!
`Extract`에서처럼 키 `n`개로 트리를 채운 다음 키 `n`개를 조회하고 조회하는 시간만 잰다.
-/

def benchmarkLookup (insertKey : Int → Nat → Tree Nat → Tree Nat) (n : Nat) (keyAt : Nat → IO Int) :
    IO (Nat × Nat) := do
  let mut tree : Tree Nat := empty_tree
  for i in [:n] do
    tree := insertKey (← keyAt i) 1 tree
  let start ← IO.monoNanosNow
  let mut hits := 0
  for i in [:n] do
    if lookup 0 (← keyAt i) tree = 1 then
      hits := hits + 1
  let finish ← IO.monoNanosNow
  return (hits, finish - start)

def benchmarkRandom (insertKey : Int → Nat → Tree Nat → Tree Nat) (n : Nat) : IO (Nat × Nat) :=
  benchmarkLookup insertKey n (fun _ => do return Int.ofNat (← IO.rand 0 (n - 1)))

def benchmarkConsecutive (insertKey : Int → Nat → Tree Nat → Tree Nat) (n : Nat) : IO (Nat × Nat) :=
  benchmarkLookup insertKey n (fun i => pure (Int.ofNat i))

/-!
네이티브 코드로 실행하려면 `lakefile.toml` 옆에 `BenchRedblack.lean` 파일을 만들고 다음 내용을 넣은 뒤

```
import SoftwareFoundation.«03_VFA».ch11_Redblack
open VFA.Redblack

def report (name : String) (run : IO (Nat × Nat)) : IO Unit := do
  let (hits, nanos) ← run
  IO.println s!"{name}: {hits} hits, {nanos / 1000} microseconds"

def main : IO Unit := do
  report "unbalanced, 1000000 random" (benchmarkRandom insert_unbalanced 1000000)
  report "unbalanced, 20000 random" (benchmarkRandom insert_unbalanced 20000)
  report "unbalanced, 20000 consecutive" (benchmarkConsecutive insert_unbalanced 20000)
  report "red-black, 1000000 random" (benchmarkRandom insert 1000000)
  report "red-black, 20000 random" (benchmarkRandom insert 20000)
  report "red-black, 20000 consecutive" (benchmarkConsecutive insert 20000)
```

`lakefile.toml` 끝에 다음을 추가하고

```
[[lean_exe]]
name = "benchredblack"
root = "BenchRedblack"
```

`lake exe benchredblack`를 실행한다. Apple M5 Pro에서 Lean 4.36으로 한 번 실행한 결과는 다음과 같다.

```
unbalanced, 1000000 random: 632277 hits, 432012 microseconds
unbalanced, 20000 random: 12568 hits, 2053 microseconds
unbalanced, 20000 consecutive: 20000 hits, 259201 microseconds
red-black, 1000000 random: 632138 hits, 429212 microseconds
red-black, 20000 random: 12668 hits, 2047 microseconds
red-black, 20000 consecutive: 20000 hits, 654 microseconds
```

위 측정값에서 다음을 알 수 있다.

  - 무작위 순서로 삽입한 키에서는 레드블랙 트리와 일반 BST의 속도가 비슷하다.
  - 연속된 값을 차례로 삽입한 키에서는 레드블랙 트리가 일반 BST보다 훨씬 빠르다.
  - 레드블랙 트리는 연속된 키에서도 무작위 키에서보다 느려지지 않는다. 여기서는 오히려 더 빠른데, 무작위
    키에서는 난수를 뽑는 시간도 측정값에 들어간다.
-/

end VFA.Redblack
