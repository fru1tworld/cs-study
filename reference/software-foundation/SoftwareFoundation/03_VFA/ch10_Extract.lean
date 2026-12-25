import Std
import SoftwareFoundation.«03_VFA».ch01_Perm

/-!
# 검증한 Lean 프로그램 실행하기
-/

namespace VFA.Extract

/-!
Lean에서는 함수형 프로그램을 작성해 정확성을 증명한 다음 바로 그 프로그램을 C를 거쳐 효율적인 네이티브 코드로
컴파일할 수 있다. 다른 함수형 언어로 옮기는 단계는 따로 필요 없다.

_Logical Foundations_의 `Extraction` 장에 Lean의 컴파일 기능을 보여 주는 간단한 예제가 있다. 이 장은 처음부터
다시 시작해 더 깊이 들어가므로 미리 읽지 않아도 된다.
-/

/-!
## 컴파일

`Sort`에서 구현한 삽입 정렬을 컴파일해 보자.
-/

def ins (i : Nat) : List Nat → List Nat
  | [] => [i]
  | h :: t => if i ≤ h then i :: h :: t else h :: ins i t

def sort : List Nat → List Nat
  | [] => []
  | h :: t => ins h (sort t)

/-!
두 정의는 이미 컴파일되었다. `#eval` 명령은 컴파일된 `sort`를 실행하고, `#print equations` 명령은 논리에서
`sort`를 추론할 때 쓰는 등식을 보여 준다.
-/

#print equations sort

#eval sort [3, 1, 4, 1, 5]
-- ==> [1, 1, 3, 4, 5]

/-!
컴파일러가 정의를 어떻게 바꾸는지 보려면 정의 앞에 `set_option trace.compiler.ir.result true in`을 붙인다.
그러면 타입과 증명을 지운 중간 표현이 출력된다. IDE에서 `sort`의 복사본에 붙여 보고 어떤 부분이 비슷하고
어떻게 달라졌는지 살펴보자. `sort`가 의존하는 정의까지 포함한 프로그램 전체는 `lake build`가 이 모듈에 대해
만드는 C 파일에 있다.

```
.lake/build/ir/SoftwareFoundation/03_VFA/ch10_Extract.c
```

검증한 함수는 일반 Lean 코드에서도 호출할 수 있어야 한다. 여기서는 따로 할 일이 없다. 프로그램과 증명이 다른
모든 Lean 프로그램과 같은 `Bool`과 `List`를 쓰므로 둘 사이에서 값을 변환할 필요가 없다.
-/

#check Bool
#check List.cons
#check List.nil

/-!
수는 좀 더 주의해서 볼 필요가 있다. 논리에서 자연수는 단항 표현이어서 7은 `zero`에 `succ`를 일곱 번 적용한
값이다. 컴파일러가 이 정의를 곧이곧대로 따른다면 7은 포인터를 일곱 번 따라가는 자료구조가 되고, 두 수를
비교하는 시간은 값에 비례할 것이다. 그래서 Lean 컴파일러는 `Nat`을 특별하게 다룬다. 64비트 컴퓨터에서 2^63보다
작은 `Nat`은 기계어 한 워드에 그대로 담고, 더 큰 수는 임의 정밀도 정수로 저장한다. `ins`의 C 코드에서 `i ≤ h`
검사는 런타임 함수 `lean_nat_dec_le` 호출로 바뀌어 있다.

정수 `Int`도 같은 방식으로 처리한다. 다만 워드에 바로 담는 범위는 더 좁아서 32비트 부호 있는 정수의 범위다.
-/

def insZ (i : Int) : List Int → List Int
  | [] => [i]
  | h :: t => if i ≤ h then i :: h :: t else h :: insZ i t

def sortZ : List Int → List Int
  | [] => []
  | h :: t => insZ h (sortZ t)

#eval sortZ [-4, 3, -9, 3]
-- ==> [-9, -4, 3, 3]

