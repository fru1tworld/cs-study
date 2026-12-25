import Std

/-!
# 간단한 명령형 프로그램

이 장에서는 Lean을 다른 대상을 연구하는 도구로 본격적으로 사용해 본다. 사례로 다룰 Imp는 C나 Java처럼 널리
쓰이는 언어에서 작은 핵심 부분만 취한 간단한 명령형 프로그래밍 언어다.

다음은 익숙한 수학 함수를 Imp로 작성한 예다.

```
Z := X;
Y := 1;
while Z ≠ 0 do
  Y := Y * Z;
  Z := Z - 1
end
```

여기서는 Imp의 구문과 의미론을 정의한다. 이후 _Software Foundations_ 2권 _Programming Language
Foundations_에서는 프로그램 동치 이론을 전개하고, 명령형 프로그램을 추론하는 데 널리 쓰이는 호어 논리를
소개한다.
-/

namespace LF.Imp

/-!
## 산술식과 불리언 식

Imp를 세 부분으로 나누어 소개한다. 먼저 산술식과 불리언 식으로 이루어진 핵심 언어를 정의하고, 여기에 변수를
추가한다. 마지막으로 대입, 조건문, 순차 실행, 루프를 포함하는 명령 언어를 정의한다.

### 구문

다음 두 정의는 산술식과 불리언 식의 추상 구문을 명시한다. 나중에 변수를 추가하면서 같은 이름 `AExp`와 `BExp`로
더 풍부한 타입을 정의할 것이므로, 여기서는 이름공간 `Closed` 안에 넣어 둔다.
-/

namespace Closed

inductive AExp where
  | num (n : Nat)
  | plus (l r : AExp)
  | minus (l r : AExp)
  | mult (l r : AExp)
  deriving Repr, DecidableEq

inductive BExp where
  | tru | fls
  | eq (l r : AExp)
  | ne (l r : AExp)
  | le (l r : AExp)
  | gt (l r : AExp)
  | not (b : BExp)
  | and (l r : BExp)
  deriving Repr, DecidableEq

/-!
이 장에서는 프로그래머가 실제로 쓰는 구체 구문을 추상 구문 트리로 옮기는 과정을 대부분 생략한다. 예를 들어
문자열 `"1 + 2 * 3"`을 다음 AST로 옮기는 과정이다.

```
.plus (.num 1) (.mult (.num 2) (.num 3))
```

선택 장인 `ImpParser`에서는 이 변환을 수행하는 간단한 어휘 분석기와 파서를 만든다. 이 장을 이해하려고 그 내용을
알아야 하는 것은 아니지만, 컴파일러 강의 등에서 이런 기법을 배운 적이 없다면 가볍게 읽어 봐도 좋다.

비교를 위해 같은 추상 구문을 전통적인 BNF(Backus-Naur Form) 문법으로 정의해 보자.

```
a := nat
    | a + a
    | a - a
    | a * a

b := true
    | false
    | a = a
    | a ≠ a
    | a ≤ a
    | a > a
    | ¬ b
    | b && b
```

위의 Lean 버전과 비교하면 다음과 같다.

  - BNF는 좀 더 비형식적이다. 예를 들어 덧셈을 중위 연산자 `+`로 쓴다는 식으로 표현식의 겉모양을 어느 정도 알려
    주지만, `+`, `-`, `*`의 상대적 우선순위나 하위 식을 괄호로 묶는 방법 같은 어휘 분석과 파싱의 다른 측면은
    명시하지 않는다. 이 설명을 컴파일러 구현 등에 쓸 형식적 정의로 바꾸려면 사람이 판단해 빠진 정보를 보태야
    한다.

    Lean 버전은 이런 정보를 일관되게 생략하고 추상 구문에만 집중한다.

  - 반대로 BNF는 간결하고 읽기 쉽다. 세부 사항을 정확히 규정하는 것보다 개념을 전달하는 일이 중요한 칠판
    토론에서는 이런 유연성이 장점이다.

    실제로 BNF와 비슷한 표기법은 수십 가지나 되며, 사람들은 어떤 변형을 쓰는지 굳이 밝히지 않고도 자유롭게
    오간다. 대략적인 생각만 공유하면 되는 상황에서는 그럴 필요가 없기 때문이다.

사람끼리 뜻을 주고받을 때는 비형식 표기를, 구현하고 증명할 때는 형식 표기를 쓸 수 있도록 둘 다 익혀 두면 좋다.

### 평가

산술식을 평가하면 수가 나온다.
-/

def aeval : AExp → Nat
  | .num n => n
  | .plus a b => aeval a + aeval b
  | .minus a b => aeval a - aeval b
  | .mult a b => aeval a * aeval b

example : aeval (.plus (.num 2) (.num 2)) = 4 := rfl

/-!
마찬가지로 불리언 식을 평가하면 불리언 값이 나온다. 결과가 명제가 아니라 `Bool`이므로 수를 비교할 때는 불리언을
반환하는 `==`와 `!=`를 쓰고, 명제인 `≤`와 `>`는 `decide`로 불리언으로 바꾼다.
-/

def beval : BExp → Bool
  | .tru => true
  | .fls => false
  | .eq a b => aeval a == aeval b
  | .ne a b => aeval a != aeval b
  | .le a b => decide (aeval a ≤ aeval b)
  | .gt a b => decide (aeval a > aeval b)
  | .not b => !(beval b)
  | .and b c => beval b && beval c

/-!
### 최적화

지금까지 정의한 것은 많지 않지만 벌써 활용할 곳이 있다. 산술식을 받아 조금 단순화하는 함수를 정의해 보자. 이
함수는 `0 + e`, 즉 `.plus (.num 0) e`가 나타날 때마다 이를 `e`로 바꾼다. `AExp`를 정의할 때 `DecidableEq`를
derive했으므로 조건 `a = .num 0`을 판정할 수 있다.
-/

def optimize0plus : AExp → AExp
  | .num n => .num n
  | .plus a b =>
    if a = .num 0 then optimize0plus b else .plus (optimize0plus a) (optimize0plus b)
  | .minus a b => .minus (optimize0plus a) (optimize0plus b)
  | .mult a b => .mult (optimize0plus a) (optimize0plus b)

/-!
몇 가지 예제로 최적화를 시험하고 출력이 적절해 보이는지 확인하면 함수가 의도대로 동작한다는 확신을 조금 얻을 수
있다.
-/

example : optimize0plus (.plus (.num 2) (.plus (.num 0) (.plus (.num 0) (.num 1)))) =
    .plus (.num 2) (.num 1) := rfl

/-!
하지만 최적화된 식을 평가하면 항상 원래 식과 같은 결과가 나온다고 확신하려면 이를 증명해야 한다.
-/

theorem optimize0plus_sound (a : AExp) : aeval (optimize0plus a) = aeval a := by
  induction a with
  | num => rfl
  | minus a b ha hb => rw [optimize0plus, aeval, aeval, ha, hb]
  | mult a b ha hb => rw [optimize0plus, aeval, aeval, ha, hb]
  | plus a b ha hb =>
    by_cases hz : a = .num 0
    · -- 최적화가 적용되는 경우
      subst a
      simp [optimize0plus, aeval, hb]
    · -- 그 밖의 경우
      simp [optimize0plus, hz, aeval, ha, hb]

/-!
## Lean의 자동화

방금 증명은 같은 과정이 조금 거슬릴 정도로 반복된다. `minus`와 `mult`의 경우는 토씨 하나 다르지 않다. 산술식
언어나 건전성을 증명할 최적화가 지금보다 훨씬 복잡했다면 반복은 실제 문제가 되었을 것이다.

지금까지는 대체로 Lean의 전술 몇 개만 써서 증명을 직접 작성했고, 증명의 일부를 자동으로 구성하는 기능은 별로
사용하지 않았다. 이 절에서는 그런 기능 몇 가지를 소개하고 이후 여러 장에서 더 살펴본다. Lean의 자동화는 강력해서
익히는 데도 노력이 들지만, 반복적인 세부 작업에 매달리지 않고 더 복잡한 정의와 흥미로운 성질을 다룰 수 있게 해
준다.

### 전술 조합자

다른 전술을 인자로 받는 전술을 전술 조합자(tactical)라고 부른다. 말하자면 ‘고차 전술’이다.

#### `try` 조합자

`t`가 전술이라면 `try t`는 `t`와 거의 같다. 단, `t`가 실패하면 `try t`는 아무것도 바꾸지 않고 성공한다.
-/

theorem silly1 (p : Prop) (hp : p) : p := by
  try rfl    -- `rfl`만 사용했다면 실패했을 것이다.
  exact hp   -- 다른 방식으로 마저 끝낼 수 있다.

theorem silly2 (a : AExp) : aeval a = aeval a := by
  try rfl    -- 여기서는 `rfl`을 실행한 것과 같다.

/-!
모든 단계를 직접 작성하는 이런 증명에는 `try`를 쓸 이유가 거의 없다. 하지만 다음에 볼 `<;>` 조합자와 함께
사용하면 자동화에 매우 유용하다.

#### `<;>` 조합자

`<;>` 조합자는 두 전술을 인자로 받는다. `t <;> t'`는 먼저 `t`를 실행한 뒤 `t`가 만든 각 하위 목표에 `t'`를
실행한다.

예를 들어 다음의 간단한 보조정리를 보자.
-/

theorem foo (n : Nat) : decide (0 ≤ n) = true := by
  cases n
  -- 하위 목표 두 개가 남고, 둘 다 같은 방식으로 해결한다.
  · rfl   -- zero
  · rfl   -- succ

/-!
`<;>` 조합자를 사용하면 증명을 다음과 같이 줄일 수 있다. 경우를 나눈 뒤 그 결과로 생긴 각 하위 목표에 `rfl`을
적용한다.
-/

theorem foo' (n : Nat) : decide (0 ≤ n) = true := by cases n <;> rfl

