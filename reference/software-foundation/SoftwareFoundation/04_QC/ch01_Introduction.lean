import SoftwareFoundation.«04_QC».ch06_QuickChickInterface

/-!
# 들어가며
-/

namespace SoftwareFoundation.QC.Introduction

open SoftwareFoundation.QC.QuickChickInterface

/-!
## 테스트 맛보기

자연수 `x`와 자연수 리스트를 받아 리스트에서 `x`를 지우는 함수 `remove`를 다음과 같이 정의해 보자.
-/

def remove (x : Nat) : List Nat → List Nat
  | [] => []
  | h :: t => if h = x then t else h :: remove x t

/-!
`remove`의 명세로 다음 성질을 생각해 볼 수 있다.
-/

def removeP (x : Nat) (l : List Nat) : Prop := x ∉ remove x l

/-!
`remove x l`의 결과에는 `x`가 없다는 뜻이다. 모든 `x`와 `l`에서 이 성질이 성립하기를 바란다. `removeP`는 정의일
뿐이라는 점에 주의하자. 성질을 기술하기만 하고 참이라고 주장하지는 않는다. 주장하려면
`theorem removeP_all : ∀ x l, removeP x l`이라는 정리가 필요하다. 증명 자리에 `sorry`를 쓰면 Lean은 경고를 내면서
정리를 받아들이지만, 그것으로는 정리가 참인지 전혀 알 수 없다.

안타깝게도 이 성질은 모든 입력에서 성립하지는 않는다. 증명을 시도하다 보면 결국 그 사실을 알게 된다. 정의와 명세가
어긋난다는 사실을 훨씬 빨리 알아낼 수 있는 방법도 있다. 직접 테스트해 보자.

테스트를 실행하려면 ‘실행할 수 있는’ 성질이 필요하다. 실행할 수 있다는 말의 정확한 뜻은 뒤에서 살펴본다. `Prop`
자체는 실행할 수 없지만, 수의 리스트에 어떤 원소가 있는지는 판정할 수 있다. 따라서 구체적인 `x`와 `l`이 주어지면 Lean은
`removeP x l`의 진릿값을 계산할 수 있다. 다음 인스턴스는 `removeP`의 정의를 펼쳐 이 사실을 Lean에 알려 준다. 이제
`decide (removeP x l)`은 `Bool` 값이다.
-/

scoped instance (x : Nat) (l : List Nat) : Decidable (removeP x l) :=
  inferInstanceAs (Decidable (x ∉ remove x l))

def removeTest (x : Nat) (l : List Nat) : Bool := decide (removeP x l)

/-!
`QuickChickInterface` 장에서 정의한 `#checkQC` 명령은 실행할 수 있는 성질을 받아 무작위로 생성한 수많은 입력에 적용하고
반례를 찾는다. `using` 뒤의 수는 난수 시드다. 시드가 같으면 항상 같은 테스트를 실행하므로 아래와 똑같은 결과가 나와야
한다.
-/

#checkQC removeTest using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed 27 0 ["0", "[0, 0]"], counts := [] }

/-!
`failed`의 마지막 성분이 반례다. `x`에 `0`을, `l`에 0이 두 개 든 리스트를 넣어 `remove`를 실행하면 `removeP`가 성립하지
않는다는 뜻이다. 구체적인 반례를 찾았으니 이 성질이 일반적으로는 성립하지 않는다는 증명도 만들 수 있다.
-/

example : ¬ removeP 0 [0, 0] := by
  unfold removeP
  decide

/-!
반례를 보면 `remove`의 `then` 분기에서 재귀 호출을 하지 않아 `x`가 한 번만 지워진다는 사실을 알 수 있다. 출력에 있는 두
수는 오류를 일으키는 입력을 찾기 전까지 성공한 테스트와 폐기한 테스트의 수다.

처음 찾은 입력은 대개 여기 출력된 것보다 크다. `#checkQC`는 반례를 보고하기 전에 이를 최소 반례로 ‘축소’한다. 비슷한
방식으로 입력을 만들지만 축소는 하지 않는 테스트를 직접 만들어 보면 차이가 드러난다. 검사기는 바로 실행할 수 있는
테스트다. `forAll`은 생성기와 성질을 받아 검사기를 만든다.
-/

