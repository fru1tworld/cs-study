import SoftwareFoundation.«03_VFA».ch08_SearchTree
import Std

/-!
# 추상 자료형
-/

namespace VFA.ADT

/-!
추상 자료형(ADT)은 값의 집합과 그 값에 적용할 수 있는 연산으로 정의한다. 정형 검증에서는 각 연산이 어떤 성질을
만족해야 하는지 밝히는 명세도 추상 자료형에 포함한다.

`SearchTree`에서 이진 탐색 트리(BST)를 구현할 때, 자료구조의 연산만으로는 만들 수 없는 트리를 배제하기 위해
표현 불변식을 유지했다. 이 불변식은 여러 연산의 사전 조건이 되었지만, 자료구조를 사용하는 쪽에서는 불변식의
세부 내용을 알 필요가 없었다.

이 장에서는 이런 인터페이스를 Lean으로 표현하는 방법을 살펴본다. `structure`에는 연산과 그 명세의 증명을 함께
담을 수 있고, `opaque` 정의를 사용하면 명세는 공개하면서 구현의 세부 사항은 감출 수 있다.

ML 계열 언어, 특히 OCaml에는 같은 목적의 모듈 시스템이 있다. 이를 알고 있다면 모듈 타입은 아래의 구조체에,
모듈은 그 구조체의 값에, 펑터는 그런 값을 돌려주는 평범한 함수에 대응한다고 보면 된다. 다음 자료에서 모듈
시스템을 다룬다.

  - Jason Hickey, _Introduction to Objective Caml_, 12장과 13장, 2008년.
    https://ocaml.org/learn/books.html 에서 볼 수 있다.
  - Xavier Leroy 외, _The OCaml System Manual_, 2장, 2020년.
    http://caml.inria.fr/pub/docs/manual-ocaml/ 에서 볼 수 있다.
-/

/-!
## 테이블 추상 자료형

연관 테이블은 키를 값에 대응시키는 추상 자료형이다. 맵(map)이라고도 하지만, 앞에서는 고차 함수로 구현한 특정
자료구조를 맵이라고 불렀다. 혼동을 피하기 위해 이 장에서는 테이블이라고 부른다.

아래 `structure`는 테이블 추상 자료형의 인터페이스를 선언한다. 매개변수는 값의 타입 `α`와 테이블의 타입
`T`이고, 키는 자연수다. 처음 네 필드는 데이터다.

  - `defaultValue`는 키에 처음 대응시키는 기본값이다. 테이블은 전함수여서 모든 키에 값이 대응된다.
  - `empty`는 모든 키에 기본값을 대응시키는 테이블이다.
  - `get k t`는 테이블 `t`에서 키 `k`에 대응하는 값 `v`다.
  - `set k v t`는 키 `k`에 `v`를 대응시키고 나머지 키에는 `t`와 같은 값을 대응시키는 테이블이다.

마지막 세 필드의 타입은 명제다. 이들은 테이블 연산이 만족해야 할 성질을 등식으로 나타낸다. 이런 필드는 그냥
가정하는 공리가 아니다. `Table α T` 타입의 값을 만드는 쪽은 증명을 제시해야 하고, 그 값을 받은 쪽은 이를
사용할 수 있다.
-/

structure Table (α : Type) (T : Type) where
  defaultValue : α
  empty : T
  get : Nat → T → α
  set : Nat → α → T → T
  get_empty_default : ∀ k, get k empty = defaultValue
  get_set_same : ∀ k v t, get k (set k v t) = v
  get_set_other : ∀ k k' v t, k ≠ k' → get k' (set k v t) = get k' t

/-!
## 함수로 `Table` 구현하기

`Table`을 구현하려면 그 타입의 값을 정의한다. 이 구현은 값의 타입 `α`와 기본값 `d`를 매개변수로 받으므로
함수다. 여기서 테이블은 키를 받아 값을 돌려주는 함수다.

구현을 작성할 때는 인터페이스에 적힌 성질을 정리로 증명해야 한다. Lean은 모든 필드가 있는지, 타입이 요구에
맞는지 확인한다.
-/

def funTable (d : α) : Table α (Nat → α) where
  defaultValue := d
  empty := fun _ => d
  get := fun k t => t k
  set := fun k v t k' => if k = k' then v else t k'
  get_empty_default := fun _ => rfl
  get_set_same := by intros; simp
  get_set_other := by intros; simp_all

/-!
예를 들어 값의 타입을 문자열로 정해 `funTable`로 테이블을 만들어 보자.
-/

abbrev StringFunTable := funTable ""
example : StringFunTable.get 0 StringFunTable.empty = "" := rfl
example : StringFunTable.get 0 (StringFunTable.set 0 "A" StringFunTable.empty) = "A" := rfl
example : StringFunTable.get 1 (StringFunTable.set 0 "A" StringFunTable.empty) = "" := rfl

/-!
### 연습문제: 별 2개, 표준, 선택 (NatFunTableExamples)

여기서는 `funTable`로 키를 `Nat` 타입의 값에 대응시키고 기본값은 `0`으로 쓰는 테이블을 만들었다. 다음 단위
테스트를 증명하고, `get`과 `set`의 동작을 확인하는 테스트를 더 작성하라.
-/

