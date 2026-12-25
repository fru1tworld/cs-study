import SoftwareFoundation.«05_VC».SumarraySemantics

/-!
# Verifiable C 입문

원문: https://softwarefoundations.cis.upenn.edu/vc-current/Verif_sumarray.html

## Verified Software Toolchain

이 장의 원서는 C 프로그램의 기능적 정확성을 증명하는 도구 모음인 Verified Software Toolchain(VST)을 소개한다. 다음 요소로
이루어진다.

  - 분리 논리에 기반한 _프로그램 논리_인 Verifiable C.
  - 이 프로그램 논리를 실제 프로그램에 적용할 때 사용하는 _증명 자동화 시스템_ VST-Floyd.
  - 기계로 검사한 건전성 증명. 프로그램에 대해 증명한 성질이 C 소스 언어의 연산 의미론을 따르는 모든 실행에서 실제로 성립한다고
    보장한다. 이 증명은 검증된 최적화 C 컴파일러 CompCert의 정확성 증명과 _합성_할 수 있어, 컴파일한 어셈블리 프로그램의
    동작까지 보장할 수 있다.

건전성 증명은 『_Program Logics for Certified Compilers_』 [Appel 2014](`ch21_Bib` 참조)에서 다룬다.

이 가운데 Lean에서 쓸 수 있는 것은 없다. 이 판에서는 C 프로그램과 그에 관한 추론을 그대로 소개하고, 증명은 프로그램의 Lean _모델_을
대상으로 한다. 따라서 아래 정리들은 Lean 함수에 관한 것이며 C 코드를 검증하지 않는다. 그래도 함수 명세와 루프 불변식, 루프가 요구하는
증명 의무처럼 호어 논리와 분리 논리의 핵심 개념은 이 과정에서 배울 수 있다.

## 이 교재를 읽는 방법

처음 두 장, 즉 이 장과 `ch02_Verif_reverse`는 배열의 합을 구하는 C 프로그램과 연결 리스트를 뒤집는 C 프로그램을 예로 들어 주요
개념을 하나씩 소개한다. 에디터에서 증명을 한 단계씩 따라가며 목표의 변화를 살펴보는 편이 이해하기 쉽다. 처음 두 장에는
연습문제가 없다.

이어지는 장들은 `ch09_Verif_hash`까지 _대부분_ 연습문제로 구성되어 있다. 직접 해 보는 것이 가장 좋은 학습 방법이므로 각 장에서 작은
C 프로그램 하나를 제시하고 독자가 직접 추론하도록 안내한다. 마지막 종합 연습문제는 외부 체이닝 방식의 해시 테이블이다.

## C 프로그램

다음은 배열의 합을 구하는 짧은 C 프로그램 `sumarray.c`다.

```c
#include <stddef.h>

unsigned sumarray(unsigned a[], int n) {
  int i; unsigned s;
  i=0;
  s=0;
  while (i<n) {
    s+=a[i];
    i++;
  }
  return s;
}

unsigned four[4] = {1,2,3,4};

int main(void) {
  unsigned int s;
  s = sumarray(four,4);
  return (int)s;
}
```

### 검증 절차

VST 같은 도구로 `sumarray.c` 같은 C 프로그램을 검증할 때는 먼저 소스 코드를 파싱해 _추상 구문 트리_를 만든다. 소스 프로그램을
나타내는 증명 보조기의 자료구조다. 명세와 증명은 이 트리를 대상으로 한다. 이 판에서는 그 대신 반복문을 손으로 Lean 함수로 옮긴다.
그래서 C 프로그램과 모델 사이에는 증명이 다루지 않는 간격이 있다.

검증은 보통 세 부분으로 이루어지며, 규모가 큰 프로그램이라면 각각을 별도의 파일에 둔다.

  - 함수형 모델. 흔히 증명 보조기의 함수로 작성한다.
  - API 명세.
  - 함수 본문의 정확성 증명. 함수마다 파일 하나를 둔다.
-/

namespace VC.Verif_sumarray

open VC.SumarraySemantics (Word Load ReadableAt sumWords LoopInvariant)

/-!
## 명세

### 함수형 모델