def removeChecker (x : Nat) : Checker :=
  forAll (listOf (choose 0 10)) fun xs => decide (x ∉ remove x xs)

#checkQC forAll (choose 0 10) removeChecker using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed 175 0 ["9", "[3, 9, 8, 10, 9, 9, 10]"],
--       counts := [] }

/-!
#### 연습문제: 별 1개, 표준 (insertP)

다음은 정렬된 수의 리스트에 새 원소를 삽입하는 함수다. 정의에 일부러 잘못된 부분을 넣었다.
-/

def insert (x : Nat) : List Nat → List Nat
  | [] => [x]
  | y :: t => if y < x then insert x t else y :: t

/-!
“리스트 `l`에 수 `x`를 삽입하면 결과에 항상 `x`가 들어 있다”라는 성질을 작성해 보자. 그런 다음 `removeP`의 예를 따라
`insertP x l`의 `Decidable` 인스턴스를 선언하고, `decide`로 `Bool` 값을 돌려주는 테스트를 정의한 뒤 `#checkQC`가 반례를
찾는지 확인한다.
-/

def insertP (x : Nat) (l : List Nat) : Prop := by sorry

/-!
#### 연습문제: 별 2개, 표준 (insertP2)

다음 주장을 `Prop`으로 옮겨 보자. 리스트의 원소라는 조건은 `∈`로 표현한다. “모든 수 `x`, `y`와 리스트 `l`에 대해, `y`가
`l`에 들어 있으면 `x`를 `l`에 삽입한 결과에도 `y`가 들어 있다.” 즉, `insert`가 `l`에 있던 원소를 모두 보존한다는
주장이다. 한정된 변수들은 이미 `insertP2`의 매개변수로 주어져 있다. `#checkQC`가 반례를 찾는지 확인해 보자.
-/

def insertP2 (x y : Nat) (l : List Nat) : Prop := by sorry

/-!
## 개요

속성 기반 무작위 테스트에는 네 가지 요소가 필요하다.

  - `removeTest`처럼 실행할 수 있는 속성
  - 속성이 입력으로 받는 타입의 값을 무작위로 만드는 생성기. 이 예에서는 수와 수의 리스트를 만든다.
  - 반례를 보고할 때 수나 리스트 같은 자료를 문자열로 바꾸는 출력기
  - 반례를 최소화하는 축소기

앞의 예에서 우리가 직접 작성한 것은 첫 번째 요소뿐이다. 나머지 셋은 라이브러리에 `Nat`과 `List`의 생성기, 출력기,
축소기가 이미 있어서 Lean이 스스로 찾아냈다.

이 라이브러리의 배경도 짚어 두자. QuickChick은 Haskell의 QuickCheck 계열에 속하는 속성 기반 테스트 도구다. 이 권은 그
설계를 따르지만, 코드는 모두 `QuickChickInterface` 장에 있는 작은 Lean 구현이다. 반례를 찾지 못한 채 테스트가 끝나면
성질을 더 신뢰할 수 있게 되지만 그것이 증명은 아니다. 모든 입력을 다루는 것은 정리뿐이다.

각 요소는 뒤에서 자세히 살펴본다. 먼저 `Typeclasses` 장에서 Lean의 타입클래스를 알아보자. 테스트 라이브러리는 내부
구현과 사용자가 호출하는 프로그래밍 인터페이스 양쪽에서 타입클래스를 널리 쓴다.

`QC` 장에서는 속성 기반 테스트 자체의 핵심 개념과 기능을 다룬다.

`TImp` 장에서는 Imp 언어에 타입을 추가한 작은 사례를 살펴본다.

`QuickChickTool` 장에서는 규모가 큰 프로젝트와 변이 테스트를 다룬다. 변이 테스트에서는 일부러 오류를 심고 테스트가 이를
찾아내는지 확인한다.

`QuickChickInterface` 장은 라이브러리 구현이자 참조 설명서다.

마지막으로 `Postscript` 장에서는 더 읽어 볼 자료를 소개한다.
-/

end SoftwareFoundation.QC.Introduction
