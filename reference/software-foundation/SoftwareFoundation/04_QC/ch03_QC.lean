import SoftwareFoundation.«04_QC».ch06_QuickChickInterface

/-!
# QuickChick의 핵심 기능

이 장에서는 생성기, 검사기, 축소기와 이들을 묶는 타입클래스를 하나씩 살펴보며 속성 기반 테스트를 구성한다. 설계는
QuickChick이라는 도구를 따르고, 코드는 `QuickChickInterface` 장의 Lean 구현을 사용한다. 이 장의 명령은 모두 고정된 난수
시드를 쓰므로 주석에 적은 출력을 그대로 재현할 수 있다.
-/

namespace SoftwareFoundation.QC.QC

open SoftwareFoundation.QC.QuickChickInterface

/-!
## 생성기

속성 기반 무작위 테스트의 핵심은 입력을 무작위로 생성하는 데 있다.

### `G` 모나드

타입 `α`의 값을 만드는 생성기의 타입은 `G α`다. 우선 난수 시드를 받아 `α`의 원소를 돌려주는 함수라고 생각하면 된다. 실제
`G`에는 뒤에서 살펴볼 기능이 조금 더 있다.

라이브러리는 생성기를 만드는 기본 연산을 여러 개 제공한다. 그중 `pure`는 상숫값을 받아 언제나 그 값만 돌려주는 생성기를
만든다.
-/

example {α : Type} : α → G α := pure

/-!
`#sampleQC` 명령으로 동작을 확인해 보자. 이 명령은 인자로 받은 생성기를 서로 다른 난수 시드로 여러 번 실행한다. 이
시드들은 모두 `using` 뒤에 적은 시드에서 얻는다.
-/

#sampleQC (pure 42 : G Nat) using 42
-- ==> [42, 42, 42, 42, 42, 42, 42, 42, 42, 42, 42]

/-!
이번에는 `α`의 무작위 생성기와, `α`의 값 하나를 받아 `β`의 무작위 생성기를 돌려주는 함수 `f`가 있다고 하자. 둘을 연결하면
`α`의 값을 무작위로 하나 만든 뒤 그 값에 `f`를 적용하는 `β`의 생성기가 된다.
-/

example {α β : Type} : G α → (α → G β) → G β := bind

/-!
이때 `bind`는 두 하위 생성기에 서로 다른 난수 시드를 넘겨야 한다. 시드 하나를 둘로 나누는 `RandomGen.split`이 이 일을
한다. 이 두 기본 연산만 있으면 `G`를 `Monad` 타입클래스의 인스턴스로 만들 수 있다. 라이브러리에는 다음과 같이 선언되어
있다.

```
instance : Monad G where
  pure a := ⟨fun _ _ => a⟩
  bind x f := ⟨fun size seed =>
    let (s₁, s₂) := RandomGen.split seed
    (f (x.run size s₁)).run size s₂⟩
```

이 인스턴스 덕분에 생성기를 `do` 표기법으로 작성할 수 있다. `let x ← g`는 `g`에서 값을 하나 뽑아 `x`라는 이름을 붙인다.
-/

example : Monad G := inferInstance

/-!
### 기본 생성기

라이브러리는 주어진 구간에서 자연수와 정수를 뽑는 기본 생성기를 제공한다. 자연수용은 `choose`, 정수용은 `chooseInt`다.
구간의 양 끝도 포함된다.
-/

#check (choose : Nat → Nat → G Nat)
#check (chooseInt : Int → Int → G Int)

#sampleQC choose 0 10 using 42
-- ==> [5, 2, 6, 9, 8, 4, 5, 4, 4, 3, 0]

/-!
(주어진 구간에서 무작위로 값을 뽑을 수 있는 타입들을 하나의 타입클래스로 나타내고, `choose`가 그 모든 인스턴스에서
작동하게 할 수도 있다. 여기서는 타입이 둘뿐이라 그렇게까지 하지 않았다.)

#### 연습문제: 별 1개, 표준, 선택 (cfi)

`choose`는 Lean 표준 배포판의 `randNat`을 얇게 감싼 함수다. `randNat`은 `RandomGen`의 인스턴스이기만 하면 어떤 시드
타입에서도 작동한다. `#print`로 `choose`, `randNat`, `RandomGen`의 정의 전체를 출력하고 어떤 뜻인지 살펴보자.
-/

/-!
### 리스트

리스트는 자주 쓰이는 복합 자료형이라 전용 조합기인 `listOf`와 `vectorOf`가 있다.

`listOf`는 `α`의 원소를 만드는 생성기를 받아 `α`의 리스트를 만드는 생성기를 돌려준다.
-/

#check @listOf
-- ==> @listOf : {α : Type} → G α → G (List α)

#sampleQC listOf (choose 0 4) using 42
-- ==> [[], [2], [], [0, 1], [], [4, 0, 3, 1], [3, 3], [1, 0, 1, 3, 2, 1, 4], [3, 2, 2], [4, 3, 4], [1, 1, 1, 3, 4, 2]]

/-!
두 번째 조합기 `vectorOf`에는 추가로 수 `n`을 넘긴다. `n`은 생성할 리스트의 길이다.
-/

#check @vectorOf
-- ==> @vectorOf : {α : Type} → Nat → G α → G (List α)

#sampleQC vectorOf 3 (choose 0 4) using 42
-- ==> [[3, 4, 1], [3, 4, 2], [2, 3, 3], [2, 0, 2], [0, 1, 0], [0, 2, 1], [2, 0, 1], [0, 2, 0], [4, 2, 2], [3, 2, 0],
--       [3, 3, 2]]

/-!
`vectorOf`는 우리가 직접 길이를 알려 준다. 그렇다면 `listOf`는 리스트 길이를 어떻게 정할까? 답은 `G` 안에 있다.

`G` 모나드는 난수 시드를 전달할 뿐 아니라 ‘현재 최대 크기’라는 자연수도 관리한다. 리더 모나드에 익숙하다면 같은 방식이라고
생각해도 좋다. 생성기는 이 수를 생성할 자료의 깊이 상한으로 사용할 수 있다.

내부에서 `G α`는 타입이 `Nat → RandomSeed → α`인 함수를 감싼 구조체일 뿐이다. `RandomSeed`는 Lean의 `StdGen`을 가리키는
다른 이름이다.

```
structure G (α : Type) where
  run : Nat → RandomSeed → α
```

따라서 생성기는 순수 함수다. 크기와 시드가 같으면 몇 번을 실행해도 같은 값이 나온다.
-/

#eval (listOf (choose 0 4)).run 10 (mkStdGen 7)
-- ==> [1, 2]

#eval (listOf (choose 0 4)).run 10 (mkStdGen 7)
-- ==> [1, 2]

/-!
`listOf`는 `0`과 현재 크기 사이에서 길이를 고른다. `#sampleQC`는 크기를 `0`, `1`, `2`, …로 늘려 가며 생성기를 실행한다.
앞의 결과에서 첫 리스트가 비어 있고 뒤로 갈수록 길어지는 경향이 있는 것은 이 때문이다.

`#checkQC`도 반례를 찾을 때 작은 크기 상한에서 시작해 점점 큰 값을 시도하며 탐색 공간을 더 깊이 살펴본다. 최댓값에
이르면 다시 `0`부터 시작한다. 최댓값은 `Args`의 `maxSize` 필드로 정하며 기본값은 `7`이다.

생성기는 크기 상한의 의미를 자유롭게 정할 수 있다. 상한을 아예 사용하지 않아도 이를 강제할 장치는 없으며, `choose`도
상한을 무시한다. 그래도 생성기를 작성할 때는 상한을 지키는 편이 좋다.
-/

/-!
### 직접 만드는 생성기

사용자가 정의한 자료형에도 생성기가 필요하다. 다음과 같은 간단한 예로 시작해 보자.
-/

inductive Color where
  | red | green | blue | yellow
  deriving Repr, DecidableEq

/-!
`#sampleQC` 등의 명령이 색을 출력하려면 `Color`에 출력기, 즉 `Repr` 타입클래스의 인스턴스가 있어야 한다. `deriving Repr`
절로 이미 하나를 얻었지만, 이 인스턴스는 생성자를 `SoftwareFoundation.QC.QC.Color.red` 같은 전체 이름으로 출력한다. 이
장의 출력을 짧게 유지하려고 인스턴스를 직접 작성한다. 적용할 수 있는 인스턴스가 여럿이고 우선순위가 같으면 Lean은 가장
나중에 선언한 것을 먼저 시도하므로 이 인스턴스가 선택된다. `scoped`를 붙이면 현재 이름공간이 열려 있을 때만 인스턴스가
활성화된다.
-/

