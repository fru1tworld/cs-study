import SoftwareFoundation.«05_VC».ch03_Verif_stack
import SoftwareFoundation.«05_VC».ch01_Verif_sumarray

/-!
# 스택 함수를 사용하는 프로그램

원래 장은 아래의 C 프로그램을 VST로 검증한다. 이 판에서는 각 함수의 명세를 서술하고,
`ch03_Verif_stack.lean`의 스택 모델 위에 두 루프를 Lean으로 모델링한 다음 그 모델의 성질을 증명한다. C
프로그램 자체를 검증하는 것은 아니다.
-/

/-!
## C 프로그램

다음은 스택 추상 자료형을 사용하는 `stack.c`의 함수들이다. 먼저 1, 2, ..., n을 순서대로 스택에 넣고,
다시 하나씩 꺼내면서 모두 더한다. 이렇게 구한 합은 n번째 삼각수 1+2+...+n = n(n+1)/2이다.

```c
void push_increasing (struct stack *st, int n) {
  int i;
  i=0;
  while (i<n) {
     i++;
     push(st,i);
  }
}

int pop_and_add (struct stack *st, int n) {
  int i=0;
  int t, s=0;
  while (i<n) {
    t=pop(st);
    s += t;
    i++;
  }
  return s;
}

int main (void) {
  struct stack *st;
  int i,t,s;
  st = newstack();
  push_increasing(st, 10);
  s = pop_and_add(st, 10);
  return s;
}
```
-/

namespace VC.Verif_triang

/-!
## 정수에 관한 증명

자연수의 산술에서는 익숙한 법칙이 항상 성립하지 않는다. 예를 들어 `a - b + b = a`가 성립할 것 같지만
그렇지 않다. `Nat`의 뺄셈은 0에서 멈추기 때문이다.
-/

#eval (0 - 1 + 1 : Nat)
-- ==> 1

theorem nat_sub_add_yuck : ¬ ∀ a b : Nat, a - b + b = a := by
  intro h
  exact Nat.noConfusion (h 0 1)

/-!
음수가 없다면 만들어서라도 써야 할 이유가 바로 여기에 있다. 다른 수학 분야에서처럼 프로그램의 성질을
추론할 때도 정수를 사용하는 편이 좋다. Lean에서 정수 타입의 이름은 `Int`다.
-/

theorem Z_sub_add_ok (a b : Int) : a - b + b = a := by omega

/-!
`Int`에도 귀납적 정의가 있기는 하다. 자연수를 위한 생성자 하나와 음수를 위한 생성자 하나로 이루어지며,
`Int.negSucc n`은 `-(n+1)`이다.
-/

#print Int
-- ==> constructors:
--     Int.ofNat : Nat → Int
--     Int.negSucc : Nat → Int

/-!
하지만 보통은 귀납적 정의로부터 증명해 둔 라이브러리의 보조정리와 `omega` 같은 전술을 사용해 `Int`의
성질을 _추상적으로_ 다룬다. 이 정의에서 나오는 귀납 원리는 정수를 위의 두 경우로 나눌 뿐이라 우리가
흔히 쓰고 싶은 형태와 다르다.

`5`를 리스트 `[5, 4, 3, 2, 1]`로 바꾸는 재귀 함수를 생각해 보자. 자연수에서는 쉽게 정의할 수 있다.
-/

def decreasing_nat : Nat → List Nat
  | 0 => []
  | n + 1 => (n + 1) :: decreasing_nat n

/-!
반면 정수에서는 후속자에 곧바로 패턴 매칭할 수 없다. 타입이 `Int`인 인수에 `n' + 1`이라는 패턴을 쓰면
Lean은 `Invalid pattern(s)`라는 오류를 낸다. 여기서 `+`는 생성자가 아니라 경우를 나누어 정의한 `Int`의
덧셈 함수이기 때문이다.

값이 감소하는 정수 리스트를 만드는 함수는 두 가지 방법으로 정의할 수 있다. 첫 번째 방법은 자연수에 대해
재귀하고 `Int.ofNat`과 `Int.toNat`으로 변환하는 것이다.
-/

def decreasing_Z1_aux : Nat → List Int
  | 0 => []
  | n+1 => Int.ofNat (n+1) :: decreasing_Z1_aux n

def decreasing_Z1 (n : Int) := decreasing_Z1_aux n.toNat

