import SoftwareFoundation.«01_LF».ch09_ProofObjects

/-!
# 귀납 원리
-/

namespace LF.IndPrinciples

/-!
`inductive`로 새 자료형을 선언할 때마다 Lean은 해당 타입의 귀납 원리를 자동으로 생성한다. 귀납적으로 정의한 타입이 `T`라면 그 귀납
원리의 이름은 `T.rec`이고, 이를 `T`의 재귀자(recursor)라고 한다. 다른 정리와 똑같이 사용할 수 있다.

## 기초

자연수의 귀납 원리는 다음과 같다.
-/

#check (@Nat.rec : ∀ {P : Nat → Prop},
  P 0 →
  (∀ n : Nat, P n → P (n + 1)) →
  ∀ n : Nat, P n)

/-!
말로 풀면 이렇다. `P`가 자연수의 성질이라고 하자. 즉 모든 `n`에서 `P n`은 `Prop`이다. 모든 `n`에서 `P n`이 성립함을 보이려면 다음 두
가지를 보이면 된다.

  - `0`에서 `P`가 성립한다.
  - 임의의 `n`에 대해, `n`에서 `P`가 성립하면 `n + 1`에서도 `P`가 성립한다.

타입을 미리 적어 주지 않고 물어보면 더 일반적인 형태가 나온다.
-/

#check @Nat.rec
-- ==> @Nat.rec : {motive : Nat → Sort u_1} →
--       motive Nat.zero → ((n : Nat) → motive n → motive n.succ) → (t : Nat) → motive t

/-!
Lean에서는 성질 `P`를 모티브(motive)라고 부른다. 모티브의 결과 타입은 `Prop`이 아니라 명제와 데이터 타입을 모두 아우르는 `Sort u`다.
모든 `n`에서 `P n`을 증명하는 바로 그 원리로 각 `n`마다 값을 계산할 수도 있다는 뜻이다. `∀ n, ...` 대신 `(n : Nat) → ...` 같은 화살표가
나오는 까닭도 여기에 있다. 이 장에서는 결과가 명제인 모티브만 쓴다.

`induction` 전술의 핵심은 이런 원리를 적용하는 것이다. 이를 확인하기 위해 `induction` 대신 `apply Nat.rec`를 직접 써서 몇 가지 증명을 해
보자. 다음은 `0`에 어떤 수를 곱해도 `0`이라는 사실을 이 방식으로 증명한 예다.
-/

example : ∀ n : Nat, 0 * n = 0 := by
  apply Nat.rec
  · -- ⊢ 0 * Nat.zero = 0
    rfl
  · -- ⊢ ∀ (n : Nat), 0 * n = 0 → 0 * n.succ = 0
    intro n' ih
    rw [Nat.mul_succ, ih]

/-!
`induction`을 쓴 증명과 기본 구조는 같지만 몇 가지 작은 차이가 있다.

첫째, 귀납 단계인 `succ`의 경우 `induction`이 자동으로 처리하던 작업을 `intro`로 직접 수행해야 한다. 또 목표에 생성자 `Nat.zero`와
`n.succ`가 그대로 나온다. `induction`은 이를 `0`과 `n + 1`로 보여 준다.

둘째, `Nat.rec`를 적용하기 전에 `n`을 문맥에 도입하지 않는다. `Nat.rec`의 결론에는 양화사가 있으며, `apply`를 쓰려면 양화사까지 포함해
그 결론과 목표의 형태가 맞아야 한다. `n`이 이미 문맥에 있으면 Lean은 모티브를 잘못 추측해 `0 * n = Nat.zero`처럼 말이 되지 않는 목표를
만든다. 반면 `induction`은 문맥에 있는 변수에 사용한다.

셋째, `apply`에는 사용할 귀납 원리의 이름을 직접 지정해야 한다. `induction`은 그 이름을 알아낸다.

`n`이 이미 문맥에 있다면 `revert`로 목표에 되돌려 놓을 수 있다.
-/

theorem mul_0_r' (n : Nat) : n * 0 = 0 := by
  revert n
  apply Nat.rec
  · rfl
  · intro n' ih
    exact ih

/-!
사실 모든 `n`에서 `n * 0`은 계산만으로 `0`이 되므로 이 정리에 귀납법이 꼭 필요하지는 않다. `n' * 0 = 0`의 증명인 `ih`를
`n'.succ * 0 = 0`의 증명으로 받아들이는 것도 같은 이유에서다.

그래서 실제 증명에서는 `Nat.rec` 같은 귀납 원리를 직접 적용하는 것보다 `induction`이 편리하다. 다만 이런 정리 작업을 걷어내고 보면 결국
`Nat.rec`를 적용하고 있다는 점을 기억하자.

#### 연습문제: 별 2개, 표준 (plus_one_r')

`induction` 전술을 사용하지 않고 증명을 완성한다. Lean에서는 `n + 1`이 `Nat.succ n`으로 계산되므로 `rfl`만으로도 증명된다. 연습 삼아
`Nat.rec`를 사용해 본다.
-/

theorem plus_one_r' (n : Nat) : n + 1 = Nat.succ n := by sorry

/-!
Lean은 `inductive`로 정의한 모든 자료형에 귀납 원리를 생성한다. 재귀적이지 않은 자료형도 마찬가지다. 물론 이런 자료형의 성질을 증명하기
위해 귀납법이 필요한 것은 아니다. 그래도 귀납 원리에는 의미가 있다. 그 타입의 모든 값에서 어떤 성질이 성립함을 보이는 방법을 주기
때문이다.

Lean은 `T.rec`에서 몇 가지 변형도 만들어 낸다. `T.casesOn`은 귀납 가설을 뺀 것으로 `cases`가 사용한다. `T.recOn`은 인수의 순서가 다르다.
`T.below`와 `T.brecOn`은 구조적으로 재귀하는 함수를 번역하는 데 쓰인다.

이렇게 생성되는 원리에는 공통된 틀이 있다. 생성자 `c₁`부터 `cₙ`까지를 갖는 타입 `T`를 정의하면 Lean은 다음 형태의 원리를 생성한다.