`sumarray.c`가 올바르다는 것이 무슨 뜻인지 말하려면 먼저 수열의 합을 구하는 _함수형 모델_을 작성한다. 정수 리스트의 모든 원소를
더하는 연산은 리스트 폴드(fold)로 표현할 수 있다.
-/

def sum_Z : List Int → Int := List.foldr (· + ·) 0

/-!
그런 다음 함수형 모델의 성질을 증명한다. 여기서는 두 리스트를 이어 붙였을 때 `sum_Z`의 결과가 어떻게 달라지는지 보인다.
-/

theorem sum_Z_app (a b : List Int) : sum_Z (a ++ b) = sum_Z a + sum_Z b := by
  induction a with
  | nil => simp [sum_Z]
  | cons x xs ih => simpa [sum_Z, Int.add_assoc] using congrArg (x + ·) ih

/-!
함수형 모델에서는 C 프로그램에서 쓰는 정수, 튜플, 수열과 연결할 수만 있다면 어떤 수학적 대상이든 자료형으로 사용할 수 있다. 수학적
정수 `Int`와 32비트 모듈러 정수(`SumarraySemantics`의 `Word`)는 특히 자주 쓰인다. 이 함수형 모델은 C 프로그램에 전혀 의존하지
않는다. 함수형 모델은 C 구현이 아니라 수학적 동작을 설명하므로 이렇게 독립적으로 작성하는 것이 일반적이고 바람직하다.

`SumarraySemantics`에는 32비트 값 리스트의 합을 구하는 함수형 모델 `sumWords`가 따로 있다. 두 모델은 서로 일치한다.
-/

theorem sumWords_eq_sum_Z (xs : List Word) :
    (sumWords xs : Int) = sum_Z (xs.map fun x => (x.val : Int)) := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    simp [sumWords, sum_Z] at ih ⊢
    exact ih

/-!
### API 명세

C 프로그램의 API(Application Programmer Interface)는 헤더 파일의 함수 원형과 자료구조 정의로 표현한다. 이들은 모듈의 기능을 어떻게
호출하는지 알려 준다. _API 명세_는 각 함수 원형에 대응하는 _함수 명세_를 모은 것이다.

함수는 _사전조건_과 _사후조건_으로 명세한다. 양쪽에 모두 나오는 값은 명세 전체에 걸쳐 양화하는 _WITH_ 절에서 도입한다. `sumarray`의
명세는 다음과 같다.

  - _WITH_: 주소 `a`, 접근 권한 `sh`, 정수 리스트 `contents`, 정수 `size`.
  - _사전조건_:
      - `sh`는 읽기를 허용하고, `0 ≤ size ≤ 2 ^ 31 - 1`이며, `contents`의 모든 원소 `x`는 `0 ≤ x ≤ 2 ^ 32 - 1`을 만족한다.
      - 매개변수의 값은 `a`와 `size`의 32비트 표현이다.
      - 메모리의 주소 `a`에는 권한 `sh`로 접근할 수 있고 내용이 `contents`인, `unsigned int` 원소 `size`개짜리 배열이 있다.
  - _사후조건_:
      - 반환값은 `sum_Z contents`의 32비트 표현이다.
      - 주소 `a`에는 같은 내용의 배열이 그대로 있다.

함수의 사전조건, 사후조건, 루프 불변식은 프로그램의 특정 지점에서 변수와 메모리 상태를 설명하는 _단언_이다. 위 예에서 보듯 단언은 세
부분으로 이루어진다.

  - _순수 명제_는 프로그램 상태와 무관하게 참인 사실을 나타낸다. 위 사전조건의 `0 ≤ size ≤ 2 ^ 31 - 1`은 변수 `size`의 양화 범위
    안에서 참이다. `size`는 _WITH_에서 묶이며 그 범위는 사전조건과 사후조건에 걸쳐 있다.
  - _변수_에 관한 부분은 사전조건에서는 매개변수의 값을, 사후조건에서는 반환값을, 함수 본문 안에서는 매개변수를 포함한 지역 변수의
    값을 나타낸다.
  - _공간 단언_은 분리 논리에서 메모리를 기술한다. 위에 나온 것은 _표현 술어_로, 어떤 주소에 있는 바이트들을 수학적 값, 여기서는
    수열 `contents`와 연결한다.