def showColor : Color → String
  | .red => "Red"
  | .green => "Green"
  | .blue => "Blue"
  | .yellow => "Yellow"

scoped instance : Repr Color := ⟨fun c _ => showColor c⟩

/-!
색을 무작위로 만들려면 `.red`, `.green`, `.blue`, `.yellow` 중 하나를 뽑으면 된다. 여기에 `elems`를 쓴다.
-/

#check @elems
-- ==> @elems : {α : Type} → α → List α → G α

def genColor : G Color := elems .red [.red, .green, .blue, .yellow]

#sampleQC genColor using 42
-- ==> [Red, Yellow, Red, Blue, Yellow, Blue, Blue, Yellow, Blue, Green, Red]

/-!
`elems`의 첫 번째 인자는 기본값이다. 두 번째 인자인 리스트에 원소가 있으면 그중 하나를 뽑는 생성기를, 리스트가 비었으면
언제나 기본값을 돌려주는 생성기를 만든다. Lean의 함수는 모든 입력에서 결과를 내야 하는데, 임의의 타입 `α`에는 대신
돌려줄 원소가 하나도 없을 수 있어서 기본값이 필요하다. 다만 두 번째 인자로는 대개 비어 있지 않은 리스트 상수를 주므로
매번 기본값을 따로 쓰기는 번거롭다.

이처럼 자주 쓰는 경우에는 리스트가 비어 있지 않다는 증명을 받아 리스트에서 기본 원소를 직접 꺼내면 편하다. 아래 증명
인자에는 기본 전술이 지정되어 있다. 이 인자를 생략하면 Lean이 `simp`를 실행해 증명을 만들어 본다. 원소를 하나 이상 직접
적은 리스트라면 언제나 성공한다.
-/

def elemsOf (xs : List α) (nonempty : xs ≠ [] := by simp) : G α :=
  elems (xs.head nonempty) xs

/-!
`elemsOf`를 쓰면 기대했던 대로 간결하게 `Color` 생성기를 작성할 수 있다.
-/

def genColor' : G Color := elemsOf [.red, .green, .blue, .yellow]

#sampleQC genColor' using 42
-- ==> [Red, Yellow, Red, Blue, Yellow, Blue, Blue, Yellow, Blue, Green, Red]

/-!
라이브러리는 더 복잡한 자료형을 위한 조합기도 제공한다. 친숙한 자료형인 트리를 예로 들어 살펴보자.

여기서 쓸 트리는 다형 이진 트리다. `leaf`이거나, 타입 `α`의 값 하나와 두 서브트리를 담은 `node`다.
-/

inductive Tree (α : Type) where
  | leaf
  | node (x : α) (l r : Tree α)
  deriving Repr, DecidableEq

/-!
트리 생성기를 만들기에 앞서 이번에도 간단한 출력기를 정의한다. 재귀 함수 `showTree`를 먼저 정의하고 이를 인스턴스로
감싼다. 인스턴스 선언 안에서 곧바로 `toString l`이라고 써서 재귀할 수는 없다. 본문을 검사하는 시점에는
`ToString (Tree α)` 인스턴스가 아직 없기 때문이다.
-/

def showTree [ToString α] : Tree α → String
  | .leaf => "Leaf"
  | .node x l r => "Node (" ++ toString x ++ ") (" ++ showTree l ++ ") (" ++ showTree r ++ ")"

scoped instance [ToString α] : ToString (Tree α) := ⟨showTree⟩
scoped instance [ToString α] : Repr (Tree α) := ⟨fun t _ => showTree t⟩

/-!
여기서 처음 쓸 생성기 조합기는 `oneOf`다.
-/

#check @oneOf
-- ==> @oneOf : {α : Type} → G α → List (G α) → G α

/-!
`oneOf`는 기본 생성기와 생성기 리스트를 받아 리스트에서 생성기 하나를 균등하게 뽑는다. 리스트가 비었을 때는 기본 생성기를
사용한다.

이제 Lean의 종료 검사가 어떤 실수를 막아 주는지 살펴보자.

처음 떠올리기 쉬운 생성기는 다음의 `genTree`다. `leaf`를 만들거나 `node`를 만드는데, `node`의 두 서브트리는 재귀 호출로
만들고 저장할 값은 `α`의 원소를 만드는 생성기 `g`에서 얻는다.

```
def genTree (g : G α) : G (Tree α) :=
  oneOf (pure .leaf) [pure .leaf, do
    let x ← g
    let l ← genTree g
    let r ← genTree g
    pure (.node x l r)]
```

Lean은 “fail to show termination”이라는 메시지와 함께 이 정의를 거부한다. 재귀 호출의 인자가 원래 호출과 같은 `g`라서
작아지는 것이 없기 때문이다. 무작위로 선택하다 보면 언젠가 `leaf`가 나와 끝난다고 생각하기 쉽다. 하지만 종료 검사는 이런
확률적 논증을 하지 않는다. 게다가 이 논증은 생각만큼 안심할 만한 것이 아니다. `node`를 만들 때마다 가지가 둘로 나뉘고,
두 가지 모두 리프로 끝나야 한다. 생성이 끝날 확률은 1이지만, 생성되는 트리 크기의 기댓값이 무한대라는 사실은 어렵지 않게
보일 수 있다.

해법은 흔히 쓰는 ‘연료’ 기법이다. 자연수 매개변수 `n`을 추가해 재귀 호출마다 값을 줄이고, `0`에 도달하면 반드시 `leaf`를
만든다. 처음에 넘긴 값이 트리 깊이의 상한이 되고, Lean은 이 정의를 구조적 재귀로 받아들인다.
-/

def genTreeSized : Nat → G α → G (Tree α)
  | 0, _ => pure .leaf
  | n+1, g => oneOf (pure .leaf) [pure .leaf, do
      let x ← g
      let l ← genTreeSized n g
      let r ← genTreeSized n g
      pure (.node x l r)]

#sampleQC genTreeSized 3 (choose 0 3) using 42
-- ==> [Node (2) (Node (2) (Leaf) (Node (0) (Leaf) (Leaf))) (Leaf),
--      Leaf,
--      Leaf,
--      Node (3) (Leaf) (Leaf),
--      Node (2) (Leaf) (Leaf),
--      Node (0) (Node (2) (Node (3) (Leaf) (Leaf)) (Leaf)) (Node (3) (Leaf) (Node (3) (Leaf) (Leaf))),
--      Leaf,
--      Leaf,
--      Node (1) (Leaf) (Leaf),
--      Node (1) (Leaf) (Leaf),
--      Node (0) (Leaf) (Node (2) (Leaf) (Node (0) (Leaf) (Leaf)))]

/-!
생성기가 끝나지 않는 문제는 해결했다. 그런데 샘플만 봐도 `leaf`가 지나치게 많다. 애초에 절반의 확률로 루트에서 바로
`leaf`를 뽑으니 당연한 결과다.

더 다양한 분포를 표현할 수 있는 조합기 `frequency`로 `node`가 뽑힐 확률을 높이면 큰 트리를 더 자주 만들 수 있다.
-/

#check @frequency
-- ==> @frequency : {α : Type} → G α → List (Nat × G α) → G α

/-!
`oneOf`에서처럼 첫 번째 인자는 기본값이다. 리스트에는 생성기마다 자연수 가중치를 붙여 넣는다. 다음 생성기를 양수 크기
`sz`로 호출하면 1 / (sz + 1)의 확률로 루트에 `leaf`를, 나머지 sz / (sz + 1)의 확률로 `node`를 만든다. 코드에서 `sz`는
`n+1`이다.
-/

def genTreeSized' : Nat → G α → G (Tree α)
  | 0, _ => pure .leaf
  | n+1, g => frequency (pure .leaf) [(1, pure .leaf), (n+1, do
      let x ← g
      let l ← genTreeSized' n g
      let r ← genTreeSized' n g
      pure (.node x l r))]