/-!
`<;>`를 그냥 세미콜론과 혼동하지 않도록 주의하자. `t; t'`는 두 줄에 쓸 `t`와 `t'`를 한 줄에 쓴 것일 뿐이라서
`t'`는 남은 목표 중 첫 번째에서 한 번만 실행된다. 여기서 `cases n; rfl`이라고 쓰면 `succ`의 경우가 그대로 남아
"unsolved goals" 오류가 난다.

`try`와 `<;>`를 함께 쓰면 조금 전 최적화 증명에서 거슬렸던 반복을 없앨 수 있다.
-/

theorem optimize0plus_sound' (a : AExp) : aeval (optimize0plus a) = aeval a := by
  induction a <;>
    -- 대부분의 경우는 귀납 가설에서 바로 따른다.
    try (rw [optimize0plus, aeval, aeval]; simp only [*]; done)
  -- 다만 남은 `num`과 `plus`의 경우는 다르다.
  case num => rfl
  case plus a b ha hb =>
    -- 따로 볼 것은 최적화가 적용되는 `a = .num 0`인 경우다.
    by_cases hz : a = .num 0 <;> simp_all [optimize0plus, aeval]

/-!
몇 가지 짚어 둘 점이 있다. 전술 `done`은 목표가 남아 있으면 실패하므로 `try (...; done)`은 하위 목표를 완전히
해결하거나 원래 모습 그대로 남겨 둔다. `simp only [*]`의 `*`는 문맥에 있는 모든 가설을 뜻한다. `with` 없이
`induction a`만 쓰면 귀납 가설을 가리킬 이름이 없으므로 이렇게 써야 한다. `case plus a b ha hb => ...`는 태그가
`plus`인 목표를 골라 그 경우에 도입된 것들에 이름을 붙인다.

Lean에 익숙한 사람들은 `induction` 같은 전술 뒤에 ‘`... <;> try ...`’ 패턴을 자주 사용해 비슷한 여러 경우를
한꺼번에 처리한다. 비형식적 증명에서도 비슷한 방법을 쓴다. 다음은 위 형식적 증명과 구조가 일치하는 최적화 정리의
비형식적 증명이다.

정리: 모든 산술식 `a`에 대해 `aeval (optimize0plus a) = aeval a`가 성립한다.

증명: `a`에 대한 귀납법을 사용한다. 대부분의 경우는 귀납 가설에서 바로 따른다. 남은 경우는 다음과 같다.

  - 어떤 `n`에 대해 `a = .num n`이라고 하자. 보일 것은 다음과 같다.

        aeval (optimize0plus (.num n)) = aeval (.num n).

    이는 `optimize0plus`의 정의에서 곧바로 따른다.

  - 어떤 `a₁`과 `a₂`에 대해 `a = .plus a₁ a₂`라고 하자. 보일 것은 다음과 같다.

    `a₁`이 `.num 0`인지 살펴보자. 아니라면 `optimize0plus`는 하위 식에 자신을 재귀적으로 호출하고 형태가 같은 새
    식을 만든다. 이때 결과는 귀납 가설에서 바로 따른다.

    따로 볼 것은 `a₁ = .num 0`인 경우다. 그러면 다음이 성립한다.

    또 `aeval (.plus (.num 0) a₂) = 0 + aeval a₂ = aeval a₂`이므로 `a₂`에 대한 귀납 가설이 정확히 필요한
    등식이다. ∎

이 증명은 더 개선할 수 있다. 첫 번째 경우(`a = .num n`)는 귀납 가설에서 바로 따른다고 생략한 경우들보다도
자명한데, 오히려 전부 적었다. 이를 빼고 처음에 ‘대부분은 정의에서 즉시 성립하거나 귀납 가설에서 바로 따른다.
따로 볼 것은 `plus`뿐이다’라고 쓰면 더 명료하다. 형식적 증명도 다음과 같이 개선할 수 있다. 패턴 `| _ => ...`는
따로 적지 않은 모든 경우를 한꺼번에 처리한다.
-/

theorem optimize0plus_sound'' (a : AExp) : aeval (optimize0plus a) = aeval a := by
  induction a with
  | plus a b ha hb =>
    -- 따로 볼 경우
    by_cases hz : a = .num 0 <;> simp_all [optimize0plus, aeval]
  | _ =>
    -- 정의에서 즉시 성립하거나 귀납 가설에서 바로 따른다.
    simp_all [optimize0plus, aeval]

/-!
#### 하위 목표마다 다른 전술 쓰기

`t <;> t'`는 모든 하위 목표에 똑같은 `t'`를 적용한다. 하위 목표마다 다르게 처리해야 할 때는 다음과 같은 방법이
있다.

  - `first | t₁ | t₂ | ... | tₙ`은 전술을 차례로 시도해 처음으로 성공한 것을 택한다. 따라서
    `t <;> first | t₁ | t₂`라고 쓰면 하위 목표마다 자신에게 통하는 전술을 고르게 된다.
  - `all_goals t`는 남은 모든 목표에 `t`를 실행하고, 하나라도 실패하면 실패한다. `any_goals t`도 모든 목표에
    `t`를 실행하지만 그중 하나에서만 성공하면 된다.
  - `case tag => ...`는 주어진 태그의 목표를, `· ...`는 남은 목표 중 첫 번째를 다룬다.
-/

example (p q : Prop) (hp : p) (hq : q) : p ∧ q := by
  constructor <;> first | exact hp | exact hq

example (p q : Prop) (hp : p) (hq : q) : p ∧ q := by
  constructor
  case right => exact hq
  case left => exact hp

/-!
#### `repeat` 조합자

`repeat`는 전술 하나를 받아 그 전술이 실패할 때까지 반복해 적용한다.

다음은 `repeat`를 사용해 긴 리스트에 `10`이 들어 있음을 증명하는 예다. 생성자 `List.Mem.head`는 리스트의 첫
원소가 그 리스트에 속한다는 것이고, `List.Mem.tail`은 꼬리에 속한 원소가 전체 리스트에도 속한다는 것이다.
-/

theorem in10 : 10 ∈ ([1,2,3,4,5,6,7,8,9,10] : List Nat) := by
  repeat first | exact List.Mem.head _ | apply List.Mem.tail

/-!
`t`가 실패한다고 해서 `repeat t`가 실패하지는 않는다. 처음부터 `t`를 목표에 적용할 수 없으면 목표를 전혀 바꾸지
않고 성공한다. 즉, 반복 횟수가 0이다.
-/

theorem in10' : 10 ∈ ([1,2,3,4,5,6,7,8,9,10] : List Nat) := by
  repeat exact List.Mem.head _    -- 0번 반복한다.
  repeat first | exact List.Mem.head _ | apply List.Mem.tail

/-!
`repeat t`가 `t`를 적용하는 횟수에는 상한이 없다. `t`가 항상 성공하면 `repeat t`는 영원히 반복된다.
`repeat skip`처럼 `t`가 아무런 진전을 만들지 못해도 마찬가지다.
-/

theorem repeatLoop (m n : Nat) : m+n = n+m := by
  -- 다음 줄의 주석을 해제해 무한 루프를 확인해 보자. 얼마쯤 지나면 Lean이 위와 같은 시간 초과 오류를 내고 멈춘다.
  -- repeat rewrite [Nat.add_comm]
  exact Nat.add_comm m n

/-!
잠깐, 방금 Lean에서 무한 루프를 작성한 걸까?

어떤 의미에서는 그렇다.

증명에 쓸 수 있는 함수의 평가는 반드시 종료하지만 전술 실행에는 그런 보장이 없다. (실제로는 주어진 ‘heartbeat’
한도를 다 쓴 전술을 Lean이 중단시킨다.) 그래도 Lean의 논리적 일관성에는 영향을 주지 않는다. `repeat`를 비롯한
전술은 Lean이 증명을 구성하도록 안내할 뿐이고, 완성된 증명은 커널이 따로 검사한다. 그 과정이 발산해 종료하지
않으면 증명을 전혀 얻지 못했을 뿐, 잘못된 증명을 얻은 것은 아니다.

#### 연습문제: 별 3개, 표준 (optimize0plusB_sound)

`optimize0plus` 변환은 `AExp`의 값을 바꾸지 않으므로 `BExp`에 나타나는 모든 `AExp`에 적용해도 `BExp`의 값은
그대로여야 한다. `BExp`에 이 변환을 적용하는 함수를 작성하고 건전성을 증명한다. 방금 배운 조합자로 가능한 한
짧고 명료하게 증명한다.
-/

def optimize0plusB (b : BExp) : BExp := by sorry

example : optimize0plusB (.not (.gt (.plus (.num 0) (.num 4)) (.num 8))) =
    .not (.gt (.num 4) (.num 8)) := by sorry

example : optimize0plusB (.and (.le (.plus (.num 0) (.num 4)) (.num 5)) .tru) =
    .and (.le (.num 4) (.num 5)) .tru := by sorry

theorem optimize0plusB_sound (b : BExp) : beval (optimize0plusB b) = beval b := by sorry

/-!
#### 연습문제: 별 4개, 표준, 선택 (optimize)

설계 연습문제: `optimize0plus`는 산술식과 불리언 식에 적용할 수 있는 많은 최적화 중 하나다. 더 정교한 최적화
함수를 작성하고 정확성을 증명한다. 간단한 최적화 하나와 그 증명부터 추가한 뒤 차츰 확장해 가면 수월할 것이다.
-/

def optimizeA (a : AExp) : AExp := by sorry
def optimizeB (b : BExp) : BExp := by sorry
theorem optimizeA_correct (a : AExp) : aeval (optimizeA a) = aeval a := by sorry
theorem optimizeB_correct (b : BExp) : beval (optimizeB b) = beval b := by sorry

/-!
### 새 전술 정의하기

Lean에는 새 전술을 ‘프로그래밍’하는 기능도 있다.

아래의 `macro` 명령을 이용하면 여러 전술을 하나의 명령으로 묶는 ‘단축 전술’을 손쉽게 정의할 수 있다. 새 전술을
쓰면 그 자리에서 우변의 전술들로 펼쳐진다.

