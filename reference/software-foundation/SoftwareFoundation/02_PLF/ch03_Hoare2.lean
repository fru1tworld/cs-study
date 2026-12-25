import SoftwareFoundation.«02_PLF».ch02_Hoare

import SoftwareFoundation.«02_PLF».Support.SFLCompat

/-!
# Hoare2: 호어 논리 II

이 장은 Software Foundations의 Lean 학생판(원본 리비전 480044d)을 바탕으로 한다. 출처는 위 링크다.
-/

open scoped Com MyGetElem Assertion HasTriple HasEval

/-!
`Hoare` 장에서는 호어 논리의 증명 규칙을 정의하고 그 규칙의 건전성을 증명했다. 이제 이 규칙을 실제
Imp 프로그램 검증에 써 보자. 명령 사이에 단언문을 붙여 표현한 비형식 증명을 형식화하는 것이 이
장의 목표다.

이런 증명에는 프로그램이 무엇을 해야 하는지를 나타내는 명세, 즉 사전조건과 사후조건이 필요하다.
먼저 간단한 프로그램의 명세를 직접 작성해 보자.

**퀴즈.** 다음 각 프로그램의 명세를 호어 트리플로 작성하라. 프로그램이 어떤 일을 하는지 알려 주는
쓸모 있는 명세를 찾아보자. 4번과 5번의 `m`은 임의로 택해 고정한 자연수, 즉 매개변수다.

1.
```
X := 2;
Y := X + X
```

2.
```
X := X + 1;
Y := X + 1
```

3.
```
if (X ≤ Y) {
  skip
} else {
  Z := X;
  X := Y;
  Y := Z
}
```

4.
```
X := m;
Y := X + X
```

5.
```
X := m;
Z := 0;
while (X ≠ 0) {
  X := X - 2;
  Z := Z + 1
}
```

## 단언문을 붙인 프로그램

호어 논리의 매력은 프로그램의 구문을 그대로 따라 증명을 구성할 수 있다는 데 있다. 증명의 구조가
프로그램의 구조와 정확히 일치한다.

프로그램의 각 명령에 적절한 단언문을 붙이면 세부 계산을 생략하고도 호어 논리 증명의 핵심을
기록할 수 있다.

이렇게 단언문을 붙인 프로그램에는 프로그램이 올바른 이유까지 담긴다.

다음 프로그램을 보자.

```
X := m;
Z := p;
while (X ≠ 0) {
  Z := Z - 1;
  X := X - 1
}
```

이 프로그램의 명세를 호어 트리플로 쓰는 한 가지 방법은 다음과 같다.

```
{{ True }}
X := m;
Z := p;
while (X ≠ 0) {
  Z := Z - 1;
  X := X - 1
}
{{ Z = p - m }}
```

여기서 매개변수 `m`과 `p`는 임의로 택해 고정한 수를 뜻한다. Lean에서는 둘 다 `Nat` 타입의
변수다. Lean이 검사하는 코드에서 `Nat` 값을 Imp 식으로 쓰려면 `X := ~(Aexp.num m)`처럼 숫자 식으로
감싸야 한다. 이런 예시에서는 간단히 `X := m`이라고 쓴다.

다음은 이 명세의 증명을 프로그램에 단언문으로 적어 넣은 것이다.

```
{{ True }} ↠
{{ m = m }}
  X := m
                     {{ X = m }} ↠
                     {{ X = m ∧ p = p }};
  Z := p
                     {{ X = m ∧ Z = p }} ↠
                     {{ Z - X = p - m }};
  while (X ≠ 0) do
                     {{ Z - X = p - m ∧ X ≠ 0 }} ↠
                     {{ (Z - 1) - (X - 1) = p - m }}
    Z := Z - 1
                     {{ Z - (X - 1) = p - m }};
    X := X - 1
                     {{ Z - X = p - m }}
  end
{{ Z - X = p - m ∧ ¬ (X ≠ 0) }} ↠
{{ Z = p - m }}
```

구체적으로는 프로그램 코드 사이사이에 단언문을 넣는다. 단언문이 여러 개 이어지는 곳에서는 `↠`로
구분하기도 한다.

이 표기에는 호어 논리 증명이 압축되어 있다. 각 명령의 앞뒤에 붙은 단언문은 그 부분에서 호어 논리
규칙으로 증명해야 할 트리플을 나타낸다. 개별 증명을 어떻게 연결해야 전체 프로그램의 증명이
되는지는 프로그램 자체의 구조가 알려 준다.

목표는 이렇게 작성한 프로그램의 검증을 대부분 자동화하는 것이다. 다만 검증하려면 먼저 주어진
명세에 맞는 증명을 찾아야 하며, 그러려면 어디에 어떤 단언문을 붙일지 알아야 한다. 루프 불변식을
찾는 일을 제외하면 이 과정은 거의 기계적으로 진행할 수 있다. 이 절에서는 루프가 없거나 불변식이
단순한 짧은 프로그램 몇 개에 직접 단언문을 붙여 본다. 더 복잡한 루프 불변식을 찾는 방법은 이
장의 뒷부분에서 다룬다.

### 예제: 두 값 맞바꾸기

다음 프로그램은 임시 변수 없이 덧셈과 뺄셈으로 두 변수의 값을 맞바꾼다.

```
X := X + Y;
Y := X - Y;
X := X - Y
```

프로그램이 실제로 `X`와 `Y`를 맞바꾼다는 사실은 다음처럼 단언문을 붙여 증명할 수 있다.

```
(1)    {{ X = m ∧ Y = n }} ↠
(2)    {{ (X + Y) - ((X + Y) - Y) = n ∧ (X + Y) - Y = m }}
         X := X + Y
(3)                     {{ X - (X - Y) = n ∧ X - Y = m }};
         Y := X - Y
(4)                     {{ X - Y = n ∧ Y = m }};
         X := X - Y
(5)    {{ X = n ∧ Y = m }}
```

단언문은 다음 순서로 작성한다.

- 먼저 단언문이 없는 프로그램, 즉 번호가 없는 줄에서 시작한다.
- 프로그램 전체의 명세인 사전조건 (1)과 사후조건 (5)를 적는다. 사후조건 (5)에서 `X`와 `Y`의
  초깃값을 가리킬 수 있도록 사전조건에서 매개변수 `m`과 `n`을 사용한다.
- (5)에서 시작해 (2)까지 거꾸로 올라간다. 대입문을 지날 때마다 사후조건에 나오는 대입 대상
  변수를 대입문 오른쪽의 식으로 치환하면 사전조건을 얻는다. 예를 들어 (5)의 `X`를 `X - Y`로 바꾸면
  (4)가 되고, (4)의 `Y`를 `X - Y`로 바꾸면 (3)이 된다.
- 마지막으로 간단한 대수 계산을 통해 (1)이 (2)를 함의하는지 확인한다. 그러면 (1)에서 (2)로
  넘어갈 때 귀결 규칙을 올바르게 적용했다는 사실이 증명된다.

### 예제: 간단한 조건문

다음은 조건문에 단언문을 붙인 간단한 예다.

```
(1)   {{ True }}
        if (X ≤ Y) then
(2)                    {{ True ∧ X ≤ Y }} ↠
(3)                    {{ (Y - X) + X = Y ∨ (Y - X) + Y = X }}
          Z := Y - X
(4)                    {{ Z + X = Y ∨ Z + Y = X }}
        else
(5)                    {{ True ∧ ¬(X ≤ Y) }} ↠
(6)                    {{ (X - Y) + X = Y ∨ (X - Y) + Y = X }}
          Z := X - Y
(7)                    {{ Z + X = Y ∨ Z + Y = X }}
        end
(8)   {{ Z + X = Y ∨ Z + Y = X }}
```

다음 순서로 단언문을 채운다.

- 프로그램 전체의 사전조건 (1)과 사후조건 (8)부터 적는다.
- `hoare_if` 규칙의 형태에 맞춰 사후조건 (8)을 (4)와 (7)에 복사한다. 사전조건 (1)에 분기 조건을
  논리곱으로 연결하면 (2), 그 조건의 부정을 연결하면 (5)가 된다.
- 대입 규칙을 적용해 (4)의 `Z`를 `Y - X`로 바꾸면 (3)을 얻는다. 마찬가지로 (7)의 `Z`를 `X - Y`로
  바꾸면 (6)을 얻는다.
- 마지막으로 (2)가 (3)을, (5)가 (6)을 함의하는지 확인한다. 두 경우 모두 분기 조건에서 얻은 `X`와
  `Y`의 대소 관계가 중요하다. `X ≤ Y`이면 `Y`에서 `X`를 빼고 다시 `X`를 더한 결과가 `Y`이므로
  (3)의 첫 번째 선택지가 참이다. 마찬가지로 `¬ (X ≤ Y)`이면 `X`에서 `Y`를 빼고 다시 `Y`를 더한
  결과가 `X`이므로 (6)의 두 번째 선택지가 참이다. 자연수 `n`과 `m`에 대해 `n - m + m = n`이 항상
  성립하는 것은 아니다. 예를 들어 `3 - 5 + 5 = 5`다.

### 연습문제: 별 2개, 표준, 선택 (if_minus_plus_reloaded)

선택 문제지만, 뒤에 나오는 필수 문제 `if_minus_plus_correct`를 풀기 전에 연습하기 좋다.

다음 프로그램의 빈칸에 올바른 단언문을 채워 보자.

```
{{ True }}
  if (X ≤ Y) then
            {{                         }} ↠
            {{                         }}
    Z := Y - X
            {{                         }}
  else
            {{                         }} ↠
            {{                         }}
    Y := X + Z
            {{                         }}
  end
{{ Y = X + Z }}
```

각 `↠`가 성립하는 이유를 짧게 설명하라.

### 예제: 값을 0까지 줄이기

다음 `while` 루프는 `True`만으로도 루프 불변식이 충분하다.

```
(1)    {{ True }}
         while (X ≠ 0) do
(2)                  {{ True ∧ X ≠ 0 }} ↠
(3)                  {{ True }}
           X := X - 1
(4)                  {{ True }}
         end
(5)    {{ True ∧ ¬(X ≠ 0) }} ↠
(6)    {{ X = 0 }}
```

단언문은 다음 순서로 작성한다.

- 프로그램 전체의 사전조건 (1)과 사후조건 (6)에서 시작한다.
- `hoare_while` 규칙에 맞춰 (1)을 (4)에 그대로 옮긴다. (1)과 루프 조건의 논리곱이 (2)이고, (1)과
  루프 조건의 부정의 논리곱이 (5)다.
- 최종 사후조건 (6)은 (5)와 구문상 다르므로 둘 사이에 함의 표시를 넣는다.
- (4)에 대입 규칙을 적용해 치환하면 바로 (3)을 얻는다.
- (2)와 (3) 사이에도 함의 표시를 넣는다.

마지막으로 두 함의가 실제로 성립하는지 확인한다. 둘 다 바로 알 수 있다.

