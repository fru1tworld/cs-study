import SoftwareFoundation.«01_LF».ch01_Basics

/-!
# 구조화된 데이터 다루기

Lean에는 이미 `List`라는 타입이 있다. 그 속을 들여다보기 위해 이 장에서는 `NatList`라는 타입을 따로
정의하고, 내장 리스트와 겹치지 않게 cons를 `:::`로 표기한다.
-/

namespace LF.Lists

open LF.Basics (even odd eqb leb)

/-!
## 수의 쌍

`inductive`로 타입을 정의할 때 생성자는 인수를 몇 개든 받을 수 있다. `true`나 `Nat.zero`처럼 인수가
없어도 되고, `Nat.succ`처럼 하나만 받아도 되며, `Nybble`의 `bits`나 다음 예처럼 여러 개를 받아도 된다.
-/

inductive NatProd where
  | pair (n1 n2 : Nat)
  deriving Repr, DecidableEq

/-!
이 선언은 “두 수의 쌍을 만드는 유일한 방법은 `Nat` 타입의 인수 두 개에 생성자 `pair`를 적용하는
것이다”라고 읽는다.
-/

#check (.pair 3 5 : NatProd)

/-!
이제 패턴 매칭으로 쌍의 첫째 성분과 둘째 성분을 꺼내는 함수를 정의할 수 있다. 이름이 `NatProd.`으로
시작하므로 쌍 `p` 뒤에 점을 찍어 쓸 수 있다. `p.fst`는 `NatProd.fst p`라는 뜻이다.
-/

def NatProd.fst : NatProd → Nat
  | .pair x _ => x

def NatProd.snd : NatProd → Nat
  | .pair _ y => y

#eval (NatProd.pair 3 5).fst
-- ==> 3

/-!
앞으로 쌍을 자주 쓰므로 `NatProd.pair x y`보다 짧은 표기가 있으면 편리하다. 수학에서 흔히 쓰는
`(x, y)`는 Lean 내장 쌍 타입 `Prod`가 이미 쓰고 있다. 대신 `Grade`에서 본 익명 생성자 표기 `⟨x, y⟩`를
쓸 수 있다. 생성자가 정확히 하나인 타입이면 어디에나 쓸 수 있고, 그 자리에 어떤 타입이 와야 하는지
Lean이 알기만 하면 된다.

이 표기는 식과 패턴 양쪽에서 쓸 수 있다.
-/

#eval NatProd.fst ⟨3, 5⟩
-- ==> 3

def NatProd.fst' : NatProd → Nat
  | ⟨x, _⟩ => x

def NatProd.snd' : NatProd → Nat
  | ⟨_, y⟩ => y

def NatProd.swap : NatProd → NatProd
  | ⟨x, y⟩ => ⟨y, x⟩

/-!
꺾쇠괄호로 감싼 `⟨x, y⟩`는 쌍 하나를 분해하는 패턴이다. 앞에서 본 `x, y`는 괄호 없이 패턴을 여러 개
나열한 것이다. 위 예에서는 쌍 하나의 두 성분을 `x`와 `y`로 받는다. 반면 `Basics`의 `minus` 정의는 서로
다른 두 값을 각각 패턴과 대조한다. `Nat`으로 쓰면 다음과 같다.

```
def minus : Nat → Nat → Nat
  | 0, _ => 0
  | n + 1, 0 => n + 1
  | n + 1, m + 1 => minus n m
```

차이는 작지만 두 문법을 구별해야 한다. 다음 정의가 잘못된 이유도 여기에 있다.

```
-- Can't match on a pair with multiple patterns:
-- 여러 패턴을 나열해 쌍 하나를 분해할 수 없다.
def badFst (p : NatProd) : Nat :=
  match p with
  | x, y => x
-- error: Too many patterns in match alternative: Expected 1, but found 2

-- Can't match on multiple values with pair patterns:
-- 쌍 패턴 하나로 여러 값을 동시에 대조할 수 없다.
def badMinus (n m : Nat) : Nat :=
  match n, m with
  | ⟨0, _⟩ => 0
  | ⟨n + 1, 0⟩ => n + 1
  | ⟨n + 1, m + 1⟩ => badMinus n m
-- error: Not enough patterns in match alternative: Expected 2, but found 1
```

이제 쌍의 간단한 성질을 증명해 보자. 두 성분이 드러나 있는 쌍에 관한 성질이라면 양변이 같은 식으로
계산되므로 `rfl`이면 충분하다.
-/

theorem surjective_pairing' (n m : Nat) :
    NatProd.pair n m = .pair (NatProd.pair n m).fst (NatProd.pair n m).snd := rfl

/-!
보조정리를 좀 더 자연스럽게, 임의의 쌍 `p`에 대해 쓰면 어떨까? `p`의 두 성분이 보이지 않으므로 `p.fst`의
패턴 매칭은 대조할 것이 없다. 실제로 여기서 `simp`는 단순화할 것을 찾지 못한다. `cases`로 `p`의 구조를
드러내면 `fst`와 `snd`의 패턴 매칭을 계산할 수 있다.
-/

theorem surjective_pairing (p : NatProd) : p = .pair p.fst p.snd := by
  fail_if_success simp
  cases p with
  | pair n m => rfl

/-!
`Nat`에 `cases`를 적용하면 하위 목표가 두 개 생겼지만 여기서는 하나만 생긴다. `NatProd` 값을 만드는
방법이 하나뿐이기 때문이다.

사실 Lean은 이 점을 스스로 이용한다. 생성자가 하나이고 재귀적이지 않은 타입의 두 식을 비교할 때 `p`를 그
성분들로 만든 쌍과 같다고 본다. 이를 구조체의 에타(eta) 규칙이라고 하며, 덕분에 `surjective_pairing`은
`rfl`만으로도 증명된다. 아래의 리스트처럼 생성자가 여러 개인 타입에는 이런 지름길이 없으므로 `cases`를 쓰는
방법을 익혀 두자.

#### 연습문제: 별 1개, 표준 (snd_fst_is_swap)
-/

theorem snd_fst_is_swap (p : NatProd) : NatProd.pair p.snd p.fst = p.swap := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (fst_swap_is_snd)
-/

theorem fst_swap_is_snd (p : NatProd) : p.swap.fst = p.snd := by
  sorry