/-!
같은 생각을 `List.map`으로 쓸 수도 있다. 아래의 명세에서는 이 버전 `decreasing`을 사용한다. 이어지는
정리는 두 정의가 일치함을 보여 준다.
-/

def decreasing (n : Int) : List Int := (decreasing_nat n.toNat).map Int.ofNat

theorem decreasing_Z1_eq (n : Int) : decreasing_Z1 n = decreasing n := by
  suffices h : ∀ k, decreasing_Z1_aux k = (decreasing_nat k).map Int.ofNat from h n.toNat
  intro k
  induction k with
  | zero => rfl
  | succ k ih => simp [decreasing_Z1_aux, decreasing_nat, ih]

/-!
이 방법도 동작하지만 증명할 때마다 `Int`와 `Nat` 사이를 자주 변환해야 해서 번거롭다. 가능하다면 정수
안에서 추론을 이어 가고 싶으므로 다음과 같은 방법을 쓸 수 있다.
-/

/-- 정수의 양수 부분에서 n을 1씩 줄이면 n.toNat도 엄격히 감소한다. -/
def decreasingByMeasure (n : Int) : List Int :=
  if h : 0 < n then n :: decreasingByMeasure (n-1) else []
termination_by n.toNat
decreasing_by omega

/-!
이 재귀는 구조적 재귀가 아니므로 Lean이 종료를 스스로 알아내지 못한다. `termination_by` 절에는 척도를
적는다. 여기서는 인수에서 계산한 자연수다. 이어서 `decreasing_by`에서 본문의 모든 재귀 호출이 이 척도를
줄인다는 것을 증명한다. 여기서는 재귀 호출이 하나이므로 증명할 조건도 하나다. `0 < n`이면
`(n - 1).toNat < n.toNat`임을 보이면 된다. 조건에 `if h : 0 < n`처럼 이름을 붙였기 때문에 가정 `0 < n`을
쓸 수 있다.

이 함수는 실행할 수 있다.
-/

#eval decreasingByMeasure 5
-- ==> [5, 4, 3, 2, 1]

/-!
그러나 이렇게 척도로 정의한 함수는 증명 안에서 구조적 재귀 함수와 다르게 동작한다. Lean이 이 함수를
환원하지 않도록 설정하기 때문에 `rfl`로도 `decide`로도 `decreasingByMeasure 3 = [3, 2, 1]`을 증명할 수
없다. 대신 Lean이 함수에 대해 만들어 주는 등식을 사용한다. `rw [decreasingByMeasure]`는 이 등식을 한 번
적용한다.
-/

example (n : Int) (h : 0 < n) :
    decreasingByMeasure n = n :: decreasingByMeasure (n-1) := by
  rw [decreasingByMeasure]
  simp [h]

/-!
주의: 인수가 변수일 때는 함수를 `simp`에 넘기지 말자. 등식의 우변에 같은 함수가 다시 나타나므로, 위
예에서 `simp [decreasingByMeasure, h]`를 쓰면 계속 다시 쓰다가 재귀 깊이 초과(maximum recursion depth)
오류로 실패한다. 구체적인 수에 적용하면 멈춘다.
-/

example : decreasingByMeasure 3 = [3, 2, 1] := by simp [decreasingByMeasure]

/-!
Lean은 함수의 재귀 구조를 따라가는 귀납 원리 `decreasingByMeasure.induct`도 만들어 준다. 전술
`fun_induction`이 이 원리를 적용한다. 함수의 분기마다 경우가 하나씩 생기고 재귀 호출마다 귀납 가정이
생긴다. 이를 사용하면 두 정의가 일치함을 보일 수 있다.
-/

theorem decreasingByMeasure_eq (n : Int) : decreasingByMeasure n = decreasing n := by
  fun_induction decreasingByMeasure n with
  | case1 n h ih =>
    obtain ⟨k, rfl⟩ : ∃ k : Nat, n = k + 1 := ⟨(n - 1).toNat, by omega⟩
    rw [ih]
    simp [decreasing, decreasing_nat]
  | case2 n h => simp [decreasing, Int.toNat_of_nonpos (by omega : n ≤ 0), decreasing_nat]

/-!
#### 연습문제: 별 2개, 표준 (Zinduction)

`Int`의 귀납 원리는 우리가 보통 원하는 형태가 아니므로 더 자연스러운 귀납 원리를 정의해 보자.