나중을 위해 덧붙이면 Lean에는 전술을 정의하는 더 일반적인 방법도 있다. `syntax`와 `macro_rules` 명령을 함께 쓰면
전술의 구체 구문과 전개 방법을 따로 정할 수 있고, 구문 하나에 전개 방법을 여러 개 줄 수도 있다. Lean은 가장
나중에 정의한 것부터 하나가 성공할 때까지 시도한다. `elab` 명령을 쓰면 `TacticM` 모나드의 평범한 Lean
프로그램으로 전술을 정의할 수 있다. 이런 전술은 목표와 문맥을 살펴보고 Lean의 내부 구조를 직접 조작한다. 온라인
책 “Metaprogramming in Lean 4”를 참고하면 좋은데, 이 과정에서 필요한 것보다 심화된 내용이다. 여기서 전술을 만들
때는 이런 기능이 필요하지 않다. 다만 `syntax`와 `macro_rules`는 뒤에서 Imp 프로그램에 읽기 쉬운 표기를 붙일 때
쓴다.

다음은 `invert`라는 전술을 정의하는 예다.
-/

local macro "invert " h:ident : tactic =>
  `(tactic| (cases $h:ident <;> try contradiction))

/-!
`invert`는 가설 `h`를 인자로 받아 `cases h <;> try contradiction`을 실행하는 새 전술이다. `cases h`는 증거나
생성자를 역전 분석하고, 그 과정에서 얻은 등식으로 다시 쓴 뒤, 필요 없어진 가설 `h`까지 제거한다. 그다음
`try contradiction`이 문맥에 모순이 생긴 경우들을 처리한다.
-/

theorem invert_example1 {a b c : Nat} (h : [a,b] = [a,c]) : b = c := by
  invert h
  rfl

example (p q : Prop) (h : p ∨ q) (hn : ¬ p) : q := by
  invert h
  assumption

/-!
### `omega` 전술

`omega`는 Omega test라는 알고리즘을 바탕으로 정수와 자연수의 선형 산술을 다루는 절차를 구현한다.

다음 요소로 이루어진 전칭 한정식이 목표라고 하자.

  - 수 상수, 덧셈(`+`와 `Nat.succ`), 뺄셈(`-`), 상수와의 곱셈, 그리고 상수로 나눈 몫과 나머지. 곱셈을 이렇게
    제한하기 때문에 프레스버거 산술이다.
  - 동등·부등 관계(`=`, `≠`)와 순서 관계(`<`, `≤`, `>`, `≥`)
  - 논리 연결자 `∧`, `∨`, `¬`, `→`, `↔`

이런 목표가 참이면 `omega`를 호출해 대체로 해결할 수 있다. 자연수의 뺄셈에서 `a ≤ b`이면 `a - b`가 `0`이라는
점도 알고 있다.
-/

example (m n o p : Nat) (h : m+n ≤ n+o ∧ o+3 = p+3) : m ≤ p := by omega
example (m n : Nat) : m+n = n+m := by omega
example (m n p : Nat) : m+(n+p) = m+n+p := by omega

/-!
`omega`가 실패하면 반례가 있다면 만족해야 할 제약을 출력한다. 가설이 빠졌거나 목표가 거짓이라는 사실을 여기서
알아챌 때가 많지만, 실패했다고 해서 목표가 거짓임이 증명된 것은 아니다. 변수끼리의 곱은 선형 산술을 벗어나므로
`omega`는 이를 정체를 모르는 수 하나로 취급한다. 그래서 `a * b = b * a`를 증명하지 못한다. `a * b`와 `b * a`가
서로 무관한 미지수로 보이기 때문이다. 또 Lean의 구현은 Omega test의 일부 단계를 생략하므로 선형 산술의 참인 명제
가운데서도 드물게 실패하는 것이 있다.

### 그 밖의 유용한 전술

마지막으로 알아 두면 편리한 전술을 몇 개 더 소개한다.

  - `clear h`: 문맥에서 가설 `h`를 제거한다.

  - `subst x`: 변수 `x`에 대해 문맥에서 `x = e`나 `e = x` 형태의 가정을 찾는다. 문맥 전체와 현재 목표의 `x`를
    `e`로 치환하고 해당 가정을 제거한다.

  - `subst_vars`: `x`가 변수일 때 `x = e`나 `e = x` 형태의 가정을 모두 치환해 없앤다.

  - `rename_i a b`: `a✝`처럼 칼표가 붙어 직접 쓸 수 없는 이름을 가진 가설 중 마지막 것들에 이름을 붙인다.
    타입으로 가설을 찾아 이름을 바꾸려면 `rename t => h`라고 쓴다.

  - `assumption`: 문맥에서 목표와 정확히 일치하는 가설 `h`를 찾아 목표를 해결한다.

  - `contradiction`: 문맥에서 명백한 모순을 찾는다. 타입이 `False`인 가설, `p`와 `¬ p`의 쌍, `0 = 1`처럼 서로
    다른 생성자 사이의 등식 등이다. 찾으면 목표를 해결한다.

  - `constructor`: 목표가 귀납 타입이면 그 생성자 중 현재 목표에 적용할 수 있는 `c`를 찾는다. 찾으면
    `apply c`처럼 동작한다. 여러 개가 들어맞으면 첫 번째를 쓰고 경고를 출력한다.

이 전술들의 사용 예는 앞으로 차례로 보게 된다.
-/

/-!
## 관계로 표현한 평가

지금까지 `aeval`과 `beval`을 재귀로 정의한 함수로 표현했다. 평가를 식과 값 사이의 관계로 보는 방법도 있고,
이쪽이 더 유연할 때가 많다. 이런 관점에서는 다음과 같은 `inductive` 정의가 나온다.
-/

inductive AEvalR : AExp → Nat → Prop where
  | num : AEvalR (.num n) n
  | plus : AEvalR a x → AEvalR b y → AEvalR (.plus a b) (x+y)
  | minus : AEvalR a x → AEvalR b y → AEvalR (.minus a b) (x-y)
  | mult : AEvalR a x → AEvalR b y → AEvalR (.mult a b) (x*y)

/-!
변수 `n`, `a`, `b`, `x`, `y`는 어디에도 선언하지 않았다. `#check`로 확인할 수 있듯 이런 변수는 Lean이 생성자의
암시적 인수로 자동으로 추가한다.
-/

#check AEvalR.plus
-- ==> LF.Imp.Closed.AEvalR.plus {a : AExp} {x : Nat} {b : AExp} {y : Nat} :
--       AEvalR a x → AEvalR b y → AEvalR (a.plus b) (x + y)

/-!
표기에 관해 잠시 덧붙이자. 각 경우의 가설 이름을 명시해 `AEvalR`의 생성자를 다음과 같이 쓸 수도 있다.
-/

namespace HypothesisNames

inductive AEvalR : AExp → Nat → Prop where
  | num : AEvalR (.num n) n
  | plus (h₁ : AEvalR a x) (h₂ : AEvalR b y) : AEvalR (.plus a b) (x+y)
  | minus (h₁ : AEvalR a x) (h₂ : AEvalR b y) : AEvalR (.minus a b) (x-y)
  | mult (h₁ : AEvalR a x) (h₂ : AEvalR b y) : AEvalR (.mult a b) (x*y)

end HypothesisNames

/-!
이렇게 쓰면 정의가 조금 길어지지만 Lean이 생성자를 보여 줄 때 이름이 함께 나타나고,
`.plus (h₁ := .num) (h₂ := .num)`처럼 이름으로 인수를 넘길 수 있다. `cases ... with`나 `induction ... with`를
쓰는 증명에서는 어느 방식으로 정의했든 가설의 이름을 직접 정한다.

`AEvalR`에 중위 표기를 붙이면 편리하다. 산술식 `e`를 평가한 값이 `n`이라는 뜻으로 `e ==> n`이라고 쓰겠다.
-/

local notation:50 e:51 " ==> " n:51 => AEvalR e n

example : AExp.plus (.num 2) (.num 3) ==> 5 := .plus .num .num

/-!
이런 표기를 `AEvalR`의 정의 안에서도 사용할 수 있다. 이때는 아직 정의하지 않은 `AEvalR`이 표기에 나오므로 이름
위생(hygiene) 검사를 끄고 선언해야 한다.

```
set_option hygiene false in
local notation:50 e:51 " ==> " n:51 => AEvalR e n

inductive AEvalR : AExp → Nat → Prop where
  | num : .num n ==> n
  | plus : a ==> x → b ==> y → .plus a b ==> x + y
  ...
```

### 추론 규칙 표기법

비형식적으로 논의할 때는 `AEvalR`이나 비슷한 관계를 그림처럼 읽기 쉬운 추론 규칙으로 나타내면 편리하다. 가로선
위의 전제들이 선 아래의 결론을 정당화한다.

예를 들어 생성자 `plus`를 보자.

```
  | plus : AEvalR a x → AEvalR b y → AEvalR (.plus a b) (x+y)
```

추론 규칙으로 쓰면 다음과 같다.

```
          a ==> x
          b ==> y
    --------------------    (plus)
    .plus a b ==> x + y
```

형식적으로 보면 추론 규칙은 특별할 것 없이 함의일 뿐이다.

오른쪽의 규칙 이름은 생성자 이름으로 읽으면 된다. 가로선 위에서 전제들 사이의 줄바꿈과 가로선 자체는 각각 `→`로
읽는다.

규칙에 나오는 모든 변수(`a`, `x` 등)는 Lean 정의에서와 마찬가지로 맨 앞의 전칭 한정자에 암묵적으로 묶인다. 정의
중인 언어의 변수와 구별하기 위해 이를 메타변수라고 부르기도 한다. 지금 산술식에는 변수가 없지만 곧 추가할
예정이다.

규칙 전체는 하나의 `inductive` 선언으로 감싼 것으로 이해한다. 비형식적인 글에서는 이를 ‘`AEvalR`을 다음 규칙들에
대해 닫힌 가장 작은 관계라 하자’처럼 표현하기도 한다.

예를 들어 `==>`를 다음 규칙들에 대해 닫힌 가장 작은 관계로 정의할 수 있다.