abbrev natFunTable := funTable (0 : Nat)
example : natFunTable.get 1 (natFunTable.set 1 7 natFunTable.empty) = 7 := by sorry
example : natFunTable.get 2 (natFunTable.set 1 7 natFunTable.empty) = 0 := by sorry

/-!
## 리스트로 `Table` 구현하기
-/

/-!
### 연습문제: 별 3개, 표준 (lists_table)

연관 리스트로 `Table`을 구현하라. 빈 테이블은 `[]`다. 연산을 정의한 다음 그에 관한 정리를 증명하라.
-/

namespace ListsTable
def get (d : α) (k : Nat) (t : List (Nat × α)) : α := by sorry
def set (k : Nat) (v : α) (t : List (Nat × α)) : List (Nat × α) := by sorry
theorem get_empty_default (d : α) (k : Nat) : get d k [] = d := by sorry
theorem get_set_same (d : α) (k : Nat) (v : α) (t : List (Nat × α)) :
    get d k (set k v t) = v := by sorry
theorem get_set_other (d : α) (k j : Nat) (v : α) (t : List (Nat × α)) :
    k ≠ j → get d j (set k v t) = get d j t := by sorry
end ListsTable

def listsTable (d : α) : Table α (List (Nat × α)) where
  defaultValue := d
  empty := []
  get := ListsTable.get d
  set := ListsTable.set
  get_empty_default := ListsTable.get_empty_default d
  get_set_same := ListsTable.get_set_same d
  get_set_other := ListsTable.get_set_other d

/-!
이제 앞에서 정의한 테이블의 인스턴스를 만든다. 다음 성질들은 인터페이스에 있는 법칙만으로 증명했으므로 연산을
어떻게 정의했는지와 상관없이 성립한다.
-/

abbrev StringListsTable := listsTable ""
example : StringListsTable.get 0 StringListsTable.empty = "" := StringListsTable.get_empty_default 0
example : StringListsTable.get 0 (StringListsTable.set 0 "A" StringListsTable.empty) = "A" :=
  StringListsTable.get_set_same _ _ _
example : StringListsTable.get 1 (StringListsTable.set 0 "A" StringListsTable.empty) = "" := by
  rw [StringListsTable.get_set_other 0 1 _ _ (by decide)]
  exact StringListsTable.get_empty_default 1

/-!
## 이진 탐색 트리로 `Table` 구현하기

함수나 연관 리스트로 테이블을 구현하면 효율이 떨어진다. 더 효율적인 테이블을 만들려면 이진 탐색 트리를 쓸 수
있다. `SearchTree`에서 `Tree`에 대해 증명한 세 가지 기본 등식을 이용하면 `Table`에 필요한 정리들을 쉽게 증명할
수 있다.
-/

def treeTable (d : α) : Table α (VFA.SearchTree.Tree α) where
  defaultValue := d
  empty := .empty
  get := VFA.SearchTree.lookup d
  set := VFA.SearchTree.insert
  get_empty_default := fun _ => rfl
  get_set_same := fun k v t => VFA.SearchTree.lookup_insert_eq t d k v
  get_set_other := fun k j v t h => VFA.SearchTree.lookup_insert_neq t d k j v h

/-!
## `elements` 연산을 제공하는 테이블

이제 `bound`와 `elements` 연산도 지원하는 테이블 인터페이스 `ETable`을 살펴보자.
-/

/-!
### `ETable`을 정의하는 첫 시도

`extends`는 이름 그대로 `Table`의 필드를 새 구조체에 모두 더한다. 같은 내용을 다시 쓰지 않아도 되고, 나중에
`Table`에 연산이나 법칙을 추가하면 이 인터페이스에도 자동으로 반영된다.
-/

structure ETableFirstAttempt (α T : Type) extends Table α T where
  bound : Nat → T → Bool
  elements : T → List (Nat × α)
  elements_complete : ∀ k v t, bound k t = true → get k t = v → (k,v) ∈ elements t
  elements_correct : ∀ k v t, (k,v) ∈ elements t → bound k t = true ∧ get k t = v

/-!
`SearchTree`에서는 이진 탐색 트리의 `elements` 연산이 정확하고 완전하다는 사실을 증명했다. 그러니 이진 탐색
트리로 `ETableFirstAttempt`를 구현할 수 있을 것이다. 직접 해 보자. `toTable := treeTable d`라고 쓰면
`treeTable d`의 연산을 다시 정의하지 않고 모두 가져올 수 있다. 새로 추가한 첫 번째 법칙도 문제없이 증명된다.
-/

example (d : α) (k : Nat) (v : α) (t : VFA.SearchTree.Tree α) :
    VFA.SearchTree.bound k t = true → (treeTable d).get k t = v →
      (k,v) ∈ VFA.SearchTree.elements t :=
  VFA.SearchTree.elements_complete _ k v d t

/-!
그러나 `elements_correct`를 증명할 때는 막힌다. 정리 `SearchTree.elements_correct`에는 사전 조건이 있어서,
`hin : (k,v) ∈ elements t`에 다음을 적용하면

```
refine VFA.SearchTree.elements_correct _ k v d t ?_ hin
```

목표 `BST t`가 남는다. `t`가 이진 탐색 트리의 불변식을 만족하는지는 알 수 없다. 사실 피해 갈 방법이 없다.
불변식을 어기는 트리에서는 이 법칙이 거짓이다. `SearchTree`의 `NotBst.t`에서는 잘못 배치한 키 2가 원소 목록에
있는데도 `bound`로 찾을 수 없다.
-/