#sampleQC genTreeSized' 3 (choose 0 3) using 42
-- ==> [Leaf,
--      Node (0) (Leaf) (Node (1) (Node (3) (Leaf) (Leaf)) (Node (2) (Leaf) (Leaf))),
--      Leaf,
--      Node (3) (Node (0) (Node (3) (Leaf) (Leaf)) (Node (2) (Leaf) (Leaf))) (Node (2) (Leaf) (Node (3) (Leaf) (Leaf))),
--      Node (2) (Node (2) (Node (1) (Leaf) (Leaf)) (Leaf)) (Node (2) (Node (2) (Leaf) (Leaf)) (Leaf)),
--      Node (0) (Node (2) (Leaf) (Leaf)) (Node (3) (Node (3) (Leaf) (Leaf)) (Node (3) (Leaf) (Leaf))),
--      Node (2) (Node (3) (Leaf) (Leaf)) (Node (1) (Node (1) (Leaf) (Leaf)) (Node (3) (Leaf) (Leaf))),
--      Node (0) (Node (3) (Leaf) (Leaf)) (Leaf),
--      Node (1) (Node (3) (Node (3) (Leaf) (Leaf)) (Leaf)) (Leaf),
--      Node (1) (Leaf) (Node (2) (Node (1) (Leaf) (Leaf)) (Node (2) (Leaf) (Leaf))),
--      Leaf]

/-!
이제 분포가 한결 낫다.

#### 연습문제: 별 2개, 표준 (genListSized)

`genTreeSized'`를 참고해 크기를 인자로 받는 리스트 생성기를 작성해 보자. `#sampleQC genListSized 3 (choose 0 3) using 42`로
결과를 확인한다.
-/

def genListSized (n : Nat) (g : G α) : G (List α) := by sorry

/-!
#### 연습문제: 별 3개, 표준 (genColorOption)

`Option Color` 값을 만드는 생성기를 작성해 보자. 대략 10번 중 1번은 `none`이 나오고, `some .red`는 다른 색 각각보다 세 배
자주 나오게 한다.
-/

def genColorOption : G (Option Color) := by sorry

/-!
### 검사기

이런 생성기로 반례를 어떻게 찾을까? 두 서브트리의 위치를 재귀적으로 맞바꾸어 트리를 거울에 비춘 모양으로 만드는 함수를
정의해 보자.
-/

def mirror : Tree α → Tree α
  | .leaf => .leaf
  | .node x l r => .node x (mirror r) (mirror l)

/-!
`mirror`의 성질을 표현하려면 두 트리의 구조가 같은지 검사해야 한다. `Tree`를 정의할 때 `deriving DecidableEq`를 적어 둔
덕분에 이 검사는 손쉽게 얻었다. 수를 담은 두 트리 `t₁`, `t₂`에 대해 `decide (t₁ = t₂)`는 `Bool` 값이다.

트리를 두 번 뒤집으면 원래 트리로 돌아올 것이다.
-/

def mirrorP (t : Tree Nat) := decide (mirror (mirror t) = t)

/-!
이제 생성기로 무작위 트리를 많이 만들고 각 트리에서 `mirrorP`가 `true`와 `false` 중 어느 값을 돌려주는지 검사하고 싶다.

달리 말하면 `mirrorP`를 이용해 테스트 결과를 만드는 생성기를 구성하려는 것이다.

어떻게 동작하는지 살펴보자. 실제 라이브러리 정의를 단순화해서 살펴볼 수 있도록 실습용 이름공간을 연다.
-/

namespace CheckerPlayground1

/-!
우선 테스트 결과를 담을 타입 `Result`가 필요하다. 지금은 생성자가 `success`와 `failure` 두 개뿐인 열거형이라고 생각하자.
-/

inductive Result where
  | success | failure
  deriving Repr, DecidableEq

scoped instance : Repr Result where
  reprPrec r _ := match r with
    | .success => "Success"
    | .failure => "Failure"

/-!
그러면 `Checker`를 `G Result`로 정의할 수 있다.
-/

abbrev Checker := G Result

/-!
`Checker`는 어떤 명제가 참인지 무작위로 검사하는 방법을 나타낸다. 크기와 난수 시드를 넘기면 `success` 또는 `failure`를
돌려준다. `success`는 명제가 이번 테스트를 통과했다는 뜻이고, `failure`는 이번 테스트가 명제가 거짓임을 보였다는 뜻이다.

`Checker`에 서로 다른 시드를 여러 번 주어 샘플링하면 여러 테스트가 실행된다.

`mirrorP`를 검사하려면 트리를 불리언으로 보내는 함수에서 `Checker`를 만들 수 있어야 한다.

앞으로는 여러 타입에서 `Checker`를 만들어야 한다. `Checkable` 타입클래스를 정의하고 `Checkable α`의 인스턴스가 `α` 값을
`Checker`로 변환하는 방법을 제공하도록 하자.
-/

class Checkable (α : Type) where
  checker : α → Checker

/-!
`Bool`의 `Checkable` 인스턴스는 간단하다.
-/

instance : Checkable Bool := ⟨fun b => pure (if b then .success else .failure)⟩

/-!
불리언 값 `true`는 어떤 테스트도 통과한다. 즉, `checker`의 결과는 모든 시드에서 `success`를 돌려주는 `G`다. 반면 `false`는
모든 테스트에서 실패한다.

친숙한 두 불리언 값 `true`와 `false`의 검사기를 샘플링해 보자.
-/

#sampleQC Checkable.checker true using 42
-- ==> [Success, Success, Success, Success, Success, Success, Success, Success, Success, Success, Success]

#sampleQC Checkable.checker false using 42
-- ==> [Failure, Failure, Failure, Failure, Failure, Failure, Failure, Failure, Failure, Failure, Failure]

end CheckerPlayground1

/-!
지금까지 본 검사기는 언제나 같은 결과를 내므로 조금 이상해 보일 수 있다. 곧 더 흥미로운 예를 볼 텐데, 그 전에 검사기를
만드는 기본적인 방법을 하나 더 정의하자.

판정 가능한 `Prop`은 불리언과 비슷하므로 여기서도 검사기를 만들 수 있다. 이번에는 어떤 타입의 원소가 아니라 명제 자체가
인자이므로 `Checkable` 인스턴스가 아니라 평범한 함수로 작성한다.
-/

namespace CheckerPlayground2

def checkProp (p : Prop) [Decidable p] : CheckerPlayground1.Checker :=
  CheckerPlayground1.Checkable.checker (decide p)

/-!
이제 판정 가능한 추측 두 개를 세우고 각각 검사기를 만들어 보자.
-/

def c1 := checkProp (0 = 42)
def c2 := checkProp (41 + 1 = 42)

open scoped CheckerPlayground1 in
#sampleQC c1 using 42
-- ==> [Failure, Failure, Failure, Failure, Failure, Failure, Failure, Failure, Failure, Failure, Failure]

open scoped CheckerPlayground1 in
#sampleQC c2 using 42
-- ==> [Success, Success, Success, Success, Success, Success, Success, Success, Success, Success, Success]

/-!
두 명제 어느 쪽에도 증명을 주지 않았고, 첫 번째 명제에는 증명을 줄 수도 없다는 점에 주목하자. 명제에는 실행 시점에 쓸 수
있는 정보가 없으므로 `checkProp`이 `p`를 들여다보고 알아낼 수 있는 것은 없다. 필요한 정보는 모두 Lean이 스스로 찾아 주는
암시적 인자 `Decidable p`에서 온다. 이것은 `p`의 증명이나 반증을 답과 함께 내놓는 알고리즘이다.
-/

end CheckerPlayground2

/-!
이제 `mirrorP`로 돌아가자.

`mirrorP`의 결과가 `Checkable`이라는 사실은 확인했다. 이제는 검사 가능한 값을 돌려주는 함수 자체를 검사할 수 있도록 만들
차례다.

함수의 인자 타입에 맞는 값을 생성할 수만 있다면 쉽게 할 수 있다.
-/

namespace CheckerPlayground3

def forAll [CheckerPlayground1.Checkable β] (g : G α) (f : α → β) :
    CheckerPlayground1.Checker := do
  let x ← g
  CheckerPlayground1.Checkable.checker (f x)

end CheckerPlayground3

/-!
직접 해 보자.

먼저 색 예제로 간단한 검사를 해 보자. `.red`에는 `true`를, 다른 색에는 `false`를 돌려주는 불리언 검사를 정의한다.
-/

def isRed : Color → Bool
  | .red => true
  | _ => false

/-!
`Color` 값을 생성할 수 있고 `Bool`에는 `Checkable` 인스턴스가 있으므로, `forAll`을 `isRed`에 적용한 후 그 결과인
`Checker`를 샘플링해 테스트할 수 있다.
-/

def colorExample := CheckerPlayground3.forAll genColor isRed

open scoped CheckerPlayground1 in
#sampleQC colorExample using 42
-- ==> [Failure, Success, Success, Failure, Failure, Failure, Success, Failure, Failure, Failure, Failure]

/-!
모든 색이 `.red`인 것은 아닌 모양이다. 한 가지는 확인했다.

이제 조금 더 현실적인 예인 `mirrorP`를 살펴보자.
-/

