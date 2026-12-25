import Std

/-!
# 수의 표현과 효율적인 조회 테이블

## 함수형 프로그래밍에서 드는 log N의 추가 비용

순수 함수형 알고리즘은 명령형 알고리즘에 비해 점근적으로 log N배 느려질 때가 있다. 명령형 프로그램에서는
배열의 주어진 인덱스에 상수 시간에 새 값을 쓸 수 있지만 순수 함수형 자료구조만으로 만든 프로그램에서는 그렇게
할 수 없기 때문이다.

예를 들어 보자. 0부터 2N 사이의 정수 N개가 주어졌을 때 중복 값을 찾아내는 알고리즘을 작성하라. 명령형
프로그램에서는 다음과 같은 간단한 선형 시간 알고리즘을 쓸 수 있다.

```
collisions=0;
for (i=0; i<=2N; i++)
   a[i]=0;
for (j=0; j<N; j++) {
   i = input[j];
   if (a[i] != 0)
     collisions++;
   a[i]=1;
}
return collisions;
```

함수형 프로그램에서는 `a[i]=1`을 유한 맵의 갱신으로 바꿔야 한다. `Maps` 장의 비효율적인 맵을 쓰면 개별 조회와
갱신이 최악의 경우 선형 시간이므로 전체 알고리즘은 제곱 시간이 걸린다. `Redblack` 장의 균형 이진 탐색 트리를
쓰면 각 조회와 갱신이 최악에도 log N 시간이고 전체는 N log N 시간이 된다. O(N log N)과 O(N)을 비교하면 함수형
유한 맵을 쓰는 데 점근적으로 log N배의 비용이 더 든다. 이 비용은 중복을 찾는 알고리즘뿐 아니라 배열의 임의
접근에 의존하는 알고리즘 전반에서 나타난다.

ML처럼 명령형 배열 기능도 갖춘 언어를 쓰면 이 문제를 피할 수 있다. 하지만 그렇게 작성한 프로그램은 순수
함수형이 아니다. _Verified Functional Algorithms_에서는 순수 함수형 프로그램이 증명하기 쉽다는 점을 이용해
정확성을 보이는데, ML의 비함수형 기능을 쓰면 그 방식이 통하지 않는다. 대신 _Software Foundations_ 2권 `Hoare`
장의 호어 논리 같은 도구가 필요해지고 증명도 훨씬 불편해진다.

명령형 연산에 순수 함수형 인터페이스를 주는 방법도 있다. Haskell의 IO 모나드는 효율적인 임의 접근 배열에 그런
인터페이스를 제공한다. Lean의 방식은 이와 비슷하면서도 다르다. `Array`의 인터페이스는 순수 함수형이고 논리적
모델은 리스트일 뿐이지만, 컴파일된 코드는 배열을 참조하는 곳이 하나뿐이면 그 자리에서 덮어쓴다. 이때 갱신은 상수
시간이다. 예전 배열이 아직 공유되고 있으면 복사해야 하므로 선형 시간이 걸린다. 충분히 고려할 만한 방법이지만
여기서는 다루지 않는다.

여기서는 log N의 추가 비용을 받아들이되 상수 인자를 줄이는 데 집중한다. 적어도 효율적인 함수형 유한 맵을
만들자는 것이다.

`Extract` 장에서는 Lean의 `Int64` 같은 기계 정수를 키로 쓰는 방법을 보았다. 장점은 대소 비교가 상수 시간이라는
것이다. 단점은 64비트에서 오버플로가 나면 덧셈, 곱셈, 뺄셈이 수학적 정수와 다르게 동작한다는 것이다. 그래서 이
연산들에 관한 증명에서는 항상 오버플로를 다뤄야 한다.

이번에는 다른 방법을 살펴보자. 임의 정밀도 이진수를 평범한 귀납 타입으로 구성하면 덧셈, 뺄셈, 비교를 수의
크기에 대해 log N 시간에 수행할 수 있다.
-/

namespace VFA.Trie