C 변수에는 무엇이 들어 있을까? 일반적으로 C의 스칼라 변수에는 여러 종류의 값이 들어갈 수 있다. 초기화하지 않아 정의되지 않은 값,
32비트나 64비트 정수, 단정도나 배정도 부동소수점 수, 포인터가 그것이다. C의 의미론은 이 경우를 모두 구분해야 한다. 우리 모델은
구분하지 않는다. 모델의 변수에는 자연수나 32비트 값이 들어 있고 언제나 초기화되어 있다.

사후조건에 순수 명제가 없는 이유는 함수 진입 시점에는 성립하지 않았으나 이제 새로 성립하는, 프로그램 상태와 무관한 사실이 없기
때문이다. 사후조건의 공간 부분에는 사전조건에 있던 메모리에서 실행 중 해제한 것은 빼고 새로 할당한 것은 더해 적는다. `sumarray`는
해제도 할당도 하지 않고 메모리에 쓰지도 않으므로 이전과 똑같다.

### 정수 오버플로

C에서 _부호 있는_ 정수 연산의 오버플로는 정의되지 않은 동작이므로 오버플로가 일어나지 않음을 증명해야 한다. _부호 없는_ 정수는
`2 ^ n`을 법으로 계산하므로(보통 `n`은 32 또는 64다) 오버플로가 문제가 되지 않는다. `sumarray`는 `s`와 배열 원소에는 부호 없는
산술을, `i`에는 부호 있는 산술을 사용한다.

사후조건은 반환값이 합의 32비트 표현임을 보장한다. 그런데 합이 32비트에 담기지 않는다면 어떻게 될까? 이때 반환값은 합과 다르다.
`repr n`에 관한 결론을 _활용_하려면 `n`이 범위 안에 있다는 사실도 알아야 한다.
-/

theorem repr_exact (n : Nat) (h : n < 2 ^ 32) : (VC.SumarraySemantics.repr n).val = n :=
  Nat.mod_eq_of_lt h

/-!
`sumarray`를 호출하는 쪽에서도 사후조건을 활용하려면 대개 `sumWords xs < 2 ^ 32`를 증명해야 한다. 다음 예에서는 두 원소의 합이
`2 ^ 32 + 1`이고 32비트에 남는 값은 `1`이다.
-/

#eval (VC.SumarraySemantics.repr (sumWords [VC.SumarraySemantics.repr (2 ^ 32 - 1), VC.SumarraySemantics.repr 2])).val
-- ==> 1

/-!
### `main`의 명세

`main`의 명세는 특별한 형태다. 전역 변수도 메모리에 있으므로 공간 단언으로 기술하며, 모든 전역 변수가 `main`의 사전조건으로 주어진다.
이 프로그램에는 배열 `four` 하나가 있다. 사후조건은 `main`이 `1 + 2 + 3 + 4`를 반환한다는 것, 즉 실제로 전역 배열의 원소를 모두
더했다는 뜻이다.

## Lean 모델

더 추상적인 것부터 더 자세한 것까지 두 가지 모델을 살펴본다. 첫 번째 모델은 누산기를 들고 수학적 정수의 리스트를 훑은 뒤 마지막에
`2 ^ 32`로 나눈 나머지를 구한다. `sum_Z`는 오른쪽부터 더하지만 반복문은 왼쪽부터 더한다는 점을 담은 모델이다.
-/

def sumLoop (acc : Int) : List Int → Int
  | [] => acc
  | v :: rest => sumLoop (acc + v) rest

theorem sumLoop_spec (xs : List Int) (acc : Int) : sumLoop acc xs = acc + sum_Z xs := by
  induction xs generalizing acc with
  | nil => simp [sumLoop, sum_Z]
  | cons x xs ih => simp [sumLoop, ih, sum_Z, Int.add_assoc]

def sumarray (xs : List Int) : Int := sumLoop 0 xs % (2^32)

theorem sumarray_spec (xs : List Int) : sumarray xs = sum_Z xs % (2^32) := by
  simp [sumarray, sumLoop_spec]

def four_contents : List Int := [1, 2, 3, 4]
example : sumarray four_contents = 10 := by decide

/-!
두 번째 모델 `VC.SumarraySemantics.sumarray`는 C 코드에 더 가깝다. 인덱스 `i`가 있고, 읽으면 안 되는 곳에서 `none`을 주는 함수 `load`를
통해 배열을 _읽으며_, 더할 때마다 누산기를 32비트로 줄인다. 계속하기 전에 `SumarraySemantics`를 열어 `run`을 C 반복문과 비교해 보자.