```
T.rec : ∀ {motive : T → Prop},
          ... case for c₁ ... →
          ... case for c₂ ... → ...
          ... case for cₙ ... →
          ∀ t : T, motive t
```

각 경우의 구체적인 형태는 해당 생성자의 인자에 달려 있다.

일반 규칙을 적기 전에 예를 조금 더 살펴보자. 먼저 어느 생성자도 인자를 받지 않는 경우다.
-/

inductive Time where | day | night

#check (@Time.rec : ∀ {P : Time → Prop},
  P .day →
  P .night →
  ∀ t : Time, P t)

/-!
#### 연습문제: 별 1개, 표준, 선택 (rgb)

Lean이 다음 자료형에 대해 생성할 귀납 원리를 적어 본다. 종이나 주석에 먼저 답을 적은 다음 Lean이 출력한 내용과 비교한다.
-/

inductive RGB where | red | green | blue
#check RGB.rec

/-!
이번에는 생성자 중 하나가 인자를 받는 예다.
-/

inductive NatList where | nil | cons (x : Nat) (xs : NatList)

#check (@NatList.rec : ∀ {P : NatList → Prop},
  P .nil →
  (∀ (x : Nat) (xs : NatList), P xs → P (.cons x xs)) →
  ∀ l : NatList, P l)

/-!
일반적으로 귀납 타입 `T`의 귀납 원리는 다음과 같이 만들어진다.

  - 각 생성자 `c`는 귀납 원리의 경우 하나를 만든다.
  - `c`가 인자를 받지 않으면 해당 경우는 다음과 같다.

      “`c`에서 `P`가 성립한다.”

  - `c`가 인자 `(x₁ : a₁) ... (xₙ : aₙ)`을 받는다면 해당 경우는 다음과 같다.

      “모든 `(x₁ : a₁) ... (xₙ : aₙ)`에 대해, 타입이 `T`인 각 인자에서 `P`가 성립하면 `c x₁ ... xₙ`에서도 `P`가 성립한다.”

`P`에 관한 가정들은 항상 생성자의 인자가 모두 나온 다음에, 해당 인자의 순서대로 놓인다. 예를 들어 `NatList`를 조금 다르게 정의했다고
하자.
-/

inductive SnocList where | nil | snoc (xs : SnocList) (x : Nat)

/-!
이제 `snoc`에 대한 귀납 단계의 형태가 앞서 `cons`에서 본 것과 조금 다르다. `xs`와 `x`의 순서는 바뀌었지만 가정 `P xs`는 여전히 두 인자
뒤에 온다.
-/

#check (@SnocList.rec : ∀ {P : SnocList → Prop},
  P .nil →
  (∀ (xs : SnocList) (x : Nat), P xs → P (.snoc xs x)) →
  ∀ l : SnocList, P l)

/-!
#### 연습문제: 별 2개, 표준 (booltree_ind)

다음은 잎과 가지마다 불리언 값을 담는 트리의 타입이다.
-/

inductive BoolTree where
  | empty
  | leaf (b : Bool)
  | branch (b : Bool) (l r : BoolTree)

/-!
`BoolTree`의 귀납 원리는 무엇일까? Lean에 물어볼 수 있지만, 이번에는 먼저 종이에 직접 써 보자. 그런 다음 아래의 `booltree_ind_type`
정의를 보면 세 부분이 비어 있다. 지금부터 그 정의까지 사이에 등장하는 정의들이 바로 그 세 부분이다. 종이에 적은 답에 따라 각 정의를
채운다. 성질을 가리킬 수 있도록 `_`는 `P` 같은 이름으로 바꾼다.
-/

abbrev booltree_property_type := BoolTree → Prop

def base_case (_ : booltree_property_type) : Prop := by sorry

def leaf_case (_ : booltree_property_type) : Prop := by sorry

def branch_case (_ : booltree_property_type) : Prop := by sorry

def booltree_ind_type : Prop := ∀ P, base_case P → leaf_case P → branch_case P → ∀ t, P t

/-!
다음 정리를 증명해 답을 확인한다. 정의가 올바르면 `exact @BoolTree.rec` 한 줄로 증명이 끝난다. 자동으로 생성된 귀납 원리
`BoolTree.rec`의 타입과 방금 정의한 타입이 같기 때문이다. `BoolTree.rec`에서 모티브가 암시적 인수이므로 `@`를 붙여야 한다.
-/

theorem booltree_ind_type_correct : booltree_ind_type := by sorry

/-!
#### 연습문제: 별 2개, 표준 (toy_ind)

연습용 타입의 귀납 원리가 다음과 같다고 하자.

```
∀ {P : Toy → Prop},
  (∀ b : Bool, P (.con1 b)) →
  (∀ (n : Nat) (t : Toy), P t → P (.con2 n t)) →
  ∀ t : Toy, P t
```

Lean이 위와 같은 귀납 원리를 생성하도록 `Toy`의 `inductive` 정의를 작성한다. 아래 선언에 생성자를 추가하면 된다.
-/

inductive Toy : Type
-- 여기에 작성한다.

/-!
다음 정리를 증명해 정의가 올바름을 보인다. `exists`로 `f`와 `g`에 각각 직접 정의한 생성자를 대입한 다음 `exact @Toy.rec`로 바로 끝낼 수
있어야 한다. 앞선 연습문제와 마찬가지로, 자동으로 생성된 귀납 원리 `Toy.rec`의 타입이 목표와 같기 때문이다.
-/

theorem Toy_correct : ∃ (f : Bool → Toy) (g : Nat → Toy → Toy),
    ∀ P : Toy → Prop, (∀ b, P (f b)) → (∀ n t, P t → P (g n t)) → ∀ t, P t := by sorry

/-!
## 다형성

다형 자료형은 어떨까?

다음은 다형 리스트의 귀납적 정의다.

```
inductive List (α : Type u) where
  | nil : List α
  | cons (head : α) (tail : List α) : List α
```

이 정의는 `NatList`와 매우 비슷하다. 핵심적인 차이는 정의 전체가 타입 `α`를 매개변수로 받는다는 점이다. 다시 말해 `α`마다 하나의 귀납
타입 `List α`가 생기는 타입족을 정의하고 있다. 선언 본문에서 `List`가 나타나는 곳마다 항상 매개변수 `α`에 적용된다는 점을 확인하자.