/-!
## 단순하지만 너무 느린 프로그램

아래의 테이블은 `Maps`에서처럼 함수로 표현한, `Nat`에서 `Bool`로 가는 전체 맵이다. 원소를 하나 넣을 때마다 예전
테이블을 비교 하나로 더 감싼다.
-/

namespace VerySlow
def loop : List Nat → Nat → (Nat → Bool) → Nat
  | [], c, _ => c
  | i :: rest, c, table =>
    if table i then loop rest (c+1) table
    else loop rest c (fun j => j == i || table j)
def collisions (input : List Nat) := loop input 0 (fun _ => false)
example : collisions [3,1,4,1,5,9,2,6] = 1 := rfl
end VerySlow

/-!
`Nat`의 생성자 하나를 한 단계로 세면 이 프로그램에는 세제곱 시간 O(N^3)이 걸린다. 중복이 거의 없거나 전혀
없다고 하자. `loop`는 `N`번 반복하며 매번 `table`을 조회한다. 테이블의 평균 원소 수는 N/2이고 중복이 드물면
조회할 때 원소를 끝까지 살펴야 하므로 한 번에 대략 `N/2`번 비교한다. 하지만 점근 분석에서는 이 상수 인자를
무시한다.

여기까지만 보면 제곱 시간 O(N^2) 알고리즘 같다. 그러나 단항 자연수 두 개가 같은지 비교하는 일에도 O(N) 시간이
걸린다. 라이브러리는 이 비교를 다음과 같이 정의한다.

```
def Nat.beq : Nat → Nat → Bool
  | zero,   zero   => true
  | zero,   succ _ => false
  | succ _, zero   => false
  | succ n, succ m => beq n m
```

`Nat`는 단항 표현이다. 수가 커지는 만큼 `succ` 생성자의 개수도 늘어난다는 점을 기억하라.

이것은 논리적인 정의다. Lean의 컴파일러와 커널은 모두 `Nat.beq`를 임의 정밀도 이진 연산으로 바꿔 실행하므로,
실제로 이 프로그램을 돌릴 때 세 번째 N배의 비용이 들지는 않는다. 다만 이렇게 바꿔치기한 연산은 정의에서 따라
나온 것이 아니라 우리가 믿고 쓰는 코드다. 이 장에서는 이진 표현을 직접 만들고 그 정확성도 증명한다.

## 양의 정수의 효율적인 표현

단항 표현보다 나은 표현이 필요하다. 이진 표현에서는 덧셈과 비교 같은 연산의 시간이 비트 수에 비례하며, 수의 값에
대해서는 로그 규모다. 먼저 양의 정수부터 시작한다.

양의 정수는 다음 세 형태 중 하나다.

  - 1, 즉 `xH`
  - 0+2n, 즉 `xO n`
  - 1+2n, 즉 `xI n`
-/

inductive Positive
  | xH
  | xO (p : Positive)
  | xI (p : Positive)
  deriving DecidableEq, Repr

/-!
예를 들어 10은 0+2(1+2(0+2(1)))이다.
-/

def ten : Positive := .xO (.xI (.xO .xH))

/-!
`Positive` 값을 `Nat`로 해석하려면 다음과 같이 한다.
-/

def positive2nat : Positive → Nat
  | .xH => 1
  | .xO p => 2 * positive2nat p
  | .xI p => 2 * positive2nat p + 1

#eval positive2nat ten
-- ==> 10

/-!
양의 정수의 이진 표현은 `xO`(0)와 `xI`/`xH`(1)가 나타나는 순서를 거꾸로 읽으면 된다. 예를 들어 10은 이진수로
1010이다.
-/

def print_in_binary : Positive → List Nat
  | .xH => [1]
  | .xO p => print_in_binary p ++ [0]
  | .xI p => print_in_binary p ++ [1]

#eval print_in_binary ten
-- ==> [1, 0, 1, 0]