이 모델에서 명세의 각 부분은 다음과 같이 나타난다.

| C 명세 | Lean 모델 |
| --- | --- |
| 주소 `a`와 메모리 | 배열의 시작부터 센 위치로 읽는 `load` |
| 권한 `sh` | 모델에 없다. `load i ≠ none`이 위치 `i`를 읽을 수 있다는 뜻이다. |
| 원소가 범위 안에 있는 `contents` | `xs : List Word` |
| `0 ≤ size ≤ 2 ^ 31 - 1` | `sizeBound : xs.length ≤ 2 ^ 31 - 1` |
| 주소 `a`의 배열에 `contents`가 있음 | `ReadableAt load 0 xs` |
| 반환값 | `some`에 담긴 값 |
| 배열이 바뀌지 않음 | 증명할 것이 없다. `load`는 고정된 함수다. |

## 모델의 정확성

### 순방향 기호 실행

먼저 순차 합성 규칙을 보자.

```
{P} i=0; {Q}      {Q} ...more... {R}
------------------------------------
      {P} i=0; ...more... {R}
```

호어 삼중항 `{P} c {Q}`는 명령 `c`를 실행하기 전에 단언 `P`가 성립하면 실행한 뒤에는 `Q`가 성립한다는 뜻이다. 함수의 정확성을
증명하려면 명령이 함수 본문이고 양쪽 단언이 사전조건과 사후조건인 삼중항을 증명한다. _순방향_ 증명에서는 본문을 위에서부터 따라간다.
처음에 명령은 `i=0; ...more...`이고 위와 같은 순차 합성 규칙을 적용한다. 이렇게 하려면 적절한 중간 단언 `Q`를 도출할 수 있어야 한다.
대입, return, break, continue 등 여러 종류의 문장에서는 `Q`를 계산할 수 있다. 이를 _최강 사후조건_이라고 한다. `i=0;`을 실행한
뒤라면 `P`에 변수 `i`의 값이 `0`이라는 사실을 더한 것이다. 다음 대입문 `s=0;`을 지나면 `s`의 값이 `0`이라는 사실도 알게 된다. 이
증명은 단언을 기호 상태로 삼아 프로그램을 _기호 실행_하는 과정으로 볼 수 있다.

함수형 모델에서 기호 실행은 계산일 뿐이다. `VC.SumarraySemantics.sumarray`의 정의를 펼치면 두 대입문을 지나 루프의 시작에 이른다. 이때
`i`는 `0`이고 누산기는 `repr 0`이다.
-/

example (load : Load) (n : Nat) (sizeBound : n ≤ 2 ^ 31 - 1) :
    VC.SumarraySemantics.sumarray load n =
      VC.SumarraySemantics.run load n 0 (VC.SumarraySemantics.repr 0) := by
  rw [VC.SumarraySemantics.sumarray, ite_eq_left sizeBound]

/-!
### 루프 불변식

`while` 루프를 통과하려면 _루프 불변식_을 직접 제시해야 한다. 루프 조건을 평가하려는 시점마다 성립하는 단언이다. `sumarray`의 루프
불변식은 다음과 같다.

> `0 ≤ i ≤ size`인 `i`가 존재한다. 변수 `a`와 `n`에는 여전히 주소와 크기가, 변수 `i`에는 `i`의 표현이, `s`에는 `contents`의 처음 `i`개
> 원소의 합의 표현이 들어 있다. 메모리의 주소 `a`에는 내용이 `contents`인 배열이 있다.

각 반복의 상태는 반복마다 달라지는 변수들의 값으로 특징지을 수 있다. 그래서 루프 불변식은 거의 언제나 그 값을 묶는 존재 양화사로
시작한다. Lean 모델의 불변식 `LoopInvariant`는 양화사 대신 `i`와 `s`의 값을 인수로 받는다.
-/

#print LoopInvariant

/-!
루프 불변식을 정하고 나면 증명할 것이 네 가지 남는다.

#### 사전조건에서 불변식이 따라온다