귀납 원리 역시 `α`를 매개변수로 받는다.
-/

#check (@List.rec : ∀ {α : Type} {P : List α → Prop},
  P [] →
  (∀ (x : α) (l : List α), P l → P (x :: l)) →
  ∀ l : List α, P l)

/-!
귀납 원리 전체가 `α`를 매개변수로 받는다. 따라서 `@List.rec`는 타입 `α`에 적용하면 `List α`에 맞는 귀납 원리를 돌려주는 다형 함수로 볼 수
있다.
-/

#check (@List.rec Nat : ∀ {P : List Nat → Prop},
  P [] → (∀ x l, P l → P (x :: l)) → ∀ l, P l)

/-!
#### 연습문제: 별 1개, 표준, 선택 (tree)

다음 자료형에 대해 Lean이 생성할 귀납 원리를 써 보고, Lean이 출력하는 것과 비교한다.
-/

inductive Tree (α : Type) where
  | leaf (x : α)
  | node (l r : Tree α)
#check Tree.rec

/-!
#### 연습문제: 별 1개, 표준, 선택 (mytype)

다음 귀납 원리를 생성하는 귀납적 정의를 찾는다.

```
@MyType.rec : ∀ {α : Type} {P : MyType α → Prop},
  (∀ x : α, P (.constr1 x)) →
  (∀ n : Nat, P (.constr2 n)) →
  (∀ (m : MyType α) (n : Nat), P m → P (.constr3 m n)) →
  ∀ m : MyType α, P m
```
-/

inductive MyType (α : Type) : Type
  -- 여기에 생성자를 작성한다.

/-!
#### 연습문제: 별 1개, 표준, 선택 (foo)

다음 귀납 원리를 생성하는 귀납적 정의를 찾는다.

```
@Foo₂.rec : ∀ {α β : Type} {P : Foo₂ α β → Prop},
  (∀ x : α, P (.bar x)) →
  (∀ y : β, P (.baz y)) →
  (∀ f₁ : Nat → Foo₂ α β, (∀ n : Nat, P (f₁ n)) → P (.quux f₁)) →
  ∀ f₂ : Foo₂ α β, P f₂
```
-/

inductive Foo₂ (α β : Type) : Type
  -- 여기에 생성자를 작성한다.

/-!
#### 연습문제: 별 1개, 표준, 선택 (foo')

다음 귀납적 정의를 살펴보자.
-/

inductive Foo (α : Type) where
  | c1 (l : List α) (f : Foo α)
  | c2

/-!
Lean은 `Foo`에 어떤 귀납 원리를 생성할까? 빈칸을 채운 뒤 `#check @Foo.rec`로 확인한다.

```
@Foo.rec : ∀ {α : Type} {P : Foo α → Prop},
  (∀ (l : List α) (f : Foo α),
      _______________________ →
      _______________________   ) →
  ___________________________________________ →
  ∀ f : Foo α, ________________________
```
-/

/-!
## 귀납 가설

여기서 말하는 ‘귀납 가설’은 어디에 나타날까?

자연수의 귀납 원리는 다음과 같다.

```
∀ {P : Nat → Prop},
  P 0 →
  (∀ n : Nat, P n → P (n + 1)) →
  ∀ n : Nat, P n
```

이 원리는 모든 명제 `P`에 대해 성립한다. 더 정확히 말하면, 자연수 `n`을 인덱스로 갖는 모든 명제족 `P`에 대한 일반적인 명제다. 원리를
사용할 때마다 우리는 `Nat → Prop` 타입의 구체적인 식을 `P`로 선택한다.

그 식에 이름을 붙이면 귀납 증명의 구조가 더 분명해진다. 예를 들어 `mul_0_r'`을 “`∀ n, n * 0 = 0`”이라고 쓰는 대신 “`∀ n, P_m0r n`”이라고
쓸 수 있다. 이때 `P_m0r`은 다음처럼 정의한다.
-/

def P_m0r (n : Nat) : Prop := n * 0 = 0

/-!
같은 정의를 다음처럼 써도 된다.
-/

def P_m0r' : Nat → Prop := fun n => n * 0 = 0

/-!
이제 증명에서 `P_m0r`이 어디에 나타나는지 더 쉽게 볼 수 있다.
-/