theorem treeETable_first_attempt_counterexample :
    (2,"two") ∈ VFA.SearchTree.elements VFA.SearchTree.NotBst.t ∧
      VFA.SearchTree.bound 2 VFA.SearchTree.NotBst.t = false := by decide

/-!
### `ETable` 인터페이스 수정하기

`elements`의 정확성을 증명하려면 트리가 이진 탐색 트리의 불변식을 만족해야 한다. 따라서 인터페이스에 술어
`rep_ok`를 선언하고, `T` 타입의 값을 받는 연산에서 이를 사전 조건으로 사용한다. 연산의 결과도 표현 불변식을
만족한다는 법칙을 추가하면 불변식은 사후 조건이기도 하다. 여기에 `bound`의 명세도 추가한다.

  - `empty_ok`와 `set_ok`: `empty`와 `set`이 돌려주는 값은 표현 불변식을 만족한다.
  - `bound_empty`, `bound_set_same`, `bound_set_other`는 `bound`의 명세다.
  - `elements_complete`와 `elements_correct`는 `elements`의 명세다.
-/

structure ETable (α T : Type) extends Table α T where
  rep_ok : T → Prop
  bound : Nat → T → Bool
  elements : T → List (Nat × α)
  empty_ok : rep_ok empty
  set_ok : ∀ k v t, rep_ok t → rep_ok (set k v t)
  bound_empty : ∀ k, bound k empty = false
  bound_set_same : ∀ k v t, bound k (set k v t) = true
  bound_set_other : ∀ k j v t, k ≠ j → bound j (set k v t) = bound j t
  elements_complete : ∀ k v t, rep_ok t → bound k t = true → get k t = v → (k,v) ∈ elements t
  elements_correct : ∀ k v t, rep_ok t → (k,v) ∈ elements t → bound k t = true ∧ get k t = v

/-!
이제 이진 탐색 트리로 구현할 수 있다. 각 법칙은 `SearchTree`에 있는 정리 그대로다.
-/

def treeETable (d : α) : ETable α (VFA.SearchTree.Tree α) where
  toTable := treeTable d
  rep_ok := VFA.SearchTree.BST
  bound := VFA.SearchTree.bound
  elements := VFA.SearchTree.elements
  empty_ok := .empty
  set_ok := VFA.SearchTree.insert_BST
  bound_empty := fun _ => rfl
  bound_set_same := VFA.SearchTree.bound_set_same
  bound_set_other := VFA.SearchTree.bound_set_other
  elements_complete := fun k v t _ => VFA.SearchTree.elements_complete _ k v d t
  elements_correct := fun k v t => VFA.SearchTree.elements_correct _ k v d t

/-!
그중 몇몇은 그 장의 연습문제다. 증명이 `sorry`로 남아 있는 동안에는 이를 바탕으로 만든 아래의 정의들도 완성된
것이 아니다. `#print axioms treeETable`로 확인할 수 있다.

이제 테이블을 사용해 보자.
-/

abbrev StringTreeETable := treeETable ""
example : (0,"A") ∈ StringTreeETable.elements
    (StringTreeETable.set 0 "A" (StringTreeETable.set 1 "B" StringTreeETable.empty)) := by
  apply StringTreeETable.elements_complete
  · exact StringTreeETable.set_ok _ _ _ (StringTreeETable.set_ok _ _ _ StringTreeETable.empty_ok)
  · exact StringTreeETable.bound_set_same _ _ _
  · exact StringTreeETable.get_set_same _ _ _

/-!
## 캡슐화 (심화)

위의 `treeETable`은 내부 구현을 공개한다. 자료구조 수업에서 보통 감춰 두는 편이 좋다고 배우는 부분이다. 예를
들어 외부에서도 트리의 생성자 `empty`, `node`와 `get`의 구현을 볼 수 있다. 사용하는 쪽에서 트리를 직접 적을 수
있고, `StringTreeETable.get`이 `SearchTree.lookup ""`으로 펼쳐지므로 `rfl`로 증명된다.
-/

theorem exposed_trees_ex : StringTreeETable.get 0 (.node .empty 0 "A" .empty) = "A" := rfl
example : StringTreeETable.get 0 StringTreeETable.empty = "" := rfl

/-!
다른 많은 언어처럼 Lean에서도 이런 세부 사항을 캡슐화할 수 있다. 도구가 몇 가지 있고 각각 감추는 것이 다르다.

  - `private`은 다른 파일에서 _이름_을 쓸 수 없게 한다. 구조체의 생성자와 필드를 `private mk ::`,
    `private rep : ...`처럼 선언하면 다른 파일에서 값을 직접 만들거나 필드 이름을 쓸 수 없다. 다만 정의는
    그대로 있으므로 다른 파일에서도 `rfl`로 증명할 때 정의를 계산할 수 있다.
  - `opaque`는 _정의_를 감춘다. Lean은 `opaque` 정의의 본문을 검사하고 컴파일하지만, 논리에서는 같은 파일
    안에서도 절대 펼치지 않는다. 이 상수에 관해 알 수 있는 것은 타입뿐이다.
  - `module` 키워드로 시작하는 파일에서는 공개한 `def`의 본문도 `@[expose]`를 붙이지 않으면 다른 `module`
    파일에 보이지 않는다. 이 책의 장들은 그런 방식으로 작성하지 않았다.