/-!
## 수의 리스트

쌍의 정의를 일반화하면 수의 리스트 타입을 설명할 수 있다. “리스트는 빈 리스트이거나, 수 하나와 다른
리스트 하나를 짝지은 것이다.”
-/

inductive NatList where
  | nil
  | cons (n : Nat) (l : NatList)
  deriving Repr, DecidableEq

/-!
예를 들어 다음은 원소가 셋인 리스트다.
-/

def mylist : NatList := .cons 1 (.cons 2 (.cons 3 .nil))

/-!
쌍과 마찬가지로 리스트도 읽기 쉬운 표기로 쓰면 편리하다. 다음 선언을 추가하면 `cons`를 중위 연산자
`:::`로 쓸 수 있고, `nil`도 접두사 없이 쓸 수 있다.
-/

infixr:67 " ::: " => NatList.cons

open NatList

/-!
선언의 세부 사항을 모두 이해할 필요는 없다. 대략적인 원리를 살펴보자. `infixr`의 `r`은 `:::`가 여러 번
나오는 식에 괄호를 어떻게 칠지 알려 준다. 오른쪽부터 묶는다는 뜻이다. 그래서 다음 두 선언의 뜻은 완전히
같다.
-/

def mylist1 : NatList := 1 ::: (2 ::: (3 ::: nil))
def mylist2 : NatList := 1 ::: 2 ::: 3 ::: nil

/-!
숫자 67은 `:::`와 다른 중위 연산자가 한 식에 함께 나올 때 괄호를 어떻게 칠지 정한다. Lean 내장 `::`의
우선순위도 똑같이 67이고 `+`는 65다. 수가 클수록 더 단단히 묶이므로 `1 + 2 ::: 3 ::: nil`은
`1 + (2 ::: 3 ::: nil)`로 해석되고, 수와 리스트를 더할 수는 없으니 오류가 난다. 리스트의 머리에 복합식을
쓸 때는 괄호로 감싸자.
-/

example : (1 + 2) ::: 3 ::: nil = 3 ::: 3 ::: nil := rfl

/-!
익숙한 대괄호 표기는 어떨까? Lean에서 `[1, 2, 3]`은 우리가 만든 `NatList`가 아니라 내장 타입 `List Nat`의
값이다. 그래도 변환을 거치면 `NatList`를 쓰는 데 이용할 수 있다. 아래의 `foldr`은 내장 리스트의 `::`를
모두 `NatList.cons`로, 맨 끝의 `[]`를 `.nil`로 바꾼다. 이 함수는 다음 장에서 배운다.
-/

def mylist3 : NatList := [1, 2, 3].foldr NatList.cons .nil

example : mylist3 = mylist1 := rfl

/-!
대괄호 표기를 직접 만들 수도 있다. 아래 선언에서 인수가 몇 개든 올 수 있는 표기를 만드는 문법을 볼 수
있다. `syntax`는 새 표기의 모양을 선언한다. `term,*`는 ‘쉼표로 구분한 항들’이라는 뜻이다. `macro_rules`의
각 절은 그 표기의 한 형태를 이항 생성자를 중첩한 식으로 바꾼다.
-/

section
local syntax "nl[" term,* "]" : term
local macro_rules
  | `(nl[]) => `(NatList.nil)
  | `(nl[$x]) => `(NatList.cons $x NatList.nil)
  | `(nl[$x, $xs,*]) => `(NatList.cons $x nl[$xs,*])

example : nl[1, 2, 3] = 1 ::: 2 ::: 3 ::: nil := rfl
end

/-!
구문 분석의 세부 사항이 아직 낯설어도 괜찮다. 이 책에 필요한 표기는 모두 미리 정의해 둔다.

### 같은 원소 반복하기

이제 리스트를 만들고 다루는 몇 가지 함수를 살펴보자. 첫 번째 함수 `repeat'`는 수 `n`과 횟수 `count`를
받아 모든 원소가 `n`이고 길이가 `count`인 리스트를 반환한다. `repeat`는 Lean의 예약어라서 이름에 프라임을
붙였다.
-/

def repeat' (n : Nat) : Nat → NatList
  | 0 => nil
  | count + 1 => n ::: repeat' n count

/-!
### 길이

`length`는 리스트의 길이를 계산한다.
-/

def length : NatList → Nat
  | nil => 0
  | _ ::: t => length t + 1

/-!
### 이어 붙이기

`app`은 두 리스트를 이어 붙인다.
-/

def app : NatList → NatList → NatList
  | nil, l2 => l2
  | h ::: t, l2 => h ::: app t l2

/-!
`app`도 자주 쓰이므로 중위 연산자를 두면 편리하다. 기호 `++`는 Lean에 이미 있으므로 `MyNat`의 `+`에서처럼
인스턴스를 선언한다.
-/

instance : Append NatList := ⟨app⟩

example : (1 ::: 2 ::: 3 ::: nil) ++ (4 ::: 5 ::: nil) = 1 ::: 2 ::: 3 ::: 4 ::: 5 ::: nil := rfl
example (l : NatList) : nil ++ l = l := rfl
example : (1 ::: 2 ::: 3 ::: nil) ++ nil = 1 ::: 2 ::: 3 ::: nil := rfl

/-!
### 머리와 꼬리

리스트를 다룰 때 편리한 함수가 두 개 더 있다. `hd`는 리스트의 첫 원소(머리)를 반환하고, `tl`은 첫 원소를
뺀 나머지(꼬리)를 반환한다. 빈 리스트에는 첫 원소가 없으므로 그때 반환할 기본값을 `hd`에 함께 넘긴다.
-/

def hd (default : Nat) : NatList → Nat
  | nil => default
  | h ::: _ => h

def tl : NatList → NatList
  | nil => nil
  | _ ::: t => t

example : hd 0 (1 ::: 2 ::: 3 ::: nil) = 1 := rfl
example : hd 0 nil = 0 := rfl
example : tl (1 ::: 2 ::: 3 ::: nil) = 2 ::: 3 ::: nil := rfl

/-!
### 연습문제

#### 연습문제: 별 2개, 표준, 특히 유용 (list_funs)

