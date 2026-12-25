import Std

/-!
# `sumarray`의 Lean 모델

`ch01_Verif_sumarray`에서 다루는 C 함수 `sumarray`의 반복문을 Lean 함수로 옮기고, 그 함수가 명세를 만족함을 증명한다. 정리의
대상은 이 파일에 정의한 `run`과 `sumarray`이며 C 코드 자체가 아니다. C 코드와 명세에 관한 설명은 `ch01_Verif_sumarray`에 있다.

## Lean 모델

C의 `unsigned int`는 32비트이고 덧셈은 `2 ^ 32`를 법으로 계산한다. `Word`가 그 값이고, `repr`은 자연수를 32비트에 담기는 값으로
줄이며, `add`는 32비트 덧셈이다.
-/

namespace VC.SumarraySemantics

abbrev Word := Fin (2 ^ 32)

def repr (n : Nat) : Word :=
  ⟨n % (2 ^ 32), Nat.mod_lt _ (by decide)⟩

def add (a b : Word) : Word := repr (a.val + b.val)

/-!
메모리는 시작 주소에서 몇 번째 원소를 읽을 때의 결과로 표현한다. 읽을 수 없는 위치에서는 `none`을 돌려준다. 읽기 연산만 있으므로
호출 전후의 메모리는 같은 함수다.
-/

abbrev Load := Nat → Option Word

/-!
`run`은 `while (i < n) { s += a[i]; i++; }`를 본뜬다. 두 번째 자연수 인수가 `i`, 마지막 인수가 누산기 `s`다. 첫 번째 자연수 인수
`remaining`은 루프 조건 `i < n`이 앞으로 참이 되는 횟수이고, 재귀 호출마다 하나씩 줄어들므로 Lean은 이 함수가 끝난다는 것을
바로 안다. 읽기가 한 번이라도 실패하면 전체 결과가 `none`이다.
-/

/-- `remaining`은 루프 조건 `i < n`이 앞으로 참이 되는 횟수다. -/
def run (load : Load) : Nat → Nat → Word → Option Word
  | 0, _, s => some s
  | remaining + 1, i, s => do
    let x ← load i
    run load remaining (i + 1) (add s x)

/-- C의 `int` 인수 중 교재의 전제 조건인 음이 아닌 크기를 다룬다. -/
def sumarray (load : Load) (n : Nat) : Option Word :=
  if n ≤ 2 ^ 31 - 1 then run load n 0 (repr 0) else none

/-!
## 명세

`sumWords`는 32비트로 줄이지 않은 수학적 합이고, `ReadableAt load i xs`는 위치 `i`부터 `xs`의 원소를 차례로 읽을 수 있다는
표현 술어다.
-/

def sumWords : List Word → Nat
  | [] => 0
  | x :: xs => x.val + sumWords xs

/-- 배열의 각 원소를 읽을 수 있으면 충분하다. 배열 바깥의 주소는 제약하지 않는다. -/
def ReadableAt (load : Load) (i : Nat) (xs : List Word) : Prop :=
  ∀ (j : Nat) (x : Word), xs[j]? = some x → load (i + j) = some x

/-!
## 모델의 정확성

`run_spec`은 아무 지점에서나 루프를 이어서 실행한 결과를 말한다. 누산기에 `s`가 있고 앞으로 읽을 원소가 `xs`라면 결과는
`s.val + sumWords xs`를 32비트로 줄인 값이다. 누산기를 일반화했으므로 `xs`에 대한 귀납법으로 증명할 수 있다.
-/

theorem run_spec (load : Load) (xs : List Word) (i : Nat) (s : Word)
    (readable : ReadableAt load i xs) :
    run load xs.length i s = some (repr (s.val + sumWords xs)) := by
  induction xs generalizing i s with
  | nil =>
    have h : repr s.val = s := Fin.ext (Nat.mod_eq_of_lt s.isLt)
    simp [run, sumWords, h]
  | cons x xs ih =>
    have head : load i = some x := by
      simpa using readable 0 x (by simp)
    have tail : ReadableAt load (i + 1) xs := by
      intro j y hj
      have atNext := readable (j + 1) y (by simpa using hj)
      simpa [Nat.add_assoc, Nat.add_comm, Nat.add_left_comm] using atNext
    simp only [List.length_cons, run, head]
    change run load xs.length (i + 1) (add s x) = _
    rw [ih (i + 1) (add s x) tail]
    apply congrArg some
    apply Fin.ext
    simp [add, repr, sumWords, Nat.add_assoc]

theorem sumarray_spec (load : Load) (xs : List Word)
    (sizeBound : xs.length ≤ 2 ^ 31 - 1) (readable : ReadableAt load 0 xs) :
    sumarray load xs.length = some (repr (sumWords xs)) := by
  rw [sumarray, ite_eq_left sizeBound, run_spec load xs 0 (repr 0) readable]
  simp [repr]