명세만으로 테이블을 추론하고 싶으므로 `opaque`가 알맞다. 공개할 내용을 모두 타입에 넣으면 그 밖의 것은 쓸 수
없게 된다. 표현 타입도 감춰야 한다. `ETable String (Tree String)`처럼 매개변수로 두면 누구나 볼 수 있기
때문이다. 그래서 타입들을 연산과 함께 묶는다.
-/

structure PackedETable where
  Value : Type
  Rep : Type
  ops : ETable Value Rep

opaque treeETableFullyEncapsulated (α : Type) (d : α) : PackedETable :=
  ⟨α, VFA.SearchTree.Tree α, treeETable d⟩

/-!
그런데 이번에는 너무 많은 것을 감춘 탓에 테이블을 사용하기가 어렵다. `#check_failure` 명령은 항이 타입 검사를
통과하지 _못할_ 때 성공하며 오류를 출력한다.
-/

#check_failure (treeETableFullyEncapsulated String "").ops.get 0
  (treeETableFullyEncapsulated String "").ops.empty = ""
-- ==> Type mismatch: "" has type String
--     but is expected to have type (treeETableFullyEncapsulated String "").Value

/-!
내부 구현과 함께 값의 타입까지 감춘 것이 문제다. 함수에 `String`을 전달했고 함수는 이를 `Value`로 사용한다.
하지만 결과의 타입인 `PackedETable`에서 `Value`에 관해 알 수 있는 것은 `Type`이라는 사실뿐이다. 밖에서는 그
이상을 알 수 없다.
-/

#check (treeETableFullyEncapsulated String "").Value
-- ==> (treeETableFullyEncapsulated String "").Value : Type

#check_failure (rfl : (treeETableFullyEncapsulated String "").Value = String)

/-!
구현 중 필요한 부분은 골라서 공개해야 한다. 방금 본 값의 타입과 기본값이 그렇다. 모듈 시스템에서는 이를 공유
제약(sharing constraint)이라고 부른다. 여러 모듈에서 공유하는 정의가 서로 같아야 한다고 지정하는 것이다.
Lean에서는 특별한 기능이 필요 없다. 공개할 내용을 구조체의 매개변수나 법칙으로 타입에 넣으면 된다. 나머지
항목을 생략한 간단한 예제로 살펴보자.
-/

structure SimpleTable where
  Key : Type
  Value : Type
  defaultValue : Value
  Rep : Type

opaque simpleStringTable1 : SimpleTable := ⟨Nat, String, "", VFA.SearchTree.Tree String⟩

/-!
여기서는 `Value`의 구체적인 타입이 감춰져 있다.
-/

#check_failure (rfl : simpleStringTable1.Value = String)

structure SimpleTable2 (α : Type) where
  Key : Type
  defaultValue : α
  Rep : Type

opaque simpleStringTable2 : SimpleTable2 String := ⟨Nat, "", VFA.SearchTree.Tree String⟩

/-!
이제 값의 타입은 공개되지만 기본값의 정의는 감춰져 있다.
-/

#check simpleStringTable2.defaultValue
-- ==> simpleStringTable2.defaultValue : String

#check_failure (rfl : simpleStringTable2.defaultValue = "")

/-!
매개변수를 하나 더 두면 둘 다 공개된다. `SimpleTable3 String ""`이라는 타입에 그대로 나타나기 때문이다. 키
타입과 표현 타입은 여전히 감춰져 있다.
-/

structure SimpleTable3 (α : Type) (d : α) where
  Key : Type
  Rep : Type

opaque simpleStringTable3 : SimpleTable3 String "" := ⟨Nat, VFA.SearchTree.Tree String⟩

/-!
이 방법으로 트리 기반 테이블 구현에서 값의 타입과 기본값을 공개해 보자. `ETable`에는 이미 `defaultValue`
필드가 있으므로 이 필드가 매개변수 `d`와 같다는 법칙을 추가한다.
-/

structure SharedETable (α : Type) (d : α) where
  Rep : Type
  ops : ETable α Rep
  default_eq : ops.defaultValue = d

opaque treeETableEncapsulated (α : Type) (d : α) : SharedETable α d :=
  ⟨VFA.SearchTree.Tree α, treeETable d, rfl⟩

/-!
`get`의 구현을 감췄기 때문에 이 테이블에 관한 성질을 계산으로 증명할 수는 없다. `rfl`은 실패한다. 대신
인터페이스가 공개한 명세를 이용할 수 있다.
-/

example (k : Nat) :
    let t := treeETableEncapsulated String ""
    t.ops.get k t.ops.empty = "" := by
  intro t
  fail_if_success rfl
  rw [t.ops.get_empty_default]
  exact t.default_eq

/-!
표현 타입을 감췄으므로 이제 `node`와 `empty`를 사용해 임의로 트리를 만들어 넣을 수 없다.
-/

#check_failure (treeETableEncapsulated String "").ops.get 0
  (VFA.SearchTree.Tree.node .empty 0 "A" .empty)

/-!
이제 구현 코드를 들여다보지 않고도 명세만으로 추상 자료형의 동작을 추론할 수 있다. 실제 코드에서 인터페이스에
명세 주석을 다는 것도 이런 추론을 가능하게 하기 위해서다.
-/