/-!
이진 표현을 더 직접적으로 보려면 다음과 같이 `xI`와 `xO`를 뒤에 붙여 쓰는 표기를 정의할 수도 있다.
-/

section
local notation:max p:max "~1" => Positive.xI p
local notation:max p:max "~0" => Positive.xO p

example : ten = Positive.xH~0~1~0 := rfl
end

/-!
그런데 굳이 양의 정수에서 시작하는 이유가 뭘까? 바빌로니아인이 약 2300년 전에 이미 0을 고안했으니 1부터 시작하는
수 체계는 다소 구식으로 보인다.

같은 수에 여러 표현을 허용하면 여간 불편한 게 아니다. 예컨대 00110과 110이 같다는 문제를 매번 다루고 싶지는
않다. 또 나중에 음수 부호를 붙여 정수로 확장할 때도 -0과 +0의 동일성을 걱정할 필요가 없게 된다.

이진수의 다음 수를 구하려면, 즉 1을 더하려면 하위 비트부터 상위 비트로 올라가며 0인 비트를 찾는다.
-/

def succ : Positive → Positive
  | .xH => .xO .xH
  | .xO p => .xI p
  | .xI p => .xO (succ p)

/-!
이진수의 덧셈도 하위 비트에서 상위 비트로 올라가며 각 자리에서 올림을 반영한다.
-/

def addc : Bool → Positive → Positive → Positive
  | false, .xI p, .xI q => .xO (addc true p q)
  | false, .xI p, .xO q => .xI (addc false p q)
  | false, .xO p, .xI q => .xI (addc false p q)
  | false, .xO p, .xO q => .xO (addc false p q)
  | false, .xH, q => succ q
  | false, p, .xH => succ p
  | true, .xI p, .xI q => .xI (addc true p q)
  | true, .xI p, .xO q => .xO (addc true p q)
  | true, .xO p, .xI q => .xO (addc true p q)
  | true, .xO p, .xO q => .xI (addc false p q)
  | true, .xH, q => succ (succ q)
  | true, p, .xH => succ (succ p)

def add := addc false

/-!
이 장의 남은 부분에서는 산술 성질을 일일이 증명하는 대신 `omega`를 써도 된다.

`omega`는 `Nat`과 `Int`의 선형 산술을 다루며 우리가 만든 `Positive`에 관해서는 아무것도 모른다. 그러므로
`Positive`에 관한 사실은 먼저 `Nat`에 관한 사실로 옮겨야 한다. 아래 보조정리들이 그 일을 한다. (`omega` 자체를
믿을 필요는 없다. `omega`는 `Nat`과 `Int`에 관한 라이브러리 보조정리로 증명을 만들고, 그 증명은 커널이 검사한다.)

### 연습문제: 별 2개, 표준 (succ_correct)

증명이 이미 채워져 있다. 읽기 전에 직접 풀어 보라.
-/

theorem succ_correct (p : Positive) : positive2nat (succ p) = positive2nat p + 1 := by
  induction p with
  | xH => rfl
  | xO p ih => simp [positive2nat, succ]
  | xI p ih => simp [positive2nat, succ, ih]; omega

/-!
### 연습문제: 별 3개, 표준 (addc_correct)
-/

theorem addc_correct (c : Bool) (p q : Positive) :
    positive2nat (addc c p q) = positive2nat p + positive2nat q + (if c then 1 else 0) := by sorry

theorem add_correct (p q : Positive) :
    positive2nat (add p q) = positive2nat p + positive2nat q := by
  simpa [add] using addc_correct false p q

/-!
주장: 양의 정수에 대한 `add` 함수의 최악 실행 시간은 결과의 밑이 2인 로그에 비례한다.

