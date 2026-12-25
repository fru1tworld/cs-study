import Std
import Lean
import Init.Data.Random

/-!
# 테스트 라이브러리 참조 설명서

이 파일은 다른 장에서 가져다 쓰는 속성 기반 무작위 테스트 라이브러리의 구현이자 참조 설명서다. 생성기, 축소기, 검사기,
테스트 실행 함수, 그리고 단순한 귀납 타입의 생성기와 축소기를 자동으로 유도하는 명령이 들어 있다. 설계는 Haskell의
QuickCheck 계열에 속하는 테스트 도구 QuickChick을 따랐지만 코드는 Lean으로 따로 작성한 작은 구현이다.

이 라이브러리의 무작위 선택은 모두 명시적으로 준 시드에 따라 정해진다. 그래서 아래에 인용한 출력은 재현할 수 있다. 같은
명령을 다시 실행하면 같은 결과가 나온다.
-/

namespace SoftwareFoundation.QC.QuickChickInterface

/-!
## 테스트 입력 출력하기

반례는 읽을 수 있어야 쓸모가 있으므로 테스트할 타입마다 출력기가 필요하다. 이 라이브러리는 Lean 표준 타입클래스 `Repr`를
쓴다. `reprStr` 함수는 `Repr` 인스턴스를 이용해 값을 문자열로 바꾼다. `Nat`, `Int`, `Bool`, `String`, 리스트, 순서쌍,
옵션, 부분타입의 인스턴스는 Lean에 이미 있다. 직접 정의한 자료형은 정의 뒤에 `deriving Repr`를 적어 인스턴스를 유도할 수
있다.
-/

#eval reprStr (some 3, true)
-- ==> "(some 3, true)"

/-!
출력기를 직접 작성하다 보면 읽기 좋게 줄을 바꿔야 할 때가 있다. `nl`은 줄바꿈 문자열을 나타낸다.
-/

def nl : String := "\n"

/-!
## 생성기

### 기본 타입

`RandomSeed`는 의사 난수열의 특정 출발점을 나타낸다. Lean 표준 라이브러리의 난수 생성기 상태인 `StdGen`에 붙인 다른
이름이다. `mkStdGen n`은 수 `n`으로 시드를 만든다.

`G α`는 타입 `α`의 값을 무작위로 만드는 생성기의 타입이다. 생성기는 구조체로 감싼 함수다. 필드 `run`은 크기 매개변수와
난수 시드를 받아 값을 만든다. 크기는 생성할 값이 얼마나 크거나 깊어도 되는지 제한하는 데 쓰는 자연수다. 숨은 상태는
없으므로 결과는 이 두 인자에 따라서만 정해진다.
-/

abbrev RandomSeed := StdGen

structure G (α : Type) where
  run : Nat → RandomSeed → α

/-!
생성기의 의미는 그 생성기가 낼 수 있는 결과들의 집합이다. 타입 `α`의 값들로 이루어진 집합은 술어 `α → Prop`과 같으므로,
`x`가 `g`의 결과로 나올 수 있다는 것을 `semGen g x`라고 쓴다. `semGenSize g size x`는 특정 크기에서 나올 수 있다는
뜻이다. 이 정의들은 어떤 값이 나올 수 있는지만 말하고 얼마나 자주 나오는지는 말하지 않는다.
-/

def semGenSize (g : G α) (size : Nat) (x : α) : Prop :=
  ∃ seed, g.run size seed = x

def semGen (g : G α) (x : α) : Prop := ∃ size, semGenSize g size x

/-!
### 표본 뽑기

`sample g seed count`는 생성기를 `count`번 실행하고 결과를 리스트로 모은다. 크기는 첫 표본에서 `0`이고 한 번에 1씩
늘어난다. `count`를 생략하면 `11`이다. `#sampleQC g using n` 명령은 시드 `mkStdGen n`으로 뽑은 표본을 출력한다. 생성하는
값의 타입에는 `Repr` 인스턴스가 있어야 한다.
-/

def sample (g : G α) (seed : StdGen) (count : Nat := 11) : List α :=
  let rec loop : Nat → Nat → StdGen → List α
    | 0, _, _ => []
    | n+1, size, s =>
      let (head,tail) := RandomGen.split s
      g.run size head :: loop n (size+1) tail
  loop count 0 seed