/-!
### 연습문제: 별 4개, 심화, 선택 (elements_spec)

다음 인터페이스는 `SearchTree`에서 다룬 `elements` 명세의 나머지 성질도 공개한다. 정확성과 완전성의 역방향
성질, 정렬 여부, 중복이 없다는 성질이다. 이를 트리로 구현하라. 그런 다음 `treeETableEncapsulated`처럼 내부
표현을 캡슐화한 버전도 작성하라.
-/

structure SortedETable (α T : Type) extends ETable α T where
  complete_inverse : ∀ k v t, rep_ok t → bound k t = false → (k,v) ∉ elements t
  correct_inverse : ∀ k t, (∀ v, (k,v) ∉ elements t) → bound k t = false
  sorted : ∀ t, rep_ok t → ((elements t).map Prod.fst).Pairwise (· ≤ ·)
  nodup : ∀ t, rep_ok t → ((elements t).map Prod.fst).Nodup

def sortedTreeTable (d : α) : SortedETable α (VFA.SearchTree.Tree α) := by sorry

/-!
## 모델 기반 명세

지금까지는 테이블 연산의 성질을 등식으로 명시했다. 이번에는 `SearchTree`에서 살펴본 모델 기반 명세를 사용해
보자. 이 방식에서는 다음 두 가지를 한다.

  - 추상화 함수나 관계를 정의해 구현의 구체적인 값을 이미 잘 아는 타입의 추상적인 값에 대응시킨다.
  - 구체적인 값에 적용하는 연산과 추상적인 값에 적용하는 연산이 어떤 관계를 만족하는지 보인다.

추상적인 값은 `SearchTree`의 부분 맵 `PartialMap α`, 즉 키를 받아 `Option α`를 돌려주는 함수다. 그 장에서
정의한 `map_bound`를 그대로 쓰고, 기존 맵 연산에는 앞으로 쓸 테이블 명세에서 역할이 잘 드러나도록 새 이름을
붙인다.
-/

def map_update (k : Nat) (v : α) (m : VFA.SearchTree.PartialMap α) :=
  VFA.SearchTree.update m k v
def map_find (d : α) (k : Nat) (m : VFA.SearchTree.PartialMap α) :=
  VFA.SearchTree.find d k m
def empty_map : VFA.SearchTree.PartialMap α := fun _ => none

/-!
이제 테이블 인터페이스에 추상화 함수 `Abs`를 포함시키고, 이 함수를 사용해 연산의 명세를 작성할 수 있다. 아래
법칙에는 원래 연산을 그대로 적었다. 예를 들어 `VFA.SearchTree.update (Abs t) k v`는 정의에 따라
`map_update k v (Abs t)`와 같다.
-/

structure ETableAbs (α T : Type) where
  defaultValue : α
  empty : T
  get : Nat → T → α
  set : Nat → α → T → T
  bound : Nat → T → Bool
  elements : T → List (Nat × α)
  Abs : T → VFA.SearchTree.PartialMap α
  rep_ok : T → Prop
  empty_ok : rep_ok empty
  set_ok : ∀ k v t, rep_ok t → rep_ok (set k v t)
  empty_relate : Abs empty = fun _ => none
  bound_relate : ∀ t k, rep_ok t → VFA.SearchTree.map_bound k (Abs t) = bound k t
  lookup_relate : ∀ t k, rep_ok t → VFA.SearchTree.find defaultValue k (Abs t) = get k t
  insert_relate : ∀ t k v, rep_ok t → VFA.SearchTree.update (Abs t) k v = Abs (set k v t)
  elements_relate : ∀ t, rep_ok t → Abs t = VFA.SearchTree.map_of_list (elements t)

example (t : VFA.SearchTree.PartialMap α) (k : Nat) (v : α) :
    VFA.SearchTree.update t k v = map_update k v t := rfl

/-!
### 연습문제: 별 4개, 표준 (list_etable_abs)

연관 리스트를 내부 표현으로 사용해 `ETableAbs`를 구현하라. `ListsTable`에서처럼 연산과 법칙을 따로 정의하고
증명한 다음 필드를 채워도 된다.
-/

def listETableAbs (d : α) : ETableAbs α (List (Nat × α)) where
  defaultValue := d
  empty := by sorry
  get := by sorry
  set := by sorry
  bound := by sorry
  elements := by sorry
  Abs := by sorry
  rep_ok := by sorry
  empty_ok := by sorry
  set_ok := by sorry
  empty_relate := by sorry
  bound_relate := by sorry
  lookup_relate := by sorry
  insert_relate := by sorry
  elements_relate := by sorry

abbrev StringListETableAbs := listETableAbs ""

/-!
### 연습문제: 별 3개, 표준, 선택 (TreeTableModel)

`SearchTree`의 추상화 함수 `Abs`를 사용해 `ETableAbs`를 구현하라. 각 `relate` 법칙은 그 장의 연습문제에서
증명한 보조정리를 적용하면 쉽게 증명할 수 있다.
-/

def treeTableModel (d : α) : ETableAbs α (VFA.SearchTree.Tree α) := by sorry

/-!
### 연습문제: 별 2개, 심화, 선택 (TreeTableModel')

이번에는 `SearchTree`의 다른 추상화 함수 `Abs'`를 사용해 앞 문제를 다시 풀어라. 힌트: 앞의 풀이를 조금만
바꾸면 된다.
-/