Lean의 함수는 수학적 함수여서 몇 단계 만에 계산되는지에 관한 정보를 담고 있지 않다. 그래서 이 주장을 Lean에서 `add`에
관한 명제로 직접 쓸 수는 없지만 비형식적으로는 설명할 수 있다. `addc`는 `p`의 구조에 따라 재귀하므로 재귀 호출
횟수는 `p` 구조의 높이 이하이고, 이 높이는 `p`의 비트 수, 즉 대략 `p`의 밑이 2인 로그다. 마지막 호출에서는 `q`의
구조에 따라 재귀하는 `succ q`를 부를 수 있다. 이때의 `q`는 원래 `q`에서 `p`의 높이만큼 생성자를 벗겨 내고 남은
부분이다.

양의 정수를 비교할 때는 '작다/작지 않다'의 두 경우보다 '작다/같다/크다'의 세 경우를 반환하도록 하면 재귀 함수를
구현하기 쉽다. 세 결과는 라이브러리의 귀납 타입 `Ordering`으로 나타낸다. 생성자는 `lt`, `eq`, `gt`다.

### 연습문제: 별 5개, 표준 (compare_correct)

`comparePos`를 정의하고 정확성을 증명하라. 다음과 같이 시작할 수 있다.

```
def comparePos (p q : Positive) : Ordering :=
  match p, q with
  | .xI p, .xI q => comparePos p q
  | .xI p, .xO q => match comparePos p q with | .lt => .lt | _ => .gt
  | .xI _, .xH => .gt
  -- DELETE THIS CASE! Replace it with cases that actually work.
  | _, _ => .lt
```

마지막 경우를 삭제하고 실제로 올바르게 동작하는 경우들로 교체하라.
-/

def comparePos (p q : Positive) : Ordering := by sorry
theorem positive2nat_pos (p : Positive) : 0 < positive2nat p := by
  induction p <;> simp [positive2nat] <;> omega
theorem compare_correct (p q : Positive) :
    match comparePos p q with
    | .lt => positive2nat p < positive2nat q
    | .eq => positive2nat p = positive2nat q
    | .gt => positive2nat q < positive2nat p := by sorry

/-!
주장: `comparePos p q`의 실행 시간은 `p`의 밑이 2인 로그에 비례한다. `p`의 구조를 따라 내려가므로 재귀 깊이가
`p`의 높이에 의해 제한되기 때문이다.

### 이진 정수

정수 타입은 양의 정수로부터 다음과 같이 구성할 수 있다. 정수마다 표현이 정확히 하나씩 있다.
-/

inductive Z where
  | zero
  | pos (p : Positive)
  | neg (p : Positive)
  deriving Repr, DecidableEq

/-!
`Positive`에 대한 효율적인 알고리즘을 사용하면 `Z`의 덧셈, 뺄셈, 비교 등도 log N 시간에 실행되도록 구현할 수
있다. 이 장에서는 이제 양의 정수를 키로 쓰는 효율적인 맵을 다룰 것이므로 이 알고리즘들의 구현은 생략한다.

Lean의 정수 타입 `Int`는 정의가 다르다. 생성자는 `n`을 나타내는 `Int.ofNat n`과 `-(n+1)`을 나타내는
`Int.negSucc n`이며, 여기서도 0은 하나뿐이다. 프로그램을 실행할 때는 `Nat`처럼 임의 정밀도 이진 연산으로
계산한다. 이제부터 정수가 필요하면 `Int`를 쓴다.

### N*N*N에서 N*N*logN으로

이 프로그램의 실행 시간은 `(N^2)*(log N)`이다. `loop`가 `N`번 반복되고, 테이블 조회에 `O(N)`번의 비교가 필요하며,
비교 한 번에 `O(log N)` 시간이 걸린다.
-/

namespace RatherSlow
abbrev TotalMapZ (α : Type) := Int → α
def empty (d : α) : TotalMapZ α := fun _ => d
def update (m : TotalMapZ α) (i : Int) (v : α) : TotalMapZ α :=
  fun j => if j = i then v else m j
def loop : List Int → Int → TotalMapZ Bool → Int
  | [], c, _ => c
  | i :: rest, c, table =>
    if table i then loop rest (c+1) table else loop rest c (update table i true)
def collisions (input : List Int) := loop input 0 (empty false)
example : collisions [3,1,4,1,5,9,2,6] = 1 := rfl
end RatherSlow

