import SoftwareFoundation.«06_SLF».ch06_Rules

/-!
# 배열을 다루는 프로그램의 추론
-/

namespace SLF.Arrays

open SLF.Hprop SLF.Triples

/-!
## 기본 내용

이 장에서는 분리 논리로 ML 방식의 배열 연산을 명세하는 방법을 살펴본다. ML 계열 언어에서 크기가 `n`인
배열은 크기가 `n+1`인 메모리 블록을 차지한다. 헤더 필드 하나에 배열의 길이를 저장하기 때문이다. 배열에
`get`이나 `set` 연산을 수행하려면 배열 객체를 가리키는 포인터, 즉 헤더 셀의 주소와 연산을 수행할 인덱스를
함께 넘긴다.

먼저 `harray xs p` 형태의 표현 술어로 배열 전체를 다루는 명세(_large-footprint_)를 살펴본다. 이어서 같은
연산을 필요한 셀만으로 기술하는 명세(_small-footprint_)를 소개한다. 이때 각 셀은 `hcell v p i`로, 헤더
필드는 `hheader n p`로 나타낸다. 배열의 길이를 읽을 때는 헤더 셀 술어 하나면 충분하다.

배열 구간을 다루는 재귀 함수 `quicksort`를 예로 들어, 필요한 셀만 명세하면 추론이 어떻게 쉬워지는지
살펴본다. 구간은 힙 술어 `hseg xs p i`로 나타낸다. 이렇게 구간을 나누면 재귀 호출이 다루지 않는 부분을
프레임으로 떼어 둘 수 있다.

'더 자세히'에서는 퀵 정렬의 정확성을 온전히 증명하는 데 필요한 이론을 다루고, 배열에서 셀 하나를 꺼냈다가
돌려놓는 보조정리를 증명한다. '선택 학습'에서는 블록 할당과 포인터 연산으로 `make`, `length`, `get`, `set`을
구현하고 검증한다. 부록에서는 `pivot` 함수를 검증한다. `quicksort` 자체에 관한 증명은 연습문제이며, 이
파일에 답을 싣지 않았다.

앞 장에서처럼 분리 논리곱 `hstar`는 `⋆`로, 셀 하나를 나타내는 술어 `hsingle p v`는 `p ↦ₕ v`로 쓴다. 이
표기는 이 파일 안에서만 유효하다.
-/

local infixr:65 " ⋆ " => hstar
local infix:70 " ↦ₕ " => hsingle

/-!
### 배열을 나타내는 힙 술어

주소 `p`에 있는 길이 `n`인 배열은 메모리에 다음과 같이 놓인다.

```
address    p      p+1      p+2     ...    p+n
         +-----+--------+--------+-----+----------+
content  |  n  | item 0 | item 1 | ... | item n-1 |
         +-----+--------+--------+-----+----------+
```

이 배치를 네 개의 술어로 기술한다.

  - `hheader n p`는 주소 `p`에 있는 배열의 헤더 셀에 길이 `n`이 들어 있다는 뜻이다. `p ↦ₕ .int n`과 같다.
  - `hcell v p i`는 배열 `p`에서 인덱스 `i`인 셀에 값 `v`가 들어 있다는 뜻이다. 이 셀의 주소는
    `p + 1 + i`이며, `+ 1`은 헤더 셀을 건너뛰는 몫이다.
  - `hseg xs p j`는 '배열 구간'을 나타낸다. 인덱스 `j`부터 이어지는 셀들의 내용을 리스트 `xs`로 기술한다.
    헤더는 포함하지 않는다.
  - `harray xs p`는 배열 전체를 나타낸다. `xs`의 길이를 저장한 헤더와, 인덱스 `0`에서 시작해 모든 셀을
    포괄하는 구간으로 이루어진다.

이 책의 메모리 모델에서 주소는 자연수지만 프로그램의 정수는, 따라서 인덱스도, 타입이 `Int`다. `hcell`이
조금 복잡해 보이는 이유가 여기에 있다. 주소는 `i.natAbs`로 계산하고, 정의에 `0 ≤ i`라는 조건도 넣는다. 이
순수 조건이 없다면 `hcell v p (-1)`은 주소 `p + 1 + 1`의 셀, 곧 인덱스 `1`의 셀을 가리키게 된다. 조건이
있으므로 `hcell v p (-1)`을 만족하는 힙은 하나도 없다.
-/

def hheader (n : Int) (p : Nat) : HProp Val := hsingle p (.int n)
def hcell (v : Val) (p : Nat) (i : Int) : HProp Val :=
  hstar (hsingle (p + 1 + i.natAbs) v) (hpure (0 ≤ i))
def hseg : List Val → Nat → Int → HProp Val
  | [], _, _ => hempty
  | x :: xs, p, j => hstar (hcell x p j) (hseg xs p (j + 1))
def harray (xs : List Val) (p : Nat) : HProp Val :=
  hstar (hheader xs.length p) (hseg xs p 0)

example (v : Val) (p : Nat) (h : State) : ¬ hcell v p (-1) h := by
  rintro ⟨_, _, _, ⟨_, nonneg⟩, _⟩
  omega

/-!
### 배열 전체를 다루는 연산 명세

지금은 네 가지 배열 연산의 _명세_만 살펴보자. 각 연산은 프로그래밍 언어의 값이며, `callArgs`로 인자에
적용한다. 구현은 이 장의 끝에서 다룬다. 배열을 사용하는 프로그램은 명세만 알면 되기 때문이다. 그래서 네
연산을 매개변수로 받는 구조체 `ArraySpecs`에 명세를 모아 적는다. 구조체의 필드는 모두 명제이므로
`ArraySpecs make length get set` 타입의 값은 주어진 네 연산이 배열답게 동작한다는 증명이 된다. 우리가 구현할
연산에 대한 증명은 장 끝부분의 정리 `array_specs`에서 얻는다.

`make n v`는 길이가 `n`인 배열을 새로 할당하고 모든 셀에 값 `v`를 넣는다. 명세에서는 길이 `n`이 0 이상이어야
한다. 결과 배열은 값 `v`를 `n`번 나열한 리스트로 나타낸다. 이 리스트가 `List.replicate n.natAbs v`이고, 여기서
`Int.natAbs`는 정수 `n`을 자연수로 바꾼다.

`length p`는 주소 `p`에 할당된 배열의 길이를 반환한다. 이 명세는 `harray xs p` 형태의 힙 술어를 요구하며,
반환값이 명세에 쓰인 리스트 `xs`의 길이와 같다고 보장한다. 사후조건에 `harray xs p`를 다시 적는 이유는 이
연산이 배열을 바꾸지 않는다는 것을 나타내기 위해서다.

`get p i`는 주소 `p`에 있는 배열에서 `i`번째 셀에 저장된 값을 반환한다. 사전조건은 배열을 `harray xs p`로
나타내고 `i`가 유효한 인덱스여야 한다고 요구한다. 즉, `i`는 0 이상이고 `xs`의 길이보다 작아야 한다.
사후조건은 반환값이 리스트 `xs`의 `i`번째 원소인 `cellAt xs i.natAbs`라고 명시한다. 배열의 내용이 그대로이므로
사후조건에도 `harray xs p`가 들어간다.

함수 `cellAt`은 자연수 인덱스로 리스트의 원소를 읽는다. Lean에서 `xs[k]`라고 쓰려면 `k < xs.length`의 증명이
필요하다. 여기서는 명제를 가볍게 쓰려고 `Option`을 반환하는 `xs[k]?`를 사용하고, 인덱스가 범위를 벗어나면
`.uninit`을 대신 돌려준다. 명세의 전제가 그런 경우를 배제한다.
-/

def cellAt (xs : List Val) (k : Nat) : Val := xs[k]?.getD .uninit

/-!
`set p i v`는 주소 `p`에 있는 배열의 `i`번째 셀을 `v`로 갱신한다. 명세의 사전조건은 `get`과 같다. `harray xs p`와
`0 ≤ i ∧ i < xs.length`가 필요하다. 사후조건에서는 갱신한 배열을 `harray ys p`로 나타낸다. 여기서 `ys`는
리스트 `xs`의 `i`번째 원소를 `v`로 바꾼 결과인 `xs.set i.natAbs v`다.
-/

/-- 큰 풋프린트 명세. 모든 사전조건이 배열 전체를 소유한다. -/
structure ArraySpecs (make length get set : Val) : Prop where
  make_spec : ∀ (n : Int) (v : Val), 0 ≤ n →
    triple (callArgs (.val make) [.val (.int n), .val v]) hempty
      (fun r h => ∃ p, r = .loc p ∧ harray (List.replicate n.natAbs v) p h)
  length_spec : ∀ (xs : List Val) (p : Nat),
    triple (.app (.val length) (.val (.loc p))) (harray xs p)
      (fun r => hpure (r = .int xs.length) ⋆ harray xs p)
  get_spec : ∀ (xs : List Val) (p : Nat) (i : Int), 0 ≤ i ∧ i < xs.length →
    triple (callArgs (.val get) [.val (.loc p), .val (.int i)]) (harray xs p)
      (fun r => hpure (r = cellAt xs i.natAbs) ⋆ harray xs p)
  set_spec : ∀ (xs : List Val) (p : Nat) (i : Int) (v : Val), 0 ≤ i ∧ i < xs.length →
    triple (callArgs (.val set) [.val (.loc p), .val (.int i), .val v]) (harray xs p)
      (fun _ => harray (xs.set i.natAbs v) p)

/-!
`make n v`가 만든 배열을 외연적으로 기술할 수도 있다. 길이가 `n`이고 모든 원소가 `v`인 리스트 `xs`라고
명세하면 된다. 다른 연산과 함께 증명할 `triple_array_make'`의 사후조건은 다음과 같다.

```lean
fun r h => ∃ p xs, r = .loc p ∧ harray xs p h ∧ n = xs.length ∧
  ∀ i : Int, 0 ≤ i ∧ i < n → cellAt xs i.natAbs = v
```

이처럼 `make`의 사후조건은 두 가지 방식으로 나타낼 수 있다. `make_spec`의 `List.replicate`처럼 프로그램 연산에
대응하는 논리 연산으로 결과를 기술할 수도 있고, 셀마다 어떤 값이 들어가는지 명시해 외연적으로 기술할 수도
있다. `make` 외에도 많은 배열 연산에서 같은 선택을 하게 된다. 정해진 규칙은 없지만, 이 책에서 첫 번째 방식을
주로 쓰는 데에는 다음과 같은 이유가 있다.

첫째, 논리 연산으로 사후조건을 쓰면 명세가 짧아진다.

둘째, 배열 연산을 여러 번 이어서 수행할 때 어떻게 추론할지를 생각해 보자. 다음 프로그램 조각을 예로 들 수
있다.

```ocaml
let t = Array.make n v in
t.(i) <- w;
t.(j)
```

논리 연산을 쓰면 마지막에 배열에서 읽은 값을 `cellAt ((List.replicate n.natAbs v).set i.natAbs w) j.natAbs`로
나타낼 수 있다. `i ≠ j`이면 이 식은 다시 쓰기를 통해 `v`로 단순화된다. 산술 조건만 준비하면 나머지 추론은 식
자체를 바꿔 쓰는 것으로 끝난다.
-/

example (n i j : Int) (v w : Val) (hi : 0 ≤ i) (hj : 0 ≤ j ∧ j < n) (ne : i ≠ j) :
    cellAt ((List.replicate n.natAbs v).set i.natAbs w) j.natAbs = v := by
  have different : i.natAbs ≠ j.natAbs := by omega
  have inside : j.natAbs < n.natAbs := by omega
  simp [cellAt, different, inside]

/-!
외연적으로 기술하면 `Array.make n v`의 결과는 모든 유효한 인덱스 `k`에 대해 `cellAt xs k = v`를 만족하는 배열
`xs`다. 같은 방식으로 `t.(i) <- w`의 결과는 `cellAt ys i = w`이고, `k ≠ i`인 모든 유효한 인덱스 `k`에 대해
`cellAt ys k = cellAt xs k`인 배열 `ys`다. 마지막에 읽은 값은 `cellAt ys j`가 된다. `i ≠ j`라는 가정 아래 이 값이
`v`임을 보이려면 두 가설을 한 번씩 써야 한다. 먼저 `cellAt ys j`를 `cellAt xs j`로 바꿔 쓰고, 다시 `v`로 바꿔
쓴다.
-/

example (xs ys : List Val) (i j : Nat) (v : Val) (hj : j < xs.length) (ne : j ≠ i)
    (made : ∀ k, k < xs.length → cellAt xs k = v)
    (kept : ∀ k, k ≠ i → k < xs.length → cellAt ys k = cellAt xs k) : cellAt ys j = v := by
  rw [kept j ne hj, made j hj]

/-!
두 방식 모두 쓸 수 있다. 다만 프로그램 함수에 대응하는 논리 함수를 쓰면 가설이 짧아지고 다시 쓰기로 식을 자동
단순화하기도 쉬워진다. 물론 논리 함수를 정의하는 데는 수고가 들 수 있다. `List.replicate`와 `List.set`처럼
라이브러리에 이미 있는 함수라면 그 수고도 들지 않는다.
-/

/-!
### 필요한 셀만 다루는 배열 연산 명세

배열 전체를 다루는 명세만으로도 배열을 조작하는 순차 프로그램을 검증할 수 있다. 하지만 한 배열의 독립된 두
구간을 동시에 갱신하는 병렬 프로그램을 검증하기에는 한계가 있다. 배열 전체가 아니라 특정 셀들에 대한 소유권만
요구하면, 순차 프로그램 중에도 검증이 더 쉬워지는 경우가 있다.