def treeTableModel' (d : α) : ETableAbs α (VFA.SearchTree.Tree α) := by sorry

/-!
## 추상 자료형 검증 정리

등식으로 쓴 명세는 다음과 같이 검증한다.

  - 표현 타입의 어떤 값이 유효한지 나타내는 표현 불변식을 정의한다. 표현 타입에 적용하는 각 연산이 이 불변식을
    보존함을 증명한다.
  - 표현 불변식을 이용해 명세에 적힌 등식이 성립함을 확인한다.

모델 기반 명세는 다음과 같이 검증한다.

  - 표현 불변식을 정의하고 각 연산이 이를 보존함을 증명한다.
  - 표현 타입의 값을 추론하기 쉬운 다른 타입의 값에 대응시키는 추상화 함수를 정의한다.
  - 구체적인 연산을 한 뒤 추상화한 결과가 먼저 추상화한 뒤 대응하는 추상 연산을 한 결과와 같음을 증명한다.
-/

/-!
## 또 다른 추상 자료형, 큐

다음은 먼저 넣은 값이 먼저 나오는 FIFO 큐의 인터페이스와 대수적 명세다. 빈 큐에도 연산을 정의하기 위해
`peek`는 기본값을 인자로 받고, `deq`는 빈 큐에 적용하면 빈 큐를 돌려준다.
-/

structure Queue (α Q : Type) where
  empty : Q
  is_empty : Q → Bool
  enq : Q → α → Q
  deq : Q → Q
  peek : α → Q → α
  is_empty_empty : is_empty empty = true
  is_empty_nonempty : ∀ q v, is_empty (enq q v) = false
  peek_empty : ∀ d, peek d empty = d
  peek_nonempty : ∀ d q v, peek d (enq q v) = peek v q
  deq_empty : deq empty = empty
  deq_nonempty : ∀ q v, deq (enq q v) = if is_empty q then q else enq (deq q) v

/-!
### 연습문제: 별 3개, 표준 (list_queue)

`List Nat`을 내부 표현으로 사용해 인터페이스를 구현하고 검증하라. 간단히 하기 위해 값의 타입은 `Nat`으로
정했다. 적어도 한 연산에는 선형 시간이 걸린다. 그 연산을 `enq`로 정하는 편을 권한다. 증명은 모두 어렵지 않다.
-/

def listQueue : Queue Nat (List Nat) where
  empty := by sorry
  is_empty := by sorry
  enq := by sorry
  deq := by sorry
  peek := by sorry
  is_empty_empty := by sorry
  is_empty_nonempty := by sorry
  peek_empty := by sorry
  peek_nonempty := by sorry
  deq_empty := by sorry
  deq_nonempty := by sorry

/-!
다음은 큐의 인터페이스와 모델 기반 명세다. 여기서 사용할 구현은 표현 불변식이 필요 없으므로 `rep_ok`는
생략한다.
-/

structure QueueAbs (α Q : Type) where
  empty : Q
  is_empty : Q → Bool
  enq : Q → α → Q
  deq : Q → Q
  peek : α → Q → α
  Abs : Q → List α
  empty_relate : Abs empty = []
  enq_relate : ∀ q v, Abs (enq q v) = Abs q ++ [v]
  peek_relate : ∀ d q, peek d q = (Abs q).headD d
  deq_relate : ∀ q, Abs (deq q) = (Abs q).tail

/-!
### 연습문제: 별 3개, 표준 (two_list_queue)

아래 `QueueAbs` 구현은 리스트 두 개를 사용한다. 리스트 하나를 쓸 때와 달리 연산당 분할 상환 시간이 상수다.
`(f, b)`는 앞쪽 리스트 `f`와 뒤쪽 리스트 `b`로 이루어진 큐이고, `b`에는 원소를 거꾸로 저장한다. 이 구현을
검증하라. 처음 두 법칙은 이미 증명되어 있다. 나머지 두 법칙 `peek_relate`와 `deq_relate`는 `twoListQueueAbs`의
정의에서 직접 채워야 한다.
-/

namespace TwoListQueue
abbrev Q := List Nat × List Nat
def Abs (q : Q) := q.1 ++ q.2.reverse
def empty : Q := ([],[])
def is_empty (q : Q) := q.1.isEmpty && q.2.isEmpty
def enq (q : Q) (v : Nat) : Q := (q.1,v :: q.2)
def deq : Q → Q
  | ([],b) => (b.reverse.tail,[])
  | (_ :: f,b) => (f,b)
def peek (d : Nat) : Q → Nat
  | ([],b) => b.reverse.headD d
  | (x :: _,_) => x
theorem empty_relate : Abs empty = [] := rfl
theorem enq_relate (q : Q) (v : Nat) : Abs (enq q v) = Abs q ++ [v] := by
  simp [Abs, enq, List.append_assoc]
end TwoListQueue

def twoListQueueAbs : QueueAbs Nat TwoListQueue.Q where
  empty := TwoListQueue.empty
  is_empty := TwoListQueue.is_empty
  enq := TwoListQueue.enq
  deq := TwoListQueue.deq
  peek := TwoListQueue.peek
  Abs := TwoListQueue.Abs
  empty_relate := TwoListQueue.empty_relate
  enq_relate := TwoListQueue.enq_relate
  peek_relate := by sorry
  deq_relate := by sorry