/-!
### N*N*logN에서 N*logN*logN으로

`Int` 타입의 키를 가진 균형 이진 탐색 트리(레드블랙 트리)를 쓸 수도 있다. `loop`가 `N`번 반복되고 조회마다
`O(logN)`번 비교한다. 한 번의 비교에는 `O(log N)` 시간이 걸리므로 전체 실행 시간은 점근적으로 `N*(logN)^2`이다.

## 트라이: 양의 이진수를 키로 쓰는 효율적인 조회 테이블

이진 탐색 트리의 장점은 전순서가 있는 어떤 키 타입에서든 임의의 값 타입으로 가는 조회 테이블을 구현할 수 있다는
점이다. 하지만 키가 작거나 중간 크기의 정수라는 사실을 미리 안다면 그에 맞는 특화된 표현을 쓸 수 있다.

C, Java, ML 같은 명령형 언어에서도 비슷하다. 테이블의 인덱스가 정해진 범위의 정수라면 배열을 쓸 수 있다. 키가
정수가 아니면 해시 테이블이나 이진 탐색 트리 같은 자료구조가 필요하다.

트라이는 간선에 알파벳의 문자를 붙인 트리다. 단어를 조회할 때에는 글자를 하나씩 읽으며 그 글자가 붙은 간선을
따라간다. 트라이는 결정적 유한 오토마톤(DFA)의 한 종류로, 상태와 전이로 이루어진 그래프가 트리 모양인 경우다.

이진 트라이는 알파벳이 {0,1}뿐인 트라이다. 여기서 '단어'는 비트열, 즉 이진수다. '10001'을 조회할 때는 0을 만나면
왼쪽으로, 1을 만나면 오른쪽으로 간다.

여기서 사용할 이진수는 `Positive` 타입이다. `.xO (.xI (.xO .xH))`인 `ten` 같은 `Positive` 값을 조회할 때는 겉에
적힌 `xO`/`xI` 생성자부터 차례로 읽는다. 이는 하위 비트에서 상위 비트로 가는 순서다. `xO`면 왼쪽, `xI`면
오른쪽으로 가고 `xH`면 멈춘다.
-/

inductive Trie (α : Type) where
  | leaf
  | node (left : Trie α) (value : α) (right : Trie α)
  deriving Repr

/-!
테이블은 트라이와 기본값의 쌍이다. 넣은 적이 없는 키를 조회하면 기본값이 나온다.
-/

abbrev TrieTable (α : Type) := α × Trie α
def empty (d : α) : TrieTable α := (d,.leaf)

def look (d : α) : Positive → Trie α → α
  | _, .leaf => d
  | .xH, .node _ x _ => x
  | .xO i, .node l _ _ => look d i l
  | .xI i, .node _ _ r => look d i r

def lookup (i : Positive) (t : TrieTable α) := look t.1 i t.2

def ins (d : α) : Positive → α → Trie α → Trie α
  | .xH, a, .leaf => .node .leaf a .leaf
  | .xO i, a, .leaf => .node (ins d i a .leaf) d .leaf
  | .xI i, a, .leaf => .node .leaf d (ins d i a .leaf)
  | .xH, a, .node l _ r => .node l a r
  | .xO i, a, .node l old r => .node (ins d i a l) old r
  | .xI i, a, .node l old r => .node l old (ins d i a r)

def insert (i : Positive) (a : α) (t : TrieTable α) : TrieTable α :=
  (t.1, ins t.1 i a t.2)

/-!
다음은 3과 10에만 `true`를 대응시킨 테이블이다.
-/

/-- xO는 왼쪽, xI는 오른쪽 자식으로 내려간다. xH에서 해당 노드 값을 읽는다. -/
def three : Positive := .xI .xH
def three_ten : TrieTable Bool := insert three true (insert ten true (empty false))
example : lookup three three_ten = true := rfl
example : lookup ten three_ten = true := rfl
example : lookup .xH three_ten = false := rfl