open scoped CheckerPlayground1 in
#sampleQC CheckerPlayground3.forAll (genTreeSized' 3 (choose 0 3)) mirrorP using 42
-- ==> [Success, Success, Success, Success, Success, Success, Success, Success, Success, Success, Success]

/-!
많은 테스트를 통과했다. 이 성질은 참일지도 모른다.

이번에는 일부러 잘못된 성질을 정의하고 문제를 찾아내는지 확인해 보자.
-/

def faultyMirrorP (t : Tree Nat) := decide (mirror t = t)

open scoped CheckerPlayground1 in
#sampleQC CheckerPlayground3.forAll (genTreeSized' 3 (choose 0 3)) faultyMirrorP using 42
-- ==> [Failure, Success, Success, Failure, Failure, Failure, Success, Failure, Failure, Failure, Failure]

/-!
예상대로 꽤 많은 테스트가 실패한다.

한 가지 아쉬운 점이 있다. 도대체 어떤 입력에서 실패했을까? 샘플을 보면 성질이 잘못됐다는 사실은 알 수 있지만 반례 자체는 볼
수 없다.

처음으로 돌아가 `Result` 타입에 실패를 일으킨 반례도 기록하도록 바꾸면 된다.
-/

namespace CheckerPlayground4

inductive Result where
  | success
  | failure (arguments : List String)
  deriving Repr

scoped instance : Repr Result where
  reprPrec r _ := match r with
    | .success => "Success"
    | .failure args => "Failure: " ++ String.intercalate ", " args

/-!
반례는 문자열로 출력한 형태로 리스트에 담는다. 임의의 타입 `α`의 값을 출력기와 함께 받는 생성자를 두고 싶을 수도 있다.
그러나 그런 `Result`는 타입을 담게 되어 `Type 1`에 속하고, `G`는 `Type`에 속한 타입만 받는다.
-/

abbrev Checker := G Result

class Checkable (α : Type) where
  checker : α → Checker

/-!
`Bool`의 검사기는 실패 시 `failure` 외에 기록할 정보가 없다. 그래서 ‘실패 이유’로 빈 리스트를 넣는다.
-/

instance : Checkable Bool := ⟨fun b => pure (if b then .success else .failure [])⟩
instance : Checkable Checker := ⟨id⟩

/-!
`forAll` 조합기에는 실패할 때 기록할 정보가 있다. 바로 실패를 일으킨 인자다.
-/

def forAll [Repr α] [Checkable β] (g : G α) (f : α → β) : Checker := do
  let a ← g
  match ← Checkable.checker (f a) with
  | .success => pure .success
  | .failure args => pure (.failure (reprStr a :: args))

/-!
그냥 `.failure [reprStr a]`를 돌려주지 않고 `f a`가 실패한 이유인 `args` 앞에 `a`를 붙인다. 이렇게 하면 `forAll`을 여러 번
이어 써도 모든 결과가 한 리스트에 남는다.
-/

def treeExample := forAll (genTreeSized' 3 (choose 0 3)) faultyMirrorP

#sampleQC treeExample using 42
-- ==> [Failure: Node (2) (Node (3) (Node (1) (Leaf) (Leaf)) (Node (2) (Leaf) (Leaf))) (Node (1) (Node (2) (Leaf) (Leaf)) (Leaf)),
--      Success,
--      Success,
--      Failure: Node (1) (Node (0) (Node (0) (Leaf) (Leaf)) (Node (2) (Leaf) (Leaf))) (Node (3) (Leaf) (Node (2) (Leaf) (Leaf))),
--      Failure: Node (1) (Leaf) (Node (3) (Node (2) (Leaf) (Leaf)) (Node (1) (Leaf) (Leaf))),
--      Failure: Node (1) (Node (1) (Node (2) (Leaf) (Leaf)) (Leaf)) (Node (3) (Node (1) (Leaf) (Leaf)) (Leaf)),
--      Success,
--      Failure: Node (0) (Node (1) (Leaf) (Leaf)) (Node (2) (Node (1) (Leaf) (Leaf)) (Node (0) (Leaf) (Leaf))),
--      Failure: Node (1) (Node (0) (Node (2) (Leaf) (Leaf)) (Leaf)) (Node (3) (Node (1) (Leaf) (Leaf)) (Leaf)),
--      Failure: Node (2) (Node (2) (Node (2) (Leaf) (Leaf)) (Node (2) (Leaf) (Leaf))) (Node (2) (Leaf) (Node (0) (Leaf) (Leaf))),
--      Failure: Node (2) (Node (1) (Node (3) (Leaf) (Leaf)) (Node (0) (Leaf) (Leaf))) (Node (2) (Node (0) (Leaf) (Leaf)) (Leaf))]

end CheckerPlayground4

/-!
오류를 여러 차례 발견했고 이번에는 실제 반례도 볼 수 있다.

라이브러리의 `Checker`, `Checkable`, `forAll`도 같은 방식으로 만들어져 있다. `Result`에는 필드가 몇 개 더 있는데, 이 장의
뒷부분에서 만난다. `Checker`는 테스트 실행 설정에서 축소 단계의 상한도 받는다.

`#checkQC` 명령도 생성기를 반복해서 샘플링한다. 다만 정해진 횟수만큼 실행해 결과를 리스트로 모으는 대신, 첫 번째 반례를
찾거나 테스트가 충분히 성공하면 멈춘다. 출력에는 성공한 테스트의 수와 폐기한 테스트의 수가 나오고, 그 뒤에 반례가 나온다.
-/

#checkQC forAll (genTreeSized' 3 (choose 0 3)) faultyMirrorP using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed
--                   0
--                   0
--                   ["Node (2) (Node (3) (Node (1) (Leaf) (Leaf)) (Node (2) (Leaf) (Leaf))) (Node (1) (Node (2) (Leaf) (Leaf)) (Leaf))"],
--       counts := [] }

/-!
그런데 이 반례들도 아직 아쉽다. `faultyMirrorP`가 왜 잘못됐는지 보이는 데 필요한 것보다 대부분 훨씬 크다.

이때 쓰는 기법이 축소다.
-/

/-!
## 축소

축소는 어떤 성질의 반례에서 시작해 더 작은 반례를 탐욕적으로 찾는 과정이다. ‘델타 디버깅’이라고도 한다.

타입이 `α → List α`인 축소 함수 `s`와 성질 `P`의 반례인 `α` 값 `x`가 있다고 하자. 검사기 `forAllShrink`는 `s x`의 원소에
차례로 `P`를 검사해 다른 반례를 찾는다. 새 반례에서 이 과정을 반복하다가, `x`는 `P`를 만족하지 않지만 `s x`의 원소는
모두 `P`를 만족하면 멈춘다. 이렇게 얻은 `x`를 ‘국소적으로 최소인’ 반례라고 한다. 축소기를 잘못 작성했을 때를 대비해
`maxShrinks`단계 뒤에는 축소를 그만둔다. 기본값은 `1000`이다.

이 탐욕 알고리즘이 제대로 작동하려면 모든 `x`에 대해 `s x`의 원소 각각이 `x`보다 엄격히 ‘작아야’ 한다. 즉, `x`의 타입에
정초 순서가 있고, 그 순서에서 `s`가 만드는 값은 항상 작아져야 한다. 이는 축소기의 기본 정확성 조건이다. `Shrink`
인스턴스를 선언할 때 Lean이 이 조건을 검사하지는 않으므로 직접 작성할 때는 스스로 지켜야 한다.

다음은 `Color`의 축소기다.
-/

scoped instance : Shrink Color where
  shrink
    | .red => []
    | .green => [.red]
    | .blue => [.red, .green]
    | .yellow => [.red, .green, .blue]

/-!
이렇게 작은 타입에서는 정확성 조건을 증명할 수도 있다. 함수 `rank`는 색에 차례로 번호를 매긴다. 정리는 모든 축소 후보의
번호가 원래 색의 번호보다 작다고 말한다.
-/

def rank : Color → Nat
  | .red => 0
  | .green => 1
  | .blue => 2
  | .yellow => 3

theorem shrinkColor_decreases (c : Color) : ∀ c' ∈ Shrink.shrink c, rank c' < rank c := by
  cases c <;> decide

/-!
대개 축소 함수는 입력보다 ‘한 단계만’ 작은 값들을 돌려주는 편이 좋다. 라이브러리의 리스트 축소기를 살펴보자. 이 함수는
원소의 축소기 `s`를 인자로 받는다.

```
def shrinkList (s : α → List α) : List α → List (List α)
  | [] => []
  | x :: xs => [xs] ++ (s x).map (fun y => y :: xs) ++ (shrinkList s xs).map (x :: ·)
```