theorem unreadable_head (load : Load) (i n : Nat) (s : Word) (h : load i = none) :
    run load (n + 1) i s = none := by simp [run, h]

/-!
### 루프 불변식

같은 결과를 루프 불변식으로도 얻을 수 있다. 불변식은 `i`번 반복한 시점에 누산기가 처음 `i`개 원소의 합임을 말한다. 처음 `i`개
원소로 이루어진 리스트가 `xs.take i`다.
-/

/-- `i`는 배열의 길이를 넘지 않고, `s`는 처음 `i`개 원소의 합을 32비트로 줄인 값이다. -/
def LoopInvariant (xs : List Word) (i : Nat) (s : Word) : Prop :=
  i ≤ xs.length ∧ s = repr (sumWords (xs.take i))

theorem sumWords_append (xs ys : List Word) :
    sumWords (xs ++ ys) = sumWords xs + sumWords ys := by
  induction xs with
  | nil => simp [sumWords]
  | cons x xs ih => simp [sumWords, ih, Nat.add_assoc]

/-!
불변식은 루프에 들어갈 때 성립하고(`invariant_initial`), 본문을 한 번 실행해도 유지되며(`invariant_step`), 루프를 나올 때 원하는
결과를 준다(`invariant_exit`).
-/

theorem invariant_initial (xs : List Word) : LoopInvariant xs 0 (repr 0) := by
  simp [LoopInvariant, sumWords]

/-- 조건이 참이면 `a[i]`가 배열 안에 있고 다음 인덱스도 `int`의 범위 안에 있다. -/
theorem invariant_step (load : Load) (xs : List Word) (i : Nat) (s : Word)
    (readable : ReadableAt load 0 xs) (sizeBound : xs.length ≤ 2 ^ 31 - 1)
    (inv : LoopInvariant xs i s) (guard : i < xs.length) :
    ∃ x, load i = some x ∧ i + 1 ≤ 2 ^ 31 - 1 ∧ LoopInvariant xs (i + 1) (add s x) := by
  have head : load i = some xs[i] := by
    simpa using readable i xs[i] (by simp [guard])
  refine ⟨xs[i], head, Nat.le_trans guard sizeBound, guard, ?_⟩
  rw [inv.2, List.take_succ_eq_append_getElem guard, sumWords_append]
  apply Fin.ext
  simp [add, repr, sumWords]

theorem invariant_exit (xs : List Word) (i : Nat) (s : Word)
    (inv : LoopInvariant xs i s) (stop : ¬ i < xs.length) :
    i = xs.length ∧ s = repr (sumWords xs) := by
  have done_ : i = xs.length := Nat.le_antisymm inv.1 (Nat.le_of_not_gt stop)
  exact ⟨done_, by simpa [done_] using inv.2⟩

/-!
### 모델이 실패하는 경우

모델의 결과가 `none`이 되는 조건도 정확히 알 수 있다. 루프에서 읽을 위치 가운데 읽을 수 없는 곳이 있거나, 크기가 `int`의 범위를
넘는 경우뿐이다. 사전조건이 막아야 하는 상황이 바로 이것이다.
-/

/-- 반복문의 읽기 횟수를 기준으로 실패할 수 있는 주소의 정확한 범위를 구한다. -/
theorem run_fails_iff (load : Load) (remaining i : Nat) (s : Word) :
    run load remaining i s = none ↔ ∃ j, j < remaining ∧ load (i + j) = none := by
  induction remaining generalizing i s with
  | zero => simp [run]
  | succ n ih =>
    cases h : load i with
    | none =>
      constructor
      · intro _
        exact ⟨0, Nat.zero_lt_succ n, by simpa using h⟩
      · intro _
        exact unreadable_head load i n s h
    | some x =>
      simp only [run, h]
      change run load n (i + 1) (add s x) = none ↔ _
      rw [ih]
      constructor
      · rintro ⟨j, bound, hole⟩
        exact ⟨j + 1, Nat.succ_lt_succ bound,
          by simpa [Nat.add_assoc, Nat.add_comm, Nat.add_left_comm] using hole⟩
      · rintro ⟨j, bound, hole⟩
        cases j with
        | zero => simp [h] at hole
        | succ k =>
          exact ⟨k, Nat.lt_of_succ_lt_succ bound,
            by simpa [Nat.succ_eq_add_one, Nat.add_assoc, Nat.add_comm, Nat.add_left_comm] using hole⟩

theorem sumarray_fails_iff (load : Load) (n : Nat) :
    sumarray load n = none ↔ 2 ^ 31 - 1 < n ∨ ∃ i, i < n ∧ load i = none := by
  by_cases sizeBound : n ≤ 2 ^ 31 - 1
  · simp [sumarray, sizeBound, Nat.not_lt_of_ge sizeBound, run_fails_iff]
  · simp [sumarray, sizeBound, Nat.lt_of_not_ge sizeBound]

end VC.SumarraySemantics
