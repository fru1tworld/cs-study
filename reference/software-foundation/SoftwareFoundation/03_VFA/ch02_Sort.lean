import Std
import SoftwareFoundation.«03_VFA».ch01_Perm

namespace VFA.Sort

/-!
# Sort: 삽입 정렬

퀵 정렬, 병합 정렬, 힙 정렬 등 여러 알고리즘으로 기대 시간 O(N log N)에 정렬할 수 있다. 하지만 입력이 작을 때는 삽입
정렬처럼 간단한 이차 시간 알고리즘이 실제로 더 빠를 수 있다. 구현과 검증이 더 쉽다는 것은 분명하다.

삽입 정렬이 잘 기억나지 않거나 접한 지 오래되었다면 위키백과나 일반적인 알고리즘 교재를 참고하자. 예를 들면 다음과
같다.

  - Sedgewick과 Wayne, 《Algorithms》 제4판, Addison Wesley, 2011년, 2.0절과 2.1절.
  - Cormen, Leiserson, Rivest, 《Introduction to Algorithms》 제3판, MIT Press, 2009년, 2.1절.

## 삽입 정렬 프로그램

삽입 정렬은 보통 배열을 다루는 명령형 프로그램으로 소개하지만 연결 리스트를 다루는 함수형 프로그램으로도 잘 동작한다.

`insert i l`은 정렬된 리스트 `l`의 올바른 위치에 `i`를 삽입한다. 사전 조건은 `l`이 이미 정렬되어 있다는 것이다.
-/

def insert (i : Nat) : List Nat → List Nat
  | [] => [i]
  | x :: xs => if i ≤ x then i :: x :: xs else x :: insert i xs

def sort : List Nat → List Nat
  | [] => []
  | x :: xs => insert x (sort xs)

example : sort [3,1,4,1,5,9,2,6,5,3,5] = [1,1,2,3,3,4,5,5,5,6,9] := rfl

/-!
Sedgewick과 Wayne, 그리고 Cormen, Leiserson, Rivest가 짚지 않는 점이 있다. 정렬 방법에는 배열에서 원소를 교환하는
모델만 있는 것이 아니다. 여기서는 함수형 프로그램을 작성하므로 보통 수열을 연결 리스트로 표현하고, 기존 리스트의
연결을 직접 바꾸어 원소를 끼워 넣지 않는다.

함수형 리스트가 그렇듯 `sort`의 출력은 입력과 일부 메모리를 공유할 수 있다. 다음 예를 보자.
-/

#eval insert 7 [1, 3, 4, 8, 12, 14, 18]
-- ==> [1, 3, 4, 7, 8, 12, 14, 18]

/-!
이 리스트의 꼬리 `12 :: 14 :: 18 :: []`는 `insert`가 변경하거나 다시 만들지 않는다. 반면 앞부분
`1 :: 3 :: 4 :: 7 :: ...`은 `insert`가 새로 만든 노드들이다. 원래 리스트의 처음 세 노드 `1 :: 3 :: 4 :: ...`는 다른
자료구조에서 참조하지 않는다면 해제할 수 있다. 컴파일된 Lean 프로그램은 참조 횟수를 세어 이를 관리한다. 노드마다
자신을 가리키는 참조가 몇 개인지 기록해 두고, 그 수가 0이 되면 노드를 해제한다. 따라서 이와 같은 전형적인 경우의
비용은 다음과 같다.

  - 시간 비용 = 4X
  - 공간 비용 = (4-3)Y = Y

X와 Y는 꼬리 길이에 무관한 상수다. Y는 리스트 노드 하나의 바이트 수로, 구현에서 생성자 태그를 처리하는 방식에 따라
2~4워드에 해당한다. (4-3)은 새 노드 네 개가 만들어지고 기존 노드 세 개는 해제 대상이 된다는 뜻이다.

여기서 시간·공간 비용까지 증명하지는 않지만 실제로 성립하는 성질이므로 염두에 두자.

## 정확성 명세

정렬 알고리즘은 원소를 재배열해 순서대로 놓인 리스트를 만들어야 한다. Lean에서 이를 형식화하는 방법은 여러 가지다. 한
가지는 다음 조건을 표현하는 귀납적 관계를 정의하는 것이다.

  - 빈 리스트는 정렬되어 있다.
  - 원소가 하나인 리스트는 정렬되어 있다.
  - 인접한 두 원소는 항상 올바른 순서로 놓여야 한다.
-/

inductive Sorted : List Nat → Prop where
  | nil : Sorted []
  | one (x : Nat) : Sorted [x]
  | cons : x ≤ y → Sorted (y :: xs) → Sorted (x :: y :: xs)

example : Sorted [1, 3, 4] :=
  .cons (by decide) (.cons (by decide) (.one 4))