힌트: `Int.toNat_of_nonneg`로 `n`을 `(n.toNat : Int)`로 바꾼 뒤, 자연수 `n.toNat`을 `generalize`로 변수로
만들어 그 변수에 대해 귀납법을 쓰자. 후속자에 타입 변환이 어떻게 작용하는지는 `Int.natCast_succ`를
보면 알 수 있다.
-/

theorem Zinduction (P : Int → Prop) (base : P 0)
    (step : ∀ i, 0 < i → P (i-1) → P i) (n : Int) (nonneg : 0 ≤ n) : P n := by sorry

/-!
### n번째 삼각수에 관한 정리

`add_list`는 정수 리스트의 합을 구한다. `ch01_Verif_sumarray.lean`의 함수 `sum_Z`와 같다.
-/

def add_list := VC.Verif_sumarray.sum_Z

/-!
#### 연습문제: 별 2개, 표준 (add_list_decreasing)

정리: 리스트 `[n, n-1, ..., 2, 1]`의 합은 `n*(n+1)/2`이다.

먼저 합의 두 배가 `n*(n+1)`임을 증명하는 편이 쉽다. 나눗셈을 피할 수 있기 때문이다. 아래에서는
`decreasing`에 대해 자연수 귀납법으로 이를 증명한다.
-/

private theorem twice_sum (n : Nat) :
    2 * add_list ((decreasing_nat n).map Int.ofNat) = (n : Int) * (n + 1) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    change 2 * (((n : Int) + 1) + add_list ((decreasing_nat n).map Int.ofNat)) =
      ((n : Int) + 1) * (((n : Int) + 1) + 1)
    rw [Int.mul_add, ih]
    simp only [Int.add_mul, Int.mul_add, Int.one_mul, Int.mul_one]
    omega

theorem add_list_decreasing_eq_alt (n : Int) (hn : 0 ≤ n) :
    2 * add_list (decreasing n) = n * (n + 1) := by
  simpa [decreasing, Int.toNat_of_nonneg hn] using twice_sum n.toNat

/-!
이번에는 정수 안에 머물면서 `decreasingByMeasure`에 대해 같은 사실을 증명해 보자. `Zinduction`을
적용하고, 귀납 단계에서는 위에서 본 대로 함수의 등식을 사용한다. `decreasingByMeasure_eq`를 거치지는
말자.

마지막에는 변수끼리 곱한 식을 정리해야 한다. `omega`는 선형 산술만 처리하며 `i * (i + 1)`을 속을 알 수
없는 하나의 값으로 취급한다. `twice_sum`에서처럼 `Int.mul_add`, `Int.sub_mul` 같은 보조정리로 먼저 식을
전개한 다음 `omega`를 부르면 된다. 가환환의 법칙을 아는 `grind`를 써 볼 수도 있다.
-/

theorem add_list_decreasingByMeasure (n : Int) (hn : 0 ≤ n) :
    2 * add_list (decreasingByMeasure n) = n * (n + 1) := by sorry

/-!
끝으로 나눗셈이 있는 형태를 증명하자.
-/

theorem add_list_decreasing_eq (n : Int) (hn : 0 ≤ n) :
    add_list (decreasing n) = n * (n + 1) / 2 := by sorry

/-!
## 명세

보통은 `.c` 파일을 모듈로 나누고 증명도 모듈별로 작성하지만 이 예에서는 모듈 구분을 생략한다. 모듈로
나눈 버전은 `ch15_VSU_triang.lean`에 있다. 표현 술어 `stack`과 그 연산들의 명세는
`ch03_Verif_stack.lean`에서 가져온다.

아래 명세들을 잠시 살펴보고 `stack.c`의 구현과 비교해 보자. 각 명세가 해당 함수에 왜 적합한지 설명할 수
있을 정도로 읽어 보라.

`push_increasing(st, n)`

  - 사전조건: `0 ≤ n ≤ 2^31-1`, `stack [] st * mem_mgr`
  - 사후조건: `stack (decreasing n) st * mem_mgr`

리스트 `il`에 대한 `pop_and_add(st, n)`

  - 사전조건: `n = il.length ≤ 2^31-1`, `il`의 모든 원소는 0 이상,
    `add_list il ≤ 2^31-1`, `stack il st * mem_mgr`
  - 사후조건: `add_list il`을 반환, `stack [] st * mem_mgr`