예를 들어 분할 정복 함수 `quicksort`는 주어진 범위 안의 원소들을 정렬한다. `quicksort`는 순차 함수지만, 해당
구간만 명세하면 재귀 호출이 구간 밖의 셀을 바꾸지 않는다는 사실을 일일이 적을 필요가 없다.

이제 개별 셀을 다루는 연산과 배열 구간을 다루는 연산에 대해 필요한 메모리만 담은 명세를 살펴보고, 구간 명세로
퀵 정렬을 명세한다.

배열의 길이를 읽을 때는 헤더 필드의 힙 술어만 있으면 된다. 길이를 알아내기 위해 배열 원소가 들어 있는
셀까지 소유할 필요는 없다.

배열의 특정 셀을 읽거나 쓰려면 그 셀에 해당하는 `hcell` 술어만 있으면 된다. 헤더 셀이나 배열의 다른 셀까지
소유할 필요는 없다. 인덱스 `i`에 관한 전제도 필요 없다. `hcell v p i`를 소유한다는 사실이 이미 `0 ≤ i`이고 그
셀이 있다는 것을 보장하기 때문이다.
-/

/-- 작은 풋프린트 명세. 사전조건은 필요한 셀 하나만 소유한다. -/
structure ArrayCellSpecs (length get set : Val) : Prop where
  length_spec : ∀ (n : Int) (p : Nat),
    triple (.app (.val length) (.val (.loc p))) (hheader n p)
      (fun r => hpure (r = .int n) ⋆ hheader n p)
  get_spec : ∀ (v : Val) (p : Nat) (i : Int),
    triple (callArgs (.val get) [.val (.loc p), .val (.int i)]) (hcell v p i)
      (fun r => hpure (r = v) ⋆ hcell v p i)
  set_spec : ∀ (p : Nat) (i : Int) (v w : Val),
    triple (callArgs (.val set) [.val (.loc p), .val (.int i), .val v]) (hcell w p i)
      (fun _ => hcell v p i)

/-!
엄밀히 말하면 ML 런타임은 `get`과 `set`을 실행할 때 주어진 인덱스가 배열 범위 안에 있는지 검사한다. 이때 헤더
필드를 읽으므로 `get`과 `set`의 명세에도 헤더 셀이 필요해 보일 수 있다. 하지만 프로그램의 정확성을 검증할
때는 `hheader` 술어를 제공할 필요가 없다. _런타임 시스템 자체_를 형식적으로 검증한다면 헤더를 읽기 전용 셀로
보고, 클라이언트 코드와 런타임이 이 셀에 대한 접근 권한을 나누어 가진다고 설명할 수 있다. 이렇게 권한을
나누는 데에는 분리 논리의 '분수 권한(fractional permissions)'이라는 개념을 쓴다. 이 개념은 이 강의의 범위를
조금 벗어난다. 이 장 끝에서 구현하는 연산은 범위를 검사하지 않는다. 잘못된 접근을 막는 것은 명세다.
-/

/-!
### 배열 구간을 나타내는 힙 술어

지금까지는 `hheader`와 `hcell`로 각 연산에 필요한 최소 메모리 영역을 명세했다. 그런데 배열을 생성하면
`harray xs p` 형태의 힙 술어를 얻는다. 따라서 `harray`를 `hheader` 하나와 여러 `hcell`을 분리 논리곱으로 연결한
형태로 바꾸는 방법을 살펴볼 필요가 있다.

`hseg xs p j`는 인덱스 `j`부터 연속한 각 셀에 `hcell`을 적용하고 이를 분리 논리곱으로 연결한 것이다. 예를 들어
원소가 세 개인 구간을 펼치면 셀 세 개가 나오며, 그 주소는 `p+1+j`, `p+2+j`, `p+3+j`다.
-/

example (x₀ x₁ x₂ : Val) (p : Nat) (j : Int) :
    hseg [x₀, x₁, x₂] p j = hcell x₀ p j ⋆ hcell x₁ p (j + 1) ⋆ hcell x₂ p (j + 1 + 1) := by
  simp only [hseg, hstar_hempty_r]

/-!
리스트가 비어 있으면 `hseg [] p j`는 빈 힙 술어다. 이 술어만으로는 `j`가 배열에서 유효한 인덱스라고 할 수
없다.
-/

theorem hseg_nil (p : Nat) (j : Int) : hseg [] p j = hempty := rfl

/-!
리스트의 원소가 하나뿐이면 `hseg [v] p j`는 `hcell v p j`와 같다. 정의를 펼치면 `hcell v p j ⋆ hempty`가 나오므로
이 등식은 `rfl`로 증명되지 않고, `hstar_hempty_r`에서 따라 나온다.
-/

theorem hseg_one (v : Val) (p : Nat) (j : Int) : hseg [v] p j = hcell v p j :=
  hstar_hempty_r _

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (hseg_app)

연속한 셀 구간을 두 부분으로 나누는 방법을 보여 주는 정리가 있다. 원소가 `xs ++ ys`인 구간의 힙 술어를 앞쪽
`xs` 구간의 술어와 뒤쪽 `ys` 구간의 술어로 나눌 수 있다. 아래 명제에 등호를 쓴 것은 언제든 두 부분을 원래
형태로 합칠 수도 있다는 뜻이다.

이 연습문제의 풀이는 이미 파일에 들어 있다. 증명을 읽기 전에 직접 시도해 보자. `hseg`의 재귀 호출에서 시작
인덱스가 바뀌므로 `induction xs generalizing j`를 사용한다. 분리 논리곱은 `hstar_hempty_l`과 `hstar_assoc`
등식으로 정리한다. 마지막으로 두 시작 인덱스가 같다는 목표가 남는데, `List.length_cons`를 펼치면 `omega`로
증명할 수 있다.
-/

theorem hseg_app (xs ys : List Val) (p : Nat) (j : Int) :
    hseg (xs ++ ys) p j = hstar (hseg xs p j) (hseg ys p (j + xs.length)) := by
  induction xs generalizing j with
  | nil => simp [hseg, hstar_hempty_l]
  | cons x xs ih =>
    have shift : j + 1 + (xs.length : Int) = j + ((x :: xs).length : Int) := by
      simp only [List.length_cons]
      omega
    simp only [List.cons_append, hseg, hstar_assoc, ih, shift]

/-!
프로그램을 검증할 때는 다음 두 정리가 유용하다. `hseg_cons`는 구간의 첫 번째 셀을, `hseg_last`는 마지막 셀을
분리한다. 첫 번째 정리는 `hseg`의 정의 그대로이므로 `rfl`로 증명된다.
-/

theorem hseg_cons (x : Val) (xs : List Val) (p : Nat) (j : Int) :
    hseg (x :: xs) p j = hstar (hcell x p j) (hseg xs p (j + 1)) := rfl

theorem hseg_last (v : Val) (p : Nat) (j : Int) (xs : List Val) :
    hseg (xs ++ [v]) p j = hstar (hseg xs p j) (hcell v p (j + xs.length)) := by
  rw [hseg_app]
  simp [hseg, hstar_hempty_r]

/-!
이 정리들을 조금 바꾸어 쓰면 따로 떼어 낸 첫 셀이나 끝 셀을 나머지 구간에 다시 합치기 쉽다. 이렇게 바꾼
명제에서는 오프셋이 문법적으로 정확히 `j + 1`이나 `j + xs.length` 꼴일 필요가 없다. 그 대신 오프셋이 그 식과
같다는 산술 등식을 전제로 둔다. 대개 `omega`로 이 등식을 증명할 수 있다. `rw`나 `exact`는 예를 들어
`j + 1 + xs.length`와 `j + (xs.length + 1)`이 같은 정수라는 사실을 모르므로 이런 형태가 필요하다.
-/

theorem hseg_cons_r (xs : List Val) (v : Val) (p : Nat) (j₁ j₂ : Int) (e : j₂ = j₁ + 1) :
    SLF.Himpl.himpl (hstar (hcell v p j₁) (hseg xs p j₂)) (hseg (v :: xs) p j₁) := by
  subst j₂
  exact SLF.Himpl.himpl_refl _

theorem hseg_app_r (p : Nat) (xs ys : List Val) (j₁ j₂ : Int) (e : j₂ = j₁ + xs.length) :
    SLF.Himpl.himpl (hstar (hseg xs p j₁) (hseg ys p j₂)) (hseg (xs ++ ys) p j₁) := by
  rw [e, hseg_app]
  exact SLF.Himpl.himpl_refl _