```
    --------------------    (num)
        .num n ==> n

          a ==> x
          b ==> y
    --------------------    (plus)
    .plus a b ==> x + y

          a ==> x
          b ==> y
    --------------------    (minus)
    .minus a b ==> x - y

          a ==> x
          b ==> y
    --------------------    (mult)
    .mult a b ==> x * y
```

#### 연습문제: 별 1개, 표준, 선택 (beval_rules)

`beval` 함수의 Lean 정의를 다시 보자.

```
def beval : BExp → Bool
  | .tru => true
  | .fls => false
  | .eq a b => aeval a == aeval b
  | .ne a b => aeval a != aeval b
  | .le a b => decide (aeval a ≤ aeval b)
  | .gt a b => decide (aeval a > aeval b)
  | .not b => !(beval b)
  | .and b c => beval b && beval c
```

이에 대응하는 불리언 평가 관계를 추론 규칙 표기법으로 작성한다.
-/

-- 여기에 작성한다.

/-!
### 두 정의의 동치

평가를 관계로 정의한 것과 함수로 정의한 것이 일치한다는 점은 어렵지 않게 증명할 수 있다.
-/

theorem aevalR_iff_aeval (a : AExp) (n : Nat) : AEvalR a n ↔ aeval a = n := by
  constructor
  · intro h
    induction h with
    | num => rfl
    | plus _ _ ih₁ ih₂ => rw [aeval, ih₁, ih₂]
    | minus _ _ ih₁ ih₂ => rw [aeval, ih₁, ih₂]
    | mult _ _ ih₁ ih₂ => rw [aeval, ih₁, ih₂]
  · intro h
    subst h
    induction a with
    | num => exact .num
    | plus _ _ ih₁ ih₂ => exact .plus ih₁ ih₂
    | minus _ _ ih₁ ih₂ => exact .minus ih₁ ih₂
    | mult _ _ ih₁ ih₂ => exact .mult ih₁ ih₂

/-!
이번에도 전술 조합자를 사용하면 증명을 상당히 줄일 수 있다. (`rintro rfl`은 `intro h`와 `subst h`를 한 번에
처리한다.)
-/

example (a : AExp) (n : Nat) : a ==> n ↔ aeval a = n := by
  constructor
  · intro h
    induction h <;> simp_all [aeval]
  · rintro rfl
    induction a <;> constructor <;> assumption

/-!
#### 연습문제: 별 3개, 표준 (bevalR)

`AEvalR`과 같은 방식으로 관계 `BEvalR`을 작성하고 `beval`과 동치임을 증명한다. 아래의 `def` 전체를 `inductive`
정의로 바꾸면 된다.
-/

def BEvalR : BExp → Bool → Prop := by sorry

theorem bevalR_iff_beval (b : BExp) (v : Bool) : BEvalR b v ↔ beval b = v := by sorry

end Closed

/-!
### 계산에 의한 정의와 관계에 의한 정의

산술식과 불리언 식의 평가를 정의할 때는 함수와 관계 중 어느 것을 쓸지가 주로 취향의 문제다. 두 방법 모두 잘
동작한다.

하지만 평가를 함수보다 관계로 정의하는 편이 훨씬 나은 상황도 많다.

예를 들어 산술 연산에 나눗셈을 추가하고 싶다고 하자.
-/

namespace Division

inductive Expr where
  | num (n : Nat)
  | plus (l r : Expr)
  | minus (l r : Expr)
  | mult (l r : Expr)
  | div (l r : Expr)         -- <--- NEW

/-!
이 연산까지 처리하도록 `aeval`을 확장하기는 간단하지 않다. `.div (.num 5) (.num 0)`의 결과로 무엇을 반환해야
할까? 반면 `AEvalR`은 쉽게 확장할 수 있다.
-/

inductive Eval : Expr → Nat → Prop where
  | num : Eval (.num n) n
  | plus : Eval a x → Eval b y → Eval (.plus a b) (x+y)
  | minus : Eval a x → Eval b y → Eval (.minus a b) (x-y)
  | mult : Eval a x → Eval b y → Eval (.mult a b) (x*y)
  | div : Eval a x → Eval b y → 0 < y → y*z = x → Eval (.div a b) z    -- <--- NEW

/-!
이 평가 관계는 부분 함수에 해당한다. 어떤 입력에는 출력이 정해져 있지 않다.
-/

end Division

/-!
또는 평가할 때 임의의 수를 낼 수 있는 비결정적 수 생성기 `any`를 산술 연산에 추가한다고 하자.

(모든 수 중 하나를 확률적으로 고른다는 뜻은 아니다. 결과의 확률분포를 지정하지 않고 어떤 결과들이 가능한지만
말한다.)
-/

namespace Nondeterministic

inductive Expr where
  | any                      -- <--- NEW
  | num (n : Nat)
  | plus (l r : Expr)
  | minus (l r : Expr)
  | mult (l r : Expr)

/-!
이제 평가는 식에서 수로 가는 결정적 함수가 아니므로 `aeval`을 확장하기가 까다롭다. 하지만 `AEvalR`은 여전히 쉽게
확장할 수 있다.
-/

inductive Eval : Expr → Nat → Prop where
  | any : Eval .any n        -- <--- NEW
  | num : Eval (.num n) n
  | plus : Eval a x → Eval b y → Eval (.plus a b) (x+y)
  | minus : Eval a x → Eval b y → Eval (.minus a b) (x-y)
  | mult : Eval a x → Eval b y → Eval (.mult a b) (x*y)

end Nondeterministic

/-!
그렇다면 평소에는 어느 방식을 사용하는 것이 좋을까?

방금 본 예에서는 함수보다 관계로 정의하는 편이 더 유용했다. 정의하려는 것을 함수로 표현하기 어렵거나 실제로
함수가 아닌 경우에는 선택의 여지가 별로 없다. 그렇다면 두 방법이 모두 가능할 때는 어떨까?

관계로 정의하는 쪽이 더 간결하고 이해하기 쉬울 때가 있다는 점이 한 가지 장점이다.

또 `inductive` 정의로부터 Lean이 유용한 역전 원리와 귀납 원리를 자동으로 만들어 준다. `cases`와 `induction`
전술이 바로 이 원리를 사용한다.

반면 함수로 정의하는 것이 더 편리한 경우도 많다.

  - 함수라면 결정성과 전역성은 자동으로 성립한다. 관계로 정의했을 때 이 성질들이 필요하다면 따로 증명해야 한다.
  - 함수는 증명 도중 `rfl`, `simp`, `decide`로 Lean의 계산 기능을 이용해 식을 단순화할 수 있다.

또 함수는 `#eval`로 바로 실행하거나 효율적인 실행 코드로 컴파일할 수 있다. `AEvalR` 같은 관계는 어떤 결과가
옳은지만 말할 뿐 결과를 어떻게 구하는지는 알려 주지 않는다.

결국 구체적인 상황이나 취향에 따라 선택하는 경우가 많다. 큰 Lean 프로젝트에서는 같은 개념을 함수와 관계 두
방식으로 모두 정의하고 둘의 일치를 보이는 보조정리를 둬서 후속 증명에서 필요에 따라 관점을 바꾸기도 한다.

## 변수가 있는 식

다시 Imp의 정의로 돌아가자. 다음 단계는 산술식과 불리언 식에 변수를 추가하는 것이다.

단순하게 하기 위해 모든 변수는 전역 변수이고 수만 저장한다고 가정한다.

### 상태

변수를 조회해 현재 값을 알아내야 하므로 `Maps` 장에서 본 것과 같은 전체 맵(total map)을 사용한다. 이 파일만으로
완결되도록 필요한 정의 몇 개를 값이 `Nat`인 경우로 한정해 다시 정의한다.

기계 상태(줄여서 상태)는 프로그램 실행 중 한 시점에서 모든 변수의 현재 값을 나타낸다.

프로그램 하나에 등장할 수 있는 변수는 유한하지만 편의상 상태는 모든 변수에 대해 정의된다고 가정한다. 각 변수가
자연수를 저장하므로 상태는 문자열(변수 이름)에서 `Nat`로 가는 전체 맵으로 표현한다. 저장소의 기본값은 `0`이다.
-/

abbrev State := String → Nat

/-!
상태 `update st x n`은 변수 `x`의 값이 `n`이라는 점만 빼면 `st`와 같다.
-/

def update (st : State) (x : String) (n : Nat) : State :=
  fun y => if y = x then n else st y

/-!
### 구문

앞에서 만든 산술식에 생성자 하나만 추가하면 변수를 넣을 수 있다.
-/

inductive AExp where
  | num (n : Nat)
  | id (x : String)          -- <--- NEW
  | plus (l r : AExp)
  | minus (l r : AExp)
  | mult (l r : AExp)
  deriving Repr, DecidableEq

/-!
예제를 읽기 쉽게 변수 이름 몇 개를 약칭으로 정의하자.
-/

def W := "W"
def X := "X"
def Y := "Y"
def Z := "Z"

/-!
(프로그램 변수에 `X`, `Y`, `Z`처럼 대문자를 쓰는 관례는 타입에 대문자를 쓰는 관례와 조금 겹친다. Imp를 다루는
장들에서는 다형성을 많이 사용하지 않으므로 혼란은 없을 것이다.)

`BExp`의 정의는 이제 새 `AExp`를 가리킨다는 점만 빼면 그대로다.
-/

inductive BExp where
  | tru | fls
  | eq (l r : AExp)
  | ne (l r : AExp)
  | le (l r : AExp)
  | gt (l r : AExp)
  | not (b : BExp)
  | and (l r : BExp)
  deriving Repr, DecidableEq

/-!
### 표기법

Imp 프로그램을 읽고 쓰기 쉽도록 표기법과 암묵적 타입 변환을 도입한다.

각 선언이 정확히 무슨 일을 하는지까지 이해할 필요는 없다.