#eval three_ten.2
-- ==> node (node leaf false (node (node leaf true leaf) false leaf))
--          false
--          (node leaf true leaf)
-- (Lean은 `VFA.Trie.Trie.node` 같은 전체 이름을 출력한다.)

#eval [three, .xH, .xO (.xO .xH), .xH, .xI (.xO .xH)].map (fun i => lookup i three_ten)
-- ==> [true, false, false, false, false]

/-!
### N*logN*logN에서 N*logN으로
-/

def loop : List Positive → Nat → TrieTable Bool → Nat
  | [], count, _ => count
  | i :: input, count, t =>
    if lookup i t then loop input (count+1) t
    else loop input count (insert i true t)
def collisions (input : List Positive) := loop input 0 (empty false)

/-!
앞에서와 마찬가지로 리스트 3, 1, 4, 1, 5, 9, 2, 6에는 중복이 하나 있다.
-/

theorem collisions_pi :
    collisions [.xI .xH, .xH, .xO (.xO .xH), .xH, .xI (.xO .xH),
                .xI (.xO (.xO .xH)), .xO .xH, .xO (.xI .xH)] = 1 := rfl

/-!
이 프로그램은 `O(N log N)` 시간에 실행된다. 루프가 `N`번 반복되고 `lookup`과 `insert`에는 각각 `log N` 시간이
걸린다. 자연수로 `count+1`을 계산하는 비용이 걱정될 수 있다. `Nat`를 단항으로 보면 `succ` 생성자를 하나 더 붙이는
일이므로 `count`의 크기와 무관하게 상수 시간이다. 컴파일된 프로그램에서 `count`는 이진수다. 그러면 `count+1`은
최악에는 `log N` 시간이 걸리지만 평균적으로는 상수 시간이다.

### 연습문제: 별 2개, 표준 (successor_of_Z_constant_time)

올림을 고려해도 이진 정수에 1을 더하는 평균 시간이 상수인 이유를 설명하라. 입력 정수를 1부터 N 사이에서 균등하게
뽑는다고 가정해도 되고, 1에서 시작해 매번 1을 더하면서 1부터 N까지 각 수를 한 번씩 거친다고 가정해도 된다. 설명은
이 아래에 주석으로 적는다.
-/

-- 여기에 설명을 적는다)

/-!
## 트라이 테이블의 정확성 증명

트라이 테이블도 `Maps` 추상 자료형의 한 구현이다. 다른 추상 자료형과 마찬가지로 표현 불변식과 추상화 관계를
정의하고, 각 연산이 이 둘을 지킨다는 것을 증명해야 한다.

이번에는 접근 방식을 조금 바꿔 보자. 자료구조의 모양에서 자연스럽게 읽어 낸 추상화 관계 대신, 조회해서 얻은 값
자체를 그 키의 추상적인 값으로 삼는다. 이 방법도 통하지만 그만큼 `lookup`과 `insert` 사이의 관계에 관한 성질을
직접 증명해야 한다.

### `lookup`과 `insert`의 관계에 관한 보조정리

### 연습문제: 별 1개, 표준 (look_leaf)

이 증명도 이미 채워져 있다.
-/

theorem look_leaf (d : α) (k : Positive) : look d k .leaf = d := by cases k <;> rfl

/-!
### 연습문제: 별 2개, 표준 (look_ins_same)

간단한 귀납법으로 증명할 수 있다.
-/

theorem look_ins_same (d : α) (k : Positive) (v : α) (t : Trie α) :
    look d k (ins d k v t) = v := by sorry

/-!
### 연습문제: 별 3개, 표준 (look_ins_other)

이 문제에도 귀납법이 필요하다.
-/

theorem look_ins_other (d : α) (j k : Positive) (v : α) (t : Trie α) :
    j ≠ k → look d j (ins d k v t) = look d j t := by sorry

/-!
### `Positive`와 `Nat` 사이의 전단사