/-!
이 정의가 가장 먼저 떠오르지는 않을 수 있다. 인접 여부에 관계없이 리스트의 임의의 두 원소가 올바른 순서로 놓여야 한다는
정의가 더 익숙할지도 모른다. 이 아이디어도 형식화해 보자.

리스트 `xs`의 인덱스로 표현해 보자. 유효한 두 인덱스 `i`, `j`에 대해 `i < j`이면 인덱스 `i`에 있는 원소가 인덱스 `j`에
있는 원소보다 작거나 같아야 한다. 그런데 Lean에서 원소를 찾는 함수는 모든 입력에 대해 정의되어야 한다. 범위를 벗어난
인덱스에서도 결과를 반환해야 하므로 형식화가 조금 복잡해진다. `xs[i]` 표기는 `i`가 범위 안에 있다는 증명을 요구해 이
문제를 피하지만, 그러면 정의 안에서 그런 증명을 마련해 주어야 한다. Lean 라이브러리에는 어떤 인덱스든 받는 함수가 두 개
있다.
-/

#check List.getD
-- ==> List.getD.{u_1} {α : Type u_1} (as : List α) (i : Nat) (fallback : α) : α
#check (fun (xs : List Nat) (i : Nat) => xs[i]?)
-- ==> fun xs i => xs[i]? : List Nat → Nat → Option Nat

/-!
두 함수는 서로 다른 방식으로 모든 입력을 처리한다.

  - `xs.getD i d`는 기본값 `d`를 인수로 하나 더 받아 인덱스가 범위를 벗어나면 그 값을 반환한다.
  - `xs[i]?`는 인덱스가 범위 안이면 `some v`를, 범위를 벗어나면 오류를 뜻하는 `none`을 반환한다.
-/

#eval [1, 3, 4].getD 3 0
-- ==> 0
#eval ([1, 3, 4] : List Nat)[3]?
-- ==> none

/-!
`getD`를 사용하려면 인덱스가 범위 안에 있다는 조건을 명시해야 한다.
-/

def sorted'' (xs : List Nat) : Prop :=
  ∀ i j : Nat, i < j → j < xs.length → xs.getD i 0 ≤ xs.getD j 0

/-!
여기서는 기본값을 0으로 정했지만 어떤 값을 골라도 상관없다. 우리가 넘기는 `i`와 `j`에 대해서는 기본값이 반환될 일이
없기 때문이다.

`xs[i]?`를 사용하면 전제 조건을 더 추가해야 한다.
-/

def sorted' (xs : List Nat) : Prop :=
  ∀ i j a b : Nat, i < j → xs[i]? = some a → xs[j]? = some b → a ≤ b

/-!
두 번의 조회가 모두 `some`을 반환한다는 사실에 `i`와 `j`가 유효하다는 조건이 이미 들어 있다.

정렬 상태를 표현하는 세 정의 모두 타당하다. 실제 증명에서는 `length`를 언급할 필요가 없는 `sorted'`가 `sorted''`보다
다루기 쉽다. 인덱스조차 필요 없는 `Sorted`가 그중 가장 쉽다.

`Sorted`를 사용해 올바른 정렬 알고리즘의 의미를 명세하자. `f xs`가 `Sorted`를 만족하고 입력의 순열이면 `f`는 올바른 정렬
알고리즘이다.
-/

def is_a_sorting_algorithm (f : List Nat → List Nat) : Prop :=
  ∀ xs, xs.Perm (f xs) ∧ Sorted (f xs)

/-!
## 정확성 증명

다음 연습문제들에서 삽입 정렬의 정확성을 증명하자.

#### 연습문제: 별 3개, 표준 (insert_sorted)

원소를 삽입해도 정렬 상태가 유지됨을 증명하자. 가설 `h : Sorted l`을 도입한 다음 `l`이 아니라 `h`에 귀납법을 적용하고,
`insert`의 정의로 단순화한다. `Perm`에서 본, 비교 결과로 경우를 나누는 전술을 활용하자. `by_cases`나 `split` 다음에
`omega`를 쓰면 된다.
-/

theorem insert_sorted (a : Nat) (l : List Nat) : Sorted l → Sorted (insert a l) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (sort_sorted)

`insert_sorted`를 사용해 삽입 정렬이 정렬된 리스트를 만든다는 것을 증명하자.
-/

theorem sort_sorted (l : List Nat) : Sorted (sort l) := by sorry

/-!
#### 연습문제: 별 3개, 표준 (insert_perm)

다음 보조정리는 곧 쓰게 된다. 라이브러리에서 `List.Perm`에 관해 도움이 되는 정리를 찾아 활용하자.
-/

theorem insert_perm (x : Nat) (l : List Nat) : (x :: l).Perm (insert x l) := by sorry