빈 리스트보다 작은 리스트는 없으므로 빈 리스트는 줄이지 못한다. 원소가 있는 리스트는 세 가지 방법으로 줄일 수 있다. 첫
원소를 제거하고 꼬리만 남기거나, 꼬리를 유지하면서 첫 원소를 줄이거나, 첫 원소를 유지하면서 꼬리를 줄인다. 이 과정을
반복하면 원소를 빼거나 줄여서 얻을 수 있는 모든 리스트에 도달한다.
-/

#eval Shrink.shrink [Color.green, Color.blue]
-- ==> [[Blue], [Red, Blue], [Green], [Green, Red], [Green, Green]]

/-!
실용적인 요령도 있다. 커질 수 있는 자료구조에서는 ‘조금 작은’ 후보를 모두 반환하면서 ‘훨씬 작은’ 후보도 한두 개 넣으면
성능이 크게 좋아질 때가 있다. 예를 들어 `2`보다 큰 수 `x`의 축소 후보로 `[0, x / 2, x - 1]`을 쓸 수 있다.

라이브러리의 `Nat` 축소기는 `[0, x / 2]`만 돌려준다. 빠르지만 국소적으로만 최소인 수에서 멈출 수 있다. 모든 수가 `5`보다
작다는 거짓 주장의 반례를 비교해 보자.
-/

#checkQC forAllShrink (choose 0 100) Shrink.shrink (fun x => decide (x < 5)) using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed 0 0 ["7"], counts := [] }

#checkQC forAllShrink (choose 0 100) (fun x => if x = 0 then [] else [0, x / 2, x - 1])
  (fun x => decide (x < 5)) using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed 0 0 ["5"], counts := [] }

/-!
트리의 축소 인스턴스도 비슷하다. `leaf`는 줄이지 않고, `node`는 왼쪽이나 오른쪽 서브트리만 남기거나 저장된 값이나
서브트리 하나를 줄인다.
-/

def shrinkTreeAux (shrink : α → List α) : Tree α → List (Tree α)
  | .leaf => []
  | .node x l r =>
    [l, r] ++ (shrink x).map (fun y => .node y l r) ++
      (shrinkTreeAux shrink l).map (fun t => .node x t r) ++
      (shrinkTreeAux shrink r).map (fun t => .node x l t)

instance [Shrink α] : Shrink (Tree α) := ⟨shrinkTreeAux Shrink.shrink⟩

/-!
이 인스턴스가 생겼으니 `forAll`에 축소기 인자를 추가한 속성 조합기 `forAllShrink`로 `faultyMirrorP` 같은 성질을 검사할 수
있다.
-/

#checkQC forAllShrink (genTreeSized' 5 (choose 0 5)) Shrink.shrink faultyMirrorP using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed 0 0 ["Node (0) (Leaf) (Node (0) (Leaf) (Leaf))"],
--       counts := [] }

/-!
이제 아주 간단한 반례가 나온다. 실제로 두 개뿐인 진짜 최소 반례 가운데 하나다. `node`의 두 서브트리가 서로 다를 때 문제가
생긴다는 사실이 한눈에 보인다.

자료의 모양만 축소하고 저장된 값은 그대로 두는 편이 유용할 때도 있다. 그럴 때는 `shrinkTreeAux`에 아무 후보도 내놓지 않는
원소 축소기를 넘긴다.
-/

