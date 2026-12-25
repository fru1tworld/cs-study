import Lean

/-!
# 프로그램 변수

이 파일에서는 프로그램 변수와 변수 리스트를 다루는 정의, 보조정리, 전술, 표기를 제공한다. 프로그램
변수는 Lean 안에 표현한 프로그램의 구문 트리에 나오는 식별자다. 데이터일 뿐이므로 Lean 자체의 변수와
혼동하지 않아야 한다.
-/

namespace SLF.LibSepVar

/-!
## 변수의 표현

변수는 문자열로 표현한다. `Var`는 `String`의 줄임말이므로 `"x"` 같은 문자열 리터럴을 그대로 `Var`로 쓸 수
있고, `String`의 판정 가능한 동등성도 그대로 쓸 수 있다.
-/

abbrev Var := String

/-!
불리언 함수 `varEq s t`는 두 변수를 비교한다. 등식 `s = t`가 성립할 때, 그리고 그때만 `true`를
반환한다.
-/

def varEq (s t : Var) : Bool := decide (s = t)

theorem varEq_spec (s t : Var) : varEq s t = true ↔ s = t := by simp [varEq]

/-!
### 변수에 대한 경우 나누기

`slf_case_var` 전술은 `if varEq x y then ... else ...` 꼴의 식에 대해 경우를 나눈다. 먼저 목표와 가정에
나오는 불리언 검사를 등식으로 바꾼다. 그런 다음 목표에 있는 조건식을 나누고 각 경우에 `simp_all`을
실행한다. 가정에만 있는 조건식은 나누지 않는다.
-/

macro "slf_case_var" : tactic =>
  `(tactic| simp only [varEq, decide_eq_true_eq] at * <;> repeat' (split <;> simp_all))

example (x : Var) : (if varEq x x then 1 else 2) = 1 := by slf_case_var

example (x y : Var) (different : x ≠ y) : (if varEq x y then 1 else 2) = 2 := by slf_case_var

example (x y : Var) : (if varEq x y then x else y) = y := by slf_case_var

/-!
### 구체적인 변수

`x`와 `y`가 구체적인 변수라면 `slf_var_neq` 전술로 `x ≠ y`를 증명한다. 이 전술은 `decide`를 부를 뿐이며,
Lean이 두 문자열을 실제로 비교한다. 따라서 이름을 알 수 없는 변수가 목표에 있으면 실패한다. 그럴 때는
가정에서 해당 사실을 얻어야 한다.
-/

macro "slf_var_neq" : tactic => `(tactic| decide)

example : ("x" : Var) ≠ "y" := by slf_var_neq

example (x : Var) (h : x ≠ "a") : x ≠ "a" := by
  fail_if_success slf_var_neq
  exact h

/-!
## 변수 리스트

`Vars`는 변수 리스트의 타입이다. 명제 `varFresh x xs`는 `x`가 리스트 `xs`에 속하지 않는다는 뜻이다.
-/

abbrev Vars := List Var

def varFresh (x : Var) (xs : Vars) := x ∉ xs

/-!
다음 보조정리는 `y`가 리스트 `xs`에 속하고 `x`는 `xs`에 없는 새 변수라면 `x`와 `y`가 서로 다르다는
뜻이다.
-/

theorem varFresh_mem_inv {x y : Var} {xs : Vars} (hx : varFresh x xs) (hy : y ∈ xs) :
    x ≠ y := fun h => hx (h.symm ▸ hy)

/-!
### 서로 다른 변수 생성하기

함수 `natToVar`는 서로 다른 자연수를 서로 다른 변수로 바꾼다. `n`에 대응하는 변수는 의미 없는 문자 하나를
`n`번 반복한 문자열이다. 사람이 읽으라고 만든 이름은 아니며, 함수가 단사라는 점만 중요하다. 단사라는
사실은 두 문자열의 길이를 비교하면 나온다.
-/

def dummyChar : Char := Char.ofNat 0

def natToVar (n : Nat) : Var := String.ofList (List.replicate n dummyChar)