theorem hseg_last_r (v : Val) (p : Nat) (j : Int) (xs : List Val) (j' : Int) (e : j' = j + xs.length) :
    SLF.Himpl.himpl (hstar (hseg xs p j) (hcell v p j')) (hseg (xs ++ [v]) p j) := by
  rw [e, hseg_last]
  exact SLF.Himpl.himpl_refl _

/-!
같은 이유로 `hseg xs p j₁`과 `hseg xs p j₂`가 일치하지 않는 상황도 자주 만난다. `j₁`과 `j₂`가 같음을 증명할 수
있어도 두 식이 단일화되지 않을 수 있기 때문이다. 다음 보조정리로 그 차이를 메운다.
-/

theorem hseg_start_eq (xs : List Val) (p : Nat) {j₁ j₂ : Int} (e : j₁ = j₂) :
    SLF.Himpl.himpl (hseg xs p j₁) (hseg xs p j₂) := by
  subst j₂
  exact SLF.Himpl.himpl_refl _

/-!
### 구간 술어에서 유도한 배열 연산 명세

`quicksort`처럼 배열 구간을 다루는 프로그램을 추론할 때는 `make`, `length`, `get`, `set`을 `hheader`와 `hseg`만으로
명세하면 편리하다. 앞서 제시한 `ArrayCellSpecs`의 `length_spec`은 `hheader`로 `length`를 명세한다. 나머지
연산에는 아래와 같이 유도한 명세를 사용한다.

프로그램에 넘기는 인덱스 `i`는 여전히 배열의 시작점부터 센다. 따라서 `j`에서 시작하는 구간에서 접근하는 원소는
리스트 `xs`의 `i - j`번째 원소다.
-/

/-- 배열 세그먼트로 나타낸 명세. -/
structure ArraySegmentSpecs (make get set : Val) : Prop where
  make_spec : ∀ (n : Int) (v : Val), 0 ≤ n →
    triple (callArgs (.val make) [.val (.int n), .val v]) hempty (fun r h => ∃ p, r = .loc p ∧
      (hheader n.natAbs p ⋆ hseg (List.replicate n.natAbs v) p 0) h)
  get_spec : ∀ (xs : List Val) (p : Nat) (i j : Int), 0 ≤ i - j ∧ i - j < xs.length →
    triple (callArgs (.val get) [.val (.loc p), .val (.int i)]) (hseg xs p j)
      (fun r => hpure (r = cellAt xs (i-j).natAbs) ⋆ hseg xs p j)
  set_spec : ∀ (xs : List Val) (p : Nat) (i j : Int) (v : Val), 0 ≤ i - j ∧ i - j < xs.length →
    triple (callArgs (.val set) [.val (.loc p), .val (.int i), .val v]) (hseg xs p j)
      (fun _ => hseg (xs.set (i-j).natAbs v) p j)


/-!
### 증명 안에서 프로그램 따라가기

프로그램에 관한 트리플을 증명하려면 본문에 대한 `Eval` 판단을 유도해야 하며, 앞으로 이런 증명을 여러 번 한다.
이 장의 프로그램은 인자가 여러 개인 커리 함수이고 본문은 `let` 바인딩의 연속이다. 그래서 보조정리 몇 개와
전술 하나를 마련해 증명을 짧게 만든다.

먼저 호출을 다룬다. 인자가 둘인 호출은 중첩된 적용이며, 안쪽 적용을 평가하면 또 다른 함수가 나온다. 관계
`CallBody f a body`는 `f`를 `a`에 적용하면 부분 적용을 거쳐 `body`를 평가하게 된다는 뜻이다.
-/

/-- 함수를 한 번 적용하면 치환을 거쳐 함수 본문으로 축약된다. 이 단계 생성자는 본문이 또 다른
    함수인 커링된 함수의 부분 적용도 다룬다. -/
inductive CallBody : Term → Val → Term → Prop where
  | fn {x body a} : CallBody (.val (.fn x body)) a (subst x a body)
  | fix {f x body a} : CallBody (.val (.fix f x body)) a (subst x a (subst f (.fix f x body) body))
  | more {f a x body b} : CallBody f a (.fn x body) →
      CallBody (.app f (.val a)) b (subst x b body)

theorem eval_call_body {f a body} (call : CallBody f a body) {s Q} (next : Eval s body Q) :
    Eval s (.app f (.val a)) Q := by
  induction call generalizing Q with
  | fn => exact Eval.appFn next
  | fix => exact Eval.appFix next
  | @more f a x body b _ ih =>
    apply Eval.appLeft (R := fun v h => v = .fn x body ∧ h = s)
    · intro v eq
      cases eq
    · exact ih (Eval.fn ⟨rfl, rfl⟩)
    · rintro v h ⟨rfl, rfl⟩
      exact Eval.appFn next

/-!
함수 `callBody?`는 그 본문을 계산하고, `callBody?_sound`는 계산 결과가 옳다고 말한다. `callBody?`는 구문 트리를
다루는 평범한 함수이므로 Lean은 이를 계산해 본문을 찾는다. 아래 매크로에 있는 증명 `rfl`이 이 계산을 일으킨다.
따라서 전술 `slf_beta`는 호출에 관한 목표를, 인자를 대입한 함수 본문에 관한 목표로 바꾼다.
-/

/-- 커링된 함수를 적용했을 때의 본문을 구한다. 본문의 효과는 실행하지 않는다. -/
def callBody? : Term → Val → Option Term
  | .val (.fn x t), a => some (subst x a t)
  | .val (.fix f x t), a => some (subst x a (subst f (.fix f x t) t))
  | .app f (.val v), a =>
    match callBody? f v with
    | some (.fn x t) => some (subst x a t)
    | _ => none
  | _, _ => none

theorem callBody?_sound (f : Term) (a : Val) (t : Term) (eq : callBody? f a = some t) :
    CallBody f a t := by
  cases f with
  | val v =>
    cases v <;> simp [callBody?] at eq
    all_goals subst t
    · exact .fn
    · exact .fix
  | app f arg =>
    cases arg <;> try simp [callBody?] at eq
    rename_i v
    cases partialBody : callBody? f v with
    | none => simp [partialBody] at eq
    | some u =>
      cases u <;> simp [partialBody] at eq
      subst t
      exact .more (callBody?_sound f _ _ partialBody)
  | var | fn | fix | seq | letE | ite => simp [callBody?] at eq
termination_by structural f

/-- 커링된 호출을 축약하고 치환된 프로그램 본문을 목표로 남긴다. -/
scoped macro "slf_beta" : tactic => `(tactic| refine eval_call_body (callBody?_sound _ _ _ rfl) ?_)

/-!
다음은 `let` 바인딩이다. 규칙 `Eval.letE`를 쓰려면 바인딩하는 항의 사후조건을 제시해야 한다. 산술 연산처럼 순수한
계산이라면 결과는 값 `v` 하나로 정해지고 상태도 변하지 않는다. `eval_let_result`가 이 경우를 맡는다. 메모리를
읽는 항이라면 명세가 `fun w => hpure (w = v) ⋆ P` 꼴이다. 이때 `eval_let_read`는 값 `v`를 대입하고 `P`가 기술하는
자원을 넘겨준다.
-/

/-- 중간 결과가 순수하면 본문에 치환할 값과 상태가 모두 정해진다. -/
theorem eval_let_result {s : State} {x : String} {t body : Term} {Q : Post} (v : Val)
    (first : Eval s t (fun w h => w = v ∧ h = s)) (next : Eval s (subst x v body) Q) :
    Eval s (.letE x t body) Q := by
  exact Eval.letE first (fun _ _ ⟨rfl, rfl⟩ => next)

/-- 읽기 명세를 사용하되 사후조건의 자원을 그대로 유지한다. -/
theorem eval_let_read {s : State} {x : String} {t body : Term} {Q : Post}
    (v : Val) (P : HProp Val) (first : Eval s t (fun w => hstar (hpure (w = v)) P))
    (next : ∀ h, P h → Eval h (subst x v body) Q) : Eval s (.letE x t body) Q := by
  refine Eval.letE first ?_
  intro w h hp
  obtain ⟨rfl, hh⟩ := (hstar_hpure_l _ _ _).mp hp
  exact next h hh

/-!
마지막으로 명세가 현재 상태의 일부만 기술하는 함수 호출이 있다. 여기에는 프레임을 자동으로 찾아 주는 기능이
없다. `Triples` 장의 보조정리 `triple_frame`에 호출이 건드리지 않는 힙 부분을 넘겨 직접 적용한다. 프레임이 분리
논리곱의 오른쪽에 있지 않으면 `hstar_comm`, `hstar_assoc`, `hstar_comm_assoc`으로 자리를 옮긴다.
-/

/-!
### 퀵 정렬의 안전성 검증

분할 정복 방식의 `quicksort` 함수를 검증하면서 구간 명세가 어떻게 쓰이는지 살펴보자. 간단히 하기 위해 배열에는
정수만 저장한다고 하자. 퀵 정렬은 표준적인 방식으로 구현하며, 보조 함수 `pivot`을 사용한다. `pivot p i n`은 배열
`p`에서 인덱스 `i`부터 원소 `n`개로 이루어진 구간을 처리한다. 먼저 구간 안에서 임의의 원소를 피벗으로 고른다.
이어서 피벗 이하인 값과 피벗보다 큰 값이 나뉘도록 구간의 원소를 재배열한 뒤, 피벗이 최종적으로 저장된
인덱스를 반환한다.

```ocaml
(* pivot modifies an array p, and returns the index j of a pivot
   value x, with i <= j < i+n, such that elements at the indices from i
   to j-1 are smaller than or equal to x, and elements at the indices
   from j+1 to i+n-1 are greater than x. *)
let pivot p i n = ...

(* quicksort sorts an array p on the range of indices from i to i+n-1. *)
let rec quicksort p i n =
  if n > 1 then begin
    let j = pivot p i n in
    let n1 = j - i in
    quicksort p i n1;
    quicksort p (j+1) (n-n1-1)
  end
```

`pivot`의 본문은 아직 적지 않았다. 구현 하나를 부록에서 소개한다.

`quicksort`의 기능적 정확성 전체를 증명하기에 앞서 안전성과 종료성을 먼저 증명하자. 핵심은 배열 구간 명세를
이용해 모든 배열 접근이 유효함을 보이는 것이다. 이 안전성 증명을 따라가면 각 재귀 호출에서 건드리지 않는
부분을 프레임 규칙으로 처리하는 과정 등 소유권 추론의 요점을 볼 수 있다. '더 자세히'에서는 이 명세를 확장해
`quicksort`가 입력 배열을 올바르게 정렬한다는 것까지 기술한다.

먼저 `pivot`을 살펴보자. 안전성 명세에 따르면 `pivot p i n`은 배열 `p`에서 인덱스 `i`부터 크기가 `n`인 구간을
다룬다. 이 구간의 내용은 사전조건에서 리스트 `xs`로 나타낸다. 사후조건에서는 길이가 같고 `as ++ x :: bs`로
분해되는 리스트로 나타낸다. 여기서 `x`가 피벗 값이고 `as.length`는 피벗의 위치를 알려 준다. 전체 정확성을 증명할
때는 `as`에는 `x` 이하인 값만 있고 `bs`에는 `x`보다 큰 값만 있다는 조건도 둔다. 안전성을 증명하는 데에는 이
조건들이 필요하지 않다.
-/

/-- `pivot`은 자신의 세그먼트 안에만 접근하며, 그 세그먼트에 속한 셀의 인덱스를 반환한다. -/
def PivotSafetySpec (pivot : Val) : Prop :=
  ∀ (p : Nat) (i n : Int) (xs : List Val), n = xs.length → 1 ≤ n →
    triple (callArgs (.val pivot) [.val (.loc p), .val (.int i), .val (.int n)])
      (hseg xs p i) (fun r h => ∃ (j : Int) (x : Val) (as bs : List Val),
        r = .int j ∧ hseg (as ++ x :: bs) p i h ∧ (as ++ x :: bs).length = xs.length ∧
        j - i = as.length)

/-!
이 명세는 `pivot`이 무엇을 계산하는지 거의 말하지 않는다. 아무것도 재배열하지 않고 첫 번째 셀의 인덱스를
반환하는 함수도 명세를 만족한다. 이 사실을 증명하면서 `slf_beta`를 처음으로 써 보자.
-/

def val_pivot_first : Val :=
  (.fn "p" (.fn "i" (.fn "n" (.var "i"))))

theorem triple_pivot_first_safety : PivotSafetySpec val_pivot_first := by
  intro p i n xs count nonempty h seg
  slf_beta
  cases xs with
  | nil =>
    simp only [List.length_nil] at count
    omega
  | cons x xs => exact Eval.val ⟨i, x, [], xs, rfl, seg, rfl, by simp⟩

/-!
이제 재귀 함수 `quicksort p i n`은 배열 `p`에서 인덱스 `i`부터 길이 `n`인 구간을 정렬한다. 피벗 함수를 매개변수로
받도록 정의했으므로 `val_quicksort`는 프로그램을 만들어 내는 Lean 함수다.
-/

def val_quicksort (pivot : Val) : Val :=
  (.fix "f" "p"
    (.fn "i"
      (.fn "n"
        (.letE "b" (binary .gt (.var "n") (.val (.int 1)))
          (.ite (.var "b")
            (.letE "j" (callArgs (.val pivot) [(.var "p"), (.var "i"), (.var "n")])
              (.letE "n1" (binary .sub (.var "j") (.var "i"))
                (.seq (callArgs (.var "f") [(.var "p"), (.var "i"), (.var "n1")])
                  (.letE "i2" (binary .add (.var "j") (.val (.int 1)))
                    (.letE "n3" (binary .sub (.var "n") (.var "n1"))
                      (.letE "n2" (binary .sub (.var "n3") (.val (.int 1)))
                        (callArgs (.var "f") [(.var "p"), (.var "i2"), (.var "n2")])))))))
            (.val .unit))))))

/-!
#### 연습문제: 별 4개, 표준, 특히 유용 (triple_quicksort_safety_of_pivot)

`quicksort`가 배열의 지정된 구간에서만 동작하고 다른 셀에는 영향을 주지 않음을 증명하라. 이 성질은 아래 명세에
표현되어 있으며, `PivotSafetySpec`을 만족하는 모든 피벗 함수에 대해 성립한다.

힌트: 재귀 호출은 더 짧은 구간을 다루므로 길이에 대한 강한 귀납법을 쓴다.

```lean
generalize size : xs.length = k
induction k using Nat.strongRecOn generalizing xs i n with
| ind k ih => ...
```

`slf_beta`를 쓴 다음, 산술 연산에는 `eval_let_result`를, `pivot` 호출에는 가설 `pivot_safe`와 함께 `Eval.letE`를, 첫
번째 재귀 호출에는 `triple_frame`, `ih`와 함께 `Eval.seq`를 사용한다. 재귀 호출에 필요한 구간은 `hseg_app`과
`hseg_cons`로 떼어 낸다.
-/

theorem triple_quicksort_safety_of_pivot (pivot : Val) (pivot_safe : PivotSafetySpec pivot)
    (p : Nat) (i n : Int) (xs : List Val) (count : n = xs.length) (start : 0 ≤ i) :
    triple (callArgs (.val (val_quicksort pivot)) [.val (.loc p), .val (.int i), .val (.int n)])
      (hseg xs p i) (fun _ => hexists (fun ys : List Val =>
        hpure (ys.length = xs.length) ⋆ hseg ys p i)) := by
  sorry

/-!
## 더 알아보기

### 정렬된 리스트의 형식화

앞의 안전성 증명을 기능적 정확성 증명으로 확장하려면 먼저 순열과 정렬의 개념을 형식화해야 한다.

술어 `Permut xs ys`는 `ys`가 `xs`의 순열이라는 뜻이다. 첫 번째 생성자는 리스트에서 이웃한 두 덩어리를 맞바꾸고, 두
번째 생성자는 순열을 합성한다. Lean 라이브러리에도 `List.Perm`이라는 관계가 있지만, 이 장 안에서 모두 해결하려고
직접 정의한다.
-/

inductive Permut {α : Type} : List α → List α → Prop where
  | mid (a b c d : List α) : Permut (a ++ b ++ c ++ d) (a ++ c ++ b ++ d)
  | trans {a b c} : Permut a b → Permut b c → Permut a c

/-!
술어 `Permut`는 반사성과 대칭성을 만족한다.
-/

theorem permut_refl (xs : List α) : Permut xs xs := by
  simpa using (Permut.mid ([] : List α) [] [] xs)

theorem permut_sym {xs ys : List α} (h : Permut xs ys) : Permut ys xs := by
  induction h with
  | mid a b c d => exact Permut.mid a c b d
  | trans _ _ ih₁ ih₂ => exact Permut.trans ih₂ ih₁

/-!
`ys`가 `xs`의 순열이면 `ys`와 `xs`의 길이는 같다.
-/

theorem permut_length {xs ys : List α} (h : Permut xs ys) : xs.length = ys.length := by
  induction h with
  | mid a b c d => simp only [List.length_append]; omega
  | trans _ _ ih₁ ih₂ => exact ih₁.trans ih₂

/-!
`xs'`가 `xs`의 순열이고 `ys'`가 `ys`의 순열이면 `xs' ++ ys'`는 `xs ++ ys`의 순열이다. 한 번에 한쪽씩 바꾼 다음 두
단계를 합성해 증명한다.
-/

private theorem permut_append_left (as : List α) {xs ys : List α} (h : Permut xs ys) :
    Permut (as ++ xs) (as ++ ys) := by
  induction h with
  | mid a b c d => simpa only [List.append_assoc] using Permut.mid (as ++ a) b c d
  | trans _ _ ih₁ ih₂ => exact .trans ih₁ ih₂

private theorem permut_append_right (as : List α) {xs ys : List α} (h : Permut xs ys) :
    Permut (xs ++ as) (ys ++ as) := by
  induction h with
  | mid a b c d => simpa only [List.append_assoc] using Permut.mid a b c (d ++ as)
  | trans _ _ ih₁ ih₂ => exact .trans ih₁ ih₂

theorem permut_app {xs xs' ys ys' : List α} (hx : Permut xs xs') (hy : Permut ys ys') :
    Permut (xs ++ ys) (xs' ++ ys') := .trans (permut_append_right ys hx) (permut_append_left xs' hy)

/-!
맨 앞이나 맨 뒤에 원소 하나를 붙이는 경우의 따름정리도 유용하다.
-/

theorem permut_cons (x : α) {xs ys : List α} (h : Permut xs ys) : Permut (x :: xs) (x :: ys) :=
  permut_append_left [x] h

theorem permut_last (x : α) {xs ys : List α} (h : Permut xs ys) :
    Permut (xs ++ [x]) (ys ++ [x]) := permut_append_right [x] h

/-!
이웃한 두 원소를 맞바꾸거나 첫 번째 원소를 맨 뒤로 옮겨도 원래 리스트의 순열이 된다.
-/

theorem permut_swap_first_two (x y : α) (xs : List α) : Permut (x :: y :: xs) (y :: x :: xs) :=
  Permut.mid [] [x] [y] xs

theorem permut_swap_first_last (x : α) (xs : List α) : Permut (x :: xs) (xs ++ [x]) := by
  simpa using Permut.mid [] [x] xs []

/-!
리스트 `xs`의 모든 원소에서 성질 `P`가 성립하면 `xs`의 어떤 순열을 택하더라도 모든 원소에서 같은 성질이
성립한다.
-/

theorem permut_Forall (P : α → Prop) {xs ys : List α} (hx : ∀ x ∈ xs, P x) (h : Permut xs ys) :
    ∀ x ∈ ys, P x := by
  induction h with
  | mid a b c d =>
    intro x hmem
    apply hx x
    simp only [List.mem_append] at hmem ⊢
    grind
  | trans _ _ ih₁ ih₂ => exact ih₂ (ih₁ hx)

/-!
술어 `Sorted xs`는 `xs`가 정렬된 정수 리스트라는 뜻이다.
-/

inductive Sorted : List Int → Prop where
  | nil : Sorted []
  | one (x) : Sorted [x]
  | cons {x y xs} : x ≤ y → Sorted (y :: xs) → Sorted (x :: y :: xs)

/-!
명제 `list_of_gt x xs`는 `xs`의 모든 원소가 `x`보다 크다는 뜻이다. 이와 짝을 이루는 `list_of_le x xs`는 `xs`의 모든
원소가 `x` 이하라는 뜻이다.
-/

def list_of_gt (x : Int) (xs : List Int) := ∀ y ∈ xs, y > x

def list_of_le (x : Int) (xs : List Int) := ∀ y ∈ xs, y ≤ x

/-!
정렬 알고리즘을 검증할 때 중요한 두 보조정리를 아래에 제시한다. 첫째, `xs`가 정렬되어 있고 `x`가 `xs`의 모든
원소보다 작다면 `xs` 맨 앞에 `x`를 붙여도 정렬된 리스트가 된다.
-/

theorem sorted_cons_gt (x : Int) (xs : List Int) (gt : list_of_gt x xs) (hs : Sorted xs) :
    Sorted (x :: xs) := by
  cases xs with
  | nil => exact .one x
  | cons y ys => exact .cons (Int.le_of_lt (gt y (by simp))) hs

/-!
둘째, `xs`가 정렬된 리스트이고 `x`가 `xs`의 모든 원소 이상이며 `x :: ys`가 정렬되어 있다면 `xs ++ x :: ys`도
정렬되어 있다. `Sorted xs`의 유도 과정에 대한 귀납법으로 증명한다.
-/

theorem sorted_app_le (x : Int) (xs ys : List Int) (hle : list_of_le x xs) (hs : Sorted xs)
    (ht : Sorted (x :: ys)) : Sorted (xs ++ x :: ys) := by
  induction hs with
  | nil => exact ht
  | one a => exact .cons (hle a (by simp)) ht
  | @cons a b bs hab _ ih =>
    exact .cons hab (ih (fun y hy => hle y (List.mem_cons_of_mem _ hy)))

/-!
### 정수 값을 담은 배열의 형식화

`quicksort`처럼 정수 리스트를 다루는 함수의 명세를 작성할 때는 변환 함수 `vals_int`가 유용하다. 이 함수는 정수
리스트(`List Int` 타입)를 값 리스트(`List Val` 타입)로 바꾼다. 특히 `hseg (vals_int xs) p i`는 정수 값을 담은 배열
구간을 나타낸다.
-/

def vals_int (xs : List Int) := xs.map Val.int

/-!
아래 등식들은 `vals_int`와 리스트 연산의 순서를 바꾸는 방법을 알려 준다. 처음 둘은 `rfl`로 성립한다. `@[simp]`를
붙이지 않았으므로 `rw [vals_int_app]`이나 `simp [vals_int_cons, length_vals_int]`처럼 필요한 등식의 이름을 적는다.
`simp [vals_int]`라고 써도 된다. 이때는 `List.map`이 드러나 라이브러리의 `simp` 보조정리가 적용되지만, 대신 목표에서
`vals_int`가 사라진다.
-/

theorem vals_int_nil : vals_int [] = [] := rfl

theorem vals_int_cons (x : Int) (xs) : vals_int (x :: xs) = Val.int x :: vals_int xs := rfl

theorem vals_int_app (xs ys : List Int) : vals_int (xs ++ ys) = vals_int xs ++ vals_int ys := by simp [vals_int]

theorem vals_int_last (x : Int) (xs : List Int) : vals_int (xs ++ [x]) = vals_int xs ++ [.int x] :=
  vals_int_app xs [x]

theorem length_vals_int (xs : List Int) : (vals_int xs).length = xs.length := by simp [vals_int]

example (x y : Int) (xs : List Int) :
    (vals_int (x :: xs ++ [y])).length = xs.length + 2 := by
  simp [vals_int_cons, vals_int_app, length_vals_int]

example (x y : Int) (xs : List Int) :
    vals_int (x :: xs ++ [y]) = .int x :: vals_int xs ++ [.int y] := by
  simp [vals_int]

/-!
### 퀵 정렬의 기능적 정확성

`quicksort`를 검증하려면 `pivot` 함수의 명세를 보강해 기능적 정확성에 관한 성질도 포함해야 한다. 피벗 연산의
사후조건은 구간의 원소를 `as ++ x :: bs`로 분해되는 리스트로 나타내며 `x`가 피벗에 해당한다. 이번에는 이
리스트가 원래 리스트의 순열이라는 조건과 `list_of_le x as`, `list_of_gt x bs`도 사후조건에 포함한다.
-/

/-- `pivot`은 정수 세그먼트를 그 원소 하나를 기준으로 나눈다. -/
def PivotSpec (pivot : Val) : Prop :=
  ∀ (p : Nat) (i n : Int) (xs : List Int), n = xs.length → 1 ≤ n →
    triple (callArgs (.val pivot) [.val (.loc p), .val (.int i), .val (.int n)])
      (hseg (vals_int xs) p i) (fun r h => ∃ (j x : Int) (as bs : List Int),
        r = .int j ∧ hseg (vals_int (as ++ x :: bs)) p i h ∧ Permut xs (as ++ x :: bs) ∧
        j - i = as.length ∧ list_of_le x as ∧ list_of_gt x bs)

/-!
부록에서는 구체적인 피벗 함수 `val_pivot`이 이 명세를 만족한다는 것을 증명한다. 검증을 마무리하는 두 연습문제
`triple_quicksort`와 `triple_quicksort_full`은 그 함수에 관한 명제이므로 이 장의 맨 끝에 둔다.

함수 `quicksort_full p`는 주소 `p`에 있는 배열의 모든 원소를 정렬한다. 헤더에서 길이를 읽은 뒤 전체 범위에
`quicksort`를 호출한다.
-/

def val_quicksort_full (pivot lengthFn : Val) : Val :=
  (.fn "p"
    (.letE "n" (callArgs (.val lengthFn) [(.var "p")])
      (callArgs (.val (val_quicksort pivot)) [(.var "p"), (.val (.int 0)), (.var "n")])))


/-!
### 힙 술어를 접고 펼치기

ML 프로그램에서 블록을 할당할 때 쓰는 표준 메모리 배치에 따라, 길이가 `n`인 ML식 배열을 크기가 `n+1`인 메모리
블록으로 나타냈다. `hheader`, `hcell`, `hseg`, `harray`는 `hsingle`을 바탕으로 한 평범한 Lean 정의이고, `hsingle`은
주소에서 값으로 가는 유한 맵에 대한 술어다. 배열을 사용하는 프로그램을 증명할 때 `hheader`를 펼쳐 헤더 필드에
쓰는 동작까지 정당화하더라도 Lean이 막아 주지는 않는다. 그래서 규칙을 정해 둔다. 그런 증명에서는 이 장의
명세와 보조정리만 사용하고 정의는 접어 둔다.

정의를 펼쳐야 하는 증명을 위해 각 정의를 등식으로도 적어 둔다. `rw [hheader_eq]`는 정의를 펼치고
`rw [← hheader_eq]`는 다시 접는다. 양변은 `rfl`로도 같으므로 `change`와 `exact`에서는 한쪽 자리에 다른 쪽을 써도
된다. 일반적으로 메모리 표현을 기술하는 술어마다 정의를 등식으로도 제시해 두기를 적극 권한다.
-/

theorem hheader_eq (p : Nat) (n : Int) : hheader n p = hsingle p (.int n) := rfl

theorem hcell_eq (v : Val) (p : Nat) (i : Int) :
    hcell v p i = hstar (hsingle (p + 1 + i.natAbs) v) (hpure (0 ≤ i)) := rfl

example (n : Int) (p : Nat) (h : State) (cell : hsingle p (.int n) h) : hheader n p h := by
  rw [← hheader_eq] at cell
  exact cell

/-!
다음 보조정리를 쓰면 셀을 그대로 유지하면서 `hcell v p i`에서 `0 ≤ i`라는 성질을 꺼낼 수 있다.
-/

theorem hcell_nonneg (v : Val) (p : Nat) (i : Int) (h : State) (hc : hcell v p i h) :
    hstar (hcell v p i) (hpure (0 ≤ i)) h := by
  have keep := hc
  obtain ⟨_, _, _, hi, _, _⟩ := keep
  rw [hstar_comm]
  exact (hstar_hpure_l _ _ _).mpr ⟨hi.2, hc⟩

/-!
술어 `harray xs p`는 두 술어의 분리 논리곱으로 정의한다. `hheader xs.length p`는 헤더에 리스트 `xs`의 길이가
저장되어 있음을 나타내고, `hseg xs p 0`은 배열의 첫 셀부터 마지막 셀까지 전체 구간을 나타낸다. 보조정리
`harray_eq`는 헤더에 저장된 길이에 `n`이라는 이름을 붙인다. 증명에서 이미 그 길이를 읽었을 때 쓰기 편하다.
-/

theorem harray_eq (p : Nat) (xs : List Val) : harray xs p =
    hexists (fun n : Int => hstar (hpure (n = xs.length)) (hstar (hheader n p) (hseg xs p 0))) := by
  apply hprop_eq
  intro h
  constructor
  · intro ha
    exact ⟨xs.length, (hstar_hpure_l _ _ _).mpr ⟨rfl, ha⟩⟩
  · rintro ⟨n, hn⟩
    obtain ⟨rfl, ha⟩ := (hstar_hpure_l _ _ _).mp hn
    exact ha

/-!
### 배열 구간의 특정 셀에 초점을 맞추는 보조정리

`harray xs p`가 주어졌을 때 인덱스 `i`에 있는 셀만 따로 다루고 싶을 수 있다. 이때 `0 ≤ i < xs.length`이고
`v = cellAt xs i.natAbs`라면 술어 `hcell v p i`를 꺼낼 수 있다. 나중에 `hcell v p i`를 '돌려주면' 원래 술어
`harray xs p`를 다시 얻는다.

'돌려주기'는 매직 완드로 표현한다. 술어 `wand P Q`는 `P`를 만족하는 어떤 분리된 힙과 합쳐도 `Q`를 만족하는 힙이
되는 힙을 나타낸다. 이 연산자는 `Wand` 장에서 자세히 다룬다. 여기서는 정의만 알면 된다.
-/

def wand (P Q : HProp Val) : HProp Val := fun frame =>
  ∀ owned, P owned → owned.disjoint frame → Q (owned.union frame)

/-!
매직 완드를 쓰면 읽기용 포커스 보조정리는 다음과 같은 형태가 된다.

```lean
himpl (harray xs p) (hcell v p i ⋆ wand (hcell v p i) (harray xs p))
```

이런 명제를 '포커스(focus)' 보조정리라고 하며, Rust 용어를 빌리면 '대여(borrowing)' 보조정리라고도 할 수 있다.
이 정리로 인덱스 `i`의 셀에 초점을 맞추면 그 셀의 내용을 읽을 수 있지만 수정할 수는 없다. `hcell v p i`를
`hcell w p i`로 갱신하는 순간 매직 완드 `wand (hcell v p i) (harray xs p)`의 전제를 충족하지 못하기 때문이다.

이 보조정리를 쓰기까지 지원하도록 일반화하기는 어렵지 않다. 일반적인 포커스 보조정리는 인덱스 `i`의 셀을 수정한
뒤 그 자리에 들어갈 수 있는 모든 값 `w`에 대해 성립한다. 힙 술어에서 이 전칭 양화는 `fun h => ∀ w, wand ... h`로
쓴다.

포커스 보조정리가 유용한 이유는 따로 떼어 내고 다시 합치는 번거로운 단계를 매번 반복할 필요가 없기
때문이다.

#### 연습문제: 별 4개, 표준, 특히 유용 (hseg_focus)

배열 _구간_에 대한 다음 포커스 보조정리 `hseg_focus_relative`를 증명하라. 풀이는 이미 파일에 들어 있다. 이
풀이에서는 먼저 `split_cell`을 귀납법으로 증명한다. 인덱스 `k`의 셀을 제외한 모든 셀로 이루어진 프레임 `F`가 하나
있어서 갱신 전과 후에 모두 쓰인다는 내용이다. 다른 방법을 시도하고 싶다면 귀납법을 쓰지 않고 `xs`를
`xs.take k ++ cellAt xs k :: xs.drop (k + 1)`로 나누어 보라. `xs.set k w`에는 라이브러리 보조정리
`List.set_eq_take_append_cons_drop`을 쓰고, 구간은 `hseg_app`과 `hseg_cons`로 분할한다.
-/

/-- 프레임에는 인덱스 k를 제외한 셀이 정확히 들어 있다. -/
private theorem split_cell (xs : List Val) (k p : Nat) (j : Int) (hk : k < xs.length) :
    ∃ F : HProp Val,
      hseg xs p j = hstar (hcell (cellAt xs k) p (j + k)) F ∧
      ∀ w, hseg (xs.set k w) p j = hstar (hcell w p (j + k)) F := by
  induction xs generalizing k j with
  | nil => simp at hk
  | cons x xs ih =>
    cases k with
    | zero =>
      refine ⟨hseg xs p (j + 1), ?_, ?_⟩
      · simp [cellAt, hseg]
      · intro w
        simp [List.set, hseg]
    | succ k =>
      obtain ⟨F, before, after⟩ := ih k (j + 1) (by simpa using hk)
      have idx : j + 1 + (k : Int) = j + (k.succ : Int) := by omega
      refine ⟨hstar (hcell x p j) F, ?_, ?_⟩
      · rw [hseg, before, hstar_comm_assoc, idx]
        rfl
      · intro w
        simp only [List.set, hseg, after w, idx, hstar_comm_assoc (hcell x p j) (hcell w p _) F]

theorem hseg_focus_relative (k : Nat) (xs : List Val) (p : Nat) (j : Int) (hk : k < xs.length) :
    SLF.Himpl.himpl (hseg xs p j)
      (hstar (hcell (cellAt xs k) p (j + k)) (fun h =>
        ∀ w, wand (hcell w p (j + k)) (hseg (xs.set k w) p j) h)) := by
  obtain ⟨F, before, after⟩ := split_cell xs k p j hk
  rw [before]
  rintro _ ⟨a, b, cell, frame, disj, rfl⟩
  refine ⟨a, b, cell, ?_, disj, rfl⟩
  intro w h wh hd
  rw [after]
  exact ⟨h, b, wh, frame, hd, rfl⟩

/-!
위 명제에서 `k`는 구간의 시작점을 기준으로 한 상대 인덱스다. 포커스 보조정리를 절대 인덱스로도 표현할 수 있다.
아래에서 `i`는 대상 구간 안에 있는 유효한 배열 인덱스를 뜻한다.
-/

theorem hseg_focus (i : Int) (xs : List Val) (p : Nat) (j : Int)
    (hk : 0 ≤ i - j ∧ i - j < xs.length) :
    SLF.Himpl.himpl (hseg xs p j)
      (hstar (hcell (cellAt xs (i-j).natAbs) p i) (fun h =>
        ∀ w, wand (hcell w p i) (hseg (xs.set (i-j).natAbs w) p j) h)) := by
  have pos := Int.natAbs_of_nonneg hk.1
  have idx : j + ((i-j).natAbs : Int) = i := by omega
  simpa only [idx] using hseg_focus_relative (i-j).natAbs xs p j (by omega)

/-!
마지막은 `harray`에 대한 포커스 보조정리다. 헤더도 프레임에 넣으면 된다. 보조정리 `array_split_cell`이
`split_cell`을 바탕으로 이 일을 한다. `List.length_set`에 따르면 `xs.set k w`와 `xs`의 길이가 같으므로 셀을 갱신해도
헤더는 그대로다.
-/

private theorem array_split_cell (xs : List Val) (k p : Nat) (hk : k < xs.length) :
    ∃ F : HProp Val, harray xs p = hstar (hcell (cellAt xs k) p k) F ∧
      ∀ w, harray (xs.set k w) p = hstar (hcell w p k) F := by
  obtain ⟨F, he, replace⟩ := split_cell xs k p 0 hk
  refine ⟨hstar (hheader xs.length p) F, ?_, ?_⟩
  · simp only [harray, he, Int.zero_add, hstar_comm_assoc (hheader xs.length p) _ F]
  · intro w
    simp only [harray, List.length_set, replace w, Int.zero_add, hstar_comm_assoc (hheader xs.length p) _ F]

theorem harray_focus (i : Int) (xs : List Val) (p : Nat) (hi : 0 ≤ i ∧ i < xs.length) :
    SLF.Himpl.himpl (harray xs p)
      (hstar (hcell (cellAt xs i.natAbs) p i) (fun h =>
        ∀ w, wand (hcell w p i) (harray (xs.set i.natAbs w) p) h)) := by
  have idx := Int.natAbs_of_nonneg hi.1
  obtain ⟨F, he, replace⟩ := array_split_cell xs i.natAbs p (by omega)
  rw [idx] at he
  rw [he]
  rintro _ ⟨a, b, cell, frame, disj, rfl⟩
  refine ⟨a, b, cell, ?_, disj, rfl⟩
  intro w h hw hd
  rw [replace, idx]
  exact ⟨h, b, hw, frame, hd, rfl⟩

/-!
#### 연습문제: 별 3개, 표준, 선택 (harray_focus_read)

읽기 전용 포커스 보조정리가 일반적인 포커스 보조정리 `harray_focus`에서 곧바로 따라 나온다는 것을 증명하라. 아래에
실린 증명은 `harray_focus` 대신 `array_split_cell`을 거친다. 이를 `harray_focus`를 적용한 증명으로 바꾸어 보라. 힌트:
`w`에 셀에 이미 들어 있는 값을 넣는다. 그러면 `xs.set k (cellAt xs k) = xs`인데, 이 등식은 `cellAt`과, `k`의 범위
증명을 적용한 `List.getElem?_eq_getElem`을 `simp`에 넘겨 증명할 수 있다.
-/

theorem harray_focus_read (i : Int) (xs : List Val) (p : Nat) (hi : 0 ≤ i ∧ i < xs.length) :
    SLF.Himpl.himpl (harray xs p) (hstar (hcell (cellAt xs i.natAbs) p i)
      (wand (hcell (cellAt xs i.natAbs) p i) (harray xs p))) := by
  have idx := Int.natAbs_of_nonneg hi.1
  obtain ⟨F, he, _⟩ := array_split_cell xs i.natAbs p (by omega)
  rw [idx] at he
  rw [he]
  rintro _ ⟨a, b, cell, frame, disj, rfl⟩
  exact ⟨a, b, cell, (fun owned ho hd => ⟨owned, b, ho, frame, hd, rfl⟩), disj, rfl⟩

/-!
## 선택 학습

이 절에서는 블록 할당과 포인터 산술 같은 저수준 기본 연산으로 배열 연산을 구현하는 방법을 살펴본다.

### 포인터 산술의 의미론

연산 `ptrAdd p n`은 포인터 `p`와 정수 `n`을 받아 주소 `p+n`을 반환한다. 즉, 위치 `p`에 있는 셀에서 `n`칸 떨어진 셀의
주소를 계산한다. 이 연산은 언어의 기본 연산이며, 생성자는 `Prim.ptrAdd`, 평가 규칙은 `Eval.ptrAdd`다. 평가 규칙과
아래의 일반적인 명세 모두 `p+n`이 음이 아닌 정수여야 한다.
-/

theorem triple_ptr_add (p : Nat) (n : Int) (hn : 0 ≤ (p : Int) + n) :
    triple (binary .ptrAdd (.val (.loc p)) (.val (.int n))) hempty
      (fun r => hpure (r = .loc ((p : Int) + n).natAbs)) :=
  fun _ hs => Eval.ptrAdd hn ⟨hs, rfl⟩

/-!
이 강의에서는 포인터를 음이 아닌 칸 수만큼만 이동하면 된다. 따라서 아래에서는 `0 ≤ p + n` 대신 `0 ≤ n`을 전제로 한
단순한 명세를 사용한다. 보조정리는 `Int.natAbs`를 덧셈 안쪽으로 옮긴다.
-/

private theorem ptr_add_natAbs (p : Nat) (n : Int) (hn : 0 ≤ n) :
    ((p : Int) + n).natAbs = p + n.natAbs := by
  have h₁ := Int.natAbs_of_nonneg hn
  have h₂ := Int.natAbs_of_nonneg (show 0 ≤ (p : Int) + n by omega)
  omega

theorem triple_ptr_add_nonneg (p : Nat) (n : Int) (hn : 0 ≤ n) :
    triple (binary .ptrAdd (.val (.loc p)) (.val (.int n))) hempty
      (fun r => hpure (r = .loc (p + n.natAbs))) := by
  simpa only [ptr_add_natAbs p n hn] using triple_ptr_add p n (by omega)

/-!
### 저수준 블록 할당의 의미론

기본 연산 `Prim.allocBlock`을 정수 `n`에 적용하면 연속한 `n`개 셀을 한 블록으로 할당한다. 시작 상태가 `s`일 때 결과
상태는 `cells p xs`와 `s`의 합집합이다. 평가 규칙 `Eval.allocBlock`에서 `cells p xs`는 위치 `p`부터 시작하고 리스트
`xs`의 원소를 내용으로 갖는 연속 셀 구간을 만든다. 여기서 `xs`는 특별한 값 `.uninit`을 `n`번 나열한 리스트다. 이
규칙은 널이 아니고(`p ≠ 0`) 새 셀들이 `s`와 겹치지 않는 모든 주소 `p`를 고려한다.

할당 명세에는 힙 술어 `hrange xs p`를 사용한다. 이 술어는 `cells p xs`로 만든 힙, 곧 연속한 셀 구간을 나타낸다.
`hrange`의 재귀 정의는 `hseg`와 구조가 비슷하다. 다만 `hrange`는 배열 인덱스가 아니라 주소를 쓰고, 헤더에 관해서는
아무것도 모른다.
-/

def hrange : List Val → Nat → HProp Val
  | [], _ => hempty
  | x :: xs, p => hstar (hsingle p x) (hrange xs (p + 1))

/-!
보조정리 `hrange_intro`가 둘을 연결한다. 주소 `p`의 셀이 뒤따르는 셀들과 겹치지 않아야 하는데,
`cells (p + 1) xs`에는 `p + 1`보다 작은 주소가 없으므로 이 조건이 성립한다.
-/

private theorem cells_lookup_before (xs : List Val) (p i : Nat) (hi : i < p) :
    (cells p xs).lookup i = none := by
  induction xs generalizing p with
  | nil => rfl
  | cons v xs ih =>
    have hn : i ≠ p := by omega
    simp [cells, Heap.union, Heap.single, Heap.write, Heap.empty, hn, ih (p + 1) (by omega)]

theorem hrange_intro (xs : List Val) (p : Nat) : hrange xs p (cells p xs) := by
  induction xs generalizing p with
  | nil => rfl
  | cons x xs ih =>
    refine ⟨Heap.single p x, cells (p + 1) xs, rfl, ih (p + 1), ?_, rfl⟩
    intro i
    by_cases e : i = p
    · exact Or.inr (cells_lookup_before _ _ i (by omega))
    · exact Or.inl (by simp [Heap.single, Heap.write, Heap.empty, e])

/-!
이제 할당 연산의 결과를 초기화되지 않은 값의 리스트에 `hrange`를 적용한 힙으로 명세할 수 있다. ML에서는
프로그래머에게 초기화되지 않은 값을 노출하지 않는다. 이 기본 연산은 런타임 시스템 안에서만 호출한다.
-/

theorem triple_alloc (n : Int) (hn : 0 ≤ n) :
    triple (unary .allocBlock (.val (.int n))) hempty (fun r h =>
      ∃ p, r = .loc p ∧ hstar (hrange (List.replicate n.natAbs .uninit) p) (hpure (p ≠ 0)) h) := by
  intro s hs
  change s = Heap.empty at hs
  subst s
  apply Eval.allocBlock hn
  intro p hp _
  have he (h : State) : h.union Heap.empty = h := by
    apply Heap.ext_lookup
    intro i
    cases e : h.lookup i <;> simp [Heap.union, Heap.empty, e]
  rw [he]
  refine ⟨p, rfl, ?_⟩
  rw [hstar_comm]
  apply (hstar_hpure_l _ _ _).mpr
  have eq : n.toNat = n.natAbs := by
    have := Int.natAbs_of_nonneg hn
    omega
  rw [eq]
  exact ⟨hp, hrange_intro _ _⟩

/-!
### 배열의 저수준 구현

이제 런타임이 배열의 `length`, `get`, `set`, `make`를 어떻게 구현할 수 있는지 살펴보자. 메모리 블록을 할당하고
포인터 오프셋을 계산할 때는 `Prim.allocBlock`과 `Prim.ptrAdd`를, 개별 메모리 셀을 읽고 쓸 때는 `Prim.get`과
`Prim.set`을 사용한다.

배열의 `length`를 구하는 연산은 그 배열의 헤더 필드에 저장된 정수를 읽는 방식으로 구현한다.
-/

def val_array_length : Val :=
  (.fn "p"
    (callArgs (.val (.prim .get)) [(.var "p")]))

/-!
배열 셀을 읽는 연산 `val_array_get p i`는 위치 `p + 1 + i`에서 값을 읽도록 구현한다.
-/

def val_array_get : Val :=
  (.fn "p"
    (.fn "i"
      (.letE "p1" (callArgs (.val (.prim .ptrAdd)) [(.var "p"), (.val (.int 1))])
        (.letE "q" (callArgs (.val (.prim .ptrAdd)) [(.var "p1"), (.var "i")])
          (callArgs (.val (.prim .get)) [(.var "q")])))))

/-!
배열 셀에 쓰는 연산 `val_array_set p i v`는 위치 `p + 1 + i`에 값 `v`를 쓰도록 구현한다.
-/

def val_array_set : Val :=
  (.fn "p"
    (.fn "i"
      (.fn "v"
        (.letE "p1" (callArgs (.val (.prim .ptrAdd)) [(.var "p"), (.val (.int 1))])
          (.letE "q" (callArgs (.val (.prim .ptrAdd)) [(.var "p1"), (.var "i")])
            (callArgs (.val (.prim .set)) [(.var "q"), (.var "v")]))))))

/-!
`make`를 구현할 때 보조 함수 `fill`을 사용한다. `fill p i n v`는 배열 `p`에서 인덱스 `i`부터 `n`개 셀을 값 `v`로
채운다. 아래는 `fill`을 단순한 재귀로 구현한 코드다.
-/

def val_array_fill : Val :=
  (.fix "f" "p"
    (.fn "i"
      (.fn "n"
        (.fn "v"
          (.letE "b" (binary .gt (.var "n") (.val (.int 0)))
            (.ite (.var "b")
              (.seq (callArgs (.val val_array_set) [(.var "p"), (.var "i"), (.var "v")])
                (.letE "m" (binary .sub (.var "n") (.val (.int 1)))
                  (.letE "j" (binary .add (.var "i") (.val (.int 1)))
                    (callArgs (.var "f") [(.var "p"), (.var "j"), (.var "m"), (.var "v")]))))
              (.val .unit)))))))

/-!
`val_array_make n v`는 값 `v`로 채운 길이 `n`의 배열을 만든다. 먼저 새 주소 `p`에 길이 `n+1`의 블록을 할당하고
헤더에 `n`을 쓴다. 그런 다음 `fill p 0 n v`를 호출해 배열 `p`의 셀 `n`개를 값 `v`로 채운다.
-/

def val_array_make : Val :=
  (.fn "n"
    (.fn "v"
      (.letE "m" (binary .add (.var "n") (.val (.int 1)))
        (.letE "p" (callArgs (.val (.prim .allocBlock)) [(.var "m")])
          (.seq (callArgs (.val (.prim .set)) [(.var "p"), (.var "n")])
            (.seq (callArgs (.val val_array_fill) [(.var "p"), (.val (.int 0)), (.var "n"), (.var "v")])
              (.var "p")))))))

/-!
### 저수준 배열 연산의 검증

이제 위에서 구현한 `length`, `get`, `set`, `make`가 이 장의 앞부분에서 제시한 명세를 실제로 만족함을 증명할 수
있다. 이 증명들에서는 `hheader`와 `hcell`의 정의를 펼친다.

#### 필요한 셀만 다루는 명세

먼저 `length`를 증명한다. `hheader n p`를 만족하는 힙은 주소 `p`의 셀 하나로 이루어진 힙이고, 함수 본문이 그 셀을
읽는다.
-/

theorem triple_array_length_hheader (n : Int) (p : Nat) :
    triple (.app (.val val_array_length) (.val (.loc p))) (hheader n p)
      (fun r => hstar (hpure (r = .int n)) (hheader n p)) := by
  intro h hh
  change h = Heap.single p (.int n) at hh
  subst h
  apply Eval.appFn
  exact Eval.get (by simp [Heap.single, Heap.write]) ((hstar_hpure_l _ _ _).mpr ⟨rfl, rfl⟩)

/-!
`get`과 `set`은 인자를 여러 개 받는다. 다음 두 보조정리는 함수가 `.fn`을 겹쳐 쓴 꼴일 때 그런 호출을 평가한다.
`slf_beta`를 써도 된다. 세 번째 보조정리는 포인터 덧셈의 결과를 바인딩하는 `let`을 처리한다. 산술 전제 `0 ≤ n`은
보조정리를 쓰는 쪽에서 `decide`나 `omega`로, 또는 `hcell`에 들어 있는 사실로 증명한다.
-/

theorem eval_apply_two {s : State} {x y : String} {body : Term} {a b : Val} {Q : Post}
    (hne : y ≠ x) (next : Eval s (subst y b (subst x a body)) Q) :
    Eval s (callArgs (.val (.fn x (.fn y body))) [.val a, .val b]) Q := by
  apply Eval.appLeft (R := fun v h => v = .fn y (subst x a body) ∧ h = s)
  · intro v eq
    cases eq
  · apply Eval.appFn
    simp only [subst, ite_eq_right hne]
    exact Eval.fn ⟨rfl, rfl⟩
  · rintro v h ⟨rfl, rfl⟩
    exact Eval.appFn next

theorem eval_apply_three {s : State} {x y z : String} {body : Term} {a b c : Val} {Q : Post}
    (hyx : y ≠ x) (hzx : z ≠ x) (hzy : z ≠ y)
    (next : Eval s (subst z c (subst y b (subst x a body))) Q) :
    Eval s (callArgs (.val (.fn x (.fn y (.fn z body)))) [.val a, .val b, .val c]) Q := by
  apply Eval.appLeft (R := fun v h => v = .fn z (subst y b (subst x a body)) ∧ h = s)
  · intro v eq
    cases eq
  · apply eval_apply_two hyx
    simp only [subst, ite_eq_right hzx, ite_eq_right hzy]
    exact Eval.fn ⟨rfl, rfl⟩
  · rintro v h ⟨rfl, rfl⟩
    exact Eval.appFn next

theorem eval_let_ptr_add {s : State} {x : String} {t : Term} {Q : Post}
    (p : Nat) (n : Int) (hn : 0 ≤ n)
    (next : Eval s (subst x (.loc (p + n.natAbs)) t) Q) :
    Eval s (.letE x (binary .ptrAdd (.val (.loc p)) (.val (.int n))) t) Q := by
  apply Eval.letE (R := fun v h => v = .loc (p + n.natAbs) ∧ h = s)
  · exact Eval.ptrAdd (Int.add_nonneg (Int.natCast_nonneg p) hn) ⟨congrArg Val.loc (ptr_add_natAbs p n hn), rfl⟩
  · rintro v h ⟨rfl, rfl⟩
    exact next

theorem triple_array_get_hcell (v : Val) (p : Nat) (i : Int) :
    triple (callArgs (.val val_array_get) [.val (.loc p), .val (.int i)]) (hcell v p i)
      (fun r => hstar (hpure (r = v)) (hcell v p i)) := by
  intro h hc
  have hc' := hc
  rw [hcell, hstar_comm] at hc'
  obtain ⟨hi, hs⟩ := (hstar_hpure_l _ _ _).mp hc'
  change h = Heap.single (p + 1 + i.natAbs) v at hs
  subst h
  apply eval_apply_two (by decide)
  apply eval_let_ptr_add p 1 (by decide)
  apply eval_let_ptr_add (p + 1) i hi
  exact Eval.get (by simp [Heap.single, Heap.write]) ((hstar_hpure_l _ _ _).mpr ⟨rfl, hc⟩)

theorem triple_array_set_hcell (p : Nat) (i : Int) (v w : Val) :
    triple (callArgs (.val val_array_set) [.val (.loc p), .val (.int i), .val v]) (hcell w p i)
      (fun _ => hcell v p i) := by
  intro h hc
  rw [hcell, hstar_comm] at hc
  obtain ⟨hi, hs⟩ := (hstar_hpure_l _ _ _).mp hc
  change h = Heap.single (p + 1 + i.natAbs) w at hs
  subst h
  apply eval_apply_three (by decide) (by decide) (by decide)
  apply eval_let_ptr_add p 1 (by decide)
  apply eval_let_ptr_add (p + 1) i hi
  apply Eval.set (old := w)
  · simp [Heap.single, Heap.write]
  · rw [hcell, hstar_comm]
    apply (hstar_hpure_l _ _ _).mpr
    refine ⟨hi, Heap.ext_lookup ?_⟩
    intro j
    by_cases ej : j = p + 1 + i.natAbs <;> simp [Heap.single, Heap.write, ej]

/-!
#### 배열 구간에 대한 명세

이어서 배열 구간(`hseg`)을 대상으로 하는 명세를 증명한다. `get`과 `set`에서는 `split_cell`로 원하는 인덱스의 셀을
떼어 내고 나머지 셀은 `triple_frame`으로 제쳐 둔 다음, 셀 하나에 대한 명세를 적용한다.
-/

theorem triple_array_get_hseg (xs : List Val) (p : Nat) (i j : Int)
    (ok : 0 ≤ i - j ∧ i - j < xs.length) :
    triple (callArgs (.val val_array_get) [.val (.loc p), .val (.int i)]) (hseg xs p j)
      (fun r => hstar (hpure (r = cellAt xs (i-j).natAbs)) (hseg xs p j)) := by
  have pos := Int.natAbs_of_nonneg ok.1
  have idx : j + ((i-j).natAbs : Int) = i := by omega
  obtain ⟨F, he, _⟩ := split_cell xs (i-j).natAbs p j (by omega)
  rw [idx] at he
  rw [he]
  exact triple_conseq (triple_frame F (triple_array_get_hcell _ p i)) (SLF.Himpl.himpl_refl _)
    (fun _ _ hh => hstar_assoc _ _ _ ▸ hh)

theorem triple_array_set_hseg (xs : List Val) (p : Nat) (i j : Int) (v : Val)
    (ok : 0 ≤ i - j ∧ i - j < xs.length) :
    triple (callArgs (.val val_array_set) [.val (.loc p), .val (.int i), .val v]) (hseg xs p j)
      (fun _ => hseg (xs.set (i-j).natAbs v) p j) := by
  have pos := Int.natAbs_of_nonneg ok.1
  have idx : j + ((i-j).natAbs : Int) = i := by omega
  obtain ⟨F, he, replace⟩ := split_cell xs (i-j).natAbs p j (by omega)
  rw [he, replace, idx]
  exact triple_frame F (triple_array_set_hcell p i v _)

/-!
`make`의 명세는 `hrange`가 기술하는 블록에서 출발한다. 보조정리 `hseg_eq_hrange`에 따르면 주소 `p`에 있는 배열의
셀들은 주소 `p + 1`에서 시작하는 연속 구간과 같다. 귀납법을 쓰려고 먼저 임의의 자연수 시작 인덱스로 일반화한다.
-/

private theorem hcell_nat (v : Val) (p i : Nat) :
    hcell v p (i : Int) = hsingle (p + 1 + i) v := by
  apply hprop_eq
  intro h
  rw [hcell, hstar_comm, hstar_hpure_l]
  simp

private theorem hseg_eq_hrange_from (xs : List Val) (p i : Nat) :
    hseg xs p (i : Int) = hrange xs (p + 1 + i) := by
  induction xs generalizing i with
  | nil => rfl
  | cons x xs ih =>
    change hstar (hcell x p (i : Int)) (hseg xs p ((i + 1 : Nat) : Int)) =
      hstar (hsingle (p + 1 + i) x) (hrange xs (p + 1 + i + 1))
    rw [hcell_nat, ih]
    have e : p + 1 + (i + 1) = p + 1 + i + 1 := by omega
    rw [e]

theorem hseg_eq_hrange (xs : List Val) (p : Nat) : hseg xs p 0 = hrange xs (p + 1) := by
  simpa using hseg_eq_hrange_from xs p 0

/-!
`fill`은 재귀 함수다. 반복 횟수 `n`이 구간을 기술하는 리스트의 길이와 같으므로 그 리스트에 대한 귀납법으로
증명한다. `cons`인 경우에는 첫 번째 셀을 제쳐 두고, 구간의 나머지에 대한 재귀 호출에 귀납 가설을 적용한다.
-/

theorem triple_array_fill (n : Int) (xs : List Val) (p : Nat) (i : Int) (v : Val)
    (count : n = xs.length) :
    triple (callArgs (.val val_array_fill) [.val (.loc p), .val (.int i), .val (.int n), .val v])
      (hseg xs p i) (fun _ => hseg (List.replicate n.natAbs v) p i) := by
  subst n
  induction xs generalizing i with
  | nil =>
    intro h hh
    slf_beta
    apply eval_let_result (.bool false)
    · exact Eval.gt ⟨rfl, rfl⟩
    · exact Eval.ite (Eval.val hh)
  | cons a xs ih =>
    intro h hh
    slf_beta
    apply eval_let_result (.bool true)
    · apply Eval.gt
      exact ⟨congrArg Val.bool (by simp), rfl⟩
    · apply Eval.ite
      apply Eval.seq (R := fun _ => hstar (hcell v p i) (hseg xs p (i + 1)))
      · exact (triple_frame _ (triple_array_set_hcell p i v a)) h hh
      · intro _ s hs
        apply eval_let_result (.int xs.length)
        · apply Eval.sub
          exact ⟨congrArg Val.int (by simp), rfl⟩
        · apply eval_let_result (.int (i + 1))
          · exact Eval.add ⟨rfl, rfl⟩
          · rw [hstar_comm] at hs
            refine eval_conseq ((triple_frame (hcell v p i) (ih (i + 1))) s hs) ?_
            intro _ h' hh'
            change hseg (List.replicate (xs.length + 1) v) p i h'
            rw [List.replicate_succ, hseg, hstar_comm]
            exact hh'

/-!
`make`에서는 초기화되지 않은 셀 `n + 1`개짜리 블록을 헤더가 될 첫 셀과 나머지 `n`개 셀로 나눈다. 나머지 셀은
`fill`이 초기화한다.
-/

theorem triple_array_make_hseg (n : Int) (v : Val) (hn : 0 ≤ n) :
    triple (callArgs (.val val_array_make) [.val (.int n), .val v]) hempty (fun r h =>
      ∃ p, r = .loc p ∧ hstar (hheader n.natAbs p) (hseg (List.replicate n.natAbs v) p 0) h) := by
  intro h hh
  slf_beta
  apply eval_let_result (.int (n + 1))
  · exact Eval.add ⟨rfl, rfl⟩
  · refine Eval.letE (triple_alloc (n + 1) (by omega) h hh) ?_
    rintro _ h' ⟨p, rfl, heap⟩
    rw [hstar_comm, hstar_hpure_l] at heap
    have ncast := Int.natAbs_of_nonneg hn
    have mcast := Int.natAbs_of_nonneg (show 0 ≤ n + 1 by omega)
    have count : (n + 1).natAbs = n.natAbs + 1 := by omega
    obtain ⟨_, heap⟩ := heap
    rw [count, List.replicate_succ] at heap
    change hstar (hsingle p .uninit) (hrange (List.replicate n.natAbs .uninit) (p + 1)) h' at heap
    rw [← hseg_eq_hrange] at heap
    let tail := hseg (List.replicate n.natAbs .uninit) p 0
    apply Eval.seq (R := fun _ => hstar (hsingle p (.int n)) tail)
    · exact (triple_frame tail (SLF.Rules.triple_set p .uninit (.int n))) h' heap
    · intro _ h₁ h₁ok
      rw [hstar_comm] at h₁ok
      have fill := triple_array_fill n (List.replicate n.natAbs .uninit) p 0 v
        (by simpa only [List.length_replicate] using ncast.symm)
      refine Eval.seq ((triple_frame (hsingle p (.int n)) fill) h₁ h₁ok) ?_
      intro _ h₂ h₂ok
      rw [hstar_comm] at h₂ok
      exact Eval.val ⟨p, rfl, by simpa only [hheader, ncast] using h₂ok⟩

/-!
#### 배열 전체에 대한 명세

마지막으로 `harray`로 표현한 명세를 증명한다.
-/

theorem triple_array_get (xs : List Val) (p : Nat) (i : Int) (hi : 0 ≤ i ∧ i < xs.length) :
    triple (callArgs (.val val_array_get) [.val (.loc p), .val (.int i)]) (harray xs p)
      (fun r => hstar (hpure (r = cellAt xs i.natAbs)) (harray xs p)) := by
  have pos := Int.natAbs_of_nonneg hi.1
  obtain ⟨F, he, _⟩ := array_split_cell xs i.natAbs p (by omega)
  rw [he, pos]
  exact triple_conseq (triple_frame F (triple_array_get_hcell _ p i)) (SLF.Himpl.himpl_refl _)
    (fun _ _ hh => hstar_assoc _ _ _ ▸ hh)

theorem triple_array_set (xs : List Val) (p : Nat) (i : Int) (v : Val) (hi : 0 ≤ i ∧ i < xs.length) :
    triple (callArgs (.val val_array_set) [.val (.loc p), .val (.int i), .val v]) (harray xs p)
      (fun _ => harray (xs.set i.natAbs v) p) := by
  have pos := Int.natAbs_of_nonneg hi.1
  obtain ⟨F, he, replace⟩ := array_split_cell xs i.natAbs p (by omega)
  rw [he, replace, pos]
  exact triple_frame F (triple_array_set_hcell p i v _)

theorem triple_array_length (xs : List Val) (p : Nat) :
    triple (.app (.val val_array_length) (.val (.loc p))) (harray xs p)
      (fun r => hstar (hpure (r = .int xs.length)) (harray xs p)) :=
  triple_conseq (triple_frame (hseg xs p 0) (triple_array_length_hheader xs.length p))
    (SLF.Himpl.himpl_refl _) (fun _ _ hh => hstar_assoc _ _ _ ▸ hh)

theorem triple_array_make (n : Int) (v : Val) (hn : 0 ≤ n) :
    triple (callArgs (.val val_array_make) [.val (.int n), .val v]) hempty (fun r h =>
      ∃ p, r = .loc p ∧ harray (List.replicate n.natAbs v) p h) := by
  simpa only [harray, List.length_replicate] using triple_array_make_hseg n v hn

/-!
`make`의 외연적 명세는 바로 앞 명세의 사후조건을 약화하면 얻을 수 있다.
-/

theorem triple_array_make' (n : Int) (v : Val) (hn : 0 ≤ n) :
    triple (callArgs (.val val_array_make) [.val (.int n), .val v]) hempty (fun r h =>
      ∃ p xs, r = .loc p ∧ harray xs p h ∧ n = xs.length ∧
        ∀ i : Int, 0 ≤ i ∧ i < n → cellAt xs i.natAbs = v) := by
  intro h hh
  refine eval_conseq (triple_array_make n v hn h hh) ?_
  rintro r s ⟨p, eq, arr⟩
  refine ⟨p, _, eq, arr, by simp; omega, ?_⟩
  intro i hi
  have inside : i.natAbs < n.natAbs := by omega
  simp [cellAt, inside]

/-!
이제 이 장의 앞부분에서 예고한 세 가지 명세 묶음을 모두 제공할 수 있다.
-/

theorem array_specs : ArraySpecs val_array_make val_array_length val_array_get val_array_set :=
  ⟨triple_array_make, triple_array_length, triple_array_get, triple_array_set⟩

theorem array_cell_specs : ArrayCellSpecs val_array_length val_array_get val_array_set :=
  ⟨triple_array_length_hheader, triple_array_get_hcell, triple_array_set_hcell⟩

theorem array_segment_specs : ArraySegmentSpecs val_array_make val_array_get val_array_set :=
  ⟨triple_array_make_hseg, triple_array_get_hseg, triple_array_set_hseg⟩


/-!
## 부록

### 피벗 함수의 검증

빠짐없이 살펴보기 위해 `pivot` 함수의 형식 검증도 싣는다. 아쉽게도 증명에는 변환 함수 `vals_int`를 다루는 세부
단계가 많이 들어간다. 타입이 없는 코드를 대상으로 추론하기 때문이다. 이 책의 원래 증명 방식이 본보기로 삼은 검증
도구 CFML은 타입이 올바른 코드에 맞는 추론 규칙을 제공하므로 이런 번거로움이 없다. 불변식에 변환 함수
`vals_int`를 언급할 필요도 없다.

여기서는 `pivot`의 단순한 구현을 살펴본다. 별도의 최적화 없이 재귀적으로 동작하며 `swap` 연산을 여러 차례
수행한다.

```ocaml
let swap p j1 j2 =
  let x1 = p.(j1) in
  let x2 = p.(j2) in
  p.(j1) <- x2;
  p.(j2) <- x1

let rec pivot p i n =
  if n < 2 then i else begin
    let x = p.(i) in
    let j = i + 1 in
    let y = p.(j) in
    let m = n - 1 in
    if y <= x then begin
      swap p i j;
      pivot p j m
    end else begin
      let k = i + m in
      swap p j k;
      pivot p i m
    end
  end
```

피벗 값 `x`는 언제나 처리 중인 구간의 첫 번째 원소다. 다음 원소 `y`가 `x` 이하이면 둘을 맞바꾸어 `y`를 피벗 왼쪽에
확정하고, `x`에서 시작하는 구간을 재귀 호출로 처리한다. 그렇지 않으면 `y`를 구간의 마지막 원소와 맞바꾸고, 재귀
호출에서는 그 마지막 셀을 제외한다.
-/

def val_array_swap : Val :=
  (.fn "p"
    (.fn "j1"
      (.fn "j2"
        (.letE "x1" (callArgs (.val val_array_get) [(.var "p"), (.var "j1")])
          (.letE "x2" (callArgs (.val val_array_get) [(.var "p"), (.var "j2")])
            (.seq (callArgs (.val val_array_set) [(.var "p"), (.var "j1"), (.var "x2")])
              (callArgs (.val val_array_set) [(.var "p"), (.var "j2"), (.var "x1")])))))))

def val_pivot : Val :=
  (.fix "f" "p"
    (.fn "i"
      (.fn "n"
        (.letE "b" (binary .lt (.var "n") (.val (.int 2)))
          (.ite (.var "b")
            (.var "i")
            (.letE "x" (callArgs (.val val_array_get) [(.var "p"), (.var "i")])
              (.letE "j" (binary .add (.var "i") (.val (.int 1)))
                (.letE "y" (callArgs (.val val_array_get) [(.var "p"), (.var "j")])
                  (.letE "m" (binary .sub (.var "n") (.val (.int 1)))
                    (.letE "c" (binary .le (.var "y") (.var "x"))
                      (.ite (.var "c")
                        (.seq (callArgs (.val val_array_swap) [(.var "p"), (.var "i"), (.var "j")])
                          (callArgs (.var "f") [(.var "p"), (.var "j"), (.var "m")]))
                        (.letE "k" (binary .add (.var "i") (.var "m"))
                          (.seq (callArgs (.val val_array_swap) [(.var "p"), (.var "j"), (.var "k")])
                            (callArgs (.var "f") [(.var "p"), (.var "i"), (.var "m")]))))))))))))))

/-!
먼저 정수 값을 저장한 배열 구간에 맞추어 `get`의 명세를 제시한다. 전제 `ok`가 인덱스의 유효성을 보장하므로
`getD`의 기본값은 아무 역할도 하지 않는다.
-/

theorem triple_array_get_hseg_vals_int (xs : List Int) (p : Nat) (i j : Int)
    (ok : 0 ≤ i - j ∧ i - j < xs.length) :
    triple (callArgs (.val val_array_get) [.val (.loc p), .val (.int i)]) (hseg (vals_int xs) p j)
      (fun r => hstar (hpure (r = .int (xs[(i-j).natAbs]?.getD 0))) (hseg (vals_int xs) p j)) := by
  have pos := Int.natAbs_of_nonneg ok.1
  have hlen : (i-j).natAbs < xs.length := by omega
  have item : cellAt (vals_int xs) (i-j).natAbs = .int (xs[(i-j).natAbs]?.getD 0) := by
    simp [cellAt, vals_int, hlen]
  rw [← item]
  exact triple_array_get_hseg _ p i j (by simpa [vals_int] using ok)

/-!
다음으로 주어진 배열 구간에서 두 인덱스의 원소를 맞바꾸는 `swap` 함수를 검증한다. 증명은 프로그램의 순서대로
읽기 두 번, 쓰기 두 번을 따라간다.
-/

theorem triple_array_swap_seg (p : Nat) (i j₁ j₂ : Int) (xs : List Val)
    (h₁ : 0 ≤ j₁ - i ∧ j₁ - i < xs.length) (h₂ : 0 ≤ j₂ - i ∧ j₂ - i < xs.length) :
    triple (callArgs (.val val_array_swap) [.val (.loc p), .val (.int j₁), .val (.int j₂)]) (hseg xs p i)
      (fun _ => hseg ((xs.set (j₁-i).natAbs (cellAt xs (j₂-i).natAbs)).set
        (j₂-i).natAbs (cellAt xs (j₁-i).natAbs)) p i) := by
  intro h hh
  slf_beta
  refine eval_let_read _ _ (triple_array_get_hseg xs p j₁ i h₁ h hh) ?_
  intro s hs
  refine eval_let_read _ _ (triple_array_get_hseg xs p j₂ i h₂ s hs) ?_
  intro h' h'ok
  refine Eval.seq (triple_array_set_hseg xs p j₁ i _ h₁ h' h'ok) ?_
  intro _ s' s'ok
  exact triple_array_set_hseg _ p j₂ i _ (by simpa using h₂) s' s'ok

/-!
구간을 기술하는 리스트가 맞바꿀 두 원소를 중심으로 이미 분해되어 있는 경우에 맞추어 `swap` 명세를 유도한다. 증명
대부분은 위치 `as.length`와 `as.length + 1 + bs.length`에서 `cellAt`과 `List.set`을 계산하는 과정이다.
-/

theorem triple_array_swap_seg_lists (as bs cs : List Val) (x y : Val) (p : Nat) (i j₁ j₂ : Int)
    (h₁ : j₁ = i + as.length) (h₂ : j₂ = i + as.length + 1 + bs.length) :
    triple (callArgs (.val val_array_swap) [.val (.loc p), .val (.int j₁), .val (.int j₂)])
      (hseg (as ++ x :: bs ++ y :: cs) p i) (fun _ => hseg (as ++ y :: bs ++ x :: cs) p i) := by
  have k₁ : (j₁ - i).natAbs = as.length := by omega
  have k₂ : (j₂ - i).natAbs = as.length + 1 + bs.length := by omega
  have r₁ : cellAt (as ++ x :: bs ++ y :: cs) as.length = x := by simp [cellAt]
  have r₂ : cellAt (as ++ x :: bs ++ y :: cs) (as.length + 1 + bs.length) = y := by
    simp [cellAt, Nat.add_assoc, Nat.add_comm 1]
  have upd : ((as ++ x :: bs ++ y :: cs).set as.length y).set (as.length + 1 + bs.length) x =
      as ++ y :: bs ++ x :: cs := by
    simp [List.set_append_right, Nat.add_assoc, Nat.add_comm 1]
  have ok := triple_array_swap_seg p i j₁ j₂ (as ++ x :: bs ++ y :: cs)
    (by simp; omega) (by simp; omega)
  simpa only [k₁, k₂, r₁, r₂, upd] using ok

/-!
같은 원소를 자기 자신과 맞바꾸는 경우에 대한 `swap` 명세도 유도한다.
-/

theorem triple_array_swap_seg_self (xs : List Val) (p : Nat) (i j₁ j₂ : Int)
    (h₁ : 0 ≤ j₁ - i ∧ j₁ - i < xs.length) (same : j₂ = j₁) :
    triple (callArgs (.val val_array_swap) [.val (.loc p), .val (.int j₁), .val (.int j₂)]) (hseg xs p i)
      (fun _ => hseg xs p i) := by
  subst j₂
  have pos := Int.natAbs_of_nonneg h₁.1
  have hk : (j₁-i).natAbs < xs.length := by omega
  have reset : xs.set (j₁-i).natAbs (cellAt xs (j₁-i).natAbs) = xs := by
    simp [cellAt, List.getElem?_eq_getElem hk]
  simpa only [reset] using triple_array_swap_seg p i j₁ j₁ xs h₁ h₁

/-!
`pivot`의 `else` 분기에서는 구간의 두 번째 셀과 마지막 셀을 맞바꾼다. 구간의 원소가 둘뿐이면 두 셀이 같은
셀이므로 바로 앞의 보조정리가 필요하다. 다음 보조정리는 두 경우를 함께 다룬다. 결과적으로 `y`는 마지막 셀에
놓이고 피벗 `x`는 제자리에 있다.
-/

private theorem swap_to_end (x y : Int) (zs : List Int) (p : Nat) (i : Int) :
    ∃ us : List Int, us.length = zs.length ∧ Permut (y :: zs) (us ++ [y]) ∧
      triple (callArgs (.val val_array_swap)
          [.val (.loc p), .val (.int (i + 1)), .val (.int (i + (zs.length + 1)))])
        (hseg (vals_int (x :: y :: zs)) p i) (fun _ => hseg (vals_int (x :: us ++ [y])) p i) := by
  rcases List.eq_nil_or_concat zs with rfl | ⟨ws, z, e⟩
  · exact ⟨[], rfl, permut_refl _,
      triple_array_swap_seg_self _ p i (i + 1) _ (by simp [vals_int]; omega) (by simp)⟩
  · obtain rfl : zs = ws ++ [z] := by simpa using e
    refine ⟨z :: ws, by simp, ?_, ?_⟩
    · exact .trans (permut_swap_first_last y (ws ++ [z]))
        (permut_last y (permut_sym (permut_swap_first_last z ws)))
    · simpa [vals_int] using triple_array_swap_seg_lists [.int x] (vals_int ws) [] (.int y) (.int z)
        p i (i + 1) (i + ((ws ++ [z]).length + 1)) (by simp) (by simp [vals_int]; omega)

/-!
이제 `pivot` 함수를 증명할 준비가 되었다. 재귀 호출을 다루려면 피벗 값 `x`가 호출 시점의 구간을 기술하는 리스트
`xs`의 첫 원소라는 사실을 사후조건에 추가해야 한다. 이 성질을 재귀 호출에 적용하면 그 호출의 피벗도 여전히
`x`임을 알 수 있다. 이를 나타내는 조건이 `xs.head? = some x`다. `quicksort`를 검증할 때는 이 조건이 필요하지 않다.

증명은 구간의 길이에 대한 귀납법으로 하며, 리스트를 `[x]`와 `x :: y :: zs`의 두 경우로 나눈다. 두 분기 모두 재귀
호출에서 셀 하나를 프레임으로 떼어 둔다. `y ≤ x`이면 첫 번째 셀을, 그렇지 않으면 마지막 셀을 떼어 둔다. 앞서
말했듯이 이 증명은 기대보다 길다.
-/

theorem triple_pivot' (p : Nat) (i n : Int) (xs : List Int) (count : n = xs.length) (hn : 1 ≤ n) :
    triple (callArgs (.val val_pivot) [.val (.loc p), .val (.int i), .val (.int n)])
      (hseg (vals_int xs) p i) (fun r h => ∃ (j x : Int) (as bs : List Int),
        r = .int j ∧ hseg (vals_int (as ++ x :: bs)) p i h ∧ Permut xs (as ++ x :: bs) ∧
        xs.head? = some x ∧ j - i = as.length ∧ list_of_le x as ∧ list_of_gt x bs) := by
  generalize size : xs.length = k at count
  induction k generalizing xs i n with
  | zero => omega
  | succ k ih =>
    intro h hh
    slf_beta
    match xs, size with
    | [x], size =>
      apply eval_let_result (.bool true)
      · exact Eval.lt ⟨congrArg Val.bool (by simp at size; simp only [decide_eq_true_eq]; omega), rfl⟩
      · exact Eval.ite (Eval.val ⟨i, x, [], [], rfl, hh, permut_refl _, rfl, by simp,
          by simp [list_of_le], by simp [list_of_gt]⟩)
    | x :: y :: zs, size =>
      have len : (zs.length : Int) + 1 = k := by simp at size; omega
      apply eval_let_result (.bool false)
      · exact Eval.lt ⟨congrArg Val.bool (by simp; omega), rfl⟩
      apply Eval.ite
      have getX := triple_array_get_hseg_vals_int (x :: y :: zs) p i i (by simp; omega)
      simp only [Int.sub_self, Int.natAbs_zero, List.getElem?_cons_zero, Option.getD_some] at getX
      refine eval_let_read _ _ (getX h hh) ?_
      intro h₁ hh₁
      apply eval_let_result (.int (i + 1)) (Eval.add ⟨rfl, rfl⟩)
      have getY := triple_array_get_hseg_vals_int (x :: y :: zs) p (i + 1) i (by simp; omega)
      have one : (i + 1 - i).natAbs = 1 := by omega
      simp only [one, List.getElem?_cons_succ, List.getElem?_cons_zero, Option.getD_some] at getY
      refine eval_let_read _ _ (getY h₁ hh₁) ?_
      intro h₂ hh₂
      apply eval_let_result (.int (n - 1)) (Eval.sub ⟨rfl, rfl⟩)
      by_cases c : y ≤ x
      · apply eval_let_result (.bool true) (Eval.le ⟨congrArg Val.bool (by simp [c]), rfl⟩)
        apply Eval.ite
        refine Eval.seq (triple_array_swap_seg_lists [] [] (vals_int zs) (.int x) (.int y) p i i
          (i + 1) (by simp) (by simp) h₂ hh₂) ?_
        intro _ h₃ hh₃
        change hstar (hcell (.int y) p i) (hseg (vals_int (x :: zs)) p (i + 1)) h₃ at hh₃
        rw [hstar_comm] at hh₃
        refine eval_conseq (triple_frame _
          (ih (i + 1) (n - 1) (x :: zs) (by omega) (by simp; omega) (by omega)) h₃ hh₃) ?_
        rintro r _ ⟨a, b, ⟨j, x', as, bs, rfl, seg, perm, hd, pos, le, gt⟩, cell, disj, rfl⟩
        obtain rfl : x = x' := by simpa using hd
        refine ⟨j, x, y :: as, bs, rfl, ?_, ?_, rfl, ?_, ?_, gt⟩
        · change hstar (hcell (.int y) p i) (hseg (vals_int (as ++ x :: bs)) p (i + 1)) _
          rw [hstar_comm]
          exact ⟨a, b, seg, cell, disj, rfl⟩
        · exact .trans (permut_swap_first_two x y zs) (permut_cons y perm)
        · simp; omega
        · intro z hz
          rcases List.mem_cons.mp hz with rfl | hz
          · exact c
          · exact le z hz
      · apply eval_let_result (.bool false) (Eval.le ⟨congrArg Val.bool (by simp [c]), rfl⟩)
        apply Eval.ite
        apply eval_let_result (.int (i + (n - 1))) (Eval.add ⟨rfl, rfl⟩)
        obtain ⟨us, usLen, usPerm, swap⟩ := swap_to_end x y zs p i
        have e : n - 1 = zs.length + 1 := by omega
        rw [e]
        refine Eval.seq (swap h₂ hh₂) ?_
        intro _ h₃ hh₃
        rw [vals_int_last, hseg_last] at hh₃
        refine eval_conseq (triple_frame _
          (ih i (zs.length + 1) (x :: us) (by omega) (by simp; omega) (by omega)) h₃ hh₃) ?_
        rintro r _ ⟨a, b, ⟨j, x', as, bs, rfl, seg, perm, hd, pos, le, gt⟩, cell, disj, rfl⟩
        obtain rfl : x = x' := by simpa using hd
        refine ⟨j, x, as, bs ++ [y], rfl, ?_, ?_, rfl, pos, le, ?_⟩
        · have size := permut_length perm
          have shape : as ++ x :: (bs ++ [y]) = (as ++ x :: bs) ++ [y] := by simp
          rw [shape, vals_int_last, hseg_last]
          simp only [length_vals_int] at cell ⊢
          rw [← size]
          exact ⟨a, b, seg, cell, disj, rfl⟩
        · have step := permut_last y perm
          simp only [List.append_assoc, List.cons_append] at step
          exact .trans (permut_cons x usPerm) step
        · intro z hz
          rcases List.mem_append.mp hz with hz | hz
          · exact gt z hz
          · simp at hz
            omega

/-!
리스트의 첫 원소에 관한 조건을 빼면 명세 `PivotSpec`을 얻는다.
-/

theorem triple_pivot : PivotSpec val_pivot := by
  intro p i n xs count hn h hh
  refine eval_conseq (triple_pivot' p i n xs count hn h hh) ?_
  rintro r s ⟨j, x, as, bs, hr, seg, perm, _, pos, le, gt⟩
  exact ⟨j, x, as, bs, hr, seg, perm, pos, le, gt⟩

/-!
### 이 피벗 함수를 쓰는 퀵 정렬

이제 조각들을 한데 모으는 일만 남았다. `pivot`의 구현은 검증했으므로 아래 명제들은 아무 가정도 남지 않은 온전한
프로그램을 다룬다. 증명은 연습문제로 남긴다.
-/

/-!
#### 연습문제: 별 5개, 표준, 선택 (triple_quicksort)

`quicksort`가 인자로 지정한 배열 구간을 정렬한다는 것을 증명하라. 힌트: 안전성 증명의 구조를 따르되 `pivot` 호출에는
`triple_pivot`을 사용한다.
-/

theorem triple_quicksort (p : Nat) (i n : Int) (xs : List Int)
    (count : n = xs.length) (start : 0 ≤ i) :
    triple (callArgs (.val (val_quicksort val_pivot)) [.val (.loc p), .val (.int i), .val (.int n)])
      (hseg (vals_int xs) p i) (fun _ => hexists (fun ys : List Int =>
        hstar (hpure (Permut xs ys ∧ Sorted ys)) (hseg (vals_int ys) p i))) := by
  sorry

/-!
#### 연습문제: 정수 구간에서의 안전성 (triple_quicksort_safety)

완성된 프로그램이 정수 구간에서 안전함을 증명하라. 구간을 `vals_int xs`로 한정한 데에는 이유가 있다. `val_pivot`은
`Prim.le`로 원소를 비교하고, `Prim.le`의 평가 규칙은 정수에만 적용된다. 두 셀에 모두 `.unit`이 들어 있는 구간에서는
비교가 막혀 `Eval` 판단을 유도할 수 없다. 같은 이유로 `val_pivot`은 `PivotSafetySpec`을 만족하지 않으므로 여기서는
`triple_quicksort_safety_of_pivot`을 쓸 수 없다. 힌트: 서로 순열인 리스트는 길이가 같으므로(`permut_length`) 이 결과는
`triple_quicksort`에서 따라 나온다.
-/

theorem triple_quicksort_safety (p : Nat) (i n : Int) (xs : List Int)
    (count : n = xs.length) (start : 0 ≤ i) :
    triple (callArgs (.val (val_quicksort val_pivot)) [.val (.loc p), .val (.int i), .val (.int n)])
      (hseg (vals_int xs) p i) (fun _ => hexists (fun ys : List Int =>
        hstar (hpure (ys.length = xs.length)) (hseg (vals_int ys) p i))) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (triple_quicksort_full)

`val_quicksort_full`이 배열을 정렬함을 증명하라. 힌트: 길이는 `eval_let_read`와 `triple_array_length`로 읽는다.
`harray`나 `harray_eq`로 다시 쓰면 `harray`와 `hseg` 사이를 오갈 수 있다. `quicksort`를 호출하기 전과 후에 한 번씩
바꾼다.
-/

theorem triple_quicksort_full (p : Nat) (xs : List Int) :
    triple (.app (.val (val_quicksort_full val_pivot val_array_length)) (.val (.loc p)))
      (harray (vals_int xs) p) (fun _ => hexists (fun ys : List Int =>
        hstar (hpure (Permut xs ys ∧ Sorted ys)) (harray (vals_int ys) p))) := by
  sorry
end SLF.Arrays