def checkMirror (n : Nat) : Checker :=
  forAllShrink (genTreeSized' n (choose 0 n)) (shrinkTreeAux fun _ => []) mirrorP

def checkFaultyMirror (n : Nat) : Checker :=
  forAllShrink (genTreeSized' n (choose 0 n)) (shrinkTreeAux fun _ => []) faultyMirrorP

#checkQC checkFaultyMirror 5 using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed 0 0 ["Node (4) (Leaf) (Node (3) (Leaf) (Leaf))"],
--       counts := [] }

#checkQC checkMirror 5 using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 10000 0, counts := [] }

/-!
성질 `mirrorP`는 10,000회의 테스트를 모두 통과했다. 좋은 근거이지만 어디까지나 우연히 생성된 트리들에 관한 근거다.
Lean에서는 한 걸음 더 나아가 어떤 타입의 값을 담은 트리든 모든 트리에서 이 성질이 성립함을 증명할 수 있다.
-/

theorem mirror_involutive (t : Tree α) : mirror (mirror t) = t := by
  induction t with
  | leaf => rfl
  | node x l r ihl ihr => simp [mirror, ihl, ihr]

/-!
실제로는 두 방법을 함께 쓰면 좋다. 테스트로 거짓 추측을 빨리 걸러 내면 참일 가능성이 높은 명제에 증명 노력을 집중할 수
있다.
-/

/-!
### 연습문제: 삼진 트리

지금까지 본 내용 대부분을 활용하면서도 비교적 간단한 연습문제를 풀어 보자. 각 노드의 자식이 둘이 아니라 셋인 삼진 트리를
사용한다.
-/

inductive TernaryTree (α : Type) where
  | leaf
  | node (x : α) (l m r : TernaryTree α)
  deriving Repr, DecidableEq

/-!
다음의 뒤집기 함수도 살펴보자. 혹시 잘못된 곳이 있을까? 테스트로 무엇을 알아낼 수 있는지 확인해 보자.
-/

def ternMirror : TernaryTree α → TernaryTree α
  | .leaf => .leaf
  | .node x l m r => .node x (ternMirror r) m (ternMirror l)

/-!
#### 연습문제: 별 1개, 표준 (show_tern_tree)

`showTree`를 참고해 삼진 트리의 출력기를 작성해 보자. 완성한 뒤 `Tree`에서처럼 `scoped instance`로 감싸면 아래 명령의
출력이 더 짧아진다.
-/

def showTernTree [ToString α] (t : TernaryTree α) : String := by sorry

/-!
#### 연습문제: 별 2개, 표준 (gen_tern_tree)

삼진 트리 생성기를 작성해 보자. 완성한 뒤 `#sampleQC genTernTree 3 (choose 0 10) using 42`를 실행하면 자연수를 담은 삼진
트리가 여러 개 생성되어야 한다.
-/

def genTernTree (size : Nat) (g : G α) : G (TernaryTree α) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (shrink_tern_tree)

삼진 트리의 축소기를 작성해 보자.
-/

def shrinkTernTree (s : α → List α) (t : TernaryTree α) : List (TernaryTree α) := by sorry

/-!
삼진 트리의 루트에서 출발하는 경로를 정의해 보자. 먼저 어느 자식으로 내려갈지를 나타내는 방향을 정의한다.
-/

inductive Direction where
  | left | middle | right
  deriving Repr, DecidableEq

/-!
방향은 방문할 자식을 가리킨다. `traverseNode` 함수는 `Direction`을 받아 해당 자식으로 이동한다.
-/

def traverseNode : Direction → TernaryTree α → TernaryTree α → TernaryTree α → TernaryTree α
  | .left, l, _, _ => l
  | .middle, _, m, _ => m
  | .right, _, _, r => r

/-!
삼진 트리의 경로 `Path`는 `Direction`의 리스트다.
-/

abbrev Path := List Direction

/-!
경로에 적힌 `Direction`을 차례로 읽고 해당 노드로 이동하면 경로를 따라갈 수 있다. 경로가 끝나기 전에 `leaf`에 도달하면
그대로 머문다.
-/

def traversePath : Path → TernaryTree α → TernaryTree α
  | [], t => t
  | _ :: _, .leaf => .leaf
  | d :: ds, .node _ l m r => traversePath ds (traverseNode d l m r)

/-!
경로를 좌우로 뒤집으려면 경로 전체에서 왼쪽과 오른쪽을 맞바꾸면 된다.
-/

def pathMirror (p : Path) : Path := p.map fun d =>
  match d with
  | .left => .right
  | .right => .left
  | .middle => .middle

/-!
원래 트리에서 경로를 따라간 결과와, 트리와 경로를 모두 뒤집은 뒤 그 경로를 따라간 결과는 서로 거울상이 되어야 한다.
동등성 검사는 이번에도 `deriving DecidableEq`에서 얻는다.
-/

def ternMirrorPathFlip (t : TernaryTree Nat) (p : Path) : Bool :=
  decide (traversePath p t = ternMirror (traversePath (pathMirror p) (ternMirror t)))

/-!
이 성질로 `ternMirror`를 검사하려면 경로를 생성하고 출력하고 축소할 수 있어야 한다. 먼저 `Direction`에 이 연산들을
정의하자. 출력기와 생성기는 간단하다. 출력기는 이번에도 자동으로 유도한 것 대신 짧게 출력하는 것을 쓴다. 축소기는
기본적으로 왼쪽 방향을 택한다.
-/

scoped instance : Repr Direction where
  reprPrec d _ := match d with
    | .left => "Left"
    | .middle => "Middle"
    | .right => "Right"

def genDirection : G Direction := elems .left [.left, .middle, .right]

instance : Shrink Direction where
  shrink
    | .left => []
    | _ => [.left]

/-!
경로는 라이브러리 함수 `listOf`로 생성한다. 이 함수는 한 타입의 생성기를 받아 그 타입의 원소로 이루어진 리스트를 만든다.
출력과 축소를 위해서는 할 일이 없다. `Path`가 `List Direction`의 `abbrev`이므로 Lean이 리스트의 `Repr`과 `Shrink`
인스턴스를 스스로 찾는다.
-/

def genPath : G Path := listOf genDirection

#sampleQC genPath using 42
-- ==> [[],
--      [Right],
--      [],
--      [Middle, Left],
--      [],
--      [Middle, Middle, Middle, Middle],
--      [Right, Middle],
--      [Right, Left, Middle, Left, Right, Middle, Left],
--      [Right, Middle, Left],
--      [Left, Middle, Middle],
--      [Middle, Middle, Middle, Middle, Right, Right]]

#eval Shrink.shrink ([.middle, .right] : Path)
-- ==> [[Right], [Left, Right], [Middle], [Middle, Left]]

/-!
#### 연습문제: 별 4개, 표준 (bug_finding_tern_tree)

`genTernTree`, `shrinkTernTree`, `genPath`로 `ternMirrorPathFlip`의 검사기를 작성하고, 이를 이용해 `ternMirror`에 오류가
있는지 찾아보자. 발견하면 수정한다. 검사기는 `#checkQC bugFindingTernTree using 42`로 실행한다. `forAllShrink` 안에 다른
`forAllShrink`를 넣을 수 있다.
-/

def bugFindingTernTree : Checker := by sorry

/-!
## 구성 요소 연결하기

기본 도구는 거의 다 갖췄다. 다만 성질을 작성할 때마다 `forAllShrink`에 생성기와 축소기를 하나씩 넘기는 일은 번거롭다.
타입클래스를 조금 더 활용해 보자.

먼저 라이브러리에는 타입이 `G α`인 연산 `arbitrary` 하나만 가진 타입클래스 `Gen α`가 있다.

```
class Gen (α : Type) where
  arbitrary : G α
```

`Gen`은 타입마다 다른 생성기를 같은 방식으로 묶어 준다. 생성기의 개별 이름을 기억할 필요 없이 모두 `arbitrary`로 부르면
된다.
-/

scoped instance : Gen Color := ⟨genColor⟩
instance : Gen Direction := ⟨genDirection⟩

/-!
다음으로 라이브러리는 `Gen`과 `Shrink`를 한데 묶어 둘을 확장하는 타입클래스 `Arbitrary`를 제공한다.

```
class Arbitrary (α : Type) extends Gen α, Shrink α
```

`Arbitrary`가 새로 추가하는 연산은 없다. `Arbitrary` 인스턴스가 있으면 Lean은 생성기와 축소기를 모두 얻는다. 반대 방향은
자동으로 되지 않지만, 둘 다 있다면 함수 `arbitraryOfGenShrink`로 `Arbitrary` 인스턴스를 만들 수 있다.
-/

scoped instance : Arbitrary Color := arbitraryOfGenShrink

/-!
인자를 생성하고 출력하고 축소할 수 있으며 결과를 검사할 수 있는 함수에는 `#checkQC`를 바로 쓸 수 있다. 성질만 적으면
타입클래스가 나머지를 해결한다. 라이브러리에 함수 타입에 대한 `Checkable` 인스턴스가 있기 때문이다.

```
instance [Repr α] [Gen α] [Shrink α] [Checkable β] : Checkable (α → β) :=
  ⟨fun property => forAllShrink Gen.arbitrary Shrink.shrink property⟩
```

인자가 여럿인 함수는 함수를 돌려주는 함수이므로 이 인스턴스가 인자마다 한 번씩 반복해서 적용된다.

예를 들어 `∀ c : Color, c = .red`라는 주장을 검사한다고 하자. 함수의 매개변수가 한정된 변수의 역할을 한다. `Color`에
`DecidableEq`를 유도해 두었으므로 결론은 판정할 수 있다.
-/

def everyColorIsRed (c : Color) : Bool := decide (c = .red)

#checkQC everyColorIsRed using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed 0 0 ["Green"], counts := [] }

/-!
## 크기를 인자로 받는 생성기

트리의 `Gen` 인스턴스를 만든다고 하자.

`genTreeSized'`를 쓰고 싶은데, 이 생성기는 크기 인자를 하나 더 받는다.

다행히 `G` 모나드 자체가 크기 인자를 갖고 있으므로 이 값을 `genTreeSized'` 같은 생성기에 전달할 수 있다.

즉, 크기를 인자로 받는 생성기를 받아 그 인자를 직접 넘길 필요가 없는 생성기로 바꾸는 연산 `sized`를 정의할 수 있다.
라이브러리의 정의는 다음과 같다.

```
def sized (f : Nat → G α) : G α := ⟨fun n seed => (f n).run n seed⟩
```

생성기를 더 쉽게 조합하려면 크기를 인자로 받는 생성기를 위한 타입클래스 `GenSized`를 하나 더 두는 편이 편리하다. 그런
다음 `sized`를 사용해 `GenSized` 인스턴스가 있는 모든 타입에 대한 `Gen` 인스턴스를 정의할 수 있다.

```
class GenSized (α : Type) where
  arbitrarySized : Nat → G α

instance [GenSized α] : Gen α := ⟨sized GenSized.arbitrarySized⟩
```

이제 트리에서는 `arbitrarySized`만 구현하면 `Gen` 인스턴스를 얻는다.
-/

instance [Gen α] : GenSized (Tree α) := ⟨fun n => genTreeSized' n Gen.arbitrary⟩

example : Gen (Tree Nat) := inferInstance

/-!
마지막으로 트리의 `Gen`과 `Shrink` 인스턴스가 생겼으니 `#checkQC` 명령에 `faultyMirrorP`만 넘기면 된다.
-/

#checkQC faultyMirrorP using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed 3 0 ["Node (0) (Leaf) (Node (0) (Leaf) (Leaf))"],
--       counts := [] }

/-!
#### 연습문제: 별 2개, 표준 (tern_tree_typeclasses)

`ternMirrorPathFlip`을 바로 검사할 수 있도록 삼진 트리의 `GenSized`와 `Shrink`를 정의해 보자. 완성되지 않은 인스턴스가
실수로 선택되지 않도록 여기서는 `def`로 적었다. 완성한 뒤 `attribute [local instance] genSizedTernary shrinkTernary`로
활성화하고 `#checkQC ternMirrorPathFlip using 42`를 실행한다.
-/

def genSizedTernary [Gen α] : GenSized (TernaryTree α) := by sorry
def shrinkTernary [Shrink α] : Shrink (TernaryTree α) := by sorry

/-!
## 자동화

출력기, 생성기, 축소기의 작성은 대개 어렵지 않지만, 새로운 `inductive` 타입을 많이 선언하면 같은 작업을 반복하게 된다.
앞에서 보았듯이 `Repr`과 `DecidableEq` 인스턴스는 Lean이 유도해 준다. 라이브러리에는 단순한 자료형의 `GenSized`와
`Shrink` 인스턴스를 자동으로 유도하는 명령 `deriveQC`도 있다. 결과는 별도의 이름공간에 넣는다.
-/

namespace Automatic
deriveQC Tree
end Automatic

/-!
이 명령은 생성기와 축소기를 정의하고, 이를 이용해 두 인스턴스를 선언한다.
-/

#check @Automatic.TreeQCGenerate
-- ==> @Automatic.TreeQCGenerate : {T0 : Type} → [Gen T0] → Nat → G (Tree T0)

#check @Automatic.TreeQCShrink
-- ==> @Automatic.TreeQCShrink : {T0 : Type} → [Shrink T0] → Tree T0 → List (Tree T0)