`main()`

  - 사후조건: `55`를 반환
-/

/-!
## Lean 모델

클라이언트 함수를 두 수준으로 모델링한다. 첫 번째 수준은 추상 리스트를 직접 다루며 함수가 무엇을
계산하는지 보여 준다.
-/

def pushIncreasing (n : Nat) (stack : List Int) : List Int :=
  ((decreasing_nat n).map Int.ofNat) ++ stack

def popAndAdd : Nat → List Int → Option (Int × List Int)
  | 0, stack => some (0, stack)
  | _ + 1, [] => none
  | n + 1, x :: xs => (popAndAdd n xs).map fun (sum, rest) => (x + sum, rest)

theorem popAndAdd_prefix (xs tail : List Int) :
    popAndAdd xs.length (xs ++ tail) = some (add_list xs, tail) := by
  induction xs with
  | nil => rfl
  | cons x xs ih => simp [popAndAdd, ih, add_list, VC.Verif_sumarray.sum_Z]

example : popAndAdd 10 (pushIncreasing 10 []) = some (55, []) := by decide

/-!
두 번째 수준은 `ch03_Verif_stack.lean`의 연산 `push`와 `pop`을 통해 연결 리스트 표현을 다루며 C 루프를 한
단계씩 따라간다. `pushIncreasingC`에서 `nextAddr n`은 0부터 세어 `n`번째 호출에서 malloc이 반환하는 주소다. 그 주소가
null이거나 그 메모리가 아직 사용 중이면 실행은 `none`으로 끝난다.
-/

open VC.Verif_reverse (Node)
open VC.Verif_stack (Stack stack push pop)

/-- nextAddr는 malloc의 결과이며 할당 실패와 이미 소유 중인 주소를 구분해 거부한다. -/
def pushIncreasingC (nextAddr : Nat → Nat) : Nat → Stack → Option Stack
  | 0, s => some s
  | n+1, s => do
    let st ← pushIncreasingC nextAddr n s
    let address := nextAddr n
    if address = 0 ∨ address = st.address ∨ address ∈ st.nodes.map Node.address then none
    else some (push st address (n+1 : Nat))

/-!
`popAndAddC n acc st`에서 `n`은 남은 반복 횟수이고 `acc`는 C 변수 `s`에 해당한다. C에서 부호 있는
오버플로는 정의되지 않은 동작이다. 그래서 덧셈 결과가 `int`에 들어가지 않으면 실행은 `none`으로 끝난다.
-/

def popAndAddC : Nat → Int → Stack → Option (Int × Stack)
  | 0, acc, st => some (acc,st)
  | n+1, acc, st => do
    let (v, next) ← pop st
    let sum := acc + v
    if -(2^31) ≤ sum ∧ sum ≤ 2^31-1 then popAndAddC n sum next else none

def mainC (alloc : Nat → Nat) (stackAddress : Nat) : Option Int := do
  if stackAddress = 0 then none
  else
    let s ← pushIncreasingC alloc 10 (VC.Verif_stack.newstack stackAddress)
    let (result, _) ← popAndAddC 10 0 s
    return result

#eval mainC (fun i => 100 + i) 50
-- ==> some 55

#eval mainC (fun i => if i = 3 then 0 else 100 + i) 50   -- 네 번째 malloc이 실패한다
-- ==> none

/-!
## 모델의 정확성

#### 연습문제: 별 3개, 표준 (body_push_increasing)

가정 `returns`는 실행이 정상적으로 반환했다는 뜻이다. malloc이 실패하면 C 프로그램은 종료하고 반환하지
않으므로 그런 실행은 제외된다. C 루프를 `i`번 반복한 뒤 스택에는 무엇이 들어 있을까? 그것이 루프
불변식이며, 이 모델에서는 귀납법으로 증명할 명제가 된다.
-/

/-- 부분 정확성에서는 malloc이 실패하여 exit한 실행이 반환하는 경우에서 제외된다. -/
theorem body_push_increasing (alloc : Nat → Nat) (n : Nat) (st finalState : Stack)
    (hn : n ≤ 2^31-1) (empty : stack [] st)
    (returns : pushIncreasingC alloc n st = some finalState) :
    stack (decreasing (Int.ofNat n)) finalState ∧ finalState.address = st.address := by sorry