### 예제: 나눗셈

루프를 간단히 검증하는 예를 하나 더 보자.

다음 Imp 프로그램은 매개변수 `m`을 `n`으로 나눈 정수 몫과 나머지를 계산한다.

```
X := m;
Y := 0;
while (n ≤ X) {
  X := X - n;
  Y := Y + 1
}
```

`m`과 `n`에 구체적인 수를 넣고 실행하면, 프로그램이 종료될 때 `X`에는 `m`을 `n`으로 나눈
나머지가, `Y`에는 몫이 들어 있다.

이 프로그램의 명세를 쓰려면 `m`을 `n`으로 나눈 나머지 `X`와 몫 `Y`가 `n * Y + X = m ∧ X < n`을
만족한다는 점을 떠올리면 된다.

이 예에서는 불변식을 쉽게 찾을 수 있다. 첫 번째 조건 `n * Y + X = m`이 바로 루프 불변식이므로,
이를 기준으로 단언문을 채우면 된다.

```
 (1)  {{ True }} ↠
 (2)  {{ n * 0 + m = m }}
        X := m
 (3)                     {{ n * 0 + X = m }};
        Y := 0
 (4)                     {{ n * Y + X = m }};
        while (n ≤ X) do
 (5)                     {{ n * Y + X = m ∧ n ≤ X }} ↠
 (6)                     {{ n * (Y + 1) + (X - n) = m }}
          X := X - n
 (7)                     {{ n * (Y + 1) + X = m }};
          Y := Y + 1
 (8)                     {{ n * Y + X = m }}
        end
 (9)  {{ n * Y + X = m ∧ ¬ (n ≤ X) }} ↠
(10)  {{ n * Y + X = m ∧ X < n }}
```

(4), (5), (8), (9)는 불변식과 루프 조건에서 기계적으로 얻는다. (8)에서 대입 규칙을 거꾸로
적용하면 (7)을 거쳐 (6)에 이른다. (4)에서 (3), (2)로 올라갈 때도 같은 규칙을 쓴다.

단언문을 다 채웠으니 귀결 규칙을 적용한 곳만 확인하면 된다. (1)이 (2)를, (5)가 (6)을, (9)가
(10)을 함의하는 이유는 다음과 같다.

- (1) ↠ (2): 간단한 대수 계산으로 성립한다.
- (5) ↠ (6): `n ≤ X`이므로 (6)의 뺄셈에서 음수가 0으로 잘리지 않는다. 따라서 (6)의 왼쪽을
  `n * Y + n + X - n`으로 다시 쓰고 `n`을 소거하면 (5)의 첫 번째 등식을 얻는다.
- (9) ↠ (10): `¬ (n ≤ X)`이면 `X < n`이다. 기본적인 대소 관계만으로 확인할 수 있다.

따라서 이 프로그램에 붙인 단언문은 모두 타당하다.

이 프로그램은 `n`이 `0`이 아닐 때만 종료한다. 하지만 증명에는 영향이 없다. 호어 트리플은 끝나지
않는 실행에 대해 아무것도 주장하지 않기 때문이다.

### 단언문을 붙인 프로그램에서 형식 증명으로

단언문으로 기록한 비형식 증명에서 호어 논리 규칙에 대응하는 Lean 정리를 따라가면 원칙적으로 형식
증명을 쉽게 얻을 수 있다. 다만 실제로 쓰다 보면 증명이 길어지고 손이 많이 간다.

다음 증명에서는 `ValidHoareTriple`의 정의를 한 번도 펼치지 않는다. 이제는 호어 규칙만으로
프로그램에 관해 추론하는 것이 목표이기 때문이다.
-/

def reduceToZero : Com :=
  imp {
    while (X ≠ 0) {
      X := X - 1
    }
  }

theorem reduce_to_zero_correct' :
    {{ True }} reduceToZero {{ X = 0 }} := by
  -- 먼저 사후조건을 while 규칙에 맞는 형태로 바꾼다.
  apply hoare_consequence_post
  · apply hoare_while
    -- 루프 본문이 불변식을 보존한다. `hoare_asgn`을 적용할 수 있도록 사전조건을 바꾼다.
    · apply hoare_consequence_pre
      · apply hoare_asgn
      -- 자명한 함의 (2) ↠ (3)
      · intro st _
        exact trivial
  -- 불변식과 루프 조건의 부정에서 사후조건이 따라온다. (5) ↠ (6)
  · intro st h
    simpa using h

/-!
`Hoare` 장에서는 단언문이 등장하는 증명을 자동화하려고 `assertion_auto`라는 전술을 만들었다.

이 장의 나머지 증명에서는 이 전술을 `verify_assertion`이라는 이름으로 쓴다. 세부 구현을 모두 이해할
필요는 없다. 먼저 `↠`와 치환을 펼치고, `simp`로 단언문과 맵 조회, Imp 식의 평가를 단순화한다. 그런
다음 남은 산술 목표를 `lia`에 맡긴다. 목표를 끝까지 증명하지 못하면 전술은 실패한다.
-/

macro "verify_assertion" : tactic =>
  `(tactic| assertion_auto)

/-!
이 전술을 쓰면 `reduceToZero`도 쉽게 검증할 수 있다.
-/

theorem reduce_to_zero_correct''' :
    {{ True }} reduceToZero {{ X = 0 }} := by
  apply hoare_consequence_post
  apply hoare_while
  all_goals verify_assertion

/-!
이 예에서 보듯이 단언문이 붙어 있으면 형식 증명의 주요 단계를 프로그램에서 곧바로 읽어 낼 수
있다. 다음 절에서는 이 과정까지 자동화한다.

## 단언문을 붙인 프로그램의 형식화

지금까지 쓴 표기법은 호어 트리플을 프로그램 위에 드러내는 방법이다. 명령 사이에 단언문을 충분히
넣어 두면, 트리플의 타당성을 확인하는 일은 몇 가지 논리·대수 계산으로 한 단언문이 다른 단언문을
함의함을 보이는 일로 줄어든다.

이 절에서는 이 표기법 자체를 형식화하고, 프로그램에 붙인 단언문이 타당한지 확인하는 일도 대부분
자동화할 수 있음을 보인다.

### 구문

먼저 Imp 명령의 구문을 확장해 단언문을 안에 넣을 수 있게 한다. 이렇게 넣은 단언문을 장식(decoration)이라고
하고, 장식을 붙인 명령의 타입을 `DCom`이라고 부른다.

`DCom`을 정의할 때 단언문을 어디에 넣을지는 조금 생각해 볼 문제다. 가장 간단한 방법은 다음처럼
모든 `DCom`에 사전조건과 사후조건을 하나씩 붙이는 것이다.
-/

namespace DComFirstTry

inductive DCom where
  | skip (pre : Assertion)
  | seq (pre : Assertion) (first : DCom)
      (middle : Assertion)
      (second : DCom) (post : Assertion)
  | asgn (x : Ident) (a : Aexp) (post : Assertion)
  | cond (pre : Assertion) (b : Bexp)
      (thenPre : Assertion) (thenBranch : DCom)
      (elsePre : Assertion) (elseBranch : DCom)
      (post : Assertion)
  | whileDo (pre : Assertion) (b : Bexp)
      (bodyPre : Assertion) (body : DCom)
      (bodyPost : Assertion) (post : Assertion)
  | strengthenPre (pre : Assertion) (body : DCom)
  | weakenPost (body : DCom) (post : Assertion)

end DComFirstTry

/-!
하지만 이러면 같은 단언문이 반복되어 프로그램이 지나치게 길어진다. 간단한 `skip;skip`조차
다음처럼 써야 한다.

```
{{p}} ({{p}} skip {{p}}) ; ({{p}} skip {{p}}) {{p}}
```

각 `skip` 앞뒤에 사전조건과 사후조건을 쓰고, 세미콜론 앞뒤에도 같은 조건을 다시 쓰게 된다.

두 명령을 차례로 실행할 때 첫 번째 명령의 사후조건은 대개 두 번째 명령의 사전조건과 같다. 따라서
모든 명령에 양쪽 조건을 다 쓰면 같은 단언문이 중복된다.

이 중복을 피하기 위해 형식 구문에서는 될 수 있는 한 사전조건을 생략하고 사후조건만 명령에
넣는다.

**skip 명령** `skip`에는 사후조건만 붙인다.

```
skip {{ q }}
```

사전조건은 이 명령을 사용하는 쪽에서 제공한다. 다른 구문에서도 마찬가지로 각 명령에는 사후조건을
넣고, 사전조건은 그 명령이 놓인 문맥에서 받는다.

**순차 실행** `d₁ ; d₂`에는 단언문을 추가할 필요가 없다. 왜일까? `d₂`의 사후조건은 전체 `d₁;d₂`의
사후조건이 되고, `d₁`의 사후조건은 `d₂`의 사전조건이 되기 때문이다.

**대입문** `X := a`에는 사후조건만 붙인다.

```
X := a {{ q }}
```

**조건문** `if (b) then d₁ else d₂ end`에는 명령 전체의 사후조건과 각 분기의 사전조건을 붙인다.

```
if (b) then {{ p₁ }} d₁ else {{ p₂ }} d₂ end {{ q }}
```

**루프** `while (b) do d end`에는 최종 사후조건과 본문의 사전조건을 붙인다.

```
while (b) do {{ p }} d end {{ q }}
```

`d`에 들어 있는 사후조건이 루프 불변식이 된다.

**함의** `↠`는 사전조건에 붙일 수도 있고,

```
↠ {{ p }} d
```

사후조건에도 붙일 수 있다.

```
d ↠ {{ q }}
```

앞의 경우에는 문맥이 제공할 사전조건이 하나 더 필요하다. 뒤의 경우에는 `d`에 이미 들어 있는
사후조건을 사용한다.

이를 모두 모으면 단언문을 붙인 명령의 형식 구문은 다음과 같다.
-/

inductive DCom where
  | skip (post : Assertion)
  | seq (first second : DCom)
  | asgn (x : Ident) (a : Aexp) (post : Assertion)
  | cond (b : Bexp)
      (thenPre : Assertion) (thenBranch : DCom)
      (elsePre : Assertion) (elseBranch : DCom)
      (post : Assertion)
  | whileDo (b : Bexp) (bodyPre : Assertion) (body : DCom)
      (post : Assertion)
  | pre (pre : Assertion) (body : DCom)
  | post (body : DCom) (post : Assertion)

/-!
장식을 붙인 명령의 표기는 별도 구문 범주 `dcom`에 두었으므로 일반 Imp 명령의 구문과 함께 쓸 수 있다.
`dcom { ... }`이라고 쓴 항의 타입은 `DCom`이다. 일반 Imp 명령과 달리 조건문과 루프에는
중괄호 대신 `then`/`else`/`end`와 `do`/`end`를 쓴다.

세미콜론은 `↠`보다 강하게 결합한다. 따라서 `d₁; d₂ ↠ {{ q }}`는 순차 실행 전체의 사후조건을
약화한다. 순차 실행 중간에 함의를 넣으려면 `(d₁ ↠ {{ q }}); d₂`나 `d₁; (↠ {{ q }} d₂)`처럼 괄호로
묶어야 한다. 이 장의 비형식적인 예시에서는 이 괄호를 생략했다.

#### 장식을 붙인 명령의 표기

다음 두 코드 블록의 세부 사항은 건너뛰어도 된다. 첫 번째는 표기를 읽어 들이고, 두 번째는 Lean이
장식을 붙인 명령을 같은 표기로 출력하게 한다.
-/

declare_syntax_cat dcom

syntax:max "(" dcom ")" : dcom
syntax:max "skip" " {{" term "}}" : dcom
syntax:max ident " := " imp_aexp " {{" term "}}" : dcom
syntax:20 dcom:21 ";" ppDedent(ppLine dcom:20) : dcom
syntax:max "if " "(" imp_bexp ")" ppHardSpace "then" ppLine
  "{{" term "}}" ppLine dcom ppDedent(ppLine "else") ppLine
  "{{" term "}}" ppLine dcom ppDedent(ppLine "end") ppLine
  "{{" term "}}" : dcom
syntax:max "while " "(" imp_bexp ")" ppHardSpace "do" ppLine
  "{{" term "}}" ppLine dcom ppDedent(ppLine "end") ppLine
  "{{" term "}}" : dcom
syntax:5 "↠" " {{" term "}}" ppLine dcom:0 : dcom
syntax:5 dcom:6 ppLine "↠" " {{" term "}}" : dcom

syntax:min "dcom" ppHardSpace "{" ppLine dcom
  ppDedent(ppLine "}") : term

macro_rules
  | `(dcom { $s }) => do
    let stx ← match s with
      | `(dcom| ($body:dcom)) => `(dcom { $body })
      | `(dcom| skip {{ $q }}) => `(DCom.skip ({{ $q }}))
      | `(dcom| $x:ident := $a:imp_aexp {{ $q }}) =>
        `(DCom.asgn $x (aexp { $a }) ({{ $q }}))
      | `(dcom| $d₁:dcom; $d₂:dcom) =>
        `(DCom.seq (dcom { $d₁ }) (dcom { $d₂ }))
      | `(dcom|
          if ($b:imp_bexp) then
            {{ $p₁ }}
            $d₁:dcom
          else
            {{ $p₂ }}
            $d₂:dcom
          end
            {{ $q }}) =>
        `(DCom.cond (bexp { $b })
          ({{ $p₁ }}) (dcom { $d₁ })
          ({{ $p₂ }}) (dcom { $d₂ })
          ({{ $q }}))
      | `(dcom|
          while ($b:imp_bexp) do
            {{ $p }}
            $body:dcom
          end
            {{ $q }}) =>
        `(DCom.whileDo (bexp { $b }) ({{ $p }})
          (dcom { $body }) ({{ $q }}))
      | `(dcom| ↠ {{ $p }} $body:dcom) =>
        `(DCom.pre ({{ $p }}) (dcom { $body }))
      | `(dcom| $body:dcom ↠ {{ $q }}) =>
        `(DCom.post (dcom { $body }) ({{ $q }}))
      | _ => Lean.Macro.throwUnsupported
    return Imp.Elab.withSourceInfoOf s stx