첫 번째는 단언 사이의 _함의_다. 루프가 시작되는 지점의 단언을 만족하는 모든 상태는 루프 불변식도 만족한다. 함의의 오른쪽에는 존재
양화사가 있다. 여러 조건 가운데 C 변수 `i`에 값 `i`가 들어 있다는 조건을 만족하는 `i`가 존재해야 한다. 한편 왼쪽에서는 그 C 변수에
`0`이 들어 있음을 안다. 구체적인 값을 제시해 존재 명제를 증명하는 다음 경우와 비슷하다.
-/

example (f : Int → Int) (x : Int) (h : f x = 0) : ∃ i : Int, f x = i := by
  exists 0

/-!
그러므로 `i`로 `0`을 고른다. 남는 것은 처음 `0`개 원소의 합이 `0`이라는 사실이다.
-/

example (xs : List Word) : LoopInvariant xs 0 (VC.SumarraySemantics.repr 0) :=
  VC.SumarraySemantics.invariant_initial xs

/-!
#### 루프 조건을 평가할 수 있다

두 번째는 언제나 루프 조건식을 실행 오류 없이 평가할 수 있음을 증명하는 것이다. 식이 참조하는 변수들이 모두 존재하고 초기화되어 있어야
하며 0으로 나누는 일도 없어야 한다. C에서는 `i`와 `n`에 정수가 들어 있다고 말하는 루프 불변식에서 이를 이끌어 낸다. Lean 함수의
변수에는 언제나 값이 있으므로 Lean 모델에서는 증명할 것이 없다.

#### 루프 본문이 불변식을 보존한다

세 번째는 불변식과 루프 조건이 성립할 때 루프 본문을 실행하고 나면 불변식이 다시 성립함을 증명하는 것이다. 루프 본문을 순방향으로
따라가 보자. 첫 명령은 배열의 원소 `a[i]`를 읽는다.

`i`가 배열의 범위 안에 있을 때, 즉 `0 ≤ i < contents.length`일 때만 이렇게 읽을 수 있다. 불변식과 루프 조건에서 `0 ≤ i`와 `i < size`를
얻으므로 `contents.length = size`만 알면 충분하다. C에서 이 사실은 사전조건 안에 숨어 있다. 배열 술어는 내용을 나타내는 리스트의 길이가
배열의 크기와 정확히 같을 것을 언제나 요구하므로, 여기서 등식을 꺼내야 한다. 이렇게 공간 단언에서 따라오는 순수 명제를 그 술어의
_지역 사실_이라고 한다.

우리의 술어 `ReadableAt`은 더 약하다. `xs`의 원소를 읽을 수 있다고 말할 뿐, 배열이 거기서 끝난다고는 말하지 않는다. 빈 리스트라면
어떤 메모리에 대해서든 성립한다. 그래서 길이와 크기가 같다는 사실을 여기서 이끌어 낼 수 없고 별도의 가정으로 두어야 한다.
-/

example (load : Load) : ReadableAt load 0 [] := by
  intro j x h
  simp at h

/-!
이 절에서는 함수형 모델에 관한 다음 등식이 필요하다.

```
sum (contents.take (i + 1))
  = sum (contents.take i ++ [contents[i]])
  = sum (contents.take i) + sum [contents[i]]
  = sum (contents.take i) + contents[i]
```

배열의 원소를 값 `x`로 읽고 나면 본문은 `s += x;`와 `i++;`를 실행한다. 두 번째는 부호 있는 덧셈이므로 `i + 1 ≤ 2 ^ 31 - 1`이 필요한데,
이는 `i < size`에서 따라온다. 이제 루프 본문의 끝에 도달했다. 현재 단언에서 루프 불변식이 따라옴을 증명할 차례이고 이번에는 존재
양화사에 `i + 1`을 넣는다. 남는 것은 함수형 모델에 관한 위의 등식이며 단계별로 증명한다.
-/

theorem sum_Z_take_succ (contents : List Int) (i : Nat) (h : i < contents.length) :
    sum_Z (contents.take (i + 1)) = sum_Z (contents.take i) + contents[i] := by
  rw [List.take_succ_eq_append_getElem h]
  rw [sum_Z_app]
  simp [sum_Z]

/-!
Lean 모델에서는 이 모두가 정리 `invariant_step`에 들어 있다. 결론에는 명령마다 한 부분씩 있다. 읽기가 성공하고, 인덱스가 오버플로되지
않으며, `i`와 `s`의 새 값에 대해 불변식이 성립한다.
-/