/-!
물론 이 프로그램에 의미가 있으려면 `sortZ`가 정렬 알고리즘임을 증명해야 한다.

그래도 `Nat`이나 `Int` 두 개를 비교할 때마다 실행 중에 두 표현 중 어느 쪽인지 확인해야 하고, 큰 수의 비교는
상수 시간 연산이 아니다. 기계 정수의 연산을 그대로 쓰고 싶다면 몇 가지 선택지가 있다.

  - 논리에서는 `Nat`을 그대로 쓰되 `@[implemented_by]`나 `@[extern]`으로 함수에 기계 정수 코드를 연결한다.
    하지만 기계 정수가 나타낼 수 있는 값은 유한하므로 Lean에서 증명한 정리가 실제로 실행되는 프로그램에서는
    성립하지 않을 수 있다. Lean은 이런 대체가 올바른지 검사하지 않는다.
  - `Int64`, `UInt64` 같은 고정 폭 타입을 쓴다. 순환 산술을 정확히 모델링하며 기계 정수로 컴파일된다. 대신
    연산이 실제로 순환하므로 증명에서도 이를 다뤄야 한다.
  - `axiom`이나 `opaque`로 수를 나타내는 간단한 추상 타입을 직접 선언하고, 성질은 `axiom`으로 가정하고,
    `@[extern]`으로 C 코드에 연결한다. 주의가 필요하다. 공리에 모순이 있으면 무엇이든 증명할 수 있고, 공리가 C
    코드의 동작과 맞지 않으면 증명이 의미를 잃는다.
-/

/-!
## 간단한 인터페이스로 기계 정수 쓰기

두 번째 길을 따르되 인터페이스는 세 번째처럼 작게 유지하자. 필요한 것은 타입 하나, 그 값의 수학적 의미를 알려
주는 함수 하나, 비교 연산 두 개다. `Int64`는 길이가 64인 비트 벡터를 감싼 구조체로, 평범한 Lean 정의다. 그래서
아무것도 가정할 필요가 없고 아래의 성질은 모두 정리다.
-/

abbrev MachineInt := Int64

/-!
`MachineInt`의 의미를 `Int`로 나타내자. 모든 `MachineInt`에는 대응하는 `Int`가 있지만 그 역은 성립하지 않는다.
-/

def absInt (n : MachineInt) : Int := n.toInt

/-!
`Int64`의 범위는 -2^63부터 2^63 - 1까지다. 결과가 이 범위를 벗어나는 덧셈은 `Int`의 덧셈과 달리 반대쪽 끝으로
돌아간다.
-/

#eval (Int64.maxValue + 1).toInt
-- ==> -9223372036854775808

/-!
의미가 같은 두 기계 정수는 서로 같다.
-/

theorem absInt_inj (n m : MachineInt) (h : absInt n = absInt m) : n = m := by
  exact Int64.toInt_inj.mp h

/-!
이제 비교 연산자를 정의하자. 결과는 `Bool`이고, C에서 64비트 부호 있는 정수를 비교하는 연산으로 컴파일된다. 두
정리는 이 연산자가 `Int`의 비교와 일치한다는 내용이다.
-/

def ltb (x y : MachineInt) : Bool := decide (x < y)

theorem ltb_lt (x y : MachineInt) : ltb x y = true ↔ absInt x < absInt y := by
  simp [ltb, absInt, Int64.lt_iff_toInt_lt]

def leb (x y : MachineInt) : Bool := decide (x ≤ y)

theorem leb_le (x y : MachineInt) : leb x y = true ↔ absInt x ≤ absInt y := by
  simp [leb, absInt, Int64.le_iff_toInt_le]

/-!
`leb`에서 생성된 C 함수는 다음과 같다. 두 인수는 모두 64비트 기계어 워드이고 메모리 할당도 없다.