theorem natToVar_injective {n m : Nat} (h : natToVar n = natToVar m) : n = m := by
  simpa [natToVar] using congrArg String.length h

/-!
`varSeq start n`은 `start`, `start + 1`, ..., `start + n - 1`에 대응하는 변수 `n`개의 리스트를 생성한다. 시작
위치를 지정할 수 있다는 점이 때때로 유용하고, 아래의 귀납 증명도 이 인수가 있어야 진행된다.
-/

def varSeq (start : Nat) : Nat → Vars
  | 0 => []
  | n + 1 => natToVar start :: varSeq (start + 1) n

#eval (varSeq 2 3).map String.length
-- ==> [2, 3, 4]

/-!
이어서 `varSeq`의 성질을 보인다. 이 함수는 기대한 개수의 변수를 만든다.
-/

theorem length_varSeq (start n : Nat) : (varSeq start n).length = n := by
  induction n generalizing start with
  | zero => rfl
  | succ n ih => simp [varSeq, ih]

/-!
`x`가 범위 안에 있을 때, 그리고 그때만 `x`에 대응하는 변수가 리스트에 나온다. 따라서 범위보다 작거나
범위를 벗어나는 수는 새 변수를 만든다.
-/

theorem mem_varSeq_iff {x start n : Nat} :
    natToVar x ∈ varSeq start n ↔ start ≤ x ∧ x < start + n := by
  induction n generalizing start with
  | zero => simp [varSeq]
  | succ n ih =>
    rw [varSeq, List.mem_cons, ih]
    constructor
    · rintro (h | ⟨h₁, h₂⟩)
      · have e := natToVar_injective h
        omega
      · omega
    · intro h
      by_cases e : x = start
      · exact .inl (congrArg natToVar e)
      · right
        omega

theorem varFresh_varSeq_lt {x start n : Nat} (h : x < start) :
    varFresh (natToVar x) (varSeq start n) :=
  fun hm => (Nat.not_le_of_lt h) (mem_varSeq_iff.mp hm).1

theorem varFresh_varSeq_ge {x start n : Nat} (h : start + n ≤ x) :
    varFresh (natToVar x) (varSeq start n) :=
  fun hm => (Nat.not_lt_of_ge h) (mem_varSeq_iff.mp hm).2

/-!
마지막으로 생성된 변수들은 서로 다르다. 리스트의 머리에 대응하는 수는 꼬리의 범위보다 작으므로 머리는
꼬리에 나오지 않는다.
-/

theorem noduplicates_varSeq (start n : Nat) : (varSeq start n).Nodup := by
  induction n generalizing start with
  | zero => simp [varSeq]
  | succ n ih =>
    apply List.nodup_cons.mpr
    exact ⟨varFresh_varSeq_lt (Nat.lt_succ_self start), ih _⟩

/-!
## 프로그램 변수의 표기

프로그램을 구문 트리로 작성할 때는 식별자를 따옴표 없이 쓸 수 있으면 편리하다. 이 파일은 두 가지
방법을 제공한다.

### 매크로

매크로 `SLF_var(x)`는 문자열 리터럴 `"x"`로 전개된다. 소스에 적힌 이름을 그대로 쓰므로 식별자를 미리
선언할 필요가 없고, 이름이 같은 Lean 변수가 있어도 아무 영향이 없다. `scoped`로 선언했으므로
`open SLF.LibSepVar`를 하면 사용할 수 있다.
-/

scoped macro "SLF_var(" x:ident ")" : term =>
  pure (Lean.quote x.getId.toString)

example : SLF_var(total) = "total" := rfl

example (x : Nat) (_ : x = 0) : SLF_var(x) = "x" := rfl

/-!
### 정의

다른 방법으로, 네임스페이스 `DefinitionsForVariables`에는 알파벳 한 글자, 또는 그 뒤에 1부터 3까지의
숫자가 붙은 이름마다 상수가 하나씩 정의되어 있다. `open DefinitionsForVariables`를 하면 상수 `x`가 변수
`"x"`를 뜻한다. 이렇게 짧은 이름은 지역 변수와 충돌하기 쉬우므로 `open`의 효력을 `section`이나
`namespace` 안으로 한정하는 것이 좋다.
-/