/-!
#### 연습문제: 별 3개, 표준 (sort_perm)

`insert_perm`을 사용해 `sort`의 결과가 입력의 순열임을 증명하자.
-/

theorem sort_perm (l : List Nat) : l.Perm (sort l) := by sorry

/-!
#### 연습문제: 별 1개, 표준 (insertion_sort_correct)

정확성 증명을 마무리하자!
-/

theorem insertion_sort_correct : is_a_sorting_algorithm sort := by sorry

/-!
## 명세 자체의 타당성 확인하기 (심화)

프로그램이 주어진 명세를 만족한다는 것은 증명할 수 있다. 그렇다면 그 명세가 우리가 원하던 것이라는 사실도 증명할 수
있을까? 그럴 수는 없다. 출발점은 우리 머릿속의 비형식적인 요구 사항이기 때문이다. 앨런 펄리스의 말처럼 “비형식적인
것에서 형식적인 것으로 형식적 수단만을 써서 나아갈 수는 없다.”

다만 같은 명세를 서로 다른 두 방식으로 적고 두 표현이 동치임을 증명하면 명세를 더 신뢰할 수 있다.

#### 연습문제: 별 4개, 심화 (sorted_sorted')

힌트: 리스트 `al` 대신 `al`이 정렬되어 있다는 증거에 귀납법을 적용하자. 조금 까다로운 증명이므로 접근 방법을 고민하고
한두 가지 다른 아이디어도 시도해 보자.
-/

theorem sorted_sorted' (al : List Nat) : Sorted al → sorted' al := by sorry

/-!
#### 연습문제: 별 3개, 심화 (sorted'_sorted)

여기서는 `sorted'`가 귀납적 술어가 아니므로 리스트의 정렬 상태에 대한 증거에 귀납법을 적용할 수 없다. 그래도 앞의
증명보다는 수월하다.
-/

theorem sorted'_sorted (al : List Nat) : sorted' al → Sorted al := by sorry

/-!
## 다른 명세에서 출발해 정확성 증명하기 (선택)

프로그램 명세를 어떻게 작성하느냐에 따라 정확성 증명이 더 쉽거나 어려워질 수 있다. `Sorted`와 `sorted'`가 동치임을
보았지만 `sorted'`에서 직접 삽입 정렬의 정확성을 증명하는 일은 훨씬 어렵다.

직접 시도해 보자. 저자들이 아는 가장 좋은 증명에서는 보조정리 `nth_error_insert`가 꼭 필요하므로 먼저 증명하는 편이
좋다. 이 이름은 `l[i]?`처럼 동작하는 조회 함수의 이름에서 왔다. 다른 보조정리도 필요할 수 있다. 어쩌면 더 간단한 방법을
찾을지도 모른다!

이 증명에서는 `sorted_sorted'`, `sorted'_sorted`, `insert_sorted`, `sort_sorted`를 사용하지 말자. 그렇게 하면 연습의
취지가 사라진다.

#### 연습문제: 별 5개, 표준, 선택 (insert_sorted')
-/

theorem nth_error_insert (l : List Nat) (a i iv : Nat) :
    (insert a l)[i]? = some iv → a = iv ∨ ∃ j : Nat, l[j]? = some iv := by sorry

theorem insert_sorted' (a : Nat) (l : List Nat) : sorted' l → sorted' (insert a l) := by sorry

/-!
`insert_sorted'`가 있으면 `sort`에 관한 명제는 간단한 귀납법으로 따라 나온다. 기저 사례에서는 빈 리스트의 인덱스를
조회하면 `none`이 나오므로 가설 `hi : (sort [])[i]? = some a`가 성립할 수 없다.
-/

theorem sort_sorted' (l : List Nat) : sorted' (sort l) := by
  induction l with
  | nil =>
    intro i j a b _ hi _
    cases hi
  | cons x xs ih =>
    exact insert_sorted' x (sort xs) ih

/-!
위 증명을 마쳤다면 `Sorted al ↔ sorted' al`인데도 `insert_sorted`가 `insert_sorted'`보다 훨씬 쉽게 증명된다는 점을
확인했을 것이다. 누군가 `sort_sorted'`를 증명해 달라고 한다면 직접 증명하는 것보다 술어 `Sorted`를 설계하고
`sort_sorted`와 `sorted_sorted'`를 증명하는 편이 훨씬 쉽다. 둘을 합치는 데는 한 줄이면 된다.
-/

example (l : List Nat) : sorted' (sort l) := sorted_sorted' _ (sort_sorted _)

/-!
이처럼 함수 명세가 나타내는 내용이 같아도 어떤 표현을 택하느냐에 따라 정확성 증명의 난이도는 크게 달라질 수 있다.
-/

end VFA.Sort