```
LEAN_EXPORT uint8_t lp_SoftwareFoundation_VFA_Extract_leb(uint64_t v_x_59_, uint64_t v_y_60_){
_start:
{
uint8_t v___x_61_;
v___x_61_ = lean_int64_dec_le(v_x_59_, v_y_60_);
return v___x_61_;
}
}
```

여기서 무엇을 믿고 있을까? 위 정리들은 비트 벡터로 정의한 `Int64`의 `≤`에 관한 것이다. C 함수
`lean_int64_dec_le`도 같은 답을 낸다는 사실은 Lean에서 증명하지 않는다. 라이브러리가
`@[extern "lean_int64_dec_le"]`로 둘을 연결해 두었고, 우리는 이 연결이 올바르다고 믿는다. `absInt`는 컴파일된
`leb`, `ltb`에서 호출되지 않는다. 정리에만 나타나고 정리는 컴파일할 때 지워진다.

`+`에도 같은 형태의 명세를 붙일 수 있을 듯하지만 다음은 잘못이다.

```
axiom plus_plus : ∀ a b c : MachineInt, a + b = c ↔ absInt a + absInt b = absInt c
```

`MachineInt`에는 실제로 `+`가 있고 타입도 `MachineInt → MachineInt → MachineInt`다. 그러나 이 공리는 타당하지
않다. 이 공리가 있으면 다음을 증명할 수 있다.

```
absInt Int64.maxValue + absInt Int64.maxValue = absInt (Int64.maxValue + Int64.maxValue)
```

오버플로가 일어나므로 이 등식은 성립하지 않는다. `Int64`는 가정한 타입이 아니라 정의이므로 Lean에서 이 등식을
반박할 수 있다.
-/

theorem absInt_add_overflow :
    absInt Int64.maxValue + absInt Int64.maxValue ≠ absInt (Int64.maxValue + Int64.maxValue) := by
  decide

#eval absInt (Int64.maxValue + Int64.maxValue)
-- ==> -2

/-!
올바른 명세에는 수학적인 합이 범위를 벗어나지 않는다는 사전 조건이 필요하다.
-/

theorem absInt_add (a b : MachineInt)
    (hlo : -2 ^ 63 ≤ absInt a + absInt b) (hhi : absInt a + absInt b < 2 ^ 63) :
    absInt (a + b) = absInt a + absInt b := by
  simp only [absInt, Int64.toInt_add] at *
  exact Int.bmod_eq_of_le (by omega) (by omega)

/-!
`Perm`에서는 불리언 연산과 명제 사이의 반영 관계를 증명했다. 이제 `MachineInt`와 `Int`의 비교에 대해 같은
작업을 한다.
-/

def int_ltb_reflect (x y : MachineInt) : VFA.Perm.Reflect (absInt x < absInt y) (ltb x y) := by
  cases h : ltb x y with
  | true => exact .isTrue ((ltb_lt x y).mp h)
  | false => exact .isFalse (fun p => Bool.noConfusion (h.symm.trans ((ltb_lt x y).mpr p)))

def int_leb_reflect (x y : MachineInt) : VFA.Perm.Reflect (absInt x ≤ absInt y) (leb x y) := by
  cases h : leb x y with
  | true => exact .isTrue ((leb_le x y).mp h)
  | false => exact .isFalse (fun p => Bool.noConfusion (h.symm.trans ((leb_le x y).mpr p)))

def Z_eqb_reflect (x y : Int) := VFA.Perm.reflect_decide (x = y)

def Z_ltb_reflect (x y : Int) := VFA.Perm.reflect_decide (x < y)

def Z_leb_reflect (x y : Int) := VFA.Perm.reflect_decide (x ≤ y)

def Z_gtb_reflect (x y : Int) := VFA.Perm.reflect_decide (x > y)

def Z_geb_reflect (x y : Int) := VFA.Perm.reflect_decide (x ≥ y)