#check VC.SumarraySemantics.invariant_step

/-!
#### 루프를 나올 때 불변식이 결과를 준다

루프가 끝난 시점에 아는 것은 루프 불변식과 루프 조건의 부정을 논리곱으로 결합한 것이다. `i ≤ size`와 `¬ i < size`에서 `i = size`를 얻으므로
처음 `i`개 원소는 모든 원소다. 따라서 `return s;`가 반환하는 값은 사후조건이 요구하는 바로 그 값이다.
-/

#check VC.SumarraySemantics.invariant_exit

/-!
### 조각 맞추기

이 사실들만으로 충분한 이유는 무엇일까? 프로그램 논리에서는 `while`의 증명 규칙이 그 답을 한 번에 준다. 우리 모델에서는 이유를 직접
볼 수 있다. 반복이 남아 있는 동안에는 `invariant_step`이 다음 반복으로 데려가고, 남은 반복이 없으면 `invariant_exit`가 결과를 준다.
남은 반복 횟수에 대한 귀납법으로 증명한다.
-/

theorem loop_correct (load : Load) (xs : List Word)
    (sizeBound : xs.length ≤ 2 ^ 31 - 1) (readable : ReadableAt load 0 xs)
    (remaining i : Nat) (s : Word) (count : i + remaining = xs.length)
    (inv : LoopInvariant xs i s) :
    VC.SumarraySemantics.run load remaining i s =
      some (VC.SumarraySemantics.repr (sumWords xs)) := by
  induction remaining generalizing i s with
  | zero =>
    have result := VC.SumarraySemantics.invariant_exit xs i s inv (by omega)
    rw [VC.SumarraySemantics.run, result.2]
  | succ remaining ih =>
    obtain ⟨x, read, _, inv'⟩ :=
      VC.SumarraySemantics.invariant_step load xs i s readable sizeBound inv (by omega)
    rw [VC.SumarraySemantics.run, read]
    exact ih (i + 1) (VC.SumarraySemantics.add s x) (by omega) inv'

/-!
루프를 `i = 0`에서 시작하면 함수 전체의 정확성을 얻는다. `VC.SumarraySemantics.sumarray_spec`과 같은 명제다. 거기서는 루프 불변식 없이
배열에 대한 귀납법으로 증명했다.
-/

example (load : Load) (xs : List Word)
    (sizeBound : xs.length ≤ 2 ^ 31 - 1) (readable : ReadableAt load 0 xs) :
    VC.SumarraySemantics.sumarray load xs.length =
      some (VC.SumarraySemantics.repr (sumWords xs)) := by
  rw [VC.SumarraySemantics.sumarray, ite_eq_left sizeBound]
  exact loop_correct load xs sizeBound readable xs.length 0 _ (by omega)
    (VC.SumarraySemantics.invariant_initial xs)

/-!
다음 정리는 C 명세와 같은 모습으로 쓴 것이다. 크기가 부호 있는 정수로 따로 주어지고, 이 값이 배열의 길이와 같다고 가정한다.
-/

/-- 포인터로 읽을 수 있는 배열과 부호 있는 int 크기를 루프의 전제에 연결한다.
    원소가 Word이므로 각 원소의 범위는 0부터 UINT_MAX까지다. -/
theorem body_sumarray (load : Load) (xs : List Word) (size : Int)
    (sameSize : size = (xs.length : Int)) (sizeBound : size ≤ 2^31-1)
    (array : ReadableAt load 0 xs) :
    VC.SumarraySemantics.sumarray load size.toNat = some (VC.SumarraySemantics.repr (sumWords xs)) := by
  subst size
  have bound : xs.length ≤ 2^31-1 := by omega
  exact VC.SumarraySemantics.sumarray_spec load xs bound array

/-!
### 증명 의무를 Lean이 만들게 하기

VST에서는 순방향 기호 실행의 번거로운 과정을 전술이 처리한다. Lean 표준 라이브러리에도 Lean의 `do` 표기로 작성한 프로그램에 쓸 수 있는
비슷한 도구가 있다. _검증 조건 생성기_인 `vcgen` 전술이다. (이 버전의 Lean에서는 아직 실험적 기능이므로 이를 확인하는 옵션을 켠다.)
같은 반복문을 명령형처럼 보이는 Lean 프로그램으로 다시 써 보자. 화살표 `←`는 메모리를 읽고, 읽기가 실패하면 프로그램 전체의 결과가
`none`이다.
-/

