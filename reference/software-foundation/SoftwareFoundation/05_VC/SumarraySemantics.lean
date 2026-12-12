import Std

/-!
5권 `Verif_sumarray`의 함수 명세를 `sumarray.c`의 반복문에 적용한다.
메모리는 시작 주소에서 몇 번째 원소를 읽을 때의 결과로 표현한다.
읽을 수 없는 위치에서는 `none`을 돌려준다. 읽기 연산만 있으므로
호출 전후의 메모리는 같은 함수다.
-/

namespace VC.SumarraySemantics

abbrev Word := Fin (2 ^ 32)

def repr (n : Nat) : Word :=
  ⟨n % (2 ^ 32), Nat.mod_lt _ (by decide)⟩

def add (a b : Word) : Word := repr (a.val + b.val)

abbrev Load := Nat → Option Word

/-- `remaining`은 루프 조건 `i < n`이 앞으로 참이 되는 횟수다. -/
def run (load : Load) : Nat → Nat → Word → Option Word
  | 0, _, s => some s
  | remaining + 1, i, s => do
    let x ← load i
    run load remaining (i + 1) (add s x)

/-- C의 `int` 인수 중 교재의 전제 조건인 음이 아닌 크기를 다룬다. -/
def sumarray (load : Load) (n : Nat) : Option Word :=
  if n ≤ 2 ^ 31 - 1 then run load n 0 (repr 0) else none

def sumWords : List Word → Nat
  | [] => 0
  | x :: xs => x.val + sumWords xs

/-- 배열의 각 원소를 읽을 수 있으면 충분하다. 배열 바깥의 주소는 제약하지 않는다. -/
def ReadableAt (load : Load) (i : Nat) (xs : List Word) : Prop :=
  ∀ (j : Nat) (x : Word), xs[j]? = some x → load (i + j) = some x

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
  rw [sumarray, if_pos sizeBound, run_spec load xs 0 (repr 0) readable]
  simp [repr]

theorem unreadable_head (load : Load) (i n : Nat) (s : Word) (h : load i = none) :
    run load (n + 1) i s = none := by simp [run, h]

/-- 원문의 `sublist 0 i contents`는 처음 `i`개 원소인 `xs.take i`다. -/
def LoopInvariant (xs : List Word) (i : Nat) (s : Word) : Prop :=
  i ≤ xs.length ∧ s = repr (sumWords (xs.take i))

theorem sumWords_append (xs ys : List Word) :
    sumWords (xs ++ ys) = sumWords xs + sumWords ys := by
  induction xs with
  | nil => simp [sumWords]
  | cons x xs ih => simp [sumWords, ih, Nat.add_assoc]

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