양의 정수에 대한 `lookup`과 자연수에 대한 전체 맵을 연결하려면 `Positive`와 `Nat` 사이에 전단사를 정해 두면
편하다. 양의 정수 1에는 자연수 0, 2에는 1을 대응시키는 식이다.
-/

def nat2pos : Nat → Positive
  | 0 => .xH
  | n+1 => succ (nat2pos n)
def pos2nat (p : Positive) := positive2nat p - 1

/-!
두 함수는 서로 역함수다. 먼저 한쪽 방향이다.
-/

theorem nat2pos2nat (n : Nat) : pos2nat (nat2pos n) = n := by
  have h : positive2nat (nat2pos n) = n+1 := by
    induction n with
    | zero => rfl
    | succ n ih => simp [nat2pos, succ_correct, ih]
  simp [pos2nat, h]

/-!
### 연습문제: 별 2개, 표준 (pos2nat_bijective)

두 함수가 모두 단사이므로 이 대응은 실제로 전단사다. 증명은 이미 채워져 있다. `nat2pos_injective`는 가정의 양변에
`pos2nat`을 적용하면 `nat2pos2nat`에서 바로 나온다.
-/

theorem nat2pos_injective (i j : Nat) (h : nat2pos i = nat2pos j) : i = j := by
  simpa [nat2pos2nat] using congrArg pos2nat h

/-!
반대 방향에는 `positive2nat` 자체가 단사라는 사실, 즉 서로 다른 `Positive`가 서로 다른 수를 나타낸다는 사실이
필요하다. 이 증명은 건너뛰어도 된다.
-/

private theorem positive2nat_injective (p q : Positive)
    (h : positive2nat p = positive2nat q) : p = q := by
  induction p generalizing q with
  | xH =>
    cases q with
    | xH => rfl
    | xO q => have hq := positive2nat_pos q; simp [positive2nat] at h <;> omega
    | xI q => have hq := positive2nat_pos q; simp [positive2nat] at h <;> omega
  | xO p ih =>
    cases q with
    | xH => have hp := positive2nat_pos p; simp [positive2nat] at h <;> omega
    | xO q => exact congrArg Positive.xO (ih q (by simp [positive2nat] at h <;> omega))
    | xI q => simp [positive2nat] at h <;> omega
  | xI p ih =>
    cases q with
    | xH => have hp := positive2nat_pos p; simp [positive2nat] at h <;> omega
    | xO q => simp [positive2nat] at h <;> omega
    | xI q => exact congrArg Positive.xI (ih q (by simp [positive2nat] at h <;> omega))

theorem pos2nat_injective (p q : Positive) (h : pos2nat p = pos2nat q) : p = q := by
  apply positive2nat_injective
  have hp := positive2nat_pos p
  have hq := positive2nat_pos q
  unfold pos2nat at h
  omega

/-!
이제 나머지 방향이 나온다. `Nat`으로 갔다가 돌아와도 원래 값이다.
-/

theorem pos2nat2pos (p : Positive) : nat2pos (pos2nat p) = p :=
  pos2nat_injective _ _ (nat2pos2nat _)

/-!
### 트라이가 테이블 추상 자료형을 구현함을 증명하기

표현 불변식을 정의하라. 어떤 조건에서 트라이가 올바른 형태인가? 먼저 `sorry` 자리에 생각할 수 있는 가장 단순한
조건을 넣고, 나중에 필요하면 고쳐라.
-/

def is_trie (t : TrieTable α) : Prop := by sorry

/-!
추상화 관계를 정의하자. 앞에서 조회 결과 자체를 추상 값으로 삼겠다는 말은 `TrieTable`에서 `lookup`을 실행해 얻는,
자연수를 값에 대응시키는 전함수를 이 테이블의 추상화로 삼는다는 뜻이다. 이 관계를 쓰면 `lookup_relate`는 바로
증명되지만 `insert_relate`는 그렇지 않다.
-/

def abstractMap (t : TrieTable α) (n : Nat) := lookup (nat2pos n) t
def Abs (t : TrieTable α) (m : Nat → α) := abstractMap t = m