theorem mul_0_r'' (n : Nat) : P_m0r n := by
  induction n with
  | zero => rfl
  | succ n' ih =>
    -- 여기서 증명 상태를 확인하자.
    -- ih : P_m0r n'
    -- ⊢ P_m0r (n' + 1)
    unfold P_m0r at ih
    unfold P_m0r
    exact ih

/-!
보통은 이런 식에 따로 이름을 붙이지 않는다. 하지만 한두 예에서 명시적으로 이름을 붙여 보면 귀납 가설의 정확한 내용을 알 수 있다.
`induction`이나 `apply Nat.rec`를 이용해 `∀ n, P_m0r n`을 `n`에 대한 귀납법으로 증명해 보자. 첫 번째 하위 목표는 `P_m0r 0`, 곧 “`P`가
0에서 성립한다”이다. 두 번째 하위 목표는 `∀ n', P_m0r n' → P_m0r (n' + 1)`, 곧 “`n'`에서 `P`가 성립하면 `n' + 1`에서도 성립한다”이다.
간단히 말해 `succ`가 `P`를 보존한다는 뜻이다. 이 함의의 전제인 “`n'`에서 `P`가 성립한다”가 바로 귀납 가설이다. `n' + 1`에서 `P`가 성립함을
증명할 때 이 가정을 사용할 수 있다.

## `induction` 전술 더 살펴보기

`induction` 전술은 앞서 설명한 것보다 더 많은 준비 작업을 알아서 해 준다.

자연수의 귀납 원리를 말로 풀어 보자.

  - `P n`이 자연수 `n`에 관한 명제이고 모든 자연수 `n`에서 `P`가 성립함을 보이고 싶다면 다음과 같이 추론한다.
      - `P 0`이 성립함을 보인다.
      - `P n'`이 성립하면 `P (n' + 1)`도 성립함을 보인다.
      - 그러면 모든 `n`에서 `P n`이 성립한다.

따라서 `n`을 문맥에 둔 채 `induction n`을 쓰면, 먼저 특정한 수 `n` 하나를 고려하도록 한 뒤, 귀납법으로 모든 수에 관한 사실을 증명하도록
Lean에 지시하는 셈이다.

이때 Lean은 내부적으로 귀납 대상 변수를 다시 일반화한다. 덧셈의 결합 법칙을 증명하는 예를 보자.
-/

theorem add_assoc' (n m p : Nat) : n + (m + p) = (n + m) + p := by
  -- 변수 세 개가 처음부터 모두 문맥에 있다. “임의의 `n`, `m`, `p`를 택하자”라는 뜻이다.
  --
  -- 이제 `induction`으로 모든 `n`에 대해 `P n`, 곧 `n + (m + p) = (n + m) + p`를 증명한다.
  -- 따라서 현재 문맥의 특정한 `n`에 대해서도 같은 명제가 성립한다.
  induction n with
  | zero => rw [Nat.zero_add, Nat.zero_add]
  | succ n' ih => rw [Nat.succ_add, ih, Nat.succ_add, Nat.succ_add]

/-!
문맥의 다른 가정에 `n`이 나오면 `induction n`은 그 가정까지 함께 일반화한다. 아래에서는 `h`도 귀납법으로 증명하는 명제의 일부가 되어 귀납
가설의 전제로 나타난다.
-/

example (n m : Nat) (h : n = m) : n + 0 = m := by
  induction n with
  | zero => exact h
  | succ n' ih =>
    -- ih : n' = m → n' + 0 = m
    -- h : n' + 1 = m
    exact h

/-!
하지만 `n`이 아닌 다른 변수는 고정된 채로 남는다. 귀납법으로 증명하는 명제가 `∀ m`으로 시작하게 하려면 `m`을 목표 안에 묶어 두어야 한다.
예를 들어 `induction n` 앞에서 `revert m`을 쓴다.
-/

theorem add_comm' (n m : Nat) : n + m = m + n := by
  revert m
  induction n with
  | zero =>
    intro m
    rw [Nat.zero_add, Nat.add_zero]
  | succ n' ih =>
    -- ih : ∀ (m : Nat), n' + m = m + n'
    intro m
    rw [Nat.succ_add, ih, Nat.add_succ]

/-!
`induction n`을 써도 `m`은 여전히 목표 안에 묶여 있다. 즉 귀납법으로 증명하는 명제는 `∀ m`으로 시작한다. `induction n generalizing m`을 써도
효과가 같고, 각 경우의 `intro m`까지 대신해 준다.

귀납 대상 변수는 문맥에 있어야 한다. 목표가 `∀ n m`으로 시작할 때 `induction m`을 쓰면 ``Unknown identifier `m` `` 오류가 난다. 먼저
`intro n m`을 써야 한다. 이번에는 `n` 대신 `m`에 귀납법을 적용해 보자. 여기서 `n`은 고정된다.
-/

theorem add_comm'' (n m : Nat) : n + m = m + n := by
  induction m with
  | zero => rw [Nat.add_zero, Nat.zero_add]
  | succ m' ih =>
    -- ih : n + m' = m' + n
    rw [Nat.succ_add, ← ih, Nat.add_succ]

/-!
#### 연습문제: 별 1개, 표준, 선택 (plus_explicit_prop)

`add_assoc'`와 `add_comm'`의 정리와 증명을 앞의 `mul_0_r''`와 같은 형식으로 다시 쓴다. 각 정리에서 귀납법으로 증명할 명제를 `def`로
명시하고, 그 정의를 이용해 정리를 서술하고 증명한다.
-/

def add_assoc_prop (m p n : Nat) : Prop := by sorry
theorem add_assoc_explicit (m p : Nat) : ∀ n, add_assoc_prop m p n := by sorry

def add_comm_prop (n : Nat) : Prop := by sorry
theorem add_comm_explicit : ∀ n, add_comm_prop n := by sorry

/-!
## 명제의 귀납 원리

명제를 귀납적으로 정의해도 Lean은 귀납 원리를 생성한다. `ProofObjects`에서 정의한 명제 `Ev`를 예로 들어
보자.
-/

abbrev Ev := LF.ProofObjects.Ev

#print LF.ProofObjects.Ev
-- ==> inductive LF.ProofObjects.Ev : Nat → Prop
--     number of parameters: 0
--     constructors:
--     LF.ProofObjects.Ev.zero : ProofObjects.Ev 0
--     LF.ProofObjects.Ev.step : ∀ {n : Nat}, ProofObjects.Ev n → ProofObjects.Ev (n + 2)

/-!
`Ev n`의 증거에 귀납법을 적용할 때 사용하는 원리는 다음과 같이 쓸 수 있다.
-/

example : ∀ P : Nat → Prop,
    P 0 →
    (∀ n : Nat, Ev n → P n → P (n + 2)) →
    ∀ n : Nat, Ev n → P n := by
  intro P h0 hs n h
  induction h with
  | zero => exact h0
  | step h' ih => exact hs _ h' ih

/-!
말로 풀면 이렇다. `P`가 자연수의 성질이라고 하자. `n`이 짝수일 때마다 `P n`이 성립함을 보이려면 다음 두 가지를 보이면 된다.

  - `0`에서 `P`가 성립한다.
  - 임의의 `n`에 대해, `n`이 짝수이고 `n`에서 `P`가 성립하면 `n + 2`에서도 `P`가 성립한다.

Lean이 생성하는 재귀자 `Ev.rec`는 이보다 조금 더 일반적이다. 모티브가 수 `n`뿐 아니라 `n`이 짝수라는 증거까지 받는다. 이 차이는 뒤에서
다시 다룬다. 증거를 무시하는 모티브를 고르면 위의 원리가 된다.

예상대로 `induction` 대신 `Ev.rec`를 직접 적용할 수 있다. 예를 들어 `IndProp` 장의 연습문제에서 본 다소 번거로운 짝수 판정 명제 `Ev'`가 더
간결한 귀납적 정의 `Ev`에서 따라 나옴을 이 원리로 보일 수 있다.
-/

inductive Ev' : Nat → Prop where
  | zero : Ev' 0
  | two : Ev' 2
  | sum : Ev' n → Ev' m → Ev' (n+m)

theorem ev_ev' {n : Nat} (h : Ev n) : Ev' n := by
  apply LF.ProofObjects.Ev.rec (motive := fun n _ => Ev' n) (t := h)
  · -- ⊢ Ev' 0
    exact Ev'.zero
  · -- ⊢ ∀ {n : Nat}, Ev n → Ev' n → Ev' (n + 2)
    intro m _ ih
    exact Ev'.sum ih Ev'.two

/-!
여기서는 `apply`가 목표만 보고 모티브를 알아낼 수 없어서 직접 적었다. 모티브를 고르는 일도 `induction`이 대신해 주는 작업이다.

`inductive` 정의를 어떤 형태로 쓰느냐에 따라 생성되는 귀납 원리도 달라질 수 있다.
-/

inductive Le1 : Nat → Nat → Prop where
  | refl (n : Nat) : Le1 n n
  | step : Le1 n m → Le1 n (m+1)

/-!
왼쪽 인자 `n`이 정의 전체에서 같다는 점을 이용하면 정의를 간결하게 만들 수 있다. 각 생성자에 따로 인자로 전달하는 대신 정의 전체의 공통
매개변수로 삼으면 된다.
-/

inductive Le2 (n : Nat) : Nat → Prop where
  | refl : Le2 n n
  | step : Le2 n m → Le2 n (m+1)

/-!
두 번째 정의는 덜 대칭적으로 보이지만 귀납 원리가 더 간단하다는 장점이 있다. 앞에서처럼 증거를 빼고 적으면 두 원리는 다음과 같다.

```
-- for `Le1`, if `n` is treated as an index / `Le1`에서 `n`을 인덱스로 다룰 때
∀ P : Nat → Nat → Prop,
  (∀ n : Nat, P n n) →
  (∀ n m : Nat, Le1 n m → P n m → P n (m + 1)) →
  ∀ n m : Nat, Le1 n m → P n m

-- for `Le2` / `Le2`의 경우
∀ (n : Nat) (P : Nat → Prop),
  P n →
  (∀ m : Nat, Le2 n m → P m → P (m + 1)) →
  ∀ m : Nat, Le2 n m → P m
```

실제로는 `Le1`의 첫 번째 인자가 바뀌지 않는다는 것을 Lean이 스스로 알아채고 매개변수로 승격한다. 그래서 두 정의 모두 더 간단한 원리를
얻는다.
-/

#check @Le1.rec
-- ==> @Le1.rec : ∀ {a : Nat} {motive : (a_1 : Nat) → Le1 a a_1 → Prop},
--       motive a ⋯ →
--         (∀ {m : Nat} (a_1 : Le1 a m), motive m a_1 → motive (m + 1) ⋯) →
--           ∀ {a_1 : Nat} (t : Le1 a a_1), motive a_1 t

#check @Le2.rec
-- ==> @Le2.rec : ∀ {n : Nat} {motive : (a : Nat) → Le2 n a → Prop},
--       motive n ⋯ →
--         (∀ {m : Nat} (a : Le2 n m), motive m a → motive (m + 1) ⋯) →
--           ∀ {a : Nat} (t : Le2 n a), motive a t

/-!
Lean은 증명 항을 `⋯`로 줄여 출력한다. 정의 앞에 `set_option inductive.autoPromoteIndices false in`을 붙이면 `Le1`의 인덱스가 두 개로 유지되고
모티브도 두 수를 모두 받는다.

## 명제에 대한 다른 형태의 귀납 원리 (선택)

앞에서 적은 `Ev`의 귀납 원리는 자연수 `n`만 매개변수로 받았다. Lean이 실제로 생성하는 원리는 `n`이 짝수라는 증거까지 매개변수로 받는다.
-/

#check (@LF.ProofObjects.Ev.rec : ∀ {P : (n : Nat) → Ev n → Prop},
  P 0 .zero →
  (∀ {m : Nat} (h : Ev m), P m h → P (m + 2) (.step h)) →
  ∀ {n : Nat} (h : Ev n), P n h)

/-!
그 이유를 살펴보자.

  - `Ev`의 인덱스는 수 `n`이다. `Ev`의 각 증명 객체 `h`는 특정한 수 `n`이 짝수라는 증거다. 명제 `P`가 `n`과 `h`를 모두 매개변수로 받으므로
    이 귀납 원리로 짝수인 수와 그 수가 짝수라는 증거 양쪽에 관한 명제를 증명할 수 있다.
  - 짝수라는 증거를 만드는 방법은 두 가지다. 즉 `Ev`에 생성자가 두 개 있으므로 귀납 원리를 적용하면 두 하위 목표가 생긴다.
      - `0`과 `Ev.zero`에 대해 `P`가 성립함을 증명한다.
      - `m`이 짝수이고 `h`가 그 증거라고 하자. `m`과 `h`에 대해 `P`가 성립하면 `m + 2`와 `Ev.step h`에 대해서도 성립함을 증명한다.
  - 두 하위 목표를 증명하면 귀납 원리에 따라 모든 짝수 `n`과 그 증거 `h`에 대해 `P`가 참이다.

이 원리는 보통 필요한 것보다 일반적이다. 짝수라는 증거 자체의 성질까지 언급할 수 있지만, 흔히 알고 싶은 것은 짝수인 수의 성질뿐이다. 게다가
Lean에서는 이 추가 인수가 실제로 힘을 더해 주지도 않는다. 증명 무관성에 따라 `Ev n`의 증거는 모두 같으므로 `P n h`가 어떤 `h`를 고르느냐에
따라 달라질 수 없다.
-/

example (P : (n : Nat) → Ev n → Prop) (n : Nat) (h₁ h₂ : Ev n) : P n h₁ → P n h₂ := fun p => p

/-!
이럴 때는 `P`가 `n`만 매개변수로 받고, 모든 짝수 `n`에 대해 `P`가 성립한다는 결론을 내는 귀납 원리로 생각하는 편이 더 편리하다.

```
∀ P : Nat → Prop,
  ... →
  ∀ n : Nat, Ev n → P n
```

목표에 증거가 나오지 않으면(거의 항상 그렇다) `induction` 전술은 증거를 무시하는 모티브를 고른다. 그래서 바로 이 간단한 원리의 하위 목표들이
생긴다.

## 형식적 귀납 증명과 비형식적 귀납 증명

질문. 명제 `P`의 형식적 증명과 같은 명제의 비형식적 증명 사이에는 어떤 관계가 있을까?

답. 비형식적 증명은 독자가 형식적 증명을 스스로 작성하는 데 필요한 내용을 모두 가르쳐 주어야 한다.

질문. 그렇다면 얼마나 자세히 써야 할까?

정답이 하나로 정해져 있지는 않다. 어느 정도까지 설명할지는 선택할 수 있다.

한쪽 극단에서는 형식적 증명을 거의 통째로 적어 줄 수 있다. ‘비형식적’ 증명이 형식적 증명을 말로 옮겨 쓴 것에 지나지 않는 셈이다. 독자가 그
증명을 재현할 수는 있겠지만, 그 과정에서 배우는 것은 많지 않을 수 있다.

반대쪽 극단에서는 “정리는 참이고, 충분히 생각하면 스스로 이유를 알아낼 수 있다”라고만 할 수도 있다. 이 역시 좋은 설명은 아니다. 증명을
쓰려면 대상에 관한 중요한 통찰이 하나 이상 필요한 경우가 많고, 대부분의 독자는 우리가 얻었던 통찰을 전부 다시 발견하기 전에 포기할 것이다.

적절한 설명은 그 중간에 있다. 증명을 발견하면서 힘들게 얻은 핵심 아이디어는 모두 전달하자. 일상적인 단계에는, 예를 들어 귀납 가설의 내용이나
각 경우에 보여야 할 것이 무엇인지 정도의 방향을 제시하면 독자가 세부 사항을 재구성하는 데 시간을 지나치게 쓰지 않는다. 다만 세부 사항에
핵심이 묻히지는 않아야 한다.

이 장에서는 형식적 귀납 증명이 내부적으로 어떻게 작동하는지 상당 부분 살펴봤다. 이제 비형식적 귀납 증명도 잠시 이야기해 보자.

수학에서 실제로 주고받는 증명을 보면 장황할 정도로 꼼꼼한 글도 있고 전보처럼 짧은 글도 있다. 이상적인 지점은 중간이지만, 아직 형식에 익숙하지
않을 때는 자세하게 쓰는 편이 좋다. 처음에는 비교해 볼 명확한 기준도 도움이 된다. 그래서 두 가지 틀을 제시한다. 하나는 `Type`에 속하는 데이터에
대한 귀납 증명이고, 다른 하나는 `Prop`에 속하는 귀납적 명제의 증거에 대한 귀납 증명이다.

### 귀납적으로 정의한 타입에 대한 귀납법

_Template_:

틀:

  - 정리: ⟨귀납적으로 정의한 타입 `S`에 대해 “모든 `n : S`에서 `P(n)`” 형태로 전칭 양화한 명제.⟩

    증명: `n`에 대한 귀납법을 사용한다.

    ⟨`S`의 생성자 `c`마다 경우를 하나씩 다룬다.⟩

      - `n = c a₁ ... aₖ`라고 하자. ⟨타입이 `S`인 `a`가 있다면 각 `a`에 대한 귀납 가설을 여기에 적는다.⟩ 보여야 할 것은
        ⟨`P(c a₁ ... aₖ)`를 다시 적는다⟩이다.

        ⟨`P(n)`을 증명해 이 경우를 마친다.⟩

      - ⟨나머지 경우도 같은 방식으로 진행한다.⟩ ∎

다음 예에서 `l[n]?`는 `0`부터 세어 `l`의 `n`번째 원소를 찾는 식이다. 리스트가 그보다 짧으면 결과는 `none`이다.

_Example_:

예:

  - 정리: 모든 타입 `α`, 리스트 `l : List α`, 수 `n`에 대해 `l.length = n`이면 `l[n]? = none`이다.

    증명: `l`에 대한 귀납법을 사용한다.

      - `l = []`라고 하자. 모든 수 `n`에 대해 `[].length = n`이면 `[][n]? = none`임을 보여야 한다.

        이는 `l[n]?`의 정의에서 바로 따른다.

      - 어떤 `x`, `l'`에 대해 `l = x :: l'`라고 하자. 귀납 가설에 따르면 임의의 수 `n'`에 대해 `l'.length = n'`이면 `l'[n']? = none`이다. 모든
        `n`에 대해 `(x :: l').length = n`이면 `(x :: l')[n]? = none`임을 보여야 한다.

        `l.length = n`인 수 `n`을 택하자. 다음 등식이 성립하므로

        `l.length = (x :: l').length = l'.length + 1`

        다음을 보이면 충분하다.

        `l'[l'.length]? = none`

        이는 귀납 가설의 `n'`에 `l'.length`를 대입하면 바로 따른다. ∎

같은 정리의 형식적 증명과 비교해 보자.
-/

example (α : Type) (l : List α) : ∀ n, l.length = n → l[n]? = none := by
  induction l with
  | nil =>
    intro n _
    rfl
  | cons x l' ih =>
    intro n h
    rw [← h]
    exact ih l'.length rfl

/-!
### 귀납적으로 정의한 명제에 대한 귀납법

귀납적으로 정의한 증명 객체를 흔히 ‘유도 트리’라고 부르므로, 이 증명 방법을 유도에 대한 귀납법이라고도 한다.

_Template_:

틀:

  - 정리: ⟨귀납적으로 정의한 명제 `Q`가 들어간 “`Q → P`” 형태의 명제. 더 일반적으로는 “모든 `x`, `y`, `z`에 대해 `Q x y z → P x y z`”.⟩

    증명: `Q`의 유도에 대한 귀납법을 사용한다. ⟨더 일반적으로는 “`x`, `y`, `z`가 주어졌다고 하자. `Q x y z`의 유도에 대한 귀납법으로 `Q x y z`가
    `P x y z`를 함의함을 보인다.”⟩

    ⟨`Q`의 생성자 `c`마다 경우를 하나씩 다룬다.⟩

      - `Q`를 유도할 때 마지막으로 사용한 규칙이 `c`라고 하자. ⟨각 `a`의 타입과 생성자 정의에서 따라오는 등식을 적는다. 타입이 `Q`인 `a`가 있으면
        그 귀납 가설도 적는다.⟩ 보여야 할 것은 ⟨`P`를 다시 적는다⟩이다.

        ⟨`P`를 증명해 이 경우를 마친다.⟩

      - ⟨나머지 경우도 같은 방식으로 진행한다.⟩ ∎

_Example_:

예:

  - 정리: `≤` 관계에는 추이성이 있다. 즉 모든 수 `n`, `m`, `o`에 대해 `n ≤ m`이고 `m ≤ o`이면 `n ≤ o`다.

    증명: `m ≤ o`의 유도에 대한 귀납법을 사용한다.

      - `m ≤ o`를 보일 때 사용한 마지막 규칙이 `Nat.le.refl`이라고 하자. 그러면 `m = o`이고, 보여야 할 것은 `n ≤ m`이다. 이는 가정으로 주어져
        있다.

      - `m ≤ o`를 보일 때 사용한 마지막 규칙이 `Nat.le.step`이라고 하자. 그러면 어떤 `o'`에 대해 `o = o' + 1`이고 `m ≤ o'`이다. `n ≤ o' + 1`임을
        보여야 한다. 귀납 가설에 의해 `n ≤ o'`이다.

        따라서 `Nat.le.step`에 의해 `n ≤ o' + 1`이다. ∎
-/

example (n m o : Nat) (h : n ≤ m) (k : m ≤ o) : n ≤ o := by
  induction k with
  | refl => exact h
  | step _ ih => exact Nat.le.step ih

/-!
## 귀납법의 명시적 증명 객체

평소에는 전술로 증명하는 편이 훨씬 편하지만, 증명 항을 직접 작성하는 능력이 유용할 때도 있다. 특히 Lean에서 통상적인 방식과 조금 다른 작업을
하고 싶을 때 그렇다.

`Nat`의 귀납적 선언에서 Lean이 자동으로 생성하는 자연수의 귀납 원리를 다시 떠올려 보자.
-/

#print Nat.rec
-- ==> recursor Nat.rec.{u} {motive : Nat → Sort u} (zero : motive Nat.zero)
--       (succ : (n : Nat) → motive n → motive n.succ) (t : Nat) : motive t
--     number of parameters: 0
--     number of motives: 1 (position 1)
--     number of minor premises: 2 (positions 2–3)
--     number of indices: 0
--     major premise position: 4
--     rules:
--       Nat.rec zero succ Nat.zero
--         ==> zero
--       Nat.rec zero succ n.succ
--         ==> succ n (Nat.rec zero succ n)

/-!
`Nat.rec`에는 정리와 달리 들여다볼 증명 항이 없다. 커널이 귀납적 선언에서 재귀자의 타입과 출력 끝에 나열된 계산 규칙을 직접 이끌어 내고, 둘 다
Lean 논리의 일부로 받아들인다. 그렇다고 이 규칙들이 신비로운 것은 아니다. 프로그램으로 읽으면 주어진 `n`에 대해 `motive n`의 증명을 어떻게
만드는지 말해 줄 뿐이다. 같은 프로그램을 평범한 재귀 함수로 직접 쓸 수 있다.
-/

set_option linter.defProp false

def build_proof (P : Nat → Prop) (z : P 0) (s : ∀ n, P n → P (n+1)) : ∀ n, P n
  | 0 => z
  | n+1 => s n (build_proof P z s n)

abbrev nat_ind_tidy := build_proof

/-!
`build_proof`는 이렇게 읽을 수 있다. 0에서 `P`가 성립한다는 증거 `z`와 `∀ n, P n → P (n + 1)`의 증거 `s`가 있다고 하자. 재귀 함수
`build_proof`는 임의의 자연수를 패턴 매칭해 그 수에서 `P`가 성립함을 증명한다.

  - 수가 `0`이면 `build_proof`는 `z`를 반환해 `P 0`이 성립함을 보인다.
  - 수가 `n + 1`이면 `build_proof`는 `n`에 대해 자신을 재귀 호출해 `P n`의 증거를 얻는다. 그런 다음 그 증거에 `s`를 적용해 `P (n + 1)`이 성립함을
    보인다.

즉 재귀 함수 `build_proof`는 인수를 패턴 매칭하고 0에 이를 때까지 재귀 호출한 다음, 돌아오면서 증명을 쌓아 올린다.

여기에는 해롭지 않은 순환이 하나 있다. 커널은 재귀 함수를 모르므로 Lean은 `build_proof`를 다시 `Nat.rec`로 이루어진 항으로 번역한다. Lean에서는
재귀자가 기본 개념이고, 재귀는 재귀자를 이용해 설명된다.

`induction`의 변형인 `induction ... using ...`을 쓰면 자동 생성된 귀납 원리 대신 직접 작성한 귀납 원리를 지정할 수 있다. 각 경우의 이름은 해당
인수의 이름을 따르므로 여기서는 `z`와 `s`다.
-/

theorem mul_0_r''' (n : Nat) : n * 0 = 0 := by
  induction n using nat_ind_tidy with
  | z => rfl
  | s n' ih => exact ih

/-!
이 방식을 응용하면 표준적이지 않은 귀납 원리도 증명할 수 있다. 예를 들어 술어 `Ev`와 `n`을 `2`로 나눈 나머지를 계산하는 `n % 2` 사이의 관계를
나타내는 다음 보조정리를 증명하고 싶다고 하자.

```
theorem even_ev : ∀ n : Nat, n % 2 = 0 → Ev n
```

`n`에 대한 보통의 귀납법으로 시도하면 `n + 2`의 경우에 막힌다. `succ`의 경우를 `cases`로 한 번 더 나누고 `apply Ev.step`을 쓰면 다음 상태에서 더
나아갈 수 없다.

```
ih : (n + 1) % 2 = 0 → Ev (n + 1)
h : (n + 1 + 1) % 2 = 0
⊢ Ev n
```
-/

#check_failure (show ∀ n : Nat, n % 2 = 0 → Ev n from by
  intro n
  induction n with
  | zero => exact fun _ => .zero
  | succ n ih =>
    cases n with
    | zero => intro h; omega
    | succ n =>
      intro h
      apply LF.ProofObjects.Ev.step
      exact ih h)     -- `ih`는 `n`이 아니라 `n + 1`에 관한 것이다

/-!
귀납 가설은 `n + 1`에 대해서만 알려 주므로 쓸모가 없다. 우회하는 방법은 여러 가지다. 예를 들어 다음처럼 명제를 바꾸면 보통의 귀납법으로 `n`에
대해 증명할 수 있다. 직접 해 보자.

```
∀ n : Nat, (n % 2 = 0 → Ev n) ∧ ((n + 1) % 2 = 0 → Ev (n + 1))
```

하지만 두 칸씩 진행하는 귀납 원리를 정의하고 증명하면 훨씬 깔끔한 증명을 얻는다.
-/

def nat_ind2 (P : Nat → Prop) (z : P 0) (one : P 1) (step : ∀ n, P n → P (n+2)) : ∀ n, P n
  | 0 => z
  | 1 => one
  | n+2 => step n (nat_ind2 P z one step n)

/-!
요령을 익히면 이런 귀납 원리의 증명 항을 직접 작성하는 것은 어렵지 않다. 오히려 전술로 보조정리처럼 증명하려는 편이 덜 직관적이다.

`induction ... using`을 쓰면 이렇게 정의한 귀납 원리를 편리하게 사용할 수 있다.
-/

theorem even_ev : ∀ n : Nat, n % 2 = 0 → Ev n := by
  intro n h
  induction n using nat_ind2 with
  | z => exact .zero
  | one => contradiction
  | step n' ih =>
    -- ih : n' % 2 = 0 → Ev n'
    -- h : (n' + 2) % 2 = 0
    -- ⊢ Ev (n' + 2)
    exact .step (ih (by omega))

/-!
#### 연습문제: 별 4개, 표준 (t_tree)

노드의 자식들과 값을 튜플로 묶어 생성자 하나에 전달하도록 이진 트리를 다음과 같이 정의하면 어떨까?
-/

inductive TTree (α : Type) where
  | leaf
  | branch (children : TTree α × α × TTree α)

/-!
`TTree α`가 다른 귀납 타입 `×` 안에 들어 있으므로 이런 타입을 중첩된(nested) 귀납 타입이라고 한다. 아쉽게도 자동으로 생성되는 귀납 원리는 쓰기
불편하다. 모티브가 세 개나 된다. 하나는 트리에 대한 것이고, 나머지 둘은 `branch`에 들어 있는 순서쌍에 대한 것이다.
-/

#check TTree.rec
-- ==> LF.IndPrinciples.TTree.rec.{u} {α : Type} {motive_1 : TTree α → Sort u}
--       {motive_2 : TTree α × α × TTree α → Sort u} {motive_3 : α × TTree α → Sort u}
--       (leaf : motive_1 TTree.leaf)
--       (branch : (children : TTree α × α × TTree α) → motive_2 children → motive_1 (TTree.branch children))
--       (mk : (fst : TTree α) → (snd : α × TTree α) → motive_1 fst → motive_3 snd → motive_2 (fst, snd)) :
--       ((fst : α) → (snd : TTree α) → motive_1 snd → motive_3 (fst, snd)) → (t : TTree α) → motive_1 t

/-!
`induction` 전술은 이런 타입을 다루지 못한다. 그러면 `reflect`를 두 번 적용하면 원래 트리로 돌아온다는 성질처럼 귀납법이 필요한 사실을 증명할 때
문제가 생긴다.
-/

def reflect : TTree α → TTree α
  | .leaf => .leaf
  | .branch (l, v, r) => .branch (reflect r, v, reflect l)

/-!
`reflect (reflect t) = t`의 증명을 `induction t`로 시작하면 Lean은 다음과 같이 답한다.

```
The `induction` tactic does not support the type `LF.IndPrinciples.TTree` because it is a nested inductive type

Hint: Consider using the `cases` tactic instead
```

이 조언대로 `cases`를 쓰면 `l`과 `r`에 대한 귀납 가설이 없어 증명이 막힌다. `reflect`를 펼치고 나면 목표는 다음과 같다.

```
⊢ TTree.branch (reflect (reflect l), v, reflect (reflect r)) = TTree.branch (l, v, r)
```
-/

#check_failure (show ∀ t : TTree Nat, reflect (reflect t) = t from by
  intro t
  cases t with
  | leaf => rfl
  | branch children =>
    rcases children with ⟨_, _, _⟩
    rfl)

/-!
따라서 필요한 귀납 원리를 직접 정의한 다음 그것으로 증명을 마쳐야 한다.

먼저 사용할 귀납 원리의 타입을 정의한다. 답은 여러 가지일 수 있다. 정의 안에 `match`를 사용할 수도 있다는 점을 떠올린다.
-/

def better_t_tree_ind_type : Prop := by sorry

/-!
다음으로 그 타입을 갖는 항을 작성해 귀납 원리를 정의한다. 위에서 본 `Nat`의 예를 참고한다. 인수들이 `better_t_tree_ind_type` 안에 숨어 있으므로
`:=` 뒤에서 `fun`으로 받는다. 그러면 재귀 호출은 `better_t_tree_ind` 뒤에 같은 인수들과 서브트리를 적어 쓸 수 있다.
-/

def better_t_tree_ind : better_t_tree_ind_type := by sorry

/-!
마지막으로 정리를 증명한다. `induction ... using`에서 “Expected resulting type of eliminator to be an application of one of its parameters (the
motive)” 같은 오류가 나더라도 당황할 필요는 없다. `induction`은 전달하는 정리의 형태에 까다롭다. 파일 첫머리에서 보았듯 `apply`를 대신 써도 된다.
이때는 Lean이 모티브를 올바로 찾도록 먼저 `revert t`를 쓴다.
-/

theorem reflect_involution (t : TTree α) : reflect (reflect t) = t := by sorry

end LF.IndPrinciples