#sampleQC (Automatic.TreeQCGenerate 3 : G (Tree Nat)) using 42
-- ==> [Node (0) (Node (0) (Leaf) (Node (0) (Leaf) (Leaf))) (Leaf),
--      Leaf,
--      Leaf,
--      Node (3) (Leaf) (Leaf),
--      Node (0) (Leaf) (Leaf),
--      Node (0) (Node (0) (Node (3) (Leaf) (Leaf)) (Leaf)) (Node (1) (Leaf) (Node (3) (Leaf) (Leaf))),
--      Leaf,
--      Leaf,
--      Node (8) (Leaf) (Leaf),
--      Node (9) (Leaf) (Leaf),
--      Node (6) (Leaf) (Node (3) (Leaf) (Node (5) (Leaf) (Leaf)))]

/-!
유도한 인스턴스는 우선순위가 낮으므로 `Tree`에는 여전히 앞에서 직접 작성한 인스턴스가 쓰인다. 유도한 생성기는 처음 만든
`genTreeSized`처럼 모든 생성자를 같은 확률로 고른다. 따라서 분포가 중요할 때는 생성기를 직접 작성하는 편이 낫다.
`deriveQC`는 인덱스가 없고 상호 재귀가 아니며, 매개변수가 모두 타입이고, 재귀적이지 않은 생성자가 하나 이상 있는 귀납
타입만 처리한다.
-/

/-!
## 통계 수집

앞에서 처음 정의한 `genTreeSized`는 `leaf`를 너무 자주 생성하는 듯했다.

그때는 샘플 몇 개만 봐도 테스트 케이스 분포에 문제가 있음을 짐작할 수 있었다. 하지만 보통은 샘플을 더 많이 모아 통계를
살펴보는 편이 유용하다.

이때 쓰는 또 다른 속성 조합기가 `collect`다.
-/

#check @collect
-- ==> @collect : {α : Type u_1} → {β : Type} → [Repr α] → [Checkable β] → α → β → Checker

/-!
`collect`는 검사할 수 있는 성질을 받아 같은 성질에 대한 새 `Checker`를 돌려준다. 이와 함께 출력할 수 있는 타입 `α`의 값도
받아 `Result`의 `labels` 필드에 기록해 두었다가 테스트가 끝나면 집계해 보여 준다. `#checkQC` 출력에서 지금까지 비어 있던
`counts` 성분이 바로 이 집계다.

`#checkQC`가 호출하는 함수 `runReport`는 집계를 정렬하지 않고 돌려준다. 읽기 쉽도록 자주 나온 레이블이 먼저 오게 정렬하는
작은 도우미 함수를 정의하자.
-/

def histogram (c : Checker) (seed : Nat := 42) : List (String × Nat) :=
  (runReport {} (mkStdGen seed) c).counts.mergeSort fun a b => decide (a.2 ≥ b.2)

/-!
예를 들어 `Tree`의 크기 `size`를 다음과 같이 잰다고 하자.
-/

def size : Tree α → Nat
  | .leaf => 0
  | .node _ l r => 1 + size l + size r

/-!
생성 중인 트리의 크기를 수집하기만 하는 성질 `treeProp`을 작성할 수 있다.
-/

def treeProp (g : Nat → G Nat → G (Tree Nat)) (n : Nat) : Checker :=
  forAll (g n (choose 0 n)) fun t => collect (size t) true

#eval histogram (treeProp genTreeSized 5)
-- ==> [("0", 4938), ("1", 1238), ("2", 670), ("6", 474), ("5", 432), ("3", 402), ("7", 332), ("4", 321), ("8", 317),
--       ("9", 234), ("10", 177), ("11", 133), ("12", 108), ("13", 80), ("14", 52), ("15", 26), ("16", 24), ("18", 16),
--       ("17", 14), ("19", 5), ("20", 3), ("23", 2), ("21", 1), ("22", 1)]

/-!
각 쌍은 크기와 그 크기가 나온 테스트의 수를 나타낸다. 테스트는 모두 10,000회다. 테스트 트리의 61.8%가 `leaf`이거나 두
서브트리가 모두 비어 있는 `node`다. 각각 4,938회와 1,238회이며, 큰 트리는 드물다.

이 결과를 `genTreeSized'`와 비교해 보자.
-/

#eval histogram (treeProp genTreeSized' 5)
-- ==> [("0", 1668), ("12", 659), ("11", 569), ("10", 561), ("9", 540), ("8", 535), ("14", 521), ("13", 497), ("15", 474),
--       ("7", 447), ("6", 446), ("16", 436), ("17", 396), ("1", 358), ("18", 331), ("5", 310), ("19", 260), ("4", 190),
--       ("20", 182), ("2", 170), ("21", 129), ("3", 126), ("22", 85), ("23", 52), ("24", 39), ("25", 12), ("26", 7)]

/-!
아주 작은 예가 훨씬 적어졌다. 흥미로운 성질을 더 효율적으로 검사할 수 있을 듯하다. 그래도 빈 트리가 아직 많이 나온다.
어떻게 줄일 수 있을까?

#### 연습문제: 별 2개, 표준 (genTreeSized'')

빈 트리를 더 적게 만드는 생성기 `genTreeSized''`를 작성하고 `#eval histogram (treeProp genTreeSized'' 5)`로 결과를 확인해
보자.
-/

def genTreeSized'' (n : Nat) (g : G α) : G (Tree α) := by sorry

/-!
생성기는 평범한 함수이므로 검사기를 만들지 않고도 자료를 모을 수 있다. 다음 함수는 트리를 `samples`개 만들어 크기의
리스트를 돌려준다. 이 리스트는 원하는 대로 더 가공할 수 있다.
-/

def treeSizes (g : Nat → G Nat → G (Tree Nat)) (n samples : Nat) (seed : StdGen) : List Nat :=
  ((vectorOf samples (g n (choose 0 n))).run n seed).map size

#eval treeSizes genTreeSized' 5 20 (mkStdGen 42)
-- ==> [3, 16, 11, 0, 10, 22, 1, 16, 12, 11, 0, 7, 3, 10, 11, 9, 17, 12, 10, 11]

/-!
## 사전조건 다루기

속성 기반 테스트에서는 특정 사전조건에서만 성립하는 성질을 자주 만난다. 이런 성질은 타입 정보만으로 입력을 만드는 기본
방식으로 검사하면 비효율적일 수 있다. 입력 영역에서 사전조건을 만족하는 값이 드물수록 이 문제가 커진다.

정렬된 리스트에 자연수를 삽입하는 함수를 생각해 보자.
-/

def sorted : List Nat → Bool
  | [] | [_] => true
  | x :: y :: ys => decide (x ≤ y) && sorted (y :: ys)

def insert (x : Nat) : List Nat → List Nat
  | [] => [x]
  | y :: ys => if x ≤ y then x :: y :: ys else y :: insert x ys

/-!
`insert`는 함의를 `implication`으로 표현한 조건부 성질로 검사할 수 있다.
-/

#check (implication : Bool → Checker → Checker)

/-!
`implication` 함수는 사전조건인 불리언과 결론을 나타내는 `Checker`를 받는다. 불리언이 참이면 `Checker`를 실행하고, 거짓이면
이번 테스트를 폐기한다. 폐기한 테스트는 성공도 실패도 아니다.
-/

def insertSpec (x : Nat) (xs : List Nat) :=
  implication (sorted xs) (Checkable.checker (sorted (insert x xs)))

def testInsertSpec : Checker :=
  forAll (choose 0 10) fun x => forAll (listOf (choose 0 10)) (insertSpec x)

#checkQC testInsertSpec using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 10000 4941, counts := [] }

/-!
이 성질을 검사할 때 `#checkQC`는 수 `x`와 리스트 `xs`를 무작위로 만든다. 생성한 `xs`가 정렬되어 있으면 결론을 검사하고,
정렬되어 있지 않으면 입력을 버리고 다시 시도한다.

이렇게 하면 테스트를 많이 버릴 수 있다. 이 예에서는 10,000회 성공하는 동안 4,941회, 전체의 3분의 1가량을 버렸으니 CPU 시간을 상당히 낭비했다.

그런데 낭비보다 더 큰 문제가 있다. `collect`로 생성된 리스트의 길이 분포를 살펴보자.
-/

def insertSpec' (x : Nat) (l : List Nat) : Checker := collect l.length (insertSpec x l)