macro "#sampleQC " generator:term " using " seed:term : command =>
  `(#eval sample $generator (mkStdGen $seed))

/-!
### 구조적 조합기

`G`는 `Monad`의 인스턴스이고, 따라서 `Functor`와 `Applicative`의 인스턴스이기도 하다. 생성기를 조합할 때 `do` 표기법,
`pure`, `<$>`, `<*>`, `List.mapM`을 비롯한 Lean 라이브러리의 범용 연산을 쓸 수 있다. 이 인스턴스는 바인드할 때마다
시드를 둘로 나누어 계산의 앞부분과 뒷부분이 같은 시드를 쓰지 않게 한다.
-/

instance : Monad G where
  pure a := ⟨fun _ _ => a⟩
  bind x f := ⟨fun size seed =>
    let (s₁, s₂) := RandomGen.split seed
    (f (x.run size s₁)).run size s₂⟩

/-!
의미론의 예를 하나 보자. `pure 3`에서 나올 수 있는 결과는 하나뿐이다.
-/

example (x : Nat) : semGen (pure 3 : G Nat) x ↔ x = 3 := by
  constructor
  · rintro ⟨_, _, h⟩
    exact h.symm
  · rintro rfl
    exact ⟨0, mkStdGen 0, rfl⟩

/-!
`bindGenOpt`는 타입이 `G (Option α)`인 생성기에 맞춘 바인드 연산이다. 실패할 수 있는 생성기를 이어 붙일 때 유용하다. 첫
번째 생성기가 `none`을 내면 두 번째는 실행하지 않고 전체 결과도 `none`이 된다.
-/

def bindGenOpt (g : G (Option α)) (f : α → G (Option β)) : G (Option β) := do
  match ← g with
  | some x => f x
  | none => pure none

/-!
### 크기와 구간

크기 매개변수는 모나드가 전달하며 생성기에서 읽거나 바꿀 수 있다. `sized f`는 현재 크기를 읽어 `f`에 넘기고,
`resize n g`는 크기를 `n`으로 정해 `g`를 실행한다.
-/

def sized (f : Nat → G α) : G α := ⟨fun n seed => (f n).run n seed⟩
def resize (n : Nat) (g : G α) : G α := ⟨fun _ seed => g.run n seed⟩

#sampleQC sized pure using 42
-- ==> [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

#sampleQC resize 3 (sized pure) using 42
-- ==> [3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3]

/-!
수를 뽑을 때는 가능한 값을 일일이 적지 않고 구간만 지정하고 싶을 때가 많다. `choose lo hi`는 양 끝을 포함해 `lo`와 `hi`
사이의 자연수를 만들고, `chooseInt lo hi`는 같은 일을 `Int`에서 한다. 둘 다 크기는 무시한다. `hi < lo`이면 `panic!`을
호출한다. 이때 Lean은 실행 중에 오류 메시지를 출력하고 기본값 `0`으로 계속 진행한다.
-/

def choose (lo hi : Nat) : G Nat := ⟨fun _ seed =>
  if hi < lo then panic! "choose expects lo ≤ hi" else (randNat seed lo hi).1⟩

def chooseInt (lo hi : Int) : G Int := ⟨fun _ seed =>
  if hi < lo then panic! "chooseInt expects lo ≤ hi"
  else lo + Int.ofNat (randNat seed 0 (hi - lo).toNat).1⟩

#sampleQC choose 0 9 using 42
-- ==> [3, 2, 0, 1, 7, 0, 5, 9, 9, 6, 2]

/-!
`choose`가 만드는 수는 모두 실제로 구간 안에 있다.
-/

example (lo hi x : Nat) (h : lo ≤ hi) (hx : semGen (choose lo hi) x) : lo ≤ x ∧ x ≤ hi := by
  obtain ⟨_, seed, rfl⟩ := hx
  have hlt : ¬ hi < lo := by omega
  have hm := fun v => Nat.mod_lt v (show 0 < hi - lo + 1 by omega)
  simp only [choose, hlt, ite_false, randNat]
  exact ⟨Nat.le_add_right _ _,
    Nat.le_trans (Nat.add_le_add_left (Nat.le_of_lt_succ (hm _)) lo) (by omega)⟩

/-!
난수 생성기라면 구간의 모든 원소를 뽑을 수 있기도 해야 한다. 이 성질은 여기서 증명하지 않는다. 라이브러리 함수
`randNat`이 `partial` 보조 함수에 의존하는데, Lean에서는 증명할 때 그런 함수의 정의를 펼칠 수 없기 때문이다.

시드를 나누는 데서 오는 결과도 `choose`로 확인할 수 있다. 모나드 법칙은 생성기 사이의 등식으로는 성립하지 않는다.
`pure a >>= f`는 `f a`와 뜻이 같아야 하지만, 바인드가 `f`에 다른 시드를 넘기므로 두 결과가 다를 수 있다.
-/

#eval (choose 0 100).run 0 (mkStdGen 1)
-- ==> 46

#eval (pure 0 >>= fun _ => choose 0 100 : G Nat).run 0 (mkStdGen 1)
-- ==> 42

/-!
### 기본 생성기 조합기

`listOf`와 `vectorOf`는 타입 `α`의 생성기 `g`를 받아 `List α`의 생성기를 만든다. `listOf g`는 길이를 `0`과 현재 크기
사이에서 고르므로 빈 리스트도 나올 수 있다. `vectorOf n g`는 길이가 `n`인 리스트만 만든다.
-/

def vectorOf : Nat → G α → G (List α)
  | 0, _ => pure []
  | n+1, g => do
    let head ← g
    return head :: (← vectorOf n g)

def listOf (g : G α) : G (List α) := sized fun n => do
  let length ← choose 0 n
  vectorOf length g

#eval sample (vectorOf 3 (choose 0 9)) (mkStdGen 42) 4
-- ==> [[8, 9, 1], [3, 4, 2], [2, 3, 8], [2, 5, 7]]

#eval sample (listOf (choose 0 9)) (mkStdGen 42) 7
-- ==> [[], [2], [], [5, 1], [], [4, 5, 3, 1], [8, 3]]

/-!
`elems fallback xs`는 리스트 `xs`와 기본 원소 `fallback`으로 생성기를 만든다. `xs`에 원소가 있으면 그중 하나를 균등하게
뽑고, 비어 있으면 항상 `fallback`을 돌려준다.
-/

def elems (fallback : α) (xs : List α) : G α :=
  if xs.isEmpty then pure fallback else do
    let i ← choose 0 (xs.length - 1)
    pure (xs[i]?.getD fallback)

#sampleQC elems 0 [10, 20, 30] using 42
-- ==> [20, 30, 10, 30, 30, 20, 30, 30, 10, 20, 20]

/-!
`oneOf fallback gs`는 `elems`와 비슷하지만 값 대신 생성기의 리스트에서 고른다. `gs`가 비면 `fallback`을 돌려주고, 그렇지
않으면 `gs`에서 생성기 하나를 균등하게 뽑아 실행한다.
-/

def oneOf (fallback : G α) (gs : List (G α)) : G α := do
  let selected ← elems fallback gs
  selected

/-!
균등 분포 외의 분포로도 생성기를 고를 수 있다. `frequency fallback gs`에서는 `gs`의 각 생성기에 가중치가 짝지어져 있고,
뽑힐 확률은 이 가중치에 비례한다. 예를 들어 `frequency z [(2, x), (3, y)]`는 `x`를 40%, `y`를 60% 확률로 고른다. `gs`가
비었거나 가중치가 모두 `0`이면 `fallback`을 돌려준다.
-/

def frequency (fallback : G α) (gs : List (Nat × G α)) : G α :=
  let total := (gs.map Prod.fst).sum
  let rec pick (i : Nat) : List (Nat × G α) → G α
    | [] => fallback
    | (w, g) :: rest => if i < w then g else pick (i - w) rest
  if total = 0 then fallback else do
    let i ← choose 0 (total - 1)
    pick i gs

#eval ((sample (frequency (pure 'z') [(2, pure 'x'), (3, pure 'y')]) (mkStdGen 42) 10000).filter (· == 'x')).length
-- ==> 3990

/-!
`elems`, `oneOf`, `frequency`가 모두 기본값을 받는 것은 Lean 함수가 리스트 인자가 빈 경우에도 무언가를 돌려주어야 하기
때문이다. 보통은 그런 일이 없으므로 타입만 맞으면 어떤 값을 기본값으로 써도 된다. 흔히 리스트의 첫 원소를 쓴다.

`suchThatMaybe`는 후보를 생성한 뒤 조건을 검사하는 방식으로 사전조건을 만족하는 데이터를 만든다. 결과가 `p`를 만족할 때까지
`g`를 실행하고, 현재 크기가 `n`일 때 `n + 1`번 시도해도 찾지 못하면 포기하고 `none`을 낸다. `suchThatMaybeOpt`는 그
자체로 실패할 수 있는 생성기에 같은 일을 한다. 그 생성기가 낸 `none`은 실패한 시도로 센다.
-/

def suchThatMaybe (g : G α) (p : α → Bool) : G (Option α) :=
  let rec attempt : Nat → G (Option α)
    | 0 => pure none
    | n+1 => do
      let x ← g
      if p x then pure (some x) else attempt n
  sized fun n => attempt (n+1)

def suchThatMaybeOpt (g : G (Option α)) (p : α → Bool) : G (Option α) :=
  Option.join <$> suchThatMaybe g (fun candidate => (candidate.map p).getD false)

#sampleQC suchThatMaybeOpt (some <$> choose 0 9) (· % 2 == 0) using 42
-- ==> [some 2, some 4, none, some 0, some 2, some 8, some 0, some 0, some 8, some 0, some 0]

/-!
`backtrack`은 생성기 하나가 `some`을 돌려주거나 모두 실패할 때까지 시도한다. `frequency`에서처럼 가중치에 비례해 무작위로
고르되 각 생성기는 최대 한 번 실행한다. 가중치가 `0`인 생성기는 뽑히지 않는다.
-/

def backtrack (choices : List (Nat × G (Option α))) : G (Option α) :=
  let rec tryRemaining : Nat → List (Nat × G (Option α)) → G (Option α)
    | 0, _ => pure none
    | n+1, gs => do
      let indexed := gs.zipIdx.map fun (entry, i) => (entry.1, (pure (some i) : G (Option Nat)))
      match ← frequency (pure none) indexed with
      | none => pure none
      | some i =>
        match gs[i]? with
        | none => pure none
        | some (_, g) =>
          match ← g with
          | some value => pure (some value)
          | none => tryRemaining n (gs.eraseIdx i)
  tryRemaining choices.length choices

#sampleQC backtrack [(1, pure none), (5, pure none), (1, some <$> choose 0 9)] using 42
-- ==> [some 0, some 4, some 7, some 8, some 1, some 0, some 5, some 4, some 7, some 3, some 3]

/-!
### `Gen`과 `GenSized` 타입클래스

`GenSized`와 `Gen`은 값을 무작위로 생성할 수 있는 타입을 나타내는 타입클래스다. `GenSized` 인스턴스는 결과의 크기를
나타내는 자연수마다 생성기를 하나씩 제공하고, `Gen` 인스턴스는 생성기 하나만 제공한다.
-/

class GenSized (α : Type) where
  arbitrarySized : Nat → G α
class Gen (α : Type) where
  arbitrary : G α

/-!
`GenSized` 인스턴스가 있으면 Lean은 `sized` 함수를 거쳐 `Gen` 인스턴스를 자동으로 찾는다.
-/

instance [GenSized α] : Gen α := ⟨sized GenSized.arbitrarySized⟩

/-!
다음은 기본 타입의 인스턴스다. 크기가 `n`일 때 자연수는 `0`과 `n` 사이에서, 정수는 `-n`과 `n` 사이에서 고른다. `Option`
값은 절반 정도의 확률로 `none`이 된다.
-/

instance : GenSized Nat := ⟨choose 0⟩
instance : GenSized Bool := ⟨fun _ => elems false [false, true]⟩
instance [Gen α] : Gen (List α) := ⟨listOf Gen.arbitrary⟩
instance [GenSized α] : GenSized (List α) :=
  ⟨fun n => resize n (listOf (GenSized.arbitrarySized n))⟩
instance [GenSized α] [GenSized β] : GenSized (α × β) where
  arbitrarySized n := do pure (← GenSized.arbitrarySized n, ← GenSized.arbitrarySized n)
instance : GenSized Int := ⟨fun n => chooseInt (-Int.ofNat n) (Int.ofNat n)⟩

instance [Gen α] : Gen (Option α) :=
  ⟨oneOf (pure none) [pure none, some <$> Gen.arbitrary]⟩

instance [Gen α] [Gen β] : Gen (α × β) where
  arbitrary := do pure (← Gen.arbitrary, ← Gen.arbitrary)

#sampleQC (Gen.arbitrary : G Nat) using 42
-- ==> [0, 0, 1, 3, 2, 4, 0, 1, 0, 6, 0]

#eval sample (Gen.arbitrary : G (List Bool)) (mkStdGen 42) 4
-- ==> [[], [false], [], [true, false]]

/-!
이 예들에는 타입 표기가 필요하다. `Gen.arbitrary`만으로는 어떤 타입의 값을 생성할지 알 수 없다.

### 술어를 만족하는 데이터의 생성기

`GenSized`와 `Gen`이 타입 `α`의 생성기를 위한 것이라면, 술어 `p : α → Prop`를 만족하는 값의 생성기를 위한 타입클래스도
있다. 조건을 만족하는 값이 하나라도 존재한다는 보장이 없으므로 이 생성기들은 `Option`을 돌려준다. 앞에서처럼 크기를 받는
인스턴스가 있으면 크기를 받지 않는 인스턴스는 자동으로 얻는다.
-/

class GenSizedSuchThat (α : Type) (p : α → Prop) where
  arbitrarySizeST : Nat → G (Option α)
class GenSuchThat (α : Type) (p : α → Prop) where
  arbitraryST : G (Option α)
instance [GenSizedSuchThat α p] : GenSuchThat α p :=
  ⟨sized (GenSizedSuchThat.arbitrarySizeST (p := p))⟩

/-!
예를 들어 어떤 언어의 타입 관계 `Typing ctx e t`가 있으면, 타입이 `t`인 식을 만드는
`GenSizedSuchThat Exp (fun e => Typing ctx e t)` 인스턴스를 작성할 수 있다.

이런 생성기는 함수 `genST`로 실행한다. `genST (fun e => Typing ctx e t)`처럼 술어만 넘기면 인스턴스는 추론된다.
-/

def genST (p : α → Prop) [GenSuchThat α p] : G (Option α) :=
  GenSuchThat.arbitraryST (p := p)

/-!
이 타입클래스들은 생성한 값이 정말로 `p`를 만족할 것을 요구하지 않는다. 인스턴스는 생성기일 뿐이고 잘못 작성해도 막을
장치가 없다. 이를 막는 한 가지 방법은 부분타입 `{x // p x}`의 원소를 생성하는 것이다. 이런 원소에는 `p x`의 증명이 함께
들어 있으므로, 타입 검사를 통과했다는 사실만으로 생성기가 모든 크기와 시드에서 옳다. `genSuchThatFromSubtype`은 그런
생성기로 인스턴스를 만든다.
-/

def genSuchThatFromSubtype (p : α → Prop) (generator : Nat → G {x // p x}) :
    GenSizedSuchThat α p where
  arbitrarySizeST n := (fun (x : {v // p v}) => some x.val) <$> generator n

/-!
예를 들어 다음 짝수 생성기에는 `2 * k`가 짝수라는 증명이 들어 있다.
-/

section
local instance : GenSizedSuchThat Nat (fun k => k % 2 = 0) :=
  genSuchThatFromSubtype _ fun n => (fun k => ⟨2 * k, by omega⟩) <$> choose 0 n

#sampleQC genST (fun k => k % 2 = 0) using 42
-- ==> [some 0, some 0, some 0, some 6, some 0, some 2, some 2, some 4, some 4, some 14, some 16]
end

/-!
## 축소

### `Shrink` 타입클래스

`Shrink`의 인스턴스는 값 하나를 더 단순한 후보들의 리스트로 바꾸는 연산을 제공한다. 테스트가 실패하면 라이브러리는 이
후보들을 차례로 시험한다. 그중 하나도 실패하면 그 값이 새 반례가 되고 거기서부터 탐색을 다시 시작한다. 실패하는 후보가
없으면 탐색을 멈춘다.
-/

class Shrink (α : Type) where
  shrink : α → List α

/-!
다음은 기본 타입의 축소기다. 리스트는 원소 하나를 빼거나 원소 하나를 축소해서 줄이고, 순서쌍은 두 성분 중 하나를
축소한다.
-/

instance : Shrink Bool := ⟨fun b => if b then [false] else []⟩
instance : Shrink Nat := ⟨fun n => if n = 0 then [] else [0, n / 2]⟩
instance [Shrink α] : Shrink (Option α) where
  shrink
    | none => []
    | some a => none :: (Shrink.shrink a).map some

instance : Shrink Int := ⟨fun n => if n = 0 then [] else [0, n.tdiv 2]⟩

def shrinkList (s : α → List α) : List α → List (List α)
  | [] => []
  | x :: xs => [xs] ++ (s x).map (fun y => y :: xs) ++ (shrinkList s xs).map (x :: ·)

instance [Shrink α] : Shrink (List α) := ⟨shrinkList Shrink.shrink⟩
instance [Shrink α] [Shrink β] : Shrink (α × β) where
  shrink p := (Shrink.shrink p.1).map (fun x => (x, p.2)) ++
              (Shrink.shrink p.2).map (fun y => (p.1, y))

#eval Shrink.shrink 10
-- ==> [0, 5]

#eval Shrink.shrink [4, 1]
-- ==> [[1], [0, 1], [2, 1], [4], [4, 0], [4, 0]]

/-!
좋은 축소기는 정해진 기준에서 입력보다 작은 후보만 돌려준다. 그러지 않으면 탐색이 제자리를 맴돌 수 있다. `Int`
인스턴스가 0 쪽으로 자르는 `Int.tdiv`로 나누는 이유도 여기에 있다. 연산자 `/`는 내림하므로 `-1 / 2`가 `-1`이 되고, `-1`의
후보에 `-1` 자신이 들어간다. `tdiv`를 쓰면 모든 후보의 절댓값이 입력보다 작다.
-/

#eval ((-1 : Int) / 2, (-1 : Int).tdiv 2)
-- ==> (-1, 0)

#eval Shrink.shrink (-10 : Int)
-- ==> [0, -5]

theorem shrinkInt_decreases (n : Int) : ∀ m ∈ Shrink.shrink n, m.natAbs < n.natAbs := by
  intro m hm
  by_cases h : n = 0
  · simp [Shrink.shrink, h] at hm
  · simp [Shrink.shrink, h] at hm
    rcases hm with rfl | rfl
    · omega
    · rw [Int.natAbs_tdiv]
      exact Nat.div_lt_self (by omega) (by decide)

/-!
### `Arbitrary` 타입클래스

`Arbitrary`는 생성과 축소를 하나의 타입클래스로 묶는다.
-/

class Arbitrary (α : Type) extends Gen α, Shrink α

/-!
생성과 축소에 관한 타입클래스의 관계는 다음과 같다.

```
        GenSized
           |
           |
          Gen   Shrink
            \    /
             \  /
           Arbitrary
```

`Arbitrary` 인스턴스가 있으면 `Gen`과 `Shrink` 인스턴스를 모두 얻는다. 반대로 `arbitraryOfGenShrink`는 두 인스턴스로
`Arbitrary`를 만든다. 이것은 인스턴스가 아니라 평범한 정의이므로 Lean이 스스로 적용하지는 않는다. 실제로는 별 문제가
되지 않는다. 라이브러리의 나머지 부분은 `Arbitrary`가 아니라 `Gen`과 `Shrink`를 따로 요구하기 때문이다.
-/

def arbitraryOfGenShrink [g : Gen α] [s : Shrink α] : Arbitrary α :=
  { toGen := g, toShrink := s }

/-!
## 검사기

### 기본 정의

테스트를 한 번 실행한 결과는 셋 중 하나다. 통과하거나, 실패하거나, 입력이 검사 대상이 아니어서 폐기된다. `Result`에는
결과와 함께 보고에 필요한 정보를 기록한다. 출력할 인자, 통계를 내려고 모은 레이블, 실패의 태그, 실패를 예상했는지
여부다.
-/

inductive Outcome where
  | pass | fail | discard
  deriving DecidableEq, Repr

structure Result where
  outcome : Outcome
  arguments : List String := []
  labels : List String := []
  failureTag : Option String := none
  expectsFailure : Bool := false
  deriving Repr

/-!
`Checker`는 바로 실행할 수 있는 테스트의 타입이다. 검사기는 결과를 만드는 생성기다. 크기와 시드가 주어지면 입력을
생성하고 성질을 계산한 뒤 어떻게 되었는지 보고한다. 여기에 테스트 실행 설정 하나, 곧 축소 단계의 상한이 더 필요하다.
`ReaderT Nat G Result`는 이 수를 받아 `G Result`를 돌려주는 함수의 타입이다. 이 타입도 모나드이고 `do` 블록 안에서 생성기를
그대로 쓸 수 있으므로, 대부분의 검사기에는 이 수가 드러나지 않는다.
-/

abbrev Checker := ReaderT Nat G Result

/-!
`Checkable` 클래스는 어떤 타입의 값을 검사기로 바꿀 수 있음을 나타낸다. 불리언은 그 값에 따라 항상 통과하거나 항상
실패한다. 검사기는 이미 검사기다. unit 값은 언제나 폐기된다. 즉, 검사할 내용이 없는 테스트를 나타낸다.
-/

class Checkable (α : Type) where
  checker : α → Checker

instance : Checkable Bool :=
  ⟨fun b => pure { outcome := if b then .pass else .fail }⟩
instance : Checkable Checker := ⟨id⟩
instance : Checkable Unit := ⟨fun _ => pure { outcome := .discard }⟩

/-!
`forAll`은 출력할 수 있는 값의 생성기를 받아 검사기를 만든다. 값을 하나 생성해 성질을 적용하고, 그 값을 출력한 문자열을
결과의 인자 목록에 더한다.
-/

def forAll [Repr α] [Checkable β] (g : G α) (property : α → β) : Checker := do
  let x ← g
  let r ← Checkable.checker (property x)
  return { r with arguments := reprStr x :: r.arguments }

/-!
`forAllProof`는 `forAll`의 변형으로, 생성된 값이 해당 생성기가 낼 수 있는 결과 집합에 속한다는 증거도 성질에 넘긴다.
범위가 제한된 정수처럼 의존 타입을 가진 값을 만들 때 이 증거가 유용하다.
-/

def forAllProof [Repr α] [Checkable β] (g : G α)
    (property : (x : α) → semGen g x → β) : Checker := fun maxShrinks => ⟨fun size seed =>
  let (a, b) := RandomGen.split seed
  let x := g.run size a
  let r := ((Checkable.checker (property x ⟨size, a, rfl⟩)).run maxShrinks).run size b
  { r with arguments := reprStr x :: r.arguments }⟩

/-!
`forAllShrink`는 축소기도 받아서 테스트가 실패하면 생성된 값을 더 단순하게 만든다. 축소 단계의 상한인 `maxShrinks`를
실제로 쓰는 검사기가 이것이다. 후보는 모두 원래 값과 같은 크기와 시드로 시험한다. 후보가 실패하더라도 실패의 태그가 원래와 같아야
받아들인다. 태그는 아래 검사기 조합기에서 설명한다.
-/

def forAllShrink [Repr α] [Checkable β] (g : G α) (shrink : α → List α)
    (property : α → β) : Checker := fun maxShrinks => ⟨fun size seed =>
  let (genSeed, testSeed) := RandomGen.split seed
  let x := g.run size genSeed
  let run (a : α) := ((Checkable.checker (property a)).run maxShrinks).run size testSeed
  let first := run x
  let rec minimize : Nat → α → Result → Result
    | 0, bad, r => { r with arguments := reprStr bad :: r.arguments }
    | n+1, bad, r =>
      let smaller := (shrink bad).findSome? fun a =>
        let next := run a
        if next.outcome = .fail ∧ next.failureTag = r.failureTag then some (a,next) else none
      match smaller with
      | some (a,next) => minimize n a next
      | none => { r with arguments := reprStr bad :: r.arguments }
  if first.outcome = .fail then minimize maxShrinks x first else first⟩

/-!
어떤 타입에 `Repr`, `Gen`, `Shrink` 인스턴스가 있으면 그 타입에서 검사할 수 있는 타입으로 가는 함수도 검사할 수 있다.
그래서 성질 `p : Nat → Bool`을 검사할 때 `forAllShrink Gen.arbitrary Shrink.shrink p`라고 쓰지 않고 `p`를 바로 쓸 수
있다. 인자가 여러 개인 함수는 인자를 하나씩 처리한다.
-/

instance [Repr α] [Gen α] [Shrink α] [Checkable β] : Checkable (α → β) :=
  ⟨fun property => forAllShrink Gen.arbitrary Shrink.shrink property⟩

/-!
더 일반적인 함수 두 종류는 보조 함수에 명시적으로 넘겨야 한다. `checkDependent`는 결과 타입이 인자에 따라 달라지는 함수를
검사한다. 인자를 생성하지만 축소하지는 않는다. `checkPolymorphic`은 다형 함수의 타입 매개변수에 `Nat`를 대입해 검사한다.
-/

def checkDependent [Gen α] [Repr α] {β : α → Type} [∀ a, Checkable (β a)]
    (f : ∀ a, β a) : Checker := do
  let x ← (Gen.arbitrary : G α)
  let r ← Checkable.checker (f x)
  return { r with arguments := reprStr x :: r.arguments }

def checkPolymorphic {p : Type → Type} [Checkable (p Nat)] (f : ∀ α, p α) : Checker :=
  Checkable.checker (f Nat)

/-!
### 검사기 조합기

`whenFail str p`는 성질 `p`가 실패하면 보고에 문자열 `str`을 더한다.
-/

def whenFail [Checkable α] (str : String) (value : α) : Checker := do
  let r ← Checkable.checker value
  if r.outcome = .fail then return { r with arguments := str :: r.arguments }
  return r

/-!
`expectFailure`는 성질이 실패할 것으로 예상한다고 기록한다. 그러면 반례가 나와야 전체 검사가 성공하고, 모든 테스트가
통과하면 오히려 실패한다.
-/

def expectFailure [Checkable α] (property : α) : Checker := do
  let r ← Checkable.checker property
  return { r with expectsFailure := true }

/-!
`collect`는 테스트에 레이블을 붙인다. 실행 함수가 레이블마다 나온 횟수를 세므로 생성된 입력의 분포에 관한 통계를 얻을 수
있다.
-/

def collect [Repr α] [Checkable β] (label : α) (property : β) : Checker := do
  let r ← Checkable.checker property
  return { r with labels := reprStr label :: r.labels }

/-!
`tag`는 실패의 이유에 이름을 붙인다. 축소할 때 후보가 같은 태그로 실패해야만 인정하므로, 축소하는 동안 어떤 실패가 상관없는
다른 실패로 바뀌지 않는다. 태그 자체는 출력하지 않는다.
-/

def tag [Checkable α] (name : String) (property : α) : Checker := do
  let r ← Checkable.checker property
  return { r with failureTag := some name }

/-!
`conjoin`과 `disjoin`은 검사기 리스트의 논리곱과 논리합을 만든다. 논리곱은 하나라도 실패하면 실패하고, 실패가 없으면
하나라도 폐기될 때 폐기되며, 그 밖에는 통과한다. 논리합은 하나라도 통과하면 통과하고, 통과가 없으면 하나라도 폐기될 때
폐기되며, 그 밖에는 실패한다.
-/

def conjoin : List Checker → Checker
  | [] => pure { outcome := .pass }
  | c :: cs => do
    let r ← c
    if r.outcome = .fail then return r
    let tail ← conjoin cs
    if tail.outcome = .pass then return { r with labels := r.labels ++ tail.labels }
    return tail

def disjoin : List Checker → Checker
  | [] => pure { outcome := .fail }
  | c :: cs => do
    let r ← c
    if r.outcome = .pass then return r
    let tail ← disjoin cs
    if tail.outcome = .fail then return r
    return tail

/-!
`implication cond p`는 조건부 성질의 검사기다. 조건이 거짓이 되는 입력은 폐기한다. 두 번째 인자는 `Checker`여야 하므로
불리언을 쓰려면 `Checkable.checker`로 감싼다.
-/

def implication (condition : Bool) (property : Checker) : Checker :=
  if condition then property else pure { outcome := .discard }

/-!
## 판정 가능성

이 라이브러리에는 `Prop`의 `Checkable` 인스턴스가 없다. 명제는 실행할 수 있는 것이 아니어서, 성립하는지 판정하는 절차가
따로 필요하다. Lean에서는 표준 타입클래스 `Decidable`이 이 역할을 한다. `p`에 `Decidable` 인스턴스가 있으면 `decide p`는
`p`가 참인지 알려 주는 `Bool` 값이다. `if p then a else b`로 분기할 수도 있고, `checkDecidable p`로 검사기를 만들 수도
있다.
-/

def checkDecidable (p : Prop) [Decidable p] : Checker := Checkable.checker (decide p)

/-!
판정 가능한 명제들의 부정, 논리곱, 논리합, 함의에 대해서는 Lean이 `Decidable` 인스턴스를 찾아낸다. 수의 `<`와 `∣`, 리스트의
`∈` 같은 기본 술어의 인스턴스도 많다.
-/

#eval decide (3 ∣ 12 ∧ ¬ 3 = 4)
-- ==> true

/-!
동등성 판정은 테스트에서 자주 필요하다. `DecidableEq α`는 타입 `α`의 모든 `x`와 `y`에 대해 `x = y`를 판정할 수 있다는
뜻이다. 표준 라이브러리에는 수, 불리언, 문자, 문자열, 옵션, 순서쌍, 리스트의 인스턴스가 있다. 직접 정의한 귀납 타입에는
대개 정의 뒤에 `deriving DecidableEq`를 적으면 된다.
-/

#eval if [1, 2] = [1, 2] ∧ some "a" ≠ none then "equal" else "different"
-- ==> "equal"

/-!
## 테스트 실행하기

### 설정과 보고

구조체 `Args`에는 테스트 실행에 관한 설정이 들어 있다.

  - `replay`: 실행 함수에 준 시드와 시작 크기 대신 쓸 값. 기본값은 `none`이다.
  - `maxSuccess`: 성공한 테스트가 이만큼 쌓이면 실행을 멈춘다. 기본값은 10000이다.
  - `maxDiscard`: 허용할 폐기 횟수의 상한. 기본값은 20000이다.
  - `maxShrinks`: 축소 단계의 상한. 기본값은 1000이다.
  - `maxSize`: 생성할 값의 최대 크기. 기본값은 7이다.
  - `chatty`: 보고에 통계를 넣을지 여부. 기본값은 `true`다.
-/

structure Args where
  replay : Option (RandomSeed × Nat) := none
  maxSuccess : Nat := 10000
  maxDiscard : Nat := 20000
  maxShrinks : Nat := 1000
  maxSize : Nat := 7
  chatty : Bool := true

/-!
설정을 바꿀 때는 `{ maxSuccess := 100 }`처럼 기본값과 다른 필드만 적는다.

실행은 세 가지 중 하나로 끝난다. `passed`는 테스트가 충분히 성공했다는 뜻이고, `failed`는 반례를 찾았다는 뜻이며,
`gaveUp`은 폐기된 테스트가 너무 많다는 뜻이다. 수는 차례로 성공한 테스트와 폐기한 테스트의 개수이고, `failed`에는 출력된
반례도 들어 있다. `Report`는 여기에 `collect`로 모은 통계를 더한다.
-/

inductive RunResult where
  | passed (successes discards : Nat)
  | failed (successes discards : Nat) (counterexample : List String)
  | gaveUp (successes discards : Nat)
  deriving Repr

structure Report where
  result : RunResult
  counts : List (String × Nat)
  deriving Repr

/-!
`runReport args seed checker`는 매번 새 시드로 검사기를 반복해서 실행한다. 크기는 `0`에서 시작해 테스트마다 1씩 늘고,
`maxSize`에 이르면 처음으로 돌아간다. `runChecks`는 통계 없이 결과만 돌려준다.
-/

def runReport (args : Args) (seed : RandomSeed) (checker : Checker) : Report :=
  let (initialSeed, startSize) := args.replay.getD (seed, 0)
  let test := checker.run args.maxShrinks
  let increment (counts : List (String × Nat)) (label : String) :=
    let count := (counts.lookup label).getD 0
    (label, count+1) :: counts.filter (fun p => p.1 != label)
  let rec loop : Nat → RandomSeed → Nat → Nat → Bool → List (String × Nat) → Report
    | 0, _, ok, discarded, _, counts => ⟨.gaveUp ok discarded, counts⟩
    | fuel+1, s, ok, discarded, expected, counts =>
      if ok ≥ args.maxSuccess then
        let result := if expected then RunResult.failed ok discarded ["expected a counterexample"]
                      else .passed ok discarded
        ⟨result, counts⟩
      else if discarded > args.maxDiscard then ⟨.gaveUp ok discarded, counts⟩
      else
        let (current, next) := RandomGen.split s
        let size := (startSize + ok + discarded) % (args.maxSize + 1)
        let r := test.run size current
        let labels := if args.chatty then r.labels else []
        let counts' := labels.foldl (fun acc label =>
          increment acc (if r.outcome = .discard then "(Discarded) " ++ label else label)) counts
        match r.outcome with
        | .pass => loop fuel next (ok+1) discarded r.expectsFailure counts'
        | .discard => loop fuel next ok (discarded+1) expected counts'
        | .fail =>
          let result := if r.expectsFailure then RunResult.passed ok discarded
                        else .failed ok discarded r.arguments
          ⟨result, counts'⟩
  loop (args.maxSuccess + args.maxDiscard + 1) initialSeed 0 0 false []

def runChecks (args : Args) (seed : RandomSeed) (checker : Checker) : RunResult :=
  (runReport args seed checker).result

/-!
### 명령

테스트를 실행하는 기본 명령 `#checkQC p using n`은 기본 설정과 시드 `mkStdGen n`으로 테스트를 실행하고 보고를 출력한다.
`p`의 타입에는 `Checkable` 인스턴스가 있어야 한다.
-/

macro "#checkQC " property:term " using " seed:term : command =>
  `(#eval runReport {} (mkStdGen $seed) (Checkable.checker $property))

#checkQC (fun xs : List Nat => xs.reverse == xs) using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed 7 0 ["[0, 1]"], counts := [] }

/-!
반례를 찾기 전에 테스트 일곱 개가 성공했고 폐기된 테스트는 없다. 출력된 반례는 축소를 거친 것이다. 축소기를 쓰지 않으면 같은
성질에서 더 긴 반례가 나온다.
-/

#checkQC forAll (listOf (choose 0 9)) (fun xs => xs.reverse == xs) using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed 3 0 ["[7, 7, 9]"], counts := [] }

/-!
다른 설정을 쓰려면 `#eval`로 `runReport`를 호출한다. 이 함수는 `Checker`를 받으므로 다른 타입의 성질은
`Checkable.checker`로 바꿔 넘겨야 한다. 다음 테스트는 짝수만 살펴보고 홀수는 폐기한다.
-/

#eval runReport { maxSuccess := 100 } (mkStdGen 42) <| Checkable.checker fun n : Nat =>
  implication (n % 2 == 0) (Checkable.checker (n / 2 * 2 == n))
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 100 59, counts := [] }

/-!
다음은 `collect`로 입력이 3으로 나눈 나머지에 따라 어떻게 분포하는지 살펴본 예다.
-/

#eval runReport { maxSuccess := 100 } (mkStdGen 42) <|
  forAll (choose 0 9) fun n => collect (n % 3) (decide (n < 10))
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 100 0,
--       counts := [("0", 41), ("2", 44), ("1", 15)] }

/-!
`chatty := false`로 두면 같은 테스트를 실행해도 결과만 보고한다.
-/

#eval runReport { maxSuccess := 100, chatty := false } (mkStdGen 42) <|
  forAll (choose 0 9) fun n => collect (n % 3) (decide (n < 10))
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 100 0, counts := [] }

/-!
`maxShrinks`는 반례를 얼마나 단순하게 만들지 정한다. `0`이면 생성된 값이 그대로 보인다. `1`이면 한 단계만 축소하고,
기본값이면 탐색을 끝까지 마치기에 충분하다.
-/

#eval [0, 1, 1000].map fun limit =>
  (runReport { maxShrinks := limit } (mkStdGen 42) <|
    forAllShrink (choose 50 100) Shrink.shrink fun n => decide (n < 5)).result
-- ==> [SoftwareFoundation.QC.QuickChickInterface.RunResult.failed 0 0 ["90"],
--  SoftwareFoundation.QC.QuickChickInterface.RunResult.failed 0 0 ["45"],
--  SoftwareFoundation.QC.QuickChickInterface.RunResult.failed 0 0 ["5"]]

/-!
레이블이 붙은 테스트가 폐기되면 레이블 앞에 `(Discarded)`를 붙여 따로 센다.

실패할 것으로 예상한 성질은 반례가 나오는 즉시 통과한다.
-/

#checkQC expectFailure (fun n : Nat => n == 0) using 42
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 3 0, counts := [] }

/-!
성질을 그 자리에서 익명 함수로 쓰면, Lean이 `Checkable` 인스턴스를 찾기 전에 결과 타입을 알 수 있어야 한다. 알 수 없다면
`def`로 성질에 이름과 타입을 붙이거나 본문에 타입을 표기한다.

## 인스턴스 자동 유도

단순한 자료형의 생성기와 축소기는 기계적으로 작성할 수 있으므로 라이브러리에 맡길 수 있다. `deriveQC T` 명령은 귀납 타입
`T`의 생성자를 살펴보고 현재 이름 공간에 다음을 정의한다.

  - 생성기 `TQCGenerate`. 크기가 `0`이면 재귀 필드가 없는 생성자 가운데서 고르고, 더 크면 모든 생성자 가운데서 고른다.
    재귀 필드에는 1 작은 크기를 준다.
  - 축소기 `TQCShrink`. 먼저 재귀 필드 자체를 후보로 삼고, 이어서 각 필드를 차례로 축소한다.
  - 이 둘을 쓰는 `GenSized`와 `Shrink` 인스턴스.

타입에 타입 매개변수는 있어도 되지만 인덱스가 있거나 상호 귀납에 속하면 안 되고, 재귀 필드가 없는 생성자가 하나 이상
있어야 한다. 필드의 타입이 선언하는 타입 자체일 때만 재귀 필드로 본다. `List T`를 비롯해 다른 타입의 필드는 그 타입의
`Gen`과 `Shrink` 인스턴스로 처리한다. 유도된 인스턴스는 우선순위가 낮아 직접 작성한 인스턴스가 먼저 쓰인다. 출력기는
만들지 않으므로 `deriving Repr`를 쓴다.
-/

namespace Derivation
open Lean Elab Command

private structure Shape where
  ctor : String
  recursive : List Bool

private def domains : Expr → List Expr
  | .forallE _ type body _ => type :: domains body
  | _ => []

private def emit (source : String) : CommandElabM Unit := do
  match Parser.runParserCategory (← getEnv) `command source with
  | .error msg => throwError "could not parse the generated declaration: {msg}"
  | .ok declaration => elabCommand declaration

private def api := "_root_.SoftwareFoundation.QC.QuickChickInterface."

private def genCase (aux : String) (shape : Shape) : String :=
  let draws := shape.recursive.map fun recursive =>
    if recursive then "(← " ++ aux ++ " n)" else "(← " ++ api ++ "Gen.arbitrary)"
  "(do pure (" ++ String.intercalate " " (shape.ctor :: draws) ++ "))"

private def shrinkCase (aux : String) (shape : Shape) : String :=
  let fields := (List.range shape.recursive.length).map fun n => "f" ++ toString n
  let direct := (fields.zip shape.recursive).filterMap fun (f,r) => if r then some f else none
  let branches := (fields.zip shape.recursive).zipIdx.map fun ((f,r),i) =>
    let rebuilt := fields.zipIdx.map fun (arg,j) => if i = j then "smaller" else arg
    let shrink := if r then aux else api ++ "Shrink.shrink"
    "(" ++ shrink ++ " " ++ f ++ ").map (fun smaller => " ++
      String.intercalate " " (shape.ctor :: rebuilt) ++ ")"
  "| " ++ String.intercalate " " (shape.ctor :: fields) ++ " => " ++
    String.intercalate " ++ " (("[" ++ String.intercalate ", " direct ++ "]") :: branches)

elab "deriveQC " typeName:ident : command => do
  let name ← liftCoreM (realizeGlobalConstNoOverloadWithInfo typeName)
  let info ← getConstInfoInduct name
  unless info.numIndices = 0 && info.all.length = 1 do
    throwError "deriveQC requires a non-indexed inductive type outside a mutual group"
  unless (domains info.type).all Expr.isSort do
    throwError "deriveQC expects type parameters"
  let mut shapes : List Shape := []
  for ctor in info.ctors do
    let c ← getConstInfoCtor ctor
    let fields := (domains c.type).drop c.numParams
    let recursive := fields.map fun type => type.getAppFn.constName? == some name
    shapes := shapes ++ [⟨"_root_." ++ ctor.toString, recursive⟩]
  let namespaceName := "_root_." ++ name.toString
  let gen := name.getString! ++ "QCGenerate"
  let shrink := name.getString! ++ "QCShrink"
  let params := (List.range info.numParams).map fun i => "T" ++ toString i
  let target := "(" ++ String.intercalate " " (namespaceName :: params) ++ ")"
  let binders (cls : String) := String.intercalate " " (params.map fun p =>
    "{" ++ p ++ " : Type} [" ++ api ++ cls ++ " " ++ p ++ "]")
  let choices := shapes.map (genCase gen)
  let bases := (shapes.filter fun s => !s.recursive.contains true).map (genCase gen)
  let base :: _ := bases | throwError "deriveQC needs a constructor without recursive fields"
  let choose (gs : List String) := api ++ "oneOf " ++ base ++ " [" ++ String.intercalate ", " gs ++ "]"
  emit ("def " ++ gen ++ " " ++ binders "Gen" ++ " : Nat → " ++ api ++ "G " ++ target ++
    "\n| 0 => " ++ choose bases ++ "\n| n+1 => " ++ choose choices)
  emit ("def " ++ shrink ++ " " ++ binders "Shrink" ++ " : " ++ target ++ " → List " ++ target ++
    "\n" ++ String.intercalate "\n" (shapes.map (shrinkCase shrink)))
  emit ("instance (priority := low) " ++ binders "Gen" ++ " : " ++ api ++ "GenSized " ++ target ++ " := ⟨" ++ gen ++ "⟩")
  emit ("instance (priority := low) " ++ binders "Shrink" ++ " : " ++ api ++ "Shrink " ++ target ++ " := ⟨" ++ shrink ++ "⟩")

end Derivation

/-!
이진 트리에 적용해 보자.
-/

namespace DerivationExample

inductive Tree (α : Type) where
  | leaf
  | node (l : Tree α) (x : α) (r : Tree α)
  deriving Repr

deriveQC Tree

#check @TreeQCGenerate
-- ==> @TreeQCGenerate : {T0 : Type} → [Gen T0] → Nat → G (Tree T0)

example : Shrink.shrink (Tree.node .leaf 4 .leaf) =
    [.leaf, .leaf, .node .leaf 0 .leaf, .node .leaf 2 .leaf] := rfl

end DerivationExample

/-!
어떤 언어의 타입이 올바른 식처럼 귀납적으로 정의한 관계를 만족하는 데이터에는 이런 명령이 없다. 이때는
`GenSizedSuchThat` 인스턴스를 직접 작성하며, 방법은 `TImp` 장에서 다룬다. 이런 생성기를 정확성 증명과 함께 자동으로
유도하는 일도 원리상 가능하고, 원래의 QuickChick에서는 이미 구현되었다. 자세한 내용은 다음 자료를 참고한다.

  - 폭넓은 귀납적 관계에서 생성기를 유도하는 방법을 다룬 논문,
    https://lemonidas.github.io/pdf/GeneratingGoodGenerators.pdf
  - Leonidas Lampropoulos의 박사 학위 논문, https://lemonidas.github.io/pdf/Leo-PhD-Thesis.pdf

## 명령줄 프로그램

`QuickChickCLI.lean` 파일에는 `QuickChickTool` 장의 예제를 위한 작은 명령줄 프로그램이 있다. 여러 테스트를 한꺼번에
실행하고, 변이 테스트를 하고, 테스트와 변이를 섹션별로 나눌 수 있다. 무엇을 실행할지는 세 종류의 데이터로 나타내며, 모두 그
장에서 평범한 Lean 코드로 정의한다.

  - 테스트는 이름 붙은 성질의 검사기다.
  - 변이는 `Mutation` 타입의 생성자다. 검사 대상 함수는 `Mutation`을 인자로 받고, 그 값이 `.original`이 아니면 정해진 한
    가지 방식으로 잘못 동작한다.
  - 섹션은 `Section` 타입의 생성자다. 검사할 성질 하나와 그 성질이 잡아내야 할 변이들의 목록을 정한다. 한 변이가 여러
    섹션에 속할 수도 있다.

### 명령줄 옵션

프로그램에는 다음 옵션을 줄 수 있다.

  - `-s <섹션>`: `optimizations`와 `stack` 중 한 섹션만 실행한다. 지정하지 않으면 둘 다 실행한다.
  - `-seed <수>`: 난수 시드를 지정한다. 기본값은 0이다.
  - `-tests <수>`: 성공해야 하는 테스트의 수를 지정한다. 기본값은 10000이다.
  - `-nobase`: 변이를 적용하지 않은 원래 코드의 테스트를 건너뛴다.
  - `-m <수>`: 섹션 안에서 0부터 센 번호가 이 수인 변이만 검사한다.
  - `-tag <이름>`: 이 이름의 변이만 검사한다.
  - `-failfast`: 예상과 다른 결과가 나오는 즉시 멈춘다.
  - `-v`: 실행할 때마다 전체 보고를 출력한다.
  - `-color`: ANSI를 지원하는 터미널에서 색을 사용한다.
  - `--help`: 옵션을 요약해 출력한다. 다른 인자 없이 단독으로 써야 한다.

`-m`이나 `-tag`를 쓰면 원래 코드도 검사하지 않는다.
-/

end SoftwareFoundation.QC.QuickChickInterface