간단히 설명하면 다음과 같다.

  - `Coe` 인스턴스는 입력 타입의 값을 출력 타입의 값으로 변환할 때 타입 시스템이 지정된 함수나 생성자를
    암묵적으로 사용해도 된다고 선언한다. 아래 인스턴스 덕분에 `AExp`가 필요한 자리에 문자열을 쓸 수 있다.
    문자열은 자동으로 `AExp.id`에 감싸진다.
  - `declare_syntax_cat imp`는 새 ‘구문 범주’, 곧 Imp 식과 프로그램을 파싱할 별도의 문법을 만들라고 Lean에
    지시한다. `: imp`로 끝나는 `syntax` 선언은 이 문법에 규칙을 하나씩 추가하며 숫자는 우선순위를 나타낸다.
    `: term`으로 끝나는 선언은 `<{`와 `}>` 사이의 내용을 Imp 문법으로 해석하게 한다.
  - `macro_rules`는 각 형태가 어떤 Lean 항을 나타내는지 정한다. `<{ a + b }>`가 `AExp.plus <{ a }> <{ b }>`가
    되는 식으로 재귀적으로 풀린다.

세부 사항을 알 필요는 없지만 `+`, `-`, `*`, `=`, `≤`처럼 익숙한 연산자도 `<{`와 `}>` 사이에서는 새로운 의미로
해석된다는 점을 기억하자. `scoped`가 붙은 표기는 이름공간 `LF.Imp` 안이나 `open LF.Imp`를 한 뒤에만 쓸 수 있다.
-/

scoped instance : Coe String AExp := ⟨AExp.id⟩

declare_syntax_cat imp (behavior := both)

scoped syntax "<{ " imp " }>" : term

scoped syntax:max num : imp
scoped syntax:max ident : imp
scoped syntax:max "(" imp ")" : imp
scoped syntax:max &"true" : imp
scoped syntax:max &"false" : imp
scoped syntax:70 imp:70 " * " imp:71 : imp
scoped syntax:65 imp:65 " + " imp:66 : imp
scoped syntax:65 imp:65 " - " imp:66 : imp
scoped syntax:50 imp:51 " = " imp:51 : imp
scoped syntax:50 imp:51 " ≠ " imp:51 : imp
scoped syntax:50 imp:51 " ≤ " imp:51 : imp
scoped syntax:50 imp:51 " > " imp:51 : imp
scoped syntax:40 "¬" imp:40 : imp
scoped syntax:35 imp:35 " && " imp:36 : imp

scoped macro_rules
  | `(<{ $n:num }>) => `(AExp.num $n)
  | `(<{ $x:ident }>) => `($x)
  | `(<{ ($e) }>) => `(<{ $e }>)
  | `(<{ true }>) => `(BExp.tru)
  | `(<{ false }>) => `(BExp.fls)
  | `(<{ $a * $b }>) => `(AExp.mult <{ $a }> <{ $b }>)
  | `(<{ $a + $b }>) => `(AExp.plus <{ $a }> <{ $b }>)
  | `(<{ $a - $b }>) => `(AExp.minus <{ $a }> <{ $b }>)
  | `(<{ $a = $b }>) => `(BExp.eq <{ $a }> <{ $b }>)
  | `(<{ $a ≠ $b }>) => `(BExp.ne <{ $a }> <{ $b }>)
  | `(<{ $a ≤ $b }>) => `(BExp.le <{ $a }> <{ $b }>)
  | `(<{ $a > $b }>) => `(BExp.gt <{ $a }> <{ $b }>)
  | `(<{ ¬$b }>) => `(BExp.not <{ $b }>)
  | `(<{ $b && $c }>) => `(BExp.and <{ $b }> <{ $c }>)

/-!
이제 `.plus (.num 3) (.mult (.id X) (.num 2))` 대신 `<{ 3 + (X * 2) }>`를,
`.and .tru (.not (.le (.id X) (.num 4)))` 대신 `<{ true && ¬(X ≤ 4) }>`를 쓸 수 있다.
-/

def exampleAExp : AExp := .plus (.num 3) (.mult (.id X) (.num 2))
def exampleBExp : BExp := .and .tru (.not (.le (.id X) (.num 4)))

example : exampleAExp = <{ 3 + (X * 2) }> := rfl
example : exampleBExp = <{ true && ¬(X ≤ 4) }> := rfl

/-!
이 파일의 나머지 정의와 정리는 숨은 것이 없도록 대부분 생성자로 적고, 프로그램 전체를 보여 줄 때처럼 읽기 쉬운
곳에서는 표기를 함께 쓴다. 풀이에서는 어느 쪽을 써도 된다.

### 평가

산술식과 불리언 식의 평가기는 변수 값을 읽을 수 있도록 상태 `st`를 추가 인자로 받게 확장한다.
-/

def aeval (st : State) : AExp → Nat
  | .num n => n
  | .id x => st x            -- <--- NEW
  | .plus a b => aeval st a + aeval st b
  | .minus a b => aeval st a - aeval st b
  | .mult a b => aeval st a * aeval st b

def beval (st : State) : BExp → Bool
  | .tru => true
  | .fls => false
  | .eq a b => aeval st a == aeval st b
  | .ne a b => aeval st a != aeval st b
  | .le a b => decide (aeval st a ≤ aeval st b)
  | .gt a b => decide (aeval st a > aeval st b)
  | .not b => !(beval st b)
  | .and b c => beval st b && beval st c

/-!
빈 상태는 모든 변수를 기본값 `0`으로 보낸다.
-/

def emptyState : State := fun _ => 0

/-!
변수 하나에만 값을 바인딩한 ‘단일 원소 상태’는 `update emptyState x n`으로 쓴다.
-/

example : aeval (update emptyState X 5) exampleAExp = 13 := rfl
example : aeval (update (update emptyState Y 4) X 5) (.plus (.id Z) (.mult (.id X) (.id Y))) = 20 := rfl
example : beval (update emptyState X 5) exampleBExp = true := rfl

example : aeval (update (update emptyState Y 4) X 5) <{ Z + (X * Y) }> = 20 := rfl

/-!
## 명령

이제 Imp의 명령(또는 문장)의 구문과 동작을 정의할 준비가 되었다.

### 구문

명령 `c`의 형태는 비형식적으로 다음 BNF 문법으로 나타낼 수 있다.

```
c := skip
   | x := a
   | c ; c
   | if b then c else c end
   | while b do c end
```

명령의 추상 구문을 형식적으로 정의하면 다음과 같다.
-/

inductive Com where
  | skip
  | assign (x : String) (a : AExp)
  | seq (first second : Com)
  | ite (cond : BExp) (yes no : Com)
  | whileDo (cond : BExp) (body : Com)
  deriving Repr, DecidableEq

/-!
식에서 그랬듯 `syntax` 선언 몇 개를 추가하면 Imp 프로그램을 읽고 쓰기가 편해진다.
-/

scoped syntax:max &"skip" : imp
scoped syntax:20 ident " := " imp:21 : imp
scoped syntax:10 imp:11 "; " imp:10 : imp
scoped syntax:max "if " imp " then " imp " else " imp " end" : imp
scoped syntax:max "while " imp " do " imp " end" : imp

scoped macro_rules
  | `(<{ skip }>) => `(Com.skip)
  | `(<{ $x:ident := $a }>) => `(Com.assign $x <{ $a }>)
  | `(<{ $c; $d }>) => `(Com.seq <{ $c }> <{ $d }>)
  | `(<{ if $b then $c else $d end }>) => `(Com.ite <{ $b }> <{ $c }> <{ $d }>)
  | `(<{ while $b do $c end }>) => `(Com.whileDo <{ $b }> <{ $c }>)

/-!
예를 들어 앞에서 본 팩토리얼 함수를 Lean의 형식적 정의로 다시 써 보자. 이 명령이 종료하면 변수 `Y`에 `X`의
초깃값의 팩토리얼이 들어 있다.
-/

def factorial : Com := .seq (.assign Z (.id X)) (.seq (.assign Y (.num 1))
    (.whileDo (.ne (.id Z) (.num 0)) (.seq (.assign Y (.mult (.id Y) (.id Z)))
      (.assign Z (.minus (.id Z) (.num 1))))))

example : factorial = <{
    Z := X;
    Y := 1;
    while Z ≠ 0 do
      Y := Y * Z;
      Z := Z - 1
    end }> := rfl

/-!
### 표기법을 풀어 보기

Lean은 다루는 대상이 복잡해질 때를 위해 암묵적 타입 변환과 표기법 등 다양한 기능을 제공한다. 하지만 이런 기능을
많이 쓰면 입력한 식이 실제로 무엇을 뜻하는지 알아보기 어려울 수 있다. 그럴 때는 더 기본적인 표현을 확인해 보면
도움이 된다.

위의 `<{ ... }>` 선언은 Imp 프로그램을 읽는 방법만 알려 줄 뿐 출력하는 방법은 알려 주지 않는다. 그래서 항을
출력해 보기만 해도 표기가 무엇을 나타내는지 드러난다.
-/

#check <{ true && ¬(X ≤ 4) }>
-- ==> BExp.tru.and (BExp.le (AExp.id X) (AExp.num 4)).not : BExp

/-!
여기서 Lean은 ‘점 표기’를 사용해 `BExp.and BExp.tru ...`를 `BExp.tru.and ...`로 출력했다. 다음 옵션으로 이런
편의 기능을 끌 수 있다.

  - `set_option pp.fieldNotation.generalized false` (`BExp.and` 같은 함수에 점 표기를 쓰지 않는다)
  - `set_option pp.notation false` (`+`나 `∧` 같은 표기를 쓰지 않는다)
  - `set_option pp.explicit true` (암시적 인수를 보여 준다)
  - `set_option pp.all true` (전부 보여 준다)

이렇게 설정한 옵션은 이를 둘러싼 section이나 namespace, 또는 파일이 끝날 때까지 유효하다. `in`을 붙이면 바로
다음 명령에만 적용된다. 증명 도중에는 바로 다음 전술에만 적용되므로 현재 목표와 문맥을 더 자세히 살펴볼 때
유용하다.
-/