def testInsertSpec' : Checker :=
  forAll (choose 0 10) fun x => forAll (listOf (choose 0 10)) (insertSpec' x)

#eval histogram testInsertSpec'
-- ==> [("0", 5092), ("1", 3259), ("(Discarded) 3", 1265), ("2", 1216), ("(Discarded) 4", 1104), ("(Discarded) 2", 1040),
--       ("(Discarded) 5", 785), ("(Discarded) 6", 507), ("3", 350), ("(Discarded) 7", 240), ("4", 70), ("5", 9), ("6", 4)]

/-!
폐기한 테스트의 레이블에는 접두사가 붙어 따로 집계된다. 실제 검사에 쓰인 입력은 대부분 길이가 2 이하다. 긴 리스트는 거의
언제나 폐기된다.

앞선 통계에서 무작위 리스트의 2/3가량이 이미 정렬되어 있다는 점이 의아했다면, 이제 그 이유를 알 수 있다.

사전조건이 있는 성질을 검사할 때는 조건을 만족하면서도 고르게 분포하는 입력을 만드는 생성기를 직접 작성하는 경우가 많다.

예를 들어 `low`와 `high` 사이의 원소로 이루어진 정렬된 리스트를 다음과 같이 생성할 수 있다.
-/

def genSortedList (low high : Nat) : Nat → G (List Nat)
  | 0 => pure []
  | n+1 => if high < low then pure [] else
    frequency (pure []) [(1, pure []), (n+1, do
      let x ← choose low high
      let xs ← genSortedList x high n
      pure (x :: xs))]

/-!
앞에서처럼 크기 매개변수로 생성할 리스트의 길이를 제한한다. 마지막 인자가 크기다.

크기가 0이면 빈 리스트만 돌려준다. 빈 리스트는 항상 정렬되어 있다. 크기가 0이 아니면 `high`가 `low`보다 작은지 먼저
확인한다. 그렇다면 역시 빈 리스트를 돌려주고, 그렇지 않다면 cons 셀을 생성할 수도 있다. 첫 원소는 `low`와 `high` 사이에서
뽑고, 꼬리는 첫 원소를 새 하한으로 삼아 재귀적으로 만든다.
-/

#sampleQC genSortedList 0 10 10 using 42
-- ==> [[0, 5, 5, 6, 10], [6, 9, 9, 10, 10, 10, 10, 10], [9, 10, 10, 10, 10, 10, 10, 10], [4, 5, 6, 7, 9, 9, 9, 9], [],
--       [10, 10, 10, 10, 10, 10], [10, 10, 10, 10, 10, 10, 10, 10, 10, 10], [9], [2, 6, 10, 10, 10, 10, 10], [0, 6, 8, 9, 10],
--       [6, 7, 9, 9, 10]]

/-!
마지막으로 `forAll`을 사용해 새 생성기로 검사할 성질을 정의한다. 생성한 리스트는 언제나 정렬되어 있으므로 사전조건이
필요 없다.
-/

def insertSpecSorted (x : Nat) : Checker :=
  forAll (genSortedList 0 10 10) fun xs => collect xs.length (sorted (insert x xs))

#checkQC insertSpecSorted using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 10000 0,
--       counts := [("8", 858),
--                  ("10", 936),
--                  ("5", 913),
--                  ("1", 925),
--                  ("3", 906),
--                  ("0", 900),
--                  ("9", 860),
--                  ("4", 894),
--                  ("2", 948),
--                  ("6", 895),
--                  ("7", 965)] }

/-!
이제 길이 분포가 훨씬 고르고 버린 테스트도 없다.

반례도 축소하고 싶다면 주의해야 한다. 기본 리스트 축소기는 사전조건을 전혀 모르므로 정렬된 리스트를 정렬되지 않은
리스트로 바꿀 수 있다.
-/

#eval Shrink.shrink [3, 4]
-- ==> [[4], [0, 4], [1, 4], [3], [3, 0], [3, 2]]

/-!
`[3, 0]`처럼 정렬되지 않은 후보는 `insert`에 오류가 없어도 결론을 거짓으로 만들 수 있다. `insertSpec'`을 다시 사용해
성질에 사전조건을 남겨 두면 된다. `forAllShrink`는 결과가 실패인 후보로만 옮겨 간다. 사전조건을 어긴 후보의 결과는
폐기이므로 무시된다.
-/

def insertSpecShrink (x : Nat) : Checker :=
  forAllShrink (genSortedList 0 10 10) Shrink.shrink (insertSpec' x)

#checkQC insertSpecShrink using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 10000 0,
--       counts := [("8", 858),
--                  ("10", 936),
--                  ("5", 913),
--                  ("1", 925),
--                  ("3", 906),
--                  ("0", 900),
--                  ("9", 860),
--                  ("4", 894),
--                  ("2", 948),
--                  ("6", 895),
--                  ("7", 965)] }

/-!
이제 만족해도 될까?

#### 연습문제: 별 5개, 표준, 선택 (uniform_sorted)

0에서 5 사이의 숫자로 정렬된 리스트를 생성할 때, 리스트에 각 숫자가 얼마나 자주 등장하는지 `collect`로 조사해 보자.
숫자별 빈도는 균등한가?

균등하지 않다면 원인을 찾고, 길이 분포의 균등성은 유지하면서 숫자가 더 고르게 등장하는 생성기를 작성해 보자.
-/

def uniformSorted (low high size : Nat) : G (List Nat) := by sorry

/-!
### 또 다른 사전조건: 이진 탐색 트리

마지막으로 이진 탐색 트리를 살펴보자.

`isBST` 술어는 모든 원소가 `lo`보다 크고 `hi`보다 작은 이진 탐색 트리를 판별한다.
-/

def isBST (lo hi : Nat) : Tree Nat → Bool
  | .leaf => true
  | .node x l r => decide (lo < x ∧ x < hi) && isBST lo x l && isBST x hi r

/-!
다음은 이진 탐색 트리의 삽입 함수다. 잘못된 곳이 있을까?
-/

def insertBST (x : Nat) : Tree Nat → Tree Nat
  | .leaf => .node x .leaf .leaf
  | .node y l r =>
    if x < y then .node y (insertBST x l) r else .node y l (insertBST x r)

/-!
`lo`와 `hi` 범위 안의 원소를 이진 탐색 트리에 삽입하면 그 결과도 이진 탐색 트리여야 한다.
-/

def insertBSTSpec (lo hi x : Nat) (t : Tree Nat) :=
  implication (decide (lo < x ∧ x < hi) && isBST lo hi t)
    (Checkable.checker (isBST lo hi (insertBST x t)))

#checkQC insertBSTSpec using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed
--                   15
--                   2035
--                   ["0", "2", "1", "Node (1) (Leaf) (Leaf)"],
--       counts := [] }

/-!
반례의 네 부분은 차례로 `lo`, `hi`, `x`, `t`다. 반례를 보면 `node`에 이미 저장된 값과 같은 원소를 삽입할 때 문제가
생긴다. 이진 탐색 트리에 그 원소가 이미 있다면 트리를 그대로 두어야 한다.

그런데 검사에 들이는 노력 중 너무 많은 부분이 헛수고다. 일부는 쉽게 줄일 수 있다. 네 입력을 모두 따로 고르는 대신 범위를
고정하고 그 사이에서 `x`를 뽑으면 된다.
-/

def checkInsertBST (n : Nat) : Checker :=
  forAll (choose 1 (n+1)) fun x =>
    forAll (genTreeSized' n (choose 0 (n+2))) (insertBSTSpec 0 (n+2) x)

#checkQC checkInsertBST 3 using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed
--                   46
--                   123
--                   ["1", "Node (2) (Node (1) (Leaf) (Leaf)) (Leaf)"],
--       counts := [] }

/-!
하지만 트리는 여전히 사전조건 `isBST`를 고려하지 않고 생성된다. 오류를 고치고
-/

def insertBST' (x : Nat) : Tree Nat → Tree Nat
  | .leaf => .node x .leaf .leaf
  | .node y l r =>
    if x < y then .node y (insertBST' x l) r
    else if y < x then .node y l (insertBST' x r)
    else .node y l r

def insertBSTSpec' (lo hi x : Nat) (t : Tree Nat) :=
  implication (decide (lo < x ∧ x < hi) && isBST lo hi t)
    (Checkable.checker (isBST lo hi (insertBST' x t)))

/-!
다시 검사해 보면
-/

#checkQC insertBSTSpec' using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.gaveUp 234 20001, counts := [] }

/-!
`#checkQC`가 도중에 포기했음을 알 수 있다. 기본으로 허용된 폐기 횟수인 20,000회(`Args`의 `maxDiscard` 필드)를 넘겼고, 그동안
성공한 테스트는 234회뿐이다. 테스트의 98% 이상을 버린 셈이다.

#### 연습문제: 별 4개, 표준 (gen_bst)

이진 탐색 트리를 직접 만드는 생성기를 작성해, 입력을 하나도 폐기하지 않고 10,000회 검사해 보자.
-/

def genBST (lo hi size : Nat) : G (Tree Nat) := by sorry

end SoftwareFoundation.QC.QC