namespace DefinitionsForVariables
def a : Var := "a"
def b : Var := "b"
def c : Var := "c"
def d : Var := "d"
def e : Var := "e"
def f : Var := "f"
def g : Var := "g"
def h : Var := "h"
def i : Var := "i"
def j : Var := "j"
def k : Var := "k"
def l : Var := "l"
def m : Var := "m"
def n : Var := "n"
def o : Var := "o"
def p : Var := "p"
def q : Var := "q"
def r : Var := "r"
def s : Var := "s"
def t : Var := "t"
def u : Var := "u"
def v : Var := "v"
def w : Var := "w"
def x : Var := "x"
def y : Var := "y"
def z : Var := "z"
def a1 : Var := "a1"
def b1 : Var := "b1"
def c1 : Var := "c1"
def d1 : Var := "d1"
def e1 : Var := "e1"
def f1 : Var := "f1"
def g1 : Var := "g1"
def h1 : Var := "h1"
def i1 : Var := "i1"
def j1 : Var := "j1"
def k1 : Var := "k1"
def l1 : Var := "l1"
def m1 : Var := "m1"
def n1 : Var := "n1"
def o1 : Var := "o1"
def p1 : Var := "p1"
def q1 : Var := "q1"
def r1 : Var := "r1"
def s1 : Var := "s1"
def t1 : Var := "t1"
def u1 : Var := "u1"
def v1 : Var := "v1"
def w1 : Var := "w1"
def x1 : Var := "x1"
def y1 : Var := "y1"
def z1 : Var := "z1"
def a2 : Var := "a2"
def b2 : Var := "b2"
def c2 : Var := "c2"
def d2 : Var := "d2"
def e2 : Var := "e2"
def f2 : Var := "f2"
def g2 : Var := "g2"
def h2 : Var := "h2"
def i2 : Var := "i2"
def j2 : Var := "j2"
def k2 : Var := "k2"
def l2 : Var := "l2"
def m2 : Var := "m2"
def n2 : Var := "n2"
def o2 : Var := "o2"
def p2 : Var := "p2"
def q2 : Var := "q2"
def r2 : Var := "r2"
def s2 : Var := "s2"
def t2 : Var := "t2"
def u2 : Var := "u2"
def v2 : Var := "v2"
def w2 : Var := "w2"
def x2 : Var := "x2"
def y2 : Var := "y2"
def z2 : Var := "z2"
def a3 : Var := "a3"
def b3 : Var := "b3"
def c3 : Var := "c3"
def d3 : Var := "d3"
def e3 : Var := "e3"
def f3 : Var := "f3"
def g3 : Var := "g3"
def h3 : Var := "h3"
def i3 : Var := "i3"
def j3 : Var := "j3"
def k3 : Var := "k3"
def l3 : Var := "l3"
def m3 : Var := "m3"
def n3 : Var := "n3"
def o3 : Var := "o3"
def p3 : Var := "p3"
def q3 : Var := "q3"
def r3 : Var := "r3"
def s3 : Var := "s3"
def t3 : Var := "t3"
def u3 : Var := "u3"
def v3 : Var := "v3"
def w3 : Var := "w3"
def x3 : Var := "x3"
def y3 : Var := "y3"
def z3 : Var := "z3"
end DefinitionsForVariables

/-!
두 표기는 같은 문자열을 나타낸다.
-/

example : SLF_var(x) = DefinitionsForVariables.x := rfl

/-!
`decide`는 이 상수들을 스스로 계산한다. 반면 `simp`는 `simp [x, y]`처럼 이름을 넘겨주지 않으면 상수를
펼치지 않는다.
-/

example : DefinitionsForVariables.x ≠ DefinitionsForVariables.y := by slf_var_neq

section
open DefinitionsForVariables

example : (if varEq x y then 1 else 2) = 2 := by
  fail_if_success (simp [varEq]; done)
  simp [varEq, x, y]

end

end SLF.LibSepVar