/-!
#### 연습문제: 별 2개, 표준 (add_list_lemmas)

첫 번째 보조정리는 `ch01_Verif_sumarray.lean`에서 이미 증명했다. 두 번째를 증명하라.
-/

theorem add_list_app (xs ys : List Int) : add_list (xs ++ ys) = add_list xs + add_list ys :=
  VC.Verif_sumarray.sum_Z_app xs ys

theorem add_list_nonneg (xs : List Int) (hn : ∀ x ∈ xs, 0 ≤ x) : 0 ≤ add_list xs := by sorry

/-!
#### 연습문제: 별 2개, 표준 (add_list_sublist_bounds)

`xs`에서 인덱스 `lo`부터 `hi` 바로 앞까지의 원소들을 `(xs.drop lo).take (hi - lo)`로 쓴다.

힌트: 귀납법은 필요 없다. `List.take_append_drop`, `add_list_nonneg`, `add_list_app`을 활용하라. 일부분의
원소가 전체 리스트의 원소임을 보일 때는 `List.mem_of_mem_take`와 `List.mem_of_mem_drop`을 쓴다. 마무리는
`omega`로 하면 된다.
-/

theorem add_list_sublist_bounds (xs : List Int) (lo hi : Nat) (k : Int)
    (hlo : lo ≤ hi) (hhi : hi ≤ xs.length) (hn : ∀ x ∈ xs, 0 ≤ x)
    (bound : 0 ≤ add_list xs ∧ add_list xs ≤ k) :
    0 ≤ add_list ((xs.drop lo).take (hi-lo)) ∧ add_list ((xs.drop lo).take (hi-lo)) ≤ k := by sorry

/-!
#### 연습문제: 별 3개, 표준 (add_another)

정수 리스트 `xs`가 `[5, 4, 3, 2, 1]`이라고 하자. 그러면 `xs[0] = 5`, `xs[4] = 1`, `xs.length = 5`이고 전체
합은 5+4+3+2+1=15이다. 처음 `i`개를 이미 더한 시점에 다음 원소, 즉 인덱스 `i`의 원소를 더하려 한다. 예를
들어 `i=2`라면 지금까지의 합은 5+4=9이고 다음 덧셈은 `9+3`이다. 이 연산이 C의 부호 있는 정수 범위를 넘지
않는다는 것을 어떻게 알 수 있을까?

증명의 근거는 다음과 같다. 모든 원소가 음이 아니며 전체 합은 `2^31-1` 이하이다. 원소가 모두 음이 아니므로
어떤 부분 리스트의 합도 전체 합보다 클 수 없다.

32비트 레지스터에 들어가는 것은 정수가 아니라 32개의 비트다. `signedRepr x`는 `x`를 레지스터에 저장했다가
부호 있는 `int`로 다시 읽은 값이다. `x`가 범위 안에 있으면 `x`와 같고, 그렇지 않으면 값이 한 바퀴 돌아
다른 수가 된다.
-/

/-- C의 32비트 부호 있는 정수로 해석한 값. -/
def signedRepr (x : Int) : Int := (x + 2^31) % (2^32) - 2^31

theorem signedRepr_eq (x : Int) (lo : -(2^31) ≤ x) (hi : x ≤ 2^31 - 1) : signedRepr x = x := by
  unfold signedRepr
  omega

#eval signedRepr (2^31)
-- ==> -2147483648

/-!
`add_another`는 다음 단계로 증명할 수 있다.

  - `0 ≤ add_list xs`임을 보인다.
  - `0 ≤ add_list (xs.take i) ≤ 2^31-1`임을 보이고, `xs.take (i+1)`에 대해서도 같은 사실을 보인다.
  - `0 ≤ xs[i] ≤ 2^31-1`임을 보인다.
  - 방금 증명한 범위를 써서 `signedRepr_eq`로 두 곳의 `signedRepr`를 없앤다.
  - `List.take_append_getElem`을 사용해 `xs.take (i+1)`을 `xs.take i ++ [xs[i]]`로 다시 쓰고
    `add_list_app`을 적용한다. 나머지는 선형 산술이므로 `omega`로 끝낸다.
-/