set_option pp.fieldNotation.generalized false in
#print factorial
-- ==> def LF.Imp.factorial : Com :=
--     Com.seq (Com.assign Z (AExp.id X))
--       (Com.seq (Com.assign Y (AExp.num 1))
--         (Com.whileDo (BExp.ne (AExp.id Z) (AExp.num 0))
--           (Com.seq (Com.assign Y (AExp.mult (AExp.id Y) (AExp.id Z)))
--             (Com.assign Z (AExp.minus (AExp.id Z) (AExp.num 1))))))

set_option pp.notation false in
#check ∀ n : Nat, n + 0 = n
-- ==> ∀ (n : Nat), Eq (HAdd.hAdd n 0) n : Prop

/-!
### 이름과 표기법 찾기

#### 식별자 찾기

여러 이름공간에 같은 이름이 있을 때 `#print`나 `#check`를 쓰면 전체 이름이 출력되므로 그중 어느 것을 가리키는지
알 수 있다. 같은 이름의 변수가 다른 변수를 가려서 생긴 문제를 진단할 때 유용하다. (에디터에서는 이름 위에
마우스를 올리거나 정의로 이동해도 같은 정보를 얻는다.)
-/

#check AExp
-- ==> LF.Imp.AExp : Type

#check Closed.AExp
-- ==> LF.Imp.Closed.AExp : Type

/-!
#### 표기법 찾기

낯선 표기를 만나면 에디터에서 그 기호 위에 마우스를 올려 해당 `syntax` 선언의 설명을 보거나 그 선언으로 이동할
수 있다. 표기를 사용한 식을 표기 없이 출력하도록 Lean에 요청하는 방법도 있다.
-/

section
variable (b c : Bool) (d e : BExp)

set_option pp.notation false in
set_option pp.fieldNotation.generalized false in
#check b && c
-- ==> and b c : Bool

set_option pp.fieldNotation.generalized false in
#check <{ d && e }>
-- ==> BExp.and d e : BExp

end

/-!
### 추가 예제

#### 대입
-/

def plus2 : Com := .assign X (.plus (.id X) (.num 2))

def xTimesYinZ : Com := .assign Z (.mult (.id X) (.id Y))

example : plus2 = <{ X := X + 2 }> := rfl
example : xTimesYinZ = <{ Z := X * Y }> := rfl

/-!
#### 루프
-/

def subtractSlowlyBody : Com :=
  .seq (.assign Z (.minus (.id Z) (.num 1))) (.assign X (.minus (.id X) (.num 1)))

def subtractSlowly : Com := .whileDo (.ne (.id X) (.num 0)) subtractSlowlyBody

def subtract3From5Slowly : Com :=
  .seq (.assign X (.num 3)) (.seq (.assign Z (.num 5)) subtractSlowly)

example : subtractSlowlyBody = <{ Z := Z - 1; X := X - 1 }> := rfl
example : subtractSlowly = <{ while X ≠ 0 do subtractSlowlyBody end }> := rfl
example : subtract3From5Slowly = <{ X := 3; Z := 5; subtractSlowly }> := rfl

/-!
#### 무한 루프
-/

def loop : Com := .whileDo .tru .skip

example : loop = <{ while true do skip end }> := rfl

/-!
## 명령 평가

이제 Imp 명령을 평가한다는 것이 무슨 뜻인지 정의하자. `while` 루프가 항상 종료하지는 않으므로 평가 함수를
정의하기가 까다롭다.

### 함수로 정의한 평가: 실패한 시도

먼저 명령의 평가 함수를 정의해 보자. `while`의 경우에는 임시로 잘못된 값, 곧 바뀌지 않은 상태를 그대로 넣었다.
-/

def cevalFunNoWhile (st : State) : Com → State
  | .skip | .whileDo _ _ => st     -- `whileDo`에는 임시로 넣은 잘못된 값
  | .assign x a => update st x (aeval st a)
  | .seq c d => cevalFunNoWhile (cevalFunNoWhile st c) d
  | .ite b c d => if beval st b then cevalFunNoWhile st c else cevalFunNoWhile st d

/-!
OCaml이나 Haskell 같은 일반적인 함수형 언어라면 `while`의 경우를 다음과 같이 쓸 수 있다.

```
def cevalFun (st : State) : Com → State
  ...
  | .whileDo b c => if beval st b then cevalFun st (.seq c (.whileDo b c)) else st
```

Lean은 이 정의를 거부하고 "fail to show termination ... failed to infer structural recursion ... failed to prove
termination"이라는 오류를 낸다. 정의하려는 함수의 종료를 보장할 수 없기 때문이다. 실제로 이 함수는 항상
종료하지는 않는다. 예를 들어 완전한 `cevalFun`을 앞의 `loop` 프로그램에 적용하면 영원히 종료하지 않는다. Lean은
함수형 언어이면서 일관된 논리 체계여야 하므로 종료하지 않을 수 있는 함수를 논리 안에 들일 수 없다.

Lean이 종료하지 않는 재귀 함수를 허용하면 어떤 문제가 생기는지 다음 예를 보자.

```
theorem loopFalse (n : Nat) : False := loopFalse n
```

그러면 `False` 같은 명제도 증명할 수 있다. `loopFalse 0`이 `False`의 증명이 되어 Lean 논리의 일관성이 무너진다.

이처럼 일부 입력에서 종료하지 않으므로 별다른 장치 없이는 `cevalFun`을 증명에 쓸 수 있는 평범한 Lean 정의로
작성할 수 없다. 우회 방법이 궁금하면 `ImpCEvalFun` 장을 보라.

### 관계로 정의한 평가

더 나은 방법은 `CEval`을 함수 대신 관계로 정의하는 것이다. 위의 `AEvalR`처럼 결과를 `State` 대신 `Prop`으로
둔다.

이는 중요한 변화다. 번거로운 우회책을 피할 뿐 아니라 정의도 훨씬 유연해진다. 예를 들어 언어에 `any` 같은
비결정적 기능을 추가하면 평가도 비결정적이어야 한다. 이때 평가는 전함수가 아닐 뿐더러 아예 함수가 아니다.

`CEval` 관계에는 `st =[ c ]=> st'`라는 표기를 쓴다. 이는 초기 상태 `st`에서 프로그램 `c`를 실행한 최종 상태가
`st'`라는 뜻이다. ‘`c`가 상태 `st`를 `st'`로 바꾼다’고 읽을 수 있다.

#### 연산 의미론

평가의 뜻을 먼저 추론 규칙으로 적어 보자.

```
    ------------------------------------------    (skip)
                st =[ skip ]=> st

    ------------------------------------------    (assign)
    st =[ x := a ]=> update st x (aeval st a)

                st  =[ c ]=> mid
                mid =[ d ]=> out
    ------------------------------------------    (seq)
                st =[ c; d ]=> out

                beval st b = true
                st =[ c ]=> out
    ------------------------------------------    (ifTrue)
       st =[ if b then c else d end ]=> out

                beval st b = false
                st =[ d ]=> out
    ------------------------------------------    (ifFalse)
       st =[ if b then c else d end ]=> out

                beval st b = false
    ------------------------------------------    (whileFalse)
           st =[ while b do c end ]=> st

                beval st b = true
                st =[ c ]=> mid
           mid =[ while b do c end ]=> out
    ------------------------------------------    (whileTrue)
           st =[ while b do c end ]=> out
```

다음은 이를 형식화한 정의다. 각 생성자가 어떤 추론 규칙에 대응하는지 확인하자. `CEval c st st'`처럼 명령이 첫
번째 인수로 온다는 점에 유의하자.
-/

inductive CEval : Com → State → State → Prop where
  | skip : CEval .skip st st
  | assign : CEval (.assign x a) st (update st x (aeval st a))
  | seq : CEval c st mid → CEval d mid out → CEval (.seq c d) st out
  | ifTrue : beval st b = true → CEval c st out → CEval (.ite b c d) st out
  | ifFalse : beval st b = false → CEval d st out → CEval (.ite b c d) st out
  | whileFalse : beval st b = false → CEval (.whileDo b c) st st
  | whileTrue : beval st b = true → CEval c st mid → CEval (.whileDo b c) mid out →
      CEval (.whileDo b c) st out

scoped syntax:50 term:51 " =[ " imp " ]=> " term:51 : term