/-!
### 연습문제: 별 2개, 표준 (is_trie)

표현 불변식을 아주 단순하게 골랐다면 다음 증명들은 어렵지 않을 것이다. 나중에 `_relate` 증명을 마치기 위해 표현
불변식을 바꾸게 된다면 여기에서 작성한 증명도 고쳐야 한다.
-/

theorem empty_is_trie (d : α) : is_trie (empty d) := by sorry
theorem insert_is_trie (i : Positive) (x : α) (t : TrieTable α) :
    is_trie t → is_trie (insert i x t) := by sorry

/-!
### 연습문제: 별 2개, 표준 (empty_relate)

관련 정의를 펼치고 `funext`를 적용한 뒤, 위 "`lookup`과 `insert`의 관계에 관한 보조정리" 절에서 증명한 보조정리 중
하나를 사용하라.
-/

theorem empty_relate (d : α) : Abs (empty d) (fun _ => d) := by sorry

/-!
### 연습문제: 별 2개, 표준 (lookup_relate)

우리가 선택한 추상화 관계에서는 이 증명이 매우 간단하다.
-/

theorem lookup_relate (i : Positive) (t : TrieTable α) (m : Nat → α) :
    is_trie t → Abs t m → lookup i t = m (pos2nat i) := by sorry

/-!
### 연습문제: 별 3개, 표준 (insert_relate)

반면 같은 추상화 관계에서 이번 증명은 바로 나오지 않는다. 다행히 어려운 부분은 `look_ins_same`과
`look_ins_other`에서 이미 증명했다. 여기서는 귀납법이 필요 없다. 관련 정의를 펼치고 `funext j`를 적용한 뒤
`j = pos2nat k`인지에 따라 경우를 나눠라. 이때 `by_cases`를 쓰고, 필요하면 전단사에 관한 보조정리도 사용하라.
-/

theorem insert_relate (k : Positive) (v : α) (t : TrieTable α) (m : Nat → α) :
    is_trie t → Abs t m → Abs (insert k v t) (fun j => if j = pos2nat k then v else m j) := by sorry

/-!
### 간단한 예로 확인하기

테이블 `three_ten`은 우리가 기대하는 맵을 나타낸다. `is_trie`가 정의되어 제대로 동작하면 `sorry`를 증명으로 바꿔라.
`insert_relate`를 두 번 적용하면서 그때마다 `is_trie`를 증명하고 `empty_relate`로 마무리하면 된다.
-/

theorem Abs_three_ten : Abs three_ten
    (fun j => if j = pos2nat three then true else if j = pos2nat ten then true else false) := by sorry

/-!
## 맺음말

양의 정수를 키로 쓰는 효율적인 함수형 맵은 함수형 프로그래밍에서 특히 중요한 자료구조다. 컴파일러와 정적 분석기의
심볼 테이블, 방향 그래프에서 정점 식별자를 간선 목록에 대응시키는 맵 등에 쓰인다. 일반적으로 명령형 알고리즘이
배열을 쓰거나 가변 포인터를 필요로 하는 곳에서 유용하다.

양의 정수 트라이는 Xavier Leroy와 Sandrine Blazy가 2006년 검증된 컴파일러 CompCert에 도입했다. Lean의 `Std`
라이브러리에는 이진 양의 정수 키에 특화된 맵이 없다. 평소에는 전순서가 있는 임의의 키에 쓸 수 있는 균형 탐색 트리
`Std.TreeMap`이나 `Std.HashMap`을 쓰면 된다. 키의 비트를 따라 트리를 내려가는 발상은 Lean 구현에도 나온다.
컴파일러가 내부에서 쓰는 `Lean.PersistentHashMap`은 키의 해시값을 이루는 비트로 갈라지는 32갈래 트라이다. `Color`
장에서는 `Std.TreeMap`과 `Std.TreeSet`을 사용한다.
-/

end VFA.Trie