아래 `nonzeros`, `oddmembers`, `countoddmembers`의 정의를 완성한다. 각 함수가 어떤 결과를 내야 하는지는
테스트에서 확인한다. 패턴 매칭으로 정의하려면 콜론 앞에 인수 이름을 적는 대신 위 정의들처럼
`def nonzeros : NatList → NatList`라고 쓰고 그 아래에 절을 나열해도 된다.
-/

def nonzeros (l : NatList) : NatList := sorry

example : nonzeros (0 ::: 1 ::: 0 ::: 2 ::: 3 ::: 0 ::: 0 ::: nil) = 1 ::: 2 ::: 3 ::: nil := by sorry

def oddmembers (l : NatList) : NatList := sorry

example : oddmembers (0 ::: 1 ::: 0 ::: 2 ::: 3 ::: 0 ::: 0 ::: nil) = 1 ::: 3 ::: nil := by sorry

/-!
다음 문제의 `countoddmembers`는 재귀 함수를 새로 정의하지 않고 이미 정의한 함수들을 조합해 구현해 보자.
-/

def countoddmembers (l : NatList) : Nat := sorry

example : countoddmembers (1 ::: 0 ::: 3 ::: 1 ::: 4 ::: 5 ::: nil) = 4 := by sorry
example : countoddmembers (0 ::: 2 ::: 4 ::: nil) = 0 := by sorry
example : countoddmembers nil = 0 := by sorry

/-!
#### 연습문제: 별 3개, 심화 (alternate)

아래 `alternate`의 정의를 완성한다. 이 함수는 첫째 리스트와 둘째 리스트에서 원소를 번갈아 꺼내 하나의
리스트로 엮는다. 구체적인 예는 아래 테스트를 참고하자.

힌트: `alternate`를 자연스럽게 작성했는데도 `Basics`에서 본 종료 조건을 Lean이 확인하지 못할 수 있다. 그러면
`fail to show termination`이라는 오류가 난다. 이 문제가 생기면 앞에서 본 다중 패턴 문법으로 두 리스트를
동시에 분해해 구조적 재귀로 만들어 보자.
-/

def alternate (l1 l2 : NatList) : NatList := sorry

example : alternate (1 ::: 2 ::: 3 ::: nil) (4 ::: 5 ::: 6 ::: nil)
    = 1 ::: 4 ::: 2 ::: 5 ::: 3 ::: 6 ::: nil := by sorry
example : alternate (1 ::: nil) (4 ::: 5 ::: 6 ::: nil) = 1 ::: 4 ::: 5 ::: 6 ::: nil := by sorry
example : alternate (1 ::: 2 ::: 3 ::: nil) (4 ::: nil) = 1 ::: 4 ::: 2 ::: 3 ::: nil := by sorry
example : alternate nil (20 ::: 30 ::: nil) = 20 ::: 30 ::: nil := by sorry

/-!
### 리스트로 다중집합 구현하기

`Bag`(다중집합, multiset)은 집합과 비슷하지만 같은 원소가 여러 번 나타날 수 있다. 수를 담은 다중집합은
리스트로 표현할 수 있다. `abbrev`로 정의한 `Bag`은 `NatList`의 다른 이름일 뿐이므로 리스트에 쓰는 함수를
다중집합에도 그대로 쓸 수 있다.
-/

abbrev Bag := NatList

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (bag_functions)

다중집합을 다루는 함수 `count`, `sum`, `add`, `member`의 정의를 완성한다.

여기 나오는 테스트는 모두 `rfl`로 증명할 수 있다.
-/

def count (v : Nat) (s : Bag) : Nat := sorry

example : count 1 (1 ::: 2 ::: 3 ::: 1 ::: 4 ::: 1 ::: nil) = 3 := by sorry
example : count 6 (1 ::: 2 ::: 3 ::: 1 ::: 4 ::: 1 ::: nil) = 0 := by sorry

/-!
다중집합의 `sum`은 집합의 합집합과 비슷하다. `sum a b`에는 `a`와 `b`의 원소가 모두 들어간다. 수학에서는
다중집합의 합집합을 정의할 때 각 원소의 출현 횟수를 더하지 않고 두 횟수 중 최댓값을 취한다. 그래서
여기서는 이 연산을 `union`이라 부르지 않는다.

재귀 함수를 새로 작성하지 않고 이미 정의한 함수를 이용해 `sum`을 구현한다.
-/

def sum (s1 s2 : Bag) : Bag := sorry

example : count 1 (sum (1 ::: 2 ::: 3 ::: nil) (1 ::: 4 ::: 1 ::: nil)) = 3 := by sorry

def add (v : Nat) (s : Bag) : Bag := sorry

example : count 1 (add 1 (1 ::: 4 ::: 1 ::: nil)) = 3 := by sorry
example : count 5 (add 1 (1 ::: 4 ::: 1 ::: nil)) = 0 := by sorry

def member (v : Nat) (s : Bag) : Bool := sorry

example : member 1 (1 ::: 4 ::: 1 ::: nil) = true := by sorry
example : member 2 (1 ::: 4 ::: 1 ::: nil) = false := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (bag_more_functions)

`Bag` 함수를 몇 가지 더 작성해 보자.

다중집합에 삭제할 수가 없다면 `removeOne`은 원래 다중집합을 그대로 반환해야 한다. 이 문제는 선택이지만
심화 과정을 따르는 독자는 뒤의 연습문제에 `removeOne`이 필요하므로 정의를 완성해 두어야 한다.
-/

def removeOne (v : Nat) (s : Bag) : Bag := sorry

example : count 5 (removeOne 5 (2 ::: 1 ::: 5 ::: 4 ::: 1 ::: nil)) = 0 := by sorry
example : count 5 (removeOne 5 (2 ::: 1 ::: 4 ::: 1 ::: nil)) = 0 := by sorry
example : count 4 (removeOne 5 (2 ::: 1 ::: 4 ::: 5 ::: 1 ::: 4 ::: nil)) = 2 := by sorry
example : count 5 (removeOne 5 (2 ::: 1 ::: 5 ::: 4 ::: 5 ::: 1 ::: 4 ::: nil)) = 1 := by sorry

def removeAll (v : Nat) (s : Bag) : Bag := sorry