/-!
이제 `Int`와 `MachineInt`에 모두 쓸 수 있는 자동화를 만들자. `split` 전술은 조건식을 기준으로 목표를 나누고 각
가지에 조건의 참·거짓을 기록한다. 그러면 정리 `leb_le`와 `ltb_lt`가 기계 정수의 비교를 수학적 정수의
부등식으로 바꾸고, 이 부등식은 `omega`로 풀 수 있다. 매크로에 `local`을 붙였으므로 이 파일 안에서만 쓸 수
있다.
-/

local macro "bdestruct_guard" : tactic => `(tactic| split)
local macro "bdall" : tactic =>
  `(tactic| (repeat' bdestruct_guard) <;> simp_all [ltb_lt, leb_le] <;> try omega)

example (x y : MachineInt) :
    (if leb x y then absInt x else absInt y) ≤ absInt y := by
  bdall

/-!
## 기계 정수의 삽입 정렬

이제 `MachineInt`를 사용하는 삽입 정렬을 정의하고 실행할 수 있다.
-/

def ins_int (i : MachineInt) : List MachineInt → List MachineInt
  | [] => [i]
  | h :: t => if leb i h then i :: h :: t else h :: ins_int i t

def sort_int : List MachineInt → List MachineInt
  | [] => []
  | h :: t => ins_int h (sort_int t)

#eval sort_int [3, -1, 4, -1, 5]
-- ==> [-1, -1, 3, 4, 5]

/-!
기계 정수를 쓴다고 저절로 빨라지는 것은 아니다. `List`는 다형적이어서 원소가 모두 포인터 크기의 같은 형태여야
한다. 작은 `Nat`은 그 형태를 따르지만 64비트를 모두 쓰는 정수는 그렇지 않다. 그래서 컴파일된 `ins_int`는
`lean_box_uint64`를 호출해 원소를 별도의 메모리 칸에 넣는다. 아래에서 다룰 트리에서는 키가 `Key` 타입의
필드이므로 노드 안에 바로 저장된다.

여기서도 프로그램에 의미가 있으려면 `sort_int`가 정렬 알고리즘임을 증명해야 한다. `Sort`에서 사용한 증명
기법을 그대로 적용하면 된다. 특히 `omega`는 `Int`에서도 동작하므로 `MachineInt`에 관한 보조정리를 불필요하게
늘리지 않고도 자동화의 도움을 받을 수 있다.
-/

inductive Sorted : List MachineInt → Prop where
  | nil : Sorted []
  | one (x : MachineInt) : Sorted [x]
  | cons : absInt x ≤ absInt y → Sorted (y :: l) → Sorted (x :: y :: l)

/-!
### 연습문제: 별 3개, 표준 (sort_int_correct)

`Sort`의 `insertion_sort_correct` 풀이를 응용해 `sort_int`의 정확성을 증명하자. 이제 조건은 수의 부등식이
아니라 `leb i h = true`이므로, 이전 증명에서 조건을 바로 사용한 곳에는 `leb_le`가 필요하다.
-/

theorem sort_int_correct (al : List MachineInt) : al.Perm (sort_int al) ∧ Sorted (sort_int al) := by sorry

/-!
## 기계 정수를 키로 쓰는 이진 탐색 트리

`MachineInt`를 키로 쓰는 이진 탐색 트리를 다시 구현할 수 있다.
-/

abbrev Key := MachineInt

inductive Tree (V : Type) where
  | empty
  | node (l : Tree V) (k : Key) (v : V) (r : Tree V)

#check @Tree.empty
#check @Tree.node

def empty_tree : Tree V := .empty

def lookup (fallback : V) (x : Key) : Tree V → V
  | .empty => fallback
  | .node l k v r =>
    if ltb x k then lookup fallback x l else if ltb k x then lookup fallback x r else v

def insert (x : Key) (v : V) : Tree V → Tree V
  | .empty => .node .empty x v .empty
  | .node l k w r =>
    if ltb x k then .node (insert x v l) k w r
    else if ltb k x then .node l k w (insert x v r)
    else .node l x v r

def elements_aux : Tree V → List (Key × V) → List (Key × V)
  | .empty, acc => acc
  | .node l k v r, acc => elements_aux l ((k,v) :: elements_aux r acc)

def elements (t : Tree V) := elements_aux t []

theorem lookup_empty (fallback : V) (k : Key) : lookup fallback k empty_tree = fallback := rfl

/-!
### 연습문제: 별 1개, 표준 (lookup_insert_eq)
-/

theorem lookup_insert_eq (fallback : V) (t : Tree V) (k : Key) (v : V) :
    lookup fallback k (insert k v t) = v := by sorry

/-!
### 연습문제: 별 2개, 표준 (lookup_insert_neq)
-/

theorem lookup_insert_neq (fallback : V) (t : Tree V) (k k' : Key) (v : V) (h : k ≠ k') :
    lookup fallback k' (insert k v t) = lookup fallback k' t := by sorry

/-!
### 연습문제: 별 4개, 표준, 선택 (int_elements)

`MachineInt` 키를 쓰는 트리에 맞게 `BST`의 정의를 옮기고 `elements`의 성질을 다시 증명하자.

`BST`를 옮길 때는 `Tree V`에 대한 술어를 정의하고 왼쪽의 키들은 `absInt k`보다 작고 오른쪽의 키들은 큰지
명시한다. `(elements t).map Prod.fst`가 키 목록이다. 이 목록의 오름차순은
`List.Pairwise (fun x y : Key => absInt x < absInt y)`로 표현할 수 있다.
-/

-- FILL IN HERE

/-!
트리의 타입 매개변수는 삽입하는 값에서 결정된다. `elements`는 키 순서대로 순회한 쌍의 리스트를 만든다.
-/

#eval lookup "없음" 3 (insert 3 "셋" empty_tree)
-- ==> "셋"

#eval elements (insert 1 "하나" (insert 3 "셋" empty_tree))
-- ==> [(1, "하나"), (3, "셋")]

/-!
## 같다고 증명한 함수로 대체하기

`elements`의 누적 인수는 속도를 위한 것이다. 증명할 때는 두 서브트리의 리스트를 그대로 이어 붙이는 정의가 더
편하다. 다만 이 정의는 노드마다 왼쪽 리스트를 다시 훑는다.
-/

def elements_append : Tree V → List (Key × V)
  | .empty => []
  | .node l k v r => elements_append l ++ (k,v) :: elements_append r

theorem elements_aux_append (t : Tree V) (acc : List (Key × V)) :
    elements_aux t acc = elements_append t ++ acc := by
  induction t generalizing acc with
  | empty => rfl
  | node l k v r ihl ihr => simp [elements_aux, elements_append, ihl, ihr]

/-!
둘 다 가질 수도 있다. `@[csimp]`를 붙인 정리는 두 함수가 같다고 진술하고, 프로그램에 첫 번째 함수가 나오면 두
번째 함수를 쓰라고 컴파일러에 알린다. `@[csimp]` 정리는 정확히 이렇게 두 상수 사이의 등식이어야 한다.
-/

@[csimp] theorem elements_append_eq_elements : @elements_append = @elements := by
  funext V t
  simp [elements, elements_aux_append]

/-!
이제부터 `elements_append`를 호출하는 코드는 `elements`를 실행하지만, 증명에서는 여전히 단순한 정의를 본다.
다음 함수의 중간 표현을 출력해 보면 그 안에 `elements` 호출이 있다.
-/

def tree_size (t : Tree V) : Nat := (elements_append t).length

#eval tree_size (insert 1 "하나" (insert 3 "셋" empty_tree))
-- ==> 2

/-!
비슷한 대체를 증명 없이 지정하는 `@[implemented_by g]` 속성도 있다. `g`가 `unsafe`이거나 `partial`이어서 `g`에
관해 추론할 수 없을 때 필요하지만, 그때는 `g`가 정의대로 계산하는지를 전적으로 우리가 책임져야 한다. 등식을
증명할 수 있다면 `@[csimp]`를 쓰는 편이 낫다.
-/

/-!
## 성능 측정

이진 탐색 트리의 성능을 측정하자. 다음 함수는 먼저 키 `n`개로 트리를 채운 다음 키 `n`개를 조회하고, 두 번째
단계의 시간만 잰다. 조회에 성공한 횟수와 경과 시간(나노초)을 반환한다.
-/

def benchmarkLookup (n : Nat) (keyAt : Nat → IO Key) : IO (Nat × Nat) := do
  let mut tree : Tree Nat := empty_tree
  for i in [:n] do
    tree := insert (← keyAt i) 1 tree
  let start ← IO.monoNanosNow
  let mut hits := 0
  for i in [:n] do
    if lookup 0 (← keyAt i) tree = 1 then
      hits := hits + 1
  let finish ← IO.monoNanosNow
  return (hits, finish - start)

/-!
이 함수를 무작위 키와 연속된 키로 실행한다. 무작위 키는 조회할 때 새로 뽑으므로 모든 조회가 성공하지는 않으며
성공 횟수는 실행할 때마다 달라질 수 있다. 난수를 뽑는 시간도 측정값에 들어간다.
-/

def benchmarkRandom (n : Nat) : IO (Nat × Nat) :=
  benchmarkLookup n (fun _ => do return Int64.ofInt (Int.ofNat (← IO.rand 0 (n - 1))))

def benchmarkConsecutive (n : Nat) : IO (Nat × Nat) :=
  benchmarkLookup n (fun i => pure (Int64.ofInt (Int.ofNat i)))

/-!
`#eval benchmarkConsecutive 100` 같은 작은 시험은 에디터에서 바로 실행할 수 있다. 제대로 측정하려면
`lakefile.toml` 옆에 `BenchTree.lean` 파일을 만들고 다음 내용을 넣는다.

```
import SoftwareFoundation.«03_VFA».ch10_Extract
open VFA.Extract

def report (name : String) (run : IO (Nat × Nat)) : IO Unit := do
  let (hits, nanos) ← run
  IO.println s!"{name}: {hits} hits, {nanos / 1000} microseconds"

def main : IO Unit := do
  report "1000000 random" (benchmarkRandom 1000000)
  report "20000 random" (benchmarkRandom 20000)
  report "20000 consecutive" (benchmarkConsecutive 20000)
```

`lake build`를 실행한 뒤에는 실행 파일을 만들지 않고 인터프리터로 실행할 수 있다.

```
lake env lean --run BenchTree.lean
```

Apple M5 Pro에서 Lean 4.36으로 한 번 실행한 결과는 다음과 같다.

```
1000000 random: 631490 hits, 2242572 microseconds
20000 random: 12643 hits, 25742 microseconds
20000 consecutive: 20000 hits, 13222233 microseconds
```

네이티브 코드로 컴파일하면 더 빠르다. `lakefile.toml` 끝에 다음을 추가하고

```
[[lean_exe]]
name = "benchtree"
root = "BenchTree"
```

`lake exe benchtree`를 실행한다. 같은 컴퓨터에서 한 번 실행한 결과다.

```
1000000 random: 631732 hits, 405103 microseconds
20000 random: 12617 hits, 2116 microseconds
20000 consecutive: 20000 hits, 262238 microseconds
```

수치는 컴퓨터마다 다르고 실행할 때마다 조금씩 달라진다. 중요한 것은 줄 사이의 비교다.

연속된 정수에서 훨씬 느린 이유는 이 입력이 이진 탐색 트리의 최악의 경우를 만들기 때문이다. 연산 시간이 로그
시간이 아니라 선형 시간이 된다. 로그 시간을 보장하려면 균형 탐색 트리가 필요하다. `Redblack`에서 이를 다룬다.
-/

end VFA.Extract