namespace DCom.Delab

open Lean PrettyPrinter Delaborator SubExpr Parenthesizer
  Imp.Elab Imp.Delab

@[category_parenthesizer «dcom»]
def dcom.parenthesizer : CategoryParenthesizer := fun prec => do
  maybeParenthesize `dcom false wrapParens prec <|
    parenthesizeCategoryCore `dcom prec
where
  wrapParens (stx : Syntax) : Syntax := Unhygienic.run do
    let stxInfo := SourceInfo.fromRef stx
    let stx := stx.setInfo .none
    let pstx ← `(dcom| ($(⟨stx⟩)))
    return pstx.raw.setInfo stxInfo

def getAssnBody (stx : Term) : Term :=
  withSourceInfoOf (canonical := false) stx <| Unhygienic.run do
    match stx with
    | `({{ $p }}) => return p
    | _ => return stx

private def getDCom? (stx : Term) : Option (TSyntax `dcom) :=
  match stx with
  | `(dcom { $d:dcom }) =>
      some <| withSourceInfoOf (canonical := false) stx d
  | _ => none

@[app_unexpander DCom.skip]
def unexpandSkip : Unexpander
  | `($_ $q) => `(dcom { skip {{ $(getAssnBody q) }} })
  | _ => throw ()

@[app_unexpander DCom.asgn]
def unexpandAsgn : Unexpander
  | `($_ $x:ident $a $q) =>
      `(dcom { $x:ident := $(getAexp a) {{ $(getAssnBody q) }} })
  | _ => throw ()

@[app_unexpander DCom.seq]
def unexpandSeq : Unexpander
  | `($_ $first $second) => do
      let some first := getDCom? first | throw ()
      let some second := getDCom? second | throw ()
      `(dcom { $first; $second })
  | _ => throw ()

@[app_unexpander DCom.cond]
def unexpandCond : Unexpander
  | `($_ $b $thenPre $thenBranch $elsePre $elseBranch $post) => do
      let some thenBranch := getDCom? thenBranch | throw ()
      let some elseBranch := getDCom? elseBranch | throw ()
      `(dcom {
        if ($(getBexp b)) then
          {{ $(getAssnBody thenPre) }}
          $thenBranch
        else
          {{ $(getAssnBody elsePre) }}
          $elseBranch
        end
          {{ $(getAssnBody post) }}
      })
  | _ => throw ()

@[app_unexpander DCom.whileDo]
def unexpandWhileDo : Unexpander
  | `($_ $b $bodyPre $body $post) => do
      let some body := getDCom? body | throw ()
      `(dcom {
        while ($(getBexp b)) do
          {{ $(getAssnBody bodyPre) }}
          $body
        end
          {{ $(getAssnBody post) }}
      })
  | _ => throw ()

@[app_unexpander DCom.pre]
def unexpandPre : Unexpander
  | `($_ $pre $body) => do
      let some body := getDCom? body | throw ()
      `(dcom { ↠ {{ $(getAssnBody pre) }} $body })
  | _ => throw ()

@[app_unexpander DCom.post]
def unexpandPost : Unexpander
  | `($_ $body $post) => do
      let some body := getDCom? body | throw ()
      `(dcom { $body ↠ {{ $(getAssnBody post) }} })
  | _ => throw ()

end DCom.Delab

/-!
간단한 예를 두 개 보자.
-/

def dec0 : DCom :=
  dcom { skip {{ True }} }

def dec1 : DCom :=
  dcom {
    while (true) do
      {{ True }}
      skip {{ True }}
    end
      {{ True }}
  }

/-!
이 표기 뒤에 있는 항을 완전히 정교화한 형태로 보려면 `#check`나 `#print` 명령 앞에
`set_option pp.all true in`을 붙인다.
-/

set_option pp.all true in
#print dec1
-- ==>
-- def dec1 : DCom :=
-- DCom.whileDo (Bexp.bool Bool.true) (fun (st : State) => True) (DCom.skip fun (st : State) => True) fun (st : State) =>
--   True

/-!
단언문을 쓸 때 주의할 점이 하나 있다. 비형식적인 예시에서는 `X ≠ 0`이라고 자유롭게 쓴다. 그런데
단언문 표기 `{{ ... }}`는 `=`, `≤`, `<`, `∧`, `∨`, `¬`처럼 정해진 연산자 아래에서만 상태에서 변수의
값을 찾고, `≠`는 여기에 들어 있지 않다. 따라서 Lean 코드에는 `¬ X = 0`이라고 써야 한다. `{{ X ≠ 0 }}`은
변수의 이름인 문자열 `X`와 숫자를 비교하는 식이 되어 정교화에 실패한다.
-/

sf_expect_failure_in
  example : Assertion := {{ X ≠ 0 }}

/-!
양쪽에 모두 변수를 쓰면 Lean이 받아들이므로 더 위험하다. `{{ Y ≠ X }}`는 두 변수의 이름이 다르다는
뜻이 되어 항상 참이다.
-/

example : ({{ Y ≠ X }}) = fun _ : State => "Y" ≠ "X" := rfl

example : ({{ ¬ Y = X }}) = fun st : State => ¬ st[Y] = st[X] := rfl

/-!
루프나 조건문의 조건에 쓰는 `≠`는 Imp 구문에 들어 있으므로 `while (X ≠ 0)`은 뜻한 그대로 동작한다.

프로그램 맨 앞에 올 최초의 사전조건까지 담기 위해 `Decorated`라는 타입을 도입한다.
-/

structure Decorated where
  pre : Assertion
  body : DCom

/-!
다음은 `X`를 `0`까지 감소시키는 `Decorated` 프로그램이다. `pre` 필드의 단언문은
괄호로 감싸야 한다. 괄호가 없으면 Lean은 뒤에 오는 내용을 호어 트리플의 명령으로 읽으려 한다.
-/

def decWhile : Decorated where
  pre := ({{ True }})
  body := dcom {
    while (X ≠ 0) do
      {{ True ∧ ¬ X = 0 }}
      X := X - 1 {{ True }}
    end
      {{ True ∧ X = 0 }}
    ↠ {{ X = 0 }}
  }

/-!
`DCom`에서 단언문을 모두 지우면 원래의 `Com`을 쉽게 얻을 수 있다.
-/

def DCom.erase (d : DCom) : Com :=
  match d with
  | .skip _ => .skip
  | .seq d₁ d₂ => .seq d₁.erase d₂.erase
  | .asgn x a _ => .asgn x a
  | .cond b _ d₁ _ d₂ _ => .cond b d₁.erase d₂.erase
  | .whileDo b _ body _ => .whileDo b body.erase
  | .pre _ body => body.erase
  | .post body _ => body.erase

def Decorated.erase (dec : Decorated) : Com :=
  dec.body.erase

example :
    decWhile.erase =
      (imp {
        while (X ≠ 0) {
          X := X - 1
        }
      }) := by
  rfl

/-!
참고로 `DCom.erase`의 패턴 매칭에는 `dcom { ... }` 대신 생성자를 쓴다. 이 표기의 매크로는 항을 만드는
용도이므로 `dcom { skip {{ q }} }` 같은 패턴을 쓰면 Lean이 잘못된 패턴이라며 거부한다. 장식을 붙인
명령을 만들 때는 생성자를 직접 써도 되고 이 표기를 써도 된다.

프로그램에 붙은 단언문에서 전체 사전조건과 사후조건을 꺼내는 일도 간단하다.
-/

@[simp]
def Decorated.precondition (dec : Decorated) : Assertion :=
  dec.pre

/-!
여기에 붙인 `@[simp]` 속성을 보자.

이 속성을 붙이면 Lean은 함수를 정의하는 등식을 `simp` 집합의 규칙으로 쓴다. 이 등식은 `Hoare` 장에서
직접 작성한 `validHoareTriple_def`나 `Assertion.subst_apply`와 같은 형태다. 어떤 등식인지는 출력해
확인할 수 있다.
-/

#print equations Decorated.precondition

-- ==> equations:
-- @[backward_defeq] theorem Decorated.precondition.eq_1 : ∀ (dec : Decorated), dec.precondition = dec.pre

/-!
이어지는 정의에도 `@[simp]`를 붙인다.
-/

@[simp]
def DCom.postcondition (d : DCom) : Assertion :=
  match d with
  | .skip q => q
  | .seq _ d₂ => d₂.postcondition
  | .asgn _ _ q => q
  | .cond _ _ _ _ _ q => q
  | .whileDo _ _ _ q => q
  | .pre _ body => body.postcondition
  | .post _ q => q

@[simp]
def Decorated.postcondition (dec : Decorated) : Assertion :=
  dec.body.postcondition

example : decWhile.precondition = {{ True }} := by
  funext st
  rfl

example : decWhile.postcondition = {{ X = 0 }} := by
  funext st
  rfl

/-!
### 검증 조건 추출하기

이제 단언문을 붙인 프로그램을 정의했으니, 그 프로그램이 올바르다는 말의 의미를 호어 트리플의
타당성으로 표현할 수 있다.
-/

def Decorated.OuterTripleValid (dec : Decorated) : Prop :=
  ValidHoareTriple dec.precondition dec.erase
    dec.postcondition

/-!
예를 들어 `decWhile`에 대해 이 정의를 펼치면 다음과 같다.
-/

example : decWhile.OuterTripleValid =
    {{ True }}
      while (X ≠ 0) {
        X := X - 1
      }
    {{ X = 0 }} := by
  rfl

/-!
프로그램 전체를 감싸는 호어 트리플은 `Prop`이다. 따라서 이 트리플이 타당함을 보이려면 그 명제를
증명해야 한다.

그 증명은 프로그램 곳곳의 단언문에서 증명해야 할 조건을 뽑아내는 것으로 시작한다.

이렇게 얻은 조건을 흔히 검증 조건이라고 한다. 각 조건을 확인하면 단언문들이 해당 위치의 명령과
서로 들어맞고, 따라서 전체 트리플이 타당하다는 것을 보일 수 있기 때문이다.

`DCom.VerificationConditions`는 단언문이 붙은 명령 `d`와 사전조건 `p`를 받아 하나의 명제를
돌려준다. 이 명제를 증명하면 다음 트리플이

```
{{p}} d.erase {{d.postcondition}}
```

타당하다는 결론을 얻는다.

이 함수는 `d`의 구조를 따라가며 다음 조건들을 모아 하나의 큰 논리곱을 만든다.

- 각 명령의 형태에 맞는 국소 일관성 검사
- 명령 안의 단언문과 바깥 사전조건이 요구하는 단언문 사이를 잇는 함의 `↠`. 이는 귀결 규칙을
  적용하는 단계에 해당한다.

#### 국소 일관성

**skip 명령** `skip {{q}}`는 `p ↠ q`가 성립하면 사전조건 `p`에 대해 국소적으로 일관된다.

`d₁`과 `d₂`의 **순차 실행**이 `p`에 대해 국소적으로 일관되려면 다음 조건을 만족해야 한다.

1. `d₁`이 `p`에 대해 국소적으로 일관된다.
2. `d₂`가 `d₁`의 사후조건에 대해 국소적으로 일관된다.

**대입문** `X := a {{q}}`는 `p ↠ q [X ↦ a]`가 성립하면 사전조건 `p`에 대해 국소적으로 일관된다.

**조건문** `if (b) then {{p₁}} d₁ else {{p₂}} d₂ end {{q}}`가 사전조건 `p`에 대해 국소적으로
일관되려면 다음 조건을 만족해야 한다.

3번과 4번은 각각 `d₁`이 `p₁`에 대해, `d₂`가 `p₂`에 대해 국소적으로 일관된다는 뜻이다.

**루프** `while (b) do {{q}} d end {{r}}`가 사전조건 `p`에 대해 국소적으로 일관되려면 다음 조건을
만족해야 한다.

4번은 `d`가 `q`에 대해 국소적으로 일관된다는 뜻이다.

앞에 단언문을 하나 더 붙인 명령 `↠ {{q}} d`가 사전조건 `p`에 대해 국소적으로 일관되려면 다음
조건이 성립해야 한다.

2번은 `d`가 `q`에 대해 국소적으로 일관된다는 뜻이다.

뒤에 단언문을 하나 더 붙인 명령 `d ↠ {{q}}`가 사전조건 `p`에 대해 국소적으로 일관되려면 다음
조건이 성립해야 한다.

1번은 `d`가 `p`에 대해 국소적으로 일관된다는 뜻이다.

#### 검증 조건 생성

이제 단언문이 붙은 명령을 읽어, 모든 단언문이 국소적으로 일관된다는 명제를 만드는 검증 조건
생성기를 작성할 수 있다.

단언문을 붙인 명령의 사전조건은 바깥에서 오므로 검증 조건 생성기는 `DCom`과 주어진 사전조건을
인자로 받는다.
-/

@[simp]
def DCom.VerificationConditions
    (p : Assertion) (d : DCom) : Prop :=
  match d with
  | .skip q =>
      p ↠ q
  | .seq d₁ d₂ =>
      d₁.VerificationConditions p ∧
      d₂.VerificationConditions d₁.postcondition
  | .asgn x a q =>
      p ↠ {{ q [x ↦ a] }}
  | .cond b p₁ d₁ p₂ d₂ q =>
      ({{ p ∧ b }} ↠ p₁) ∧
      ({{ p ∧ ¬ b }} ↠ p₂) ∧
      (d₁.postcondition ↠ q) ∧
      (d₂.postcondition ↠ q) ∧
      d₁.VerificationConditions p₁ ∧
      d₂.VerificationConditions p₂
  | .whileDo b bodyPre body q =>
      -- 본문의 사후조건은 루프 불변식인 동시에 첫 번째 반복의 사전조건이다.
      (p ↠ body.postcondition) ∧
      ({{ body.postcondition ∧ b }} ↠ bodyPre) ∧
      ({{ body.postcondition ∧ ¬ b }} ↠ q) ∧
      body.VerificationConditions bodyPre
  | .pre p' body =>
      (p ↠ p') ∧ body.VerificationConditions p'
  | .post body q =>
      body.VerificationConditions p ∧
      (body.postcondition ↠ q)

/-!
다음 정리는 `DCom.VerificationConditions`가 올바른 검증 조건을 생성한다는 것을 보인다.
증명에서는 각 명령을 다룰 때 그 명령에 해당하는 호어 논리 규칙을 사용한다.
-/

theorem verification_correct (d : DCom) (p : Assertion)
    (hvc : d.VerificationConditions p) :
    ValidHoareTriple p d.erase d.postcondition := by
  induction d generalizing p with
    simp only [DCom.VerificationConditions, DCom.erase,
      DCom.postcondition] at hvc ⊢
  -- `dcom` 구문에서 `skip`은 예약어이므로 `«skip»`처럼 감싸서 쓴다.
  | «skip» q =>
    apply hoare_consequence_pre
    · apply hoare_skip
    · exact hvc
  | seq d₁ d₂ ih₁ ih₂ =>
    obtain ⟨h₁, h₂⟩ := hvc
    apply hoare_seq
    · apply ih₂; exact h₂
    · apply ih₁; exact h₁
  | asgn x a q =>
    apply hoare_consequence_pre
    · apply hoare_asgn
    · exact hvc
  | cond b p₁ d₁ p₂ d₂ q ih₁ ih₂ =>
    obtain ⟨hpre₁, hpre₂, hd₁, hd₂, hthen, helse⟩ := hvc
    specialize ih₁ p₁ hthen
    specialize ih₂ p₂ helse
    apply hoare_if
    · apply hoare_consequence
      · exact ih₁
      · exact hpre₁
      · exact hd₁
    · apply hoare_consequence
      · exact ih₂
      · exact hpre₂
      · exact hd₂
  | whileDo b bodyPre body q ih =>
    obtain ⟨hpre, hbody, hpost, hd⟩ := hvc
    apply hoare_consequence
    · apply hoare_while
      apply hoare_consequence_pre
      · apply ih; exact hd
      · exact hbody
    · exact hpre
    · exact hpost
  | pre p' body ih =>
    obtain ⟨hp, hd⟩ := hvc
    apply hoare_consequence_pre
    · apply ih; exact hd
    · exact hp
  | post body q ih =>
    obtain ⟨hd, hq⟩ := hvc
    apply hoare_consequence_post
    · apply ih; exact hd
    · exact hq

/-!
이제 프로그램 전체를 검증한다는 말의 의미를 정의할 수 있다.
-/

@[simp]
def Decorated.VerificationConditions
    (dec : Decorated) : Prop :=
  dec.body.VerificationConditions dec.pre

/-!
이 정의에서 이 절의 핵심 정리가 나온다.
-/

theorem verification_conditions_correct (dec : Decorated)
    (hvc : dec.VerificationConditions) :
    dec.OuterTripleValid := by
  exact verification_correct dec.body dec.pre hvc

/-!
### 검증 자동화 확장하기

`DCom.VerificationConditions`가 만들어 내는 명제는 꽤 크지만, 논리곱으로 묶인 조건 중에는 바로
증명할 수 있는 것이 많다.

다음 증명은 `decWhile`의 검증 조건을 펼친 데서 멈추기 때문에 일부러 실패하게 두었다. 그 뒤의 주석에
증명하지 못하고 남은 목표를 적었다.
-/

sf_expect_failure_in
  example : decWhile.VerificationConditions := by
    rw [Decorated.VerificationConditions, decWhile]
    simp only [DCom.VerificationConditions,
      DCom.postcondition]
-- ==> unsolved goals
-- ⊢ (({{True}} ↠ {{True}}) ∧
--       ({{True ∧ bexp {X ≠ 0} }} ↠ {{True ∧ ¬X = 0}}) ∧
--         ({{True ∧ ¬bexp {X ≠ 0} }} ↠ {{True ∧ X = 0}}) ∧ ({{True ∧ ¬X = 0}} ↠ {{True [X ↦ X - 1]}})) ∧
--     ({{True ∧ X = 0}} ↠ {{X = 0}})

/-!
다행히 `verify_assertion`은 대개 이 조건들의 대부분을, 때로는 전부를 증명해 준다. 다만 전술이 장식을
볼 수 있도록 프로그램의 이름을 먼저 펼쳐야 한다.
-/

example : decWhile.VerificationConditions := by
  simp only [decWhile]
  verify_assertion

/-!
전체 검증을 자동화하는 전술 `verify`를 정의한다. `verification_conditions_correct`로 검증 조건을
추출한 뒤 `verify_assertion`의 절차로 가능한 만큼 증명한다. `verify_assertion`과 달리 증명하지 못한
조건이 있어도 실패하지 않고 목표로 남겨 두므로, 직접 생각해야 하는 그 부분만 손으로 마무리하면 된다.
운이 좋으면 아무것도 남지 않는다.

다음 네 가지 단순화 보조정리를 추가하면 이 과정이 더 수월해진다. 이 정리들은 조건문과 루프의
조건에서 생기는 `Bexp.eval` 등식을 원래 산술식에 대한 부등식으로 바꿔 `lia`가 다룰 수 있게 한다.
전술의 단순화 규칙에서 `Bexp.eval_le`와 `Bexp.eval_gt`는 제외한다. 이 둘이 `Bexp.eval` 식을 먼저
고쳐 쓰면 네 보조정리를 적용할 형태가 사라질 수 있기 때문이다.
-/

theorem Bexp.eval_le_true {st : State} {a₁ a₂ : Aexp} :
    (Bexp.le a₁ a₂).eval st = true ↔ a₁.eval st ≤ a₂.eval st := by
  simp

theorem Bexp.eval_le_false {st : State} {a₁ a₂ : Aexp} :
    (Bexp.le a₁ a₂).eval st = false ↔ ¬ a₁.eval st ≤ a₂.eval st := by
  simp

theorem Bexp.eval_gt_true {st : State} {a₁ a₂ : Aexp} :
    (Bexp.gt a₁ a₂).eval st = true ↔ a₁.eval st > a₂.eval st := by
  simp

theorem Bexp.eval_gt_false {st : State} {a₁ a₂ : Aexp} :
    (Bexp.gt a₁ a₂).eval st = false ↔ ¬ a₁.eval st > a₂.eval st := by
  simp

macro "verify" : tactic =>
  `(tactic|
    (apply verification_conditions_correct;
     simp +decide [-Bexp.eval_le, -Bexp.eval_gt,
       Bexp.eval_le_true, Bexp.eval_le_false,
       Bexp.eval_gt_true, Bexp.eval_gt_false,
       assertImplies_def, assertIff_def,
       validHoareTriple_def, Assertion.subst_def];
     all_goals and_intros;
     all_goals try lia))

/-!
다음은 `decWhile`이 올바르다는 최종 형식 증명이다.
-/

theorem dec_while_correct : decWhile.OuterTripleValid := by
  simp only [decWhile]
  verify

/-!
앞에서 덧셈과 뺄셈으로 두 값을 교환했던 예제도 같은 방식으로 단언문을 붙여 형식화할 수 있다.
-/

def swapDec (m n : Nat) : Decorated where
  pre := ({{ X = m ∧ Y = n }})
  body := dcom {
    ↠ {{ (X + Y) - ((X + Y) - Y) = n ∧ (X + Y) - Y = m }}
    X := X + Y {{ X - (X - Y) = n ∧ X - Y = m }};
    Y := X - Y {{ X - Y = n ∧ Y = m }};
    X := X - Y {{ X = n ∧ Y = m }}
  }

theorem swap_correct (m n : Nat) :
    (swapDec m n).OuterTripleValid := by
  simp only [swapDec]
  verify

/-!
이 프로그램에는 변수가 두 개 나오므로 `X`에 대입해도 `Y`는 바뀌지 않는다는 사실이 증명에 필요하다. 이
사실이 `TotalMap.update_neq`다. `simp`가 자동으로 사용하는 이 정리는 그 자체로 연습문제이므로, 아직
풀지 않았다면 `#print axioms swap_correct`의 결과에 `sorryAx`가 나온다. 변수를 둘 이상 쓰는 뒤의
프로그램들도 마찬가지다. `TotalMap.update_neq`를 증명하면 이 의존성은 사라진다.
-/

/-!
앞에서 두 수의 차를 음이 아닌 값으로 구했던 프로그램도 다음처럼 형식화한다.
-/

def positiveDifferenceDec : Decorated where
  pre := ({{ True }})
  body := dcom {
    if (X ≤ Y) then
      {{ True ∧ X ≤ Y }}
      ↠ {{ (Y - X) + X = Y ∨ (Y - X) + Y = X }}
      Z := Y - X {{ Z + X = Y ∨ Z + Y = X }}
    else
      {{ True ∧ ¬ X ≤ Y }}
      ↠ {{ (X - Y) + X = Y ∨ (X - Y) + Y = X }}
      Z := X - Y {{ Z + X = Y ∨ Z + Y = X }}
    end
      {{ Z + X = Y ∨ Z + Y = X }}
  }

theorem positive_difference_correct :
    positiveDifferenceDec.OuterTripleValid := by
  simp only [positiveDifferenceDec]
  verify

/-!
### 연습문제: 별 2개, 표준, 특히 유용 (if_minus_plus_correct)

다음은 앞에서 본 `if_minus_plus`에 단언문을 붙일 자리만 표시해 둔 것이다. `sorry`를 모두 적절한
단언문으로 바꾸고 증명을 완성하라. 앞의 예제와 비슷한 방법으로 풀 수 있다.
-/

def ifMinusPlusDec : Decorated where
  pre := ({{ True }})
  body := dcom {
    if (X ≤ Y) then
      {{ sorry }}
      ↠ {{ sorry }}
      Z := Y - X {{ sorry }}
    else
      {{ sorry }}
      ↠ {{ sorry }}
      Y := X + Z {{ sorry }}
    end
      {{ Y = X + Z }}
  }

theorem if_minus_plus_correct :
    ifMinusPlusDec.OuterTripleValid := by
  sorry

/-!
### 연습문제: 별 2개, 표준, 선택 (div_mod_outer_triple_valid)

앞의 나눗셈 프로그램에 적절한 단언문을 채워 넣어라.
-/

def divModDec (a b : Nat) : Decorated where
  pre := ({{ True }})
  body := dcom {
    ↠ {{ sorry }}
    X := ~(Aexp.num a) {{ sorry }};
    Y := 0 {{ sorry }};
    while (~(Aexp.num b) ≤ X) do
      {{ sorry }}
      ↠ {{ sorry }}
      X := X - ~(Aexp.num b) {{ sorry }};
      Y := Y + 1 {{ sorry }}
    end
      {{ sorry }}
    ↠ {{ sorry }}
  }

theorem div_mod_outer_triple_valid (a b : Nat) :
    (divModDec a b).OuterTripleValid := by
  sorry

/-!
## 루프 불변식 찾기

프로그램 전체의 사전조건과 사후조건을 정하고 나면, 호어 논리로 검증할 때 아이디어가 필요한
부분은 적절한 루프 불변식을 찾는 일이다. 그 이유는 수학적 귀납법에서 적절한 귀납 명제를 정하기
어려운 이유와 같다.

- 루프 불변식을 강화하면 본문의 사후조건을 증명할 때 더 강한 가정을 쓸 수 있다. 하지만 그
  사후조건 자체도 강해지므로 증명해야 할 내용이 늘어난다.
- 마찬가지로 귀납 가설을 강화하면 귀납 단계에서 더 강한 가정을 쓸 수 있다. 그만큼 귀납적으로
  증명할 명제도 강해져 증명이 어려워진다.

이 절에서는 예제와 연습문제를 통해 루프 불변식을 찾는 방법을 살펴본다.

### 예제: 하나씩 줄여 뺄셈하기

다음 프로그램은 `X`와 `Y`를 함께 하나씩 줄여 `Y`의 값에서 `X`의 값을 뺀다. 주어진 사전조건과
사후조건을 기준으로 이 프로그램을 검증해 보자.

```
{{ X = m ∧ Y = n }}
  while (X ≠ 0) {
    Y := Y - 1;
    X := X - 1
  }
{{ Y = n - m }}
```

먼저 루프 불변식 `Inv`를 찾아야 한다. 다만 처음부터 불변식을 결정할 필요는 없다. `Inv`를
미지수로 남겨 두고 프로그램의 끝에서 처음으로 거슬러 올라가며 국소 일관성 규칙을 적용하면 증명의
골격부터 만들 수 있다.

그렇게 얻은 골격은 다음과 같다.

```
(1)    {{ X = m ∧ Y = n }}  ↠                  (a)
(2)    {{ Inv }}
         while (X ≠ 0) do
(3)              {{ Inv ∧ X ≠ 0 }}  ↠          (c)
(4)              {{ Inv [X ↦ X-1] [Y ↦ Y-1] }}
           Y := Y - 1
(5)              {{ Inv [X ↦ X-1] }};
           X := X - 1
(6)              {{ Inv }}
         end
(7)    {{ Inv ∧ ¬ (X ≠ 0) }}  ↠                (b)
(8)    {{ Y = n - m }}
```

이 골격을 보면 올바른 `Inv`가 만족해야 할 세 가지 조건을 알 수 있다.

- (a) 루프의 사전조건으로부터 도출할 수 있을 만큼 약해야 한다. 즉 (1)이 (2)를 함의해야 한다.
- (b) 루프가 끝났을 때 프로그램의 사후조건을 도출할 만큼 강해야 한다. 즉 (7)이 (8)을 함의해야
  한다.
- (c) 루프 조건이 참일 때 본문을 한 번 실행해도 보존되어야 한다. 즉 (3)이 (4)를 함의해야 한다.

이 세 조건은 지금 살펴보는 프로그램이나 명세에만 해당하지 않는다. 어떤 루프 불변식이든 모두
만족해야 한다.

세 조건을 모두 만족하는 루프 불변식은 후보를 조금씩 고쳐 가며 찾을 수 있다. 먼저 직관이나 경험을
바탕으로 불변식 후보를 하나 정하고 세 조건을 차례로 검사한다. 어느 조건에서 실패했는지 살펴보면
후보를 어떻게 고쳐야 할지 단서를 얻을 수 있다. 새 후보로 같은 과정을 반복한다.

앞에서 값을 0까지 줄이는 단순한 루프에서는 불변식으로 `True`만으로 충분했다. 여기서도 통할까?
앞서 작성한 프로그램 골격에서 `Inv` 자리에 `True`를 넣어 보자.

```
(1)    {{ X = m ∧ Y = n }} ↠                   (a - OK)
(2)    {{ True }}
         while (X ≠ 0) do
(3)                   {{ True ∧ X ≠ 0 }} ↠     (c - OK)
(4)                   {{ True }}
           Y := Y - 1
(5)                   {{ True }};
           X := X - 1
(6)                   {{ True }}
         end
(7)    {{ True ∧ ¬(X ≠ 0) }} ↠                 (b - WRONG!)
(8)    {{ Y = n - m }}
```

(a)와 (c)는 바로 성립하지만 (b)는 거짓이다. (7)의 `True ∧ X = 0`으로부터 (8)의 `Y = n - m`이
따라오지 않기 때문이다. 두 단언문은 서로 관련이 없으므로 반례도 쉽게 찾을 수 있다. 예를 들어
`Y = X = m = 0`이고 `n = 1`인 경우를 보자.

(b)를 만족시키려면 사후조건 (8)을 도출할 수 있도록 불변식을 강화해야 한다. 먼저 사후조건 자체를
불변식으로 삼아 보자. 위 골격의 `Inv`에 `Y = n - m`을 넣고 (a)부터 (c)까지 다시 확인한다.

```
(1)    {{ X = m ∧ Y = n }} ↠                       (a - WRONG!)
(2)    {{ Y = n - m }}
         while (X ≠ 0) do
(3)                     {{ Y = n - m ∧ X ≠ 0 }} ↠  (c - WRONG!)
(4)                     {{ Y - 1 = n - m }}
           Y := Y - 1
(5)                     {{ Y = n - m }};
           X := X - 1
(6)                     {{ Y = n - m }}
         end
(7)    {{ Y = n - m ∧ ¬(X ≠ 0) }} ↠                (b - OK)
(8)    {{ Y = n - m }}
```

이번에는 (b)가 바로 성립하지만 (a)와 (c)가 성립하지 않는다. (a)가 성립하려면 (1)의
`X = m ∧ Y = n`이 (2)의 `Y = n - m`을 함의해야 한다. `Y`를 `n`으로 바꾸면 임의의 `m`, `n`에 대해
`n = n - m`을 보여야 하는데, `m = n = 1`만 넣어도 거짓이다. (c)에서는 `n - m - 1 = n - m`이
필요하지만 `n = 1`, `m = 0`이면 성립하지 않는다. 즉 `Y = n - m`은 루프가 끝날 때만 성립할 뿐
시작할 때나 매 반복에서 유지되지 않으므로 올바른 불변식이 아니다.

루프가 도는 동안 `Y`는 계속 바뀌지만 `m`과 `n`은 그대로다. 따라서 이들을 단순히 같다고 놓은
단언문이 불변식이 되기 어려운 것도 자연스럽다.

루프가 종료되면 `X`가 `0`이므로 그때는 (8)과 동치이고, `X`가 0이 아닌 동안에도 성립하도록 (7)을
일반화해 보자. `X`가 `0`이 될 때까지 `X`와 `Y`는 함께 1씩 줄어든다. 가령 처음에 `X = 2`, `Y = 5`라면
한 번 반복한 뒤에는 `X = 1`, `Y = 4`가 되고, 두 번 반복하면 `X = 0`, `Y = 3`이 되어 멈춘다.
그동안 `Y`와 `X`의 차이는 한 번도 바뀌지 않았다. 처음에 `Y = n`, `X = m`이니 그 차이는 줄곧
`n - m`이다. 이번에는 `Inv`에 `Y - X = n - m`을 넣어 보자.

```
(1)    {{ X = m ∧ Y = n }} ↠                           (a - OK)
(2)    {{ Y - X = n - m }}
         while (X ≠ 0) do
(3)                    {{ Y - X = n - m ∧ X ≠ 0 }} ↠   (c - OK)
(4)                    {{ (Y - 1) - (X - 1) = n - m }}
           Y := Y - 1
(5)                    {{ Y - (X - 1) = n - m }};
           X := X - 1
(6)                    {{ Y - X = n - m }}
         end
(7)    {{ Y - X = n - m ∧ ¬(X ≠ 0) }} ↠                (b - OK)
(8)    {{ Y = n - m }}
```

이제 (a), (b), (c)가 모두 성립한다. (c)를 확인하려면 `X ≠ 0`일 때 `Y - X = (Y - 1) - (X - 1)`임을
보이면 된다. 이는 그 가정을 만족하는 모든 자연수 `X`와 `Y`에 대해 성립한다.

단언문을 모두 채운 프로그램은 다음과 같다.
-/

def subtractSlowlyDec (m n : Nat) : Decorated where
  pre := ({{ X = m ∧ Y = n }})
  body := dcom {
    ↠ {{ Y - X = n - m }}
    while (X ≠ 0) do
      {{ Y - X = n - m ∧ ¬ X = 0 }}
      ↠ {{ (Y - 1) - (X - 1) = n - m }}
      Y := Y - 1 {{ Y - (X - 1) = n - m }};
      X := X - 1 {{ Y - X = n - m }}
    end
      {{ Y - X = n - m ∧ X = 0 }}
    ↠ {{ Y = n - m }}
  }

theorem subtract_slowly_outer_triple_valid (m n : Nat) :
    (subtractSlowlyDec m n).OuterTripleValid := by
  simp only [subtractSlowlyDec]
  verify

/-!
### 연습문제: 별 2개, 표준 (slow_assignment)

`X`에 들어 있는 수를 `Y`에 대입하는 우회적인 방법이 있다. `Y`를 `0`으로 초기화한 뒤, `X`가 `0`이
될 때까지 `X`를 하나 줄일 때마다 `Y`를 하나 늘린다. 다음 프로그램에 단언문을 채우고 올바름을
증명하라. 증명은 매우 간단하다.
-/

def slowAssignmentDec (m : Nat) : Decorated where
  pre := ({{ X = m }})
  body := dcom {
    Y := 0 {{ sorry }};
    (↠ {{ sorry }}
      while (X ≠ 0) do
        {{ sorry }}
        ↠ {{ sorry }}
        X := X - 1 {{ sorry }};
        (↠ {{ sorry }}
          Y := Y + 1 {{ sorry }})
      end
        {{ sorry }}
      ↠ {{ Y = m }})
  }

theorem slow_assignment (m : Nat) :
    (slowAssignmentDec m).OuterTripleValid := by
  sorry

/-!
### 예제: 홀짝 판별

다음은 Daniel Cristofani가 제안한 방법으로, `X`에 처음 저장된 값이 홀수인지 짝수인지 구한다.

```
{{ X = m }}
  while (2 ≤ X) {
    X := X - 2
  }
{{ X = parity m }}
```

명세에 쓰인 `parity` 함수는 Lean에서 다음처럼 정의한다.
-/

def parity : Nat → Nat
  | 0 => 0
  | 1 => 1
  | Nat.succ (Nat.succ n) => parity n

/-!
임의의 `m`에 대해 `m = parity m`이 성립하지 않으므로 사후조건은 루프가 시작될 때부터 성립하지
않는다. 따라서 사후조건 자체를 불변식으로 쓸 수는 없다. 다른 불변식을 찾기 위해 루프가 하는 일을
보자. 매번 `X`를 `2`씩 줄이므로 `X`의 홀짝성은 바뀌지 않는다. `X`의 초깃값은 `m`이니 `X`와 `m`의
홀짝성은 계속 같다. 이를 `parity X = parity m`이라는 불변식으로 쓰면 다음과 같이 단언문을 채울
수 있다.

```
{{ X = m }} ↠                                       (a - OK)
{{ parity X = parity m }}
  while (2 ≤ X) do
               {{ parity X = parity m ∧ 2 ≤ X }} ↠  (c - OK)
               {{ parity (X-2) = parity m }}
    X := X - 2
               {{ parity X = parity m }}
  end
{{ parity X = parity m ∧ ¬(2 ≤ X) }} ↠              (b - OK)
{{ X = parity m }}
```

이 불변식은 (a), (b), (c)를 모두 만족한다. (b)는 `X < 2`이면 `parity X = X`라는 사실에서
따라온다. `parity`의 정의를 보면 바로 확인할 수 있다. (c)는 `2 ≤ X`일 때
`parity X = parity (X-2)`라는 사실을 이용한다.

### 연습문제: 별 3개, 표준, 선택 (parity)

위에서 비형식적으로 단언문을 붙인 프로그램을 형식 구문으로 옮겨 올바름을 증명하라.

힌트: 불변식은 여러 가지로 잡을 수 있다. 특히 증명이 간단한 후보는 `parity X = parity m`이다.
Lean에서는 단언문 안의 Imp 변수에 보통 함수를 바로 적용할 수 있으므로
`{{ parity X = parity m }}`이라고 쓰면 된다.
-/

def parityDec (m : Nat) : Decorated where
  pre := ({{ X = m }})
  body :=
    let inv : Assertion :=
      sorry
    let guardedInv : Assertion :=
      sorry
    let bodyPre : Assertion :=
      sorry
    let exit : Assertion :=
      sorry
    let post : Assertion :=
      fun st => st[X] = parity m
    dcom {
    ↠ {{ inv }}
    while (2 ≤ X) do
      {{ guardedInv }}
      ↠ {{ bodyPre }}
      X := X - 2 {{ inv }}
    end
      {{ exit }}
    ↠ {{ post }}
  }

/-!
제시한 불변식을 사용한다면 다음 두 보조정리가 도움이 될 수 있다.
-/

theorem parity_ge_2 (x : Nat) (h : 2 ≤ x) :
    parity (x - 2) = parity x := by
  cases x with
  | zero => rfl
  | succ x =>
    cases x with
    | zero => lia
    | succ x =>
      -- 양변을 계산하면 모두 `parity x`가 된다.
      rfl

theorem parity_lt_2 (x : Nat) (h : ¬ 2 ≤ x) :
    parity x = x := by
  cases x with
  | zero => rfl
  | succ x =>
    cases x with
    | zero => rfl
    | succ x => lia

theorem parity_outer_triple_valid (m : Nat) :
    (parityDec m).OuterTripleValid := by
  sorry

/-!
### 예제: 제곱근 찾기

다음 프로그램은 단순한 반복으로 `X`의 정수 제곱근을 구한다.

```
{{ X=m }}
  Z := 0;
  while ((Z+1)*(Z+1) ≤ X) {
    Z := Z+1
  }
{{ Z*Z≤m ∧ m<(Z+1)*(Z+1) }}
```

앞에서처럼 사후조건을 루프 불변식 후보로 정하고 단언문을 붙여 보자.

```
(1)  {{ X=m }} ↠                (a - second conjunct of (2) WRONG!)
(2)  {{ 0*0 ≤ m ∧ m<(0+1)*(0+1) }}
        Z := 0
(3)            {{ Z*Z ≤ m ∧ m<(Z+1)*(Z+1) }};
        while ((Z+1)*(Z+1) ≤ X) do
(4)            {{ Z*Z≤m ∧ m<(Z+1)*(Z+1)
                         ∧ (Z+1)*(Z+1)≤X }} ↠          (c - WRONG!)
(5)            {{ (Z+1)*(Z+1)≤m ∧ m<((Z+1)+1)*((Z+1)+1) }}
          Z := Z+1
(6)            {{ Z*Z≤m ∧ m<(Z+1)*(Z+1) }}
        end
(7)  {{ Z*Z≤m ∧ m<(Z+1)*(Z+1) ∧ ¬((Z+1)*(Z+1)≤X) }} ↠      (b - OK)
(8)  {{ Z*Z≤m ∧ m<(Z+1)*(Z+1) }}
```

이번에는 (a)와 (c)가 모두 실패한다. (c)를 보면 (4)의 두 번째 조건과 (5)의 첫 번째 조건이 거의
같지만, (4)에는 `X`가, (5)에는 `m`이 나온다. 이 프로그램은 `X`에 값을 대입하지 않으므로 `X=m`은 항상
성립한다. (1)에서 얻은 이 정보를 불변식에 포함하면 된다.

(8)의 두 번째 조건도 불변식 자체에 넣을 필요가 없다. `X=m`이면 루프 조건의 부정, 즉 (7)의 세
번째 조건에서 그 결론을 얻을 수 있다. 그만큼 불변식을 단순하게 만들 수 있다.

이번에는 루프 불변식으로 `X=m ∧ Z*Z ≤ m`을 써 보자.

```
{{ X=m }} ↠                                       (a - OK)
{{ X=m ∧ 0*0 ≤ m }}
  Z := 0
             {{ X=m ∧ Z*Z ≤ m }};
  while ((Z+1)*(Z+1) ≤ X) do
             {{ X=m ∧ Z*Z≤m ∧ (Z+1)*(Z+1)≤X }} ↠  (c - OK)
             {{ X=m ∧ (Z+1)*(Z+1)≤m }}
    Z := Z + 1
             {{ X=m ∧ Z*Z≤m }}
  end
{{ X=m ∧ Z*Z≤m ∧ ¬((Z+1)*(Z+1)≤X) }} ↠            (b - OK)
{{ Z*Z≤m ∧ m<(Z+1)*(Z+1) }}
```

이제는 (a), (b), (c)를 모두 쉽게 확인할 수 있다.

루프가 어떤 변수의 값을 읽기만 하는 경우가 있다. 프로그램이나 명세가 이 변수를 참조하지만 루프는
그 값을 바꾸지 않는다. 이럴 때에는 값이 그대로라는 사실을 루프 불변식에 명시해야 하는 경우가
많다.

### 연습문제: 별 3개, 표준, 선택 (sqrt)

위에서 비형식적으로 단언문을 붙인 프로그램을 형식 구문으로 옮겨 올바름을 증명하라.

힌트: 루프 불변식으로 `Z*Z`가 항상 `X` 이하임을 보장해야 한다.
-/

def sqrtDec (m : Nat) : Decorated where
  pre := ({{ X = m }})
  body := dcom {
    ↠ {{ sorry }}
    Z := 0 {{ sorry }};
    while ((Z + 1) * (Z + 1) ≤ X) do
      {{ sorry }}
      ↠ {{ sorry }}
      Z := Z + 1 {{ sorry }}
    end
      {{ sorry }}
    ↠ {{ Z * Z ≤ m ∧ m < (Z + 1) * (Z + 1) }}
  }

theorem sqrt_correct (m : Nat) :
    (sqrtDec m).OuterTripleValid := by
  sorry

/-!
### 예제: 제곱하기

다음은 덧셈을 반복해 `X`의 제곱을 구하는 프로그램이다.

```
{{ X = m }}
  Y := 0;
  Z := 0;
  while (Y ≠ X) {
    Z := Z + X;
    Y := Y + 1
  }
{{ Z = m*m }}
```

먼저 이 루프는 `X`를 읽기만 하고 값을 바꾸지 않는다. 앞의 예처럼 이런 경우에는 `X = m`을
불변식에 넣는 것이 좋다. 사후조건도 불변식의 출발점이 될 때가 많으므로 둘을 합친
`Z = m*m ∧ X = m`을 후보로 놓아 보자.

```
{{ X = m }} ↠                                    (a - WRONG)
{{ 0 = m*m ∧ X = m }}
  Y := 0
               {{ 0 = m*m ∧ X = m }};
  Z := 0
               {{ Z = m*m ∧ X = m }};
  while (Y ≠ X) do
               {{ Z = m*m ∧ X = m ∧ Y ≠ X }} ↠   (c - WRONG)
               {{ Z+X = m*m ∧ X = m }}
    Z := Z + X
               {{ Z = m*m ∧ X = m }};
    Y := Y + 1
               {{ Z = m*m ∧ X = m }}
  end
{{ Z = m*m ∧ X = m ∧ ¬(Y ≠ X) }} ↠               (b - OK)
{{ Z = m*m }}
```

`Z = m*m` 때문에 (a)와 (c)가 실패한다. `Z`는 `0`에서 시작해 `m*m`까지 커지므로 처음부터 `m*m`일
수는 없다. 한 번 반복하면 `Z = m`, 두 번 반복하면 `Z = 2*m`이고, 마지막에 `Z = m*m`이 된다. 반복
횟수를 세는 변수가 `Y`이므로 새로운 불변식 후보는 `Z = Y*m ∧ X = m`이다.

```
{{ X = m }} ↠                                     (a - OK)
{{ 0 = 0*m ∧ X = m }}
  Y := 0
                {{ 0 = Y*m ∧ X = m }};
  Z := 0
                {{ Z = Y*m ∧ X = m }};
  while (Y ≠ X) do
                {{ Z = Y*m ∧ X = m ∧ Y ≠ X }} ↠   (c - OK)
                {{ Z+X = (Y+1)*m ∧ X = m }}
    Z := Z + X
                {{ Z = (Y+1)*m ∧ X = m }};
    Y := Y + 1
                {{ Z = Y*m ∧ X = m }}
  end
{{ Z = Y*m ∧ X = m ∧ ¬(Y ≠ X) }} ↠                (b - OK)
{{ Z = m*m }}
```

이 불변식으로 바꾸면 세 조건을 모두 쉽게 확인할 수 있어 증명이 끝난다.

사후조건의 `Z = m*m`과 불변식의 `Z = Y*m`을 비교해 보자. 사후조건을 불변식으로 일반화할 때는
매개변수를 프로그램 변수로 바꾸거나 `m - Y`처럼 변수와 매개변수가 함께 들어간 식으로 바꾸어야 할
때가 많다.

### 연습문제: 별 4개, 고급 (factorial_correct)

`n!`은 `n`의 계승이다. 즉 `n! = 1*2*...*n`이다. Lean에서는 다음과 같이 재귀 함수로 정의할 수
있다.
-/

def fact : Nat → Nat
  | 0 => 1
  | Nat.succ n => Nat.succ n * fact n

#eval fact 5
-- ==> 120

/-!
먼저 변수 `X`의 초깃값에 대한 계승을 계산해 `Y`에 저장하는 Imp 프로그램 `factorial`을 작성하라.

방금 정의한 `factorial`과 `slowAssignmentDec`를 참고해 계승을 계산하는 프로그램에 단언문을
붙이고 `factorialDec`로 정의하라. 단언문 안에서는 `fact`처럼 일반적인 Lean 함수를 Imp 변수에
바로 적용할 수 있다.

빈칸을 채우고 정확성 증명을 마무리하라. 여기서 다루는 수는 자연수이므로 나눗셈과 뺄셈의 결과가
실수에서와 다를 수 있다. 가능하면 두 연산 모두 루프 불변식에서 피하는 것이 좋다.

이어서 `factorialDec`가 올바르다는 정리 `factorial_correct`를 쓰고 증명하라. 잘 작성했다면
`verify`를 적용한 뒤에는 두 하위 목표만 남는다. 둘 다 프로그램의 성질이 아니라 `fact`의 수학적
성질을 증명하는 문제다.

힌트: 두 하위 목표의 증명이 번거롭다면, Lean에서 계산을 다루기 쉽도록 단언문을 다시 쓸 수 있는지
생각해 보라. 예를 들어 `Nat`의 덧셈은 두 번째 인수를 따라 계산되므로 `1 + ...`보다 `... + 1`이 다루기
쉽다. `fact (n + 1)`은 펼쳐지지만 `fact (1 + n)`은 그대로 펼쳐지지 않는다.
-/

def factorialDec (m : Nat) : Decorated := sorry

/-!
루프를 어떻게 작성했는지에 따라 다음 사실이 도움이 될 수 있다.
-/

theorem fact_sub_one (m : Nat) (h : m ≠ 0) :
    m * fact (m - 1) = fact m := by
  sorry

theorem factorial_correct (m : Nat) :
    (factorialDec m).OuterTripleValid := by
  sorry

/-!
### 연습문제: 별 3개, 고급 (minimum_correct)

다음 프로그램에 단언문을 붙이고 올바름을 증명하라. `factorial`에서와 마찬가지로 자연수 연산,
특히 뺄셈을 다룰 때 주의하라.

Lean 함수는 단언문 안에서도 바로 적용할 수 있다. 예를 들어 `a`와 `b`의 최솟값은 `Nat.min a b`로
쓴다.
-/

def minimumDec (a b : Nat) : Decorated where
  pre := ({{ True }})
  body := dcom {
    ↠ {{ sorry }}
    X := ~(Aexp.num a) {{
      sorry
    }};
    Y := ~(Aexp.num b) {{
      sorry
    }};
    Z := 0 {{
      sorry
    }};
    while (X ≠ 0 ∧ Y ≠ 0) do
      {{ sorry }}
      ↠ {{ sorry }}
      X := X - 1 {{
        sorry
      }};
      Y := Y - 1 {{
        sorry
      }};
      Z := Z + 1 {{
        sorry
      }}
    end
      {{ sorry }}
    ↠ {{ Z = Nat.min a b }}
  }

theorem minimum_correct (a b : Nat) :
    (minimumDec a b).OuterTripleValid := by
  sorry

/-!
### 연습문제: 별 3개, 표준 (two_loops)

다음은 세 수를 더하는 꽤 비효율적인 방법이다.

```
X := 0;
Y := 0;
Z := c;
while (X ≠ a) {
  X := X + 1;
  Z := Z + 1
};
while (Y ≠ b) {
  Y := Y + 1;
  Z := Z + 1
}
```

다음 프로그램에 단언문을 채워 의도한 계산을 수행한다는 것을 보여라.
-/

def twoLoopsDec (a b c : Nat) : Decorated where
  pre := ({{ True }})
  body := dcom {
    ↠ {{ sorry }}
    X := 0 {{ sorry }};
    Y := 0 {{ sorry }};
    Z := ~(Aexp.num c) {{
      sorry
    }};
    (while (X ≠ ~(Aexp.num a)) do
      {{ sorry }}
      ↠ {{ sorry }}
      X := X + 1 {{
        sorry
      }};
      Z := Z + 1 {{ sorry }}
    end
      {{ sorry }}
    ↠ {{ sorry }});
    while (Y ≠ ~(Aexp.num b)) do
      {{ sorry }}
      ↠ {{ sorry }}
      Y := Y + 1 {{ sorry }};
      Z := Z + 1 {{ sorry }}
    end
      {{ sorry }}
    ↠ {{ Z = a + b + c }}
  }

theorem two_loops (a b c : Nat) :
    (twoLoopsDec a b c).OuterTripleValid := by
  sorry

/-!
### 연습문제: 별 4개, 표준, 선택 (dpow2)

다음 프로그램은 급수의 합 `1 + 2 + 2^2 + ... + 2^m = 2^(m+1) - 1`을 계산한다.

```
X := 0;
Y := 1;
Z := 1;
while (X ≠ m) {
  Z := 2 * Z;
  Y := Y + Z;
  X := X + 1
}
```

이 프로그램에 단언문을 붙이고 정확성을 증명하라.
-/

def pow2 : Nat → Nat
  | 0 => 1
  | Nat.succ n => 2 * pow2 n

def dpow2Dec (n : Nat) : Decorated where
  pre := ({{ True }})
  body := dcom {
    ↠ {{ sorry }}
    X := 0 {{
      sorry
    }};
    Y := 1 {{
      sorry
    }};
    Z := 1 {{
      sorry
    }};
    while (X ≠ ~(Aexp.num n)) do
      {{ sorry }}
      ↠ {{ sorry }}
      Z := 2 * Z {{
        sorry
      }};
      Y := Y + Z {{
        sorry
      }};
      X := X + 1 {{
        sorry
      }}
    end
      {{ sorry }}
    ↠ {{ Y = pow2 (n + 1) - 1 }}
  }

/-!
다음 보조정리들이 도움이 될 수 있다.
-/

theorem pow2_add_one (n : Nat) :
    pow2 (n + 1) = pow2 n + pow2 n := by
  simp only [pow2]
  lia

theorem one_le_pow2 (n : Nat) : 1 ≤ pow2 n := by
  induction n with
  | zero => constructor
  | succ n ih =>
    simp only [pow2]
    lia

/-!
정확성을 나타내는 주된 정리는 다음과 같다.
-/

theorem dpow2_down_correct (n : Nat) :
    (dpow2Dec n).OuterTripleValid := by
  sorry

/-!
### 연습문제: 별 2개, 고급, 선택 (fib_eqn)

피보나치 함수는 다음 식들로 결정된다.

```
fib 0 = 1
fib 1 = 1
fib (n + 2) = fib (n + 1) + fib n
```

마지막 식을 나머지 경우 전체와 `Nat.pred`로 단순하게 옮기면 Lean은 함수가 종료함을 증명하지 못한다.
-/

sf_expect_failure_in
  def fibNaive : Nat → Nat
    | 0 => 1
    | 1 => 1
    | n => fibNaive (Nat.pred n) + fibNaive (Nat.pred (Nat.pred n))
-- ==> fail to show termination for
--   fibNaive

/-!
패턴에서 `Nat.succ` 두 개를 직접 드러내면 구조적 재귀가 되어 Lean이 받아들인다.
-/

def fib : Nat → Nat
  | 0 => 1
  | Nat.succ 0 => 1
  | Nat.succ (Nat.succ n) => fib (Nat.succ n) + fib n

/-!
`fib`이 다음 등식을 만족함을 증명하라. 다음 연습문제에서 이 결과를 보조정리로 쓸 것이다.
-/

theorem fib_eqn (n : Nat) (h : n > 0) :
    fib n + fib (Nat.pred n) = fib (1 + n) := by
  sorry

/-!
### 연습문제: 별 4개, 고급, 선택 (fib)

다음 Imp 프로그램은 종료할 때 변수 `Y`에 `fib n`의 값을 남긴다.

```
X := 1;
Y := 1;
Z := 1;
while (X ≠ 1 + n) {
  T := Z;
  Z := Z + Y;
  Y := T;
  X := 1 + X
}
```

다음 `dfib`의 정의를 완성하고 아래 명세를 만족한다는 것을 증명하라.

```
{{ True }} dfib {{ Y = fib n }}
```

단언문 안에서도 Lean의 일반적인 함수 적용 문법을 쓸 수 있다. 잘 작성했다면 증명은 매우 짧다.
`T`는 보통의 정의이므로 `simp only [dfib, T]`처럼 `dfib`와 함께 펼쳐야 한다.
-/

def T : Ident := "T"

def dfib (n : Nat) : Decorated where
  pre := ({{ True }})
  body :=
    let init : Assertion :=
      sorry
    let afterX : Assertion :=
      sorry
    let afterY : Assertion :=
      sorry
    let inv : Assertion :=
      sorry
    let guardedInv : Assertion :=
      sorry
    let bodyPre : Assertion :=
      sorry
    let afterT : Assertion :=
      sorry
    let afterZ : Assertion :=
      sorry
    let afterYBody : Assertion :=
      sorry
    let exit : Assertion :=
      sorry
    dcom {
      ↠ {{ init }}
      X := 1 {{ afterX }};
      Y := 1 {{ afterY }};
      Z := 1 {{ inv }};
      while (X ≠ ~(Aexp.num (1 + n))) do
        {{ guardedInv }}
        ↠ {{ bodyPre }}
        T := Z {{ afterT }};
        Z := Z + Y {{ afterZ }};
        Y := T {{ afterYBody }};
        X := 1 + X {{ inv }}
      end
        {{ exit }}
      ↠ {{ Y = fib n }}
    }

theorem dfib_correct (n : Nat) :
    (dfib n).OuterTripleValid := by
  sorry

/-!
### 연습문제: 별 5개, 고급, 선택 (improve_dcom)

앞에서 정의한 형식 프로그램은 비형식적으로 단언문을 붙인 프로그램과 최대한 비슷하게 보이도록
설계했다. 이 제약을 없애면 최종 사후조건과 루프 불변식만 명시하고 나머지 단언문은 거의 모두
생략할 수 있다. 단언문을 최소화한 새 버전의 `DCom`을 정의하고 `verification_correct` 정리까지의
형식화를 이에 맞게 수정하라.
-/

namespace SparseAnnotations

end SparseAnnotations

/-!
## 최약 사전조건

어떤 사전조건은 다른 사전조건보다 더 많은 정보를 준다. 예를 들어 다음 호어 트리플을 보자.

```
{{ False }}  X := Y + 1  {{ X ≤ 5 }}
```

이 트리플은 타당하지만 프로그램을 언제 쓸 수 있는지는 알려 주지 않는다. 어떤 상태에서도
사전조건이 성립하지 않으므로 `X := Y + 1`을 실행해 사후조건 `X ≤ 5`을 얻을 수 있는 상황을
제시하지 못한다.

다음 트리플을 보자.

```
{{ Y ≤ 4 ∧ Z = 0 }}  X := Y + 1 {{ X ≤ 5 }}
```

이 사전조건은 쓸모가 있다. `Y ≤ 4 ∧ Z = 0`인 상태를 준비하면 명령을 실행한 뒤 사후조건이
성립한다. 하지만 `Z = 0`은 사후조건 `X ≤ 5`와 아무 관련이 없으므로 필요 이상으로 강한 조건이다.

이 명령에 가장 유용한 사전조건은 다음과 같다.

```
{{ Y ≤ 4 }}  X := Y + 1  {{ X ≤ 5 }}
```

단언문 `Y ≤ 4`를 사후조건 `X ≤ 5`에 대한 명령 `X := Y + 1`의 최약 사전조건이라고 한다. ‘가장 약하다’는 말은 ‘가장
만족시키기 쉽다’는 뜻이다. 최약 사전조건은 가능한 한 많은 상태를 허용한다.

`p`가 사후조건 `q`에 대한 명령 `c`의 최약 사전조건이려면 다음 두 가지를 만족해야 한다.

- `p`가 사전조건이다. 즉 `{{p}} c {{q}}`가 성립한다.
- `p`가 다른 어떤 사전조건보다 강하지 않다. 즉 `{{p'}} c {{q}}`이면 `p' ↠ p`이다.

최약 사전조건은 여러 식으로 쓸 수 있다. 앞에서 본 `Y ≤ 4`와 논리적으로 동치인 `Y < 5`,
`Y ≤ 2 * 2`도 같은 예제의 최약 사전조건이다. 명령 `c`와 사후조건 `q`가 같다면 두 최약 사전조건
`p`와 `p'`는 항상 논리적으로 동치다. 즉 `p ↞↠ p'`임을 쉽게 보일 수 있다.
-/

def IsWp (p : Assertion) (c : Com) (q : Assertion) : Prop :=
  ValidHoareTriple p c q ∧
  ∀ p' : Assertion, {{ p' }} c {{ q }} → p' ↠ p