example : count 5 (removeAll 5 (2 ::: 1 ::: 5 ::: 4 ::: 1 ::: nil)) = 0 := by sorry
example : count 5 (removeAll 5 (2 ::: 1 ::: 4 ::: 1 ::: nil)) = 0 := by sorry
example : count 4 (removeAll 5 (2 ::: 1 ::: 4 ::: 5 ::: 1 ::: 4 ::: nil)) = 2 := by sorry
example : count 5 (removeAll 5 (2 ::: 1 ::: 5 ::: 4 ::: 5 ::: 1 ::: 4 ::: 5 ::: 1 ::: 4 ::: nil)) = 0 := by sorry

def included (s1 s2 : Bag) : Bool := sorry

example : included (1 ::: 2 ::: nil) (2 ::: 1 ::: 4 ::: 1 ::: nil) = true := by sorry
example : included (1 ::: 2 ::: 2 ::: nil) (2 ::: 1 ::: 4 ::: 1 ::: nil) = false := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (add_inc_count)

다중집합에 값을 하나 추가하면 그 값이 나타나는 횟수가 하나 늘어나야 한다. 이 성질을 정리로 쓰면 다음과
같다. 증명을 완성한다.
-/

theorem add_inc_count (v : Nat) (s : Bag) : count v (add v s) = count v s + 1 := by
  sorry

/-!
## 리스트의 성질 증명하기

수에서와 마찬가지로 리스트를 처리하는 함수의 간단한 성질은 계산만으로 증명할 수 있을 때가 있다. 예를
들어 다음 정리에는 `rfl`이면 충분하다.
-/

theorem nil_app (l : NatList) : nil ++ l = l := rfl

/-!
`app` 정의에서 패턴과 대조할 식에 `nil`이 대입되므로 패턴 매칭 자체를 계산할 수 있기 때문이다.

수에서와 마찬가지로, 아직 구조를 모르는 리스트가 빈 경우와 비어 있지 않은 경우를 나누어 살펴보는 방법도
유용하다.
-/

theorem tl_length_pred (l : NatList) : Nat.pred (length l) = length (tl l) := by
  cases l with
  | nil => rfl
  | cons n l' => rfl

/-!
`nil`인 경우는 `tl nil = nil`로 정의했으므로 성립한다. `cons` 분기에서는 이름 `n`과 `l'`을 두 개 쓴다.
리스트 생성자 `cons`가 머리와 꼬리 두 인수를 받기 때문이다.

하지만 리스트의 좀 더 흥미로운 성질을 증명하려면 대개 귀납법이 필요하다. 다음으로 그 방법을 살펴보자.

잠깐 당부한다. 앞으로는 증명 스크립트를 읽기만 해서는 얻을 수 있는 것이 많지 않다. 각 증명에서 커서를 한
단계씩 옮기며 Infoview에서 무엇이 달라지는지 살펴보고, 그 단계가 무슨 일을 하는지 생각해 보자. 그렇지
않으면 연습문제에 이르러 무엇을 하라는 것인지 이해하기 어려울 것이다. 당부는 이쯤 하자.

### 리스트에 대한 귀납법

`NatList` 같은 데이터 타입에 대한 귀납법은 자연수에 대한 귀납법보다 낯설 수 있지만 원리는 똑같이
간단하다. `inductive` 선언은 거기에 적힌 생성자로 만들 수 있는 값들의 집합을 정의한다. 불리언은 `true`이거나
`false`다. 수는 `0`이거나 다른 수에 `Nat.succ`를 적용한 값이다. 리스트는 `nil`이거나 수와 리스트에 `cons`를
적용한 값이다. 귀납적으로 정의한 집합의 원소는 선언한 생성자를 이처럼 조합한 모양만 가질 수 있다.

여기서 귀납적으로 정의한 집합을 다루는 추론 방법이 나온다. 수는 `0`이거나 더 작은 수에 `Nat.succ`를 적용한
값이다. 리스트는 `nil`이거나 수 하나와 더 작은 리스트에 `cons`를 적용한 값이다. 따라서 리스트 `l`에 관한
명제 `P`가 모든 리스트에 대해 성립함을 보이려면 다음과 같이 추론할 수 있다.

  - 먼저 `l`이 `nil`일 때 `P`가 참임을 보인다.
  - 다음으로 수 `n`과 더 작은 리스트 `l'`에 대해 `l`이 `cons n l'`인 경우를 생각한다. `l'`에서 `P`가
    참이라고 가정하고 `l`에서도 `P`가 참임을 보인다.

긴 리스트를 더 작은 리스트로 계속 분해하면 결국 `nil`에 이르므로 이 두 단계로 모든 리스트 `l`에 대해 `P`가
참임을 보일 수 있다.

구체적인 예를 살펴보자. `cons`인 경우의 목표는 다음과 같다.

```
n ::: l1' ++ l2 ++ l3 = n ::: l1' ++ (l2 ++ l3)
```

`++`의 정의에 따르면 양변에서 `n :::`를 바깥으로 꺼낼 수 있다. 하지만 `rw [ih]`는 이 계산을 대신해 주지 않고
`ih`의 왼쪽과 모양이 같은 식을 찾기만 한다. 이럴 때 전술 `show`를 쓴다. `show`에 목표의 새 형태를 적으면
Lean은 그것이 현재 목표와 계산상 같은지 확인한 뒤 목표를 그 형태로 바꾼다.
-/