def sumarrayFor (load : Load) (n : Nat) : Option Word := do
  let mut s := VC.SumarraySemantics.repr 0
  for i in List.range n do
    let x ← load i
    s := VC.SumarraySemantics.add s x
  return s

/-!
루프는 리스트 `[0, 1, ..., n - 1]`을 훑는다. 이 리스트를 이미 지나온 부분, 현재 인덱스, 나머지로 나누면 현재 인덱스는 첫 부분의
길이와 같다.
-/

theorem range_split {n i : Nat} {visited rest : List Nat}
    (split : List.range n = visited ++ i :: rest) : i = visited.length ∧ i < n := by
  have len := congrArg List.length split
  simp only [List.length_range, List.length_append, List.length_cons] at len
  have lt : visited.length < n := by omega
  have elem := congrArg (·[visited.length]?) split
  simp [lt] at elem
  omega

section
open Std.WP
set_option experimental.vcgen true

/-!
표기 `⦃ P ⦄ prog ⦃ Q; E ⦄`는 호어 삼중항이다. `Q`는 반환값을 기술하고 `E`는 프로그램이 실패했을 때 성립하는 사실을 나타낸다. `E` 자리에
`fun _ => False`를 쓰면 실패해서는 안 된다는 뜻이다. 먼저 배열 원소 읽기의 명세를 증명한다. 사전조건은 인덱스가 범위 안에 있다는
것이다.
-/

theorem load_triple (load : Load) (xs : List Word) (readable : ReadableAt load 0 xs) (i : Nat) :
    ⦃ i < xs.length ⦄ load i ⦃ fun x => load i = some x; fun _ => False ⦄ := by
  constructor
  intro h
  have read : load i = some xs[i] := by simpa using readable i xs[i] (by simp [h])
  rw [read]
  exact rfl

/-!
이제 프로그램과 읽기의 명세, 루프 불변식을 주고 `vcgen`을 실행한다. `for` 루프의 불변식은 지금까지 지나온 원소들, 아직 남은 원소들, 가변
변수의 현재 값을 받는 함수다. 목표가 네 개 남는데 모두 이미 아는 것이다. `vc1`은 불변식이 처음에 성립한다는 것, `vc2`는 루프를 나올 때
결과를 준다는 것, `vc3`은 읽는 위치가 범위 안에 있다는 것, `vc4`는 루프 본문이 불변식을 보존한다는 것이다.
-/

theorem sumarrayFor_triple (load : Load) (xs : List Word)
    (sizeBound : xs.length ≤ 2 ^ 31 - 1) (readable : ReadableAt load 0 xs) :
    ⦃ True ⦄
    sumarrayFor load xs.length
    ⦃ fun r => r = VC.SumarraySemantics.repr (sumWords xs); fun _ => False ⦄ := by
  have loadSpec := load_triple load xs readable
  vcgen [sumarrayFor, loadSpec] invariants
  · fun visited _ s => LoopInvariant xs visited.length s
  case vc1 => exact VC.SumarraySemantics.invariant_initial xs
  case vc2 s inv => exact (VC.SumarraySemantics.invariant_exit xs _ s inv (by simp)).2
  case vc3 visited i rest split s inv => exact (range_split split).2
  case vc4 visited i rest split s inv read =>
    obtain ⟨rfl, guard⟩ := range_split split
    obtain ⟨y, read', _, inv'⟩ :=
      VC.SumarraySemantics.invariant_step load xs visited.length s readable sizeBound inv guard
    cases read.symm.trans read'
    simpa using inv'

/-!
이 삼중항은 프로그램 자체에 대해 무엇을 말할까? 타입이 `Option Word`인 프로그램이라면 결과가 `some`이고 그 안의 값이 사후조건을 만족한다는
뜻이다. 따라서 `sumarrayFor`의 결과는 재귀로 정의한 모델과 같다.
-/