theorem isWp_def {p : Assertion} {c : Com} {q : Assertion} :
    IsWp p c q ↔
      ValidHoareTriple p c q ∧
      ∀ p' : Assertion, {{ p' }} c {{ q }} → p' ↠ p := by
  rfl

/-!
### 연습문제: 별 1개, 표준, 선택 (wp)

다음 각 명령과 사후조건에 대한 최약 사전조건을 구하라.

1. `{{ ? }} skip {{ X = 5 }}`
2. `{{ ? }} X := Y + Z {{ X = 5 }}`
3. `{{ ? }} X := Y {{ X = Y }}`
4. `{{ ? }} if (X = 0) { Y := Z + 1 } else { Y := W + 2 } {{ Y = 5 }}`
5. `{{ ? }} X := 5 {{ X = 0 }}`
6. `{{ ? }} while (true) { X := 0 } {{ X = 0 }}`

### 연습문제: 별 3개, 고급, 선택 (is_wp)

`ValidHoareTriple`의 정의로 `Y ≤ 4`가 사후조건 `X ≤ 5`에 대한 명령 `X := Y + 1`의 최약
사전조건임을 형식적으로 증명하라.
-/

theorem is_wp_example :
    IsWp ({{ Y ≤ 4 }}) (imp {X := Y + 1})
      ({{ X ≤ 5 }}) := by
  sorry

/-!
### 연습문제: 별 2개, 고급, 선택 (hoare_asgn_weakest)

`hoare_asgn` 규칙의 사전조건이 최약 사전조건임을 보여라.
-/

theorem hoare_asgn_weakest
    (q : Assertion) (x : Ident) (a : Aexp) :
    IsWp ({{ q [x ↦ a] }}) (imp {x := a}) q := by
  sorry

/-!
### 연습문제: 별 2개, 고급, 선택 (hoare_havoc_weakest)

`Hoare` 장의 `himp_hoare` 연습문제에서 정의한 `havoc_pre` 함수가 최약 사전조건을 돌려준다는 것을
보여라.
-/

namespace HimpHoare2
open HimpHoare

theorem validHoareTriple_def' {P : Assertion} {c : HimpHoare.Com}
    {Q : Assertion} :
    HimpHoare.ValidHoareTriple P c Q ↔ ∀ {st st' : State},
      (st =[ c ]=> st') →
      P st →
      Q st' := by
  exact HimpHoare.validHoareTriple_def

theorem hoare_havoc_weakest (p q : Assertion) (x : Ident)
    (h : ValidHoareTriple p (Com.havoc x) q) :
    p ↠ havoc_pre x q := by
  sorry

end HimpHoare2
