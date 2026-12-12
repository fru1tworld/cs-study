import Std

namespace VFA.Trie

-- (** * Trie:  Number Representations and Efficient Lookup Tables *)
-- * Trie: 수의 표현과 효율적인 조회 테이블
-- 
-- (* ################################################################# *)
-- (** * LogN Penalties in Functional Programming *)
-- * 함수형 프로그래밍에서 드는 log N의 추가 비용
-- 
-- (** Purely functional algorithms sometimes suffer from an asymptotic
--   slowdown of order logN compared to imperative algorithms.  The
--   reason is that imperative programs can do _indexed array update_
--   in constant time, while functional programs cannot.
-- 순수 함수형 알고리즘은 명령형 알고리즘에 비해 점근적으로 log N배 느려질 때가 있다. 명령형
-- 프로그램에서는 배열의 주어진 인덱스에 상수 시간에 새 값을 쓸 수 있지만 순수 함수형
-- 프로그램에서는 그렇게 할 수 없기 때문이다.
-- 
--   Let's take an example.  Give an algorithm for detecting duplicate
--   values in a sequence of N integers, each in the range 0..2N.
--   As an imperative program, there's a very simple linear-time algorithm:
-- 예를 들어 보자. 0부터 2N 사이의 정수 N개가 주어졌을 때 중복 값을 찾아내는 알고리즘을 작성하라.
-- 명령형 프로그램에서는 다음과 같은 간단한 선형 시간 알고리즘을 쓸 수 있다.
-- 
--   collisions=0;
--   for (i=0; i<2N; i++)
--      a[i]=0;
--   for (j=0; j<N; j++) {
--      i = input[j];
--      if (a[i] != 0)
--        collisions++;
--      a[i]=1;
--   }
--   return collisions;
-- 
--   In a functional program, we must replace [a[i]=1] with the update
--   of a finite map.  If we use the inefficient maps in [Maps.v], each
--   lookup and update will take (worst-case) linear time, and the whole
--   algorithm is quadratic time.  If we use balanced binary search trees
--   [Redblack.v], each lookup and update will take (worst-case) logN time,
--   and the whole algorithm takes NlogN.  Comparing O(NlogN) to O(N),
--   we see that there is a logN asymptotic penalty for using a functional
--   implementation of finite maps.  This penalty arises not only in this
--   "duplicates" algorithm, but in any algorithm that relies on random
--   access in arrays.
-- 함수형 프로그램에서는 [a[i]=1]을 유한 맵의 갱신으로 바꿔야 한다. [Maps.v]의 비효율적인 맵을 쓰면
-- 개별 조회와 갱신이 최악의 경우 선형 시간이므로 전체 알고리즘은 제곱 시간이 걸린다. 균형 이진
-- 탐색 트리 [Redblack.v]를 쓰면 각 조회와 갱신이 최악에도 log N 시간이고 전체는 N log N 시간이
-- 된다. O(N log N)과 O(N)을 비교하면 함수형 유한 맵을 쓰는 데 점근적으로 log N배의 비용이 더 든다.
-- 이 비용은 중복을 찾는 알고리즘뿐 아니라 배열의 임의 접근에 의존하는 알고리즘 전반에서 나타난다.
-- 
--   One way to avoid this problem is to use the imperative (array) features
--   of a not-really-functional language such as ML.  But that's not really
--   a functional program!  In particular, in _Verified Functional Algorithms_
--   we prove program correct by relying on the _tractable proof theory_
--   of purely functional programs; if we use nonfunctional features of ML,
--   then this style of proof will not work.  We'd have to use something like
--   Hoare logic instead (see [Hoare.v] in volume 2 of _Software Foundations_),
--   and that is not _nearly_ as nice.
-- ML처럼 명령형 배열 기능도 갖춘 언어를 쓰면 이 문제를 피할 수 있다. 하지만 그렇게 작성한
-- 프로그램은 순수 함수형이 아니다. _Verified Functional Algorithms_에서는 순수 함수형 프로그램이
-- 증명하기 쉽다는 점을 이용해 정확성을 보이는데, ML의 비함수형 기능을 쓰면 그 방식이 통하지
-- 않는다. 대신 _Software Foundations_ 2권 [Hoare.v]의 호어 논리 같은 도구가 필요해지고 증명도 훨씬
-- 불편해진다.
-- 
--   Another choice is to use a purely functional programming language
--   designed for imperative programming:  Haskell with the IO monad.
--   The IO monad provides a pure-functional interface to efficient random-access
--   arrays.  This might be a reasonable approach, but we will not cover it
--   here.
-- 다른 선택은 순수 함수형 언어에서 명령형 연산을 표현하는 것이다. Haskell의 IO 모나드는 효율적인
-- 임의 접근 배열에 순수 함수형 인터페이스를 제공한다. 충분히 고려할 만한 방법이지만 여기서는
-- 다루지 않는다.
-- 
--   Here, we accept the logN penalty, and focus on making the "constant
--   factors" small: that is, let us at least have efficient functional finite maps.
-- 여기서는 log N의 추가 비용을 받아들이되 상수 인자를 줄이는 데 집중한다. 적어도 효율적인 함수형
-- 유한 맵을 만들자는 것이다.
-- 
--   [Extract] showed one approach: use Ocaml integers.
--   The advantage: constant-time greater-than comparison.
--   The disadvantages: (1) Need to make sure you axiomatize them correctly
--    in Coq, otherwise your proofs are unsound.  (2) Can't easily axiomatize
--    addition, multiplication, subtraction, because Ocaml integers don't
--    behave like the "mathematical" integers upon 31-bit (or 63-bit) overflow.
-- [Extract]에서는 OCaml 정수를 사용하는 방법을 보았다. 장점은 대소 비교가 상수 시간이라는 것이다.
-- 단점도 있다. (1) Coq의 공리화가 잘못되면 증명을 신뢰할 수 없다. (2) 31비트 또는 63비트에서
-- 오버플로가 나면 OCaml 정수의 연산은 수학적 정수와 다르게 동작하므로 덧셈, 곱셈, 뺄셈을
-- 공리화하기가 쉽지 않다.
--    (3) Can _only_ run the programs in Ocaml, not inside Coq.
-- (3) 프로그램은 OCaml에서만 실행할 수 있고 Coq 안에서는 실행할 수 없다.
-- 
--    So let's examine another approach, which is quite standard inside Coq:
--    use a construction in Coq of arbitrary-precision binary numbers,
--    with logN-time addition, subtraction, and comparison. *)
-- 이번에는 Coq에서 흔히 사용하는 다른 방법을 살펴보자. 임의 정밀도 이진수를 Coq 안에 구성하면
-- 덧셈, 뺄셈, 비교를 수의 크기에 대해 log N 시간에 수행할 수 있다.
-- 
-- (* ################################################################# *)
-- (** * A Simple Program That's Waaaaay Too Slow. *)
-- * 단순하지만 너무 느린 프로그램
-- 
-- From Stdlib Require Import Strings.String.  (* for manual grading *)
-- 수동 채점용
-- From Stdlib Require Import ZArith.
-- From Stdlib Require Import PArith.
-- From VFA Require Import Perm.
-- From VFA Require Import Maps.
-- Import FunctionalExtensionality.
-- 
-- Module VerySlow.
-- 
-- Fixpoint loop (input: list nat) (c: nat) (table: total_map bool) : nat :=
--   match input with
--   | nil => c
--   | a::al => if table a
--                   then loop al (c+1) table
--                   else loop al c (t_update table a true)
--  end.
-- 
-- Definition collisions (input: list nat) : nat :=
--        loop input 0 (t_empty false).
-- 
-- Example collisions_pi: collisions [3;1;4;1;5;9;2;6] = 1.
-- Proof. reflexivity. Qed.

namespace VerySlow
def loop : List Nat → Nat → (Nat → Bool) → Nat
  | [], c, _ => c
  | i :: rest, c, table =>
    if table i then loop rest (c+1) table
    else loop rest c (fun j => j == i || table j)
def collisions (input : List Nat) := loop input 0 (fun _ => false)
example : collisions [3,1,4,1,5,9,2,6] = 1 := rfl
end VerySlow

-- 
-- (** This program takes cubic time, O(N^3).   Let's assume that there are
--       few duplicates, or none at all.  There are [N] iterations
--       of [loop], each iteration does a [table] lookup, most iterations do
--       a [t_update] as well, and those operations each do [N] comparisons.
--       The average length of the [table] (the number of elements) averages
--       only N/2, and (if there are few duplicates) the lookup will have to
--       traverse the entire list, so really in each iteration there will be only
--       [N/2] comparisons instead of [N], but in asymptotic analysis we ignore
--       the constant factors.
-- 이 프로그램에는 세제곱 시간 O(N^3)이 걸린다. 중복이 거의 없거나 전혀 없다고 하자. [loop]는 [N]번
-- 반복하며 매번 [table]을 조회하고 대부분의 반복에서 [t_update]도 한다. 각 연산에 필요한 비교
-- 횟수는 [N]에 비례한다. 정확히는 테이블의 평균 원소 수가 N/2이고 중복이 드물면 조회할 때 리스트
-- 끝까지 살펴야 하므로 한 번에 대략 [N/2]번 비교한다. 하지만 점근 분석에서는 이 상수 인자를
-- 무시한다.
-- 
--       So far it seems like this is a quadratic-time algorithm, O(N^2).  But
--       to compare Coq natural numbers for equality takes O(N) time as well: *)
-- 여기까지만 보면 제곱 시간 O(N^2) 알고리즘 같다. 그러나 Coq 자연수 두 개가 같은지 비교하는 일에도
-- O(N) 시간이 걸린다.
-- 
-- Print eqb.
--  (* fix eqb (n m : nat) {struct n} : bool :=
--   match n with
--   | 0 => match m with 0 => true | S _ => false end
--   | S n1 => match m with 0 => false | S m1 => eqb n1 m1 end
--   end *)
-- 
-- (** Remember, [nat] is a unary representation, with a number of [S] constructors
--      proportional to the number being represented! *)
-- [nat]는 단항 표현이다. 수가 커지는 만큼 [S] 생성자의 개수도 늘어난다는 점을 기억하라.
-- 
-- End VerySlow.
-- 
-- (* ################################################################# *)
-- (** * Efficient Positive Numbers
-- * 양의 정수의 효율적인 표현
-- 
--     We can do better; we _must_ do better.  In fact, Coq's integer type,
--      called [Z], is a binary representation (not unary), so that operations
--      such as [plus] and [leq] take time linear in the number of bits, that is,
--      logarithmic in the value of the numbers.  Here we will explore how [Z]
--      is built. *)
-- 더 나은 표현이 필요하다. Coq의 정수 타입 [Z]는 단항이 아니라 이진 표현을 사용한다. 따라서 [plus]와
-- [leq] 같은 연산의 시간은 비트 수에 비례하며, 수의 값에 대해서는 로그 규모다. 이제 [Z]를 어떻게
-- 구성하는지 살펴보자.
-- 
-- Module Integers.
-- 
-- (** We start with positive numbers. *)
-- 먼저 양의 정수부터 시작한다.
-- 
-- Inductive positive : Set :=
--   | xI : positive -> positive
--   | xO : positive -> positive
--   | xH : positive.
-- 
-- (** A positive number is either
-- 양의 정수는 다음 세 형태 중 하나다.
--      -    1, that is, [xH]
-- - 1, 즉 [xH]
--      -    0+2n, that is,  [xO n]
-- - 0+2n, 즉 [xO n]
--      -    1+2n, that is,  [xI n].
--     For example, ten is 0+2(1+2(0+2(1))).
-- - 1+2n, 즉 [xI n]. 예를 들어 10은 0+2(1+2(0+2(1)))이다.
-- *)
-- 
-- Definition ten := xO (xI (xO xH)).
-- 
-- (** To interpret a [positive] number as a [nat], *)
-- [positive] 값을 [nat]로 해석하려면 다음과 같이 한다.
-- 
-- Fixpoint positive2nat (p: positive) : nat :=
--   match p with
--   | xI q => 1 + 2 * positive2nat q
--   | xO q => 0 + 2 * positive2nat q
--   | xH => 1
--  end.
-- 
-- Eval compute in positive2nat ten.  (* = 10 : nat *)
-- 
-- (** We can read the binary representation of a positive number
--     as the _backwards_ sequence of [xO] (meaning 0) and [xI/xH] (1).
--     Thus, ten is 1010 in binary. *)
-- 양의 정수의 이진 표현은 [xO](0)와 [xI/xH](1)가 나타나는 순서를 거꾸로 읽으면 된다. 예를 들어
-- 10은 이진수로 1010이다.
-- 
-- Fixpoint print_in_binary (p: positive) : list nat :=

inductive Positive
  | xH
  | xO (p : Positive)
  | xI (p : Positive)
  deriving DecidableEq, Repr

def positive2nat : Positive → Nat
  | .xH => 1
  | .xO p => 2 * positive2nat p
  | .xI p => 2 * positive2nat p + 1

--   match p with
--   | xI q => print_in_binary q ++ [1]
--   | xO q =>print_in_binary q ++ [0]
--   | xH => [1]
--  end.

def ten : Positive := .xO (.xI (.xO .xH))
def print_in_binary : Positive → List Nat
  | .xH => [1]
  | .xO p => print_in_binary p ++ [0]
  | .xI p => print_in_binary p ++ [1]

-- 
-- Eval compute in print_in_binary ten.  (*  = [1; 0; 1; 0] *)
-- 
-- (** Another way to see the "binary representation" is to make up
--      postfix notation for [xI] and [xO], as follows *)
-- 이진 표현을 더 직접적으로 보려면 다음과 같이 [xI]와 [xO]를 뒤에 붙여 쓰는 표기를 정의할 수도
-- 있다.
-- 
-- Notation "p ~ 1" := (xI p).
-- Notation "p ~ 0" := (xO p).
-- 
-- Print ten. (* = xH~0~1~0 : positive *)
-- 
-- (** Why are we using positive numbers anyway?  Since the zero was
--     invented 2300 years ago by the Babylonians, it's sort of old-fashioned
--     to use number systems that start at 1.
-- 그런데 굳이 양의 정수에서 시작하는 이유가 뭘까? 바빌로니아인이 약 2300년 전에 이미 0을
-- 고안했으니 1부터 시작하는 수 체계는 다소 구식으로 보인다.
-- 
--     The answer is that it's highly inconvenient to have number systems
--     with several different representations of the same number.
--     For one thing, we don't want to worry about  00110=110.
--     Then, when we extend this to the integers, with a "minus sign",
--     we don't have to worry about -0 = +0.    *)
-- 같은 수에 여러 표현을 허용하면 여간 불편한 게 아니다. 예컨대 00110과 110이 같다는 문제를 매번
-- 다루고 싶지는 않다. 또 나중에 음수 부호를 붙여 정수로 확장할 때도 -0과 +0의 동일성을 걱정할
-- 필요가 없게 된다.
-- 
-- (**  To find the successor of a binary number--that is to increment--
--     we work from low-order to high-order, until we hit a zero bit. *)
-- 이진수의 다음 수를 구하려면, 즉 1을 더하려면 하위 비트부터 상위 비트로 올라가며 0인 비트를
-- 찾는다.
-- 
-- Fixpoint succ x :=
--   match x with
--     | p~1 => (succ p)~0
--     | p~0 => p~1
--     | xH => xH~0
--   end.
-- 
-- (** To add binary numbers, we work from low-order to high-order,
-- 이진수의 덧셈도 하위 비트에서 상위 비트로 올라가며

def succ : Positive → Positive
  | .xH => .xO .xH
  | .xO p => .xI p
  | .xI p => .xO (succ p)

--     keeping track of the carry. *)
-- 각 자리에서 올림을 반영한다.
-- 
-- Fixpoint addc (carry: bool) (x y: positive) {struct x} : positive :=
--   match carry, x, y with
--     | false, p~1, q~1 => (addc true p q)~0
--     | false, p~1, q~0 => (addc false p q)~1
--     | false, p~1, xH => (succ p)~0
--     | false, p~0, q~1 => (addc false p q)~1
--     | false, p~0, q~0 => (addc false p q)~0
--     | false, p~0, xH => p~1
--     | false, xH, q~1 => (succ q)~0
--     | false, xH, q~0 => q~1
--     | false, xH, xH => xH~0
--     | true, p~1, q~1 => (addc true p q)~1
--     | true, p~1, q~0 => (addc true p q)~0
--     | true, p~1, xH => (succ p)~1
--     | true, p~0, q~1 => (addc true p q)~0
--     | true, p~0, q~0 => (addc false p q)~1
--     | true, p~0, xH => (succ p)~0
--     | true, xH, q~1 => (succ q)~1
--     | true, xH, q~0 => (succ q)~0
--     | true, xH, xH => xH~1
--   end.
-- 
-- Definition add (x y: positive) : positive := addc false x y.
-- 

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

-- (** In the rest of this chapter, you may use [lia] instead of proving results
--     about arithmetic "by hand".
-- 이 장의 남은 부분에서는 산술 성질을 일일이 증명하는 대신 [lia]를 써도 된다.
-- 
--     Note that conceptually, however, that is a bit of a shortcut: the
--     arithmetic reasoning that [lia] performs rests on the correctness
--     of the standard-library number representations such as [Z] and
--     [positive], and their associated operations such as [add].
--     Therefore, in the Rocq standard library, lemmas like those below
--     are proved first, and only afterward is [lia] be built on top of
--     them.
-- 다만 원리상으로는 지름길을 택하는 셈이다. [lia]의 산술 추론 자체가 [Z]와 [positive] 같은 표준
-- 라이브러리의 수 표현, 그리고 [add] 같은 연산의 정확성에 의존하기 때문이다. 그래서 Rocq 표준
-- 라이브러리에서는 아래와 같은 보조정리를 먼저 증명한 뒤 그 위에 [lia]를 구현한다.
-- 
--     Nonetheless [lia] is allowed here so that you can focus on the algorithms
--     and their correctness, rather than on routine arithmetic manipulation. *)
-- 그래도 여기서는 일상적인 산술식 전개보다 알고리즘과 그 정확성에 집중할 수 있도록 [lia]를
-- 허용한다.
-- 
-- (** **** Exercise: 2 stars, standard (succ_correct) *)
-- **** 연습문제: 별 2개, 표준 (succ_correct)
-- Lemma succ_correct: forall p,
--    positive2nat (succ p) = S (positive2nat p).
-- Proof.
-- (* FILL IN HERE *) Admitted.

theorem succ_correct (p : Positive) : positive2nat (succ p) = positive2nat p + 1 := by
  induction p with
  | xH => rfl
  | xO p ih => simp [positive2nat, succ]
  | xI p ih => simp [positive2nat, succ, ih]; omega

-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (addc_correct) *)
-- **** 연습문제: 별 3개, 표준 (addc_correct)
-- 
-- Lemma addc_correct: forall (c: bool) (p q: positive),
--    positive2nat (addc c p q) =
--         (if c then 1 else 0) + positive2nat p + positive2nat q.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 
-- Theorem add_correct: forall (p q: positive),
--    positive2nat (add p q) = positive2nat p + positive2nat q.
-- Proof.
-- intros.
-- unfold add.
-- apply addc_correct.
-- Qed.

theorem addc_correct (c : Bool) (p q : Positive) :
    positive2nat (addc c p q) = positive2nat p + positive2nat q + (if c then 1 else 0) := by sorry
theorem add_correct (p q : Positive) :
    positive2nat (add p q) = positive2nat p + positive2nat q := by
  simpa [add] using addc_correct false p q

-- (** [] *)
-- 
-- (** Claim:  the [add] function on positive numbers takes worst-case time
--     proportional to the log base 2 of the result.
-- 주장: 양의 정수에 대한 [add] 함수의 최악 실행 시간은 결과의 밑이 2인 로그에 비례한다.
-- 
--     We can't prove this in Coq, since Coq has no cost model for execution.
--     But we can prove it informally. Notice that [addc] is structurally recursive
--    on [p], that is, the number of recursive calls is at most the height of the
--     [p] structure; that's equal to log base 2 of [p] (rounded up to the nearest
--     integer). The last call may call [succ q], which is structurally recursive on [q],
--     but this [q] argument is what remained of the original [q] after
--     stripping off a number of constructors equal to the height of [p].
-- Coq에는 실행 비용 모델이 없으므로 이 주장을 Coq에서 직접 증명할 수는 없지만 비형식적으로는
-- 설명할 수 있다. [addc]는 [p]의 구조에 따라 재귀하므로 재귀 호출 횟수는 [p] 구조의 높이 이하이고,
-- 이 높이는 [p]의 밑이 2인 로그를 정수로 올림한 값에 해당한다. 마지막 호출에서는 [q]의 구조에 따라
-- 재귀하는 [succ q]를 부를 수 있다. 이때의 [q]는 원래 [q]에서 [p]의 높이만큼 생성자를 벗겨 내고
-- 남은 부분이다.
-- *)
-- 
-- (** To implement comparison algorithms on positives, the recursion
--     (Fixpoint) is easier to implement if we compute not only
--     "less-than / not-less-than", but actually, "less / equal / greater".
--     To express these choices, we use an Inductive data type. *)
-- 양의 정수를 비교할 때는 ‘작다/작지 않다’의 두 경우보다 ‘작다/같다/크다’의 세 경우를 반환하도록
-- 하면 재귀 함수(Fixpoint)를 구현하기 쉽다. 세 결과를 표현할 귀납 자료형을 정의한다.
-- 
-- Inductive comparison : Set :=
--     Eq : comparison | Lt : comparison | Gt : comparison.
-- 
-- (** **** Exercise: 5 stars, standard (compare_correct) *)
-- **** 연습문제: 별 5개, 표준 (compare_correct)
-- Fixpoint compare x y {struct x}:=
--   match x, y with
--     | p~1, q~1 => compare p q
--     | p~1, q~0 => match compare p q with Lt => Lt | _ => Gt end
--     | p~1, xH => Gt
-- 
--   (* DELETE THIS CASE!  Replace it with cases that actually work. *)
-- 이 경우를 삭제하고 실제로 올바르게 동작하는 경우들로 교체하라.
--     | _, _ => Lt
--   end.
-- 
-- Lemma positive2nat_pos:
--  forall p, positive2nat p > 0.
-- Proof.
-- intros.
-- induction p; simpl; lia.
-- Qed.
-- 
-- Theorem compare_correct:
--  forall x y,
--   match compare x y with
--   | Lt => positive2nat x < positive2nat y
--   | Eq => positive2nat x = positive2nat y
--   | Gt => positive2nat x > positive2nat y
--  end.
-- Proof.
-- induction x; destruct y; simpl.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 

def comparePos (p q : Positive) : Ordering := by sorry
theorem positive2nat_pos (p : Positive) : 0 < positive2nat p := by
  induction p <;> simp [positive2nat] <;> omega
theorem compare_correct (p q : Positive) :
    match comparePos p q with
    | .lt => positive2nat p < positive2nat q
    | .eq => positive2nat p = positive2nat q
    | .gt => positive2nat q < positive2nat p := by sorry

-- (** Claim: [compare x y] takes time proportional to the log base 2 of [x].
--      Proof: it's structurally inductive on the height of [x]. *)
-- 주장: [compare x y]의 실행 시간은 [x]의 밑이 2인 로그에 비례한다. [x]의 구조를 따라 내려가므로
-- 재귀 깊이가 [x]의 높이에 의해 제한되기 때문이다.
-- 
-- (* ================================================================= *)
-- (** ** Coq's Integer Type, [Z]
-- ** Coq의 정수 타입 [Z]
-- 
--     Coq's integer type is constructed from positive numbers: *)
-- Coq의 정수 타입은 양의 정수로부터 다음과 같이 구성한다.
-- 
-- Inductive Z : Set :=
--   | Z0 : Z
--   | Zpos : positive -> Z
--   | Zneg : positive -> Z.
-- 
-- (** We can construct efficient (logN time) algorithms for operations
--    on [Z]:  [add], [subtract], [compare], and so on.  These algorithms
--    call upon the efficient algorithms for [positive]s.
-- [positive]에 대한 효율적인 알고리즘을 사용하면 [Z]의 [add], [subtract], [compare] 등도 log N
-- 시간에 실행되도록 구현할 수 있다.
-- 
--    We won't show these here, because in this chapter we now turn
--    to efficient maps over positive numbers. *)
-- 이 장에서는 이제 양의 정수를 키로 쓰는 효율적인 맵을 다룰 것이므로 이 알고리즘들의 구현은
-- 생략한다.
-- 
inductive Z where
  | zero
  | pos (p : Positive)
  | neg (p : Positive)
  deriving Repr, DecidableEq

-- End Integers.  (* Hide away our experiments with [positive] *)
-- 실습용으로 정의한 [positive]를 모듈 안에 감춘다.
-- 
-- (** These types, [positive] and [Z], are part of the Coq standard library.
--    We can access them here, because we imported [PArith] and [ZArith]
--    at the top of the file. *)
-- [positive]와 [Z]는 Coq 표준 라이브러리에 있는 타입이다. 파일 맨 위에서 [PArith]와 [ZArith]를
-- 불러왔으므로 여기서도 사용할 수 있다.
-- 
-- Print positive.  (* from the Coq standard library:
-- Coq 표준 라이브러리에 있는 정의
--   Inductive positive : Set :=
--   |  xI : positive -> positive
--   | xO : positive -> positive
--   | xH : positive *)
-- 
-- Check Pos.compare.  (*   : positive -> positive -> comparison *)
-- Check Pos.add. (* : positive -> positive -> positive *)
-- 
-- Check Z.add. (* : Z -> Z -> Z *)
-- 
-- (* ================================================================= *)
-- (** ** From [N*N*N] to [N*N*logN] *)
-- ** [N*N*N]에서 [N*N*logN]으로
-- 
-- (** This program runs in [(N^2)*(log N)] time.  The [loop] does [N]
--     iterations; the table lookup does [O(N)] comparisons, and each
--     comparison takes [O(log N)] time. *)
-- 이 프로그램의 실행 시간은 [(N^2)*(log N)]이다. [loop]가 [N]번 반복되고, 테이블 조회에 [O(N)]번의
-- 비교가 필요하며, 비교 한 번에 [O(log N)] 시간이 걸린다.
-- 
-- Module RatherSlow.
-- 
-- Definition total_mapz (A: Type) := Z -> A.
-- 
-- Definition empty {A:Type} (default: A) : total_mapz A := fun _ => default.
-- Definition update {A:Type} (m : total_mapz A)
--                     (x : Z) (v : A) :=
--   fun x' => if Z.eqb x x' then v else m x'.
-- 
-- Fixpoint loop (input: list Z) (c: Z) (table: total_mapz bool) : Z :=
--   match input with
--   | nil => c
--   | a::al => if table a
--                   then loop al (c+1) table
--                   else loop al c (update table a true)
--  end.
-- 
-- Definition collisions (input: list Z) := loop input 0 (empty false).
-- 
-- Example collisions_pi: collisions [3;1;4;1;5;9;2;6]%Z = 1%Z.
-- Proof. reflexivity. Qed.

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

-- 
-- End RatherSlow.
-- 
-- (* ================================================================= *)
-- (** ** From [N*N*logN] to [N*logN*logN] *)
-- ** [N*N*logN]에서 [N*logN*logN]으로
-- 
-- (** We can use balanced binary search trees (red-black trees), with
--    keys of type [Z].  Then the [loop] does [N] iterations; the table lookup
--    does [O(logN)] comparisons, and each comparison takes [O(log N)] time.
--    Overall, the asymptotic run time is [N*(logN)^2]. *)
-- [Z] 타입의 키를 가진 균형 이진 탐색 트리(레드블랙 트리)를 쓸 수도 있다. [loop]가 [N]번 반복되고
-- 조회마다 [O(logN)]번 비교한다. 한 번의 비교에는 [O(log N)] 시간이 걸리므로 전체 실행 시간은
-- 점근적으로 [N*(logN)^2]이다.
-- 
-- (* ################################################################# *)
-- (** * Tries: Efficient Lookup Tables on Positive Binary Numbers *)
-- * 트라이: 양의 이진수를 키로 쓰는 효율적인 조회 테이블
-- 
-- (** Binary search trees are very nice, because they can implement lookup
--     tables from _any_ totally ordered type to any other type.  But when the
--     type of keys is known specifically to be (small-to-medium size) integers,
--     then we can use a more specialized representation.
-- 이진 탐색 트리의 장점은 전순서가 있는 어떤 키 타입에서든 임의의 값 타입으로 가는 조회 테이블을
-- 구현할 수 있다는 점이다. 하지만 키가 작거나 중간 크기의 정수라는 사실을 미리 안다면 그에 맞는
-- 특화된 표현을 쓸 수 있다.
-- 
--     By analogy, in imperative programming languages (C, Java, ML),
--     when the index of a table is the integers in a certain range,
--     you can use arrays.    When the keys are not integers, you have
--     to use something like hash tables or binary search trees.
-- C, Java, ML 같은 명령형 언어에서도 비슷하다. 테이블의 인덱스가 정해진 범위의 정수라면 배열을 쓸
-- 수 있다. 키가 정수가 아니면 해시 테이블이나 이진 탐색 트리 같은 자료구조가 필요하다.
-- 
--     A _trie_ is a tree in which the edges are labeled with letters from
--     an alphabet, and you look up a word by following edges labeled
--     by successive letters of the word.  In fact, a trie is a special case
--     of a Deterministic Finite Automaton (DFA) that happens to be a
--     tree rather than a more general graph.
-- 트라이는 간선에 알파벳의 문자를 붙인 트리다. 단어를 조회할 때에는 글자를 하나씩 읽으며 그 글자가
-- 붙은 간선을 따라간다. 트라이는 결정적 유한 오토마톤(DFA)의 한 종류로, 상태와 전이로 이루어진
-- 그래프가 트리 모양인 경우다.
-- 
--    A _binary trie_ is a trie in which the alphabet is just {0,1}.  The "word"
--    is a sequence of bits, that is, a binary number.  To look up the "word"
--    10001, use 0 as a signal to "go left", and 1 as a signal to "go right."
-- 이진 트라이는 알파벳이 {0,1}뿐인 트라이다. 여기서 ‘단어’는 비트열, 즉 이진수다. ‘10001’을 조회할
-- 때는 0을 만나면 왼쪽으로, 1을 만나면 오른쪽으로 간다.
-- 
--    The binary numbers we use will be type [positive]:  *)
-- 여기서 사용할 이진수는 [positive] 타입이다.
-- 
-- Print positive.
-- (* Inductive positive : Set :=
--     xI : positive -> positive
--  | xO : positive -> positive
--  | xH : positive *)
-- 
-- Goal   10%positive = xO (xI (xO xH)).
-- Proof. reflexivity. Qed.
-- 
-- (** Given a [positive] number such as ten, we will go left to right in
--    the [xO]/[xI] constructors (which is from the low-order bit to the high-order bit),
--    using [xO] as a signal to go left, [xI] as a signal to go right,
--    and [xH] as a signal to stop. *)
-- 10 같은 [positive] 값을 조회할 때는 겉에 적힌 [xO]/[xI] 생성자부터 차례로 읽는다. 이는 하위
-- 비트에서 상위 비트로 가는 순서다. [xO]면 왼쪽, [xI]면 오른쪽으로 가고 [xH]면 멈춘다.
-- 
-- Inductive trie (A : Type) :=
--     | Leaf : trie A
--     | Node : trie A -> A -> trie A -> trie A.
-- Arguments Leaf {A}.
-- Arguments Node {A} _ _ _.
-- 
-- Definition trie_table (A: Type) : Type := (A * trie A)%type.
-- 
-- Definition empty {A: Type} (default: A) : trie_table A :=
--       (default, Leaf).
-- 
-- Fixpoint look {A: Type} (default: A) (i: positive) (m: trie A): A :=
--     match m with
--     | Leaf => default
--     | Node l x r =>
--         match i with
--         | xH => x
--         | xO i' => look default i' l
--         | xI i' => look default i' r
--         end
--     end.
-- 
-- Definition lookup {A: Type} (i: positive) (t: trie_table A) : A :=
--    look (fst t) i (snd t).
-- 
-- Fixpoint ins {A: Type} default (i: positive) (a: A) (m: trie A): trie A :=
--     match m with
--     | Leaf =>
--         match i with
--         | xH => Node Leaf a Leaf
--         | xO i' => Node (ins default i' a Leaf) default Leaf
--         | xI i' => Node Leaf default (ins default i' a Leaf)
--         end
--     | Node l o r =>
--         match i with
--         | xH => Node l a r
--         | xO i' => Node (ins default i' a l) o r
--         | xI i' => Node l o (ins default i' a r)
--         end
--     end.
-- 
-- Definition insert {A: Type} (i: positive) (a: A) (t: trie_table A)
--                  : trie_table A :=
--   (fst t, ins (fst t) i a (snd t)).
-- 
-- Definition three_ten : trie_table bool :=
--  insert 3 true (insert 10 true (empty false)).
-- 
-- Eval compute in three_ten.

inductive Trie (α : Type) where
  | leaf
  | node (left : Trie α) (value : α) (right : Trie α)
  deriving Repr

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

-- (* = (false,
--         Node (Node Leaf false (Node (Node Leaf true Leaf) false Leaf))
--                  false
--                  (Node Leaf true Leaf))
--      : trie_table bool  *)
-- 
-- Eval compute in
--    map (fun i => lookup i three_ten) [3;1;4;1;5]%positive.
-- (*      = [true; false; false; false; false]  : list bool *)
-- 
-- (* ================================================================= *)
-- (** ** From [N*logN*logN] to [N*logN] *)
-- ** [N*logN*logN]에서 [N*logN]으로
-- 
/-- xO는 왼쪽, xI는 오른쪽 자식으로 내려간다. xH에서 해당 노드 값을 읽는다. -/
def three : Positive := .xI .xH
def three_ten : TrieTable Bool := insert three true (insert ten true (empty false))
example : lookup three three_ten = true := rfl
example : lookup ten three_ten = true := rfl
example : lookup .xH three_ten = false := rfl

-- Module FastEnough.
-- 
-- Fixpoint loop (input: list positive) (c: nat) (table: trie_table bool) : nat :=
--   match input with
--   | nil => c
--   | a::al => if lookup a table
--                   then loop al (1+c) table
--                   else loop al c (insert a true table)
--  end.
-- 
-- Definition collisions (input: list positive) := loop input 0 (empty false).
-- 
-- Example collisions_pi: collisions [3;1;4;1;5;9;2;6]%positive = 1.
-- Proof. reflexivity. Qed.
-- 

def loop : List Positive → Nat → TrieTable Bool → Nat
  | [], count, _ => count
  | i :: input, count, t =>
    if lookup i t then loop input (count+1) t
    else loop input count (insert i true t)
def collisions (input : List Positive) := loop input 0 (empty false)

-- End FastEnough.
-- 
-- (** This program takes [O(N log N)] time:  the loop executes [N]
--     iterations, the [lookup] takes [log N] time, the [insert] takes [log N] time.
--     One might worry about [1+c] computed in the natural numbers (unary
--     representation), but this evaluates in one step to [S c], which
--     takes constant time, no matter how long [c] is.  In "real life", one
--     might be advised to use [Z] instead of [nat] for the [c] variables,
--     in which case, [1+c] takes worst-case [log N], and average-case
--     constant time. *)
-- 이 프로그램은 [O(N log N)] 시간에 실행된다. 루프가 [N]번 반복되고 [lookup]과 [insert]에는 각각
-- [log N] 시간이 걸린다. 단항 자연수로 [1+c]를 계산하는 비용이 걱정될 수 있지만 이 식은 한 단계
-- 만에 [S c]가 되므로 [c]의 길이와 무관하게 상수 시간이다. 실제 프로그램에서는 [c]에 [nat] 대신
-- [Z]를 쓰는 편이 나을 수도 있다. 그러면 [1+c]는 최악에는 [log N] 시간이 걸리지만 평균적으로는
-- 상수 시간이다.
-- 
-- (** **** Exercise: 2 stars, standard (successor_of_Z_constant_time)
-- **** 연습문제: 별 2개, 표준 (successor_of_Z_constant_time)
-- 
--     Explain why the average-case time for successor of a binary
--      integer, with carry, is constant time.  Assume that the input integer
--      is random (uniform distribution from 1 to N), or assume that
--      we are iterating successor starting at 1, so that each number
--      from 1 to N is touched exactly once -- whichever way you like. *)
-- 올림을 고려해도 이진 정수에 1을 더하는 평균 시간이 상수인 이유를 설명하라. 입력 정수를 1부터 N
-- 사이에서 균등하게 뽑는다고 가정해도 되고, 1에서 시작해 매번 1을 더하면서 1부터 N까지 각 수를 한
-- 번씩 거친다고 가정해도 된다.
-- 
-- (* [explain here]
-- *)
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_successor_of_Z_constant_time : option (nat*string) := None.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Proving the Correctness of Trie Tables *)
-- * 트라이 테이블의 정확성 증명
-- 
-- (** Trie tables are just another implementation of the [Maps]
--      abstract data type.  What we have to prove is the same as usual for an ADT:
--      define a representation invariant, define an abstraction relation, prove
--      that the operations respect the invariant and the abstraction relation.
-- 트라이 테이블도 [Maps] 추상 자료형의 한 구현이다. 다른 추상 자료형과 마찬가지로 표현 불변식과
-- 추상화 관계를 정의하고, 각 연산이 이 둘을 지킨다는 것을 증명해야 한다.
-- 
--      We will indeed do that.  But this time we'll take a different approach.
--      Instead of defining a "natural" abstraction relation based on what
--      we see in the data structure, we'll define an abstraction relation
--      that says, "what you get is what you get."    This will work, but it means
--      we've moved the work into directly proving some things about the
--      relation between the [lookup] and the [insert] operators. *)
-- 이번에는 접근 방식을 조금 바꿔 보자. 자료구조의 모양에서 자연스럽게 읽어 낸 추상화 관계 대신,
-- 조회해서 얻은 값 자체를 그 키의 추상적인 값으로 삼는다. 이 방법도 통하지만 그만큼 [lookup]과
-- [insert] 사이의 관계에 관한 성질을 직접 증명해야 한다.
-- 
-- (* ================================================================= *)
-- (** ** Lemmas About the Relation Between [lookup] and [insert] *)
-- ** [lookup]과 [insert]의 관계에 관한 보조정리
-- 
-- (** **** Exercise: 1 star, standard (look_leaf) *)
-- **** 연습문제: 별 1개, 표준 (look_leaf)
-- Lemma look_leaf:
--  forall A (a:A) j, look a j Leaf = a.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (look_ins_same)
-- **** 연습문제: 별 2개, 표준 (look_ins_same)
-- 
--     This is a rather simple induction. *)
-- 간단한 귀납법으로 증명할 수 있다.
-- 
-- Lemma look_ins_same: forall {A} a k (v:A) t, look a k (ins a k v t) = v.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (look_ins_other)
-- **** 연습문제: 별 3개, 표준 (look_ins_other)
-- 
--     This also requires induction. *)
-- 이 문제에도 귀납법이 필요하다.
-- 
-- Lemma look_ins_other: forall {A} a j k (v:A) t,
--    j <> k -> look a j (ins a k v t) = look a j t.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)