theorem sumarrayFor_eq (load : Load) (xs : List Word)
    (sizeBound : xs.length ≤ 2 ^ 31 - 1) (readable : ReadableAt load 0 xs) :
    sumarrayFor load xs.length = VC.SumarraySemantics.sumarray load xs.length := by
  rw [VC.SumarraySemantics.sumarray_spec load xs sizeBound readable]
  have h := (sumarrayFor_triple load xs sizeBound readable).le_wp trivial
  revert h
  cases sumarrayFor load xs.length with
  | none => intro h; exact False.elim h
  | some r => intro h; exact congrArg some h

end

/-!
## 전역 변수와 `main`

이 프로그램에는 다음과 같은 전역 변수가 있다.

```c
unsigned four[4] = {1,2,3,4};
```

C 프로그램에는 전역 변수가 있을 수 있다. 초기값을 명시할 수도 있고, 생략하면 0으로 초기화된다. 이 변수들은 메모리에 존재하므로 분리
논리 술어로 나타낸다. 이런 술어가 표현하는 ‘자원’은 사전조건과 사후조건의 공간 부분을 통해 한 함수에서 다른 함수로 전달된다. 처음에는
모든 전역 변수 자원이 `main`의 사전조건으로 주어진다. 이 프로그램의 전역 변수는 위의 `four` 하나이므로, `main`의 사전조건은 `four`의
주소에 내용이 `1, 2, 3, 4`인 배열이 있다고 말한다.
-/

def fourWords : List Word := [VC.SumarraySemantics.repr 1, VC.SumarraySemantics.repr 2, VC.SumarraySemantics.repr 3, VC.SumarraySemantics.repr 4]
def mainLoad (i : Nat) : Option Word := fourWords[i]?

/-!
이제 함수 호출 `s = sumarray(four,4);`를 살펴보자. 호출을 추론할 때는 호출되는 함수의 본문을 보지 않고 명세를 사용한다. _WITH_ 절의
변수에 넣을 값을 고르고(여기서는 `four`의 주소와 접근 권한, 리스트 `[1, 2, 3, 4]`, 크기 `4`) 그 값에 대한 사전조건을 증명해야 한다. 그
대가로 사후조건을 얻는다. Lean 모델에서 값을 고르는 일은 정리 `sumarray_spec`에 인수를 주는 것이다.
-/

example : VC.SumarraySemantics.sumarray mainLoad 4 =
    some (VC.SumarraySemantics.repr (sumWords fourWords)) :=
  VC.SumarraySemantics.sumarray_spec mainLoad fourWords
    (by decide)                                             -- 크기가 범위 안에 있다
    (by intro j x h; simpa [mainLoad] using h)              -- 배열을 읽을 수 있다

/-!
`main`의 명세가 약속하는 값은 `10`이다. 모델은 Lean이 계산할 수 있는 함수이고 배열도 정해져 있으므로 계산만으로도 증명할 수 있다.
-/

theorem body_main : VC.SumarraySemantics.sumarray mainLoad 4 = some (VC.SumarraySemantics.repr 10) := by decide

/-!
## 모든 함수의 증명 결합하기

모든 함수가 각자의 명세를 만족하면 C 프로그램 전체의 정확성을 증명한 것이다. VST에서는 모든 함수의 명세를 전역 변수의 타입과 함께
목록으로 모은다. 그런 다음 함수 본문마다 자신의 명세를 만족함을 증명하는데, 다른 함수를 호출하는 곳에서는 목록에서 찾은 명세를
사용한다. 마지막으로 이 증명들을 프로그램 전체에 관한 정리 하나로 결합한다. 각 증명이 다른 함수의 _명세_만 사용하므로 함수를 따로따로
검증할 수 있고 재귀 함수까지 다룰 수 있다.

C 프로그램은 입출력으로 외부 세계의 상태를 바꿀 수도 있다. 이 상태를 추상적으로 기술하는 것이 _외부 명세_다. sumarray는 입출력을 하지
않으므로 외부 명세가 단순하다.

이 마지막 단계에 대응하는 것은 이 장에 없다. `body_sumarray`와 `body_main`은 Lean 함수에 관한 별개의 정리이고, 이들을 연결할 C 프로그램
전체가 없기 때문이다. 검증한 조각을 어떻게 결합하는지는 `ch10_VSU_intro`부터 다시 다룬다.
-/

end VC.Verif_sumarray