/-!
## 표현 불변식과 부분집합 타입

지금까지는 표현 불변식을 지켜야 할 때마다 연산에 사전 조건과 사후 조건을 붙였다. 예를 들어 테이블의 `elements`
연산이 올바르게 동작하려면 입력 테이블이 `rep_ok`를 만족해야 했다. 그래서 `∀ t : T, rep_ok t → ...`처럼 명제를
썼다. `T`에는 여러 값이 속하지만 `rep_ok`를 요구해 그중 일부만 대상으로 삼은 것이다.

Lean에서는 어떤 타입의 값이 특정 명제를 만족해야 한다는 요구를 타입에 직접 담을 수 있다. 다음 타입을 보자.

```
{ x : α // p x }
```

이 타입은 `α`의 값 `x` 중 `p`를 만족하는 값들로 이루어진다. `p`의 타입은 `α → Prop`이다. 수학에서 조건으로
집합을 나타내는 표기와 닮은 것은 의도적인 선택이다. 이런 타입을 부분집합 타입이라고 하고, Lean에서는
서브타입(subtype)이라고 부른다.
-/

/-!
### 예제: 짝수인 자연수

자연수 중 짝수만 모은 부분집합 타입은 다음과 같이 정의할 수 있다.
-/

def EvenNat := { x : Nat // ∃ k, x = 2*k }

/-!
하지만 `2`를 `EvenNat` 타입의 값으로 쓰려고 하면 Lean은 거부한다.
-/

#check_failure (2 : EvenNat)

/-!
`2`는 `Nat`이고, 아직 짝수임을 보이지 않았기 때문이다. 증명은 간단하다.
-/

theorem Even2 : ∃ k : Nat, 2 = 2*k := ⟨1,rfl⟩

/-!
이제 이 증명을 함께 제출하면 Lean이 `two`를 `EvenNat` 값으로 받아들인다. 생성자는 `Subtype.mk`이고 값과 증명을
받는다. 보통 꺾쇠괄호로 쓴다.
-/

#check @Subtype.mk

def two : EvenNat := ⟨2,Even2⟩

/-!
`two`를 만드는 또 다른 방법은 전술을 사용하는 것이다. `ProofObjects`에서 잠깐 본 방법이다.
-/

def two' : EvenNat := by
  refine ⟨2, ?_⟩
  exact ⟨1, rfl⟩

/-!
부분집합 타입을 다룰 때는 이 기법이 유용하다. 증명 객체를 직접 작성하는 수고를 덜 수 있기 때문이다.

`EvenNat` 값 하나에는 `Nat` 값과 그 수가 짝수라는 증명이 함께 들어 있다. 각 구성 요소를 꺼내려면 사영 함수
`val`과 `property`를 사용한다.
-/

#check_failure (1 + two = 3)

#check @Subtype.val
theorem plus_two : 1 + two.val = 3 := rfl

#check @Subtype.property
theorem Even2' : ∃ k, two.val = 2*k := two.property

/-!
### 부분집합 타입 정의하기

지금까지 Lean의 논리에서 접한 대부분의 개념처럼, 부분집합 타입도 언어에 내장된 기능이 아니라 라이브러리에서
정의한 것이다. `{ x : α // p x }`는 `Subtype (fun x : α => p x)`를 쓰는 표기일 뿐이다. 다음과 같이 직접 정의할
수도 있다.
-/

namespace SigSandbox
inductive Sig (p : α → Prop) where
  | exist (x : α) : p x → Sig p

/-!
`Sig`라는 이름은 그리스 대문자 시그마에서 따왔다. 부분집합 타입은 타입 이론에서 시그마 타입 또는 의존 합이라고
부르는 타입과 비슷하다.

부분집합 타입은 존재 한정과도 닮았다. 존재 한정을 어떻게 정의했는지 떠올려 보자.
-/

inductive Ex (p : α → Prop) : Prop where
  | intro (x : α) : p x → Ex p

/-!
차이는 `Sig`가 `Type`을 만들고 `Ex`가 `Prop`을 만든다는 점이다. 앞의 값은 계산에 사용할 수 있고 뒤의 값은
논리적 명제의 증명이다. 그래서 `Sig`는 패턴 매칭으로 조건을 만족하는 값을 꺼낼 수 있다.
-/

def proj1_sig {p : α → Prop} : Sig p → α
  | .exist x _ => x
theorem proj2_sig {p : α → Prop} (e : Sig p) : p (proj1_sig e) := by
  cases e with
  | exist x hx => exact hx

/-!
하지만 `Ex`에서는 그렇게 할 수 없다. 오류 메시지는 이 타입의 제거 규칙으로는 `Prop`에 속하는 것만 만들 수
있다고 알려 준다.
-/

#check_failure (fun {α : Type} {p : α → Prop} (e : Ex p) => (match e with | .intro x _ => x : α))
end SigSandbox

/-!
이런 제한에는 이유가 있다. Lean에서는 같은 명제의 두 증명이 항상 같으므로, 증명에서 값을 꺼내 주는 함수가
있다면 서로 같은 증명을 구별하게 된다. 공리 `Classical.choice`에 바탕을 둔 `Classical.choose`로 어떤 값을 얻을
수는 있지만, 이를 데이터로 쓰는 정의는 `noncomputable`이 된다.
-/

/-!
### 예제: 벡터

벡터는 길이를 알고 있는 리스트다. `VectorRep α`의 값 `(xs, n)`에는 `n`이 `xs`의 길이와 같아야 한다는 표현
불변식이 있다.
-/

abbrev VectorRep (α : Type) := { p : List α × Nat // p.1.length = p.2 }

/-!
이 불변식은 타입 자체가 보장한다. 불변식을 증명하지 않고는 `VectorRep α` 값을 만들 수 없기 때문이다.
-/

/-!
### 연습문제: 별 1개, 표준 (a_vector)

원하는 벡터를 하나 만들어라.
-/

def a_vector : VectorRep Nat := by sorry

/-!
### 연습문제: 별 2개, 표준 (vector_cons_correct)

벡터 맨 앞에 원소를 붙이는 cons 연산을 정의하라. 이것은 `theorem`이 아니라 `def`다. 정확성을 증명할 때 정의를
펼쳐야 하기 때문이다.
-/

def vector_cons (x : α) (v : VectorRep α) : VectorRep α := by sorry

/-!
작성한 cons 연산이 올바르게 동작함을 증명하라.
-/

def list_of_vector (v : VectorRep α) := v.val.1
theorem vector_cons_correct (x : α) (v : VectorRep α) :
    list_of_vector (vector_cons x v) = x :: list_of_vector v := by sorry

/-!
### 연습문제: 별 2개, 표준 (vector_app_correct)

벡터 두 개를 이어 붙이는 연산을 정의하라.
-/

def vector_app (v w : VectorRep α) : VectorRep α := by sorry

/-!
작성한 이어 붙이기 연산의 정확성을 증명하라.
-/

theorem vector_app_correct (v w : VectorRep α) :
    list_of_vector (vector_app v w) = list_of_vector v ++ list_of_vector w := by sorry

/-!
### 부분집합 타입으로 이진 탐색 트리의 불변식 보장하기

이번에는 부분집합 타입으로 `elements` 연산을 지원하는 트리 기반 테이블을 다시 구현해 보자. 앞에서는
인터페이스와 명세에 `rep_ok`를 추가해야 했지만, 부분집합 타입을 쓰면 이 조건을 따로 적을 필요가 없다. 어디에도
`rep_ok`가 나오지 않는다는 점에 주목하라.
-/

structure ETableSubset (α T : Type) extends Table α T where
  bound : Nat → T → Bool
  elements : T → List (Nat × α)
  bound_empty : ∀ k, bound k empty = false
  bound_set_same : ∀ k v t, bound k (set k v t) = true
  bound_set_other : ∀ k j v t, k ≠ j → bound j (set k v t) = bound j t
  elements_complete : ∀ k v t, bound k t = true → get k t = v → (k,v) ∈ elements t
  elements_correct : ∀ k v t, (k,v) ∈ elements t → bound k t = true ∧ get k t = v

/-!
이제 테이블의 타입 자체가 `BST` 조건을 보장해야 한다.
-/

abbrev ValidTree (α : Type) := {t : VFA.SearchTree.Tree α // VFA.SearchTree.BST t}

/-!
연산 결과의 내부 표현이 유효함을 별도 정리로 증명하던 대신, 연산이 만들어 내는 값에 그 증명을 함께 담는다.
`empty`와 `set`은 트리와 증명을 함께 돌려준다. `get`, `bound`, `elements`에서는 테이블에서 트리를 꺼내기 위해
사영 `t.val`을 사용한다. 법칙의 증명은 조금만 바꾸면 된다. 트리 `t.val`에 대해 증명하고, 표현 불변식이 필요한
`elements_correct`에서는 `t.property`를 사용한다.
-/

def treeETableSubset (d : α) : ETableSubset α (ValidTree α) where
  defaultValue := d
  empty := ⟨.empty, .empty⟩
  get := fun k t => VFA.SearchTree.lookup d k t.val
  set := fun k v t => ⟨VFA.SearchTree.insert k v t.val,
    VFA.SearchTree.insert_BST k v t.val t.property⟩
  get_empty_default := fun _ => rfl
  get_set_same := fun k v t => VFA.SearchTree.lookup_insert_eq t.val d k v
  get_set_other := fun k j v t h => VFA.SearchTree.lookup_insert_neq t.val d k j v h
  bound := fun k t => VFA.SearchTree.bound k t.val
  elements := fun t => VFA.SearchTree.elements t.val
  bound_empty := fun _ => rfl
  bound_set_same := fun k v t => VFA.SearchTree.bound_set_same k v t.val
  bound_set_other := fun k j v t => VFA.SearchTree.bound_set_other k j v t.val
  elements_complete := fun k v t => VFA.SearchTree.elements_complete α k v d t.val
  elements_correct := fun k v t => VFA.SearchTree.elements_correct α k v d t.val t.property

/-!
### 연습문제: 별 4개, 심화 (ListsETable)

중복 키를 허용하지 않는 연관 리스트로 `ETableSubset`을 구현하라. 이 표현 불변식은 부분집합 타입으로 보장한다.
리스트를 정렬해 둘 필요는 없으므로 `elements`는 연관 리스트를 그대로 반환하면 된다. 반면 `set`에는 선형 시간이
걸린다.
-/

def listsETable (d : α) : ETableSubset α {xs : List (Nat × α) // (xs.map Prod.fst).Nodup} := by sorry

end VFA.ADT