theorem app_assoc (l1 l2 l3 : NatList) : (l1 ++ l2) ++ l3 = l1 ++ (l2 ++ l3) := by
  induction l1 with
  | nil => rfl
  | cons n l1' ih =>
    fail_if_success rw [ih]
    show n ::: ((l1' ++ l2) ++ l3) = n ::: (l1' ++ (l2 ++ l3))
    rw [ih]

/-!
자연수에 대한 귀납법에서처럼 `cons` 분기에서는 생성자의 인수뿐 아니라 귀납 가설에도 이름을 붙인다. 여기서
`ih`는 더 작은 리스트 `l1'`에 대한 가설이다.

이 Lean 증명도 글로 적힌 스크립트만 읽어서는 흐름을 파악하기 어렵다. 에디터에서는 각 단계의 목표와 문맥을 볼
수 있어 무슨 일이 일어나는지 알기 쉽지만, 스크립트에는 그 상태가 드러나지 않는다. 사람이 읽을 자연어 증명에는
흐름을 따라갈 단서를 더 자세히 적는다. 특히 두 번째 경우에 귀납 가설의 내용을 다시 밝혀 주면 독자가 길을
잃지 않는다.

비교를 위해 같은 정리를 비형식적으로 증명해 보자.

_정리_. 모든 리스트 `l1`, `l2`, `l3`에 대해 `(l1 ++ l2) ++ l3 = l1 ++ (l2 ++ l3)`이다.

_증명_. `l1`에 대한 귀납법을 쓴다.

  - 먼저 `l1 = nil`이라고 하자. 보일 식은 다음과 같다.

        (nil ++ l2) ++ l3 = nil ++ (l2 ++ l3)

    이는 `++`의 정의에서 곧바로 나온다.

  - 다음으로 `l1 = n ::: l1'`이라고 하고 다음을 가정하자.

        (l1' ++ l2) ++ l3 = l1' ++ (l2 ++ l3)

    이것이 귀납 가설이다. 보일 식은 다음과 같다.

        ((n ::: l1') ++ l2) ++ l3 = (n ::: l1') ++ (l2 ++ l3)

    `++`의 정의에 따라 다음 식을 보이면 된다.

        n ::: ((l1' ++ l2) ++ l3) = n ::: (l1' ++ (l2 ++ l3))

    이는 귀납 가설에서 곧바로 나온다. ∎

#### 명제 일반화하기

귀납법으로 증명하려면 때로는 명제를 일반화해야 한다. 더 일반적인 명제를 증명하기로 하면 귀납 가설도 더
일반적이고 강해지기 때문이다. 증명하다 막히면 한 걸음 물러서서 더 강한 명제를 증명할 수 있는지 살펴보자. 예를
들어 다음 시도는 중간에 막힌다.

```
example (c n : Nat) : repeat' n c ++ repeat' n c = repeat' n (c + c) := by
  induction c with
  | zero => rfl
  | succ c' ih =>
    rw [Nat.succ_add]
    show n ::: (repeat' n c' ++ repeat' n (c' + 1)) = n ::: repeat' n (c' + (c' + 1))
    -- ih : repeat' n c' ++ repeat' n c' = repeat' n (c' + c')
```

여기서는 더 나아가기 어렵다. 귀납 가설은 `repeat' n c' ++ repeat' n c'`에만 적용할 수 있어
`repeat' n c' ++ repeat' n (c' + 1)`을 다시 쓸 수 없다. 둘째 항이 어떤 수이든 적용할 수 있는 귀납 가설이었다면
증명을 마칠 수 있었을 것이다.

더 일반적인 귀납 가설을 얻으려면 다음처럼 명제를 일반화하면 된다. `Nat`의 덧셈은 두 번째 인수로 재귀한다는
점을 떠올리자. 그래서 두 경우 모두 합을 계산하려면 먼저 라이브러리 보조정리가 필요하다. 각각
`Nat.zero_add : 0 + n = n`과 `Nat.succ_add : succ n + m = succ (n + m)`이다.
-/

theorem repeat_plus (c₁ c₂ n : Nat) : repeat' n c₁ ++ repeat' n c₂ = repeat' n (c₁ + c₂) := by
  induction c₁ with
  | zero =>
    rw [Nat.zero_add]
    rfl
  | succ c₁' ih =>
    rw [Nat.succ_add]
    show n ::: (repeat' n c₁' ++ repeat' n c₂) = n ::: repeat' n (c₁' + c₂)
    rw [ih]

/-!
#### 리스트 뒤집기

리스트에 귀납법을 적용하는 조금 더 복잡한 예를 보자. `app`으로 리스트를 뒤집는 함수 `rev`를 다음과 같이
정의한다.
-/

def rev : NatList → NatList
  | nil => nil
  | h ::: t => rev t ++ (h ::: nil)

example : rev (1 ::: 2 ::: 3 ::: nil) = 3 ::: 2 ::: 1 ::: nil := rfl
example : rev nil = nil := rfl

/-!
조금 더 어려운 문제로, 리스트를 뒤집어도 길이가 달라지지 않음을 증명해 보자. 첫 시도는 `cons`인 경우에서
막힌다.

```
example (l : NatList) : length (rev l) = length l := by
  induction l with
  | nil => rfl
  | cons n l' ih =>
    -- This is the tricky case. Let's begin by unfolding `rev` and `length`.
    -- 이 경우가 까다롭다. `rev`와 `length`를 펼치는 데서 시작하자.
    rw [rev, length]
    -- ⊢ length (rev l' ++ n ::: nil) = length l' + 1
    rw [← ih]
    -- ⊢ length (rev l' ++ n ::: nil) = length (rev l') + 1
```

첫 번째 `rw`를 하고 나면 막힌 것처럼 보인다. 목표는 `++`가 들어 있는 등식인데 현재 문맥에도, 지금까지 증명한
정리 가운데에도 `length`와 `++`에 관해 활용할 만한 등식이 없다. 귀납 가설로 목표를 다시 쓰면 조금 더 나아갈 수
있지만 거기서 다시 막힌다.

이 지점에서 딱 필요한 명제를 따로 증명해 보는 방법이 먼저 떠오른다. 하지만 그 명제의 귀납 가설은 충분히
일반적이지 않아 이 시도도 실패한다.

```
example (l : NatList) (n : Nat) : length (rev l ++ (n ::: nil)) = length (rev l) + 1 := by
  induction l with
  | nil => rfl
  | cons m l' ih =>
    rw [rev]
    -- ih : length (rev l' ++ n ::: nil) = length (rev l') + 1
    -- ⊢ length (rev l' ++ m ::: nil ++ n ::: nil) = length (rev l' ++ m ::: nil) + 1
    -- `rw [ih]` fails here. / 여기서 `rw [ih]`는 실패한다.
```

위 보조정리는 필요 이상으로 구체적이다. 뒤집은 리스트뿐 아니라 임의의 리스트에 적용할 수 있도록 보조정리를
강화하자.
-/

theorem app_length_S (l : NatList) (n : Nat) : length (l ++ (n ::: nil)) = Nat.succ (length l) := by
  induction l with
  | nil => rfl
  | cons m l' ih =>
    show length (l' ++ (n ::: nil)) + 1 = Nat.succ (length l' + 1)
    rw [ih]

/-!
위에서 증명한 `app_length_S`는 둘째 리스트에 원소가 하나뿐일 때만 쓸 수 있다. 임의의 두 리스트에 대해 더
일반적인 정리를 증명할 수 있다.
-/

theorem app_length (l1 l2 : NatList) : length (l1 ++ l2) = length l1 + length l2 := by
  induction l1 with
  | nil =>
    rw [length, Nat.zero_add]
    rfl
  | cons n l1' ih =>
    show length (l1' ++ l2) + 1 = (length l1' + 1) + length l2
    rw [ih, Nat.succ_add]

/-!
이제 처음 시작한 증명을 마칠 수 있다. 위의 첫 시도로 돌아가 막혔던 지점에서 `app_length_S`를 사용한다.
-/

theorem rev_length (l : NatList) : length (rev l) = length l := by
  induction l with
  | nil => rfl
  | cons n l' ih =>
    rw [rev, length]
    rw [app_length_S]
    rw [ih]

/-!
비교를 위해 두 정리를 비형식적으로 증명해 보자.

_정리_. 모든 리스트 `l1`과 `l2`에 대해 `length (l1 ++ l2) = length l1 + length l2`이다.

_증명_. `l1`에 대한 귀납법을 쓴다.

  - 먼저 `l1 = nil`이라고 하자. 보일 식은 다음과 같다.

        length (nil ++ l2) = length nil + length l2

    이는 `length`와 `++`의 정의, 그리고 `0 + n = n`이라는 사실에서 나온다.

  - 다음으로 `l1 = n ::: l1'`이라고 하고 다음을 가정하자.

        length (l1' ++ l2) = length l1' + length l2

    보일 식은 다음과 같다.

        length ((n ::: l1') ++ l2) = length (n ::: l1') + length l2

    `length`와 `++`의 정의에 따라 다음 식을 보이면 된다.

        length (l1' ++ l2) + 1 = (length l1' + 1) + length l2

    이는 귀납 가설과 `(a + 1) + b = (a + b) + 1`에서 나온다. ∎

_정리_. 모든 리스트 `l`에 대해 `length (rev l) = length l`이다.

_증명_. `l`에 대한 귀납법을 쓴다.

  - 먼저 `l = nil`이라고 하자. 보일 식은 다음과 같다.

        length (rev nil) = length nil

    이는 `length`와 `rev`의 정의에서 곧바로 나온다.

  - 다음으로 `l = n ::: l'`이라고 하고 다음을 가정하자.

        length (rev l') = length l'

    보일 식은 다음과 같다.

        length (rev (n ::: l')) = length (n ::: l')

    `rev`와 `length`의 정의에 따라 다음 식을 보이면 된다.

        length (rev l' ++ (n ::: nil)) = length l' + 1

    앞의 정리를 적용하면 다음 식과 같다.

        length (rev l') + length (n ::: nil) = length l' + 1

    이는 귀납 가설과 `length`의 정의에서 곧바로 나온다. ∎

이런 증명은 세세한 부분까지 다 적어서 다소 장황하다. 몇 번 읽고 나면 머릿속이나 연습장에서 쉽게 채울 수 있는
단계는 생략하고, 한눈에 알기 어려운 단계만 짚어 주는 증명이 오히려 읽기 편할 수 있다. 위 증명을 짧게 쓰면 다음과
같다.

_정리_. 모든 리스트 `l`에 대해 `length (rev l) = length l`이다.

_증명_. 먼저 `l`에 대한 간단한 귀납법으로 임의의 `l`에 대해 `length (l ++ (n ::: nil)) = length l + 1`임을 확인한다.
이제 `l`에 귀납법을 한 번 더 적용한다. `l = n' ::: l'`인 경우에 방금 보인 등식과 귀납 가설을 함께 쓰면 원하는 성질을
얻는다. ∎

어느 쪽이 더 나은지는 독자의 경험과 독자가 이미 아는 증명이 지금 증명과 얼마나 닮았는지에 달려 있다. 지금은 세부
사항 하나하나를 분명하게 이해하는 것이 목적이므로 자세히 적는 편을 기본으로 삼자.

### 정리 찾기

`rw` 등을 쓰면 앞서 증명한 정리를 새 증명에서 활용할 수 있었다. 그런데 정리를 가리키려면 이름을 알아야 한다. 막상
무엇을 증명했는지조차 기억하기 힘들 때가 있으니 이름을 떠올리기는 더 어렵다.

이럴 때 쓸 수 있는 방법이 몇 가지 있다. 가장 직접적인 방법은 현재 목표를 증명하는 정리를 Lean에게 찾아 달라고 하는
것이다. 덧셈의 교환법칙을 나타내는 정리의 이름을 잊었다고 하자. 명제를 적고 증명 자리에 전술 `exact?`를 쓴다.

```
example (n m : Nat) : n + m = m + n := by exact?
-- ==> Try this:
--       [apply] exact Nat.add_comm n m
```

Lean은 불러온 라이브러리와 현재 파일에서 앞서 증명한 정리를 살펴 증명을 제안한다. Infoview에서 제안을 누르면
`exact?`가 그 증명으로 바뀐다. 상황에 따라 쓸 수 있는 비슷한 전술도 있다.

  - `exact? using h`는 가정 `h`를 사용하는 증명만 제안하므로 검색이 더 정확해진다.
  - `apply?`는 목표를 끝내지는 못해도 다른 목표로 줄여 주는 정리까지 제안한다.
  - `rw?`는 목표를 다시 쓰는 데 쓸 수 있는 등식을 제안한다.
  - `simp?`는 `simp`를 실행하고 어떤 보조정리를 사용했는지 알려 준다.

이름이 어떻게 시작하는지 대강 기억난다면 에디터에 `#check Nat.add_`까지 입력하고 자동 완성 목록을 살펴본다.
라이브러리의 이름은 명제에 나오는 기호를 따라 체계적으로 짓는다. `add_comm`은 덧셈의 교환법칙이고, `zero_add`는
`0 + n`에 관한 정리, `add_zero`는 `n + 0`에 관한 정리다. 전체 이름을 알면 `#check`로 명제를 확인한다.
-/

#check Nat.add_comm
-- ==> Nat.add_comm (n m : Nat) : n + m = m + n

#check app_assoc
-- ==> LF.Lists.app_assoc (l1 l2 l3 : NatList) : l1 ++ l2 ++ l3 = l1 ++ (l2 ++ l3)

/-!
웹사이트 Loogle(https://loogle.lean-lang.org)에서는 패턴으로 라이브러리를 검색할 수 있다. 여기서 쓰지 않는 큰
라이브러리인 Mathlib도 함께 검색된다. `List.reverse`를 검색하면 이 함수를 포함하는 정리들이 나온다. 패턴에서 `_`는
무엇이든 될 수 있으므로 `(_ : Nat) + _ = _ + _`로는 두 덧셈식이 같다는 등식을 포함하는 정리를 찾는다. 와일드카드 대신
변수를 써서 `(?x : Nat) + ?y = ?y + ?x`라고 하면 더 정확하게 검색할 수 있다. 변수 앞의 물음표는 이 이름이 이미 정의된
대상이 아니라 검색 패턴의 변수임을 나타낸다.

다음 연습문제를 풀 때도, 이 책을 더 읽어 나갈 때도 이 도구들을 떠올려 보자. 시간을 많이 아낄 수 있다.

### 리스트 연습문제 1

#### 연습문제: 별 3개, 표준 (list_exercises)

리스트를 조금 더 연습해 보자. 목표에 `n ::: l`과 `++`가 함께 나오면 `show`로 목표를 계산된 형태로 바꿔 쓸 수
있다는 점을 떠올리자.
-/

theorem app_nil_r (l : NatList) : l ++ nil = l := by
  sorry

theorem rev_app_distr (l1 l2 : NatList) : rev (l1 ++ l2) = rev l2 ++ rev l1 := by
  sorry

/-!
대합(involution)은 자기 자신이 역함수인 함수다. 함수를 두 번 적용하면 원래 입력을 얻는다.
-/

theorem rev_involutive (l : NatList) : rev (rev l) = l := by
  sorry

/-!
다음 문제에는 짧은 풀이가 있다. 증명이 자꾸 꼬이면 잠시 물러서서 더 간단한 방법을 찾아보자.
-/

theorem app_assoc4 (l1 l2 l3 l4 : NatList) :
    l1 ++ (l2 ++ (l3 ++ l4)) = ((l1 ++ l2) ++ l3) ++ l4 := by
  sorry

/-!
직접 구현한 `nonzeros`에 관한 연습문제다.
-/

theorem nonzeros_app (l1 l2 : NatList) : nonzeros (l1 ++ l2) = nonzeros l1 ++ nonzeros l2 := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (eqblist)

수로 이루어진 두 리스트가 같은지 비교하는 `eqblist`의 정의를 완성한다. 그리고 모든 리스트 `l`에 대해 `eqblist l l`이
`true`임을 증명한다.
-/

def eqblist (l1 l2 : NatList) : Bool := sorry

example : eqblist nil nil = true := by sorry
example : eqblist (1 ::: 2 ::: 3 ::: nil) (1 ::: 2 ::: 3 ::: nil) = true := by sorry
example : eqblist (1 ::: 2 ::: 3 ::: nil) (1 ::: 2 ::: 4 ::: nil) = false := by sorry

theorem eqblist_refl (l : NatList) : eqblist l l = true := by
  sorry

/-!
### 리스트 연습문제 2

앞에서 정의한 다중집합에 관한 작은 정리 몇 개를 증명해 보자.

#### 연습문제: 별 1개, 표준 (count_member_nonzero)
-/

theorem count_member_nonzero (s : Bag) : leb 1 (count 1 (1 ::: s)) = true := by
  sorry

/-!
다음 `leb`에 관한 보조정리는 바로 뒤 연습문제와 이후 장에서 유용하다. `succ`인 경우 `leb (n + 1) (n + 1 + 1)`은
`leb n (n + 1)`로 계산된다. 목표가 귀납 가설과 같은 셈이므로 `exact ih`로 끝난다.
-/

theorem leb_n_Sn (n : Nat) : leb n (n + 1) = true := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

/-!
#### 연습문제: 별 3개, 심화 (remove_does_not_increase_count)

이 문제를 풀기 전에 위의 `removeOne` 정의를 완성했는지 확인하자.
-/

theorem remove_does_not_increase_count (s : Bag) :
    leb (count 0 (removeOne 0 s)) (count 0 s) = true := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (bag_count_sum)

다중집합에 관해 `count`와 `sum`을 함께 쓰는 흥미로운 정리 `bag_count_sum`을 직접 세우고 증명한다. 명제는
`bagCountSumStatement`의 정의에 적는다. 그 타입 `Prop`은 명제의 타입이다. `count`를 어떻게 정의했느냐에 따라 증명의
난이도가 달라질 수 있다.

힌트: `eqb`를 써서 `count`를 정의했다면 `cases`를 단순한 변수뿐 아니라 임의의 식에도 적용할 수 있다는 점을 이용해 보자.
`cases h : eqb n m with`는 비교 결과에 따라 경우를 나누고 그 결과를 `h`에 기록한다. `n = m` 같은 조건을 썼다면
`by_cases h : n = m`으로 `h : n = m`인 경우와 `h : ¬n = m`인 경우를 나눌 수 있다.
-/

def bagCountSumStatement : Prop := sorry

theorem bag_count_sum : bagCountSumStatement := by sorry

/-!
#### 연습문제: 별 3개, 심화 (involution_injective)

모든 대합이 단사 함수임을 증명한다.

앞의 `rev_involutive`에서 대합을 정의했다. 단사 함수는 서로 다른 두 입력을 항상 서로 다른 출력으로 보내는 일대일
함수다.
-/

theorem involution_injective (f : Nat → Nat) (h : ∀ n, n = f (f n)) (n1 n2 : Nat) :
    f n1 = f n2 → n1 = n2 := by
  sorry

/-!
#### 연습문제: 별 2개, 심화 (rev_injective)

`rev`가 단사임을 증명한다. 귀납법으로 풀려면 어렵다. `involution_injective`를 증명한 방법을 다시 사용하자. 다만 두
문제의 타입이 다르므로 앞 문제를 보조정리로 직접 적용할 수는 없다.
-/

theorem rev_injective (l1 l2 : NatList) : rev l1 = rev l2 → l1 = l2 := by
  sorry

/-!
## 옵션 타입

리스트의 `n`번째 원소를 반환하는 함수를 작성한다고 하자. 타입을 `NatList → Nat → Nat`으로 정하면 리스트가 너무 짧을 때
돌려줄 수도 하나 선택해야 한다.
-/

def nthBad : NatList → Nat → Nat
  | nil, _ => 42
  | a ::: _, 0 => a
  | _ ::: t, n+1 => nthBad t n

/-!
이 방법에는 문제가 있다. `nthBad`가 `42`를 반환했을 때 입력에 실제로 `42`가 있었는지, 잘못된 인수를 주었는지 알 수
없다. `nthBad`의 반환 타입을 바꾸어 오류를 나타내는 값도 결과로 반환할 수 있게 하자. 이 새 타입을 `NatOption`이라
부른다.
-/

inductive NatOption where
  | some (n : Nat)
  | none
  deriving Repr, DecidableEq

/-!
생성자 이름 `some`과 `none`은 Lean 표준 라이브러리의 `Option` 정의를 따랐다. 접두사 없는 `some`과 `none`은 이미
라이브러리의 생성자를 가리키므로 `open NatOption`은 하지 않고 `.some`, `.none`이라고 쓴다. 생성자와 변수의 이름은
대문자로도 소문자로도 시작할 수 있지만, Lean에서는 관례상 생성자 이름을 소문자로 시작한다.

이제 위의 `nthBad`를 바꿔 리스트가 너무 짧으면 `.none`을, 충분히 길고 `n`번째 위치에 `a`가 있으면 `.some a`를 반환하게
하자. 오류가 발생할 수 있음을 나타내기 위해 새 함수의 이름은 `nthError`로 정한다.
-/

def nthError : NatList → Nat → NatOption
  | nil, _ => .none
  | a ::: _, 0 => .some a
  | _ ::: l', n + 1 => nthError l' n

example : nthError (4 ::: 5 ::: 6 ::: 7 ::: nil) 0 = .some 4 := rfl
example : nthError (4 ::: 5 ::: 6 ::: 7 ::: nil) 3 = .some 7 := rfl
example : nthError (4 ::: 5 ::: 6 ::: 7 ::: nil) 9 = .none := rfl

/-!
아래 함수는 `NatOption`에서 `Nat`을 꺼낸다. `.none`인 경우에는 인수로 받은 기본값을 반환한다.
-/

def optionElim (fallback : Nat) : NatOption → Nat
  | .some n => n
  | .none => fallback

/-!
#### 연습문제: 별 2개, 표준 (hd_error)

같은 아이디어로 앞에서 본 `hd`를 고쳐 `nil`일 때 쓸 기본 원소를 따로 넘기지 않아도 되게 한다.
-/

def hdError (l : NatList) : NatOption := sorry

example : hdError nil = .none := by sorry
example : hdError (1 ::: nil) = .some 1 := by sorry
example : hdError (5 ::: 6 ::: nil) = .some 5 := by sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (option_elim_hd)

새로 작성한 `hdError`와 기존 `hd`의 관계를 확인하는 문제다.
-/

theorem option_elim_hd (l : NatList) (fallback : Nat) :
    hd fallback l = optionElim fallback (hdError l) := by sorry

/-!
## 부분 맵

Lean에서 자료구조를 정의하는 마지막 예로 간단한 부분 맵(partial map) 타입을 살펴보자. 대부분의 프로그래밍 언어에서
제공하는 맵이나 사전 자료구조와 비슷하다.

먼저 부분 맵의 키로 사용할 귀납적 데이터 타입 `Id'`를 새로 정의한다. 라이브러리의 `Id`와 구별하려고 이름에 프라임을
붙였다.
-/

inductive Id' where
  | id (n : Nat)
  deriving Repr, DecidableEq

/-!
`Id'`의 내부 표현은 수 하나다. 자연수를 `Id'.id`라는 태그로 감싸 별도 타입을 만들면 정의를 읽기 쉽고 나중에 내부
표현도 바꿀 수 있다.

`Id'` 두 개가 같은지 검사하는 함수도 필요하다.
-/

def eqbId : Id' → Id' → Bool
  | .id n1, .id n2 => eqb n1 n2

/-!
#### 연습문제: 별 1개, 표준 (eqb_id_refl)
-/

theorem eqb_id_refl (x : Id') : eqbId x x = true := by
  sorry

/-!
이제 부분 맵의 타입을 정의한다.
-/

inductive PartialMap where
  | empty
  | record (i : Id') (v : Nat) (m : PartialMap)
  deriving Repr

/-!
이 선언은 “`PartialMap`을 만드는 방법은 두 가지다. 생성자 `empty`로 빈 부분 맵을 만들거나, 생성자 `record`에 키와 값,
기존 `PartialMap`을 주어 키와 값의 대응 하나를 추가한 `PartialMap`을 만든다”라고 읽는다.

`update`는 새 항목을 앞에 두어 부분 맵에서 같은 키를 가진 기존 항목을 가린다. 키가 없었다면 새 항목을 추가하는
셈이다.
-/

def update (d : PartialMap) (x : Id') (value : Nat) : PartialMap :=
  .record x value d

/-!
마지막으로 `find`는 `PartialMap`에서 주어진 키를 찾는다. 키가 없으면 `.none`을, 값 `val`에 대응하는 키를 찾으면
`.some val`을 반환한다. 같은 키에 값이 여러 개 대응하면 처음 만난 값을 반환한다.
-/

def find (x : Id') : PartialMap → NatOption
  | .empty => .none
  | .record y v d' => if eqbId x y then .some v else find x d'

/-!
#### 연습문제: 별 1개, 표준 (update_eq)
-/

theorem update_eq (d : PartialMap) (x : Id') (v : Nat) : find x (update d x v) = .some v := by
  sorry

/-!
#### 연습문제: 별 1개, 표준 (update_neq)
-/

theorem update_neq (d : PartialMap) (x y : Id') (o : Nat) :
    eqbId x y = false → find x (update d y o) = find x d := by
  sorry

end LF.Lists