scoped macro_rules
  | `($st =[ $c ]=> $st') => `(CEval <{ $c }> $st $st')

/-!
평가를 함수 대신 관계로 정의한 대가는 어떤 프로그램을 실행해 특정 상태가 된다는 사실을 이제 증명해야 한다는
것이다. Lean의 계산 기능에만 맡길 수 없다.
-/

example : CEval (.seq (.assign X (.num 2)) (.ite (.le (.id X) (.num 1))
    (.assign Y (.num 3)) (.assign Z (.num 4)))) emptyState (update (update emptyState X 2) Z 4) := by
  -- 중간 상태를 지정한다.
  apply CEval.seq (mid := update emptyState X 2)
  · -- 대입 명령
    exact .assign
  · -- if 명령
    apply CEval.ifFalse
    · rfl
    · exact .assign

/-!
사실 여기서는 중간 상태를 직접 적지 않아도 된다. Lean이 첫 번째 하위 증명과 단일화해 알아낼 수 있기 때문이다.
그래서 유도 전체를 항 하나로 쓸 수 있고, 이때 생성자 이름 하나하나가 추론 규칙을 한 번 적용한 것에 해당한다.
-/

example : emptyState =[
      X := 2;
      if X ≤ 1 then Y := 3 else Z := 4 end
    ]=> update (update emptyState X 2) Z 4 :=
  .seq .assign (.ifFalse rfl .assign)

/-!
#### 연습문제: 별 2개, 표준 (ceval_example2)
-/

example : CEval (.seq (.assign X (.num 0)) (.seq (.assign Y (.num 1)) (.assign Z (.num 2))))
    emptyState (update (update (update emptyState X 0) Y 1) Z 2) := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (pupToN)

`1`부터 `X`까지 양 끝을 포함한 수의 합 `1 + 2 + ... + X`를 변수 `Y`에 저장하는 Imp 프로그램을 작성한다. 정리
`pupTo2Ceval`에 나온 대로 상태를 갱신해야 한다. 정리에서 거꾸로 생각하면 어떤 프로그램을 써야 하는지 알 수 있다.
증명은 조금 길 것이다.
-/

def pupToN : Com := by sorry

theorem pupTo2Ceval : CEval pupToN (update emptyState X 2)
    (update (update (update (update (update (update emptyState X 2) Y 0) Y 2) X 1) Y 3) X 0) := by sorry

/-!
### 평가의 결정성

평가를 계산 대신 관계로 정의하면 평가가 전함수여야 한다는 인위적인 요구에서 벗어날 수 있다. 하지만 두 번째
정의가 정말 부분 함수인지 확인해야 한다. 같은 상태 `st`에서 같은 명령 `c`를 서로 다르게 평가해 두 결과 상태
`a`와 `b`에 도달할 수 있지 않을까?

실제로는 그럴 수 없다. `CEval`은 부분 함수가 맞다. 첫 번째 유도에 대한 귀납법으로 증명하며, 두 번째 결과 상태
`b`는 일반화해 둔다. 각 경우에는 두 번째 유도 `k`를 `cases`로 분석한다. 두 유도에서 조건의 값이 서로 다르면 가설
`beval st b = true`와 `beval st b = false`가 모순되므로 `simp_all`로 마무리된다.
-/

theorem ceval_deterministic {c : Com} {st a b : State}
    (h : CEval c st a) (k : CEval c st b) : a = b := by
  induction h generalizing b with
  | skip => cases k; rfl
  | assign => cases k; rfl
  | seq _ _ ih₁ ih₂ =>
    cases k with
    | seq h₁ h₂ => cases ih₁ h₁; exact ih₂ h₂
  | ifTrue hb _ ih =>
    cases k with
    | ifTrue _ hc => exact ih hc
    | ifFalse hn _ => simp_all
  | ifFalse hb _ ih =>
    cases k with
    | ifTrue hn _ => simp_all
    | ifFalse _ hc => exact ih hc
  | whileFalse hb =>
    cases k with
    | whileFalse => rfl
    | whileTrue hn _ _ => simp_all
  | whileTrue hb _ _ ih₁ ih₂ =>
    cases k with
    | whileFalse hn => simp_all
    | whileTrue _ h₁ h₂ => cases ih₁ h₁; exact ih₂ h₂

/-!
## Imp 프로그램 추론

Imp 프로그램에 대한 더 체계적이고 강력한 추론 기법은 _Programming Language Foundations_에서 다룬다. 지금도 다소
저수준이기는 하지만 정의만 직접 사용해 몇 가지를 할 수 있다. 이 절에서 예를 살펴보자.

다음 증명에서 `cases h`를 쓰면 사실상 Lean이 `CEval` 유도를 한 단계 펼치게 된다. 여기서는 `plus2`가 대입문이므로
`st'`가 `st`에서 `X`만 새 값으로 갱신한 상태여야 한다는 점이 드러난다. 그 뒤의 목표는
`update st X (aeval st ((AExp.id X).plus (AExp.num 2))) X = n + 2`이고, `simp`가 `update`와 `aeval`을 펼쳐
해결한다.
-/

theorem plus2_spec (st st' : State) (n : Nat) (hx : st X = n)
    (h : CEval plus2 st st') : st' X = n + 2 := by
  cases h
  simp [update, aeval, hx]

/-!
#### 연습문제: 별 3개, 표준, 선택 (xTimesYinZ_spec)

`xTimesYinZ`의 명세를 작성하고 증명한다.

아래는 가능한 명세 하나다. 직접 작성한 것으로 바꿔도 된다.
-/

theorem xTimesYinZ_spec (h : CEval xTimesYinZ st out) : out Z = st X * st Y := by sorry

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (loop_never_stops)

`loop`가 종료한다고 가정한 유도에 귀납법을 적용한다. `induction` 전술을 쓰려면 유도에 나오는 명령이 변수여야
하므로 다음과 같이 시작한다.

```
  intro h
  generalize hc : loop = c at h
  induction h with
  ...
```

대부분의 경우 `hc`가 서로 다른 생성자를 같다고 말하므로 즉시 모순이 생긴다. 이런 경우는 `cases hc` 한 단계로
해결할 수 있다.
-/

theorem loop_never_stops (st st' : State) : ¬ CEval loop st st' := by sorry

/-!
#### 연습문제: 별 3개, 표준 (noWhiles_eqv)

다음 함수를 보자.
-/

def noWhiles : Com → Bool
  | .skip | .assign _ _ => true
  | .seq c d | .ite _ c d => noWhiles c && noWhiles d
  | .whileDo _ _ => false

/-!
이 술어는 while 루프가 없는 프로그램에 대해서만 `true`를 반환한다. `c`에 while 루프가 없을 때, 그리고 그때만
`NoWhilesR c`를 증명할 수 있도록 `inductive`로 성질 `NoWhilesR`을 정의한다. 아래의 `def` 전체를 바꾸면 된다.
그런 다음 `noWhiles`와의 동치를 증명한다.
-/

def NoWhilesR : Com → Prop := by sorry

theorem noWhiles_eqv (c : Com) : noWhiles c = true ↔ NoWhilesR c := by sorry

/-!
#### 연습문제: 별 4개, 표준 (noWhiles_terminating)

while 루프가 없는 Imp 프로그램은 항상 종료한다. 이를 나타내는 정리 `noWhiles_terminating`을 증명한다.

아래 명제는 `NoWhilesR`을 사용한다. `noWhiles`가 더 편하다면 정리 `noWhiles_eqv`로 바꿔 쓸 수 있다.
-/

theorem noWhiles_terminating (st : State) (c : Com) (h : NoWhilesR c) :
    ∃ out, CEval c st out := by sorry

/-!
## 추가 연습문제

#### 연습문제: 별 3개, 표준 (stack_compiler)

예전 HP 계산기, Forth와 Postscript 같은 프로그래밍 언어, 자바 가상 머신 같은 추상 기계는 모두 스택으로 산술식을
평가한다. 예를 들어 다음 식을 보자.

```
(2*3)+(3*(4-2))
```

이 식을 스택 명령으로 쓰면 다음과 같다.

```
2 3 * 3 4 2 - * +
```

평가 과정은 다음과 같다. 왼쪽에는 스택의 내용이, 오른쪽에는 실행할 프로그램이 있다.

```
[ ]           |    2 3 * 3 4 2 - * +
[2]           |    3 * 3 4 2 - * +
[3, 2]        |    * 3 4 2 - * +
[6]           |    3 4 2 - * +
[3, 6]        |    4 2 - * +
[4, 3, 6]     |    2 - * +
[2, 4, 3, 6]  |    - * +
[2, 3, 6]     |    * +
[6, 6]        |    +
[12]          |
```

이 연습문제에서는 `AExp`를 스택 기계 명령어로 번역하는 작은 컴파일러를 작성한다.

스택 언어의 명령어 집합은 다음과 같다.

  - `push n`: 수 `n`을 스택에 넣는다.
  - `load x`: 저장소에서 식별자 `x`의 값을 읽어 스택에 넣는다.
  - `plus`: 스택 맨 위의 수 두 개를 꺼내 더하고 결과를 스택에 넣는다.
  - `minus`: 마찬가지로 두 수를 꺼내되 두 번째 수에서 첫 번째 수를 뺀다.
  - `mult`: 같은 방식으로 두 수를 곱한다.
-/

inductive SInstr where
  | push (n : Nat)
  | load (x : String)
  | plus | minus | mult
  deriving Repr, DecidableEq

/-!
스택 언어 프로그램을 평가하는 함수를 작성한다. 입력은 상태, 수의 리스트로 나타낸 스택, 명령의 리스트로 나타낸
프로그램이다. 리스트의 첫 원소가 스택의 맨 위에 있다. 프로그램을 실행한 뒤의 스택을 반환하고 아래 예제로 함수를
확인한다.

스택에 원소가 둘 미만인데 `plus`, `minus`, `mult`를 만나면 어떻게 할지는 명세에 정해져 있지 않다. 올바른
컴파일러는 이렇게 잘못된 프로그램을 생성하지 않으므로 어떤 선택을 해도 무방하다. 다만 이후 연습문제를 위해서는
문제가 된 명령을 건너뛰고 다음 명령을 계속 실행하는 편이 좋다.
-/

def sExecute (st : State) (stack : List Nat) (prog : List SInstr) : List Nat := by sorry

example : sExecute emptyState [] [.push 5, .push 3, .push 1, .minus] = [2,5] := by sorry
example : sExecute (update emptyState X 3) [3,4] [.push 4, .load X, .mult, .plus] = [15,4] := by sorry

/-!
다음으로 `AExp`를 스택 기계 프로그램으로 컴파일하는 함수를 작성한다. 생성한 프로그램을 실행하면 식의 값을 계산해
스택에 넣은 것과 효과가 같아야 한다.
-/

def sCompile (a : AExp) : List SInstr := by sorry

/-!
`sCompile`을 정의한 뒤 다음 명제를 증명해 의도대로 동작하는지 확인한다.
-/

example : sCompile (.minus (.id X) (.mult (.num 2) (.id Y))) =
    [.load X, .push 2, .load Y, .mult, .minus] := by sorry

/-!
#### 연습문제: 별 3개, 표준 (execute_app)

실행은 다음과 같이 나눌 수 있다. 스택 프로그램 `p ++ q`를 실행하는 것은 `p`를 실행하고 그 결과 스택에서 `q`를
실행하는 것과 같다. 이를 증명한다.
-/

theorem execute_app (st : State) (p q : List SInstr) (s : List Nat) :
    sExecute st s (p ++ q) = sExecute st (sExecute st s p) q := by sorry

/-!
#### 연습문제: 별 3개, 표준 (stack_compiler_correct)

이제 앞선 문제에서 구현한 컴파일러의 정확성을 증명하자. 먼저 다음 보조정리를 증명한다. 막힌다면 `sExecute`나
`sCompile`의 구현을 더 단순하게 만들 수 있는지 살펴본다. 스택 기계에서 뺄셈의 두 피연산자 순서도 확인한다.
-/

theorem sCompile_correct_aux (st : State) (e : AExp) (s : List Nat) :
    sExecute st s (sCompile e) = aeval st e :: s := by sorry

/-!
이 보조정리를 증명하면 본 정리는 쉽게 따라온다. 보조정리를 증명하기 전까지는 이 정리도 여전히 `sorry`에
의존한다.
-/

theorem sCompile_correct (st : State) (e : AExp) :
    sExecute st [] (sCompile e) = [aeval st e] := sCompile_correct_aux st e []

/-!
#### 연습문제: 별 3개, 표준, 선택 (short_circuit)

오늘날 대부분의 프로그래밍 언어는 불리언 `and`에 ‘단락 평가’ 규칙을 사용한다. `BExp.and b c`를 평가할 때 `b`부터
평가한다. `false`가 나오면 `c`를 평가하지 않고 곧바로 전체 `BExp.and` 식의 값을 `false`로 정한다. 참이면 `c`를
평가한 값이 `BExp.and` 식의 결과다.

이 방식으로 `BExp.and`를 단락 평가하는 `beval`의 변형을 작성하고 `beval`과 동치임을 증명한다. (이는 Imp의 식
평가가 단순하기 때문에 성립한다. 식의 평가가 끝나지 않을 수도 있는 더 큰 언어에서는 단락 평가가 더 많은
프로그램을 종료시키므로 단락 평가하는 `BExp.and`와 원래 연산은 동치가 아니다.)
-/

def bevalShortCircuit (st : State) (b : BExp) : Bool := by sorry

theorem bevalShortCircuit_correct (st : State) (b : BExp) :
    bevalShortCircuit st b = beval st b := by sorry

/-!
#### 연습문제: 별 4개, 표준, 선택 (break_imp)

C와 Java 같은 명령형 언어에는 루프 실행을 중단하는 `break`나 비슷한 문장이 흔히 있다. 이 연습문제에서는 Imp에
`break`를 추가하는 방법을 다룬다. 먼저 명령 언어에 새 경우를 하나 추가한다. 생성자의 이름은 `breakNow`로 한다.
-/

namespace BreakImp

inductive Command where
  | skip | breakNow          -- <--- NEW
  | assign (x : String) (a : AExp)
  | seq (c d : Command)
  | ite (b : BExp) (c d : Command)
  | whileDo (b : BExp) (c : Command)

/-!
괄호 `<{`와 `}>`는 `Com` 타입의 항을 만든다. 그래서 확장한 언어에는 별도의 괄호를 붙인다. 그 안의 식은 앞에서
정의한 표기로 해석한다.
-/

local syntax "break" : imp
local syntax "[BreakImp| " imp " ]" : term

local macro_rules
  | `([BreakImp| skip ]) => `(Command.skip)
  | `([BreakImp| break ]) => `(Command.breakNow)
  | `([BreakImp| $x:ident := $a ]) => `(Command.assign $x <{ $a }>)
  | `([BreakImp| $c; $d ]) => `(Command.seq [BreakImp| $c ] [BreakImp| $d ])
  | `([BreakImp| if $b then $c else $d end ]) =>
      `(Command.ite <{ $b }> [BreakImp| $c ] [BreakImp| $d ])
  | `([BreakImp| while $b do $c end ]) => `(Command.whileDo <{ $b }> [BreakImp| $c ])

/-!
이제 `break`의 동작을 정해야 한다. 명령열에서 `break`를 실행하면 그 명령열의 실행을 멈추고 가장 안쪽의 둘러싼
루프를 종료하라는 신호를 보낸다. 둘러싼 루프가 없으면 프로그램 전체가 종료한다. 최종 상태는 `break`가 실행된
시점의 상태와 같아야 한다.

중요한 점은 `break`가 여러 루프 안에 중첩되어 있을 때다. 이 경우에는 가장 안쪽 루프만 종료해야 한다. 따라서
다음을 실행하면
-/

def nestedBreak : Command := [BreakImp|
  X := 0;
  Y := 1;
  while 0 ≠ Y do
    while true do
      break
    end;
    X := 1;
    Y := Y - 1
  end ]

/-!
`X`의 값은 `0`이 아니라 `1`이어야 한다.

이를 표현하는 한 가지 방법은 명령을 평가할 때 `break`가 실행되었는지 나타내는 매개변수를 평가 관계에 추가하는
것이다.
-/

inductive Result where
  | normal | broke
  deriving DecidableEq

/-!
직관적으로 `Eval c st s st'`는 상태 `st`에서 `c`를 시작하면 `st'`에서 종료하며 신호 `s`를 낸다는 뜻이다.
`s = .broke`이면 가장 안쪽의 둘러싼 루프 또는 프로그램 전체를 즉시 종료하고, `s = .normal`이면 정상적으로 실행을
계속한다.

`Eval c st s st'` 관계는 앞에서 본 일반 평가 관계(`CEval c st st'`)와 거의 같다. 종료 신호만 다음과 같이
처리하면 된다.

  - `skip`이면 상태가 그대로이고 둘러싼 루프는 정상적으로 계속 실행할 수 있다.

  - `breakNow`이면 상태는 그대로지만 `.broke` 신호를 보낸다.

  - 대입 명령은 상태에서 해당 변수의 값을 갱신하고 정상적으로 계속하라는 신호를 보낸다.

  - `.ite b c d`이면 기존 Imp 의미론처럼 상태를 갱신한 뒤, 실제로 실행한 분기에서 나온 신호도 전달한다.

  - 순차 명령 `.seq c d`이면 먼저 `c`를 실행한다. 그 결과가 `.broke`이면 `d`를 건너뛰고 바깥 문맥에 `.broke`를
    전달한다. 이때 결과 상태는 `c`만 실행했을 때와 같다. 그렇지 않으면 `c`의 결과 상태에서 `d`를 실행하고 거기서
    나온 신호를 전달한다.

  - 마지막으로 루프 `.whileDo b c`의 의미는 앞과 거의 같다. 차이는 `b`가 참일 때 `c`를 실행한 뒤 그 신호를
    검사하는 점이다. `.normal`이면 기존 의미론대로 진행한다. 그렇지 않으면 루프를 멈추고 현재 반복에서 나온
    상태를 결과로 삼는다. `breakNow`는 가장 안쪽 루프만 종료하므로 어느 경우든 `whileDo` 자체는 `.normal` 신호를
    보낸다.

위 설명에 따라 `Eval` 관계의 정의를 완성한다.
-/

inductive Eval : Command → State → Result → State → Prop where
  | skip : Eval .skip st .normal st
  -- 나머지 평가 규칙을 생성자로 추가한다.

/-!
`Eval c st s st'`를 `st =[ c ]=> st' // s`로 쓸 수 있다.
-/

local syntax:50 term:51 " =[ " imp " ]=> " term:51 " // " term:51 : term

local macro_rules
  | `($st =[ $c ]=> $st' // $s) => `(Eval [BreakImp| $c ] $st $s $st')

example (st : State) : st =[ skip ]=> st // .normal := .skip

/-!
이제 직접 정의한 `Eval`에 대해 다음 성질들을 증명한다.
-/

theorem break_ignore (h : Eval (.seq .breakNow c) st s st') : st = st' := by sorry

theorem while_continue (h : Eval (.whileDo b c) st s st') : s = .normal := by sorry

theorem while_stops_on_break (hb : beval st b = true) (h : Eval c st .broke st') :
    Eval (.whileDo b c) st .normal st' := by sorry

theorem seq_continue (hp : Eval p st .normal mid) (hq : Eval q mid .normal st') :
    Eval (.seq p q) st .normal st' := by sorry

theorem seq_stops_on_break (hp : Eval p st .broke st') : Eval (.seq p q) st .broke st' := by sorry

/-!
#### 연습문제: 별 3개, 심화, 선택 (while_break_true)
-/

theorem while_break_true (h : Eval (.whileDo b c) st .normal st') (hb : beval st' b = true) :
    ∃ mid, Eval c mid .broke st' := by sorry

/-!
#### 연습문제: 별 4개, 심화, 선택 (deterministic)
-/

theorem deterministic (h : Eval c st s a) (k : Eval c st t b) : a = b ∧ s = t := by sorry

end BreakImp

/-!
#### 연습문제: 별 4개, 표준, 선택 (add_for_loop)

명령 언어에 C 스타일 `for` 루프를 추가하고 `CEval` 정의에 `for`의 의미를 반영한다. 이 파일의 모든 증명을 Lean이
받아들이도록 필요한 곳에 `for`의 경우를 추가한다. 이 파일을 가져다 쓰는 장에도 `Com`에 대한 함수가 있어 새
경우를 추가해야 하므로 이 파일을 복사해서 작업하는 편이 나을 수 있다.

`for` 루프는 (a) 시작할 때 실행할 문장, (b) 반복을 계속할지 매회 검사하는 조건, (c) 각 반복의 끝에서 실행할
문장, (d) 루프 본문에 해당하는 문장을 인자로 받아야 한다. `for`를 위한 구체 `syntax`까지 만들 필요는 없지만
원하면 직접 만들어 봐도 좋다.

`Com`을 그대로 두고 싶다면 `for` 루프의 생성자를 갖춘 아래 정의에서 시작한다. 평가 관계와 그 결정성 증명을 완성한다.
-/

namespace ForImp

inductive Command where
  | skip
  | assign (x : String) (a : AExp)
  | seq (first second : Command)
  | ite (cond : BExp) (yes no : Command)
  | whileDo (cond : BExp) (body : Command)
  | forDo (initial : Command) (cond : BExp) (step body : Command)

def Eval : Command → State → State → Prop := by sorry

theorem deterministic (h₁ : Eval c st a) (h₂ : Eval c st b) : a = b := by sorry

end ForImp

end LF.Imp