theorem add_another (xs : List Int) (hn : ∀ x ∈ xs, 0 ≤ x)
    (bound : add_list xs ≤ 2^31 - 1) (i : Nat) (hi : i < xs.length) :
    let s := signedRepr (add_list (xs.take i)) + signedRepr xs[i];
    -(2^31) ≤ s ∧ s ≤ 2^31 - 1 := by sorry

/-!
#### 연습문제: 별 3개, 표준 (body_pop_and_add)

`pop_and_add`의 루프를 추론하려면 루프 불변식이 필요하다. 먼저 다음과 같이 시도해 보자. `i`번 반복한 뒤
스택에는 `xs`의 인덱스 `i`부터 끝까지의 원소가 들어 있다.
-/

def popInvariantTry (xs : List Int) (i : Nat) (st : Stack) : Prop :=
  i ≤ xs.length ∧ stack (xs.drop i) st

/-!
`pop`의 명세는 내용이 `x :: rest` 꼴인 스택에 적용되는데 불변식에는 `stack (xs.drop i) st`가 있다.
`xs.drop i = xs[i] :: xs.drop (i+1)`임을 이용해 두 식의 모양을 맞춰 주어야 한다. 라이브러리의 보조정리
`List.drop_eq_getElem_cons`를 쓰면 된다. 연습문제의 첫 부분으로, `pop` 호출이 불변식을 보존함을 보여라.
-/

theorem popInvariantTry_step (xs : List Int) (i : Nat) (st : Stack) (hi : i < xs.length)
    (inv : popInvariantTry xs i st) :
    ∃ st', pop st = some (xs[i], st') ∧ popInvariantTry xs (i+1) st' := by sorry

/-!
이제 C 문장 `s += t;`를 추론할 차례다. 그런데 그럴 수 없다. 루프 불변식에서 `s`를 빠뜨렸기 때문이다. 이
불변식은 `s`의 값이 무엇이든 허용하므로, 덧셈이 오버플로를 일으키지 않는다는 것도 함수가 무엇을
반환하는지도 알려 주지 못한다. 더 강한 불변식으로 처음부터 다시 진행하자.

Lean 모델에서는 같은 문제가 다음과 같이 나타난다. 아래 정리는 루프를 `acc = 0`에서 시작한다. 곧바로
귀납법을 쓰면 귀납 가정도 `acc = 0`에 관한 것만 얻는데 다음 반복은 다른 값에서 시작한다. 먼저 불변식을
만족하는 임의의 시작값에 관한 보조정리를 서술하고 증명하라. 합이 범위 안에 머문다는 것도 여기서 보여야
한다.

힌트: 불변식에서 `s`에 관한 부분은 `add_another`의 생각을 활용할 수 있는 형태로 골라라.
-/

theorem body_pop_and_add (xs : List Int) (st : Stack) (rep : stack xs st)
    (sizeBound : xs.length ≤ 2^31-1) (hn : ∀ x ∈ xs, 0 ≤ x)
    (bound : add_list xs ≤ 2^31-1) :
    ∃ finalState, popAndAddC xs.length 0 st = some (add_list xs, finalState) ∧
      stack [] finalState ∧ finalState.address = st.address := by sorry

/-!
#### 연습문제: 별 3개, 표준 (body_main)

여기서는 프로그램이 malloc/free 구현과 링크된다고 가정한다. C 명세에서는 이 가정에서 `newstack`, `push`,
`pop`이 요구하는 술어 `mem_mgr`를 얻는다. 모델에서는 매개변수 `alloc`과 실행이 반환했다는 가정 안에 이
내용이 들어 있다. 라이브러리까지 포함한 시스템 전체를 검증하려면 실제 malloc/free 구현을 살펴봐야 하지만,
그 작업은 이 장의 범위를 벗어난다.

`body_push_increasing`과 `body_pop_and_add`를 결합하라. 두 루프의 정의가 아니라 정리의 진술을 사용하자.
-/

theorem body_main (alloc : Nat → Nat) (stackAddress : Nat) (ret : Int)
    (returns : mainC alloc stackAddress = some ret) : ret = 55 := by sorry

/-!
### 이 장에서 보인 것

연습문제를 모두 풀면, 할당기가 어떻게 동작하든 모델 `mainC`가 반환할 때마다 그 값은 `55`라는 것이
증명된다. C 함수가 `pushIncreasingC`, `popAndAddC`와 같은 단계를 거친다는 것은 두 코드를 비교해 설명했을
뿐이다.
-/

end VC.Verif_triang