theorem look_leaf (d : α) (k : Positive) : look d k .leaf = d := by cases k <;> rfl
theorem look_ins_same (d : α) (k : Positive) (v : α) (t : Trie α) :
    look d k (ins d k v t) = v := by sorry
theorem look_ins_other (d : α) (j k : Positive) (v : α) (t : Trie α) :
    j ≠ k → look d j (ins d k v t) = look d j t := by sorry

-- (** ** Bijection Between [positive] and [nat]. *)
-- ** [positive]와 [nat] 사이의 전단사
-- 
-- (** In order to relate [lookup] on positives to [total_map] on nats,
--    it's helpful to have a bijection between [positive] and [nat].
--    We'll relate [1%positive] to [0%nat],  [2%positive] to [1%nat], and so on. *)
-- 양의 정수에 대한 [lookup]과 자연수에 대한 [total_map]을 연결하려면 [positive]와 [nat] 사이에
-- 전단사를 정해 두면 편하다. [1%positive]에는 [0%nat], [2%positive]에는 [1%nat]을 대응시키는
-- 식이다.
-- 
-- Definition nat2pos (n: nat) : positive := Pos.of_succ_nat n.
-- Definition pos2nat (n: positive) : nat := pred (Pos.to_nat n).
-- 
-- Lemma pos2nat2pos: forall p, nat2pos (pos2nat p) = p.
-- Proof. (* You don't need to read this proof! *)
-- 이 증명은 건너뛰어도 된다.
-- intro. unfold nat2pos, pos2nat.
-- rewrite <- (Pos2Nat.id p) at 2.
-- destruct (Pos.to_nat p) eqn:?.
-- pose proof (Pos2Nat.is_pos p). lia.
-- rewrite <- Pos.of_nat_succ.
-- reflexivity.
-- Qed.
-- 
-- Lemma nat2pos2nat: forall i, pos2nat (nat2pos i) = i.
-- Proof. (* You don't need to read this proof! *)
-- 이 증명은 건너뛰어도 된다.
-- intro. unfold nat2pos, pos2nat.
-- rewrite SuccNat2Pos.id_succ.
-- reflexivity.
-- Qed.
-- 
-- (** Now, use those two lemmas to prove that it's really a bijection! *)
-- 이제 두 보조정리를 사용해 이 대응이 실제로 전단사임을 증명하라.
-- 
-- (** **** Exercise: 2 stars, standard (pos2nat_bijective) *)
-- **** 연습문제: 별 2개, 표준 (pos2nat_bijective)
-- Lemma pos2nat_injective: forall p q, pos2nat p = pos2nat q -> p=q.
-- (* FILL IN HERE *) Admitted.
-- 
-- Lemma nat2pos_injective: forall i j, nat2pos i = nat2pos j -> i=j.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Proving That Tries are a "Table" ADT. *)
-- ** 트라이가 테이블 추상 자료형을 구현함을 증명하기

def nat2pos : Nat → Positive
  | 0 => .xH
  | n+1 => succ (nat2pos n)
def pos2nat (p : Positive) := positive2nat p - 1
theorem nat2pos2nat (n : Nat) : pos2nat (nat2pos n) = n := by
  have h : positive2nat (nat2pos n) = n+1 := by
    induction n with
    | zero => rfl
    | succ n ih => simp [nat2pos, succ_correct, ih]
  simp [pos2nat, h]
theorem nat2pos_injective (i j : Nat) (h : nat2pos i = nat2pos j) : i = j := by
  simpa [nat2pos2nat] using congrArg pos2nat h

-- 
-- (** Representation invariant.  Under what conditions is a trie
--     well-formed?  Fill in the simplest thing you can, to start; then
--     correct it later as necessary. *)
-- 표현 불변식을 정의하라. 어떤 조건에서 트라이가 올바른 형태인가? 먼저 생각할 수 있는 가장 단순한
-- 조건을 넣고, 나중에 필요하면 고쳐라.
-- 
-- Definition is_trie {A: Type} (t: trie_table A) : Prop
-- (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
-- (** Abstraction relation.  This is what we mean by, "what you get is
--     what you get."  That is, the abstraction of a [trie_table] is the
--     total function, from naturals to [A] values, that you get by
--     running the [lookup] function.  Based on this abstraction
--     relation, it'll be trivial to prove [lookup_relate].  But
--     [insert_relate] will NOT be trivial. *)
-- 추상화 관계를 정의하자. 앞에서 조회 결과 자체를 추상 값으로 삼겠다는 말은 [trie_table]에서
-- [lookup]을 실행해 얻는, 자연수를 [A] 값에 대응시키는 전함수를 이 테이블의 추상화로 삼는다는
-- 뜻이다. 이 관계를 쓰면 [lookup_relate]는 바로 증명되지만 [insert_relate]는 그렇지 않다.
-- 
-- Definition abstract {A: Type} (t: trie_table A) (n: nat) : A :=
--   lookup (nat2pos n) t.
-- 
-- Definition Abs {A: Type} (t: trie_table A) (m: total_map A) :=
--   abstract t = m.
-- 
-- (** **** Exercise: 2 stars, standard (is_trie)
-- **** 연습문제: 별 2개, 표준 (is_trie)
-- 
--     If you picked a _really simple_ representation invariant, these should be easy.
-- 표현 불변식을 아주 단순하게 골랐다면 다음 증명들은 어렵지 않을 것이다.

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

theorem pos2nat2pos (p : Positive) : nat2pos (pos2nat p) = p :=
  pos2nat_injective _ _ (nat2pos2nat _)

def is_trie (t : TrieTable α) : Prop := by sorry
def abstractMap (t : TrieTable α) (n : Nat) := lookup (nat2pos n) t
def Abs (t : TrieTable α) (m : Nat → α) := abstractMap t = m

--     Later, if you need to change the representation invariant in order to
--     get the [_relate] proofs to work, then you'll need to fix these proofs. *)
-- 나중에 [_relate] 증명을 마치기 위해 표현 불변식을 바꾸게 된다면 여기에서 작성한 증명도 고쳐야
-- 한다.
-- 
-- Theorem empty_is_trie: forall {A} (default: A), is_trie (empty default).
-- (* FILL IN HERE *) Admitted.
-- 
-- Theorem insert_is_trie: forall {A} i x (t: trie_table A),
--    is_trie t -> is_trie (insert i x t).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (empty_relate)
-- **** 연습문제: 별 2개, 표준 (empty_relate)
-- 
--     Just unfold a bunch of definitions, use [extensionality], and
--     use one of the lemmas you proved above, in the section
--     "Lemmas about the relation between [lookup] and [insert]." *)
-- 관련 정의를 펼치고 [extensionality]를 적용한 뒤, 위 “[lookup]과 [insert]의 관계에 관한 보조정리”
-- 절에서 증명한 보조정리 중 하나를 사용하라.
-- 
-- Theorem empty_relate: forall {A} (default: A),
--     Abs (empty default) (t_empty default).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (lookup_relate)
-- **** 연습문제: 별 2개, 표준 (lookup_relate)
-- 
--     Given the abstraction relation we've chosen, this one should be really simple. *)
-- 우리가 선택한 추상화 관계에서는 이 증명이 매우 간단하다.
-- 
-- Theorem lookup_relate: forall {A} i (t: trie_table A) m,
--     is_trie t -> Abs t m -> lookup i t = m (pos2nat i).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (insert_relate)
-- **** 연습문제: 별 3개, 표준 (insert_relate)
-- 
--     Given the abstraction relation we've chosen, this one should NOT be simple.
--    However, you've already done the heavy lifting, with the lemmas
--   [look_ins_same] and [look_ins_other].   You will not need induction here.
--   Instead, unfold a bunch of things, use extensionality, and get to a case analysis
--   on whether [pos2nat k =? pos2nat j].   To handle that case analysis,
--    use [bdestruct]. You may also need [pos2nat_injective]. *)
-- 반면 같은 추상화 관계에서 이번 증명은 바로 나오지 않는다. 다행히 어려운 부분은 [look_ins_same]과
-- [look_ins_other]에서 이미 증명했다. 여기서는 귀납법이 필요 없다. 관련 정의를 펼치고 외연성을
-- 적용한 뒤 [pos2nat k =? pos2nat j]의 결과에 따라 경우를 나눠라. 이때 [bdestruct]를 쓰고,
-- 필요하면 [pos2nat_injective]도 사용하라.
-- 
-- Theorem insert_relate: forall {A} k (v: A) t cts,
--     is_trie t ->
--     Abs t cts ->
--     Abs (insert k v t) (t_update cts (pos2nat k) v).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Sanity Check *)
-- ** 간단한 예로 확인하기

theorem empty_is_trie (d : α) : is_trie (empty d) := by sorry
theorem insert_is_trie (i : Positive) (x : α) (t : TrieTable α) :
    is_trie t → is_trie (insert i x t) := by sorry
theorem empty_relate (d : α) : Abs (empty d) (fun _ => d) := by sorry
theorem lookup_relate (i : Positive) (t : TrieTable α) (m : Nat → α) :
    is_trie t → Abs t m → lookup i t = m (pos2nat i) := by sorry
theorem insert_relate (k : Positive) (v : α) (t : TrieTable α) (m : Nat → α) :
    is_trie t → Abs t m → Abs (insert k v t) (fun j => if j = pos2nat k then v else m j) := by sorry

-- 
-- Example Abs_three_ten:
--     Abs
--        (insert 3 true (insert 10 true (empty false)))
--        (t_update (t_update (t_empty false) (pos2nat 10) true) (pos2nat 3) true).
-- Proof.
-- try (apply insert_relate; [hnf; auto | ]).
-- try (apply insert_relate; [hnf; auto | ]).
-- try (apply empty_relate).
-- (* Change this to Qed once you have [is_trie] defined and working. *)
-- [is_trie]가 정의되어 제대로 동작하면 이 부분을 Qed로 바꿔라.
-- (* FILL IN HERE *) Admitted.
-- 
-- (* ################################################################# *)
-- (** * Conclusion
-- * 맺음말
-- 
--     Efficient functional maps with (positive) integer keys are one of the most
--    important data structures in functional programming.  They are used for
--   symbol tables in compilers and static analyzers; to represent directed graphs
--   (the mapping from node-ID to edge-list); and (in general) anywhere that
--   an imperative algorithm uses an array or _requires_ a mutable pointer.
-- 양의 정수를 키로 쓰는 효율적인 함수형 맵은 함수형 프로그래밍에서 특히 중요한 자료구조다.
-- 컴파일러와 정적 분석기의 심볼 테이블, 방향 그래프에서 정점 식별자를 간선 목록에 대응시키는 맵
-- 등에 쓰인다. 일반적으로 명령형 알고리즘이 배열을 쓰거나 가변 포인터를 필요로 하는 곳에서
-- 유용하다.
-- 
--   Therefore, these _tries_ on positive numbers are very important in Coq programming.
--   They were introduced by Xavier Leroy and Sandrine Blazy in the CompCert
--   compiler (2006), and are now available in the Coq standard library as the
--   [PositiveMap] module, which implements the [FMaps] interface.
--   The core implementation of [PositiveMap] is just as shown in this chapter,
--   but [FMaps] uses different names for the functions [insert] and [lookup],
--   and also provides several other operations on maps.  *)
-- 이런 이유로 양의 정수 트라이는 Coq 프로그래밍에서 중요하다. Xavier Leroy와 Sandrine Blazy가
-- 2006년 CompCert 컴파일러에 도입했고, 현재는 Coq 표준 라이브러리의 [PositiveMap] 모듈이 [FMaps]
-- 인터페이스를 구현한다. [PositiveMap]의 핵심 구현은 이 장에서 본 것과 같다. 다만 [FMaps]에서는
-- [insert]와 [lookup]을 다른 이름으로 제공하며 그 밖의 맵 연산도 여럿 지원한다.
-- 
-- (* 2026-08-24 10:11 *)

theorem collisions_pi :
    collisions [.xI .xH, .xH, .xO (.xO .xH), .xH, .xI (.xO .xH),
                .xI (.xO (.xO .xH)), .xO .xH, .xO (.xI .xH)] = 1 := rfl

theorem Abs_three_ten : Abs three_ten
    (fun j => if j = pos2nat three then true else if j = pos2nat ten then true else false) := by sorry

end VFA.Trie
